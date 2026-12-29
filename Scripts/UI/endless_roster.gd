extends Control
## La primera fila y cada página de reserva equivalen a una oleada.
## No duplicamos las cartas: la ficha edita la misma tropa que combatirá.
const Art := preload("res://Scripts/UI/supply_art.gd")
const Detail := preload("res://Scripts/UI/troop_detail_panel.gd")
const CANVAS := Vector2(1200, 676)
const SQUAD := 6
const MINT := Color("78f3cd")
const SKY := Color("acd9ff")

var change_scene_enabled := true
var detail := Detail.new()
var _board := Control.new()
var _selected := -1
var _page := 1
var _pulse: Array[int] = []
var _leaving := false
@onready var _gsm := GameStateManager


func _ready() -> void:
	var backdrop := ColorRect.new()
	backdrop.color = UiKit.BG
	add_child(backdrop)
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_board)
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
		_gsm.save_run()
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
			_gsm.save_run()
		_selected = -1
	_refresh()


func open_detail(index: int) -> void:
	if _available() and index >= 0 and index < _gsm.endless_army.size():
		detail.open_card(_gsm.endless_army[index])


func recruit() -> void:
	if _available() and _gsm.endless_buy():
		_page = _last_page()
		_pulse.assign([_gsm.endless_army.size() - 1])
		_refresh()


func deploy() -> void:
	if not _available() or _gsm.endless_army.size() < SQUAD:
		return
	for index in _gsm.endless_army.size():
		if not _gsm.endless_army[index].pending_offers.is_empty():
			open_detail(index)
			return
	_leaving = true
	_gsm.endless_prepare()
	if change_scene_enabled:
		get_tree().change_scene_to_file("res://Scenes/Battle/battle.tscn")


func leave() -> void:
	if _leaving or detail.visible:
		return
	_leaving = true
	_gsm.endless_leave()
	if change_scene_enabled:
		get_tree().change_scene_to_file("res://Scenes/UI/command_center.tscn")


func _last_page() -> int:
	return maxi(1, ceili(float(_gsm.endless_army.size()) / SQUAD) - 1)


func _turn(step: int) -> void:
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
	_place(label, rect, parent)
	return label


func _button(caption: String, rect: Rect2, action: Callable, bg := UiKit.PANEL_2,
		edge := UiKit.BORDER, px := 19) -> Button:
	var btn := Button.new()
	btn.text = caption
	btn.add_theme_font_size_override("font_size", px)
	UiKit.style_button(btn, bg, edge, UiKit.TEXT, 13, 4)
	btn.pressed.connect(action)
	_place(btn, rect)
	return btn


func _refresh() -> void:
	for child in _board.get_children():
		_board.remove_child(child)
		child.queue_free()
	if _gsm.endless_lives <= 0 or not _gsm.endless_active:
		_end_screen()
		return
	_place(UiKit.panel(UiKit.INK, UiKit.PANEL_2, 20, 2), Rect2(14, 8, 1172, 68))
	_button("Guardar y salir", Rect2(26, 18, 182, 48), leave)
	_label("INFINITO  ·  RONDA %d" % _gsm.current_stage, Rect2(216, 8, 364, 64), 29, UiKit.GOLD)
	for i in 3:
		var heart := UiKit.icon_rect(Art.icon("health"), 46)
		if i >= _gsm.endless_lives:
			heart.modulate = Color(0.5, 0.55, 0.7, 0.4)
		_place(heart, Rect2(590 + i * 48, 18, 46, 46))
	_label("%d monedas" % _gsm.coins, Rect2(752, 8, 242, 64), 24, UiKit.GOLD)
	_label("%d PM" % _gsm.command_points, Rect2(994, 8, 172, 64), 24, MINT)

	_label("PRIMERA LÍNEA", Rect2(18, 80, 260, 42), 26, MINT)
	var tip := "Toca dos retratos para intercambiar posiciones. En Ficha puedes equipar y subir de nivel."
	if _selected >= 0:
		tip = "Elige a quién intercambiar con %s o vuelve a tocar su retrato para cancelar." % _gsm.endless_army[_selected].unit_name
	_label(tip, Rect2(282, 80, 896, 42), 18, UiKit.GOLD if _selected >= 0 else UiKit.TEXT)
	_row(0, 128)
	var count := _gsm.endless_army.size() - SQUAD
	_label("REFUERZOS  ·  %d" % count, Rect2(18, 323, 260, 46), 25, SKY)
	_label("Entran por orden al caer el último aliado en combate.", Rect2(280, 323, 560, 46), 18)
	if count > 0:
		_button("<", Rect2(862, 323, 60, 46), _turn.bind(-1)).disabled = _page <= 1
		_label("Oleada %d / %d" % [_page + 1, _last_page() + 1], Rect2(924, 323, 190, 46), 19, SKY)
		_button(">", Rect2(1116, 323, 60, 46), _turn.bind(1)).disabled = _page >= _last_page()
		_row(_page, 378)
	else:
		_place(UiKit.panel(UiKit.PANEL, UiKit.PANEL_2, 18, 3), Rect2(24, 382, 1152, 178))
		_place(UiKit.icon_rect(Art.icon("medal"), 106), Rect2(106, 416, 106, 106))
		_label("Recluta con las monedas del combate", Rect2(222, 404, 870, 52), 30, UiKit.GOLD)
		_label("Cada fichaje cuesta más. Los refuerzos solo te acompañan en esta partida.", Rect2(222, 460, 870, 48), 20)
	_pulse.clear()
	var price := _gsm.endless_price()
	var hire := _button("Reclutar · %d monedas" % price, Rect2(24, 592, 334, 64), recruit,
			Color("9a581e"), UiKit.GOLD, 23)
	hire.disabled = price > _gsm.coins
	hire.add_theme_color_override("font_disabled_color", Color("c7c9cc"))
	var info := _gsm.endless_result
	if info.is_empty():
		info = "Nivel máximo %d  ·  %d objetos por soldado" % [TroopCard.MAX_LEVEL, TroopCard.MAX_ITEM_SLOTS]
	var summary := _label(info, Rect2(366, 570, 508, 100), 18, SKY)
	summary.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_button("DESPLEGAR", Rect2(882, 590, 294, 68), deploy, Color("11774f"), MINT, 29)


