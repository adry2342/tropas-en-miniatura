extends Biome
## Cámara de contención: un bicho achuchable en su tanque y una pinza robot que le trae la merienda.
## Primera ronda: una burbuja le hace cosquillas en el hocico, estornuda y saltan todas las agujas.
## Segunda: turno de noche con otra mezcla o el bicho se ha escapado y juega al escondite con la pinza.
## El cristal queda por delante del espécimen.

const ACT := 24.0     ## Cada cuánto se repite la historia
const ACT_AT := 7.0
const RAIL := 19.0    ## Altura del raíl de la pinza
const VATS := [-106, 168, 986, 1258]
const GAUGES := [[-106, 76, 0.86], [168, 76, 0.86], [986, 76, 0.86], [1258, 76, 0.86], [404, 140, 0.92], [733, 62, 0.92]]
const BEND := 13.0    ## Radio de los codos de las tuberías, en el eje
const BORE := 7.2     ## Radio del hueco por el que corre la mezcla
## Tuberías: por dónde pasa el eje, en el sentido de la corriente, y sus bridas [x, y, si va tumbada].
const PIPES := [
	[[Vector2(206, 91), Vector2(259, 91), Vector2(259, 161), Vector2(452, 161)], [[232, 91, 0], [259, 126, 1], [306, 161, 0], [372, 161, 0], [430, 161, 0]]],
	[[Vector2(946, 90), Vector2(889, 90), Vector2(889, 63), Vector2(700, 63)], [[916, 90, 0], [856, 63, 0], [796, 63, 0], [752, 63, 0]]],
	[[Vector2(-128, 37), Vector2(-128, 84)], [[-128, 47, 1]]], # las cubas de fuera se llenan desde el conducto del techo
	[[Vector2(1280, 37), Vector2(1280, 84)], [[1280, 47, 1]]],
]
const LEAKS := [Vector2(265, 171), Vector2(895, 100)] ## Bajo los codos: de aquí cuelga la gota
const PUDDLE := 192.0
const MIXES := [["#dfff9a", "#a6e84a", "#3f8a52"], ["#ffe6ae", "#ffae45", "#b4552f"], ["#f0d8ff", "#cc91ff", "#6a4aa0"]]

var _escape := false
var _mix: Array = MIXES[0]
var _side := 1         ## Lado de la puerta
var _tint := Color.WHITE
var _body: Sprite2D
var _eye: Sprite2D
var _pupil: Sprite2D
var _fan: Sprite2D
var _claw: Sprite2D
var _snack: Sprite2D
var _lamp: Sprite2D
var _alarm: Sprite2D


func chalk() -> Color:
	return Color("3f5450")


func _defs() -> String:
	return """<defs>
<linearGradient id="fluid" x2="0" y2="1"><stop stop-color="CHEM"/><stop offset="1" stop-color="CHES"/></linearGradient>
<linearGradient id="tube"><stop stop-color="CHES"/><stop offset=".28" stop-color="CHEM"/><stop offset=".55" stop-color="CHEM"/><stop offset="1" stop-color="CHES"/></linearGradient>
<g id="screw"><circle r="2.3" fill="#a9bbb1" stroke="#243038" stroke-width="1.1"/><circle cx="-.6" cy="-.7" r=".7" fill="#f0fff6"/></g>
<g id="hazard" stroke="#20252c" stroke-width="2.6" stroke-linejoin="round"><path fill="#f7ecd0" stroke="none" d="M-28 21Q-31 17 -28 13L-4 -26Q0 -31 4 -26L28 13Q30 17 27 21Z"/><path fill="#f3be48" d="M-23 17L0 -21L23 17Z"/><path stroke="none" fill="#d8952e" d="M3 -14L20 15.500H8Z"/><path stroke="none" fill="#222932" transform="translate(0 4.500)" d="TREFOIL"/></g>
<g id="gauge" stroke="#222830" stroke-width="2.6"><circle cx="1" cy="1.500" r="17" fill="#3f5056"/><circle r="16.500" fill="#93a49d"/><path fill="none" stroke="#dbe8df" stroke-width="2.4" d="M-13 -4A13.500 13.500 0 0 1 -3 -13.500"/><circle r="12.500" fill="#fbf1d2"/><path fill="none" stroke="#7fb98a" stroke-width="3" d="M-9 2A9.200 9.200 0 0 1 -4 -8"/><path fill="none" stroke="#f0b843" stroke-width="3" d="M-3 -8.700A9.200 9.200 0 0 1 4 -8.300"/><path fill="none" stroke="#e95740" stroke-width="3" d="M5 -7.800A9.200 9.200 0 0 1 9 2"/><path stroke="none" fill="#cfc09a" d="M-8 7Q0 13 8 7Q0 9 -8 7Z"/></g>
<g id="vatback"><rect x="-39" y="-112" width="78" height="96" rx="13" fill="#2b4144"/><path fill="#3d5759" d="M-34 -100H-20V-20H-34Z"/></g>
<g id="vat" stroke="#212932" stroke-width="3" stroke-linejoin="round"><path fill="#6f8483" fill-rule="evenodd" d="M-46 -108Q-46 -128 -24 -128H24Q46 -128 46 -108V-5H-46ZM-36 -92Q-36 -104 -24 -104H24Q36 -104 36 -92V-24H-36Z"/><path stroke="none" fill="#9db3ab" d="M-43 -108Q-43 -124 -26 -125.500H8Q-34 -123 -38 -104V-8H-43Z"/><path stroke="none" fill="#4b6064" d="M38 -100H44.500V-7H38ZM-36 -24H36V-20H-36Z"/>
<path fill="#50666a" d="M-51 -113Q0 -104 51 -113V-101Q0 -92 -51 -101Z"/><path stroke="none" fill="#87a09b" d="M-49 -110.500Q-20 -106 10 -106.500V-104Q-20 -103.500 -49 -108Z"/>
<path fill="#50666a" d="M-53 -18Q0 -10 53 -18V-2Q0 7 -53 -2Z"/><path stroke="none" fill="#87a09b" d="M-51 -15.500Q-20 -11 10 -11V-8.500Q-20 -8.500 -51 -13Z"/><path stroke="none" fill="#33464c" d="M18 -1Q38 -2.500 51.500 -5V-2.500Q36 2 18 2.500Z"/>
<path stroke="none" fill="#eafff4" opacity=".5" d="M-31 -88Q-31 -97 -24 -97V-30H-31ZM-20 -96H-16.500V-30H-20Z"/><path stroke="#eafff4" stroke-width="2" opacity=".75" d="M22 -84H34M27 -74H34M22 -64H34M27 -54H34M22 -44H34"/>
<use xlink:href="#screw" x="-43" y="-9"/><use xlink:href="#screw" x="43" y="-9"/><use xlink:href="#screw" x="-20" y="-5.500"/><use xlink:href="#screw" x="20" y="-5.500"/></g>
<g id="drum" stroke="#2b2430" stroke-width="2.7" stroke-linejoin="round"><path fill="#d98a47" d="M-19 -43V-3Q0 5 19 -3V-43Z"/><path stroke="none" fill="#8f5330" d="M9 -40H17.700V-3.500Q14 -1.500 9 -.8Z"/><path stroke="none" fill="#f5b673" d="M-16 -40H-10V-2.200L-16 -3.700Z"/><path fill="none" stroke-width="2" d="M-19 -30Q0 -22 19 -30M-19 -15Q0 -7 19 -15"/><path fill="none" stroke="#f5b673" stroke-width="1.2" d="M-17 -27.500Q-8 -24.500 2 -24.500M-17 -12.500Q-8 -9.500 2 -9.500"/><ellipse cy="-43" rx="19" ry="5.500" fill="#eaa663"/><ellipse cy="-42.500" rx="14.500" ry="3.600" fill="#a8643a" stroke-width="1.500"/><circle cx="6" cy="-43" r="2" fill="#dfe8e0" stroke-width="1.200"/><use xlink:href="#hazard" transform="translate(-1 -18) scale(.5)"/></g>
<g id="spill"><path fill="CHES" d="M-72 1Q-78 -8 -28 -7Q-10 -13 23 -7Q80 -7 55 1Q81 8 11 8Q-18 14 -38 6Q-68 8 -72 1Z"/><path fill="CHEM" d="M-68 0Q-70 -6 -28 -5Q-10 -11 23 -5Q72 -5 51 0Q72 5 11 4.500Q-18 10 -38 3Q-62 5 -68 0Z"/><path fill="CHEL" d="M-54 -2Q-40 -4.500 -22 -3Q-36 -1 -54 -2ZM-6 -5Q6 -7.500 20 -4Q6 -3 -6 -5ZM30 -2Q40 -4 50 -2.500Q42 0 30 -2Z"/></g>
<g id="wear"><path fill="#5d6a6a" d="M-25 0L-5 -3H8L-11 0ZM2 3L22 0H28L20 3Z"/></g>
<g id="scuff"><path fill="none" stroke="#5d6a6a" stroke-width="2.4" stroke-linecap="round" d="M-60 4Q-20 -9 40 -5M-44 9Q-10 -1 34 1M-8 11Q14 6 46 7"/></g>
<g id="grate" stroke="#2c383d" stroke-width="2.500"><path fill="#6f7d7a" d="M-46 -7H42L48 8H-52Z"/><path stroke-width="3.500" d="M-38 -3L-41 4M-26 -3L-28 4M-14 -3L-15 4M-2 -3V4M10 -3L11 4M22 -3L24 4M34 -3L37 4"/><path stroke="#a9b8b0" stroke-width="1.400" d="M-44 -5H40"/></g>
<g id="glint"><path fill="#f2fff6" d="M0 0L9 -2L18 0L9 2Z"/></g>
</defs>""".replace("CHEM", _mix[1]).replace("CHES", _mix[2]).replace("CHEL", _mix[0]).replace("TREFOIL", _trefoil(2.1, func(q: Vector2) -> Vector2: return q))


