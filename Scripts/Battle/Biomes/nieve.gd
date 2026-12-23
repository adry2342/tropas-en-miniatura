extends Biome
## El expreso del norte: un tren de vapor cruza el viaducto del lago helado. En la segunda ronda cae la noche
## con aurora o llega la ventisca, y se encienden las ventanas. Cuando la locomotora pasa junto al muñeco de
## nieve, el maquinista pita y saluda, al muñeco le salta el sombrero y un abeto suelta su carga.

const RAIL := 146.0
const SPEED := 62.0
const LAP := 1950.0 ## Recorrido completo del tren: 31 s, uno por historia
const TRAIN_SCALE := 0.95
const TRAIN_BOX := Vector2(432, 116)
const TRAIN_FOOT := 53.0 ## Del centro del dibujo al raíl

const DAY := {"sky": ["#3f93d0", "#a9dbf0", "#fdf3dc"], "light": "#f7fcff", "base": "#e2ecf5", "shade": "#a8c3dc", "line": "#4f6b8e",
	"ground": ["#e1e8ef", "#abc1d5"], "drift": ["#cfe0ee", "#b4cce1", "#93b1cf"], "fir": ["#3a7a83", "#265463", "#569a98"], "lake": ["#a5d6e6", "#5e9fc4"], "tint": Color.WHITE}
const NIGHT := {"sky": ["#111935", "#36457f", "#7b83bd"], "light": "#dbe7f8", "base": "#bccde6", "shade": "#7f99c3", "line": "#3c4f7c",
	"ground": ["#b6c8de", "#8a9ebf"], "drift": ["#a9bfdc", "#8ca5c9", "#6c86b0"], "fir": ["#2f6272", "#1f4255", "#437e89"], "lake": ["#6d86bd", "#38538a"], "tint": Color("8b9fd0")}
const STORM := {"sky": ["#56708c", "#93afbf", "#d3dfe0"], "light": "#eef4f8", "base": "#d0dce7", "shade": "#94adc6", "line": "#48617f",
	"ground": ["#c3d1de", "#96aac2"], "drift": ["#bccddd", "#9fb5cb", "#7f98b4"], "fir": ["#386f7b", "#274f5f", "#528a90"], "lake": ["#8fb3c6", "#5b86a2"], "tint": Color("b3c3d2")}

var _p := DAY
var _storm := false
var _hut := 0.0
var _trees := 0.0
var _man := 0.0        ## Muñeco de nieve
var _start := 0.0
var _skate := 0.0
var _train: Sprite2D
var _steam: Sprite2D
var _wave: Sprite2D
var _hat: Sprite2D
var _branch: Sprite2D
var _load: Sprite2D
var _skater: Sprite2D


func chalk() -> Color:
	return Color("355579")


# ================================================================ cielo y sierra

func back_svg() -> String:
	_storm = rng.randf() < 0.5 and turn == 1
	_p = DAY if turn == 0 else (STORM if _storm else NIGHT)
	_hut = rng.randf_range(174, 235)
	if rng.randf() < 0.5:
		_hut = 1152 - _hut
	_trees = 1152 - _hut
	_man = 1078.0 if _trees > 576 else 74.0
	_start = rng.randf_range(500, 680)
	_skate = rng.randf_range(490, 660)
	var s := """<defs><linearGradient id="sky" x2="0" y2="1"><stop stop-color="%s"/><stop offset=".6" stop-color="%s"/><stop offset="1" stop-color="%s"/></linearGradient></defs>
<path fill="url(#sky)" d="M-200 -110H1352V200H-200Z"/>""" % _p.sky
	var stars := ""
	for i in 95:
		stars += '<circle cx="%d" cy="%d" r="%.1f"/>' % [rng.randi_range(-200, 1352), rng.randi_range(-110, 84), rng.randf_range(0.5, 1.6)]
	if turn and not _storm:
		s += '<g fill="#efefff">%s</g>' % stars
	for r in [80, 58]:
		s += '<circle fill="#fff5c8" cx="%.0f" cy="48" r="%d" opacity="%.2f"/>' % [_trees, r, 0.10 if _storm else 0.2]
	# Nubes de algodón con la panza en sombra.
	for i in 8:
		var k := rng.randf_range(0.5, 1.15)
		s += '<g transform="translate(%.0f %.0f) scale(%.2f)" opacity="%.2f"><path fill="%s" d="M-58 14Q-74 12 -70 0Q-64 -12 -48 -9Q-44 -28 -22 -26Q-6 -44 14 -30Q34 -34 38 -15Q58 -18 62 -2Q66 13 50 14Z"/><path fill="%s" d="M-58 14Q-74 12 -70 0Q-50 9 -28 3Q-4 11 18 2Q42 8 61 -4Q66 13 50 14Z"/></g>' % [
				-150 + i * 205 + rng.randf_range(-60, 60), rng.randf_range(-6, 62), k, 0.35 if turn and not _storm else 0.88,
				_hue("#ffffff"), _hue("#cfe3f1")]
	return s


## Color de lejanía teñido por la hora.
func _hue(c: String) -> String:
	return "#" + (Color(c) * (_p.tint as Color)).to_html(false)


## Monte de maqueta: cara al sol, cara en sombra y nieve partida por la arista.
func _peak(x: float, base: float, w: float, h: float, c: Array) -> String:
	var ridge: Array[Vector2] = []
	var left: Array[Vector2] = []
	var right: Array[Vector2] = []
	for i in 5:
		var t := i / 4.0
		var y := base - h * (1.0 - t)
		ridge.append(Vector2(x + w * (0.02 + 0.10 * t + (0.045 if i % 2 else -0.03) * minf(t * 3.0, 1.0)), y))
		left.append(Vector2(x - w * 0.5 * pow(t, 0.9) + (rng.randf_range(-0.03, 0.03) * w if i % 4 else 0.0), y + (h * 0.05 if i == 2 else 0.0)))
		right.append(Vector2(x + w * 0.5 * pow(t, 0.85) + (rng.randf_range(-0.03, 0.03) * w if i % 4 else 0.0), y - (h * 0.05 if i == 1 else 0.0)))
	ridge[0] = Vector2(x, base - h)
	left[0] = ridge[0]
	right[0] = ridge[0]
	var s := '<path fill="%s" d="%s"/><path fill="%s" d="%s"/>' % [c[0], _poly(left, ridge), c[1], _poly(right, ridge)]
	# Una faceta por cara, para que no sean dos planos lisos.
	s += '<path fill="%s" opacity=".55" d="M%.0f %.0fL%.0f %.0fL%.0f %.0fL%.0f %.0fZ"/>' % [c[1], left[2].x + w * 0.09, left[2].y, left[2].x + w * 0.17, left[2].y + h * 0.12, left[3].x + w * 0.22, base, left[3].x + w * 0.04, base]
	s += '<path fill="%s" opacity=".5" d="M%.0f %.0fL%.0f %.0fL%.0f %.0fL%.0f %.0fZ"/>' % [c[0], right[2].x - w * 0.12, right[2].y - h * 0.08, right[2].x - w * 0.04, right[2].y + h * 0.1, right[3].x - w * 0.06, base, right[3].x - w * 0.16, base]
	var a := left[1].lerp(left[2], 0.35)
	var b := right[1].lerp(right[2], 0.2)
	var m := ridge[2]
	s += '<path fill="%s" d="M%.1f %.1fL%.1f %.1fL%.1f %.1fL%.1f %.1fL%.1f %.1fL%.1f %.1fL%.1f %.1fL%.1f %.1fZ"/>' % [c[2], x, base - h, left[1].x, left[1].y, a.x, a.y, lerpf(a.x, m.x, 0.28), a.y - h * 0.07, lerpf(a.x, m.x, 0.46), a.y + h * 0.10, lerpf(a.x, m.x, 0.7), a.y - h * 0.03, m.x, m.y + h * 0.06, ridge[1].x, ridge[1].y]
	return s + '<path fill="%s" d="M%.1f %.1fL%.1f %.1fL%.1f %.1fL%.1f %.1fL%.1f %.1fL%.1f %.1fL%.1f %.1fL%.1f %.1fZ"/>' % [c[3], x, base - h, right[1].x, right[1].y, b.x, b.y, lerpf(b.x, m.x, 0.3), b.y - h * 0.05, lerpf(b.x, m.x, 0.5), b.y + h * 0.12, lerpf(b.x, m.x, 0.75), b.y, m.x, m.y + h * 0.06, ridge[1].x, ridge[1].y]


static func _poly(side: Array[Vector2], ridge: Array[Vector2]) -> String:
	var d := "M%.1f %.1f" % [side[0].x, side[0].y]
	for i in range(1, side.size()):
		d += "L%.1f %.1f" % [side[i].x, side[i].y]
	for i in range(ridge.size() - 1, 0, -1):
		d += "L%.1f %.1f" % [ridge[i].x, ridge[i].y]
	return d + "Z"


