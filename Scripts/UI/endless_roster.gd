extends Control
## La primera fila y cada página de reserva equivalen a una oleada.
## No duplicamos las cartas: la ficha edita la misma tropa que combatirá.
const Portrait := preload("res://Scripts/UI/endless_portrait.gd")
const Art := preload("res://Scripts/UI/supply_art.gd")
const Detail := preload("res://Scripts/UI/troop_detail_panel.gd")
const CANVAS := Vector2(1200, 676)
const SQUAD := 6
const Paint := preload("res://Scripts/UI/endless_art.gd")
const MINT := Color("9fffb6")
const SKY := Color("acd9ff")

var change_scene_enabled := true
var detail := Detail.new()
var _board := Control.new()
var _hearts := preload("res://Scripts/UI/endless_lives.gd").new(48)
var _selected := -1
var _page := 1
var _intro := true
var _slide := 0
var _hired := false
var _pulse: Array[int] = []
var _leaving := false
@onready var _gsm := GameStateManager


func _ready() -> void:
	Paint.landscape(self)
	add_child(_board)
	_place(_hearts, Rect2(617, 13, 146, 48))
	_board.size = CANVAS
	resized.connect(_fit)
	_fit()
	add_child(detail)
	detail.visibility_changed.connect(_detail_changed)
	_refresh()


func _fit() -> void:
	var safe := UiKit.safe_margins(get_viewport())
	var origin := Vector2(safe.left, safe.top)
	var area := size - origin - Vector2(safe.right, safe.bottom)
	var ratio := area / CANVAS
	_board.scale = Vector2.ONE * minf(ratio.x, ratio.y)
	_board.position = origin + (area - CANVAS * _board.scale) * 0.5


func _unhandled_input(event: InputEvent) -> void:
	if not event.is_action_pressed("ui_cancel") or detail.visible:
		return
	get_viewport().set_input_as_handled()
	if _selected >= 0:
		_selected = -1
		_refresh()
	else:
		leave()


func _detail_changed() -> void:
	if not detail.visible and is_inside_tree() and not _leaving:
		_save_changes()
		_refresh()


func _available() -> bool:
	return not _leaving and not detail.visible and _gsm.endless_active and _gsm.endless_lives > 0


func select_slot(index: int) -> void:
	var army := _gsm.endless_army
	if not _available() or index < 0 or index >= army.size():
		return
	if _selected < 0:
		_selected = index
		_pulse.assign([index])
	else:
		if _selected != index:
			_pulse.assign([index, _selected])
			var first := army[_selected]
			army[_selected] = army[index]
			army[index] = first
			_save_changes()
		_selected = -1
	_refresh()


func open_detail(index: int) -> void:
	if _available() and index >= 0 and index < _gsm.endless_army.size():
		detail.open_card(_gsm.endless_army[index])


func recruit() -> void:
	if not _available() or _gsm.coins < _gsm.endless_price():
		return
	if not _gsm.endless_buy():
		_error()
		return
	_page = _last_page()
	_hired = true
	_pulse.assign([_gsm.endless_army.size() - 1])
	_refresh()


func deploy() -> void:
	if not _available() or _gsm.endless_army.size() < SQUAD:
		return
	for index in _gsm.endless_army.size():
		if not _gsm.endless_army[index].pending_offers.is_empty():
			open_detail(index)
			return
	if not _gsm.endless_prepare():
		_error()
		return
	_leaving = true
	if change_scene_enabled:
		get_tree().change_scene_to_file("res://Scenes/Battle/battle.tscn")


func _save_changes() -> void:
	if _gsm._can_persist() and not _gsm.save_run():
		_error()


func _error() -> void:
	Audio.sfx(&"ui_error")
	UiKit.show_tip_popup(_board, "No se pudo actualizar el guardado. Vuelve a intentarlo.")


