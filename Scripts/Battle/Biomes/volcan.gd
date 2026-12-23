extends Biome
## Calzada de basalto sobre una caldera activa. El cono respira, echa humo y escupe rocas; la lava corre por
## detrás y por el borde cercano, nunca por la calzada. En la segunda ronda entra en erupción.
##  La lava vive en `far`: el suelo deja dos huecos transparentes y sus orillas la recortan.

const CALM := {
	"sky": ["#4a3546", "#8b5653", "#d98d62", "#f2b777"], "peak": ["#a8655a", "#7d4c50", "#5e3b46"], "cone": ["#8c5f5e", "#6e4542", "#4f353f", "#a97a70"],
	"bank": ["#5d434b", "#4a3238"], "floor": ["#a19997", "#868080"], "smoke": Color("8d7a80"), "cloud": Color(0.62, 0.43, 0.44, 0.75), "glow": 0.20,
}
const ERUPTION := {
	"sky": ["#4b1528", "#97262f", "#e2532f", "#ffab4d"], "peak": ["#8f3236", "#64262f", "#471f2d"], "cone": ["#83474a", "#5f3239", "#3f2530", "#b06253"],
	"bank": ["#4e2c36", "#3b2530"], "floor": ["#a18f8b", "#867674"], "smoke": Color("5b434e"), "cloud": Color(0.45, 0.16, 0.20, 0.85), "glow": 0.34,
}
const CLOUD := preload("res://Assets/Frontline/cloud.svg")
const STONE := {"top": "#aca1a5", "lit": "#8b8085", "mid": "#6d6269", "dark": "#51464e"}
const CONE_BASE := 190.0
const RIVER := Rect2(-200, 180, 1552, 26)
const MOAT := Rect2(-200, 594, 1552, 70)

const SYMBOLS := """
<g id="chip"><path fill="#453a42" opacity=".26" d="M-15 2l6 -3h14l6 3zM12 4l4 -2h6l2 2z"/><path fill="#d3c8ca" opacity=".5" d="M-11 -1l5 -3h8l4 3zM13 2l3 -2h3l2 2z"/></g>
<g id="crack"><path fill="none" stroke="#453a42" stroke-width="2.6" stroke-linecap="round" stroke-linejoin="round" opacity=".24" d="M-46 3L-22 -3L-6 2L18 -5L44 -1M-6 2L4 9L20 11"/></g>
<g id="dust"><path fill="#cfc4c6" opacity=".20" d="M-70 0Q-30 -8 10 -4T72 1Q30 7 -10 5T-70 0Z"/></g>
<g id="boulder"><path fill="#6d6269" stroke="#2b1e26" stroke-width="4" stroke-linejoin="round" d="M-24 0L-21 -16L-6 -26L14 -21L25 -6L22 0Z"/><path fill="#978b8f" d="M-18 -15L-6 -23L11 -19L-2 -12Z"/></g>
<g id="vent"><path fill="#6b4c50" stroke="#2b1e26" stroke-width="3" stroke-linejoin="round" d="M-24 0Q-12 -4 -8 -16H8Q12 -4 24 0Z"/><path fill="#ff9a4a" d="M-6 -15H6L4 -11H-4Z"/><path fill="#9a7370" d="M-18 -1Q-9 -6 -6 -14H-2Q-4 -5 -9 -1Z"/></g>
"""

var _p := CALM
var _cone_x := 0.0
var _vents: Array[float] = []
var _marks: Array[int] = []       ## Qué hay a cada lado: 0 mina, 1 puente roto, 2 órgano de basalto
var _marks_x: Array[float] = []
var _cone := Node2D.new()
var _glow: Sprite2D
var _halo: Sprite2D
var _wheel: Sprite2D
var _clouds: Array[Sprite2D] = []


func _init() -> void:
	name = "Volcan"


## Punto del suelo: `u` a lo ancho y `v` hacia el fondo, con la misma fuga que `depth()`.
static func ground(u: float, v: float) -> Vector2:
	var s := 1.0 / (1.0 + v / 2050.0)
	return Vector2(576.0 + u * s, -142.0 + 716.0 * s)


# ================================================================ cielo y lejanía

