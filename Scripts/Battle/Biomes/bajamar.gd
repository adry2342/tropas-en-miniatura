extends Biome
## El arrecife queda al aire entre dos mareas; detrás se levanta el mar, con un pecio, un templo hundido y una yubarta.
##  Historia (cada 32 s): un patito de goma perdido cruza a la deriva, la ballena sube a mirarlo y lo lanza de un chorro.

const TILE := 388.0                ## Las olas se repiten cada TILE: así se deslizan sin costuras
const STORY := 32.0
const MEET := 11.0                 ## Segundo en que el patito pasa por encima del chorro
const KELP := 12
const HULL := Transform2D(Vector2(1.0497, -0.1475), Vector2(0.1475, 1.0497), Vector2(0, 191)) ## Pecio: girado 8° y a escala 1,06

var _storm := false
var _tide := false
var _top := 43.0                   ## Altura de la superficie
var _sea: Array[Color] = []        ## Cielo, claro, medio, hondo
var _wreck_x := 213.0
var _temple_x := 930.0
var _chest_x := 676.0
var _clusters: Array[float] = []
var _whale: Sprite2D
var _fin: Sprite2D
var _pupil: Sprite2D
var _eyelid: Sprite2D
var _duck: Sprite2D
var _spout: Sprite2D
var _lid: Sprite2D
var _gulp: Sprite2D
var _crests: Array[Node2D] = []
var _shore: Node2D


func chalk() -> Color:
	return Color("6a5238")


static func _hex(c: Color) -> String:
	return "#" + c.to_html(false)


## Perfil de ola que encaja consigo mismo cada TILE. `parts` es [altura, repeticiones, desfase]...
static func _wave(y: float, parts: Array) -> String:
	var d := ""
	var x := -12.0
	while x <= TILE + 12.0:
		var h := y
		for p: Array in parts:
			h -= p[0] * pow(0.5 + 0.5 * sin(TAU * x / TILE * p[1] + p[2]), 1.7)
		d += "%s%.1f %.1f" % ["M" if d == "" else "L", x, h]
		x += 4.0
	return d


## Los tres perfiles rompen en puntos distintos de la ola y viajan con ella.
static func _foam(x: float, y: float, k: float, kind: int) -> String:
	var s := '<g transform="translate(%.1f %.1f) scale(%.2f)" stroke="#8fc6d2" stroke-width="2" fill="#f7fffd">' % [x, y, k]
	match kind:
		0:
			s += '<path d="M-34 6Q-38 -2 -27 -4Q-25 -13 -14 -11Q-8 -20 3 -14Q14 -19 18 -8Q30 -10 30 0Q39 2 34 7Q14 12 -34 6Z"/><path stroke="none" fill="#bfe6ea" d="M-31 5Q-20 0 -12 4Q-2 -2 8 3Q18 -2 31 4Q30 8 18 8Q-10 10 -31 5Z"/><path fill="none" stroke="#a9dbe2" d="M-19 -5Q-17 -8 -12 -7M0 -9Q5 -11 9 -8"/>'
		1:
			s += '<path d="M-47 4Q-42 -3 -20 -2Q-17 -11 -4 -6Q9 -12 19 -3Q37 -5 43 2Q25 7 11 4Q-17 9 -47 4Z"/><path stroke="none" fill="#a5dce0" d="M-28 3Q-14 -1 -4 2Q10 -3 24 2Q3 6 -28 3Z"/><circle stroke="none" cx="-16" cy="-13" r="2"/>'
		2:
			s += '<path d="M-24 5Q-31 -5 -18 -6Q-12 -24 9 -17Q18 -14 11 -10Q22 -11 24 -3Q35 -4 40 4Q9 11 -24 5Z"/><path stroke="none" fill="#bfe6ea" d="M-21 4Q-19 -4 -12 -1Q-7 -9 5 -6Q-3 -4 3 0Q13 -5 20 2Q30 0 34 4Q9 8 -21 4Z"/><circle stroke="none" cx="-8" cy="-23" r="3"/>'
	return s + '</g>'


# ================================================================ mar y lejanías

func back_svg() -> String:
	var weather := rng.randf() < 0.5
	_storm = turn == 1 and weather
	_tide = turn == 1 and not weather
	if rng.randf() < 0.5:
		_wreck_x = 940.0
		_temple_x = 222.0
	_chest_x = rng.randf_range(640, 700)
	for x: float in ([-150.0, 44.0, 505.0, 800.0, 1100.0, 1290.0] if _wreck_x < 500.0 else [-150.0, 44.0, 384.0, 545.0, 1100.0, 1290.0]):
		_clusters.append(x + rng.randf_range(-18, 18))
	var tint := ["#82dbef", "#a4fff3", "#52b5c8", "#1d566b"]
	if _storm:
		tint = ["#56618f", "#86b4e2", "#3b5590", "#1a2d50"]
	elif _tide:
		tint = ["#ffba94", "#ffe4af", "#45b1b3", "#195368"]
		_top = 36.0
	for c: String in tint:
		_sea.append(Color(c))
	var cloud := "#fff8e6"
	var cloud_low := "#cfe6e2"
	if _storm:
		cloud = "#8b93bd"
		cloud_low = "#6b739f"
	elif _tide:
		cloud = "#fff0dc"
		cloud_low = "#f3a98c"
	var s := '<defs><linearGradient id="sea" gradientUnits="userSpaceOnUse" x1="0" y1="%d" x2="0" y2="200"><stop stop-color="%s"/><stop offset=".3" stop-color="%s"/><stop offset="1" stop-color="%s"/></linearGradient><linearGradient id="sky" gradientUnits="userSpaceOnUse" x1="0" y1="-110" x2="0" y2="40"><stop stop-color="%s"/><stop offset="1" stop-color="%s"/></linearGradient>' % [
			_top, tint[1], tint[2], tint[3], _hex(_sea[0].darkened(0.18)), _hex(_sea[0].lightened(0.25))]
	s += '<g id="cloud"><path fill="%s" d="M-70 0Q-72 -17 -50 -17Q-46 -36 -26 -33Q-14 -54 10 -45Q28 -45 32 -29Q52 -33 56 -16Q76 -16 74 0Z"/><path fill="%s" d="M-70 0Q-72 -10 -62 -14Q-50 -5 -34 -9Q-14 -2 8 -9Q30 0 52 -9Q66 -10 74 0Z"/></g>' % [cloud, cloud_low]
	s += '<g id="arch"><path fill="%s" d="M-74 0Q-66 -30 -52 -44Q-40 -60 -12 -58Q28 -62 46 -46Q64 -30 78 0H40Q38 -30 14 -36Q-14 -38 -24 0Z"/><path fill="%s" d="M-52 -44Q-40 -60 -12 -58Q12 -60 26 -56Q-12 -52 -28 -40Q-42 -26 -48 0H-60Q-60 -30 -52 -44Z"/></g></defs>' % [_far(0.42), _far(0.22)]
	s += '<path fill="url(#sky)" d="M-210 -120H1360V210H-210Z"/>'
	for i in 9:
		s += '<use xlink:href="#cloud" transform="translate(%d %d) scale(%.2f)"/>' % [i * 190 - 190 + rng.randi_range(-40, 40), rng.randi_range(-34, 26), rng.randf_range(0.55, 1.25)]
	s += '<path fill="url(#sea)" d="M-210 %dH1360V210H-210Z"/>' % (_top + 6)
	for i in 16: # Haces fijos: los que se mueven van en `far`.
		s += '<path transform="translate(%d %d) scale(%.2f 1)" fill="#e2fff9" opacity=".10" d="M0 0H22L-30 150H-92Z"/>' % [i * 106 - 150 + rng.randi_range(-40, 40), _top + 8, rng.randf_range(0.4, 1.7)]
	s += _distance()
	return s


## Color de una silueta lejana: 0 es agua, 1 es fondo.
func _far(k: float) -> String:
	return _hex(_sea[2].lerp(_sea[3], k))


## Dos arrecifes lejanos con una fortaleza y un faro hundidos, separados por bruma.
func _distance() -> String:
	var s := ""
	var hill := "M-210 200V158"
	var x := -210.0
	while x < 1360.0:
		var w := rng.randf_range(56, 120)
		hill += "q%.0f %.0f %.0f %.0f" % [w * 0.45, -rng.randf_range(10, 30), w, rng.randf_range(-3, 3)]
		x += w
	s += '<path fill="%s" d="%sV200Z"/>' % [_far(0.26), hill]
	var spots := [404.0, 792.0]
	if rng.randf() < 0.5:
		spots.reverse()
	s += _castle(spots[0] + rng.randf_range(-14, 14)) + _lighthouse(spots[1] + rng.randf_range(-12, 12))
	s += '<use xlink:href="#arch" transform="translate(%.0f 180) scale(.8)"/><use xlink:href="#arch" transform="translate(%.0f 182) scale(.72)"/>' % [rng.randf_range(560, 620), rng.randf_range(20, 60) if _temple_x > 500 else rng.randf_range(1080, 1110)]
	s += '<path fill="%s" opacity=".34" d="M-210 150Q200 138 560 150T1360 146V178H-210Z"/>' % _hex(_sea[2].lightened(0.22))
	# Segunda fila: corales y rocas en silueta, agrupados.
	var dark := _far(0.72)
	var lit := _far(0.46)
	for i in 11:
		var at := i * 152 - 190 + rng.randi_range(-34, 34)
		var k := rng.randf_range(0.6, 1.05)
		s += '<g transform="translate(%d 190) scale(%.2f)"><path fill="%s" d="M-86 0Q-70 -26 -44 -24Q-30 -44 -4 -36Q18 -46 34 -24Q62 -28 84 0Z"/><path fill="%s" d="M-62 -10Q-54 -22 -42 -20Q-28 -40 -6 -33Q-26 -26 -34 -12Q-48 -14 -62 -10Z"/>' % [at, k, dark, lit]
		if i % 2:
			s += '<path fill="none" stroke="%s" stroke-width="7" stroke-linecap="round" d="M40 -14Q42 -40 34 -62M41 -30Q56 -36 58 -54M39 -42Q26 -46 24 -58"/><path fill="none" stroke="%s" stroke-width="2" stroke-linecap="round" d="M38 -30Q38 -48 32 -61"/>' % [dark, lit]
		else:
			s += '<path fill="%s" d="M36 -8V-46Q42 -52 48 -46V-10V-32Q54 -38 60 -32V-8ZM24 -10V-32Q29 -37 33 -32V-8Z"/><path fill="%s" d="M37 -12V-46Q40 -49 42 -48V-12ZM50 -10V-32Q52 -34 54 -33V-10Z"/>' % [dark, lit]
		s += "</g>"
	return s


