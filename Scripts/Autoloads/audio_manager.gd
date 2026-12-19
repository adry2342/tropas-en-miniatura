extends Node
## Gestor global de audio (autoload "Audio").
##
## API principal:
##   Audio.sfx(&"ui_click", volume_db := 0.0, pitch_var := 0.05)
##   Audio.sfx_at(&"shot_pistola", global_pos, volume_db := 0.0, pitch_var := 0.05)
##   Audio.sfx_weapon(&"pistola", global_pos)
##   Audio.music(&"battle", fade_sec := 0.8)
##   Audio.stop_music(fade_sec := 0.6)
##
## Características:
## - Pools fijos de AudioStreamPlayer / AudioStreamPlayer2D (sin instanciar nodos por sonido).
## - Límite de voces simultáneas e intervalo mínimo por id para evitar saturación en combate.
## - Variantes aleatorias sin repetición inmediata.
## - En pausa (get_tree().paused == true) solo siguen sonando los efectos de UI;
##   los efectos de combate y la música quedan pausados automáticamente vía process_mode.

const BUS_SFX: StringName = &"SFX"
const BUS_COMBAT: StringName = &"CombatSFX"
const BUS_MUSIC: StringName = &"Music"

const UI_POOL_SIZE: int = 8
const MAX_COMBAT_VOICES := 8
const SFX_GAIN_DB := -9.0
const DUCK_PER_VOICE_DB := 0.85
const DUCK_RELEASE_DB_SEC := 24.0
const MUSIC_SILENT_DB: float = -45.0

const SFX_DIR := "res://Assets/Audio/sfx/"
const MUSIC_DIR := "res://Assets/Audio/music/"

