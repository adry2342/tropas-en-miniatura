extends CanvasLayer
## Guía de la primera preparación; la capa de pausa permanece por encima.

const TEXTS := [
	"Arrastra tu soldado al tablero",
	"Toca tu soldado para ver su ficha",
	"Intendencia: compra tropas y equipo",
	"⭐ PM: sube de nivel tus tropas",
	"¡Combatir! Tus tropas luchan solas"
]

class Spotlight extends Control:
	var focus := Rect2()
	var origin := Vector2.ZERO
	var destination := Vector2.ZERO
	var clock := 0.0
	var show_arrow := true

	func _draw() -> void:
		var r := focus.intersection(Rect2(Vector2.ZERO, size))
		var dim := Color("071225c9")
		draw_rect(Rect2(0, 0, size.x, r.position.y), dim)
		draw_rect(Rect2(0, r.end.y, size.x, size.y - r.end.y), dim)
		draw_rect(Rect2(0, r.position.y, r.position.x, r.size.y), dim)
		draw_rect(Rect2(r.end.x, r.position.y, size.x - r.end.x, r.size.y), dim)
		draw_rect(r, Color(UiKit.GOLD, 0.3), false, 8.0 + sin(clock * 4.0) * 2.0)
		draw_rect(r, UiKit.GOLD, false, 3.0)
		if show_arrow:
			var p := origin.lerp(destination, (sin(clock * 3.0) + 1.0) * 0.5)
			draw_circle(p, 12.0, UiKit.GOLD)
			draw_line(p + Vector2(0, -22), p, Color.WHITE, 5.0, true)

var step: int = 0
var clock: float = 0.0
var spotlight: Spotlight
var bubble: PanelContainer
var message: Label
var next_button: Button
var prep: Node
var roster: Node
var battle: Node
var combat_tip: bool = false
var modal_open: bool = false


func _ready() -> void:
	layer = 90
	battle = get_parent()
	prep = battle.find_child("PrepUI", false, false)
	if prep == null:
		for child in battle.get_children():
			if child.get_node_or_null("Control/StartButton"):
				prep = child
				break
	roster = get_tree().get_first_node_in_group("deployment_roster")
	spotlight = Spotlight.new()
	spotlight.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	spotlight.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(spotlight)
	bubble = UiKit.panel(UiKit.BG, UiKit.GOLD, 14, 2, 12)
	add_child(bubble)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 8)
	bubble.add_child(column)
	message = UiKit.label("", 20, UiKit.TEXT)
	column.add_child(message)
	var buttons := HBoxContainer.new()
	column.add_child(buttons)
	var skip := Button.new()
	skip.text = "Saltar"
	UiKit.style_button(skip, UiKit.PANEL_2, UiKit.BORDER, UiKit.TEXT, 8)
	skip.pressed.connect(_finish)
	buttons.add_child(skip)
	buttons.add_spacer(false)
	next_button = Button.new()
	next_button.text = "Siguiente"
	UiKit.style_button(next_button, Color("d6541a"), UiKit.GOLD, Color.WHITE, 8)
	next_button.pressed.connect(func(): _show(step + 1))
	buttons.add_child(next_button)
	EventBus.troop_inspect_requested.connect(_on_inspect)
	EventBus.shop_requested.connect(_on_shop)
	EventBus.battle_fight_started.connect(_on_fight)
	_show(0)


func _show(index: int) -> void:
	step = mini(index, 4)
	message.text = TEXTS[step]
	next_button.visible = step < 4
	bubble.reset_size()
	_update_layout()


func _player() -> Node2D:
	for troop in get_tree().get_nodes_in_group("troops"):
		if is_instance_valid(troop) and not troop.is_queued_for_deletion() and troop.team == troop.Team.PLAYER and not troop.has_meta("is_drag_preview") and not troop.has_meta("summon"):
			return troop
	return null


func _process(delta: float) -> void:
	clock += delta
	if combat_tip:
		if clock >= 3.0:
			queue_free()
		return
	modal_open = false
	for child in battle.get_children():
		if child is CanvasLayer and child.layer in [20, 25] and child.visible:
			modal_open = true
	spotlight.visible = not modal_open
	if step == 0 and _player() != null:
		_show(1)
	_update_layout()


func _update_layout() -> void:
	if not is_instance_valid(prep) or not is_instance_valid(roster):
		return
	var screen := get_viewport().get_visible_rect().size
	var r := Rect2(Vector2.ZERO, screen)
	var grid = battle.get_grid()
	if step == 0 and grid:
		var board: Rect2 = grid.get_canvas_transform() * grid.get_player_rect()
		r = board.merge(roster.panel.get_global_rect()).grow(5.0)
		spotlight.origin = roster.panel.get_global_rect().get_center()
		spotlight.destination = board.get_center()
	elif step == 1:
		var troop := _player()
		if troop:
			var p: Vector2 = troop.get_global_transform_with_canvas().origin
			r = Rect2(p - Vector2(50, 70), Vector2(100, 140))
	else:
		var target: Control = prep.get_node("Control/ShopButton" if step == 2 else ("Control/ResourcesChip" if step == 3 else "Control/StartButton"))
		r = target.get_global_rect().grow(6.0)
	if step != 0:
		spotlight.origin = r.get_center() + Vector2(0, -48)
		spotlight.destination = r.get_center() + Vector2(0, -22)
	spotlight.focus = r
	spotlight.clock = clock
	spotlight.queue_redraw()
	var margins := UiKit.safe_margins(get_viewport())
	var width := bubble.size.x
	bubble.position = Vector2(clampf((screen.x - width) * 0.5, float(margins.left) + 8.0, maxf(float(margins.left) + 8.0, screen.x - width - float(margins.right) - 8.0)), float(margins.top) + 12.0)


func _on_inspect(_troop: CharacterBody2D) -> void:
	if step == 1:
		_show(2)


func _on_shop(_tab: String) -> void:
	if step == 2:
		_show(3)


func _input(event: InputEvent) -> void:
	if combat_tip or modal_open or get_tree().paused:
		return
	var point: Vector2
	if event is InputEventMouseButton and event.pressed:
		point = event.position
	elif event is InputEventScreenTouch and event.pressed:
		point = event.position
	else:
		return
	var screen := get_viewport().get_visible_rect().size
	var margins := UiKit.safe_margins(get_viewport())
	var pause_rect := Rect2(screen.x - float(margins.right) - 70.0, float(margins.top) + 60.0, 65.0, 60.0)
	if bubble.get_global_rect().has_point(point) or spotlight.focus.has_point(point) or pause_rect.has_point(point):
		return
	get_viewport().set_input_as_handled()


func _on_fight() -> void:
	if combat_tip:
		return
	ProfileManager.battle_tutorial_done = true
	ProfileManager.save_profile()
	combat_tip = true
	clock = 0.0
	spotlight.hide()
	message.text = "Cada arma tiene su distancia"
	for child in bubble.get_child(0).get_child(1).get_children():
		child.hide()
	bubble.reset_size()


func _finish() -> void:
	ProfileManager.battle_tutorial_done = true
	ProfileManager.save_profile()
	queue_free()