func _castle(x: float) -> String:
	return '<g transform="translate(%.0f 176)"><path fill="%s" d="M-46 0V-42H-50V-54H-43V-49H-38V-54H-31V-49H-26V-54H-19V-42H-22V-30H-12V-62H-16V-75H-9V-70H-3V-75H4V-70H10V-75H17V-62H13V-26H24V-46H21V-57H27V-52H33V-57H39V-52H45V-57H50V-46H47V0Z"/><path fill="%s" d="M-46 0V-42H-40V0ZM-12 -30V-62H-6V-30ZM24 -26V-46H29V-26ZM-50 -54H-43V-50H-50ZM-16 -75H-9V-71H-16Z"/><path fill="%s" d="M-8 0V-14A8 8 0 0 1 8 -14V0ZM-35 -28V-35A3 3 0 0 1 -29 -35V-28ZM-2 -46V-54A3 3 0 0 1 4 -54V-46ZM34 -30V-37A3 3 0 0 1 40 -37V-30Z"/><path fill="none" stroke="%s" stroke-width="1.6" d="M0 -75V-93"/><path fill="%s" d="M0 -93L15 -88L0 -83Z"/></g>' % [
			x, _far(0.5), _far(0.2), _far(0.85), _far(0.5), _hex(Color("f28c6b").lerp(_sea[2], 0.45))]


func _lighthouse(x: float) -> String:
	var red := _hex(Color("e36565").lerp(_sea[2], 0.55))
	return '<g transform="translate(%.0f 176)"><path fill="%s" d="M-34 0Q-28 -13 -10 -12H12Q30 -12 36 0Z"/><path fill="%s" d="M-13 -10L-8 -76H8L13 -10Z"/><path fill="%s" d="M-11.900 -24L-10.600 -41H10.600L11.900 -24ZM-9.500 -56L-8.500 -69H8.500L9.500 -56Z"/><path fill="%s" opacity=".5" d="M2 -10L3 -76H8L13 -10Z"/><path fill="%s" d="M-12 -76H12V-81H-12ZM-8 -94L0 -103L8 -94Z"/><path fill="%s" d="M-6 -81V-94H6V-81Z"/></g>' % [
			x, _far(0.5), _hex(_sea[1].lerp(_sea[2], 0.55)), red, _far(0.7), _far(0.6), _hex(Color("ffe9a0").lerp(_sea[1], 0.25))]


# ================================================================ arrecife y arena

const REEF := """
<g id="shell"><path fill="#fff3cd" stroke="#a58064" stroke-width="1.4" d="M-9 0Q-10 -5 -5 -4Q0 -8 5 -4Q11 -4 8 0L2 4H-3Z"/><path fill="none" stroke="#a58064" stroke-width="1.2" d="M-4 -3L-2 2M4 -3L2 2M0 -5V3"/></g>
<g id="snail"><path fill="#f7e4c0" stroke="#a58064" stroke-width="1.4" d="M-9 3Q-8 -5 0 -5Q8 -5 8 1Q8 4 4 4H-13Z"/><path fill="none" stroke="#a58064" stroke-width="1.2" d="M4 0Q2 -3 -1 -1T1 2"/></g>
<g id="grains" fill="#8a6d4c"><circle cx="-12" r="1.4"/><circle cx="-4" cy="-3" r="1"/><circle cx="3" cy="1" r="1.6"/><circle cx="11" cy="-2" r="1.1"/><circle cx="17" cy="2" r=".9"/></g>
<g id="web"><path fill="#a07c52" d="M-1.500 7Q-3 1 -8 -5Q-5 -5.500 -3 -5Q-1 -7 0 -9Q1 -7 3 -5Q5 -5.500 8 -5Q3 1 1.500 7Z"/><path fill="none" stroke="#7d5c3a" stroke-width="1.300" stroke-linecap="round" d="M0 6L-6.500 -4M0 6V-7M0 6L6.500 -4"/></g>
<g id="star5"><path fill="#f28c6b" stroke="#8e4436" stroke-width="2.4" stroke-linejoin="round" d="M0 -13Q4 -13 5 -5Q14 -7 15 -3Q15 0 8 2Q13 9 9 11Q5 12 0 6Q-5 12 -9 11Q-13 9 -8 2Q-15 0 -15 -3Q-14 -7 -5 -5Q-4 -13 0 -13Z"/><path fill="none" stroke="#ffd0a8" stroke-width="1.8" stroke-linecap="round" stroke-dasharray="0.1 3.4" d="M0 -9V0M0 0L-10 -3M0 0L10 -3M0 0L-6 7M0 0L6 7"/></g>
<g id="stone" stroke-linejoin="round"><path fill="#4d7480" d="M-38 2Q-40 -8 -31 -15L-9 -27Q2 -29 21 -21Q38 -10 38 2Z"/><path fill="#345563" d="M21 -21Q38 -10 38 2H2Q14 -6 12 -17Z"/><path fill="#8db0ab" d="M-31 -15L-9 -27Q2 -29 21 -21L12 -17Q-8 -19 -22 -8Z"/><path fill="none" stroke="#c9e0d2" stroke-width="1.6" stroke-linecap="round" d="M-25 -15L-10 -23"/><path fill="none" stroke="#2c4958" stroke-width="1.4" stroke-linecap="round" d="M-12 -4L-6 -10L-8 -14M22 -8L27 -3"/><path fill="none" stroke="#223949" stroke-width="2.5" d="M-38 2Q-40 -8 -31 -15L-9 -27Q2 -29 21 -21Q38 -10 38 2Z"/></g>
<path id="twig" fill="none" stroke-linecap="round" stroke-linejoin="round" d="M0 2Q-7 -23 3 -56M-3 -18Q-28 -20 -25 -43M0 -29Q23 -28 21 -52M-22 -28L-36 -35M2 -40L-10 -50M17 -36L32 -45"/>
<path id="tips" stroke="none" d="M3 -60a4 4 0 1 0 .1 0M-25 -47a4 4 0 1 0 .1 0M21 -56a4 4 0 1 0 .1 0M-37 -39a4 4 0 1 0 .1 0M-10 -54a4 4 0 1 0 .1 0M33 -49a4 4 0 1 0 .1 0"/>
<g id="brain"><path fill="#e98fa0" d="M-27 2Q-32 -20 -14 -28Q4 -36 20 -24Q32 -13 27 2Z"/><path fill="#c06580" d="M20 -24Q32 -13 27 2H4Q18 -6 20 -24Z"/><path fill="none" stroke="#a24f6c" stroke-width="2" stroke-linecap="round" d="M-20 -3Q-22 -11 -14 -11T-8 -4M-17 -18Q-10 -23 -7 -16T2 -13T6 -22M-1 -4Q0 -10 7 -8T14 -2M12 -14Q17 -19 21 -13M-6 -26Q0 -30 6 -28"/><path fill="none" stroke="#ffd2cf" stroke-width="2.4" stroke-linecap="round" d="M-23 -13Q-20 -23 -11 -26"/><path fill="none" stroke="#5e2f4a" stroke-width="2.5" d="M-27 2Q-32 -20 -14 -28Q4 -36 20 -24Q32 -13 27 2Z"/></g>
<g id="tubes" stroke="#5f4030" stroke-width="2.5" stroke-linejoin="round"><path fill="#e0a743" d="M4 2L7 -38H21L19 2Z"/><path fill="#f2c65a" d="M-10 2L-13 -58H4L6 2ZM-24 2L-28 -30H-14L-10 2Z"/><path stroke="none" fill="#c98a34" d="M-2 0L-3 -52H2.500L4.500 0ZM-15 0L-18 -26H-15.500L-11.500 0ZM14 0L15 -33H19.500L17.500 0Z"/><path stroke="#ffe9a4" stroke-width="2" stroke-linecap="round" d="M-9 -48L-7 -12M-24 -21L-21 -6"/><ellipse fill="#7d4c33" cx="-4.500" cy="-58" rx="8.500" ry="4"/><ellipse fill="#7d4c33" cx="-21" cy="-30" rx="7" ry="3.400"/><ellipse fill="#7d4c33" cx="14" cy="-38" rx="7" ry="3.400"/></g>
<g id="anemone" stroke-linecap="round"><path fill="none" stroke="#4f3167" stroke-width="8" d="M-14 -12Q-24 -24 -20 -34M-6 -14Q-12 -30 -8 -40M3 -14Q6 -30 4 -42M11 -12Q20 -24 18 -36M15 -9Q28 -14 30 -26"/><path fill="none" stroke="#b58ae0" stroke-width="4.500" d="M-14 -12Q-24 -24 -20 -34M-6 -14Q-12 -30 -8 -40M3 -14Q6 -30 4 -42M11 -12Q20 -24 18 -36M15 -9Q28 -14 30 -26"/><path fill="#8a5cb8" stroke="#4f3167" stroke-width="2.500" d="M-18 2Q-20 -14 0 -15T19 2Z"/><path fill="none" stroke="#d8b9f5" stroke-width="2" d="M-13 -5Q-12 -11 -5 -12"/></g>
<g id="shaft" stroke-linejoin="round"><path fill="#d8cba6" d="M-12 0V-80H12V0Z"/><path fill="#f3e8c8" d="M-12 0V-80H-6V0Z"/><path fill="#a4987c" d="M5 0V-80H12V0Z"/><path fill="none" stroke="#857b66" stroke-width="1.500" d="M-6 -76V-4M-0.500 -76V-4M5 -76V-4"/><path fill="none" stroke="#fff6dc" stroke-width="1" d="M-4.800 -76V-4M.7 -76V-4"/><path fill="none" stroke="#354753" stroke-width="2.500" d="M-12 0V-80M12 0V-80"/><path fill="none" stroke="#5c5a52" stroke-width="1.600" d="M-12 -52H12M-12 -26L-4 -29L2 -23L12 -27"/><g stroke="#354753" stroke-width="2.500"><path fill="#e8dcb8" d="M-18 0V-8H18V0ZM-15 -8V-14H15V-8ZM-14 -74H14L19 -84H-19Z"/><path fill="#f3e8c8" d="M-20 -84V-91H20V-84Z"/></g><path fill="#a4987c" d="M8 -1V-7H17V-1ZM9 -75H13.500L17 -83H10Z"/></g>
<g id="chest" stroke="#402c36" stroke-width="2.800" stroke-linejoin="round"><path fill="#af5635" d="M-32 0V-29H32V0Z"/><path stroke="none" fill="#7f3a30" d="M12 -1V-28H31V-1ZM-31 -1V-6H31V-1Z"/><path fill="none" stroke="#7f3a30" stroke-width="1.500" d="M-31 -19H31M-31 -10H31"/><path fill="#ffcc5e" d="M-25 0V-29H-17V0ZM17 0V-29H25V0Z"/><path stroke="none" fill="#d9913a" d="M-20 -1V-28H-18V-1ZM22 -1V-28H24V-1Z"/></g>
<g id="lid" stroke="#402c36" stroke-width="2.800" stroke-linejoin="round"><path fill="#c5673f" d="M-34 -28V-37Q-34 -52 -20 -52H20Q34 -52 34 -37V-28Z"/><path stroke="none" fill="#8f4433" d="M12 -29Q20 -40 14 -51H20Q32.500 -51 32.500 -37V-29Z"/><path stroke="none" fill="#e79763" d="M-31 -38Q-31 -49 -20 -49H8Q-16 -46 -24 -36Z"/><path fill="#ffcc5e" d="M-25 -28V-51H-17V-28ZM17 -28V-51H25V-28ZM-34 -34H34V-28H-34Z"/><path stroke="none" fill="#fff0b0" d="M-32 -32.500H4V-31H-32ZM-23.500 -49H-21V-35H-23.500Z"/><path fill="#ffe484" d="M-7 -36H7V-20Q0 -15 -7 -20Z"/><path stroke-width="3" stroke-linecap="round" d="M0 -29V-25"/></g>
"""


