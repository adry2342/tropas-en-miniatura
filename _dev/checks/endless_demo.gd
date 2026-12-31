extends Node
## Combate de exhibición. Solo --video=<carpeta> genera fotogramas.
const ROLES := ["soldado", "medico", "comunicaciones", "mecanico", "infiltrado", "vigia"]
var out := ""
var frame := 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for manager in [SettingsManager, GameStateManager, ProfileManager]:
		manager.persist = false
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--video="):
			out = arg.trim_prefix("--video=")
			DirAccess.make_dir_recursive_absolute(out)
	SettingsManager.set_show_fps(false)
	SettingsManager.set_ui_scale(100)
	if out:
		get_window().mode = Window.MODE_WINDOWED
		get_window().size = Vector2i(1280, 720)
	_run.call_deferred()


func _frames(count: int) -> void:
	for i in count:
		await get_tree().process_frame
		if out:
			await RenderingServer.frame_post_draw
			var image := get_viewport().get_texture().get_image()
			image.convert(Image.FORMAT_RGB8)
			image.save_jpg(out.path_join("%05d.jpg" % frame), 0.94)
		frame += 1


func _run() -> void:
	var tree := get_tree()
	tree.current_scene = null
	seed(162)
	ProfileManager.vault.clear()
	for role in ROLES:
		var card := UnitFactory.make_recruit()
		card.specialty = GameContent.find_specialty(role)
		card.level = TroopCard.MAX_LEVEL
		ProfileManager.vault.append(card)
	var gsm := GameStateManager
	if not gsm.endless_start():
		tree.quit(1)
		return
	gsm.map_seed = 27
	gsm.current_stage = 13
	gsm.coins = 350 if "--menus" in OS.get_cmdline_user_args() else 220
	gsm.command_points = 25
	tree.change_scene_to_file("res://Scenes/UI/endless_roster.tscn")
	await tree.scene_changed
	var roster := tree.current_scene
	if "--menus" in OS.get_cmdline_user_args():
		await _menus(roster)
		return
	await _frames(52)
	for i in 6:
		roster.recruit()
		await _frames(10)
	roster.open_detail(6)
	await _frames(55)
	roster.detail.close()
	await _frames(12)
	for i in 6:
		roster.select_slot(i)
		await _frames(10 if i == 0 else 4)
		roster.select_slot(i + 6)
		await _frames(10)
	await _frames(30)
	print("DEPLOY ", frame)
	roster.deploy()
	await tree.scene_changed
	var battle := tree.current_scene as BattleController
	await _frames(55)
	battle.get_node("PrepUI").start_button.pressed.emit()
	var last := ""
	# La demostración intercambia dos escuadras completas. Limitar por
	# segundos de simulación para que el resultado no dependa de los FPS.
	var start_deadline := tree.create_timer(5.0)
	var deadline := tree.create_timer(120.0)
	while tree.current_scene == battle:
		await _frames(1)
		if tree.current_scene != battle:
			break
		var state := str([battle.endless_wave, battle.endless_reserves, battle.endless_arriving, battle.is_battle_over])
		if state != last:
			print(frame, " ", state)
			last = state
		if not battle.is_battle_started and start_deadline.time_left <= 0.0:
			push_error("La batalla no empezó en cinco segundos")
			tree.quit(1)
			return
		if deadline.time_left <= 0.0:
			push_error("La batalla no terminó en 120 s. Estado: " + state)
			tree.quit(1)
			return
	if tree.current_scene == null:
		await tree.scene_changed
	await _frames(72)
	print("ENDLESS_DEMO ", frame, " ", gsm.endless_result)
	tree.quit()


## Recorrido visual breve de la formación, incluida una derrota simulada.
func _menus(roster: Node) -> void:
	var gsm := GameStateManager
	await _frames(55)
	for i in 6:
		roster.recruit()
		await _frames(16)
	var hearts: Node = roster._hearts
	var veteran := gsm.endless_army[0]
	roster.select_slot(0)
	await _frames(23)
	roster.select_slot(8)
	await _frames(44)
	assert(gsm.endless_army[8] == veteran)
	roster.recruit()
	await _frames(42)
	assert(roster._page == 2)
	assert(roster._hearts == hearts and hearts._count == 3)
	roster._turn(-1)
	await _frames(43)
	roster.open_detail(8)
	await _frames(45)
	roster.detail.close()
	await _frames(32)
	gsm.endless_lives = 2
	roster._refresh()
	await _frames(28)
	assert(hearts.get_child(2).modulate.a < 0.7)
	gsm.endless_lives = 1
	roster._refresh()
	await _frames(38)
	assert(hearts.get_child(0).modulate == Color.WHITE)
	assert(hearts.get_child(1).modulate.a < 0.7)
	gsm.endless_prepare()
	gsm.run_phase = gsm.PHASE_COMBAT
	gsm.endless_resolve(false)
	roster._refresh()
	await _frames(74)
	assert(gsm.endless_lives == 0)
	print("ENDLESS_MENUS OK")
	get_tree().quit()
