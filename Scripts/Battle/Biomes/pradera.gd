extends Biome
## Valle de labranza: el paisaje de la portada llevado al combate. Molino, granja o depósito al fondo según
## la partida; en la segunda ronda cae la tarde y se enciende la ventana. Un tractor se cala junto a una vaca
## que pasta, y las rodadas del camino son suyas.

const DAY := {
	"sky": ["#49bcec", "#8fd6ea", "#fff1bb"], "sun": ["#fff1a7", "#fff8cf"], "peak": ["#b3d8d2", "#86b9bd", "#568f94", "#427b87"],
	"snow": "#eef7ec", "woods": ["#5b928c", "#397372", "#285d58"], "lawn": ["#b6d26b", "#86b553"], "road": ["#eccb8c", "#d9ab66", "#bb904f"],
	"bush": ["#2b573d", "#305b41", "#477a44", "#63934a"], "light": "#ffffff", "cloud": Color.WHITE,
}
const DUSK := {
	"sky": ["#4d6fb4", "#e79a86", "#ffd58c"], "sun": ["#ffc36b", "#ffe3a0"], "peak": ["#c9a5b4", "#96849f", "#6d6b8d", "#565a7f"],
	"snow": "#ffdcc0", "woods": ["#6a6a86", "#465a70", "#2f4a58"], "lawn": ["#c3b463", "#8f9c50"], "road": ["#e9b981", "#cf9560", "#a6744a"],
	"bush": ["#2a4240", "#2f4a42", "#4a6644", "#6f7d48"], "light": "#ffd9a0", "cloud": Color(1.0, 0.83, 0.76),
}
const CLOUD := preload("res://Assets/Frontline/cloud.svg")

const SYMBOLS := """
<g id="fir"><path fill="#644739" d="M-4 60H4V78H-4Z"/><path d="M0 0L-14 26L-8 25L-22 46L-14 45L-29 66H29L14 45L22 46L8 25L14 26Z"/><path fill="#102e42" opacity=".19" d="M0 0L14 26L8 25L22 46L14 45L29 66H3L-2 47L6 47L-2 26L3 27Z"/><path fill="#e8ffd0" opacity=".24" d="M0 0L-14 26L-8 25L-4 18ZM-8 25L-22 46L-14 45L-6 34ZM-14 45L-29 66H-18L-9 54Z"/></g>
<g id="grove"><use xlink:href="#fir" transform="translate(0 21) scale(.8)"/><use xlink:href="#fir" transform="translate(34 -1) scale(1.13)"/><use xlink:href="#fir" transform="translate(66 14) scale(.94)"/><use xlink:href="#fir" transform="translate(99 3) scale(1.12)"/><use xlink:href="#fir" transform="translate(135 19) scale(.88)"/></g>
<g id="bush"><path stroke-width="4" stroke-linejoin="round" d="M-10 84Q-22 20 32 28C50 -13 104 -7 113 31Q168 14 166 76L146 102H20Z"/></g>
<g id="tuft"><path d="M-14 0Q-12 -10 -19 -18Q-8 -14 -6 -3Q-7 -18 -2 -28Q4 -16 3 -3Q7 -15 17 -19Q12 -9 13 0Z"/></g>
<g id="pebbles"><path fill="#9c6a3c" opacity=".30" d="M-17 2l7 -3h15l5 3zM10 5l4 -2h6l2 2z"/><path fill="#fff1ba" opacity=".6" d="M-13 -1l5 -3h9l4 3zM12 3l3 -2h3l2 2z"/></g>
<g id="dust"><path fill="#ab7742" d="M-9 0l6 -2l6 2zM9 3l4 -2l6 2z"/><path fill="#ffe4a0" d="M-4 2h10l4 2H-3ZM20 5l5 -3l3 2z"/></g>
<g id="flower"><path fill="none" stroke="#1f3b33" stroke-width="5" d="M0 0Q2 -9 0 -17"/><path fill="none" stroke="#7ba653" stroke-width="2.2" d="M0 0Q2 -9 0 -17"/><path fill="#6b9a4c" stroke="#1f4636" stroke-width="1.6" d="M0 1Q-11 2 -13 -7Q-3 -8 0 1Q2 -9 12 -8Q11 2 0 1Z"/><g stroke="#4a3436" stroke-width="2"><circle cx="-5" cy="-20" r="4.5"/><circle cx="5" cy="-20" r="4.5"/><circle cx="0" cy="-26" r="4.5"/></g><circle cx="0" cy="-20" r="3.5" fill="#ffc64a"/></g>
"""

var _p := DAY
var _landmark := 0
var _landmark_x := 0.0
var _clouds: Array[Sprite2D] = []
var _rotor: Sprite2D
var _birds: Sprite2D
var _balloon: Sprite2D
var _tractor: Sprite2D
var _wheels: Array[Sprite2D] = []
var _smoke: Sprite2D
var _cow: Sprite2D
var _cow_head: Sprite2D
var _cow_tail: Sprite2D
var _cow_faces: Array[Texture2D] = [] ## Ojos abiertos y cerrados
var _stop := 0.0
var _soil := RandomNumberGenerator.new() ## Azar propio del suelo: retocarlo no mueve árboles ni valla


func _init() -> void:
	name = "Pradera"


func chalk() -> Color:
	return Color("6b4a2e")


func back_svg() -> String:
	_p = DUSK if turn == 1 else DAY
	_landmark = rng.randi() % 3
	_landmark_x = rng.randf_range(210, 420) if rng.randf() < 0.5 else rng.randf_range(740, 940)
	_stop = 432 if _landmark_x > 576 else 724
	_soil.seed = hash([rng.seed, "suelo"])
	var sun_x := 1152.0 - _landmark_x + rng.randf_range(-60, 60)
	var sun_y := 116.0 if turn == 1 else 66.0
	var s := """<defs><linearGradient id="sky" x2="0" y2="1"><stop stop-color="%s"/><stop offset=".62" stop-color="%s"/><stop offset="1" stop-color="%s"/></linearGradient></defs>
<path fill="url(#sky)" d="M-200 -110H1352V210H-200Z"/>""" % _p.sky
	for ring in [[104, 0.10], [82, 0.16], [66, 0.26]]:
		s += '<circle cx="%.0f" cy="%.0f" r="%d" fill="#fff5b8" opacity="%.2f"/>' % [sun_x, sun_y, ring[0], ring[1]]
	return s + '<circle cx="%.0f" cy="%.0f" r="50" fill="%s"/><circle cx="%.0f" cy="%.0f" r="33" fill="%s"/>' % [
			sun_x, sun_y, _p.sun[0], sun_x - 10, sun_y - 12, _p.sun[1]]