func _ridge() -> String:
	var greens := [_hue("#4b7f95"), _hue("#335f78"), _hue("#d9ebf5")]
	var s: String = """<defs><linearGradient id="mist" x2="0" y2="1"><stop stop-color="%s" stop-opacity="0"/><stop offset="1" stop-color="%s" stop-opacity=".85"/></linearGradient>
<linearGradient id="lake" x2="0" y2="1"><stop stop-color="%s"/><stop offset="1" stop-color="%s"/></linearGradient>
<g id="pine0"><path fill="%s" d="M0 -36L-6 -25H-4L-9 -14H-6L-12 0H12L6 -14H9L4 -25H6Z"/><path fill="%s" d="M0 -36L6 -25H4L9 -14H6L12 0H3L4 -13H1L3 -24H1Z"/><path fill="%s" d="M0 -36L-5 -27L-1 -29L1 -26ZM-4 -24L-8 -16L-3 -18L0 -16L-1 -22ZM-6 -13L-10 -4L-4 -7L-1 -4L-2 -11Z"/></g><g id="pine1"><path fill="%s" d="M1 -30L-7 -19H-4L-11 -9H-7L-15 1H15L8 -9H11L4 -19H7Z"/><path fill="%s" d="M1 -30L7 -19H4L11 -9H8L15 1H4L5 -10H2L3 -20H1Z"/><path fill="%s" d="M1 -30L-6 -20L-1 -22L2 -19ZM-4 -18L-10 -10L-4 -12L0 -10L0 -16ZM-8 -8L-13 -1L-6 -4L-1 -1L-2 -7Z"/></g><g id="pine2"><path fill="%s" d="M-1 -46L-6 -33H-4L-8 -22H-5L-9 -10H-7L-10 1H9L6 -11H8L4 -23H6L3 -34H5Z"/><path fill="%s" d="M-1 -46L5 -34H3L6 -23H4L8 -11H6L9 1H2L3 -14H0L2 -28H-1Z"/><path fill="%s" d="M-1 -46L-5 -35L-2 -37L1 -34ZM-4 -31L-7 -23L-3 -26L0 -23L-1 -30ZM-5 -20L-8 -11L-4 -14L0 -11L-1 -19Z"/></g></defs>""" % ([
			_p.sky[2], _p.sky[2], _p.lake[0], _p.lake[1]] + greens + greens + greens)
	# Sol o luna: aquí, para que la aurora pase por detrás.
	s += '<circle fill="%s" cx="%.0f" cy="48" r="34"/><circle fill="#fffbea" cx="%.0f" cy="42" r="23" opacity=".75"/>' % ["#e6e6da" if _storm else "#ffedb0", _trees, _trees - 6]
	if turn and not _storm:
		s += '<g fill="#d9c893" opacity=".7"><circle cx="%.0f" cy="58" r="6"/><circle cx="%.0f" cy="40" r="4"/><circle cx="%.0f" cy="66" r="3"/></g>' % [_trees + 12, _trees + 18, _trees - 9]
	# Tercera sierra, casi del color del cielo.
	var d := "M-220 170"
	for i in 24:
		d += "L%.0f %.0f" % [-210 + i * 70, 96 - (rng.randf_range(22, 52) if i % 2 else rng.randf_range(-6, 8))]
	s += '<path fill="%s" opacity=".75" d="%sL1400 170Z"/>' % [_hue("#c1dbec"), d]
	var far_colors := [_hue("#a9c8e0"), _hue("#86aacb"), _hue("#eef7fd"), _hue("#c2daec")]
	for i in 7:
		s += _peak(-190 + i * 262 + rng.randf_range(-50, 50), 158, rng.randf_range(250, 320), rng.randf_range(84, 122), far_colors)
	s += '<path fill="url(#mist)" d="M-200 70H1352V150H-200Z"/>'
	var near_colors := [_hue("#7ea5cc"), _hue("#5379aa"), _hue("#fbfeff"), _hue("#abc8e4")]
	for i in 7:
		s += _peak(-90 + i * 246 + rng.randf_range(-60, 60), 160, rng.randf_range(190, 270), rng.randf_range(44, 84), near_colors)
	s += '<path fill="url(#mist)" opacity=".7" d="M-200 96H1352V150H-200Z"/>'
	# Pinar en grupos, con claros por donde se ve la sierra.
	for row in 2:
		var x := -215.0
		while x < 1370.0:
			for j in rng.randi_range(4, 8):
				s += '<use xlink:href="#pine%d" transform="translate(%.0f %d) scale(%.2f %.2f)" opacity="%.2f"/>' % [rng.randi() % 3, x, 143 + row * 5, rng.randf_range(0.65, 0.95) + row * 0.15, rng.randf_range(0.45, 0.9) + row * 0.2, 0.6 + row * 0.4]
				x += rng.randf_range(7, 17)
			x += rng.randf_range(4, 40)
	s += '<path fill="%s" d="M-200 143Q120 137 420 142T900 141T1352 142V160H-200Z"/>' % _hue("#dcebf5")
	s += _hamlet()
	s += _lake()
	return s + _viaduct()


## Aldea al otro lado del lago, con su iglesia.
func _hamlet() -> String:
	var s := ""
	var glow := "#ffd98a" if turn else _hue("#5e7da0")
	var x := rng.randf_range(420, 470)
	var church := rng.randi_range(1, 4)
	for i in 6:
		var w := rng.randf_range(15, 21)
		var h := rng.randf_range(8, 12)
		var wall: String = _hue(["#a9617a", "#c58a5e", "#7f8fb8", "#8a6a86"][rng.randi() % 4])
		if i == church:
			s += '<path fill="%s" d="M%.1f 144V108L%.1f 92L%.1f 108V144Z"/><path fill="%s" d="M%.1f 110L%.1f 90L%.1f 110Z"/><path fill="%s" d="M%.1f 116h3v6h-3z"/><path fill="%s" d="M%.1f 109L%.1f 90L%.1f 103L%.1f 107Z"/><path fill="#1d2f55" opacity=".25" d="M%.1f 110h4v34h-4z"/>' % [
					_hue("#9aa3c2"), x - 13, x - 8, x - 3, _hue("#5b6d99"), x - 15, x - 8, x - 1, glow, x - 9.5, _hue("#fafdff"), x - 14.5, x - 8, x - 8.5, x - 11, x - 7]
		s += '<path fill="%s" d="M%.1f 145v-%.1fh%.1fv%.1fz"/><path fill="#1d2f55" opacity=".22" d="M%.1f 145v-%.1fh%.1fv%.1fz"/>' % [wall, x, h, w, h, x + w * 0.62, h, w * 0.38, h]
		s += '<path fill="%s" d="M%.1f %.1fL%.1f %.1fL%.1f %.1fQ%.1f %.1f %.1f %.1fZ"/>' % [_hue("#fafdff"), x - 3, 146 - h, x + w * 0.5, 134 - h, x + w + 3, 146 - h, x + w * 0.5, 143 - h, x - 3, 146 - h]
		s += '<path fill="%s" d="M%.1f %.1fh3v3.4h-3zM%.1f %.1fh3v3.4h-3z"/>' % [glow, x + w * 0.2, 148 - h, x + w * 0.62, 148 - h]
		x += w + rng.randf_range(14, 46)
	return s


func _lake() -> String:
	var s := '<path fill="url(#lake)" d="M-200 152H1352V200H-200Z"/><g fill="%s" opacity=".30">' % _hue("#3a6b8c")
	for i in 34: # reflejo roto del pinar
		var x := rng.randf_range(-200, 1340)
		var w := rng.randf_range(14, 40)
		s += '<path d="M%.0f 153h%.0fl-%.0f %.0fh-%.0fz"/>' % [x, w, w * 0.25, rng.randf_range(7, 15), w * 0.5]
	s += '</g><g fill="%s">' % _hue("#e6f6fb")
	for i in 40:
		s += '<path opacity="%.2f" d="M%.0f %.1fh%.0fl-5 1.6h-%.0fz"/>' % [rng.randf_range(0.3, 0.75), rng.randf_range(-210, 1330), rng.randf_range(158, 184), rng.randf_range(18, 80), rng.randf_range(10, 14)]
	s += '</g><g fill="none" stroke="%s" stroke-width="1" stroke-linejoin="round" opacity=".9">' % _hue("#f4fcff")
	for i in 26: # grietas y lenguas de nieve: está helado
		var x := rng.randf_range(-200, 1320)
		var y := rng.randf_range(163, 186)
		s += '<path d="M%.0f %.1fl16 -2l12 3l18 -3l9 2M%.0f %.1fl8 4l14 1"/>' % [x, y, x + 28, y + 1]
	s += '</g><g fill="%s">' % _hue("#eaf5fa")
	for i in 16:
		s += '<path d="M%.0f %.1fq14 -4 30 -2.500q20 -2 34 2.500q-30 3 -64 0z"/>' % [rng.randf_range(-200, 1300), rng.randf_range(166, 186)]
	return s + '</g>'


## Vía sobre un terraplén nevado que se abre en arcos de piedra en el centro.
func _viaduct() -> String:
	var ink := _hue("#3a4568")
	var s := '<g stroke-linejoin="round">'
	for side in [[-220.0, 304.0], [848.0, 1372.0]]: # taludes
		var a: float = side[0]
		var b: float = side[1]
		s += '<path fill="%s" stroke="%s" stroke-width="1.5" d="M%.0f 149H%.0fV178H%.0fZ"/>' % [_hue("#dbe8f2"), ink, a, b, a]
		for i in 26:
			var x := rng.randf_range(a, b - 16)
			s += '<path fill="%s" opacity=".6" d="M%.0f %.0fl8 -3l9 2l-3 4h-11z"/>' % [_hue("#8ba6c4"), x, rng.randf_range(158, 172)]
	# Dos capas: el intradós, corrido, y la cara con las bocas recortadas.
	var face := "M300 150H852V178"
	for i in range(7, -1, -1):
		face += "H%dV168A27 12 0 0 0 %d 168V178" % [306 + i * 68 + 61, 306 + i * 68 + 7]
	face += "H300Z"
	s += '<path fill="%s" transform="translate(4 0)" d="%s"/><path fill="%s" stroke="%s" stroke-width="1.5" d="%s"/>' % [_hue("#4c5f86"), face, _hue("#a9a3b4"), ink, face]
	for i in 9: # sillares claros y sombra de cada pilar
		var x := 300 + i * 68
		s += '<path fill="%s" d="M%d 160h7v3h-7zM%d 167h5v3h-5z"/><path fill="%s" opacity=".5" d="M%d 158h4v20h-4z"/>' % [_hue("#cfc9d2"), x + 1, x + 1, _hue("#5d6284"), x + 9]
	s += '<path fill="%s" stroke="%s" stroke-width="1.5" d="M-220 149H1372V155H-220Z"/><path fill="%s" d="M-220 149.6H1372V151.6H-220Z"/>' % [_hue("#8f8aa3"), ink, _hue("#f3f9fd")]
	for x in range(-210, 1370, 14): # traviesas
		s += '<path fill="%s" d="M%d 147.6h7v3.4h-7z"/>' % [_hue("#5a4450"), x]
	s += '<path stroke="%s" stroke-width="2.4" d="M-220 147H1372"/><path stroke="%s" stroke-width="1" d="M-220 146.2H1372"/>' % [_hue("#4d4a66"), _hue("#d5dbe8")]
	return s + '</g>'


# ================================================================ suelo y decorado

