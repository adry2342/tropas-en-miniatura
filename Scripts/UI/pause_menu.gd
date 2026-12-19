extends CanvasLayer
## Menú global de pausa y puente para el botón Atrás de Android.

var _button: Button
var _overlay: Control
var _settings: SettingsPanel
var _confirmation: Control
var _scene: Node


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 100
	get_tree().set_quit_on_go_back(false)
	_button = Button.new()
	_button.text = "⏸"
	_button.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_button.offset_left = -65
	_button.offset_right = -15
	_button.offset_top = 65
	_button.offset_bottom = 115
	UiKit.style_button(_button, UiKit.PANEL, UiKit.BORDER)
	_button.pressed.connect(_open)
	add_child(_button)
	_button.hide()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		var event := InputEventAction.new()
		event.action = "ui_cancel"
		event.pressed = true
		Input.parse_input_event(event)


func _process(_delta: float) -> void:
	var current := get_tree().current_scene
	if current != _scene:
		_scene = current
		_close()
	_button.visible = _is_run() and _overlay == null and not get_tree().paused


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
		_confirmation.queue_free()
		_confirmation = null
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
	get_tree().paused = true
	_overlay = Control.new()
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
	var title := UiKit.label("PAUSA", 34, UiKit.GOLD)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(title)
	_add_button(box, "Reanudar", _close)
	_add_button(box, "Ajustes", _open_settings)
	_add_button(box, "Volver al Centro de mando", _confirm.bind("res://Scenes/UI/command_center.tscn"))
	_add_button(box, "Salir al menú principal", _confirm.bind("res://Scenes/UI/main_menu.tscn"))


func _add_button(parent: Node, title: String, action: Callable) -> void:
	var button := Button.new()
	button.text = title
	button.custom_minimum_size = Vector2(320, 48)
	UiKit.style_button(button, UiKit.PANEL, UiKit.BORDER)
	button.pressed.connect(action)
	parent.add_child(button)


func _open_settings() -> void:
	if _settings != null:
		return
	_settings = SettingsPanel.new()
	_settings.process_mode = Node.PROCESS_MODE_ALWAYS
	_settings.closed.connect(func() -> void: _settings = null)
	_overlay.add_child(_settings)


func _confirm(path: String) -> void:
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
	panel.add_child(box)
	box.add_child(UiKit.label("Se perderá la operación en curso", 20, UiKit.TEXT))
	_add_button(box, "Confirmar", _leave.bind(path))
	_add_button(box, "Cancelar", func() -> void: _confirmation.queue_free(); _confirmation = null)


func _leave(path: String) -> void:
	GameStateManager.reset_run()
	_close()
	get_tree().change_scene_to_file(path)


func _close() -> void:
	if _overlay != null and is_instance_valid(_overlay):
		_overlay.queue_free()
	_overlay = null
	_settings = null
	_confirmation = null
	if is_inside_tree():
		get_tree().paused = false