## Catálogo de efectos: id -> configuración:
##   files: Array[String] (relativos a SFX_DIR)
##   ui: bool (si es true, sigue sonando durante la pausa)
##   base_db: float (ajuste fino de ganancia)
##   priority: int (0 = detalle, 1 = arma, 2 = explosión o baja, 3 = jefe o fanfarria)
##   max_voices: int (máximo de voces simultáneas para ese id)
##   min_ms: int (intervalo mínimo en milisegundos entre disparos del mismo id)
const SFX_TABLE: Dictionary = {
	# --- UI y navegación (process_mode = ALWAYS) ---
	&"ui_click": {
		"files": ["ui_click_01.ogg", "ui_click_02.ogg"],
		"ui": true, "base_db": -7.0, "max_voices": 2, "min_ms": 55,
	},
	&"ui_hover": {
		"files": ["ui_hover_01.ogg", "ui_hover_02.ogg"],
		"ui": true, "base_db": -11.0, "max_voices": 1, "min_ms": 100,
	},
	&"ui_open": {
		"files": ["ui_open.ogg"],
		"ui": true, "base_db": -4.0, "max_voices": 1, "min_ms": 85,
	},
	&"ui_close": {
		"files": ["ui_close.ogg"],
		"ui": true, "base_db": -4.0, "max_voices": 1, "min_ms": 85,
	},
	&"ui_error": {
		"files": ["ui_error.ogg"],
		"ui": true, "base_db": -1.5, "max_voices": 2, "min_ms": 140,
	},
	&"shop_buy": {
		"files": ["shop_buy.ogg"],
		"ui": true, "base_db": -1.0, "max_voices": 2, "min_ms": 80,
	},
	&"coin": {
		"files": ["coin_01.ogg", "coin_02.ogg"],
		"ui": true, "base_db": -3.0, "max_voices": 2, "min_ms": 85,
	},
	&"coin_fly": {
		"files": ["coin_fly_01.ogg", "coin_fly_02.ogg", "coin_fly_03.ogg"],
		"ui": false, "base_db": -6.0, "max_voices": 2, "min_ms": 70, "priority": 0,
	},
	&"level_up": {
		"files": ["level_up.ogg"],
		"ui": true, "base_db": -0.5, "max_voices": 2, "min_ms": 180,
	},
	&"card_pick": {
		"files": ["card_pick_01.ogg", "card_pick_02.ogg"],
		"ui": true, "base_db": -1.5, "max_voices": 2, "min_ms": 60,
	},
	&"codex_page": {
		"files": ["codex_page_01.ogg", "codex_page_02.ogg", "codex_page_03.ogg"],
		"ui": true, "base_db": -2.0, "max_voices": 2, "min_ms": 80,
	},
	&"crt_power_on": {
		"files": ["crt_power_on.ogg"],
		"ui": true, "base_db": -1.5, "max_voices": 1, "min_ms": 250,
	},
	&"roulette_tick": {
		"files": ["roulette_tick_01.ogg", "roulette_tick_02.ogg"],
		"ui": true, "base_db": -6.0, "max_voices": 1, "min_ms": 55,
	},
	&"roulette_stop": {
		"files": ["roulette_stop.ogg"],
		"ui": true, "base_db": -1.0, "max_voices": 1, "min_ms": 150,
	},

	# --- Planificación y radar ---
	&"troop_place": {
		"files": ["troop_place_01.ogg", "troop_place_02.ogg"],
		"ui": false, "base_db": -1.5, "max_voices": 3, "min_ms": 40,
	},
	&"troop_pickup": {
		"files": ["troop_pickup_01.ogg", "troop_pickup_02.ogg"],
		"ui": false, "base_db": -2.5, "max_voices": 2, "min_ms": 40,
	},
	&"radar_ping": {
		"files": ["radar_ping.ogg"],
		"ui": false, "base_db": -6.0, "max_voices": 1, "min_ms": 500, "priority": 0,
	},

	# --- Flujo de combate y fanfarrias ---
	&"battle_start": {
		"files": ["battle_start.ogg"],
		"ui": false, "base_db": -2.0, "max_voices": 1, "min_ms": 400, "priority": 3,
	},
	&"victory": {
		"files": ["victory.ogg"],
		"ui": false, "base_db": 0.0, "max_voices": 1, "min_ms": 500, "priority": 3,
	},
	&"defeat": {
		"files": ["defeat.ogg"],
		"ui": false, "base_db": -0.5, "max_voices": 1, "min_ms": 500, "priority": 3,
	},
	&"boss_appear": {
		"files": ["boss_appear.ogg"],
		"ui": false, "base_db": 0.5, "max_voices": 1, "min_ms": 500, "priority": 3,
	},

	# --- Armas (con control de voces para que el combate no sature) ---
	&"shot_pistola": {
		"files": ["shot_pistola_01.ogg", "shot_pistola_02.ogg"],
		"ui": false, "base_db": -3.0, "max_voices": 2, "min_ms": 75,
	},
	&"shot_subfusil": {
		"files": ["shot_subfusil_01.ogg", "shot_subfusil_02.ogg"],
		"ui": false, "base_db": -4.0, "max_voices": 2, "min_ms": 72,
	},
	&"shot_fusil_asalto": {
		"files": ["shot_fusil_asalto_01.ogg", "shot_fusil_asalto_02.ogg"],
		"ui": false, "base_db": -3.0, "max_voices": 2, "min_ms": 78,
	},
	&"shot_escopeta": {
		"files": ["shot_escopeta_01.ogg", "shot_escopeta_02.ogg"],
		"ui": false, "base_db": -2.0, "max_voices": 2, "min_ms": 105,
	},
	&"shot_ametralladora": {
		"files": ["shot_ametralladora_01.ogg", "shot_ametralladora_02.ogg"],
		"ui": false, "base_db": -4.0, "max_voices": 2, "min_ms": 78,
	},
	&"shot_francotirador": {
		"files": ["shot_francotirador_01.ogg", "shot_francotirador_02.ogg"],
		"ui": false, "base_db": -1.0, "max_voices": 2, "min_ms": 140,
	},
	&"shot_bazuca": {
		"files": ["shot_bazuca_01.ogg", "shot_bazuca_02.ogg"],
		"ui": false, "base_db": -1.0, "max_voices": 2, "min_ms": 145,
	},
	&"shot_lanzagranadas": {
		"files": ["shot_lanzagranadas_01.ogg", "shot_lanzagranadas_02.ogg"],
		"ui": false, "base_db": -2.0, "max_voices": 2, "min_ms": 120,
	},
	&"slash_cuchillo": {
		"files": ["slash_cuchillo_01.ogg", "slash_cuchillo_02.ogg"],
		"ui": false, "base_db": -3.0, "max_voices": 2, "min_ms": 100,
	},

	# --- Acciones, impactos, explosiones y bajas ---
	&"reload": {
		"files": ["reload_01.ogg", "reload_02.ogg"],
		"ui": false, "base_db": -5.0, "max_voices": 1, "min_ms": 145, "priority": 0,
	},
	&"weapon_swap": {
		"files": ["weapon_swap_01.ogg", "weapon_swap_02.ogg"],
		"ui": false, "base_db": -4.0, "max_voices": 1, "min_ms": 110, "priority": 0,
	},
	&"bullet_hit": {
		"files": ["bullet_hit_01.ogg", "bullet_hit_02.ogg", "bullet_hit_03.ogg"],
		"ui": false, "base_db": -9.0, "max_voices": 2, "min_ms": 105, "priority": 0,
	},
	&"bullet_miss": {
		"files": ["bullet_miss_01.ogg", "bullet_miss_02.ogg", "bullet_miss_03.ogg"],
		"ui": false, "base_db": -11.0, "max_voices": 1, "min_ms": 155, "priority": 0,
	},
	&"grenade_throw": {
		"files": ["grenade_throw_01.ogg", "grenade_throw_02.ogg"],
		"ui": false, "base_db": -3.0, "max_voices": 3, "min_ms": 80,
	},
	&"explosion": {
		"files": ["explosion_01.ogg", "explosion_02.ogg", "explosion_03.ogg"],
		"ui": false, "base_db": -0.5, "max_voices": 2, "min_ms": 120, "priority": 2,
	},
	&"troop_die": {
		"files": ["troop_die_01.ogg", "troop_die_02.ogg", "troop_die_03.ogg"],
		"ui": false, "base_db": -2.0, "max_voices": 2, "min_ms": 100, "priority": 2,
	},
}