func land_svg() -> String:
	var sand := ["#ecdcb6", "#d6c096", "#bda37a"]
	if _storm:
		sand = ["#d9d0bd", "#c2b8a4", "#a89c8a"]
	elif _tide:
		sand = ["#f3d9b0", "#dfbf94", "#c4a07a"]
	var s := '<defs>%s<linearGradient id="sand" gradientUnits="userSpaceOnUse" x1="0" y1="180" x2="0" y2="700"><stop stop-color="%s"/><stop offset=".6" stop-color="%s"/><stop offset="1" stop-color="%s"/></linearGradient></defs>' % ([REEF] + sand)
	# Aguas someras que se cuelan entre los racimos.
	s += '<path fill="#79baba" d="M-210 171Q120 182 500 172T1360 175V196H-210Z"/><path fill="#a9dcd2" d="M-210 183Q90 176 420 184T980 182T1360 186V200H-210Z"/>'
	s += '<path fill="url(#sand)" d="M-210 192Q-60 185 90 192T390 190T700 192T1010 189T1360 193V770H-210Z"/>'
	s += '<path fill="none" stroke="#fff8e0" stroke-width="3" d="M-210 192Q-60 185 90 192T390 190T700 192T1010 189T1360 193"/>'
	s += _sand()
	s += _temple(_temple_x) + _wreck(_wreck_x) + _anchor()
	s += _open_chest(_chest_x)
	for i in _clusters.size():
		s += _cluster(_clusters[i], i)
	s += _shoreline()
	if _tide:
		s += '<path fill="#a98f69" opacity=".20" d="M-210 201Q90 196 390 202T850 200T1360 203V226Q1090 236 820 228T330 232T-210 228Z"/><path fill="none" stroke="#fff8e0" stroke-width="2" opacity=".6" stroke-dasharray="190 70 110 90" stroke-linecap="round" d="M-210 228Q60 236 330 232T820 228T1360 226"/>'
		s += '<path fill="#58bebe" stroke="#e5fffa" stroke-width="3" d="M-210 197Q130 205 390 198T850 200T1360 195V205Q900 199 480 207T-210 206Z"/>'
	return s


## Lenguas de arena húmeda que se afinan al perder fuerza la ola.
func _wash() -> String:
	var s := ""
	# Inicio, anchura, relieve y desnivel. Los brazos cortos se funden con los largos.
	for a: Array in [[-236, 222, 515, 20, 6], [186, 229, 174, 12, -9], [460, 221, 370, 26, 4], [899, 233, 520, 14, -15],
			[-125, 263, 211, 27, -18], [242, 261, 531, 35, 29], [724, 287, 362, 19, -36],
			[-235, 343, 692, 52, -32], [84, 359, 192, 19, -9], [642, 373, 741, 54, -55],
			[-224, 484, 373, 48, -54], [295, 491, 650, 61, 27], [781, 540, 351, 33, -68], [1153, 458, 305, 46, 26]]:
		var x: float = a[0] + rng.randf_range(-32, 32)
		var y: float = a[1] + rng.randf_range(-5, 5)
		var w: float = a[2]
		var h: float = a[3] * rng.randf_range(.8, 1.15)
		var dy: float = a[4]
		var k := depth(y)
		var crest := rng.randf_range(.24, .73)
		var p := Vector2(x + w * crest, y + h * .55 + dy * crest)
		var left := y + h * rng.randf_range(-.35, .9)
		var right := y + dy + h * rng.randf_range(-.4, .75)
		var line := "M%.1f %.1fC%.1f %.1f %.1f %.1f %.1f %.1fS%.1f %.1f %.1f %.1f" % [
				x, y, x + w * .16, left, p.x - w * .12, p.y, p.x, p.y, x + w * .83, right, x + w, y + dy]
		for wet: float in [.42, 1.0]:
			var back := "C%.1f %.1f %.1f %.1f %.1f %.1fS%.1f %.1f %.1f %.1fZ" % [
					x + w * .83, right - h * wet * .38, p.x + w * .12, p.y - h * wet, p.x, p.y - h * wet, x + w * .16, left - h * wet * .6, x, y]
			s += '<path fill="#76826c" opacity=".095" d="%s%s"/>' % [line, back]
		s += '<path fill="none" stroke="#fff9e4" opacity=".48" stroke-width="%.1f" stroke-linecap="round" stroke-dasharray="%.1f 14 29 8 12 52" d="%s"/>' % [2.4 * k, w * .29, line]
		if rng.randf() < .72:
			s += _wrack(p, k)
	return s


func _wrack(p: Vector2, k: float) -> String:
	var s := '<g transform="translate(%.1f %.1f) scale(%.2f)" opacity=".51">' % [p.x, p.y, k]
	if rng.randf() < .38:
		s += '<path fill="none" stroke="#6b7a4a" stroke-width="2" d="M-37 -2q12 -7 25 0t17 -3"/>'
	for i in rng.randi_range(0, 3):
		var x := i * 19.0 + rng.randf_range(-4, 4)
		var y := rng.randf_range(-5, 6)
		s += contact(x, y + 3, 16, "#836347", .3)
		s += '<use xlink:href="#%s" transform="translate(%.1f %.1f) rotate(%.0f) scale(%.2f)"/>' % ["shell" if rng.randf() < .6 else "snail", x, y, rng.randf_range(-23, 23), rng.randf_range(.6, 1.04)]
		s += '<path fill="#dcc49b" d="M%.1f %.1fq9 -4 20 0q-9 4 -20 0Z"/>' % [x - 10, y + 4]
	for i in rng.randi_range(0, 5):
		s += '<ellipse cx="%.1f" cy="%.1f" rx="%.1f" ry="1.5" fill="none" stroke="#fffaf0" stroke-width="1.4"/>' % [-12 - i * rng.randf_range(5, 10), rng.randf_range(-7, 0), rng.randf_range(1.7, 4)]
	return s + '</g>'


