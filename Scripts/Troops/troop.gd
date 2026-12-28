extends CharacterBody2D
## Tropa en el tablero. Todo sale de su TroopCard (SPEC v2): las estadísticas se calculan con
## TroopStats.compute(card) y los efectos especiales los gestiona Effects (Scripts/Systems/effects.gd).

signal died(troop: CharacterBody2D)

const GroundShadow = preload("res://Scripts/Troops/ground_shadow.gd")
const BULLET_SCENE = preload("res://Scenes/Battle/bullet.tscn")
const DEFAULT_TEXTURE = preload("res://Assets/Sprites/sprite-personaje-basico.png")
const SPRITE_HEIGHT := DeploymentGrid.FIGURE_HEIGHT
const BOSS_SCALE := 1.5       ## Tamaño dibujado del jefe
const BOSS_BODY := 1.8        ## Cuerpo del jefe (colisión y contacto): no depende del dibujo
const BODY_RADIUS := 12.0 # cápsula de troop.tscn: radio y mitad del tramo recto
const BODY_HALF := 8.0
const MISS_TEXT_COOLDOWN := 0.45
const POISON_TICK := 0.5
const CAMO_ALPHA := 0.4
const PLAYER_TINT := Color.WHITE
const POISON_TINT := Color(0.5, 0.95, 0.25)   # verde enfermizo
const POISON_TEXT_CD := 2.0   # el aviso "🧪 Envenenado" no se repite más a menudo
const THRALL_TINT := Color(0.78, 0.62, 1.0)  # resucitado por Deuda de sangre
const SLOWED_TINT := Color(0.5, 0.82, 1.0)     # frenado por Tiempo bala
const DECOY_TINT := Color(0.95, 0.82, 0.55)  # señuelo (muñeco de paja)
const DECOY_ALPHA := 0.72                    # el señuelo se ve algo traslúcido: se puede pasar a través de él
const GHOST_ALPHA := 0.12                    # Paso fantasma
const UNSEEN_ALPHA := 0.68                   # Infiltrado al que aún no han visto
const RALLY_COLOR := Color(1.0, 0.45, 0.3, 0.75) # vida que puede recuperar con Ojo por ojo
const RALLY_COLOR_ENEMY := Color(1.0, 0.86, 0.6, 0.8) # claro: sobre la barra roja el otro parecía vida normal


enum Team { PLAYER, ENEMY }

@export var team: Team = Team.PLAYER:
	set(value):
		team = value
		if is_node_ready():
			update_visuals()
			update_health_bar()

## Estado persistente de la tropa. Se asigna con setup(card).
var card: TroopCard = null
## Estadísticas finales (TroopStats.compute). Se recalculan en refresh_from_card().
var stats: Dictionary = {}
var effects: Effects = null
var guard_bond: GuardBond = null   ## lazo de Carne de cañón, si esta tropa es la protegida

var health: float = 100.0
var target: Node2D = null
var attack_cooldown: float = 0.0
const DAMAGE_TEXT_INTERVAL := 0.22
var _dmg_pending: float = 0.0
var last_damage: float = 0.0 # último golpe recibido (diagnóstico y pruebas)
var _dmg_text_t: float = 0.0
var stray_hits: int = 0      # balas desviadas que acabaron dando a un enemigo
var friendly_hits: int = 0   # balas desviadas que dieron a un compañero (fuego amigo)
var ammo: int = 0
var reloading: bool = false
var _reload_duration := 1.0
var _restart_reload := false
var _standing_up := 0.0
var reload_left: float = 0.0

# --- v7.3: varias armas en combate ---
# Todas las armas del arsenal van equipadas. La tropa usa la PRINCIPAL (card.equipped_weapon).
# Si se le vacía el cargador BAJO FUEGO y otra arma tiene balas y alcanza al objetivo, cambia a esa en
# vez de recargar. Cuando pasa el peligro (o la de reserva también se vacía) vuelve a la principal y la recarga.
const WEAPON_SWAP_TIME := TroopRig.SWAP_TIME     # s sin disparar al cambiar de arma
const UNDER_FIRE_WINDOW := 2.5     # s desde el último disparo recibido para estar "bajo fuego"
const CALM_RETURN_TIME := 3.0      # s sin recibir disparos para volver a la principal
const MIN_RELOAD_TO_CANCEL := 0.6  # si la recarga de la principal acaba en menos, no se interrumpe
## Índice (en card.weapons) del arma que está usando ahora.
var active_weapon: int = 0
## Balas que quedan en cada arma (índice → balas). La activa se lleva en `ammo`.
var weapon_ammo: Dictionary = {}
var _weapon_stats: Dictionary = {}  # índice → TroopStats.compute(card, arma)
var weapon_swaps: int = 0           # cambios de arma en este combate (estadísticas y pruebas)
var since_hit: float = 999.0        # s desde el último disparo recibido
var _calm_check_t: float = 0.0
var statuses: Dictionary = {}   # "poison": {pool, left, tick}
var buffs: Dictionary = {}      # clave -> {stat, value, left}
var camo_left: float = 0.0      # >0 = camuflada: los enemigos no la eligen como objetivo
var still_time: float = 0.0     # segundos sin moverse (guardia del Vigía)
var minimoto: Node2D
var chose_bike := false
var is_battle_started: bool = false
var is_dead: bool = false
var celebrating := false:
	set(value):
		celebrating = value
		if value and minimoto:
			minimoto.finish(false)
		_hide_front_marks()
		if value and rig:
			if _lying_tween and _lying_tween.is_valid():
				_lying_tween.kill()
			_clear_blast()
			rig.rotation = 0.0
			rig.position.y = 0.0
			if team == Team.PLAYER:
				rig.scale.x = absf(rig.scale.x)
			rig.reset_physics_interpolation()
var lethal_received := 0

## Pruebas: -1 = azar, 0 = siempre falla, 1 = siempre acierta. Igual para la esquiva.
var force_hit: int = -1
var force_hit_pattern: Array = []   # pruebas: acierto/fallo por perdigón (true/false), tiene prioridad
var force_lethal: int = -1 # pruebas: 1 = el próximo disparo es letal, 0 = nunca, -1 = azar
var lethals: int = 0
var force_dodge: int = -1
## false = no busca objetivo, no se mueve ni dispara (maniquí de pruebas); sigue recibiendo daño y efectos.
var ai_enabled: bool = true

## Contadores (estadísticas del combate y pruebas)
var shots_fired: int = 0
var pellets_fired: int = 0
var hits: int = 0
var misses: int = 0
var reloads: int = 0
var dodges: int = 0
var kills: int = 0
var poison_damage_taken: float = 0.0
var grenades_thrown: int = 0

## Nivel (compatibilidad: sale del card)
var level: int:
	get:
		return card.level if card else 1

@onready var _name_label: Label = get_node_or_null("NameLabel")
@onready var _health_bar: ProgressBar = get_node_or_null("HealthBar")
@onready var _reload_bar: ProgressBar = get_node_or_null("ReloadBar")
var _hover_timer: float = 0.0
var is_dragging: bool = false
@warning_ignore("unused_private_class_variable")
var _press_position: Vector2 = Vector2.ZERO
@warning_ignore("unused_private_class_variable")
var _drag_origin: Vector2 = Vector2.ZERO
@warning_ignore("unused_private_class_variable")
var _grab_radius: float = 40.0
var _miss_text_cd: float = 0.0
var _sprite_height: float = SPRITE_HEIGHT
var _hurt_flash: float = 0.0
## Esqueleto de la tropa. Un sprite externo explícito conserva la ruta de imagen fija.
var rig: TroopRig = null
var _throw_left: float = 0.0   # s que le quedan al lanzamiento de granada

# --- Habilidades generales (2026-10-10, ver Scripts/Systems/skill_effects.gd) ---
var last_attacker: Node = null   # quién le hizo el último daño (Venganza, Ni muerto me ganas, Deuda de sangre)
var stun_left: float = 0.0       # en el suelo (Cable trampa): ni se mueve ni dispara
var downed_left: float = 0.0     # recién derribado: las balas que recibe pueden ser letales
var downed_lethal: float = 0.0
var root_left: float = 0.0       # clavado en un cepo: no se mueve, pero dispara
var feign_left: float = 0.0      # haciéndose el muerto: nadie le apunta
var panic_left: float = 0.0      # Pánico útil: corre en zigzag disparando
var _panic_dir: Vector2 = Vector2.ZERO
var _panic_t: float = 0.0
var steal_left: float = 0.0      # Robo de cargador: corre hacia un cuerpo
var _steal_pos: Vector2 = Vector2.ZERO
var _steal_ammo: int = 0
var doom_left: float = 0.0       # condenado por «Ni muerto me ganas»
var _doom_boss_pct: float = 0.5
var summon_left: float = 0.0     # resucitado por Deuda de sangre: segundos que le quedan
var _reload_ammo: int = -1       # balas que mete la recarga en curso (-1 = cargador completo)
var _overkill: float = 0.0       # daño sobrante del golpe que lo mató
var _lying: bool = false
var _shot_extra: Dictionary = {} # extras del disparo en curso (Gatillo del destino…)
var shield: float = 0.0          # escudo que se gasta antes que la vida (Segunda piel y especialidades)

# --- Especialidades (ver Scripts/Systems/specialty_effects.gd) ---
const SHIELD_CAP := 0.25         # el escudo que dan las especialidades no pasa de esta parte de la vida
const PIN_IMMUNITY := 3.0        # s sin poder volver a quedar clavado o tumbado tras un cepo o un cable
var unseen_left: float = 0.0     # Infiltrado: nadie le apunta mientras haya otro compañero al que mirar
var cover_holds := false         # Infiltrado IV: tardan en verlo aunque ya esté atacando
var weaken_pts: float = 0.0      # Soldado II: puntos de daño que pierde mientras siga suprimido
var guard_left: float = 0.0      # Doctor IV: recién rescatado, los impactos le quitan menos
var guard_mult: float = 1.0
var exposed_left: float = 0.0    # Saboteador I: recibe más daño
var exposed_bonus: float = 0.0
var sabotage: Dictionary = {}    # sabotaje preparado: salta con su primer ataque
var was_sabotaged := false
var sabotage_left: float = 0.0   # chispas en el arma
var _jam: Dictionary = {}        # Saboteador IV: su primera recarga tarda más
var _pin_immune: float = 0.0

## Munición al empezar el combate: no siempre se sale con el cargador lleno. START_FULL_CHANCE de
## salir a tope; si no, una fracción al azar sesgada hacia arriba (raíz de un número al azar):
## lo normal es salir con bastantes balas, a veces con medio cargador y alguna vez con 1.
const START_FULL_CHANCE := 0.4
const START_AMMO_CURVE := 0.5


var _drag_helper: TroopDrag
var _overlay_helper: TroopOverlay


func _drag_component() -> TroopDrag:
	if _drag_helper == null:
		_drag_helper = TroopDrag.new(self)
	return _drag_helper


func _overlay_component() -> TroopOverlay:
	if _overlay_helper == null:
		_overlay_helper = TroopOverlay.new(self)
	return _overlay_helper


## En el grupo "troops" ANTES de _ready: la señal node_added (que la batalla usa para conectar
## `died`) llega antes de _ready, y una tropa desplegada desde la reserva se quedaba sin conectar.
func _enter_tree() -> void:
	if not is_dead:
		add_to_group("troops")


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS # marcas de habilidad
	_drag_component()
	_overlay_component()
	if card == null:
		card = UnitFactory.make_recruit() # respaldo: una tropa nunca se queda sin card
	var bus = get_node_or_null("/root/EventBus")
	if bus:
		bus.battle_fight_started.connect(_on_battle_fight_started)
		bus.roster_changed.connect(_on_roster_changed)
		bus.troop_leveled.connect(_on_troop_leveled)
	_style_bars()
	refresh_from_card()
	if team == Team.PLAYER:
		call_deferred("_snap_to_grid")


## Balas con las que entra al combate cada arma (ver START_FULL_CHANCE).
func _roll_start_ammo() -> void:
	for i in _weapon_stats:
		var mag: int = int(_weapon_stats[i].magazine)
		if mag <= 1 or randf() < START_FULL_CHANCE:
			continue
		weapon_ammo[i] = clampi(ceili(mag * pow(randf(), START_AMMO_CURVE)), 1, mag)
	if int(stats.magazine) > 0:
		ammo = int(weapon_ammo.get(active_weapon, ammo))
	_update_reload_bar()


## Configura la tropa con su card (llamar antes o después de añadirla al árbol).
func setup(new_card: TroopCard) -> void:
	card = new_card
	refresh_from_card()


## Alto del dibujo: el jefe es mayor y, en el campo de batalla, quien está más lejos se ve más pequeño.
func _figure_height() -> float:
	var depth := 1.0
	if is_inside_tree() and get_tree().get_first_node_in_group("deployment_grid"):
		depth = DeploymentGrid.figure_scale(global_position.y)
	return SPRITE_HEIGHT * (BOSS_SCALE if card and card.is_boss else 1.0) * depth


## Ajusta el dibujo al moverse hacia el fondo o hacia quien mira. No toca colisión, alcance ni velocidad.
func _fit_depth() -> void:
	var height := _figure_height()
	if absf(height - _sprite_height) < 0.25:
		return
	_sprite_height = height
	var image: Sprite2D = get_node_or_null("Sprite2D")
	if rig:
		rig.set_height(height)
	elif image and image.texture:
		image.scale = Vector2.ONE * height / image.texture.get_height()
	_layout_overlays()
	queue_redraw()