## Trébol radiactivo con las proporciones de la norma: disco de radio `r` y tres aspas de 60°, de 1,5 r a 5 r, una
## de ellas hacia abajo. `lay` lleva cada punto a su sitio: tal cual en un cartel, tumbado en el suelo.
func _trefoil(r: float, lay: Callable) -> String:
	var d := _ring(r, lay)
	for blade in 3:
		var from := TAU * blade / 3.0 + PI / 3.0
		for i in 26:
			var a := from + (i if i < 13 else 25 - i) / 12.0 * PI / 3.0
			var q: Vector2 = lay.call(Vector2.from_angle(a) * r * (5.0 if i < 13 else 1.5))
			d += "%s%.2f %.2f" % ["L" if i else "M", q.x, q.y]
		d += "Z"
	return d


func _ring(r: float, lay: Callable) -> String:
	var d := ""
	for i in 48:
		var q: Vector2 = lay.call(Vector2.from_angle(TAU * i / 48.0) * r)
		d += "%s%.2f %.2f" % ["L" if i else "M", q.x, q.y]
	return d + "Z"


## Color de pared teñido por el turno.
func _w(c: String) -> String:
	return "#" + (Color(c) * _tint).to_html(false)


# ================================================================ pared del fondo

func back_svg() -> String:
	_escape = rng.randf() < .5 and turn == 1
	_side = 1 if rng.randf() < .5 else -1
	if turn:
		_tint = Color(1.0, 0.95, 0.92) if _escape else Color(0.72, 0.74, 0.95)
		if not _escape:
			_mix = MIXES[1 if _side == 1 else 2]
	var s := _defs() + '<path fill="%s" d="M-210 -120H1360V199H-210Z"/><g stroke="%s" stroke-width="2.400" stroke-linejoin="round">' % [_w("#2c3a3f"), _w("#1c292f")]
	# Techo en fuga con pantallas de luz.
	for i in range(-5, 6):
		var x := 576 + 166 * i
		s += '<path fill="%s" d="M%d 26L%.0f -120H%.0fL%d 26Z"/><path stroke="none" fill="%s" d="M%d 25L%.0f -120h9L%d 25Z"/>' % [_w("#465a5e"), x, x + i * 93, x + i * 93 + 40, x + 22, _w("#6f8a86"), x + 2, x + i * 93 + 3, x + 7]
	for y in [-70, -24]:
		s += _conduit(y, 15)
	# Paneles de chapa con junta hundida, rejilla de ventilación y una franja de color a media altura.
	for i in range(-5, 6):
		var x := 576 + 166 * i
		s += '<path fill="%s" d="M%d 24h166v156h-166z"/>' % [_w(["#4b6164", "#506769"][absi(i) % 2]), x]
		s += '<path stroke="none" fill="%s" d="M%d 26h162v3h-159v150h-3z"/><path stroke="none" fill="%s" d="M%d 29h3v150h-3zM%d 176h160v4h-160z"/>' % [_w("#7c9490"), x + 2, _w("#33464a"), x + 161, x + 3]
		s += '<path stroke="none" fill="%s" d="M%d 152L%d 60L%d 60L%d 152Z" opacity=".5"/>' % [_w("#5d7675"), x + 34, x + 82, x + 108, x + 60]
		s += '<path stroke="none" fill="%s" d="M%d 108h158v6h-158z"/><path stroke="none" fill="%s" d="M%d 108h158v1.500h-158z"/>' % [_w("#7fa79a"), x + 4, _w("#a9cdbd"), x + 4]
	s += _conduit(30, 13) + _conduit(158, 14)
	for i in range(-5, 6): # fluorescentes y el baño de luz que dejan en la pared
		var x := 576 + 166 * i
		var lit := not turn or _escape or i % 2 == 0
		if lit:
			s += '<path stroke="none" fill="#dcfff0" opacity=".10" d="M%d 26h92l46 150h-184z"/>' % (x + 37)
		s += '<path fill="%s" d="M%d 8h108l-6 14h-96z"/><path stroke="none" fill="%s" d="M%d 13h96l-4 7h-88z"/><path stroke="none" fill="#ffffff" opacity=".7" d="M%d 14.500h40v2h-39z"/>' % [_w("#3b4c51"), x + 29, "#cdf5e8" if lit else "#54686f", x + 35, x + 39]
	s += _window(378, 38, 56, 92, true) + _window(826, 84, 104, 60, false)
	s += _door(69 if _side < 0 else 1083) + _shelf(1083 if _side < 0 else 69)
	s += '<path fill="none" stroke="%s" stroke-width="4" d="M75 38Q117 84 152 40M961 38Q1022 74 1087 38M-70 38Q-20 96 26 38M1130 38Q1180 80 1226 38"/>' % _w("#1b272c")
	for x in [75, 152, 961, 1087, -70, 26, 1130, 1226]: # abrazaderas de los cables
		s += '<path fill="%s" d="M%d 32h10v10h-10z"/>' % [_w("#8a9d98"), x - 5]
	for i in [2, 3]:
		s += _pipe(PIPES[i][0], PIPES[i][1])
	for x: int in VATS:
		s += '<use xlink:href="#vatback" x="%d" y="190"/>' % x
	# Extractor: aro con fondo oscuro.
	s += '<circle cx="320" cy="101" r="49" fill="%s"/><circle cx="318" cy="99" r="48" fill="%s"/><path stroke="none" fill="%s" d="M273 92A46 46 0 0 1 330 54.500L328 60A40 40 0 0 0 279 93Z"/><circle cx="318" cy="99" r="40" fill="#131f26"/>' % [_w("#33464a"), _w("#738885"), _w("#a5bab1")]
	for i in 6:
		var a := TAU * i / 6.0 + 0.5
		s += '<use xlink:href="#screw" transform="translate(%.1f %.1f) scale(.8)"/>' % [318 + 44 * cos(a), 99 + 44 * sin(a)]
	s += _pipe(PIPES[0][0], PIPES[0][1]) + _pipe(PIPES[1][0], PIPES[1][1])
	for at: Vector2 in LEAKS: # la mezcla que rezuma por la junta del codo
		s += '<path fill="%s" stroke="%s" stroke-width="1.500" d="M%.1f %.1fq-1 -6 3 -5.500q5 3.500 10 .5q4 .5 2 4.500q-3 1.500 -5 3.500q-2.500 2 -5 0q-2 -2.500 -5 -3z"/>' % [_mix[1], _mix[2], at.x - 7, at.y]
	return s + _tank_back() + '</g>'


## Conducto cilíndrico de lado a lado.
func _conduit(y: int, h: int) -> String:
	var s := '<path fill="%s" d="M-210 %dh1570v%dh-1570z"/><path stroke="none" fill="%s" d="M-210 %.1fh1570v2.500h-1570z"/><path stroke="none" fill="%s" d="M-210 %.1fh1570v%.1fh-1570z"/>' % [_w("#566c6e"), y, h, _w("#8aa19c"), y + 2.5, _w("#3b4e52"), y + h * 0.62, h * 0.3]
	for x in range(-160, 1360, 166):
		s += '<path fill="%s" d="M%d %dh15v%dh-15z"/><path stroke="none" fill="%s" d="M%d %dh3v%dh-3z"/>' % [_w("#42565a"), x, y - 3, h + 6, _w("#7c9490"), x + 2, y - 1, h + 2]
	return s


## Tubo de cristal: contorno, grueso del vidrio, pared del fondo y bridas opacas. Lo que corre por dentro, y el brillo
## que lleva por delante, es de `_flow`.
func _pipe(axis: Array, flanges: Array) -> String:
	var d := "M%.0f %.0f" % [axis[0].x, axis[0].y]
	for i in range(1, axis.size() - 1):
		var a: Vector2 = axis[i] + (axis[i - 1] - axis[i]).normalized() * BEND
		var b: Vector2 = axis[i] + (axis[i + 1] - axis[i]).normalized() * BEND
		d += "L%.1f %.1fA%.1f %.1f 0 0 %d %.1f %.1f" % [a.x, a.y, BEND, BEND, int((axis[i] - a).cross(b - axis[i]) > 0.0), b.x, b.y]
	d += "L%.0f %.0f" % [axis[-1].x, axis[-1].y]
	var s := '<g fill="none"><path stroke-width="23" stroke="#1d282d" d="%s"/><path stroke-width="18.400" stroke="%s" d="%s"/><path stroke-width="%.1f" stroke="%s" d="%s"/></g>' % [d, _w("#93b8ad"), d, BORE * 2.0, _w("#1f3337"), d]
	for f in flanges:
		s += '<g transform="translate(%d %d) rotate(%d)" stroke="#1d282d"><path fill="#7d918c" d="M-6 -14H6V14H-6Z"/><path stroke="none" fill="#b9cabf" d="M-4.500 -12.500H-2V12.500H-4.500Z"/><path stroke="none" fill="#53676a" d="M-1.500 6H4.700V12.700H-1.500Z"/><circle cx="1" cy="-9" r="1.700" fill="#dbe8df" stroke-width="1"/><circle cx="1" cy="9" r="1.700" fill="#a9bbb1" stroke-width="1"/></g>' % [f[0], f[1], 90 * int(f[2])]
	return s