func _defs() -> String:
	return '<defs><linearGradient id="snow" x2="0" y2="1"><stop stop-color="%s"/><stop offset="1" stop-color="%s"/></linearGradient>' % _p.ground + """
%s
<radialGradient id="skyshine"><stop stop-color="LIGHT" stop-opacity=".45"/><stop offset="1" stop-color="LIGHT" stop-opacity="0"/></radialGradient>
<linearGradient id="powder" x2="0" y2="1"><stop stop-color="BASE" stop-opacity="0"/><stop offset=".76" stop-color="BASE"/><stop offset="1" stop-color="LIGHT"/></linearGradient>
<g id="wind"><path fill="SHADE" d="M-68 5Q-10 -8 75 1L12 1Z"/><path fill="LIGHT" d="M-58 6L20 2L38 4Z"/></g>
<g id="chip"><path fill="LINE" d="M-16 0L-6 -4L10 0ZM8 4L15 0L23 3Z"/><path fill="LIGHT" d="M-13 1L-3 0L7 1L-2 3Z"/></g>
<g id="step"><path fill="LINE" d="M-7 0Q-6 -3 -1 -2.4Q4 -3 5 0Q2 2 -2 1.4Q-6 2 -7 0ZM8 5Q9 2 14 2.6Q19 2 20 5Q17 7 13 6.4Q9 7 8 5Z"/></g>
<g id="hare"><g fill="LINE"><ellipse cx="7" cy="-3" rx="6" ry="2"/><ellipse cx="8" cy="3" rx="6" ry="2"/><ellipse cx="-6" cy="-.500" rx="2.800" ry="1.600"/><ellipse cx="-13" cy="1" rx="2.800" ry="1.600"/></g><path fill="LIGHT" d="M1 -.600Q7 1 13 -1.500Q7 .3 1 -.600Z"/></g>
<g id="pole" stroke="#33364c" stroke-width="2.8" stroke-linejoin="round"><path fill="#f4e9d2" d="M-4 0V-46H4V0Z"/><path stroke="none" fill="#e0603f" d="M-3 -4L3 -10V-17L-3 -11ZM-3 -20L3 -26V-33L-3 -27ZM-3 -36L3 -42V-45H-1L-3 -43Z"/><path stroke="none" fill="#33364c" opacity=".22" d="M1 -1V-45H3V-1Z"/><path fill="LAMP" d="M-6 -46V-56H6V-46Z"/><path fill="#46557c" d="M-8 -45H8V-49H-8ZM-8 -56L0 -64L8 -56Z"/><path stroke="none" fill="LIGHT" d="M-7 -58Q-3 -66 1 -66Q4 -64 7 -58Q3 -60 0 -58Q-4 -60 -7 -58Z"/><path stroke="none" fill="%s" d="M-13 4Q-8 -1 -4 -2Q2 -6 6 -2Q10 -1 14 4Q0 7 -13 4Z"/></g>
<g id="shrub" stroke="#273852" stroke-width="2.4" stroke-linejoin="round"><path fill="FIRB" d="M-24 4Q-30 -8 -20 -11Q-17 -21 -7 -17Q2 -25 9 -16Q20 -18 20 -8Q28 -4 23 4Z"/><path stroke="none" fill="FIRA" d="M-22 2Q-27 -8 -18 -9Q-14 -18 -7 -14Q-2 -4 -8 2Z"/><path stroke-width="1.6" fill="LIGHT" d="M-22 -8Q-17 -21 -7 -18Q2 -26 9 -17Q19 -18 20 -9Q13 -13 8 -9Q1 -15 -5 -9Q-13 -13 -22 -8Z"/><path stroke="none" fill="%s" d="M-34 6Q-27 -2 -18 0Q-9 -5 0 0Q9 -5 17 -1Q26 -3 33 6Q0 10 -34 6Z"/></g>
<g id="twig" stroke="#4b3b46" stroke-width="2.6" stroke-linecap="round" fill="none"><path d="M0 8Q-3 -10 -14 -24M-4 -8Q4 -18 6 -34M-1 0Q10 -10 20 -16M-9 -17L-20 -20M4 -22L13 -30"/><g fill="#e2503f" stroke="#7a2738" stroke-width="1.8"><circle cx="-14" cy="-25" r="4"/><circle cx="-21" cy="-20" r="3.4"/><circle cx="6" cy="-35" r="4"/><circle cx="14" cy="-31" r="3.4"/><circle cx="21" cy="-17" r="4"/></g><path stroke="none" fill="LIGHT" d="M-19 -25Q-14 -32 -9 -26Q-14 -26 -19 -25ZM2 -36Q6 -42 11 -36Q6 -37 2 -36ZM17 -18Q21 -24 25 -18Q21 -19 17 -18Z"/></g>
</defs>""".replace("BASE", _p.base).replace("SHADE", _p.shade).replace("LIGHT", _p.light).replace("LINE", _p.line).replace("FIRA", _p.fir[2]).replace("FIRB", _p.fir[1]).replace("LAMP", "#ffd76a" if turn else "#9fc6da") % [
			_fir("fir", [[-56, -7, 50, 43, 0, 0.92], [-87, -38, 34, 38, 1, 1.0], [-116, -68, 25, 21, 3, 1.04]])
			+ _fir("fir_tall", [[-50, -9, 34, 38, 0, 0.8], [-77, -36, 31, 27, -1, 1.0], [-103, -62, 22, 25, -1, 0.9], [-130, -88, 16, 15, -3, 1.06]])
			+ _fir("fir_wide", [[-48, -5, 47, 55, 0, 1.0], [-72, -31, 40, 35, -3, 0.82], [-95, -55, 24, 28, -5, 1.02]]),
			_p.ground[0], _p.ground[0]]


## Abeto plantado en la nieve: tronco con raíces, pisos desiguales y un montón irregular que tapa el pie.
func _fir(id: String, tiers: Array) -> String:
	var s := '<g id="%s" stroke="#273852" stroke-width="2.5" stroke-linejoin="round"><path fill="#7b5a55" d="M-13 5Q-6 1 -5 -20H5Q6 1 15 5Z"/><path stroke="none" fill="#543d45" d="M1 3V-18H4Q5 0 12 4Z"/>' % id
	for f: Array in tiers:
		s += _tier(f[0], f[1], f[2], f[3], f[4], f[5])
	return s + '<path stroke="none" fill="%s" d="M-34 7Q-27 0 -17 0Q-11 -6 -3 -3Q5 -8 12 -2Q22 -3 36 7Q2 11 -34 7Z"/><path stroke="none" fill="%s" opacity=".7" d="M9 -3Q22 -3 36 7Q22 9 10 8Q19 3 9 -3Z"/></g>' % [_p.ground[0], _p.shade]


## Un piso de ramas: tres verdes y, encima, nieve redondeada con la derecha en sombra. Cada lado tiene su
## ancho, el tronco puede torcerse (`lean`) y `snow` dice cuánta carga lleva.
func _tier(top: float, low: float, left: float, right: float, lean: float, snow: float) -> String:
	var h := low - top
	var at := func(shape: String, k := 1.0) -> String:
		var out := ""
		for n in shape.split(" "):
			var cmd := n.left(1) if n.left(1) in ["M", "L", "Q"] else ""
			var xy := n.substr(cmd.length()).split(",")
			var x := float(xy[0])
			out += "%s%.1f %.1f " % [cmd, x * (left if x < 0.0 else right) * lerpf(k, 1.0, 0.4) + lean, top + float(xy[1]) * h * k]
		return out + "Z"
	return '<path fill="%s" d="%s"/><path stroke="none" fill="%s" d="%s"/><path stroke="none" fill="%s" d="%s"/><path fill="%s" stroke-width="1.8" d="%s"/><path stroke="none" fill="%s" d="%s"/>' % [
			_p.fir[0], at.call("M0,0 Q.3,.55 1,.93 L.72,.93 L.6,1.09 L.34,.97 L.1,1.13 L-.17,.98 L-.42,1.12 L-.62,.95 L-1,1.0 Q-.3,.55 0,0"),
			_p.fir[1], at.call("M.1,.2 Q.3,.55 .96,.92 L.72,.91 L.6,1.06 L.34,.94 L.1,1.09 Q.22,.7 .1,.2"),
			_p.fir[2], at.call("M-.5,.7 L-.94,.97 L-.64,.92 L-.44,1.07 L-.3,.8"),
			_p.light, at.call("M0,-.04 Q.26,.42 .72,.68 Q.68,.86 .5,.76 Q.38,.98 .2,.8 Q.04,1.0 -.14,.8 Q-.32,.95 -.46,.76 Q-.62,.88 -.74,.7 Q-.26,.42 0,-.04", snow),
			_p.shade, at.call("M.05,.12 Q.28,.45 .69,.69 Q.64,.8 .5,.71 Q.38,.9 .22,.74 Q.12,.84 .06,.8 Q.24,.55 .05,.12", snow)]


func land_svg() -> String:
	var s := _defs()
	# Orilla con canto: la nieve hace una repisa sobre el hielo.
	s += '<path fill="%s" d="M-200 176Q60 166 250 178T576 187T900 179T1352 173V210H-200Z"/>' % _p.shade
	s += '<path fill="%s" opacity=".5" d="M-200 179Q60 170 250 182T576 191T900 183T1352 177V210H-200Z"/>' % _p.line
	s += '<path fill="url(#snow)" d="M-200 181Q60 171 250 183T576 192T900 184T1352 178V760H-200Z"/>'
	s += _field()
	s += _woods()
	s += _hut_svg()
	s += _snowman()
	for x in [78 if _hut < 576 else 150, 392, 760, 1002 if _hut < 576 else 1074]:
		s += contact(x, 203, 13, _p.line, 0.34) + stand("pole", x, 203, 1.35)
	return s + _drifts()


