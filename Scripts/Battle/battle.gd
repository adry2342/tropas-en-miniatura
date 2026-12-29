class_name BattleController
extends Node2D

const GAME_OVER_PANEL_SCENE = preload("res://Scenes/UI/game_over_panel.tscn")
const PREP_UI_SCENE = preload("res://Scenes/UI/prep_ui.tscn")
const REWARD_SCREEN_SCENE = preload("res://Scenes/UI/reward_screen.tscn")
const TROOP_SCENE = preload("res://Scenes/Troops/troop.tscn")
const ROSTER_UI_SCRIPT = preload("res://Scripts/UI/troop_roster_ui.gd")
const DETAIL_PANEL_SCRIPT = preload("res://Scripts/UI/troop_detail_panel.gd")
const HEATMAP_SCRIPT = preload("res://Scripts/Battle/enemy_heatmap.gd")
const RECRUIT_SHOP_SCENE = preload("res://Scenes/UI/recruit_shop.tscn")
const HOVER_CARD_SCRIPT = preload("res://Scripts/UI/troop_hover_card.gd")
const BOSS_HP_MULT := 2.1
## Solo para pruebas y capturas: obliga a usar un mapa.
static var forced_map := ""
const BOSS_DMG_MULT := 1.5
const ENEMY_VARIANCE := 0.15
# Equilibrado v3 (simulador de partida completa _dev/run_sim.tscn, informe _dev/balance_v3.md)
const PROV_HP_PER_ROUND := 0.04   # v4: curva más plana para partidas de ~30 rondas (antes 0.065)
const PROV_DMG_PER_ROUND := 0.035 # v4: antes 0.055
const PROV_MAX_ENEMIES := 6
const PROV_MIN_ENEMIES_EVERY := 10.0 # +1 enemigo mínimo cada N rondas
const PROV_MAX_ENEMIES_EVERY := 8.0 # +1 enemigo máximo cada N rondas
const PROV_ELITE_EXTRA_ENEMIES := 1
const PROV_ELITE_HP := 1.0
const PROV_ELITE_DMG := 1.0
const PROV_BOSS_ESCORT_EVERY := 7.0 # +1 escolta del jefe cada N rondas
const PROV_BOSS_MAX := 4
# v4 — Presupuesto de poder enemigo por ronda (Σ vida × DPS de la oleada). Cada oleada se genera
# con su composición aleatoria (número, armas, niveles, especialidades) y después se ESCALA para
# que su poder total sea power_budget(ronda) ±10 %. Así la dificultad sube de forma suave y
# predecible, y un ejército mejor jugado gana con más margen. Ajustado con _dev/run_sim.tscn
# para partidas de ~30 rondas (cuadrática suave: muro hacia la ronda 30–40).
const POWER_BASE := 600.0
const POWER_LINEAR := 125.0
const POWER_QUAD := 5.4
const POWER_JITTER := 0.1
## Refuerzo de las batallas normales y de élite de las primeras rondas, donde el jugador llegaba a triplicar a la oleada.
const POWER_EARLY := 0.25
const POWER_ELITE := 1.3
const POWER_SECTOR := 1.5
const POWER_FINAL := 3.2

var is_battle_over: bool = false
var is_battle_started: bool = false
## true desde que cae el último enemigo hasta que sale el cartel de victoria.
var victory_pending: bool = false
var _victory_rewards_applied: bool = false
var heatmap: EnemyHeatmap = null # Mapa de calor que oculta a los enemigos durante la planificación
var intel_label: Label = null # Aviso en la zona enemiga cuando no hay radioperador
var _intel_t: float = 0.0
var _status_t: float = 0.0
const Terrain = preload("res://Scripts/Battle/terrain_hazards.gd")
var hazards: Terrain
var _grid_cache: Node
const RADIO_SPECIALTY := "comunicaciones"
const EndlessWaves = preload("res://Scripts/Battle/endless_waves.gd")
var _endless: EndlessWaves
var endless_wave: int:
	get: return _endless.wave if _endless else 0
var endless_waves: int:
	get: return _endless.waves if _endless else 0
var endless_reserves: int:
	get: return _endless.reserves if _endless else 0
var endless_arriving: bool:
	get: return _endless != null and _endless.arriving


