extends Control
## Menú principal: Jugar (→ Centro de mando), Configuración y Salir.
## El Códice, la run normal, los veteranos y las especialidades viven en el Centro de mando.

@export_file("*.tscn") var hub_scene_path: String = "res://Scenes/UI/command_center.tscn"

# Cargar en el hilo de la escena, una vez, bajo la cubierta de la intro.
@onready var _camp_entry: GDScript = load("res://Scripts/UI/camp_entry.gd")
@onready var play_button: Button = $CenterContainer/VBoxContainer/PlayButton
@onready var quit_button: Button = $CenterContainer/VBoxContainer/QuitButton
var settings_button: Button
var credits_button: Button
var settings: SettingsPanel = null
var credits: CreditsPanel = null
var _version_label: Label


func _ready() -> void:
	Audio.music(&"menu")
	_style()
	play_button.pressed.connect(_on_play_button_pressed)
	settings_button.pressed.connect(open_settings)
	credits_button.pressed.connect(open_credits)
	quit_button.pressed.connect(_on_quit_button_pressed)
	resized.connect(_place_version)
	_place_version()
	play_button.grab_focus()


func _on_play_button_pressed() -> void:
	if not hub_scene_path.is_empty():
		if get_tree().root.has_node("CampEntry"):
			return
		var entry: CanvasLayer = _camp_entry.new()
		entry.name = "CampEntry"
		entry.destination = hub_scene_path
		get_tree().root.add_child(entry)
	else:
		push_error("No hub scene path assigned!")


## Abre el panel de Configuración (vídeo).
func open_settings() -> SettingsPanel:
	if settings and is_instance_valid(settings):
		return settings
	settings = SettingsPanel.new()
	settings.name = "Settings"
	settings.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	settings.closed.connect(func():
		settings = null
		if is_instance_valid(settings_button):
			settings_button.grab_focus())
	settings.z_index = 10
	add_child(settings)
	return settings


## Abre el panel de Créditos.
func open_credits() -> CreditsPanel:
	if credits and is_instance_valid(credits):
		return credits
	credits = CreditsPanel.new()
	credits.name = "Credits"
	credits.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	credits.closed.connect(func():
		credits = null
		if is_instance_valid(credits_button):
			credits_button.grab_focus())
	credits.z_index = 10
	add_child(credits)
	return credits


func _on_quit_button_pressed() -> void:
	get_tree().root.propagate_notification(NOTIFICATION_WM_CLOSE_REQUEST)
	get_tree().quit()


## Título y botones con el estilo común de la UI (UiKit).
func _style() -> void:
	var field := preload("res://Scripts/UI/frontline.gd").new(true)
	# El lienzo comparte los píxeles de la ventana sin ampliar una imagen de 1152 × 648.
	var backdrop := CanvasLayer.new()
	backdrop.layer = -1
	add_child(backdrop)
	$BackgroundColor.hide()
	field.name = "MenuBattle"
	backdrop.add_child(field)
	var center := $CenterContainer
	center.z_index = 5
	center.anchor_top = 0.815
	var box: VBoxContainer = $CenterContainer/VBoxContainer
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation",18)
	box.add_child(row)
	settings_button = Button.new()
	row.add_child(settings_button)
	play_button.reparent(row)
	credits_button = Button.new()
	row.add_child(credits_button)
	quit_button.reparent(row)
	settings_button.text = "Ajustes"
	play_button.text = "¡JUGAR!"
	credits_button.text = "Créditos"
	quit_button.text = "Salir"
	for b in [settings_button,play_button,credits_button,quit_button]:
		var main: bool = b == play_button
		b.custom_minimum_size = Vector2(245,72) if main else Vector2(152,48)
		b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		b.add_theme_font_size_override("font_size",34 if main else 19)
		UiKit.style_button(b, Color("df5a16") if main else UiKit.BG, Color("ffdb58") if main else Color("8ed8de"),Color.WHITE,16)
	settings_button.focus_neighbor_right = settings_button.get_path_to(play_button)
	play_button.focus_neighbor_left = play_button.get_path_to(settings_button)
	play_button.focus_neighbor_right = play_button.get_path_to(credits_button)
	credits_button.focus_neighbor_left = credits_button.get_path_to(play_button)
	credits_button.focus_neighbor_right = credits_button.get_path_to(quit_button)
	quit_button.focus_neighbor_left = quit_button.get_path_to(credits_button)
	var logo := Control.new()
	add_child(logo)
	logo.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	logo.mouse_filter = MOUSE_FILTER_IGNORE
	for i in 2:
		var line := UiKit.label("TROPAS" if i==0 else "EN MINIATURA",91 if i==0 else 52,Color("ffcc35") if i==0 else Color("fff7db"))
		line.size = Vector2(820,120)
		line.position = Vector2(-410,30 if i==0 else 133)
		line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		line.add_theme_constant_override("outline_size",17 if i==0 else 13)
		line.add_theme_constant_override("shadow_offset_y",8)
		line.add_theme_constant_override("shadow_outline_size",14)
		logo.add_child(line)
	logo.rotation_degrees = -3
	UiKit.pop(logo)
	var ver := str(ProjectSettings.get_setting("application/config/version", ""))
	if ver != "":
		_version_label = UiKit.label("v%s" % ver, 13, Color(UiKit.TEXT, 0.7))
		_version_label.name = "VersionLabel"
		_version_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		_version_label.add_theme_constant_override("outline_size", 3)
		_version_label.add_theme_color_override("font_outline_color", UiKit.INK)
		_version_label.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
		_version_label.z_index = 6
		add_child(_version_label)


func _place_version() -> void:
	if _version_label == null or not is_inside_tree():
		return
	var m := UiKit.safe_margins(get_viewport())
	var right := float(m.right)
	var bottom := float(m.bottom)
	_version_label.offset_left = -160.0 - right
	_version_label.offset_right = -14.0 - right
	_version_label.offset_top = -28.0 - bottom
	_version_label.offset_bottom = -8.0 - bottom


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel") and settings == null and credits == null:
		get_viewport().set_input_as_handled()
		_on_quit_button_pressed()