## Nieve barrida, hielo a la vista, huellas y rodada del trineo: todo plano y con poco contraste.
func _field() -> String:
	var s := ""
	for band: Array in [[262.0, 222.0, 40.0], [330.0, 284.0, 34.0], [418.0, 356.0, 52.0], [506.0, 448.0, 50.0], [590.0, 536.0, 60.0]]:
		s += _drift_band(band[0], band[1], band[2])
	var turned := 1.0 if rng.randf() < 0.5 else -1.0
	var panes := ""
	for pane: Array in [[-0.62, 0.36, 170.0], [0.50, 0.56, 235.0], [-0.42, 0.80, 270.0]]:
		panes += _ice(ground(turned * pane[0] + rng.randf_range(-0.1, 0.1), pane[1]), pane[2] * rng.randf_range(0.9, 1.1))
	# Tres campos de viento: trazos paralelos que siguen la misma racha.
	s += '<g opacity=".34">'
	for i in 3:
		var mid := ground([-0.62, 0.5, -0.1][i] + rng.randf_range(-0.2, 0.2), [0.34, 0.55, 0.80][i])
		for j in 12:
			var y := mid.y + (j - 6) * 11.0 * depth(mid.y) + rng.randf_range(-3, 3)
			s += stand("wind", mid.x + (j % 4 - 1.5) * 120.0 * depth(y) + (j - 6) * 13.0 + rng.randf_range(-24, 24), y, rng.randf_range(0.7, 1.15))
	s += '</g><g opacity=".24">'
	for i in 16: # terrones en grupos
		var at := ground(rng.randf_range(-1.2, 1.2), rng.randf_range(0.2, 0.92))
		for j in rng.randi_range(2, 5):
			s += stand("chip", at.x + rng.randf_range(-44, 44), at.y + rng.randf_range(-9, 9), rng.randf_range(0.5, 0.95), rng.randf() < 0.5)
	s += '</g>'
	# El hielo es opaco: corta también el grano y las marcas del viento justo en la orilla.
	s += _sled_track() + _hare_track(turned) + panes
	for i in 9: # huellas de la cabaña al poste
		var t := i / 8.0
		s += stand("step", lerpf(_hut + 6, 392.0 if _hut < 576 else 760.0, t), 203 + 11 * sin(t * PI) + (i % 2) * 2, 0.8, _hut > 576, 'opacity=".34"')
	return s


## Franja de nieve barrida: arriba se funde con el suelo y abajo acaba en ondas, con su sombra fina.
func _drift_band(left: float, right: float, thick: float) -> String:
	var edge := ""
	var x := 1380.0
	while x > -220.0:
		var w := rng.randf_range(70, 210)
		var y := lerpf(left, right, (x - w + 200.0) / 1552.0)
		var k := depth(y)
		edge += "Q%.0f %.1f %.0f %.1f" % [x - w * 0.62, y + rng.randf_range(7, 15) * k, x - w, y - rng.randf_range(0, 5) * k]
		x -= w
	var body := "M%.0f %.1fQ576 %.1f 1380 %.1fV%.1f%sZ" % [-260.0, left - thick, (left + right) * 0.5 - thick * 1.25, right - thick, right, edge]
	return '<path fill="%s" opacity=".20" transform="translate(5 4)" d="%s"/><path fill="%s" opacity=".34" d="%s"/>' % [_p.shade, body, _p.ground[0], body]


## La liebre se para a olfatear y sale disparada. Los pies siguen la tangente de cada salto.
func _hare_track(side: float) -> String:
	var s := ""
	var t := 0.0
	while t < 1.0:
		var u := 1.16 - 1.52 * t + .13 * sin(11 * t)
		var v := .22 + .68 * t + .04 * sin(13 * t)
		var at := ground(side * u, v)
		var pause := absf(t - .21) < .042 or absf(t - .705) < .04
		var next := ground(side * (u - .0152 + .0143 * cos(11 * t)), v + .0068 + .0052 * cos(13 * t))
		var angle := rad_to_deg((next - at).angle()) + rng.randf_range(-6, 6)
		s += '<use xlink:href="#hare" opacity=".32" transform="translate(%.1f %.1f) rotate(%.1f) scale(%.2f)"/>' % [at.x, at.y, angle, depth(at.y)]
		t += rng.randf_range(.023, .030) if pause else rng.randf_range(.035, .068)
	return s


## La nieve forma una cornisa en la orilla lejana y tapa el hielo en la cercana.
func _ice(at: Vector2, half: float) -> String:
	var k := depth(at.y)
	var rx := half * k * 1.25
	var ry := rx * .23
	var size := Vector2(rx, ry)
	var pts: Array[Vector2] = []
	for i in 32:
		var a := TAU * i / 32.0
		pts.append(at + Vector2.from_angle(a) * size * rng.randf_range(.79, 1.11))
	var edge := ""
	for i in 32:
		var mid := (pts[i] + pts[(i + 1) % 32]) * .5
		if i == 0:
			var start := (pts[-1] + pts[0]) * .5
			edge = "M%.1f %.1f" % [start.x, start.y]
		edge += "Q%.1f %.1f %.1f %.1f" % [pts[i].x, pts[i].y, mid.x, mid.y]
	edge += "Z"
	var snow := Color(_p.ground[0]).lerp(Color(_p.ground[1]), (at.y - HORIZON) / 580)
	var ice := snow.lerp(Color(_p.lake[0]), .48)
	var id := "ice%d" % int(at.y)
	var s := """<defs><linearGradient id="%s" x2=".12" y2="1"><stop stop-color="#%s"/>
<stop offset=".65" stop-color="#%s"/><stop offset="1" stop-color="#%s"/></linearGradient></defs>""" % [
			id, ice.lerp(Color(_p.line), .12).to_html(false), ice.to_html(false), ice.lerp(snow, .55).to_html(false)]
	s += '<path fill="%s" stroke="%s" stroke-opacity=".62" stroke-width="%.1f" transform="translate(0 %.1f)" d="%s"/>' % [
			_p.shade, _p.light, 2.6 * k, -5 * k, edge]
	s += '<path fill="url(#%s)" stroke="%s" stroke-opacity=".22" stroke-width="%.1f" d="%s"/>' % [id, _p.line, 2 * k, edge]
	s += '<ellipse cx="%.1f" cy="%.1f" rx="%.1f" ry="%.1f" fill="url(#skyshine)"/>' % [at.x - rx * .15, at.y - ry * .19, rx * .62, ry * .55]
	for i in [4, 10, 19, 23, 28]:
		var a := (pts[i - 1] + pts[i]) * .5
		var b := (pts[i] + pts[i + 1]) * .5
		var rim := a.lerp(pts[i], .5).lerp(b.lerp(pts[i], .5), .5)
		var lean := (b - a).angle() - (PI if i < 16 else 0.0)
		if absf(b.x - a.x) < 14:
			continue
		var w := rng.randf_range(.62, 1.22) * absf(b.x - a.x) / 42
		var lip := "M-34 -2Q-22 2 -12 3Q4 12 16 4Q29 5 38 -3Q20 -17 -1 -15Q-27 -17 -34 -2Z"
		s += '<g transform="translate(%.1f %.1f) rotate(%.1f) scale(%.2f %.2f)">' % [
				rim.x, rim.y - (3 * k if i > 16 else 0), rad_to_deg(lean), w, k if i > 16 else -k]
		s += '<path fill="%s" opacity=".16" d="M-26 1Q0 21 29 2Q5 8 -26 1Z"/><path fill="url(#powder)" d="%s"/></g>' % [_p.line, lip]
	# Una fractura con ramales cada vez más finos y unas burbujas bajo el cristal.
	var center := Vector2(rng.randf_range(-.29, .29), rng.randf_range(-.25, .25))
	var hub := at + center * size
	var angle := rng.randf_range(0, TAU)
	var cracks := ""
	var forks := ""
	for i in 4:
		var a := angle + i * PI * .5 + rng.randf_range(-.28, .28)
		var tip := Vector2.from_angle(a) * rng.randf_range(.51, .73)
		cracks += "M%.1f %.1f" % [hub.x, hub.y]
		for j in range(1, 5):
			var q := center.lerp(tip, j * .25) + Vector2.from_angle(a + PI * .5) * rng.randf_range(-.075, .075)
			var p := at + q * size
			cracks += "L%.1f %.1f" % [p.x, p.y]
			if j == 2:
				var branch := Vector2.from_angle(a + .83) * size
				forks += "M%.1f %.1fl%.1f %.1fl%.1f %.1f" % [p.x, p.y, branch.x * .09, branch.y * .09, branch.x * .13, branch.y * .05]
	s += '<g fill="none" stroke="%s" opacity=".43" stroke-linejoin="round"><path stroke-width="%.1f" d="%s"/><path stroke-width="%.1f" d="%s"/></g>' % [_p.light, 1.6 * k, cracks, k, forks]
	for i in 9:
		var c := at + Vector2(rng.randf_range(-.55, .55), rng.randf_range(-.45, .45)) * size
		var r := rng.randf_range(1.4, 3.4) * k
		s += '<ellipse cx="%.1f" cy="%.1f" rx="%.1f" ry="%.1f" fill="%s" opacity=".42"/>' % [c.x, c.y, r * 1.5, r * .8, _p.light]
	return s


## Dos patines que salen de la cabaña y se abren hacia la cámara.
func _sled_track() -> String:
	var from := (_hut - 576.0) / 480.0
	var s := ""
	for edge: Array in [[_p.shade, 0.5, 0.0], [_p.light, 0.6, 1.0]]:
		for rail in [-1.0, 1.0]:
			var a := ""
			var b := ""
			for i in 25:
				var t := i / 24.0
				var c := ground(from * (1.0 - 1.25 * t) + 0.10 * sin(t * 5.0) * signf(from), 0.12 + 0.86 * t)
				var k := depth(c.y)
				var x: float = c.x + rail * 9.0 * k + edge[2] * 2.6 * k
				a += "%s%.1f %.1f" % ["L" if i else "M", x - 1.6 * k, c.y]
				b = "L%.1f %.1f" % [x + (1.6 if edge[2] == 0.0 else 0.2) * k, c.y] + b
			s += '<path fill="%s" opacity="%.2f" d="%s%sZ"/>' % [edge[0], edge[1], a, b]
	return s


func _woods() -> String:
	var s := ""
	var shed := ""
	var firs: Array = []
	var groups := [[-118.0, 3], [_hut - 92.0 * signf(576 - _hut), 3], [_hut + 88.0 * signf(576 - _hut), 1], [_trees, 4], [1262.0, 3]]
	for g: Array in groups:
		var big := rng.randi() % int(g[1])
		for j: int in g[1]:
			var x: float = g[0] + (j - (g[1] - 1) * 0.5) * 32.0 + rng.randf_range(-10, 10)
			var kind: String = ["fir", "fir_tall", "fir_wide"][(big + j + int(g[1])) % 3]
			var y := 188.0 + (j % 2) * 5.0 + rng.randf_range(0, 3)
			var k := rng.randf_range(1.85, 2.1) if j == big and g[1] > 1 else rng.randf_range(0.95, 1.6)
			if g[0] == _trees and j == 1: # el que suelta la nieve, siempre alto
				x = _trees - 14
				y = 193
				k = 2.0
				kind = "fir"
			shed += contact(x + 4, y + 1, 58 * k * depth(y), _p.line, 0.26)
			firs.append([y, stand(kind, x, y, k)])
			if rng.randf() < 0.45:
				var side := x + rng.randf_range(16, 24) * (1.0 if rng.randf() < 0.5 else -1.0)
				shed += contact(side + 3, 199, 26, _p.line, 0.24)
				firs.append([198.0, stand("shrub", side, 198, rng.randf_range(0.8, 1.15))])
	firs.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0]) # lo cercano tapa a lo lejano
	for f: Array in firs:
		shed += f[1]
	return shed