func _confirm_abandon() -> void:
	if not _available():
		return
	var dialog := ConfirmationDialog.new()
	dialog.title = "¿Abandonar expedición?"
	dialog.dialog_text = "Se borrará la expedición actual. Conservarás el récord y tus veteranos."
	dialog.ok_button_text = "Abandonar"
	dialog.cancel_button_text = "Continuar jugando"
	add_child(dialog)
	dialog.canceled.connect(dialog.queue_free)
	dialog.confirmed.connect(func():
		dialog.queue_free()
		if not _gsm.endless_abandon():
			_error()
			return
		_leaving = true
		if change_scene_enabled:
			get_tree().change_scene_to_file("res://Scenes/UI/command_center.tscn"))
	dialog.popup_centered()


func leave() -> void:
	if _leaving or detail.visible:
		return
	if not _gsm.endless_leave():
		_error()
		return
	_leaving = true
	if change_scene_enabled:
		get_tree().change_scene_to_file("res://Scenes/UI/command_center.tscn")


func _last_page() -> int:
	return maxi(1, ceili(float(_gsm.endless_army.size()) / SQUAD) - 1)


func _turn(step: int) -> void:
	_slide = step
	_page = clampi(_page + step, 1, _last_page())
	_refresh()


func _place(node: Control, rect: Rect2, parent: Control = _board) -> void:
	parent.add_child(node)
	node.position = rect.position
	node.size = rect.size


func _label(caption: String, rect: Rect2, px: int, tint := UiKit.TEXT, parent: Control = _board) -> Label:
	var label := UiKit.label(caption, px, tint)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	label.clip_text = true
	label.add_theme_color_override("font_outline_color", Paint.INK)
	label.add_theme_constant_override("outline_size", 7 if px >= 24 else 4)
	_place(label, rect, parent)
	return label


func _button(caption: String, rect: Rect2, action: Callable, bg := UiKit.PANEL_2,
		edge := UiKit.BORDER, px := 19, parent: Control = _board) -> Button:
	var btn := Button.new()
	btn.text = caption
	btn.add_theme_font_size_override("font_size", px)
	Paint.button(btn, bg, edge)
	btn.pressed.connect(action)
	_place(btn, rect, parent)
	return btn


func _refresh() -> void:
	_hearts.visible = _gsm.endless_lives > 0 and _gsm.endless_active
	_hearts.set_lives(_gsm.endless_lives)
	for child in _board.get_children():
		if child == _hearts:
			continue
		_board.remove_child(child)
		child.queue_free()
	if _gsm.endless_lives <= 0 or not _gsm.endless_active:
		_end_screen()
		return
	_button("Guardar y salir", Rect2(24, 16, 185, 49), leave, Color("315581"), Paint.AQUA, 18)
	var title := _label("INFINITO", Rect2(210, 0, 238, 75), 43, Paint.GOLD)
	title.rotation_degrees = -2
	title.add_theme_constant_override("outline_size", 10)
	_label("RONDA %d" % _gsm.current_stage, Rect2(439, 10, 168, 54), 25, Paint.CREAM)
	_plate(Rect2(792, 13, 383, 46))
	var balance := _label("%d monedas" % _gsm.coins, Rect2(800, 12, 228, 46), 23, Paint.GOLD)
	_label("%d PM" % _gsm.command_points, Rect2(1024, 12, 148, 46), 22, MINT)
	if _hired:
		UiKit.pop(balance)
	_heading(80, "PRIMERA LÍNEA", MINT)
	var tip := "Toca dos retratos para intercambiar sus puestos."
	if _selected >= 0:
		tip = "Elige el nuevo puesto de %s" % _gsm.endless_army[_selected].unit_name
	_label(tip, Rect2(308, 78, 608, 40), 20, Paint.GOLD if _selected >= 0 else Paint.CREAM)
	_button("Abandonar expedición", Rect2(924, 76, 252, 43), _confirm_abandon, Color("783434"), Paint.CREAM, 17)
	_row(0, 127)
	var count := _gsm.endless_army.size() - SQUAD
	_heading(326, "REFUERZOS  ·  %d" % count, Paint.AQUA)
	_label("Entran cuando cae el último aliado.", Rect2(314, 324, 501, 42), 19)
	if count > 0:
		if _last_page() > 1:
			_button("<", Rect2(850, 322, 58, 46), _turn.bind(-1)).disabled = _page <= 1
			_button(">", Rect2(1116, 322, 58, 46), _turn.bind(1)).disabled = _page >= _last_page()
		_label("Oleada %d / %d" % [_page + 1, _last_page() + 1], Rect2(913, 323, 198, 43), 20, Paint.AQUA)
		_row(_page, 378)
	else:
		_plate(Rect2(184, 398, 832, 136))
		var helmet := UiKit.icon_rect(Art.icon("soldado"), 112)
		_place(helmet, Rect2(212, 410, 112, 112))
		Paint.arrive(helmet, Vector2(-60, -26))
		_label("¡Amplía tu patrulla!", Rect2(330, 405, 660, 54), 32, Paint.GOLD)
		_label("Recluta con monedas. Solo te acompañarán en esta partida.", Rect2(330, 463, 660, 46), 18)
	var price := _gsm.endless_price()
	var hire := _button("Reclutar · %d monedas" % price, Rect2(24, 592, 335, 62), recruit,
			Color("178156"), Color("a6f960"), 22)
	hire.disabled = price > _gsm.coins
	var info := _gsm.endless_result
	if info.is_empty():
		info = "Nivel máximo %d  ·  %d objetos por soldado" % [TroopCard.MAX_LEVEL, TroopCard.MAX_ITEM_SLOTS]
	_plate(Rect2(378, 592, 484, 62))
	var summary := _label(info, Rect2(388, 590, 464, 63), 17, Paint.CREAM)
	summary.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var deploy_btn := _button("¡DESPLEGAR!", Rect2(882, 588, 294, 68), deploy, Color("ed661c"), Paint.GOLD, 31)
	if _intro:
		Paint.arrive(title, Vector2(0, -72))
		Paint.arrive(hire, Vector2(0, 86), 0.15)
		Paint.arrive(deploy_btn, Vector2(0, 86), 0.22)
	_pulse.clear()
	_intro = false
	_slide = 0
	_hired = false


