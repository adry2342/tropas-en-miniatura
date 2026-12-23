extends Biome
## Azotea de un mercado nocturno: luz de farolillo, magenta y verde ácido, sin azules. Un tren elevado cruza por
## detrás y un soldado de juguete gigante hace de anuncio holográfico. Un turno llueve y en el otro la noche está
## seca y se encienden los farolillos; cuál toca primero depende de la semilla, y el color dominante cambia.
##  Los carteles usan glifos inventados, trazados al azar en `_glyph`.

const AMBER := {
	"sky": ["#261829", "#45243e", "#8a3f4c", "#e8814a"], "far": ["#4f2a45", "#69364a"], "near": ["#432339", "#54303f"], "lit": ["#ffc56e", "#ff9a55"],
	"floor": ["#9a8a90", "#7e7076"], "lead": "#ff8a3d", "second": "#e84a9e", "third": "#9be842", "holo": Color("9be842"), "wall": ["#6b4650", "#4e3040", "#3a2233"],
}
const MAGENTA := {
	"sky": ["#23122a", "#4d1d4b", "#a2356f", "#f08a8c"], "far": ["#572655", "#79305f"], "near": ["#451f43", "#5b2a4e"], "lit": ["#ffd28a", "#ff86b8"],
	"floor": ["#9c8894", "#806d7a"], "lead": "#e84a9e", "second": "#9be842", "third": "#ff8a3d", "holo": Color("ffb066"), "wall": ["#6f4060", "#532b4b", "#3c1f39"],
}
const EDGE := "#251624"
const TRACK := 138.0               ## Altura de la vía

const SYMBOLS := """
<g id="grit"><path fill="#3f303a" opacity=".26" d="M-13 2l5 -3h13l6 3zM12 4l3 -2h6l2 2z"/><path fill="#fff" opacity=".28" d="M-9 -1l4 -2h8l3 2zM12 2l3 -2h3l2 2z"/></g>
<g id="crack"><path fill="none" stroke="#3f303a" stroke-width="2.4" stroke-linecap="round" stroke-linejoin="round" opacity=".24" d="M-50 3L-24 -2L-4 3L20 -4L48 0M20 -4L30 -10"/></g>
<g id="tar"><path fill="none" stroke="#54434d" stroke-width="5" stroke-linecap="round" stroke-linejoin="round" opacity=".15" d="M-74 0Q-40 -7 -10 -1T44 -4T80 2"/></g>
<g id="pot"><path fill="#5f8a4a" d="M-3 -12Q-22 -22 -20 -38Q-6 -32 -2 -18Q-6 -36 2 -48Q12 -34 5 -18Q10 -32 22 -34Q22 -20 5 -12Z"/><path fill="#c8673f" d="M-13 -14H13L9 0H-9Z"/></g>
<g id="crate"><path fill="#a9693f" d="M-19 0V-28H19V0Z"/><path fill="none" stroke-width="2.4" d="M-19 -14H19"/><path fill="#ff9a55" d="M-15 -28Q-12 -38 -5 -34Q1 -41 7 -34Q14 -38 16 -28Z"/></g>
<g id="drum"><path fill="#7d5a68" d="M-15 -2V-38H15V-2Q0 4 -15 -2Z"/><ellipse cx="0" cy="-38" rx="15" ry="5" fill="#a07b86"/><path fill="none" stroke-width="2" d="M-15 -26Q0 -21 15 -26M-15 -14Q0 -9 15 -14"/></g>
"""

var _p := AMBER
var _wet := false
var _holo_x := 0.0
var _cat_x := 0.0
var _stalls: Array[float] = []
var _windows: Array[Vector2] = []
var _lights: Array[Array] = []     ## [x, color] de lo que se refleja en el suelo mojado
var _lamps: Array[Vector2] = []
var _vents: Array[float] = []
var _train: Sprite2D
var _train_glow: Sprite2D
var _holo: Sprite2D
var _drones: Array[Sprite2D] = []
var _tail: Sprite2D
var _signs: Array[Sprite2D] = []


func _init() -> void:
	name = "Neon"


## Punto del suelo: `u` a lo ancho y `v` hacia el fondo, con la misma fuga que `depth()`.
static func ground(u: float, v: float) -> Vector2:
	var s := 1.0 / (1.0 + v / 2050.0)
	return Vector2(576.0 + u * s, -142.0 + 716.0 * s)


# ================================================================ ciudad

func back_svg() -> String:
	_p = MAGENTA if turn == 1 else AMBER
	_wet = (rng.randf() < 0.5) != (turn == 1)
	_holo_x = rng.randf_range(300, 420) if rng.randf() < 0.5 else rng.randf_range(732, 852)
	var s := '<defs>%s<linearGradient id="sky" gradientUnits="userSpaceOnUse" x1="0" y1="-110" x2="0" y2="190"><stop stop-color="%s"/><stop offset=".38" stop-color="%s"/><stop offset=".74" stop-color="%s"/><stop offset="1" stop-color="%s"/></linearGradient></defs><path fill="url(#sky)" d="M-200 -110H1352V760H-200Z"/>' % ([SYMBOLS] + _p.sky)
	_cat_x = rng.randf_range(420, 1000)
	var moon := Vector2(1152.0 - _holo_x + rng.randf_range(-40, 40), 34)
	if not _wet: # Luna de papel y estrellas, solo con la noche seca.
		for i in 46:
			s += '<circle cx="%.0f" cy="%.0f" r="%.1f" fill="#ffe2b0" opacity=".6"/>' % [fposmod(i * 397.3, 1540.0) - 195.0, -104.0 + fposmod(i * 71.7, 128.0), 0.9 + (i % 3) * 0.5]
		for ring in [[92, 8], [72, 13]]:
			s += '<circle cx="%.0f" cy="%.0f" r="%d" fill="#ffd9a0" opacity=".%02d"/>' % [moon.x, moon.y, ring[0], ring[1]]
		s += '<circle cx="%.0f" cy="%.0f" r="54" fill="#ffcf8c"/><path fill="#fff0c8" d="M%.0f %.0fa50 50 0 0 1 78 -30a60 60 0 0 0 -62 62a50 50 0 0 1 -16 -32z"/><g fill="#e8a56a" opacity=".6"><circle cx="%.0f" cy="%.0f" r="9"/><circle cx="%.0f" cy="%.0f" r="6"/></g>' % [moon.x, moon.y, moon.x - 47, moon.y + 6, moon.x + 18, moon.y + 14, moon.x + 2, moon.y + 30]
	else:
		for i in 9: # Panza de nubes encendida por la ciudad.
			var x := -240.0 + i * 180.0 + sin(i * 2.7) * 30.0
			s += '<path fill="%s" opacity=".55" d="M%.0f %.0fq20 -34 62 -26q30 -34 78 -12q50 -14 66 22q26 4 28 20h-240z"/>' % [_p.sky[1 if i % 2 else 2], x, -5.0 + sin(i * 4.1) * 38.0]
	s += _towers(150, 120, _p.far[0], 0.30, 9) + _towers(170, 92, _p.far[1], 0.55, 12)
	s += _rail()
	return s + '<path fill="none" stroke="%s" stroke-width="2.4" d="M-200 34Q576 54 1352 34"/>' % EDGE # De aquí cuelgan dos carteles.