func _hut_svg() -> String:
	var glass := "#ffd76a" if turn else "#8dbbd6"
	var s := contact(_hut + 6, 196, 150, _p.line, 0.30)
	s += contact(_hut - 80, 201, 34, _p.line) + contact(_hut + 82, 196, 41, _p.line)
	if turn:
		s += """<defs><radialGradient id="warm"><stop stop-color="#fff3b1" stop-opacity=".68"/>
<stop offset=".46" stop-color="#ffdc83" stop-opacity=".30"/><stop offset="1" stop-color="#ffcd73" stop-opacity="0"/></radialGradient></defs>"""
		for side in [-1, 1]:
			s += '<ellipse cx="%.1f" cy="204" rx="39" ry="33" fill="url(#warm)"/>' % (_hut + side * 33)
	s += '<g transform="translate(%.0f 196) scale(1.06)" stroke="#322c40" stroke-width="2.6" stroke-linejoin="round" stroke-linecap="round">' % _hut
	# Chimenea de piedra.
	s += '<path fill="#8c8798" d="M21 -62V-100H37V-62Z"/><path stroke="none" fill="#5f5c74" d="M31 -62V-99H36V-62Z"/><path stroke-width="1.2" d="M22 -90H30M27 -82H36M22 -75H31M28 -90V-82M25 -82V-75" fill="none"/><path fill="%s" stroke-width="2" d="M17 -98Q18 -107 29 -106Q41 -107 41 -98Q36 -95 32 -97Q26 -94 17 -98Z"/>' % _p.light
	s += '<path fill="#8a4a40" d="M-52 -47L0 -92L52 -47Z"/><path stroke="#6a3636" stroke-width="1.6" d="M-30 -60V-49M-15 -74V-49M0 -88V-78M15 -74V-49M30 -60V-49"/>'
	for i in 5: # troncos con canto de luz y testas
		var y := -47.0 + i * 9.2
		s += '<path fill="%s" d="M-49 %.1fH49V%.1fH-49Z"/><path stroke="none" fill="#dd9268" d="M-47 %.1fH22V%.1fH-47Z"/><path stroke="none" fill="#7c3a35" d="M-47 %.1fH48V%.1fH-47Z"/>' % [["#b8614b", "#aa5645"][i % 2], y, y + 9.2, y + 1.6, y + 3.2, y + 6.4, y + 8.2]
	s += '<path stroke="none" fill="#3a2036" opacity=".28" d="M19 -46H48V-1H19Z"/>'
	for x in [-52, 52]:
		for i in 5:
			s += '<circle cx="%d" cy="%.1f" r="4.7" fill="#e0ac78" stroke-width="2"/><circle cx="%d" cy="%.1f" r="1.7" fill="none" stroke="#a86b47" stroke-width="1.2"/>' % [x, -42.4 + i * 9.2, x, -42.4 + i * 9.2]
	# Puerta con corona y corazón; ventanas con postigos.
	s += '<path fill="#f2dfb8" d="M-14 0V-35Q0 -44 14 -35V0Z"/><path fill="#3f7d86" stroke-width="2" d="M-10 0V-32Q0 -39 10 -32V0Z"/><path stroke="none" fill="#2c5b68" d="M3 -1V-35L9 -31V-1Z"/><circle cx="0" cy="-23" r="5" fill="none" stroke="#2f6a47" stroke-width="3.4"/><path stroke="none" fill="#e2503f" d="M-4 -17L0 -19L4 -17L3 -13L0 -16L-3 -13Z"/><circle cx="6" cy="-11" r="1.6" stroke="none" fill="#f5b556"/>'
	for x in [-31, 31]:
		s += '<path fill="#4c8a72" stroke-width="2" d="M%d -35h26v20h-26z"/><path fill="%s" stroke-width="2" d="M%d -36h16v21h-16z"/><path stroke="#f2dfb8" stroke-width="2" d="M%d -35v19M%d -26h14"/><path fill="%s" stroke-width="1.6" d="M%d -13Q%d -19 %d -13Z"/>' % [x - 13, glass, x - 8, x, x - 7, _p.light, x - 13, x, x + 13]
	s += '<circle cy="-63" r="7" fill="%s" stroke-width="2"/><path stroke="#f2dfb8" stroke-width="1.8" d="M0 -69V-57M-6 -63H6"/>' % glass
	# Alero volado con nieve gorda, sombra y carámbanos.
	s += '<path fill="#5c3a42" stroke-width="2" d="M-64 -40L0 -94L64 -40L58 -34L0 -82L-58 -34Z"/>'
	for i in [[-55, 12], [-46, 8], [-36, 13], [-27, 7], [28, 9], [38, 14], [48, 8], [57, 11]]:
		var y := -88.0 + absf(i[0]) * 0.86
		s += '<path fill="#e9f7ff" stroke="#7fa3c4" stroke-width="1.2" d="M%.1f %.1fh6l-3 %dz"/>' % [i[0] - 3, y + 2, i[1]]
	s += '<path fill="%s" d="M-69 -41Q-72 -49 -63 -55L-9 -101Q0 -109 10 -101L64 -55Q72 -48 68 -41Q61 -34 53 -42Q44 -44 38 -54Q29 -56 23 -67Q12 -70 0 -84Q-11 -70 -20 -67Q-28 -55 -38 -54Q-44 -43 -53 -42Q-62 -34 -69 -41Z"/>' % _p.light
	s += '<path stroke="none" fill="%s" d="M3 -98L62 -50Q69 -45 65 -41Q59 -38 54 -45Q45 -47 40 -57Q30 -59 25 -70Q13 -73 2 -86Z"/><path stroke="none" fill="%s" d="M-66 -43Q-59 -41 -54 -46Q-45 -48 -40 -58Q-31 -58 -23 -69Q-12 -73 0 -87V-84Q-11 -70 -20 -67Q-28 -55 -38 -54Q-44 -43 -53 -42Q-61 -37 -66 -43Z"/>' % [_p.shade, _p.shade]
	# Zócalo de piedra medio hundido en la nieve.
	s += '<path fill="#8f8c9e" stroke-width="2.2" d="M-55 -1H55V8H-55Z"/><path fill="none" stroke="#5f5c74" stroke-width="1.4" d="M-40 0L-38 7M-24 0V7M24 0L26 7M39 0L37 7"/><path stroke="none" fill="#b9b5c2" d="M-53 .6H-42V2.400H-53ZM-36 .6H-26V2.400H-36Z"/>'
	s += '<path stroke="none" fill="%s" d="M-66 10Q-62 2 -52 3Q-45 -4 -36 3Q-28 1 -22 8L22 9Q27 2 35 4Q43 -4 51 2Q60 0 68 8Q20 13 -66 10Z"/>' % _p.ground[0]
	# Leñera a un lado y trineo al otro.
	for p in [[66, -5], [77, -5], [88, -5], [71.5, -14], [82.5, -14]]:
		s += '<circle cx="%.1f" cy="%d" r="5.4" fill="#d79c69" stroke-width="2"/><circle cx="%.1f" cy="%d" r="2" fill="none" stroke="#a06141" stroke-width="1.2"/>' % [p[0], p[1], p[0], p[1]]
	s += '<path fill="%s" stroke-width="1.8" d="M63 -17Q66 -25 77 -24Q90 -25 92 -17Q85 -20 77 -17Q70 -20 63 -17Z"/>' % _p.light
	s += '<g transform="translate(-76 4) rotate(13)"><path fill="none" stroke-width="6" d="M-9 0V-38Q-9 -46 -15 -46M9 0V-38Q9 -46 15 -46"/><path fill="none" stroke="#f5b556" stroke-width="2.6" d="M-9 0V-38Q-9 -46 -15 -46M9 0V-38Q9 -46 15 -46"/>'
	for y in [-37, -28, -19, -10]:
		s += '<path fill="#d3472f" stroke-width="2" d="M-13 %dh26v6h-26z"/><path stroke="none" fill="#f0846a" d="M-12 %.1fh18v1.800h-18z"/>' % [y, y + 1.2]
	s += '</g><path stroke="none" fill="%s" d="M-98 10Q-92 1 -83 3Q-76 -3 -68 2Q-62 1 -56 10ZM58 6Q66 -3 74 0Q82 -4 90 0Q98 0 102 7Q80 11 58 6Z"/></g>' % _p.ground[0]
	return s


## Muñeco de nieve; el sombrero y la rama derecha se mueven aparte.
func _snowman() -> String:
	return contact(_man + 2, 204, 46, _p.line, 0.32) + """<g transform="translate(%.0f 202) scale(1.18)" stroke="#31415a" stroke-width="2.3" stroke-linejoin="round" stroke-linecap="round">
<path fill="none" stroke="#6a4a45" stroke-width="2.8" d="M-14 -22L-27 -31M-22 -28L-23 -35M-24 -29L-31 -28"/>
<circle cy="-17" r="16.5" fill="%s"/><path stroke="none" fill="%s" d="M10 -28Q17 -15 7 -4Q-2 1 -10 -4Q6 -5 10 -28Z"/>
<circle cy="-41" r="12.5" fill="%s"/><path stroke="none" fill="%s" d="M7 -50Q13 -40 6 -32Q0 -28 -7 -32Q5 -34 7 -50Z"/>
<path fill="#d3472f" d="M4 -30L15 -27L12 -12L5 -14Z"/><path stroke="#f9d9a0" stroke-width="2" d="M6 -18L12 -16"/><path fill="#e2573b" d="M-12 -33Q0 -26 12 -34L13 -28Q0 -20 -13 -27Z"/><path stroke="#f9d9a0" stroke-width="2" d="M-6 -30L-7 -25M4 -30L5 -25"/>
<path fill="#f08a3c" stroke-width="1.8" d="M-2 -43L-19 -38L-2 -37Z"/><g stroke="none" fill="#26304a"><circle cx="-6" cy="-45" r="2.1"/><circle cx="4" cy="-45" r="2.1"/><circle cy="-19" r="1.9"/><circle cx="1" cy="-11" r="1.9"/></g><circle cx="-6.6" cy="-45.7" r=".7" fill="#fff" stroke="none"/><circle cx="3.4" cy="-45.7" r=".7" fill="#fff" stroke="none"/>
<path fill="none" stroke-width="1.6" d="M-6 -36Q-1 -33 5 -36"/><circle cx="8" cy="-40" r="2.4" fill="#f3a9a0" opacity=".7" stroke="none"/><path stroke="none" fill="%s" d="M-27 4Q-22 -4 -13 -3Q-6 -8 3 -3Q14 -6 18 -1Q25 -1 29 4Q0 8 -27 4Z"/></g>""" % [_man, _p.light, _p.shade, _p.light, _p.shade, _p.ground[0]]


