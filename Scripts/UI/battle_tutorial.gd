extends CanvasLayer
## Guía de la primera preparación. Enseña cada gesto con una mano que lo hace de verdad y avanza cuando la
## persona lo repite. La capa de pausa permanece por encima.

enum { PLACE, MOVE, SHEET, SHOP, FIGHT }
const TITLES := ["Coloca a tu soldado", "Cámbialo de sitio", "Mira su ficha", "Intendencia", "¡A combatir!"]
const COPY := [
	["Haz clic en su tarjeta y, sin soltar el botón, llévalo a una casilla de tu zona. Suelta para colocarlo.",
		"Mantén el dedo sobre su tarjeta y arrástralo a una casilla de tu zona. Levanta el dedo para colocarlo."],
	["Arrástralo a otra casilla igual que antes. Cuanto más a la derecha, más cerca del enemigo.",
		"Arrástralo a otra casilla igual que antes. Cuanto más a la derecha, más cerca del enemigo."],
	["Ahora un clic rápido sobre tu soldado, sin arrastrar. Verás su arma, sus habilidades y sus mejoras.",
		"Ahora un toque rápido sobre tu soldado, sin arrastrar. Verás su arma, sus habilidades y sus mejoras."],
	["Aquí compras tropas y equipo. Las monedas llegan con cada baja; los PM, al ganar, y suben de nivel a tus tropas.",
		"Aquí compras tropas y equipo. Las monedas llegan con cada baja; los PM, al ganar, y suben de nivel a tus tropas."],
	["Tus tropas avanzan, apuntan y disparan solas: tú decides dónde empiezan. Haz clic en ¡Combatir! cuando quieras.",
		"Tus tropas avanzan, apuntan y disparan solas: tú decides dónde empiezan. Toca ¡Combatir! cuando quieras."],
]
const DROP_COPY := ["Eso es. Suelta sobre una casilla de tu zona.", "Eso es. Levanta el dedo sobre una casilla de tu zona."]
const DRAG_TIME := 2.9
const TAP_TIME := 1.5
const HAND := 46.0
const ART := {
	"tutorial/mano": [Vector2(108, 124), '<path fill="#fff6da" d="M34 74V15Q34 5 43 5Q52 5 52 15V46Q55 41 62 42Q69 44 69 51Q73 46 79 48Q85 50 85 58Q90 54 95 58Q100 62 99 71L95 92Q92 104 84 108H46Q38 104 33 95L14 76Q8 67 15 62Q23 59 30 68Z"/><path stroke="none" fill="#d9ccb2" d="M94 63Q97 67 95 74L91 91Q88 101 82 104H48Q42 101 38 95Q62 100 78 90Q90 82 89 62Z"/><path stroke-width="5" d="M52 46V63M69 52V65M85 58V69"/><path fill="#4f7d43" d="M44 104H86V119H44Z"/>'],
	"tutorial/puno": [Vector2(108, 124), '<path fill="#fff6da" d="M30 66Q27 41 38 40Q47 39 49 47Q52 37 60 38Q68 39 69 48Q73 42 80 44Q87 46 87 55Q92 52 96 57Q100 62 99 71L95 92Q92 104 84 108H46Q38 104 33 95L20 82Q14 73 20 67Q25 63 30 70Z"/><path stroke="none" fill="#d9ccb2" d="M94 63Q97 67 95 74L91 91Q88 101 82 104H48Q42 101 38 95Q62 100 78 90Q90 82 89 62Z"/><path stroke-width="5" d="M49 47V62M69 48V63M87 55V67M30 68Q34 76 42 77"/><path fill="#4f7d43" d="M44 104H86V119H44Z"/>'],
	"tutorial/raton": [Vector2(80, 108), '<path fill="#fff6da" d="M8 42Q8 8 40 8Q72 8 72 42V68Q72 100 40 100Q8 100 8 68Z"/><path stroke-width="6" d="M8 46H72M40 8V46"/>'],
	"tutorial/raton_clic": [Vector2(80, 108), '<path fill="#fff6da" d="M8 42Q8 8 40 8Q72 8 72 42V68Q72 100 40 100Q8 100 8 68Z"/><path fill="#ff7a37" d="M8 46V42Q8 8 40 8V46Z"/><path stroke-width="6" d="M8 46H72"/>'],
}