func back_svg() -> String:
	_p = ERUPTION if turn == 1 else CALM
	_cone_x = rng.randf_range(450, 702)
	var kinds := [0, 1, 2]
	kinds.remove_at(rng.randi() % 3)
	if rng.randf() < 0.5:
		kinds.reverse()
	_marks.assign(kinds)
	_marks_x = [rng.randf_range(100, 190), rng.randf_range(960, 1050)]
	_vents = [_cone_x - rng.randf_range(205, 250), _cone_x + rng.randf_range(205, 250)]
	var c: Array = _p.sky
	var s := """<defs><linearGradient id="sky" gradientUnits="userSpaceOnUse" x1="0" y1="-110" x2="0" y2="185"><stop stop-color="%s"/><stop offset=".5" stop-color="%s"/><stop offset=".82" stop-color="%s"/><stop offset="1" stop-color="%s"/></linearGradient>
<radialGradient id="heat"><stop stop-color="#ffb65a" stop-opacity=".75"/><stop offset=".5" stop-color="#ff7a2f" stop-opacity=".28"/><stop offset="1" stop-color="#ff7a2f" stop-opacity="0"/></radialGradient></defs>
<path fill="url(#sky)" d="M-200 -110H1352V760H-200Z"/>""" % c
	# Mantos de ceniza alargados.
	for i in 7:
		var x := rng.randf_range(-250, 1100)
		var y := -90.0 + i * 30.0 + rng.randf_range(-8, 8)
		var w := rng.randf_range(260, 520)
		s += '<path fill="%s" opacity=".%d" d="M%.0f %.0fq%.0f -16 %.0f -5t%.0f 4q%.0f 13 %.0f 7t%.0f -6z"/>' % [
				c[0] if i < 4 else c[1], 34 - i * 2, x, y, w * 0.25, w * 0.5, w * 0.5, -w * 0.3, -w * 0.5, -w * 0.5]
	var r := 210 if turn == 1 else 150
	s += '<ellipse cx="%.0f" cy="68" rx="%d" ry="%d" fill="url(#heat)"/>' % [_cone_x, int(r * 1.5), r]
	s += _peaks(128, 34, 120, _p.peak[0]) + _peaks(150, 34, 92, _p.peak[1]) + _peaks(172, 26, 66, _p.peak[2])
	return s


## Sierra de conos truncados.
func _peaks(base: float, high: float, step: float, color: String) -> String:
	var body := ""
	var shade := ""
	var x := -260.0
	while x < 1420.0:
		var h := high * rng.randf_range(0.6, 1.5)
		var w := step * rng.randf_range(0.8, 1.15)
		var t := w * rng.randf_range(0.07, 0.16)
		var y := base - h
		body += "M%.0f 200L%.0f %.0fL%.0f %.0fL%.0f %.0fL%.0f %.0fL%.0f 200Z" % [x - w, x - w * 0.42, base - h * 0.42, x - t, y, x + t * 0.2, y + 4, x + t, y + 1, x + w]
		shade += "M%.0f %.0fL%.0f %.0fL%.0f 200H%.0fL%.0f %.0fZ" % [x + t * 0.2, y + 4, x + t, y + 1, x + w, x - w * 0.08, x + w * 0.12, base - h * 0.4]
		x += step * rng.randf_range(0.75, 1.2)
	return '<path fill="%s" d="%s"/><path fill="#2b1630" opacity=".16" d="%s"/>' % [color, body, shade]


# ================================================================ suelo y orillas

func land_svg() -> String:
	var s := "<defs>%s" % SYMBOLS
	s += '<linearGradient id="floor" gradientUnits="userSpaceOnUse" x1="0" y1="200" x2="0" y2="600"><stop stop-color="%s"/><stop offset="1" stop-color="%s"/></linearGradient>' % _p.floor
	s += '<linearGradient id="warm" gradientUnits="userSpaceOnUse" x1="0" y1="200" x2="0" y2="248"><stop stop-color="#ff8a4a" stop-opacity="%.2f"/><stop offset="1" stop-color="#ff8a4a" stop-opacity="0"/></linearGradient>' % (_p.glow * 1.5)
	s += '<linearGradient id="warm2" gradientUnits="userSpaceOnUse" x1="0" y1="536" x2="0" y2="592"><stop stop-color="#ff8a4a" stop-opacity="0"/><stop offset="1" stop-color="#ff8a4a" stop-opacity="%.2f"/></linearGradient></defs>' % (_p.glow * 1.3)
	s += _far_bank()
	s += '<path fill="url(#floor)" d="M-200 203Q200 199 576 203T1352 201V592H-200Z"/>'
	s += _hexes()
	s += strew(["crack", "dust", "dust"], 24, 226, 572) + strew(["chip"], 54, 218, 576, 0.9)
	s += '<path fill="url(#warm)" d="M-200 203H1352V248H-200Z"/>'
	s += _kerb() + _front_edge() + _near_bank()
	return s