func _sand() -> String:
	var s := _wash()
	# Rizos de arena paralelos que se afinan en los extremos.
	var dark := ""
	var light := ""
	for i in 9:
		var cy := 214.0 + 372.0 * pow((i + rng.randf()) / 9.0, 1.25)
		var k := depth(cy)
		var cx := rng.randf_range(-120, 1270)
		var bend := rng.randf_range(-6, 6) * k
		for j in rng.randi_range(4, 7):
			var w := rng.randf_range(90, 190) * k
			var x := cx + rng.randf_range(-26, 26) * k + j * 9.0 * k
			var y := cy + j * 8.5 * k
			dark += "M%.0f %.1fq%.1f %.1f %.1f %.1fq%.1f %.1f %.1f %.1fq%.1f %.1f %.1f %.1fq%.1f %.1f %.1f %.1fZ" % [x - w * 0.5, y, w * 0.25, -9 * k + bend, w * 0.5, bend * 0.4, w * 0.25, 8 * k, w * 0.5, -bend * 0.4,
					-w * 0.25, 12 * k, -w * 0.5, bend * 0.4 + 1.8 * k, -w * 0.25, -6 * k + bend * 0.6, -w * 0.5, -bend * 0.4 - 1.8 * k]
			light += "M%.0f %.1fq%.1f %.1f %.1f %.1fq%.1f %.1f %.1f %.1f" % [x - w * 0.44, y + 3.2 * k, w * 0.22, -8 * k + bend, w * 0.44, bend * 0.4, w * 0.22, 7 * k, w * 0.42, -bend * 0.4]
	s += '<path fill="#8d6b45" opacity=".25" d="%s"/><path fill="none" stroke="#fff6da" stroke-width="1.5" stroke-linecap="round" opacity=".32" d="%s"/>' % [dark, light]
	s += '<g opacity=".34">' + strew(["grains"], 60, 208, 604) + '</g>'
	# Rastro de una gaviota que ya pasó por aquí.
	var prints := ""
	var from := Vector2(rng.randf_range(60, 300), 566)
	var to := Vector2(rng.randf_range(700, 1060), 222)
	for i in 24:
		var t := i / 23.0
		var k := depth(lerpf(from.y, to.y, t)) * 1.25
		prints += '<use xlink:href="#web" transform="translate(%.1f %.1f) scale(%.2f %.2f) rotate(%d)"/>' % [lerpf(from.x, to.x, t), lerpf(from.y, to.y, t) + sin(t * PI) * 50.0 + (5.0 if i % 2 else -5.0) * k, k, k * 0.62, 62 if i % 2 else 48]
	return s + '<g opacity=".30">%s</g>' % prints


## Sombra corta de una pieza ancha: `contact` la haría demasiado alta a esta distancia.
static func _shade(x: float, y: float, width: float) -> String:
	return '<ellipse cx="%.0f" cy="%.0f" rx="%.0f" ry="5" fill="#5a4630" opacity=".26"/>' % [x + width * 0.05, y, width * 0.54]


## Labio de arena que tapa la base de lo que está clavado en `x`: nada enseña su corte inferior.
static func _lip(x: float, y: float, width: float, k := 1.0) -> String:
	var w := width * 0.5
	return '<path fill="#e8d6ac" d="M%.1f %.1fQ%.1f %.1f %.1f %.1fT%.1f %.1fT%.1f %.1fZ"/><path fill="none" stroke="#fff6da" stroke-width="%.1f" stroke-linecap="round" opacity=".8" d="M%.1f %.1fQ%.1f %.1f %.1f %.1f"/>' % [
			x - w, y + 6 * k, x - w * 0.6, y - 4 * k, x - w * 0.15, y - 0.5 * k, x + w * 0.5, y - 1.5 * k, x + w, y + 6 * k,
			1.6 * k, x - w * 0.74, y + 0.6 * k, x - w * 0.52, y - 2.4 * k, x - w * 0.2, y - 1.2 * k]


## Templo hundido: escalones, estrías con luz y una esquina rota.
func _temple(x: float) -> String:
	var s := _shade(x, 201, 236) + '<g transform="translate(%.0f 195)">' % x
	s += '<g stroke="#354753" stroke-width="2.5" stroke-linejoin="round"><path fill="#b8ab8a" d="M-86 1V-8H78V1Z"/><path fill="#e8dcb8" d="M-76 -8V-15H68V-8Z"/></g><path fill="#8f856d" d="M34 0V-7H77V0ZM34 -9V-14H67V-9Z"/>'
	s += '<use xlink:href="#shaft" transform="translate(-54 -14) scale(1 .92)"/><use xlink:href="#shaft" transform="translate(-4 -14) scale(1 .92)"/><use xlink:href="#shaft" transform="translate(46 -14) scale(1 .43)"/>'
	s += '<g stroke="#354753" stroke-width="2.5" stroke-linejoin="round"><path fill="#d8cba6" d="M-82 -98V-111H18L26 -104L21 -98Z"/><path fill="#e8dcb8" d="M-84 -111L-27 -137L-4 -127L2 -119L12 -118L18 -111Z"/><path fill="#8f856d" d="M-64 -114L-28 -130L-8 -121L-2 -114Z"/></g>'
	s += '<path fill="#f6ecd0" d="M-80 -112L-28 -135.500L-22 -133L-70 -112ZM-80 -109.500H4V-107H-80Z"/><path fill="none" stroke="#8a7f69" stroke-width="1.6" d="M-72 -103H10M-50 -109V-100M-20 -109V-100"/>'
	s += '<circle cx="-31" cy="-119" r="4.500" fill="#e8dcb8" stroke="#354753" stroke-width="1.600"/>'
	# Sillar caído, columna tumbada, algas y lapas.
	s += '<g stroke="#354753" stroke-width="2.5" stroke-linejoin="round"><g transform="translate(98 0) rotate(-19)"><path fill="#d8cba6" d="M-17 1V-19H15V1Z"/><path stroke="none" fill="#a4987c" d="M4 0V-18H14V0Z"/><path stroke="none" fill="#f3e8c8" d="M-16 -13V-18H8V-15Z"/></g></g>'
	s += '<g fill="#4b8f73" stroke="#285a52" stroke-width="1.800" stroke-linejoin="round"><path d="M-84 -111Q-86 -98 -80 -90Q-77 -98 -75 -98Q-74 -84 -69 -82Q-67 -92 -65 -98L-62 -111Z"/><path d="M32 -54Q30 -44 34 -38Q38 -44 39 -47Q42 -34 46 -36Q48 -44 48 -50L52 -54Z"/><path d="M-86 -8Q-80 -14 -72 -9Q-62 -14 -56 -8Q-58 -2 -66 -3Q-74 3 -86 -2Z"/></g>'
	s += '<g fill="#f4d6a5" stroke="#8a6a50" stroke-width="1.300"><path d="M-14 -62l3 -5h4l3 5zM-62 -30l3 -5h4l3 5zM-8 -26l2.500 -4h4l2.500 4z"/></g>'
	return s + "</g>" + _lip(x - 74.0, 199, 70) + _lip(x + 26.0, 200, 96) + _lip(x + 98.0, 199, 62)


## Pecio medio enterrado, con tablas, clavos y la vela remendada.
func _wreck(x: float) -> String:
	var s := _shade(x, 206, 270)
	s += '<g transform="translate(%.0f 191) rotate(-8) scale(1.06)" stroke="#3a2630" stroke-width="2.5" stroke-linejoin="round" stroke-linecap="round">' % x
	s += '<path fill="none" stroke-width="1.4" d="M-88 -52L-2 -118L98 -55M-46 -84L-74 -38M-2 -112L52 -34M44 -82L70 -36"/>'
	s += '<path fill="#8f5a45" d="M-6 -24V-124H3V-24Z"/><path stroke="none" fill="#c98a60" d="M-5 -26V-123H-2.500V-26Z"/><path fill="#8f5a45" d="M-52 -89H50V-83H-52Z"/><path stroke="none" fill="#c98a60" d="M-51 -88H48V-86.500H-51Z"/>'
	s += '<path fill="#a86b4b" d="M-13 -100H10L7 -110H-10Z"/><path fill="#f28c6b" d="M3 -124Q18 -132 36 -121L26 -116L35 -110Q18 -116 3 -110Z"/><path stroke="none" fill="#c4574f" d="M3 -114Q18 -120 33 -111Q18 -116 3 -111Z"/>'
	# Vela: paños cosidos, dos remiendos y el bajo desgarrado.
	s += '<path fill="#f0d9ac" d="M-46 -83H45Q30 -62 41 -43L28 -48L21 -39L7 -46L-5 -40L-17 -48L-31 -41Q-44 -60 -46 -83Z"/><path stroke="none" fill="#cfae7f" d="M18 -82H44Q30 -62 40 -45L28 -50L21 -41L10 -46Q24 -62 18 -82ZM-45 -82H44V-78Q0 -73 -45 -78Z"/><path fill="none" stroke="#b99468" stroke-width="1.300" d="M-22 -78Q-26 -60 -18 -48M4 -77Q3 -60 6 -47"/>'
	s += '<g stroke-width="1.600"><path fill="#79baba" d="M-37 -71L-24 -73L-22 -60L-35 -58Z"/><path fill="#e98f6b" d="M12 -66L25 -69L27 -57L15 -54Z"/></g><path fill="none" stroke="#fff6dc" stroke-width="1.500" stroke-dasharray="2.500 2.500" d="M-35 -69L-26 -70.500L-24 -62L-33 -60.500ZM14 -64L23.500 -66.500L25 -59L16.500 -56.500Z"/>'
	# Casco.
	s += '<path fill="#8f4f3e" d="M-104 -62H-62V-38H26L40 -27Q74 -32 108 -60L78 -4Q20 10 -62 2Q-90 -10 -104 -62Z"/>'
	s += '<path stroke="none" fill="#b86d4b" d="M-102.500 -60H-63V-37H25L39 -25Q72 -29 103 -54L96 -42Q68 -22 34 -16Q-30 -10 -92 -27Q-99 -42 -102.500 -60Z"/><path stroke="none" fill="#5f3435" d="M-84 -14Q-20 0 88 -22L78 -5Q20 8.500 -61 0.500Q-76 -4 -84 -14Z"/>'
	s += '<path fill="none" stroke="#6d3c36" stroke-width="1.500" d="M-97 -42Q-40 -28 34 -30M-91 -27Q-30 -12 36 -17T98 -44M-84 -14Q-20 0 88 -22M-52 -34V-22M-10 -33L-9 -18M-66 -21L-64 -10M20 -17L22 -8M62 -26L58 -16"/>'
	s += '<path fill="#e0a56a" d="M-108 -67H-59V-60H-108ZM-60 -42H27L41 -31Q74 -36 110 -65L111 -58Q76 -28 39 -24L25 -35H-60Z"/><path stroke="none" fill="#ffd8a0" d="M-106 -65.500H-66V-63.800H-106ZM-58 -40.500H20V-39H-58Z"/>'
	s += '<path fill="#ffe08a" stroke-width="2" d="M-94 -54H-76V-43H-92Z"/><path stroke-width="1.500" d="M-85 -54L-84 -43M-93 -48.500H-76"/>'
	# Boquete con las costillas al aire.
	s += '<path fill="#35202c" d="M22 -20L31 -24L36 -19L46 -23L56 -17L52 -8L43 -5L36 -8L27 -5L24 -11Z"/><path stroke="#a86b4b" stroke-width="2.600" d="M33 -19L32 -9M44 -20L45 -8"/>'
	s += "</g>"
	var r := HULL.translated(Vector2(x, 0))
	for at: Vector2 in [Vector2(-54, -16), Vector2(-28, -14), Vector2(-2, -13), Vector2(76, -28)]:
		var p := r * at
		s += '<circle cx="%.1f" cy="%.1f" r="5.6" fill="#ffcc5e" stroke="#3a2630" stroke-width="2"/><circle cx="%.1f" cy="%.1f" r="3.200" fill="#234f60"/><path fill="none" stroke="#c9fff5" stroke-width="1.300" stroke-linecap="round" d="M%.1f %.1fl2 -1.600"/>' % [p.x, p.y, p.x, p.y, p.x - 1.8, p.y]
	for at: Vector2 in [Vector2(-88, -33), Vector2(-48, -27), Vector2(12, -24), Vector2(66, -36), Vector2(-14, -39), Vector2(-100, -63.5)]:
		var p := r * at
		s += '<circle cx="%.1f" cy="%.1f" r="1.300" fill="#ffd8a0"/>' % [p.x, p.y]
	# Arena acumulada contra el casco.
	return s + '<path fill="#e8d6ac" d="M%.0f 207Q%.0f 187 %.0f 191T%.0f 189T%.0f 194T%.0f 207Z"/><path fill="none" stroke="#fff6da" stroke-width="2" stroke-linecap="round" d="M%.0f 192.500Q%.0f 187 %.0f 190.500"/>' % [
			x - 136, x - 96, x - 44, x + 28, x + 76, x + 128, x - 94, x - 66, x - 42]