var step := PLACE
var clock := 0.0
var shade: ColorRect
var stage: Control      # camino y casilla de destino
var ghost: TroopRig     # el propio soldado, de muestra
var hand: Control
var panel: PanelContainer
var portrait: PanelContainer
var guide := TroopRig.new()
var number: Label
var heading: Label
var message: Label
var buttons: HBoxContainer
var next_button: Button
var prep: Node
var roster: Node
var battle: Node
var combat_tip := false
var modal_open := false
var _opened := false     # la ficha o la tienda se ha abierto en este paso
var _from := Vector2.ZERO
var _to := Vector2.ZERO
var _cell := PackedVector2Array() # contorno de la losa de destino
var _targets: Array[Rect2] = [Rect2(), Rect2()]
var _holes: Array[Rect2] = [Rect2(), Rect2()]
var _start_cell := Vector2.INF
var _user_drag := false


func _ready() -> void:
	layer = 90
	battle = get_parent()
	for child in battle.get_children():
		if child.get_node_or_null("Control/StartButton"):
			prep = child
			break
	roster = get_tree().get_first_node_in_group("deployment_roster")
	shade = ColorRect.new()
	shade.material = ShaderMaterial.new()
	shade.material.shader = preload("res://Scripts/UI/tutorial_spotlight.gdshader")
	stage = Control.new()
	hand = Control.new()
	for layer_control: Control in [shade, stage, hand]:
		layer_control.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		layer_control.mouse_filter = Control.MOUSE_FILTER_IGNORE
		layer_control.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		add_child(layer_control)
	stage.draw.connect(_draw_stage)
	hand.draw.connect(_draw_hand)
	_build_panel()
	EventBus.troop_inspect_requested.connect(func(_t): _opened = _opened or step == SHEET)
	EventBus.shop_requested.connect(func(_t): _opened = _opened or step == SHOP)
	if prep:
		prep.deployment_started.connect(hide)
	EventBus.battle_fight_started.connect(_on_fight)
	_show(PLACE)
	for i in 2:
		_holes[i] = _targets[i]


func _build_panel() -> void:
	panel = UiKit.panel(UiKit.BG, UiKit.GOLD, 16, 3, 12)
	add_child(panel)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	panel.add_child(row)
	portrait = UiKit.panel(Color("2e5168"), Color("548a9c"), 12, 2, 4)
	portrait.custom_minimum_size = Vector2(84, 100)
	portrait.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(portrait)
	portrait.add_child(guide)
	guide.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	guide.configure(88, false, false, 723) # el mismo guía que enseña el cuartel
	guide.position = Vector2(42, 50)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 5)
	row.add_child(column)
	number = UiKit.label("", 12, Color("91e7e0"))
	heading = UiKit.label("", 22, UiKit.GOLD)
	message = UiKit.wrap_label("", 15, UiKit.TEXT, 300)
	for line in [number, heading, message]:
		column.add_child(line)
	buttons = HBoxContainer.new()
	buttons.add_theme_constant_override("separation", 10)
	column.add_child(buttons)
	var skip := _button("Saltar tutorial", false)
	skip.pressed.connect(_finish)
	buttons.add_spacer(false)
	next_button = _button("Siguiente", true)
	next_button.pressed.connect(func(): _show(step + 1))


func _button(caption: String, primary: bool) -> Button:
	var b := Button.new()
	b.text = caption
	b.custom_minimum_size = Vector2(110, 46 if UiKit.is_touch() else 34)
	b.add_theme_font_size_override("font_size", 14)
	UiKit.style_button(b, Color("d6541a") if primary else UiKit.PANEL_2, UiKit.GOLD if primary else UiKit.BORDER, Color.WHITE, 9)
	buttons.add_child(b)
	return b


func _show(index: int) -> void:
	step = clampi(index, PLACE, FIGHT)
	clock = 0.0
	_opened = false
	_user_drag = false
	number.text = "PRIMERA BATALLA    %d / %d" % [step + 1, TITLES.size()]
	heading.text = TITLES[step]
	message.text = _copy()
	# El primer y el último paso se hacen: no hay nada que pasar.
	next_button.visible = step in [MOVE, SHEET, SHOP]
	var troop := _player()
	_start_cell = troop.global_position if troop else Vector2.INF
	_dress_ghost(troop.card if troop else _reserve())
	_update_layout()
	UiKit.pop(panel)