func land_svg() -> String:
	var s := "<defs>%s" % SYMBOLS
	s += '<linearGradient id="lawn" x2="0" y2="1"><stop stop-color="%s"/><stop offset="1" stop-color="%s"/></linearGradient>' % _p.lawn
	s += '<linearGradient id="road" x2="0" y2="1"><stop stop-color="%s"/><stop offset="1" stop-color="%s"/></linearGradient></defs>' % [_p.road[0], _p.road[1]]
	s += _range(118, 38, 150, _p.peak[0], "") + _range(134, 46, 118, _p.peak[1], _p.snow) + _range(158, 40, 88, _p.peak[2], _p.snow)
	s += _pastures()
	s += '<path fill="url(#lawn)" d="M-200 178Q200 172 576 177T1352 174V760H-200Z"/>'
	s += '<path fill="#1d4a3c" opacity=".20" d="M-200 178Q200 172 576 177T1352 174V188Q900 184 576 190T-200 190Z"/>'
	s += '<path fill="#e3be7e" d="M%.1f 184q-2 14 -34 26h41q20 -11 6 -26Z"/>' % _landmark_x
	s += _landmark_svg()
	s += '<g fill="%s" opacity=".55">%s</g>' % [_p.woods[1], strew(["tuft"], 46, 186, 204, 0.55)]
	s += '<path fill="%s" d="M-200 212Q220 201 576 205T1352 198V600H-200Z"/>' % _p.road[2]
	s += '<path fill="url(#road)" d="M-200 221Q220 210 576 214T1352 207V600H-200Z"/>'
	s += _earth() + strew(["dust"], 116, 222, 572, 1, 'opacity=".42"') + _fringe() + _bank()
	s += '<g fill="%s">%s</g>' % [_p.lawn[1], _verge()]
	s += contact(_stop+118,187,44)
	s += _trees() + _fence()
	# Borde cercano: arbustos de la portada con flores.
	var hedge := ""
	for i in 198:
		hedge += "L%d %.1f" % [i*8-210, _hedge(i*8-210)]
	s += '<path fill="%s" d="M%sV770H-210Z"/>' % [_p.bush[0], hedge.substr(1)]
	var x := -230.0
	while x < 1370.0:
		s += '<g transform="translate(%.0f %.0f) scale(%.2f)">' % [x, rng.randf_range(604, 617), rng.randf_range(0.8, 1.0)]
		s += '<use xlink:href="#bush" fill="%s" stroke="#1c3b36"/>' % _p.bush[2]
		s += '<path fill="%s" d="M36 32Q61 -17 104 25Q73 8 36 32ZM6 50Q10 33 30 35Q16 38 6 50Z"/>' % _p.bush[3]
		s += '<path fill="%s" d="M-6 81Q6 39 56 56Q93 16 117 62Q160 53 164 93L144 105H20Z"/></g>' % _p.bush[1]
		x += rng.randf_range(112, 140)
	s += '<path fill="%s" d="M-210 681Q-161 628 -113 656T4 655T115 650T230 655T342 658T480 657T574 661T693 650T803 653T944 664T1047 653T1175 657T1266 659T1360 652V770H-210Z"/>' % _p.bush[1]
	# Dos filas más de matas: solo se ven en pantallas altas.
	for row in 2:
		x = -260.0 + row*64
		while x < 1370.0:
			var k := rng.randf_range(1.0,1.2) + row*.1
			s += '<g transform="translate(%.0f %.0f) scale(%.2f)"><use xlink:href="#bush" fill="%s" stroke="#1c3b36"/>' % [x, 652+row*46+rng.randf_range(-7,7), k, _p.bush[2]]
			s += '<path fill="%s" d="M36 32Q61 -17 104 25Q73 8 36 32ZM6 50Q10 33 30 35Q16 38 6 50Z"/><path fill="%s" d="M-6 81Q6 39 56 56Q93 16 117 62Q160 53 164 93L144 105H20Z"/></g>' % [_p.bush[3],_p.bush[1]]
			x += rng.randf_range(118,150)*k
	for i in 23:
		s += '<g fill="%s">%s</g>' % [["#fff4cf", "#ff9d8a", "#ffd45c"][rng.randi() % 3],
				stand("flower", i*68-182+rng.randf_range(-19,19), rng.randf_range(621, 677), 0.9)]
	return s


## Cordillera con caras en sombra y nieve en las cumbres.
func _range(base: float, low: float, step: float, color: String, snow: String) -> String:
	var tops: Array[Vector2] = []
	var x := -260.0
	while x < 1440.0:
		tops.append(Vector2(x, base - rng.randf_range(low * 0.35, low * 1.5)))
		x += step * rng.randf_range(0.8, 1.25)
	var d := "M-260 200"
	var shade := ""
	var caps := ""
	for i in tops.size():
		var p := tops[i]
		d += "L%.0f %.0f" % [p.x, p.y]
		if i + 1 < tops.size():
			var q := (p + tops[i + 1]) * 0.5 + Vector2(0, low * 0.8)
			d += "L%.0f %.0f" % [q.x, q.y]
			shade += "M%.0f %.0fL%.0f %.0fL%.0f 200Z" % [p.x, p.y, q.x, q.y, p.x - 14]
			if snow != "" and p.y < base - low * 0.8:
				caps += "M%.0f %.0fL%.0f %.0fL%.0f %.0fL%.0f %.0fL%.0f %.0fZ" % [p.x, p.y, p.x + 17, p.y + 14, p.x + 5, p.y + 11, p.x - 4, p.y + 17, p.x - 16, p.y + 13]
	var s := '<path fill="%s" d="%sL1440 200Z"/><path fill="#1f3b63" opacity=".13" d="%s"/>' % [color, d, shade]
	return s + ('<path fill="%s" opacity=".85" d="%s"/>' % [snow, caps] if caps != "" else "")


## Matas en los dos bordes del camino.
func _verge() -> String:
	var s := ""
	for i in 52:
		s += stand("tuft", rng.randf_range(-200, 1352), rng.randf_range(201, 209), rng.randf_range(0.6, 0.9))
		# En macollas por delante del talud, con el pie escondido tras el seto.
		s += _hedge_tuft(-190 + (i % 9)*181 + rng.randf_range(-42,42), rng.randf_range(0.6, 1.0))
	return s


## Altura del seto cercano en cada x. De aquí nace todo lo que asoma por detrás de él.
func _hedge(x: float) -> float:
	return 607 + 5*cos(x*.0628) + 2*sin(x*.021)


func _hedge_tuft(x: float, k: float) -> String:
	return stand("tuft", x, _hedge(x) + 5, k)


