extends Node
## Barra del ejército con la interfaz del 80 al 120 %: no tapa a la última fila, cabe en la pantalla al cambiar la
## escala en marcha, soltar un objeto sobre ella no lo equipa y la muestra al arrastrar enseña el nombre.
## Con ventana guarda _dev/shots/barra_<escala>.png. No guarda nada.
const Roster := preload("res://Scripts/UI/troop_roster_ui.gd")
var failures := 0


func _ready() -> void:
	for a: Node in [ProfileManager, GameStateManager, SettingsManager]:
		a.persist = false
	ProfileManager.battle_tutorial_done = true
	get_window().size = Vector2i(1600, 900)
	_run.call_deferred()


func _run() -> void:
	var tree := get_tree()
	get_parent().remove_child(self)
	tree.root.add_child(self)
	tree.current_scene = null
	seed(5)
	GameStateManager.reset_run()
	for cell in [0, 9, 17, 18, 19]: # tres en la última fila
		GameStateManager.deployed_troops_data.append({"card": UnitFactory.make_recruit(), "cell": cell, "position": Vector2.ZERO})
	var spare := UnitFactory.make_recruit()
	var gun: WeaponData = GameContent.find_weapon("escopeta")
	GameStateManager.player_bench.assign([spare, gun])
	tree.change_scene_to_file("res://Scenes/Battle/battle.tscn")
	await tree.scene_changed
	await tree.create_timer(0.5).timeout
	var bar: Roster = tree.get_first_node_in_group("deployment_roster")
	var last: Node2D
	for t: Node2D in tree.get_nodes_in_group("troops"):
		if t.team == 0 and (last == null or t.global_position.y > last.global_position.y + 1.0):
			last = t
	for shape: Vector2i in [Vector2i(1600, 900), Vector2i(1200, 900), Vector2i(1900, 908), Vector2i(1600, 680)]:
		get_window().size = shape
		for percent in [80, 100, 120]:
			SettingsManager.set_ui_scale(percent)
			await tree.create_timer(0.15).timeout
			var screen := get_viewport().get_visible_rect()
			var box := bar.panel.get_global_rect()
			var feet := (get_viewport().canvas_transform * (last.global_position + Vector2(0, 43))).y
			print("%s %d%%: barra %s, pies %.0f, escala %.2f" % [shape, percent, box, feet, bar.panel.scale.x])
			_check(box.position.y >= feet - 1.0, "tapa a la última fila")
			_check(screen.grow(1.0).encloses(box), "se sale de la pantalla")
			if DisplayServer.get_name() != "headless" and shape.x == 1600 and shape.y == 900:
				await RenderingServer.frame_post_draw
				get_viewport().get_texture().get_image().save_png("res://_dev/shots/barra_%d.png" % percent)
			# Objeto que se saca y se vuelve a soltar en la barra, debajo de la tropa.
			var under := Vector2((get_viewport().canvas_transform * last.global_position).x, box.position.y + 4.0)
			bar.dragging_resource = gun
			bar._press_screen_pos = under + Vector2(200, 60)
			_mouse(bar, under, false)
			_mouse(bar, under, true)
			_check(gun in GameStateManager.player_bench, "soltar sobre la barra equipa el objeto")
	bar.dragging_resource = spare
	bar._press_screen_pos = Vector2.ZERO
	_mouse(bar, Vector2(300, 300), false)
	await tree.create_timer(0.1).timeout
	_check(bar.drag_preview_node._name_label.visible, "la muestra no enseña el nombre")
	bar._cancel_drag()
	# Y soltarlo sobre la tropa sí equipa (con otra arma: si ya llevara la misma, el juego no la cambia).
	last.card.weapons.assign([GameContent.find_weapon("subfusil")])
	bar.dragging_resource = gun
	var body := get_viewport().canvas_transform * last.global_position
	_mouse(bar, body, false)
	_mouse(bar, body, true)
	_check(gun not in GameStateManager.player_bench, "soltar sobre la tropa no equipa")
	print("ROSTER_SCALE fallos=%d" % failures)
	tree.quit(1 if failures else 0)


func _mouse(bar: Roster, at: Vector2, release: bool) -> void:
	var event: InputEventMouse = InputEventMouseButton.new() if release else InputEventMouseMotion.new()
	if release:
		(event as InputEventMouseButton).button_index = MOUSE_BUTTON_LEFT
	event.position = at
	event.global_position = at
	bar._input(event)


func _check(good: bool, text: String) -> void:
	if not good:
		failures += 1
		push_error(text)