func _copy() -> String:
	return COPY[step][int(UiKit.is_touch())]


func _reserve() -> TroopCard:
	for res in GameStateManager.player_bench:
		if res is TroopCard:
			return res
	return null


## La muestra es el soldado de la partida, con su cara y su arma.
func _dress_ghost(card: TroopCard) -> void:
	if ghost:
		ghost.queue_free()
		ghost = null
	if card == null or not step in [PLACE, MOVE]:
		return
	ghost = TroopRig.new()
	ghost.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(ghost)
	move_child(ghost, hand.get_index())
	ghost.configure(DeploymentGrid.FIGURE_HEIGHT, false, false, card.appearance_id(), card.specialty.id if card.specialty else "", card.is_female)
	ghost.set_equipment(card)
	ghost.set_weapon(card.get_weapon())
	ghost.animate(0.0, false, 0.0, false)
	ghost.set_opacity(0.0)


func _player() -> Node2D:
	for troop in get_tree().get_nodes_in_group("troops"):
		if is_instance_valid(troop) and not troop.is_queued_for_deletion() and troop.team == troop.Team.PLAYER and not troop.has_meta("is_drag_preview") and not troop.has_meta("summon"):
			return troop
	return null


func _process(delta: float) -> void:
	clock += delta
	guide.animate(delta, false, 0.0, false)
	if combat_tip:
		if clock >= 4.5:
			queue_free()
		return
	modal_open = GameStateManager.ui_blocking
	for item: CanvasItem in [shade, stage, hand, panel]:
		item.visible = not modal_open
	if ghost:
		ghost.visible = not modal_open
	if modal_open:
		return
	var troop := _player()
	var dragging := troop != null and bool(troop.is_dragging) and bool(troop._moving_unit) or roster.drag_preview_node != null
	if dragging != _user_drag:
		_user_drag = dragging
		clock = 0.0
		message.text = DROP_COPY[int(UiKit.is_touch())] if dragging and step in [PLACE, MOVE] else _copy()
		panel.reset_size()
	if _opened: # ya ha cerrado la ficha o la tienda
		_show(step + 1)
	elif troop == null and step != PLACE:
		_show(PLACE) # la ha devuelto a la reserva
	elif troop and not dragging:
		if step == PLACE:
			_show(MOVE)
		elif step == MOVE and troop.global_position.distance_to(_start_cell) > 4.0:
			_show(SHEET)
	_update_layout()
	for i in 2:
		var k := 1.0 - exp(-14.0 * delta)
		_holes[i] = Rect2(_holes[i].position.lerp(_targets[i].position, k), _holes[i].size.lerp(_targets[i].size, k))
	var mat: ShaderMaterial = shade.material
	mat.set_shader_parameter("screen", shade.size)
	mat.set_shader_parameter("pulse", sin(clock * 4.0))
	for i in 2:
		var r := _holes[i]
		mat.set_shader_parameter("hole_a" if i == 0 else "hole_b", Vector4(r.position.x, r.position.y, r.size.x, r.size.y))
	_pose_ghost(delta)
	stage.queue_redraw()
	hand.queue_redraw()


func _update_layout() -> void:
	var grid: DeploymentGrid = battle.get_grid()
	if not is_instance_valid(prep) or not is_instance_valid(roster) or grid == null:
		return
	var view: Transform2D = grid.get_canvas_transform()
	var board: Rect2 = view * grid.get_player_rect()
	var troop := _player()
	if not _user_drag and roster.panel.visible: # mientras se arrastra, el panel del ejército se retira
		board.size.y = minf(board.end.y, roster.panel.get_global_rect().position.y - 8.0) - board.position.y
	match step:
		PLACE:
			var card := _reserve_card()
			_from = card.get_center()
			_aim(grid, view, grid.grid_cells[2 * grid.columns + 1])
			_targets = [card.grow(5.0), board.grow(3.0)]
			if _user_drag:
				_targets[0] = _targets[1]
		MOVE:
			if troop:
				if not _user_drag:
					_from = view * troop.global_position
				_aim(grid, view, _other_cell(grid, _start_cell))
			_targets = [board.grow(3.0), board.grow(3.0)]
		SHEET:
			if troop:
				_to = view * troop.global_position
				var r := Rect2(_to - Vector2(50, 84), Vector2(100, 138))
				_targets = [r, r]
		_:
			var button: Control = prep.get_node("Control/ShopButton" if step == SHOP else "Control/StartButton")
			var r := button.get_global_rect()
			_to = r.position + r.size * Vector2(0.72, 0.62)
			if step == SHOP:
				r = r.merge(prep.get_node("Control/ResourcesChip").get_global_rect())
			_targets = [r.grow(7.0), r.grow(7.0)]
	_place_panel()


