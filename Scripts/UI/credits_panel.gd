class_name CreditsPanel
extends Control
## Panel modal de créditos, licencias y versión accesible desde el menú principal.

signal closed

var _back_button: Button
var _third_party_box: VBoxContainer
var _third_party_toggle: Button


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_build()
	Audio.sfx(&"ui_open")
	_back_button.grab_focus()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		close()
		get_viewport().set_input_as_handled()


## Cierra el panel y devuelve el foco al menú principal.
func close() -> void:
	Audio.sfx(&"ui_close")
	closed.emit()
	queue_free()


func _build() -> void:
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.72)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(dim)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	var panel := UiKit.panel(UiKit.BG, UiKit.BORDER, 14, 2, 22)
	panel.custom_minimum_size = Vector2(640, 0)
	center.add_child(panel)

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	panel.add_child(box)

	var header := HBoxContainer.new()
	box.add_child(header)
	var title := UiKit.label("CRÉDITOS", 26, UiKit.GOLD)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(title)

	var close_btn := Button.new()
	close_btn.text = "✕"
	UiKit.style_button(close_btn, UiKit.PANEL_2, UiKit.BORDER)
	UiKit.touch_size(close_btn, 48.0, 46.0)
	close_btn.pressed.connect(close)
	header.add_child(close_btn)

	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(580, 440)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	box.add_child(scroll)

	var content := VBoxContainer.new()
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content.add_theme_constant_override("separation", 14)
	scroll.add_child(content)

	_add_authors_section(content)
	content.add_child(HSeparator.new())
	_add_godot_section(content)
	content.add_child(HSeparator.new())
	_add_fonts_section(content)
	_add_audio_section(content)
	content.add_child(HSeparator.new())
	_add_footer_section(content)

	_back_button = Button.new()
	_back_button.name = "BackButton"
	_back_button.text = "Volver"
	_back_button.custom_minimum_size = Vector2(200, 46 if UiKit.is_touch() else 44)
	_back_button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	UiKit.style_button(_back_button, UiKit.PANEL_2, UiKit.BORDER, UiKit.TEXT, 8)
	_back_button.pressed.connect(close)
	box.add_child(_back_button)


func _add_section_title(parent: VBoxContainer, text: String) -> void:
	var lbl := UiKit.label(text, 18, UiKit.GOLD)
	parent.add_child(lbl)


func _add_authors_section(parent: VBoxContainer) -> void:
	_add_section_title(parent, "Equipo")
	var authors := UiKit.wrap_label(
		"Un juego de Adrián Rouco Insua y Sergio García Figueiras",
		16,
		UiKit.TEXT,
		540.0
	)
	parent.add_child(authors)


func _add_godot_section(parent: VBoxContainer) -> void:
	_add_section_title(parent, "Motor")
	var intro := UiKit.wrap_label(
		"Hecho con Godot Engine (licencia MIT).",
		15,
		UiKit.TEXT,
		540.0
	)
	parent.add_child(intro)

	var mit_text := Engine.get_license_text().strip_edges()
	if mit_text != "":
		var mit_lbl := UiKit.wrap_label(mit_text, 12, UiKit.MUTED, 540.0)
		parent.add_child(mit_lbl)

	_third_party_toggle = Button.new()
	_third_party_toggle.text = "Mostrar avisos de terceros de Godot"
	_third_party_toggle.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	UiKit.style_button(_third_party_toggle, UiKit.PANEL_2, UiKit.BORDER, UiKit.TEXT, 6, 6.0)
	UiKit.touch_size(_third_party_toggle, 0.0, 46.0)
	_third_party_toggle.pressed.connect(_on_toggle_third_party)
	parent.add_child(_third_party_toggle)

	_third_party_box = VBoxContainer.new()
	_third_party_box.visible = false
	_third_party_box.add_theme_constant_override("separation", 6)
	parent.add_child(_third_party_box)


