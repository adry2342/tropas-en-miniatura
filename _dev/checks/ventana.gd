extends Node
## Modos de pantalla y resoluciones desde el propio panel de Ajustes: tamaño pedido, barra de título a la vista, el
## juego llena la ventana y la resolución guardada no cambia sola (tampoco al entrar en combate).
## Siempre con _dev/checks/pantalla.sh. CAPTURA=script.ps1 guarda cómo se ve la ventana de verdad.
var ok := true
var panel: SettingsPanel
var shots := 0


func _ready() -> void:
	ProfileManager.persist = false
	GameStateManager.persist = false
	ProfileManager.battle_tutorial_done = true
	_run.call_deferred()


func _run() -> void:
	var tree := get_tree()
	get_parent().remove_child(self)
	tree.root.add_child(self)
	tree.change_scene_to_file("res://Scenes/UI/main_menu.tscn")
	await tree.scene_changed
	await tree.create_timer(0.8).timeout
	var native := SettingsManager.get_native_resolution()
	var usable := DisplayServer.screen_get_usable_rect(get_window().current_screen)
	print("monitor %d %s útil %s" % [get_window().current_screen, native, usable])
	await _capture("menu")
	var frame := SettingsManager.frame
	for i in 3:
		var motion := InputEventMouseMotion.new()
		motion.position = frame._button(i).get_center()
		_send(motion)
		await tree.create_timer(0.25).timeout
		await _capture("barra%d" % i, true)
	var title := Vector2(250, 18)
	_click(title, true)
	await tree.process_frame
	_check(frame.maximized, "doble clic")
	_click(title, true)
	await tree.process_frame
	_check(not frame.maximized and SettingsManager.game_size() == Vector2i(1280, 720), "doble clic restaura")
	tree.paused = true
	await _drag(title, Vector2(250, usable.position.y - get_window().position.y))
	await tree.process_frame
	_check(frame.maximized, "arrastrar hasta arriba en pausa")
	await _drag(title, Vector2(320, 40))
	await tree.process_frame
	_check(not frame.maximized and absi(get_window().position.y - usable.position.y - 22) <= 1, "arrastrar maximizada: %s" % get_window().position)
	await _edges()
	tree.paused = false
	var button: Button = tree.current_scene.settings_button
	_click(get_window().get_final_transform() * button.get_global_rect().get_center())
	await tree.process_frame
	panel = tree.current_scene.settings
	_check(panel != null, "clic en Ajustes")
	if not panel:
		panel = tree.current_scene.open_settings()
	await tree.create_timer(0.4).timeout
	await _capture("ajustes")
	await _mode(2)
	_check(panel._res_opt.disabled and panel._res_opt.text.begins_with("%d × %d" % [native.x, native.y]), "a pantalla completa enseña %s" % panel._res_opt.text)
	_check(panel._window_note[1].visible, "no explica por qué no se puede elegir")
	_check(SettingsManager.game_size() == native, "no llena el monitor")
	var free_note: String = panel._mode_note[1].text
	_check(Input.mouse_mode == Input.MOUSE_MODE_VISIBLE, "sin bordes encierra el ratón")
	await _shot("completa")
	await _mode(0)
	_check(not panel._res_opt.disabled and not panel._window_note[1].visible, "en ventana no deja elegir")
	await _pick(panel._res_opt, 0) # la guardada, si no cabe, desaparece de la lista al elegir otra
	for i in panel._resolutions.size(): # todas las que ofrece, de una en una
		var size := panel._resolutions[i]
		await _pick(panel._res_opt, i)
		if size == native:
			_check(SettingsManager.frame.maximized and get_window().size == usable.size, "la del monitor no llena")
			await _shot("maximizada")
		else:
			_check(get_window().mode == Window.MODE_WINDOWED and SettingsManager.game_size() == size, "pedí %s" % size)
			if i == 0:
				await _shot("menor")
		for scale_ui: int in [80, 120, 100]:
			SettingsManager.set_ui_scale(scale_ui)
			await tree.process_frame
			var w := get_window()
			var rect := w.get_final_transform() * w.get_visible_rect()
			_check(rect.is_equal_approx(Rect2(Vector2(0, SettingsManager.frame.bar), SettingsManager.game_size())), "zona %s a %d" % [rect, scale_ui])
		_visible_bar(usable)
	# De maximizada a otra, a pantalla completa y vuelta.
	await _pick(panel._res_opt, 0)
	_check(SettingsManager.game_size() == panel._resolutions[0], "de maximizada a pequeña")
	SettingsManager._window_focused = false # no encerrarle el ratón a quien esté usando el equipo
	await _mode(1)
	_check(panel._mode_note[1].visible and panel._mode_note[1].text != free_note, "no explica en qué se diferencian los dos modos")
	await _shot("exclusiva")
	_check(SettingsManager.game_size() == native, "pantalla completa exclusiva")
	await _mode(0)
	_check(not panel._mode_note[1].visible, "en ventana sobra la aclaración")
	_check(SettingsManager.game_size() == Vector2i(1280, 720), "al volver a ventana recupera su tamaño")
	_visible_bar(usable)
	# Revertir deja todo como estaba.
	panel._res_opt.select(panel._resolutions.size() - 1)
	panel._res_opt.item_selected.emit(panel._resolutions.size() - 1)
	await tree.create_timer(0.3).timeout
	panel._revert_video()
	await tree.create_timer(0.3).timeout
	_check(SettingsManager.game_size() == Vector2i(1280, 720) and panel._res_opt.text == "1280 × 720", "revertir")
	# F11 dos veces.
	SettingsManager.toggle_fullscreen()
	await tree.create_timer(0.4).timeout
	_check(SettingsManager.game_size() == native, "F11 a pantalla completa")
	SettingsManager.toggle_fullscreen()
	await tree.create_timer(0.4).timeout
	_check(SettingsManager.game_size() == Vector2i(1280, 720), "F11 vuelve a ventana: %s" % get_window().size)
	# Entrar en combate y cambiar la escala no tocan la resolución guardada; estirar la ventana, sí.
	SettingsManager.set_ui_scale(110)
	await tree.create_timer(0.7).timeout
	SettingsManager.set_ui_scale(100)
	GameStateManager.reset_run()
	tree.change_scene_to_file("res://Scenes/UI/command_center.tscn")
	await tree.scene_changed
	await tree.create_timer(1.0).timeout
	await _capture("base")
	# Pulsar un objeto y soltarlo en la barra no lo deja hundido ni encendido.
	var spot: CCHotspot = tree.current_scene.find_children("*", "CCHotspot", true, false)[0]
	var from: Vector2 = get_window().get_final_transform() * spot.get_global_transform_with_canvas() * _solid(spot)
	var place := get_window().position
	var hits := [0]
	spot.button_down.connect(func(): hits[0] += 1)
	await _drag(from, Vector2(420, 12))
	_check(hits[0] == 1, "la prueba no ha llegado a pulsar el objeto")
	_check(not spot.is_pressed() and get_window().position == place, "un objeto se queda pulsado al soltar en la barra")
	await tree.create_timer(0.6).timeout
	_check(spot._sink < 0.01 and spot._lift < 0.01, "el objeto sigue encendido: %.2f %.2f" % [spot._sink, spot._lift])
	SettingsManager.set_resolution(native)
	GameStateManager.deployed_troops_data.append({"card": UnitFactory.make_recruit(), "cell": 5, "position": Vector2.ZERO})
	tree.change_scene_to_file("res://Scenes/Battle/battle.tscn")
	await tree.scene_changed
	await tree.create_timer(0.9).timeout
	_check(SettingsManager.resolution == native, "el combate cambió la resolución a %s" % SettingsManager.resolution)
	await _shot("combate_maximizada")
	_check(get_window().get_visible_rect().size.is_equal_approx(Biome.FIELD), "ancha")
	await _capture("combate")
	_click(SettingsManager.frame._button(1).get_center())
	await tree.create_timer(0.3).timeout
	_check(not SettingsManager.frame.maximized, "restaurar")
	get_window().size = Vector2i(1100, 640 + SettingsManager.frame.bar)
	await tree.process_frame
	_check(get_window().get_visible_rect().size.x == Biome.FIELD.x and get_window().get_visible_rect().size.y > Biome.FIELD.y, "estrecha")
	await tree.create_timer(0.9).timeout
	_check(SettingsManager.resolution == Vector2i(1100, 640), "estirada a mano se recuerda: %s" % SettingsManager.resolution)
	await _shot("combate_a_mano")
	_click(SettingsManager.frame._button(1).get_center())
	await tree.create_timer(0.9).timeout
	_check(SettingsManager.resolution == native, "maximizada a mano se recuerda: %s" % SettingsManager.resolution)
	_click(SettingsManager.frame._button(0).get_center())
	await tree.process_frame
	_check(get_window().mode == Window.MODE_MINIMIZED, "minimizar")
	get_window().mode = Window.MODE_WINDOWED
	await tree.create_timer(0.3).timeout
	_click(SettingsManager.frame._button(2).get_center())
	_check(closed, "cerrar")
	print("VENTANA ", "OK" if ok else "FALLO")
	tree.quit(0 if ok else 1)