func _far_bank() -> String:
	var s := '<path fill="%s" d="M-200 176Q-60 168 90 174T420 172T760 174T1080 171T1352 175V188Q1180 184 1020 189T640 187T250 190T-200 187Z"/>' % _p.bank[0]
	s += '<path fill="%s" d="M-200 183Q40 180 260 184T700 182T1100 184T1352 182V188Q1180 184 1020 189T640 187T250 190T-200 187Z"/>' % _p.bank[1]
	for i in 26:
		s += stand("boulder", rng.randf_range(-190, 1342), rng.randf_range(178, 185), rng.randf_range(0.35, 0.8), rng.randf() < 0.5)
	for x: float in [-150.0, 1290.0]:
		s += _organ(x + rng.randf_range(-20, 20), 186, 9, 8.0, 44)
	for i in 2:
		s += [_mine(_marks_x[i], i == 1), _bridge(_marks_x[i], i == 1), _organ(_marks_x[i], 186, 15, 8.5, 74)][_marks[i]]
	for x in _vents:
		s += '<use xlink:href="#vent" transform="translate(%.0f 184)"/>' % x
	return s


## Haz de columnas hexagonales, más altas en el centro, como tubos de órgano.
func _organ(x: float, y: float, count: int, r: float, high: float) -> String:
	var s := '<g stroke="#2b1e26" stroke-width="2.4" stroke-linejoin="round">'
	for layer in 2:
		for i in count - layer * 2:
			var n := (i - (count - layer * 2 - 1) * 0.5) / (count * 0.5)
			var h := high * (1.0 - n * n * 0.8) * rng.randf_range(0.72, 1.0) * (1.0 - layer * 0.42)
			s += _column(x + n * count * 0.5 * r * 1.72, y + layer * 3.0, r, h)
	return s + "</g>"


static func _column(x: float, y: float, r: float, h: float) -> String:
	var t := y - h
	var q := r * 0.30
	return ('<path fill="%s" d="M%.1f %.1fV%.1fH%.1fV%.1fZ"/>' % [STONE.mid, x - r, y, t, x + r, y]
		+ '<path fill="%s" stroke="none" d="M%.1f %.1fV%.1fH%.1fV%.1fZ"/>' % [STONE.lit, x - r + 1.2, y, t, x - r * 0.4, y]
		+ '<path fill="%s" stroke="none" d="M%.1f %.1fV%.1fH%.1fV%.1fZ"/>' % [STONE.dark, x + r * 0.5, y, t, x + r - 1.2, y]
		+ '<path fill="%s" d="M%.1f %.1fL%.1f %.1fH%.1fL%.1f %.1fL%.1f %.1fH%.1fZ"/>' % [STONE.top, x - r, t, x - r * 0.5, t - q, x + r * 0.5, x + r, t, x + r * 0.5, t + q, x - r * 0.5])


## Restos de una mina de juguete: castillete, caseta de latón y vagoneta. La rueda gira aparte.
func _mine(x: float, flip: bool) -> String:
	return '<g transform="translate(%.0f 187) scale(%s 1)" stroke="#2b1e26" stroke-width="3" stroke-linejoin="round" stroke-linecap="round">' % [x, "-1" if flip else "1"] + """
<path fill="#a2574a" d="M20 0V-30L44 -44L68 -30V0Z"/><path fill="#cf7a55" d="M14 -28L44 -48L74 -28L68 -24L44 -40L20 -24Z"/><path fill="#ffc35a" d="M29 -21H40V-10H29Z"/><path fill="#6b3a3c" d="M48 0V-20H60V0Z"/>
<path fill="none" stroke-width="8" d="M-30 0L-10 -74L10 0M-23 -26H3M-17 -48H-3"/><path fill="none" stroke="#c98a52" stroke-width="3.6" d="M-30 0L-10 -74L10 0M-23 -26H3M-17 -48H-3"/>
<path fill="none" stroke-width="2" d="M-10 -78L20 -30"/>
<path fill="none" stroke="#2b1e26" stroke-width="5" d="M-96 0H-34"/><path fill="none" stroke="#b9a7a6" stroke-width="2" d="M-96 -1H-34"/>
<path fill="#7d7277" stroke-width="2.6" d="M-84 -20l7 -8l8 3l7 -5l8 6l5 4z"/><path fill="#4f7f74" d="M-88 -20H-46L-52 -4H-82Z"/><path fill="#7fb09c" stroke="none" d="M-85 -18H-68L-71 -6H-80Z"/><circle cx="-77" cy="-3" r="4.5" fill="#c9b3a6"/><circle cx="-57" cy="-3" r="4.5" fill="#c9b3a6"/></g>"""