## Ventana a la segunda sala: más tanques, pasarela y otro espécimen en silueta.
func _window(x: int, y: int, w: int, h: int, tall: bool) -> String:
	var s := '<path fill="%s" d="M%d %dh%dv%dh-%dz"/><path fill="%s" d="M%d %dh%dv%dh-%dz"/>' % [_w("#71878a"), x - 6, y - 6, w + 12, h + 12, w + 12, _w("#2a474e"), x, y, w, h, w]
	s += '<g stroke="none">'
	if tall:
		s += '<path fill="%s" d="M%d %dh28v66h-28z"/><path fill="%s" opacity=".8" d="M%d %dh22v54h-22z"/>' % [_w("#48686f"), x + 14, y + 14, _mix[2], x + 17, y + 20]
		# Otro inquilino, dormido en su probeta.
		s += '<g transform="translate(%d %d)" fill="none" stroke="%s" stroke-width="4.500" stroke-linecap="round"><path d="M-5 4Q-9 12 -5 20M0 5Q3 14 -1 24M5 4Q10 10 6 19"/><path fill="%s" stroke-width="2" d="M-9 3Q-12 -13 0 -14Q12 -13 9 3Q0 8 -9 3Z"/></g>' % [x + 28, y + 42, _w("#17282d"), _w("#17282d")]
		s += '<path fill="%s" d="M%d %dh40v5h-40zM%d %dh40v6h-40z"/>' % [_w("#48636b"), x + 8, y + 11, x + 8, y + 77]
	else:
		for i in 3:
			s += '<path fill="%s" d="M%d %dq0 -9 11 -9t11 9v30h-22z"/><path fill="%s" opacity=".85" d="M%d %dh14v17h-14z"/>' % [_w("#48686f"), x + 6 + i * 34, y + 18, _mix[2], x + 10 + i * 34, y + 28]
		s += '<path fill="%s" d="M%d %dh%dv4h-%dz"/><path fill="none" stroke="%s" stroke-width="1.800" d="M%d %dv-11h%dv11M%d %dv11M%d %dv11M%d %dv11"/>' % [_w("#5a757c"), x, y + 46, w, w, _w("#5a757c"), x, y + 46, w, x + 26, y + 35, x + 52, y + 35, x + 78, y + 35]
	s += '<path fill="#dffff0" opacity=".13" d="M%d %dl%d 0L%d %dH%dZ"/></g>' % [x + int(w * 0.35), y, int(w * 0.35), x + int(w * 0.3), y + h, x]
	s += '<path fill="none" stroke="%s" stroke-width="2" d="M%d %dh%dM%d %dv%d"/>' % [_w("#a9bdb4"), x - 4, y - 4, w + 8, x - 4, y - 4, h + 8]
	return s


## Puerta abierta a un pasillo que se aleja.
func _door(x: int) -> String:
	return ("""<g transform="translate(%d 0)"><path fill="W1" d="M-50 186V72Q-50 62 -40 62H40Q50 62 50 72V186Z"/><path stroke="none" fill="W2" d="M-47 186V73Q-47 65 -39 65H36V68H-36Q-43 68 -43 76V186Z"/>
<path fill="W3" d="M-38 186V78H38V186Z"/><path stroke="none" fill="W4" d="M-37 78L-13 98V166L-37 186ZM37 78L13 98V166L37 186Z"/><path stroke="none" fill="W5" d="M-37 79H37L13 98H-13Z"/><path stroke="none" fill="W6" d="M-13 166H13L37 186H-37Z"/><path stroke="none" fill="W7" d="M-13 98H13V166H-13Z"/>
<path stroke="none" fill="#e8fff4" d="M-8 82H8L5 88H-5ZM-5 91H5L4 94H-4Z"/><path fill="W3" stroke-width="1.500" d="M-7 166V122H7V166Z"/><circle cx="0" cy="133" r="3.500" fill="#d9fff0" stroke-width="1.200"/><path stroke="W2" stroke-width="1.500" d="M-37 132L-13 131M37 132L13 131"/>
<path fill="#e5bb58" d="M-44 58H44V72H-44Z"/><path stroke="none" fill="#343b3d" d="M-40 59.500H-29L-37 70.500H-43V64ZM-18 59.500H-7L-15 70.500H-26ZM4 59.500H15L7 70.500H-4ZM26 59.500H37L29 70.500H18Z"/>
<circle cx="-44" cy="124" r="4" fill="#e95740" stroke-width="1.600"/></g>""" % x).replace("W1", _w("#6d8384")).replace("W2", _w("#a9bdb4")).replace("W3", _w("#3c5357")).replace("W4", _w("#5e7a78")).replace("W5", _w("#48605f")).replace("W6", _w("#87a09b")).replace("W7", _w("#7d9994"))


## Estante de muestras: un ojo en formol, un cerebro, un brote y un matraz. Encima, la señal de peligro.
func _shelf(x: int) -> String:
	var s := '<use xlink:href="#hazard" transform="translate(%d 82) scale(.95)"/><g transform="translate(%d 134)" stroke-width="2">' % [x, x + (-5 if x < 576 else 5)]
	s += '<path fill="%s" d="M-52 0H52V6H-52Z"/><path stroke="none" fill="%s" d="M-50 1H50V2.800H-50Z"/><path fill="%s" d="M-42 6H-36V14L-42 9ZM36 6H42V9L36 14Z"/>' % [_w("#8a9d98"), _w("#c3d3c9"), _w("#5a6e70")]
	for i in 3:
		s += '<path fill="%s" d="M%d -21q0 -2 2 -2h15q2 0 2 2v21h-19z"/><path fill="%s" d="M%d -27h15v5h-15z"/>' % [["#bfe6d4", "#f0d3c4", "#cfe6ea"][i], -46 + i * 23, _w("#738885"), -44 + i * 23]
	s += '<circle cx="-36.500" cy="-10" r="6" fill="#fff6d6" stroke-width="1.400"/><circle cx="-38" cy="-10.500" r="3" fill="#5aa7c8" stroke-width="1"/><circle cx="-38.500" cy="-11" r="1.200" stroke="none" fill="#231c30"/>'
	s += '<path fill="#e79aa0" stroke-width="1.400" d="M-20 -6Q-22 -14 -15 -15Q-8 -17 -7 -10Q-6 -4 -12 -4Q-17 -2 -20 -6Z"/><path fill="none" stroke="#b8606e" stroke-width="1.200" d="M-17 -10Q-14 -13 -13 -9T-9 -10"/>'
	s += '<path fill="none" stroke="#3f8a5a" stroke-width="1.800" d="M9 -2Q8 -9 10 -13"/><path fill="#6cc07a" stroke-width="1.200" d="M10 -11Q3 -13 4 -18Q10 -17 10 -11ZM10 -10Q16 -11 16 -16Q10 -16 10 -10Z"/>'
	return s + '<path fill="#dff3ee" d="M34 -24H42V-15L49 -3Q50 0 47 0H29Q26 0 27 -3L34 -15Z"/><path stroke="none" fill="%s" d="M31.500 -8.500H44.700L47.500 -3Q48 -1.300 46.500 -1.300H29.500Q28 -1.300 28.600 -3Z"/></g>' % _mix[1]


## Interior del tanque: mezcla, grava de colores, castillo de acuario y un alga.
func _tank_back() -> String:
	var s := '<path fill="#748789" d="M446 28H706V184H446Z"/><path fill="%s" d="M462 36H690V170H462Z"/><g stroke="none">' % ("#22363b" if _escape else "url(#tube)")
	if _escape:
		s += '<path fill="#2f474b" d="M476 37H520V158H476ZM640 37H672V158H640Z"/><path fill="%s" d="M463 146Q520 141 576 146T689 144V169H463Z"/><path fill="%s" d="M463 146Q520 141 576 146T689 144V147Q640 149 576 149T463 149Z"/>' % [_mix[2], _mix[1]]
	else:
		s += '<path fill="%s" opacity=".55" d="M463 37H689V50Q640 55 576 54T463 50Z"/><path fill="%s" d="M463 50Q520 55 576 54T689 50V53Q640 58 576 57T463 53Z"/>' % [_mix[2], _mix[0]]
		s += '<path fill="%s" opacity=".28" d="M500 57H540L510 160H470ZM560 57H576L548 160H532ZM612 57H648L640 160H598Z"/>' % _mix[0]
	s += '</g><g stroke="%s" stroke-width="2">' % ("#1d3036" if _escape else Color(_mix[2]).darkened(0.45).to_html(true).insert(0, "#").left(7))
	s += '<path fill="#d98fa0" d="M480 162V128H486V123H491V128H496V123H501V128H506V136H514V126H518V122H523V126H528V122H533V126H537V162Z"/><path stroke="none" fill="#a65f7e" d="M500 129H505V137H513V161H500ZM530 127H536V161H530Z"/><path fill="#5b3a58" d="M503 162V151Q509 143 515 151V162Z"/><path stroke-width="1.500" d="M486 137H493M521 136H528M489 146H496"/><path fill="#f3be48" stroke-width="1.500" d="M493 122V108L506 112L493 117"/>'
	s += '<path fill="#4fae7c" d="M662 164Q650 146 658 126Q666 142 664 160Q668 140 680 132Q678 152 668 164Q654 158 644 144Q646 160 658 166Z"/><path stroke="none" fill="#2f7d63" d="M664 160Q668 142 679 134Q676 152 667 163Z"/></g>'
	for i in 34:
		s += '<circle cx="%.1f" cy="%.1f" r="%.1f" fill="%s" stroke="#33404a" stroke-width="1"/>' % [466 + i * 6.7, 164 + rng.randf_range(-3, 3), rng.randf_range(3.2, 4.8), ["#f3be48", "#7fd0c2", "#e97a62", "#f7ecd0", "#8f9fd0"][rng.randi() % 5]]
	return s


# ================================================================ suelo y decorado

