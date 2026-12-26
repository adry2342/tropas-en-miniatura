class_name DeploymentGrid
extends Node2D
## Cuadrícula de despliegue de la fase de planificación, dibujada en el suelo en perspectiva.
##  - Zona del jugador a la izquierda y zona enemiga ESPEJO a la derecha (mismas filas y columnas).
##  - El campo mide siempre FIELD (1152 × 648) y sus coordenadas no cambian nunca. `view_transform` lo
##    encaja entero y centrado en la ventana, sea cual sea su forma o la escala de la interfaz: en las más
##    altas sobra decorado; en las más anchas el combate se queda en 16:9. Para pasar de campo a pantalla se usa `get_canvas_transform()`.
##  - Las filas lejanas (arriba) son más bajas y se estrechan hacia el centro. Las reglas siguen siendo
##    planas: solo cambia dónde está cada casilla.
##  - Una casilla es un trozo de suelo; `grid_cells` guarda el CENTRO DEL CUERPO de quien la pisa, que
##    queda `FOOT_OFFSET` por encima del centro de su losa.
##  - Se dibuja como un damero continuo pintado en el suelo. Lo que lo tumba es que las casillas encogen de
##    verdad hacia el fondo: casi iguales parecían una pared, y sueltas con huecos entre filas, escalones.
##  - Las casillas se ordenan por filas (índice = fila * columns + columna). La columna 0 es la
##    retaguardia; la última columna es el frente (la más cercana a la tierra de nadie).

const FIELD := Vector2(1152, 648)
## Alto medio de una tropa normal en px lógicos. Es solo dibujo: colisión, alcances y velocidad no dependen de él.
const FIGURE_HEIGHT := 90.0
## Cuánto cambia ese alto entre la fila del fondo y la más cercana. Va a la par que ROW_HEIGHTS: con todas las
## figuras iguales, la tropa de delante tapaba media tropa en las filas del fondo y casi nada en las cercanas.
const FIGURE_DEPTH := Vector2(0.86, 1.08)
## Del centro del cuerpo al centro de la losa que pisa.
const FOOT_OFFSET := 40.0
## Alto de cada fila en el suelo, de la más lejana a la más cercana.
const ROW_HEIGHTS := [60.0, 67.0, 74.0, 80.0, 87.0]
const FLOOR_TOP := 206.0          ## Borde lejano de la primera fila
const FAR_SCALE := 0.84           ## Cuánto se estrecha el campo en el borde lejano
const COLUMN_WIDTH := 110.0       ## Ancho de una casilla en el borde cercano
## Tierra de nadie en el borde cercano. Al fondo queda en CENTER_GAP * FAR_SCALE, y ahí van los botones (176 de
## ancho): con menos de unos 210 tocan las casillas. Con 256 la zona llega a 8 px del borde de la pantalla en 16:9.
const CENTER_GAP := 256.0

@export var columns: int = 4
@export var rows: int = 5

# ---------------------------------------------------------------- paleta
const TILE_INK := Color(0.10, 0.09, 0.17, 0.30)
const BRACKET := Color(1.0, 0.85, 0.42, 0.95)
const HOVER_FREE := Color(0.55, 0.95, 0.4, 0.5)
const HOVER_FREE_EDGE := Color(0.84, 1.0, 0.66, 1.0)
const HOVER_SWAP := Color(1.0, 0.68, 0.22, 0.5)
const HOVER_SWAP_EDGE := Color(1.0, 0.84, 0.48, 1.0)
const ENEMY_CHALK := Color(0.78, 0.20, 0.16)
const ENEMY_BRACKET := Color(1.0, 0.45, 0.37, 0.95)

## Color de la tiza. Lo elige el mapa para que se lea sobre su suelo.
var chalk := Color(1.0, 0.97, 0.84):
	set(value):
		chalk = value
		queue_redraw()
var cell_size: Vector2 = Vector2(80, 80)
var grid_cells: Array[Vector2] = []       ## Centros de las casillas del jugador (globales)
var enemy_cells: Array[Vector2] = []      ## Centros de las casillas enemigas (espejo horizontal)

var _hover_index: int = -1
var _hover_swap: bool = false
var _fading: bool = false
var _board: Texture2D                     ## Los dos tableros, ya dibujados
var _board_area := Rect2()
var _board_key := []


func _ready() -> void:
	add_to_group("deployment_grid")
	z_index = -2 # Por debajo del mapa de calor (-1), las tropas y los textos
	_generate_grid_positions()
	# Los mapas están compuestos para 16:9. En una ventana más ancha (el panel de juego de Godot, un móvil) se verían
	# los márgenes que se pintan de más y el campo quedaría pequeño en medio: el combate se queda en 16:9.
	SettingsManager.set_keep_width(true)
	get_viewport().size_changed.connect(_fit_view)
	_fit_view()

	var bus = get_node_or_null("/root/EventBus")
	if bus:
		bus.battle_fight_started.connect(_on_battle_fight_started)