func _pastures() -> String:
	var grass := ["#a9cb86","#8db56f","#ddcf81","#719c60"] if not turn else ["#b9a574","#938c65","#dfa86c","#67795b"]
	var s := """<defs><linearGradient id="mist" x2="0" y2="1"><stop stop-color="#f8efdc" stop-opacity="0"/><stop offset="1" stop-color="#f8efdc" stop-opacity=".55"/></linearGradient></defs>
<path fill="url(#mist)" d="M-200 87H1352V155H-200Z"/>
<path fill="%s" d="M-200 127Q-31 93 164 129T483 124Q665 82 913 137Q1124 93 1352 129V183H-200Z"/>
<path fill="%s" d="M-200 125Q-87 105 0 111L88 161H-200ZM410 146Q572 97 725 114Q566 127 570 172ZM846 147Q1041 94 1196 113Q1040 123 1033 172Z"/>
<path fill="%s" d="M-61 116Q3 100 149 128L189 164L44 153ZM576 117Q609 111 665 112L579 134L517 132ZM990 130L1117 113L1040 132L958 149Z"/>
<path fill="%s" d="M-200 145Q48 123 255 147T719 139Q791 110 996 148T1352 126V195H-200Z"/>""" % grass
	for row in 2:
		var x := -250.0
		s += '<g fill="%s">' % _p.woods[row]
		while x < 1380:
			var k := rng.randf_range(.36,.7)+row*.11
			s += '<use xlink:href="#grove" transform="translate(%d %d) scale(%.2f)"/>' % [x,164+row*16-k*72,k]
			x += k*143+rng.randf_range(24,118)
		s += '<path d="M-200 %dq257 -14 484 1t489 0t579 -2V191H-200Z"/></g>' % (155+row*12)
	return s


## Racimo de hojas: contorno ondulado e irregular alrededor de una elipse.
func _leaves(at: Vector2, size: Vector2) -> String:
	var lobes := maxi(6, int((size.x+size.y)*.42))
	var points: Array[Vector2] = []
	var turned := rng.randf()*TAU
	for i in lobes:
		points.append(Vector2.from_angle(turned+(i+rng.randf_range(-.24,.24))*TAU/lobes)*rng.randf_range(.84,1.02))
	var d := "M%.1f %.1f" % [at.x+points[0].x*size.x, at.y+points[0].y*size.y]
	for i in lobes:
		var next := points[(i+1) % lobes]
		var bulge := (points[i]+next)*.5*1.42
		d += "Q%.1f %.1f %.1f %.1f" % [at.x+bulge.x*size.x, at.y+bulge.y*size.y, at.x+next.x*size.x, at.y+next.y*size.y]
	return d + "Z"


## Copas por racimos (x, y, radio x, radio y) en px, con el pie del tronco en (0, 0): roble, fresno y árbol joven.
const CROWNS := [
	[[26,-41,13,9],[-29,-37,12,8],[21,-55,17,13],[-22,-54,17,13],[3,-49,13,9],[8,-68,17,12],[-7,-73,15,11]],
	[[13,-43,12,10],[-14,-50,11,10],[12,-62,14,12],[-7,-68,15,13],[8,-82,12,11],[-3,-92,9,8]],
	[[12,-31,10,8],[-10,-36,12,10],[7,-45,12,10],[-3,-53,9,7]],
]


func _tree(x: float, y: float, k: float, kind: int) -> String:
	var green := ["#2f6140","#4b8345","#72a74d","#a5cb61"] if not turn else ["#36503f","#5a6d43","#8a884a","#d0ac58"]
	var ink := "#2c3b35"
	var s := contact(x+6*k,y+1,[74,52,44][kind]*k,"#1d3a33",.3)
	# Tronco con raíces abiertas; las ramas llegan a los racimos bajos y se ven por el hueco de la copa.
	s += '<g transform="translate(%.1f %.1f) scale(%.2f %.2f)" stroke-linejoin="round">' % [x,y,k*[1.0,.8,.62][kind],k*[1.0,1.1,.72][kind]]
	s += """<path fill="#80604a" stroke="#3b2d2c" stroke-width="2" d="M-5 -29L-24 -41L-22 -44L-4 -36L-5 -52H5L5 -38L20 -50L23 -47L6 -28Q5 -13 9 -6Q13 -1 20 1Q11 4 6 1Q4 5 -1 4Q-3 1 -6 1Q-12 4 -19 2Q-11 -1 -8 -7Q-5 -14 -5 -29Z"/>
<path fill="#5b4339" d="M1 -40L4 -38L4 -28Q3 -12 7 -5Q10 -1 14 1Q8 2 5 -1Q1 -8 1 -20Z"/><path fill="none" stroke="#a98562" stroke-width="1.5" stroke-linecap="round" d="M-3 -29Q-3 -14 -6 -6M-1 -14V-8"/></g>"""
	var crown: Array = CROWNS[kind]
	var shapes: Array[String] = []
	for c: Array in crown:
		shapes.append(_leaves(Vector2(x+c[0]*k,y+c[1]*k),Vector2(c[2],c[3])*k))
	var whole := "".join(shapes)
	s += '<path fill="%s" stroke="%s" stroke-width="4" stroke-linejoin="round" d="%s"/><path fill="%s" d="%s"/>' % [ink,ink,whole,green[0],whole]
	# La luz funde los racimos en una sola copa; la sombra queda en los huecos y por debajo.
	var lit := ""
	var sunny := ""
	var shine := ""
	var folds := ""
	for i in crown.size():
		var c: Array = crown[i]
		var at := Vector2(x+c[0]*k,y+c[1]*k)
		var size := Vector2(c[2],c[3])*k
		lit += _leaves(at-size*Vector2(.12,.20),size*Vector2(.92,.88))
		var top := _leaves(at-size*Vector2(.18,.42),size*Vector2(.72,.44))
		var tip := _leaves(at-size*Vector2(.34,.58),size*Vector2(.40,.22))
		if i % 2 == 0 or i > crown.size()-3:
			sunny += top
		if i > crown.size()-4:
			shine += tip
		for j in 4:
			var leaf := at + Vector2(rng.randf_range(-.55,.6),rng.randf_range(.0,.62))*size
			folds += "M%.1f %.1fq%.1f %.1f %.1f 0q%.1f %.1f %.1f 0Z" % [leaf.x,leaf.y,3.2*k,3.4*k,6.4*k,-3.2*k,1.2*k,-6.4*k]
	s += '<path fill="%s" d="%s"/><path fill="%s" d="%s"/><path fill="%s" d="%s"/><path fill="%s" d="%s"/>' % [green[1],lit,green[0],folds,green[2],sunny,green[3],shine]
	# La hierba se come las raíces.
	for i in 8:
		s += '<use xlink:href="#tuft" fill="%s" transform="translate(%.1f %.1f) scale(%.2f)"/>' % [_late(["#7fa84a","#94bb55"][i % 2]),x+(i-3.5)*5.5*k+rng.randf_range(-2,2),y+4*k+rng.randf_range(1,3),rng.randf_range(.36,.56)*k]
	return s


func _trees() -> String:
	var s := ""
	var first := rng.randi() % 3
	for g in 6:
		var x: float = [-139,48,440,700,980,1210][g] + rng.randf_range(-32,24)
		for j in 3:
			var kind: int = (first+g+[0,2,1][j]) % 3
			var k := rng.randf_range(.72,1.0)
			x += rng.randf_range(20,34) + [14,3,0][kind]
			var piece_svg := _tree(x,[184,190,186][j]+rng.randf_range(-1,2),k,kind)
			# Se dibuja siempre (mismo azar en las dos rondas), pero solo se planta donde no estorba.
			if absf(x-_landmark_x) < 104 or absf(x-_stop) < 82 or absf(x-_stop-118) < 66 or (g*2+first+1) % 3 == j:
				continue
			s += piece_svg
	return s