## Alias de conveniencia (p. ej. WeaponData.id directo -> id de SFX).
const SFX_ALIASES: Dictionary = {
	&"shot_fusil": &"shot_fusil_asalto",
	&"shot_rifle_francotirador": &"shot_francotirador",
	&"shot_cuchillo": &"slash_cuchillo",
}

## Mapa directo WeaponData.id -> id de SFX para Audio.sfx_weapon().
const WEAPON_SFX: Dictionary = {
	&"pistola": &"shot_pistola",
	&"subfusil": &"shot_subfusil",
	&"fusil_asalto": &"shot_fusil_asalto",
	&"escopeta": &"shot_escopeta",
	&"ametralladora": &"shot_ametralladora",
	&"rifle_francotirador": &"shot_francotirador",
	&"bazuca": &"shot_bazuca",
	&"lanzagranadas": &"shot_lanzagranadas",
	&"cuchillo": &"slash_cuchillo",
}

## Huecos opcionales relativos a MUSIC_DIR. Solo los resultados se reproducen una vez.
const MUSIC_TABLE: Dictionary = {
	&"intro": {"file": "intro.ogg", "base_db": -11.0},
	&"shop": {"file": "shop.ogg", "base_db": -11.0},
	&"menu": {"file": "menu_command_center.ogg", "base_db": -11.0},
	&"battle": {"file": "battle_normal.ogg", "base_db": -14.0},
	&"boss": {"file": "battle_boss.ogg", "base_db": -14.0}, # Jefe de Sector
	&"final_boss": {"file": "battle_final_boss.ogg", "base_db": -14.0},
	&"victory": {"file": "victory.ogg", "base_db": -11.0, "loop": false},
	&"defeat": {"file": "defeat.ogg", "base_db": -11.0, "loop": false},
}

