extends Node

const RunSaveScript := preload("res://Scripts/Systems/run_save.gd")

const EndlessSave := preload("res://Scripts/Systems/endless_save.gd")
const ENDLESS_CELLS := [7, 11, 15, 5, 9, 13]
var endless_active := false
var endless_lives := 0
var endless_bought := 0
var endless_army: Array[TroopCard] = []
var endless_veterans: Array[TroopCard] = []
var endless_result := ""
var endless_cells := ENDLESS_CELLS.duplicate()

const PHASE_NONE: String = ""
const PHASE_MAP: String = "map"
const PHASE_PLANNING: String = "planning"
const PHASE_COMBAT: String = "combat"
const PHASE_POST_VICTORY: String = "post_victory"
const AUTOSAVE_DEBOUNCE: float = 0.25

var player_bench: Array = [] # Reserva: TroopCard, ItemData y WeaponData (sueltos)
var deployed_troops_data: Array = [] # Tropas del tablero entre rondas: [{card: TroopCard, position: Vector2, cell: int}]
var shop_offers: Array = [] # Ofertas de la tienda de reclutamiento de esta ronda (las gestiona la UI)
var wins_count: int = 0
var current_stage: int = 1 # Ronda actual (infinitas)
var current_node_type: String = "Batalla Normal"
## Semilla de los mapas de esta operación: decide su orden y sus variaciones (no toca el azar del combate).
var map_seed: int = randi()
## Fase actual de la operación en curso ("" si no hay run activa).
var run_phase: String = PHASE_NONE
## Oleada enemiga fijada para la ronda actual: [{card: TroopCard, cell: int, is_leader: bool}].
var enemy_wave_data: Array = []
var enemy_wave_stage: int = 0
var enemy_wave_node_type: String = ""
## Si es false (o si ProfileManager.persist es false), el autoguardado no toca el disco.
var persist: bool = true
var _autosave_timer: Timer = null
var _run_dirty: bool = false
var _active_battle: Node = null

# --- Rondas infinitas + ruleta del jefe ---
const BOSS_TYPE: String = "Jefe Final"
const ELITE_TYPE: String = "Batalla Élite"
const NORMAL_TYPE: String = "Batalla Normal"
const SUBBOSS_TYPE: String = "Jefe de Sector"
const BOSS_CHANCE_STEP: float = 0.005  # v4.1: +0,5 % por ronda desde BOSS_MIN_ROUND (≈10 % en la ronda 30)
const BOSS_MIN_ROUND: int = 11         # v4.1: tras ganar la ronda 10 (Jefe de Sector) empieza la ruleta
const SUBBOSS_EVERY: int = 10          # Cada 10 rondas (10, 20, 30…) toca un Jefe de Sector fijo
const ELITE_CHANCE: float = 0.2        # Probabilidad de batalla élite (desde la ronda 3)
var boss_chance: float = 0.0
var rolled_round: int = 0              # Ronda para la que ya se giró la ruleta (no se repite)
var last_roll_was_boss: bool = false
## Jefes de Sector derrotados en esta run (para las Medallas de mando al terminar).
var subbosses_defeated: int = 0
## Órdenes doradas en descanso: id -> ronda en la que vuelven a estar listas.
var order_ready: Dictionary = {}
## Mecánico que sale en minimoto (null = todos a pie). No se guarda con la partida.
var bike_card: TroopCard = null
## Medallas de mando ganadas en esta run (se suman al perfil en cuanto cae cada jefe).
var run_medals: int = 0
var coins: int = 0
var command_points: int = 0
## Alias de compatibilidad: el código nuevo usa `coins`.
var gold: int:
	get:
		return coins
	set(v):
		coins = v

# --- Seguimiento de ronda ---
var round_kills: int = 0
var round_kill_coins: int = 0
var round_player_losses: int = 0
var last_round_summary: Dictionary = {}

# --- Intendencia (estado; la lógica de tiradas es de ShopSystem) ---
var equipment_offers: Array = [] # ItemData / WeaponData / null (vendido)
var reroll_count: int = 0

# true mientras hay un menú modal abierto (bloquea el arrastre de tropas en el tablero)
var ui_blocking: bool = false

const MAX_DEPLOYED_TROOPS: int = 6


