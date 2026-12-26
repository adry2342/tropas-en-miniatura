extends CCLife
## Parte viva de radio_station.png: frecuencia del visor, mando de sintonía, aguja, onda del osciloscopio y antena.
## Cada pocos segundos alguien busca otra emisora: los números corren, el mando gira y la señal se agita hasta calmarse.

const STEEL := Color("a9bfc6")
const CREAM := Color("fbeccb")
const DIGIT := Color("e6ac4a")
const TRACE := Color("6accbf")
## Banda militar de la RT-524, en canales de 25 kHz: de 30.000 a 87.975.
const CHANNELS := 2320
const FIRST_CHANNEL := 690 # 47.250
## Salto mínimo entre emisoras, para que se vea moverse el mando.
const MIN_JUMP := 240
const TUNE_TIME := 1.5
## Veces por segundo que cambian los números mientras corren: más deprisa no se leerían.
const READOUT_RATE := 14.0
const REST_MIN := 3.5 # con lo que tarda en sintonizar, un cambio cada 5-9 s
const REST_MAX := 7.5
## Con el ratón encima, la espera corre tantas veces más deprisa.
const HOVER_HASTE := 3.0
## Cifras de siete trazos (a b c d e f g): el hueco es fijo y el número no baila.
const DIGIT_X: Array[float] = [74.0, 91.0, 118.0, 135.0, 152.0]
const DIGIT_Y := 187.0
const DIGIT_SIZE := Vector2(12, 20)
const DIGIT_SLANT := 0.1
const POINT := Vector2(110.7, 206.2)
const SEGMENTS: Array[int] = [0x3f, 0x06, 0x5b, 0x4f, 0x66, 0x6d, 0x7d, 0x07, 0x7f, 0x6f]
const DIAL := Vector2(91, 236.5)
const DIAL_R := 16.0
const DIAL_TURN := 0.0042 # radianes por canal
const VOLUME := Vector2(193, 244)
const METER := Vector2(145, 250)
const NEEDLE := 21.0
## Hueco de la pantalla por donde corre la onda.
const SCREEN := Rect2(309, 173, 54, 40)
const WAVE_STEPS := 72
## Pie y punta de la antena en reposo.
const MAST := Vector2(92, 145)
const TIP := Vector2(74, 30)
const MAST_STEPS := 12

var _mast := PackedVector2Array()
var _trace := PackedVector2Array()
var _bars := PackedVector2Array()
## Canal por el que va el mando (con decimales mientras gira), de dónde sale y adónde va.
var _channel := float(FIRST_CHANNEL)
var _from := FIRST_CHANNEL
var _to := FIRST_CHANNEL
## Canal que enseña el visor.
var _shown := FIRST_CHANNEL
## De 0 a 1 mientras sintoniza; 1 = quieto.
var _tuning := 1.0
var _rest := randf_range(2.5, 5.0)
## Agitación de la aguja y la onda, de 0 a 1.
var _stir := 0.0
## Fuerza de la emisora sintonizada, de 0 a 1.
var _signal := 0.6
var _last_kick := 0.0


func _ready() -> void:
	super()
	_mast.resize(MAST_STEPS + 1)
	_trace.resize(WAVE_STEPS + 1)


func _process(delta: float) -> void:
	super(delta)
	if kick > _last_kick:
		tune()
	_last_kick = kick
	if _tuning < 1.0:
		_turn(delta)
	else:
		_rest -= delta * lerpf(1.0, HOVER_HASTE, hover)
		if _rest <= 0.0:
			tune()
	var busy := _tuning < 0.8
	_stir = lerpf(_stir, 1.0 if busy else 0.0, 1.0 - exp(-delta * (12.0 if busy else 3.5)))
	_signal = lerpf(_signal, 0.35 + 0.5 * fposmod(_to * 0.381966, 1.0), 1.0 - exp(-delta * 4.0))


## La antena se dibuja aquí, no en la imagen fija.
func silhouette() -> Array[Rect2]:
	var parts: Array[Rect2] = []
	for i in MAST_STEPS + 1:
		parts.append(Rect2(MAST.lerp(TIP, float(i) / MAST_STEPS) - Vector2(8, 8), Vector2(16, 16)))
	return parts


## Busca otra emisora al azar, lejos de la actual.
func tune() -> void:
	_from = roundi(_channel)
	_to = posmod(_from + randi_range(MIN_JUMP, CHANNELS - MIN_JUMP), CHANNELS)
	_tuning = 0.0
	_rest = randf_range(REST_MIN, REST_MAX)


## El mando se pasa un poco de largo y vuelve, como al buscar a mano.
func _turn(delta: float) -> void:
	var before := floori(_tuning * TUNE_TIME * READOUT_RATE)
	_tuning = minf(_tuning + delta / TUNE_TIME, 1.0)
	var overshoot := 0.05 * sin(PI * smoothstep(0.55, 1.0, _tuning))
	_channel = clampf(lerpf(_from, _to, smoothstep(0.0, 0.75, _tuning) + overshoot), 0.0, CHANNELS - 1.0)
	if _tuning >= 1.0:
		_shown = _to
	elif floori(_tuning * TUNE_TIME * READOUT_RATE) != before:
		_shown = roundi(_channel)