func _exit_tree() -> void:
	get_viewport().canvas_transform = Transform2D.IDENTITY # las demás pantallas no usan el encuadre
	# Al final del fotograma: con todo el combate ya fuera, pero antes de que nazca la pantalla siguiente.
	_release_window.call_deferred(get_window())


## Las demás pantallas vuelven a llenar la ventana. Al cerrar el juego en pleno combate, la ventana ya no existe.
static func _release_window(window: Variant) -> void:
	if is_instance_valid(window) and window.is_inside_tree() and window.get_tree().get_first_node_in_group("deployment_grid") == null:
		SettingsManager.set_keep_width(false)


func _on_battle_fight_started() -> void:
	# Se desvanece en vez de desaparecer de golpe
	_fading = true
	_hover_index = -1
	var t := create_tween()
	t.tween_property(self, "modulate:a", 0.0, 0.35)
	t.tween_callback(hide)


# ================================================================ distribución

func _generate_grid_positions() -> void:
	cell_size = Vector2(COLUMN_WIDTH, floor_height() / rows)
	grid_cells.clear()
	enemy_cells.clear()
	for i in rows * columns:
		grid_cells.append(_body_at(i, false))
		enemy_cells.append(_body_at(i, true))
	queue_redraw()


func _body_at(index: int, enemy: bool) -> Vector2:
	var q := tile_quad(index, enemy)
	return ((q[0] + q[1] + q[2] + q[3]) * 0.25 - Vector2(0, FOOT_OFFSET)).round()


## También en pleno combate: solo cambia el encuadre, nunca la posición de las tropas.
func _fit_view() -> void:
	if not is_inside_tree(): # el combate se está cerrando
		return
	get_viewport().canvas_transform = view_transform(get_viewport_rect().size)
	queue_redraw()


## Encaja el campo de 1152 × 648, entero y centrado, en una pantalla de tamaño `screen`.
static func view_transform(screen: Vector2) -> Transform2D:
	var zoom := maxf(minf(screen.x / FIELD.x, screen.y / FIELD.y), 0.01)
	return Transform2D(0.0, Vector2.ONE * zoom, 0.0, ((screen - FIELD * zoom) * 0.5).round())


## Alto total del suelo jugable.
static func floor_height() -> float:
	var h := 0.0
	for r in ROW_HEIGHTS:
		h += r
	return h


## Estrechamiento horizontal a la altura `y` del suelo (medida desde el borde lejano).
static func depth_scale(y: float) -> float:
	return lerpf(FAR_SCALE, 1.0, clampf(y / floor_height(), 0.0, 1.0))


## Tamaño de una figura cuyo centro está a la altura `y` del campo.
static func figure_scale(y: float) -> float:
	var first: float = FLOOR_TOP + ROW_HEIGHTS[0] * 0.5 - FOOT_OFFSET
	var last: float = FLOOR_TOP + floor_height() - ROW_HEIGHTS[-1] * 0.5 - FOOT_OFFSET
	return lerpf(FIGURE_DEPTH.x, FIGURE_DEPTH.y, clampf(inverse_lerp(first, last, y), 0.0, 1.0))


## Las cuatro esquinas de una losa en el suelo: lejana izquierda, lejana derecha, cercana derecha, cercana izquierda.
func tile_quad(index: int, enemy: bool = false, inset: float = 0.0) -> PackedVector2Array:
	@warning_ignore("integer_division")
	var r := index / columns
	var c := index % columns
	var top := 0.0
	for i in r:
		top += ROW_HEIGHTS[i]
	return _floor_quad(c, c + 1, top, top + ROW_HEIGHTS[r], enemy, inset)


## Trozo de suelo entre dos columnas y dos alturas, ya en perspectiva.
func _floor_quad(c0: float, c1: float, y0: float, y1: float, enemy: bool, inset: float = 0.0) -> PackedVector2Array:
	var out := PackedVector2Array()
	for k in [[c0, y0, 1, 1], [c1, y0, -1, 1], [c1, y1, -1, -1], [c0, y1, 1, -1]]:
		var x: float = -(CENTER_GAP * 0.5 + (columns - k[0]) * COLUMN_WIDTH) + k[2] * inset
		var y: float = k[1] + k[3] * inset * 0.7
		var p := Vector2(x * depth_scale(y) * (-1.0 if enemy else 1.0), y)
		out.append(Vector2(FIELD.x * 0.5, FLOOR_TOP) + p)
	return out


func _bounds(points: PackedVector2Array) -> Rect2:
	var r := Rect2(points[0], Vector2.ZERO)
	for p in points:
		r = r.expand(p)
	return r


