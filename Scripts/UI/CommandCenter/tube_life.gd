extends CCLife
## Parte viva de una cápsula: va entre el soldado y el cristal.
## Superficie del líquido, burbujas y luces suaves. Medidas del lienzo de la cápsula (212 × 458).

const EMPTY := 5 # burbujas con la cápsula vacía
const OCCUPIED := 9 # con un soldado dentro
const EAGER := 9 # las que se suman con el ratón encima
const CENTER := 106.0
const HALF := 48.0 # del centro al cristal
const SURFACE := 141.0
const FLOOR := 372.5
const BOW := 6.0 # curva del borde de abajo, donde empieza el aro
const SEGMENTS := 28 # tramos de la superficie y de las franjas de luz
const DENY_TIME := 1.1

const LIGHT := Color("e0f3f7")
const TOP := Color("7fb4c4") # cara de arriba del líquido
const EDGE := Color("305a77")
const NO := Color("863a3a")

var occupied := false
## Imagen del soldado (la pone command_center.gd): flota despacio en el líquido.
var diver: Control
var _home := Vector2.ZERO

## Distinto en cada cápsula (la sala le da a cada una otro `t` de salida): nada va a la vez.
var _seed := -1.0
## Reloj propio de las burbujas: corre más deprisa con el ratón encima, sin saltos.
var _flow := 0.0
## Siguen despacio al ratón y al ocupante, para que las burbujas y la luz crezcan poco a poco.
var _energy := 0.0
var _crowd := 0.0
var _alarm := 0.0
var _last_deny := 0.0


func _live() -> void:
	var dt := get_process_delta_time()
	if _seed < 0.0:
		_seed = t + 1.0
		_crowd = 1.0 if occupied else 0.0
		if diver:
			_home = diver.position
			diver.pivot_offset = diver.size * 0.5
	if deny > _last_deny:
		_alarm = 1.0
	_last_deny = deny
	_alarm = move_toward(_alarm, 0.0, dt / DENY_TIME)
	_energy = move_toward(_energy, hover, dt * (2.0 if hover > _energy else 1.0))
	_crowd = move_toward(_crowd, 1.0 if occupied else 0.0, dt * 1.5)
	_flow += dt * (0.8 + 0.3 * _crowd + 0.7 * _energy)
	_float()
	_floor_light()
	_passing_light()
	_refusal()
	for i in OCCUPIED + EAGER:
		_bubble(i)
	_surface()


## Sube y baja, se mece y se ladea un poco. Con el ratón encima sube hacia la luz; al pulsarla, un empujón.
func _float() -> void:
	if diver == null or not occupied:
		return
	var turn := _phase() * TAU
	diver.position = _home + Vector2(1.6 * sin(t * 0.7 + turn), 5.5 * sin(t * 1.25 + turn) - 5.0 * _energy - 6.0 * sin(kick * PI))
	diver.rotation = 0.03 * sin(t * 0.9 + turn * 2.0)


## El suelo respira muy despacio y su luz sube un poco por el líquido.
func _floor_light() -> void:
	var breath := wave(0.9, _phase() * TAU)
	var power := 0.05 + 0.1 * breath + 0.06 * _crowd + 0.12 * _energy + 0.15 * kick * kick * _crowd
	_band(FLOOR, FLOOR - 110.0, Color(LIGHT, power), Color(LIGHT, 0.0))
	draw_set_transform(Vector2(CENTER, FLOOR - 3.0), 0.0, Vector2(1.0, 0.19))
	draw_circle(Vector2.ZERO, 37.0, Color(LIGHT, power * 1.3), true, -1.0, true)
	draw_circle(Vector2.ZERO, 24.0, Color(LIGHT, power * 1.6), true, -1.0, true)
	draw_set_transform(Vector2.ZERO)


## Una franja de luz sube del suelo a la superficie; nace y se apaga sin que se note el corte.
func _passing_light() -> void:
	var p := fposmod(t / 9.0 + _phase(), 1.0)
	var y := lerpf(FLOOR - 40.0, SURFACE + 50.0, p)
	var color := Color(LIGHT, sin(p * PI) * (0.1 + 0.05 * _crowd + 0.06 * _energy))
	_band(y, y - 36.0, color, Color(LIGHT, 0.0))
	_band(y, y + 36.0, color, Color(LIGHT, 0.0))


## Cápsula vacía pulsada: el líquido se tiñe un instante de rojo apagado.
func _refusal() -> void:
	if _alarm > 0.0:
		var color := Color(NO, 0.6 * _tremor())
		_band(SURFACE, FLOOR, color, color, 0.0)


## Sube deprisa y se va despacio.
func _tremor() -> float:
	return smoothstep(0.0, 0.7, _alarm) * smoothstep(1.0, 0.9, _alarm)