var _combat_duck_db := 0.0
var _ui_pool: Array[AudioStreamPlayer] = []
var _sfx_pool: Array[AudioStreamPlayer] = []
var _sfx_2d_pool: Array[AudioStreamPlayer2D] = []
var _music_players: Array[AudioStreamPlayer] = []
var _active_music_idx: int = 0
var _current_music_id: StringName = &""
var _music_tween: Tween

var _stream_cache: Dictionary = {} # String (path) -> AudioStream
var _variants: Dictionary = {} # StringName -> Array[String] con las rutas disponibles
var _last_play_ms: Dictionary = {} # StringName -> int
var _last_variant: Dictionary = {} # StringName -> int


func _ready() -> void:
	# El gestor procesa siempre para que la UI suene en pausa;
	# los pools de combate y música usan PROCESS_MODE_PAUSABLE.
	process_mode = Node.PROCESS_MODE_ALWAYS
	_ensure_bus(BUS_MUSIC)
	_ensure_bus(BUS_SFX)
	_ensure_bus(BUS_COMBAT, BUS_SFX)
	_build_pools()


func _ensure_bus(bus_name: StringName, send: StringName = &"Master") -> void:
	if AudioServer.get_bus_index(bus_name) >= 0:
		return
	AudioServer.add_bus()
	var idx: int = AudioServer.bus_count - 1
	AudioServer.set_bus_name(idx, bus_name)
	AudioServer.set_bus_send(idx, send)


func _build_pools() -> void:
	for i in range(UI_POOL_SIZE):
		var p := AudioStreamPlayer.new()
		p.name = "UiPlayer_%d" % i
		p.bus = BUS_SFX
		p.process_mode = Node.PROCESS_MODE_ALWAYS
		add_child(p)
		_ui_pool.append(p)

	# Cada índice comparte una sola voz entre el reproductor plano y el 2D.
	for i in range(MAX_COMBAT_VOICES):
		var p := AudioStreamPlayer.new()
		p.name = "SfxPlayer_%d" % i
		p.bus = BUS_COMBAT
		p.process_mode = Node.PROCESS_MODE_PAUSABLE
		add_child(p)
		_sfx_pool.append(p)

		var p2d := AudioStreamPlayer2D.new()
		p2d.name = "Sfx2DPlayer_%d" % i
		p2d.bus = BUS_COMBAT
		p2d.process_mode = Node.PROCESS_MODE_PAUSABLE
		p2d.max_distance = 1900.0
		p2d.attenuation = 0.8
		p2d.panning_strength = 0.48
		add_child(p2d)
		_sfx_2d_pool.append(p2d)

	for i in range(2):
		var mp := AudioStreamPlayer.new()
		mp.name = "MusicPlayer_%d" % i
		mp.bus = BUS_MUSIC
		mp.process_mode = Node.PROCESS_MODE_PAUSABLE
		mp.volume_db = MUSIC_SILENT_DB
		add_child(mp)
		_music_players.append(mp)


