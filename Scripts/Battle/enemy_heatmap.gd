class_name EnemyHeatmap
extends Node2D
## Radar de planificación del Radioperador, pintado sobre las losas del bando enemigo.
## - Cada losa se calienta según lo cerca que cree tener a un enemigo. El error depende del nivel y se
##   sortea una sola vez: mirar más rato no da más información.
## - Los rangos de su especialidad añaden datos ciertos: I cuántos hay en cada franja, II en qué casilla
##   están, III qué arma y oficio llevan, IV nombre, nivel y vida.
const PERIOD := 2.6
const LINE := 12.0                     ## Alto de cada línea de la ficha
const COLD := Color(1.0, 0.84, 0.36)
const HOT := Color(0.98, 0.24, 0.16)
const SWEEP := Color(0.62, 1.0, 0.78)
const NOISE := [1.15, 0.7, 0.35]       ## Error en casillas: niveles 1-6, 7-8 y 9-10
const SPREAD := [1.25, 0.95, 0.7]      ## Tamaño de la mancha en casillas

var _grid: DeploymentGrid
var _enemies: Array = []
var _cells: Array[int] = []            ## Casilla de cada enemigo
var _ghosts: Array[Vector2] = []       ## Dónde cree el radar que está (columna, fila)
var _heat: Array[float] = []
var _elite := false
var _level := -1
var _rank := 0
var _phase := 0.0
var _seed := 0


func _ready() -> void:
	z_index = -1
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_seed = randi()
	set_process(false)
	var bus := get_node_or_null("/root/EventBus")
	if bus:
		bus.battle_fight_started.connect(dissolve)


func build(grid: DeploymentGrid, enemies: Array, elite := false) -> void:
	_grid = grid
	_enemies = enemies
	_elite = elite
	_cells.clear()
	for e in enemies:
		_cells.append(DeploymentGrid.index_of(grid.enemy_cells, e.global_position))
	_measure()


func set_radio_level(level: int, rank := 0) -> void:
	if _level == level and _rank == rank:
		return
	var was_off := _level <= 0
	_level = level
	_rank = rank
	visible = level > 0
	set_process(visible)
	if was_off and visible and is_inside_tree():
		Audio.sfx(&"radar_ping")
	_measure()


func _tier() -> int:
	return 0 if _level < 7 else (1 if _level < 9 else 2)


## Calor de cada losa a partir de la posición aproximada de cada enemigo.
func _measure() -> void:
	if _grid == null:
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = _seed
	_ghosts.clear()
	for cell in _cells:
		var error: Vector2 = Vector2(rng.randfn(), rng.randfn()) * (0.0 if _rank >= 2 else NOISE[_tier()])
		@warning_ignore("integer_division")
		var at: Vector2 = Vector2(cell % _grid.columns, cell / _grid.columns) + error
		_ghosts.append(at.clamp(Vector2(-0.4, -0.4), Vector2(_grid.columns - 0.6, _grid.rows - 0.6)))
	_heat.clear()
	var s: float = 0.55 if _rank >= 2 else SPREAD[_tier()]
	for i in _grid.enemy_cells.size():
		var h := 0.0
		for g in _ghosts:
			@warning_ignore("integer_division")
			h += exp(-Vector2(i % _grid.columns, i / _grid.columns).distance_squared_to(g) / (2.0 * s * s))
		_heat.append(1.0 - exp(-1.25 * h))
	queue_redraw()


func _process(delta: float) -> void:
	var before := _phase
	_phase = fposmod(_phase + delta / PERIOD, 1.0)
	if _phase < before:
		Audio.sfx(&"radar_ping")
	queue_redraw()


func _draw() -> void:
	if _level <= 0 or _grid == null:
		return
	# El barrido va del frente a su retaguardia: cada columna brilla al pasar.
	var front := _phase * (_grid.columns + 1.6) - 0.8
	for i in _heat.size():
		var lag := front - (_grid.columns - 1 - i % _grid.columns) - 0.5
		var flash := exp(-maxf(lag, 0.0) * 1.7) if lag > 0.0 else 0.0
		var h := _heat[i]
		var shape := _grid.tile_quad(i, true)
		draw_colored_polygon(shape, Color(COLD.lerp(HOT, smoothstep(0.25, 0.85, h)), smoothstep(0.06, 0.8, h) * (0.48 + 0.16 * flash)))
		if flash > 0.02:
			draw_colored_polygon(shape, Color(SWEEP, 0.13 * flash))
	_sweep(front)
	if _rank >= 1:
		_counts()
	if _rank >= 2:
		for i in _cells.size():
			if _cells[i] >= 0 and is_instance_valid(_enemies[i]):
				_contact(_cells[i], _enemies[i])


## Línea del barrido, tumbada en el suelo como las casillas.
func _sweep(front: float) -> void:
	if front < 0.0 or front > _grid.columns:
		return
	var c := _grid.columns - front
	var q := _grid._floor_quad(c, c, 0.0, DeploymentGrid.floor_height(), true)
	draw_line(q[0], q[3], Color(SWEEP, 0.25), 9.0, true)
	draw_line(q[0], q[3], Color(SWEEP, 0.85), 2.5, true)