## Color del suelo a la hora de la ronda.
func _late(hex: String) -> String:
	var c := Color(hex)
	return "#" + Color(c.r*.95, c.g*.87, c.b*.9).to_html(false) if turn else hex


func _earth() -> String:
	# 1. Manchas grandes: tierra húmeda, tierra pisada y hierba rala que entra desde los bordes.
	var s := ""
	for i in 11:
		var y := lerpf(250,548,(i*.618+.2) - floorf(i*.618+.2))
		var at := Vector2(-150 + i*133 + _soil.randf_range(-50,50), y)
		var size := Vector2(_soil.randf_range(190,330), _soil.randf_range(26,40)) * depth(y)
		s += '<g fill="%s" opacity="%.2f"><path d="%s"/><path d="%s"/></g>' % [_late("#9a642f" if i % 2 else "#fff0bd"), .085 if i % 2 else .16,
				_blob(at,size), _blob(at+Vector2(size.x*.12,size.y*.1),size*.68)]
	for i in 12:
		var top := i % 2 == 0
		var at := Vector2(-170 + i*138 + _soil.randf_range(-40,40), _soil.randf_range(216,224) if top else _soil.randf_range(566,574))
		s += '<path fill="%s" opacity=".26" d="%s"/>' % [_p.lawn[1], _blob(at, Vector2(_soil.randf_range(70,130), 11.0 if top else 17.0))]
	# 2. Rodadas del tractor, con el dibujo del neumático abriéndose hacia la cámara.
	var side := 1.0 if _landmark_x < 576 else -1.0
	var tread := _tread(Vector2(_landmark_x-20,213), Vector2(_landmark_x-side*60,330), Vector2(_landmark_x+side*330,590))
	tread += _tread(Vector2(576-side*820,372), Vector2(576+side*20,268), Vector2(576+side*860,318))
	s += '<path fill="#fff0bd" opacity=".26" transform="translate(0 1.7)" d="%s"/><path fill="%s" opacity=".21" d="%s"/>' % [tread, _late("#8a5529"), tread]
	# Tierra rastrillada: haces de surcos cortos y paralelos.
	var dark := ""
	var light := ""
	for i in 34:
		var y := lerpf(228,566,pow((i+.5)/34,1.15))
		var x := -180 + fposmod(i*611.0,1500) + _soil.randf_range(-40,40)
		var k := depth(y)
		for j in _soil.randi_range(3,5):
			var w := _soil.randf_range(38,92)*k
			var p := Vector2(x+_soil.randf_range(-16,16)*k, y+j*6.5*k)
			dark += "M%.1f %.1fq%.1f %.1f %.1f 0q%.1f %.1f %.1f 0Z" % [p.x-w*.5,p.y,w*.45,-5*k,w,-w*.55,-1.2*k,-w]
			light += "M%.1f %.1fq%.1f %.1f %.1f 0q%.1f %.1f %.1f 0Z" % [p.x-w*.4,p.y+1.6*k,w*.4,-1.4*k,w*.8,-w*.4,1.0*k,-w*.8]
	s += '<path fill="%s" opacity=".17" d="%s"/><path fill="#fff0bd" opacity=".34" d="%s"/>' % [_late("#8a5529"),dark,light]
	# 3. Marcas pequeñas: briznas de paja en montoncitos y dos paseos de gallina.
	var straw := ""
	for i in 21:
		var y := _soil.randf_range(222,262) if i % 3 == 0 else _soil.randf_range(500,570) if i % 3 == 1 else _soil.randf_range(262,500)
		var x := _soil.randf_range(-180,1330)
		for j in 5:
			var a := _soil.randf_range(-.5,.5)
			var l := _soil.randf_range(5,11)*depth(y)
			straw += "M%.1f %.1fl%.1f %.1f" % [x+_soil.randf_range(-19,19),y+_soil.randf_range(-6,6),l*cos(a),l*sin(a)*.6]
	s += '<path fill="none" stroke="#fff0b0" stroke-width="1.5" stroke-linecap="round" opacity=".6" d="%s"/>' % straw
	var prints := ""
	for walk in 2:
		var p := Vector2(_soil.randf_range(120,420)+walk*520, 540 if walk else 244)
		var way := -.55 if walk else .5
		for j in 13:
			var k := depth(p.y)
			way += _soil.randf_range(-.2,.2)
			var step := Vector2(cos(way),sin(way)*.5)
			var foot := p + Vector2(-step.y,step.x*.5)*(5 if j % 2 else -5)*k
			for toe: float in [-.6,0,.6,PI]:
				var d := Vector2(cos(way+toe),sin(way+toe)*.5)*(3.0 if toe == PI else 7.0)*k
				prints += "M%.1f %.1fl%.1f %.1f" % [foot.x,foot.y,d.x,d.y]
			p += step*17*k
	return s + '<path fill="none" stroke="%s" stroke-width="1.7" stroke-linecap="round" opacity=".34" d="%s"/>' % [_late("#8a5529"),prints]


## Mancha de tierra en jirones: tiras tumbadas de largo desigual que se solapan. Nunca una forma cerrada limpia.
func _blob(at: Vector2, size: Vector2) -> String:
	var d := ""
	for i in 9:
		var v := (i-4)/4.5
		var w := size.x*sqrt(1-v*v)*_soil.randf_range(.72,1.25)
		var h := size.y*.19*_soil.randf_range(.8,1.3)
		var x := at.x - w + size.x*_soil.randf_range(-.16,.16)
		var y := at.y + v*size.y
		d += "M%.1f %.1fQ%.1f %.1f %.1f %.1fT%.1f %.1fQ%.1f %.1f %.1f %.1fT%.1f %.1fZ" % [x,y, x+w*.4,y-h*1.7, x+w,y-h, x+w*2,y+h*.3, x+w*1.5,y+h*1.8, x+w*.9,y+h, x,y]
	return d


## Dos ruedas de tacos en espiga sobre una curva. El suelo se ve tumbado: lo vertical mide el 45 %.
func _tread(from: Vector2, bend: Vector2, to: Vector2) -> String:
	var flat := Vector2(1,.45)
	var d := ""
	var t := 0.0
	while t < 1.0:
		var p := from.lerp(bend,t).lerp(bend.lerp(to,t),t)
		var speed := ((bend-from).lerp(to-bend,t)*2)/flat
		var k := depth(p.y)
		var ahead := speed.normalized()
		var across := ahead.orthogonal()
		for side: float in [-1,1]:
			if sin(t*21+side*.7)+.8*sin(t*8.3+from.x) > .85:
				continue # la rodada se borra a trechos
			var c := p + across*flat*side*27*k
			var a := across*flat*7.5*k
			var f := ahead*flat*5*k
			var b := ahead*flat*3.6*k
			for q: Vector2 in [c-a, c+f, c+a, c+a+b, c+f+b, c-a+b]:
				d += ("L" if q != c-a else "M") + "%.1f %.1f" % [q.x,q.y]
			d += "Z"
		t += 8.5*k/speed.length()
	return d