func _ready() -> void:
	_autosave_timer = Timer.new()
	_autosave_timer.name = "RunAutosaveTimer"
	_autosave_timer.one_shot = true
	_autosave_timer.wait_time = AUTOSAVE_DEBOUNCE
	_autosave_timer.process_mode = Node.PROCESS_MODE_ALWAYS
	_autosave_timer.timeout.connect(_on_autosave_timeout)
	add_child(_autosave_timer)
	var bus := get_node_or_null("/root/EventBus")
	if bus:
		bus.roster_changed.connect(_on_planning_mutated)
		bus.shop_changed.connect(_on_planning_mutated)
		bus.troop_leveled.connect(func(_card: TroopCard) -> void: _on_planning_mutated())


func _notification(what: int) -> void:
	if what in [NOTIFICATION_WM_CLOSE_REQUEST, NOTIFICATION_APPLICATION_PAUSED]:
		if run_phase in [PHASE_MAP, PHASE_PLANNING]:
			save_run()


func _log(msg: String) -> void:
	if OS.is_debug_build():
		print(msg)


func get_deployed_count() -> int:
	var n := 0
	for t in get_tree().get_nodes_in_group("troops"):
		if is_instance_valid(t) and not t.is_queued_for_deletion() \
				and t.team == t.Team.PLAYER and not t.has_meta("is_drag_preview") and not t.has_meta("summon"):
			n += 1
	return n


func can_deploy_more() -> bool:
	return get_deployed_count() < MAX_DEPLOYED_TROOPS


const MAX_ARMY_SIZE: int = 6 # Huecos del ejército (tablero + reserva)


## Tropas que tiene el jugador en total: desplegadas en el tablero + tarjetas en la reserva.
func get_army_size() -> int:
	if endless_active:
		return endless_army.size()
	var n := get_deployed_count()
	for res in player_bench:
		if res is TroopCard:
			n += 1
	return n


## Todo el ejército del jugador: las desplegadas en el último combate (también las que cayeron),
## las vivas del tablero y las de la reserva.
## Se usa al vencer al Jefe Final para elegir quién va al Cuartel.
func get_army_cards() -> Array[TroopCard]:
	if endless_active:
		return endless_army.duplicate()
	var out: Array[TroopCard] = []
	# v7.2: la instantánea del despliegue incluye a los que cayeron en el combate final
	for entry in deployed_troops_data:
		var dc = entry.get("card")
		if dc is TroopCard and not dc in out:
			out.append(dc)
	for t in get_tree().get_nodes_in_group("troops"):
		if is_instance_valid(t) and not t.is_queued_for_deletion() \
				and t.team == t.Team.PLAYER and not t.has_meta("is_drag_preview") and not t.has_meta("summon") \
				and t.get("card") is TroopCard and not t.card in out:
			out.append(t.card)
	for c in get_bench_cards():
		if not c in out:
			out.append(c)
	return out


## Tropas de la reserva (TroopCard).
func get_bench_cards() -> Array[TroopCard]:
	var out: Array[TroopCard] = []
	for res in player_bench:
		if res is TroopCard:
			out.append(res)
	return out


## Objetos sueltos de la reserva (ItemData).
func get_bench_items() -> Array[ItemData]:
	var out: Array[ItemData] = []
	for res in player_bench:
		if res is ItemData:
			out.append(res)
	return out


## Armas sueltas de la reserva (WeaponData).
func get_bench_weapons() -> Array[WeaponData]:
	var out: Array[WeaponData] = []
	for res in player_bench:
		if res is WeaponData:
			out.append(res)
	return out


func has_free_army_slot() -> bool:
	return get_army_size() < MAX_ARMY_SIZE


## Compra una tropa (TroopCard) por `price` y la deja en la reserva. Devuelve true si se pudo.
func recruit_troop(card: TroopCard, price: int) -> bool:
	if endless_active:
		return false
	if card == null or not has_free_army_slot():
		return false
	if not spend_coins(price):
		return false
	add_troop_to_army(card)
	_log("Tropa reclutada: %s por %d monedas" % [card.unit_name, price])
	return true


func add_coins(amount: int, reason: String = "") -> void:
	if amount <= 0: # para gastar se usa spend_coins
		return
	coins += amount
	_log("Monedas %+d (%s) | Total: %d" % [amount, reason, coins])
	EventBus.coins_changed.emit(coins, amount)
	EventBus.roster_changed.emit()


