extends CanvasLayer
## Menú global de pausa y puente para el botón Atrás de Android.

const BUTTON_SIZE := 50.0
const BUTTON_MARGIN := 8.0

var _button: Button
var _overlay: Control
var _settings: SettingsPanel
var _confirmation: Control
var _scene: Node
var _resume_button: Button
var _settings_button: Button
var _back_frame := -1        ## Android avisa dos veces de cada «Atrás»: solo cuenta la primera
var _focus_before: Control   ## Quién tenía el foco al abrir: sin devolvérselo, el teclado y el mando se quedan sin nada


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 100
	UiKit.style_tooltips()
	get_tree().set_quit_on_go_back(false)
	if not OS.has_feature("mobile"):
		return
	_button = Button.new()
	_button.focus_mode = Control.FOCUS_NONE
	_button.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	UiKit.style_button(_button, UiKit.PANEL, UiKit.BORDER)
	_button.pressed.connect(_open)
	# Dibujado: el signo de la fuente sale en Android como un emoji naranja.
	_button.draw.connect(func() -> void:
		for x: float in [-7.0, 7.0]:
			_button.draw_rect(Rect2(_button.size / 2.0 + Vector2(x - 3.5, -10.0), Vector2(7, 20)), Color.WHITE))
	add_child(_button)
	_button.hide()
	get_viewport().size_changed.connect(_place_button)
	_place_button()


func _place_button() -> void:
	if _button == null or not is_inside_tree():
		return
	var m := UiKit.safe_margins(get_viewport())
	## Los FPS ocupan la izquierda y el Ejército puede ocupar todo el borde inferior.
	var right := float(m.right) + BUTTON_MARGIN
	var top := float(m.top) + BUTTON_MARGIN
	_button.offset_left = -BUTTON_SIZE - right
	_button.offset_right = -right
	_button.offset_top = top
	_button.offset_bottom = top + BUTTON_SIZE


## El tutorial deja pasar los toques solo si el botón está en pantalla.
func contains_button_point(point: Vector2) -> bool:
	return _button != null and _button.visible and _button.get_global_rect().has_point(point)


var _transition := false
var _pending_pause := false


func begin_transition() -> void:
	_transition = true
	get_tree().paused = true


func cancel_transition() -> void:
	_transition = false
	_pending_pause = false
	get_tree().paused = false


func end_transition() -> void:
	var requested := _pending_pause
	cancel_transition()
	if requested:
		_open()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		var frame := Engine.get_process_frames()
		if _back_frame >= 0 and frame - _back_frame <= 2:
			return
		_back_frame = frame
		for down in [true, false]:
			var event := InputEventAction.new()
			event.action = "ui_cancel"
			event.pressed = down
			Input.parse_input_event(event)
	elif what == NOTIFICATION_APPLICATION_PAUSED:
		if _transition:
			_pending_pause = true
		elif _is_run() and _overlay == null and not get_tree().paused and _scene.get("is_battle_over") != true:
			# En pleno aviso no se pueden añadir nodos: el combate quedaba parado y sin menú al volver al juego.
			_open.call_deferred()


func _process(_delta: float) -> void:
	var current := get_tree().current_scene
	if current != _scene:
		_scene = current
		_close()
		if _button != null:
			_forget_touch()
	if _button != null:
		_button.visible = (_is_run() and _overlay == null and not get_tree().paused
				and not GameStateManager.ui_blocking and _scene.get("is_battle_over") != true)


## Android deja el «ratón» donde se levantó el dedo: al cambiar de pantalla saltaba la ayuda del botón que cayera debajo.
func _forget_touch() -> void:
	var away := InputEventMouseMotion.new()
	away.position = Vector2(-1000, -1000)
	away.global_position = away.position
	Input.parse_input_event(away)


func _is_run() -> bool:
	if not is_instance_valid(_scene):
		return false
	return _scene.scene_file_path in ["res://Scenes/Map/map.tscn", "res://Scenes/Battle/battle.tscn"]


func _unhandled_input(event: InputEvent) -> void:
	if not event.is_action_pressed("ui_cancel"):
		return
	if _settings != null and is_instance_valid(_settings):
		_settings.close()
	elif _confirmation != null and is_instance_valid(_confirmation):
		_close_confirmation()
	elif _overlay != null:
		_close()
	elif _is_run() and not get_tree().paused:
		_open()
	else:
		var settings := get_tree().root.find_children("*", "SettingsPanel", true, false)
		if settings.is_empty():
			return
		(settings.back() as SettingsPanel).close()
	get_viewport().set_input_as_handled()