func _row(page: int, y: int) -> void:
	for slot in SQUAD:
		var x := 24 + slot * 194
		var index := page * SQUAD + slot
		if index >= _gsm.endless_army.size():
			_place(UiKit.panel(UiKit.INK, UiKit.PANEL, 15, 2), Rect2(x, y, 182, 187))
			_label("Libre", Rect2(x, y + 71, 182, 42), 19, UiKit.MUTED)
			continue
		var card := _gsm.endless_army[index]
		var selected := _selected == index
		var bg := Color("87582b") if selected else UiKit.PANEL
		var edge := UiKit.GOLD if selected else (MINT if page == 0 else UiKit.BORDER)
		var tile := _button("", Rect2(x, y, 182, 140), select_slot.bind(index), bg, edge)
		if index in _pulse:
			UiKit.pop(tile)
		var portrait := UiKit.icon_rect(null, 80)
		_place(portrait, Rect2(32, 1, 118, 85), tile)
		UiKit.mount_portrait(portrait, card, 74)
		_label("%02d" % (index + 1), Rect2(6, 7, 40, 26), 16, SKY, tile)
		if card in _gsm.endless_veterans:
			_place(UiKit.icon_rect(Art.icon("medal"), 36), Rect2(140, 4, 36, 36), tile)
		_label(card.unit_name, Rect2(4, 82, 174, 28), 19, UiKit.TEXT, tile)
		_label("Nv. %d · %s" % [card.level, card.get_specialty_name()], Rect2(4, 109, 174, 25), 15, UiKit.GOLD, tile)
		var caption := "Elegir mejora" if not card.pending_offers.is_empty() else "Ficha  ·  %d/%d objetos" % [card.items.size(), TroopCard.MAX_ITEM_SLOTS]
		_button(caption, Rect2(x, y + 141, 182, 46), open_detail.bind(index), UiKit.PANEL_2, UiKit.BORDER, 16)


func _end_screen() -> void:
	_place(UiKit.panel(UiKit.PANEL, UiKit.GOLD, 26, 4), Rect2(180, 90, 840, 496))
	_place(UiKit.icon_rect(Art.icon("medal"), 116), Rect2(542, 110, 116, 116))
	_label("FIN DE LA PARTIDA", Rect2(196, 228, 808, 68), 44, UiKit.GOLD)
	_label("Ronda %d   ·   %d refuerzos reclutados" % [_gsm.current_stage, _gsm.endless_bought],
			Rect2(196, 305, 808, 46), 26)
	var summary := _label(_gsm.endless_result, Rect2(218, 350, 764, 105), 20, SKY)
	summary.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_button("Volver al centro", Rect2(416, 474, 368, 72), leave, Color("11774f"), MINT, 26)