func spend_coins(amount: int) -> bool:
	if amount < 0 or coins < amount:
		return false
	coins -= amount
	if amount > 0:
		EventBus.coins_changed.emit(coins, -amount)
		EventBus.roster_changed.emit()
	return true


func add_points(amount: int, reason: String = "") -> void:
	if amount <= 0: # para gastar se usa spend_points
		return
	command_points += amount
	_log("PM %+d (%s) | Total: %d" % [amount, reason, command_points])
	EventBus.command_points_changed.emit(command_points, amount)
	EventBus.roster_changed.emit()


func spend_points(amount: int) -> bool:
	if amount < 0 or command_points < amount:
		return false
	command_points -= amount
	if amount > 0:
		EventBus.command_points_changed.emit(command_points, -amount)
		EventBus.roster_changed.emit()
	return true


# --- Seguimiento de ronda y recompensas ---
func begin_round_tracking() -> void:
	round_kills = 0
	round_kill_coins = 0
	round_player_losses = 0


## Registra una baja enemiga y suma sus monedas. Devuelve las monedas ganadas.
func register_enemy_kill(enemy_card: TroopCard, node_type: String) -> int:
	var n := Economy.coins_for_kill(enemy_card, node_type)
	round_kills += 1
	round_kill_coins += n
	# Infinito liquida todas las bajas al ganar. Guardar una orden en combate
	# nunca convierte una recompensa provisional en saldo disponible.
	if not endless_active:
		add_coins(n, "baja")
	return n


func register_player_loss() -> void:
	round_player_losses += 1


## Llamar UNA vez al ganar: bono de victoria, interés y PM. Guarda y devuelve el resumen.
func apply_victory_rewards(node_type: String) -> Dictionary:
	if endless_active:
		return {}
	var clean := round_player_losses == 0
	if node_type == SUBBOSS_TYPE:
		subbosses_defeated += 1
		var profile := get_node_or_null("/root/ProfileManager")
		if profile: # derrotar al N.º Jefe de Sector también desbloquea especialidades
			profile.reach_milestone("beat_sector_%d" % subboss_tier(current_stage))
	# Medallas de mando: al momento, por jefe derrotado
	var medals := SpecialtyProgression.medals_for_boss(node_type, subboss_tier(current_stage))
	if medals > 0:
		run_medals += medals
		var pm := get_node_or_null("/root/ProfileManager")
		if pm:
			pm.add_medals(medals, node_type)
	var win_coins := Economy.WIN_BONUS_COINS
	add_coins(win_coins, "victoria")
	var interest := Economy.interest_for(coins)
	add_coins(interest, "interés")
	var points := Economy.points_for_win(node_type, clean)
	add_points(points, "victoria")
	last_round_summary = {
		"kills": round_kills,
		"kill_coins": round_kill_coins,
		"win_coins": win_coins,
		"interest": interest,
		"points": points,
		"clean": clean,
		"medals": medals,
		"coins_total": coins,
		"points_total": command_points,
	}
	return last_round_summary


## Añade una tropa (TroopCard) a la reserva.
func add_troop_to_army(card: TroopCard) -> void:
	if card == null:
		return
	player_bench.append(card)
	_log("Tropa añadida a la reserva: %s" % card.get_title())
	EventBus.roster_changed.emit()


## Retira una tropa del tablero y guarda su mismo card en la reserva.
func return_troop_to_bench(troop: CharacterBody2D) -> void:
	if endless_active:
		return
	if not is_instance_valid(troop) or troop.is_queued_for_deletion():
		return
	var card: TroopCard = troop.card
	if card:
		player_bench.append(card)
		_log("Tropa devuelta a la reserva: %s (Nv. %d)" % [card.unit_name, card.level])
	troop.remove_from_group("troops")
	troop.queue_free()
	EventBus.roster_changed.emit()


func add_item(item: Resource) -> void:
	if item:
		player_bench.append(item)
		_log("Objeto añadido a la bandeja: %s" % item.display_name)
		EventBus.roster_changed.emit()