## Reproduce un efecto de sonido no posicional (UI o combate).
func sfx(id: StringName, volume_db: float = 0.0, pitch_var: float = 0.05) -> void:
	var resolved: StringName = _resolve_sfx_id(id)
	if not SFX_TABLE.has(resolved):
		return
	var entry: Dictionary = SFX_TABLE[resolved]
	var is_ui: bool = bool(entry.get("ui", false))
	if not is_ui and get_tree().paused:
		return
	if _available_files(resolved).is_empty() or not _can_trigger(resolved, entry):
		return
	var stream: AudioStream = _pick_stream(resolved)
	if stream == null:
		return

	var player: AudioStreamPlayer
	if is_ui:
		player = _acquire_ui_player()
	else:
		var slot := _reserve_combat_slot(entry)
		if slot < 0:
			return
		player = _sfx_pool[slot]

	player.stream = stream
	player.volume_db = SFX_GAIN_DB + float(entry.get("base_db", 0.0)) + volume_db
	player.pitch_scale = _random_pitch(pitch_var)
	player.set_meta(&"_sfx_id", resolved)
	player.set_meta(&"_started_ms", Time.get_ticks_msec())
	player.play()
	_last_play_ms[resolved] = Time.get_ticks_msec()


## Reproduce un efecto de sonido posicional en 2D (p. ej. disparos, impactos, explosiones).
func sfx_at(id: StringName, global_pos: Vector2, volume_db: float = 0.0, pitch_var: float = 0.05) -> void:
	var resolved: StringName = _resolve_sfx_id(id)
	if not SFX_TABLE.has(resolved):
		return
	var entry: Dictionary = SFX_TABLE[resolved]
	if bool(entry.get("ui", false)):
		sfx(resolved, volume_db, pitch_var)
		return
	if get_tree().paused:
		return
	if _available_files(resolved).is_empty() or not _can_trigger(resolved, entry):
		return
	var stream: AudioStream = _pick_stream(resolved)
	if stream == null:
		return

	var slot := _reserve_combat_slot(entry)
	if slot < 0:
		return
	var player := _sfx_2d_pool[slot]

	player.global_position = global_pos
	player.stream = stream
	player.volume_db = SFX_GAIN_DB + float(entry.get("base_db", 0.0)) + volume_db
	player.pitch_scale = _random_pitch(pitch_var)
	player.set_meta(&"_sfx_id", resolved)
	player.set_meta(&"_started_ms", Time.get_ticks_msec())
	player.play()
	_last_play_ms[resolved] = Time.get_ticks_msec()


## Atajo cómodo para disparar/atacar según WeaponData.id ("pistola", "escopeta", etc.).
func sfx_weapon(weapon_id: StringName, global_pos: Variant = null, volume_db: float = 0.0, pitch_var: float = 0.06) -> void:
	var sfx_id: StringName = WEAPON_SFX.get(weapon_id, &"")
	if global_pos is Vector2:
		sfx_at(sfx_id, global_pos, volume_db, pitch_var)
	else:
		sfx(sfx_id, volume_db, pitch_var)


## Cambia de pista con fundido cruzado. Un hueco vacío apaga la pista anterior.
func music(id: StringName, fade_sec: float = 0.8) -> void:
	if not MUSIC_TABLE.has(id):
		stop_music(fade_sec)
		return
	if _current_music_id == id and _music_players[_active_music_idx].playing:
		return

	var entry: Dictionary = MUSIC_TABLE[id]
	var path: String = MUSIC_DIR + String(entry["file"])
	var stream: AudioStream = _load_stream(path)
	if stream == null:
		stop_music(fade_sec)
		return
	_set_loop(stream, bool(entry.get("loop", true)))

	var next_idx: int = 1 - _active_music_idx
	var out_player: AudioStreamPlayer = _music_players[_active_music_idx]
	var in_player: AudioStreamPlayer = _music_players[next_idx]
	var target_db: float = float(entry.get("base_db", 0.0))

	_kill_music_tween()
	_current_music_id = id
	_active_music_idx = next_idx

	in_player.stream = stream
	if fade_sec <= 0.01:
		out_player.stop()
		out_player.volume_db = MUSIC_SILENT_DB
		in_player.volume_db = target_db
		in_player.play()
		return

	in_player.volume_db = MUSIC_SILENT_DB
	in_player.play()

	_music_tween = create_tween()
	_music_tween.set_pause_mode(Tween.TWEEN_PAUSE_STOP)
	_music_tween.set_parallel(true)
	_music_tween.tween_property(in_player, "volume_linear", db_to_linear(target_db), fade_sec).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	if out_player.playing:
		_music_tween.tween_property(out_player, "volume_linear", 0.0, fade_sec).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	_music_tween.chain().tween_callback(func() -> void:
		if out_player != _music_players[_active_music_idx]:
			out_player.stop()
			out_player.volume_db = MUSIC_SILENT_DB
	)