## Borde cercano: ventisqueros en capas, con abetos jóvenes y ramas de bayas asomando.
func _drifts() -> String:
	var line: String = _p.line
	var tree := rng.randf() < .5
	var s := '<path fill="%s" stroke="%s" stroke-width="1.8" d="M-210 612Q-120 588 -20 600Q90 616 190 598Q300 582 420 601Q520 614 640 600Q760 584 880 602Q980 614 1080 597Q1200 582 1362 604V770H-210Z"/>' % [_p.drift[1], line]
	s += '<path fill="%s" opacity=".8" d="M-210 616Q-120 592 -20 604Q90 620 190 602Q300 586 420 605Q520 618 640 604Q760 588 880 606Q980 618 1080 601Q1200 586 1362 608V616Q1200 598 1080 609Q980 624 880 613Q760 598 640 612Q520 624 420 612Q300 596 190 610Q90 626 -20 611Q-120 602 -210 624Z"/>' % _p.light
	for row in 3:
		var x := -330.0 + row * 50
		while x < 1370.0:
			var w := rng.randf_range(136, 348) * (1.0 + row * .24)
			var y: float = [641.0, 666.0, 730.0][row] + rng.randf_range(-6, 9)
			var h := minf(y - 592, rng.randf_range(19, 53) + 10 * row)
			var p := rng.randf_range(.27, .73) # dónde cae la cresta
			if row == 1 and rng.randf() < 0.62: # nacen detrás del lomo, que les tapa el pie
				var at := x + w * clampf(p + rng.randf_range(-.12, .09), .22, .61)
				tree = not tree
				var scale := rng.randf_range(.78, 1.08)
				for sprout: Array in ([["fir_wide", 0.0, 0.40, 9.0], ["fir", 21.0, 0.28, 6.0]] if tree else [["twig", 0.0, 0.8, 3.0], ["twig", 26.0, 0.6, 3.0]]):
					var foot := at + float(sprout[1]) * scale
					var level := _crest(x, y, w, h, p, foot)
					s += contact(foot, level, 24 if tree else 15, line, .22)
					s += stand(sprout[0], foot, level + float(sprout[3]), float(sprout[2]) * scale, not tree and sprout[1] > 0.0)
			s += _mound(x, y, w, h, [_p.light, _p.drift[0], _p.drift[1]][row], [_p.drift[0], _p.drift[1], _p.drift[2]][row], line, p)
			x += w * rng.randf_range(.46, .81)
	return s


## Altura del lomo de un ventisquero en la vertical `at`: la misma curva que dibuja `_mound`.
static func _crest(x: float, y: float, w: float, h: float, p: float, at: float) -> float:
	var top := Vector2(x + w * p, y - h)
	var best := Vector2(-1e6, y)
	for i in 41:
		var t := i / 20.0
		var c := Vector2(x, y).bezier_interpolate(Vector2(x + w * 0.16, y - h * 0.4), Vector2(x + w * (p - 0.2), y - h), top, t) if t <= 1.0 \
				else top.bezier_interpolate(Vector2(x + w * (p + 0.2), y - h), Vector2(x + w * 0.86, y - h * 0.3), Vector2(x + w, y), t - 1.0)
		if absf(c.x - at) < absf(best.x - at):
			best = c
	return best.y


func _mound(x: float, y: float, w: float, h: float, light: String, base: String, line: String, p: float) -> String:
	var crest := "M%.0f %.0fQ%.0f %.0f %.0f %.0fC%.0f %.0f %.0f %.0f %.0f %.0fC%.0f %.0f %.0f %.0f %.0f %.0fQ%.0f %.0f %.0f %.0f" % [x - 46, y + 53, x - w * .08, y + h * .2, x, y, x + w * 0.16, y - h * 0.4, x + w * (p - 0.2), y - h, x + w * p, y - h, x + w * (p + 0.2), y - h, x + w * 0.86, y - h * 0.3, x + w, y, x + w * 1.07, y + h * .15, x + w + 46, y + 53]
	var s := '<path fill="%s" d="%sV%.0fH%.0fZ"/>' % [base, crest, y + 130, x - 46]
	s += '<path fill="%s" d="M%.0f %.0fC%.0f %.0f %.0f %.0f %.0f %.0fQ%.0f %.0f %.0f %.0fQ%.0f %.0f %.0f %.0fQ%.0f %.0f %.0f %.0fZ"/>' % [light, x + 5, y, x + w * 0.16, y - h * 0.38, x + w * (p - 0.2), y - h + 2, x + w * p, y - h + 2,
			x + w * (p + 0.14), y - h, x + w * (p + 0.2), y - h * 0.74, x + w * (p + 0.02), y - h * 0.74, x + w * (p - 0.12), y - h * 0.34, x + w * 0.2, y - h * 0.3, x + 5, y]
	s += '<path fill="none" stroke="%s" stroke-width="2" stroke-linecap="round" opacity=".38" d="M%.0f %.0fq%.0f %.0f %.0f %.0fM%.0f %.0fq%.0f %.0f %.0f %.0f"/>' % [line, x + w * (p + 0.02), y - h * 0.45, w * 0.16, -h * 0.04, w * 0.27, h * 0.24, x + w * (p - 0.12), y - h * 0.1, w * 0.18, -h * 0.12, w * 0.4, h * 0.12]
	return s + '<path fill="none" stroke="%s" stroke-width="2.1" stroke-linecap="round" d="%s"/>' % [line, crest]


# ================================================================ lo que se mueve

## Un vagón: caja azul petróleo, tres ventanas encendidas y nieve en el techo. `guests` dibuja quién va en cada
## ventana, en un marco de 25 × 22.
func _wagon(x: float, snow: String, snow_shade: String, guests: Array[String]) -> String:
	var s := '<g transform="translate(%.0f 0)"><path fill="#2d3650" stroke-width="3" d="M15 84H116V93H15Z"/><path stroke="none" fill="#59698d" d="M17 86H114V88H17Z"/>' % x
	s += '<path fill="#306783" d="M12 37Q64 32 119 37L119 82Q119 88 112 88H18Q12 88 12 82Z"/><path stroke="none" fill="#20425f" d="M14 39H117V82Q117 87 111 86H19Q14 86 14 82V79H107Q112 79 112 74V45Q56 43 14 47Z"/>'
	s += '<path stroke="none" fill="#5f9eaf" d="M14 43H104V46H19V72H14ZM20 69H108V71H20Z"/><path stroke-width="4.500" stroke="#f4b751" d="M15 77H115"/><path stroke-width="1.500" stroke="#ffe592" d="M16 75.500H113"/>'
	for i in 3:
		s += '<g transform="translate(%d 45)"><path fill="#ffce6b" stroke-width="3" d="M0 22V6Q0 0 6 0H19Q25 0 25 6V22Z"/><path fill="#e68b44" stroke="none" d="M1.500 10V6Q1.500 1.500 6 1.500H19Q23.500 1.500 23.500 6V20H21V8Q21 5 17 5H7Q4 5 1.500 10Z"/><path fill="#ffed99" stroke="none" d="M2 19V11Q4 5 13 6L6 19Z"/>%s</g>' % [20 + i * 33, guests[i]]
	s += '<path fill="#405678" stroke-width="3" d="M8 32H123L120 40Q65 39 10 41Z"/><path fill="#f3fbff" stroke-width="3.400" d="%s"/><path fill="#bed4e7" stroke="none" d="%s"/>' % [snow, snow_shade]
	return s + '</g>'