func land_svg() -> String:
	var floor_tones: Array = ["#c0c7be", "#8a938e"]
	if turn:
		floor_tones = ["#c6c2b9", "#918f89"] if _escape else ["#a9b0ba", "#7d8593"]
	var s := _defs() + '<defs><linearGradient id="floor" x2="0" y2="1"><stop stop-color="%s"/><stop offset="1" stop-color="%s"/></linearGradient></defs><path fill="url(#floor)" d="M-210 180H1360V770H-210Z"/>' % floor_tones
	s += _floor()
	s += '<path fill="#1f3034" opacity=".30" d="M-210 180H1360V187Q900 193 576 192T-210 187Z"/><path fill="%s" stroke="#1c292f" stroke-width="2" d="M-210 176H1360V183H-210Z"/><path fill="%s" d="M-210 177.500H1360V179H-210Z"/>' % [_w("#5a6e70"), _w("#93a8a1")]
	s += _strip(195, 0.5)
	for x: int in VATS:
		s += contact(x + 3, 190, 112, "#1f2c33", 0.34) + '<use xlink:href="#vat" x="%d" y="190"/>' % x
	for g: Array in GAUGES:
		s += '<use xlink:href="#gauge" transform="translate(%d %d) scale(%.2f)"/>' % g
	s += _fan_grill() + _tank_front() + _console()
	for at: Vector2 in LEAKS:
		s += stand("spill", at.x, PUDDLE, 0.8)
	var shelf := 1083 if _side < 0 else 69
	var near_shelf := 1.0 if shelf < 576 else -1.0
	for x: float in [shelf - 34.0 * near_shelf, shelf + 4.0 * near_shelf, (228.0 if _side > 0 else 920.0) + rng.randf_range(-6, 6)]:
		var y := rng.randf_range(188, 195)
		s += contact(x + 2, y, 40, "#1f2c33", 0.32) + stand("drum", x, y, 1.95)
	s += '<g stroke="#1f2a30" stroke-width="2.200" stroke-linejoin="round"><path fill="#6b7f80" d="M722 14H946V25H722Z"/><path stroke="none" fill="#a9bdb4" d="M724 15.500H944V18H724Z"/><path stroke="none" fill="#2c3a40" d="M730 20H938V22.500H730Z"/></g>' # raíl de la pinza, colgado del techo
	for x in [724, 936]:
		s += '<path fill="#566b6d" stroke="#1f2a30" stroke-width="2" d="M%d 16V-112h8V16z"/>' % x
	return s + _edge()


## Baldosas de vinilo: juntas suaves, reflejo de los fluorescentes, arcos de fregona y roces.
func _floor() -> String:
	var joints := ""
	for i in range(-9, 10):
		joints += "M%d 180L%d 770" % [576 + i * 115, 576 + i * 405]
	for y in [225, 283, 366, 481, 645]:
		joints += "M-210 %dh1570" % y
	var s := '<path stroke="#f4f8e8" stroke-width="2" opacity=".21" transform="translate(1.500 2)" d="%s"/><path stroke="#545f60" stroke-width="1.800" opacity=".19" d="%s"/>' % [joints, joints]
	s += '<g fill="#e9fff4">' # cada fluorescente se refleja en láminas que se deshacen hacia la cámara
	for i in range(-5, 6):
		var glow := _shimmer(576 + i * 166 + 82, 88, 212, 470, 0.17)
		if not turn or _escape or i % 2 == 0:
			s += glow
	s += '</g><g fill="%s">%s</g><g fill="%s">%s</g>' % [_mix[1], _shimmer(576, 270, 204, 276, 0.34), _mix[0], _shimmer(576, 150, 204, 246, 0.26)]
	s += _emblem() + _tracks()
	s += '<g opacity=".11">'
	for i in 7: # fregona: arcos paralelos por zonas
		var at := ground([-0.8, 0.55, -0.15, 0.9, -0.5, 0.25, -1.1][i] + rng.randf_range(-0.12, 0.12), [0.24, 0.32, 0.46, 0.55, 0.66, 0.78, 0.8][i])
		for j in 2:
			s += stand("scuff", at.x + j * 70, at.y + j * 13 * depth(at.y), 2.1 - j * 0.6, i % 2 == 0)
	s += '</g><g opacity=".20">'
	for i in 18:
		var at := ground(rng.randf_range(-1.2, 1.2), rng.randf_range(0.14, 0.95))
		for j in rng.randi_range(2, 4):
			s += stand("wear", at.x + rng.randf_range(-50, 50), at.y + rng.randf_range(-8, 8), rng.randf_range(0.5, 1.0), rng.randf() < 0.5)
	return s + '</g><g opacity=".5">' + strew(["glint"], 16, 212, 580, 0.55) + '</g>'


## Trébol de peligro pintado en el suelo, enorme y desgastado: el suelo se reconoce sin ver la pared.
## Se tumba entero con una sola perspectiva, algo más suave que la de las baldosas: las rectas siguen rectas y las
## tres aspas se leen iguales.
func _emblem() -> String:
	var lay := func(q: Vector2) -> Vector2:
		var near_by := 1.0 / (1.0 - q.y * 0.0006)
		return Vector2(576, 368) + Vector2(q.x, q.y * 0.47) * near_by
	var d := _trefoil(45.0, lay) + _ring(255.0, lay) + _ring(268.0, lay)
	var s := '<path fill="#d9a63c" fill-rule="evenodd" opacity=".34" d="%s"/><g fill="#b3bab2" opacity=".55">' % d
	for i in 46: # pintura saltada
		var turned := rng.randf_range(0, TAU)
		var q: Vector2 = lay.call(Vector2.from_angle(turned) * rng.randf_range(60, 285))
		var w := rng.randf_range(5, 17)
		s += '<path d="M%.0f %.0fl%.0f -2l%.0f 1l-%.0f 3z"/>' % [q.x, q.y, w * 0.6, w * 0.5, w * 0.8]
	return s + '</g>'


## Huellas de tres dedos: en la primera ronda, casi borradas; en la fuga, recién puestas.
func _tracks() -> String:
	var s := '<g fill="%s" opacity="%.2f">' % [_mix[2] if _escape else "#5d6a6a", 0.42 if _escape else 0.22]
	var way := 1.0 if rng.randf() < 0.5 else -1.0
	for i in 19:
		var t := i / 18.0
		var at := ground(way * (0.12 + 0.95 * t - 0.28 * sin(t * PI)), 0.17 + 0.62 * t)
		var k := depth(at.y) * (0.95 + 0.1 * (i % 2))
		s += '<g transform="translate(%.1f %.1f) scale(%.2f %.2f)"><ellipse rx="8" ry="6"/><ellipse cx="%.0f" cy="9" rx="3.500" ry="3"/><ellipse cx="%.0f" cy="5" rx="3.500" ry="3"/><ellipse cx="%.0f" cy="-2" rx="3.500" ry="3"/></g>' % [
				at.x, at.y + (8 if i % 2 else -8) * k, k, k * 0.6, 4 * way, 11 * way, 13 * way]
	return s + '</g>'


## Reflejo en suelo pulido: láminas horizontales, cada vez más sueltas y tenues, que siguen la fuga.
func _shimmer(x: float, width: float, y0: float, y1: float, alpha: float) -> String:
	var s := ""
	var y := y0
	while y < y1:
		var t := (y - y0) / (y1 - y0)
		var k := (y - 180.0) / 590.0
		var cx := 576 + (x - 576) * (1.0 + 2.5 * k) + rng.randf_range(-12, 12)
		var w := width * (0.5 + 1.2 * k) * rng.randf_range(0.65, 1.1) * (1.0 - 0.45 * t)
		var h := 3.0 + 13.0 * k
		s += '<path opacity="%.3f" d="M%.0f %.1fH%.0fL%.0f %.1fH%.0fZ"/>' % [alpha * (1.0 - t) * (1.0 - 0.5 * t), cx - w + h, y, cx + w, cx + w - h, y + h, cx - w]
		y += h * lerpf(1.15, 2.6, t)
	return s


## Banda de seguridad con canto, sombra y desconchones.
func _strip(y: float, k: float) -> String:
	var s := '<g transform="translate(-210 %.0f) scale(%.2f)"><path fill="#2b3134" opacity=".25" d="M0 20H3200V27H0Z"/><path fill="#454b49" d="M0 0H3200V20H0Z"/>' % [y, k]
	for i in range(0, int(1600 / k), 44):
		s += '<path fill="#e5bb58" d="M%d 1h22l-16 18h-22Z"/><path fill="#c0913f" d="M%d 14h22l-4.500 5h-22Z"/>' % [i, i - 11]
	return s + '<path fill="#fff3c8" opacity=".45" d="M0 1H3200V3.500H0Z"/></g><g opacity=".5">' + strew(["wear"], 44, y + 2, y + 17 * k, 1.1) + '</g>'


func _fan_grill() -> String:
	return '<g fill="none" stroke="#2a383e" stroke-linecap="round"><path stroke-width="4" d="M278 99H358M318 59V139"/><circle cx="318" cy="99" r="26" stroke-width="3"/><path stroke="#8fa49d" stroke-width="1.300" d="M279 98H357M317 60V138"/><path stroke="#8fa49d" stroke-width="1.200" d="M293 93A26 26 0 0 1 312 73.500"/></g><circle cx="318" cy="99" r="9" fill="#e95740" stroke="#1f2a30" stroke-width="2.400"/><path fill="#ff9a83" d="M311.500 97A7 7 0 0 1 317 92.300L317.500 95A5 5 0 0 0 314 98Z"/>'