## Detiene la música actual con fundido de salida suave.
func stop_music(fade_sec: float = 0.6) -> void:
	_current_music_id = &""
	_kill_music_tween()
	if fade_sec <= 0.01:
		for mp: AudioStreamPlayer in _music_players:
			mp.stop()
			mp.volume_db = MUSIC_SILENT_DB
		return

	var any_playing := false
	for mp: AudioStreamPlayer in _music_players:
		if mp.playing:
			any_playing = true
			break
	if not any_playing:
		return

	_music_tween = create_tween()
	_music_tween.set_pause_mode(Tween.TWEEN_PAUSE_STOP)
	_music_tween.set_parallel(true)
	for mp: AudioStreamPlayer in _music_players:
		if mp.playing:
			_music_tween.tween_property(mp, "volume_db", MUSIC_SILENT_DB, fade_sec).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	_music_tween.chain().tween_callback(func() -> void:
		for mp: AudioStreamPlayer in _music_players:
			mp.stop()
			mp.volume_db = MUSIC_SILENT_DB
	)


## Detiene todos los SFX de combate en curso (útil al cambiar de escena).
func stop_combat_sfx() -> void:
	for p: AudioStreamPlayer in _sfx_pool:
		p.stop()
	for p2d: AudioStreamPlayer2D in _sfx_2d_pool:
		p2d.stop()
	_set_combat_duck(0.0)


func has_sfx(id: StringName) -> bool:
	return SFX_TABLE.has(_resolve_sfx_id(id))


func has_music(id: StringName) -> bool:
	return MUSIC_TABLE.has(id)


func get_current_music() -> StringName:
	return _current_music_id


# ---------------------------------------------------------------------------
# Internos
# ---------------------------------------------------------------------------

func _resolve_sfx_id(id: StringName) -> StringName:
	return SFX_ALIASES.get(id, id)


func _can_trigger(id: StringName, entry: Dictionary) -> bool:
	var now: int = Time.get_ticks_msec()
	var min_ms: int = int(entry.get("min_ms", 30))
	if min_ms > 0 and _last_play_ms.has(id):
		if now - int(_last_play_ms[id]) < min_ms:
			return false

	var max_voices: int = int(entry.get("max_voices", 4))
	if max_voices > 0 and _count_active_voices(id) >= max_voices:
		return false
	return true


func _count_active_voices(id: StringName) -> int:
	var count: int = 0
	for p: AudioStreamPlayer in _ui_pool:
		if p.playing and p.get_meta(&"_sfx_id", &"") == id:
			count += 1
	for p: AudioStreamPlayer in _sfx_pool:
		if p.playing and p.get_meta(&"_sfx_id", &"") == id:
			count += 1
	for p2d: AudioStreamPlayer2D in _sfx_2d_pool:
		if p2d.playing and p2d.get_meta(&"_sfx_id", &"") == id:
			count += 1
	return count


func _acquire_ui_player() -> AudioStreamPlayer:
	var oldest: AudioStreamPlayer = null
	var oldest_ms: int = 9223372036854775807
	for p: AudioStreamPlayer in _ui_pool:
		if not p.playing:
			return p
		var started: int = int(p.get_meta(&"_started_ms", 0))
		if started < oldest_ms:
			oldest_ms = started
			oldest = p
	return oldest


func _combat_voice_at(slot: int) -> Node:
	if _sfx_pool[slot].playing:
		return _sfx_pool[slot]
	if _sfx_2d_pool[slot].playing:
		return _sfx_2d_pool[slot]
	return null


