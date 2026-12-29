extends Node
## Partida sin bajas forzadas. Compra refuerzos y entrena por orden.
const ROSTER := "res://Scenes/UI/endless_roster.tscn"
var failed := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for manager in [SettingsManager, GameStateManager, ProfileManager]:
		manager.persist = false
	_run.call_deferred()


func _check(condition: bool, message: String) -> void:
	if not condition:
		failed = true
		push_error(message)


func _run() -> void:
	var tree := get_tree()
	tree.current_scene = null
	var gsm := GameStateManager
	var rng := RandomNumberGenerator.new()
	rng.seed = int(OS.get_cmdline_user_args()[0]) if OS.get_cmdline_user_args() else 23
	seed(rng.seed)
	ProfileManager.vault.clear()
	for i in 6:
		var veteran := UnitFactory.make_enemy(40, false, false, rng)
		veteran.is_enemy = false
		ProfileManager.vault.append(veteran)
	_check(gsm.endless_start(), "No se pudo iniciar")
	tree.change_scene_to_file(ROSTER)
	await tree.scene_changed
	for attempt in 30:
		var roster := tree.current_scene
		if gsm.endless_lives == 0:
			break
		while gsm.coins >= gsm.endless_price():
			var before := gsm.coins
			roster.recruit()
			if before == gsm.coins:
				_check(false, "No se pudo contratar")
				break
		for card in gsm.endless_army:
			if LevelUpSystem.begin_level_up(card, rng):
				LevelUpSystem.choose(card, 0)
		var stage := gsm.current_stage
		var lives := gsm.endless_lives
		roster.deploy()
		await tree.scene_changed
		await tree.process_frame
		await tree.process_frame
		if attempt == 0:
			var hud = tree.current_scene.get_children().filter(func(node): return node.get_script() == preload("res://Scripts/UI/endless_hud.gd"))[0]
			hud._formation.pressed.emit()
			await tree.scene_changed
			_check(gsm.run_phase == gsm.PHASE_MAP, "No volvió a formación")
			tree.current_scene.deploy()
			await tree.scene_changed
			await tree.process_frame
			await tree.process_frame
		var battle := tree.current_scene
		battle.get_node("PrepUI").start_button.pressed.emit()
		for tick in 7200:
			await tree.process_frame
			if tree.current_scene != battle:
				break
		if tree.current_scene == battle:
			_check(false, "Combate atascado")
			break
		if tree.current_scene == null:
			await tree.scene_changed
		_check(tree.current_scene.scene_file_path == ROSTER, "Destino incorrecto")
		_check(gsm.current_stage - stage + lives - gsm.endless_lives == 1, "Resolución incorrecta")
		print("ENDLESS_ROUND ", gsm.endless_result, " tropas=", gsm.endless_army.size())
	print("ENDLESS_RUN ", "ERROR" if failed else "OK", " ronda=", gsm.current_stage, " vidas=", gsm.endless_lives)
	tree.quit(int(failed))
