class_name SettingsPanel
extends Control
## Panel de configuración accesible durante la pausa.

signal closed
var _mode_opt: OptionButton
var _monitor_opt: OptionButton
var _res_opt: OptionButton
var _vsync_opt: OptionButton
var _fps_opt: OptionButton
var _fps_check: CheckButton
var _scale_opt: OptionButton
var _note: Label
var _resolutions: Array[Vector2i] = []
var _dialog: ConfirmationDialog
var _timer: Timer
var _seconds: int = 10
var unlock_all_button: Button
var delete_save_button: Button
var no_save_check: CheckButton
var _dev_info: Label
var _delete_armed: bool = false
var _back_button: Button

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_build()
	_load_values()
	var sm := _sm()
	if sm and sm.has_signal("settings_changed"):
		sm.settings_changed.connect(_load_values)
	if OS.has_feature("mobile"):
		_back_button.grab_focus()
	else:
		_mode_opt.grab_focus()

func _exit_tree() -> void:
	var sm := _sm()
	if sm and sm.has_signal("settings_changed") and sm.settings_changed.is_connected(_load_values):
		sm.settings_changed.disconnect(_load_values)
	if _dialog and _dialog.visible and sm:
		sm.revert_video_change()

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		if _dialog.visible:
			_revert_video()
		else:
			close()
		get_viewport().set_input_as_handled()

func close() -> void:
	if _dialog.visible:
		_revert_video()
	closed.emit()
	queue_free()

func _sm() -> Node:
	return get_node_or_null("/root/SettingsManager")

func _row(grid: GridContainer, title: String, ctrl: Control, hint: String = "") -> void:
	var label := UiKit.label(title, 16, UiKit.TEXT)
	label.tooltip_text = hint
	if hint != "":
		UiKit.bind_tap_tip(label, hint)
	grid.add_child(label)
	ctrl.custom_minimum_size = Vector2(260, 46 if UiKit.is_touch() else 38)
	ctrl.tooltip_text = hint
	grid.add_child(ctrl)

func _grid(parent: Node, title: String) -> GridContainer:
	var grid := GridContainer.new()
	grid.name = title
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 24)
	grid.add_theme_constant_override("v_separation", 10)
	parent.add_child(grid)
	return grid

func _option() -> OptionButton:
	var option := OptionButton.new()
	UiKit.style_button(option, UiKit.PANEL_2, UiKit.BORDER)
	UiKit.touch_option(option)
	return option