## Viaducto partido: faltan los dos arcos del centro y cuelga un trozo de vía.
func _bridge(x: float, flip: bool) -> String:
	return '<g transform="translate(%.0f 196) scale(%s 1.05)" stroke="#2b1e26" stroke-width="3" stroke-linejoin="round" stroke-linecap="round">' % [x, "-1.05" if flip else "1.05"] + """
<path fill="#a48a84" d="M-150 -58H-22L-26 -50L-18 -44L-27 -36L-34 -38Q-37 -30 -38 0H-54Q-55 -34 -73 -36Q-91 -34 -92 0H-108Q-109 -34 -127 -36Q-145 -34 -146 0H-162V-58Z"/>
<path fill="#7b6266" stroke="none" d="M-160 -46H-28L-34 -39Q-37 -30 -39 -1H-45Q-46 -38 -73 -40Q-98 -38 -100 -1H-101Q-103 -38 -127 -40Q-152 -38 -155 -1H-160Z"/>
<path fill="#c6aca2" d="M-164 -66H-16V-57H-164Z"/>
<path fill="#a48a84" d="M112 -58H58L64 -49L56 -40L66 -34Q72 -28 73 0H89Q90 -34 108 -36L112 -37V0H124V-58Z"/><path fill="#c6aca2" d="M52 -66H126V-57H52Z"/>
<path fill="none" stroke-width="7" d="M-20 -68L8 -60L20 -44"/><path fill="none" stroke="#c98a52" stroke-width="3" d="M-20 -68L8 -60L20 -44"/>
<path fill="#8d7472" d="M10 0L14 -14L28 -18L38 -7L36 0ZM-12 0L-8 -8L2 -9L5 0Z"/></g>"""


## Calzada: juntas hexagonales en perspectiva, incompletas para que no parezcan casillas.
func _hexes() -> String:
	var lines := ["", ""]
	var tones := ["", ""]
	var r := 80.0
	var row := 0
	var v := -60.0
	while v < 2230.0:
		var u := -2000.0 + (r * 0.866 if row % 2 else 0.0)
		while u < 2000.0:
			var mid := ground(u, v)
			if mid.x > -290.0 and mid.x < 1440.0:
				var pts: Array[Vector2] = []
				for k in 6:
					var a := TAU * (k + 0.5) / 6.0
					pts.append(ground(u + cos(a) * r, v + sin(a) * r))
				for k in 3:
					if rng.randf() < 0.68:
						lines[int(mid.y > 350.0)] += "M%.1f %.1fL%.1f %.1f" % [pts[k].x, pts[k].y, pts[k + 1].x, pts[k + 1].y]
				var dice := rng.randf()
				if dice < 0.30:
					var d := "M%.1f %.1f" % [pts[0].x, pts[0].y]
					for k in range(1, 6):
						d += "L%.1f %.1f" % [pts[k].x, pts[k].y]
					tones[int(dice < 0.15)] += d + "Z"
			u += r * 1.732
		v += r * 1.5
		row += 1
	return '<path fill="#fff" opacity=".07" d="%s"/><path fill="#33222c" opacity=".055" d="%s"/><g fill="none" stroke="#3f343c" stroke-linecap="round"><path stroke-width="1.6" opacity=".22" d="%s"/><path stroke-width="2.5" opacity=".24" d="%s"/></g>' % [tones[0], tones[1], lines[0], lines[1]]


## Bordillo del fondo: remates de columna a contraluz de la lava.
func _kerb() -> String:
	var s := '<path fill="none" stroke="#2b1e26" stroke-width="3" d="M-200 203Q200 199 576 203T1352 201"/><g stroke="#2b1e26" stroke-width="2" stroke-linejoin="round">'
	var x := -205.0
	while x < 1360.0:
		var r := rng.randf_range(6, 15)
		if rng.randf() < 0.55:
			s += _column(x + r, 207, r, rng.randf_range(2, 9))
		else:
			x += rng.randf_range(4, 22)
		x += r * 2.0
	return s + "</g>"