## Fila de torres con remates, antenas y ventanas.
func _towers(base: float, high: float, color: String, glow: float, size: float) -> String:
	var body := ""
	var shade := ""
	var on := ["", ""]
	var masts := ""
	var x := -220.0
	while x < 1370.0:
		var w := rng.randf_range(46, 92)
		var h := high * rng.randf_range(0.55, 1.4)
		var y := base - h
		match rng.randi() % 4:
			0: body += "M%.0f 215V%.0fH%.0fV215Z" % [x, y, x + w]
			1: body += "M%.0f 215V%.0fL%.0f %.0fV215Z" % [x, y + 14, x + w, y]
			2: body += "M%.0f 215V%.0fH%.0fV%.0fH%.0fV%.0fH%.0fV215Z" % [x, y + 16, x + w * 0.22, y, x + w * 0.78, y + 16, x + w]
			3: body += "M%.0f 215V%.0fQ%.0f %.0f %.0f %.0fV215Z" % [x, y + 10, x + w * 0.5, y - 14, x + w, y + 10]
		shade += "M%.0f 215V%.0fH%.0fV215Z" % [x + w * 0.74, y + 18, x + w]
		if rng.randf() < 0.5:
			masts += "M%.0f %.0fv%.0fm-5 7h10m-8 6h6" % [x + w * 0.5, y + 6, -rng.randf_range(20, 34)]
		var wy := y + 24.0
		while wy < base + 6.0:
			var wx := x + 7.0
			while wx < x + w - 9.0:
				if rng.randf() < glow * 0.62:
					on[int(rng.randf() < 0.25)] += "M%.1f %.1fh%.1fv%.1fh-%.1fz" % [wx, wy, size * 0.5, size * 0.62, size * 0.5]
				elif rng.randf() < 0.12 and wy < 118.0:
					_windows.append(Vector2(wx + size * 0.25, wy + size * 0.31))
				wx += size * 0.95
			wy += size * 1.2
		x += w + rng.randf_range(-6, 16)
	return '<path fill="none" stroke="%s" stroke-width="2.4" d="%s"/><path fill="%s" d="%s"/><path fill="#1a0c1f" opacity=".20" d="%s"/><path fill="%s" opacity=".9" d="%s"/><path fill="%s" opacity=".85" d="%s"/>' % [color, masts, color, body, shade, _p.lit[0], on[0], _p.lit[1], on[1]]


## Viaducto del tren: pilas, viga y catenaria. El tren pasa por encima.
func _rail() -> String:
	var piers := ""
	for i in 11:
		var x := -170.0 + i * 152.0
		piers += "M%.0f 215V160L%.0f 146H%.0fL%.0f 160V215Z" % [x - 9, x - 26, x + 26, x + 9]
	var wire := "M-200 86"
	for i in 11:
		wire += "Q%.0f 96 %.0f 86" % [-170 + i * 152 + 76 - 76, -170 + i * 152 + 46]
	var posts := ""
	for i in 11:
		posts += "M%.0f %.0fV82h-16" % [-124.0 + i * 152.0, TRACK]
	return '<g stroke="%s" stroke-width="3" stroke-linejoin="round"><path fill="none" stroke-width="3" d="%s"/><path fill="none" stroke-width="1.6" d="%s"/><path fill="%s" d="%s"/><path fill="%s" d="M-210 %.0fH1362V150H-210Z"/></g><path fill="%s" d="M-200 %.0fH1352V%.0fH-200Z"/>' % [
			EDGE, posts, wire, _p.wall[1], piers, _p.wall[0], TRACK, _p.lit[1], TRACK + 1.5, TRACK + 3.5]


## Glifo inventado: trazos al azar sobre una rejilla de 3 × 3, siempre con una espina que lo sostiene.
func _glyph(x: float, y: float, size: float) -> String:
	var g := size * 0.5
	var spine := rng.randi() % 3
	var d := "M%.1f %.1fV%.1f" % [x + (spine - 1) * g, y - g, y + g]
	for i in rng.randi_range(2, 3):
		var row := (i - 1) * g + y
		match rng.randi() % 4:
			0: d += "M%.1f %.1fH%.1f" % [x - g, row, x + g]
			1: d += "M%.1f %.1fL%.1f %.1f" % [x - g, row, x + g, clampf(row + g, y - g, y + g)]
			2: d += "M%.1f %.1fQ%.1f %.1f %.1f %.1f" % [x - g, row, x, clampf(row + g, y - g, y + g), x + g, row]
			3: d += "M%.1f %.1fh%.1fv%.1f" % [x - g, row, g, g * 0.6]
	if rng.randf() < 0.5:
		d += "M%.1f %.1fv.1" % [x + g * (1 if spine != 2 else -1), y + g]
	return d


