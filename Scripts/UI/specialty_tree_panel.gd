class_name SpecialtyTreePanel
extends Control
const Art := preload("res://Scripts/UI/supply_art.gd")
const GroundShadow := preload("res://Scripts/Troops/ground_shadow.gd")
const RIM := preload("res://Assets/Terminal/patch_rim.png")
const TWILL := preload("res://Assets/Terminal/patch_twill.png")
const RIBBON := preload("res://Assets/Terminal/ribbon.png")
const CHEVRONS: Array[Texture2D] = [preload("res://Assets/Terminal/chevron_1.png"), preload("res://Assets/Terminal/chevron_2.png"),
	preload("res://Assets/Terminal/chevron_3.png"), preload("res://Assets/Terminal/chevron_4.png")]

## Estuche de insignias (meta-progresión de especialidades entre runs). Una caja de madera forrada de fieltro:
##  - Izquierda: un rótulo de tela por especialidad, con su parche y cuatro galones de rango.
##  - De la especialidad elegida sale una cinta que cruza el estuche y une su parche con las mejoras 1..4.
##    Lo conseguido está cosido; lo que falta solo está hilvanado en el fieltro.
##  - Abajo: la ficha con la miniatura de la tropa y su pasiva, y la ficha de la mejora con su botón.
## El fieltro, la cinta y los parches se tiñen con el color de la especialidad.
## Piezas: _dev/art/gen_specialty_case.py → Assets/Terminal. Comprobación: _dev/checks/specialty_panel.tscn.
## Esc o el botón ✕ → emite `closed` y se libera.

signal closed

const FRAME := Vector2(1110, 622)
const FELT := Rect2(18, 60, 1074, 544)
const ROW := Rect2(34, 76, 192, 66)
const ROW_STEP := 74.0
const SHEET_A := Rect2(282, 336, 516, 254)
const SHEET_B := Rect2(810, 336, 266, 254)
const SHEET_MARGIN := 10.0   # sombra incluida en la textura
const TEXT_X := 144.0        # a la derecha de la miniatura
## Centro de cada parche, del rango 0 al 4, y radio exterior. El primero está a la altura del segundo rótulo:
## así la cinta sale recta o con una curva amplia, sin quiebros.
const PATCHES: Array[Vector2] = [Vector2(360, 183), Vector2(532, 164), Vector2(690, 210), Vector2(848, 164), Vector2(1006, 210)]
const PATCH_R := 43.0
const PATCH_R_BASE := 57.0
const TURN_X := 256.0        # por aquí sube la cinta entre los rótulos y las fichas
const RIBBON_W := 24.0
const TROOP_H := 138.0
const STAND := Vector2(67, 196)

const INK := Color("35251a")
const INK_SOFT := Color("7d6850")
const THREAD := Color("f3e6c4")
const GOLD := Color("e9b44c")
const KHAKI := Color("d2c093")
const EMBER := Color("b8552b")
const NEUTRAL := Color("8a8a76")

## Especialidad mostrada.
var selected_id: String = ""
## Nodo elegido en el árbol (0 = la especialidad; 1..MAX_RANK = mejoras).
var selected_rank: int = -1

var _frame: Control
var _board: Control
var _felt: TextureRect
var _lines: Array[Line2D] = []       # sombra, cinta y franja central
var _tail: Control
var _tree: Control
var _route := PackedVector2Array()
var _route_at := PackedFloat32Array() # longitud acumulada de cada punto
var _stops := PackedFloat32Array()    # longitud a la que está cada parche
var _ribbon_len := 0.0
var _ribbon_goal := 0.0
var _list_buttons: Dictionary = {}
var _node_buttons: Array[Button] = []
var _node_tags: Array[VBoxContainer] = []
var _medals_label: Label
var _info_card: Control
var _node_card: Control
var _info_text: VBoxContainer
var _node_text: VBoxContainer
var _rig: TroopRig
var _dossier_name: Label
var _dossier_status: Label
var _weapons: HBoxContainer
var _dossier_desc: Label
var _passive_title: Label
var _dossier_passive: Label
var _node_title: Label
var _node_desc: Label
var _reason_label: Label
var _action_button: Button
var _action_medal: TextureRect
var _time: float = 0.0
var _cheer_t: float = -1.0
var _sewn_rank: int = -1             # parche recién cosido
var _sewn_t: float = 1.0
var _hover: int = -1


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_build()
	var pm := _pm()
	if pm and pm.has_signal("progress_changed"):
		pm.progress_changed.connect(refresh)
	get_viewport().size_changed.connect(_fit)
	_fit()
	var specs := GameContent.specialties()
	select_specialty(specs[0].id if not specs.is_empty() else "")
	Audio.sfx(&"ui_open")
	_board.modulate.a = 0.0
	_board.position.y = 14.0
	var tw := create_tween().set_parallel()
	tw.tween_property(_board, "modulate:a", 1.0, 0.18)
	tw.tween_property(_board, "position:y", 0.0, 0.28).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


func _pm() -> Node:
	return get_node_or_null("/root/ProfileManager")


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		close()
		get_viewport().set_input_as_handled()


func close() -> void:
	if is_queued_for_deletion():
		return
	Audio.sfx(&"ui_close")
	closed.emit()
	queue_free()


