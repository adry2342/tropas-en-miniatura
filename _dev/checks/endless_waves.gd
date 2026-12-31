extends Node
## Ensayo determinista del relevo, con bajas forzadas. No mide la dificultad.
const Orders := preload("res://Scripts/UI/golden_orders.gd")
var battle: BattleController
var ok := true


func _ready() -> void:
	ProfileManager.persist = false
	GameStateManager.persist = false
	SettingsManager.persist = false
	ProfileManager.battle_tutorial_done = true
	_test.call_deferred()


func _check(condition: bool, msg: String) -> void:
	if not condition:
		ok = false
		push_error(msg)


func _group(team: int) -> Array:
	return get_tree().get_nodes_in_group("troops").filter(func(t):
		return t.team == team and not t.has_meta("summon") and not t.is_queued_for_deletion())


func _check_budget() -> void:
	var foes := _group(1)
	var target := foes.size() * BattleController.EndlessWaves.power_per_enemy(GameStateManager.current_stage)
	var actual := 0.0
	for foe in foes:
		actual += BattleController.card_power(foe.card)
	_check(absf(actual - target) < target * 0.05, "Presupuesto enemigo fuera de la curva fija")


func _remove(team: int) -> void:
	for t in _group(team):
		t.die()


func _transition(pause := false) -> void:
	battle._check_battle_status()
	_check(battle.endless_arriving, "No comenzó el relevo")
	var tree := get_tree()
	_check(tree.has_group("falling_troops"), "El relevo no encontró la última caída")
	var wave := battle.endless_wave
	if pause:
		PauseMenu.notification(NOTIFICATION_APPLICATION_PAUSED)
	var deadline := tree.create_timer(9.0)
	while battle.endless_arriving and deadline.time_left > 0.0:
		await tree.process_frame
		if battle.endless_wave != wave:
			_check(not tree.has_group("falling_troops"), "Llegaron durante una caída")
			_check(battle.get_node("CoinPurseHud")._in_flight < 0.001, "Monedas suspendidas")
			wave = battle.endless_wave
	if pause:
		_check(tree.paused and PauseMenu._overlay != null, "Se perdió la pausa del sistema")
		PauseMenu._close()
	_check(not tree.paused and not battle.endless_arriving, "Relevo atascado")


func _test() -> void:
	var gsm := GameStateManager
	seed(27)
	gsm.reset_run()
	gsm.endless_active = true
	gsm.endless_lives = 1
	gsm.run_phase = gsm.PHASE_MAP
	gsm.current_stage = 17
	gsm.map_seed = 10
	for i in 13:
		var card := UnitFactory.make_recruit()
		if i in [6, 12]:
			card.skills.append(GameContent.find_skill("ultimo_en_pie"))
		gsm.endless_army.append(card)
		if i < 6:
			gsm.endless_veterans.append(card)
	gsm.endless_prepare()
	battle = preload("res://Scenes/Battle/battle.tscn").instantiate()
	get_tree().root.add_child(battle)
	get_tree().current_scene = battle
	# PauseMenu normaliza la pausa en el primer _process de una escena nueva.
	await get_tree().process_frame
	await get_tree().process_frame
	_check(_group(0).size() == 6 and _group(1).size() == 6, "Despliegue inicial incorrecto")
	_check(battle.endless_waves == 3 and battle.endless_reserves == 7, "Reservas iniciales")
	_check_budget()
	# Cambiar la potencia aliada no debe encarecer la segunda oleada.
	for card in gsm.endless_veterans:
		card.weapon_levels[card.get_weapon().id] = Economy.WEAPON_MAX_LEVEL
	EventBus.battle_fight_started.emit()
	var alerts := battle.find_children("*", "Label", true, false).filter(func(label): return label.text == "¡Última vida!")
	_check(alerts.size() == 1, "Falta el aviso de última vida")
	var orders: Orders
	for child in battle.get_children():
		if child is Orders:
			orders = child
	_check(orders != null and orders.buttons.is_empty(), "Orden activada antes del relevo")
	var survivor = _group(0)[0]
	survivor.health *= 0.5
	var hp: float = survivor.health
	_remove(1)
	await _transition(true)
	_check_budget()
	_check(battle.endless_wave == 2 and survivor.health == hp, "El relevo curó al superviviente")
	_remove(0)
	await _transition()
	_check(battle.endless_reserves == 1 and _group(0).size() == 6, "Segundo grupo aliado")
	if is_instance_valid(orders):
		orders._update_buttons()
		orders.use("ultimo_en_pie")
	_check(gsm.order_ready.get("ultimo_en_pie") == 20, "Orden del segundo grupo no disponible")
	_remove(0)
	_remove(1)
	await _transition()
	_check(battle.endless_wave == 3 and _group(1).size() == 1, "Última oleada enemiga")
	_check_budget()
	for child in battle.get_children():
		if child is Orders:
			_check(child.used, "El relevo concedió otra orden")
	_check(gsm.order_ready.get("ultimo_en_pie") == 20, "Se perdió el descanso compartido")
	_check(_group(0).size() == 1 and _group(0)[0].card == gsm.endless_army[12], "Orden del último aliado")
	_remove(1)
	battle._check_battle_status()
	battle._check_battle_status()
	_check(battle.is_battle_over and gsm.current_stage == 18 and gsm.endless_lives == 1, "Resolución única")
	print("ENDLESS_WAVES ", "OK" if ok else "ERROR")
	get_tree().quit(0 if ok else 1)