## Cartel con marco de neón. `cols` × `rows` glifos.
func _sign(x: float, y: float, cols: int, rows: int, size: float, color: String) -> String:
	var step := size * 1.55
	var w := cols * step + size * 0.7
	var h := rows * step + size * 0.7
	var d := ""
	for r in rows:
		for c in cols:
			d += _glyph(x + (c - (cols - 1) * 0.5) * step, y + (r - (rows - 1) * 0.5) * step, size)
	var plate := "M%.1f %.1fh%.1fv%.1fh-%.1fz" % [x - w * 0.5, y - h * 0.5, w, h, w]
	return '<path fill="%s" opacity=".20" stroke="%s" stroke-width="10" stroke-linejoin="round" d="%s"/><path fill="#33192f" stroke="%s" stroke-width="6" stroke-linejoin="round" d="%s"/><path fill="none" stroke="%s" stroke-width="2.6" stroke-linejoin="round" d="%s"/><path fill="none" stroke="%s" stroke-width="%.1f" stroke-linecap="round" stroke-linejoin="round" d="%s"/><path fill="none" stroke="#fff6dc" stroke-width="%.1f" stroke-linecap="round" stroke-linejoin="round" opacity=".8" d="%s"/>' % [
			color, color, plate, EDGE, plate, color, plate, color, size * 0.24, d, size * 0.08, d]


# ================================================================ azotea

func land_svg() -> String:
	var s := "<defs>%s" % SYMBOLS
	s += '<linearGradient id="floor" gradientUnits="userSpaceOnUse" x1="0" y1="200" x2="0" y2="600"><stop stop-color="%s"/><stop offset="1" stop-color="%s"/></linearGradient>' % _p.floor
	for id: String in ["lead", "second", "third"]:
		s += '<linearGradient id="r_%s" gradientUnits="userSpaceOnUse" x1="0" y1="206" x2="0" y2="282"><stop stop-color="%s" stop-opacity="%.2f"/><stop offset="1" stop-color="%s" stop-opacity="0"/></linearGradient>' % [id, _p[id], 0.21 if _wet else 0.11, _p[id]]
		s += '<linearGradient id="n_%s" gradientUnits="userSpaceOnUse" x1="0" y1="596" x2="0" y2="540"><stop stop-color="%s" stop-opacity="%.2f"/><stop offset="1" stop-color="%s" stop-opacity="0"/></linearGradient>' % [id, _p[id], 0.16 if _wet else 0.08, _p[id]]
	s += '<linearGradient id="beam" x2="0" y2="1"><stop stop-color="%s" stop-opacity="0"/><stop offset="1" stop-color="%s" stop-opacity=".34"/></linearGradient>' % ["#" + (_p.holo as Color).to_html(false), "#" + (_p.holo as Color).to_html(false)]
	s += '<linearGradient id="booth" x2="0" y2="1"><stop stop-color="#ffd58a"/><stop offset="1" stop-color="#e88a4e"/></linearGradient></defs>'
	s += _blocks() + _street()
	s += '<path fill="url(#floor)" stroke="%s" stroke-width="3" d="M-210 203H1362V600H-210Z"/>' % EDGE
	s += _deck() + strew(["tar", "crack", "grit", "grit"], 64, 222, 572, 0.95) + _shine()
	s += _parapet()
	return s


## Edificios vecinos a los lados, con sus carteles grandes. El centro queda libre para el tren.
func _blocks() -> String:
	var s := '<g stroke="%s" stroke-width="3" stroke-linejoin="round">' % EDGE
	var signs := ""
	var colors: Array[String] = [_p.lead, _p.second, _p.third]
	for b: Array in [[-206, 118, 34], [-84, 96, 74], [30, 84, 52], [1034, 88, 58], [1126, 100, 30], [1230, 130, 70]]:
		var x := float(b[0]) + rng.randf_range(-6, 6)
		var w := float(b[1])
		var y := float(b[2]) + rng.randf_range(-12, 12)
		s += '<path fill="%s" d="M%.0f 206V%.0fH%.0fV206Z"/><path fill="%s" stroke="none" d="M%.0f 205V%.0fH%.0fV205Z"/><path fill="%s" d="M%.0f %.0fh%.0fv9h-%.0fz"/>' % [
				_p.near[1], x, y, x + w, _p.near[0], x + w * 0.72, y + 8, x + w - 1.5, _p.wall[0], x - 4, y - 5, w + 8, w + 8]
		var wy := y + 20.0
		while wy < 150.0:
			for c in 3:
				if rng.randf() < 0.62:
					s += '<path stroke-width="2" fill="%s" d="M%.1f %.1fh13v15h-13z"/>' % [[_p.lit[0], _p.lit[1], _p.wall[2]][rng.randi() % 3], x + 9 + c * (w - 26) / 2.6, wy]
			wy += 26.0
		match rng.randi() % 3:
			0: s += '<path fill="none" d="M%.0f %.0fv-34m-9 8h18m-14 8h10"/>' % [x + w * 0.4, y - 5]
			1: s += '<path fill="#8a5a4c" d="M%.0f %.0fv-20h30v20z"/><path fill="#6b3f42" d="M%.0f %.0fl18 -11l18 11z"/>' % [x + w * 0.3, y - 5, x + w * 0.3 - 3, y - 25]
			2: s += '<path fill="%s" d="M%.0f %.0fa17 17 0 0 0 28 -20z"/><path fill="none" d="M%.0f %.0fl10 -14M%.0f %.0fv10"/>' % [_p.wall[0], x + w * 0.35, y - 12, x + w * 0.35 + 14, y - 22, x + w * 0.35 + 12, y - 12]
	for i in 6: # Tres carteles por lado: uno vertical, uno apaisado y uno cuadrado.
		@warning_ignore("integer_division")
		var side := i / 3
		var x: float = [-112.0, 78.0, -52.0, 1262.0, 1068.0, 1204.0][i] + rng.randf_range(-8, 8)
		var color := colors[(i + rng.randi() % 2) % 3]
		signs += [_sign(x, rng.randf_range(94, 108), 1, 4, 13, color), _sign(x, rng.randf_range(84, 100), 1, 3, 15, color), _sign(x, rng.randf_range(40, 58), 3, 1, 13, color)][i % 3] if side == 0 or i % 3 != 2 else _sign(x, rng.randf_range(38, 54), 2, 2, 12, color)
	return s + "</g>" + signs


