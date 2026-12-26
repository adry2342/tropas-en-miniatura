extends CCLife
## Parte viva de exit_sign.png: el muñeco que corre, la hoja de la puerta y el zumbido de la luz.

const WHITE := Color("ffffff")
const LEAF := Color("d3f6dd")
const LEAF_LINE := Color("3b7a52")
const LIGHT := Color("fff1a6")
const DOOR := Rect2(24, 36, 15, 28.4)
const PANEL := Rect2(17.5, 28.5, 165, 40.5)
const HIP_Y := 50.4
const GROUND := 64.4
## Zancada en la que se queda quieto: la del cartel de toda la vida.
const REST := PI * 0.5

## Avance de la carrera. Cada media vuelta la postura es la misma.
var _run := 0.0
var _go := 0.0
var _limb := PackedVector2Array([Vector2.ZERO, Vector2.ZERO, Vector2.ZERO])
var _quad := PackedVector2Array([Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO])
var _dim := StyleBoxFlat.new()


func _live() -> void:
	var dt := get_process_delta_time()
	_go = move_toward(_go, hover, dt * 3.5)
	if hover > 0.4:
		_run += dt * 11.0
	else:
		# Termina la zancada y se para en su postura
		var left := ceilf(_run / PI) * PI - _run
		_run += minf(left, dt * clampf(left * 7.0, 0.6, 11.0))
	if _run > TAU * 8.0:
		_run -= TAU * 8.0
	var dash := sin(PI * kick)
	_door(maxf(smoothstep(0.0, 1.0, _go) * 0.8, dash))
	_runner(57.6 - 1.5 * smoothstep(0.0, 1.0, _go) - 11.0 * dash)
	_hum()


## Hoja con bisagras a la izquierda: se abre hacia dentro y deja salir la luz.
func _door(open: float) -> void:
	draw_rect(DOOR, Color(LIGHT, minf(open * 1.6, 1.0)))
	var angle := open * 1.15
	var x := DOOR.position.x + DOOR.size.x * cos(angle)
	var tilt := 4.0 * sin(angle)
	_quad[0] = DOOR.position
	_quad[1] = Vector2(x, DOOR.position.y + tilt)
	_quad[2] = Vector2(x, DOOR.end.y - tilt * 0.7)
	_quad[3] = Vector2(DOOR.position.x, DOOR.end.y)
	draw_colored_polygon(_quad, LEAF)
	draw_line(_quad[1], _quad[2], LEAF_LINE, 1.6, true)
	draw_circle(Vector2(lerpf(DOOR.position.x, x, 0.72), 50.6), 1.7, LEAF_LINE, true, -1.0, true)


func _runner(x: float) -> void:
	var phase := REST + _run + 0.1 * sin(t * 1.7) * (1.0 - _go)
	var hip := Vector2(x, HIP_Y - 1.3 * _go * absf(cos(phase)))
	var neck := hip + _toward(deg_to_rad(180.0 - 17.0 - 4.0 * _go), 9.6)
	_leg(hip, phase)
	_leg(hip, phase + PI)
	_arm(neck, phase + PI)
	_arm(neck, phase)
	draw_line(hip, neck, WHITE, 6.4, true)
	draw_circle(hip, 3.2, WHITE, true, -1.0, true)
	draw_circle(neck, 3.2, WHITE, true, -1.0, true)
	draw_circle(neck + Vector2(-2.4, -6.6), 3.9, WHITE, true, -1.0, true)


func _leg(hip: Vector2, phase: float) -> void:
	var thigh := deg_to_rad(8.0 + 42.0 * sin(phase))
	var lift := 0.5 + 0.5 * cos(phase)
	var shin := thigh - deg_to_rad(14.0 + 82.0 * lift * lift)
	var knee := hip + _toward(thigh, 7.4)
	var foot := knee + _toward(shin, 7.6)
	foot.y = minf(foot.y, GROUND - 2.0)
	_bone(hip, knee, foot, 4.2)


func _arm(neck: Vector2, phase: float) -> void:
	var upper := deg_to_rad(-6.0 + 46.0 * sin(phase))
	var elbow := neck + _toward(upper, 5.8)
	_bone(neck, elbow, elbow + _toward(upper + deg_to_rad(78.0), 5.4), 3.2)


func _bone(a: Vector2, b: Vector2, c: Vector2, width: float) -> void:
	_limb[0] = a
	_limb[1] = b
	_limb[2] = c
	draw_polyline(_limb, WHITE, width, true)
	draw_circle(b, width * 0.5, WHITE, true, -1.0, true)
	draw_circle(c, width * 0.5, WHITE, true, -1.0, true)


## Vector de longitud `n` girado `angle` desde la vertical hacia la puerta (a la izquierda).
func _toward(angle: float, n: float) -> Vector2:
	return Vector2(-sin(angle), cos(angle)) * n


## El tubo de luz zumba y de vez en cuando da un parpadeo corto; con el ratón encima brilla limpio.
func _hum() -> void:
	var beat := fposmod(t, 6.1)
	var blink := sin(beat / 0.36 * PI) * wave(46.0) if beat < 0.36 else 0.0
	var dark := (0.035 * wave(31.0) + 0.03 * wave(2.3) + 0.2 * blink) * (1.0 - _go)
	_dim.bg_color = Color(INK, dark) if dark > 0.001 else Color(1, 1, 1, 0.0)
	_dim.set_corner_radius_all(3)
	draw_style_box(_dim, PANEL)
	if _go > 0.0:
		_dim.bg_color = Color(1, 1, 1, 0.07 * _go)
		draw_style_box(_dim, PANEL)