## Canto roto de la calzada: cada columna se ve de frente y cae hacia la lava.
func _front_edge() -> String:
	var s := '<g stroke="#2b1e26" stroke-width="3" stroke-linejoin="round">'
	var x := -210.0
	while x < 1360.0:
		var r := rng.randf_range(14, 21)
		var top := rng.randf_range(583, 591)
		var low := top + rng.randf_range(15, 27)
		s += '<path fill="%s" d="M%.1f %.1fV%.1fL%.1f %.1fL%.1f %.1fL%.1f %.1fL%.1f %.1fV%.1fZ"/>' % [STONE.mid, x, top + 1, low, x + r * 0.5, low + 5, x + r * 1.5, low + 5, x + r * 2, low, x + r * 2, low, top + 1]
		s += '<path fill="%s" stroke="none" d="M%.1f 580V%.1fL%.1f %.1fV580Z"/><path fill="%s" stroke="none" d="M%.1f 580H%.1fV%.1fL%.1f %.1fZ"/>' % [
				STONE.lit, x + 1.5, low - 1, x + r * 0.5, low + 3, STONE.dark, x + r * 1.5, x + r * 2 - 1.5, low - 1, x + r * 1.5, low + 3]
		s += '<path fill="%s" stroke="none" d="M%.1f 576V%.1fL%.1f %.1fH%.1fL%.1f %.1fV576"/><path fill="none" stroke-width="2.4" d="M%.1f %.1fL%.1f %.1fH%.1fL%.1f %.1f"/>' % [
				"url(#floor)", x - 0.5, top, x + r * 0.5, top + 6, x + r * 1.5, x + r * 2 + 0.5, top, x, top, x + r * 0.5, top + 6, x + r * 1.5, x + r * 2, top]
		x += r * 2.0
	return s + '</g><path fill="url(#warm2)" d="M-200 536H1352V592H-200Z"/>'


func _near_bank() -> String:
	var s := '<path fill="%s" stroke="#2b1e26" stroke-width="4" stroke-linejoin="round" d="M-210 640' % _p.bank[0]
	var x := -210.0
	while x < 1360.0:
		var w := rng.randf_range(46, 90)
		s += "q%.0f %.0f %.0f %.0ft%.0f %.0f" % [w * 0.25, -rng.randf_range(4, 9), w * 0.5, 0.0, w * 0.5, 0.0]
		x += w
	s += 'V770H-210Z"/>'
	x = -190.0
	while x < 1350.0:
		if rng.randf() < 0.62:
			s += _organ(x, 690, rng.randi_range(4, 7), 14.0, rng.randf_range(56, 78))
		else:
			s += stand("boulder", x, 654, rng.randf_range(1.1, 1.6), rng.randf() < 0.5)
		x += rng.randf_range(120, 190)
	# Orillas más cercanas, para las ventanas altas.
	s += '<path fill="%s" d="M-210 676Q-90 660 40 672T300 667T560 674T830 666T1100 673T1362 668V770H-210Z"/>' % _p.bank[1]
	for i in 7:
		var cx := -150.0 + i * 235.0 + rng.randf_range(-50, 50)
		var cy := rng.randf_range(690, 702)
		s += '<ellipse cx="%.0f" cy="%.0f" rx="52" ry="11" fill="#ff7a2f" opacity=".16"/><path fill="#ff8a3c" d="M%.0f %.0fl22 -5l14 3l20 -7l26 6l-24 1l-18 7l-16 -4z"/><path fill="#ffd070" d="M%.0f %.0fl16 -3l12 3l16 -5l8 1l-20 6l-14 -3z"/>' % [cx, cy, cx - 42, cy + 2, cx - 26, cy]
	s += '<path fill="%s" stroke="#2b1e26" stroke-width="4" d="M-210 724Q-110 706 10 718T260 712T520 721T800 711T1080 720T1362 712V770H-210Z"/>' % STONE.dark
	for i in 12:
		s += stand("boulder", -180.0 + i * 134.0 + rng.randf_range(-40, 40), rng.randf_range(722, 734), rng.randf_range(0.6, 1.3), rng.randf() < 0.5)
	return s


# ================================================================ lo que se mueve

