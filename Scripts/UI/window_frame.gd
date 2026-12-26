extends CanvasLayer
## Marco propio del modo «Ventana» en Windows: barra con el estilo del juego en lugar de la del sistema.
## La crea SettingsManager. El juego ocupa todo lo que queda debajo de la barra: su lienzo se desplaza y se encoge lo
## justo, así que ni las pantallas ni el ratón saben que la barra existe.
## Mueve y estira la ventana por su cuenta, porque Windows solo lo hace con ventanas que llevan su marco.

const ICON := preload("res://Assets/Branding/icon_192.png")
const HEIGHT := 36.0
const EDGE := 6.0                           # grosor de la zona para estirar, en píxeles
const MIN_SIZE := Vector2i(900, 540)
const LIGHT := Color("52678a")
const BUTTON := Color("304568")
const BUTTON_LIT := Color("588bce")
const CLOSE_LIT := Color("ed4247")
const CREAM := Color("fff3d3")
enum { MINIMIZE, MAXIMIZE, CLOSE }

## Alto de la barra en píxeles.
var bar := int(HEIGHT)
## Ocupa toda la zona útil del monitor. Windows sigue llamando «ventana normal» a una sin marco del sistema.
var maximized := false
## Dónde está el ratón en el escritorio (las pruebas lo cambian por uno simulado).
var pointer := Callable(DisplayServer, "mouse_get_position")

var _win: Window
var _surface := Control.new()
var _base: Vector2i
var _old_minimum: Vector2i
var _side := 0.0                            # franja negra a cada lado (combate en 16:9)
var _keep_width := false
var _fitting := false
var _screen := -1
var _hover := -1
var _pressed := -1
var _game_press := false                    # la pulsación en curso empezó dentro del juego
var _glow: Array[float] = [0.0, 0.0, 0.0]
var _focused := true
var _edge_cursor := false
var _restore := Rect2i()                    # tamaño y sitio al que vuelve al dejar de estar maximizada
var _grab := Vector2i(-1, -1)               # punto de la barra por el que se ha cogido
var _grab_from := Vector2i.ZERO             # ratón al cogerla
var _moving := false
var _pull := Vector2i.ZERO                  # lados que se estiran: -1, 0 o 1 en cada eje
var _pull_rect := Rect2i()


static func height(screen: int) -> int:
	return roundi(HEIGHT * maxf(1.0, DisplayServer.screen_get_scale(screen)))


func _ready() -> void:
	layer = 1024
	process_mode = Node.PROCESS_MODE_ALWAYS
	_win = get_window()
	_base = _win.content_scale_size
	_old_minimum = _win.min_size
	_win.borderless = true
	_win.min_size = MIN_SIZE
	_surface.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_surface)
	_surface.draw.connect(_paint)
	# Antes que las pantallas: el tutorial y las transiciones se quedan con los clics que llegan a `_input`.
	_win.window_input.connect(_on_window_input)
	_win.mouse_exited.connect(_on_mouse_left)


## Devuelve la ventana a como estaba, para pasar a pantalla completa.
func detach() -> void:
	visible = false
	set_process(false)
	set_process_input(false)
	_win.window_input.disconnect(_on_window_input)
	_win.mouse_exited.disconnect(_on_mouse_left)
	_forget_native()
	_win.global_canvas_transform = Transform2D.IDENTITY
	_win.content_scale_size = _base
	_win.min_size = _old_minimum
	_win.borderless = false
	_show_edge(Vector2i.ZERO)


## Coloca el juego debajo de la barra. Con `keep_width` se queda en 16:9 y lo que sobre a los lados va en negro.
func fit(keep_width: bool) -> void:
	_keep_width = keep_width
	if _fitting or not visible or _win.size.y <= bar or _win.mode == Window.MODE_MINIMIZED:
		return
	_fitting = true
	_screen = _win.current_screen
	bar = height(_screen)
	var area := Vector2(_win.size) - Vector2(0, bar)
	var zoom := minf(area.x / _base.x, area.y / _base.y)
	var logical := Vector2i((area / zoom).round())
	if keep_width:
		logical.x = _base.x
	_side = maxf(0.0, (area.x - _base.x * zoom) * 0.5) if keep_width else 0.0
	_win.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_IGNORE
	if _win.content_scale_size != logical:
		_win.content_scale_size = logical
	# Godot estira ese lienzo hasta llenar la ventana; aquí se encoge lo que ocupan la barra y las franjas.
	# El estiramiento también multiplica el desplazamiento.
	var stretch := Vector2(_win.size) / _win.get_visible_rect().size
	_win.global_canvas_transform = Transform2D(Vector2.RIGHT * (1.0 - 2.0 * _side / area.x), Vector2.DOWN * area.y / _win.size.y, Vector2(_side, bar) / stretch)
	# Esta capa se dibuja en píxeles de la ventana, sin la escala del juego
	transform = _win.get_final_transform().affine_inverse()
	_surface.size = _win.size
	_surface.queue_redraw()
	_fitting = false


