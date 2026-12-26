extends CCLife
## Parte viva de specialty_terminal.png. Las medidas son las de _dev/art/base/terminal.py.
## La pantalla repasa las siete especialidades: un emblema cada vez y su punto encendido debajo.

const Art := preload("res://Scripts/UI/supply_art.gd")
const LIT := preload("res://Assets/CommandCenter/specialty_terminal_lit.png")
const NOTICE := preload("res://Assets/CommandCenter/specialty_terminal_notice.png")
const BUTTON := preload("res://Assets/CommandCenter/specialty_terminal_button.png")

const IDS: Array[String] = ["soldado", "medico", "comunicaciones", "mecanico", "infiltrado", "vigia", "saboteador"]
const SCREEN := Rect2(108, 118, 224, 150)
const EMBLEM := Vector2(220, 182)
const DISC := 54.0
const ICON := 92.0
const DOTS := Vector2(166, 253)
const DOT_GAP := 18.0
const POWER := Vector2(330, 281.5)
const NOTICE_AT := Vector2(308, 142)
const BUTTON_BASE := Vector2(346, 356)
## Segundos por emblema (en reposo y con el ratón encima) y parte de ese tiempo que dura el barrido.
const TURN := 4.0
const TURN_HOVER := 2.2
const SWEEP := 0.16
const TEAL := Color("6accbf")
const PALE := Color("c6efe7")
const DARK := Color("25696b")
const GOLD := Color("dbae58")
## Zona de teclas sobre la consola (u, v) y anchos de cada fila.
const KEYS := Rect2(0.2, 0.46, 0.535, 0.39)
const KEY_ROWS: Array[Array] = [[1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0], [1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0], [1.5, 1.5, 4.0, 1.5, 1.5]]
const KEY_LIFT := 2.5

var _last := 0.0
## Especialidad en pantalla y avance de su turno: va aparte de `t` para acelerar sin saltos.
var _index := 0
var _turn := SWEEP
var _icons: Array[Texture2D] = []
var _keys: Array[PackedVector2Array] = []


func _ready() -> void:
	super()
	_icons.resize(IDS.size())
	for r in KEY_ROWS.size():
		var at := 0.0
		for n: float in KEY_ROWS[r]:
			_keys.append(_key(r, at / 10.0, (at + n) / 10.0))
			at += n


func _live() -> void:
	_turn += (t - _last) / lerpf(TURN, TURN_HOVER, hover)
	_last = t
	if _turn >= 1.0:
		_turn = fposmod(_turn, 1.0)
		_index = (_index + 1) % IDS.size()
	if hover > 0.0:
		layer(LIT, SCREEN.position, Vector2.ZERO, 0.0, Vector2.ONE, Color(1, 1, 1, hover))
	_emblem()
	_dots()
	_glass()
	_notice()
	_keyboard()
	_button()


## Cada icono se dibuja la primera vez que se pide: el siguiente se prepara a mitad de turno, de uno en uno.
func _icon(i: int) -> Texture2D:
	if _icons[i] == null:
		_icons[i] = Art.icon(IDS[i])
	return _icons[i]


## Un barrido de izquierda a derecha cambia el emblema anterior por el nuevo.
func _emblem() -> void:
	var k := smoothstep(0.0, SWEEP, _turn)
	if k < 1.0:
		_slice(_icon(posmod(_index - 1, IDS.size())), k, 1.0)
	_slice(_icon(_index), 0.0, k)
	if k > 0.0 and k < 1.0:
		var x := lerpf(-ICON, ICON, k) * 0.5
		var half := sqrt(DISC * DISC - x * x) - 3.0
		var a := sin(k * PI)
		for band: Vector2 in [Vector2(9.0, 0.16), Vector2(2.4, 0.85)]:
			draw_line(EMBLEM + Vector2(x, -half), EMBLEM + Vector2(x, half), Color(PALE, a * band.y), band.x, true)
	elif _turn > 0.5:
		_icon((_index + 1) % IDS.size())