## Recalcula estadísticas, etiqueta, sprite y barras. Fuera de combate deja la vida al máximo.
func refresh_from_card() -> void:
	if card == null:
		return
	_compute_weapon_stats()
	_sprite_height = _figure_height()
	queue_redraw()
	if not is_battle_started:
		active_weapon = primary_weapon_index()
		stats = _stats_for(active_weapon)
		health = get_max_health()
		weapon_ammo.clear()
		for i in _weapon_stats:
			weapon_ammo[i] = int(_weapon_stats[i].magazine)
		ammo = int(stats.magazine)
		reloading = false
		_restart_reload = false
		reload_left = 0.0
		weapon_swaps = 0
		since_hit = 999.0
	else:
		if not _weapon_stats.has(active_weapon):
			active_weapon = primary_weapon_index()
		stats = _stats_for(active_weapon)
		ammo = mini(ammo, int(stats.magazine)) if int(stats.magazine) > 0 else 0
		health = minf(health, get_max_health())
	_apply_sprite()
	if deployment_entry: # le han cambiado el arma mientras entraba
		deployment_entry.a.set_weapon(get_active_weapon())
	_update_name_label()
	update_health_bar()
	_update_reload_bar()
	update_visuals()


## Estadísticas de cada arma del arsenal (todas equipadas).
func _compute_weapon_stats() -> void:
	_weapon_stats.clear()
	if card.weapons.is_empty():
		_weapon_stats[0] = TroopStats.compute(card)
		return
	for i in card.weapons.size():
		if card.weapons[i] != null:
			_weapon_stats[i] = TroopStats.compute(card, card.weapons[i])
	if _weapon_stats.is_empty():
		_weapon_stats[0] = TroopStats.compute(card)


func _stats_for(i: int) -> Dictionary:
	return _weapon_stats.get(i, _weapon_stats.values()[0])


## Arma principal (la que el jugador marcó en el arsenal).
func primary_weapon_index() -> int:
	if card == null or card.weapons.is_empty():
		return 0
	var i := clampi(card.equipped_weapon, 0, card.weapons.size() - 1)
	return i if _weapon_stats.has(i) else int(_weapon_stats.keys()[0])


## Arma que está usando ahora mismo.
func get_active_weapon() -> WeaponData:
	return stats.get("weapon") as WeaponData


## ¿Le están disparando? (le han dado o esquivado hace poco, o un enemigo le apunta y le alcanza)
func is_under_fire() -> bool:
	return since_hit <= UNDER_FIRE_WINDOW or _is_targeted()


func _is_targeted() -> bool:
	for t in TroopRegistry.troops(get_tree()):
		if t == self or not is_instance_valid(t) or t.is_dead or t.team == team or t.get("target") != self:
			continue
		if t.global_position.distance_to(global_position) <= float(t.get_attack_range()) + t._body_reach(self) + 10.0:
			return true
	return false


## Cambia a otra arma con balas que alcance al objetivo (la de más DPS). false si no hay ninguna.
func try_swap_weapon() -> bool:
	if _weapon_stats.size() < 2:
		return false
	var dist: float = global_position.distance_to(target.global_position) if _is_valid_target(target) else -1.0
	var best := -1
	var best_dps := -1.0
	for i in _weapon_stats:
		if i == active_weapon:
			continue
		var st: Dictionary = _weapon_stats[i]
		if int(st.magazine) > 0 and int(weapon_ammo.get(i, 0)) <= 0:
			continue
		var body := _body_reach(target, float(st.attack_range) <= 60.0) if dist >= 0.0 else 0.0
		if dist >= 0.0 and (dist > float(st.attack_range) + get_buff_total("range") + body or dist < float(st.min_range)):
			continue
		if float(st.dps) > best_dps:
			best_dps = float(st.dps)
			best = i
	if best < 0:
		return false
	set_active_weapon(best)
	return true


## Pone en la mano el arma `i` (guarda las balas de la anterior). Tarda WEAPON_SWAP_TIME en disparar.
func set_active_weapon(i: int, announce: bool = true) -> void:
	if not _weapon_stats.has(i) or i == active_weapon:
		return
	weapon_ammo[active_weapon] = ammo
	active_weapon = i
	stats = _weapon_stats[i]
	ammo = int(weapon_ammo.get(i, int(stats.magazine)))
	reloading = false
	_restart_reload = false
	reload_left = 0.0
	attack_cooldown = maxf(attack_cooldown, WEAPON_SWAP_TIME * (0.7 if effects and effects.has("manos_rapidas") else 1.0))
	weapon_swaps += 1
	if rig:
		rig.swap_weapon(stats.weapon)
	if _can_play_combat_sfx():
		Audio.sfx_at(&"weapon_swap", global_position, _team_sfx_db())
	if announce and is_inside_tree():
		var w: WeaponData = stats.weapon
		show_text("🔄 %s" % w.display_name, Color(0.75, 0.9, 1.0), 12, -12.0)
	_update_name_label()
	_update_reload_bar()


## Cargador vacío: cambia de arma si le disparan y tiene otra con balas; si no, recarga
## (si iba con la de reserva, vuelve antes a la principal para recargar esa).
func _on_magazine_empty() -> void:
	if effects:
		effects.sk.on_magazine_empty()
	if _weapon_stats.size() > 1 and is_under_fire() and try_swap_weapon():
		return
	var prim := primary_weapon_index()
	if active_weapon != prim:
		set_active_weapon(prim)
		if int(stats.magazine) <= 0 or ammo > 0:
			return
	_start_reload()


## Pasado el peligro, vuelve a la principal (y la recarga si está vacía).
func _tick_weapon_return(delta: float) -> void:
	since_hit += delta
	if active_weapon == primary_weapon_index() or reloading or _restart_reload:
		return
	_calm_check_t -= delta
	if _calm_check_t > 0.0:
		return
	_calm_check_t = 0.5
	if since_hit > CALM_RETURN_TIME and not _is_targeted():
		set_active_weapon(primary_weapon_index())
		if int(stats.magazine) > 0 and ammo <= 0:
			_start_reload()


## Le disparan mientras recarga la principal: si otra arma tiene balas, la saca en vez de esperar.
func _on_shot_at() -> void:
	since_hit = 0.0
	if not is_battle_started or is_dead or not reloading or reload_left < MIN_RELOAD_TO_CANCEL:
		return
	if ammo <= 0 and try_swap_weapon():
		reloads = maxi(0, reloads - 1) # la recarga no llegó a hacerse


func _on_roster_changed() -> void:
	if not is_battle_started and not is_dead:
		refresh_from_card()


func _on_troop_leveled(leveled: TroopCard) -> void:
	if not is_battle_started and not is_dead and leveled == card:
		refresh_from_card()


var deployment_entry: Node2D

## Entra corriendo (o en paracaídas) hasta su casilla. Solo al confirmar el combate.
func play_deployment() -> void:
	cancel_deployment()
	if not rig or not card or is_battle_started:
		return
	deployment_entry = preload("res://Scripts/Troops/deployment_entry.gd").new()
	add_child(deployment_entry)
	deployment_entry.setup(self)
	rig.hide()
	queue_redraw()


func cancel_deployment() -> void:
	if deployment_entry:
		deployment_entry.hide()
		deployment_entry.queue_free()
		deployment_entry = null
		queue_redraw()
		if rig:
			rig.show()


func _on_battle_fight_started() -> void:
	cancel_deployment()
	if is_battle_started or has_meta("is_drag_preview"):
		return
	is_dragging = false
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_INHERIT
	reset_physics_interpolation()
	refresh_from_card() # vida al máximo y cargador lleno
	_roll_start_ammo()
	is_battle_started = true
	home_y = global_position.y
	_entry_delay = 0.035 + fposmod(home_y * 0.017 + global_position.x * 0.007, 0.24)
	_field = Rect2()
	effects = Effects.new(self)
	if effects.has("trinchera") and not has_node("Sandbags"):
		_add_in_front(SandbagWall.new(self))
	if minimoto:
		minimoto.launch()
	effects.on_fight_start()


# ================================================================ arrastre / cuadrícula / clic

@warning_ignore("unused_private_class_variable")
var _moving_unit := false


func begin_board_drag(pos: Vector2, from_card := false) -> void:
	_drag_component().begin_board_drag(pos, from_card)


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_WINDOW_FOCUS_OUT and is_dragging:
		_cancel_board_drag()


func _cancel_board_drag() -> void:
	_drag_component()._cancel_board_drag()


func _input(event: InputEvent) -> void:
	_drag_component()._input(event)


func _get_grid() -> Node:
	return _drag_component()._get_grid()


func _is_over_return_zone(screen_pos: Vector2) -> bool:
	return _drag_component()._is_over_return_zone(screen_pos)


## Al soltar tras un arrastre: casilla más cercana; si está ocupada, las dos tropas intercambian sitio.
func _place_on_grid() -> void:
	_drag_component()._place_on_grid()


## Ajuste inicial a la cuadrícula: casilla libre más cercana (nunca una ocupada).
func _snap_to_grid() -> void:
	_drag_component()._snap_to_grid()


# ================================================================ aspecto

func _apply_sprite() -> void:
	var sprite: Sprite2D = get_node_or_null("Sprite2D")
	if not sprite:
		return
	var tex: Texture2D = card.specialty.texture if card and card.specialty and card.specialty.texture else DEFAULT_TEXTURE
	sprite.texture = tex
	if has_custom_sprite():
		if rig:
			rig.queue_free()
			rig = null
		sprite.visible = true
	else:
		sprite.visible = false
		if rig == null:
			rig = TroopRig.new()
			rig.name = "Rig"
			rig.part_dropped.connect(_on_part_dropped)
			add_child(rig)
			move_child(rig, sprite.get_index() + 1)
		rig.configure(_sprite_height, team == Team.ENEMY, card != null and card.is_boss,
			_appearance_id(), card.specialty.id if card and card.specialty else "", card != null and card.is_female)
		rig.set_equipment(card)
		rig.set_weapon(get_active_weapon() if not stats.is_empty() else card.get_weapon())
		if not is_battle_started:
			# La previsualización de arrastre se congela antes del primer tick.
			rig.animate(0.0, false, 0.0, false)
	if tex:
		var factor: float = _sprite_height / float(tex.get_height())
		sprite.scale = Vector2(factor, factor)
	var shape: CollisionShape2D = get_node_or_null("CollisionShape2D")
	if shape:
		shape.scale = Vector2.ONE * (BOSS_BODY if card and card.is_boss else 1.0)
	_layout_overlays()


func has_custom_sprite() -> bool:
	return card != null and card.specialty != null and card.specialty.texture != null


## Distancia del centro al borde superior de las barras (para colocar textos encima).
func overlay_top() -> float:
	return _sprite_height * 0.5 + 10.0


var _bar_lift := 0.0

func _layout_overlays() -> void:
	_overlay_component()._layout_overlays()


## Etiqueta en dos líneas cortas, dentro de la casilla: "Nombre" / "Nv.X 🔫".
func _update_name_label() -> void:
	_overlay_component()._update_name_label()


## Nombre y nivel: siempre visibles en la fase de planificación; en combate, solo con el ratón encima.
func _update_hover_label() -> void:
	_overlay_component()._update_hover_label()


@warning_ignore("unused_private_class_variable")
var _ammo_fill: StyleBoxFlat


func _style_bars() -> void:
	_overlay_component()._style_bars()


func _appearance_id() -> int:
	return card.appearance_id() if card else 0


## Tinte del equipo + veneno (verde) + camuflaje (semitransparente) + destello al recibir daño.
func update_visuals() -> void:
	var sprite: Sprite2D = get_node_or_null("Sprite2D")
	if not sprite:
		return
	var col: Color = PLAYER_TINT
	if has_meta("thrall_binder"):
		col = THRALL_TINT
	elif has_meta("decoy_hits"):
		col = DECOY_TINT
	if statuses.has("poison"):
		col = col.lerp(POISON_TINT, 0.65)
	if effects and effects.tactics.slow_left > 0.0:
		col = col.lerp(SLOWED_TINT, 0.6)
	if _hurt_flash > 0.0:
		col = col.lerp(Color(1.6, 1.6, 1.6), 0.5)
	sprite.modulate = col
	sprite.flip_h = team == Team.ENEMY
	if rig:
		rig.modulate = Color(col.r, col.g, col.b, rig.modulate.a)
		rig.configure(_sprite_height, team == Team.ENEMY, card != null and card.is_boss,
			_appearance_id(), card.specialty.id if card and card.specialty else "", card != null and card.is_female)
	set_figure_opacity(_base_alpha())


## Vainas, cartuchos y cargadores que suelta al disparar y recargar. Camuflada no deja rastro.
func _on_part_dropped(part: Dictionary) -> void:
	if is_battle_started and not is_dead and camo_left <= 0.0:
		SpentParts.of(_fx_parent()).drop(part, global_position.y + _sprite_height * 0.44)


func set_figure_opacity(alpha: float) -> void:
	if rig:
		rig.set_opacity(alpha)
	else:
		modulate.a = alpha


## Funde la tropa entera, con sus sombras y rótulos. Usar `modulate.a` haría translúcida cada pieza por
## separado y se vería la cabeza bajo el pelo.
func fade_to(alpha: float) -> void:
	self_modulate.a = alpha
	for child in get_children():
		if child == rig:
			set_figure_opacity(alpha * _base_alpha())
			rig.fade_shadows(alpha)
		elif child is CanvasItem:
			child.modulate.a = alpha


## Opacidad normal de la tropa: camuflada, o señuelo traslúcido que no estorba el paso.
func _base_alpha() -> float:
	if camo_left > 0.0:
		return GHOST_ALPHA if has_meta("ghosting") else CAMO_ALPHA
	if unseen_left > 0.0:
		return UNSEEN_ALPHA
	return DECOY_ALPHA if has_meta("decoy_hits") else 1.0


func update_health_bar() -> void:
	_overlay_component().update_health_bar()