func _process(delta: float) -> void:
	_time += delta
	_sewn_t = minf(1.0, _sewn_t + delta * 2.6)
	if not is_equal_approx(_ribbon_len, _ribbon_goal):
		_ribbon_len = lerpf(_ribbon_goal, _ribbon_len, exp(-delta * 8.5))
		if absf(_ribbon_goal - _ribbon_len) < 0.5:
			_ribbon_len = _ribbon_goal
		_lay_ribbon()
	_tree.queue_redraw()
	if _rig == null or not _rig.visible:
		return
	if _cheer_t < 0.0:
		_rig.animate(delta, false, 0.0, false)
		return
	_cheer_t += delta
	_rig.cheer(1, _cheer_t, delta, false)
	if _cheer_t > 1.8:
		_cheer_t = -1.0
		_place_troop()


# ================================================================ API

func select_specialty(id: String) -> void:
	var sp := GameContent.find_specialty(id)
	if sp == null:
		return
	selected_id = sp.id
	var rank := _rank(sp.id)
	selected_rank = mini(rank + 1, SpecialtyProgression.MAX_RANK) if SpecialtyProgression.is_unlocked(sp.id) else 0
	_cheer_t = -1.0
	_place_troop()
	refresh()


func select_node(r: int) -> void:
	selected_rank = clampi(r, 0, SpecialtyProgression.MAX_RANK)
	refresh()


## Compra el siguiente rango de la especialidad elegida. Devuelve true si se desbloqueó.
func unlock_selected() -> bool:
	var pm := _pm()
	if pm == null or selected_id == "":
		return false
	var bought := selected_rank
	if bought != _rank(selected_id) + 1:
		return false
	var ok: bool = pm.unlock_next(selected_id)
	if ok:
		Audio.sfx(&"level_up")
		selected_rank = mini(_rank(selected_id) + 1, SpecialtyProgression.MAX_RANK)
		_celebrate(bought)
	else:
		Audio.sfx(&"ui_error")
	refresh()
	return ok


## Desbloquea la especialidad seleccionada si su hito ya se alcanzó.
func claim_selected() -> bool:
	var pm := _pm()
	if pm == null or not pm.has_method("claim_specialty"):
		return false
	var ok: bool = pm.claim_specialty(selected_id)
	if ok:
		Audio.sfx(&"level_up")
		selected_rank = 1
		_place_troop()
		_celebrate(0)
	else:
		Audio.sfx(&"ui_error")
	refresh()
	return ok


func get_unlock_button() -> Button:
	return _action_button if _action_button and _action_button.has_meta("unlock") else null


func refresh() -> void:
	if _board == null:
		return
	var pm := _pm()
	_medals_label.text = str(int(pm.medals) if pm else 0)
	for id in _list_buttons:
		_style_unit(_list_buttons[id], id)
	_refresh_nodes()
	_refresh_dossier()


# ================================================================ estado

func _rank(id: String) -> int:
	var pm := _pm()
	return int(pm.get_rank(id)) if pm else 0


func _claimable(id: String) -> bool:
	var pm := _pm()
	return pm != null and pm.has_method("is_specialty_claimable") and pm.is_specialty_claimable(id)


## "base", "unlocked", "next", "locked", "sealed" (especialidad bloqueada) o "claimable".
func node_state(id: String, r: int) -> String:
	if not SpecialtyProgression.is_unlocked(id):
		if r == 0:
			return "claimable" if _claimable(id) else "sealed"
		return "locked"
	var rank := _rank(id)
	if r == 0:
		return "base"
	if r <= rank:
		return "unlocked"
	return "next" if r == rank + 1 else "locked"


## Mejora sin contenido todavía. Un nodo así nunca se muestra como comprable.
func _pending(id: String, r: int) -> bool:
	return r > 0 and not SpecialtyProgression.has_upgrade(id, r)


## Tono de tela de la especialidad: con cuerpo, sin llegar a color de juguete.
static func _cloth(c: Color) -> Color:
	return Color.from_hsv(c.h, clampf(c.s * 0.95, 0.18, 0.62), 0.64)


## El mismo tono en oscuro: fondo de los parches y texto sobre papel.
static func _deep(c: Color) -> Color:
	return Color.from_hsv(c.h, clampf(c.s + 0.12, 0.25, 0.72), 0.36)


static func _felt_tone(c: Color) -> Color:
	return Color.from_hsv(c.h, clampf(c.s * 0.72, 0.12, 0.42), 0.53).lerp(Color("6f6750"), 0.22)


# ================================================================ construcción

func _build() -> void:
	var dim := ColorRect.new()
	dim.color = Color(0.05, 0.045, 0.06, 0.72)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(dim)
	_frame = Control.new() # _fit ajusta su escala; la entrada anima _board
	_frame.name = "Terminal"
	_frame.size = FRAME
	_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_frame)
	_board = Control.new()
	_board.name = "Board"
	_board.size = FRAME
	_board.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_board.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_frame.add_child(_board)
	var shade := Panel.new()
	shade.size = FRAME
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color.BLACK
	sb.set_corner_radius_all(20)
	sb.shadow_color = Color(0, 0, 0, 0.5)
	sb.shadow_size = 16
	sb.shadow_offset = Vector2(0, 8)
	shade.add_theme_stylebox_override("panel", sb)
	_board.add_child(shade)
	_felt = TextureRect.new()
	_felt.name = "Felt"
	_felt.texture = preload("res://Assets/Terminal/felt.png")
	_felt.stretch_mode = TextureRect.STRETCH_TILE
	_felt.position = FELT.position
	_felt.scale = Vector2.ONE / 2.25
	_felt.size = FELT.size * 2.25
	_felt.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_board.add_child(_felt)
	_picture(preload("res://Assets/Terminal/case.png"), Rect2(Vector2.ZERO, FRAME))
	_build_header()
	_build_ribbon()
	_build_list()
	_build_tree()
	_build_info()
	_build_node_card()


