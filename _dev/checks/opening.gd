extends Node
## F6 o CLI. Ejecuta las escenas reales sin guardar preferencias ni perfil.
const OUTPUT := "res://_dev/shots/"
var elapsed := 0.0
var menu_elapsed := 0.0
var played := false
var entered := false
var resized_room := false
var frames := {}
var capture := false
var failed := false


func _ready() -> void:
	_start.call_deferred()


func _start() -> void:
	SettingsManager.persist = false
	ProfileManager.persist = false
	SettingsManager.set_show_fps(false)
	SettingsManager.set_ui_scale(100)
	var tree := get_tree()
	capture = "--capturas" in OS.get_cmdline_user_args() and DisplayServer.get_name() != "headless"
	if capture:
		if SettingsManager.frame and "--barra" not in OS.get_cmdline_user_args():
			SettingsManager.frame.detach()
			SettingsManager.frame.queue_free()
			SettingsManager.frame = null
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUTPUT))
		tree.root.mode = Window.MODE_WINDOWED
		tree.root.borderless = true
		var flags := OS.get_cmdline_user_args()
		tree.root.size = Vector2i(2560,1440) if "--qhd" in flags else Vector2i(1280,720)
		if "--wide" in flags:
			tree.root.size = Vector2i(2100,900)
		if "--classic" in flags:
			tree.root.size = Vector2i(1200,900)
	# El observador sobrevive al cambio de escena.
	tree.current_scene = null
	tree.change_scene_to_file("res://Scenes/UI/intro.tscn")


func _shot(id: String) -> void:
	if not capture or frames.has(id):
		return
	frames[id] = true
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	print(id, " ", img.get_size())
	if img.save_png(OUTPUT + id + ".png") != OK:
		push_error("No se pudo guardar " + id)
		failed = true


func _process(delta: float) -> void:
	elapsed += delta
	var tree := get_tree()
	if elapsed > 25:
		push_error("Tiempo agotado en la transición")
		tree.quit(1)
		return
	var scene := tree.current_scene
	if not scene or scene == self:
		return
	if scene.scene_file_path.ends_with("/intro.tscn"):
		for point in [0.42, 1.07, 1.7, 2.45]:
			if scene._time > point:
				_shot("carga%03d" % roundi(point * 100))
		if scene._time > 2.45 and (scene._cue != 7 or not scene._recruit.boots.is_empty() or scene._recruit.weapon_id.is_empty() or scene._recruit.debug_slip > 0.05):
			failed = true
			push_error("El vestuario o el arma no han terminado de montarse")
	if scene.scene_file_path.ends_with("/main_menu.tscn") and not played:
		if menu_elapsed == 0:
			var field := scene.find_child("MenuBattle", true, false)
			var view: Vector2 = field.get_global_transform_with_canvas().get_scale()
			var bounds: Rect2 = field.get_player_rect().merge(field.get_enemy_rect()).grow(14)
			if not is_equal_approx(view.x, view.y) or field.fighters.size() != 12:
				push_error("La arena del menú deforma u oculta tropas")
				failed = true
			for troop in field.fighters:
				if not bounds.has_point(troop.global_position):
					push_error("Tropa fuera del campo " + str(troop.global_position))
					failed = true
		menu_elapsed += delta
		if menu_elapsed > 0.05:
			_shot("fundido")
		if menu_elapsed > 1.1:
			_shot("menu")
		if menu_elapsed > 1.5:
			played = true
			scene.play_button.pressed.emit()
	var entry := tree.root.get_node_or_null("CampEntry")
	if entry:
		entered = true
		if entry.switching and scene.has_node("Room") and not resized_room and "--resize" in OS.get_cmdline_user_args():
			resized_room = true
			tree.root.size = Vector2i(1280,800)
		for point in [0.35, 1.18, 1.62, 1.93]:
			if entry.elapsed > point:
				_shot("entrada%03d" % roundi(point * 100))
	elif entered and scene.scene_file_path.ends_with("/command_center.tscn") and scene.has_node("Room"):
		set_process(false)
		var room: Control = scene.get_node("Room")
		if room.position.distance_to((scene.size - room.size * room.scale) * 0.5) > 1:
			failed = true
			push_error("La sala no está centrada")
		_shot("cuartel")
		await tree.create_timer(0.35).timeout
		print("OPENING menu=", played, " room=", entered, " failed=", failed)
		tree.quit(1 if failed else 0)