func _show_ammo(mag: int, hover: bool) -> bool:
	return _overlay_component()._show_ammo(mag, hover)


## Munición y progreso de recarga.
## (se pone roja con pocas) y, mientras recarga, el progreso de la recarga en naranja.
func _update_reload_bar() -> void:
	_overlay_component()._update_reload_bar()


func _fx_parent() -> Node:
	var p := get_parent()
	return p if p else get_tree().current_scene


func _can_play_combat_sfx() -> bool:
	return is_battle_started and not has_meta("silent") and is_inside_tree()


func _team_sfx_db() -> float:
	return -3.5 if team == Team.ENEMY else 0.0


func show_text(txt: String, color: Color, size: int = 13, offset_y: float = 0.0) -> void:
	var pos := global_position + Vector2(0, -overlay_top() - 34.0 + offset_y)
	pos.y = maxf(pos.y, 12.0)
	CombatFX.text(_fx_parent(), pos, txt, color, size)


func show_heal_text(amount: float) -> void:
	show_text("+%d" % roundi(amount), Color(0.45, 1.0, 0.45), 13)


# ================================================================ getters (IA, estados y UI)

func get_max_health() -> float:
	return float(stats.get("max_health", 100.0))

func get_attack_range() -> float:
	return float(stats.get("attack_range", 150.0)) + (0.0 if is_melee() else get_buff_total("range"))

func get_move_speed() -> float:
	return float(stats.get("move_speed", 90.0))

## Cadencia actual (con los buffs temporales de venganza, oficial, adrenalina...).
func get_fire_rate() -> float:
	# Los buffs de cadencia van en puntos (+15 → dispara 115/100); suprimido pierde SUPPRESS_FIRE_RATE puntos
	var pts: float = TroopStats.PTS + get_buff_total("fire_rate") - (SUPPRESS_FIRE_RATE if suppressed_left > 0.0 else 0.0)
	return float(stats.get("fire_rate", 1.0)) * maxf(0.2, pts / TroopStats.PTS) * _pace(false)

## Suma de los buffs temporales activos de una estadística (p. ej. "reload" del Municionero, en s).
func get_buff_total(stat: String) -> float:
	var total := 0.0
	for k in buffs:
		if buffs[k].stat == stat:
			total += float(buffs[k].value)
	return total


## Daño de un impacto (arma × multiplicador de Daño).
func get_damage() -> float:
	return float(stats.get("hit_damage", 10.0))


## Probabilidad de acertar a una distancia. Cada arma tiene una distancia óptima:
##  - más lejos, la precisión cae (accuracy_falloff por cada 100 px);
##  - más cerca, sube hasta +close_bonus a quemarropa (pistola, escopeta, fusil…). El rifle de francotirador
##    tiene close_bonus negativo: con la mira telescópica es torpe contra un enemigo encima.
static func hit_chance_for(s: Dictionary, dist: float, bonus: float = 0.0) -> float:
	var opt: float = maxf(1.0, float(s.optimal_range))
	var p: float = float(s.accuracy) + bonus
	if dist < opt:
		p += float(s.get("close_bonus", 0.0)) * (1.0 - dist / opt)
	else:
		p -= float(s.accuracy_falloff) * (dist - opt) / 100.0
	return clampf(p, TroopStats.MIN_ACCURACY, TroopStats.MAX_ACCURACY)


func hit_chance(dist: float, bonus: float = 0.0) -> float:
	return hit_chance_for(stats, dist, bonus)


# ================================================================ combate

func _physics_process(delta: float) -> void:
	# Al cambiar de escena la tropa puede recibir un último tick ya fuera del árbol (sin espacio de física)
	if not is_inside_tree():
		return
	_hover_timer -= delta
	if _hover_timer <= 0.0:
		_hover_timer = 0.1
		_update_hover_label()
	_advance_blast(delta)
	if not is_dead:
		_fit_depth()
	if rig and not is_dead:
		if is_battle_started and _is_valid_target(target):
			var offset_x: float = target.global_position.x - global_position.x
			if absf(offset_x) > 24.0 and _blast_time <= 0.0 and not _lying and offset_x * rig.scale.x < 0:
				rig.scale.x = -rig.scale.x
				rig.reset_physics_interpolation()
			rig.aim_at(target.global_position)
		else:
			rig.clear_aim()
		# Un impacto leve inclina la figura completa sin soltar el cargador.
		# Si se interrumpe el avance a media recarga, mantener esa pose.
		var loading := reloading and not _reload_blocked() and (not is_moving or reload_left < _reload_duration)
		var sliding: bool = statuses.has("terrain") and statuses.terrain.biome in ["nieve", "vacio"]
		rig.animate(delta, is_battle_started and is_moving and not sliding, velocity.length(), loading,
				clampf(1.0-reload_left/_reload_duration,0.0,1.0), velocity.x * rig.scale.x < 0 and absf(velocity.x) > absf(velocity.y) * .4)
		var lift := maxf(rig.reload_lift(), _air_height)
		if not is_equal_approx(lift, _bar_lift):
			for overlay in [_health_bar, _reload_bar, _name_label]:
				if overlay:
					overlay.position.y += _bar_lift - lift
			_bar_lift = lift
		if _blast_fall and _blast_time > 0.0:
			rig.brace_for_blast(1.0 - _blast_time/_blast_duration, signf(_blast_vector.x))
	if not is_battle_started or is_dead:
		velocity = Vector2.ZERO
		return
	_miss_text_cd -= delta
	_dmg_text_t -= delta
	if _dmg_pending > 0.0 and _dmg_text_t <= 0.0:
		_flush_damage_text()
	if _hurt_flash > 0.0:
		_hurt_flash -= delta
		if _hurt_flash <= 0.0:
			update_visuals()
	_tick_buffs(delta)
	_tick_poison(delta)
	if is_dead:
		return
	_tick_skill_states(delta)
	if is_dead:
		return
	if camo_left > 0.0:
		camo_left -= delta
		if camo_left <= 0.0:
			update_visuals()
	if effects:
		effects.on_process(delta)
		if is_dead:
			return
	if _throw_left > 0.0:
		_throw_left -= delta
	_standing_up = maxf(0.0, _standing_up-delta)
	if _restart_reload and not _reload_blocked() and not is_throwing():
		# Conservar el coste y el cargador calculados por las habilidades una sola vez.
		_restart_reload = false
		reloading = true
		reload_left = _reload_duration
		_update_reload_bar()
	elif reloading and (not is_moving or _mobile_reload()) and not _reload_blocked():
		reload_left -= delta * (0.6 if is_moving else 1.0)
		if reload_left <= 0.0:
			reloading = false
			ammo = int(stats.magazine) if _reload_ammo < 0 else _reload_ammo
			_reload_ammo = -1
			weapon_ammo[active_weapon] = ammo
		_update_reload_bar()
	_tick_weapon_return(delta)
	if attack_cooldown > 0.0:
		attack_cooldown -= delta
	if not ai_enabled:
		velocity = Vector2.ZERO
		return
	if minimoto:
		minimoto.advance(delta)
		return
	_ai_step(delta)


# ================================================================ IA de movimiento (v4)
# Cada tropa:
#  - elige objetivo según la orden de su ficha y no
#    cambia de objetivo a cada fotograma;
#  - busca una distancia de combate propia de su arma (el cuchillo pega el cuerpo, la pistola y
#    la escopeta se acercan, el fusil se queda a media distancia, el francotirador y la bazuca
#    disparan desde lejos) y se aproxima en arco desde su carril, no en línea recta al centro;
#  - se separa de sus compañeros para no amontonarse;
#  - las armas ligeras disparan mientras avanzan (con menos precisión); las pesadas se paran.

const RETARGET_TIME := 0.35
const ORDER_REACH := 160.0        # margen sobre el enemigo más cercano para «fuertes» y «débiles»
const ORDER_KEEP := 0.2           # ventaja del objetivo actual con esas órdenes
const ORDER_KEEP_PX := 40.0       # la misma ventaja con «delante» y «atrás»
const TARGET_STICKINESS := 0.8    # el objetivo nuevo debe ser un 20 % "mejor" para cambiar
const PANIC_TURN := 9.0           # aceleración del pánico: gira rápido, pero sin tirones de un fotograma
const PANIC_EDGE := 26.0          # px del borde a los que da la vuelta
const LANE_HOLD := 0.46           # cuánto se aferra a su carril al acercarse (0 = va directo)
## Las figuras solo existen de perfil: con el rival encima o debajo, el arma no puede apuntarle. Cada tropa se
## coloca a un lado, a menos de este ángulo (rad) de la horizontal: arma blanca, ligera y pesada.
const SIDE_ON := [0.54, 0.56, 0.73]
const SIDE_ON_SLACK := Vector2(0.10, 0.30) # rad de más con los que deja de recolocarse y con los que empieza
const SIDE_STEP_TIME := 0.55      # s que puede dedicar a recolocarse, ya a tiro, por cada objetivo
const SIDE_STEP_REACH := 170.0    # más lejos los cuerpos no se tapan: sigue como siempre
const SEPARATION_RADIUS := 60.0
const SEPARATION_GAIN := 1.1
const MOVE_ACCURACY_PENALTY := 0.12
const SUPPRESS_ACCURACY := 0.15   # precisión que pierde una tropa suprimida (15 puntos)
const SUPPRESS_SPEED := 22.0      # puntos de movilidad que pierde
const SUPPRESS_FIRE_RATE := 20.0  # y puntos de cadencia
const SUPPRESS_TEXT_CD := 2.0     # el aviso "😰 Suprimido" no se repite más a menudo

var home_y: float = 0.0           # carril (y de su casilla al empezar el combate)
var is_moving: bool = false
var suppressed_left: float = 0.0  # >0 = suprimida (Soldado o balas aturdidoras): menos precisión, velocidad y cadencia
var marked_left: float = 0.0      # >0 = marcada por un radioperador (recibe más daño)
var marked_bonus: float = 0.0
var _entry_delay := 0.0
var _aim_delay := 0.0
var _closing := false
var _siding := false              # recolocándose a un lado del objetivo
var _side_left := 0.0
var _focus_id := 0
var _retarget_t: float = 0.0
static var _field: Rect2 = Rect2()


## Dirección hacia "su" retaguardia: los jugadores empiezan a la izquierda y los enemigos a la derecha.
func back_dir() -> float:
	return -1.0 if team == Team.PLAYER else 1.0


func is_melee() -> bool:
	return float(stats.get("attack_range", 150.0)) <= 60.0


## Distancia a la que quiere combatir: ligeras se acercan más (disparan mientras avanzan);
## pesadas y de precisión se paran antes; el cuerpo a cuerpo pega el cuerpo.
func engage_distance() -> float:
	var rng_: float = get_attack_range()
	if is_melee():
		return rng_ * 0.91
	var opt: float = minf(float(stats.get("optimal_range", rng_)), rng_)
	var t: float = 0.3 if bool(stats.get("fire_on_move", false)) else 0.6
	return maxf(float(stats.get("min_range", 0.0)) + 20.0, lerpf(opt, rng_, t))


## Espacio extra que ocupan los dos cuerpos en la dirección de `t`, respecto a dos tropas normales de
## frente. El arma blanca alcanza desde el borde: sin esto no llega a un jefe por arriba ni por abajo.
## `melee` permite preguntar por un arma que aún no lleva en la mano, y `from`, por otro lado del rival.
func _body_reach(t: Node2D, melee := is_melee(), from := Vector2.ZERO) -> float:
	if not melee or (from == Vector2.ZERO and global_position.is_equal_approx(t.global_position)):
		return 0.0
	var dir := (from if from != Vector2.ZERO else global_position.direction_to(t.global_position)).abs()
	var bulk := (BOSS_BODY if card and card.is_boss else 1.0) + (BOSS_BODY if t.card and t.card.is_boss else 1.0)
	var radius := BODY_RADIUS * bulk
	var half := BODY_HALF * bulk
	var contact := half * dir.y + sqrt(maxf(0.0, radius * radius - half * half * dir.x * dir.x))
	if radius * dir.y <= half * dir.x: # contacto por el tramo recto de la cápsula
		contact = radius / dir.x
	return maxf(0.0, contact - 2.0 * BODY_RADIUS)


func _pace(moving: bool) -> float:
	if not effects:
		return 1.0
	var tac = effects.tactics
	var penalty: float = tac.slow if tac.slow_left > 0 else 0.0
	if moving and tac.battery_left > 0:
		penalty = maxf(penalty,0.25)
	var terrain = statuses.get("terrain")
	var factor: float = (terrain.speed if moving else terrain.cadence) if terrain else 1.0
	return (1.0 - penalty) * factor


func get_effective_speed() -> float:
	return _pace(true) * maxf(TroopStats.MIN_MOVE_SPEED * 0.5, get_move_speed() + get_buff_total("move_speed") - (SUPPRESS_SPEED if suppressed_left > 0.0 else 0.0))


## Frenético (adrenalina o venganza): corre y dispara más rápido; se dibuja con un aura y estelas.
func is_frenzied() -> bool:
	return buffs.has("adrenalina") or buffs.has("venganza")


static func field_rect(_tree: SceneTree) -> Rect2:
	return DeploymentGrid.get_field_rect()