func _ready() -> void:
	var gsm := get_node_or_null("/root/GameStateManager")
	if gsm and gsm.has_method("set_active_battle"):
		gsm.set_active_battle(self)
	var forfeited_combat: bool = gsm != null and gsm.run_phase == GameStateManager.PHASE_COMBAT

	# Las tropas más cercanas (abajo) tapan a las lejanas
	y_sort_enabled = true
	# Mapa de esta ronda (capa más baja, se mantiene en el combate)
	var map := Biome.create(current_map(), GameStateManager.map_seed, GameStateManager.current_stage)
	map.name = "Biome"
	get_grid().chalk = map.chalk()
	preload("res://Scripts/Troops/equipment_art.gd").warm()
	FxArt.warm()
	add_child(map)

	if gsm and gsm.endless_active:
		_endless = EndlessWaves.new()
		add_child(_endless)
		if forfeited_combat:
			is_battle_started = true
			_trigger_game_over(false)
			return

	if forfeited_combat:
		_setup_enemy_wave()
		_restore_persisted_troops()
		for troop in get_tree().get_nodes_in_group("troops"):
			if is_instance_valid(troop) and "is_battle_started" in troop:
				troop.is_battle_started = true
		var grid_forfeit := get_grid()
		if grid_forfeit:
			grid_forfeit.hide()
		is_battle_started = true
		_trigger_game_over(false, "El combate quedó interrumpido al cerrar el juego.")
		return

	var bus = get_node_or_null("/root/EventBus")
	if bus:
		bus.battle_fight_started.connect(_on_fight_started)

	var danger_cells := Terrain.roll(gsm.map_seed, gsm.current_stage)
	if not danger_cells.is_empty():
		hazards = Terrain.new()
		add_child(hazards)
		hazards.setup(get_grid(), current_map(), danger_cells)

	var prep_ui = PREP_UI_SCENE.instantiate()
	if hazards:
		prep_ui.deployment_started.connect(hazards.hide_tips)
	add_child(prep_ui)

	# Ejército (abajo, centrado; incluye la reserva) y submenú de personaje
	add_child(ROSTER_UI_SCRIPT.new())
	add_child(DETAIL_PANEL_SCRIPT.new())
	add_child(RECRUIT_SHOP_SCENE.instantiate())
	# Ficha rápida al dejar el ratón sobre una tropa (armas, objetos y habilidades)
	var hover = HOVER_CARD_SCRIPT.new()
	hover.name = "TroopHoverCard"
	add_child(hover)
	# Monedero del combate: las monedas de cada baja vuelan hasta él
	var purse := CoinPurseHud.new()
	purse.name = "CoinPurseHud"
	add_child(purse)

	_setup_enemy_wave()
	match gsm.current_node_type if gsm else "":
		"Jefe de Sector":
			Audio.music(&"boss")
		"Jefe Final":
			Audio.music(&"final_boss")
		_:
			Audio.music(&"battle")
	ShopSystem.ensure_all_offers()
	_hide_enemies_behind_heatmap()
	_restore_persisted_troops()

	for troop in get_tree().get_nodes_in_group("troops"):
		_connect_troop(troop)

	get_tree().node_added.connect(_on_node_added)

	if gsm:
		gsm.run_phase = GameStateManager.PHASE_PLANNING
		gsm.save_run()
	call_deferred("_reopen_pending_level_up")
	if not _endless and gsm and gsm.current_stage == 1 and not ProfileManager.battle_tutorial_done:
		add_child(preload("res://Scripts/UI/battle_tutorial.gd").new())


## La primera batalla con guía se juega siempre en la pradera, la más limpia para aprender.
static func current_map() -> String:
	if forced_map != "":
		return forced_map
	if not GameStateManager.endless_active and not ProfileManager.battle_tutorial_done and GameStateManager.current_stage <= Biome.ROUNDS_PER_MAP:
		return "pradera"
	return Biome.map_for(GameStateManager.map_seed, GameStateManager.current_stage)


func _exit_tree() -> void:
	var gsm := get_node_or_null("/root/GameStateManager")
	if gsm and gsm.has_method("clear_active_battle"):
		gsm.clear_active_battle(self)


func _on_fight_started() -> void:
	is_battle_started = true
	var gsm = get_node_or_null("/root/GameStateManager")
	if gsm:
		gsm.begin_round_tracking()
	_reveal_enemies()
	if hazards:
		hazards.begin()
	Audio.sfx(&"battle_start")
	if gsm and gsm.current_node_type in ["Jefe Final", "Jefe de Sector"]:
		Audio.sfx(&"boss_appear")
	# Instantánea del despliegue: casillas, niveles y objetos de TODAS las tropas (también las que mueran)
	_save_active_player_troops()
	if gsm:
		gsm.run_phase = GameStateManager.PHASE_COMBAT
		gsm.save_run()
	add_child(preload("res://Scripts/UI/golden_orders.gd").new())