## El tren mira a la derecha y apoya en y = 111. Las ruedas y el brazo que saluda van aparte (ver `build`).
func _train_svg() -> String:
	var cat := '<path stroke="none" fill="#684150" d="M5 21Q6 18 9 17Q5 14 6 6Q10 7 11 10H15L20 6Q22 14 17 17Q20 18 20 21Z"/><path stroke="#ffce6b" stroke-width="1.800" d="M10 13V14M16 13V14"/>'
	var reader := '<path stroke="none" fill="#7a443c" d="M3 21Q3.500 14.500 9 14Q14 14 15.500 21Z"/><circle cx="9.500" cy="9.800" r="4.300" stroke="none" fill="#7a443c"/><path stroke="none" fill="#4b2a35" d="M5 8Q5.500 4 10 4.200Q13.500 4.600 14 7.500Q9.500 6.600 5 8ZM13 21L16 11.500L21.500 13.500L18.500 21Z"/>'
	# Topes y enganches: lo que une un coche con otro.
	var s := '<path fill="#47587a" stroke-width="3" d="M4 80H13V92H4ZM118 83H136V90H118ZM241 83H256V90H241Z"/><path stroke="none" fill="#7c90b5" d="M120 84.500H134V86.500H120ZM243 84.500H254V86.500H243Z"/><path fill="#5d7299" stroke-width="2.600" d="M121 80H125V93H121ZM130 80H134V93H130ZM244 80H248V93H244Z"/>'
	s += _wagon(0, "M6 38Q3 32 11 28Q16 20 33 22Q43 18 58 22Q71 21 86 22Q99 18 110 24Q122 24 123 34Q122 39 113 36Q95 37 80 36Q61 37 56 35Q49 42 40 36Q34 38 25 36Q18 37 14 40Q9 42 6 38Z", "M8 36Q13 38 20 32Q43 33 48 32Q68 33 84 32Q112 34 108 26Q119 26 121 34Q117 36 113 34Q71 35 55 33Q48 39 40 34Q34 36 25 34Q17 35 13 38Q9 40 8 36Z", ["", cat, ""])
	s += _wagon(123, "M8 36Q5 32 12 28Q13 23 25 23Q31 16 42 20Q53 16 64 22Q102 19 109 23Q121 24 123 34Q123 40 112 36Q97 39 88 35Q82 41 74 36Q45 37 31 36Q24 43 19 37Q12 40 8 36Z", "M10 33Q26 34 31 32Q56 34 76 31Q79 38 89 32Q106 34 108 29Q111 27 109 25Q119 26 121 34Q118 37 112 34Q97 37 88 33Q81 38 75 34Q45 35 30 34Q24 40 20 35Q12 38 10 33Z", ["", "", reader])
	# Domo y chimenea: la nieve se queda en el lado de atrás, la boca tira humo.
	s += '<path fill="#2d3650" stroke-width="3" d="M253 83H386V94H253Z"/><path fill="#efab40" stroke-width="3" d="M315 45V36C315 20 336 20 336 36V45Z"/><path fill="#ffdb74" stroke="none" d="M318 39Q315 29 326 28Q322 30 322 39Z"/>'
	s += '<path fill="#35486a" d="M343 47Q347 35 338 23L335 16H373L371 23Q361 35 365 47Z"/><path fill="#25304e" stroke="none" d="M355 43Q354 29 362 21H369Q360 33 363 43Z"/><path fill="#6a83a0" stroke="none" d="M342 22H349L351 38H347Q347 29 342 22Z"/><ellipse cx="354" cy="16" rx="19.500" ry="4" fill="#1c2235" stroke-width="3"/><path stroke="#f4b655" stroke-width="3.400" d="M337 21Q354 25 371 21"/>'
	s += '<path stroke-width="3" fill="#effaff" d="M333 23Q328 15 335 11Q342 6 350 10Q357 9 359 13Q356 17 349 16Q343 18 340 23Q336 27 333 23Z"/><path stroke="none" fill="#bed4e7" d="M334 21Q339 15 349 14Q354 14.500 357 13Q355 15.500 349 14.800Q342 16.500 338.500 22Q336 24.500 334 21Z"/>'
	# Caldera con barriga, aro de latón, morro y faro.
	s += '<path fill="#cb4633" d="M297 41Q336 37 369 40Q389 41 390 60Q390 82 373 85L300 86Z"/><path stroke="none" fill="#8c2c37" d="M304 56Q322 78 370 68L371 83L304 84Z"/><path stroke="none" fill="#f66b40" d="M309 43Q338 40 371 42L368 55Q342 51 310 55Z"/><path stroke="#ffb56a" stroke-width="3.300" d="M328 46Q338 44.500 352 45"/>'
	s += '<path fill="#f0a74a" stroke-width="2.800" d="M313 38Q317 37 323 38Q319 61 324 84H313Q309 60 313 38Z"/><path fill="#ffda77" stroke="none" d="M314 41H320L319 56H313Z"/><path fill="#364463" d="M367 39Q389 36 391 59Q392 81 369 84Q373 60 367 39Z"/><path stroke="#7186a4" stroke-width="3.400" d="M371 42Q382 42 385 49"/>'
	s += '<circle cx="391" cy="52" r="11" fill="#ed9f3c"/><circle cx="390" cy="51" r="7" stroke="none" fill="#ffeb8a"/><path fill="#fffada" stroke="none" d="M384 51Q384 45 392 45Q388 48 388 52Q385 55 384 51Z"/>'
	# Cabina, más alta que los vagones.
	s += '<path fill="#c74a36" d="M254 22L307 21L309 83Q284 80 253 83Z"/><path fill="#8e3039" stroke="none" d="M256 24L305 23L307 80H255V74H300L301 31H256Z"/><path fill="#f27f50" stroke="none" d="M256 29H260V71H256Z"/><path stroke-width="4.500" stroke="#f4b751" d="M256 77H306"/><path stroke-width="1.500" stroke="#ffe592" d="M257 75.500H304"/><path fill="#5c3543" stroke-width="3" d="M262 63V39Q262 29 273 29H289Q300 29 300 39V63Z"/><path fill="#a5553f" stroke="none" d="M264 61V40Q264 31 274 31H284Q276 44 278 61Z"/>'
	# Maquinista asomado, con el codo en el alféizar.
	s += '<g transform="translate(-5.300 -3.300) scale(1.150)"><path fill="#f0a94c" stroke-width="1.800" d="M244 51.500Q237 50.500 234.500 53.500Q238 56.500 245 54.500Z"/><path fill="#3a6ea5" stroke-width="2.200" d="M240.500 58.500Q241.500 50.500 250.500 50.500Q258 50.500 260 56L263 57.500H240.500Z"/><path fill="#5d94cc" stroke="none" d="M242.500 57Q243.500 52 249.500 52Q247 54.500 247 57Z"/><path fill="#f0a94c" stroke-width="1.700" d="M244.500 50.500Q250.500 53.200 256.500 50.500L255.800 53.800Q250.500 56 244.800 53.600Z"/>'
	s += '<circle cx="251.500" cy="44.800" r="7.400" fill="#f4bf95" stroke-width="2.200"/><path fill="#d9946b" stroke="none" d="M254.500 39.800A6.300 6.300 0 0 1 247 50.500Q253.500 50 254.500 39.800Z"/><path fill="#7c4734" stroke-width="1.600" d="M244.200 42.200Q243.200 45.500 245.500 47.200Q247 45.500 247 42.500Z"/><path fill="#2d578a" stroke-width="2.200" d="M243.200 41.800Q243.800 34.500 252 34.500Q260 34.500 260 40.800L265.200 42Q261.500 44.500 257 43.400L243.200 41.800Z"/><path fill="#5d94cc" stroke="none" d="M245.200 39.800Q246.500 36.200 252 36.200Q250 38.200 249.500 40.200Z"/>'
	s += '<circle cx="255.200" cy="44.500" r="1.500" fill="#241b30" stroke="none"/><path fill="#7c4734" stroke="none" d="M250.800 47.400Q256 45.800 259.800 48.700Q255.500 51.500 250.800 49.500Z"/><path fill="#f0a94c" stroke-width="2" d="M230.500 57.500H267.500V61.300H230.500Z"/><ellipse cx="261" cy="57.200" rx="4" ry="2.900" fill="#f4bf95" stroke-width="2"/></g>'
	s += '<path fill="#344464" d="M247 24C245 3 312 -1 315 22Q284 20 247 26Z"/><path fill="#edf8ff" stroke-width="3.400" d="M244 19Q240 14 248 12Q252 6 262 7Q273 1 286 5Q296 3 307 10Q313 11 316 19Q307 14 299 15Q294 19 287 14Q267 14 261 17Q258 22 252 18Q248 22 244 19Z"/><path fill="#bed4e7" stroke="none" d="M247 17Q256 17 262 13Q276 11 288 12Q294 15 299 12Q305 12 304 9Q310 11 313 15.500Q306 12.500 298.500 13.300Q294 16.500 287.500 12.500Q267 12.300 260 15.500Q257.500 19.500 252 16Q249 19.500 247 17Z"/>'
	# Quitapiedras.
	return s + '<path fill="#e28c3d" d="M383 72Q396 84 425 108H372Z"/><path fill="#ffbf5d" stroke="none" d="M384 76Q399 90 414 102L379 98Z"/><path stroke-width="3.600" d="M385 85L388 106M394 90L403 106"/><path fill="#ffd47a" stroke-width="3.200" d="M374 102Q408 105 422 102L428 109H371Z"/>'