func _ai_step(delta: float) -> void:
	var had_marks := suppressed_left > 0.0 or marked_left > 0.0 or is_frenzied() or (is_moving and float(stats.get("modifiers", {}).get("move_speed", 0.0)) >= 14.0) or (effects != null and effects.in_guard)
	if suppressed_left > 0.0:
		suppressed_left -= delta
	if marked_left > 0.0:
		marked_left -= delta
		if marked_left <= 0.0:
			marked_bonus = 0.0 # si no, la siguiente marca heredaría la más fuerte de todo el combate
	if had_marks or suppressed_left > 0.0 or marked_left > 0.0:
		queue_redraw()
	_retarget_t -= delta
	if not _is_valid_target(target) or _retarget_t <= 0.0:
		find_target()
		_retarget_t = RETARGET_TIME + randf() * 0.15
	# Habilidades que mandan sobre el movimiento: en el suelo, haciéndose el muerto, robando un cargador o en pánico
	if stun_left > 0.0 or feign_left > 0.0:
		_move(Vector2.ZERO, delta)
		return
	if steal_left > 0.0:
		_steal_step(delta)
		return
	if panic_left > 0.0:
		_panic_step(delta)
		return
	# Para recargar (y para lanzar una granada) hay que estar quieto.
	if (reloading and not _mobile_reload()) or _restart_reload or is_throwing():
		_move(Vector2.ZERO, delta)
		return
	if _entry_delay > 0.0:
		_entry_delay -= delta
		_move(Vector2.ZERO, delta)
		return
	var speed := get_effective_speed()
	var sep := _separation()
	var vel := Vector2.ZERO
	if target == null:
		if sep.length() > 0.25:
			vel = sep.limit_length(1.0) * speed * 0.6
		_move(vel, delta)
		return
	var tpos: Vector2 = target.global_position
	var dist := global_position.distance_to(tpos)
	var rng_: float = get_attack_range()
	var min_r: float = float(stats.get("min_range", 0.0))
	var body := _body_reach(target)
	rng_ += body
	var engage := engage_distance() + body
	var heavy := not bool(stats.get("fire_on_move", false)) and not is_melee()
	if target.get_instance_id() != _focus_id:
		_focus_id = target.get_instance_id()
		_closing = false
		_siding = false
		_side_left = SIDE_STEP_TIME
		_aim_delay = 0.12 if heavy else 0.04
	# Dos umbrales evitan que la tropa baile en el límite del alcance.
	var gap := dist - engage
	var margin := minf(21.0, maxf(2.0, rng_ - engage - 1.0))
	_closing = gap > (2.0 if _closing else margin)
	var profile: float = SIDE_ON[0 if is_melee() else (2 if heavy else 1)]
	var away := global_position - tpos
	_siding = not _closing and _side_left > 0.0 and dist < SIDE_STEP_REACH and _may_sidestep(heavy, away) \
			and atan2(absf(away.y), absf(away.x)) > profile + (SIDE_ON_SLACK.x if _siding else SIDE_ON_SLACK.y)
	var rush := 1.12 if card and card.is_boss else (1.42 if is_melee() else 1.30)
	speed *= lerpf(1.0, rush, smoothstep(25.0, 155.0, gap))
	# Aproximación en arco desde su carril hasta su distancia de combate (v4.1: sin pasos atrás)
	if min_r > 0.0 and dist < min_r:
		vel = tpos.direction_to(global_position) * speed * 0.8
	elif _closing:
		var hold := 0.0 if is_melee() else LANE_HOLD
		var anchor := Vector2(global_position.x, lerpf(global_position.y, home_y, hold))
		var from_t: Vector2 = anchor - tpos
		if from_t.length() < 1.0:
			from_t = Vector2(back_dir(), 0.0)
		var way := from_t.normalized()
		if not is_melee() and engage < SIDE_STEP_REACH: # el arma blanca va directa y se coloca mientras ya pega
			way = _side_on(from_t, profile, engage)
		var desired: Vector2 = tpos + way * engage
		vel = global_position.direction_to(desired) * speed * lerpf(0.38,1.0,smoothstep(2.0,32.0,gap))
	elif _siding: # ya a tiro: un paso lateral corto, sin alejarse
		_side_left -= delta
		var way := _side_on(away, profile, dist)
		engage = engage_distance() + _body_reach(target, is_melee(), way) # el alcance que tendrá allí, no el de aquí
		gap = dist - engage
		vel = global_position.direction_to(tpos + way * minf(dist, engage)) * speed * 0.9
	# 3) Separación de los compañeros
	if sep.length() > 0.0:
		if vel == Vector2.ZERO:
			if sep.length() > 0.3:
				vel = sep.limit_length(1.0) * speed * 0.5
		else:
			vel = (vel + sep * speed * SEPARATION_GAIN).limit_length(speed)
	# Giro y frenada continuos, sin arrastrar a quien esté inmovilizado.
	var braking := vel.length_squared() < velocity.length_squared()
	vel = velocity.move_toward(vel, speed * delta * (11.0 if braking else 7.5))
	# Dos rivales que cargan de frente comparten la distancia de frenado.
	if is_melee() and dist > 0.0:
		var forward := global_position.direction_to(tpos)
		var limit := maxf(0.0, gap * 0.48 / maxf(delta, 0.001))
		vel -= forward * maxf(0.0, vel.dot(forward) - limit)
	_move(vel, delta)
	if heavy and is_moving:
		_aim_delay = 0.10
	else:
		_aim_delay = maxf(0.0, _aim_delay - delta)
	# Disparo. Camuflado: no dispara mientras dure el camuflaje, y quien tiene camuflaje no
	# dispara en marcha: espera a estar a su distancia de combate.
	var in_range: bool = dist <= rng_ and dist >= min_r
	if camo_left > 0.0:
		return
	var stealthy: bool = effects != null and effects.has("camuflaje")
	var may_fire_moving: bool = bool(stats.get("fire_on_move", false)) and not stealthy
	if stealthy and dist > engage + 10.0:
		return
	if in_range and _aim_delay <= 0.0 and attack_cooldown <= 0.0 and not reloading and (not is_moving or may_fire_moving):
		attack()


## Quien gana algo por estar quieto no se recoloca. Un arma pesada, que no dispara andando, solo si lo tiene encima.
func _may_sidestep(heavy: bool, away: Vector2) -> bool:
	if has_node("Sandbags") or (effects != null and effects.in_guard):
		return false
	return not heavy or _siding or absf(away.x) < 26.0


## Dirección, desde el rival, del sitio donde ponerse: la misma `away`, pero sin pasar del ángulo `profile`.
## Va al lado en el que ya está; justo encima, al de su retaguardia, así dos que se buscan eligen lados opuestos.
func _side_on(away: Vector2, profile: float, radius: float) -> Vector2:
	if absf(away.y) <= absf(away.x) * tan(profile):
		return away.normalized()
	var side := signf(away.x) if absf(away.x) > 10.0 else back_dir()
	var x: float = target.global_position.x + side * cos(profile) * radius
	if x < _field.position.x or x > _field.end.x: # sin sitio junto al borde
		side = -side
	return Vector2(side * cos(profile), signf(away.y) * sin(profile))


## Marcas de estado en el suelo: retícula roja = marcado por radio; anillo azul = suprimido.
func _draw() -> void:
	# La pelea del menú y las caídas tienen sus propias sombras animadas.
	if not is_dead and not celebrating and not has_meta("silent") and _air_height <= 0.0 and deployment_entry == null and minimoto == null:
		var radii := Vector2(.58, .105) if _lying else Vector2(.41, .083)
		GroundShadow.paint(self, Vector2(0, _sprite_height * .448), radii * _sprite_height, .43)
	if _air_height > 0.0 and not is_dead and not celebrating and not has_meta("silent"):
		var ratio := clampf(_air_height / maxf(_blast_peak, 1.0), 0.0, 1.0)
		GroundShadow.paint(self, Vector2(0, _sprite_height * .448),
				Vector2(.41, .083) * _sprite_height * (1.0 + .28 * ratio), .43 - .29 * ratio)
	if not is_battle_started or is_dead or celebrating:
		return
	var foot := Vector2(0, _sprite_height * 0.42)
	_draw_skill_marks(foot)
	if is_frenzied():
		var t := Time.get_ticks_msec() / 1000.0
		if is_moving and velocity.length() > 1.0:
			var back := -velocity.normalized()
			var side := Vector2(-back.y, back.x)
			for k in 3:
				var o := side * (float(k) - 1.0) * 12.0 + Vector2(0, -_sprite_height * 0.15)
				var l := 14.0 + 10.0 * fmod(t * 6.0 + k * 0.37, 1.0)
				draw_line(o + back * 16.0, o + back * (16.0 + l), Color(1.0, 0.8, 0.5, 0.75), 2.0)
	elif is_moving and float(stats.get("modifiers", {}).get("move_speed", 0.0)) >= 14.0 and velocity.length() > 1.0:
		# Velocista: estelas suaves al correr
		var back2 := -velocity.normalized()
		for k in 2:
			var o2 := Vector2(-back2.y, back2.x) * (float(k) - 0.5) * 12.0 + Vector2(0, -_sprite_height * 0.15)
			draw_line(o2 + back2 * 16.0, o2 + back2 * 28.0, Color(1, 1, 1, 0.45), 1.5)


func _move(vel: Vector2, delta: float) -> void:
	var terrain = statuses.get("terrain")
	if terrain and feign_left <= 0.0 and _blast_time <= 0.0 and not _lying:
		vel = terrain.motion(global_position, vel)
		if minimoto:
			vel *= terrain.speed
	if root_left > 0.0:
		vel = Vector2.ZERO # clavado en un cepo
	is_moving = vel.length() > 4.0
	if not is_moving:
		velocity = Vector2.ZERO
		still_time += delta
		return
	if _field.size == Vector2.ZERO or Engine.get_physics_frames() % 120 == 0:
		_field = field_rect(get_tree())
	# No salir del campo de batalla
	var nxt := global_position + vel * delta
	if nxt.x < _field.position.x or nxt.x > _field.end.x:
		vel.x = 0.0
	if nxt.y < _field.position.y or nxt.y > _field.end.y:
		vel.y = 0.0
	velocity = vel
	var from_pos := global_position
	move_and_slide()
	if effects:
		effects.tactics.moved(from_pos.distance_to(global_position))
	is_moving = velocity.length_squared() > 16.0
	still_time = 0.0 if is_moving else still_time + delta


## Empuje para separarse de los compañeros cercanos (suma de vectores, más fuerte cuanto más cerca).
func _separation() -> Vector2:
	var push := Vector2.ZERO
	for t in TroopRegistry.troops(get_tree()):
		if t == self or not is_instance_valid(t) or t.is_dead or t.has_meta("is_drag_preview"):
			continue
		if not ("team" in t) or t.team != team:
			continue
		if t.has_meta("decoy_hits"):
			continue # el señuelo no empuja ni estorba: se pasa a través de él
		var d: Vector2 = global_position - t.global_position
		var l := d.length()
		if l >= SEPARATION_RADIUS:
			continue
		if l < 0.5:
			d = Vector2(0, 1 if get_instance_id() > t.get_instance_id() else -1)
			l = 0.5
		push += d / l * (1.0 - l / SEPARATION_RADIUS)
	return push


func _is_valid_target(t) -> bool:
	return t != null and is_instance_valid(t) and not t.is_queued_for_deletion() \
			and "team" in t and t.team != team and not t.is_dead and t.camo_left <= 0.0 \
			and t.feign_left <= 0.0 and not t.is_unseen() and not t.has_meta("is_drag_preview")


## Infiltrado: pasa desapercibido mientras quede en pie otro compañero de verdad.
func is_unseen() -> bool:
	if unseen_left <= 0.0:
		return false
	for t in TroopRegistry.troops(get_tree()):
		if t != self and t.team == team and not t.has_meta("summon"):
			return true
	return false


func break_cover() -> void:
	if unseen_left > 0.0 and not cover_holds:
		unseen_left = 0.0
		update_visuals()


## Peligrosidad de un enemigo (para el Vigía): su DPS, más si dispara de lejos o cura.
func threat_value() -> float:
	var v: float = float(stats.get("dps", 1.0)) * (1.0 + get_attack_range() / 400.0)
	if card and card.specialty and card.specialty.id in ["medico", "comunicaciones"]:
		v *= 1.5
	return v


## Automático favorece blancos a tiro, heridos, marcados y amenazas.
## Un arma de largo alcance puede cubrir a los compañeros de otras filas.
func target_score(t: Node) -> float:
	var d := global_position.distance_to(t.global_position)
	var reach := maxf(get_attack_range(),1.0)
	var hp := clampf(t.health / maxf(t.get_max_health(),1.0),0.0,1.0)
	var danger := maxf(0.0,t.threat_value())
	var sc := 1.0 + d/reach + 2.0*maxf(0.0,d/reach-1.0)
	# Desempate estable entre blancos parecidos sin consumir azar de combate.
	if card and t.card:
		var bias: int = hash([card.appearance_id(), t.card.appearance_id()]) % 101
		sc *= 0.94 + float(bias)*0.0012
	if d < float(stats.get("min_range",0.0)):
		sc += 2.0
	if not is_melee():
		sc *= (0.73+0.27*hp) / (1.0+0.42*danger/(danger+35.0))
		if t.card and t.card.specialty and t.card.specialty.id == "medico":
			sc *= 0.84
		if t.card and t.card.is_boss:
			sc *= 0.89
	if t.marked_left > 0.0:
		sc *= 0.70
	return sc


## Orden del jugador (TroopCard.ORDERS): gana la puntuación más baja.
func _priority_score(unit: Node, order: String) -> float:
	var far := 1.0 + global_position.distance_to(unit.global_position) / 2400.0 # entre parecidos, el más cercano
	match order:
		"strong": return -unit.threat_value() * (2.0 if unit.card and unit.card.is_boss else 1.0) / far
		"weak": return unit.health * far
	# Delante y atrás según el fondo del campo. La altura evita cruzarlo por una ventaja mínima.
	var depth: float = unit.global_position.x * unit.back_dir()
	return (depth if order == "front" else -depth) + 0.5 * absf(unit.global_position.y - global_position.y)