func _plate(rect: Rect2, parent: Control = _board, fill := Color("263c56")) -> void:
	var plate := Panel.new()
	plate.mouse_filter = MOUSE_FILTER_IGNORE
	plate.add_theme_stylebox_override("panel", Paint.enamel(fill, Color("6385a0"), 2))
	_place(plate, rect, parent)


func _heading(y: int, caption: String, tint: Color) -> void:
	_plate(Rect2(26, y, 1148, 36))
	var label := _label(caption, Rect2(28, y - 6, 286, 46), 26, tint)
	if _intro:
		Paint.arrive(label, Vector2(-80, 0))


func _row(page: int, y: int) -> void:
	for slot in SQUAD:
		var x := 24 + slot * 194
		var index := page * SQUAD + slot
		if index >= _gsm.endless_army.size():
			_plate(Rect2(x, y, 182, 180), _board, Color("3b5055"))
			_label("+", Rect2(x, y + 32, 182, 74), 48, SKY)
			_label("Libre", Rect2(x, y + 104, 182, 36), 19)
			continue
		var card := _gsm.endless_army[index]
		var selected := _selected == index
		var holder := Control.new()
		holder.mouse_filter = MOUSE_FILTER_IGNORE
		_place(holder, Rect2(x, y, 182, 182))
		var bg := Color("164e46") if page == 0 else Color("20365f")
		var edge := MINT if page == 0 else Paint.AQUA
		var tile := _button("", Rect2(0, 0, 182, 136), select_slot.bind(index),
				Color("cf742d") if selected else bg, Paint.GOLD if selected else edge, 19, holder)
		var portrait := Portrait.new()
		var frame := Panel.new()
		frame.mouse_filter = MOUSE_FILTER_IGNORE
		frame.clip_children = CanvasItem.CLIP_CHILDREN_ONLY
		frame.add_theme_stylebox_override("panel", UiKit.style(Color.WHITE, Color.WHITE, 10, 0, 0))
		_place(frame, Rect2(4, 4, 174, 80), tile)
		frame.add_child(portrait)
		portrait.setup(card, index, selected, tile)
		_label("%02d" % (index + 1), Rect2(5, 4, 41, 28), 18, Paint.CREAM, tile)
		if card in _gsm.endless_veterans:
			_place(UiKit.icon_rect(Art.icon("medal"), 39), Rect2(137, 4, 39, 39), tile)
		_label(card.unit_name, Rect2(4, 80, 174, 27), 20, Paint.CREAM, tile)
		_label("Nv. %d · %s" % [card.level, card.get_specialty_name()], Rect2(4, 105, 174, 25), 15, Paint.GOLD, tile)
		var caption := "Elegir mejora" if not card.pending_offers.is_empty() else "Ficha  ·  %d/%d objetos" % [card.items.size(), TroopCard.MAX_ITEM_SLOTS]
		_button(caption, Rect2(0, 137, 182, 46), open_detail.bind(index), Color("284561"), edge, 16, holder)
		if _intro or (_slide != 0 and page > 0):
			Paint.arrive(holder, Vector2(62 * _slide, 38), slot * 0.035)
		elif index in _pulse:
			holder.z_index = 3
			if _pulse.size() == 2:
				var other := _pulse[1] if index == _pulse[0] else _pulse[0]
				var start := Vector2(24 + (other % SQUAD) * 194, 127 if other < SQUAD else 378)
				if other >= SQUAD and floori(float(other) / SQUAD) != _page:
					# Una carta de otra página entra desde el borde correspondiente.
					start.x = -190 if other < index else CANVAS.x + 8
				_swap(holder, start, 1 if index < other else -1)
			elif _hired:
				_land(holder)
			else:
				Paint.arrive(holder, Vector2(0, 10))