## Si alguna tropa del jugador tenía una subida de nivel pagada sin elegir, reabre su elección al reanudar.
func _reopen_pending_level_up() -> void:
	if not is_inside_tree() or is_battle_started or is_battle_over:
		return
	for troop in get_tree().get_nodes_in_group("troops"):
		if not is_instance_valid(troop) or troop.is_queued_for_deletion():
			continue
		if troop.team != troop.Team.PLAYER or troop.has_meta("is_drag_preview") or troop.has_meta("summon"):
			continue
		var c = troop.get("card")
		if c is TroopCard and not (c as TroopCard).pending_offers.is_empty():
			EventBus.troop_inspect_requested.emit(troop)
			return
	var gsm := get_node_or_null("/root/GameStateManager")
	if gsm == null:
		return
	for card in gsm.get_bench_cards():
		if card != null and not card.pending_offers.is_empty():
			EventBus.troop_card_inspect_requested.emit(card)
			return


func _restore_persisted_troops() -> void:
	var gsm = get_node_or_null("/root/GameStateManager")
	if not gsm or gsm.deployed_troops_data.is_empty():
		return

	if OS.is_debug_build():
		print("Restaurando tropas desplegadas en rondas anteriores: ", gsm.deployed_troops_data.size())

	var grid = get_grid()
	var used_cells: Dictionary = {}
	for troop_saved in gsm.deployed_troops_data:
		var saved_card: TroopCard = troop_saved.get("card")
		if saved_card == null:
			continue
		var new_troop = TROOP_SCENE.instantiate()
		new_troop.team = new_troop.Team.PLAYER
		new_troop.setup(saved_card)
		add_child(new_troop)
		# Se restaura por ÍNDICE de casilla: así sobrevive a cambios de tamaño de ventana o de cuadrícula
		var cell: int = int(troop_saved.get("cell", -1))
		if grid and cell >= 0 and cell < grid.grid_cells.size() and not used_cells.has(cell):
			new_troop.global_position = grid.grid_cells[cell]
			used_cells[cell] = true
		elif grid and grid.has_method("get_nearest_free_position"):
			var fallback_pos: Vector2 = troop_saved.get("position", Vector2(160, 240))
			var free_pos: Vector2 = grid.get_nearest_free_position(fallback_pos, new_troop)
			new_troop.global_position = free_pos if free_pos != Vector2.INF else fallback_pos
			var free_cell: int = grid.cell_index_of(new_troop.global_position)
			if free_cell >= 0:
				used_cells[free_cell] = true
		else:
			new_troop.global_position = troop_saved.get("position", Vector2(160, 240))
		new_troop.reset_physics_interpolation()


func _process(delta: float) -> void:
	if victory_pending:
		_advance_victory(delta)
		return
	if is_battle_started and not is_battle_over:
		_status_t -= delta
		if _status_t <= 0.0:
			_status_t = 0.25
			_check_battle_status()
	elif not is_battle_started:
		_intel_t -= delta
		if _intel_t <= 0.0:
			_intel_t = 0.25
			update_intel()


## Nivel del mejor Radioperador del jugador DESPLEGADO en el tablero (0 si no hay; la reserva no cuenta).
func radio_operator_level() -> int:
	var best: int = 0
	for t in get_tree().get_nodes_in_group("troops"):
		if not is_instance_valid(t) or t.is_queued_for_deletion() or t.has_meta("is_drag_preview"):
			continue
		if "team" in t and t.team == t.Team.PLAYER and t.card and t.card.specialty \
				and t.card.specialty.id == RADIO_SPECIALTY:
			best = maxi(best, t.card.level)
	return best