## Equipa a la tropa un objeto suelto de la reserva (lo saca de la reserva). Devuelve true si cupo.
func equip_item_from_bench(card: TroopCard, item: ItemData) -> bool:
	if card == null or item == null or not item in player_bench:
		return false
	if not card.add_item(item):
		return false
	player_bench.erase(item)
	EventBus.roster_changed.emit()
	return true


## Equipa un arma suelta del inventario: la añade al arsenal de la tropa. false si ya la tiene.
func equip_weapon_from_bench(card: TroopCard, weapon: WeaponData) -> bool:
	if card == null or weapon == null or not weapon in player_bench:
		return false
	if card.has_weapon(weapon.id):
		return false
	card.weapons.append(weapon)
	player_bench.erase(weapon)
	EventBus.roster_changed.emit()
	EventBus.shop_changed.emit()
	return true


## Vende un recurso suelto del inventario. Devuelve las monedas ganadas (0 si no estaba).
func sell_from_bench(res: Resource) -> int:
	if res == null or not res in player_bench:
		return 0
	var gain := Economy.sell_price(res)
	player_bench.erase(res)
	add_coins(gain, "venta")
	EventBus.shop_changed.emit()
	return gain


func remove_from_bench(resource: Resource) -> void:
	if resource in player_bench:
		player_bench.erase(resource)
		_log("Recurso consumido de la bandeja: %s" % (resource.display_name if "display_name" in resource else "Recurso"))
		EventBus.roster_changed.emit()


func save_deployed_troops(player_troops: Array) -> void:
	deployed_troops_data.clear()
	for troop in player_troops:
		if is_instance_valid(troop) and not troop.is_queued_for_deletion():
			deployed_troops_data.append({
				"card": troop.card,
				"position": troop.global_position,
			})
	_log("Tropas en tablero guardadas para la siguiente ronda: %d" % deployed_troops_data.size())


## Tras ganar una ronda normal/élite: siguiente ronda y probabilidad de jefe (boss_chance_for_round).
func advance_stage() -> void:
	current_stage += 1
	wins_count += 1
	boss_chance = boss_chance_for_round(current_stage, boss_chance)
	shop_offers.clear()
	equipment_offers.clear()
	reroll_count = 0
	enemy_wave_data.clear()
	enemy_wave_stage = 0
	enemy_wave_node_type = ""
	_log("Avanzando a la ronda %d | Probabilidad de jefe: %d%%" % [current_stage, roundi(boss_chance * 100.0)])


## Probabilidad del jefe FINAL al llegar a la ronda `round_num`: 0 antes de BOSS_MIN_ROUND (11) y
## después 0,5 % en la 11, 1 % en la 12… (+BOSS_CHANCE_STEP por ronda). `prev` se conserva por compatibilidad.
static func boss_chance_for_round(round_num: int, _prev: float = 0.0) -> float:
	if round_num < BOSS_MIN_ROUND:
		return 0.0
	return minf(1.0, float(round_num - BOSS_MIN_ROUND + 1) * BOSS_CHANCE_STEP)


## true si en esa ronda toca Jefe de Sector (10, 20, 30…).
static func is_subboss_round(round_num: int) -> bool:
	return round_num > 0 and round_num % SUBBOSS_EVERY == 0


## Nivel del Jefe de Sector de esa ronda (1 en la 10, 2 en la 20…).
static func subboss_tier(round_num: int) -> int:
	@warning_ignore("integer_division")
	return maxi(1, round_num / SUBBOSS_EVERY)


## Probabilidad de jefe que tendrá la ronda siguiente (para mostrarla en la pantalla de recompensas).
func next_boss_chance() -> float:
	return boss_chance_for_round(current_stage + 1, boss_chance)


## Gira la ruleta de la ronda actual (una sola vez por ronda) y fija el tipo de combate.
func roll_round_type() -> String:
	if rolled_round == current_stage:
		return current_node_type
	rolled_round = current_stage
	# Jefe de Sector fijo cada 10 rondas (tiene prioridad sobre la ruleta)
	if is_subboss_round(current_stage):
		last_roll_was_boss = false
		current_node_type = SUBBOSS_TYPE
		# v7.1: llegar al N.º Jefe de Sector desbloquea una especialidad (una vez por perfil)
		var pm := get_node_or_null("/root/ProfileManager")
		if pm and pm.has_method("reach_milestone"):
			pm.reach_milestone("sector_%d" % subboss_tier(current_stage))
		return current_node_type
	last_roll_was_boss = current_stage >= BOSS_MIN_ROUND and randf() < boss_chance
	if last_roll_was_boss:
		current_node_type = BOSS_TYPE
	elif current_stage >= 3 and randf() < ELITE_CHANCE:
		current_node_type = ELITE_TYPE
	else:
		current_node_type = NORMAL_TYPE
	return current_node_type