## Fila de puestos y trastos apoyada en el borde del fondo.
func _street() -> String:
	var s := '<path fill="%s" stroke="%s" stroke-width="3" d="M-210 206V178H1362V206Z"/><path fill="%s" d="M-210 180H1362V186H-210Z"/>' % [_p.wall[1], EDGE, _p.wall[0]]
	var bricks := ""
	for i in 60:
		bricks += "M%.0f %.0fh14" % [rng.randf_range(-200, 1340), 192.0 + 6.0 * (i % 2)]
	s += '<path stroke="%s" stroke-width="2" opacity=".6" d="%s"/>' % [_p.wall[2], bricks]
	var colors := ["lead", "second", "third"]
	var x := -196.0 + rng.randf_range(0, 40)
	var kind := rng.randi() % 4
	s += '<g stroke="%s" stroke-width="3" stroke-linejoin="round" stroke-linecap="round">' % EDGE
	var placed := false                ## El proyector del holograma necesita su hueco
	while x < 1340.0:
		var limit := 1400.0 if placed else _holo_x - 58.0
		if x + 128.0 < limit:
			var id: String = colors[rng.randi() % 3]
			s += _stall(x + 62.0, id, kind % 4)
			_stalls.append(x + 62.0)
			_lights.append([x + 62.0, id])
			kind += 1
			x += 134.0
		for i in rng.randi_range(1, 3):
			if x + 44.0 > limit:
				break
			var pick := rng.randi() % 5
			if pick == 3:
				s += _vending(x + 18.0, colors[rng.randi() % 3])
				x += 42.0
			elif pick == 4:
				s += _pipes(x + 20.0)
				_vents.append(x + 29.0)
				x += 46.0
			else:
				s += '<use xlink:href="#%s" transform="translate(%.0f 205)"/>' % [["pot", "crate", "drum"][pick], x + 18.0]
				x += 42.0
		x += rng.randf_range(4, 22)
		if not placed and x + 44.0 > limit:
			s += _projector(_holo_x)
			_lights.append([_holo_x, "third" if turn == 0 else "lead"])
			placed = true
			x = _holo_x + 62.0
	return s + "</g>" + _cables()


## Puesto con toldo a rayas: fideos, fruta, juguetes o máscaras.
func _stall(x: float, id: String, kind: int) -> String:
	var c := Color(_p[id])
	var cloth := c.lerp(Color("6b3a48"), 0.28).to_html(false)
	var s := '<g transform="translate(%.0f 206)"><path fill="url(#booth)" d="M-54 0V-54H54V0Z"/><path fill="none" stroke="#8c4a3a" stroke-width="2.4" d="M-50 -34H50"/>' % x
	s += [
		'<path stroke-width="2.4" fill="#c8455a" d="M-40 -22h22q-2 12 -11 12t-11 -12z"/><path stroke-width="2.4" fill="#fff0cf" d="M4 -22h22q-2 12 -11 12t-11 -12z"/><path fill="none" stroke="#fff0cf" stroke-width="2.4" d="M-36 -24q4 -5 8 0t8 0M8 -24q4 -5 8 0t7 0"/><path stroke-width="2.4" fill="#8c5a4a" d="M-46 -34v-8h9v8zM-32 -34v-10h7v10zM34 -34v-9h10v9z"/>',
		'<g stroke-width="2.2"><g fill="#ff7a3d"><circle cx="-40" cy="-19" r="6"/><circle cx="-28" cy="-19" r="6"/><circle cx="-34" cy="-27" r="6"/></g><g fill="#a6d84f"><circle cx="-6" cy="-19" r="6"/><circle cx="6" cy="-19" r="6"/><circle cx="0" cy="-27" r="6"/></g><g fill="#e0486a"><circle cx="28" cy="-19" r="6"/><circle cx="40" cy="-19" r="6"/><circle cx="34" cy="-27" r="6"/></g></g>',
		'<g stroke-width="2.2"><path fill="#6f9a4c" d="M-42 -13v-12h12v12zM-44 -25q8 -11 16 0z"/><path fill="#b8607a" d="M-10 -13v-12h14v12zM-7 -25v-8h8v8z"/><path fill="#fff0cf" d="M24 -13v-15h18v15zM28 -28v-6h10v6z"/><circle cx="29" cy="-21" r="1.500"/><circle cx="37" cy="-21" r="1.500"/></g>',
		'<g stroke-width="2.2"><path fill="#fff0cf" d="M-42 -32q10 -6 20 0q0 18 -10 20q-10 -2 -10 -20z"/><path fill="#e0486a" d="M-10 -32q10 -6 20 0q0 18 -10 20q-10 -2 -10 -20z"/><path fill="#a6d84f" d="M22 -32q10 -6 20 0q0 18 -10 20q-10 -2 -10 -20z"/><path stroke-width="2.6" d="M-37 -25h3M-29 -25h3M-5 -25h3M3 -25h3M27 -25h3M35 -25h3"/></g>',
	][kind]
	s += '<path fill="%s" d="M-60 0V-13H60V0Z"/><path fill="none" stroke-width="2" d="M-30 -11V-2M0 -11V-2M30 -11V-2"/>' % _p.wall[0]
	s += '<path fill="none" stroke-width="5" d="M-56 0V-54M56 0V-54"/>'
	for i in 8:
		var a := -52.0 + i * 13.0
		var b := -68.0 + i * 17.0
		s += '<path stroke-width="2" fill="#%s" d="M%.1f -72H%.1fL%.1f -48q-8.500 9 -17 0Z"/>' % [cloth if i % 2 == 0 else "f3dcc0", a, a + 13, b + 17]
	return s + '<path fill="none" stroke-width="3" d="M-52 -72H52L68 -48M-52 -72L-68 -48"/></g>'


func _vending(x: float, id: String) -> String:
	return '<g transform="translate(%.0f 206)"><path fill="%s" d="M-17 0V-58H17V0Z"/><path fill="#ffe3b0" stroke-width="2.4" d="M-12 -52H6V-20H-12Z"/><g stroke-width="1.6"><path fill="#e0486a" d="M-10 -42h5v8h-5z"/><path fill="#a6d84f" d="M-3 -42h5v8h-5z"/><path fill="#ff8a3d" d="M-10 -30h5v8h-5z"/><path fill="#b8607a" d="M-3 -30h5v8h-5z"/></g><path fill="#fff6dc" stroke-width="1.8" d="M9 -48h5v7h-5z"/><path fill="#2d1828" stroke-width="2" d="M-11 -14H11V-6H-11Z"/></g>' % [x, "#" + Color(_p[id]).lerp(Color("5a3344"), 0.35).to_html(false)]