func _mode(i: int) -> void:
	await _pick(panel._mode_opt, i)


func _pick(option: OptionButton, i: int) -> void:
	option.select(i)
	option.item_selected.emit(i)
	await get_tree().create_timer(0.25).timeout
	panel._dialog.get_ok_button().pressed.emit()
	await get_tree().create_timer(0.65).timeout
	var w := get_window()
	print("%s → modo=%d pos=%s tamaño=%s guardada=%s" % [option.text, w.mode, w.position, w.size, SettingsManager.resolution])


func _visible_bar(usable: Rect2i) -> void:
	var top := get_window().position.y
	_check(SettingsManager._title_height() > 0 and top >= usable.position.y - 8, "la barra de título queda en %d" % top)


func _shot(id: String) -> void:
	if not OS.has_environment("CAPTURA"):
		return
	if get_window().mode in [Window.MODE_WINDOWED, Window.MODE_MAXIMIZED]: # nada encima al capturar (a pantalla completa, tocarlo descuadra 2 píxeles)
		get_window().always_on_top = true
	await get_tree().create_timer(0.2).timeout
	var pid := OS.create_process("powershell", ["-NoProfile", "-ExecutionPolicy", "Bypass", "-File", OS.get_environment("CAPTURA"), str(OS.get_process_id()), id])
	while OS.is_process_running(pid):
		await get_tree().process_frame
	if get_window().always_on_top:
		get_window().always_on_top = false