func _land(holder: Control) -> void:
	var target := holder.position
	holder.pivot_offset = Vector2(91, 182)
	holder.position.y -= 108
	holder.rotation = -0.16
	holder.modulate.a = 0.0
	var motion := holder.create_tween().set_parallel()
	motion.tween_property(holder, "modulate:a", 1.0, 0.09)
	motion.tween_property(holder, "rotation", 0.0, 0.21)
	motion.tween_property(holder, "position", target, 0.21).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	motion.chain().tween_callback(Paint.burst.bind(holder, Vector2(91, 93)))
	motion.parallel().tween_property(holder, "scale", Vector2(1.05, 0.91), 0.065)
	motion.chain().tween_property(holder, "scale", Vector2.ONE, 0.23).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _swap(holder: Control, start: Vector2, side: int) -> void:
	var end := holder.position
	holder.pivot_offset = holder.size / 2
	var normal := (end - start).normalized().orthogonal()
	# Las cartas que intercambian columna describen arcos opuestos.
	var radius := minf(96.0, end.distance_to(start) * 0.38)
	holder.position = start
	holder.z_index = 4 if side > 0 else 3
	var tween := holder.create_tween()
	tween.tween_method(func(t: float):
		var arc := sin(PI * t)
		holder.position = start.lerp(end, t) + normal * arc * radius
		holder.rotation = side * arc * 0.12
		holder.scale = Vector2.ONE * (1.0 + arc * side * 0.09)
	, 0.0, 1.0, 0.38).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.tween_property(holder, "z_index", 0, 0.0)
	tween.tween_property(holder, "scale", Vector2(1.035, 0.965), 0.06)
	tween.tween_property(holder, "scale", Vector2.ONE, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _end_screen() -> void:
	_plate(Rect2(188, 88, 824, 500))
	var medal := UiKit.icon_rect(Art.icon("medal"), 126)
	_place(medal, Rect2(537, 107, 126, 126))
	Paint.arrive(medal, Vector2(0, -148))
	Paint.burst(_board, Vector2(600, 166))
	var title := _label("FIN DE LA EXPEDICIÓN", Rect2(196, 228, 808, 68), 44, Paint.GOLD)
	Paint.arrive(title, Vector2(-90, 0), 0.12)
	_label("Ronda %d   ·   %d refuerzos reclutados" % [_gsm.current_stage, _gsm.endless_bought],
			Rect2(196, 305, 808, 46), 26)
	_label("Mejor ronda superada: %d" % ProfileManager.endless_best_round, Rect2(218, 364, 764, 72), 21, MINT)
	var back := _button("Volver al centro", Rect2(416, 474, 368, 72), leave, Color("ed661c"), Paint.GOLD, 26)
	Paint.arrive(back, Vector2(0, 72), 0.2)