func build() -> void:
	for i in 3:
		var c := sprite(CLOUD, Vector2(-100 + 520 * i + rng.randf_range(-90, 90), rng.randf_range(-20, 60)), rng.randf_range(130, 210), far)
		c.modulate = _p.cloud
		_clouds.append(c)
	_halo = sprite(FxArt.tex("brillo"), Vector2(_cone_x, 62), 320.0 if turn == 0 else 480.0, far)
	_halo.modulate = Color("ff8a3c")
	_smoke()
	_cone.position = Vector2(_cone_x, CONE_BASE)
	far.add_child(_cone)
	var c: Array = _p.cone
	var tex := piece("cono%d" % turn, Vector2(1280, 340), ('<path fill="%s" d="M4 344Q330 292 452 148L532 26L560 34L588 22L622 44L660 40L694 24L746 30L826 150Q950 292 1276 344Z"/>' % c[1]
		+ '<path stroke="none" fill="%s" d="M12 341Q334 290 455 150L534 31L560 38L572 34L560 96L520 150L540 204L470 262L440 340Z"/>' % c[0]
		+ '<path stroke="none" fill="%s" d="M694 29L743 34L823 152Q946 290 1268 341H760L700 268L742 214L700 150L716 92Z"/>' % c[2]
		+ '<path stroke="none" fill="%s" d="M534 31L560 38L588 27L584 46L556 60L520 112L500 104ZM380 226L452 158L440 210L390 262L300 300ZM694 30L742 35L760 66L724 54L700 58Z"/>' % c[3]
		+ '<path stroke-width="5" opacity=".45" d="M556 100L528 150L546 200M724 96L712 148L748 210M470 268L450 310M806 262L850 306M612 210L596 268L620 312"/>'), 7.0)
	var body := sprite(tex, Vector2(0, -62), 640, _cone)
	body.flip_h = rng.randf() < 0.5
	body.scale.y *= 0.8
	_flank_lava()
	_glow = sprite(FxArt.tex("brillo"), Vector2(0, -126), 120, _cone)
	_glow.modulate = Color("ffb54f")
	_bombs()
	var lava := "\n".join(["shader_type canvas_item;", "uniform float seconds;", "const vec2 AREA = vec2(%.1f, %.1f);", "const float SCALE = %.2f;", """
void fragment() {
	vec2 p = UV * AREA / SCALE;
	p.x -= seconds * 9.0;
	float w = sin(p.x * 0.021 + sin(p.y * 0.13 + seconds * 0.25) * 1.3) + sin(p.x * 0.052 + p.y * 0.21 - seconds * 0.3) * 0.8;
	vec3 c = mix(vec3(0.80, 0.23, 0.15), vec3(1.0, 0.44, 0.17), smoothstep(-1.02, -0.94, w));
	c = mix(c, vec3(1.0, 0.63, 0.25), smoothstep(0.60, 0.68, w));
	COLOR = vec4(mix(c, vec3(1.0, 0.84, 0.46), smoothstep(1.20, 1.28, w)), 1.0);
}"""])
	surface(RIVER, lava % [RIVER.size.x, RIVER.size.y, 0.5], far)
	surface(MOAT, lava % [MOAT.size.x, MOAT.size.y, 1.0], far)
	motes(piece("costra", Vector2(128, 128), _upside(128, '<path fill="#5b3a40" d="M8 66L26 52L58 56L84 48L118 60L112 72L78 80L52 76L24 80Z"/><path stroke="none" fill="#86605e" d="M20 64L30 56L56 60L44 66ZM66 60L84 53L104 61L82 66Z"/>'), 6.0), 9, """
	float close = step(3.0, i);
	at = vec2(mod(r1 * 1700.0 + seconds * mix(5.0, 10.0, close) * (0.8 + 0.4 * r2), 1700.0) - 270.0, mix(194.0, 624.0 + 10.0 * r2, close) + sin(seconds * 0.8 + i) * 1.2);
	size = mix(26.0, 58.0 + 34.0 * r2, close);
	turn = sin(seconds * 0.25 + i * 2.0) * 0.05;
""", far)
	motes(piece("burbuja", Vector2(64, 64), _upside(64, '<path fill="#ffa54a" d="M6 46A26 26 0 0 1 58 46Q32 56 6 46Z"/><path stroke="none" fill="#ffe08a" d="M15 38Q18 26 30 24Q22 32 22 40Z"/>'), 5.0), 5, """
	float n = seconds * (0.16 + 0.07 * r2) + r1;
	float k = fract(n);
	at = vec2(rnd(i + floor(n)) * 1500.0 - 180.0, 627.0);
	size = 24.0 * smoothstep(0.0, 0.75, k) * (1.0 - smoothstep(0.92, 1.0, k));
""", far)
	_steam()
	for i in 2:
		if _marks[i] == 0:
			_wheel = sprite(piece("polea", Vector2(80, 80), '<circle cx="40" cy="40" r="32" stroke-width="16"/><circle cx="40" cy="40" r="32" stroke="#d9a066" stroke-width="7"/><path stroke-width="7" d="M40 10V70M14 25L66 55M14 55L66 25"/><circle cx="40" cy="40" r="7" fill="#d9a066"/>'), Vector2(_marks_x[i] + (10.0 if i == 1 else -10.0), 111), 27, near)
	# Ceniza que cae y ascuas que suben desde la orilla cercana.
	motes(FxArt.tex("disco"), 24 if turn == 1 else 14, """
	float fall = mod(r2 * 720.0 + seconds * (13.0 + 9.0 * r1), 760.0);
	at = vec2(mod(r1 * 1560.0 + seconds * 9.0 + sin(seconds * 0.6 + i) * 22.0, 1560.0) - 200.0, fall - 105.0);
	size = 2.2 + 2.6 * r2;
	alpha = 0.55;
""", near, Color("dccfcc"))
	motes(FxArt.tex("disco"), 16, """
	float k = fract(seconds * (0.07 + 0.05 * r2) + r1);
	at = vec2(r2 * 1560.0 - 200.0 + sin(seconds * 0.7 + i * 1.9) * 18.0, 622.0 - k * (60.0 + 130.0 * r1));
	size = (4.4 + 2.2 * r1) * (1.0 - k * 0.7);
	alpha = smoothstep(0.0, 0.1, k) * (1.0 - k);
""", near, Color("ffb04a"))