func _build_header() -> void:
	_picture(preload("res://Assets/Terminal/plate.png"), Rect2((FRAME.x - 286) * 0.5, 11, 286, 46))
	var title := _ink("Especialidades", 21)
	title.name = "Title"
	title.add_theme_color_override("font_shadow_color", Color(1, 0.93, 0.7, 0.75)) # grabado
	title.add_theme_constant_override("shadow_offset_y", 1)
	title.position = Vector2((FRAME.x - 286) * 0.5, 12)
	title.size = Vector2(286, 40)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_board.add_child(title)

	var big := UiKit.is_touch()
	var purse := PanelContainer.new() # hueco rebajado en la madera
	purse.name = "Medals"
	var well := StyleBoxFlat.new()
	well.bg_color = Color("2a190f")
	well.border_color = Color("b98a45")
	well.set_border_width_all(1)
	well.border_width_top = 2
	well.set_corner_radius_all(8)
	purse.add_theme_stylebox_override("panel", well)
	purse.position = Vector2(866, 13)
	purse.size = Vector2(126, 38)
	purse.mouse_filter = Control.MOUSE_FILTER_STOP
	UiKit.bind_tap_tip(purse, "Medallas de mando\n" + SpecialtyProgression.medals_hint())
	_board.add_child(purse)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 8)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	purse.add_child(row)
	row.add_child(UiKit.icon_rect(Art.icon("medal"), 28))
	_medals_label = _ink("0", 20, THREAD)
	_medals_label.name = "MedalsLabel"
	row.add_child(_medals_label)

	var off := Button.new()
	off.name = "CloseButton"
	off.text = "✕"
	off.focus_mode = Control.FOCUS_NONE
	var d := 46.0 if big else 38.0
	off.position = Vector2(1031 - d * 0.5, 32 - d * 0.5)
	off.size = Vector2(d, d)
	off.tooltip_text = "Volver al cuartel (Esc)"
	off.add_theme_font_override("font", UiKit.face())
	off.add_theme_font_size_override("font_size", 17)
	for st in ["normal", "hover", "pressed"]:
		var ring := StyleBoxFlat.new()
		ring.bg_color = Color("2a190f") if st == "normal" else (Color("6d2c1c") if st == "hover" else Color("1c100a"))
		ring.border_color = Color("d6a657")
		ring.set_border_width_all(2)
		ring.set_corner_radius_all(int(d * 0.5))
		off.add_theme_stylebox_override(st, ring)
	off.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	off.add_theme_color_override("font_color", THREAD)
	off.add_theme_color_override("font_hover_color", Color.WHITE)
	off.pressed.connect(close)
	UiKit.bind_button_sfx(off, -4.0, &"")
	_board.add_child(off)


func _build_ribbon() -> void:
	for spec in [[RIBBON_W + 2.0, Vector2(1, 4)], [RIBBON_W, Vector2.ZERO], [6.0, Vector2.ZERO]]:
		var l := Line2D.new()
		l.width = spec[0]
		l.position = spec[1]
		l.joint_mode = Line2D.LINE_JOINT_ROUND
		if not _lines.is_empty():
			l.texture = RIBBON
			l.texture_mode = Line2D.LINE_TEXTURE_TILE
			l.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
		l.antialiased = _lines.is_empty()
		_board.add_child(l)
		_lines.append(l)
	_lines[0].default_color = Color(0.07, 0.04, 0.05, 0.38)
	_lines[2].default_color = THREAD
	_tail = Control.new()
	_tail.name = "RibbonTail"
	_tail.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tail.draw.connect(_draw_tail)
	_board.add_child(_tail)


func _build_list() -> void:
	var specs := GameContent.specialties()
	for i in specs.size():
		var sp := specs[i]
		var b := Button.new()
		b.name = "Spec_%s" % sp.id
		b.position = ROW.position + Vector2(0, i * ROW_STEP)
		b.size = ROW.size
		b.focus_mode = Control.FOCUS_NONE
		for st in ["normal", "hover", "pressed", "focus"]:
			b.add_theme_stylebox_override(st, StyleBoxEmpty.new())
		b.pressed.connect(select_specialty.bind(sp.id))
		UiKit.bind_button_sfx(b)
		b.draw.connect(_draw_row.bind(b, sp.id))
		var n := _ink("", 16)
		n.name = "NameLabel"
		n.size = Vector2(ROW.size.x - 72, 24)
		n.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		b.add_child(n)
		var s := _ink("", 12)
		s.name = "StatusLabel"
		s.position = Vector2(64, 35)
		s.size = Vector2(ROW.size.x - 72, 18)
		b.add_child(s)
		_board.add_child(b)
		_list_buttons[sp.id] = b


func _build_tree() -> void:
	_tree = Control.new()
	_tree.name = "Tree"
	_tree.size = FRAME
	_tree.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tree.draw.connect(_draw_tree)
	_board.add_child(_tree)
	for r in SpecialtyProgression.MAX_RANK + 1:
		var tag := VBoxContainer.new() # nombre bordado bajo el parche
		tag.name = "Tag%d" % r
		tag.add_theme_constant_override("separation", -3)
		tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tag.size = Vector2(150, 0)
		tag.position = PATCHES[r] + Vector2(-75, _radius(r) + 9.0)
		for part in ["Name", "State"]:
			var l := _ink("", 15 if part == "Name" else 12, THREAD)
			l.name = part
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			l.add_theme_color_override("font_shadow_color", Color(0.08, 0.05, 0.05, 0.6))
			l.add_theme_constant_override("shadow_offset_y", 1)
			tag.add_child(l)
		_tree.add_child(tag)
		_node_tags.append(tag)

		var b := Button.new()
		b.name = "Node%d" % r
		b.size = Vector2.ONE * _radius(r) * 2.0
		b.position = PATCHES[r] - b.size * 0.5
		b.focus_mode = Control.FOCUS_NONE
		for st in ["normal", "hover", "pressed", "focus", "disabled"]:
			b.add_theme_stylebox_override(st, StyleBoxEmpty.new())
		b.pressed.connect(select_node.bind(r))
		UiKit.bind_button_sfx(b)
		if not UiKit.is_touch():
			b.mouse_entered.connect(func(): _hover = r)
			b.mouse_exited.connect(func():
				if _hover == r:
					_hover = -1)
		_tree.add_child(b)
		_node_buttons.append(b)