## Bajante con codo y rejilla: por la boca sale vapor.
func _pipes(x: float) -> String:
	return '<g transform="translate(%.0f 206)"><path fill="none" stroke-width="15" stroke-linecap="butt" d="M-10 0V-34Q-10 -44 0 -44H9V-54"/><path fill="none" stroke="#a5788a" stroke-width="9.500" stroke-linecap="butt" d="M-10 0V-34Q-10 -44 0 -44H9V-54"/><path fill="none" stroke="#d3a7b0" stroke-width="2.500" stroke-linecap="butt" d="M-13 0V-34"/><path fill="#c58f9c" stroke-width="2.600" d="M-20 -22H0V-15H-20ZM-1 -60H19V-52H-1Z"/><path fill="#7d5a68" d="M4 0V-26H26V0Z"/><path fill="none" stroke-width="2" d="M8 -20H22M8 -14H22M8 -8H22"/></g>' % x


func _projector(x: float) -> String:
	var tone := "#" + (_p.holo as Color).to_html(false)
	return '<g transform="translate(%.0f 206)"><path stroke="none" fill="url(#beam)" d="M-26 -26L-74 -190H74L26 -26Z"/><path fill="%s" d="M-46 0L-38 -16H38L46 0Z"/><path fill="%s" d="M-34 -16L-28 -28H28L34 -16Z"/><ellipse cx="0" cy="-28" rx="25" ry="5" fill="%s"/><path fill="none" stroke="%s" stroke-width="3" d="M-34 -8H34"/></g>' % [x, _p.wall[1], _p.wall[0], tone, tone]


## Guirnaldas de cable: en los puntos anotados en `_lamps` cuelgan farolillos.
func _cables() -> String:
	var d := ""
	var xs: Array[float] = [-210.0, 24.0, 262.0, 498.0, 716.0, 938.0, 1140.0, 1362.0]
	var posts := ""
	for i in xs.size() - 1:
		var a := Vector2(xs[i], 122)
		var b := Vector2(xs[i + 1], 122)
		var sag := rng.randf_range(24, 36)
		d += "M%.0f %.0fQ%.0f %.0f %.0f %.0f" % [a.x, a.y, (a.x + b.x) * 0.5, a.y + sag * 2.0, b.x, b.y]
		posts += "M%.0f 206V116" % a.x
		for k in 4:
			var t := (k + 0.5) / 4.0
			_lamps.append(Vector2(lerpf(a.x, b.x, t), a.y + sag * 4.0 * t * (1.0 - t)))
	return '<path fill="none" stroke="%s" stroke-width="7" d="%s"/><path fill="none" stroke="#8a5a62" stroke-width="3" d="%s"/><path fill="none" stroke="%s" stroke-width="2.6" d="%s"/>' % [EDGE, posts, posts, EDGE, d]


## Paños de asfalto en perspectiva y un resto de pintura vieja junto a los bordes.
func _deck() -> String:
	var lines := ""
	var tones := ["", ""]
	var vs: Array[float] = [-60.0, 330.0, 800.0, 1390.0, 2170.0]
	for r in vs.size() - 1:
		if r > 0:
			lines += "M-200 %.1fH1352" % ground(0, vs[r]).y
		for k in range(-6, 7):
			var u := k * 390.0 + (195.0 if r % 2 else 0.0)
			var p := ground(u, vs[r])
			var q := ground(u, vs[r + 1])
			lines += "M%.1f %.1fL%.1f %.1f" % [p.x, p.y, q.x, q.y]
			var p2 := ground(u + 390.0, vs[r])
			var q2 := ground(u + 390.0, vs[r + 1])
			if rng.randf() < 0.45:
				tones[rng.randi() % 2] += "M%.1f %.1fL%.1f %.1fL%.1f %.1fL%.1f %.1fZ" % [p.x, p.y, q.x, q.y, q2.x, q2.y, p2.x, p2.y]
	var s := '<path fill="#fff" opacity=".055" d="%s"/><path fill="#2d1828" opacity=".05" d="%s"/><path fill="none" stroke="#3f303a" stroke-width="2.4" opacity=".20" d="%s"/>' % [tones[0], tones[1], lines]
	var paint := ""
	var x := -200.0
	while x < 1352.0:
		if rng.randf() < 0.8:
			paint += "M%.0f 214h40l-3 5h-40zM%.0f 577h62l3 7h-62z" % [x, x]
		x += 78.0
	return s + '<path fill="#ffe2ae" opacity=".34" d="%s"/>' % paint


## Reflejos: se estiran hacia dentro desde los bordes y mueren antes de las filas de combate.
func _shine() -> String:
	var s := ""
	for l: Array in _lights: # Tres capas de distinto ancho: el borde queda blando.
		var x := float(l[0])
		for w: float in [62.0, 46.0, 30.0]:
			s += '<path fill="url(#r_%s)" d="M%.0f 206H%.0fQ%.0f 250 %.0f 282H%.0fQ%.0f 250 %.0f 206Z"/>' % [l[1], x - w, x + w, x + w * 0.9, x + w * 0.55, x - w * 0.55, x - w * 0.9, x - w]
		if _wet:
			s += '<path fill="url(#r_%s)" d="M%.0f 206h13q-6 16 -2 30t-5 34q-7 -18 -3 -32t-3 -32zM%.0f 206h10q5 18 1 34t-4 38q-6 -20 -4 -36t-3 -36z"/>' % [l[1], x - 34, x + 18]
	var ids := ["lead", "second", "third"]
	for i in 10:
		var x := -130.0 + i * 156.0 + rng.randf_range(-20, 20)
		for w: float in [70.0, 50.0, 30.0]:
			s += '<path fill="url(#n_%s)" d="M%.0f 596H%.0fQ%.0f 566 %.0f 540H%.0fQ%.0f 566 %.0f 596Z"/>' % [ids[i % 3], x - w, x + w, x + w * 0.9, x + w * 0.5, x - w * 0.5, x - w * 0.9, x - w]
	for i in 12: # Charcos muy planos pegados a los dos bordes.
		var far_side := i % 2 == 0
		var x := rng.randf_range(-180, 1330)
		var y := rng.randf_range(222, 236) if far_side else rng.randf_range(566, 580)
		var k := rng.randf_range(0.7, 1.2) * (0.6 if far_side else 1.0)
		if _wet:
			s += '<path fill="#ffe0d0" opacity=".17" transform="translate(%.0f %.0f) scale(%.2f)" d="M-70 0Q-50 -8 -14 -6Q20 -11 48 -4Q78 -2 66 5Q30 11 -8 7Q-58 10 -70 0Z"/>' % [x, y, k]
	return s


