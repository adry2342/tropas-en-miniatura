class_name DeploymentGrid
extends Node2D
## Cuadrícula de despliegue de la fase de planificación, dibujada en el suelo en perspectiva.
##  - Zona del jugador a la izquierda y zona enemiga ESPEJO a la derecha (mismas filas y columnas).
##  - El campo mide siempre FIELD (1152 × 648) y va centrado: en ventanas más altas o más anchas sobra
##    decorado, pero las distancias, los alcances y el espacio para moverse son los mismos.
##  - Las filas lejanas (arriba) son más bajas y se estrechan hacia el centro. Las reglas siguen siendo
##    planas: solo cambia dónde está cada casilla.
##  - Una casilla es un trozo de suelo; `grid_cells` guarda el CENTRO DEL CUERPO de quien la pisa, que
##    queda `FOOT_OFFSET` por encima del centro de su losa.
##  - Las casillas se ordenan por filas (índice = fila * columns + columna). La columna 0 es la
##    retaguardia; la última columna es el frente (la más cercana a la tierra de nadie).
##  - Si cambia el tamaño de la ventana durante la planificación se recalcula y emite
##    `layout_changed` para que la batalla recoloque tropas, enemigos y mapa de calor.

signal layout_changed(old_cells: Array[Vector2], old_enemy_cells: Array[Vector2])

const FIELD := Vector2(1152, 648)
## Alto de una tropa normal en px lógicos. Es solo dibujo: colisión, alcances y velocidad no dependen de él.
const FIGURE_HEIGHT := 100.0
## Del centro del cuerpo al centro de la losa que pisa.
const FOOT_OFFSET := 40.0
## Alto de cada fila en el suelo, de la más lejana a la más cercana.
const ROW_HEIGHTS := [62.0, 67.0, 73.0, 80.0, 86.0]
const FLOOR_TOP := 206.0          ## Borde lejano de la primera fila
const FAR_SCALE := 0.87           ## Cuánto se estrecha el campo en el borde lejano
const COLUMN_WIDTH := 112.0       ## Ancho de una casilla en el borde cercano
const CENTER_GAP := 224.0         ## Tierra de nadie en el borde cercano (ahí van los botones)

@export var columns: int = 4
@export var rows: int = 5

# ---------------------------------------------------------------- paleta
const TILE_FRONT := Color(1.0, 0.80, 0.36)
const TILE_INK := Color(0.10, 0.09, 0.17, 0.30)
const BRACKET := Color(1.0, 0.85, 0.42, 0.95)
const HOVER_FREE := Color(0.55, 0.95, 0.4, 0.5)
const HOVER_FREE_EDGE := Color(0.84, 1.0, 0.66, 1.0)
const HOVER_SWAP := Color(1.0, 0.68, 0.22, 0.5)
const HOVER_SWAP_EDGE := Color(1.0, 0.84, 0.48, 1.0)
const ENEMY_TILE := Color(0.72, 0.16, 0.14, 0.13)
const ENEMY_EDGE := Color(1.0, 0.62, 0.54, 0.4)
const ENEMY_BRACKET := Color(1.0, 0.45, 0.37, 0.95)

## Color de la tiza. Lo elige el mapa para que se lea sobre su suelo.
var chalk := Color(1.0, 0.97, 0.84):
	set(value):
		chalk = value
		queue_redraw()
var cell_size: Vector2 = Vector2(80, 80)
var grid_cells: Array[Vector2] = []       ## Centros de las casillas del jugador (globales)
var enemy_cells: Array[Vector2] = []      ## Centros de las casillas enemigas (espejo horizontal)

var _screen_size: Vector2 = Vector2.ZERO
var _hover_index: int = -1
var _hover_swap: bool = false
var _fading: bool = false


func _ready() -> void:
	add_to_group("deployment_grid")
	z_index = -2 # Por debajo del mapa de calor (-1), las tropas y los textos
	_generate_grid_positions()
	get_viewport().size_changed.connect(_on_viewport_resized)

	var bus = get_node_or_null("/root/EventBus")
	if bus:
		bus.battle_fight_started.connect(_on_battle_fight_started)


