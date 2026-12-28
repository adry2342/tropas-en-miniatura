class_name SettingsPanel
extends Control
## Panel de configuración accesible durante la pausa.

signal closed

const PANEL_SIZE := Vector2(648, 550)
var _panel: PanelContainer
var _mode_opt: OptionButton
var _monitor_opt: OptionButton
var _res_opt: OptionButton
var _mode_note: Array[Control] = []   ## Qué hace cada modo a pantalla completa
var _window_note: Array[Control] = [] ## Por qué no se puede elegir la resolución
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
var _credits_button: Button
var _credits: CreditsPanel
var _saver_check: CheckButton
## Lo asigna el Centro de mando antes de añadir el panel. Sin él no se ofrece la visita (menú y pausa).
var on_repeat_tour: Callable

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_build()
	_load_values()
	var sm := _sm()
	if sm and sm.has_signal("settings_changed"):
		sm.settings_changed.connect(_load_window_values)
	if OS.has_feature("mobile"):
		_back_button.grab_focus()
	else:
		_mode_opt.grab_focus()

func _exit_tree() -> void:
	var sm := _sm()
	if sm and sm.has_signal("settings_changed") and sm.settings_changed.is_connected(_load_window_values):
		sm.settings_changed.disconnect(_load_window_values)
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

## Los créditos se abren encima y Escape vuelve a los ajustes.
func open_credits() -> void:
	if is_instance_valid(_credits):
		return
	_credits = CreditsPanel.new()
	_credits.name = "Credits"
	_credits.closed.connect(func():
		if is_instance_valid(_credits_button):
			_credits_button.grab_focus())
	add_child(_credits)

func _sm() -> Node:
	return get_node_or_null("/root/SettingsManager")

## El tamaño depende del espacio disponible y nunca del contenido de la pestaña.
func _fit_panel() -> void:
	_panel.custom_minimum_size = PANEL_SIZE.min((size - Vector2(32, 32)).max(Vector2.ZERO))


func _row(grid: GridContainer, title: String, ctrl: Control) -> void:
	var label := UiKit.label(title, 16, UiKit.TEXT)
	label.clip_text = true
	label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	label.tooltip_text = title
	label.mouse_filter = Control.MOUSE_FILTER_PASS
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label.custom_minimum_size.x = 100
	grid.add_child(label)
	ctrl.custom_minimum_size = Vector2(180, 46 if UiKit.is_touch() else 38)
	ctrl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_child(ctrl)


## Aclaración bajo un ajuste: hueco y texto, una fila de la tabla.
func _hint(grid: GridContainer) -> Array[Control]:
	var parts: Array[Control] = [Control.new(), UiKit.wrap_label("", 13, UiKit.MUTED)]
	for part in parts:
		grid.add_child(part)
	return parts


func _set_hint(parts: Array[Control], text: String) -> void:
	(parts[1] as Label).text = text
	for part in parts:
		part.visible = text != ""


func _page(tabs: TabContainer, title: String) -> VBoxContainer:
	var scroll := ScrollContainer.new()
	scroll.name = title
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	tabs.add_child(scroll)
	var content := VBoxContainer.new()
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content.add_theme_constant_override("separation", 10)
	scroll.add_child(content)
	return content


func _grid(parent: VBoxContainer) -> GridContainer:
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 16)
	grid.add_theme_constant_override("v_separation", 10)
	parent.add_child(grid)
	return grid


