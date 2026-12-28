extends CCLife
## Mesa táctica: el plan de batalla se mueve sobre el mapa. Con el ratón encima, el ataque avanza y el haz se aviva.

const ALLY := preload("res://Assets/CommandCenter/war_table_ally.png")
const ENEMY := preload("res://Assets/CommandCenter/war_table_enemy.png")
const STAR := preload("res://Assets/CommandCenter/war_table_star.png")
const TARGET := preload("res://Assets/CommandCenter/war_table_target.png")
const BLUE := Color("86b4d8")
const RED := Color("d8735f")
const TEAL := Color("8fd6ca")
## Posiciones en el mapa (0-1 de izquierda a derecha y del fondo al frente).
const ALLIES: Array[Vector2] = [Vector2(0.13, 0.62), Vector2(0.24, 0.52), Vector2(0.29, 0.70), Vector2(0.10, 0.86), Vector2(0.27, 0.90)]
const ENEMIES: Array[Vector2] = [Vector2(0.72, 0.13), Vector2(0.90, 0.15), Vector2(0.80, 0.28), Vector2(0.69, 0.40), Vector2(0.89, 0.43)]

var _north := PackedVector2Array()
var _south := PackedVector2Array()
var _raid := PackedVector2Array()
## Avance del cerco y de los destellos. Se acumulan: su velocidad cambia con el ratón y así no dan saltos.
var _orbit := 0.0
var _run := 0.0


func _ready() -> void:
	super()
	_north = _curve(Vector2(0.32, 0.66), Vector2(0.44, 0.34), Vector2(0.655, 0.27))
	_south = _curve(Vector2(0.34, 0.92), Vector2(0.62, 0.95), Vector2(0.78, 0.55))
	_raid = _curve(Vector2(0.86, 0.05), Vector2(0.74, -0.01), Vector2(0.60, 0.09))


func _process(delta: float) -> void:
	super(delta)
	_orbit = fposmod(_orbit + delta * (0.25 + 0.5 * hover), TAU)
	_run = fposmod(_run + delta * (0.35 + 0.55 * hover), 1.0)


## El marcador rojo asoma por encima del tablero.
func silhouette() -> Array[Rect2]:
	return [Rect2(_at(Vector2(0.80, 0.20)) - Vector2(17, 91), Vector2(34, 91))]


## Punto de la pantalla en perspectiva; las mismas esquinas que _dev/art/base/mesa.py.
func _at(p: Vector2) -> Vector2:
	var left := lerpf(108.0, 72.0, p.y)
	return Vector2(left + (lerpf(715.0, 751.0, p.y) - left) * p.x, lerpf(98.0, 290.0, p.y))


func _curve(a: Vector2, b: Vector2, c: Vector2) -> PackedVector2Array:
	var line := PackedVector2Array()
	for i in 41:
		var k := i / 40.0
		line.append(_at(a.lerp(b, k).lerp(b.lerp(c, k), k)))
	return line


## La placa sigue al tablero al pulsarlo y se ilumina con el foco o el ratón.
func _combat_plate() -> void:
	var face := Color("e6b458").lerp(Color("ffe296"), hover)
	draw_rect(Rect2(326, 321, 175, 29), face)
	draw_rect(Rect2(326, 321, 175, 8), face.lightened(0.32))
	var arrow := Vector2(342 + 3 * hover, 337)
	draw_colored_polygon(PackedVector2Array([arrow + Vector2(-7, -10), arrow + Vector2(9, 0), arrow + Vector2(-7, 10)]), INK)
	var font := ThemeDB.fallback_font
	var baseline := Vector2(356, 346)
	draw_string_outline(font, baseline, "COMBATE", HORIZONTAL_ALIGNMENT_CENTER, 138, 24, 4, INK)
	draw_string(font, baseline, "COMBATE", HORIZONTAL_ALIGNMENT_CENTER, 138, 24, INK)