func build() -> void:
	if turn and not _storm:
		surface(Rect2(-200, -110, 1552, 228), """shader_type canvas_item;
uniform float seconds;
void fragment(){
	float x=UV.x*13.0+seconds*.24;
	float y=.69+.09*sin(x)+.035*sin(2.4*x+seconds*.4)-UV.y;
	COLOR=vec4(mix(vec3(.35,.99,.85),vec3(.69,.46,1.),smoothstep(.0,.3,y)),smoothstep(-.04,.02,y)*(1.-smoothstep(.02,.4,y))*(.49+.09*sin(x*23.+sin(x*5.))+.07*sin(8.*x)));
}""", far)
	sprite(raster(_ridge(), Rect2(-200, 0, 1552, 200), 2.0), Vector2(576, 100), 1552, far)
	_train = sprite(piece("expreso", TRAIN_BOX, _train_svg(), 4), Vector2(_start, RAIL - TRAIN_FOOT * TRAIN_SCALE), TRAIN_BOX.x * TRAIN_SCALE, far)
	if turn: # de noche y con ventisca, el faro abre camino
		sprite(piece("faro", Vector2(150, 70), '<defs><linearGradient id="f"><stop stop-color="#ffeb9c" stop-opacity=".55"/><stop offset="1" stop-color="#ffeb9c" stop-opacity="0"/></linearGradient></defs><path stroke="none" fill="url(#f)" d="M2 28Q0 34 2 40L148 68Q152 34 148 2Z"/>'), Vector2(255, -5), 150, _train)
	# Todas las ruedas van en una sola llamada; su giro sale de lo que avanza el tren.
	motes(piece("rueda", Vector2(64, 64), '<circle cx="32" cy="32" r="29" fill="#4c5875" stroke-width="6"/><circle cx="32" cy="32" r="23.500" stroke="#8293b5" stroke-width="3"/><circle cx="32" cy="32" r="21" fill="#2f2338" stroke="none"/><path stroke="#dd5a3d" stroke-width="5.500" d="M32 13V51M15.500 22.500L48.500 41.500M48.500 22.500L15.500 41.500"/><circle cx="32" cy="32" r="19.500" stroke="#dd5a3d" stroke-width="4"/><circle cx="32" cy="32" r="8" fill="#f0a94c" stroke-width="3.500"/><circle cx="32" cy="32" r="3.500" fill="#ffe48f" stroke="none"/>'), 7, """
	float r = i < 4. ? 15. : (i < 6. ? 18. : 16.);
	float x = i < 4. ? 34. + mod(i, 2.) * 65. + floor(i * .5) * 123. : (i < 6. ? 280. + (i - 4.) * 39. : 357.);
	at = vec2(x - 216., 53. - r);
	size = r * 2.;
	turn = seconds * %.2f / r;
""" % (SPEED / TRAIN_SCALE), _train)
	_wave = sprite(piece("saludo", Vector2(30, 44), '<path stroke-width="12" d="M9 38L18 16"/><path stroke="#3a6ea5" stroke-width="7" d="M9 38L17 18"/><circle cx="19" cy="10" r="7" fill="#f4bf95" stroke-width="3"/>', 3), Vector2(83, 2), 20, _train)
	_wave.offset = Vector2(6, -16)
	_skater = sprite(piece("patinadora", Vector2(92, 92), """<path stroke-width="13" d="M37 58L20 66L8 60"/><path stroke="#33476e" stroke-width="7.500" d="M37 58L20 66L8 60"/><path fill="#f4e9d2" stroke-width="2.600" d="M11 65L2 60L6 52L14 57Z"/><path stroke="#8fa3ba" stroke-width="2.600" d="M8 68L-1 61"/>
<path stroke-width="13" d="M42 58L50 69L44 80"/><path stroke="#40588a" stroke-width="7.500" d="M42 58L50 69L44 80"/><path fill="#f4e9d2" stroke-width="2.600" d="M39 77L49 79L54 86H38Z"/><path stroke="#8fa3ba" stroke-width="2.800" d="M34 89H58"/>
<path stroke-width="12" d="M46 38L25 44"/><path stroke="#a53a30" stroke-width="6.500" d="M46 38L25 44"/><circle cx="22" cy="45" r="4.500" fill="#f5c65a" stroke-width="2.600"/>
<path fill="#d0503c" d="M31 60Q32 38 46 29Q58 29 59 40Q56 54 50 64Z"/><path stroke="none" fill="#8f303a" d="M53 33Q57 36 56 41Q53 53 48.500 61L41 60Q51 48 53 33Z"/><path fill="#fff6e6" stroke-width="2.600" d="M29 57Q40 57 52 62L50 68Q38 64 28 63Z"/>
<path stroke-width="12" d="M54 39L73 35"/><path stroke="#e2664e" stroke-width="6.500" d="M54 39L73 35"/><circle cx="76" cy="34" r="4.500" fill="#f5c65a" stroke-width="2.600"/>
<path fill="#f5c65a" stroke-width="2.600" d="M48 29L26 22L22 30L30 30L46 35Z"/><circle cx="60" cy="20" r="11.500" fill="#f0bd92"/><path stroke="none" fill="#8a5236" d="M50 14Q47 24 52 29Q48 20 58 14Z"/><path fill="#3f7d86" d="M48 17Q48 4 60 4Q72 6 72 17Q60 12 48 17Z"/><circle cx="58" cy="4" r="4" fill="#fff" stroke-width="2.600"/><circle cx="66" cy="21" r="1.700" stroke="none" fill="#271a20"/><path stroke-width="2" d="M63 27Q66 28 68 25"/>""", 3.4), Vector2.ZERO, 27, far)
	_skater.offset = Vector2(0, -43) # se inclina desde la cuchilla
	var puff := piece("humo", Vector2(64, 60), '<path fill="#f4f8fc" d="M16 14Q3 16 5 29Q4 42 18 42Q22 56 36 53Q50 55 51 42Q62 37 59 25Q57 13 45 14Q38 5 28 9Q20 8 16 14Z"/><path stroke="none" fill="#bccde0" d="M17 16Q8 18 8 27Q18 22 28 25Q42 18 57 28Q56 15 44 16Q38 8 28 11Q20 10 17 16Z"/>', 2.6)
	var smoke := """
	float t = fract(i / %.1f + seconds * %.2f);
	at = vec2(%.1f, %.1f) + vec2(%s);
	turn = (r1 - .5) * 1.2 + t * .8;
	size = %.1f * smoothstep(0., .22, t) * (.55 + .6 * t) * (1. - smoothstep(.72, 1., t));
"""
	motes(puff, 9, smoke % [9.0, 0.34, 140.0, -46.0, "-165.*t,-16.*t-10.*t*t+3.*sin(i*4.)", 30.0], _train)
	motes(puff, 6, smoke % [6.0, 0.17, _hut + 31, 88.0, ("60.*t" if _storm else "8.*sin(t*5.+i)-20.*t") + ",-66.*t", 21.0], near)
	_steam = sprite(puff, Vector2.ZERO, 26, _train) # el silbato
	_steam.flip_v = true
	_build_story(puff)
	var flake := FxArt.tex("disco")
	if _storm:
		flake = piece("ventisca", Vector2(48, 48), '<path fill="#f3faff" stroke="none" d="M1 17L46 25Q49 32 41 31Z"/>')
	motes(flake, 44, """
	at=vec2(mod(r1*1560.+seconds*%f+9.*sin(seconds+i),1560.)-200.,mod(r2*870.+seconds*(24.+r1*28.),870.)-110.);
	size=(2.+r1*4.)*%f; alpha=.8;
""" % [155.0 if _storm else 12.0, 4.0 if _storm else 1.0], near, Color("f8fcff"))


## Muñeco, sombrero, montón de nieve y silbato: lo que responde al paso del tren.
func _build_story(puff: Texture2D) -> void:
	_branch = sprite(piece("rama", Vector2(44, 40), '<path stroke-width="8" d="M6 34L32 12M22 20L23 7M26 17L39 17"/><path stroke="#8a6257" stroke-width="3.500" d="M6 34L32 12M22 20L23 7M26 17L39 17"/>', 3), Vector2(_man + 16, 177), 21, near)
	_branch.offset = Vector2(16, -14)
	_hat = sprite(piece("chistera", Vector2(80, 64), '<path fill="#34456e" d="M20 46L16 9Q40 2 64 9L60 46Z"/><path stroke="none" fill="#212c4c" d="M46 45L49 7L61 10L57.500 44Z"/><path fill="#e2573b" d="M19 34Q40 40 61 34L60 46Q40 50 20 46Z"/><path fill="#34456e" d="M4 48Q40 38 76 48Q78 58 64 59Q40 62 16 59Q2 58 4 48Z"/><path stroke="#8197c8" stroke-width="4" d="M24 14L26 29M12 50Q22 47 32 47"/>', 5), Vector2.ZERO, 34, near)
	_load = sprite(piece("carga", Vector2(80, 44), '<g stroke="#273852"><path fill="%s" d="M4 34Q20 22 30 6Q40 0 48 7Q58 22 76 33Q70 42 60 35Q52 45 42 36Q32 44 22 36Q10 42 4 34Z"/><path stroke="none" fill="%s" d="M73 34Q68 38 60 32Q51 41 42 34Q36 38 32 37Q50 28 46 9Q56 24 73 34Z"/></g>' % [_p.light, _p.shade], 4), Vector2.ZERO, 34, near)
	# Polvo del montón al romperse. La hora del golpe es la misma que usa `move`.
	motes(puff, 8, """
	float t = clamp((mod(seconds - %.3f, %.3f) - .55) / 1.3, 0., 1.);
	at = vec2(%.1f + (r1 - .5) * 86. * sqrt(t), 192. - 26. * sin(t * 3.1416) * r2 + 3. * r1);
	size = 17. * (.5 + r2) * smoothstep(0., .12, t) * (1. - t);
""" % [_pass_time(_trees) + 1.5, LAP / SPEED, _trees - 14], near)


## Segundo en que la locomotora pasa por `x`.
func _pass_time(x: float) -> float:
	return fposmod(x - 150.0 - _start, LAP) / SPEED


func move(_delta: float) -> void:
	var period := LAP / SPEED
	_train.position.x = fposmod(_start + 400.0 + time * SPEED, LAP) - 400.0
	_train.position.y = RAIL - TRAIN_FOOT * TRAIN_SCALE + 0.5 * sin(time * 7.0)
	var near_man := _pass_time(_man)
	# Dos pitidos: el vapor sale del silbato, crece y se deshace.
	var toot := fposmod(time - near_man + 3.4, period)
	toot = toot / 0.7 if toot < 0.7 else (toot - 0.9) / 1.2
	_steam.visible = toot > 0.0 and toot < 1.0
	_steam.position = Vector2(109 - 16 * toot, -38 - 12 * toot)
	_steam.scale = Vector2.ONE * 0.45 * sqrt(maxf(toot, 0.0)) * (1.0 - smoothstep(0.6, 1.0, toot))
	# El maquinista saca el brazo un poco antes; el muñeco contesta y pierde el sombrero.
	var hello := beat(period, near_man - 2.2, 0.4, 3.4, 0.5)
	_wave.visible = hello > 0.02
	_wave.scale = Vector2.ONE * (20.0 / 30.0) * hello
	_wave.rotation = 0.35 + 0.4 * sin(time * 7.5)
	var answer := beat(period, near_man - 0.4, 0.35, 2.6, 0.9)
	_branch.rotation = 0.35 - 0.85 * answer + 0.18 * answer * sin(time * 8.0)
	var t := fposmod(time - near_man, period)
	var hop := sin(clampf(t / 0.8, 0.0, 1.0) * PI)
	var tilt := beat(period, near_man + 0.2, 0.5, 3.6, 0.7)
	_hat.position = Vector2(_man - 1 + 4.0 * tilt, 133.8 - 20.0 * hop + 1.5 * tilt)
	_hat.rotation = 0.34 * tilt + (TAU * smoothstep(0.05, 0.75, t) if t < 0.8 else 0.0)
	# El abeto tiembla, suelta el montón y lo vuelve a juntar poco a poco.
	var fall := fposmod(time - _pass_time(_trees) - 1.5, period)
	var shiver := smoothstep(period - 1.2, period, fall) * sin((fall - period) * 24.0)
	var drop := clampf(fall / 0.6, 0.0, 1.0)
	if fall > 0.6:
		drop = 0.0
	_load.position = Vector2(_trees - 20 + shiver - 8.0 * drop, 148 + 46.0 * drop * drop)
	_load.scale = Vector2.ONE * (34.0 / 80.0) * (1.0 - smoothstep(.49, .6, fall) + smoothstep(6.0, 20.0, fall))
	# Patinadora: un ocho sobre el hielo; en cada extremo frena y da la vuelta.
	var u := time * 0.62
	_skater.position = Vector2(_skate + 62.0 * sin(u), 177 + 4.0 * sin(u * 2.0))
	_skater.scale = Vector2(clampf(9.0 * cos(u), -1.0, 1.0), 1.0) * (27.0 / 92.0)
	# Al oír el silbato, saluda con una reverencia sin despegar la cuchilla.
	var bow := beat(period, near_man - 1.6, .36, .12, .48)
	_skater.rotation = .05 * sin(time * 2.2) + .36 * bow * clampf(4 * cos(u), -1, 1)