static func _radius(r: int) -> float:
	return PATCH_R_BASE if r == 0 else PATCH_R


func _build_info() -> void:
	_info_card = _sheet("InfoCard", SHEET_A, preload("res://Assets/Terminal/sheet_a.png"))
	var base := TextureRect.new()
	base.texture = preload("res://Assets/Terminal/plinth.png")
	base.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	base.position = STAND - Vector2(56, 14)
	base.size = Vector2(112, 38)
	base.mouse_filter = Control.MOUSE_FILTER_IGNORE
	base.draw.connect(func(): GroundShadow.paint(base, Vector2(57, 13), Vector2(34, 7), 0.55))
	_info_card.add_child(base)
	_dossier_status = _ink("", 12, INK_SOFT)
	_dossier_status.name = "SpecialtyStatus"
	_dossier_status.position = Vector2(STAND.x - 60, STAND.y + 26)
	_dossier_status.size = Vector2(120, 18)
	_dossier_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_info_card.add_child(_dossier_status)

	_weapons = HBoxContainer.new()
	_weapons.name = "Weapons"
	_weapons.alignment = BoxContainer.ALIGNMENT_END
	_weapons.add_theme_constant_override("separation", 4)
	_weapons.position = Vector2(SHEET_A.size.x - 136, 8)
	_weapons.size = Vector2(108, 26)
	_weapons.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_info_card.add_child(_weapons)

	_info_text = VBoxContainer.new()
	_info_text.name = "Text"
	_info_text.position = Vector2(TEXT_X, 8)
	_info_text.size = Vector2(SHEET_A.size.x - TEXT_X - 13, SHEET_A.size.y - 20)
	_info_text.add_theme_constant_override("separation", 3)
	_info_text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_info_card.add_child(_info_text)
	_dossier_name = _ink("", 22)
	_dossier_name.name = "SpecialtyName"
	_info_text.add_child(_dossier_name)
	_dossier_desc = _ink("", 14, INK, true)
	_dossier_desc.name = "Description"
	_info_text.add_child(_dossier_desc)
	var rule := Control.new() # pespunte de separación
	rule.custom_minimum_size.y = 7
	rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rule.draw.connect(func(): rule.draw_dashed_line(Vector2(0, 4), Vector2(rule.size.x, 4), Color(INK_SOFT, 0.55), 1.5, 6.0))
	_info_text.add_child(rule)
	_passive_title = _ink("", 15)
	_passive_title.name = "PassiveTitle"
	_info_text.add_child(_passive_title)
	_dossier_passive = _ink("", 14, INK, true)
	_dossier_passive.name = "PassiveText"
	_info_text.add_child(_dossier_passive)


func _build_node_card() -> void:
	_node_card = _sheet("NodeCard", SHEET_B, preload("res://Assets/Terminal/sheet_b.png"))
	_node_text = VBoxContainer.new()
	_node_text.name = "Text"
	_node_text.position = Vector2(18, 24)
	_node_text.size = SHEET_B.size - Vector2(36, 40)
	_node_text.add_theme_constant_override("separation", 5)
	_node_text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_node_card.add_child(_node_text)
	_node_title = _ink("", 18, INK, true)
	_node_title.name = "NodeTitle"
	_node_text.add_child(_node_title)
	_node_desc = _ink("", 14, INK, true)
	_node_desc.name = "NodeDescription"
	_node_text.add_child(_node_desc)
	var fill := Control.new()
	fill.size_flags_vertical = Control.SIZE_EXPAND_FILL
	fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_node_text.add_child(fill)
	_reason_label = _ink("", 13, EMBER, true)
	_reason_label.name = "ReasonLabel"
	_reason_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_node_text.add_child(_reason_label)
	_action_button = Button.new()
	_action_button.name = "UnlockButton"
	_action_button.custom_minimum_size = Vector2(0, 48)
	_action_button.focus_mode = Control.FOCUS_NONE
	_action_button.add_theme_font_override("font", UiKit.face())
	_action_button.add_theme_font_size_override("font_size", 17)
	_action_button.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	_action_button.pressed.connect(_on_action)
	UiKit.bind_button_sfx(_action_button)
	UiKit.bind_disabled_error_sfx(_action_button)
	_node_text.add_child(_action_button)
	_action_medal = UiKit.icon_rect(Art.icon("medal"), 28) # Button.icon se iría al borde izquierdo
	_action_button.add_child(_action_medal)


# ================================================================ refresco

func _style_unit(b: Button, id: String) -> void:
	var sp := GameContent.find_specialty(id)
	var on := id == selected_id
	var open := SpecialtyProgression.is_unlocked(id)
	@warning_ignore("shadowed_variable_base_class")
	var ready := not open and _claimable(id)
	var n: Label = b.get_node("NameLabel")
	var s: Label = b.get_node("StatusLabel")
	n.text = sp.display_name if open or ready else "Por descubrir"
	n.position = Vector2(64, 11 if open or ready else 21)
	n.add_theme_color_override("font_color", THREAD if on or not (open or ready) else INK)
	n.add_theme_font_size_override("font_size", 16 if open or ready else 14)
	s.visible = ready
	s.text = "Lista para activar"
	s.add_theme_color_override("font_color", THREAD if on else EMBER)
	b.tooltip_text = "" if open or ready else SpecialtyProgression.unlock_text(id)
	b.queue_redraw()