## La hierba vuela un poco sobre el camino: fleco, su sombra y un filo de tierra con luz.
func _fringe() -> String:
	var d := "M-210 190"
	var x := -210.0
	while x < 1365:
		var edge := lerpf(210,200,(x+200)/1552) - 5*sin((x+200)/1552*PI)
		d += "L%.1f %.1fL%.1f %.1f" % [x,edge+_soil.randf_range(1,3),x+_soil.randf_range(2,7),edge+_soil.randf_range(3,8)]
		x += _soil.randf_range(5,15)
	d += "V190Z"
	var s := '<path fill="none" stroke="#fbe2a6" stroke-width="2" opacity=".8" d="M-200 221Q220 210 576 214T1352 207"/>'
	s += '<path fill="%s" transform="translate(1 2)" d="%s"/><path fill="%s" d="%s"/>' % [_late("#7f9c48"),d,_p.lawn[0],d]
	for i in 26:
		var at := Vector2(_soil.randf_range(-190,1340), _soil.randf_range(213,219) if i % 2 else _soil.randf_range(560,571))
		for j in 3:
			s += stand("pebbles", at.x+j*18, at.y+_soil.randf_range(-3,3), .95-j*.17)
	return s


## Canto cercano: el camino se corta en un talud con capas, cantos y raíces que se pierde entre los arbustos.
func _bank() -> String:
	var lip := ""
	var x := -210.0
	while x < 1370:
		lip += "L%.0f %.1f" % [x, 578+2.6*sin(x*.011+1.2)+1.4*sin(x*.037)]
		x += 20
	lip = "M" + lip.substr(1)
	var s := ""
	for layer in 3:
		s += '<path fill="%s" transform="translate(%d %d)" d="%sV640H-230Z"/>' % [_late(["#a56d3c","#85553a","#653f34"][layer]),layer*37,[0,8,18][layer],lip]
	var roots := ""
	for i in 40:
		var r := _soil.randf_range(2,4.6)
		var at := Vector2(-200+i*40+_soil.randf_range(-15,15), _soil.randf_range(586,600))
		s += '<path fill="%s" d="M%.1f %.1fl%.1f %.1fh%.1fl%.1f %.1fl%.1f %.1fZ"/><path fill="#fff0c4" opacity=".4" d="M%.1f %.1fl%.1f %.1fh%.1fl%.1f %.1fZ"/>' % [
				_late(["#c69a66","#b98a5c","#a98d74"][i % 3]),at.x-r*1.5,at.y,r*.7,-r,r*1.3,r*.9,r*1.1,-r*.9,r*.8,at.x-r*1.2,at.y-r*.3,r*.5,-r*.6,r*1.1,-r*.5,r*.6]
		if i % 3 == 0:
			roots += "M%.1f 581q%.1f 5 -1 9t%.1f 10m%.1f -9q5 1 6 5" % [at.x+18,_soil.randf_range(-7,7),_soil.randf_range(-6,6),_soil.randf_range(-3,3)]
	s += '<path fill="none" stroke="%s" stroke-width="1.8" stroke-linecap="round" opacity=".8" d="%s"/>' % [_late("#c08a5a"),roots]
	return s + '<path fill="none" stroke="#ffe7ad" stroke-width="2.8" d="%s"/>' % lip


## Valla rústica: postes torcidos, travesaños de tronco, uno partido y otro caído.
func _fence() -> String:
	var start := rng.randf_range(28,68) if _landmark_x > 576.0 else rng.randf_range(895,933)
	var wood := [_late("#a58562"),_late("#7c6049"),_late("#c0a27a"),"#57443a"]
	var feet: Array[Vector2] = []
	for i in 7:
		feet.append(Vector2(start+i*43+rng.randf_range(-6,6), 201+rng.randf_range(-1.5,1.5)))
	var rails := ""
	for i in 6:
		for row in 2:
			var a := feet[i] + Vector2(-3,[-19,-9][row]+rng.randf_range(-2,2))
			var b := feet[i+1] + Vector2(3,[-19,-9][row]+rng.randf_range(-2,2))
			if i == 3 and row == 0: # descolgado: un extremo toca la hierba
				b = feet[i+1] + Vector2(-5,1)
			if i == 1 and row == 1: # partido
				rails += _rail(a,a.lerp(b,.42)+Vector2(0,3.5),wood) + _rail(b,a.lerp(b,.66)+Vector2(0,2),wood)
			else:
				rails += _rail(a,b,wood)
	var s := rails
	for i in 7:
		var tall := rng.randf_range(23,30)
		var lean := rng.randf_range(-3,3)
		var p := feet[i]
		s += contact(p.x+1,p.y,12,"#1d3a33",.3)
		s += '<path fill="%s" stroke="%s" stroke-width="1.6" stroke-linejoin="round" d="M%.1f %.1fl%.1f %.1fl2.6 -3.2l2.2 1l2 3l%.1f %.1fZ"/>' % [wood[0],wood[3],p.x-3.6,p.y+1,lean,-tall,-lean+.8,tall-.8]
		s += '<path fill="%s" d="M%.1f %.1fl%.1f %.1fl2.2 1.6l%.1f %.1fZ"/>' % [wood[1],p.x+1.2,p.y,lean,-tall,-lean+.6,tall-1.6]
		s += '<path fill="none" stroke="%s" stroke-width="1" stroke-linecap="round" d="M%.1f %.1fl%.1f %.1fm2 6l%.1f 7"/>' % [wood[2],p.x-1.9,p.y-tall*.35,lean*.55,-tall*.55,-lean*.3]
		for j in 3:
			s += '<use xlink:href="#tuft" fill="%s" transform="translate(%.1f %.1f) scale(%.2f)"/>' % [_late(["#7fa84a","#6d9645"][j % 2]),p.x+(j-1)*6+rng.randf_range(-2,2),p.y+rng.randf_range(2,4),rng.randf_range(.26,.44)]
	return s


## Travesaño de `a` a `b`, algo combado y con la punta astillada en `b`.
func _rail(a: Vector2, b: Vector2, wood: Array) -> String:
	var way := signf(b.x-a.x)
	var sag := rng.randf_range(-1,1.6)
	var half := rng.randf_range(1.7,2.2)
	var m := (a+b)*.5+Vector2(0,sag)
	var s := '<path fill="%s" stroke="%s" stroke-width="1.5" stroke-linejoin="round" d="M%.1f %.1fQ%.1f %.1f %.1f %.1fL%.1f %.1fL%.1f %.1fL%.1f %.1fQ%.1f %.1f %.1f %.1fZ"/>' % [
			wood[0],wood[3],a.x,a.y-half,m.x,m.y-half,b.x,b.y-half*.8,b.x-way*2.5,b.y-.2,b.x+way*.8,b.y+.4,b.x-way*1.5,b.y+half*.9,m.x,m.y+half,a.x,a.y+half]
	s += '<path fill="none" stroke="%s" stroke-width="1.3" opacity=".85" d="M%.1f %.1fQ%.1f %.1f %.1f %.1f"/>' % [wood[1],a.x,a.y+half-.6,m.x,m.y+half-.6,b.x-way*2,b.y+half*.5]
	return s + '<path fill="none" stroke="%s" stroke-width=".9" opacity=".8" d="M%.1f %.1fL%.1f %.1f"/>' % [wood[2],a.lerp(m,.3).x,a.lerp(m,.3).y-half*.3+sag*.2,m.lerp(b,.5).x,m.lerp(b,.5).y-half*.3]


