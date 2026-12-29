extends Node
## Ensayo determinista del relevo, con bajas forzadas. No mide la dificultad.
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


func _remove(team: int) -> void:
	for t in _group(team):
		t.die()


func _transition() -> void:
	battle._check_battle_status()
	_check(battle.endless_arriving, "No comenzó el relevo")
	var deadline := Time.get_ticks_msec() + 9000
	while battle.endless_arriving and Time.get_ticks_msec() < deadline:
		await get_tree().process_frame
	_check(not get_tree().paused and not battle.endless_arriving, "Relevo atascado")


func _test() -> void:
	var gsm := GameStateManager
	seed(27)
	gsm.reset_run()
	gsm.endless_active = true
	gsm.endless_lives = 3
	gsm.run_phase = gsm.PHASE_MAP
	gsm.current_stage = 17
	gsm.map_seed = 10
	for i in 13:
		var card := UnitFactory.make_recruit()
		gsm.endless_army.append(card)
		if i < 6:
			gsm.endless_veterans.append(card)
			gsm.endless_base_power += BattleController.card_power(card) / 6.0
	gsm.endless_prepare()
	battle = preload("res://Scenes/Battle/battle.tscn").instantiate()
	add_child(battle)
	# PauseMenu normaliza la pausa en el primer _process de una escena nueva.
	await get_tree().process_frame
	await get_tree().process_frame
	_check(_group(0).size() == 6 and _group(1).size() == 6, "Despliegue inicial incorrecto")
	_check(battle.endless_waves == 3 and battle.endless_reserves == 7, "Reservas iniciales")
	EventBus.battle_fight_started.emit()
	var survivor = _group(0)[0]
	survivor.health *= 0.5
	var hp: float = survivor.health
	_remove(1)
	await _transition()
	_check(battle.endless_wave == 2 and survivor.health == hp, "El relevo curó al superviviente")
	_remove(0)
	await _transition()
	_check(battle.endless_reserves == 1 and _group(0).size() == 6, "Segundo grupo aliado")
	_remove(0)
	_remove(1)
	await _transition()
	_check(battle.endless_wave == 3 and _group(1).size() == 1, "Última oleada enemiga")
	_check(_group(0).size() == 1 and _group(0)[0].card == gsm.endless_army[12], "Orden del último aliado")
	_remove(1)
	battle._check_battle_status()
	battle._check_battle_status()
	_check(battle.is_battle_over and gsm.current_stage == 18 and gsm.endless_lives == 3, "Resolución única")
	print("ENDLESS_WAVES ", "OK" if ok else "ERROR")
	get_tree().quit(0 if ok else 1)