## Inteligencia de la planificación (v4): el mapa de calor del enemigo solo se ve con un
## Radioperador desplegado. Sin él, la zona enemiga es una incógnita.
func update_intel() -> void:
	var level := radio_operator_level()
	var radio := level > 0
	var rank := SpecialtyProgression.current_rank(RADIO_SPECIALTY) if radio else 0
	if is_instance_valid(heatmap):
		heatmap.set_radio_level(level, rank)
	if intel_label == null or not is_instance_valid(intel_label):
		intel_label = Label.new()
		intel_label.name = "IntelLabel"
		intel_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		intel_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		intel_label.add_theme_font_override("font", UiKit.face())
		intel_label.add_theme_font_size_override("font_size", 14)
		intel_label.add_theme_color_override("font_outline_color", UiKit.INK)
		intel_label.add_theme_constant_override("outline_size", 5)
		intel_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		intel_label.z_index = 5
		var plate := StyleBoxFlat.new() # el horizonte de cada mapa es distinto: el texto lleva su propio fondo
		plate.bg_color = Color(UiKit.INK, 0.82)
		plate.set_corner_radius_all(11)
		plate.content_margin_left = 14.0
		plate.content_margin_right = 14.0
		plate.content_margin_top = 3.0
		plate.content_margin_bottom = 4.0
		intel_label.add_theme_stylebox_override("normal", plate)
		add_child(intel_label)
	var grid = get_grid()
	var er: Rect2 = grid.get_enemy_rect() if grid and grid.has_method("get_enemy_rect") else Rect2(760, 60, 360, 400)
	if radio:
		var clues: String = ["zona aproximada", "recuento por franjas", "casillas exactas", "casillas, armas y oficios", "ficha completa"][clampi(rank, 0, 4)]
		intel_label.text = "Radar · %s" % clues
		intel_label.add_theme_color_override("font_color", Color(0.72, 1.0, 0.92))
	else:
		intel_label.text = "Sin Radioperador en el tablero\nno sabes dónde está el enemigo"
		intel_label.add_theme_color_override("font_color", Color(1.0, 0.95, 0.85))
	intel_label.size = Vector2.ZERO
	intel_label.size = intel_label.get_combined_minimum_size()
	intel_label.position = Vector2(er.get_center().x, er.position.y + 12.0 if radio or hazards else er.get_center().y + 22.0) - intel_label.size * 0.5


func _setup_enemy_wave() -> void:
	if _endless:
		_endless.spawn_enemies()
		return
	var gsm = get_node_or_null("/root/GameStateManager")
	var stage: int = gsm.current_stage if gsm else 1
	var node_type: String = gsm.current_node_type if gsm else "Batalla Normal"
	var is_boss: bool = (node_type == "Jefe Final")
	var is_subboss: bool = (node_type == "Jefe de Sector")
	var is_elite: bool = (node_type == "Batalla Élite")

	# Eliminar enemigos previos si existían en la escena
	if has_node("EnemyTroop"):
		$EnemyTroop.queue_free()

	for child in get_children():
		if child.is_in_group("troops") and child.has_method("get_max_health") and child.team == child.Team.ENEMY:
			child.queue_free()

	# Cuadrícula enemiga (invisible): espejo de la del jugador. Cada enemigo ocupa una casilla distinta.
	var enemy_cells: Array[Vector2] = get_enemy_cells()

	# Si ya había oleada fijada para esta ronda (p. ej. al reanudar), se reutiliza sin volver a sortear.
	if gsm and not gsm.enemy_wave_data.is_empty() and gsm.enemy_wave_stage == stage and gsm.enemy_wave_node_type == node_type:
		var used_cells: Dictionary = {}
		for i in range(gsm.enemy_wave_data.size()):
			var entry: Dictionary = gsm.enemy_wave_data[i]
			var saved_card: TroopCard = entry.get("card")
			if saved_card == null:
				continue
			var enemy_card: TroopCard = saved_card.duplicate_card()
			enemy_card.is_enemy = true
			var leader: bool = bool(entry.get("is_leader", enemy_card.is_boss))
			var cell_idx: int = clampi(int(entry.get("cell", i % enemy_cells.size())), 0, enemy_cells.size() - 1)
			if used_cells.has(cell_idx):
				for cand in range(enemy_cells.size()):
					if not used_cells.has(cand):
						cell_idx = cand
						break
			used_cells[cell_idx] = true
			var enemy = TROOP_SCENE.instantiate()
			enemy.team = enemy.Team.ENEMY
			enemy.setup(enemy_card)
			add_child(enemy)
			enemy.global_position = enemy_cells[cell_idx]
			enemy.reset_physics_interpolation()
			enemy.name = "Jefe_Enemigo" if leader else "Enemigo_%d" % (i + 1)
		return

	randomize()
	var diff: Dictionary = difficulty_for(stage, is_elite)

	# 2. Cantidad de enemigos
	var enemy_count: int = 1
	if is_boss or is_subboss:
		enemy_count = diff.boss_count # Jefe + escoltas
	else:
		enemy_count = randi_range(diff.min_enemies, diff.max_enemies)

	if OS.is_debug_build():
		print("Generando oleada procedimental [%s] - Etapa: %d | Enemigos: %d" % [node_type, stage, enemy_count])

	var cell_indices: Array[int] = []
	for idx in range(enemy_cells.size()):
		cell_indices.append(idx)
	cell_indices.shuffle()

	# 3. Generar la oleada: cada enemigo es un TroopCard único (UnitFactory); luego se escala al presupuesto
	var cards: Array[TroopCard] = []
	for i in range(enemy_count):
		var leader: bool = (is_boss or is_subboss) and i == 0
		var enemy_card: TroopCard = UnitFactory.make_enemy(stage, is_elite, leader)
		if leader and is_subboss:
			apply_subboss(enemy_card, diff, stage)
		else:
			apply_difficulty(enemy_card, diff, leader)
		cards.append(enemy_card)
	normalize_wave(cards, power_budget(stage, node_type) * randf_range(1.0 - POWER_JITTER, 1.0 + POWER_JITTER), stage if is_subboss else 0)

	var persisted_wave: Array = []
	for i in range(cards.size()):
		var leader: bool = (is_boss or is_subboss) and i == 0
		var enemy_card: TroopCard = cards[i]
		var cell_idx: int = cell_indices[i % cell_indices.size()]
		persisted_wave.append({
			"card": enemy_card.duplicate_card(),
			"cell": cell_idx,
			"is_leader": leader,
		})
		var enemy = TROOP_SCENE.instantiate()
		enemy.team = enemy.Team.ENEMY
		enemy.setup(enemy_card)
		add_child(enemy)
		# Casilla aleatoria libre de la cuadrícula enemiga
		enemy.global_position = enemy_cells[cell_idx]
		enemy.reset_physics_interpolation()
		enemy.name = "Jefe_Enemigo" if leader else "Enemigo_%d" % (i + 1)

	if gsm:
		gsm.enemy_wave_data = persisted_wave
		gsm.enemy_wave_stage = stage
		gsm.enemy_wave_node_type = node_type