## Murete cercano: remate de teja, tubo de neón, macetas, y por debajo la fachada con sus toldos.
func _parapet() -> String:
	var s := '<g stroke="%s" stroke-width="3.5" stroke-linejoin="round" stroke-linecap="round">' % EDGE
	s += '<path fill="%s" d="M-210 606H1362V770H-210Z"/>' % _p.wall[1]
	var x := -206.0
	while x < 1360.0:
		s += '<path fill="%s" d="M%.0f 594h48v17h-48z"/>' % [_p.wall[0], x]
		x += 48.0
	s += '<path stroke="none" fill="#fff" opacity=".14" d="M-200 596H1352V600H-200Z"/>'
	# Tubo de neón: un halo ancho y un núcleo claro.
	for w: Array in [[15.0, 0.16, _p.lead], [8.0, 0.35, _p.lead], [4.5, 1.0, _p.lead], [1.6, 1.0, "#fff3dc"]]:
		s += '<path fill="none" stroke="%s" stroke-width="%.1f" opacity="%.2f" d="M-200 624H1352"/>' % [w[2], w[0], w[1]]
	for i in 13:
		s += '<path fill="#8a5a62" stroke-width="2.400" d="M%.0f 618h8v12h-8z"/>' % (-184.0 + i * 124.0)
	# Fachada: ventanas y carteles bajos, para las ventanas altas.
	var colors: Array[String] = [_p.second, _p.third, _p.lead]
	for i in 9:
		var wx := -150.0 + i * 176.0
		s += '<path fill="%s" d="M%.0f 662h92v90h-92z"/><path stroke-width="2.400" fill="none" d="M%.0f 662v90M%.0f 662v90"/>' % [[_p.lit[0], _p.lit[1], _p.wall[2]][rng.randi() % 3], wx - 46, wx - 15, wx + 16]
		for k in 6:
			s += '<path stroke-width="2.200" fill="%s" d="M%.1f 648h18l2 20q-10 9 -20 0z"/>' % ["#%s" % Color(colors[i % 3]).lerp(Color("5a3344"), 0.35).to_html(false) if k % 2 == 0 else "#f3dcc0", wx - 54 + k * 18]
	s += "</g>"
	for i in 8:
		s += _sign(-62.0 + i * 176.0, 700, 1, 2, 13, colors[(i + 1) % 3])
	s += '<g stroke="%s" stroke-width="3" stroke-linejoin="round">' % EDGE
	x = -170.0
	while x < 1340.0: # Macetas y cajas sobre el murete, bajas.
		var thing := '<use xlink:href="#%s" transform="translate(%.0f 612) scale(%.2f)"/>' % [["pot", "pot", "crate"][rng.randi() % 3], x, rng.randf_range(0.62, 0.8)]
		if absf(x - _cat_x) > 48.0:
			s += thing
		x += rng.randf_range(110, 230)
	return s + "</g>"


# ================================================================ lo que se mueve

func build() -> void:
	_window_lights()
	# Tren: un solo dibujo con tres vagones, y su luz corriendo por el borde del suelo.
	var skin: String = [_p.second, _p.lead, "#c8a24a"][rng.randi() % 3]
	_train = sprite(piece("tren" + skin, Vector2(1500, 130), _train_svg(skin), 6.0), Vector2(-600, TRACK - 21), 560, far)
	_train_glow = sprite(FxArt.tex("brillo"), Vector2(-600, 206), 620, near)
	_train_glow.scale.y *= 0.075
	_train_glow.modulate = Color(_p.lit[0], 0.62 if _wet else 0.36)
	_hologram()
	_paper_lamps()
	var drone := piece("dron", Vector2(150, 120), '<path stroke-width="9" d="M28 34H122"/><path stroke="none" fill="#fff" opacity=".5" d="M4 24Q28 14 52 24Q28 32 4 24ZM98 24Q122 14 146 24Q122 32 98 24Z"/><path stroke-width="6" d="M28 24V38M122 24V38"/><path fill="#c58f9c" d="M44 28H106L98 54H52Z"/><path stroke="none" fill="#e8bcc2" d="M50 32H84L80 40H52Z"/><circle cx="75" cy="44" r="7" fill="#ffd070" stroke-width="4"/><path fill="#b9793f" d="M50 60H100V98H50Z"/><path stroke="none" fill="#ffc98a" d="M70 63H80V95H70Z"/><path stroke-width="4" d="M56 54V60M94 54V60"/>', 6.0)
	for i in 2:
		_drones.append(sprite(drone, Vector2(-400, 40), 36.0 - i * 9.0, far))
	_steam()
	for i in 2: # Dos carteles colgantes que se mecen.
		var color: String = [_p.second, _p.third][i]
		var tex := piece("letrero%d" % rng.randi(), Vector2(200, 160), '<path stroke-width="5" d="M60 4V34M140 4V34"/>' + _sign(100, 88, 2, 1, 46, color), 6.0)
		var x: float = [rng.randf_range(196, 236), rng.randf_range(916, 960)][i]
		var s := sprite(tex, Vector2(x, 41), 62, far)
		s.offset = Vector2(0, 70)
		_signs.append(s)
	# Gata de juguete en el murete, con la cola colgando.
	_tail = sprite(piece("cola", Vector2(60, 110), '<path stroke-width="17" d="M30 8Q22 52 34 76Q40 94 26 100"/><path stroke="#e8954f" stroke-width="9" d="M30 8Q22 52 34 76Q40 94 26 100"/>'), Vector2(_cat_x + 19, 596), 17, near)
	_tail.offset = Vector2(0, 47)
	sprite(piece("gata", Vector2(170, 100), '<path fill="#e8954f" d="M22 92Q10 60 44 50Q90 34 134 58Q160 74 148 92Z"/><path stroke="none" fill="#c06a3a" d="M80 48L92 47L90 64ZM102 48L114 51L108 68ZM124 90Q146 88 146 74Q152 84 146 90Z"/><path fill="#e8954f" d="M12 66L10 34L26 42Q38 38 50 42L64 32L64 66Q62 84 38 84Q14 84 12 66Z"/><path stroke="none" fill="#f7c48c" d="M26 68Q38 58 50 68Q50 80 38 80T26 68Z"/><path stroke-width="4" d="M22 58Q26 62 31 58M46 58Q51 62 55 58M38 68V71"/>', 6.0), Vector2(_cat_x, 584), 46, near)
	if _wet:
		_rain()
	else: # Pavesas de las planchas.
		motes(FxArt.tex("disco"), 26, """
	float k = fract(seconds * (0.05 + 0.04 * r2) + r1);
	at = vec2(r2 * 1560.0 - 200.0 + sin(seconds * 0.6 + i * 1.9) * 22.0, mix(200.0, 610.0, step(0.5, r1)) - k * 120.0);
	size = (3.8 + 2.0 * r1) * (1.0 - k * 0.6);
	alpha = 0.8 * smoothstep(0.0, 0.15, k) * (1.0 - k);
""", near, Color("ffc46a"))