## Enemigo que cumple la orden. «Fuertes» y «débiles» solo miran a los que están a tiro o casi: así
## nadie cruza el campo ignorando al que tiene delante. El objetivo actual se mantiene si es parecido.
func _ordered_target(order: String) -> Node2D:
	var foes: Array[Node2D] = []
	var near := INF
	for unit in TroopRegistry.troops(get_tree()):
		if unit != self and _is_valid_target(unit):
			foes.append(unit)
			near = minf(near, global_position.distance_to(unit.global_position))
	var by_place := order == "front" or order == "back"
	var limit := INF if by_place else maxf(get_attack_range(), near + ORDER_REACH)
	var best: Node2D = null
	var rank := INF
	for unit in foes:
		if unit != target and global_position.distance_to(unit.global_position) > limit:
			continue
		var score := _priority_score(unit, order)
		if unit == target:
			score -= ORDER_KEEP_PX if by_place else absf(score) * ORDER_KEEP
		if score < rank:
			rank = score
			best = unit
	return best


func find_target() -> void:
	var reach := get_attack_range()
	# «Duelo al sol» manda sobre cualquier orden.
	if effects and effects.sk.duelist != null and _is_valid_target(effects.sk.duelist) and global_position.distance_to(effects.sk.duelist.global_position) <= reach*1.2 + _body_reach(effects.sk.duelist):
		target = effects.sk.duelist
		return
	if card and card.target_priority != "auto":
		target = _ordered_target(card.target_priority)
		return
	var best: Node2D = null
	var best_sc := INF
	var elite := effects != null and effects.has("tirador_elite")
	var best_threat: Node2D = null
	var highest := -1.0
	for unit in TroopRegistry.troops(get_tree()):
		if unit == self or not _is_valid_target(unit):
			continue
		var distance := global_position.distance_to(unit.global_position)
		var sc := target_score(unit)
		if sc < best_sc:
			best_sc = sc
			best = unit
		if elite and distance <= reach:
			var tv: float = unit.threat_value() * (1.5 if unit.marked_left > 0.0 else 1.0)
			if tv > highest:
				highest = tv
				best_threat = unit
	if best_threat:
		target = best_threat
		return
	if best and _is_valid_target(target) and best != target and best_sc > target_score(target)*TARGET_STICKINESS:
		return
	target = best


## Vigía: disparo de reacción inmediato contra un enemigo que acaba de entrar en su alcance
## (no espera a la cadencia; sí necesita balas y no estar recargando ni lanzando). true si disparó.
func reaction_shot(e: Node) -> bool:
	if reloading or is_throwing() or not _is_valid_target(e):
		return false
	if int(stats.magazine) > 0 and ammo <= 0:
		return false
	var d := global_position.distance_to(e.global_position)
	if d < float(stats.get("min_range", 0.0)):
		return false
	target = e
	_retarget_t = RETARGET_TIME
	if effects:
		effects.reaction_pending = true
	show_text("🔭 ¡Reacción!", Color(0.6, 0.8, 1.0), 11, -2.0)
	attack_cooldown = 0.0
	attack()
	if effects:
		effects.reaction_pending = false
	return true


func attack() -> void:
	if not _is_valid_target(target) or reloading or is_throwing():
		return
	if int(stats.magazine) > 0 and ammo <= 0:
		_on_magazine_empty()
		return
	if not sabotage.is_empty() and _spring_sabotage():
		return
	var bonus: Dictionary = effects.on_before_shot() if effects else {}
	var w: WeaponData = stats.weapon
	var dist := global_position.distance_to(target.global_position)
	var acc_bonus: float = float(bonus.get("accuracy", 0.0))
	if is_moving and not _siding:
		acc_bonus -= MOVE_ACCURACY_PENALTY
	if suppressed_left > 0.0:
		acc_bonus -= SUPPRESS_ACCURACY
	acc_bonus += get_buff_total("accuracy") / TroopStats.PTS
	var p := hit_chance(dist - _body_reach(target), acc_bonus)
	if bonus.get("sure_hit", false):
		p = 1.0 # Gatillo del destino: acierta seguro
	_shot_extra = {}
	if bonus.has("dodge_ignore"):
		_shot_extra["dodge_ignore"] = float(bonus.dodge_ignore)
	if bonus.get("golden", false):
		_shot_extra["golden"] = true
	if bonus.get("tracer", false):
		_shot_extra["tracer"] = true
	if bonus.get("reaction", false):
		_shot_extra["reaction"] = true
	var base_dmg: float = float(stats.hit_damage) * (1.0 + float(bonus.get("damage_pct", 0.0)))
	if suppressed_left > 0.0:
		base_dmg *= 1.0 - weaken_pts / TroopStats.PTS
	shots_fired += 1
	if _can_play_combat_sfx():
		var sfx_wid: StringName = &"cuchillo" if w.projectile == WeaponData.Projectile.NINGUNO else StringName(w.id)
		Audio.sfx_weapon(sfx_wid, global_position, _team_sfx_db())
	var shot_hits := 0
	# Impacto letal: probabilidad muy baja por disparo (no por perdigón); va en el primer perdigón que acierte
	# v4.1: la probabilidad se reparte por segundo de fuego (antes por disparo: un subfusil a 4,5 disp/s
	# sacaba letales 4,5 veces más que un rifle y los enemigos "morían antes de tiempo")
	var lethal_p: float = Economy.LETHAL_CHANCE / maxf(1.0, get_fire_rate())
	if effects and effects.has("punto_debil") and w.projectile == WeaponData.Projectile.BALA:
		lethal_p += 0.0025
	var lethal_pending: bool = (randf() < lethal_p) if force_lethal < 0 else (force_lethal == 1)
	if bonus.get("lethal", false):
		lethal_pending = true
	# Primero se tira el acierto de cada perdigón; con la escopeta, cuantos más den a la vez, más pega cada uno
	var pellet_hits: Array[bool] = []
	var n_hit := 0
	for i in int(stats.pellets):
		var h: bool = (randf() < p) if force_hit < 0 else (force_hit == 1)
		if i < force_hit_pattern.size():
			h = bool(force_hit_pattern[i])
		pellet_hits.append(h)
		if h:
			n_hit += 1
	var stack: float = 1.0 + w.pellet_stack_bonus * maxf(0.0, float(n_hit - 1))
	for i in int(stats.pellets):
		pellets_fired += 1
		var hit: bool = pellet_hits[i]
		var dmg: float = base_dmg * stack
		if hit:
			hits += 1
			shot_hits += 1
		else:
			misses += 1
		var lethal: bool = hit and lethal_pending
		if lethal:
			lethal_pending = false
			lethals += 1
		_fire_pellet(w, hit, dmg, dist, lethal, i)
	# "¡Fallo!" solo si no acertó NINGÚN perdigón (una escopeta que da con el central no ha fallado)
	if shot_hits == 0:
		_show_miss()
	_shot_extra = {}
	if effects:
		effects.tactics.misses = 0 if shot_hits > 0 else mini(3, effects.tactics.misses + 1)
		effects.sk.after_shot(shot_hits > 0)
	if rig:
		rig.fire()
	break_cover()
	attack_cooldown = 1.0 / maxf(0.05, get_fire_rate())
	if int(stats.magazine) > 0 and not (effects != null and effects.sk.skip_ammo()):
		ammo -= 1
		weapon_ammo[active_weapon] = ammo
		if ammo <= 0:
			_on_magazine_empty()
		_update_reload_bar()


func _hit_info(dmg: float, w: WeaponData, lethal: bool = false) -> Dictionary:
	return {
		"damage": dmg,
		"lethal": lethal,
		"poison_pct": float(stats.poison_pct),
		"poison_duration": float(stats.poison_duration),
		"suppress": float(stats.get("suppress_hit", 0.0)),
		"attacker": self,
		"anti_armor": effects != null and effects.has("carga_hueca") and (w.aoe_radius > 0.0),
		"weapon_id": w.id,
		"bullet": w.projectile == WeaponData.Projectile.BALA,
		"dodge_ignore": float(_shot_extra.get("dodge_ignore", 0.0)),
		"golden": bool(_shot_extra.get("golden", false)),
		"tracer": bool(_shot_extra.get("tracer", false)),
		"reaction": bool(_shot_extra.get("reaction", false)),
	}


func _fire_pellet(w: WeaponData, hit: bool, dmg: float, dist: float, lethal: bool = false, pellet_index: int = 0) -> void:
	var info := _hit_info(dmg, w, lethal)
	if lethal and info.bullet:
		# La selección visual no altera el generador de combate.
		var zones := TroopRig.HIT_POINTS.keys()
		info["zone"] = zones[hash([get_instance_id(),pellets_fired,target.get_instance_id()]) % zones.size()]
	var dir := global_position.direction_to(target.global_position)
	if w.projectile == WeaponData.Projectile.NINGUNO:
		# Cuerpo a cuerpo: impacto instantáneo con destello
		if hit:
			CombatFX.flash(_fx_parent(), target.global_position - dir * 8.0, Color(1, 1, 0.85, 0.9), 12.0)
			if _can_play_combat_sfx():
				Audio.sfx_at(&"bullet_hit", target.global_position, _team_sfx_db() - 4.0)
			CombatFX.apply_hit(target, info)
		else:
			CombatFX.flash(_fx_parent(), global_position + dir.rotated(0.6) * 30.0, Color(0.8, 0.8, 0.8, 0.5), 8.0)
		return
	var b = BULLET_SCENE.instantiate()
	if has_meta("silent"):
		b.set_meta("silent", true)
	b.kind = w.projectile
	b.family = w.family
	b.speed = maxf(150.0, w.projectile_speed)
	b.shooter_team = team
	b.shooter = self
	b.info = info
	b.aoe_radius = float(stats.aoe_radius)
	b.pierce = int(stats.pierce) if w.projectile == WeaponData.Projectile.BALA else 0
	if int(stats.pellets) > 1:
		b.visual_spread = randf_range(-0.12, 0.12)
		info["fan"] = 2.0 * pellet_index / maxf(1.0, float(stats.pellets)-1.0) - 1.0
	if hit:
		b.target = target
		b.target_pos = target.global_position
	else:
		var dev := randf_range(0.25, 0.45) * (1.0 if randf() < 0.5 else -1.0)
		b.is_miss = true
		b.target_pos = global_position + dir.rotated(dev) * dist
	b.position = _muzzle(dir)
	_fx_parent().add_child(b)
	b.reset_physics_interpolation()


## Boca del arma. La torreta del Mecánico la tiene en su cañón.
func _muzzle(dir: Vector2) -> Vector2:
	return rig.muzzle_global() if rig else global_position + dir * 14.0


## Lanza una granada (objeto Granada): vuela en arco y explota donde esté el objetivo.
func throw_grenade(tgt: Node2D, dmg: float, radius: float, extra: Dictionary = {}) -> void:
	show_text(String(extra.get("label", "¡Granada!")), Color(0.75, 0.9, 0.45), 11, 6.0)
	grenades_thrown += 1
	if rig == null:
		_spawn_grenade(tgt, tgt.global_position, dmg, radius, global_position + Vector2(0, -10), extra)
		return
	# Guarda el arma, saca la granada y la lanza: mientras tanto ni se mueve ni dispara
	_throw_left = TroopRig.THROW_TIME
	var aim_pos: Vector2 = tgt.global_position
	rig.throw_grenade(func(from: Vector2) -> void:
		if is_dead:
			return
		var to: Vector2 = tgt.global_position if is_instance_valid(tgt) and not tgt.is_dead else aim_pos
		_spawn_grenade(tgt if is_instance_valid(tgt) else null, to, dmg, radius, from, extra), String(extra.get("look", "")))


func is_throwing() -> bool:
	return _throw_left > 0.0


func _spawn_grenade(tgt: Node2D, to: Vector2, dmg: float, radius: float, from: Vector2, extra: Dictionary = {}) -> void:
	if _can_play_combat_sfx():
		Audio.sfx_at(&"grenade_throw", from, _team_sfx_db())
	var b = BULLET_SCENE.instantiate()
	if has_meta("silent"):
		b.set_meta("silent", true)
	b.kind = WeaponData.Projectile.GRANADA
	b.speed = 320.0
	b.shooter_team = team
	b.shooter = self
	b.info = {"damage": dmg, "attacker": self, "grenade": true}
	b.info.merge(extra, true)
	b.aoe_radius = radius
	b.target = tgt
	b.target_pos = to
	b.position = from
	_fx_parent().add_child(b)
	b.reset_physics_interpolation()


## Una bala que se desvió acabó dando a un enemigo: deja de contar como fallo.
func register_stray_hit() -> void:
	hits += 1
	stray_hits += 1
	misses = maxi(0, misses - 1)


func _show_miss() -> void:
	if _can_play_combat_sfx():
		var w: WeaponData = get_active_weapon()
		var rapid: bool = w != null and w.id in ["subfusil", "ametralladora"]
		if not rapid or randf() < 0.45:
			Audio.sfx_at(&"bullet_miss", global_position, _team_sfx_db() - (3.5 if rapid else 1.5))
	if _miss_text_cd > 0.0:
		return
	_miss_text_cd = MISS_TEXT_COOLDOWN
	show_text("¡Fallo!", Color(0.75, 0.75, 0.75), 12)


func _mobile_reload() -> bool:
	return effects != null and effects.has("recarga_marcha")


func _reload_blocked() -> bool:
	return _lying or _standing_up > 0.0 or (_blast_fall and _blast_time > 0.0) or is_dead or celebrating


func _interrupt_reload() -> void:
	if not reloading:
		return
	reloading = false
	_restart_reload = true
	reload_left = 0.0
	_update_reload_bar()


