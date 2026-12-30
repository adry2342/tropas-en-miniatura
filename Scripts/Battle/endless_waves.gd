extends Node
## Un solo combate. Solo los recién llegados reciben la señal de inicio:
## los supervivientes conservan sus heridas, cargadores y tiempos de recarga.
const Paint := preload("res://Scripts/UI/endless_art.gd")
const Art := preload("res://Scripts/UI/supply_art.gd")
const TROOP = preload("res://Scenes/Troops/troop.tscn")
const SQUAD := 6

var wave := 0
var waves := 0
var reserves := 0
var arriving := false
var _remaining := 0
var _stage := 1
var _retry_save := false


func _ready() -> void:
	_stage = GameStateManager.current_stage
	reserves = maxi(0, GameStateManager.endless_army.size() - SQUAD)
	_remaining = 5 + floori((_stage - 1) / 2.0)
	waves = ceili(_remaining / float(SQUAD))
	process_mode = Node.PROCESS_MODE_ALWAYS


func _input(event: InputEvent) -> void:
	if arriving and event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()


func _exit_tree() -> void:
	if arriving:
		PauseMenu.cancel_transition()


static func power_per_enemy(stage: int) -> float:
	return 900.0 + 85.0 * maxi(0, stage - 1)


func spawn_enemies() -> Array[Node]:
	wave += 1
	var count := mini(_remaining, SQUAD)
	_remaining -= count
	# Semilla local por oleada. Volver a la planificación no permite
	# cambiar la composición enemiga ni consume la secuencia del combate.
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([GameStateManager.map_seed, _stage, wave])
	var cards: Array[TroopCard] = []
	for i in count:
		cards.append(UnitFactory.make_enemy(mini(45, 14 + _stage), false, false, rng))
	# Presupuesto por enemigo fijo, también en oleadas parciales. Ningún
	# cambio de arma, entrenamiento ni reserva altera el precio de la ronda.
	var controller = get_parent().get_script()
	controller.normalize_wave(cards, count * power_per_enemy(_stage))
	var cells: Array[Vector2] = get_parent().get_enemy_cells()
	var units: Array[Node] = []
	for card in cards:
		var pos: Vector2 = cells.pop_at(rng.randi_range(0, cells.size() - 1))
		units.append(_place(card, pos, true))
	return units


func _place(card: TroopCard, pos: Vector2, enemy: bool) -> Node:
	var unit = TROOP.instantiate()
	unit.team = unit.Team.ENEMY if enemy else unit.Team.PLAYER
	if not enemy:
		unit.set_meta("no_snap", true)
	unit.setup(card)
	get_parent().add_child(unit)
	unit.global_position = pos
	unit.reset_physics_interpolation()
	return unit


func _spawn_allies() -> Array[Node]:
	var units: Array[Node] = []
	var army := GameStateManager.endless_army
	# El relevo ocupa la formación que eligió el jugador al pulsar Combatir.
	for i in mini(SQUAD, reserves):
		var pos: Vector2 = GameStateManager.deployed_troops_data[i].position
		units.append(_place(army[army.size() - reserves], pos, false))
		reserves -= 1
	return units


func reinforce(allies: bool, enemies: bool) -> void:
	arriving = true
	var tree := get_tree()
	PauseMenu.begin_transition()
	# Pausar ya el combate impide que un proyectil cambie el bando al que
	# corresponde el relevo. Solo terminan la caída y el vuelo del botín.
	var falling := tree.get_nodes_in_group("falling_troops")
	var purse := get_parent().get_node("CoinPurseHud") as CoinPurseHud
	for unit in falling:
		unit.process_mode = Node.PROCESS_MODE_ALWAYS
	purse.process_mode = Node.PROCESS_MODE_ALWAYS
	var remaining := 2.5 # También cubre la animación crítica más larga (2,02 s).
	while remaining > 0.0 and (tree.has_group("falling_troops") or purse._in_flight > 0.001):
		await tree.process_frame
		if not is_inside_tree():
			return
		remaining -= get_process_delta_time()
	for unit in falling:
		if is_instance_valid(unit):
			unit.process_mode = Node.PROCESS_MODE_INHERIT
	purse.process_mode = Node.PROCESS_MODE_INHERIT
	var units: Array[Node] = []
	if allies:
		units.append_array(_spawn_allies())
	if enemies:
		units.append_array(spawn_enemies())
	TroopRegistry.invalidate()
	for unit in units:
		for child in unit.get_children():
			if child is Control:
				child.hide()
		unit.play_deployment()
	var title := "¡Refuerzos!" if allies else "Oleada %d / %d" % [wave, waves]
	if allies and enemies:
		title += "   ·   Oleada %d / %d" % [wave, waves]
	var ribbon := _notice(title, allies)
	while tree.paused and units.any(func(u): return is_instance_valid(u) and u.deployment_entry != null):
		await tree.process_frame
		if not is_inside_tree():
			return
	ribbon.queue_free()
	for unit in units:
		if is_instance_valid(unit) and not unit.is_queued_for_deletion():
			unit._on_battle_fight_started()
	arriving = false
	PauseMenu.end_transition()
	Audio.sfx(&"battle_start")


func _notice(title: String, positive: bool) -> CanvasLayer:
	var ribbon := CanvasLayer.new()
	ribbon.layer = 56
	add_child(ribbon)
	var accent := Color("ffce54") if positive else Color("ff9678")
	var panel := UiKit.panel(UiKit.BG, accent, 16, 3, 12)
	var center := CenterContainer.new()
	ribbon.add_child(center)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	center.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	center.add_child(panel)
	center.offset_top = get_viewport().get_visible_rect().size.y * 0.14
	var row := HBoxContainer.new()
	panel.add_child(row)
	var badge := UiKit.icon_rect(Art.icon("soldado" if positive else "duelo_sol"), 42)
	row.add_child(badge)
	row.add_child(UiKit.label(title, 26, accent))
	var swing := badge.create_tween().set_loops(3)
	badge.pivot_offset = Vector2(21, 21)
	swing.tween_property(badge, "rotation", -0.22, 0.12)
	swing.tween_property(badge, "rotation", 0.22, 0.2)
	swing.tween_property(badge, "rotation", 0.0, 0.12)
	if positive:
		Paint.burst(panel, Vector2(32, 32))
	UiKit.pop(panel)
	return ribbon


func resolve(won: bool) -> void:
	_retry_save = not GameStateManager.endless_resolve(won)
	if won:
		_notice("¡Victoria! · No se pudo guardar" if _retry_save else "¡Victoria!", true)
		# La animación de celebración llama a return_to_roster al terminar.
		return
	var lives := GameStateManager.endless_lives
	var title := "Derrota   ·   Vidas %d / 3" % lives if lives > 0 else "Fin de la expedición"
	if _retry_save:
		title += " · No se pudo guardar"
	_notice(title, false)
	await get_tree().create_timer(2.0, false).timeout
	if is_inside_tree():
		return_to_roster()


func return_to_roster() -> void:
	# La recompensa o la vida ya se aplicó en memoria. Repetir únicamente
	# la escritura, nunca la resolución de una ronda.
	if _retry_save:
		var gsm := GameStateManager
		var saved := gsm.save_run() if gsm.endless_lives > 0 else gsm.delete_endless_save()
		if not saved:
			gsm.endless_result += "\nNo se pudo guardar. Reintenta antes de salir."
	get_tree().change_scene_to_file("res://Scenes/UI/endless_roster.tscn")