## El cepo se inclina hacia el pecio. Cadena y argolla comparten el mismo anclaje.
func _anchor() -> String:
	var side := 1.0 if _wreck_x < 500 else -1.0
	var foot := Vector2(_wreck_x + side * 185, 171)
	var angle := -side * 15.0
	var ring := foot + Vector2(0, -27).rotated(deg_to_rad(angle))
	var hull := HULL.translated(Vector2(_wreck_x, 0)) * (Vector2(90, -39) if side > 0 else Vector2(-87, -36))
	var jar := foot.x - side * 51
	var s := contact(foot.x, 196, 55) + contact(jar, 200, 46)
	s += '<g transform="translate(%.1f %.1f) rotate(%.1f)" fill="none" stroke-linecap="round" stroke-linejoin="round">' % [foot.x, foot.y, angle]
	for style in ['stroke="#273444" stroke-width="10"', 'stroke="#64798a" stroke-width="5"']:
		s += '<g %s><path d="M0 -20V24M-14 -11H14M-24 4Q-19 22 0 25Q20 22 24 4M-30 12L-24 3L-16 10M16 10L24 3L30 12"/></g>' % style
	s += '<path stroke="#c3d3da" stroke-width="1.600" d="M-1.500 -16V2M-12 -12H-5M-22 9Q-17 20 -4 23"/><path stroke="#b5694a" stroke-width="3" d="M1 8V20M7 23Q15 20 20 13M8 -11H12"/>'
	s += '<circle cy="-27" r="6.5" stroke="#273444" stroke-width="5"/><circle cy="-27" r="6.5" stroke="#869cab" stroke-width="2"/></g>'
	s += '<circle cx="%.1f" cy="%.1f" r="5" fill="#2b1b26" stroke="#7d8d98" stroke-width="2"/>' % [hull.x, hull.y]
	var end := ring - Vector2(side * 6, 0)
	var links := roundi(hull.distance_to(end) / 7.5)
	for i in links:
		var t := (i + .5) / links
		var p := hull.lerp(end, t) + Vector2(0, 46 * t * (1 - t))
		var way := end - hull + Vector2(0, 46 * (1 - 2 * t))
		var wide := 2.8 if i % 2 else .65
		s += '<g transform="translate(%.1f %.1f) rotate(%.1f) scale(%.2f 1)" fill="none"><ellipse rx="4.6" ry="%.2f" stroke="#273444" stroke-width="3"/><ellipse rx="4.6" ry="%.2f" stroke="#afc1cb" stroke-width="1.3"/></g>' % [p.x, p.y, rad_to_deg(way.angle()), way.length() / (links * 7.5), wide, wide]
	return s + '<g transform="translate(%.0f 192) rotate(68)" stroke="#5e3226" stroke-width="2.400" stroke-linejoin="round"><path fill="none" stroke-width="5" d="M-6 -22Q-15 -21 -12 -10M6 -22Q15 -21 12 -10"/><path fill="none" stroke="#c9774f" stroke-width="2" d="M-6 -22Q-15 -21 -12 -10M6 -22Q15 -21 12 -10"/><path fill="#c9774f" d="M-6 -26L-2 -24L1 -27L6 -25V-17Q17 -8 13 8Q9 20 4 24H-4Q-9 20 -13 8Q-17 -8 -6 -17Z"/><path stroke="none" fill="#8f4a38" d="M5 -16Q15.500 -8 11.500 8Q8 19 3.500 22.500H0Q9 4 5 -16Z"/><path stroke="none" fill="#eba878" d="M-6 -14Q-14 -6 -11 6Q-9 -6 -4 -14Z"/><path fill="none" stroke="#f3d3a0" stroke-width="2" d="M-12.500 -2Q0 3 13 -2M-12 4Q0 9 12.500 4"/></g>' % jar + _lip(jar, 199, 64, 1.85) + _lip(foot.x, 195, 59, 1.4)


## Cofre que se entreabre: aquí va lo que se descubre al levantarse la tapa, con el pulpo que vive dentro.
func _open_chest(x: float) -> String:
	return _shade(x, 201, 78) + '<g transform="translate(%.1f 200) scale(.72)"><path fill="#2a1a26" stroke="#402c36" stroke-width="2.800" d="M-31 -26V-45Q0 -52 31 -45V-26Z"/><path fill="#ffd35c" stroke="#a86a2c" stroke-width="1.600" d="M-28 -26Q-22 -34 -14 -31Q-4 -37 6 -32Q18 -37 28 -26Z"/><path fill="#e8804f" stroke="#6b2f35" stroke-width="2.400" d="M-4 -26Q-6 -47 13 -48Q31 -47 29 -26Z"/><path fill="none" stroke="#ffb98a" stroke-width="2.200" stroke-linecap="round" d="M0 -36Q3 -44 10 -45"/><g stroke="#402c36" stroke-width="1.600"><circle cx="7" cy="-37" r="5" fill="#fff"/><circle cx="19" cy="-37" r="5" fill="#fff"/></g><circle cx="6" cy="-37" r="2.400" fill="#241b30"/><circle cx="18" cy="-37" r="2.400" fill="#241b30"/><use xlink:href="#chest"/></g>' % x + _lip(x, 200, 84)


## Racimo de arrecife: rocas detrás, un coral alto y dos o tres piezas bajas delante.
func _cluster(x: float, i: int) -> String:
	var s := _shade(x, 204, 190)
	var hues := [["#f28c6b", "#a94b48", "#ffc89a"], ["#ffbd77", "#b9713f", "#ffe7b0"], ["#e36565", "#8f3550", "#ffa694"]]
	for j in 3:
		s += stand("stone", x + (j - 1) * 46.0 + rng.randf_range(-9, 9), 196.0 + j % 2 * 2.5, rng.randf_range(1.25, 1.9) if j == 1 else rng.randf_range(0.9, 1.3))
	var order := [0, 1, 2, 3]
	order.append(order.pop_at(rng.randi() % 4))
	for j in 3:
		var at: float = x + [-34.0, 6.0, 42.0][j] + rng.randf_range(-8, 8)
		var k := rng.randf_range(1.5, 1.95) if j == 1 else rng.randf_range(1.0, 1.35)
		var y := 193.0 if j == 1 else 198.0
		var kind: int = order[(i + j) % 4]
		if kind == 0 or (kind == 1 and j == 1):
			var c: Array = hues[(i + j) % 3]
			for style: Array in [["twig", 'stroke="#5b2a40" stroke-width="13"'], ["twig", 'stroke="%s" stroke-width="8.5"' % c[1]], ["twig", 'stroke="%s" stroke-width="5.5" transform="translate(-1 -.6)"' % c[0]], ["tips", 'fill="%s"' % c[2]]]:
				var sc := depth(y) * k
				s += '<g transform="translate(%.1f %.1f) scale(%.3f)"><use xlink:href="#%s" %s/></g>' % [at, y, sc, style[0], style[1]]
		else:
			s += stand(["twig", "brain", "tubes", "anemone"][kind], at, y + 2.0, k * 1.08)
	if i % 3 == 0:
		var chest := x + 76.0 if i == 0 else (x - 44.0 if _wreck_x < 500 else x - 66.0)
		s += contact(chest, 201, 40)
		s += '<g transform="translate(%.1f 200) rotate(%.0f) scale(.6)"><use xlink:href="#chest"/><use xlink:href="#lid"/></g>' % [chest, rng.randf_range(-9, 9)]
	# Arena que muerde la base para que nada parezca pegado encima.
	s += '<path fill="#ead9b0" d="M%.0f 206Q%.0f 194 %.0f 197.500T%.0f 196.500T%.0f 198T%.0f 206Z"/>' % [x - 96, x - 62, x - 30, x + 22, x + 62, x + 100]
	return s + (contact(x - 70.0, 215, 16, "#5a4630", 0.24) + stand("star5", x - 70.0, 211, 1.0) if i % 3 == 1 else "")