func _open() -> void:
	if not _is_run() or _overlay != null or get_tree().paused:
		return
	var box := _build("PAUSA")
	_resume_button = _add_button(box, "Reanudar", _close)
	_settings_button = _add_button(box, "Ajustes", _open_settings)
	_add_button(box, "Volver al Centro de mando", _confirm.bind("res://Scenes/UI/command_center.tscn"))
	_add_button(box, "Salir al menú principal", _confirm.bind("res://Scenes/UI/main_menu.tscn"))
	_resume_button.grab_focus()


## Escape en el Centro de mando. No hay partida que perder, así que sale sin pedir confirmación.
func open_camp(settings: Callable, leave: Callable) -> void:
	if _overlay != null or get_tree().paused:
		return
	var box := _build("MENÚ")
	_resume_button = _add_button(box, "Seguir aquí", _close)
	_add_button(box, "Ajustes", _close_and.bind(settings))
	_add_button(box, "Salir al menú principal", _close_and.bind(leave))
	_resume_button.grab_focus()


## Escape en el menú principal: antes cerraba el juego sin preguntar.
func ask_quit(quit: Callable) -> void:
	if _overlay != null or get_tree().paused:
		return
	var box := _build("¿SALIR DEL JUEGO?")
	_resume_button = _add_button(box, "Seguir jugando", _close)
	_add_button(box, "Salir", _close_and.bind(quit))
	_resume_button.grab_focus()


func _close_and(action: Callable) -> void:
	_close()
	action.call()


## Pausa el juego y monta el recuadro con su título. Devuelve la caja donde van los botones.
func _build(heading: String) -> VBoxContainer:
	get_tree().paused = true
	_focus_before = get_viewport().gui_get_focus_owner()
	Audio.sfx(&"ui_open")
	_overlay =Control.new()
	_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_overlay)
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.72)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_overlay.add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_overlay.add_child(center)
	var panel := UiKit.panel(UiKit.BG, UiKit.BORDER, 14, 2, 22)
	center.add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	panel.add_child(box)
	var title := UiKit.label(heading, 34, UiKit.GOLD)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(title)
	return box


func _add_button(parent: Node, title: String, action: Callable) -> Button:
	var button := Button.new()
	button.text = title
	button.custom_minimum_size = Vector2(320, 48)
	UiKit.style_button(button, UiKit.PANEL, UiKit.BORDER)
	button.pressed.connect(action)
	parent.add_child(button)
	return button


func _open_settings() -> void:
	if _settings != null:
		return
	_settings = SettingsPanel.new()
	_settings.process_mode = Node.PROCESS_MODE_ALWAYS
	_settings.closed.connect(func() -> void:
		_settings = null
		if is_instance_valid(_settings_button):
			_settings_button.grab_focus())
	_overlay.add_child(_settings)


func _confirm(path: String) -> void:
	Audio.sfx(&"ui_open")
	_confirmation = Control.new()
	_confirmation.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_overlay.add_child(_confirmation)
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.8)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_confirmation.add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_confirmation.add_child(center)
	var panel := UiKit.panel(UiKit.BG, UiKit.GOLD, 14, 2, 22)
	center.add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	panel.add_child(box)
	var warning := "Se perderá la operación en curso"
	if GameStateManager.endless_active:
		warning = "Se guardará la expedición"
		if GameStateManager.run_phase == GameStateManager.PHASE_COMBAT:
			warning = "Retirarse del combate cuesta una vida"
	var message := UiKit.label(warning, 20, UiKit.TEXT)
	message.name = "Warning"
	box.add_child(message)
	_add_button(box, "Confirmar", _leave.bind(path))
	var cancel := _add_button(box, "Cancelar", _close_confirmation)
	cancel.grab_focus()


func _close_confirmation() -> void:
	if _confirmation != null and is_instance_valid(_confirmation):
		Audio.sfx(&"ui_close")
		_confirmation.queue_free()
	_confirmation = null
	if is_instance_valid(_resume_button):
		_resume_button.grab_focus()


func _leave(path: String) -> void:
	if GameStateManager.endless_active:
		if not GameStateManager.endless_leave():
			var message := _confirmation.find_child("Warning", true, false) as Label
			message.text = "Error al guardar. Reintenta o cancela."
			return
	else:
		GameStateManager.abandon_run()
	_close()
	get_tree().change_scene_to_file(path)


func _close() -> void:
	var was_open := _overlay != null
	if _overlay != null and is_instance_valid(_overlay):
		_overlay.queue_free()
	_overlay = null
	_settings = null
	_confirmation = null
	_resume_button = null
	_settings_button = null
	if was_open and is_inside_tree():
		get_tree().paused = false
	if was_open:
		Audio.sfx(&"ui_close")
		if is_instance_valid(_focus_before) and _focus_before.is_visible_in_tree():
			_focus_before.grab_focus()
	_focus_before = null