func _tank_front() -> String:
	var s := contact(579, 190, 300, "#1f2c33", 0.36) + '<g stroke="#1b2630" stroke-width="3" stroke-linejoin="round">'
	# Cristal: reflejo curvo, filo y gotas de condensación.
	if not _escape:
		s += '<g stroke="none" fill="#f0fff6"><path opacity=".26" d="M470 44H500Q484 92 492 158H470Z"/><path opacity=".20" d="M508 44H520Q505 94 511 158H501Q494 94 508 44Z"/><path opacity=".22" d="M676 46H683V156H676Z"/><path opacity=".55" d="M474 50Q473 74 475 96L478.500 96Q477 72 479 50Z"/></g><g fill="#f0fff6" opacity=".75" stroke="none">'
		for i in 15:
			var x := rng.randf_range(640, 684) if i % 2 else rng.randf_range(470, 512)
			var y := rng.randf_range(62, 150)
			s += '<path d="M%.1f %.1fq2.400 3.600 0 5.200q-2.400 -1.600 0 -5.200z"/>' % [x, y]
		s += '</g>'
	else:
		for i in 30:
			rng.randf() # el azar se gasta igual con el cristal roto
		s += '<g stroke="none"><path fill="#dff5ea" opacity=".30" d="M466 42H686V60L640 46L606 74L566 52L528 84L466 66ZM466 160V118L500 126L486 142L516 134L508 160ZM686 160V108L648 118L664 132L636 140L642 160Z"/></g><g fill="none" stroke="#e9fff4" stroke-width="2"><path d="M466 66L528 84L566 52L606 74L640 46L686 60M466 118L500 126L486 142L516 134L508 160M686 108L648 118L664 132L636 140L642 160"/><path stroke-width="1.200" opacity=".7" d="M528 84L508 42M606 74L618 42M500 126L466 146M648 118L686 142"/></g>'
	# Columnas y tapa.
	for x in [447, 687]:
		s += '<path fill="#8fa39d" d="M%d 38h18v124h-18z"/><path stroke="none" fill="#cfddd3" d="M%d 40h4v120h-4z"/><path stroke="none" fill="#566b6d" d="M%d 40h4.500v120h-4.500z"/>' % [x, x + 2.0, x + 12]
	s += '<path fill="#5f7678" d="M436 16Q576 -2 716 16V43Q576 52 436 43Z"/><path stroke="none" fill="#9db3ab" d="M438.500 17.500Q576 .5 713.500 17.500V21Q576 5 438.500 21Z"/><path stroke="none" fill="#41565a" d="M438.500 36Q576 45 713.500 36V41.500Q576 50 438.500 41.500Z"/>'
	# Zócalo con pilotos, pegatina y chapa con huella.
	s += '<path fill="#5f7678" d="M434 160Q576 168 718 160V186Q576 196 434 186Z"/><path stroke="none" fill="#9db3ab" d="M436.500 162Q576 170 715.500 162V165.500Q576 173.500 436.500 165.500Z"/><path stroke="none" fill="#41565a" d="M436.500 180Q576 189.500 715.500 180V184.700Q576 194 436.500 184.700Z"/>'
	for i in 3:
		s += '<circle cx="%d" cy="%.1f" r="4" fill="%s" stroke-width="1.800"/><circle cx="%.1f" cy="%.1f" r="1.200" fill="#fff" stroke="none"/>' % [500 + i * 13, 175.5 + i * 0.4, ["#e95740", "#f3be48", "#7fd0c2"][i], 498.8 + i * 13, 174.2 + i * 0.4]
	s += '<path fill="#f7ecd0" stroke-width="1.800" d="M616 169L664 166.500V179L616 181.500Z"/><g stroke="none" fill="#6a5a55"><ellipse cx="626" cy="176.500" rx="3.200" ry="2.500"/><circle cx="622.500" cy="173" r="1.200"/><circle cx="626" cy="171.800" r="1.200"/><circle cx="629.500" cy="172.800" r="1.200"/><path d="M635 171.300L659 170V171.700L635 173ZM635 175.300L652 174.400V176.100L635 177Z"/></g>'
	s += '<use xlink:href="#hazard" transform="translate(576 176) scale(.62)"/></g>'
	for x in [448, 500, 652, 704]:
		s += '<use xlink:href="#screw" x="%d" y="%.1f"/>' % [x, 29 - 7.0 * (1.0 - pow((x - 576) / 140.0, 2))]
	for x in [447, 705]:
		s += '<use xlink:href="#screw" x="%d" y="%.1f"/>' % [x, 174 + 3.0 * (1.0 - pow((x - 576) / 140.0, 2))]
	if _escape:
		s += '<path fill="%s" stroke="#33503a" stroke-width="2" d="M526 158Q560 162 600 160Q606 166 602 178Q598 184 595 176Q593 170 588 172Q586 190 580 190Q574 190 575 174Q568 168 564 174Q562 182 557 180Q553 176 555 168Q540 166 526 158Z"/><path stroke="none" fill="%s" d="M532 160Q560 164 597 162Q580 167 556 165.500Q542 164 532 160ZM578 176h2.500v9h-2.500z"/>' % [_mix[1], _mix[0]]
		s += stand("spill", 590, 197, 1.7)
	return s


## Consola inclinada: pantalla con el pulso del peluche, palanca y botones gordos.
func _console() -> String:
	return contact(780, 190, 118, "#1f2c33", 0.36) + """<path fill="none" stroke="#1b272c" stroke-width="3.600" d="M738 183Q725 193 713 181V176"/><path fill="#8da09b" stroke="#1b2630" stroke-width="1.800" d="M707 165H719V175H707Z"/><path fill="#2b3d43" stroke="#1b2630" stroke-width="1.600" d="M709.500 169H716.500V179H709.500Z"/><g stroke="#1b2630" stroke-width="2.800" stroke-linejoin="round" stroke-linecap="round">
<path fill="#6f8483" d="M826 188V160Q826 154 832 154H862Q868 154 868 160V188Z"/><path stroke="none" fill="#9db3ab" d="M828 160Q828 156 832 156H852V159H831V186H828Z"/><path stroke="none" fill="#4b6064" d="M856 160H866V186H856Z"/><path stroke-width="1.800" d="M834 168H852M834 174H852M834 180H852"/>
<path fill="#3f565b" d="M736 189V136H822V189Z"/><path stroke="none" fill="#5d7678" d="M738 138H743V187H738Z"/><path stroke="none" fill="#2b3d43" d="M806 138H820.500V187H806Z"/>
<path fill="#7d938f" d="M742 114H816L827 139H731Z"/><path stroke="none" fill="#b7cac0" d="M743.500 116H815L816 118.500H742.500Z"/><path stroke="none" fill="#566b6d" d="M734 134.500H824L825.500 137.500H732.700Z"/>
<circle cx="753" cy="127" r="4.300" fill="#e95740" stroke-width="1.800"/><circle cx="766" cy="127" r="4.300" fill="#f3be48" stroke-width="1.800"/><circle cx="779" cy="127" r="4.300" fill="#7fd0c2" stroke-width="1.800"/><g stroke="none" fill="#fff" opacity=".85"><circle cx="751.600" cy="125.500" r="1.200"/><circle cx="764.600" cy="125.500" r="1.200"/><circle cx="777.600" cy="125.500" r="1.200"/></g>
<path stroke-width="5" d="M800 130L806 114"/><path stroke="#c3cfc9" stroke-width="2.200" d="M800 130L806 114"/><circle cx="807" cy="111" r="4.600" fill="#e95740" stroke-width="2"/>
<path fill="#1a2b2f" stroke-width="2" d="M748 146H800V170H748Z"/><path stroke="none" fill="#27434a" d="M750 148H798V152H750Z"/><path fill="none" stroke="PULSE" stroke-width="1.900" d="M751 161H760L763 157L766 165L770 151L774 167L777 161H783L786 158L789 161H797"/>
<path stroke="none" fill="#f7ecd0" d="M749 175L776 174V183L749 184Z"/><path stroke="#a08d74" stroke-width="1.300" d="M753 178L770 177.500M753 181L765 180.500"/><use xlink:href="#screw" x="811" y="145"/><use xlink:href="#screw" x="811" y="181"/><path stroke="PULSE" stroke-width="3" d="M786 178H790"/><path stroke="#ffac46" stroke-width="3" d="M796 178H800"/></g>""".replace("PULSE", _mix[1])


## Borde cercano: banda grande y, debajo, planchas de acero con desagües por los que rebosa la mezcla.
func _edge() -> String:
	var s := '<path fill="%s" d="M-210 612H1360V770H-210Z"/>' % _w("#6f8280")
	for i in range(-6, 7):
		var x := 576 + i * 190 - 95
		s += '<path fill="%s" stroke="#33444a" stroke-width="2.600" d="M%d 612h190v80h-190z"/><path stroke="%s" stroke-width="2.200" fill="none" d="M%d 689V616h183"/><path stroke="%s" stroke-width="3" fill="none" d="M%d 688h182"/>' % [_w(["#839b95", "#7a928f"][absi(i) % 2]), x, _w("#b0c4ba"), x + 4, _w("#5b706f"), x + 5]
		s += '<path fill="%s" stroke="#33444a" stroke-width="2.600" d="M%d 692h190v80h-190z"/>' % [_w(["#6c8481", "#627977"][absi(i) % 2]), x]
	for x in [-184, 196, 576, 956, 1336]:
		s += stand("spill", x + rng.randf_range(-34, 34), rng.randf_range(638, 643), rng.randf_range(0.95, 1.35))
		s += '<use xlink:href="#grate" transform="translate(%d 638) scale(1.100)"/>' % x
	# Mangueras con abrazaderas: solo se ven en pantallas altas.
	var hose := "M-210 724Q-120 712 -30 724T150 724T330 724T510 724T690 724T870 724T1050 724T1230 724T1410 724"
	s += '<g fill="none"><path stroke="#26343a" stroke-width="17" d="%s"/><path stroke="%s" stroke-width="11" d="%s"/><path stroke="%s" stroke-width="3" transform="translate(0 -3)" d="%s"/></g>' % [hose, _mix[2], hose, _mix[1], hose]
	for x in range(-120, 1360, 180):
		s += '<path fill="#93a7a1" stroke="#26343a" stroke-width="3" d="M%d 707h18v32h-18z"/>' % x
	s += _strip(594, 1.0)
	return s


