extends Node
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
	var snow := "--snow" in OS.get_cmdline_user_args()
	var boss := not snow and "--boss" in OS.get_cmdline_user_args()
	GameStateManager.current_stage = 1 if snow else (20 if boss else 22)
	GameStateManager.current_node_type = "Jefe de Sector" if boss else "Batalla Normal"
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
		c.specialty = GameContent.find_specialty(["vigia","medico","soldado","comunicaciones"][i])
		GameStateManager.deployed_troops_data.append({"card": c, "cell": [2,6,14,22][i], "position": Vector2(160,240)})
	tree.change_scene_to_file("res://Scenes/Battle/battle.tscn")
	await tree.scene_changed
	# El cursor del escritorio puede caer sobre una carta en el momento de la captura.
	(tree.current_scene.get_node("TroopHoverCard") as CanvasLayer).hide()
	await tree.create_timer(1.25).timeout
	var prefix := "nieve_" if snow else ("jefe_" if boss else "")
	await _save(prefix + "planificacion")
	if "--resize" in OS.get_cmdline_user_args():
		tree.root.size = Vector2i(1260,840)
		await tree.create_timer(.25).timeout
		var field := tree.current_scene.get_node("BattlefieldBackground")
		if not snow and field._surface.size != tree.root.size:
			push_error("La textura del suelo no se adaptó al tamaño de la ventana")
			tree.quit(1)
			return
	EventBus.battle_fight_started.emit()
	for i in 5:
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