func is_boss_stage() -> bool:
	return current_node_type == BOSS_TYPE


func reset_run() -> void:
	endless_active = false
	endless_army.clear()
	endless_veterans.clear()
	endless_lives = 0
	endless_bought = 0
	endless_result = ""
	endless_cells = ENDLESS_CELLS.duplicate()
	if _autosave_timer != null:
		_autosave_timer.stop()
	_run_dirty = false
	run_phase = PHASE_NONE
	var pm := get_node_or_null("/root/ProfileManager")
	if pm and "recent_unlocks" in pm:
		pm.recent_unlocks.clear() # los avisos son por run
	player_bench.clear()
	deployed_troops_data.clear()
	enemy_wave_data.clear()
	enemy_wave_stage = 0
	enemy_wave_node_type = ""
	wins_count = 0
	current_stage = 1
	map_seed = randi()
	current_node_type = NORMAL_TYPE
	boss_chance = 0.0
	rolled_round = 0
	last_roll_was_boss = false
	subbosses_defeated = 0
	order_ready.clear()
	bike_card = null
	run_medals = 0
	coins = 0
	command_points = 0
	shop_offers.clear()
	equipment_offers.clear()
	reroll_count = 0
	begin_round_tracking()
	last_round_summary = {}


# ---------------------------------------------------------------- autoguardado de operación

## Registra la escena de batalla activa para sincronizar el despliegue durante la planificación.
func set_active_battle(battle: Node) -> void:
	_active_battle = battle


## Libera la referencia a la escena de batalla al salir del árbol.
func clear_active_battle(battle: Node) -> void:
	if _active_battle == battle:
		_active_battle = null


func _get_active_battle() -> Node:
	if is_instance_valid(_active_battle) and _active_battle.is_inside_tree():
		return _active_battle
	var scene: Node = get_tree().current_scene if get_tree() else null
	if is_instance_valid(scene) and scene.has_method("get_grid") and "is_battle_started" in scene:
		return scene
	return null


func _can_persist() -> bool:
	if not persist:
		return false
	var pm := get_node_or_null("/root/ProfileManager")
	if pm != null and "persist" in pm and not bool(pm.persist):
		return false
	return true


func _on_planning_mutated() -> void:
	if run_phase == PHASE_PLANNING:
		save_run_debounced()


func _on_autosave_timeout() -> void:
	if _run_dirty and run_phase == PHASE_PLANNING:
		save_run()


## Actualiza `deployed_troops_data` con las tropas desplegadas actualmente en la planificación.
## Si alguna tropa está siendo arrastrada en ese instante, conserva su casilla de origen.
func sync_deployed_from_scene() -> void:
	if run_phase != PHASE_PLANNING:
		return
	var battle := _get_active_battle()
	if battle == null or bool(battle.get("is_battle_started")):
		return
	var grid: Node = battle.get_grid() if battle.has_method("get_grid") else null
	var snapshot: Array = []
	for troop in get_tree().get_nodes_in_group("troops"):
		if not is_instance_valid(troop) or troop.is_queued_for_deletion():
			continue
		if troop.team != troop.Team.PLAYER or troop.has_meta("is_drag_preview") or troop.has_meta("summon"):
			continue
		if not (troop.get("card") is TroopCard):
			continue
		var pos: Vector2 = troop._drag_origin if bool(troop.get("is_dragging")) else troop.global_position
		var cell: int = -1
		if grid and grid.has_method("cell_index_of"):
			cell = grid.cell_index_of(pos)
			if cell < 0 and grid.has_method("get_snapped_position"):
				cell = grid.cell_index_of(grid.get_snapped_position(pos))
		snapshot.append({
			"card": troop.card,
			"position": pos,
			"cell": cell,
		})
	deployed_troops_data = snapshot