# ================================================================ lo que se mueve

func build() -> void:
	for node: Node in [far, near]: # se mueven en cada fotograma: interpolar entre pasos de física solo los retrasa
		node.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var rotor := ""
	for i in 5:
		rotor += '<g transform="rotate(%d 50 50)"><path fill="#8fa39d" stroke-width="3" d="M50 49Q30 34 44 10Q57 2 69 14Q50 22 55 48Z"/><path stroke="none" fill="#c3d3c9" d="M46 40Q36 28 46 13Q50 9 55 9Q44 22 50 42Z"/></g>' % (72 * i)
	_fan = sprite(piece("extractor", Vector2(100, 100), rotor, 4), Vector2(318, 99), 80, far)
	# El nivel de las cuatro cubas sube y baja con una sola llamada.
	motes(_level(), 4, """
	at = vec2(i < 1. ? -106. : (i < 2. ? 168. : (i < 3. ? 986. : 1258.)), 140. + 3. * sin(seconds * .8 + i * 1.7));
	size = 74.;
""", far)
	for p: Array in PIPES:
		_flow(p[0], p[1])
	_claw = sprite(piece("pinza", Vector2(100, 620), _claw_svg(), 5), Vector2(812, -58), 44, far)
	_snack = sprite(piece("pescado", Vector2(64, 104), """<path fill="#d9713f" d="M32 24Q20 14 12 3Q24 6 32 12Q40 6 52 3Q44 14 32 24Z"/><path fill="#f2955a" d="M32 18Q56 40 52 68Q48 92 32 100Q16 92 12 68Q8 40 32 18Z"/><path stroke="none" fill="#c4583a" d="M35 23Q53 44 49.500 68Q46 88 34 96.500Q44 60 35 23Z"/><path stroke="none" fill="#ffd9a0" d="M29 26Q14 46 15 66Q18 84 27 92Q20 60 29 26Z"/>
<path fill="#d9713f" stroke-width="3.500" d="M50 52Q62 54 61 66Q54 66 50 62ZM14 52Q2 54 3 66Q10 66 14 62Z"/><path stroke-width="3" d="M24 44Q32 50 40 44M22 56Q32 63 42 56"/><circle cx="24" cy="78" r="5.500" fill="#fff6d6" stroke-width="3"/><circle cx="40" cy="78" r="5.500" fill="#fff6d6" stroke-width="3"/><g stroke="none" fill="#271a20"><circle cx="25" cy="79" r="2.200"/><circle cx="39" cy="79" r="2.200"/></g><path stroke-width="3" d="M28 91Q32 87 36 91"/>""", 4), Vector2.ZERO, 19, far)
	_snack.offset = Vector2(0, 44)
	_body = sprite(piece("peluche", Vector2(206, 140), _plush(), 4.5), Vector2.ZERO, 163, far)
	_eye = sprite(piece("orbita", Vector2(72, 60), '<ellipse cx="36" cy="30" rx="33" ry="27" fill="#fff6d6"/><path stroke="none" fill="#d9c9b0" d="M7 21Q14 6 36 5.500Q58 6 65 21Q50 11 36 11.500Q20 11 7 21Z"/>', 5), Vector2.ZERO, 47, far)
	_pupil = sprite(piece("iris", Vector2(40, 40), '<circle cx="20" cy="20" r="17" fill="#ff854d"/><path stroke="none" fill="#c9502f" d="M33 12A15.500 15.500 0 0 1 10 32A18 18 0 0 0 33 12Z"/><circle cx="20" cy="20" r="9" fill="#231c30"/><circle cx="14" cy="13" r="5" stroke="none" fill="white"/><circle cx="26" cy="26" r="2" stroke="none" fill="white"/>', 4), Vector2.ZERO, 24, far)
	if _escape: # abraza el pescado
		far.move_child(_snack, -1)
	else:
		motes(piece("gas" + _mix[0], Vector2(26, 26), '<circle cx="13" cy="13" r="10.500" fill="%s" fill-opacity=".35" stroke="#faffd7"/><path stroke="#ffffff" stroke-width="3" d="M7 16A7 7 0 0 0 11 20"/>' % _mix[0], 2.4), 34, """
	float act = mod(seconds - %.1f, %.1f);
	float f = fract(seconds*(.18+r1*.15)+r2);
	at = vec2(478.+r1*196.+4.*sin(seconds+i), 160.-104.*f);
	alpha = .8*sin(f*3.14159);
	size = 3.+r2*7.;
	if (i < 1.) { // la burbuja que le hace cosquillas
		float u = clamp(act / 2.6, 0., 1.);
		at = vec2(530. + 46.*u + 5.*sin(act*3.)*(1.-u), 146. - 32.*u);
		size = (6. + 13.*u) * step(act, 2.7);
		alpha = 1.;
	} else if (i < 10.) { // el estornudo
		float u = clamp((act - 3.6) / 1.5, 0., 1.);
		float w = (r1 - .5) * 2.6;
		at = vec2(576. + sin(w)*96.*sqrt(u), 116. + cos(w)*34.*sqrt(u) - 66.*u*u);
		size = (5. + 10.*r2) * step(.001, u) * (1. - u);
		alpha = 1.;
	}
""" % [ACT_AT, ACT], far)
	_drip()
	# Agujas: tiemblan, y con el estornudo se van al rojo y vuelven poco a poco.
	var spots := ""
	for i in GAUGES.size():
		spots += "if (i > %.1f) { at = vec2(%d., %d.); size = %.1f; }\n" % [i - 0.5, GAUGES[i][0], GAUGES[i][1], 26.0 * GAUGES[i][2]]
	motes(piece("aguja", Vector2(40, 40), '<path fill="#e95740" stroke-width="1.600" d="M17.500 17L20 35L22.500 17Z"/><circle cx="20" cy="20" r="4" fill="#3c4c52" stroke-width="1.600"/>', 1.6), GAUGES.size(), spots + """
	float act = mod(seconds - %.1f - i*.07, %.1f);
	float jump = %.1f * smoothstep(3.6, 3.75, act) * exp(-max(act - 3.75, 0.) * .9);
	turn = -.7 + r1*.9 + .16*sin(seconds*(.7+r2) + i*2.) + jump * (1.5 + .35*sin(act*16.));
""" % [ACT_AT, ACT, 0.0 if _escape else 1.0], near)
	_lamp = sprite(piece("baliza", Vector2(96, 80), '<circle cx="48" cy="36" r="35" stroke="none" fill="#ff6c30" opacity=".28"/><path fill="#ff573e" d="M31 53V35C31 10 65 10 65 35V53Z"/><path stroke="none" fill="#b8323a" d="M54 18Q63 24 62.500 36V50H54Z"/><path stroke="#ffe2a3" d="M39 34V44M39 27V28"/><path fill="#8fa39d" d="M24 50H72V63H24Z"/><path stroke="none" fill="#566b6d" d="M58 53H69.500V60.500H58Z"/>', 5), Vector2(576, 15), 46, near)
	if _escape: # la alarma solo tiñe techo y pared: el suelo conserva los colores de los equipos
		_alarm = sprite(piece("alarma", Vector2(16, 64), '<defs><linearGradient id="a" x2="0" y2="1"><stop stop-color="#ff3a24"/><stop offset=".78" stop-color="#ff3a24"/><stop offset="1" stop-color="#ff3a24" stop-opacity="0"/></linearGradient></defs><path stroke="none" fill="url(#a)" d="M0 0H16V64H0Z"/>'), Vector2(576, 46), 1560, near)
		_alarm.scale.y = 318.0 / 64.0