func _on_toggle_third_party() -> void:
	if _third_party_box.get_child_count() == 0:
		_populate_third_party_info()
	_third_party_box.visible = not _third_party_box.visible
	_third_party_toggle.text = (
		"Ocultar avisos de terceros de Godot"
		if _third_party_box.visible
		else "Mostrar avisos de terceros de Godot"
	)


func _populate_third_party_info() -> void:
	var entries: Array[Dictionary] = Engine.get_copyright_info()
	for entry: Dictionary in entries:
		var comp_name: String = str(entry.get("name", ""))
		var parts: Array = entry.get("parts", [])
		var lines: PackedStringArray = PackedStringArray()
		for part_var: Variant in parts:
			if part_var is Dictionary:
				var part: Dictionary = part_var
				var license_name: String = str(part.get("license", ""))
				var copyrights: Array = part.get("copyright", [])
				var cp_joined := ", ".join(PackedStringArray(copyrights))
				if cp_joined != "" and license_name != "":
					lines.append("%s (%s)" % [cp_joined, license_name])
				elif license_name != "":
					lines.append(license_name)
		var summary := comp_name
		if not lines.is_empty():
			summary += " — " + " | ".join(lines)
		var lbl := UiKit.wrap_label(summary, 11, UiKit.MUTED, 540.0)
		_third_party_box.add_child(lbl)


func _add_fonts_section(parent: VBoxContainer) -> void:
	_add_section_title(parent, "Tipografías (SIL Open Font License 1.1)")
	var font_entries: Array[Dictionary] = [
		{
			"name": "Cinzel",
			"path": "res://Assets/Fonts/OFL_Cinzel.txt",
			"fallback": "Copyright 2020 The Cinzel Project Authors (https://github.com/NDISCOVER/Cinzel)"
		},
		{
			"name": "EB Garamond",
			"path": "res://Assets/Fonts/OFL_EBGaramond.txt",
			"fallback": "Copyright 2017 The EB Garamond Project Authors (https://github.com/octaviopardo/EBGaramond12)"
		},
		{
			"name": "Share Tech Mono",
			"path": "res://Assets/Fonts/OFL_ShareTechMono.txt",
			"fallback": "Copyright (c) 2012, Carrois Type Design, Ralph du Carrois"
		},
	]
	for item: Dictionary in font_entries:
		var cp_line: String = _read_first_line(str(item["path"]), str(item["fallback"]))
		var lbl := UiKit.wrap_label(
			"• %s — %s — SIL Open Font License 1.1" % [str(item["name"]), cp_line],
			13,
			UiKit.MUTED,
			540.0
		)
		parent.add_child(lbl)


func _add_audio_section(parent: VBoxContainer) -> void:
	const AUDIO_LICENSES_PATH := "res://Assets/Audio/LICENSES.txt"
	if not FileAccess.file_exists(AUDIO_LICENSES_PATH):
		return
	var file := FileAccess.open(AUDIO_LICENSES_PATH, FileAccess.READ)
	if file == null:
		return
	var text := file.get_as_text().strip_edges()
	if text == "":
		return
	parent.add_child(HSeparator.new())
	_add_section_title(parent, "Audio")
	var lbl := UiKit.wrap_label(text, 13, UiKit.MUTED, 540.0)
	parent.add_child(lbl)


func _add_footer_section(parent: VBoxContainer) -> void:
	var ver := str(ProjectSettings.get_setting("application/config/version", ""))
	var copy_text := "© 2026 Adrián Rouco Insua y Sergio García Figueiras."
	if ver != "":
		copy_text += "  ·  Versión %s" % ver
	var copy_lbl := UiKit.wrap_label(copy_text, 14, UiKit.TEXT, 540.0)
	parent.add_child(copy_lbl)

	var ai_lbl := UiKit.wrap_label(
		"Desarrollado con ayuda de herramientas de IA.",
		11,
		Color(UiKit.MUTED, 0.72),
		540.0
	)
	parent.add_child(ai_lbl)


func _read_first_line(path: String, fallback: String) -> String:
	if not FileAccess.file_exists(path):
		return fallback
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return fallback
	var line := file.get_line().strip_edges()
	return line if line != "" else fallback