## Orilla cercana fija: arena mojada, charcos y lo que deja la marea. El agua va en `near`.
func _shoreline() -> String:
	var s := '<path fill="#a3865f" opacity=".45" d="M-210 610Q-60 596 110 606T420 600T760 608T1080 598T1360 606V770H-210Z"/><path fill="#8b7052" opacity=".5" d="M-210 626Q40 612 300 622T800 618T1360 624V770H-210Z"/><path fill="none" stroke="#fff6da" stroke-width="2.400" stroke-linecap="round" stroke-dasharray="210 60 90 130" opacity=".45" d="M-210 609Q-60 595 110 605T420 599T760 607T1080 597T1360 605"/>'
	var x := -184.0
	while x < 1330:
		var y := rng.randf_range(603, 616)
		var kind := rng.randi_range(0, 2)
		s += contact(x, y + 4, 38, "#5a4630", .28)
		s += stand(["star5", "shell", "snail"][kind], x, y, rng.randf_range(.85, 1.16) if kind == 0 else rng.randf_range(1.2, 1.75))
		if kind:
			s += '<path fill="#b0926a" d="M%.1f %.1fq10 -7 20 -3t18 0q1 7 -18 6t-20 -3Z"/>' % [x - 20, y + 7]
		if rng.randf() < .46:
			s += _wrack(Vector2(x + 38, y + 3), .91)
		x += rng.randf_range(109, 306)
		if x < 1352 and rng.randf() < .64:
			s += '<g transform="translate(%d %d) scale(%.2f 1)"><path fill="#6fb0ae" stroke="#8b7052" stroke-width="2.500" d="M-52 0Q-42 -6 -12 -6T39 -3Q75 3 19 6Q6 10 -16 5T-52 0"/><path fill="#a6e0d6" d="M-44 -1Q-34 -5 -10 -5T30 -3Q-8 -2 -44 -1Z"/><path stroke="#effffb" stroke-width="1.800" stroke-linecap="round" d="M-24 0H4M12 1H22"/></g>' % [x, rng.randi_range(612, 622), rng.randf_range(0.35, 1.25)]
			x += rng.randf_range(88, 154)
	return s


# ================================================================ lo que se mueve

## La ola encaja cada TILE, pero la espuma solo se repite al pasar la serie completa.
func _strip(id: String, height: float, body: String, y: float, parent: Node, foam: Array = [[]]) -> Node2D:
	var row := Node2D.new()
	row.position = Vector2(EXTENT.position.x, y)
	parent.add_child(row)
	var tiles: Array[Texture2D] = []
	for group: Array in foam:
		var spray := ""
		for b: Array in group:
			spray += _foam(b[0], b[1], b[2], b[3])
		tiles.append(piece(id, Vector2(TILE, height + 12), '<g transform="translate(0 12)">%s</g>' % (body + spray)))
	for i in ceili(EXTENT.size.x / TILE) + tiles.size():
		var tile := sprite(tiles[i % tiles.size()], Vector2(i * TILE, -12), TILE, row)
		tile.centered = false
	return row


func _crest(front: bool) -> Node2D:
	var parts := [[9.0, 3, 0.4], [6.0, 5, 2.0]] if front else [[8.0, 2, 1.1], [7.0, 5, 0.3]]
	var d := _wave(30.0, parts)
	var body := '<defs><linearGradient id="c" gradientUnits="userSpaceOnUse" x1="0" y1="8" x2="0" y2="90"><stop stop-color="%s"/><stop offset=".26" stop-color="%s"/><stop offset=".46" stop-color="%s" stop-opacity="0"/></linearGradient></defs>' % ([_hex(_sea[1]), _hex(_sea[1].lerp(_sea[2], 0.45)), _hex(_sea[2])] if front else [_hex(_sea[2].lightened(0.1)), _hex(_sea[2]), _hex(_sea[2])])
	body += '<path stroke="none" fill="url(#c)" d="%sV90H-12Z"/>' % d
	if not front:
		return _strip("cresta_b", 90, body + '<path stroke="%s" stroke-width="3" d="%s"/>' % [_hex(_sea[1]), d], _top - 27.0, far)
	body += '<path transform="translate(0 13)" stroke="%s" stroke-width="5" opacity=".75" d="%s"/>' % [_hex(_sea[1].lightened(0.35)), _wave(30.0, [[8.0, 3, 0.1], [5.0, 5, 1.6]])]
	body += '<path stroke="%s" stroke-width="10" d="%s"/><path stroke="#f7fffd" stroke-width="6.500" d="%s"/>' % [_hex(_sea[2]), d, d]
	return _strip("cresta_a", 90, body, _top - 22.0, far, [
			[[60, 24, .65, 1], [148, 16, .86, 2]], [[92, 28, .53, 0], [305, 19, .82, 1]],
			[[40, 23, .44, 2], [191, 28, .79, 0], [247, 26, .38, 1]], [[142, 18, .68, 2]]])


func build() -> void:
	# Luz que se cuela y barre despacio.
	motes(piece("haz", Vector2(64, 64), '<defs><linearGradient id="h" x2="0" y2="1"><stop stop-color="#fff" stop-opacity="0"/><stop offset="1" stop-color="#fff"/></linearGradient></defs><path stroke="none" fill="url(#h)" d="M16 0H48V64H16Z"/>'), 8, """
	float w = 16.0 + 30.0 * r1;
	VERTEX = vec2(VERTEX.x * w - (VERTEX.y + 0.5) * 56.0, VERTEX.y * 150.0);
	at = vec2(-160.0 + i * 205.0 + 26.0 * sin(seconds * 0.16 + i * 2.0), %.1f);
	alpha = 0.16 * (0.55 + 0.45 * sin(seconds * 0.35 + i * 1.7));
""" % (_top + 85.0), far, Color("eafff9"))
	_crests.append(_crest(false))
	# Dos bancos que rodean el pecio y el templo; se abren cuando la ballena sopla.
	motes(piece("banco", Vector2(64, 40), '<path stroke="none" fill="#123d56" d="M4 21Q18 6 42 17L60 8L56 21L60 34L42 25Q18 36 4 21"/><path stroke="none" fill="#7fc3c6" d="M9 23Q22 34 40 25Q24 25 9 23Z"/><circle stroke="none" cx="14" cy="18" r="2.500" fill="#eafff9"/>'), 24, """
	float t = mod(seconds, %.1f);
	float scare = smoothstep(%.1f, %.1f, t) * (1.0 - smoothstep(%.1f, %.1f, t));
	float a = seconds * 0.42 + i * 0.27;
	at = vec2((i < 12.0 ? 330.0 : 822.0) + (92.0 + 34.0 * scare) * sin(a) + r1 * 42.0, 112.0 + (24.0 + 9.0 * scare) * cos(a) + r2 * 25.0);
	turn = atan(-26.0 * sin(a), 92.0 * cos(a)) + 3.14159;
	size = 12.0 + r1 * 11.0;
	VERTEX.y *= 0.62;
""" % [STORY, MEET, MEET + 0.6, MEET + 2.5, MEET + 5.0], far)
	_whale_alive()
	_duck = sprite(piece("patito", Vector2(120, 112), """
<path fill="#ffd23f" d="M14 62Q8 48 20 50Q34 58 48 54Q44 48 44 38Q44 12 70 12Q96 12 96 38Q96 48 90 55Q104 64 102 80Q98 102 62 102Q22 102 14 62Z"/>
<path stroke="none" fill="#e09a26" d="M90 58Q100 66 98 80Q94 98 62 98Q34 98 23 80Q50 92 74 86Q92 80 90 58ZM84 50Q93 44 92 32Q96 48 86 55Z"/>
<path stroke="none" fill="#fff0a0" d="M50 34Q52 18 68 17Q56 24 55 38ZM18 56Q26 62 38 62Q28 68 21 66Z"/>
<path fill="#f5bd2e" stroke-width="5" d="M34 68Q52 58 74 68Q70 86 52 86Q40 86 34 68Z"/>
<path fill="#f2803c" stroke-width="5" d="M92 34Q112 32 114 40Q110 50 92 47Z"/><path stroke-width="3" d="M95 41H108"/>
<circle stroke="none" cx="80" cy="32" r="6.500" fill="#241b30"/><circle stroke="none" cx="78" cy="29.500" r="2.200" fill="#fff"/><circle stroke="none" cx="84" cy="46" r="5" fill="#f28c6b" opacity=".7"/>""", 7.0), Vector2(-400, 0), 34, far)
	_spout = sprite(piece("chorro", Vector2(120, 120), """
<path stroke="#5fb3c4" stroke-width="5" fill="#dffcf8" d="M48 120Q54 70 46 46Q30 28 18 50Q10 62 6 50Q8 16 38 18Q52 4 64 16Q92 6 106 34Q114 50 112 60Q104 64 98 50Q84 32 74 48Q66 72 72 120Z"/>
<path stroke="none" fill="#a9e6e6" d="M62 120Q60 70 66 44Q76 26 94 38Q82 32 74 46Q66 72 72 118Z"/><g stroke="#5fb3c4" stroke-width="3" fill="#fff"><circle cx="16" cy="72" r="5"/><circle cx="104" cy="76" r="6"/><circle cx="94" cy="94" r="3.500"/></g>""", 5.0), Vector2.ZERO, 34, far)
	_spout.offset.y = -60
	far.move_child(_spout, _duck.get_index())
	_crests.append(_crest(true))
	motes(piece("pompa", Vector2(32, 32), '<circle cx="16" cy="16" r="12.500" stroke="#e2ffff" fill="#d4ffff" fill-opacity=".18"/><circle cx="11.500" cy="21" r="3.200" stroke="none" fill="white"/>', 2.4), 34, """
	float h = fract(seconds * (0.05 + 0.05 * r1) + r2);
	at = vec2(-200.0 + 1552.0 * r1 + 7.0 * sin(i + seconds), 188.0 - h * %.1f);
	size = 3.5 + r2 * r2 * 9.0;
	alpha = 0.8 * smoothstep(0.0, 0.1, h) * (1.0 - smoothstep(0.9, 1.0, h));
""" % (178.0 - _top), far)
	if _storm:
		_jellyfish()
	_reef_life()
	_near_water()