## Franja del ancho del cristal que pasa de un color a otro. Los cantos se curvan como el aro; `bow0` es el de `y0`.
func _band(y0: float, y1: float, c0: Color, c1: Color, bow0 := BOW) -> void:
	var points := PackedVector2Array()
	var colors := PackedColorArray()
	for i in SEGMENTS + 1:
		points.append(Vector2(_column(i), y0 + bow0 * _round(i) ** 2))
		colors.append(c0)
	for i in range(SEGMENTS, -1, -1):
		points.append(Vector2(_column(i), y1 + BOW * _round(i) ** 2))
		colors.append(c1)
	draw_polygon(points, colors)


## Las columnas se juntan hacia los bordes, para que las curvas salgan redondas.
func _column(i: int) -> float:
	return CENTER - HALF * cos(PI * i / SEGMENTS)


## 0 en los bordes del cristal, 1 en el centro.
func _round(i: int) -> float:
	return sin(PI * i / SEGMENTS)


## Superficie: un óvalo cuyo borde de delante ondula despacio.
func _surface() -> void:
	var tremor := _tremor()
	var height := 0.9 + 0.4 * _crowd + 0.6 * _energy + 1.2 * tremor
	var rim := PackedVector2Array()
	for i in SEGMENTS + 1:
		var x := _column(i)
		var swell := sin(x * 0.09 + t * 1.3 + _seed) * 0.6 + sin(x * 0.16 - t * 0.9 + _seed * 2.0) * 0.4
		swell += sin(x * 0.24 + t * 30.0) * tremor * 0.6
		rim.append(Vector2(x, SURFACE + (6.5 + swell * height) * _round(i)))
	var face := rim.duplicate()
	for i in range(SEGMENTS - 1, 0, -1):
		face.append(Vector2(_column(i), SURFACE - 6.5 * _round(i)))
	var color := TOP.lerp(NO, 0.5 * tremor)
	draw_colored_polygon(face, color)
	stroke(face.slice(SEGMENTS + 1), color, 1.2)
	stroke(rim.slice(1, SEGMENTS), Color(LIGHT, 0.7), 1.8)


## Cada burbuja sube a su velocidad, y en cada viaje cambia de carril y de tamaño.
func _bubble(i: int) -> void:
	var calm := lerpf(EMPTY, OCCUPIED, _crowd)
	var extra := maxf(_energy, _tremor()) * (EAGER + OCCUPIED - calm)
	var present := clampf(calm + extra - i, 0.0, 1.0)
	if present <= 0.0:
		return
	var trip := _flow * lerpf(0.09, 0.2, _rnd(i, 1.0)) + _rnd(i, 2.0)
	var p := fposmod(trip, 1.0)
	var id := i + 37 * int(trip)
	var melt := smoothstep(0.95, 1.0, p)
	var r := lerpf(1.7, 4.3, pow(_rnd(id, 3.0), 1.6)) * smoothstep(0.0, 0.08, p) * lerpf(0.8, 1.15, p) * present
	if r < 0.3:
		return
	# Con un soldado dentro suben por los lados y le dejan la cara libre
	var lane := _rnd(id, 4.0)
	var aside := lane * 0.34 if lane < 0.5 else 1.0 - (1.0 - lane) * 0.34
	var x := CENTER + (HALF - 6.0) * (2.0 * lerpf(lane, aside, _crowd) - 1.0)
	x += sin(p * lerpf(12.0, 22.0, _rnd(id, 5.0)) + lane * TAU) * lerpf(2.6, 1.6, _crowd)
	var at := Vector2(x, lerpf(FLOOR, SURFACE + 7.0, p))
	var a := (1.0 - melt) * smoothstep(0.3, 1.6, r)
	# Al llegar arriba se aplasta y se deshace
	draw_set_transform(at, 0.0, Vector2(1.0 + 0.9 * melt, 1.0 - 0.6 * melt))
	draw_circle(Vector2.ZERO, r, Color(LIGHT, 0.4 * a), true, -1.0, true)
	draw_circle(Vector2.ZERO, r, Color(EDGE, 0.6 * a), false, 1.1, true)
	draw_circle(Vector2(-r, -r) * 0.32, r * 0.3, Color(1, 1, 1, 0.8 * a), true, -1.0, true)
	draw_set_transform(Vector2.ZERO)


## Desfase de la cápsula, de 0 a 1: reparte las seis por todo el ciclo.
func _phase() -> float:
	return fposmod(_seed * 0.364, 1.0)


## Número fijo de 0 a 1 para cada burbuja, distinto en cada cápsula.
func _rnd(i: int, salt: float) -> float:
	return fposmod(sin(float(i) * 12.9898 + salt * 78.233 + _seed * 3.17) * 43758.547, 1.0)