## Jefe de Sector (cada 10 rondas): vida FIJA (Economy.subboss_hp) y daño sin variación aleatoria,
## para que el jugador sepa qué obstáculo le espera en las rondas 10, 20, 30…
static func apply_subboss(card: TroopCard, diff: Dictionary, stage: int) -> void:
	card.is_boss = true
	card.unit_name = "Cmdte. " + card.unit_name
	card.base_damage *= float(diff.dmg_mult) * BOSS_DMG_MULT
	var target: float = Economy.subboss_hp(stage)
	var b: float = card.base_health
	var with_base: float = float(TroopStats.compute(card).max_health)
	card.base_health = 0.0
	var flat: float = float(TroopStats.compute(card).max_health) # parte fija (objetos/habilidades +vida)
	card.base_health = b * maxf(0.05, (target - flat) / maxf(1.0, with_base - flat))


## Poder objetivo de una oleada (Σ vida × DPS) para la ronda y tipo de combate.
static func power_budget(round_number: int, node_type: String = "Batalla Normal") -> float:
	var x: float = maxf(0.0, float(round_number - 1))
	var p: float = POWER_BASE + POWER_LINEAR * x + POWER_QUAD * x * x
	match node_type:
		"Batalla Élite": p *= POWER_ELITE
		"Jefe de Sector": p *= POWER_SECTOR
		"Jefe Final": p *= POWER_FINAL
	match node_type: # la élite recibe la mitad: ya partía de más arriba y conserva su ventaja
		"Batalla Normal": p *= early_boost(round_number)
		"Batalla Élite": p *= lerpf(1.0, early_boost(round_number), 0.5)
	return p


## De ×1 en la ronda 1 a ×1,25 entre la 4 y la 10, y otra vez ×1 desde la 20.
static func early_boost(round_number: int) -> float:
	return 1.0 + POWER_EARLY * smoothstep(1.0, 4.0, round_number) * (1.0 - smoothstep(10.0, 20.0, round_number))


static func card_power(card: TroopCard) -> float:
	var st := TroopStats.compute(card)
	return float(st.max_health) * float(st.dps)


## Escala vida y daño de toda la oleada para que su poder total sea `target`. Se reparte por
## igual (×√k a vida y a daño), así se conserva la composición. Si `subboss_stage` > 0, el jefe
## de sector (cards[0]) recupera su vida FIJA y compensa con el daño.
static func normalize_wave(cards: Array[TroopCard], target: float, subboss_stage: int = 0) -> void:
	# Dos pasadas: la vida plana de objetos/habilidades no escala, la 2.ª corrige el resto
	for _pass in 2:
		var total := 0.0
		for c in cards:
			total += card_power(c)
		if total <= 0.0 or target <= 0.0:
			return
		var k: float = sqrt(target / total)
		for c in cards:
			c.base_health *= k
			c.base_damage *= k
	if subboss_stage > 0 and not cards.is_empty():
		var leader: TroopCard = cards[0]
		var want: float = card_power(leader)
		_fix_subboss_hp(leader, subboss_stage)
		var now: float = card_power(leader)
		if now > 0.0:
			leader.base_damage *= clampf(want / now, 0.25, 4.0)