func _aim(grid: DeploymentGrid, view: Transform2D, cell: Vector2) -> void:
	_to = view * cell
	_cell = view * grid.cell_shape(grid.cell_index_of(cell))


## Una casilla dos columnas más adelante, o más atrás si ya está en el frente.
func _other_cell(grid: DeploymentGrid, from: Vector2) -> Vector2:
	var i := maxi(grid.cell_index_of(from), 0)
	return grid.grid_cells[i + (2 if i % grid.columns < grid.columns - 2 else -2)]


func _reserve_card() -> Rect2:
	for card: Control in roster._cards.get_children():
		if card.has_meta("card") and card.is_visible_in_tree():
			return card.get_global_rect()
	var tab: Control = roster._tab if roster._tab.visible else roster.panel
	return tab.get_global_rect()


## A la derecha, sobre la zona enemiga. Si tapa algo que hay que tocar, baja.
func _place_panel() -> void:
	var screen := get_viewport().get_visible_rect().size
	var safe := UiKit.safe_margins(get_viewport())
	var at := Vector2(screen.x - panel.size.x - float(safe.right) - 18.0, float(safe.top) + 62.0)
	for hole in _targets:
		if Rect2(at, panel.size).grow(8.0).intersects(hole):
			at.y = maxf(at.y, hole.end.y + 14.0)
	at.y = minf(at.y, screen.y - panel.size.y - float(safe.bottom) - 12.0)
	panel.position = at


# ================================================================ demostración

## Avance del arrastre de muestra: 0 en la tarjeta, 1 en la casilla.
func _carry() -> float:
	return smoothstep(0.22, 0.66, fmod(clock, DRAG_TIME) / DRAG_TIME)


func _pressed() -> bool:
	if step in [PLACE, MOVE]:
		var u := fmod(clock, DRAG_TIME) / DRAG_TIME
		return u > 0.14 and u < 0.72
	return absf(fmod(clock, TAP_TIME) / TAP_TIME - 0.5) < 0.09


func _path(u: float) -> Vector2:
	var bend := (_from + _to) * 0.5 + Vector2(0, -0.22 * _from.distance_to(_to))
	return _from.lerp(bend, u).lerp(bend.lerp(_to, u), u)


func _demo_alpha() -> float:
	var u := fmod(clock, DRAG_TIME) / DRAG_TIME
	return smoothstep(0.0, 0.09, u) * (1.0 - smoothstep(0.9, 1.0, u))


func _pose_ghost(delta: float) -> void:
	if ghost == null:
		return
	var u := fmod(clock, DRAG_TIME) / DRAG_TIME
	var shown := 0.0 if _user_drag else smoothstep(0.16, 0.22, u) * (1.0 - smoothstep(0.9, 1.0, u))
	ghost.set_opacity(minf(shown, 0.94))
	ghost.fade_shadows(shown)
	ghost.visible = shown > 0.0
	ghost.position = _path(_carry()) + Vector2(0, -7.0 * sin(PI * smoothstep(0.7, 0.8, u)))
	var grid: DeploymentGrid = battle.get_grid()
	if grid: # del mismo tamaño que tendría la tropa en ese punto del campo
		var view := grid.get_canvas_transform()
		ghost.set_height(DeploymentGrid.FIGURE_HEIGHT * DeploymentGrid.figure_scale((view.affine_inverse() * ghost.position).y) * view.get_scale().y)
	ghost.animate(delta, false, 0.0, false)