func _build() -> void:
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.72)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var panel := UiKit.panel(UiKit.BG, UiKit.BORDER, 14, 2, 22)
	panel.custom_minimum_size = Vector2(620, 0)
	center.add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	panel.add_child(box)
	var header := HBoxContainer.new()
	box.add_child(header)
	var title := UiKit.label("⚙  CONFIGURACIÓN", 26, UiKit.GOLD)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(title)
	var x := Button.new()
	x.text = "✕"
	UiKit.style_button(x, UiKit.PANEL_2, UiKit.BORDER)
	UiKit.touch_size(x, 48.0, 46.0)
	x.pressed.connect(close)
	header.add_child(x)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(560, 440)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	box.add_child(scroll)
	var tabs := TabContainer.new()
	tabs.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if UiKit.is_touch():
		var tb := tabs.get_tab_bar()
		tb.custom_minimum_size.y = 44.0
		tb.add_theme_font_size_override("font_size", 16)
	scroll.add_child(tabs)
	var video := _grid(tabs, "Vídeo")
	_mode_opt = _option()
	_mode_opt.name = "WindowModeOption"
	for n: String in SettingsManager.WINDOW_MODE_NAMES:
		_mode_opt.add_item(n)
	_mode_opt.item_selected.connect(func(i: int):
		_sm().begin_video_change()
		_sm().set_window_mode(i)
		_video_changed())
	_row(video, "Modo de pantalla", _mode_opt)
	UiKit.bind_tap_tip(_mode_opt, "", true)
	_monitor_opt = _option()
	for i: int in range(_sm().get_screen_count()):
		_monitor_opt.add_item("Monitor %d" % (i + 1))
	if _sm().get_screen_count() > 1:
		_monitor_opt.item_selected.connect(func(i: int):
			_sm().begin_video_change()
			_sm().set_monitor(i)
			_video_changed())
		_row(video, "Monitor", _monitor_opt)
	_res_opt = _option()
	_res_opt.name = "ResolutionOption"
	_res_opt.item_selected.connect(func(i: int):
		_sm().begin_video_change()
		_sm().set_resolution(_resolutions[i])
		_video_changed())
	_row(video, "Resolución", _res_opt)
	UiKit.bind_tap_tip(_res_opt, "", true)
	_vsync_opt = _option()
	for label_text: String in ["Desactivado", "Activado", "Adaptativo"]:
		_vsync_opt.add_item(label_text)
	_vsync_opt.item_selected.connect(func(i: int):
		_sm().set_vsync_mode(i)
		_update_enabled())
	_row(video, "Sincronización vertical", _vsync_opt)
	_fps_opt = _option()
	for fps: int in SettingsManager.FPS_LIMITS:
		_fps_opt.add_item("Sin límite" if fps == 0 else ("Igual que el monitor" if fps == -1 else "%d FPS" % fps))
	_fps_opt.item_selected.connect(func(i: int): _sm().set_max_fps(SettingsManager.FPS_LIMITS[i]))
	_row(video, "Límite de FPS", _fps_opt)
	_note = UiKit.wrap_label("Con VSync, los FPS no pasan del refresco del monitor", 12, UiKit.MUTED, 460)
	video.add_child(_note)
	video.add_child(Control.new())
	_fps_check = CheckButton.new()
	_fps_check.toggled.connect(func(on: bool): _sm().set_show_fps(on))
	_row(video, "Mostrar FPS", _fps_check)
	var audio := _grid(tabs, "Audio")
	_volume_row(audio, "General", "Master", _sm().master_volume)
	_volume_row(audio, "Música", "Music", _sm().music_volume)
	_volume_row(audio, "Efectos", "SFX", _sm().sfx_volume)
	var interface := _grid(tabs, "Interfaz")
	_scale_opt = _option()
	for value: int in range(80, 151, 10):
		_scale_opt.add_item("%d %%" % value)
	_scale_opt.item_selected.connect(func(i: int): _sm().set_ui_scale(80 + i * 10))
	_row(interface, "Escala de interfaz", _scale_opt)
	var repeat_tutorial := Button.new()
	repeat_tutorial.text = "Repetir tutorial"
	UiKit.style_button(repeat_tutorial, UiKit.PANEL_2, UiKit.BORDER, UiKit.TEXT, 8)
	repeat_tutorial.pressed.connect(func():
		var pm := _pm()
		if pm:
			pm.battle_tutorial_done = false
			pm.save_profile()
	)
	_row(interface, "Primera batalla", repeat_tutorial)
	if OS.is_debug_build():
		var dev := VBoxContainer.new()
		dev.name = "Pruebas"
		tabs.add_child(dev)
		_build_dev_section(dev)
	_back_button = Button.new()
	_back_button.name = "BackButton"
	_back_button.text = "Volver"
	_back_button.custom_minimum_size = Vector2(200, 46 if UiKit.is_touch() else 44)
	_back_button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	UiKit.style_button(_back_button, UiKit.PANEL_2, UiKit.BORDER, UiKit.TEXT, 8)
	_back_button.pressed.connect(close)
	box.add_child(_back_button)
	_dialog = ConfirmationDialog.new()
	_dialog.title = "Confirmar vídeo"
	_dialog.ok_button_text = "Mantener"
	_dialog.cancel_button_text = "Revertir"
	_dialog.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(_dialog)
	_dialog.confirmed.connect(_confirm_video)
	_dialog.canceled.connect(_revert_video)
	_dialog.close_requested.connect(_revert_video)
	_timer = Timer.new()
	_timer.wait_time = 1.0
	_timer.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(_timer)
	_timer.timeout.connect(_tick_video)

func _volume_row(grid: GridContainer, title: String, bus: String, value: int) -> void:
	var row := HBoxContainer.new()
	var slider := HSlider.new()
	slider.min_value = 0
	slider.max_value = 100
	slider.step = 1
	slider.value = value
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if UiKit.is_touch():
		slider.custom_minimum_size.y = 44.0
		slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(slider)
	var percent := UiKit.label("%d %%" % value, 16, UiKit.TEXT)
	row.add_child(percent)
	slider.value_changed.connect(func(v: float):
		percent.text = "%d %%" % int(v)
		_sm().set_volume(bus, int(v)))
	_row(grid, title, row)

func _video_changed() -> void:
	_load_values()
	_seconds = 10
	_dialog.dialog_text = "¿Mantener esta configuración? Se revertirá en %d s" % _seconds
	_dialog.popup_centered()
	_timer.start()

func _tick_video() -> void:
	_seconds -= 1
	if _seconds <= 0:
		_revert_video()
	else:
		_dialog.dialog_text = "¿Mantener esta configuración? Se revertirá en %d s" % _seconds

func _confirm_video() -> void:
	_timer.stop()
	_sm().confirm_video_change()

func _revert_video() -> void:
	_timer.stop()
	_sm().revert_video_change()
	_dialog.hide()
	_load_values()