## Lo que se ve por el hueco de un tubo: pared del fondo, mezcla que corre con burbujas y, por delante, el brillo del
## cristal. Se pinta punto a punto según la distancia al eje: no puede salirse, tampoco en los codos, y deja sin
## pintar las bridas, que lo tapan. En los tramos tumbados queda aire arriba; en los verticales va lleno.
func _flow(axis: Array, flanges: Array) -> void:
	var rect := Rect2(axis[0], Vector2.ZERO)
	var runs := ""
	var from: Vector2 = axis[0]
	var gone := 0.0
	for i in range(1, axis.size()):
		var corner: Vector2 = axis[i]
		rect = rect.expand(corner)
		var way := (corner - from).normalized()
		var last := i == axis.size() - 1
		var to := corner if last else corner - way * BEND
		runs += "straight(p, vec2(%.2f, %.2f), vec2(%.2f, %.2f), %.2f, o, run);\n" % [from.x, from.y, to.x, to.y, gone]
		gone += from.distance_to(to)
		if not last:
			var next: Vector2 = (axis[i + 1] - corner).normalized()
			runs += "elbow(p, vec2(%.2f, %.2f), vec2(%.1f, %.1f), vec2(%.1f, %.1f), %.2f, o, run);\n" % [
					to.x + next.x * BEND, to.y + next.y * BEND, -next.x, -next.y, way.x, way.y, gone]
			gone += BEND * PI * 0.5
			from = corner + next * BEND
	var bolted := ""
	for f in flanges:
		bolted += "lid = min(lid, box(p - vec2(%d., %d.), vec2(%s)));\n" % [f[0], f[1], "15.2, 7.2" if f[2] else "7.2, 15.2"]
	rect = rect.grow_individual(0.0 if axis[0].x != axis[-1].x else BORE, BORE + 1.0, 0.0 if axis[0].x != axis[-1].x else BORE, BORE + 1.0)
	var code := """shader_type canvas_item;
uniform float seconds;
const float BORE = %.2f;
const float BEND = %.2f;
float rnd(float n) { return fract(sin(n * 12.9898) * 43758.5453); }
float box(vec2 p, vec2 h) { vec2 d = abs(p) - h; return max(d.x, d.y); }
// o: desvío respecto al eje. run: sentido de la corriente y recorrido desde el principio.
void straight(vec2 p, vec2 a, vec2 b, float s, inout vec2 o, inout vec3 run) {
	vec2 way = normalize(b - a);
	float t = clamp(dot(p - a, way), 0., distance(a, b));
	vec2 q = p - a - way * t;
	if (dot(q, q) < dot(o, o)) { o = q; run = vec3(way, s + t); }
}
void elbow(vec2 p, vec2 c, vec2 n0, vec2 n1, float s, inout vec2 o, inout vec3 run) {
	float a = clamp(atan(dot(p - c, n1), dot(p - c, n0)), 0., 1.5708);
	vec2 q = p - c - BEND * (n0 * cos(a) + n1 * sin(a));
	if (dot(q, q) < dot(o, o)) { o = q; run = vec3(n1 * cos(a) - n0 * sin(a), s + a * BEND); }
}
void fragment() {
	vec2 p = vec2(%.2f, %.2f) + UV * vec2(%.2f, %.2f);
	float px = max(fwidth(p.x), .01);
	vec2 o = vec2(1e4);
	vec3 run = vec3(1., 0., 0.);
""" % [BORE, BEND, rect.position.x, rect.position.y, rect.size.x, rect.size.y] + runs + "	float lid = 1e4;\n" + bolted + """
	float flat_run = abs(run.x);
	float s = run.z - seconds * 46.;
	float v = dot(o, vec2(-run.y, run.x)) * (run.x < -.01 ? -1. : 1.); // abajo es positivo en los tramos tumbados
	float up = -o.y;
	float lit = -dot(o, vec2(.707));
	// Pared del fondo, vista a través del aire.
	vec3 c = mix(BACK, BACK * 1.5, smoothstep(1., -5., lit));
	// La mezcla: superficie con olas que avanzan, vientre en sombra, vetas y burbujas arrastradas.
	float level = mix(BORE + 2., 2.3 + .9 * sin(s * .17) + .5 * sin(s * .31 + 1.), flat_run);
	vec3 wet = mix(CHEM, CHES, clamp((-lit - 2.6) / px + .5, 0., 1.));
	float vein = abs(v - 1.4 - 2.2 * sin(s * .09)) - 1.1 * sin(s * .13 + 2.);
	wet = mix(wet, CHEL, .55 * clamp(-vein / px + .5, 0., 1.));
	for (float k = 0.; k < 2.; k++) {
		float gap = 19. + 12. * k;
		float x = s + k * 7. - seconds * 9. * k;
		float id = floor(x / gap);
		float r = 1. + 1.5 * rnd(id + 40. * k);
		vec2 q = vec2(x - (id + .5) * gap - (rnd(id + 3.1) - .5) * 9., v - 1.6 - (rnd(id + 7.7) - .5) * 5.);
		float ring = length(q) - r;
		wet = mix(wet, CHEL, clamp(-ring / px + .5, 0., 1.));
		wet = mix(wet, CHEM, clamp((-ring - .7) / px + .5, 0., 1.) * .6);
	}
	wet = mix(CHEL, wet, max(clamp((level - up - 1.3) / px + .5, 0., 1.), 1. - flat_run));
	c = mix(c, wet, clamp((level - up) / px + .5, 0., 1.));
	// Sombra que echan el borde del tubo y las bridas sobre lo que queda dentro.
	c *= mix(.68, 1., clamp((BORE - 1. - length(o)) / px + .5, 0., 1.));
	c *= mix(.72, 1., clamp((lid - 2.2) / px + .5, 0., 1.));
	// Cristal, por delante de todo y quieto. El brillo se afila hasta perderse al entrar en un codo.
	c = mix(c, vec3(.93, 1., .96), .85 * clamp((.62 - 2.6 * abs(run.x * run.y) - abs(lit - 3.35)) / px + .5, 0., 1.));
	c = mix(c, vec3(.93, 1., .96), .28 * clamp((.45 - abs(lit + 3.9)) / px + .5, 0., 1.));
	COLOR = vec4(c, clamp((BORE - length(o)) / px + .5, 0., 1.) * clamp(lid / px + .5, 0., 1.));
}
"""
	for pair in [["CHEM", _mix[1]], ["CHES", _mix[2]], ["CHEL", _mix[0]], ["BACK", _w("#22393d")]]:
		var ink := Color(pair[1])
		code = code.replace(pair[0], "vec3(%.3f, %.3f, %.3f)" % [ink.r, ink.g, ink.b])
	surface(rect, code, far)


## Goteras de los codos: la gota engorda, se estira, se suelta y cae cada vez más deprisa; al llegar al charco
## salpica y deja una onda. La pausa cambia de una gota a otra.
func _drip() -> void:
	var beats := """
	float leak = mod(i, 2.);
	float part = floor(i / 2.);
	float cycle = 3. + .6 * leak;
	float t = seconds + 1.3 * leak;
	float turn_no = floor(t / cycle);
	float fall = leak < .5 ? .3 : .56; // la segunda cae desde mucho más alto
	float a = mod(t, cycle) - 1.1 * rnd(turn_no * 1.7 + 5. * leak); // cada gota se hace esperar un poco distinto
	vec2 mouth = leak < .5 ? vec2(LEAK0) : vec2(LEAK1);
	float hit = a - .8 - fall;
	UV.y = 1. - UV.y;
	size = 0.;
""".replace("LEAK0", "%.1f, %.1f" % [LEAKS[0].x, LEAKS[0].y]).replace("LEAK1", "%.1f, %.1f" % [LEAKS[1].x, LEAKS[1].y])
	# Texturas casi del tamaño al que se ven: muy reducidas, el contorno se ensucia.
	motes(piece("onda", Vector2(40, 12), '<ellipse cx="20" cy="6" rx="18" ry="4.500" stroke="#%s"/>' % Color(_mix[0]).lerp(Color.WHITE, 0.5).to_html(false), 1.8), 4, beats + """
	float u = clamp((hit - .12 * part) / .55, 0., 1.);
	size = (6. + 22. * u) * step(.001, u);
	VERTEX.y *= .3;
	alpha = 1. - u * u;
	at = vec2(mouth.x, %.1f);
""" % PUDDLE, near)
	motes(piece("gota", Vector2(16, 24), '<g transform="scale(.3333)"><path stroke="%s" fill="%s" d="M24 4Q27 20 38 36Q48 54 36 64Q24 73 12 64Q0 54 10 36Q21 20 24 4Z"/><path stroke="none" fill="%s" d="M33 38Q42 54 32 62Q24 67 17 64Q34 60 33 38Z"/><path stroke="none" fill="#fbfff0" d="M17 38Q10 48 13 55Q18 52 20 42Z"/></g>' % ["#" + Color(_mix[2]).darkened(0.25).to_html(false), _mix[1], _mix[2]], 4.5), 12, beats + """
	if (part < 1.) {
		float grow = clamp(a / .8, 0., 1.);
		float f = clamp((a - .8) / fall, 0., 1.);
		float neck = smoothstep(.65, 1., grow) * (1. - .5 * smoothstep(0., .25, f));
		size = 8. * sqrt(grow) * step(.001, grow) * step(hit, 0.);
		alpha = smoothstep(.12, .4, grow); // recién nacida se confunde con lo que rezuma
		VERTEX *= vec2(1. - .2 * neck, 1.3 + .55 * neck + .3 * f); // la textura es más alta que ancha
		float long = 1.3 + .55 * smoothstep(.65, 1., grow);
		float start = mouth.y - 1. + .5 * size * long;
		at = vec2(mouth.x, mix(start, %.1f - 4., f * f)); // cuelga de la boca y luego cae con aceleración constante
	} else { // salpicón: cinco gotitas en arco
		float n = part - 3.;
		float u = hit / (.30 + .05 * r1);
		size = 5. * (1. - .4 * u) * step(0., u) * step(u, 1.);
		at = vec2(mouth.x + n * 6.5 * u, %.1f - (13. - 2.5 * abs(n) + 3. * r2) * 4. * u * (1. - u));
	}
""" % [PUDDLE, PUDDLE], near)


## Líquido de una cuba. Va del revés porque `motes` invierte la textura en vertical.
func _level() -> Texture2D:
	return piece("nivel", Vector2(80, 80), '<g transform="translate(0 80) scale(1 -1)" stroke="none"><path fill="%s" d="M1 80V22Q20 14 40 20T79 18V80Z"/><path fill="%s" opacity=".6" d="M54 80V21Q68 23 79 18V80Z"/><path fill="%s" d="M1 22Q20 14 40 20T79 18V23Q60 28 40 25T1 27Z"/><g fill="%s" opacity=".85"><circle cx="24" cy="54" r="4"/><circle cx="36" cy="68" r="2.600"/><circle cx="46" cy="42" r="3"/></g></g>' % [_mix[1], _mix[2], _mix[0], _mix[0]])