func _start_reload() -> void:
	if _restart_reload or _reload_blocked() or reloading or int(stats.magazine) <= 0:
		return
	reloading = true
	reload_left = maxf(0.2, float(stats.reload_time) + get_buff_total("reload"))
	_reload_ammo = -1
	if effects:
		var r: Dictionary = effects.sk.on_reload_start(reload_left)
		reload_left = effects.kit.shorten_reload(maxf(0.05, float(r.time)))
		_reload_ammo = int(r.ammo)
	if not _jam.is_empty():
		reload_left += minf(float(_jam.max), float(stats.reload_time) * float(_jam.factor))
		_jam = {}
		show_text("🧨 ¡Encasquillada!", Color(1.0, 0.7, 0.35), 12, -10.0)
	_reload_duration = reload_left
	reloads += 1
	if _can_play_combat_sfx():
		Audio.sfx_at(&"reload", global_position, _team_sfx_db())
	_update_reload_bar()


## Llamado por CombatFX.apply_hit cuando un impacto de esta tropa llega a su víctima.
func on_hit_landed(victim: Node, info: Dictionary, killed: bool) -> void:
	if effects:
		effects.on_hit(victim, info)
	if killed:
		kills += 1
		if effects:
			effects.on_kill(victim)


## Recibe un impacto: esquiva → armadura → vida. Devuelve true si muere.
var _blast_time := 0.0
var _blast_duration := 0.0
var _blast_vector := Vector2.ZERO
var _blast_power := 0.0
var _blast_lock := 0.0
var _blast_fall := false
var _incoming_blast := Vector2.ZERO
var _air_height := 0.0
var _front_marks: Node2D
var _blast_peak := 0.0

func _launch_blast(push: Vector2) -> void:
	_blast_power = push.length()
	_blast_fall = true
	_blast_duration = 0.94 + 0.43*_blast_power
	_blast_time = _blast_duration
	_blast_lock = _blast_duration + 0.48
	_blast_vector = push*116.0
	# Reservar margen para la cabeza en la fila superior.
	_blast_peak = minf(108.0*_blast_power, maxf(24.0, global_position.y-_sprite_height*0.45))
	if not is_dead:
		_interrupt_reload()
	velocity = Vector2.ZERO
	is_moving = false
	stun_left = _blast_duration


func _impact_damage(amount: float, info: Dictionary) -> bool:
	var before := health
	var power := float(info.get("impulse", 0.0))
	var direction: Vector2 = info.get("push_dir", Vector2.ZERO)
	if direction.is_zero_approx():
		var origin = info.get("attacker")
		if is_instance_valid(origin):
			direction = origin.global_position.direction_to(global_position)
	if absf(direction.x) < 0.1:
		direction.x = -0.35 if team == Team.PLAYER else 0.35
	direction = direction.normalized()
	var boss := card != null and card.is_boss
	var impulse := power * (0.64 if boss else 1.0) # el jefe solo sale despedido al caer
	_incoming_blast = direction*impulse if impulse >= 0.58 else Vector2.ZERO
	var killed := take_damage(amount)
	_incoming_blast = Vector2.ZERO
	if power <= 0.0 and info.has("weapon_id") and not info.get("bullet",false) and before-health >= get_max_health()*0.55:
		power = 0.66
	if power <= 0.0 or before <= health:
		return killed
	if boss:
		power *= 0.64
	if killed or is_dead:
		if _blast_fall and _blast_time > 0.0:
			return killed
		var bounds := field_rect(get_tree())
		var end := (global_position + direction * 56.0 * power).clamp(bounds.position,bounds.end)
		create_tween().tween_property(self,"global_position",end,0.32).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	elif rig and not boss and not _lying and _blast_lock <= 0.0 and stun_left <= 0.0 and feign_left <= 0.0:
		if power >= 0.58:
			_launch_blast(direction*power)
			if not info.has("impulse"):
				_blast_peak = minf(_blast_peak, 22.0)
			return killed
		_blast_power = power
		_blast_fall = false
		_blast_duration = 0.24
		_blast_time = _blast_duration
		_blast_lock = _blast_duration + 0.48
		_blast_vector = direction * 37.0 * power
		stun_left = _blast_duration
		is_moving = false
		velocity = Vector2.ZERO
	return killed

func _clear_blast() -> void:
	_air_height = 0.0
	queue_redraw()
	if _blast_time > 0.0 and rig:
		rig.rotation = 0.0
		rig.position.y = 0.0
	_blast_time = 0.0

func _advance_blast(delta: float) -> void:
	_blast_lock = maxf(0.0,_blast_lock-delta)
	if _blast_time <= 0.0:
		return
	if celebrating or not rig or _lying:
		_clear_blast()
		return
	var t := _blast_duration - _blast_time
	var span := _blast_duration*0.68 if _blast_fall else 0.2
	var a := minf(1.0,t/span)
	var b := minf(1.0,(t+delta)/span)
	var shift := _blast_vector * ((b-a)*(1.28-0.28*(a+b)) if _blast_fall else (b-a)*(2.0-a-b))
	if root_left <= 0.0 and not shift.is_zero_approx():
		if _field.size == Vector2.ZERO:
			_field = field_rect(get_tree())
		var dest := (global_position + shift).clamp(_field.position,_field.end)
		if is_dead:
			global_position = dest
		else:
			move_and_collide(dest-global_position)
	var u := minf(1.0,(t+delta)/_blast_duration)
	var side := signf(_blast_vector.x)
	if _blast_fall:
		var air := minf(1.0,u/0.54)
		var bounce := clampf((u-0.54)/0.14,0.0,1.0)
		var recover := smoothstep(0.76,1.0,u)
		var turn := smoothstep(0.0,0.54,u)
		_air_height = 4.0*air*(1.0-air)*_blast_peak + 4.0*bounce*(1.0-bounce)*_blast_peak*0.135
		rig.rotation = side*(1.54*turn*(1.0-recover) - 0.23*sin(PI*bounce) - 0.17*sin(PI*recover))
		rig.position.y = _sprite_height*0.27*turn*(1.0-recover) - _air_height
		queue_redraw()
		if t < _blast_duration*0.54 and t+delta >= _blast_duration*0.54:
			for i in [-1,1]:
				CombatFX.flash(_fx_parent(),global_position+Vector2(i*17,_sprite_height*0.39),Color(0.97,0.81,0.53,0.48),11,0.18)
		if is_dead:
			rig.brace_for_blast(minf(u,0.72),side)
			if u >= 0.72:
				_blast_time = 0.0
				_air_height = 0.0
				z_index = -2
				set_physics_process(false)
				rig.finish_blast_fall()
				_settle_fallen()
				return
	else:
		rig.rotation = side * sin(PI*u)*_blast_power*0.55
	if _blast_time <= delta:
		_clear_blast()
	else:
		_blast_time -= delta


var _fatal_zone := ""

func _zone_caption(zone: String) -> void:
	var label := Label.new()
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var tint := Color("ffce45")
	match zone:
		"head":
			label.text = "¡BALA EN LA CABEZA!"
		"heart":
			label.text = "¡BALA EN EL CORAZÓN!"
			tint = Color("ff7384")
		"lung":
			label.text = "¡BALA EN EL PULMÓN!"
			tint = Color("80eeff")
		"neck":
			label.text = "¡BALA EN EL CUELLO!"
			tint = Color("ff9952")
		"belly":
			label.text = "¡BALA EN EL ABDOMEN!"
			tint = Color("b6f778")
		"side":
			label.text = "¡BALA EN EL COSTADO!"
			tint = Color("d3a0ff")
		_:
			return
	var face := FontVariation.new()
	face.base_font = ThemeDB.fallback_font
	face.variation_embolden = 0.9
	face.variation_transform = Transform2D(Vector2.RIGHT,Vector2(-0.15,1),Vector2.ZERO)
	label.add_theme_font_override("font",face)
	label.add_theme_font_size_override("font_size",16)
	label.add_theme_color_override("font_color",tint)
	label.add_theme_color_override("font_outline_color",Color("26182e"))
	label.add_theme_constant_override("outline_size",6)
	label.add_theme_color_override("font_shadow_color",Color("32132c"))
	label.add_theme_constant_override("shadow_offset_y",3)
	label.z_index = 45
	_fx_parent().add_child(label)
	label.size = label.get_combined_minimum_size()
	var half := label.size*0.5
	label.pivot_offset = half
	var center := global_position-Vector2(0,overlay_top()+28)
	var screen := get_canvas_transform().affine_inverse()*get_viewport_rect()
	center.x = clampf(center.x,screen.position.x+half.x*1.14+8,screen.end.x-half.x*1.14-8)
	center.y = maxf(screen.position.y+32,center.y)
	label.global_position = center-half
	label.rotation = -0.07 if team == Team.PLAYER else 0.07
	label.scale = Vector2.ONE*0.35
	var tw := label.create_tween()
	tw.tween_property(label,"scale",Vector2.ONE*1.12,0.11).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(label,"scale",Vector2.ONE,0.12)
	tw.tween_property(label,"position:y",label.position.y-10,0.75)
	tw.tween_property(label,"modulate:a",0.0,0.25)
	tw.tween_callback(label.queue_free)


func receive_hit(info: Dictionary) -> bool:
	if is_dead or celebrating:
		return false
	_on_shot_at()
	var friendly: bool = info.get("friendly_fire", false)
	var attacker = info.get("attacker")
	if not is_instance_valid(attacker) or friendly:
		attacker = null
	# Señuelo: no tiene vida, aguanta un número de impactos
	if has_meta("decoy_hits"):
		var left: int = int(get_meta("decoy_hits")) - 1
		set_meta("decoy_hits", left)
		CombatFX.flash(_fx_parent(), global_position, Color(0.95, 0.85, 0.55, 0.6), 12.0, 0.15)
		health = get_max_health() * float(left) / maxf(1.0, float(get_meta("decoy_max", 6)))
		update_health_bar()
		if left <= 0:
			show_text("🎭 ¡Era un señuelo!", Color(0.95, 0.85, 0.55), 11, -6.0)
			die()
			return true
		return false
	if attacker != null:
		last_attacker = attacker
	# Derribado por un cable: las balas tienen una probabilidad alta de ser letales
	var lethal: bool = info.get("lethal", false)
	if not lethal and downed_left > 0.0 and info.get("bullet", false) and not friendly and randf() < downed_lethal:
		lethal = true
	if lethal and info.get("bullet",false) and effects and effects.has("casco_acero") and randf() < 0.5:
		lethal = false
		show_text("¡Casco!",Color.GOLD,12)
	# Impacto letal: no se puede esquivar. Mata al instante salvo a los jefes, que reciben ×3.
	if lethal:
		if not friendly and team == Team.ENEMY and not has_meta("summon"):
			lethal_received += 1
		var boss: bool = card != null and card.is_boss
		var lethal_dmg: float = float(info.get("damage", 0.0)) * Economy.LETHAL_BOSS_MULT if boss else health + 1.0
		if info.get("bullet",false):
			_fatal_zone = String(info.get("zone","heart"))
			_zone_caption(_fatal_zone)
		var result := _impact_damage(lethal_dmg,info)
		_fatal_zone = ""
		return result
	var dodge: float = float(stats.get("dodge", 0.0)) + get_buff_total("dodge") / TroopStats.PTS
	if effects:
		dodge += effects.sk.dodge_bonus(attacker)
	if minimoto and minimoto.clock < 2.7 and info.get("bullet",false):
		dodge += 0.10
	dodge = clampf(dodge * (1.0 - float(info.get("dodge_ignore", 0.0))), 0.0, TroopStats.MAX_DODGE)
	var dodged: bool = (randf() < dodge) if force_dodge < 0 else (force_dodge == 1)
	if dodged:
		dodges += 1
		if _can_play_combat_sfx():
			Audio.sfx_at(&"bullet_miss", global_position, -2.5)
		show_text("¡Esquiva!", Color(0.5, 0.9, 1.0), 12)
		if effects:
			effects.sk.on_dodged(attacker)
		return false
	var armor: float = 0.0 if info.get("anti_armor", false) else float(stats.get("armor", 0.0))
	var amount: float = float(info.get("damage", 0.0)) * (1.0 - armor)
	if info.get("anti_armor", false) and card != null and card.is_boss:
		amount *= Effects.ANTI_ARMOR_BOSS_MULT # Zapador (carga hueca) contra jefes
	if marked_left > 0.0:
		amount *= 1.0 + marked_bonus # marcado por un radioperador
	if exposed_left > 0.0:
		amount *= 1.0 + exposed_bonus # con el arma saboteada
	if guard_left > 0.0:
		amount *= guard_mult # recién estabilizado
	if effects:
		effects.tactics.landed(attacker,info)
		if effects.has("placas_desechables") and effects.tactics.plates > 0 and amount > 0:
			effects.tactics.plates -= 1
			if rig:
				rig.set_plates(effects.tactics.plates)
			if minimoto:
				minimoto.rider.set_plates(effects.tactics.plates)
			amount *= 0.65
			effects.tactics.armor_fx("placas_desechables")
		amount *= effects.sk.incoming_mult(attacker) # El problema es matarme
	if float(info.get("poison_pct", 0.0)) > 0.0 and not friendly:
		# El veneno sale del daño del impacto antes de la armadura (y luego la ignora)
		apply_poison(float(info.get("damage", 0.0)) * float(info.poison_pct),
				maxf(float(info.get("poison_duration", 0.0)), POISON_TICK))
	if float(info.get("suppress", 0.0)) > 0.0 and not friendly:
		apply_suppression(float(info.suppress))
	# Carne de cañón: su protector se lleva una parte del golpe
	var g = (get_meta("guardian") if has_meta("guardian") else null)
	if g != null and is_instance_valid(g) and not g.is_dead and amount > 0.0:
		var share: float = amount * float(get_meta("guardian_share", 0.3))
		amount -= share
		if is_instance_valid(guard_bond):
			guard_bond.absorb()
		g.take_damage(share)
	if minimoto and info.get("bullet",false):
		amount = minimoto.absorb(amount)
	var killed := _impact_damage(amount, info)
	if not killed and effects:
		effects.sk.on_hit_taken(attacker, info)
	return killed