func _reserve_combat_slot(entry: Dictionary) -> int:
	var free_slot := -1
	var active := 0
	var victim := -1
	var lowest := int(entry.get("priority", 1))
	var oldest := 0
	for i in range(MAX_COMBAT_VOICES):
		var voice := _combat_voice_at(i)
		if voice == null:
			free_slot = i
			continue
		active += 1
		var playing_entry: Dictionary = SFX_TABLE[voice.get_meta(&"_sfx_id")]
		var priority := int(playing_entry.get("priority", 1))
		var started := int(voice.get_meta(&"_started_ms"))
		# A igualdad con el sonido entrante, se deja terminar el que ya suena.
		if priority < lowest or (victim >= 0 and priority == lowest and started < oldest):
			victim = i
			lowest = priority
			oldest = started

	if free_slot >= 0:
		# Ataque inmediato incluso si varias unidades disparan en el mismo fotograma.
		_set_combat_duck(minf(_combat_duck_db, _duck_target(active + 1)))
		return free_slot
	if victim >= 0:
		_sfx_pool[victim].stop()
		_sfx_2d_pool[victim].stop()
	return victim


func _duck_target(voices: int) -> float:
	return -DUCK_PER_VOICE_DB * maxi(voices - 2, 0)


func _set_combat_duck(db: float) -> void:
	if _combat_duck_db == db:
		return
	_combat_duck_db = db
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index(BUS_COMBAT), db)


func _process(delta: float) -> void:
	# La recuperación gradual evita oscilaciones de volumen entre ráfagas.
	if _combat_duck_db == 0.0 or get_tree().paused:
		return
	var active := 0
	for i in range(MAX_COMBAT_VOICES):
		if _combat_voice_at(i) != null:
			active += 1
	_set_combat_duck(move_toward(_combat_duck_db, _duck_target(active), DUCK_RELEASE_DB_SEC * delta))


## Un efecto puede tener una sola variante. También se recuerda la ausencia
## de archivos para no consultar el disco ni consumir azar en cada disparo.
func _available_files(id: StringName) -> Array[String]:
	if not _variants.has(id):
		var paths: Array[String] = []
		for file: String in SFX_TABLE[id]["files"]:
			var path := SFX_DIR + file
			if ResourceLoader.exists(path):
				paths.append(path)
		_variants[id] = paths
	return _variants[id]


func _pick_stream(id: StringName) -> AudioStream:
	var files: Array[String] = _variants[id]
	var idx: int = 0
	if files.size() > 1:
		var prev: int = int(_last_variant.get(id, -1))
		idx = randi() % files.size()
		if idx == prev:
			idx = (idx + 1 + (randi() % (files.size() - 1))) % files.size()
		_last_variant[id] = idx
	return _load_stream(files[idx])


func _load_stream(path: String) -> AudioStream:
	if not _stream_cache.has(path):
		_stream_cache[path] = ResourceLoader.load(path) as AudioStream if ResourceLoader.exists(path) else null
	return _stream_cache[path] as AudioStream


func _set_loop(stream: AudioStream, enabled: bool) -> void:
	if stream is AudioStreamOggVorbis:
		(stream as AudioStreamOggVorbis).loop = enabled
	elif stream is AudioStreamWAV:
		(stream as AudioStreamWAV).loop_mode = AudioStreamWAV.LOOP_FORWARD if enabled else AudioStreamWAV.LOOP_DISABLED
	elif stream is AudioStreamMP3:
		(stream as AudioStreamMP3).loop = enabled


func _random_pitch(pitch_var: float) -> float:
	if pitch_var <= 0.0:
		return 1.0
	var spread := minf(pitch_var, 0.035)
	return 1.0 + randf_range(-spread, spread)


func _kill_music_tween() -> void:
	if _music_tween != null and _music_tween.is_valid():
		_music_tween.kill()
	_music_tween = null
