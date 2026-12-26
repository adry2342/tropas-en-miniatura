extends Node
## --columna: cuatro en fila india, el peor caso. --banco: reserva y objetos en la barra.
## --filas: dos parejas en la misma columna, una al fondo y otra delante, para ver cuánto se tapan.
## F6 en el editor. Capturas del terreno con cuatro especialistas y combate real.
func _ready() -> void:
	SettingsManager.persist = false
	GameStateManager.persist = false
	ProfileManager.persist = false
	SettingsManager.set_show_fps(false)
	SettingsManager.set_ui_scale(100)
	_battle.call_deferred()


func _battle() -> void:
	var tree := get_tree()
	tree.current_scene = null
	tree.root.mode = Window.MODE_WINDOWED
	tree.root.borderless = true
	tree.root.size = Vector2i(2560,1440) if "--qhd" in OS.get_cmdline_user_args() else Vector2i(1600,900)
	seed(5892)
	GameStateManager.reset_run()
	ProfileManager.battle_tutorial_done = true
	var boss := "--boss" in OS.get_cmdline_user_args()
	GameStateManager.current_stage = 20 if boss else 21
	GameStateManager.current_node_type = "Jefe de Sector" if boss else "Batalla Normal"
	GameStateManager.map_seed = 7
	var tag := ""
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--mapa="): # --mapa=volcan --turno=1 --partida=3 --ventana=1600x1200
			BattleController.forced_map = arg.trim_prefix("--mapa=")
			tag = BattleController.forced_map + "_" + tag
		elif arg.begins_with("--turno="):
			GameStateManager.current_stage = 21 + int(arg.trim_prefix("--turno="))
			tag += arg.trim_prefix("--turno=") + "_"
		elif arg.begins_with("--partida="):
			GameStateManager.map_seed = int(arg.trim_prefix("--partida="))
		elif arg.begins_with("--ventana="):
			var wh := arg.trim_prefix("--ventana=").split("x")
			tree.root.size = Vector2i(int(wh[0]), int(wh[1]))
			tag += arg.trim_prefix("--ventana=") + "_"
	for i in 4:
		var c: TroopCard = UnitFactory.make_recruit()
		c.unit_name = ["Álex","Marta","Bruno","Joana"][i]
		c.level = 3
		c.look_id = [15962,23593,14220,9324][i]
		c.is_female = i % 2 == 1
		var weapon: String = ["rifle_francotirador","fusil_asalto","escopeta","subfusil"][i]
		for arg in OS.get_cmdline_user_args(): # --arma=ametralladora: todos con la misma
			if arg.begins_with("--arma=") and GameContent.find_weapon(arg.trim_prefix("--arma=")):
				weapon = arg.trim_prefix("--arma=")
		c.weapons.assign([GameContent.find_weapon(weapon)])
		for arg in OS.get_cmdline_user_args(): # --habilidad=trinchera
			if arg.begins_with("--habilidad=") and GameContent.find_skill(arg.trim_prefix("--habilidad=")):
				c.skills.append(GameContent.find_skill(arg.trim_prefix("--habilidad=")))
			if arg.begins_with("--objetos="): # --objetos=bengala,bote_humo: uno a cada tropa, en orden
				var ids := arg.trim_prefix("--objetos=").split(",")
				c.add_item(GameContent.find_item(ids[i % ids.size()]))
				tag = tag if tag.ends_with("objetos_") else tag + "objetos_"
		c.specialty = GameContent.find_specialty(["vigia","medico","soldado","comunicaciones"][i])
		GameStateManager.deployed_troops_data.append({"card": c, "cell": ([2,6,10,14] if "--columna" in OS.get_cmdline_user_args() else [2,6,14,18] if "--filas" in OS.get_cmdline_user_args() else [2,5,11,17])[i], "position": Vector2(160,240)})
	if "--banco" in OS.get_cmdline_user_args(): # una tropa en la reserva y tres cosas sueltas, para ver la barra llena
		var spare: TroopCard = UnitFactory.make_recruit()
		spare.unit_name = "Mendoza"
		GameStateManager.player_bench.assign([spare, GameContent.find_item("chaleco"), GameContent.find_weapon("ametralladora"), GameContent.find_item("botiquin")].filter(func(x): return x != null))
	tree.change_scene_to_file("res://Scenes/Battle/battle.tscn")
	await tree.scene_changed
	# El cursor del escritorio puede caer sobre una carta en el momento de la captura.
	(tree.current_scene.get_node("TroopHoverCard") as CanvasLayer).hide()
	await tree.create_timer(1.25).timeout
	var prefix := tag + ("jefe_" if boss else "")
	await _save(prefix + "planificacion")
	if "--plan" in OS.get_cmdline_user_args():
		tree.quit()
		return
	if "--resize" in OS.get_cmdline_user_args():
		tree.root.size = Vector2i(1260,840)
		await tree.create_timer(.25).timeout
		var map: Biome = tree.current_scene.get_node("Biome")
		if not map.view.size.is_equal_approx(get_viewport().get_visible_rect().size):
			push_error("El mapa no se adaptó al tamaño de la ventana")
			tree.quit(1)
			return
	EventBus.battle_fight_started.emit()
	for i in (2 if "--corto" in OS.get_cmdline_user_args() else 5):
		await tree.create_timer(1.1).timeout
		await _save(prefix + "batalla" + str(i))
	print("FIELD_ART OK")
	tree.quit()


func _save(id: String) -> void:
	if DisplayServer.get_name() == "headless":
		return
	await RenderingServer.frame_post_draw
	DirAccess.make_dir_recursive_absolute("res://_dev/shots")
	var result := get_viewport().get_texture().get_image().save_png("res://_dev/shots/" + id + ".png")
	if result != OK:
		push_error("No se pudo guardar " + id)
		get_tree().quit(1)