func _refresh_nodes() -> void:
	var sp := GameContent.find_specialty(selected_id)
	if sp == null:
		return
	var known := SpecialtyProgression.is_unlocked(sp.id) or _claimable(sp.id)
	for r in _node_buttons.size():
		var st := node_state(sp.id, r)
		_node_buttons[r].set_meta("state", st)
		_node_buttons[r].set_meta("rank", r)
		var name_l: Label = _node_tags[r].get_node("Name")
		var state_l: Label = _node_tags[r].get_node("State")
		name_l.text = _node_name(sp, r) if known else ("Por descubrir" if r == 0 else "")
		state_l.text = _tag_state(sp.id, r, st)
		var bright := _is_sewn(st) or _for_sale(sp.id, r, st)
		name_l.modulate.a = 1.0 if bright else 0.85
		state_l.modulate.a = 1.0 if bright else 0.85
		state_l.add_theme_color_override("font_color", Color("ffd98a") if _for_sale(sp.id, r, st) else THREAD)
	_plan_ribbon(sp)
	_tree.queue_redraw()


static func _is_sewn(st: String) -> bool:
	return st == "base" or st == "unlocked"


func _for_sale(id: String, r: int, st: String) -> bool:
	return st == "claimable" or (st == "next" and not _pending(id, r))


func _tag_state(id: String, r: int, st: String) -> String:
	if r == 0 or not SpecialtyProgression.is_unlocked(id):
		return ""
	if _pending(id, r):
		return "En preparación"
	match st:
		"unlocked": return "Conseguida"
		"next": return "%d medallas" % SpecialtyProgression.cost(id, r)
	return "Bloqueada"


func _node_name(sp: SpecialtyData, r: int) -> String:
	if r == 0:
		return sp.display_name
	return str(SpecialtyProgression.node(sp.id, r).get("name", "Mejora %d" % r))


func _refresh_dossier() -> void:
	var sp := GameContent.find_specialty(selected_id)
	if sp == null:
		return
	var open := SpecialtyProgression.is_unlocked(sp.id)
	@warning_ignore("shadowed_variable_base_class")
	var ready := _claimable(sp.id)
	var known := open or ready
	_dossier_name.text = sp.display_name if known else "Por descubrir"
	_dossier_name.add_theme_color_override("font_color", _deep(sp.color) if known else INK)
	if open:
		_dossier_status.text = "Rango %d de %d" % [_rank(sp.id), SpecialtyProgression.MAX_RANK]
		_dossier_desc.text = sp.description
		_passive_title.text = sp.passive_name
		_dossier_passive.text = SpecialtyProgression.passive_text(sp)
	else:
		_dossier_status.text = "Lista para activar" if ready else "Bloqueada"
		_dossier_desc.text = sp.description if ready else "Cumple el objetivo para que esta tropa se una a tu ejército."
		_passive_title.text = "Objetivo cumplido" if ready else "Objetivo"
		_dossier_passive.text = SpecialtyProgression.unlock_text(sp.id)
	_passive_title.add_theme_color_override("font_color", _deep(sp.color) if known else INK)
	_refresh_weapons(sp, known)
	# Las pasivas largas (Radioperador, Vigía) bajan de cuerpo para caber en la ficha.
	var px := 13 if _dossier_desc.text.length() + _dossier_passive.text.length() > 320 else 15
	for l in [_dossier_desc, _dossier_passive]:
		l.add_theme_font_size_override("font_size", UiKit.min_font(px))

	var r := selected_rank
	var st := node_state(sp.id, r)
	if r == 0:
		_node_title.text = sp.display_name if known else "Por descubrir"
		_node_desc.text = "El punto de partida: su pasiva y sus armas afines." if known else "Cuando cumplas el objetivo podrás activarla aquí."
	else:
		var n := SpecialtyProgression.node(sp.id, r)
		var pending := _pending(sp.id, r)
		_node_title.text = _node_name(sp, r) if known else "Mejora %d" % r
		_node_desc.text = "Esta mejora todavía se está preparando." if pending else str(n.get("description", ""))
		if not known:
			_node_desc.text = "Primero hay que descubrir la especialidad."
		var mods: Dictionary = n.get("modifiers", {})
		if known and not mods.is_empty():
			_node_desc.text += "\n" + TroopStats.describe_modifiers(mods)
		if pending and open:
			st = "pending"
	_refresh_action(sp, r, st, open)


## Un arma de muestra por cada familia afín.
func _refresh_weapons(sp: SpecialtyData, known: bool) -> void:
	for c in _weapons.get_children():
		_weapons.remove_child(c)
		c.queue_free()
	if not known:
		return
	for family in sp.affine_families:
		for w in GameContent.weapons():
			if w.family == family:
				var icon := UiKit.icon_rect(w.get_icon(), 26)
				icon.custom_minimum_size.x = 50
				icon.mouse_filter = Control.MOUSE_FILTER_STOP
				UiKit.bind_tap_tip(icon, "Arma afín: %s" % w.get_family_name())
				_weapons.add_child(icon)
				break