func _landmark_svg() -> String:
	var lit := "#ffdc75" if turn else "#72a5ac"
	var s := contact(_landmark_x,186,125 if _landmark == 1 else 76)
	s += '<g transform="translate(%.1f 186) scale(1.25)" stroke="#382832" stroke-width="2.3" stroke-linejoin="round">' % _landmark_x
	match _landmark:
		0:
			s += """<path fill="#efdcb7" d="M-23 -4L-15 -68H15L23 -4Z"/>
<path stroke="none" fill="#b89570" d="M3 -68H14L21 -4H7Z"/>
<path fill="none" stroke="#976c51" opacity=".64" stroke-width="1.1" d="M-17 -55H16M-18 -47H17M-19 -39H18M-19 -31H19M-20 -23H20M-21 -15H21"/>
<path fill="#9d4432" d="M-21 -64Q-19 -81 0 -84Q17 -82 21 -64Z"/>
<path fill="#de6742" stroke="none" d="M-19 -66Q-15 -80 1 -82L7 -66Z"/>
<path fill="#a99a86" d="M-24 -5V-12H24V-5Z"/>
<path fill="#784637" d="M-8 -4V-20Q0 -29 8 -20V-4Z"/><path stroke-width="1" d="M-3 -21V-5M2 -21V-5M-7 -14H7"/>
<path fill="%s" d="M-7 -48H7V-34H-7Z"/><path stroke-width="1.5" d="M0 -48V-34M-7 -41H7"/>
<path fill="#a99a86" d="M-27 1L-25 -6H-9V1ZM9 1V-6H25L27 1Z"/><path stroke-width="1" d="M-17 -6V1M17 -6V1M-9 -1H-26M9 -1H26"/><path fill="#8d7f70" d="M-9 1L-7 -4H7L9 1Z"/>""" % lit
		1:
			s += """<path fill="#b8503f" d="M-47 -4V-35L-18 -63L9 -35V-4Z"/>
<path stroke="#853a33" stroke-width="1.3" d="M-41 -40V-5M-34 -43V-5M-27 -50V-5M-20 -54V-5M-13 -50V-5M-6 -44V-5M1 -40V-5"/>
<path fill="#f1e3c0" d="M8 -4V-31H48V-4Z"/><path stroke="none" fill="#ba945f" d="M10 -30H47V-22H18V-6H10Z"/>
<path fill="#684443" d="M-54 -34L-19 -68L17 -34L10 -30L-19 -57L-47 -29ZM3 -28L15 -45H43L54 -28Z"/>
<path fill="none" stroke="#b97757" stroke-width="2" d="M-50 -35L-19 -65L11 -36M14 -41H44M10 -36H47M7 -31H50"/>
<path stroke-width="1.2" d="M22 -44V-41M35 -44V-41M15 -40V-36M29 -40V-36M42 -40V-36M21 -35V-31M35 -35V-31"/>
<path fill="#8b382e" stroke="#ffe2b2" d="M-31 -5V-27H-6V-5ZM-31 -27L-6 -5M-31 -5L-6 -27"/>
<path fill="%s" d="M19 -20H28V-10H19ZM34 -20H43V-10H34ZM-26 -45H-12V-33H-26Z"/>
<path stroke="#794037" stroke-width="1.5" d="M-19 -44V-34M-25 -39H-13"/><path fill="#8f8374" d="M-47 -5H48V0H-47Z"/><path stroke-width="1" d="M-36 -5V0M-22 -5V0M-8 -5V0M10 -5V0M24 -5V0M38 -5V0"/><path fill="#e2aa6d" stroke="none" d="M-45 -25L-41 -28L-43 -17L-46 -15ZM-4 -29L1 -32L0 -27Z"/>""" % lit
		2:
			s += """<path fill="none" stroke-width="6" d="M-18 -4L-12 -42M18 -4L12 -42M-16 -10L13 -33M16 -10L-13 -33"/>
<path fill="none" stroke="#ae7444" stroke-width="2.5" d="M-19 -4L-13 -42M17 -4L11 -42M-16 -11L13 -34M16 -11L-13 -34"/>
<path fill="#d79955" d="M-24 -42V-76H24V-42Q0 -36 -24 -42Z"/>
<path fill="#8e5238" stroke="none" d="M6 -75H23V-43L7 -41Z"/><path fill="#f0c482" stroke="none" d="M-22 -75H-14V-42L-22 -43Z"/>
<path stroke="#75422e" stroke-width="1.2" d="M-16 -74V-42M-8 -74V-42M0 -74V-41M8 -74V-42M16 -74V-42"/>
<path fill="#68717b" stroke-width="1.6" d="M-25 -69H25V-64H-25ZM-25 -52Q0 -49 25 -52V-47Q0 -44 -25 -47Z"/>
<path fill="#8f4135" d="M-29 -74L0 -92L29 -74Z"/><path fill="#ef8059" stroke="none" d="M-24 -75L0 -90L6 -75Z"/>
<path fill="#a99a86" d="M-25 1L-23 -6H-14L-12 1ZM12 1L14 -6H23L25 1Z"/>
<path fill="none" stroke-width="2" d="M26 1L22 -74M35 1L31 -74M26 -6H34M25 -14H34M25 -22H33M25 -30H33M24 -38H33M24 -46H32M23 -54H32M23 -62H31M22 -70H31"/>
<path fill="none" stroke-width="5" d="M0 -39V-1"/><path fill="none" stroke="#8b949a" stroke-width="2" d="M0 -38V-1"/><path fill="#a99a86" d="M-6 1L-4 -4H4L6 1Z"/>"""
	if turn and _landmark == 1:
		s += '<path fill="#6a4138" stroke="none" d="M34 -10Q34 -14 37 -14Q34 -18 38 -18Q42 -18 40 -14Q43 -14 43 -10Z"/>'
	s += '</g><g fill="%s">' % _late("#8db651")
	var wide: float = [36,64,40][_landmark]
	for i in 13:
		if absf(i-6) > 1:
			s += '<use xlink:href="#tuft" transform="translate(%.1f %.1f) scale(%.2f)"/>' % [_landmark_x+(i-6)/6.0*wide+_soil.randf_range(-3,3),_soil.randf_range(188,190),_soil.randf_range(.32,.55)]
	return s + '</g>'