func _process(delta: float) -> void:
	if _moving:
		_move()
	elif _pull != Vector2i.ZERO:
		_stretch()
	if _focused != _win.has_focus():
		_focused = _win.has_focus()
		if not _focused:
			_let_go()
			_hover = -1
			_game_press = false
		_surface.queue_redraw()
	if _screen != _win.current_screen and not _moving:
		fit(_keep_width)
	for i in 3:
		var target := 1.0 if _pressed == i and _hover == i else (0.72 if _hover == i and _pressed < 0 else 0.0)
		if _glow[i] != target:
			_glow[i] = move_toward(_glow[i], target, delta * 7.0)
			_surface.queue_redraw()


# ---------------------------------------------------------------- dibujo

func _button(i: int) -> Rect2:
	var unit := bar / HEIGHT
	return Rect2(_win.size.x - roundf((136 - 43 * i) * unit), roundf(5 * unit), roundf(40 * unit), roundf(25 * unit))


func _paint() -> void:
	var unit := bar / HEIGHT
	var width := _surface.size.x
	if _side > 0.0:
		for x: float in [0.0, width - _side]:
			_surface.draw_rect(Rect2(x, bar, _side, _surface.size.y - bar), Color.BLACK)
	_surface.draw_rect(Rect2(0, 0, width, bar), UiKit.BG)
	_surface.draw_rect(Rect2(0, 0, width, roundf(unit)), LIGHT)
	_surface.draw_rect(Rect2(0, bar - roundf(5 * unit), width, roundf(3 * unit)), UiKit.INK)
	_surface.draw_rect(Rect2(0, bar - roundf(2 * unit), width, roundf(2 * unit)), UiKit.GOLD)
	_surface.draw_texture_rect(ICON, Rect2(9 * unit, 4 * unit, 25 * unit, 25 * unit), false)
	var spot := Vector2(42, 23) * unit
	var px := roundi(17 * unit)
	_surface.draw_string_outline(UiKit.face(), spot, "Tropas en miniatura", HORIZONTAL_ALIGNMENT_LEFT, -1, px, roundi(4 * unit), UiKit.INK)
	_surface.draw_string(UiKit.face(), spot, "Tropas en miniatura", HORIZONTAL_ALIGNMENT_LEFT, -1, px, CREAM)
	for i in 3:
		_paint_button(i, unit)
	if not _focused:
		_surface.draw_rect(Rect2(0, 0, width, bar), Color(0.05, 0.08, 0.15, 0.37))


func _paint_button(i: int, unit: float) -> void:
	var rect := _button(i)
	var lit := CLOSE_LIT if i == CLOSE else BUTTON_LIT
	var box := StyleBoxFlat.new()
	box.set_corner_radius_all(roundi(7 * unit))
	box.bg_color = BUTTON.lerp(lit, _glow[i])
	box.set_border_width_all(roundi(1.5 * unit))
	box.border_color = LIGHT.lerp(lit.lightened(0.45), _glow[i])
	_surface.draw_style_box(box, rect)
	var line := 2.0 * unit
	var c := (rect.get_center() + Vector2.DOWN * (1.0 if _pressed == i else 0.0)).round()
	var r := roundf(5 * unit)
	match i:
		MINIMIZE:
			_surface.draw_rect(Rect2(c.x - r, c.y + roundf(3 * unit), r * 2, line), Color.WHITE)
		MAXIMIZE:
			var square := Rect2(c - Vector2(r, r), Vector2(r, r) * 2)
			if maximized:
				square = square.grow(-unit)
				var back := Rect2(square.position + Vector2(3, -3) * unit, square.size)
				_surface.draw_rect(back, Color.WHITE, false, line)
				square.position += Vector2(-1, 1) * unit
				_surface.draw_rect(square.grow(unit), box.bg_color)
			_surface.draw_rect(square, Color.WHITE, false, line)
		CLOSE:
			_surface.draw_line(c - Vector2(r, r), c + Vector2(r, r), Color.WHITE, line, true)
			_surface.draw_line(c + Vector2(r, -r), c + Vector2(-r, r), Color.WHITE, line, true)


# ---------------------------------------------------------------- ratón

## Lados de la ventana que hay bajo el punto (píxeles de la ventana).
func _edge_at(p: Vector2) -> Vector2i:
	if maximized or _win.mode == Window.MODE_MINIMIZED:
		return Vector2i.ZERO
	return Vector2i(int(p.x >= _win.size.x - EDGE) - int(p.x < EDGE), int(p.y >= _win.size.y - EDGE) - int(p.y < EDGE))


func _show_edge(edge: Vector2i) -> void:
	if edge != Vector2i.ZERO:
		var shape := Input.CURSOR_FDIAGSIZE if edge.x == edge.y else Input.CURSOR_BDIAGSIZE
		if edge.y == 0:
			shape = Input.CURSOR_HSIZE
		elif edge.x == 0:
			shape = Input.CURSOR_VSIZE
		Input.set_default_cursor_shape(shape)
		_edge_cursor = true
	elif _edge_cursor:
		Input.set_default_cursor_shape(Input.CURSOR_ARROW)
		_edge_cursor = false