## Pinza robot: fuelle de goma, cabezal amarillo y tres dedos.
func _claw_svg() -> String:
	var s := '<path fill="#39474b" d="M38 0H62V500H38Z"/>'
	for y in range(4, 500, 14):
		s += '<path fill="#4c5e63" stroke-width="3" d="M32 %dH68V%dH32Z"/><path stroke="none" fill="#8aa09c" d="M35 %dH44V%dH35Z"/>' % [y, y + 8, y + 2, y + 6]
	s += '<path fill="#637879" d="M52 552L44 606L50 616L58 604Z"/>'
	s += '<path fill="#e0a947" d="M26 500H74L82 530Q82 548 66 552H34Q18 548 18 530Z"/><path stroke="none" fill="#f7d283" d="M29 503H42L36 530Q34 544 40 549Q22 546 21 530Z"/><path stroke="none" fill="#a8702f" d="M64 503H72L79 530Q79 546 64 549Q70 540 69 528Z"/><path stroke-width="4" d="M24 520H77"/>'
	s += '<path fill="#93a7a1" d="M30 544Q4 556 8 584Q12 604 34 614L38 604Q22 594 22 580Q22 566 38 558ZM70 544Q96 556 92 584Q88 604 66 614L62 604Q78 594 78 580Q78 566 62 558Z"/><path stroke="none" fill="#dbe8df" d="M28 549Q8 560 11 582Q14 562 32 554Z"/>'
	return s + '<circle cx="32" cy="549" r="8" fill="#5a6e70"/><circle cx="68" cy="549" r="8" fill="#5a6e70"/><path stroke="#dbe8df" stroke-width="3" d="M29 546L35 552M65 546L71 552"/>'


func _plush() -> String:
	return """<g stroke="#28303a">
<path fill="#4b7d70" d="M69 70Q22 59 29 92Q6 79 17 65Q-8 85 21 106Q41 118 49 93L65 110Q29 117 52 132Q60 119 85 126L116 123Q131 113 155 129Q173 120 145 101Q182 106 172 74Q176 56 195 65Q183 34 158 56L144 74Z"/>
<path stroke="none" fill="#76ad92" d="M16 73Q2 88 24 102Q14 88 16 73ZM60 72Q34 66 32 82Q42 70 62 78ZM164 58Q178 46 190 58Q176 54 170 66Z"/><g stroke="none" fill="#a9d6b0"><circle cx="17" cy="93" r="2.600"/><circle cx="25" cy="101" r="2.600"/><circle cx="182" cy="56" r="2.600"/><circle cx="173" cy="60" r="2.600"/><circle cx="57" cy="125" r="2.300"/><circle cx="151" cy="122" r="2.300"/></g>
<circle fill="#669784" cx="58" cy="33" r="23"/><path stroke="none" fill="#8bc6a4" d="M39 30Q42 14 58 13Q46 20 42 34Z"/><circle fill="#8bc68e" cx="147" cy="36" r="23"/><path stroke="none" fill="#5f9a72" d="M164 24Q172 42 156 54Q148 58 140 56Q162 48 164 24Z"/>
<circle fill="#34575b" stroke-width="3" cx="58" cy="34" r="11"/><circle fill="#34575b" stroke-width="3" cx="148" cy="37" r="11"/><path stroke="none" fill="#25424a" d="M50 29Q58 22 66 30Q58 28 50 33ZM140 32Q148 25 156 33Q148 31 140 36Z"/>
<path fill="#6fa98a" d="M46 78Q41 17 101 18Q155 15 158 69Q165 113 104 117Q45 117 46 78Z"/>
<path stroke="none" fill="#4b8070" d="M146 38Q166 100 110 111Q80 114 62 106Q74 116 104 114.500Q160 111 155.500 69Q154 48 146 38Z"/><path stroke="none" fill="#a0d3ae" d="M50 70Q50 26 92 21Q64 34 58 72Q54 82 50 70Z"/>
<path stroke="none" fill="#8fc49a" d="M74 98Q104 84 134 98Q128 112 104 113Q80 113 74 98Z"/>
<path fill="#34555a" stroke-width="3.400" d="M70 84Q104 97 138 81Q112 119 70 84Z"/><path stroke="none" fill="#e2727a" d="M88 98Q104 92 120 95Q108 108 88 98Z"/><path fill="#fff3c9" stroke-width="2" d="M80 88.500L88 101L93 91.500ZM115 91L125 100L128 86.500Z"/>
<circle cx="64" cy="82" r="6.500" fill="#ef9a90" opacity=".75" stroke="none"/><circle cx="145" cy="79" r="6.500" fill="#ef9a90" opacity=".75" stroke="none"/>
<path fill="none" stroke-width="3" d="M61 47L70 73M57 57L71 52M61 67L74 62"/><path fill="none" stroke="#a9d68b" stroke-width="5" d="M85 30Q103 22 119 29M136 49L140 59"/></g>"""


func move(_delta: float) -> void:
	_fan.rotation = time * 1.65
	_lamp.modulate.a = .72 + .28 * cos(time * 2.4)
	if _alarm:
		_alarm.modulate.a = .13 + .07 * cos(time * 2.4)
	var mouse := _root.transform.affine_inverse() * get_viewport().get_mouse_position()
	var blink := smoothstep(-1., -.91, cos(time * 1.18))
	if _escape:
		_hide_and_seek(mouse, blink)
	else:
		_sneeze(mouse, blink)


## Tanque: burbuja en el hocico, cosquillas, estornudo. A media función la pinza le enseña un pescado.
func _sneeze(mouse: Vector2, blink: float) -> void:
	var tickle := beat(ACT, ACT_AT, .6, 1.9, .3)
	var inhale := beat(ACT, ACT_AT + 2.6, .8, .1, .12)
	var achoo := beat(ACT, ACT_AT + 3.55, .1, .12, .9)
	var toy := beat(ACT, ACT_AT + 10.0, 1.6, 4.0, 1.6)
	_hoist(808 - 34.0 * toy, 79 + 10.0 * toy - 9.0 * achoo + 2.0 * sin(time * .9), .03 * sin(time * 1.3))
	_hang(.16 * sin(time * 1.7) + .5 * achoo * sin(time * 14.0) + .22 * toy * sin(time * 5.0))
	var breath := sin(time * 1.8) * (1.0 - inhale)
	var at := Vector2(576 + 6 * sin(time * .63) + 12.0 * toy, 102 + 4 * breath - 5.0 * inhale + 5.0 * achoo)
	var shape := Vector2(1.0 - .025 * breath + .07 * inhale + .10 * achoo, 1.0 + .055 * breath + .10 * inhale - .17 * achoo)
	var look := (mouse - at).lerp(Vector2(0, 260), tickle).lerp(Vector2(420, 60), toy)
	_pose(at, .79, shape, look, blink * (1.0 - .55 * inhale) * (1.0 - achoo), tickle)


## Fuga: la pinza baja a por él, se agacha tras la consola y vuelve a asomar cuando se marcha.
func _hide_and_seek(mouse: Vector2, blink: float) -> void:
	var hunt := beat(ACT, ACT_AT, 1.6, 6.5, 2.0)
	var dive := beat(ACT, ACT_AT + 2.0, .7, .7, 1.4)
	var duck := beat(ACT, ACT_AT + 2.2, .3, 3.2, .5)
	var peek := beat(ACT, ACT_AT + 4.4, .8, 1.6, .1)
	var breath := sin(time * 1.8)
	_hoist(866 - 88.0 * hunt, 73 + 44.0 * dive + 2.0 * sin(time * .9), .03 * sin(time * 1.3) + .05 * hunt * (1.0 - dive) * sin(time * 5.0))
	_claw.scale.x = _claw.scale.y * (1.0 + .16 * hunt * (1.0 - dive))
	var at := Vector2(777, 92 + 2.5 * breath + 58.0 * duck - 35.0 * peek)
	var look := (mouse - at).lerp(Vector2(20, -260), maxf(hunt - duck, 0.0)).lerp(Vector2(420 * sin(time * 2.6), -80), peek)
	_pose(at, .60, Vector2(1.0 - .025 * breath - .42 * duck, 1.0 + .055 * breath), look, blink, 0.0)
	# El pescado que se llevó: lo sujeta a su lado, asomado a la consola.
	_snack.position = at + Vector2(-37 + 30 * duck, -9 - 2 * breath + 14 * duck)
	_snack.rotation = -.16 + .05 * sin(time * 1.8)


## Cuelga la pinza del raíl en `x`, con las uñas a la altura `tip`. Se balancea desde el raíl.
func _hoist(x: float, tip: float, swing: float) -> void:
	_claw.position = Vector2(x, RAIL)
	_claw.offset.y = (tip - 137.0 - RAIL) / _claw.scale.y
	_claw.rotation = swing


## El pescado va sujeto por la cola: su origen está ahí.
func _hang(swing: float) -> void:
	_snack.position = _claw.position + Vector2(0, _claw.offset.y * _claw.scale.y + 134.0).rotated(_claw.rotation)
	_snack.rotation = swing


## Coloca cuerpo, ojo y pupila. `look` es hacia dónde mira; `cross` junta la vista en el hocico.
func _pose(at: Vector2, k: float, shape: Vector2, look: Vector2, lid: float, cross: float) -> void:
	_body.position = at
	_body.scale = shape * k
	_eye.position = at - Vector2(0, 9 * _body.scale.y)
	_eye.scale = Vector2(.84, .72 * lid + .06) * k
	_eye.modulate = Color("28303a").lerp(Color.WHITE, smoothstep(.02, .2, lid)) # cerrado queda la línea del párpado
	_pupil.position = _eye.position + Vector2(clampf(look.x / 40, -10, 10), clampf(look.y / 60, -5, 6 + 2 * cross) * lid) * k
	_pupil.scale = Vector2(.77, .77 * lid) * k