## Programa un guardado corto (debounce) para acciones frecuentes de planificación.
func save_run_debounced() -> void:
	if not _can_persist() or run_phase != PHASE_PLANNING:
		return
	_run_dirty = true
	if _autosave_timer != null:
		_autosave_timer.start(AUTOSAVE_DEBOUNCE)


## Guarda inmediatamente la operación actual en disco (transiciones, tiradas, combate, cierre).
func save_run() -> bool:
	if _autosave_timer != null:
		_autosave_timer.stop()
	_run_dirty = false
	if not _can_persist():
		return false
	if not run_phase in [PHASE_MAP, PHASE_PLANNING, PHASE_COMBAT]:
		return false
	if run_phase == PHASE_PLANNING:
		sync_deployed_from_scene()
	if endless_active:
		_remember_endless_cells()
		return endless_lives > 0 and EndlessSave.write(self)
	var data: Dictionary = RunSaveScript.serialize_run(self)
	if not RunSaveScript.validate_dict(data):
		return false
	return RunSaveScript.write_dict(data)


## Guarda en disco el paso a la siguiente ronda (fase mapa) en cuanto se confirma la victoria,
## sin alterar todavía `current_stage` en memoria para que la pantalla de recompensas muestre la ronda ganada.
func save_post_victory_next_round() -> bool:
	if endless_active:
		return false
	if _autosave_timer != null:
		_autosave_timer.stop()
	_run_dirty = false
	run_phase = PHASE_POST_VICTORY
	if not _can_persist():
		return false
	var next_stage: int = current_stage + 1
	var data: Dictionary = RunSaveScript.serialize_run(self, {
		"phase": PHASE_MAP,
		"current_stage": next_stage,
		"wins_count": wins_count + 1,
		"current_node_type": NORMAL_TYPE,
		"boss_chance": boss_chance_for_round(next_stage, boss_chance),
		"rolled_round": 0,
		"last_roll_was_boss": false,
		"reroll_count": 0,
		"clear_round_pools": true,
	})
	if not RunSaveScript.validate_dict(data):
		return false
	return RunSaveScript.write_dict(data)


## Resumen de la operación guardada (ronda, fase, tipo de nodo) o {} si no hay ninguna válida.
func get_saved_run_info() -> Dictionary:
	var data: Variant = RunSaveScript.read_valid_dict()
	if data is Dictionary:
		return RunSaveScript.extract_summary(data as Dictionary)
	return {}


## Carga la operación guardada en memoria. Devuelve true si se restauró con éxito.
func load_run() -> bool:
	var data: Variant = RunSaveScript.read_valid_dict()
	if not data is Dictionary:
		return false
	return RunSaveScript.apply_to_state(self, data as Dictionary)


## Escena a la que debe saltar el juego al continuar la operación según la fase guardada.
func scene_path_for_phase() -> String:
	match run_phase:
		PHASE_PLANNING, PHASE_COMBAT:
			return "res://Scenes/Battle/battle.tscn"
		_:
			return "res://Scenes/Map/map.tscn"


## Borra el archivo de operación guardada (y sus .tmp/.bak).
func delete_run_save() -> void:
	if endless_active:
		delete_endless_save()
		return
	if _autosave_timer != null:
		_autosave_timer.stop()
	_run_dirty = false
	if _can_persist():
		RunSaveScript.delete_files()


## Marca la run como terminada (victoria final o derrota) y borra run.json sin limpiar aún el resumen en memoria.
func finish_run() -> void:
	run_phase = PHASE_NONE
	delete_run_save()


## Abandona o sustituye la operación en curso: borra run.json y reinicia todo el estado en memoria.
func abandon_run() -> void:
	delete_run_save()
	reset_run()


# ---------------------------------------------------------------- modo infinito

func endless_start() -> bool:
	var pm := get_node_or_null("/root/ProfileManager")
	if not pm or not pm.is_new_mode_unlocked():
		return false
	reset_run()
	endless_active = true
	endless_lives = 3
	command_points = 3
	run_phase = PHASE_MAP
	for veteran in pm.vault:
		var card: TroopCard = veteran.duplicate_card()
		endless_army.append(card)
		endless_veterans.append(card)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([map_seed, "provisional"])
	while endless_army.size() < MAX_DEPLOYED_TROOPS:
		endless_army.append(UnitFactory.make_recruit(rng, true))
	if _can_persist() and not save_run():
		reset_run()
		return false
	return true