func _is_mine(p: Vector2) -> bool:
	return p.y < bar or _edge_at(p) != Vector2i.ZERO or _busy() or p.x < _side or p.x >= _win.size.x - _side


func _busy() -> bool:
	return _pressed >= 0 or _grab.x >= 0 or _pull != Vector2i.ZERO


## Lo que pasa en el marco no llega al juego. Si la pulsación empezó en el juego, arrastrar por encima
## del marco y soltar ahí sigue siendo cosa del juego: si no, el botón se quedaría hundido.
func _input(event: InputEvent) -> void:
	var mouse := event as InputEventMouse
	if mouse == null:
		return
	var mine := _is_mine(_win.get_final_transform() * mouse.position)
	var click := mouse as InputEventMouseButton
	var held := _game_press
	if click and click.button_index <= MOUSE_BUTTON_MIDDLE:
		if not click.pressed:
			_game_press = _game_press and click.button_mask != 0
		elif not mine:
			_game_press = true
	if mine and not held:
		_win.set_input_as_handled()


func _on_window_input(event: InputEvent) -> void:
	var mouse := event as InputEventMouse
	if mouse == null or _win.mode == Window.MODE_MINIMIZED:
		return
	var p := mouse.position
	if not _busy():
		_show_edge(_edge_at(p))
	_hover = -1
	if not _game_press and _edge_at(p) == Vector2i.ZERO and _grab.x < 0 and _pull == Vector2i.ZERO:
		for i in 3:
			if _button(i).grow(1.0).has_point(p):
				_hover = i
	if _grab.x >= 0 and not _moving and Vector2(pointer.call() - _grab_from).length() > 4.0:
		_moving = true
	var click := mouse as InputEventMouseButton
	if click == null or click.button_index != MOUSE_BUTTON_LEFT:
		return
	if click.pressed:
		_press(p, click.double_click)
	else:
		_release()


func _press(p: Vector2, double_click: bool) -> void:
	_pull = _edge_at(p)
	if _pull != Vector2i.ZERO:
		_grab_from = pointer.call()
		_pull_rect = Rect2i(_win.position, _win.size)
	elif _hover >= 0:
		_pressed = _hover
	elif p.y < bar:
		if double_click:
			toggle()
		else:
			_grab = Vector2i(p)
			_grab_from = pointer.call()


func _release() -> void:
	var action := _pressed if _pressed == _hover else -1
	var moved := _moving
	_let_go()
	if moved:
		var usable := DisplayServer.screen_get_usable_rect(DisplayServer.get_screen_from_rect(Rect2i(pointer.call(), Vector2i.ONE)))
		if pointer.call().y <= usable.position.y + 2: # soltada en el borde de arriba, como en Windows
			_win.position.y = usable.position.y
			maximize()
		elif _win.position.y < usable.position.y:
			_win.position.y = usable.position.y
	match action:
		MINIMIZE:
			_hover = -1
			_win.mode = Window.MODE_MINIMIZED
		MAXIMIZE:
			toggle()
		CLOSE:
			get_tree().root.propagate_notification(NOTIFICATION_WM_CLOSE_REQUEST)
			get_tree().quit()


func _let_go() -> void:
	_pressed = -1
	_grab = Vector2i(-1, -1)
	_moving = false
	_pull = Vector2i.ZERO


func _on_mouse_left() -> void:
	_hover = -1
	if not _busy():
		_show_edge(Vector2i.ZERO)


func _move() -> void:
	var at: Vector2i = pointer.call()
	if maximized: # al tirar de ella recupera su tamaño, cogida por el mismo punto
		var ratio := float(_grab.x) / _win.size.x
		toggle()
		_grab.x = roundi(ratio * _win.size.x)
	var target := at - _grab
	if _win.position != target:
		_win.position = target


func _stretch() -> void:
	var by: Vector2i = pointer.call() - _grab_from
	var r := _pull_rect
	for axis in 2:
		if _pull[axis] == 0:
			continue
		r.size[axis] = maxi(_win.min_size[axis], _pull_rect.size[axis] + by[axis] * _pull[axis])
		if _pull[axis] < 0: # el lado contrario no se mueve
			r.position[axis] = _pull_rect.end[axis] - r.size[axis]
	if _win.position != r.position:
		_win.position = r.position
	if _win.size != r.size:
		_win.size = r.size


# ---------------------------------------------------------------- tamaño

## Llena el monitor sin tapar la barra de tareas.
func maximize() -> void:
	_restore = Rect2i(_win.position, _win.size)
	var usable := DisplayServer.screen_get_usable_rect(_win.current_screen)
	maximized = true
	_win.position = usable.position
	_win.size = usable.size
	_show_edge(Vector2i.ZERO)
	_surface.queue_redraw()


## Al llenar el monitor, Godot da la ventana por maximizada y la volvería a maximizar al salir de pantalla completa.
func _forget_native() -> void:
	if _win.mode == Window.MODE_MAXIMIZED:
		_win.mode = Window.MODE_WINDOWED


func toggle() -> void:
	if not maximized:
		maximize()
		return
	maximized = false
	_forget_native()
	_win.size = _restore.size
	_win.position = _restore.position
	_surface.queue_redraw()