func _option() -> OptionButton:
	var option := OptionButton.new()
	option.fit_to_longest_item = false
	option.clip_text = true
	option.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	UiKit.style_button(option, UiKit.PANEL_2, UiKit.BORDER)
	UiKit.style_dropdown(option)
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
	_panel = UiKit.panel(UiKit.BG, UiKit.BORDER, 14, 2, 22)
	center.add_child(_panel)
	resized.connect(_fit_panel)
	_fit_panel()
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	_panel.add_child(box)
	var header := HBoxContainer.new()
	box.add_child(header)
	var title := UiKit.label("⚙  CONFIGURACIÓN", 26, UiKit.GOLD)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	header.add_child(title)
	var x := Button.new()
	x.text = "✕"
	UiKit.style_button(x, UiKit.PANEL_2, UiKit.BORDER)
	UiKit.touch_size(x, 48.0, 46.0)
	x.pressed.connect(close)
	header.add_child(x)
	var tabs := TabContainer.new()
	tabs.size_flags_vertical = Control.SIZE_EXPAND_FILL
	tabs.add_theme_stylebox_override("panel", UiKit.style(UiKit.INK, Color.TRANSPARENT, 8, 0, 12))
	# El TabBar coloca las zonas pulsables contiguas. Separar solo el fondo.
	for state in ["tab_selected", "tab_unselected", "tab_hovered"]:
		var color := UiKit.INK if state == "tab_selected" else (UiKit.PANEL_2 if state == "tab_hovered" else UiKit.PANEL)
		var tab := UiKit.style(color, Color.TRANSPARENT, 7, 0, 10)
		tab.content_margin_right += 6
		tab.content_margin_bottom += 7
		tab.expand_margin_right = -6
		tab.expand_margin_bottom = -7
		tabs.add_theme_stylebox_override(state, tab)
	tabs.add_theme_color_override("font_selected_color", UiKit.GOLD)
	if UiKit.is_touch():
		var tb := tabs.get_tab_bar()
		tb.custom_minimum_size.y = 44.0
		tb.add_theme_font_size_override("font_size", 16)
	box.add_child(tabs)
	var video_page := _page(tabs, "Vídeo")
	var video := _grid(video_page)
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
	_mode_note = _hint(video)
	var screens: int = _sm().get_screen_count()
	if screens > 1:
		_monitor_opt = _option()
		for i in screens:
			_monitor_opt.add_item("Monitor %d" % (i + 1))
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
	_window_note = _hint(video)
	if OS.has_feature("mobile"): # en un móvil no se eligen ni la ventana ni la resolución
		for part in video.get_children():
			part.hide()
	_vsync_opt = _option()
	for label_text: String in ["Desactivado", "Activado", "Adaptativo"]:
		_vsync_opt.add_item(label_text)
	_vsync_opt.item_selected.connect(func(i: int):
		_sm().set_vsync_mode(i)
		_note.modulate.a = 1.0 if i != 0 else 0.0)
	_row(video, "Sincronización vertical", _vsync_opt)
	_fps_opt = _option()
	for fps: int in SettingsManager.FPS_LIMITS:
		_fps_opt.add_item("Sin límite" if fps == 0 else ("Igual que la pantalla" if fps == -1 else "%d FPS" % fps))
	_fps_opt.item_selected.connect(func(i: int): _sm().set_max_fps(SettingsManager.FPS_LIMITS[i]))
	_row(video, "Límite de FPS", _fps_opt)
	_fps_check = CheckButton.new()
	_fps_check.toggled.connect(func(on: bool) -> void:
		_fps_check.text = "Sí" if on else "No"
		_sm().set_show_fps(on))
	_row(video, "Mostrar FPS", _fps_check)
	if not OS.has_feature("mobile"): # el móvil ya detiene el juego al salir de él
		_saver_check = CheckButton.new()
		_saver_check.name = "BackgroundSaverCheck"
		_saver_check.tooltip_text = "Baja el juego a %d FPS mientras usas otra ventana. Gasta menos batería, pero se ve a tirones." % SettingsManager.UNFOCUSED_FPS
		_saver_check.toggled.connect(func(on: bool) -> void:
			_saver_check.text = "Sí" if on else "No"
			_sm().set_background_saver(on))
		_row(video, "Ahorro en segundo plano", _saver_check)
	_note = UiKit.label("VSync limita los FPS al refresco de la pantalla.", 13, UiKit.MUTED)
	_note.custom_minimum_size.y = 24
	_note.clip_text = true
	_note.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	video_page.add_child(_note)
	var audio := _grid(_page(tabs, "Audio"))
	_volume_row(audio, "General", "Master", _sm().master_volume)
	_volume_row(audio, "Música", "Music", _sm().music_volume)
	_volume_row(audio, "Efectos", "SFX", _sm().sfx_volume)
	var interface := _grid(_page(tabs, "Interfaz"))
	_scale_opt = _option()
	for value: int in range(SettingsManager.UI_SCALE_MIN, SettingsManager.UI_SCALE_MAX + 1, 10):
		_scale_opt.add_item("%d %%" % value)
	_scale_opt.item_selected.connect(func(i: int): _sm().set_ui_scale(SettingsManager.UI_SCALE_MIN + i * 10))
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
	if on_repeat_tour.is_valid():
		var repeat_tour := Button.new()
		repeat_tour.name = "RepeatTourButton"
		repeat_tour.text = "Repetir visita"
		UiKit.style_button(repeat_tour, UiKit.PANEL_2, UiKit.BORDER, UiKit.TEXT, 8)
		repeat_tour.pressed.connect(func():
			close()
			on_repeat_tour.call())
		_row(interface, "Visita al cuartel", repeat_tour)
	_build_dev_section(_page(tabs, "Pruebas"))
	_back_button = Button.new()
	_back_button.name = "BackButton"
	_back_button.text = "Volver"
	_back_button.custom_minimum_size = Vector2(200, 46 if UiKit.is_touch() else 44)
	UiKit.style_button(_back_button, UiKit.PANEL_2, UiKit.BORDER, UiKit.TEXT, 8)
	_back_button.pressed.connect(close)
	_credits_button = Button.new()
	_credits_button.name = "CreditsButton"
	_credits_button.text = "Créditos"
	_credits_button.custom_minimum_size = Vector2(130, _back_button.custom_minimum_size.y)
	UiKit.style_button(_credits_button, UiKit.PANEL, UiKit.BORDER, UiKit.TEXT, 8)
	_credits_button.pressed.connect(open_credits)
	var footer := HBoxContainer.new()
	footer.alignment = BoxContainer.ALIGNMENT_CENTER
	footer.add_theme_constant_override("separation", 14)
	footer.add_child(_back_button)
	footer.add_child(_credits_button)
	box.add_child(footer)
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
	slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	if UiKit.is_touch():
		slider.custom_minimum_size.y = 44.0
	row.add_child(slider)
	var percent := UiKit.label("%d %%" % value, 16, UiKit.TEXT)
	percent.custom_minimum_size.x = 62
	percent.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	row.add_child(percent)
	slider.value_changed.connect(func(v: float):
		percent.text = "%d %%" % int(v)
		_sm().set_volume(bus, int(v)))
	_row(grid, title, row)