## PROVISIONAL: herramientas para probar el juego (quitar antes de publicar).
func _build_dev_section(v: VBoxContainer) -> void:
	v.add_child(HSeparator.new())
	v.add_child(UiKit.label("PRUEBAS  ·  provisional", 13, Color(1.0, 0.6, 0.3)))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	v.add_child(row)
	unlock_all_button = Button.new()
	unlock_all_button.name = "UnlockAllButton"
	unlock_all_button.text = "🔓 Desbloquear todo"
	unlock_all_button.tooltip_text = "Todas las especialidades, el hangar del Modo Infinito y +999 🏅"
	unlock_all_button.custom_minimum_size = Vector2(250, 46 if UiKit.is_touch() else 44)
	UiKit.style_button(unlock_all_button, Color(0.18, 0.28, 0.16), UiKit.UP, Color.WHITE, 8)
	unlock_all_button.pressed.connect(_on_unlock_all)
	row.add_child(unlock_all_button)
	delete_save_button = Button.new()
	delete_save_button.name = "DeleteSaveButton"
	delete_save_button.text = "🗑 Borrar partida guardada"
	delete_save_button.tooltip_text = "Borra veteranos, medallas, especialidades y el archivo guardado"
	delete_save_button.custom_minimum_size = Vector2(250, 46 if UiKit.is_touch() else 44)
	UiKit.style_button(delete_save_button, Color(0.3, 0.1, 0.08), UiKit.DOWN, Color.WHITE, 8)
	delete_save_button.pressed.connect(_on_delete_save)
	row.add_child(delete_save_button)
	no_save_check = CheckButton.new()
	no_save_check.name = "NoSaveCheck"
	no_save_check.text = "No guardar nada mientras el juego esté abierto"
	no_save_check.tooltip_text = "Para pruebas: lo que hagas no se escribe en AppData (al cerrar el juego se vuelve a guardar normal)"
	UiKit.touch_size(no_save_check, 0.0, 44.0)
	var pm := _pm()
	no_save_check.set_pressed_no_signal(pm != null and not pm.persist)
	no_save_check.toggled.connect(func(on: bool):
		var p := _pm()
		if p:
			p.persist = not on
		_dev_info.text = "No se guardará nada en esta sesión." if on else "El progreso se vuelve a guardar.")
	v.add_child(no_save_check)
	_dev_info = UiKit.label("", 13, UiKit.GOLD)
	_dev_info.name = "DevInfo"
	v.add_child(_dev_info)


func _pm() -> Node:
	return get_node_or_null("/root/ProfileManager")


func _on_unlock_all() -> void:
	var pm := _pm()
	if pm:
		pm.dev_unlock_everything()
		_dev_info.text = "✓ Todo desbloqueado (+999 🏅)."


## Dos pulsaciones: la primera pide confirmación (3 s), la segunda borra.
func _on_delete_save() -> void:
	if not _delete_armed:
		_delete_armed = true
		delete_save_button.text = "⚠ Pulsa otra vez para borrar"
		get_tree().create_timer(3.0).timeout.connect(func():
			if is_instance_valid(self) and _delete_armed:
				_delete_armed = false
				delete_save_button.text = "🗑 Borrar partida guardada")
		return
	_delete_armed = false
	delete_save_button.text = "🗑 Borrar partida guardada"
	var pm := _pm()
	if pm:
		pm.delete_save()
		var gsm := get_node_or_null("/root/GameStateManager")
		if gsm and gsm.has_method("abandon_run"):
			gsm.abandon_run()
		_dev_info.text = "✓ Partida guardada borrada: el perfil empieza de cero."


func _load_values() -> void:
	var sm := _sm()
	if sm == null:
		return
	_mode_opt.select(sm.window_mode)
	_monitor_opt.select(sm.monitor)
	_resolutions = sm.get_resolutions()
	_res_opt.clear()
	if not _resolutions.has(sm.resolution):
		_resolutions.append(sm.resolution)
	for r: Vector2i in _resolutions:
		var prefix := "Personalizada " if r == sm.resolution and not sm.get_resolutions().has(r) else ""
		_res_opt.add_item("%s%d × %d" % [prefix, r.x, r.y])
	_res_opt.select(_resolutions.find(sm.resolution))
	_vsync_opt.select(sm.vsync_mode)
	_fps_check.set_pressed_no_signal(sm.show_fps)
	var index: int = SettingsManager.FPS_LIMITS.find(sm.max_fps)
	_fps_opt.select(index if index >= 0 else SettingsManager.FPS_LIMITS.size() - 1)
	_scale_opt.select(clampi(roundi((sm.ui_scale - 80) / 10.0), 0, 7))
	_update_enabled()

func _update_enabled() -> void:
	var mobile := OS.has_feature("mobile")
	_mode_opt.disabled = mobile
	_mode_opt.tooltip_text = "Solo disponible en PC" if mobile else ""
	_res_opt.disabled = mobile or _mode_opt.selected != SettingsManager.WindowMode.VENTANA
	_res_opt.tooltip_text = "Solo disponible en PC" if mobile else ""
	_note.visible = _vsync_opt.selected != 0