func _live() -> void:
	_combat_plate()
	_beam()
	_sweep()
	_ring()
	_arrow(_north, BLUE, 0.0)
	_arrow(_south, BLUE, 0.5)
	_arrow(_raid, RED, 0.25)
	for i in ENEMIES.size():
		_unit(ENEMY, ENEMIES[i], 2.6, i * 1.3)
	for i in ALLIES.size():
		_unit(ALLY, ALLIES[i], 2.1, i * 0.9)
	var lift := 5.0 * hover + 8.0 * kick
	_pin(STAR, Vector2(0.17, 0.40), lift + 3.0 * wave(2.0))
	_pin(TARGET, Vector2(0.80, 0.20), lift + 3.0 * wave(2.0, 2.0))


## Haz que sale del fondo del tablero.
func _beam() -> void:
	var power := 0.24 + 0.08 * wave(1.4) + 0.32 * hover + 0.2 * kick
	var high := 34.0 + 22.0 * hover
	var clear := Color(TEAL, 0.0)
	draw_polygon(PackedVector2Array([Vector2(110, 96), Vector2(713, 96), Vector2(713 + high * 0.5, 96 - high), Vector2(110 - high * 0.5, 96 - high)]),
			PackedColorArray([Color(TEAL, power), Color(TEAL, power), clear, clear]))


## Barrido de radar de izquierda a derecha.
func _sweep() -> void:
	var u := fposmod(t * 0.16, 1.25) - 0.12
	var a := clampf(u - 0.13, 0.0, 1.0)
	var b := clampf(u, 0.0, 1.0)
	if b <= a:
		return
	var clear := Color(TEAL, 0.0)
	var lit := Color(TEAL, 0.24 + 0.14 * hover)
	draw_polygon(PackedVector2Array([_at(Vector2(a, 0)), _at(Vector2(b, 0)), _at(Vector2(b, 1)), _at(Vector2(a, 1))]), PackedColorArray([clear, lit, lit, clear]))
	if u < 1.0:
		stroke(PackedVector2Array([_at(Vector2(b, 0.01)), _at(Vector2(b, 0.99))]), Color(TEAL, 0.75), 2.4)


## Cerco a trazos alrededor del enemigo.
func _ring() -> void:
	for i in 14:
		var arc := PackedVector2Array()
		for k in 5:
			var ang := (i + k * 0.14) * TAU / 14.0 + _orbit
			arc.append(_at(Vector2(0.80, 0.27) + Vector2(cos(ang) * 0.145, sin(ang) * 0.27)))
		stroke(arc, Color(RED, 0.8), 3.2)


## Flecha del plan: trazo con contorno y destellos que corren hacia la punta.
func _arrow(line: PackedVector2Array, color: Color, phase: float) -> void:
	var tip := line[-1]
	var dir := (tip - line[-4]).normalized()
	var side := dir.orthogonal()
	var head := PackedVector2Array([tip + dir * 13.0, tip - dir * 13.0 + side * 13.0, tip - dir * 7.0, tip - dir * 13.0 - side * 13.0])
	var closed := head.duplicate()
	closed.append(head[0])
	var shaft := line.slice(0, 39)
	draw_circle(line[0], 6.0, INK, true, -1.0, true)
	stroke(shaft, INK, 12.0)
	stroke(closed, INK, 7.0)
	draw_circle(line[0], 3.2, color, true, -1.0, true)
	stroke(shaft, color, 6.4)
	draw_colored_polygon(head, color)
	stroke(closed, color, 1.5)
	var run := fposmod(_run + phase, 1.0)
	for n in 3:
		var at_i := int(fposmod(run + n / 3.0, 1.0) * 34.0)
		stroke(line.slice(at_i, at_i + 4), Color(1, 1, 1, 0.55 + 0.4 * hover), 3.0)


func _unit(tex: Texture2D, spot: Vector2, speed: float, phase: float) -> void:
	var up := (1.2 + 3.2 * hover) * wave(speed, phase)
	var center := tex.get_size() / TEXTURE_SCALE * 0.5
	var at := _at(spot)
	draw_set_transform(at + Vector2(2, 9), 0.0, Vector2(1.0, 0.45))
	draw_circle(Vector2.ZERO, 22.0, Color(0.02, 0.12, 0.16, 0.4), true, -1.0, true)
	layer(tex, at - Vector2(0, up), center, 0.0, Vector2.ONE * (0.86 + 0.14 * spot.y))


func _pin(tex: Texture2D, spot: Vector2, up: float) -> void:
	layer(tex, _at(spot) - Vector2(0, up), Vector2(20, 91))