## Zona del jugador: el suelo y el espacio que ocupan los cuerpos por encima.
func get_player_rect() -> Rect2:
	return _zone_rect(false)


func get_enemy_rect() -> Rect2:
	return _zone_rect(true)


func _zone_rect(enemy: bool) -> Rect2:
	var r := _bounds(_floor_quad(0, columns, 0.0, floor_height(), enemy))
	return r.grow_side(SIDE_TOP, FOOT_OFFSET)


## Por dónde puede moverse el centro de una tropa sin salirse del suelo.
static func get_field_rect() -> Rect2:
	return Rect2(24.0, FLOOR_TOP + 14.0 - FOOT_OFFSET, FIELD.x - 48.0, floor_height() - 22.0)


## Casilla equivalente de una partida guardada con el tablero antiguo de 7 filas × 5 columnas.
static func migrate_cell(old: int) -> int:
	if old < 0 or old >= 35:
		return -1
	@warning_ignore("integer_division")
	var r := roundi((old / 5) * 4.0 / 6.0)
	return r * 4 + mini(3, roundi((old % 5) * 3.0 / 4.0))


func get_enemy_cells() -> Array[Vector2]:
	return enemy_cells.duplicate()


## Índice de la casilla cuyo centro coincide con `pos` en `cells` (-1 si no está en ninguna).
static func index_of(cells: Array[Vector2], pos: Vector2, tolerance: float = 1.0) -> int:
	for i in range(cells.size()):
		if cells[i].distance_to(pos) < tolerance:
			return i
	return -1


func cell_index_of(pos: Vector2) -> int:
	return index_of(grid_cells, pos)


# ================================================================ consultas de casillas

func get_snapped_position(global_pos: Vector2) -> Vector2:
	if grid_cells.is_empty():
		return global_pos
	var closest_pos = grid_cells[0]
	var min_dist = global_pos.distance_to(closest_pos)
	for cell_pos in grid_cells:
		var dist = global_pos.distance_to(cell_pos)
		if dist < min_dist:
			min_dist = dist
			closest_pos = cell_pos
	return closest_pos


## Tropa del jugador que ocupa esa casilla (null si está libre). Ignora a `ignore`,
## a las tropas que se están arrastrando y a las previsualizaciones de la reserva.
func get_occupant(cell_pos: Vector2, ignore: Node = null) -> Node:
	for unit in get_tree().get_nodes_in_group("troops"):
		if unit == ignore or not is_instance_valid(unit) or unit.is_queued_for_deletion():
			continue
		if unit.team != unit.Team.PLAYER or unit.has_meta("is_drag_preview") or unit.is_dragging:
			continue
		if unit.global_position.distance_to(cell_pos) < 1.0:
			return unit
	return null


## Casilla libre más cercana a la posición dada. Devuelve Vector2.INF si no queda ninguna.
func get_nearest_free_position(global_pos: Vector2, ignore: Node = null) -> Vector2:
	var best: Vector2 = Vector2.INF
	var best_dist: float = INF
	for cell_pos in grid_cells:
		if get_occupant(cell_pos, ignore) != null:
			continue
		var dist: float = global_pos.distance_to(cell_pos)
		if dist < best_dist:
			best_dist = dist
			best = cell_pos
	return best


# ================================================================ resaltado al arrastrar

func _process(_delta: float) -> void:
	if not is_visible_in_tree() or _fading:
		return
	var dragged: Node = _find_dragged_troop()
	var idx: int = -1
	var swap: bool = false
	if dragged != null:
		var mouse: Vector2 = dragged.global_position
		if get_player_rect().has_point(mouse):
			var from_bench: bool = dragged.has_meta("is_drag_preview")
			var target: Vector2 = get_snapped_position(mouse)
			if from_bench and get_occupant(target) != null:
				target = Vector2.INF
			if target != Vector2.INF:
				idx = cell_index_of(target)
				swap = not from_bench and get_occupant(target, dragged) != null
	if idx != _hover_index or swap != _hover_swap:
		_hover_index = idx
		_hover_swap = swap
		queue_redraw()


func _find_dragged_troop() -> Node:
	for unit in get_tree().get_nodes_in_group("troops"):
		if not is_instance_valid(unit) or unit.team != unit.Team.PLAYER:
			continue
		if unit.is_queued_for_deletion():
			continue
		if unit.has_meta("is_drag_preview") or unit.is_dragging:
			return unit
	return null


# ================================================================ dibujo

func _draw() -> void:
	if not is_visible_in_tree() or grid_cells.is_empty():
		return
	_paint_board()
	if _board:
		draw_texture_rect(_board, _board_area, false)
	if _hover_index >= 0 and _hover_index < grid_cells.size():
		var shape := cell_shape(_hover_index)
		draw_colored_polygon(shape, HOVER_SWAP if _hover_swap else HOVER_FREE)
		shape.append(shape[0])
		draw_polyline(shape, HOVER_SWAP_EDGE if _hover_swap else HOVER_FREE_EDGE, 3.5, true)