func _draw_stage() -> void:
	if not step in [PLACE, MOVE]:
		return
	var glow := 0.5 + 0.5 * sin(clock * 5.0)
	if not _cell.is_empty():
		var tile := _cell.duplicate()
		stage.draw_colored_polygon(tile, Color(0.55, 0.95, 0.4, 0.26 + 0.18 * glow))
		tile.append(tile[0])
		stage.draw_polyline(tile, Color("c4ff8f"), 3.0 + 1.5 * glow, true)
	if _user_drag:
		return
	# Camino de puntos: los que ya ha recorrido la mano quedan encendidos.
	var count := maxi(5, int(_from.distance_to(_to) / 20.0))
	for i in range(1, count):
		var u := float(i) / count
		if _path(u).distance_to(_to) < 30.0 or _path(u).distance_to(_from) < 26.0:
			continue
		stage.draw_circle(_path(u), 5.4, FxArt.INK, true, -1.0, true)
		stage.draw_circle(_path(u), 3.6, UiKit.GOLD if u <= _carry() else Color("fff6da"), true, -1.0, true)


func _draw_hand() -> void:
	if _user_drag:
		return
	var pressed := _pressed()
	var dragging := step in [PLACE, MOVE]
	var at := _path(_carry()) if dragging else _to
	var alpha := _demo_alpha() if dragging else smoothstep(0.0, 0.25, clock)
	# Onda en el punto exacto que se toca.
	var since := fmod(clock, DRAG_TIME) / DRAG_TIME - 0.14 if dragging else fmod(clock, TAP_TIME) / TAP_TIME - 0.41
	var wave := clampf(since * (DRAG_TIME if dragging else TAP_TIME) / 0.5, 0.0, 1.0)
	if wave > 0.0 and wave < 1.0:
		hand.draw_arc(at, 8.0 + 24.0 * wave, 0.0, TAU, 40, Color(UiKit.GOLD, 1.0 - wave), 5.0 * (1.0 - wave) + 1.0, true)
	var lift := Vector2(8, 10) if not pressed else Vector2.ZERO
	var id := "tutorial/puno" if pressed and dragging else "tutorial/mano"
	var tex := _piece(id)
	var dims := tex.get_size() * (HAND / tex.get_width()) * (0.93 if pressed else 1.0)
	# La yema del dedo o el puño quedan sobre el punto.
	var tip := dims * (Vector2(0.52, 0.42) if id == "tutorial/puno" else Vector2(0.40, 0.05))
	hand.draw_texture_rect(tex, Rect2(at + lift - tip, dims), false, Color(1, 1, 1, alpha))
	if not UiKit.is_touch():
		var mouse := _piece("tutorial/raton_clic" if pressed else "tutorial/raton")
		hand.draw_texture_rect(mouse, Rect2(at + Vector2(34, 16), Vector2(21, 28)), false, Color(1, 1, 1, alpha))


func _piece(id: String) -> Texture2D:
	return FxArt.bake(id, ART[id][0], ART[id][1])


# ================================================================ control

## Solo pasan las pulsaciones sobre lo iluminado, el panel y la pausa.
func _input(event: InputEvent) -> void:
	if combat_tip or modal_open or get_tree().paused:
		return
	if not ((event is InputEventMouseButton or event is InputEventScreenTouch) and event.pressed):
		return
	var point: Vector2 = event.position
	if panel.get_global_rect().has_point(point) or PauseMenu.contains_button_point(point):
		return
	for hole in _targets:
		if hole.has_point(point):
			return
	get_viewport().set_input_as_handled()


func _on_fight() -> void:
	show()
	if combat_tip:
		return
	ProfileManager.battle_tutorial_done = true
	ProfileManager.save_profile()
	combat_tip = true
	clock = 0.0
	for item: CanvasItem in [shade, stage, hand, number, heading, buttons, portrait]:
		item.hide()
	if ghost:
		ghost.hide()
	message.text = "Cada tropa busca la distancia de su arma: el cuchillo se acerca y el francotirador dispara desde lejos."
	panel.reset_size()
	var safe := UiKit.safe_margins(get_viewport())
	panel.position = Vector2((get_viewport().get_visible_rect().size.x - panel.size.x) * 0.5, float(safe.top) + 12.0)


func _finish() -> void:
	ProfileManager.battle_tutorial_done = true
	ProfileManager.save_profile()
	queue_free()