func _refresh_action(sp: SpecialtyData, r: int, st: String, open: bool) -> void:
	var pm := _pm()
	var medals: int = int(pm.medals) if pm else 0
	_action_button.remove_meta("unlock")
	_action_button.remove_meta("claim")
	_action_button.disabled = true
	_action_medal.hide()
	var label := "Bloqueada"
	var reason := ""
	var done := false
	match st:
		"claimable":
			label = "Activar"
			_action_button.disabled = false
			_action_button.set_meta("claim", true)
		"pending":
			label = "En preparación"
			reason = "Conservas el rango, aún sin efecto." if r <= _rank(sp.id) else "Aún no se puede comprar."
		"next":
			var cost := SpecialtyProgression.cost(sp.id, r)
			label = "Conseguir por %d" % cost
			_action_medal.show()
			_action_button.set_meta("unlock", true)
			_action_button.disabled = pm == null or not pm.can_unlock_next(sp.id)
			if _action_button.disabled:
				var missing := maxi(0, cost - medals)
				reason = "Te falta 1 medalla." if missing == 1 else "Te faltan %d medallas." % missing
		"unlocked":
			label = "Conseguida"
			done = true
		"base":
			label = "Especialidad activa"
			done = true
		"locked":
			reason = "Primero consigue la mejora %d." % (r - 1) if open else ""
	_action_button.text = label
	_reason_label.text = reason
	_reason_label.visible = reason != ""
	_reason_label.add_theme_color_override("font_color", EMBER if st == "next" else INK_SOFT)
	var body := EMBER
	var edge := Color("6f2d14")
	if done:
		body = Color("6d8450")
		edge = Color("46592f")
	elif _action_button.disabled:
		body = Color("dccba2")
		edge = Color("b59d6d")
	for sn in ["normal", "hover", "pressed", "disabled"]:
		var sb := StyleBoxFlat.new()
		sb.bg_color = body.lightened(0.1) if sn == "hover" else (body.darkened(0.12) if sn == "pressed" else body)
		sb.border_color = edge
		sb.set_border_width_all(2)
		sb.border_width_bottom = 2 if sn in ["pressed", "disabled"] else 5
		sb.set_corner_radius_all(9)
		_action_button.add_theme_stylebox_override(sn, sb)
	for cn in ["font_color", "font_hover_color", "font_pressed_color"]:
		_action_button.add_theme_color_override(cn, Color("fff3d6"))
	_action_button.add_theme_color_override("font_disabled_color", Color("fff3d6") if done else Color("7a6440"))
	_action_medal.modulate.a = 0.7 if _action_button.disabled else 1.0
	var half := UiKit.face().get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, 17).x * 0.5
	_action_medal.set_anchors_preset(Control.PRESET_CENTER)
	_action_medal.offset_left = half + 7.0
	_action_medal.offset_right = half + 35.0
	_action_medal.offset_top = -15.0
	_action_medal.offset_bottom = 13.0


func _on_action() -> void:
	if _action_button.has_meta("claim"):
		claim_selected()
	elif _action_button.has_meta("unlock"):
		unlock_selected()


# ================================================================ miniatura

## La misma figura que en combate, con un arma afín. Sin descubrir solo se ve la silueta.
func _place_troop() -> void:
	if _rig:
		_rig.queue_free()
	var sp := GameContent.find_specialty(selected_id)
	_rig = TroopRig.new()
	_rig.name = "Troop"
	_rig.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_info_card.add_child(_rig)
	_rig.position = STAND - Vector2(0, TROOP_H * TroopRig.FEET_Y / TroopRig.SRC_H)
	_rig.configure(TROOP_H, false, false, 0, sp.id)
	for w in GameContent.weapons():
		if sp.is_affine(w):
			_rig.set_weapon(w)
			break
	_rig.modulate = Color.WHITE if SpecialtyProgression.is_unlocked(sp.id) or _claimable(sp.id) else Color(0.2, 0.15, 0.12)
	_rig.animate(0.0, false, 0.0, false)


## El parche se cose con un golpe de aguja: encoge hasta su sitio y suelta unas hebras doradas.
func _celebrate(r: int) -> void:
	_cheer_t = 0.0
	_rig.start_cheer()
	_sewn_rank = r
	_sewn_t = 0.0
	var spark := CPUParticles2D.new()
	spark.name = "Threads"
	spark.position = PATCHES[r]
	spark.one_shot = true
	spark.amount = 18
	spark.lifetime = 0.8
	spark.explosiveness = 1.0
	spark.emission_shape = CPUParticles2D.EMISSION_SHAPE_SPHERE_SURFACE
	spark.emission_sphere_radius = _radius(r)
	spark.spread = 180.0
	spark.gravity = Vector2(0, 90)
	spark.initial_velocity_min = 25.0
	spark.initial_velocity_max = 80.0
	spark.scale_amount_min = 1.5
	spark.scale_amount_max = 3.0
	var fade := Gradient.new()
	fade.colors = PackedColorArray([Color("ffe3a0"), Color(GOLD, 0.0)])
	spark.color_ramp = fade
	spark.finished.connect(spark.queue_free)
	_tree.add_child(spark)
	spark.emitting = true


# ================================================================ cinta

