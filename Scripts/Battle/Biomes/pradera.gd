extends Biome
## Valle de maqueta: el paisaje de la portada llevado al combate. Molino, granja o depósito al fondo según
## la partida; en la segunda ronda cae la tarde y se enciende la ventana.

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
<g id="fir"><path d="M0 0L-14 26L-8 25L-22 46L-14 45L-29 66H29L14 45L22 46L8 25L14 26Z"/><path fill="#102e42" opacity=".19" d="M0 0L14 26L8 25L22 46L14 45L29 66H3L-2 47L6 47L-2 26L3 27Z"/><path fill="#e8ffd0" opacity=".12" d="M0 0L-14 26L-8 25L-4 18ZM-8 25L-22 46L-14 45L-6 34ZM-14 45L-29 66H-18L-9 54Z"/></g>
<g id="grove"><use xlink:href="#fir" transform="translate(0 21) scale(.8)"/><use xlink:href="#fir" transform="translate(34 -1) scale(1.13)"/><use xlink:href="#fir" transform="translate(66 14) scale(.94)"/><use xlink:href="#fir" transform="translate(99 3) scale(1.12)"/><use xlink:href="#fir" transform="translate(135 19) scale(.88)"/></g>
<g id="bush"><path stroke-width="7" stroke-linejoin="round" d="M-10 120V56Q0 21 32 28C50 -13 104 -7 113 31Q152 19 166 62V300H-10Z"/></g>
<g id="tuft"><path d="M-14 0Q-12 -10 -19 -18Q-8 -14 -6 -3Q-7 -18 -2 -28Q4 -16 3 -3Q7 -15 17 -19Q12 -9 13 0Z"/></g>
<g id="pebbles"><path fill="#9c6a3c" opacity=".30" d="M-17 2l7 -3h15l5 3zM10 5l4 -2h6l2 2z"/><path fill="#fff1ba" opacity=".6" d="M-13 -1l5 -3h9l4 3zM12 3l3 -2h3l2 2z"/></g>
<g id="rock"><path fill="#a58763" stroke="#5a4334" stroke-width="4" stroke-linejoin="round" d="M-24 0L-20 -15L-6 -24L13 -20L24 -6L22 0Z"/><path fill="#d3b68a" d="M-17 -14L-6 -21L10 -18L-2 -12Z"/></g>
<g id="ripple"><path fill="none" stroke="#a87a45" stroke-width="3" stroke-linecap="round" opacity=".28" d="M-60 0Q-20 -7 20 -2T74 -4"/></g>
<g id="post"><path stroke="#3a2a2a" stroke-width="3.5" stroke-linejoin="round" fill="#a9764a" d="M-5 0V-42L0 -47L5 -42V0Z"/></g>
<g id="flower"><path fill="none" stroke="#3f6b3c" stroke-width="3" d="M0 0Q2 -9 0 -17"/><g stroke="#4a3436" stroke-width="2"><circle cx="-5" cy="-20" r="4.5"/><circle cx="5" cy="-20" r="4.5"/><circle cx="0" cy="-26" r="4.5"/></g><circle cx="0" cy="-20" r="3.5" fill="#ffc64a"/></g>
"""

var _p := DAY
var _landmark := 0
var _landmark_x := 0.0
var _clouds: Array[Sprite2D] = []
var _rotor: Node2D
var _birds: Array[Sprite2D] = []
var _balloon: Sprite2D
var _blades: Array[Sprite2D] = []


func _init() -> void:
	name = "Pradera"


func chalk() -> Color:
	return Color("6b4a2e")


func back_svg() -> String:
	_p = DUSK if turn == 1 else DAY
	_landmark = rng.randi() % 3
	_landmark_x = rng.randf_range(210, 420) if rng.randf() < 0.5 else rng.randf_range(740, 940)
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
	for row in [[98.0, 0.70, _p.woods[0]], [106.0, 0.86, _p.woods[1]]]:
		s += '<g fill="%s">' % row[2]
		var x := -230.0 - rng.randf() * 60.0
		while x < 1370.0:
			s += '<use xlink:href="#grove" transform="translate(%.0f %.0f) scale(%.2f)"/>' % [x, row[0] + rng.randf_range(-5, 5) + 26.0, row[1]]
			x += 150.0 * row[1]
		s += '<path d="M-200 %.0fH1352V200H-200Z"/></g>' % (row[0] + 74.0)
	s += _landmark_svg()
	# Prado, arcén y camino ancho que se abre hacia quien mira.
	s += '<path fill="url(#lawn)" d="M-200 178Q200 172 576 177T1352 174V760H-200Z"/>'
	s += '<path fill="#1d4a3c" opacity=".20" d="M-200 178Q200 172 576 177T1352 174V188Q900 184 576 190T-200 190Z"/>'
	s += '<g fill="%s" opacity=".55">%s</g>' % [_p.woods[1], strew(["tuft"], 46, 186, 204, 0.55)]
	s += '<path fill="%s" d="M-200 214Q220 203 576 207T1352 200V590Q900 574 560 588T-200 594Z"/>' % _p.road[2]
	s += '<path fill="url(#road)" d="M-200 220Q220 209 576 213T1352 206V583Q900 567 560 581T-200 587Z"/>'
	s += '<path fill="#fff1c4" opacity=".20" d="M-200 330Q220 312 576 318T1352 306V348Q900 344 576 360T-200 372Z"/>'
	s += '<path fill="#8d5c33" opacity=".08" d="M-200 452Q220 434 576 440T1352 430V490Q900 480 576 496T-200 508Z"/>'
	s += strew(["ripple"], 34, 222, 570) + strew(["pebbles"], 62, 222, 574, 0.9)
	s += '<g fill="%s">%s</g>' % [_p.lawn[1], _verge()]
	s += _fence()
	# Borde cercano: arbustos de la portada con flores.
	s += '<path fill="%s" d="M-210 602Q-120 584 -40 598Q40 580 120 600Q210 582 300 602Q400 584 500 602Q600 584 700 602Q800 582 900 602Q1000 584 1100 600Q1220 582 1362 602V770H-210Z"/>' % _p.bush[0]
	var x := -230.0
	while x < 1370.0:
		s += '<g transform="translate(%.0f %.0f) scale(%.2f)">' % [x, rng.randf_range(594, 612), rng.randf_range(0.8, 1.0)]
		s += '<use xlink:href="#bush" fill="%s" stroke="#1c3b36"/>' % _p.bush[2]
		s += '<path fill="%s" d="M36 32Q61 -17 104 25Q73 8 36 32ZM6 50Q10 33 30 35Q16 38 6 50Z"/>' % _p.bush[3]
		s += '<path fill="%s" d="M-9 300V120Q6 39 56 56Q93 16 117 62Q160 53 166 100V300H-9Z"/></g>' % _p.bush[1]
		x += rng.randf_range(112, 140)
	for i in 16:
		s += '<g fill="%s">%s</g>' % [["#fff4cf", "#ff9d8a", "#ffd45c"][rng.randi() % 3],
				stand("flower", rng.randf_range(-190, 1342), rng.randf_range(606, 644), 0.9)]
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
		s += stand("tuft", rng.randf_range(-200, 1352), rng.randf_range(203, 212), rng.randf_range(0.6, 0.9))
		s += stand("tuft", rng.randf_range(-200, 1352), rng.randf_range(584, 600), rng.randf_range(0.8, 1.15))
	return s


func _fence() -> String:
	var start := rng.randf_range(-160, 60) if _landmark_x > 576.0 else rng.randf_range(820, 960)
	var s := '<path fill="none" stroke="#3a2a2a" stroke-width="7" d="M%.0f 184h270M%.0f 194h270"/><path fill="none" stroke="#c08d59" stroke-width="3.5" d="M%.0f 184h270M%.0f 194h270"/>' % [start, start, start, start]
	for i in 7:
		s += '<use xlink:href="#post" transform="translate(%.0f 205) scale(.62)"/>' % (start + i * 45.0)
	return s


func _landmark_svg() -> String:
	var lit: String = "#ffd76a" if turn == 1 else "#5b7f8c"
	var body: String = [
		# Molino: las aspas giran aparte.
		'<path fill="#e9d9b6" d="M-22 0L-15 -66H15L22 0Z"/><path stroke="none" fill="#b99f7a" d="M4 -66H15L22 0H8Z"/><path fill="#b4553f" d="M-19 -65Q0 -94 19 -65Z"/><path fill="%s" d="M-6 -48H6V-36H-6Z"/><path fill="#7a4d38" d="M-7 0V-20Q0 -27 7 -20V0Z"/>' % lit,
		# Granja.
		'<path fill="#b8503f" d="M-44 0V-34L-20 -56L6 -34V0Z"/><path fill="#f1e3c0" d="M6 0V-26H44V0Z"/><path fill="#6c4a45" d="M-50 -30L-20 -60L12 -30L6 -26L-20 -49L-44 -26ZM2 -24L10 -38H42L50 -24Z"/><path fill="#7c3a35" d="M-29 0V-22H-11V0Z"/><path fill="%s" d="M16 -18H25V-9H16ZM31 -18H40V-9H31ZM-25 -40H-15V-31H-25Z"/>' % lit,
		# Depósito de agua.
		'<path fill="none" stroke-width="5" d="M-18 0L-11 -42M18 0L11 -42M-16 -14L13 -30M16 -14L-13 -30"/><path fill="#c9925b" d="M-21 -42V-74H21V-42Z"/><path stroke="none" fill="#8f6242" d="M6 -74H21V-42H6Z"/><path fill="#6c4a45" d="M-26 -73L0 -92L26 -73Z"/><path fill="none" stroke-width="2.5" d="M-21 -53H21M-21 -64H21"/>',
	][_landmark]
	return '<g transform="translate(%.0f 185) scale(1.05)" stroke="#2c2530" stroke-width="3.5" stroke-linejoin="round"><ellipse cx="0" cy="1" rx="52" ry="6" fill="#1d4a3c" opacity=".3" stroke="none"/>%s</g>' % [_landmark_x, body]


func build() -> void:
	for i in 7:
		var back := i % 2 == 1
		var c := sprite(CLOUD, Vector2(-160 + 230 * i + rng.randf_range(-40, 40), rng.randf_range(64, 92) if back else rng.randf_range(2, 58)), rng.randf_range(60, 84) if back else rng.randf_range(100, 150), far)
		c.modulate = _p.cloud * (Color(0.94, 0.97, 1.0, 0.75) if back else Color.WHITE)
		c.set_meta("speed", 3.0 if back else 6.5)
		_clouds.append(c)
	var bird := piece("pajaro", Vector2(64, 32), '<path fill="none" stroke-width="6" d="M6 20Q18 6 31 20Q45 6 58 20"/>')
	for i in 5:
		_birds.append(sprite(bird, Vector2.ZERO, 11.0 - i % 3, far))
	if turn == 1 or rng.randf() < 0.35:
		var skin: String = ["#e85b4a", "#f0a53a", "#5a8fc4"][rng.randi() % 3]
		_balloon = sprite(piece("globo" + skin, Vector2(120, 170), '<path fill="%s" d="M60 8Q112 10 112 62Q110 96 74 124H46Q10 96 8 62Q8 10 60 8Z"/><path stroke="none" fill="#fff1c9" d="M44 12Q28 60 50 122H70Q92 60 76 12Q60 8 44 12Z"/><path stroke-width="4" d="M48 124L52 142M72 124L68 142"/><path fill="#9c6842" d="M48 142H72V160H48Z"/>' % skin), Vector2(rng.randf_range(480, 660), 60), 44.0, far)
	if _landmark == 0:
		_rotor = Node2D.new()
		_rotor.position = Vector2(_landmark_x, 185.0 - 67.0 * 1.05)
		near.add_child(_rotor)
		var sail := piece("aspa", Vector2(40, 120), '<path fill="#fff2d2" d="M8 12H32V88H8Z"/><path stroke-width="4" d="M8 32H32M8 50H32M8 68H32"/><path stroke-width="7" d="M20 88V116"/>')
		for i in 4:
			var s := Sprite2D.new()
			s.texture = sail
			s.offset = Vector2(0, -56)
			s.scale = Vector2.ONE * 0.36
			s.rotation = TAU * i / 4.0
			_rotor.add_child(s)
	# Matas altas del borde cercano, que se mecen con el viento.
	var blade := piece("mata", Vector2(100, 120), '<g stroke="#2c5238" stroke-width="4"><path fill="#7fb055" d="M44 116Q38 60 12 34Q44 46 54 116ZM50 116Q46 50 50 10Q68 54 60 116ZM56 116Q62 66 90 44Q74 74 68 116Z"/></g>')
	for i in 15:
		var b := sprite(blade, Vector2(-190 + 108 * i + rng.randf_range(-30, 30), rng.randf_range(616, 632)), rng.randf_range(30, 44), near)
		b.offset = Vector2(0, -56)
		b.modulate = Color(0.86, 0.80, 0.72) if turn == 1 else Color.WHITE
		_blades.append(b)
	motes(FxArt.tex("disco"), 34, """
	at = vec2(mod(r1 * 1560.0 + seconds * (9.0 + 8.0 * r2), 1560.0) - 200.0, 210.0 + 400.0 * r2 + sin(seconds * (0.5 + r1) + i) * 16.0);
	size = 1.6 + 2.2 * r1;
	alpha = 0.55 * (0.5 + 0.5 * sin(seconds * 0.9 + i * 2.1));
""", near, Color("fff3c0") if turn == 0 else Color("ffd98a"))


func move(delta: float) -> void:
	for c in _clouds:
		c.position.x += float(c.get_meta("speed")) * delta
		if c.position.x > 1440.0:
			c.position.x -= 1640.0
	for i in _birds.size():
		var u := fposmod(time * 0.028 + i * 0.012, 1.0)
		_birds[i].position = Vector2(lerpf(1420, -260, u) + (i % 2) * 14, 74 + i * 7 + sin(time * 0.7 + i) * 5 - 40 * u)
		_birds[i].scale.y = _birds[i].scale.x * (0.75 + 0.45 * sin(time * 7.0 + i * 1.7))
	if _balloon:
		_balloon.position += Vector2(2.2, sin(time * 0.5) * 1.6) * delta
	if _rotor:
		_rotor.rotation = time * 0.55
	for i in _blades.size():
		_blades[i].rotation = 0.10 * sin(time * 1.4 + _blades[i].position.x * 0.012) + 0.04 * sin(time * 3.1 + i)