func _on_battle_fight_started() -> void:
	# Se desvanece en vez de desaparecer de golpe
	_fading = true
	_hover_index = -1
	var t := create_tween()
	t.tween_property(self, "modulate:a", 0.0, 0.35)
	t.tween_callback(hide)


# ================================================================ distribución

func _generate_grid_positions() -> void:
	_screen_size = get_viewport_rect().size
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


func _on_viewport_resized() -> void:
	if not is_visible_in_tree() or _fading:
		return
	if get_viewport_rect().size.is_equal_approx(_screen_size):
		return
	var old_cells: Array[Vector2] = grid_cells.duplicate()
	var old_enemy: Array[Vector2] = enemy_cells.duplicate()
	_generate_grid_positions()
	layout_changed.emit(old_cells, old_enemy)


## Origen del campo de 1152 × 648 dentro de la ventana.
static func field_origin(screen: Vector2) -> Vector2:
	return ((screen - FIELD) * 0.5).round()


## Alto total del suelo jugable.
static func floor_height() -> float:
	var h := 0.0
	for r in ROW_HEIGHTS:
		h += r
	return h


## Estrechamiento horizontal a la altura `y` del suelo (medida desde el borde lejano).
static func depth_scale(y: float) -> float:
	return lerpf(FAR_SCALE, 1.0, clampf(y / floor_height(), 0.0, 1.0))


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
		out.append(field_origin(_screen_size) + Vector2(FIELD.x * 0.5, FLOOR_TOP) + p)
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
static func field_rect_for(screen: Vector2) -> Rect2:
	var o := field_origin(screen)
	return Rect2(o.x + 24.0, o.y + FLOOR_TOP + 14.0 - FOOT_OFFSET, FIELD.x - 48.0, floor_height() - 22.0)


func get_field_rect() -> Rect2:
	return field_rect_for(_screen_size)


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
	for i in rows * columns:
		_tile(tile_quad(i, true, 4.0), ENEMY_TILE, ENEMY_EDGE, 1.5)
	_corners(true, ENEMY_BRACKET)
	for i in rows * columns:
		@warning_ignore("integer_division")
		var odd := (i / columns + i % columns) % 2 == 1
		var fill := Color(TILE_FRONT, 0.24) if i % columns == columns - 1 else Color(chalk, 0.13 if odd else 0.22)
		_tile(tile_quad(i, false, 4.0), fill, Color(chalk, 0.7), 2.0)
	_corners(false, BRACKET)
	if _hover_index >= 0 and _hover_index < grid_cells.size():
		_tile(tile_quad(_hover_index, false, 3.0), HOVER_SWAP if _hover_swap else HOVER_FREE,
				HOVER_SWAP_EDGE if _hover_swap else HOVER_FREE_EDGE, 3.5)


## Losa marcada con tiza: relleno suave, contorno oscuro debajo y trazo claro encima, con esquinas redondas.
func _tile(quad: PackedVector2Array, fill: Color, edge: Color, width: float) -> void:
	var shape := _rounded(quad, 9.0)
	draw_colored_polygon(shape, fill)
	shape.append(shape[0])
	draw_polyline(shape, TILE_INK, width + 2.5, true)
	draw_polyline(shape, edge, width, true)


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
func _corners(enemy: bool, color: Color) -> void:
	var q := _floor_quad(0, columns, 0.0, floor_height(), enemy, -5.0)
	for i in 4:
		var along := q[i].move_toward(q[i - 1], 26.0 if i % 2 == 0 else 34.0)
		var across := q[i].move_toward(q[(i + 1) % 4], 34.0 if i % 2 == 0 else 26.0)
		var line := PackedVector2Array([along, q[i], across])
		draw_polyline(line, TILE_INK, 7.0, true)
		draw_polyline(line, color, 4.0, true)