func _video_changed() -> void:
	_load_window_values()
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
	_load_window_values()

## Solo el desbloqueo está disponible en las exportaciones de distribución.
func _build_dev_section(v: VBoxContainer) -> void:
	v.add_child(HSeparator.new())
	v.add_child(UiKit.wrap_label("Activa todas las especialidades, sus mejoras disponibles y el hangar. El desbloqueo se guarda en tu perfil.", 14, UiKit.TEXT))
	unlock_all_button = Button.new()
	unlock_all_button.name = "UnlockAllButton"
	unlock_all_button.custom_minimum_size = Vector2(250, 46 if UiKit.is_touch() else 44)
	UiKit.style_button(unlock_all_button, Color(0.18, 0.28, 0.16), UiKit.UP, Color.WHITE, 8)
	unlock_all_button.pressed.connect(_on_unlock_all)
	v.add_child(unlock_all_button)
	_refresh_unlock_button()
	if not OS.is_debug_build():
		return
	delete_save_button = Button.new()
	delete_save_button.name = "DeleteSaveButton"
	delete_save_button.text = "🗑 Borrar partida guardada"
	delete_save_button.tooltip_text = "Borra veteranos, medallas, especialidades y el archivo guardado"
	delete_save_button.custom_minimum_size = Vector2(250, 46 if UiKit.is_touch() else 44)
	UiKit.style_button(delete_save_button, Color(0.3, 0.1, 0.08), UiKit.DOWN, Color.WHITE, 8)
	delete_save_button.pressed.connect(_on_delete_save)
	v.add_child(delete_save_button)
	no_save_check = CheckButton.new()
	no_save_check.name = "NoSaveCheck"
	no_save_check.clip_text = true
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
	_dev_info.clip_text = true
	_dev_info.name = "DevInfo"
	v.add_child(_dev_info)