## Suprime a la tropa `duration` s (no acumula: se queda con la más larga). Devuelve true si no lo estaba.
## `weaken` = puntos de daño que pierde mientras dure (Soldado II).
func apply_suppression(duration: float, weaken: float = 0.0) -> bool:
	var was: bool = suppressed_left > 0.0
	weaken_pts = maxf(weaken_pts if was else 0.0, weaken)
	suppressed_left = maxf(suppressed_left, duration)
	if not was and Time.get_ticks_msec() - int(get_meta("supp_txt", -99999)) > SUPPRESS_TEXT_CD * 1000.0:
		set_meta("supp_txt", Time.get_ticks_msec())
		show_text("😰 Suprimido", Color(0.8, 0.85, 1.0), 11, 8.0)
	return not was


## Daño directo a la vida (sin esquiva ni armadura). Devuelve true si muere.
func take_damage(amount: float, ignore_shield: bool = false) -> bool:
	if is_dead or celebrating or has_meta("decoy_hits"):
		return false
	if effects and effects.tactics.flag_left > 0.0 and _fatal_zone.is_empty():
		amount *= 0.8
	if shield > 0.0 and amount > 0.0 and not ignore_shield:
		var soak := minf(shield, amount)
		shield -= soak
		if effects and effects.sp:
			effects.sp.on_shield_absorbed(effects.tactics.absorbed(soak))
		amount -= soak
		update_health_bar()
		if amount <= 0.0:
			return false
	last_damage = amount
	health -= amount
	if health <= 0.0 and _thrall_protected():
		health = 1.0 # Deuda de sangre: no cae mientras viva quien lo levantó
	if _fatal_zone.is_empty():
		_dmg_pending += amount
	else:
		_dmg_pending = 0.0
	if health <= 0.0 or _dmg_pending >= get_max_health() * 0.25:
		_flush_damage_text()
	update_health_bar()
	if health <= 0.0:
		if Effects.try_stabilize(self): # un Médico cercano lo estabiliza (una vez por combate)
			update_health_bar()
			return false
		_overkill = -health
		die()
		return true
	_hurt_flash = 0.08
	update_visuals()
	if effects:
		effects.on_damaged(amount)
	return false


## Número de daño blanco sobre la cabeza ("-12"). Los impactos seguidos (subfusil, ametralladora) se
## agrupan cada DAMAGE_TEXT_INTERVAL para que no se amontonen los textos.
func _flush_damage_text() -> void:
	if _dmg_pending < 0.5:
		_dmg_pending = 0.0
		return
	var pos := global_position + Vector2(randf_range(-8, 8), -overlay_top() - 20.0)
	pos.y = maxf(pos.y, 22.0) # las tropas de la fila de arriba no lo pierden por el borde
	CombatFX.text(_fx_parent(), pos, "-%d" % roundi(_dmg_pending), Color(1, 1, 1), 13, 0.6)
	_dmg_pending = 0.0
	_dmg_text_t = DAMAGE_TEXT_INTERVAL


func heal(amount: float, show_popup: bool = true) -> float:
	if is_dead or amount <= 0.0:
		return 0.0
	if statuses.has("poison"):
		amount *= 1.0 - TroopStats.POISON_HEAL_CUT # envenenado: se cura menos
	var real := minf(amount, get_max_health() - health)
	if effects and amount > real:
		effects.sk.on_overheal(amount - maxf(0.0, real))
	if real <= 0.0:
		return 0.0
	health += real
	update_health_bar()
	if show_popup and real >= 0.5:
		show_heal_text(real)
	return real


## Envenena: suma `amount` de daño a la reserva de veneno, que se le va restando en `duration` s (cada
## impacto nuevo reinicia la cuenta). El daño del veneno no se esquiva ni lo para la armadura.
func apply_poison(amount: float, duration: float, nonlethal: bool = false) -> void:
	if is_dead or amount <= 0.0:
		return
	var was: bool = statuses.has("poison")
	var p: Dictionary = statuses.get("poison", {"pool": 0.0, "left": 0.0, "tick": 0.0})
	if nonlethal:
		p["nonlethal"] = true # Píldora roja: el veneno nunca le mata
	p.pool = float(p.pool) + amount
	p.left = maxf(float(p.left), duration)
	statuses["poison"] = p
	if not was:
		update_visuals()
		if Time.get_ticks_msec() - int(get_meta("poison_txt", -99999)) > POISON_TEXT_CD * 1000.0:
			set_meta("poison_txt", Time.get_ticks_msec())
			show_text("🧪 Envenenado", Color(0.6, 1.0, 0.4), 11, 8.0)


func _tick_poison(delta: float) -> void:
	if not statuses.has("poison"):
		return
	var p: Dictionary = statuses.poison
	p.tick += delta
	if p.tick >= POISON_TICK:
		p.tick -= POISON_TICK
		# Reparte lo que queda en la reserva entre los ticks que faltan
		var dmg: float = float(p.pool) * minf(1.0, POISON_TICK / maxf(float(p.left), POISON_TICK))
		p.pool -= dmg
		p.left -= POISON_TICK
		if p.get("nonlethal", false):
			dmg = minf(dmg, maxf(0.0, health - 1.0))
		poison_damage_taken += dmg
		take_damage(dmg)
	if (p.left <= 0.0 or p.pool <= 0.01) and statuses.has("poison"):
		statuses.erase("poison")
		update_visuals()


## Escudo de especialidad. Suma al que ya tenga sin pasar de SHIELD_CAP de su vida. Devuelve lo que ganó.
func add_shield(amount: float) -> float:
	var before := shield
	shield = maxf(shield, minf(shield + amount, get_max_health() * SHIELD_CAP))
	update_health_bar()
	return shield - before


func add_buff(key: String, stat: String, value: float, duration: float) -> void:
	buffs[key] = {"stat": stat, "value": value, "left": duration}


func _tick_buffs(delta: float) -> void:
	if buffs.is_empty():
		return
	for k in buffs.keys():
		buffs[k].left -= delta
		if buffs[k].left <= 0.0:
			buffs.erase(k)


func die() -> void:
	if minimoto:
		minimoto.finish(false)
	if is_dead:
		return
	var airborne := _blast_fall and _blast_time > 0.0 and rig != null and not has_meta("summon")
	if not airborne:
		_clear_blast()
	is_dead = true
	_hide_front_marks()
	if rig and not _fatal_zone.is_empty():
		rig.mark_hit(_fatal_zone)
	_restart_reload = false
	var motion := velocity
	health = 0.0
	remove_from_group("troops")
	CombatFX.flash(_fx_parent(), global_position, Color(1, 1, 1, 0.5), 26.0, 0.3)
	_set_lying(false)
	if _lying_tween and _lying_tween.is_valid():
		_lying_tween.kill()
	var summon := has_meta("summon")
	if _can_play_combat_sfx() and not summon:
		Audio.sfx_at(&"troop_die", global_position, _team_sfx_db())
	if effects and not summon:
		effects.sk.on_death(last_attacker, _overkill)
	if not summon:
		for t in get_tree().get_nodes_in_group("troops"):
			if is_instance_valid(t) and t != self and "team" in t and t.team == team and t.effects:
				t.effects.on_ally_died(self)
		for t in get_tree().get_nodes_in_group("troops"):
			if is_instance_valid(t) and t != self and "team" in t and t.effects:
				t.effects.on_unit_died(self)
	died.emit(self)
	# La baja queda en el escenario, fuera de las unidades activas.
	var shape: CollisionShape2D = get_node_or_null("CollisionShape2D")
	if shape:
		shape.set_deferred("disabled", true)
	for n in ["HealthBar", "ReloadBar", "NameLabel"]:
		var c: CanvasItem = get_node_or_null(n)
		if c:
			c.visible = false
	velocity = Vector2.ZERO
	queue_redraw()
	input_pickable = false
	set_physics_process(false)
	z_index = -2
	if summon:
		if rig:
			get_tree().create_timer(rig.play_death(motion, _overkill / maxf(1.0, get_max_health()), _fatal_zone)).timeout.connect(queue_free)
		else:
			queue_free()
		return
	add_to_group("fallen_troops")
	if rig and (airborne or not _incoming_blast.is_zero_approx()):
		if not airborne:
			_launch_blast(_incoming_blast)
		z_index = 1
		set_physics_process(true)
		return
	var delay := rig.play_death(motion, _overkill / maxf(1.0, get_max_health()), _fatal_zone) if rig else 0.0
	get_tree().create_timer(delay).timeout.connect(_settle_fallen)


func _settle_fallen() -> void:
	if not is_inside_tree() or not is_dead:
		return
	modulate = Color.WHITE
	if rig:
		rig.set_opacity(1.0)
		rig.modulate = Color(0.78, 0.76, 0.78)

# ================================================================ habilidades generales (2026-10-10)

## Marcas de las habilidades: cráneo con cuenta atrás (condenado), gota de la deuda y vínculo de Carne de cañón.
func _draw_skill_marks(foot: Vector2) -> void:
	var head := Vector2(0, -_sprite_height * 0.5 - 22.0)
	if doom_left > 0.0:
		var pulse := 0.5 + 0.5 * sin(Time.get_ticks_msec() / 1000.0 * (6.0 + 10.0 / maxf(doom_left, 0.3)))
		var c := head + Vector2(22, 4)
		FxArt.stamp(self, "calavera", c, 23.0 + 2.0 * pulse, Color.WHITE.lerp(Color(1.0, 0.5, 0.45), pulse))
		draw_string_outline(ThemeDB.fallback_font, c + Vector2(12, 5), "%d" % ceili(doom_left), HORIZONTAL_ALIGNMENT_LEFT, -1, 12, 4, FxArt.INK)
		draw_string(ThemeDB.fallback_font, c + Vector2(12, 5), "%d" % ceili(doom_left), HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(1, 0.35, 0.3))
	if sabotage_left > 0.0: # chispas en el arma saboteada
		var beat := fmod(Time.get_ticks_msec() / 1000.0 * 5.0, 1.0)
		var side := rig.scale.x if rig else 1.0
		FxArt.stamp(self, "chispa", Vector2(24.0 * signf(side), -4.0) + Vector2.from_angle(beat * 9.0) * 5.0, 17.0 * (1.0 - beat))
	if has_meta("blood_debt"):
		FxArt.stamp(self, "gota", head + Vector2(-22, 4), 15.0)
	if _front_marks:
		_front_marks.queue_redraw()


## Nodo decorativo por delante del muñeco y por detrás de la barra de vida.
func _add_in_front(node: Node2D) -> void:
	add_child(node)
	if rig:
		move_child(node, rig.get_index() + 1)


func _hide_front_marks() -> void:
	if _front_marks:
		_front_marks.visible = not is_dead and not celebrating


## Estrellas del derribo y cepo cerrado sobre el tobillo.
func _draw_front_marks() -> void:
	var foot := Vector2(0, _sprite_height * 0.42)
	var k_size := _sprite_height / 80.0
	if root_left > 0.0:
		FxArt.stamp(_front_marks, "cepo_cerrado", foot + Vector2(0, 1), 30.0 * k_size)
	if stun_left > 0.0 and _air_height < 1.0:
		var t := Time.get_ticks_msec() / 1000.0
		var center := foot + Vector2(0, -24.0) if _lying else Vector2(0, -_sprite_height * 0.52)
		for k in 3:
			var a := t * 4.0 + TAU * k / 3.0
			FxArt.stamp(_front_marks, "estrella", center + Vector2(cos(a) * 17.0, sin(a) * 5.0) * k_size, (11.0 + 2.0 * sin(a)) * k_size)


## Segmento rojizo en la barra de vida: lo que puede recuperar con Ojo por ojo si mata.
func _update_rally_bar(bar: ProgressBar) -> void:
	var r: ColorRect = bar.get_node_or_null("Rally")
	var pool: float = 0.0
	if effects and effects.has("ojo_por_ojo"):
		pool = effects.sk.rally_pool * effects.p("ojo_por_ojo", "heal", 0.5)
	var mh := maxf(1.0, get_max_health())
	pool = minf(pool, mh - maxf(0.0, health))
	if pool <= 0.5:
		if r:
			r.visible = false
		return
	if r == null:
		r = ColorRect.new()
		r.name = "Rally"
		r.mouse_filter = Control.MOUSE_FILTER_IGNORE
		bar.add_child(r)
	r.visible = true
	r.color = RALLY_COLOR if team == Team.PLAYER else RALLY_COLOR_ENEMY
	var w: float = bar.size.x
	r.position = Vector2(w * maxf(0.0, health) / mh, 0)
	r.size = Vector2(w * pool / mh, bar.size.y)