## `motes` pinta sus cuadros con el eje vertical invertido: las piezas con arriba y abajo se dibujan del revés.
static func _upside(high: int, body: String) -> String:
	return '<g transform="matrix(1 0 0 -1 0 %d)">%s</g>' % [high, body]


## Voluta blanca con la sombra abajo a la derecha, para teñirla.
static func _puff() -> Texture2D:
	return piece("voluta_limpia", Vector2(128, 128), _upside(128, '<g stroke="none"><circle cx="64" cy="64" r="62" fill="#b9b0c0"/><circle cx="58" cy="57" r="53" fill="#dcd6e0"/><circle cx="54" cy="51" r="44" fill="#fff"/></g>'))


## Humo de dibujos: una tanda oscura para el contorno y otra igual con las volutas encima.
func _smoke() -> void:
	var big := 1.4 if turn == 1 else 1.0
	var wind := 300.0 if _cone_x < 576.0 else -300.0
	for pass_ in 2:
		motes(FxArt.tex("disco") if pass_ == 0 else _puff(), 15, """
	float u = fract(i / 15.0 + seconds * %.3f);
	float breath = 1.0 + 0.05 * sin(seconds * 0.9 - u * 9.0);
	size = (40.0 + 96.0 * pow(u, 0.8)) * %.2f * breath * smoothstep(-0.03, 0.05, u);
	at = vec2(%.1f + pow(u, 1.15) * %.1f + sin(i * 2.4) * size * 0.30, 78.0 - pow(u, 1.2) * 300.0);
	%s
""" % [0.028 if turn == 0 else 0.042, big, _cone_x, wind, "size += 5.5;" if pass_ == 0 else "COLOR.rgb = mix(COLOR.rgb * vec3(1.35, 0.80, 0.55), COLOR.rgb, smoothstep(0.05, 0.42, u));"], far, Color("2b1e26") if pass_ == 0 else _p.smoke)


## Coladas de la ladera, en coordenadas del cono (0 en la base).
func _flank_lava() -> void:
	var side := -1.0 if rng.randf() < 0.5 else 1.0
	var list := "s = flow(p, %.1f, %.1f, 5.0, 0.46);" % [-16.0 * side, -30.0 * side]
	if turn == 1:
		list = "s = flow(p, %.1f, %.1f, 10.0, 1.08); s = max(s, flow(p, %.1f, %.1f, 5.5, 0.74)); s = max(s, flow(p, %.1f, %.1f, 4.5, 0.42));" % [-16.0 * side, -58.0 * side, 26.0 * side, 74.0 * side, 6.0 * side, 26.0 * side]
	surface(Rect2(-160, -121, 320, 124), """shader_type canvas_item;
uniform float seconds;
float flow(vec2 p, float x0, float lean, float w, float reach) {
	float mid = x0 + lean * pow(p.y, 1.3) + 6.0 * sin(p.y * 8.0 + x0);
	float wide = w * (0.65 + 1.5 * p.y) * sqrt(clamp((reach - p.y) / 0.10, 0.0, 1.0));
	return p.y > reach ? -99.0 : wide - abs(p.x - mid) - 2.6 * (1.0 - smoothstep(0.0, 1.5, wide));
}
void fragment() {
	vec2 p = vec2(UV.x * 320.0 - 160.0, UV.y);
	float s = 0.0;
	%s
	float beat = sin(p.y * 26.0 - seconds * 1.5 + sin(p.x * 0.16) * 1.2);
	vec3 c = mix(vec3(0.17, 0.10, 0.14), vec3(0.86, 0.27, 0.15), smoothstep(-0.6, 0.4, s));
	c = mix(c, vec3(1.0, 0.48, 0.18), smoothstep(1.2, 2.2, s));
	c = mix(c, vec3(1.0, 0.80, 0.40), smoothstep(3.0, 4.0, s + beat * 1.6));
	COLOR = vec4(c, smoothstep(-2.8, -1.8, s) * step(-90.0, s));
}""" % list, _cone)