static func _fix_subboss_hp(card: TroopCard, stage: int) -> void:
	var target: float = Economy.subboss_hp(stage)
	var b: float = card.base_health
	var with_base: float = float(TroopStats.compute(card).max_health)
	card.base_health = 0.0
	var flat: float = float(TroopStats.compute(card).max_health)
	card.base_health = b * maxf(0.05, (target - flat) / maxf(1.0, with_base - flat))


## Aplica la dificultad de la ronda (±15 % de variación) al card de un enemigo. El jefe, además, ×BOSS_HP_MULT vida y ×BOSS_DMG_MULT daño.
static func apply_difficulty(enemy_card: TroopCard, diff: Dictionary, is_boss_leader: bool = false) -> void:
	var variance: float = randf_range(1.0 - ENEMY_VARIANCE, 1.0 + ENEMY_VARIANCE)
	enemy_card.base_health *= float(diff.hp_mult) * variance * (BOSS_HP_MULT if is_boss_leader else 1.0)
	enemy_card.base_damage *= float(diff.dmg_mult) * variance * (BOSS_DMG_MULT if is_boss_leader else 1.0)
	if is_boss_leader:
		enemy_card.is_boss = true


## Dificultad incremental de una ronda. Sube poco a poco y no tiene tope de rondas.
static func difficulty_for(round_number: int, is_elite: bool = false) -> Dictionary:
	var r: int = maxi(round_number, 1) - 1
	# PROVISIONAL (pre-balance QA): los enemigos ya suben de nivel con UnitFactory, así que el
	# multiplicador por ronda es suave (antes +10 % vida / +7 % daño y entre 1 + r/4 y 2 + r/2 enemigos, tope 8).
	var hp_mult: float = 1.0 + r * PROV_HP_PER_ROUND
	var dmg_mult: float = 1.0 + r * PROV_DMG_PER_ROUND
	var min_enemies: int = 1 + int(r / PROV_MIN_ENEMIES_EVERY)
	var max_enemies: int = 2 + int(r / PROV_MAX_ENEMIES_EVERY)
	if is_elite:
		hp_mult *= PROV_ELITE_HP
		dmg_mult *= PROV_ELITE_DMG
		max_enemies += PROV_ELITE_EXTRA_ENEMIES
	max_enemies = mini(max_enemies, PROV_MAX_ENEMIES)
	min_enemies = mini(min_enemies, max_enemies)
	return {
		"hp_mult": hp_mult,
		"dmg_mult": dmg_mult,
		"min_enemies": min_enemies,
		"max_enemies": max_enemies,
		"boss_count": mini(1 + int((r + 1) / PROV_BOSS_ESCORT_EVERY), PROV_BOSS_MAX), # Jefe + escoltas que crecen con la ronda
	}


## Planificación: los enemigos no se ven; en su lugar hay un mapa de calor de dónde pueden estar.
func _hide_enemies_behind_heatmap() -> void:
	var enemies := get_enemies()
	for enemy in enemies:
		enemy.visible = false
	if enemies.is_empty():
		return
	heatmap = HEATMAP_SCRIPT.new()
	heatmap.name = "EnemyHeatmap"
	add_child(heatmap)
	var gsm = get_node_or_null("/root/GameStateManager")
	var elite: bool = gsm != null and gsm.current_node_type == "Batalla Élite"
	heatmap.build(get_grid(), enemies, elite)
	update_intel()


## Combate: se quita el mapa de calor (se desvanece solo) y aparecen los enemigos.
func _reveal_enemies() -> void:
	for enemy in get_enemies():
		if not enemy.visible: # Al iniciar sin animación (simulaciones).
			enemy.visible = true
			enemy.fade_to(0.0)
			enemy.create_tween().tween_method(enemy.fade_to, 0.0, 1.0, 0.3)
	heatmap = null
	if is_instance_valid(intel_label):
		intel_label.queue_free()
		intel_label = null


func get_enemies() -> Array:
	var list: Array = []
	for child in get_children():
		if child.is_in_group("troops") and not child.is_queued_for_deletion() \
				and "team" in child and child.team == child.Team.ENEMY:
			list.append(child)
	return list


func get_grid() -> Node:
	if not is_instance_valid(_grid_cache):
		_grid_cache = find_child("DeploymentGrid", true, false)
	return _grid_cache


## Casillas de la zona enemiga: la cuadrícula del jugador reflejada en horizontal (mismas filas y
## columnas, al otro lado). La dibuja DeploymentGrid en tono rojizo; los enemigos se reparten por ella.
func get_enemy_cells() -> Array[Vector2]:
	var cells: Array[Vector2] = []
	var player_grid = get_grid()
	if player_grid and player_grid.has_method("get_enemy_cells"):
		cells = player_grid.get_enemy_cells()
	elif player_grid and not player_grid.grid_cells.is_empty():
		for cell in player_grid.grid_cells:
			cells.append(Vector2(DeploymentGrid.FIELD.x - cell.x, cell.y))
	if cells.is_empty():
		cells.append(Vector2(900.0, 300.0)) # Sin cuadrícula del jugador: una única posición de respaldo
	return cells