func _check(good: bool, text: String) -> void:
	if not good:
		ok = false
		push_error(text)

var closed := false

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		closed = true

## Lo mismo que hace el motor con un aviso del ratón: primero la ventana y luego el juego.
## Un punto macizo del objeto, donde responde al clic.
func _solid(spot: CCHotspot) -> Vector2:
	for y in range(4, int(spot.size.y), 6):
		for x in range(4, int(spot.size.x), 6):
			var p := Vector2(x, y)
			if spot.hits(p) and spot.hits(p + Vector2(8, 8)):
				return p + Vector2(4, 4)
	return spot.size * 0.5


func _send(event: InputEventMouse) -> void:
	event.global_position = event.position
	get_window().window_input.emit(event)
	get_window().push_input(event)


## Ratón simulado: `finish` se mide desde donde estaba la ventana al pulsar, como el escritorio.
func _drag(start: Vector2, finish: Vector2) -> void:
	var w := get_window()
	var origin := w.position
	var at := [origin + Vector2i(start)]
	SettingsManager.frame.pointer = func() -> Vector2i: return at[0]
	var down := InputEventMouseButton.new()
	down.button_index = MOUSE_BUTTON_LEFT
	down.position = start
	down.pressed = true
	_send(down)
	for step: float in [0.3, 0.7, 1.0]:
		at[0] = origin + Vector2i(start.lerp(finish, step))
		var motion := InputEventMouseMotion.new()
		motion.position = Vector2(at[0] - w.position)
		motion.button_mask = MOUSE_BUTTON_MASK_LEFT
		_send(motion)
		await get_tree().process_frame
		await get_tree().process_frame
	var up := InputEventMouseButton.new()
	up.button_index = MOUSE_BUTTON_LEFT
	up.position = Vector2(at[0] - w.position)
	_send(up)
	await get_tree().process_frame


## Estira desde los ocho lados: el contrario no se mueve y el juego sigue llenando lo que queda.
func _edges() -> void:
	var w := get_window()
	for side: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1), Vector2i(1, 1), Vector2i(-1, -1), Vector2i(1, -1), Vector2i(-1, 1)]:
		var before := Rect2i(w.position, w.size)
		for grow: int in [14, -14]:
			var start := (Vector2(w.size) * (Vector2(side) + Vector2.ONE) * 0.5).clamp(Vector2(2, 2), Vector2(w.size) - Vector2(3, 3))
			await _drag(start, start + Vector2(side) * grow)
			if grow > 0:
				var now := Rect2i(w.position, w.size)
				_check(w.size == before.size + side.abs() * 14, "estirar %s: %s → %s" % [side, before.size, w.size])
				if side.x < 0:
					_check(now.end.x == before.end.x, "se mueve el lado contrario %s" % side)
				if side.y < 0:
					_check(now.end.y == before.end.y, "se mueve el lado contrario %s" % side)
		_check(Rect2i(w.position, w.size) == before, "volver de estirar %s: %s" % [side, Rect2i(w.position, w.size)])


func _click(pixel: Vector2, twice := false) -> void:
	for down: bool in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.position = pixel
		event.pressed = down
		event.double_click = twice and down
		_send(event)


func _capture(id: String, crop := false) -> void:
	await RenderingServer.frame_post_draw
	var img := get_window().get_texture().get_image()
	if crop:
		img = img.get_region(Rect2i(img.get_width() - 150, 0, 150, SettingsManager.frame.bar))
		img.resize(img.get_width() * 4, img.get_height() * 4, Image.INTERPOLATE_NEAREST)
	img.save_png("res://_dev/shots/ventana_%s.png" % id)