## Franja vertical del icono, de `from` a `to` (0-1 de su ancho).
func _slice(tex: Texture2D, from: float, to: float) -> void:
	if to <= from:
		return
	var px := tex.get_size()
	var at := EMBLEM - Vector2(ICON, ICON) * 0.5
	draw_texture_rect_region(tex, Rect2(at.x + ICON * from, at.y, ICON * (to - from), ICON),
			Rect2(px.x * from, 0, px.x * (to - from), px.y), Color(0.8, 0.86, 0.86).lerp(Color(0.92, 0.95, 0.95), hover))


func _dots() -> void:
	var k := smoothstep(0.0, SWEEP, _turn)
	for i in IDS.size():
		var on := k if i == _index else (1.0 - k if i == posmod(_index - 1, IDS.size()) else 0.0)
		var color := DARK.lerp(TEAL, 0.35 * hover).lerp(TEAL.lerp(PALE, hover), on)
		draw_circle(DOTS + Vector2(DOT_GAP * i, 0), 3.4 + 1.6 * on, color, true, -1.0, true)


## Reflejo del cristal, por encima de todo lo que se ve en la pantalla.
func _glass() -> void:
	for band: Vector2 in [Vector2(150, 40), Vector2(200, 11)]:
		var a := SCREEN.position + Vector2(band.x, 2)
		var b := Vector2(a.x - 60.0, SCREEN.end.y - 2.0)
		draw_colored_polygon(PackedVector2Array([a, a + Vector2(band.y, 0), b + Vector2(band.y, 0), b]), Color(1, 1, 1, 0.045))


## Con una especialidad lista: chapa dorada en la esquina, aro del emblema y piloto en dorado.
func _notice() -> void:
	draw_circle(POWER, 3.2, TEAL.darkened(0.25).lerp(TEAL, hover), true, -1.0, true)
	if not attention:
		return
	var beat := wave(3.5)
	draw_circle(EMBLEM, DISC, Color(GOLD, 0.65 + 0.35 * beat), false, 3.4, true)
	draw_circle(POWER, 3.2, GOLD, true, -1.0, true)
	layer(NOTICE, NOTICE_AT, Vector2(20, 20), 0.0, Vector2.ONE * (1.0 + 0.09 * beat))


## Dos teclas respiran en reposo; con el ratón encima pasa una ola suave y al pulsar se encienden todas.
func _keyboard() -> void:
	for i in 2:
		var clock := t * 0.45 + i * 0.5
		var pick := posmod(int(clock) * 7 + i * 11 + 4, _keys.size())
		_light(pick, 0.75 * sin(fposmod(clock, 1.0) * PI))
	if hover > 0.0 or kick > 0.0:
		for i in _keys.size():
			_light(i, maxf(kick * 0.7, hover * 0.55 * pow(wave(3.2, -_keys[i][0].x * 0.02), 3.0)))


func _light(i: int, power: float) -> void:
	if power < 0.02:
		return
	draw_colored_polygon(_keys[i].slice(0, 4), Color(TEAL, power))
	stroke(_keys[i], Color(TEAL, power), 1.6)


## Contorno cerrado de una tecla: fila `r`, de `a` a `b` (0-1 del ancho del teclado).
func _key(r: int, a: float, b: float) -> PackedVector2Array:
	var dv := KEYS.size.y / KEY_ROWS.size()
	var u := KEYS.position.x + KEYS.size.x * a + 0.0065
	var u2 := KEYS.position.x + KEYS.size.x * b - 0.0065
	var v := KEYS.position.y + dv * (r + 0.1)
	var v2 := KEYS.position.y + dv * (r + 0.8)
	return PackedVector2Array([_top(u, v), _top(u2, v), _top(u2, v2), _top(u, v2), _top(u, v)])


## Punto de la cara de arriba de la consola (u de lado a lado, v del fondo al borde).
func _top(u: float, v: float) -> Vector2:
	return Vector2(lerpf(51.0 + 9.0 * v, 376.0 + 22.0 * v, u), 318.0 + 56.0 * v - KEY_LIFT)


## El botón rojo baja de golpe al pulsar y sube despacio.
func _button() -> void:
	var p := 1.0 - kick
	var down := smoothstep(0.0, 0.12, p) * smoothstep(1.0, 0.4, p)
	layer(BUTTON, BUTTON_BASE, Vector2(18, 24), 0.0, Vector2(1.0 + 0.04 * down, 1.0 - 0.42 * down))