## Dibuja los dos tableros a la resolución de la pantalla. Es un SVG porque los polígonos de Godot no
## suavizan los bordes y las líneas inclinadas salían dentadas. Solo se repite si cambian el tamaño o la tiza.
func _paint_board() -> void:
	var zoom := minf(get_viewport().get_screen_transform().get_scale().x * get_canvas_transform().get_scale().x, 4.0)
	var key := [zoom, chalk]
	if key == _board_key:
		return
	_board_key = key
	var area := get_player_rect().merge(get_enemy_rect()).grow(12.0)
	area.position = (area.position * zoom).floor() / zoom # un píxel del dibujo cae en uno de la pantalla
	area.size = (area.size * zoom).ceil() / zoom
	_board_area = area
	_board = Biome.raster(_zone_svg(true, ENEMY_CHALK, ENEMY_BRACKET) + _zone_svg(false, chalk, BRACKET), area, zoom)


## Contorno de una casilla para iluminarla, con las esquinas algo suavizadas.
func cell_shape(index: int, enemy: bool = false) -> PackedVector2Array:
	return _rounded(tile_quad(index, enemy, 1.0), 5.0)


## Damero de una zona con sus escuadras. Las líneas engordan al acercarse, como todo lo pintado en un suelo.
func _zone_svg(enemy: bool, paint: Color, bracket: Color) -> String:
	var tiles := ["", ""]
	for i in rows * columns:
		@warning_ignore("integer_division")
		tiles[(i / columns + i % columns) % 2] += _path(tile_quad(i, enemy))
	var lines := ""
	var y := 0.0
	for r in rows + 1:
		var half := lerpf(0.7, 1.5, y / floor_height())
		var q := _floor_quad(0, columns, y, y, enemy)
		var end := Vector2(half if q[1].x > q[0].x else -half, 0.0) # cierra la esquina con la vertical
		var up := Vector2(0, half)
		lines += _path(PackedVector2Array([q[0] - end - up, q[1] + end - up, q[1] + end + up, q[0] - end + up]))
		if r < rows:
			y += ROW_HEIGHTS[r]
	for c in columns + 1:
		var q := _floor_quad(c, c, 0.0, floor_height(), enemy)
		lines += _path(PackedVector2Array([q[0] - Vector2(0.75, 0), q[0] + Vector2(0.75, 0), q[3] + Vector2(1.6, 0), q[3] - Vector2(1.6, 0)]))
	var ink := paint.to_html(false)
	return '<path fill="#%s" fill-opacity=".28" d="%s"/><path fill="#%s" fill-opacity=".10" d="%s"/><path fill="#%s" fill-opacity=".6" d="%s"/>%s' % [
			ink, tiles[0], ink, tiles[1], ink, lines, _corners(enemy, bracket)]


## Polígono en SVG, siempre girando en el mismo sentido: así los cruces de dos líneas no se oscurecen ni se vacían.
static func _path(points: PackedVector2Array) -> String:
	if Geometry2D.is_polygon_clockwise(points):
		points = points.duplicate()
		points.reverse()
	var out := ""
	for i in points.size():
		out += "%s%.2f %.2f" % ["L" if i else "M", points[i].x, points[i].y]
	return out + "Z"


static func _rounded(quad: PackedVector2Array, radius: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in quad.size():
		var p := quad[i]
		var a := p.move_toward(quad[i - 1], radius)
		var b := p.move_toward(quad[(i + 1) % quad.size()], radius)
		for k in 5:
			var t := k / 4.0
			out.append(a.lerp(p, t).lerp(p.lerp(b, t), t))
	return out


## Escuadras en las cuatro esquinas de la zona, tumbadas en el suelo.
func _corners(enemy: bool, color: Color) -> String:
	var q := _floor_quad(0, columns, 0.0, floor_height(), enemy, -5.0)
	var d := ""
	for i in 4:
		var along := q[i].move_toward(q[i - 1], 26.0 if i % 2 == 0 else 34.0)
		var across := q[i].move_toward(q[(i + 1) % 4], 34.0 if i % 2 == 0 else 26.0)
		d += "M%.2f %.2fL%.2f %.2fL%.2f %.2f" % [along.x, along.y, q[i].x, q[i].y, across.x, across.y]
	var out := ""
	for pass_ in [[TILE_INK, 7.0], [color, 4.0]]:
		var tint: Color = pass_[0]
		out += '<path fill="none" stroke="#%s" stroke-opacity="%.2f" stroke-width="%.1f" stroke-linecap="round" stroke-linejoin="round" d="%s"/>' % [tint.to_html(false), tint.a, pass_[1], d]
	return out
