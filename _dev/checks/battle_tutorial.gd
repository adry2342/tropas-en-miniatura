extends Node
## Recorre el tutorial de la primera batalla con ratón simulado y guarda una captura por paso. Necesita ventana.
## godot --fixed-fps 60 res://_dev/checks/battle_tutorial.tscn -- --salida=despues [--alta]
var out := "res://_dev/shots/tutorial/"
var ok := true


func _ready() -> void:
	SettingsManager.persist = false
	GameStateManager.persist = false
	ProfileManager.persist = false
	SettingsManager.set_show_fps(false)
	SettingsManager.set_ui_scale(120 if "--escala120" in OS.get_cmdline_user_args() else 100)
	var folder := "despues"
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--salida="): folder = arg.trim_prefix("--salida=").validate_filename()
	out += folder + "/"
	_run.call_deferred(folder == "antes")


func _run(old: bool) -> void:
	var tree := get_tree()
	tree.current_scene = null
	tree.root.mode = Window.MODE_WINDOWED
	tree.root.borderless = true
	tree.root.size = Vector2i(1200, 900) if "--alta" in OS.get_cmdline_user_args() else Vector2i(1600, 900)
	seed(5892)
	GameStateManager.reset_run()
	GameStateManager.current_stage = 1
	GameStateManager.current_node_type = "Batalla Normal"
	ProfileManager.battle_tutorial_done = false
	GameStateManager.player_bench.append(UnitFactory.make_recruit())
	tree.change_scene_to_file("res://Scenes/Battle/battle.tscn")
	await tree.scene_changed
	(tree.current_scene.get_node("TroopHoverCard") as CanvasLayer).hide()
	await tree.create_timer(1.0).timeout
	var guide: Node
	for child in tree.current_scene.get_children():
		if child.get_script() and child.get_script().resource_path.ends_with("battle_tutorial.gd"):
			guide = child
	if old:
		for i in 5:
			guide._show(i)
			await tree.create_timer(0.5).timeout
			await _save("paso%d" % i)
		tree.quit()
		return
	await tree.create_timer(0.4).timeout
	await _save("1_agarra")
	await tree.create_timer(0.7).timeout
	await _save("1_lleva")
	var grid: DeploymentGrid = tree.current_scene.get_grid()
	_expect("un clic fuera de lo iluminado no hace nada", await _click(guide.prep.start_button.get_global_rect().get_center()) and guide.step == 0)
	await _drag(guide._from, guide._to, "1_suelta")
	_expect("al colocar la tropa pasa a moverla", guide.step == 1)
	await tree.create_timer(1.35).timeout
	await _save("2_mueve")
	await _drag(guide._from, guide._to, "")
	_expect("al moverla pasa a la ficha", guide.step == 2 and grid.cell_index_of(guide._player().global_position) >= 0)
	await tree.create_timer(0.8).timeout
	await _save("3_ficha")
	await _click(guide._to)
	await tree.create_timer(0.4).timeout
	_expect("la ficha se abre y la guía se aparta", GameStateManager.ui_blocking and not guide.panel.visible)
	await _save("3_abierta")
	for child in tree.current_scene.get_children():
		if child.has_method("close"):
			child.close()
	await tree.create_timer(0.9).timeout
	_expect("al cerrarla pasa a la Intendencia", guide.step == 3)
	await _save("4_intendencia")
	await _click(guide.next_button.get_global_rect().get_center())
	await tree.create_timer(0.9).timeout
	_expect("Siguiente lleva al último paso", guide.step == 4)
	await _save("5_combatir")
	await _click(guide._to)
	await tree.create_timer(0.8).timeout
	_expect("empieza el combate y no se repite", guide.combat_tip and ProfileManager.battle_tutorial_done)
	await _save("6_consejo")
	print("BATTLE_TUTORIAL ", "OK" if ok else "FALLO")
	tree.quit(0 if ok else 1)


func _expect(what: String, value: bool) -> void:
	print("  ", "bien" if value else "MAL", ": ", what)
	ok = ok and value


func _mouse(at: Vector2, pressed: Variant = null) -> void:
	var e: InputEventMouse
	if pressed == null:
		e = InputEventMouseMotion.new()
	else:
		e = InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = pressed
	e.position = at
	e.global_position = at
	get_tree().root.push_input(e, true)
	await get_tree().process_frame
	await get_tree().process_frame


func _click(at: Vector2) -> bool:
	await _mouse(at)
	await _mouse(at, true)
	await _mouse(at, false)
	return true


func _drag(from: Vector2, to: Vector2, shot: String) -> void:
	await _mouse(from)
	await _mouse(from, true)
	for i in 12:
		await _mouse(from.lerp(to, (i + 1) / 12.0))
	if shot:
		await get_tree().create_timer(0.3).timeout
		await _save(shot)
	await _mouse(to, false)
	await get_tree().create_timer(0.2).timeout


func _save(id: String) -> void:
	await RenderingServer.frame_post_draw
	DirAccess.make_dir_recursive_absolute(out)
	ok = get_viewport().get_texture().get_image().save_png(out + id + ".png") == OK and ok