## Yubarta: garganta estriada, tubérculos en el morro, percebes y una cola que ondula con todo el cuerpo.
func _whale_alive() -> void:
	var skin := ""
	for q: Vector2 in [Vector2(30, 74), Vector2(42, 62), Vector2(58, 53), Vector2(76, 46), Vector2(48, 76), Vector2(66, 66), Vector2(30, 88), Vector2(54, 90)]:
		skin += '<circle stroke="none" cx="%.1f" cy="%.1f" r="3.600" fill="#143f57"/><circle stroke="none" cx="%.1f" cy="%.1f" r="2.600" fill="#6fb0bd"/>' % [q.x, q.y + 0.8, q.x - 0.4, q.y - 0.4]
	for q: Vector3 in [Vector3(98, 33, 5), Vector3(108, 30, 4), Vector3(104, 40, 3.6), Vector3(90, 39, 3), Vector3(34, 113, 4), Vector3(42, 118, 3.2), Vector3(262, 50, 3), Vector3(438, 24, 3)]:
		skin += '<path stroke="#6d5c50" stroke-width="1.400" fill="#efe1c4" d="M%.1f %.1fl%.1f %.1fh%.1fl%.1f %.1fz"/><circle stroke="none" cx="%.1f" cy="%.1f" r="%.1f" fill="#6d5c50"/>' % [q.x - q.z, q.y + q.z * 0.6, q.z * 0.5, -q.z * 1.2, q.z, q.z * 0.5, q.z * 1.2, q.x, q.y - q.z * 0.3, q.z * 0.26]
	_whale = sprite(piece("yubarta", Vector2(460, 194), """
<g stroke="#123951" transform="translate(0 12)">
<path fill="#2a6581" d="M10 84C8 44 70 22 150 26C196 28 222 40 242 47Q250 38 262 40Q262 50 272 55C304 63 342 64 372 58C388 54 398 44 406 30C416 14 434 8 454 9C442 20 440 34 428 46Q418 53 415 61C430 66 442 78 446 92Q449 106 442 117C426 104 410 94 396 86Q384 80 370 80C330 92 300 94 266 100C224 126 160 142 100 134C42 128 12 116 10 84Z"/>
<path stroke="none" fill="#1c4a63" d="M122 103C180 108 226 98 262 80C300 82 340 78 372 70C396 72 424 86 443 108L441 114C426 103 410 93 396 85Q384 79 370 79C330 91 300 93 266 99C222 125 160 140 100 132C130 126 152 114 122 103Z"/>
<path stroke="none" fill="#a4d3c6" d="M13 96C42 108 88 114 124 104C172 112 222 110 264 98C222 125 160 141 98 133C48 127 18 117 13 96Z"/><path stroke="none" fill="#6ba6a4" d="M156 110C192 112 230 108 262 99C222 124 160 140 104 133C132 129 150 122 156 110Z"/>
<path stroke="#4a8389" stroke-width="1.900" d="M20 104Q70 120 156 115M28 112Q76 129 164 121M44 121Q90 136 172 126M72 129Q112 137 160 131"/>
<path stroke-width="3" d="M12 95C42 108 88 114 122 103Q132 98 133 90"/>
<path stroke="none" fill="#5b9db0" d="M22 72C34 46 96 30 162 35C116 37 70 48 48 70Q32 84 22 72Z"/><path stroke="none" fill="#5b9db0" d="M382 58Q404 48 412 30Q422 16 442 13Q426 24 422 38Q410 56 382 58ZM246 46Q252 41 259 43Q258 50 264 54Z"/>
<path stroke="#bfe6e8" stroke-width="4" d="M42 56Q62 43 86 38M98 48Q108 45 116 45"/>
<g stroke="none" fill="#4a8ba2"><path d="M176 48q9 -5 16 0q8 1 6 6q-9 5 -15 1q-9 0 -7 -7ZM206 58q7 -3 11 1q4 4 -3 6q-9 1 -8 -7ZM188 68q5 -3 9 0q2 5 -4 5q-6 0 -5 -5ZM232 62q6 -3 10 1q0 5 -6 4q-5 -1 -4 -5ZM300 70q6 -2 9 1q-1 4 -5 3ZM326 71q4 -2 6 1q-2 3 -6 -1Z"/></g>
<path stroke="#7fb3c2" stroke-width="1.800" d="M284 66L296 74M290 63L302 71"/>
<path stroke="#143f57" stroke-width="2" d="M400 76Q418 80 432 96M404 52Q418 40 430 22"/>
<path fill="#17445a" stroke-width="3" d="M112 27Q124 17 138 26Q126 31 112 27Z"/>
<path stroke="#17445a" stroke-width="3" d="M84 66Q98 56 118 64"/><path stroke="#17445a" stroke-width="2" d="M88 97Q102 103 117 94M122 74Q127 79 125 86"/>
<ellipse cx="104" cy="80" rx="13" ry="14" fill="#f4fffb" stroke-width="3"/><path stroke="none" fill="#cfe3e4" d="M92 78Q93 68 104 67.500T116 78Q104 71 92 78Z"/>
%s</g>""" % skin, 3.0), Vector2.ZERO, 406, far)
	var bend := Shader.new()
	bend.code = """shader_type canvas_item;
uniform float seconds;
void fragment() {
	float u = max(UV.x - 0.40, 0.0) / 0.60;
	COLOR = texture(TEXTURE, UV + vec2(0.0, 0.075 * u * u * sin(seconds * 1.5 - u * 1.3)));
}"""
	var mat := ShaderMaterial.new()
	mat.shader = bend
	_whale.material = mat
	_moving.append(mat)
	_pupil = sprite(piece("pupila", Vector2(40, 40), '<circle stroke="none" cx="20" cy="20" r="18" fill="#10263a"/><circle stroke="none" cx="14" cy="13" r="6" fill="#fff"/><circle stroke="none" cx="26" cy="27" r="3" fill="#7fbccb"/>'), Vector2(-126, -3), 16, _whale)
	_eyelid = sprite(piece("parpado", Vector2(40, 40), '<ellipse stroke="none" cx="20" cy="20" rx="18" ry="19" fill="#2a6581"/><path stroke="none" fill="#5b9db0" d="M5 14Q12 2 24 3Q13 7 9 17Z"/><path stroke="#123951" stroke-width="4" d="M3 24Q20 46 37 24"/>', 3.0), Vector2(-140.5, -20), 29, _whale)
	_eyelid.centered = false
	_fin = sprite(piece("pectoral", Vector2(112, 100), '<g stroke="#123951"><path fill="#20516a" d="M6 14Q28 1 49 13Q59 14 62 24Q73 26 75 38Q86 41 87 54Q98 59 100 74Q106 86 98 91Q74 86 54 68Q22 46 6 14Z"/><path stroke="none" fill="#a4d3c6" d="M16 28Q40 48 60 60Q82 72 97 88Q74 84 55 66Q30 48 16 28Z"/><path stroke="none" fill="#5b9db0" d="M12 14Q30 6 46 16Q56 18 58 27Q68 30 70 40Q46 20 12 14Z"/></g>', 3.0), Vector2(-66, 22), 104, _whale)
	_fin.centered = false
	_fin.offset = Vector2(-10, -12)