func _pm() -> Node:
	return get_node_or_null("/root/ProfileManager")


func _refresh_unlock_button() -> void:
	var pm := _pm()
	unlock_all_button.disabled = pm == null or pm.has_all_upgrades()
	unlock_all_button.text = "Todo desbloqueado" if unlock_all_button.disabled else "Desbloquear todo"
	if pm and not pm.dev_unlock_all:
		unlock_all_button.text += " (+999 medallas)"


func _on_unlock_all() -> void:
	var pm := _pm()
	if pm:
		pm.dev_unlock_everything()
		_refresh_unlock_button()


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
		_refresh_unlock_button()
		var gsm := get_node_or_null("/root/GameStateManager")
		if gsm and gsm.has_method("abandon_run"):
			gsm.abandon_run()
		_dev_info.text = "✓ Partida guardada borrada: el perfil empieza de cero."


func _load_values() -> void:
	var sm := _sm()
	if sm == null:
		return
	_load_window_values()
	_vsync_opt.select(sm.vsync_mode)
	_fps_check.set_pressed_no_signal(sm.show_fps)
	_fps_check.text = "Sí" if sm.show_fps else "No"
	if _saver_check:
		_saver_check.set_pressed_no_signal(sm.background_saver)
		_saver_check.text = "Sí" if sm.background_saver else "No"
	var index: int = SettingsManager.FPS_LIMITS.find(sm.max_fps)
	_fps_opt.select(index if index >= 0 else SettingsManager.FPS_LIMITS.size() - 1)
	_scale_opt.select(clampi(roundi((sm.ui_scale - SettingsManager.UI_SCALE_MIN) / 10.0), 0, _scale_opt.item_count - 1))
	_note.modulate.a = 1.0 if sm.vsync_mode != 0 else 0.0


func _load_window_values() -> void:
	var sm := _sm()
	_mode_opt.select(sm.window_mode)
	if _monitor_opt:
		_monitor_opt.select(sm.monitor)
	var mobile := OS.has_feature("mobile")
	var embedded := Engine.is_embedded_in_editor()
	var windowed: bool = sm.window_mode == SettingsManager.WindowMode.VENTANA and not mobile and not embedded
	# A pantalla completa manda el monitor: enseñar la última de la ventana hacía creer que se jugaba a esa.
	var native: Vector2i = sm.get_native_resolution()
	_resolutions = [native]
	var current := native
	if windowed:
		_resolutions = sm.get_resolutions()
		current = sm.resolution
		if current not in _resolutions:
			_resolutions.append(current)
	_res_opt.clear()
	for i in _resolutions.size():
		var r := _resolutions[i]
		var suffix := ""
		if windowed and not sm.fits_window(r):
			suffix = " (maximizada)"
		elif r not in SettingsManager.RESOLUTIONS and r != native:
			suffix = " (a mano)"
		_res_opt.add_item("%d × %d%s" % [r.x, r.y, suffix])
	_res_opt.select(_resolutions.find(current))
	_mode_opt.disabled = mobile or embedded
	_mode_opt.tooltip_text = "Solo disponible en PC" if mobile else ""
	if _monitor_opt:
		_monitor_opt.disabled = embedded
	_res_opt.disabled = not windowed
	_res_opt.tooltip_text = "Solo disponible en PC" if mobile else ""
	var hint := ""
	if embedded:
		hint = "Dentro de Godot, el tamaño lo pone su panel de juego."
	elif not windowed and not mobile:
		hint = "Se usa la del monitor. Para elegir otra, pon «Ventana»."
	_set_hint(_window_note, hint)
	hint = ""
	if not mobile and not embedded:
		match sm.window_mode:
			SettingsManager.WindowMode.PANTALLA_COMPLETA:
				hint = "El ratón no sale del juego. Con Alt+Tab se suelta."
			SettingsManager.WindowMode.SIN_BORDES:
				hint = "Llena el monitor, pero el ratón puede pasar al otro."
	_set_hint(_mode_note, hint)