func _train_svg(skin: String) -> String:
	var s := ""
	for car in 3:
		var x := 10.0 + car * 494.0
		var nose := car == 2
		s += '<g transform="translate(%.0f 0)"><path fill="%s" d="%s"/>' % [x, skin, "M6 108V26Q6 12 20 12H400Q446 16 474 76Q480 108 460 108Z" if nose else "M6 108V26Q6 12 20 12H464Q478 12 478 26V108Z"]
		s += '<path stroke="none" fill="#5a2c44" d="M9 84H%dV105H9Z"/><path stroke="none" fill="#fff" opacity=".35" d="M20 17H%dV23H20Z"/>' % [472 if nose else 475, 392 if nose else 462]
		for w in 5 if nose else 6:
			s += '<path fill="#ffe2a0" stroke-width="5" d="M%d 34h52v38h-52z"/>' % (26 + w * 74)
			if rng.randf() < 0.7: # Pasajeros a contraluz.
				s += '<path stroke="none" fill="#7a3f4c" d="M%d 72v-10q0 -7 7 -8a9 9 0 1 1 10 0q7 1 7 8v10z"/>' % (32 + w * 74 + rng.randi_range(0, 18))
		if nose:
			s += '<path fill="#fff3cf" stroke-width="5" d="M400 32Q430 38 450 72H400Z"/><circle cx="462" cy="90" r="9" fill="#fff6dc" stroke-width="4"/>'
		s += '<path fill="#3a2233" stroke-width="4" d="M40 108h70l-8 14h-54zM360 108h70l-8 14h-54z"/></g>'
	return s + '<path stroke-width="12" d="M488 88h20M982 88h20"/>'


## Soldado de juguete gigante, de los de peana, dibujado con luz. Gira despacio sobre sí mismo.
func _hologram() -> void:
	var pose := rng.randi() % 2
	var arms: String = [
		# Apunta con el fusil.
		'<path d="M58 116L64 96L98 100L120 116L146 108L150 120L118 134L92 124Z"/><path d="M62 92L96 90V84H150V88L206 90V98H150L146 106H108L98 104L66 112Z"/>',
		# Saluda, con el fusil al hombro.
		'<path d="M66 40L78 38L74 170H64Z"/><path d="M62 112L72 100L86 112L80 150L68 150Z"/><path d="M128 104L142 112L160 84L136 62L130 70L144 86L132 98Z"/>',
	][pose]
	var tex := piece("holograma%d" % pose, Vector2(220, 300), '<g fill="#a8a8a8" stroke="#ffffff"><ellipse cx="106" cy="280" rx="80" ry="14"/><path d="M80 176L64 262L48 270V278H88L108 204L124 262L120 278H162L160 270L146 262L136 176Z"/><path d="M70 104Q104 88 138 104L142 182Q106 194 72 182Z"/><path fill="#8a8a8a" d="M70 160Q106 172 142 160V174Q106 186 72 174Z"/><path fill="#8a8a8a" d="M82 120h20v22h-20zM112 120h20v22h-20z"/><circle cx="106" cy="68" r="26"/><path fill="#cfcfcf" d="M66 62Q66 22 106 22T146 62L154 70H60Z"/>%s</g>' % arms, 5.0)
	_holo = sprite(tex, Vector2(_holo_x, 92), 122, far)
	var mat := ShaderMaterial.new()
	mat.shader = Shader.new()
	mat.shader.code = """shader_type canvas_item;
uniform float seconds;
void fragment() {
	vec4 t = texture(TEXTURE, UV);
	float lines = 0.80 + 0.20 * smoothstep(-0.2, 0.2, sin(UV.y * 190.0 - seconds * 2.2));
	float sweep = smoothstep(0.10, 0.0, abs(UV.y - fract(seconds * 0.11) * 1.3 + 0.15));
	vec3 tone = COLOR.rgb;
	COLOR = vec4(mix(tone * (0.62 + 0.55 * t.r), vec3(1.0, 1.0, 0.94), smoothstep(0.85, 1.0, t.r) * 0.45 + sweep * 0.25), t.a * COLOR.a * lines * mix(0.86, 1.0, UV.y));
}"""
	_holo.material = mat
	_holo.modulate = _p.holo
	_moving.append(mat)


## Ventanas que se encienden y se apagan despacio, cada una a su ritmo.
func _window_lights() -> void:
	if _windows.is_empty():
		return
	var pane := piece("ventana", Vector2(64, 80), '<path stroke="none" fill="#fff" d="M8 4H56V76H8Z"/>')
	var count := mini(_windows.size(), 26)
	var batch := motes(pane, count, """
	size = 9.0;
	alpha = smoothstep(-0.1, 0.35, sin(seconds * (0.16 + 0.12 * r1) + r2 * 6.28));
	COLOR.rgb = mix(vec3(1.0, 0.77, 0.43), vec3(1.0, 0.58, 0.40), step(0.7, r2));
""", far)
	for i in count:
		@warning_ignore("integer_division")
		batch.multimesh.set_instance_transform_2d(i, Transform2D(0.0, _windows[i * _windows.size() / count]))