## Lo que late en el arrecife: laminarias, una tapa de cofre y su burbuja.
func _reef_life() -> void:
	var roots := ""
	for i in KELP: # Tres matas junto a los racimos, nunca en fila.
		var x: float = _clusters[[1, 3, 4, 5][i % 4]] + [-62.0, 39.0, -50.0, 58.0][i % 4] + rng.randf_range(-15, 15)
		roots += "%svec2(%.1f, %.1f)" % ["" if i == 0 else ", ", x, rng.randf_range(197, 200)]
	motes(piece("laminaria", Vector2(64, 120), '<g transform="matrix(1 0 0 -1 0 120)" stroke="#1f4b50"><ellipse cx="34" cy="115" rx="29" ry="5" stroke="none" fill="#40323a" opacity=".3"/><path fill="#3f8f72" d="M28 114Q20 92 30 70Q38 46 24 26Q22 12 32 4Q46 16 42 40Q48 66 40 86Q36 104 40 114Z"/><path fill="#2f6f5c" d="M10 115Q14 108 27 109Q34 103 42 109Q53 109 55 115Q36 119 10 115Z"/><path stroke="none" fill="#79c08a" d="M30 108Q25 92 33 72Q42 46 28 25Q27 15 32 9Q34 30 40 42Q36 66 34 84Q31 98 33 108Z"/><path fill="#3f8f72" d="M30 78Q12 74 8 56Q24 56 33 68ZM41 60Q56 54 58 38Q46 38 40 50Z"/></g>', 4.0), KELP, """
	vec2 roots[%d] = {%s};
	float up = 0.5 - VERTEX.y;
	size = 40.0 + 26.0 * r1;
	VERTEX.x = VERTEX.x * 0.5 + 0.20 * up * up * sin(seconds * 1.1 + i * 0.8 - up * 1.6);
	at = roots[INSTANCE_ID] - vec2(0.0, size * 0.5);
""" % [KELP, roots], near)
	_gulp = sprite(piece("burbujas", Vector2(60, 90), '<g stroke="#e8ffff" fill="#d4ffff" fill-opacity=".35"><circle cx="24" cy="66" r="13"/><circle cx="42" cy="36" r="9"/><circle cx="24" cy="14" r="6"/></g><g stroke="none" fill="#fff"><circle cx="19" cy="61" r="3.500"/><circle cx="39" cy="33" r="2.500"/></g>', 3.0), Vector2(_chest_x, 160), 20, near)
	_lid = sprite(piece("tapa", Vector2(80, 60), '<g transform="translate(40 56)">%s</g>' % _symbol("lid"), 2.8), Vector2(_chest_x - 24.0, 180), 57.6, near)
	_lid.offset = Vector2(34, -2)


## Cuerpo de un símbolo de REEF, para reutilizarlo como pieza suelta.
static func _symbol(id: String) -> String:
	var from := REEF.find('<g id="%s"' % id)
	return REEF.substr(from, REEF.find("\n", from) - from)


func _jellyfish() -> void:
	motes(piece("medusa", Vector2(100, 120), '<g transform="matrix(1 0 0 -1 0 120)" stroke="#5a3f9a" stroke-width="3"><circle stroke="none" cx="50" cy="46" r="46" fill="#8fe6ff" opacity=".16"/><path stroke="#d9c7ff" stroke-width="4" d="M34 54Q24 72 36 84T32 112M46 56Q54 74 44 90T48 116M58 56Q50 72 60 86T54 108M69 54Q60 72 72 82T70 104"/><path fill="#ad91ff" d="M17 54C15 4 85 4 83 54Q74 62 66 54Q58 63 50 54Q42 63 34 54Q26 62 17 54Z"/><path stroke="none" fill="#7f63cf" d="M64 17Q84 28 80 53Q74 59 66 51Q72 34 64 17Z"/><path stroke="none" fill="#e2d5ff" d="M25 40Q26 22 42 17Q34 26 33 42Z"/><path stroke="#5a3f9a" stroke-width="3" d="M42 38V42M58 38V42M46 47Q50 50 54 47"/></g>'), 4, """
	float x[4] = {-110.0, 96.0, 806.0, 1100.0};
	float pulse = sin(seconds * 1.3 + i * 1.6);
	size = 46.0 + 16.0 * r1;
	VERTEX *= vec2(0.83 - 0.05 * pulse, 1.0 + 0.07 * pulse);
	VERTEX.x += 0.06 * (VERTEX.y + 0.5) * sin(seconds * 0.9 + i);
	at = vec2(x[INSTANCE_ID] + 16.0 * sin(seconds * 0.3 + i), 92.0 + 13.0 * cos(seconds * 0.5 + i * 1.4) - 4.0 * pulse);
""", far)


## Agua de la orilla cercana: sube, se para y se retira.
func _near_water() -> void:
	var deep := Color("4297aa")
	if _storm:
		deep = Color("47679f")
	var d := _wave(32.0, [[11.0, 3, 0.0], [8.0, 5, 1.2]])
	var d2 := _wave(52.0, [[9.0, 3, 0.8], [6.0, 5, 0.2]])
	var d3 := _wave(74.0, [[7.0, 2, 0.8], [6.0, 5, 2.2]])
	var body := '<path stroke="#8b7052" stroke-width="16" stroke-opacity=".35" d="%s"/><path stroke="none" fill="%s" d="%sV180H-12Z"/>' % [d, _hex(deep.lightened(0.24)), d]
	body += '<path stroke="none" fill="%s" d="%sV180H-12Z"/><path stroke="%s" stroke-width="4" d="%s"/>' % [_hex(deep), d2, _hex(deep.lightened(0.5)), d2]
	body += '<path stroke="none" fill="%s" d="%sV180H-12Z"/><path stroke="%s" stroke-width="3" d="%s"/>' % [_hex(deep.darkened(0.26)), d3, _hex(deep.lightened(0.22)), d3]
	for i in 2: # mar abierto: solo se ve en pantallas altas
		var swell := _wave(98.0 + i * 26.0, [[7.0, 2 + i, 2.0 + i * 1.7], [5.0, 5, 0.6 + i]])
		body += '<path stroke="none" fill="%s" d="%sV180H-12Z"/><path stroke="%s" stroke-width="2.500" stroke-dasharray="70 24 130 40" opacity=".8" d="%s"/>' % [_hex(deep.darkened(0.34 + i * 0.08)), swell, _hex(deep.lightened(0.08)), swell]
	body += '<path stroke="%s" stroke-width="12" d="%s"/><path stroke="#fbfff8" stroke-width="8" d="%s"/>' % [_hex(deep.lightened(0.62)), d, d]
	_shore = _strip("orilla", 180, body, 612, near, [
			[[68, 26, 1.12, 2], [152, 16, .62, 1], [319, 20, .84, 0]], [[120, 30, .67, 1], [239, 24, 1.21, 0]],
			[[197, 30, .93, 2], [254, 26, .45, 0]], [[43, 22, .62, 2], [154, 16, 1.12, 1], [340, 30, .59, 0]]])


func move(_delta: float) -> void:
	_crests[0].position.x = EXTENT.position.x - fposmod(-time * 6.0, TILE)
	_crests[1].position.x = EXTENT.position.x - fposmod(time * 9.0, TILE * 4)
	_crests[1].position.y = _top - 22.0 + 1.6 * sin(time * 0.8)
	_shore.position.x = EXTENT.position.x - fposmod(time * 7.0, TILE * 4)
	_shore.position.y = (608.0 if _tide else 616.0) + 6.0 * cos(TAU * time / 7.0)

	var t := fposmod(time, STORY)
	var rise := beat(STORY, MEET - 3.2, 2.0, 2.4, 3.4)
	var blow := beat(STORY, MEET, 0.35, 0.9, 1.0)
	var breath := beat(STORY, MEET - 0.9, 0.6, 0.1, 0.3) # se encoge justo antes de soplar
	_whale.position = Vector2(582.0 + 62.0 * sin(TAU * (time - MEET) / STORY), _top + 81.0 + 5.0 * sin(time * 0.72) - 13.0 * rise + 6.0 * breath)
	_whale.rotation = 0.03 * cos(time * 0.72) + 0.10 * rise
	_whale.scale = Vector2.ONE * 406.0 / 460.0 * Vector2(1.0 - 0.02 * breath, 1.0 + 0.05 * breath)
	var blink := maxf(beat(7.3, 3.0, 0.12, 0.06, 0.22), 0.45 * breath)
	_eyelid.scale.y = _eyelid.scale.x * (0.14 - 0.06 * rise + 0.96 * blink)
	_fin.rotation = 0.14 * sin(time * 1.3 + 0.8) - 0.35 * blow
	# El patito frena sobre el espiráculo y da un pequeño bote al volver al agua.
	var splash := beat(STORY, MEET + 2.15, .16, .04, .34)
	var drift := 476.0 + (t - MEET) * 80.0
	drift -= 115.0 * smoothstep(MEET, MEET + 2.2, t)
	_spout.position = _whale.transform * Vector2(-106, -56)
	drift = lerpf(drift, _spout.position.x, blow * .8)
	_duck.position = Vector2(drift, _top - 12.0 + 2.5 * sin(time * 1.9) - (4.0 if _tide else 10.0) * blow + 5.0 * splash)
	_duck.rotation = .1 * sin(time * 1.6) - .55 * blow + .32 * splash
	_duck.visible = drift > -260 and drift < 1400
	# La pupila busca al patito mientras está a la vista.
	var gaze := (_whale.transform.affine_inverse() * _duck.position - _pupil.position).normalized() if _duck.visible and _duck.position.x < 760.0 else Vector2(-0.7, 0.35)
	_pupil.offset = _pupil.offset.lerp(gaze * 8.0, 0.08)
	_spout.scale = Vector2(0.30, 0.34 * blow)
	_spout.visible = blow > 0.02

	# El pulpo entreabre el cofre, mira y se le escapan tres burbujas.
	var peek := beat(18.0, 5.0, 0.7, 2.2, 0.35)
	_lid.position = Vector2(_chest_x - 24.5, 180.0)
	_lid.rotation = -.50 * peek
	var up := clampf((fposmod(time - 5.8, 18.0)) / 4.5, 0.0, 1.0)
	_gulp.position = Vector2(_chest_x + 10.0 + 4.0 * sin(time * 2.0), 168.0 - 105.0 * up)
	_gulp.modulate.a = smoothstep(0.0, 0.08, up) * (1.0 - smoothstep(0.8, 1.0, up))