## Rango I: cuántos hay al fondo, en el centro y cerca (por filas).
func _counts() -> void:
	var sums := [0, 0, 0]
	for cell in _cells:
		if cell >= 0:
			@warning_ignore("integer_division")
			sums[[0, 0, 1, 2, 2][cell / _grid.columns]] += 1
	var font := UiKit.face()
	var y := 0.0
	for band in 3:
		var rows: Array = [[0, 1], [2], [3, 4]][band]
		var h := 0.0
		for r: int in rows:
			h += DeploymentGrid.ROW_HEIGHTS[r]
		var q := _grid._floor_quad(-0.22, 0, y + h * 0.5, y + h * 0.5, true)
		y += h
		q[0].x = minf(q[0].x, DeploymentGrid.FIELD.x - 18.0) # en 16:9 la fila cercana llega al borde
		draw_circle(q[0], 15.0, UiKit.INK, true, -1.0, true)
		draw_circle(q[0], 13.0, HOT if sums[band] > 0 else Color(0.32, 0.36, 0.42), true, -1.0, true)
		draw_string(font, q[0] + Vector2(-13, 6), str(sums[band]), HORIZONTAL_ALIGNMENT_CENTER, 26, 17, Color.WHITE)


## Rangos II a IV: ficha sobre la casilla exacta.
func _contact(cell: int, enemy: Node) -> void:
	var card: TroopCard = enemy.card
	var shape := _grid.cell_shape(cell, true)
	shape.append(shape[0])
	draw_polyline(shape, Color(1.0, 0.94, 0.8), 3.0, true)
	var at := _grid.enemy_cells[cell] + Vector2(0, DeploymentGrid.FOOT_OFFSET)
	var weapon := card.get_weapon()
	if _rank < 3 or weapon == null:
		_figure(at + Vector2(0, 8), card.is_boss)
		return
	var tag := card.get_specialty_name() if card.specialty else "Recluta"
	if card.is_boss:
		tag = "JEFE"
	elif _elite:
		tag += " ★"
	var lines := [tag]
	if _rank >= 4:
		lines += [card.unit_name, "Nv. %d · %d PV" % [card.level, roundi(enemy.get_max_health())]]
	# El texto cabe siempre en la casilla; en las del fondo, que son bajas, el arma asoma un poco por arriba.
	@warning_ignore("integer_division")
	var height: float = DeploymentGrid.ROW_HEIGHTS[cell / _grid.columns]
	var room := height + 2.0 - lines.size() * LINE
	var icon := weapon.get_icon()
	var dims := Vector2.ZERO
	if icon:
		dims = icon.get_size() * minf(52.0 / icon.get_width(), room / icon.get_height())
	var block := dims.y + lines.size() * LINE
	var y := minf(at.y - block * 0.5, at.y + height * 0.5 - 6.0 - block)
	if icon:
		draw_texture_rect(icon, Rect2(Vector2(at.x - dims.x * 0.5, y), dims), false)
	for i in lines.size():
		_text(Vector2(at.x, y + dims.y + LINE * (i + 0.85)), lines[i], 12 if i == 0 else 11, Color(1.0, 0.95, 0.82) if i == 0 else Color(1.0, 0.8, 0.66))


func _text(at: Vector2, text: String, size: int, color: Color) -> void:
	var font := UiKit.face()
	size = UiKit.min_font(size)
	draw_string_outline(font, at - Vector2(90, 0), text, HORIZONTAL_ALIGNMENT_CENTER, 180, size, 5, UiKit.INK)
	draw_string(font, at - Vector2(90, 0), text, HORIZONTAL_ALIGNMENT_CENTER, 180, size, color)


## Silueta de soldado de plástico.
func _figure(foot: Vector2, boss: bool) -> void:
	var k := 1.35 if boss else 1.0
	for pass_ in 2:
		var grow := 2.5 if pass_ == 0 else 0.0
		var color := UiKit.INK if pass_ == 0 else Color(1.0, 0.88, 0.76)
		draw_circle(foot + Vector2(0, -38) * k, 9.0 * k + grow, color, true, -1.0, true)
		draw_line(foot + Vector2(0, -26) * k, foot + Vector2(0, -10) * k, color, 15.0 * k + grow * 2.0, true)
		draw_line(foot + Vector2(-4, -10) * k, foot + Vector2(-5, 0) * k, color, 6.0 * k + grow * 2.0, true)
		draw_line(foot + Vector2(4, -10) * k, foot + Vector2(5, 0) * k, color, 6.0 * k + grow * 2.0, true)


func dissolve() -> void:
	set_process(false)
	var tween := create_tween()
	tween.tween_property(self, "modulate:a", 0.0, 0.35)
	tween.tween_callback(queue_free)
