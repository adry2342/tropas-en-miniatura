extends Node
## Partida sin bajas forzadas. Compra refuerzos y entrena por orden.
## Sin argumentos comprueba al menos tres victorias. Para medir hasta agotar
## las tres vidas, pasar -- SEMILLA NIVEL (ejemplo: -- 23 4). Comparar las
## medias de los niveles 1, 4 y 9 sobre la misma lista de semillas y FPS.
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
	var args := OS.get_cmdline_user_args()
	rng.seed = int(args[0]) if args else 23
	seed(rng.seed)
	var level := int(args[1]) if args.size() > 1 else 0
	if args.size() > 1 and (level < 1 or level > TroopCard.MAX_LEVEL):
		push_error("Nivel de prueba inválido")
		tree.quit(1)
		return
	var sample := rng.seed
	ProfileManager.vault.clear()
	for i in 6:
		# El mismo recluta y la misma secuencia de ofertas, truncada en cada nivel.
		var creation := RandomNumberGenerator.new()
		creation.seed = hash([sample, i])
		var veteran := UnitFactory.make_recruit(creation) if level else UnitFactory.make_enemy(40, false, false, rng)
		while veteran.level < level:
			var offers := LevelUpSystem.roll_offers(veteran, creation, 40)
			if not offers.is_empty():
				LevelUpSystem.apply_offer(veteran, offers[0])
			veteran.level += 1
		veteran.is_enemy = false
		ProfileManager.vault.append(veteran)
	_check(gsm.endless_start(), "No se pudo iniciar")
	gsm.map_seed = sample
	tree.change_scene_to_file(ROSTER)
	await tree.scene_changed
	for attempt in (100 if level else 30):
		seed(hash([sample, gsm.current_stage, gsm.endless_lives]))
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
		var deadline := tree.create_timer(5.0)
		while not battle.is_battle_started and deadline.time_left > 0.0:
			await tree.process_frame
		if not battle.is_battle_started:
			_check(false, "El combate no empezó en cinco segundos")
			break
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
	if level:
		_check(gsm.endless_lives == 0, "Medición incompleta")
	else:
		_check(gsm.current_stage >= 4, "No superó el mínimo de tres rondas")
	var label := "ENDLESS_SAMPLE" if level else "ENDLESS_RUN"
	print(label, " ", "ERROR" if failed else "OK", " ronda=", gsm.current_stage,
			" vidas=", gsm.endless_lives, " semilla=", sample, " nivel=", level, " reclutas=", gsm.endless_bought)
	tree.quit(int(failed))