func _live() -> void:
	_readout()
	_knobs()
	_meter()
	_scope()
	_antenna()


func _readout() -> void:
	var khz := 30000 + _shown * 25
	_bars.clear()
	for i in DIGIT_X.size():
		_digit(Vector2(DIGIT_X[i], DIGIT_Y), SEGMENTS[khz / int(pow(10, 4 - i)) % 10])
	draw_multiline(_bars, Color(DIGIT, 0.16), 6.0, true)
	draw_multiline(_bars, DIGIT, 2.9, true)
	draw_circle(POINT, 1.9, DIGIT, true, -1.0, true)


## Añade a `_bars` los trazos encendidos de una cifra. Mismas medidas que `segments()` en radio.py.
func _digit(at: Vector2, lit: int) -> void:
	var w := DIGIT_SIZE.x
	var h := DIGIT_SIZE.y
	var m := h * 0.5
	var g := 1.7
	var ends: Array[Vector2] = [
		Vector2(g, 0), Vector2(w - g, 0), Vector2(w, g), Vector2(w, m - g), Vector2(w, m + g), Vector2(w, h - g),
		Vector2(g, h), Vector2(w - g, h), Vector2(0, m + g), Vector2(0, h - g), Vector2(0, g), Vector2(0, m - g),
		Vector2(g, m), Vector2(w - g, m)]
	for i in ends.size():
		if lit >> (i / 2) & 1:
			_bars.append(at + ends[i] + Vector2((h - ends[i].y) * DIGIT_SLANT, 0))


func _knobs() -> void:
	var angle := (_channel - FIRST_CHANNEL) * DIAL_TURN
	for i in 10:
		var notch := Vector2.UP.rotated(angle + TAU * (i + 0.5) / 10.0)
		draw_line(DIAL + notch * DIAL_R * 0.76, DIAL + notch * DIAL_R * 0.9, Color("6b829e"), 1.8, true)
	var dir := Vector2.UP.rotated(angle)
	draw_line(DIAL + dir * DIAL_R * 0.25, DIAL + dir * DIAL_R * 0.84, CREAM, 2.8, true)
	dir = Vector2.UP.rotated(-0.6 + 0.5 * hover)
	draw_line(VOLUME + dir * 1.5, VOLUME + dir * 6.6, CREAM, 2.2, true)


## En reposo marca la fuerza de la emisora; al sintonizar cae y busca.
func _meter() -> void:
	var calm := lerpf(-0.8, 0.8, _signal) + 0.03 * sin(t * 2.3) + 0.02 * sin(t * 5.1 + 1.0)
	var search := -0.25 + 0.4 * sin(t * 11.0) + 0.2 * sin(t * 18.7 + 1.0)
	draw_line(METER, METER + Vector2.UP.rotated(lerpf(calm, search, _stir)) * NEEDLE, INK, 2.2, true)
	draw_circle(METER, 3.2, INK, true, -1.0, true)


func _scope() -> void:
	for i in WAVE_STEPS + 1:
		var u := float(i) / WAVE_STEPS
		var calm := sin(u * 15.0 - t * 2.6) * (4.0 + 6.0 * _signal) * (0.75 + 0.25 * sin(u * 5.0 + t * 0.9))
		var noise := sin(u * 34.0 - t * 23.0) * 9.0 + sin(u * 53.0 + t * 31.0) * 5.0
		_trace[i] = SCREEN.position + Vector2(u * SCREEN.size.x, SCREEN.size.y * 0.5 + lerpf(calm, noise, _stir) * sin(u * PI))
	stroke(_trace, Color(TRACE, 0.2), 5.5)
	stroke(_trace, TRACE, 2.3)


## La varilla se dobla desde el pie: cuanto más arriba, más se aparta.
func _antenna() -> void:
	var twang := sin((1.0 - kick) * 24.0) * 7.0 * kick
	var bend := 1.2 * sin(t * 1.4) + 1.6 * _stir * sin(t * 13.0) + twang
	var side := (TIP - MAST).orthogonal().normalized()
	for i in MAST_STEPS + 1:
		var u := float(i) / MAST_STEPS
		_mast[i] = MAST.lerp(TIP, u) + side * bend * u * u
	stroke(_mast, INK, 7.0)
	stroke(_mast, STEEL, 2.6)
	draw_line(MAST, _mast[2], INK, 11.0, true)
	draw_line(MAST, _mast[2], Color("516c7c"), 5.5, true)
	var tip := _mast[MAST_STEPS]
	draw_circle(tip, 6.5, INK, true, -1.0, true)
	draw_circle(tip, 4.0, Color("a4463e"), true, -1.0, true)
	draw_circle(tip - Vector2(1.2, 1.4), 1.2, Color("eb9f8b"), true, -1.0, true)