## Farolillos de papel. Con lluvia cuelgan apagados casi todos; en la noche seca lucen y tienen halo.
func _paper_lamps() -> void:
	var lamp := piece("farolillo", Vector2(100, 100), _upside(100, '<path stroke-width="5" d="M50 2V18M50 84V96M44 98H56"/><path fill="#fff" d="M34 20H66Q88 50 66 80H34Q12 50 34 20Z"/><path stroke-width="3.5" opacity=".5" d="M40 20Q26 50 40 80M60 20Q74 50 60 80"/><path fill="#7a4a3c" stroke-width="4" d="M34 15H66V24H34ZM34 77H66V86H34Z"/>'), 6.0)
	var tint := "vec3(%s)" % ("1.0, 0.72, 0.36" if turn == 0 else "1.0, 0.56, 0.66")
	var dim := "0.62" if _wet else "1.0"
	var sway := """
	float a = 0.13 * sin(seconds * (1.0 + 0.3 * r1) + i * 1.7);
	at = vec2(-sin(a), cos(a)) * 11.0;
"""
	for layer in 2:
		if layer == 0 and _wet:
			continue
		var batch := motes(FxArt.tex("brillo") if layer == 0 else lamp, _lamps.size(), sway + ("	size = 62.0;\n	alpha = 0.40 + 0.08 * sin(seconds * 0.8 + i);\n	COLOR.rgb = %s;\n" % tint if layer == 0 else "	size = 25.0;\n	turn = a;\n	COLOR.rgb = mix(%s, vec3(1.0, 0.88, 0.58), step(0.6, r2)) * %s;\n" % [tint, dim]), near)
		for i in _lamps.size():
			batch.multimesh.set_instance_transform_2d(i, Transform2D(0.0, _lamps[i]))


## `motes` pinta sus cuadros con el eje vertical invertido: las piezas con arriba y abajo se dibujan del revés.
static func _upside(high: int, body: String) -> String:
	return '<g transform="matrix(1 0 0 -1 0 %d)">%s</g>' % [high, body]


## Voluta blanca con la sombra abajo a la derecha, para teñirla.
static func _puff() -> Texture2D:
	return piece("voluta_limpia", Vector2(128, 128), _upside(128, '<g stroke="none"><circle cx="64" cy="64" r="62" fill="#b9b0c0"/><circle cx="58" cy="57" r="53" fill="#dcd6e0"/><circle cx="54" cy="51" r="44" fill="#fff"/></g>'))


## Vapor de las bajantes y de los puestos de fideos.
func _steam() -> void:
	if _vents.is_empty():
		_vents.append(_stalls[0])
	var a := _vents[0]
	var b := _vents[-1]
	for pass_ in 2:
		motes(FxArt.tex("disco") if pass_ == 0 else _puff(), 12, """
	float k = fract(floor(i / 2.0) / 6.0 + seconds * 0.15);
	at = vec2(mix(%.1f, %.1f, mod(i, 2.0)) + k * k * 26.0 + sin(i * 2.1 + k * 4.0) * 5.0, 143.0 - k * 52.0);
	size = (7.0 + 19.0 * k) * (1.0 - smoothstep(0.70, 1.0, k)) %s;
""" % [a, b, "+ 3.0 * (1.0 - smoothstep(0.9, 1.0, k))" if pass_ == 0 else ""], near, Color(EDGE) if pass_ == 0 else Color("e6c6c8"))


## Lluvia fina y anillos donde cae, solo junto a los bordes.
func _rain() -> void:
	motes(piece("lluvia", Vector2(64, 64), _upside(64, '<path stroke="#fff" stroke-width="2.2" d="M40 4L26 60"/>')), 58, """
	float fall = fract(r2 + seconds * (0.85 + 0.35 * r1));
	at = vec2(r1 * 1700.0 - 200.0 - fall * 210.0, fall * 880.0 - 120.0);
	size = 24.0 + 12.0 * r2;
	alpha = 0.34;
""", near, Color("ffe6dc"))
	motes(piece("anillo", Vector2(96, 96), '<ellipse cx="48" cy="48" rx="40" ry="14" stroke="#fff" stroke-width="5"/>'), 20, """
	float n = seconds * (0.7 + 0.3 * r2) + r1;
	float k = fract(n);
	at = vec2(rnd(i + floor(n)) * 1540.0 - 190.0, mix(214.0 + 22.0 * r2, 562.0 + 24.0 * r2, mod(i, 2.0)));
	size = (6.0 + 22.0 * k) * mix(0.6, 1.0, mod(i, 2.0));
	alpha = 0.45 * (1.0 - k);
""", near, Color("fff0e6"))


func move(_delta: float) -> void:
	# Cruza en unos catorce segundos y descansa otros seis; una vez va y otra vuelve.
	var lap := (time + 5.0) / 20.0
	var u := minf(fposmod(lap, 1.0) / 0.7, 1.0)
	var back := int(lap) % 2 == 1
	_train.position.x = lerpf(-500.0, 1652.0, 1.0 - u if back else u)
	_train.flip_h = back
	_train_glow.position.x = _train.position.x
	_holo.scale.x = _holo.scale.y * (0.90 + 0.10 * cos(time * 0.55))
	_holo.position.y = 92.0 + sin(time * 0.7) * 2.5
	_holo.rotation = sin(time * 0.4) * 0.02
	for i in _drones.size():
		var k := fposmod(time * (0.030 + i * 0.011) + 0.35 + i * 0.4, 1.0)
		_drones[i].position = Vector2(lerpf(-260.0, 1410.0, k if i == 0 else 1.0 - k), 44.0 - i * 26.0 + sin(time * 0.9 + i * 2.0) * 7.0)
		_drones[i].rotation = (0.10 if i == 0 else -0.10) + sin(time * 1.3 + i) * 0.04
	for i in _signs.size():
		_signs[i].rotation = sin(time * 0.9 + i * 2.0) * 0.05
	_tail.rotation = sin(time * 1.1) * 0.28