func _tick_skill_states(delta: float) -> void:
	if _front_marks == null and (stun_left > 0.0 or root_left > 0.0):
		_front_marks = Node2D.new()
		_front_marks.name = "FrontMarks"
		_front_marks.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		_front_marks.draw.connect(_draw_front_marks)
		_add_in_front(_front_marks)
	guard_left -= delta
	exposed_left -= delta
	_pin_immune -= delta
	if suppressed_left <= 0.0:
		weaken_pts = 0.0
	if sabotage_left > 0.0:
		sabotage_left -= delta
		queue_redraw()
	if unseen_left > 0.0:
		unseen_left -= delta
		if unseen_left <= 0.0:
			cover_holds = false
			update_visuals()
	if stun_left > 0.0:
		stun_left -= delta
		if stun_left <= 0.0 and feign_left <= 0.0:
			_set_lying(false)
		queue_redraw()
	if downed_left > 0.0:
		downed_left -= delta
	if root_left > 0.0:
		root_left -= delta
		queue_redraw()
	if feign_left > 0.0:
		feign_left -= delta
		if feign_left <= 0.0:
			_set_lying(false)
			show_text("😤 ¡Sorpresa!", Color(1.0, 0.85, 0.5), 11, -4.0)
	if panic_left > 0.0:
		panic_left -= delta
	if steal_left > 0.0:
		steal_left -= delta
	if camo_left <= 0.0 and has_meta("ghosting"):
		remove_meta("ghosting")
		update_visuals()
	if doom_left > 0.0:
		doom_left -= delta
		queue_redraw()
		if doom_left <= 0.0:
			_doom_strike()
	if summon_left > 0.0:
		summon_left -= delta
		if summon_left <= 0.0:
			remove_meta("thrall_binder")
			show_text("🩸 Deuda saldada", Color(0.8, 0.5, 0.9), 11, -6.0)
			take_damage(health + 1.0, true)


## Resucitado por Deuda de sangre y quien lo levantó sigue vivo: no puede caer.
func _thrall_protected() -> bool:
	var b = (get_meta("thrall_binder") if has_meta("thrall_binder") else null)
	return b != null and is_instance_valid(b) and not b.is_dead and summon_left > 0.0


## Ocupado con una acción de habilidad (no empieza otra).
func is_busy() -> bool:
	return minimoto != null or is_throwing() or stun_left > 0.0 or feign_left > 0.0 or steal_left > 0.0


## Bloquea moverse y disparar `t` segundos (Ruleta rusa).
func hold_action(t: float) -> void:
	_throw_left = maxf(_throw_left, t)


## Suma vida máxima en mitad del combate (y la misma vida actual).
func add_live_max_health(v: float) -> void:
	if v <= 0.0:
		return
	for i in _weapon_stats:
		_weapon_stats[i].max_health = float(_weapon_stats[i].max_health) + v
	health += v
	update_health_bar()


## Proyectil que sale de `from` hacia `tgt` y siempre acierta (rebotes, ruleta…).
func spawn_bullet(from: Vector2, tgt: Node2D, info: Dictionary, cosmetic: bool = false) -> void:
	var b = BULLET_SCENE.instantiate()
	if has_meta("silent"):
		b.set_meta("silent", true)
	b.kind = WeaponData.Projectile.BALA
	var w: WeaponData = get_active_weapon()
	b.family = w.family if w else WeaponData.Family.PISTOLA
	b.speed = 1400.0 if info.get("golden", false) else 900.0
	b.shooter_team = team
	b.shooter = self
	var inf := info.duplicate()
	inf["attacker"] = self
	b.info = inf
	b.cosmetic = cosmetic
	b.target = tgt
	b.target_pos = tgt.global_position
	b.position = from
	_fx_parent().add_child(b)
	b.reset_physics_interpolation()


## Disparo inmediato contra `e` fuera de la cadencia (Venganza). true si disparó.
func instant_shot(e: Node, txt: String = "") -> bool:
	if reloading or is_busy() or not _is_valid_target(e):
		return false
	if int(stats.magazine) > 0 and ammo <= 0:
		return false
	var d := global_position.distance_to(e.global_position)
	if d < float(stats.get("min_range", 0.0)) or d > get_attack_range() * 1.5 + _body_reach(e):
		return false
	target = e
	_retarget_t = RETARGET_TIME
	if txt != "":
		show_text(txt, Color(1.0, 0.45, 0.35), 12, -2.0)
	attack_cooldown = 0.0
	attack()
	return true


## Saboteador: el arma falla justo cuando la usa por primera vez. true = el golpe no sale (arma blanca, rango IV).
func _spring_sabotage() -> bool:
	var s := sabotage
	sabotage = {}
	sabotage_left = s.duration
	add_buff("sabotaje_cadencia", "fire_rate", -float(s.fire_rate), s.duration)
	add_buff("sabotaje_punteria", "accuracy", -float(s.accuracy), s.duration)
	if s.exposed > 0.0:
		exposed_left = s.duration
		exposed_bonus = s.exposed / TroopStats.PTS
	if s.jam > 0.0:
		_jam = {"factor": s.jam, "max": s.jam_max}
	show_text("🧨 ¡Saboteado!", Color(1.0, 0.65, 0.3), 12, -8.0)
	CombatFX.flash(_fx_parent(), global_position, Color(1.0, 0.7, 0.25, 0.6), 18.0, 0.25)
	if is_melee() and s.block > 0.0:
		attack_cooldown = s.block
		return true
	return false


## Tras un cepo o un cable no pueden volver a inmovilizarlo durante PIN_IMMUNITY s.
func _pin(t: float) -> bool:
	if _pin_immune > 0.0:
		return false
	_pin_immune = t + PIN_IMMUNITY
	return true


## Cable trampa: cae al suelo `stun` s y queda derribado `downed` s (las balas pueden ser letales).
func knockdown(stun: float, downed: float, lethal: float) -> void:
	if not _pin(stun):
		return
	stun_left = maxf(stun_left, stun)
	downed_left = maxf(downed_left, downed)
	downed_lethal = maxf(downed_lethal, lethal)
	_set_lying(true)


## Cepo: clavado `t` s (no se mueve; sí dispara).
func root(t: float) -> void:
	if not _pin(t):
		return
	root_left = maxf(root_left, t)


## Hacerse el muerto: se tira al suelo y nadie le apunta.
func feign_death(t: float) -> void:
	feign_left = t
	_set_lying(true)
	show_text("😵 …", Color(0.8, 0.8, 0.8), 11, -4.0)
	_drop_aggro()


func start_panic(t: float) -> void:
	panic_left = t
	_panic_t = 0.0
	show_text("😱 ¡Pánico!", Color(1.0, 0.8, 0.4), 12, -8.0)


## Paso fantasma: desaparece `t` s y reaparece cerca; quien le apuntaba pierde el objetivo.
func ghost_step(t: float) -> void:
	var from := global_position
	var f := field_rect(get_tree())
	var to := from
	for _i in 6:
		var cand := from + Vector2.RIGHT.rotated(randf() * TAU) * randf_range(70.0, 110.0)
		if f.has_point(cand):
			to = cand
			break
	CombatFX.flash(_fx_parent(), from, Color(0.75, 0.85, 1.0, 0.6), 24.0, 0.35)
	global_position = to
	reset_physics_interpolation()
	CombatFX.flash(_fx_parent(), to, Color(0.75, 0.85, 1.0, 0.45), 20.0, 0.5)
	camo_left = maxf(camo_left, t)
	set_meta("ghosting", true)
	update_visuals()
	show_text("👻", Color(0.8, 0.9, 1.0), 14, 0.0)
	_drop_aggro()


## Robo de cargador: corre hasta `pos` y se lleva `n` balas (máx. `timeout` s).
func go_steal(pos: Vector2, n: int, timeout: float) -> void:
	_steal_pos = pos
	_steal_ammo = n
	steal_left = timeout
	show_text("🧲 ¡Ese cargador es mío!", Color(1.0, 0.85, 0.4), 10, -6.0)


func _steal_step(delta: float) -> void:
	if global_position.distance_to(_steal_pos) <= 16.0:
		steal_left = 0.0
		ammo += _steal_ammo
		weapon_ammo[active_weapon] = ammo
		reloading = false
		_update_reload_bar()
		show_text("🧲 +%d balas" % _steal_ammo, Color(1.0, 0.9, 0.5), 12, -6.0)
		_move(Vector2.ZERO, delta)
		return
	_move(global_position.direction_to(_steal_pos) * get_effective_speed() * 1.25, delta)


## Pánico útil: zigzag aleatorio sin dejar de disparar.
func _panic_step(delta: float) -> void:
	_panic_t -= delta
	if _panic_t <= 0.0:
		_panic_t = randf_range(0.2, 0.4)
		_panic_dir = Vector2.RIGHT.rotated(randf() * TAU)
	# Da la vuelta antes de llegar al borde del campo, donde frenaría en seco.
	if _field.has_area():
		if global_position.x - _field.position.x < PANIC_EDGE: _panic_dir.x = absf(_panic_dir.x)
		elif _field.end.x - global_position.x < PANIC_EDGE: _panic_dir.x = -absf(_panic_dir.x)
		if global_position.y - _field.position.y < PANIC_EDGE: _panic_dir.y = absf(_panic_dir.y)
		elif _field.end.y - global_position.y < PANIC_EDGE: _panic_dir.y = -absf(_panic_dir.y)
	var speed := get_effective_speed()
	_move(velocity.move_toward(_panic_dir * speed, speed * delta * PANIC_TURN), delta)
	if get_slide_collision_count() > 0:
		# Rebota en el cuerpo que tiene pegado en vez de seguir empujándolo.
		var normal := get_slide_collision(0).get_normal()
		if _panic_dir.dot(normal) < 0.0:
			_panic_dir = _panic_dir.bounce(normal)
	if _is_valid_target(target) and attack_cooldown <= 0.0 and not reloading and not is_throwing():
		var d := global_position.distance_to(target.global_position)
		if d <= get_attack_range() + _body_reach(target) and d >= float(stats.get("min_range", 0.0)):
			attack()


## «Ni muerto me ganas»: muere (o pierde vida, si es jefe) cuando acaba la cuenta.
func doom(delay: float, boss_pct: float) -> void:
	if doom_left > 0.0:
		return
	doom_left = delay
	_doom_boss_pct = boss_pct
	show_text("💀 ¡Condenado!", Color(1.0, 0.35, 0.3), 12, -10.0)
	queue_redraw()


func _doom_strike() -> void:
	CombatFX.flash(_fx_parent(), global_position, Color(0.4, 0.05, 0.05, 0.7), 28.0, 0.4)
	if card != null and card.is_boss:
		show_text("💀 −%d %%" % roundi(_doom_boss_pct * 100.0), Color(1.0, 0.35, 0.3), 14, -10.0)
		take_damage(health * _doom_boss_pct)
	else:
		show_text("💀", Color(1.0, 0.35, 0.3), 18, -10.0)
		take_damage(health + 1.0, true)


## Señuelo o resucitado: entra en combate ya empezado. `duration` 0 = sin límite.
func start_as_summon(duration: float, hp_pct: float) -> void:
	_on_battle_fight_started()
	summon_left = duration
	health = maxf(1.0, get_max_health() * hp_pct)
	update_health_bar()
	update_visuals()
	set_figure_opacity(0.0)
	create_tween().tween_method(set_figure_opacity, 0.0, _base_alpha(), 0.35)


## Los enemigos que le apuntaban buscan otro objetivo.
func _drop_aggro() -> void:
	for t in TroopRegistry.troops(get_tree()):
		if is_instance_valid(t) and t != self and t.get("target") == self:
			t.target = null


## Tumbado en el suelo (derribado o haciéndose el muerto).
var _lying_tween: Tween


func _set_lying(on: bool) -> void:
	if on:
		_interrupt_reload()
	elif _lying:
		_standing_up = 0.2
	if on:
		_clear_blast()
	if on == _lying or rig == null:
		_lying = on
		return
	_lying = on
	queue_redraw()
	var ang := (PI * 0.47) * (1.0 if team == Team.PLAYER else -1.0)
	if _lying_tween and _lying_tween.is_valid():
		_lying_tween.kill()
	_lying_tween = create_tween()
	_lying_tween.tween_property(rig, "rotation", ang if on else 0.0, 0.2).set_trans(Tween.TRANS_QUAD)
	_lying_tween.parallel().tween_property(rig, "position:y", _sprite_height * 0.25 if on else 0.0, 0.2)


## Segunda piel: franja azul clara encima de la barra de vida con el escudo que queda.
func _update_shield_bar(bar: ProgressBar) -> void:
	var r: ColorRect = bar.get_node_or_null("Shield")
	if shield <= 0.5:
		if r:
			r.visible = false
		return
	if r == null:
		r = ColorRect.new()
		r.name = "Shield"
		r.color = Color(0.6, 0.85, 1.0, 0.95)
		r.mouse_filter = Control.MOUSE_FILTER_IGNORE
		bar.add_child(r)
	r.visible = true
	r.position = Vector2(0, -3)
	r.size = Vector2(bar.size.x * clampf(shield / maxf(1.0, get_max_health()), 0.0, 1.0), 2)


## Relevo con un compañero (Cambio de sitio): salto rápido hasta su puesto, sin chocar con nadie.
func trade_place(to: Vector2) -> void:
	var tw := create_tween()
	tw.tween_method(func(p: Vector2):
		if not is_dead:
			global_position = p, global_position, to, 0.24).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	if rig:
		rig.hop()


## Salto corto a `to` (Retirada táctica): no se interrumpe la recarga.
func hop_to(to: Vector2) -> void:
	CombatFX.flash(_fx_parent(), global_position + Vector2(0, 18), Color(0.8, 0.75, 0.6, 0.5), 14.0, 0.25)
	# Pasa entre los suyos, pero no atraviesa a un rival: cae justo delante.
	var probe := PhysicsTestMotionParameters2D.new()
	probe.from = global_transform
	probe.motion = to - global_position
	var own: Array[RID] = []
	for t in TroopRegistry.troops(get_tree()):
		if is_instance_valid(t) and t != self and t.team == team:
			own.append(t.get_rid())
	probe.exclude_bodies = own
	var hit := PhysicsTestMotionResult2D.new()
	if PhysicsServer2D.body_test_motion(get_rid(), probe, hit):
		to = global_position + hit.get_travel()
	var tw := create_tween()
	tw.tween_method(func(p: Vector2):
		if not is_dead:
			global_position = p, global_position, to, 0.2).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	if rig:
		rig.hop()
	show_text("↩ ¡Atrás!", Color(0.6, 0.9, 1.0), 10, 4.0)