func build() -> void:
	for i in 4:
		var back := i % 2 == 1
		var c := sprite(CLOUD, Vector2(30 + 355*i + rng.randf_range(-66,66), rng.randf_range(60,82) if back else rng.randf_range(12,48)), rng.randf_range(77,98) if back else rng.randf_range(115,167), far)
		c.modulate = _p.cloud * (Color(0.94, 0.97, 1.0, 0.75) if back else Color.WHITE)
		c.set_meta("speed", 3.0 if back else 6.5)
		_clouds.append(c)
	var flock := ""
	for p: Vector2 in [Vector2(4,20),Vector2(22,9),Vector2(43,19),Vector2(62,27),Vector2(87,16)]:
		flock += '<path stroke-width="2" d="M%d %dq3 -5 7 0q3 -5 7 0"/>' % [p.x,p.y]
	_birds = sprite(piece("bandada",Vector2(106,34),flock),Vector2.ZERO,96,near)
	var show_balloon := rng.randf() < .35
	var skin: String = ["#e85b4a", "#f0a53a", "#5a8fc4"][rng.randi() % 3]
	var start := rng.randf_range(490,650)
	if show_balloon or turn:
		_balloon = sprite(piece("globo" + skin, Vector2(120, 170), '<path fill="%s" d="M60 8Q112 10 112 62Q110 96 74 124H46Q10 96 8 62Q8 10 60 8Z"/><path stroke="none" fill="#fff1c9" d="M44 12Q28 60 50 122H70Q92 60 76 12Q60 8 44 12Z"/><path fill="#612c45" stroke="none" opacity=".3" d="M84 18Q109 61 66 121H74Q139 59 84 18Z"/><path stroke="#fff4cf" stroke-width="7" d="M24 50Q26 32 40 27"/><path stroke-width="4" d="M48 124L52 142M72 124L68 142"/><path fill="#9c6842" d="M48 142H72V160H48Z"/>' % skin), Vector2(start, 44), 49.0, far)
	if _landmark == 0:
		var sails := ""
		for i in 4:
			sails += """<g transform="translate(60 60) rotate(%d)">
<path stroke-width="5" d="M0 -51V0"/><path fill="#fff2d2" d="M-9 -53H8L5 -15H-7Z"/>
<path stroke="#ad714b" stroke-width="1.5" d="M-8 -44H7M-8 -35H6M-7 -26H6M-4 -52L-3 -15"/></g>""" % (i*90)
		sails += '<circle fill="#9a6644" stroke-width="3" cx="60" cy="60" r="7"/><circle fill="#d29a63" stroke="none" cx="58.5" cy="58" r="3"/>'
		_rotor = sprite(piece("aspas",Vector2(120,120),sails,2.4),Vector2(_landmark_x,102.25),120,near)
	_build_cow()
	_build_tractor()
	# Mata con hojas anchas al pie: gira desde la raíz, a 0,40 del centro. Va del revés porque `motes` la voltea.
	var blade := piece("hierba",Vector2(100,100),'''<g transform="translate(0 100) scale(1 -1)" stroke="#1c3b36" stroke-width="4"><path fill="#5d8f47" d="M46 92Q32 74 12 70Q38 64 53 92ZM54 92Q68 76 90 76Q64 64 49 92Z"/>
<path fill="#7fb055" d="M46 92Q40 60 24 40Q50 54 53 92ZM48 92Q48 48 40 12Q60 46 56 92ZM51 92Q58 48 74 22Q70 58 58 92Z"/><path fill="%s" d="M50 94Q34 100 28 88Q42 80 50 94Q58 80 74 88Q66 100 50 94Z"/></g>''' % _p.bush[3])
	motes(blade,18,"""
	float x = -196. + i*90. + 55.*r1;
	float gust = smoothstep(.5,1.,cos((seconds-x*.002)*.5712));
	turn = (.10+.14*gust)*sin(seconds*2.-x*.013);
	size = 30.+14.*r2;
	at = vec2(x+sin(turn)*size*.4,630.+r1*14.-cos(turn)*size*.4);
""",near,Color("d9c596") if turn else Color.WHITE)
	motes(FxArt.tex("disco"), 34, """
	at = vec2(mod(r1 * 1560.0 + seconds * (9.0 + 8.0 * r2), 1560.0) - 200.0, 210.0 + 400.0 * r2 + sin(seconds * (0.5 + r1) + i) * 16.0);
	size = 1.6 + 2.2 * r1;
	alpha = 0.55 * (0.5 + 0.5 * sin(seconds * 0.9 + i * 2.1));
""", near, Color("fff3c0") if turn == 0 else Color("ffd98a"))


func _build_cow() -> void:
	var tail := piece("vacaRabo",Vector2(24,40),'<path stroke-width="7" d="M7 6Q17 12 14 27"/><path stroke="#fbf1dc" stroke-width="2.6" d="M7 6Q17 12 14 27"/><path fill="#8a4f37" stroke-width="2.6" d="M10 25L18 26Q21 33 14 38Q8 33 10 25Z"/>')
	var body := """<path fill="#cbb69e" d="M39 47Q38 56 40 60L38 71H47L46 60L48 48ZM68 48Q65 56 68 60L66 71H75L74 60L77 48Z"/><path stroke="none" fill="#5d3f35" d="M39.5 67H45.5V70H39.5ZM67.5 67H73.5V70H67.5Z"/>
<path fill="#fbf1dc" d="M22 32Q22 22 36 21Q52 24 72 20Q90 20 91 36Q92 48 84 52Q64 58 40 54Q23 52 22 40Z"/>
<path stroke="none" fill="#dcc7ad" d="M24 43Q52 51 89 40Q89 48 83 51Q64 56 40 53Q26 51 24 43Z"/>
<path stroke="none" fill="#8a4f37" d="M43 23.5Q55 24 63 22.5Q69 33 58 39Q45 37 43 23.5ZM75 21.5Q88 22 89.5 34Q80 42 74 33Q71 27 75 21.5ZM36 44Q43 42 46 48Q42 54 35 51Z"/>
<path stroke="none" fill="#b8734d" d="M46 25L57 25Q55 32 49 32ZM77 23L85 26L78 31Z"/>
<path fill="#f2a79a" stroke-width="2.4" d="M58 54H70Q70 61 64 61Q58 61 58 54Z"/>
<path fill="#fbf1dc" d="M28 45Q26 55 29 60L27 71H37L36 60Q39 54 39 46ZM76 44Q75 55 78 60L76 71H86L85 60Q90 53 89 42Z"/><path stroke="none" fill="#6a4537" d="M28.5 66.5H35.5V70H28.5ZM77.5 66.5H84.5V70H77.5Z"/>"""
	_cow = sprite(piece("vaca",Vector2(100,84),body,3),Vector2.ZERO,64,near)
	_cow_tail = sprite(tail,Vector2(39,-15),24,_cow)
	_cow_tail.offset = Vector2(5,14)
	_cow_tail.show_behind_parent = true
	for eye: String in ['<circle fill="#291932" stroke="none" cx="17" cy="17" r="2.7"/><circle fill="#fff" stroke="none" cx="16.2" cy="16" r=".9"/>','<path stroke-width="2" d="M14 17q3 2 6 0"/>']:
		_cow_faces.append(piece("vacaCabeza",Vector2(50,46),"""<path fill="#fbf1dc" d="M27 13L47 13V36L29 32Z"/><path stroke="#b5473b" stroke-width="3.6" d="M38 14Q42 24 38 34"/><path fill="#ffc64a" stroke-width="2.4" d="M35 34h8l2 8H33Z"/>
<path fill="#e9c592" stroke-width="2.4" d="M18 10Q13 8 14 2Q18 6 24 7ZM29 8Q35 6 34 1Q38 7 34 12Z"/>
<path fill="#fbf1dc" d="M11 17Q13 8 23 8Q34 8 35 18L33 30Q30 36 22 36H12Q4 35 5 28Q6 23 10 22Z"/>
<path stroke="none" fill="#8a4f37" d="M23 9.5Q32 9 33.5 18L32 25Q24 24 23 9.5Z"/><path fill="#8a4f37" stroke-width="2.4" d="M33 13Q43 9 45 15Q42 21 34 19Z"/>
<path fill="#f5b7a5" stroke-width="2.4" d="M5 29Q5 23 12 23H19Q25 24 24 30Q23 36 14 36Q5 36 5 29Z"/>
<path stroke-width="2.4" d="M10 28v1M17 28v1"/>""" + eye,3))
	_cow_head = sprite(_cow_faces[0],Vector2(-20,-9),50,_cow)
	_cow_head.offset = Vector2(-17,-3)