## Traza el recorrido desde el rótulo elegido y decide hasta dónde llega la cinta.
func _plan_ribbon(sp: SpecialtyData) -> void:
	var row: Button = _list_buttons[sp.id]
	var from := Vector2(ROW.end.x - 12, row.position.y + ROW.size.y * 0.5)
	var to := PATCHES[0]
	var c := Curve2D.new()
	c.bake_interval = 4.0
	c.add_point(from)
	var turn := minf(26.0, absf(to.y - from.y) * 0.5)
	if turn > 3.0:
		var way := signf(to.y - from.y)
		var k := turn * 0.55
		c.add_point(Vector2(TURN_X - turn, from.y), Vector2.ZERO, Vector2(k, 0))
		c.add_point(Vector2(TURN_X, from.y + turn * way), Vector2(0, -k * way))
		c.add_point(Vector2(TURN_X, to.y - turn * way), Vector2.ZERO, Vector2(0, k * way))
		c.add_point(Vector2(TURN_X + turn, to.y), Vector2(-k, 0))
	c.add_point(to, Vector2.ZERO, Vector2(74, 0))
	for r in range(1, PATCHES.size()):
		c.add_point(PATCHES[r], Vector2(-70, 0), Vector2(70, 0) if r < PATCHES.size() - 1 else Vector2(34, 0))
	c.add_point(Vector2(FELT.end.x - 14, PATCHES[4].y - 16), Vector2(-16, 6))
	var pts := c.get_baked_points()
	if pts != _route:
		_route = pts
		_route_at.resize(pts.size())
		_route_at[0] = 0.0
		for i in range(1, pts.size()):
			_route_at[i] = _route_at[i - 1] + pts[i].distance_to(pts[i - 1])
		_stops.resize(PATCHES.size())
		for r in PATCHES.size():
			_stops[r] = c.get_closest_offset(PATCHES[r])
		_ribbon_len = 0.0 # otra especialidad: la cinta vuelve a salir de su rótulo
	var open := SpecialtyProgression.is_unlocked(sp.id)
	var rank := _rank(sp.id)
	_ribbon_goal = minf(_stops[rank] + _radius(rank) + 19.0, _route_at[-1] - 14.0) if open else 0.0
	_lines[1].default_color = _cloth(sp.color).lightened(0.12)
	var known := open or _claimable(sp.id)
	var tone := _felt_tone(sp.color) if known else _felt_tone(NEUTRAL)
	if _time == 0.0:
		_felt.self_modulate = tone
	elif not _felt.self_modulate.is_equal_approx(tone):
		create_tween().tween_property(_felt, "self_modulate", tone, 0.3)
	_lay_ribbon()


func _lay_ribbon() -> void:
	var pts := PackedVector2Array()
	for i in _route.size():
		if _route_at[i] >= _ribbon_len:
			break
		pts.append(_route[i])
	if _ribbon_len > 1.0:
		pts.append(_on_route(_ribbon_len))
	for l in _lines:
		l.points = pts
		l.visible = pts.size() > 1
	_tail.queue_redraw()


func _on_route(at: float) -> Vector2:
	var i := clampi(_route_at.bsearch(at), 1, _route.size() - 1)
	return _route[i - 1].lerp(_route[i], clampf((at - _route_at[i - 1]) / maxf(0.001, _route_at[i] - _route_at[i - 1]), 0.0, 1.0))


## Remate en cola de golondrina.
func _draw_tail() -> void:
	if _ribbon_len < 20.0:
		return
	var p := _on_route(_ribbon_len)
	var t := (p - _on_route(_ribbon_len - 3.0)).normalized()
	var n := t.orthogonal() * RIBBON_W * 0.5
	var shape := PackedVector2Array([p + n - t, p + n + t * 13.0, p + t * 4.0, p - n + t * 13.0, p - n - t])
	var uvs := PackedVector2Array([Vector2(0, 0), Vector2(0.58, 0), Vector2(0.2, 0.5), Vector2(0.58, 1), Vector2(0, 1)])
	var shadow := PackedVector2Array()
	for q in shape:
		shadow.append(q + Vector2(1, 4))
	_tail.draw_colored_polygon(shadow, _lines[0].default_color)
	_tail.draw_colored_polygon(shape, _lines[1].default_color, uvs, RIBBON)
	var m := n * 0.25
	_tail.draw_colored_polygon(PackedVector2Array([p + m - t, p + m + t * 5.0, p + t * 3.2, p - m + t * 5.0, p - m - t]), THREAD.darkened(0.12))


# ================================================================ dibujo de parches

func _draw_tree() -> void:
	var sp := GameContent.find_specialty(selected_id)
	if sp == null:
		return
	_draw_basting()
	for r in SpecialtyProgression.MAX_RANK + 1:
		_draw_patch(sp, r)


## Hilván del tramo que aún no tiene cinta.
func _draw_basting() -> void:
	var at := maxf(_ribbon_goal + 22.0, 16.0)
	while at < _route_at[-1] - 8.0:
		var free := true
		for r in _stops.size():
			if absf(at + 4.0 - _stops[r]) < _radius(r) + 8.0:
				free = false
		if free:
			_stitch(_on_route(at), _on_route(at + 8.0), 0.75)
		at += 14.0


func _stitch(a: Vector2, b: Vector2, alpha: float) -> void:
	_tree.draw_line(a + Vector2(0.5, 1.6), b + Vector2(0.5, 1.6), Color(0.06, 0.04, 0.05, 0.4 * alpha), 2.6, true)
	_tree.draw_line(a, b, Color(THREAD, alpha), 2.2, true)