## Rocas incandescentes con arco balístico; cada lanzamiento sale distinto. La estela repite la misma cuenta con retraso.
func _bombs() -> void:
	var throw := rng.randi_range(0, 90)
	var arc := """
	float id = floor(i / %s);
	float period = %s + 2.5 * rnd(id + 0.3);
	float n = seconds / period + rnd(id * 2.3 + 0.9);
	float k = floor(n) + %d.0;
	float t = fract(n) * period - %s;
	vec2 v = vec2((rnd(id * 3.1 + k) - 0.5) * 170.0, -78.0 - 42.0 * rnd(id * 7.7 + k * 1.9));
	at = vec2(%.1f, 70.0) + v * t + vec2(0.0, 27.0 * t * t);
	float slope = 70.0 + 114.0 * (1.0 - pow(1.0 - clamp((abs(at.x - %.1f) - 44.0) / 270.0, 0.0, 1.0), 2.2));
	float air = step(0.0, t) * (1.0 - smoothstep(slope - 5.0, slope + 3.0, at.y));
"""
	var period := "4.6" if turn == 1 else "7.5"
	motes(FxArt.tex("disco"), 20, arc % ["4.0", period, throw, "0.11 * (mod(i, 4.0) + 1.0)", _cone_x, _cone_x] + "	size = air * (8.5 - 1.5 * mod(i, 4.0));\n	alpha = 0.85 - 0.18 * mod(i, 4.0);\n", far, Color("ff9a45"))
	motes(piece("bomba", Vector2(64, 64), _upside(64, '<path fill="#e8502c" d="M12 22L30 7L53 17L58 41L38 57L13 48Z"/><path stroke="none" fill="#ffb24d" d="M18 25L31 13L48 21L36 32Z"/><path stroke="none" fill="#8d2f2c" d="M36 38L52 28L53 40L38 52Z"/>'), 6.0), 5, arc % ["1.0", period, throw, "0.0", _cone_x, _cone_x] + "	size = air * 14.0;\n	turn = t * 2.2;\n", far)
	if turn == 1: # Surtidor del cráter.
		motes(FxArt.tex("disco"), 16, """
	float t = fract(seconds * 0.42 + i / 16.0) * 2.4;
	at = vec2(%.1f + (r1 - 0.5) * 62.0 * t + (r2 - 0.5) * 30.0, 72.0 - (48.0 + 28.0 * r2) * t + 34.0 * t * t);
	size = (10.0 - 2.6 * t) * step(at.y, 76.0);
	COLOR.rgb = mix(vec3(1.0, 0.86, 0.5), vec3(1.0, 0.42, 0.18), t / 2.4);
""" % _cone_x, far)


## Géiseres de los flancos: soplan por turnos.
func _steam() -> void:
	for pass_ in 2:
		motes(FxArt.tex("disco") if pass_ == 0 else _puff(), 12, """
	float who = mod(i, 2.0);
	float k = fract(floor(i / 2.0) / 6.0 + seconds * 0.16);
	float blow = 0.45 + 0.55 * smoothstep(-0.3, 0.6, sin(seconds * 0.38 + who * 3.14 - k * 1.5));
	at = vec2(mix(%.1f, %.1f, who) + sin(i * 2.1 + k * 3.0) * 7.0 * k, 168.0 - k * 58.0 * blow);
	size = (8.0 + 22.0 * k) * blow * (1.0 - smoothstep(0.72, 1.0, k)) %s;
""" % [_vents[0], _vents[1], "+ 3.0 * (1.0 - smoothstep(0.9, 1.0, k))" if pass_ == 0 else ""], near, Color("3a2831") if pass_ == 0 else Color("e6d5cf"))


func move(delta: float) -> void:
	var breath := sin(time * 0.9)
	_cone.scale = Vector2(1.0 - breath * 0.004, 1.0 + breath * 0.014)
	_glow.modulate.a = 0.48 + 0.18 * breath
	_halo.modulate.a = (0.34 if turn == 0 else 0.55) + 0.10 * breath
	for c in _clouds:
		c.position.x += 4.0 * delta
		if c.position.x > 1480.0:
			c.position.x -= 1780.0
	if _wheel:
		_wheel.rotation = time * 0.35