func _on_node_added(node: Node) -> void:
	if node.is_in_group("troops"):
		TroopRegistry.invalidate()
		_connect_troop(node)


func _connect_troop(troop: Node) -> void:
	if troop.has_signal("died") and not troop.died.is_connected(_on_troop_died):
		troop.died.connect(_on_troop_died)


func _on_troop_died(_troop: Node) -> void:
	if is_battle_over:
		return

	# Señuelos y resucitados (habilidades) no son bajas de nadie ni dan recompensa
	if is_instance_valid(_troop) and _troop.has_meta("summon"):
		call_deferred("_check_battle_status")
		return
	# Registrar bajas y emitir eventos si la batalla ha empezado
	if is_battle_started and is_instance_valid(_troop):
		var troop = _troop
		var gsm = get_node_or_null("/root/GameStateManager")

		if troop.team == troop.Team.ENEMY and gsm:
			# Leer card y posición ANTES de que se libere
			_critical_hits += troop.lethal_received
			var enemy_card: TroopCard = troop.card
			var enemy_pos: Vector2 = troop.global_position
			var coins: int = gsm.register_enemy_kill(enemy_card, gsm.current_node_type)
			EventBus.enemy_reward.emit(enemy_pos, coins)
			# Texto flotante dorado "+%d 💰" sobre el enemigo (un poco por encima)
			CombatFX.text(self, enemy_pos + Vector2(0, -20), "+%d 💰" % coins, Color(1.0, 0.85, 0.2), 16)
		elif troop.team == troop.Team.PLAYER and gsm:
			gsm.register_player_loss()

	call_deferred("_check_battle_status")


func _check_battle_status() -> void:
	if is_battle_over or endless_arriving or not is_inside_tree(): # puede llegar diferida tras salir del árbol
		return
	
	var player_count: int = 0
	var enemy_count: int = 0
	
	for troop in get_tree().get_nodes_in_group("troops"):
		if not is_instance_valid(troop) or troop.is_queued_for_deletion():
			continue
		if troop.has_meta("summon"):
			continue # señuelos y resucitados no deciden el combate
		
		if troop.team == troop.Team.PLAYER:
			player_count += 1
		elif troop.team == troop.Team.ENEMY:
			enemy_count += 1
	
	if is_battle_started:
		if _endless:
			if get_tree().paused:
				return
			if player_count == 0 and endless_reserves == 0:
				_trigger_game_over(false)
			elif enemy_count == 0 and endless_wave == endless_waves:
				_begin_victory()
			elif player_count == 0 or enemy_count == 0:
				_endless.reinforce(player_count == 0, enemy_count == 0)
			return
		if player_count == 0 and enemy_count == 0:
			_trigger_game_over(false)
		elif player_count == 0:
			_trigger_game_over(false)
		elif enemy_count == 0:
			_begin_victory()


func _save_active_player_troops() -> void:
	var gsm = get_node_or_null("/root/GameStateManager")
	if not gsm:
		return
	
	var active_player_troops: Array = []
	for troop in get_tree().get_nodes_in_group("troops"):
		if is_instance_valid(troop) and not troop.is_queued_for_deletion() and troop.team == troop.Team.PLAYER and not troop.has_meta("is_drag_preview") and not troop.has_meta("summon"):
			active_player_troops.append(troop)
	
	gsm.save_deployed_troops(active_player_troops)
	# Además de la posición se guarda el índice de casilla (más robusto entre rondas)
	var grid = get_grid()
	if grid and grid.has_method("cell_index_of"):
		for entry in gsm.deployed_troops_data:
			entry["cell"] = grid.cell_index_of(entry.get("position", Vector2.INF))


## Los resultados quedan cerrados al caer el último enemigo.
var _winners: Array = []
var _cheer_time := 0.0
var _critical_hits := 0
const CHEER_SECONDS := 2.45

func _apply_victory_rewards_once() -> void:
	if _victory_rewards_applied:
		return
	_victory_rewards_applied = true
	var gsm := get_node_or_null("/root/GameStateManager")
	if gsm:
		var result: Dictionary = gsm.apply_victory_rewards(gsm.current_node_type)
		result["losses"] = gsm.round_player_losses
		result["critical_hits"] = _critical_hits