func _draw_patch(sp: SpecialtyData, r: int) -> void:
	var st := node_state(sp.id, r)
	var rad := _radius(r)
	var at := PATCHES[r]
	var sale := _for_sale(sp.id, r, st)
	if _is_sewn(st) or sale:
		if r == _sewn_rank and _sewn_t < 1.0:
			rad *= 1.0 + 0.28 * pow(1.0 - _sewn_t, 2.0)
		if sale:
			var beat := 0.5 + 0.5 * sin(_time * 3.0)
			_tree.draw_circle(at, rad + 5.0 + 3.0 * beat, Color("ffe2a0", 0.20 + 0.16 * beat), true, -1.0, true)
		var twill := KHAKI.lightened(0.35) if r == 0 or sale else _deep(sp.color)
		var rim := GOLD if sale else _cloth(sp.color).lightened(0.16)
		if r == _hover:
			twill = twill.lightened(0.08)
			rim = rim.lightened(0.12)
		_sew(_tree, at, rad, twill, rim)
		if r > 0:
			_chevrons(at, rad, r, EMBER.lightened(0.08) if sale else GOLD)
	else:
		# Solo el patrón: contorno hilvanado y galones marcados en el fieltro
		var bold := 0.95 if r == _hover else 0.7
		var n := 22 if r > 0 else 28
		for i in n:
			var a := TAU * i / n
			_stitch(at + Vector2.from_angle(a) * (rad - 4.0), at + Vector2.from_angle(a + TAU / n * 0.56) * (rad - 4.0), bold)
		if r > 0:
			_chevrons(at, rad, r, Color(THREAD, 0.34 if r != _hover else 0.5))
	if r == 0:
		_icon(_tree, sp.id if st == "base" else ("unlocked" if st == "claimable" else "locked"), at, 66.0 if st != "sealed" else 50.0)
	if r == selected_rank:
		_tree.draw_arc(at + Vector2(0, 1.5), rad + 6.0, 0, TAU, 72, Color(0.06, 0.04, 0.05, 0.45), 4.0, true)
		_tree.draw_arc(at, rad + 6.0, 0, TAU, 72, Color("fff4d2"), 2.5, true)


## Parche cosido: sombra, sarga y remate de hilo.
static func _sew(canvas: CanvasItem, at: Vector2, rad: float, twill: Color, rim: Color) -> void:
	var half := Vector2.ONE * rad / 0.955
	canvas.draw_texture_rect(GroundShadow.texture(), Rect2(at + Vector2(1, rad * 0.10) - half * 1.24, half * 2.48), false, Color(0.05, 0.03, 0.04, 0.85))
	canvas.draw_texture_rect(TWILL, Rect2(at - half, half * 2.0), false, twill)
	canvas.draw_texture_rect(RIM, Rect2(at - half, half * 2.0), false, rim)


func _chevrons(at: Vector2, rad: float, count: int, color: Color) -> void:
	var half := Vector2.ONE * rad * 1.08
	_tree.draw_texture_rect(CHEVRONS[count - 1], Rect2(at - half, half * 2.0), false, color)


static func _icon(canvas: CanvasItem, id: String, at: Vector2, px: float) -> void:
	canvas.draw_texture_rect(Art.icon(id), Rect2(at - Vector2(px, px) * 0.5, Vector2(px, px)), false)


## Rótulo de tela: el elegido toma el color de su especialidad, como la cinta que sale de él.
func _draw_row(b: Button, id: String) -> void:
	var sp := GameContent.find_specialty(id)
	var on := id == selected_id
	var open := SpecialtyProgression.is_unlocked(id)
	var known := open or _claimable(id)
	var tape := KHAKI if known else Color("8b826a")
	if on:
		tape = _cloth(sp.color).darkened(0.12) if known else Color("6a6453")
	if b.is_hovered() and not on:
		tape = tape.lightened(0.14)
	var box := StyleBoxFlat.new()
	box.bg_color = Color(0, 0, 0, 0)
	box.draw_center = false
	box.set_corner_radius_all(6)
	box.shadow_color = Color(0.05, 0.03, 0.04, 0.5)
	box.shadow_size = 4
	box.shadow_offset = Vector2(0, 3)
	b.draw_style_box(box, Rect2(Vector2.ZERO, ROW.size))
	b.draw_texture_rect(preload("res://Assets/Terminal/tape.png"), Rect2(Vector2.ZERO, ROW.size), false, tape)
	var at := Vector2(35, ROW.size.y * 0.5)
	_sew(b, at, 23.0, KHAKI.lightened(0.4) if known else Color("a39c86"), _cloth(sp.color).lightened(0.1) if known else Color("77705c"))
	_icon(b, id if open else ("unlocked" if known else "locked"), at, 31.0)
	if not open:
		return
	for i in SpecialtyProgression.MAX_RANK:
		var got := i < _rank(id)
		b.draw_texture_rect_region(CHEVRONS[0], Rect2(65 + i * 25, 39, 21, 9.9), Rect2(78, 116, 132, 62),
				(Color("ffc95c") if on else Color("d99a2b")) if got else Color(THREAD if on else INK, 0.3))


# ================================================================ piezas

func _fit() -> void:
	var vp := get_viewport_rect().size
	var s := minf(1.0, minf(vp.x * 0.97 / FRAME.x, vp.y * 0.97 / FRAME.y))
	_frame.scale = Vector2(s, s)
	_frame.position = ((vp - FRAME * s) * 0.5).round()


func _picture(tex: Texture2D, area: Rect2) -> TextureRect:
	var t := TextureRect.new()
	t.texture = tex
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.position = area.position
	t.size = area.size
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_board.add_child(t)
	return t


func _sheet(id: String, area: Rect2, tex: Texture2D) -> Control:
	_picture(tex, area.grow(SHEET_MARGIN))
	var c := Control.new()
	c.name = id
	c.position = area.position
	c.size = area.size
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_board.add_child(c)
	return c


## La fuente de UiKit sin contorno: tinta sobre papel o hilo sobre tela.
@warning_ignore("shadowed_variable_base_class")
func _ink(text: String, size: int, color: Color = INK, wrap := false) -> Label:
	var l := UiKit.label(text, size, color)
	l.remove_theme_color_override("font_shadow_color")
	l.add_theme_constant_override("outline_size", 0)
	if wrap:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l