func _build_tractor() -> void:
	var art := contact(45,82,64,"#20383b",.34) + """<path fill="#4f6f93" d="M27 50Q25 34 33 30L45 33L47 50Z"/><path fill="none" stroke-width="7" d="M42 36L54 40"/><path stroke="#e2a07c" stroke-width="3.6" d="M42 36L54 40"/>
<path fill="#e9ab84" d="M31 20H47V27Q46 33 38 33Q31 32 31 24Z"/><path fill="#8a4f37" stroke="none" d="M32 21H37V27H32Z"/><circle fill="#291932" stroke="none" cx="43" cy="24" r="1.5"/>
<path fill="#f0cd7c" d="M23 20Q30 15 31 8Q38 3 45 8Q46 15 55 20Q38 25 23 20Z"/><path stroke="#b5473b" stroke-width="3" d="M31 14Q38 17 46 14"/>
<path fill="#8f382e" d="M13 74V50H48V41H86L92 48V75Z"/>
<path fill="#d9503f" d="M46 64V44Q46 39 52 39H81L89 46V63Z"/><path stroke-width="4" d="M57 39L52 30"/>
<path fill="#ffb069" stroke="none" d="M50 45V42H79L83 46ZM17 52H40V55H17Z"/>
<path fill="#554143" d="M71 39V21H78V39Z"/><path stroke="none" fill="#8b7674" d="M72.5 24H74V37H72.5Z"/>
<path fill="#fabc59" d="M85 50H93V57H85Z"/><path stroke-width="2" d="M58 50V58M63 50V58M68 50V58"/>
<path fill="#5c4648" d="M22 69H94V75H22Z"/><path fill="#ea6144" d="M5 60Q22 33 46 57L41 61Q26 45 10 64Z"/>"""
	_tractor = sprite(piece("tractor",Vector2(100,100),art,3),Vector2.ZERO,77,near)
	var tyre := '<circle fill="#463648" cx="21" cy="21" r="17"/><path stroke-width="4.5" d="'
	for i in 12:
		var ray := Vector2.from_angle(i*TAU/12)
		tyre += "M%.1f %.1fL%.1f %.1f" % [21+ray.x*16,21+ray.y*16,21+ray.x*18.5,21+ray.y*18.5]
	tyre += '"/><circle stroke="#75616a" stroke-width="2" cx="21" cy="21" r="13.5"/><circle fill="#eeb04f" stroke-width="2.6" cx="21" cy="21" r="9.5"/><path stroke="#a86a34" stroke-width="3" d="M21 14V28M15 17.5L27 24.5M27 17.5L15 24.5"/><circle fill="#ffe0a0" stroke-width="1.6" cx="21" cy="21" r="2.6"/>'
	var wheel := piece("tractorRueda",Vector2(42,42),tyre,2.6)
	_wheels.append(sprite(wheel,Vector2(-24,17),39,_tractor))
	_wheels.append(sprite(wheel,Vector2(27,23),26,_tractor))
	_smoke = sprite(piece("vapor",Vector2(56,44),'<path fill="#fff2d5" stroke="#715952" d="M4 23Q0 14 9 12Q12 1 22 6Q34 1 36 13Q46 19 36 26Q22 34 16 26Q9 30 4 23Z"/><circle fill="#fff2d5" stroke="#715952" cx="45" cy="34" r="6"/>',2.7),Vector2.ZERO,36,near)


func move(delta: float) -> void:
	for c in _clouds:
		c.position.x += float(c.get_meta("speed")) * delta
		if c.position.x > 1440.0:
			c.position.x -= 1640.0
	if _balloon:
		_balloon.position += Vector2(3.2, sin(time * 0.5) * 1.6) * delta
		if _balloon.position.x > 1390:
			_balloon.position.x -= 1640
	if _rotor:
		_rotor.rotation = time*.55 + .42*sin(time*.5712) # la misma ráfaga que dobla las matas
	# El tractor se cala, tose humo dos veces, arranca y la bandada levanta el vuelo.
	var t := fposmod(time+11,26)
	var travel := minf(t,13) + maxf(t-15.5,0)
	var stalled := beat(26,1.75,.28,2.2,.34)
	var restart := beat(26,4.27,.23,.04,.48)
	var puff := beat(26,2.35,.53,.03,.35) + beat(26,3.48,.61,.09,.43)
	_tractor.position = Vector2(_stop+(travel-13)*96,169+stalled*sin(time*13)*.85)
	_tractor.rotation = -.11*restart+.018*stalled*sin(time*12)
	for i in 2:
		_wheels[i].rotation = travel*(6.4 if i == 0 else 9.6)
	_smoke.position = _tractor.position + Vector2(19-15*puff,-25-24*puff)
	_smoke.scale = Vector2.ONE*(.19+.45*puff)
	_smoke.modulate.a = puff
	var takeoff := beat(26,4.35,1.4,9,3)
	var flight := minf(t,12.0) + maxf(t-15.35,0)
	_birds.position = Vector2(_stop+68-(flight-12)*102,89+28*stalled-61*takeoff+7*sin(time*1.5))
	_birds.scale.y = .77+.21*sin(time*6)
	# La vaca deja de pastar para mirar la avería; el petardazo del arranque la hace brincar.
	var alert := beat(26,1.05,.8,5.6,1.8)
	var hop := beat(26,4.46,.15,.02,.2) + .35*beat(26,4.86,.1,0,.14)
	_cow.position = Vector2(_stop+118,168-10*hop)
	_cow.rotation = .07*hop
	_cow_head.rotation = lerpf(-.78+.07*sin(time*3.1), .05+.05*sin(time*1.3)-.1*restart, alert) + .32*hop
	_cow_head.texture = _cow_faces[1 if fposmod(time,4.3) < .14 else 0]
	_cow_tail.rotation = .16*sin(time*2.1)+.5*beat(7,2.2,.25,.05,.5)-.7*hop
