extends Node
## En una ventana más ancha que 16:9, el combate enseña justo el encuadre original de cada mapa (1152 × 648), sin
## márgenes sobrantes ni recortes, y al salir las demás pantallas vuelven a llenar la ventana. Los ocho mapas en
## una sola ventana: _dev/shots/encuadre.png. Con ventana, usar antes _dev/checks/pantalla.sh.
const SHAPE := Vector2i(1900, 908)
var ok := true


func _ready() -> void:
	for a: Node in [SettingsManager, GameStateManager, ProfileManager]:
		a.persist = false
	ProfileManager.battle_tutorial_done = true
	SettingsManager.set_show_fps(false)
	_run.call_deferred()


func _run() -> void:
	var tree := get_tree()
	get_parent().remove_child(self)
	tree.root.add_child(self)
	tree.current_scene = null
	var win := get_window()
	win.borderless = true
	win.size = SHAPE
	if DisplayServer.get_name() != "headless": # pegada a la esquina del monitor de pruebas
		win.position = DisplayServer.screen_get_position(win.current_screen)
		print("monitor=%d de %d posición=%s" % [win.current_screen, DisplayServer.get_screen_count(), win.position])
	var cell := Vector2i(950, 454)
	var sheet := Image.create(cell.x * 2, cell.y * 4, false, Image.FORMAT_RGB8)
	for m in Biome.MAPS.size():
		seed(5892)
		GameStateManager.reset_run()
		GameStateManager.current_stage = 21
		GameStateManager.map_seed = 7
		BattleController.forced_map = Biome.MAPS[m]
		for cell_id in [2, 5, 11, 17]:
			GameStateManager.deployed_troops_data.append({"card": UnitFactory.make_recruit(), "cell": cell_id, "position": Vector2.ZERO})
		tree.change_scene_to_file("res://Scenes/Battle/battle.tscn")
		await tree.scene_changed
		await tree.create_timer(0.5).timeout
		var map: Biome = tree.current_scene.get_node("Biome")
		_check(map.view.is_equal_approx(Rect2(Vector2.ZERO, Biome.FIELD)), "%s enseña %s" % [Biome.MAPS[m], map.view])
		_check(win.get_visible_rect().size.is_equal_approx(Biome.FIELD), "la interfaz ocupa %s" % win.get_visible_rect().size)
		if DisplayServer.get_name() == "headless":
			continue
		await RenderingServer.frame_post_draw
		var img := win.get_texture().get_image()
		print(Biome.MAPS[m], " ", img.get_size())
		img.convert(Image.FORMAT_RGB8)
		img.save_png("res://_dev/shots/encuadre_%s.png" % Biome.MAPS[m])
		img.resize(int(cell.y * img.get_width() / float(img.get_height())), cell.y, Image.INTERPOLATE_LANCZOS)
		@warning_ignore("integer_division")
		sheet.blit_rect(img, Rect2i(Vector2i.ZERO, cell), Vector2i(m % 2, m / 2) * cell + Vector2i((cell.x - img.get_width()) / 2, 0))
	tree.change_scene_to_file("res://Scenes/UI/main_menu.tscn")
	await tree.scene_changed
	await tree.create_timer(0.2).timeout
	_check(win.get_visible_rect().size.x > Biome.FIELD.x + 100.0, "al salir del combate el menú no vuelve a llenar la ventana")
	if DisplayServer.get_name() != "headless":
		sheet.save_png("res://_dev/shots/encuadre.png")
	print("ENCUADRE ", "OK" if ok else "FALLO")
	tree.quit(0 if ok else 1)


func _check(good: bool, text: String) -> void:
	if not good:
		ok = false
		push_error(text)