func _begin_victory() -> void:
	if is_battle_over:
		return
	is_battle_over = true
	victory_pending = true
	Audio.stop_combat_sfx()
	Audio.music(&"victory", 0.3)
	Audio.sfx(&"victory")
	var gsm := get_node_or_null("/root/GameStateManager")
	if _endless:
		_endless.resolve(true)
	else:
		_apply_victory_rewards_once()
	if gsm and not _endless:
		if gsm.is_boss_stage():
			gsm.finish_run()
		else:
			gsm.save_post_victory_next_round()
	var moves := [0,1,2,3,4,5]
	moves.shuffle()
	var exits := [0,1,2,3,4,5]
	exits.shuffle()
	for troop in get_tree().get_nodes_in_group("troops"):
		if troop.is_queued_for_deletion() or troop.is_dead:
			continue
		if troop.has_meta("summon") or troop.has_meta("is_drag_preview"):
			troop.hide()
			troop.set_physics_process(false)
			continue
		if troop.team != troop.Team.PLAYER:
			continue
		troop.celebrating = true
		troop.set_physics_process(false)
		troop.input_pickable = false
		troop.velocity = Vector2.ZERO
		troop.modulate = Color.WHITE
		troop.queue_redraw()
		for child in troop.get_children():
			if child is Control:
				child.hide()
		if troop.rig:
			troop.rig.modulate = Color.WHITE
			troop.rig.start_cheer()
		var i := _winners.size()
		var move: int = moves[i % 6]
		# Dejar sitio para el deslizamiento cerca del borde izquierdo.
		if move == 0 and troop.get_global_transform_with_canvas().origin.x < 96:
			troop.position.x += 82
		_winners.append({"unit": troop, "move": move, "exit_style": exits[i % 6], "delay": (i % 6) * 0.055, "running": false})


func _advance_victory(delta: float) -> void:
	_cheer_time += delta
	var width := get_viewport_rect().size.x
	var finished := true
	for item in _winners:
		var troop = item.unit
		if not is_instance_valid(troop) or not troop.visible:
			continue
		var clock: float = _cheer_time - item.delay
		finished = false
		if clock < 0.0:
			continue
		var run := clock >= CHEER_SECONDS
		if run:
			if not item.running:
				item.running = true
				if item.move == 0 or item.move == 4:
					var displacement := -CHEER_SECONDS * 395.0 if item.move == 0 else 315.0
					if troop.rig:
						troop.position.x += displacement * absf(troop.rig.scale.x)
			var velocity := maxf(420.0, width * 0.54) * smoothstep(0.0, 0.22, clock - CHEER_SECONDS)
			troop.global_position += get_canvas_transform().basis_xform_inv(Vector2(velocity * delta,0))
		if troop.rig:
			troop.rig.cheer(item.move, clock, delta, run, item.exit_style, clock - CHEER_SECONDS)
		if run and troop.get_global_transform_with_canvas().origin.x > width + 130.0:
			troop.hide()
	if finished and _cheer_time >= CHEER_SECONDS:
		_show_reward_screen()


func _show_reward_screen() -> void:
	if not is_inside_tree() or not victory_pending:
		return
	victory_pending = false
	if _endless:
		_endless.return_to_roster()
		return
	_apply_victory_rewards_once()
	var gsm = get_node_or_null("/root/GameStateManager")
	var reward_screen = REWARD_SCREEN_SCENE.instantiate()
	if gsm and gsm.is_boss_stage():
		reward_screen.final_round = true
		reward_screen.continued.connect(_finish_campaign)
	add_child(reward_screen)


func _finish_campaign() -> void:
	var gsm := get_node_or_null("/root/GameStateManager")
	if gsm:
		gsm.finish_run()
	var panel = GAME_OVER_PANEL_SCENE.instantiate()
	add_child(panel)
	panel.setup(true)


func _trigger_game_over(is_victory: bool, reason: String = "") -> void:
	is_battle_over = true
	Audio.stop_combat_sfx()
	Audio.music(&"victory" if is_victory else &"defeat", 0.3)
	Audio.sfx(&"victory" if is_victory else &"defeat")
	var gsm := get_node_or_null("/root/GameStateManager")
	if gsm and not _endless:
		gsm.finish_run()
	for projectile in get_tree().get_nodes_in_group("battle_projectiles"):
		projectile.set_physics_process(false)
	for troop in get_tree().get_nodes_in_group("troops"):
		troop.set_physics_process(false)
	
	if _endless:
		_endless.resolve(false)
		return
	var game_over_panel = GAME_OVER_PANEL_SCENE.instantiate()
	add_child(game_over_panel)
	game_over_panel.setup(is_victory, reason)