func endless_has_save() -> bool:
	return _can_persist() and not EndlessSave.read().is_empty()


func endless_resume() -> bool:
	if not _can_persist():
		return false
	return _restore_endless(EndlessSave.read())


func _restore_endless(data: Dictionary) -> bool:
	if not EndlessSave.restore(self, data):
		return false
	ProfileManager.record_endless_win(wins_count)
	if data.interrupted:
		run_phase = PHASE_COMBAT
		return endless_resolve(false)
	return true


func delete_endless_save() -> bool:
	if not _can_persist():
		return true
	RunSaveScript.delete_files(EndlessSave.path())
	return not FileAccess.file_exists(EndlessSave.path()) and not FileAccess.file_exists(EndlessSave.path() + ".bak")


func endless_abandon() -> bool:
	if not endless_active or not delete_endless_save():
		return false
	reset_run()
	return true


func endless_leave() -> bool:
	if not endless_active:
		return false
	if endless_lives <= 0:
		return endless_abandon()
	# En combate se guarda la interrupción. Reanudarla descuenta una vida
	# exactamente igual que al cerrar la aplicación. Si falla, se puede seguir.
	if _can_persist() and not save_run():
		return false
	reset_run()
	return true


func endless_price() -> int:
	# Coste marginal creciente sin techo de efectivos.
	return 12 + endless_bought * (4 + endless_bought)


func endless_buy() -> bool:
	if not endless_active or run_phase != PHASE_MAP or endless_lives <= 0:
		return false
	var cost := endless_price()
	if not spend_coins(cost):
		return false
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([map_seed, endless_bought])
	endless_army.append(UnitFactory.make_recruit(rng, true))
	endless_bought += 1
	if _can_persist() and not save_run():
		endless_bought -= 1
		endless_army.pop_back()
		add_coins(cost, "fichaje cancelado")
		return false
	return true


func _remember_endless_cells() -> void:
	var slots: Array = ENDLESS_CELLS.duplicate()
	var used: Array[int] = []
	for entry in deployed_troops_data:
		var slot := endless_army.find(entry.get("card"))
		var cell := int(entry.get("cell", -1))
		if slot < 0 or slot >= MAX_DEPLOYED_TROOPS or cell < 0 or cell >= 20 or cell in used:
			continue
		slots[slot] = cell
		used.append(cell)
	if used.size() == MAX_DEPLOYED_TROOPS:
		endless_cells = slots


func endless_prepare() -> bool:
	if not endless_active or endless_lives <= 0 or run_phase != PHASE_MAP:
		return false
	deployed_troops_data.clear()
	var grid := DeploymentGrid.new()
	for i in MAX_DEPLOYED_TROOPS:
		var cell := int(endless_cells[i])
		deployed_troops_data.append({
			"card": endless_army[i], "cell": cell, "position": grid._body_at(cell, false),
		})
	grid.free()
	run_phase = PHASE_PLANNING
	if _can_persist() and not save_run():
		run_phase = PHASE_MAP
		deployed_troops_data.clear()
		return false
	return true


func endless_resolve(won: bool) -> bool:
	if not endless_active or endless_lives <= 0 or run_phase != PHASE_COMBAT:
		return false
	_remember_endless_cells()
	run_phase = PHASE_MAP
	if won:
		var bonus := 7
		var points := 4 + floori(round_kills / 6.0)
		add_coins(bonus + round_kill_coins, "victoria infinita")
		ProfileManager.record_endless_win(current_stage)
		add_points(points, "victoria infinita")
		endless_result = "Ronda %d superada · +%d monedas · +%d PM" % [current_stage, round_kill_coins + bonus, points]
		wins_count += 1
		current_stage += 1
		equipment_offers.clear()
		reroll_count = 0
	else:
		endless_lives -= 1
		endless_result = "Derrota en la ronda %d · −1 vida" % current_stage
	deployed_troops_data.clear()
	enemy_wave_data.clear()
	enemy_wave_stage = 0
	enemy_wave_node_type = ""
	bike_card = null
	begin_round_tracking()
	if endless_lives == 0:
		run_phase = PHASE_NONE
		return delete_endless_save()
	return not _can_persist() or save_run()
