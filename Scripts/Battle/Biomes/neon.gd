extends Biome
## Bajos fondos de una megaciudad: neón, tuberías de cobre, tanques alquímicos y un suelo de chapas de hierro. Una
## soldado holográfica gigante preside un lado, una avenida se pierde al fondo y un maglev la cruza por encima. Al
## final de la grieta (`_rift()`) solo hay siluetas en la bruma: nada con cúpulas ni dorado, que parecía un castillo.
## En la primera ronda llueve; en la segunda hay niebla baja y un apagón parcial, y las luces cambian de color.
##  - `_plan()` decide la partida: a qué lado cae el holograma y qué luz tiene cada local. Todo lo que brilla se
##    apunta en `_lights`, y de ahí salen los reflejos del suelo, en la misma X y del mismo color.
##  - Los módulos de fachada se dibujan con el origen en su esquina inferior izquierda (y negativa hacia arriba).
##  - Los carteles usan glifos inventados (`GLYPHS`) e iconos de neón: nada de texto real.

const K := "#140a1b"               ## Tinta de este mapa, más oscura que la de las tropas
const BASE := 205.0                ## Donde se apoya la fachada
const TRACK := 112.0               ## Altura de la vía del maglev
const VISIT := 30.0                ## Cada cuánto vuelve el dron de reparto
const FAIL := 23.0                 ## Cada cuánto falla el cartel de la esquina

const RAIN := {
	"sky": ["#6f8f6c", "#2f5a55", "#4d3f5c", "#f0784a"], "glow": "#ff6a78", "haze": "#c9786a",
	"planes": [["#2f5552", "#8f5560"], ["#20403f", "#5a3a54"], ["#152a2d", "#33303f"]], "day": "#ffe2a0",
	"win": ["#ffc27a", "#ff7fae", "#b9ec6a"], "wall": ["#17222a", "#27343b", "#42525a", "#a8784c"],
	"copper": "#b2663f", "patina": "#4c9684", "brew": "#a6f23c",
	"floor": ["#6d7674", "#868d89"], "holo": "#3fe0b0", "accent": "#ff5aa8",
	"noodle": "#ff8a3d", "clinic": "#3fe0b0", "sign": "#ff3d9a", "avenue": "#ff8a5a", "shop": "#a8f04a", "pods": "#ff3d9a", "end": "#ff8a3d", "guide": "#3fe0b0", "led": "#ff9acb",
}
const FOG := {
	"sky": ["#120d18", "#211827", "#3f3a3d", "#a3b25c"], "glow": "#a8d860", "haze": "#a9c46a",
	"planes": [["#2f3a35", "#75824c"], ["#242a2c", "#4a5038"], ["#1a1b22", "#302e32"]], "day": "#c9d880",
	"win": ["#d9e07a", "#ff9a5a", "#7fe0b0"], "wall": ["#1b1a24", "#2c2c36", "#464a4e", "#8f7048"],
	"copper": "#96603f", "patina": "#4c8a6c", "brew": "#ff4fb0",
	"floor": ["#6f7672", "#878d85"], "holo": "#ff4f9f", "accent": "#ffb35a",
	"noodle": "#ff8a3d", "clinic": "#ff3d9a", "sign": "#a8f04a", "avenue": "#a8f04a", "shop": "#3fe0b0", "pods": "#3fe0b0", "end": "#ff3d9a", "guide": "#a8f04a", "led": "#ff9acb",
}

const GLYPHS := ["M-8 -9H8M0 -9V9M-8 2Q0 -4 8 2", "M-8 -8V8H8M-8 -1H1M6 -8Q9 -3 4 1", "M-8 9V-9H2Q8 -9 8 -3M8 9V3H-2M0 -3v.1",
	"M-9 -8H9V0M-4 -8V2Q-4 8 3 8M9 8v.1M3 -2V3", "M-8 -9H8M4 -9Q4 1 -8 3M-2 0L7 9M-8 9v.1", "M0 -9V-4M-8 -4H8V4H-8ZM-5 9H5",
	"M-8 -9V-2H8V-9M0 -2V9M-6 5H6", "M-9 0H9M-5 -9Q-9 0 -5 9M5 -9Q9 0 5 9", "M-8 9L-2 -9H8M-5 1H7V9M1 -4v.1", "M-8 -8H8M-8 0H2M-8 8H8V0M0 -8V0",
	"M-8 -9H1M-4 -9V9M-4 -2Q8 -6 8 3M8 9v.1M1 5V9", "M8 -9H-7V-2H8M0 -2V9M-8 9H8M-5 4v.1"]

## Tanque alquímico, lienzo de 90 × 150 con el pie en y = 147.
const VAT := """<defs><radialGradient id="chemHalo" cx=".5" cy=".5" r=".5"><stop offset="0" stop-color="#8aff5c" stop-opacity=".42"/><stop offset=".55" stop-color="#3bd46d" stop-opacity=".16"/><stop offset="1" stop-color="#1d8052" stop-opacity="0"/></radialGradient><linearGradient id="brass" x1="0" y1="0" x2="1" y2="0"><stop offset="0" stop-color="#4d3114"/><stop offset=".20" stop-color="#a87932"/><stop offset=".38" stop-color="#f7df8b"/><stop offset=".58" stop-color="#c9963c"/><stop offset=".82" stop-color="#785120"/><stop offset="1" stop-color="#3d2410"/></linearGradient><linearGradient id="brassDark" x1="0" y1="0" x2="1" y2="0"><stop offset="0" stop-color="#382210"/><stop offset=".26" stop-color="#875d24"/><stop offset=".44" stop-color="#cca04e"/><stop offset=".75" stop-color="#5e3e19"/><stop offset="1" stop-color="#2b190d"/></linearGradient>
<linearGradient id="copperPipeV" x1="0" y1="0" x2="1" y2="0"><stop offset="0" stop-color="#452019"/><stop offset=".32" stop-color="#c9794c"/><stop offset=".52" stop-color="#edb180"/><stop offset=".80" stop-color="#7a3d28"/><stop offset="1" stop-color="#331614"/></linearGradient><linearGradient id="copperPipeH" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#452019"/><stop offset=".30" stop-color="#c9794c"/><stop offset=".48" stop-color="#edb180"/><stop offset=".78" stop-color="#7a3d28"/><stop offset="1" stop-color="#331614"/></linearGradient><linearGradient id="iron" x1="0" y1="0" x2="1" y2="0"><stop offset="0" stop-color="#23192e"/><stop offset=".4" stop-color="#554966"/><stop offset="1" stop-color="#1e1529"/></linearGradient><linearGradient id="glassBack" x1="0" y1="0" x2="1" y2="0"><stop offset="0" stop-color="#0b241c"/><stop offset=".42" stop-color="#194a39"/>
<stop offset=".75" stop-color="#12362a"/><stop offset="1" stop-color="#081a15"/></linearGradient><radialGradient id="chemLiquid" cx=".42" cy=".42" r=".62"><stop offset="0" stop-color="#dcff6e"/><stop offset=".32" stop-color="#7df553"/><stop offset=".68" stop-color="#28b85c"/><stop offset="1" stop-color="#125e42"/></radialGradient><linearGradient id="glassShine" x1="0" y1="0" x2="1" y2="0"><stop offset="0" stop-color="#ffffff" stop-opacity=".68"/><stop offset=".55" stop-color="#e8fff0" stop-opacity=".22"/><stop offset="1" stop-color="#ffffff" stop-opacity="0"/></linearGradient><radialGradient id="dialFace" cx=".38" cy=".35" r=".65"><stop offset="0" stop-color="#fff9e3"/><stop offset=".75" stop-color="#e6d6b3"/><stop offset="1" stop-color="#bda880"/></radialGradient></defs><ellipse cx="44" cy="145.5" rx="31" ry="4.5" fill="#140a1b" opacity=".48"/>
<ellipse cx="44" cy="145.5" rx="22" ry="2.8" fill="#140a1b" opacity=".55"/><ellipse cx="44" cy="80" rx="34" ry="42" fill="url(#chemHalo)"/><g stroke="#140a1b" stroke-width="1.6" stroke-linejoin="round" stroke-linecap="round"><path fill="url(#copperPipeH)" d="M0 10H36Q48 10 48 22V28H40V22Q40 18 36 18H0Z"/><path fill="#5cb39c" opacity=".82" stroke="none" d="M18 11H30Q26 16 19 17Z"/><rect x="0" y="7" width="5" height="14" rx="1" fill="url(#brassDark)"/><rect x="38.5" y="122" width="11" height="28" fill="url(#copperPipeV)"/><path fill="#5cb39c" opacity=".75" stroke="none" d="M40 128H46Q44 134 40 136Z"/><path fill="url(#brassDark)" d="M33 142H55L57 147H31Z"/><circle cx="35.5" cy="144.5" r="1" fill="#140a1b" stroke="none"/><circle cx="52.5" cy="144.5" r="1" fill="#140a1b" stroke="none"/><rect x="61" y="109" width="29" height="8" fill="url(#copperPipeH)"/>
<rect x="85" y="106" width="5" height="14" rx="1" fill="url(#brassDark)"/><path fill="none" stroke="#140a1b" stroke-width="4.4" d="M63 39H74Q77 39 77 42V48"/><path fill="none" stroke="#c9963c" stroke-width="2" d="M63 39H74Q77 39 77 42V48"/></g><g stroke="#140a1b" stroke-width="1.6" stroke-linejoin="round"><path fill="url(#iron)" d="M25 120L17 143H25L31 122Z"/><rect x="14" y="141" width="13" height="4.5" rx="1.2" fill="url(#brassDark)"/><path fill="url(#iron)" d="M63 120L71 143H63L57 122Z"/><rect x="61" y="141" width="13" height="4.5" rx="1.2" fill="url(#brassDark)"/><rect x="22" y="132" width="44" height="4" fill="#3a2f4a"/></g><rect x="22" y="42" width="44" height="68" rx="3" fill="url(#glassBack)" stroke="#140a1b" stroke-width="1.8"/><path fill="url(#chemLiquid)" d="M23 58Q44 62 65 58V109H23Z"/><ellipse cx="41" cy="83" rx="14" ry="18" fill="#cfff6b" opacity=".32"/>
<path fill="none" stroke="#baff73" stroke-width="1.1" opacity=".45" d="M26 76Q38 79 52 75M29 94Q45 97 60 93"/><ellipse cx="44" cy="58" rx="20.5" ry="3.8" fill="#dfff7d" stroke="#75e356" stroke-width=".9"/><ellipse cx="40" cy="57.5" rx="11" ry="1.6" fill="#f7ffcf" opacity=".75"/><g><circle cx="35" cy="96" r="3.4" fill="#a8ff6e" fill-opacity=".55" stroke="#dcff9c" stroke-width=".8"/><circle cx="33.8" cy="94.8" r="1" fill="#ffffff"/><circle cx="52" cy="84" r="2.7" fill="#a8ff6e" fill-opacity=".55" stroke="#dcff9c" stroke-width=".8"/><circle cx="51.1" cy="83.1" r=".8" fill="#ffffff"/><circle cx="43" cy="70" r="2.2" fill="#c7ff7d" fill-opacity=".65" stroke="#ebffb8" stroke-width=".7"/><circle cx="42.3" cy="69.3" r=".7" fill="#ffffff"/><circle cx="32" cy="65" r="1.4" fill="#e6ffb3" opacity=".85"/><circle cx="56" cy="99" r="1.8" fill="#9cf56e" opacity=".7"/>
<circle cx="48" cy="63" r="1.3" fill="#ebffbd" opacity=".85"/><circle cx="39" cy="102" r="1.5" fill="#b4ff78" opacity=".65"/></g><rect x="23" y="43" width="42" height="4" fill="#081a14" opacity=".55"/><rect x="23" y="105" width="42" height="4.5" fill="#081a14" opacity=".45"/><path fill="url(#glassShine)" d="M26 45H35V107H26Z"/><path fill="#ffffff" opacity=".55" d="M28 47H30.5V104H28Z"/><path fill="#baffdf" opacity=".32" d="M60.5 46H63V106H60.5Z"/><g stroke="#140a1b" stroke-width="1.2"><rect x="21" y="42" width="3.8" height="68" fill="url(#brassDark)"/><rect x="63.2" y="42" width="3.8" height="68" fill="url(#brassDark)"/><path fill="none" stroke="#140a1b" stroke-width="3.4" d="M20.5 76Q44 80 67.5 76"/><path fill="none" stroke="#c9963c" stroke-width="1.4" d="M20.5 76Q44 80 67.5 76"/></g><g stroke="#140a1b" stroke-width="1.7" stroke-linejoin="round">
<path fill="url(#brass)" d="M24 33Q26 21 44 21Q62 21 64 33Z"/><path fill="#fff3c4" opacity=".6" stroke="none" d="M31 29Q34 23 42 23Q36 25 35 29Z"/><rect x="37" y="18" width="14" height="5" rx="1.2" fill="url(#brassDark)"/><rect x="19" y="32" width="50" height="11" rx="2.5" fill="url(#brass)"/><path fill="none" stroke="#fff3c4" stroke-width="1.1" opacity=".75" d="M22 34.2H55"/><path fill="none" stroke="#8ff569" stroke-width="1.2" opacity=".75" d="M23 41.8H65"/><circle cx="24" cy="37.5" r="1.1" fill="#140a1b" stroke="none"/><circle cx="34" cy="37.5" r="1.1" fill="#140a1b" stroke="none"/><circle cx="54" cy="37.5" r="1.1" fill="#140a1b" stroke="none"/><circle cx="64" cy="37.5" r="1.1" fill="#140a1b" stroke="none"/><rect x="19" y="109" width="50" height="12" rx="2.5" fill="url(#brass)"/><path fill="url(#brassDark)" d="M23 121H65L60 127H28Z"/>
<path fill="none" stroke="#99ff6b" stroke-width="1.3" opacity=".82" d="M23 110.4H65"/><path fill="#52ad96" opacity=".7" stroke="none" d="M51 114H61V120H54Z"/><circle cx="24" cy="115" r="1.1" fill="#140a1b" stroke="none"/><circle cx="34" cy="115" r="1.1" fill="#140a1b" stroke="none"/><circle cx="54" cy="115" r="1.1" fill="#140a1b" stroke="none"/><circle cx="64" cy="115" r="1.1" fill="#140a1b" stroke="none"/></g><g stroke="#140a1b" stroke-linejoin="round" stroke-linecap="round"><circle cx="77" cy="57" r="10.2" fill="url(#brass)" stroke-width="1.6"/><circle cx="77" cy="57" r="7.4" fill="url(#dialFace)" stroke-width="1"/><path fill="none" stroke="#d13b3b" stroke-width="1.8" d="M80.5 52.3A5.8 5.8 0 0 1 82.6 58.8"/><path fill="none" stroke="#2e2136" stroke-width=".9" d="M72 58H73.6M73.2 53.5L74.4 54.6M77 51.3V52.9M80.8 53.5L79.6 54.6M82 58H80.4"/>
<path fill="none" stroke="#140a1b" stroke-width="1.3" d="M77 57L81.4 54"/><circle cx="77" cy="57" r="1.5" fill="#b8842d" stroke-width=".8"/><path fill="#ffffff" opacity=".6" stroke="none" d="M72.2 55.2A5.5 5.5 0 0 1 78.6 51.4A6.2 6.2 0 0 0 72.2 55.2Z"/></g><g stroke="#140a1b" stroke-linejoin="round" stroke-linecap="round"><rect x="72" y="102" width="7" height="7" rx="1" fill="url(#brassDark)" stroke-width="1.4"/><rect x="74" y="96" width="3" height="6" fill="#9c6c2d" stroke-width="1.2"/><ellipse cx="75.5" cy="96" rx="9.5" ry="6.2" fill="none" stroke="#140a1b" stroke-width="4.4"/><ellipse cx="75.5" cy="96" rx="9.5" ry="6.2" fill="none" stroke="#c9433a" stroke-width="2.2"/><path fill="none" stroke="#f58b73" stroke-width="1" opacity=".8" d="M68 93.2Q75.5 89.2 83 93.2"/><path fill="none" stroke="#140a1b" stroke-width="2.2" d="M66.8 96H84.2M75.5 90.4V101.6"/>
<path fill="none" stroke="#b33830" stroke-width="1" d="M67.5 96H83.5M75.5 91V101"/><circle cx="75.5" cy="96" r="2.2" fill="#e6be5c" stroke-width="1.1"/></g>"""

var _p := RAIN
var _dark := false                 ## Apagón parcial
var _flip := false                 ## Holograma a la derecha
var _ave := 589.0                  ## Centro de la avenida: hacia ahí fuga la calle
var _at := {}                      ## Esquina izquierda de cada módulo
var _lights: Array[Array] = []     ## [x, ancho, color, fuerza]
var _cat_x := 0.0
var _vents: Array[Vector2] = []
var _wrong := Vector2.ZERO         ## Ventana equivocada y ventana buena del reparto
var _right := Vector2.ZERO
var _sign_at := Vector2.ZERO
var _train: Sprite2D
var _holo: Sprite2D
var _holo_mat: ShaderMaterial
var _sign: Sprite2D
var _sign_wet: Sprite2D
var _drone: Sprite2D
var _scan: Sprite2D
var _parcel: Sprite2D
var _grump: Sprite2D
var _buyer: Sprite2D
var _grump_art: Array[Texture2D] = []
var _buyer_art: Array[Texture2D] = []
var _bot: Sprite2D
var _cat: Sprite2D
var _cat_art: Array[Texture2D] = []
var _tail: Sprite2D


func _init() -> void:
	name = "Neon"


func chalk() -> Color:
	return Color("1f2433")


## Punto de la calle: `u` es la distancia al eje medida en el borde cercano. Todo fuga hacia la avenida.
func _road(u: float, y: float) -> Vector2:
	return Vector2(_ave + u * (y + 142.0) / 716.0, y)


func _plan() -> void:
	_p = FOG if turn == 1 else RAIN
	_dark = turn == 1
	_flip = rng.randf() < 0.5
	for m: Array in [["hive1", -205, 195], ["noodle", -10, 175], ["clinic", 165, 195], ["corner", 360, 118], ["shop", 700, 185], ["pods", 885, 160], ["end", 1045, 145], ["hive2", 1190, 170]]:
		_at[m[0]] = 1152.0 - float(m[1]) - float(m[2]) if _flip else float(m[1])
	_ave = 1152.0 - 589.0 if _flip else 589.0
	_cat_x = rng.randf_range(400, 900)
	_sign_at = Vector2(_at.corner + (-17.0 if _flip else 135.0), 104)
	_wrong = Vector2(_at.corner + 82, 101)
	_right = Vector2(_at.shop + 40, 101)
	_lights = [[_at.noodle + 86, 130.0, _p.noodle, 1.0], [_at.clinic + 80, 120.0, _p.clinic, 0.9], [_ave, 110.0, _p.avenue, 0.8],
			[_at.shop + 78, 116.0, _p.shop, 0.5 if _dark else 0.9], [_at.pods + 84, 90.0, _p.pods, 0.4 if _dark else 0.8], [_at.end + 66, 80.0, _p.end, 0.45 if _dark else 0.9], [_at.corner + 78, 50.0, _p.brew, 0.9]]


# ================================================================ trazos comunes

static func _g(x: float, y: float, body: String, k := 1.0) -> String:
	return '<g transform="translate(%.1f %.1f) scale(%.3f)">%s</g>' % [x, y, k, body]


static func _r(x: float, y: float, w: float, h: float, fill: String, extra := "") -> String:
	return '<rect x="%.1f" y="%.1f" width="%.1f" height="%.1f" fill="%s" %s/>' % [x, y, w, h, fill, extra]


static func _mix(a: String, b: String, k: float) -> String:
	return "#" + Color(a).lerp(Color(b), k).to_html(false)


## Tubo de neón: halo ancho, halo corto, color y núcleo claro. Apagado queda el vidrio.
static func _tube(d: String, color: String, w := 2.4, on := true) -> String:
	if not on:
		return '<path fill="none" stroke="%s" stroke-width="%.1f" stroke-linecap="round" stroke-linejoin="round" d="%s"/>' % [_mix(color, "#2c2033", 0.72), w, d]
	var s := '<g fill="none" stroke="%s" stroke-linecap="round" stroke-linejoin="round">' % color
	for pass_: Array in [[4.6, 0.10], [2.6, 0.24], [1.0, 1.0]]:
		s += '<path stroke-width="%.1f" stroke-opacity="%.2f" d="%s"/>' % [w * pass_[0], pass_[1], d]
	return s + '<path stroke="%s" stroke-width="%.1f" d="%s"/></g>' % [_mix(color, "#ffffff", 0.78), w * 0.36, d]


static func _halo(x: float, y: float, rx: float, ry: float, color: String, alpha: float) -> String:
	var id := "h%x" % hash([x, y, rx, color])
	return '<defs><radialGradient id="%s"><stop stop-color="%s" stop-opacity="%.2f"/><stop offset=".45" stop-color="%s" stop-opacity="%.2f"/><stop offset="1" stop-color="%s" stop-opacity="0"/></radialGradient></defs><ellipse cx="%.1f" cy="%.1f" rx="%.1f" ry="%.1f" fill="url(#%s)" stroke="none"/>' % [
			id, color, alpha, color, alpha * 0.36, color, x, y, rx, ry, id]


static func _ramp(id: String, y0: float, y1: float, a: String, b: String, oa := 1.0, ob := 1.0) -> String:
	return '<linearGradient id="%s" gradientUnits="userSpaceOnUse" x1="0" y1="%.0f" x2="0" y2="%.0f"><stop stop-color="%s" stop-opacity="%.2f"/><stop offset="1" stop-color="%s" stop-opacity="%.2f"/></linearGradient>' % [id, y0, y1, a, oa, b, ob]


## Panel LED: soporte, cables, marco con canto y glifos sobre líneas de barrido. `at` es el centro.
func _panel(w: float, h: float, cols: int, rows: int, color: String, on := true, arms := 0) -> String:
	var s := ""
	if arms != 0: # Brazos hacia la fachada y su manojo de cables.
		var side := w * 0.5 * arms
		for y in [-h * 0.36, h * 0.34]:
			s += '<path stroke="%s" stroke-width="5" d="M%.1f %.1fh%d"/><path stroke="%s" stroke-width="2.2" d="M%.1f %.1fh%d"/>' % [K, side, y, 11 * arms, _p.wall[3], side, y, 10 * arms]
		s += '<path fill="none" stroke="%s" stroke-width="1.6" d="M%.1f %.1fq%d 12 %d 2M%.1f %.1fq%d 16 %d 5"/>' % [K, side, 0.0, 6 * arms, 13 * arms, side, 4.0, 6 * arms, 13 * arms]
	if on:
		s += _halo(0, 0, w * 1.25, h * 0.78 + 14, color, 0.42)
	s += _r(-w * 0.5 + 2.5, -h * 0.5 + 2.5, w, h, K, 'rx="3"') + _r(-w * 0.5, -h * 0.5, w, h, _p.wall[2], 'rx="3" stroke="%s" stroke-width="1.8"' % K)
	s += _r(-w * 0.5 + 3, -h * 0.5 + 3, w - 6, h - 6, _mix(color, "#1a0c22", 0.80 if on else 0.94), 'rx="1.5"')
	var lines := ""
	var y := -h * 0.5 + 5.0
	while y < h * 0.5 - 4.0:
		lines += "M%.1f %.1fh%.1f" % [-w * 0.5 + 3.5, y, w - 7]
		y += 2.6
	s += '<path stroke="%s" stroke-width=".7" opacity="%.2f" d="%s"/>' % [color, 0.32 if on else 0.08, lines]
	var step := minf((w - 8) / cols, (h - 8) / rows)
	var gap := (h - 10) / rows
	for row in rows:
		for col in cols:
			var d: String = GLYPHS[rng.randi() % GLYPHS.size()]
			s += _g((col - (cols - 1) * 0.5) * step, (row - (rows - 1) * 0.5) * gap, _tube(d, color, 3.0, on), step / 27.0)
	return s + '<path fill="none" stroke="%s" stroke-width="1.2" opacity=".9" d="M%.1f %.1fv%.1fh%.1f"/>' % [_mix(color, "#ffffff", 0.3) if on else _p.wall[3], -w * 0.5 + 1.2, h * 0.5 - 4, -h + 5.2, w - 6]


# ================================================================ lejanía

func back_svg() -> String:
	_plan()
	var s := '<defs><linearGradient id="sky" gradientUnits="userSpaceOnUse" x1="0" y1="-110" x2="0" y2="196"><stop stop-color="%s"/><stop offset=".40" stop-color="%s"/><stop offset=".72" stop-color="%s"/><stop offset="1" stop-color="%s"/></linearGradient>' % _p.sky
	for i in 3:
		s += _ramp("pl%d" % i, -60, 190, _p.planes[i][0], _p.planes[i][1])
	s += _ramp("mist", 40, 190, _p.haze, _p.haze, 0.0, 0.34) + "</defs>" + '<path fill="url(#sky)" d="M-200 -110H1352V760H-200Z"/>'
	s += _halo(_ave, 150, 430, 190, _p.glow, 0.80) + _halo(_at.clinic + 97, 60, 300, 170, _p.holo, 0.22)
	for i in 3:
		if i == 2:
			s += _rift() + _giants()
		s += _skyline(i) + '<path fill="url(#mist)" opacity="%.2f" d="M-200 40H1352V200H-200Z"/>' % [1.0, 0.75, 0.4][i]
	return s + _holo_tower() + _avenue() + _viaduct()


## Un plano de megaedificios. Los pies se funden con la neblina; los más altos se salen por arriba.
func _skyline(plane: int) -> String:
	var body := ""
	var shade := ""
	var thin := ""
	var lit := ["", "", ""]
	var strips := ""
	var beacons := ""
	var x := -230.0
	var size: float = [3.0, 3.8, 4.8][plane]
	var last := Vector2.ZERO
	var ads := ""
	while x < 1370.0:
		var w: float = rng.randf_range(70, 120) * [0.72, 1.0, 1.25][plane]
		var top := rng.randf_range(-150, 20) if rng.randf() < [0.42, 0.55, 0.62][plane] else rng.randf_range(24, 74)
		if plane > 0 and absf(x + w * 0.5 - _ave) < 190.0:
			top = rng.randf_range(66, 100) if plane == 1 else rng.randf_range(94, 110) # Hueco de la avenida: aquí respira el cielo.
		var a := maxf(top + 24, rng.randf_range(16, 70))
		var b := a + rng.randf_range(16, 44)
		match rng.randi() % 5:
			0: body += "M%.0f 215V%.0fh%.0fV%.0fh%.0fV%.0fh%.0fV%.0fh%.0fV%.0fH%.0fV215Z" % [x, b, w * 0.12, a, w * 0.12, top, w * 0.42, a + 12, w * 0.2, b + 18, x + w]
			1: body += "M%.0f 215V%.0fH%.0fL%.0f %.0fV%.0fH%.0fV%.0fH%.0fV%.0fH%.0fV215Z" % [x + w * 0.12, b, x, x, b - 6, a, x + w * 0.12, top, x + w * 0.8, a + 20, x + w]
			2: body += "M%.0f 215L%.0f %.0fV%.0fL%.0f %.0fV%.0fL%.0f 215Z" % [x, x + w * 0.14, a, top + 16, x + w * 0.82, top, b, x + w]
			3: body += "M%.0f 215V%.0fH%.0fV%.0fH%.0fV215ZM%.0f %.0fh%.0fl-6 7h-%.0fzM%.0f %.0fh%.0fl-6 7h-%.0fz" % [x + 7, top, x + w * 0.5, top + 14, x + w - 7, x, a, w, w - 12, x, b + 10, w, w - 12]
			4: body += "M%.0f 215V%.0fH%.0fV%.0fH%.0fV%.0fH%.0fV%.0fH%.0fV215ZM%.0f %.0fh%.0fv5h-%.0fz" % [x, top + 10, x + w * 0.38, a, x + w * 0.6, a, x + w * 0.6, top - 12, x + w, x + w * 0.36, a - 18, w * 0.28, w * 0.28]
		shade += "M%.0f 215V%.0fH%.0fV215Z" % [x + w * 0.70, b + 16, x + w - 8]
		thin += "M%.0f %.0fV%.0fM%.0f %.0fV%.0f" % [x + w * 0.34, a + 8, a + 90, x + w * 0.42, a + 8, a + 60]
		if rng.randf() < 0.6: # Antena con baliza.
			var tip := top - rng.randf_range(16, 40)
			thin += "M%.0f %.0fV%.0fm-4 9h8m-7 6h6" % [x + w * 0.5, top + 16, tip]
			if top > 20:
				beacons += _halo(x + w * 0.5, tip, 8, 8, "#ff5a5a", 0.8) + '<circle cx="%.0f" cy="%.0f" r="1.4" fill="#ffd0b0"/>' % [x + w * 0.5, tip]
		if last.x > 0 and rng.randf() < 0.45 and plane > 0: # Pasarela a la torre anterior.
			var y := rng.randf_range(64, 98)
			body += "M%.0f %.0fH%.0fv6H%.0fz" % [x - 26, y, x + 12, x - 26]
			strips += "M%.0f %.0fH%.0f" % [x - 24, y + 3, x + 10]
		last = Vector2(x + w, top)
		for c in rng.randi_range(8, 13): # Ventanas en racimos, con huecos.
			var cols := rng.randi_range(2, 6)
			var rows := rng.randi_range(1, 5)
			var cx: float = x + rng.randf_range(0.18, 0.55) * w
			var cy := maxf(top + 26, rng.randf_range(-90, 142))
			var tint := 0 if rng.randf() < 0.62 else (1 if rng.randf() < 0.7 else 2)
			if rng.randf() < 0.22:
				strips += "M%.1f %.1fh%.1f" % [cx, cy, w * 0.3]
				continue
			for r in rows:
				for q in cols:
					if rng.randf() < 0.72:
						lit[tint] += "M%.1f %.1fh%.1fv%.1fh-%.1fz" % [cx + q * size * 1.35, cy + r * size * 1.7, size * 0.75, size * 0.95, size * 0.75]
		var pick: String = [_p.sign, _p.noodle, _p.shop, _p.clinic][rng.randi() % 4]
		var ad := Vector2(x + w * rng.randf_range(0.24, 0.6), clampf(b + rng.randf_range(4, 30), 14, 84))
		var tall := rng.randf_range(24, 44)
		if rng.randf() < [0.35, 0.6, 0.6][plane] and absf(ad.x - _ave) > 40.0: # Rótulo vertical sujeto a la torre.
			var wide := size * 2.6
			var gleam := 0.25 if rng.randf() < 0.55 and _dark else 1.0
			ads += _halo(ad.x + wide * 0.5, ad.y + tall * 0.5, wide * 2.2, tall * 0.9, pick, 0.42 * gleam) + '<g opacity="%.2f">' % (gleam * [0.55, 0.75, 0.95][plane]) + _r(ad.x, ad.y, wide, tall, _mix(pick, "#2a1034", 0.25))
			for k in int(tall / (wide * 0.95)):
				ads += '<path fill="none" stroke="#210c2b" stroke-width="3" d="%s" transform="translate(%.1f %.1f) scale(%.3f)"/>' % [GLYPHS[(k * 5 + int(ad.x)) % GLYPHS.size()], ad.x + wide * 0.5, ad.y + wide * (0.55 + k * 0.95), wide / 30.0]
			ads += "</g>"
		x += w + rng.randf_range(-16, 8)
	var s := '<path fill="none" stroke="%s" stroke-width="1.5" d="%s"/><path fill="url(#pl%d)" d="%s"/><path fill="#0d0614" opacity=".20" d="%s"/><path fill="none" stroke="#0d0614" stroke-width="1.6" opacity=".25" d="%s"/>' % [_p.planes[plane][0], thin, plane, body, shade, thin]
	var dim: float = [0.62, 0.78, 0.9][plane] * (0.5 if _dark else 1.0)
	for i in 3:
		s += '<path fill="%s" opacity="%.2f" d="%s"/>' % [_p.win[i], dim, lit[i]]
	return s + '<path stroke="%s" stroke-width="1.5" opacity="%.2f" d="%s"/>' % [_p.win[1], dim, strips] + ads + beacons


## El fondo de la grieta: arriba, torres de la ciudad rica que solo son siluetas en la bruma; delante, las viviendas
## de la ciudad de abajo, apiladas en las dos paredes y cosidas con puentes de hierro. Sin contornos: va por valores.
func _rift() -> String:
	var air := _mix(_p.sky[1], _p.day, 0.40)
	var s := '<g transform="translate(%.0f 0)">' % _ave + _halo(0, 52, 210, 150, _p.day, 1.0)
	# Torres lejanas: agujas de acero escalonadas, con nervios verticales y luces contadas.
	s += '<defs>' + _ramp("faint", -70, 96, _mix(air, _p.sky[1], 0.55), _mix(air, _p.day, 0.30)) + _ramp("stackd", 20, 130, _mix(_p.planes[1][0], air, 0.18), _mix(_p.planes[1][1], air, 0.22)) + _ramp("stackn", 30, 130, _p.planes[1][0], _p.planes[2][1]) + "</defs>"
	var body := ""
	var fins := ""
	var dots := ""
	for q: Array in [[-70, 30, 14], [-40, 26, -12], [-14, 22, 30], [12, 40, -48], [46, 24, 8], [72, 30, 26]]: # x, ancho, alto de la corona
		var x: float = q[0]
		var w: float = q[1]
		var top: float = q[2]
		body += "M%.1f 130V%.1fH%.1fV%.1fH%.1fV%.1fH%.1fV%.1fH%.1fV%.1fH%.1fV%.1fH%.1fV130Z" % [x - w * 0.5, top + 44, x - w * 0.38, top + 20, x - w * 0.24, top, x + w * 0.10, top + 7, x + w * 0.24, top + 26, x + w * 0.40, top + 52, x + w * 0.5]
		body += "M%.1f %.1fv-16h1.600v16z" % [x - w * 0.10, top + 1]
		fins += "M%.1f %.1fV120M%.1f %.1fV120M%.1f %.1fV120" % [x - w * 0.12, top + 5, x + w * 0.02, top + 12, x + w * 0.24, top + 32]
		for i in 5:
			dots += "M%.1f %.1fh2v2.600h-2z" % [x + (i % 3 - 1) * w * 0.22 - 1.0, top + 24 + i * 11]
	s += '<path fill="url(#faint)" d="%s"/><path stroke="%s" stroke-width="1.300" opacity=".35" d="%s"/><path fill="%s" opacity="%.2f" d="%s"/>' % [body, _p.day, fins, _mix(_p.day, "#fff6e0", 0.6), 0.45 if _dark else 0.85, dots]
	# Puente lejano, entre las dos paredes.
	s += '<path fill="none" stroke="url(#stackd)" stroke-width="3" d="M-60 62H62M-52 78Q0 46 54 78"/><path fill="none" stroke="url(#stackd)" stroke-width="1.400" d="M-40 63V71M-26 63V66M-12 63V64M14 63V64M28 63V66M42 63V71M-60 57H62"/>'
	# Viviendas: cada caja se apoya en la de abajo o en la pared, y ninguna repite tamaño ni tejado.
	var lit := ["", ""]
	for row: Array in [["stackd", [[-104, 30, 34, 100, 0], [-74, 48, 22, 80, 1], [-56, 66, 20, 64, 2], [84, 26, 34, 104, 1], [62, 52, 24, 78, 0], [44, 72, 20, 58, 2]]],
			["stackn", [[-112, 62, 30, 70, 1], [-86, 76, 24, 54, 0], [-64, 92, 22, 40, 2], [92, 66, 28, 66, 0], [68, 82, 24, 50, 1], [50, 96, 20, 36, 2]]]]:
		var shape := ""
		for b: Array in row[1]: # x izquierda, y del alero, ancho, alto, tejado
			var x: float = b[0]
			var y: float = b[1]
			var w: float = b[2]
			var r: float = x + w
			shape += "M%.1f %.1fV%.1fH%.1fV%.1fZ" % [x, y + b[3], y, r, y + b[3]]
			match int(b[4]):
				0: shape += "M%.1f %.1fL%.1f %.1fL%.1f %.1fV%.1fH%.1fZ" % [x - 3, y + 1, x + w * 0.2, y - 8, r + 3, y - 3, y + 1, x] # a un agua
				1: shape += "M%.1f %.1fL%.1f %.1fH%.1fL%.1f %.1fZM%.1f %.1fv-15h4v15z" % [x - 3, y + 1, x + 3, y - 6, r - 3, r + 3, y + 1, x + w * 0.62, y - 4] # mansarda con chimenea
				2: shape += "M%.1f %.1fQ%.1f %.1f %.1f %.1fZM%.1f %.1fh%.1fv3h-%.1fz" % [x - 2, y + 1, x + w * 0.5, y - 11, r + 2, y + 1, x - 5, y + 17, w + 10, w + 10] # bóveda de chapa y balcón
			for i in int(b[3] / 15.0):
				for k in 2:
					if (int(x) + i * 3 + k * 5) % 4 != 0:
						lit[(i + k + int(w)) % 2] += "M%.1f %.1fv-4a2 2 0 0 1 4 0v4z" % [x + w * (0.20 + 0.42 * k), y + 11 + i * 14]
		s += '<path fill="url(#%s)" d="%s"/>' % [row[0], shape]
		if row[0] == "stackd":
			s += '<path fill="%s" opacity=".22" d="M-120 40H120V130H-120Z"/>' % _mix(air, _p.day, 0.5)
	s += '<path fill="%s" opacity="%.2f" d="%s"/><path fill="%s" opacity="%.2f" d="%s"/>' % [_p.win[0], 0.55 if _dark else 0.95, lit[0], _p.win[1], 0.30 if _dark else 0.75, lit[1]]
	# Puente cercano: arco forjado con barandilla y tres faroles que cuelgan de él.
	var iron: String = _p.planes[2][0]
	s += '<path fill="none" stroke="%s" stroke-width="3.400" d="M-46 92H54"/><path fill="none" stroke="%s" stroke-width="1.800" d="M-46 106Q4 84 54 106M-46 85H54M-36 85V101M-22 85V97M-8 85V95M8 85V95M22 85V96M38 85V100"/>' % [iron, iron]
	for x: float in [-24.0, 4.0, 32.0]:
		s += '<path stroke="%s" stroke-width="1.200" d="M%.0f 93v7"/>' % [iron, x] + _halo(x, 102, 11, 11, _p.brew if x == 4.0 else _p.noodle, 0.75) + '<circle cx="%.0f" cy="102" r="2.200" fill="#fff3c8"/>' % x
	return s + "</g>"


## Lo que flanquea la grieta: una batería de chimeneas de cobre y una torre de hierro con reloj de presión.
func _giants() -> String:
	var face := _mix(_p.planes[1][0], _p.planes[2][0], 0.45)
	var foot := _mix(_p.planes[1][1], _p.planes[2][1], 0.35)
	var pipe := _mix(_p.copper, face, 0.45)
	var green := _mix(_p.patina, face, 0.30)
	var s := '<defs>' + _ramp("giant", -40, 180, face, foot) + _ramp("stack", -20, 170, pipe, foot) + '</defs><g transform="translate(%.0f 0)">' % _ave
	# Chimeneas como tubos de órgano, con collares, cardenillo y codos que entran en la nave de abajo.
	for q: Array in [[-184, 24, -30], [-156, 30, 12], [-122, 26, -60], [-94, 20, 30]]:
		var x: float = q[0]
		var w: float = q[1]
		var top: float = q[2]
		s += '<g stroke="%s" stroke-width="1.300"><path fill="url(#stack)" d="M%.1f 215V%.1fh%.1fV215Z"/>' % [K, x - w * 0.5, top, w]
		s += '<path stroke="none" fill="#fff" opacity=".13" d="M%.1f 200V%.1fh%.1fV200Z"/><path stroke="none" fill="#0d0614" opacity=".30" d="M%.1f 214V%.1fh%.1fV214Z"/>' % [x - w * 0.34, top + 2, w * 0.16, x + w * 0.18, top + 1, w * 0.30]
		s += '<path fill="%s" d="M%.1f %.1fh%.1fl-3 9h-%.1fz"/>' % [green, x - w * 0.66, top - 4, w * 1.32, w * 1.32 - 6]
		var y := top + 38.0
		while y < 150.0:
			s += '<path fill="%s" d="M%.1f %.1fh%.1fv6h-%.1fz"/><path stroke="none" fill="%s" opacity=".55" d="M%.1f %.1fv13l3 -5l3 9l3 -12l3 6v-11z"/>' % [green, x - w * 0.6, y, w * 1.2, w * 1.2, _p.patina, x - w * 0.5 + 1, y + 6]
			y += 47.0
		s += "</g>"
	s += '<g stroke="%s" stroke-width="1.300"><path fill="url(#giant)" d="M-204 215V112Q-204 100 -192 100H-84Q-74 100 -74 112V215Z"/></g>' % K
	for i in 4: # Ventanas de arco de la nave, encendidas por el horno.
		s += '<path fill="%s" opacity="%.2f" stroke="%s" stroke-width="1.200" d="M%d 134V119a8 8 0 0 1 16 0V134Z"/>' % [_p.noodle, 0.35 if _dark and i % 2 else 0.95, K, -194 + i * 29]
	# Torre de hierro forjado: patas curvas, cruces y farol; el reloj mira a la avenida.
	s += '<g stroke="%s" stroke-width="1.300"><path fill="url(#giant)" d="M58 215Q84 120 84 22H158Q158 120 190 215Z"/></g><path fill="none" stroke="%s" stroke-width="2.200" d="M84 66H158M81 92L160 126M161 92L78 126M88 28L155 62M155 28L87 62M77 130H166"/>' % [K, green]
	s += '<path fill="%s" stroke="%s" stroke-width="1.300" d="M76 22H166L154 8Q121 -20 88 8Z"/><path fill="none" stroke="%s" stroke-width="2.400" d="M121 -8V-34"/>' % [green, K, K]
	s += _halo(121, 46, 40, 40, _p.day, 0.55) + '<circle cx="121" cy="46" r="21" fill="%s" stroke="%s" stroke-width="1.500"/><circle cx="121" cy="46" r="16.500" fill="%s" stroke="%s" stroke-width="1.200"/><path fill="none" stroke="%s" stroke-width="1.800" d="M121 46L113 37M110 54A14 14 0 0 1 132 38"/><circle cx="121" cy="46" r="2.200" fill="%s"/>' % [_p.wall[3], K, _mix(_p.day, "#fff6e0", 0.3), K, K, K]
	return s + "</g>"


## La torre donde se proyecta el anuncio: cara lisa y oscura entre dos costillas de luz.
func _holo_tower() -> String:
	var x: float = _at.clinic + 97.0
	var s := '<path fill="%s" stroke="%s" stroke-width="1.5" d="M%.0f 210V-120H%.0fV210Z"/><path fill="#100818" opacity=".72" d="M%.0f 150V-120H%.0fV150Z"/>' % [_p.planes[2][0], K, x - 102, x + 102, x - 88, x + 88]
	for y in range(-96, 150, 12):
		s += '<path stroke="%s" stroke-width=".8" opacity=".13" d="M%.0f %dH%.0f"/>' % [_p.holo, x - 88, y, x + 88]
	for side in [-1, 1]:
		s += _r(x + side * 95 - 7, -120, 14, 330, _p.wall[0], 'stroke="%s" stroke-width="1.3"' % K)
		for y in range(-104, 130, 26):
			s += _tube("M%.0f %dv13" % [x + side * 95, y], _p.holo, 1.7)
	return s + _halo(x, 66, 135, 105, _p.holo, 0.30)


## Avenida que se aleja: paredes en fuga con rótulos, resplandor al fondo y gente con paraguas.
func _avenue() -> String:
	var s := '<g transform="translate(%.0f 0)">' % _ave
	var far_wall := _mix(_p.planes[0][1], _p.sky[3], 0.45)
	s += '<defs>' + _ramp("gorge", 60, 172, far_wall, _mix(_p.sky[3], "#fff0c0", 0.55), 0.0, 1.0) + '</defs><path fill="url(#gorge)" d="M-46 60H46V172H-46Z"/>'
	s += '<path fill="%s" opacity=".55" d="M-34 172V104H-22V94H-15V116H-9V172ZM8 172V122H15V100H24V110H34V172Z"/><path fill="#fff3cf" opacity=".7" d="M-29 112h3v4h-3zM-20 104h2v4h-2zM-28 126h9v2h-9zM18 110h2v5h-2zM18 124h9v2h-9zM26 134h3v4h-3z"/>' % far_wall
	s += _halo(0, 164, 60, 52, "#fff0c8", 0.85)
	s += '<path fill="%s" d="M-150 210V34L-104 48V58L-66 70V82L-30 92V172L-112 210Z"/><path fill="%s" d="M150 210V52L112 60V74L62 84V92L30 98V172L112 210Z"/>' % [_p.planes[2][0], _p.planes[2][1]]
	s += '<path fill="none" stroke="#0d0614" stroke-width="1.4" opacity=".5" d="M-104 58V206M-66 82V190M-46 88V181M62 92V188M88 80V198M-112 120L-30 132M-112 160L-30 154M30 132L112 122M30 154L112 162"/>'
	var paint := [_p.sign, _p.noodle, _p.shop, _p.clinic]
	var holes := ["", ""]
	for i in 54:
		var side := -1.0 if i % 2 else 1.0
		var deep := rng.randf()
		var wx := side * lerpf(106, 36, deep)
		var wy := lerpf(rng.randf_range(58, 178), rng.randf_range(98, 160), deep)
		var big := lerpf(5.5, 2.2, deep)
		var shown := rng.randf() < (0.3 if _dark else 0.8)
		if shown:
			holes[i % 3 % 2] += "M%.1f %.1fh%.1fv%.1fh-%.1fz" % [wx, wy, big, big * 1.2, big]
	s += '<path fill="%s" opacity=".85" d="%s"/><path fill="%s" opacity=".7" d="%s"/>' % [_p.win[0], holes[0], _p.win[1], holes[1]]
	for q: Array in [[-98, 92, 20, 34, 0], [-72, 128, 14, 26, 1], [-50, 106, 9, 26, 2], [-40, 142, 7, 12, 0], [40, 104, 8, 30, 3], [56, 126, 13, 26, 0], [78, 98, 20, 24, 1], [84, 134, 22, 24, 2]]:
		var c: String = paint[q[4]]
		var tilt := 0.12 * signf(q[0])
		var dead: bool = _dark and int(q[4]) % 2 == 1
		s += '<g transform="matrix(1 %.2f 0 1 %d %d)">%s</g>' % [-tilt, q[0], q[1], ("" if dead else _halo(q[2] * 0.5, q[3] * 0.5, q[2] * 1.3, q[3] * 0.9, c, 0.5)) + _r(0, 0, q[2], q[3], _mix(c, "#1a0c22", 0.9 if dead else 0.15)) + '<path stroke="#1a0c22" stroke-width="%.1f" fill="none" opacity=".75" d="M%.1f 4h%.1fM%.1f %.1fh%.1fM%.1f %.1fv%.1f"/>' % [q[2] * 0.12, q[2] * 0.2, q[2] * 0.6, q[2] * 0.2, q[3] * 0.5, q[2] * 0.6, q[2] * 0.5, q[3] * 0.62, q[3] * 0.25]]
	s += '<path fill="%s" d="M-30 171H30L116 212H-116Z"/><path fill="%s" opacity=".55" d="M-15 171H15L34 212H-34Z"/>' % [_mix(_p.floor[0], _p.avenue, 0.22), _mix(_p.avenue, "#fff0c0", 0.4)]
	for i in 7:
		s += '<path stroke="#fff0d0" stroke-width="1.3" opacity=".5" d="M%.0f %dh%.0f"/>' % [rng.randf_range(-24, 4), 175 + i * 5, rng.randf_range(10, 28)]
	for m: Array in [[-13, 176, 0.42], [9, 178, 0.48], [-34, 187, 0.66], [30, 190, 0.74], [-6, 184, 0.6], [62, 200, 0.95]]:
		s += _g(m[0], m[1], _walker(paint[(int(m[1]) + 1) % 4], not _dark), m[2])
	return s + "</g>"


## Peatón de espaldas en silueta; con lluvia lleva paraguas translúcido.
static func _walker(color: String, wet: bool) -> String:
	var s := '<path fill="#1c0f26" d="M-5 0L-6 -15Q-7 -27 0 -28Q7 -27 6 -15L5 0H1L0 -11L-1 0Z"/><circle cy="-32" r="4.6" fill="#1c0f26"/><path fill="none" stroke="%s" stroke-width="1.3" d="M-6 -15Q-7 -27 0 -28"/>' % color
	if wet:
		s += '<path fill="%s" opacity=".55" d="M-16 -34Q-12 -48 0 -48Q12 -48 16 -34Q8 -38 0 -34Q-8 -38 -16 -34Z"/><path fill="none" stroke="%s" stroke-width="1.2" d="M-16 -34Q-12 -48 0 -48Q12 -48 16 -34M0 -34V-20"/>' % [color, _mix(color, "#ffffff", 0.4)]
	return s


func _viaduct() -> String:
	var s := '<g stroke="%s" stroke-width="1.6" stroke-linejoin="round">' % K
	for i in 8:
		var x := _ave - 720.0 + i * 206.0
		s += '<path fill="%s" d="M%.0f 212V150L%.0f 128H%.0fL%.0f 150V212Z"/><path stroke="none" fill="#0d0614" opacity=".35" d="M%.0f 211V150L%.0f 129H%.0fL%.0f 150V211Z"/>' % [_p.wall[1], x - 9, x - 27, x + 27, x + 9, x + 2, x + 8, x + 26, x + 8]
	s += '<path fill="%s" d="M-210 %.0fH1362V122L1352 130H-200L-210 122Z"/><path stroke="none" fill="%s" d="M-200 %.0fH1352V%.0fH-200Z"/>' % [_p.wall[1], TRACK, _p.wall[3], TRACK + 0.8, TRACK + 3]
	s += "</g>"
	var ribs := ""
	for i in 40:
		ribs += "M%.0f 129l-4 -8" % (-190 + i * 40)
	return s + _tube("M-200 118.500H1352", _p.sign, 1.1) + '<path stroke="%s" stroke-width="2" opacity=".8" d="%s"/>' % [_p.avenue, ribs]


# ================================================================ fachadas

func land_svg() -> String:
	var s := "<defs>" + _ramp("wa", -300, 0, _p.wall[0], _p.wall[1]) + _ramp("wb", -200, 0, _mix(_p.wall[0], _p.wall[1], 0.4), _mix(_p.wall[1], _p.wall[2], 0.45))
	for id: String in ["noodle", "clinic", "shop", "pods", "end"]:
		var c: String = _p[id]
		var off: bool = _dark and id in ["shop", "pods", "end"]
		s += _ramp("in_" + id, -72, -4, _mix(c, "#fff2c8", 0.42) if not off else _mix(c, "#1a0f22", 0.72), _mix(c, "#5a1f40", 0.45) if not off else _mix(c, "#1a0f22", 0.9))
	s += _ramp("street", 200, 596, _p.floor[0], _p.floor[1]) + "</defs>"
	s += '<g stroke-linejoin="round" stroke-linecap="round">'
	s += _hive(_at.hive1, 195, 0) + _hive(_at.hive2, 170, 1)
	s += _g(_at.end, BASE, _mod_end()) + _g(_at.pods, BASE, _mod_pods()) + _g(_at.noodle, BASE, _mod_noodle())
	s += _g(_at.shop, BASE, _mod_shop()) + _g(_at.corner, BASE, _mod_corner()) + _g(_at.clinic, BASE, _mod_clinic())
	s += _cables() + "</g>"
	return s + _street() + _edge()


## Cuerpo de edificio: frente, canto en sombra, cornisa, juntas y filo de luz del vecino.
func _block(w: float, h: float, side: float, rim: String, fill := "wa") -> String:
	var s := '<path fill="url(#%s)" stroke="%s" stroke-width="2" d="M0 0V%.0fH%.0fV0Z"/><path fill="#0d0614" opacity=".42" d="M%.0f 0V%.0fH%.0fV0Z"/>' % [fill, K, -h, w, w - side, -h + 1, w - 1]
	s += '<path fill="%s" stroke="%s" stroke-width="2" d="M-4 %.0fH%.0fv9H-4Z"/>' % [_p.wall[2], K, -h - 5, w + 4]
	var seams := ""
	var y := -h + 34.0
	while y < -84.0:
		seams += "M2 %.0fH%.0f" % [y, w - side]
		y += 37.0
	return s + '<path stroke="#0d0614" stroke-width="1.6" opacity=".45" d="%s"/><path fill="none" stroke="%s" stroke-width="1.7" opacity=".75" d="M1.500 -80V%.0f"/><path stroke="%s" stroke-width="1.4" opacity=".8" d="M-2 %.0fH%.0f"/>' % [seams, rim, -h + 6, rim, -h - 3.5, w * 0.8]


## Bastidor atornillado a la pared que sujeta un neón, con su cable al cuadro.
func _rack(x0: float, x1: float, y0: float, y1: float) -> String:
	return '<path fill="none" stroke="%s" stroke-width="1.600" d="M%.0f %.0fV%.0fM%.0f %.0fV%.0fM%.0f %.0fH%.0fM%.0f %.0fH%.0f"/>' % [_p.wall[3], x0, y0, y1, x1, y0, y1, x0 - 6, y0 + 7, x1 + 6, x0 - 6, y1 - 7, x1 + 6]


func _ac(x: float, y: float, k := 1.0) -> String:
	# Extractor: aro de latón, aspas curvas y un tubo corto que entra en la pared.
	return _g(x, y, '<path stroke="%s" stroke-width="8" d="M12 8H25"/><path stroke="%s" stroke-width="5" d="M12 8H24"/><circle cx="11" cy="8" r="10.500" fill="%s" stroke="%s" stroke-width="1.800"/><circle cx="11" cy="8" r="7" fill="%s" stroke="%s" stroke-width="1.300"/><path fill="%s" d="M11 8Q7 3 11 1.500Q14 4 11 8Q17 5 17.500 9Q15 12 11 8Q14 14 10 14.500Q7 12 11 8Q5 11 4.500 7Q7 4 11 8Z"/><path fill="none" stroke="#ffe2b0" stroke-opacity=".6" stroke-width="1.200" d="M3 4Q6 -.500 11 -.800"/>' % [K, _p.copper, _p.wall[3], K, _p.wall[0], K, _p.wall[2]], k)


## Ventanal con alguien dentro. `who`: 0 vacío, 1 persona, 2 dos personas, 3 planta y persiana.
func _pane(x: float, y: float, w: float, h: float, color: String, who: int, on := true) -> String:
	var glass := _mix(color, "#ffe9c0", 0.35) if on else _mix(color, "#1c1026", 0.88)
	var arc := h * 0.42 # Arco rebajado con marco de latón.
	var frame := "M%.1f %.1fV%.1fQ%.1f %.1f %.1f %.1fQ%.1f %.1f %.1f %.1fV%.1fZ" % [x, y + h, y + arc * 0.55, x + w * 0.10, y - arc * 0.35, x + w * 0.5, y - arc * 0.35, x + w * 0.90, y - arc * 0.35, x + w, y + arc * 0.55, y + h]
	var s := (_halo(x + w * 0.5, y + h * 0.5, w * 0.9, h, color, 0.28) if on else "") + '<path fill="none" stroke="%s" stroke-width="6.500" d="%s"/><path fill="%s" stroke="%s" stroke-width="3.600" d="%s"/>' % [K, frame, glass, _p.wall[3], frame]
	var ink := _mix(color, "#26102c", 0.78)
	match who if on else 0:
		1: s += '<path fill="%s" d="M%.1f %.1fv-7q0 -6 5 -7a5 5 0 1 1 6 0q5 1 5 7v7z"/>' % [ink, x + w * 0.45, y + h - 1]
		2: s += '<path fill="%s" d="M%.1f %.1fv-6q0 -5 4 -6a4.500 4.500 0 1 1 6 0q4 1 4 6v6zm%.1f 0v-9q0 -5 4 -6a4.500 4.500 0 1 1 6 0q4 1 4 6v9z"/>' % [ink, x + 3, y + h - 1, w * 0.45]
		3: s += '<path fill="%s" opacity=".8" d="M%.1f %.1fh%.1fv%.1fh-%.1fz"/><path fill="none" stroke="%s" stroke-width="1.6" d="M%.1f %.1fv-6m0 0q-7 -1 -7 -7m7 7q7 -1 7 -8"/>' % [ink, x + 1, y + 1, w - 2, h * 0.34, w - 2, ink, x + w * 0.6, y + h - 1]
	return s + '<path fill="none" stroke="%s" stroke-width="1.5" d="M%.1f %.1fv%.1fM%.1f %.1fh%.1f"/><path fill="%s" stroke="%s" stroke-width="1.4" d="M%.1f %.1fh%.1fv4h-%.1fz"/>' % [K, x + w * 0.36, y, h, x, y + h * 0.36, w, _p.wall[2], K, x - 2, y + h, w + 4, w + 4]


## Balcón técnico: plataforma, barandilla y trastos.
func _balcony(x: float, y: float, w: float, rim: String) -> String:
	var bars := ""
	for i in int(w / 6.0) + 1:
		bars += "M%.1f %.1fv-12" % [x + i * 6.0, y]
	return '<path stroke="%s" stroke-width="1.4" d="%s"/><path fill="none" stroke="%s" stroke-width="2.6" d="M%.1f %.1fv-13h%.1fv13"/><path fill="none" stroke="%s" stroke-width="1" d="M%.1f %.1fh%.1f"/><path fill="%s" stroke="%s" stroke-width="1.6" d="M%.1f %.1fh%.1fv5h-%.1fz"/><path fill="#0d0614" opacity=".35" d="M%.1f %.1fh%.1fv7h-%.1fz"/>' % [
			_p.wall[3], bars, K, x, y, w, rim, x + 1, y - 13.6, w - 2, _p.wall[2], K, x - 2, y, w + 4, w + 4, x + 2, y + 6, w - 4, w - 4]


## Bajante con abrazaderas, de `y0` a `y1`, con codos que entran en la pared.
func _pipe(x: float, y0: float, y1: float, w: float, rim: String, into := 1) -> String:
	var d := "M%.1f %.1fh%dV%.1fh%d" % [x + 9 * into, y0, -9 * into, y1, 9 * into]
	var s := '<g fill="none" stroke-linecap="butt" stroke-linejoin="round"><path stroke="%s" stroke-width="%.1f" d="%s"/><path stroke="%s" stroke-width="%.1f" d="%s"/><path stroke="#0d0614" stroke-opacity=".28" stroke-width="%.1f" d="M%.1f %.1fV%.1f"/><path stroke="%s" stroke-width="1.2" opacity=".85" d="M%.1f %.1fV%.1f"/></g>' % [K, w + 3, d, _mix(_p.copper, _p.wall[1], 0.22), w, d, w * 0.34, x + w * 0.32, y0 + 4, y1 - 4, _mix(rim, "#ffd9a0", 0.4), x - w * 0.28, y0 + 4, y1 - 4]
	var y := y0 + 18
	while y < y1 - 8: # Brida de latón y el cardenillo que chorrea de ella.
		s += '<path fill="%s" opacity=".85" d="M%.1f %.1fh%.1fv%.1fl-%.1f -4l-%.1f 9l-%.1f -6z"/>' % [_p.patina, x - w * 0.5, y + 3, w, 7.0, w * 0.3, w * 0.35, w * 0.35]
		s += _r(x - w * 0.5 - 2, y, w + 4, 4, _p.wall[3], 'stroke="%s" stroke-width="1.2"' % K)
		y += 34
	return s


## Edificio colmena de los extremos: balcones apilados, conductos y un garaje cerrado.
func _hive(x: float, w: float, kind: int) -> String:
	var rim: String = _p.noodle if kind == 0 else _p.end
	var s := _block(w, 330, 20, rim)
	for r in 6:
		var y := -302.0 + r * 40
		var shift := 10.0 + (r * 37 + kind * 20) % 34
		s += _pane(shift, y, 34, 22, _p.win[(r + kind) % 2], (r + kind) % 4, not _dark or r % 3 == 0)
		s += _pane(shift + 62, y + 3, 26, 18, _p.win[(r * 2) % 3], (r + 2) % 4, not _dark and r % 3 != 1)
		if r % 2 == kind:
			s += _balcony(shift - 4, y + 24, 44, rim)
		else:
			s += _ac(shift + 60, y + 24, 0.8)
	s += _pipe(w - 34, -290, -20, 9, rim) + _pipe(w - 50, -210, -30, 6, rim)
	s += _r(14, -56, 100, 56, _p.wall[0], 'stroke="%s" stroke-width="2.4"' % K)
	for i in 8:
		s += '<path stroke="%s" stroke-width="2" opacity=".6" d="M17 %dH111"/>' % [_p.wall[2], -51 + i * 7]
	s += _tube(GLYPHS[4 + kind], rim, 2.6, false).replace('d="', 'transform="translate(62 -27) scale(1.7)" d="')
	return _g(x, BASE, s + _tube("M10 -64H118", rim, 1.8, not _dark))


## Bar de fideos empotrado: marquesina de chapa plegada, cocina a la vista, barra y taburetes.
func _mod_noodle() -> String:
	var c: String = _p.noodle
	var s := '<path fill="none" stroke="%s" stroke-width="2" d="M34 -200v-30m-7 8h14m-11 7h8"/>' % K + _g(112, -200, '<path fill="%s" stroke="%s" stroke-width="2" d="M-19 0V-22Q0 -30 19 -22V0Z"/><path fill="#0d0614" opacity=".35" d="M6 -26Q14 -25 18 -22V0H6Z"/><path stroke="%s" stroke-width="1.4" d="M-19 -9H19M-19 -16H19"/>' % [_p.wall[2], K, K])
	s += _block(175, 195, 22, _p.sign)
	s += _pane(12, -184, 48, 30, _p.win[0], 2) + _pane(94, -180, 38, 24, _p.win[1], 1, not _dark) + _balcony(88, -154, 50, _p.win[1])
	s += _ac(14, -147) + _pane(104, -132, 30, 22, _p.win[0], 3, not _dark) + _ac(108, -106, 0.8)
	s += '<path fill="none" stroke="%s" stroke-width="3.4" d="M26 -128Q30 -100 14 -90V-80M60 -128Q56 -104 20 -92V-80"/><path fill="none" stroke="%s" stroke-width="1.2" d="M26 -128Q30 -100 14 -90V-80"/>' % [K, _p.wall[3]]
	s += _pipe(161, -186, -10, 10, c, -1)
	# Icono de neón: cuenco humeante con palillos.
	s += _rack(52, 82, -128, -92) + _halo(66, -104, 46, 36, c, 0.42) + _tube("M44 -108H90Q88 -88 74 -85H60Q46 -88 44 -108Z", c, 2.4) + _tube("M56 -114q-5 -6 0 -11t0 -9M68 -114q-5 -6 0 -11t0 -9", _p.sign, 2.0) + _tube("M78 -112L96 -132M84 -112L101 -127", _mix(c, "#ffe08a", 0.5), 1.8)
	# Interior.
	s += _r(6, -70, 148, 70, K) + _r(9, -67, 142, 54, "url(#in_noodle)")
	s += '<path fill="#5a1f33" opacity=".55" d="M9 -67H151V-58H9Z"/><path fill="#7a2f33" d="M14 -53H62V-50H14ZM104 -53H148V-50H104Z"/>'
	for i in 7:
		s += _r(16 + i * 6.4 + (48 if i > 3 else 0) * 1.5, -61, 4.4, 8, ["#a83a4a", "#5f7a3a", "#ffe0a0", "#7a3a5a"][i % 4], 'stroke="#4a1a2a" stroke-width=".9"')
	s += '<path stroke="%s" stroke-width="1.500" d="M52 -67V-46M116 -67V-46"/><path fill="#ffd9a0" stroke="%s" stroke-width="1.500" d="M46 -40L49 -47H55L58 -40ZM110 -40L113 -47H119L122 -40Z"/>' % [K, K]
	s += _g(84, -23, _cook(c), 1.0)
	for x in [26.0, 118.0]:
		s += _g(x, -24, '<path fill="#8a3040" stroke="%s" stroke-width="1.6" d="M-10 -9H10Q9 0 4 1H-4Q-9 0 -10 -9Z"/><path stroke="#ffe9b0" stroke-width="2" d="M-7 -10q3 -4 6 0t7 -1"/>' % K)
	s += _r(2, -25, 156, 25, _p.wall[1], 'stroke="%s" stroke-width="2"' % K) + _r(0, -28, 160, 6, _p.wall[3], 'stroke="%s" stroke-width="1.8"' % K) + '<path stroke="#ffe0b0" stroke-width="1.3" opacity=".8" d="M3 -26.500H150"/>'
	s += _tube("M6 -18H154", c, 1.6) + '<path stroke="#0d0614" stroke-width="1.6" opacity=".5" d="M40 -15V-2M80 -15V-2M120 -15V-2"/>'
	for i in 4:
		s += _g(24 + i * 37, 2, '<path stroke="%s" stroke-width="4.5" d="M0 0V-12M-6 0H6"/><path stroke="%s" stroke-width="1.8" d="M0 -1V-12M-5 0H5"/>' % [K, _p.wall[3]] + _r(-9, -16, 18, 5, _mix(c, "#5a2040", 0.35), 'rx="2.500" stroke="%s" stroke-width="1.6"' % K))
	s += _g(24, -13, _patron(_p.shop if not _dark else _p.sign)) + _g(135, -13, _patron(_p.sign if not _dark else _p.clinic), 0.94)
	return s + _canopy(-6, 166, -70, c)


## Marquesina de chapa plegada con tira LED por debajo y tirantes a la fachada.
func _canopy(x0: float, x1: float, y: float, color: String) -> String:
	var s := '<path stroke="%s" stroke-width="2.6" d="M%.0f %.0fl10 -22M%.0f %.0fl-10 -22"/>' % [K, x0 + 6, y - 6, x1 - 6, y - 6]
	s += '<path fill="%s" stroke="%s" stroke-width="2" d="M%.0f %.0fH%.0fL%.0f %.0fH%.0fZ"/>' % [_p.wall[2], K, x0 + 9, y - 15, x1 - 9, x1 + 2, y - 2, x0 - 2]
	var folds := ""
	var dark := ""
	var n := int((x1 - x0) / 11.0)
	for i in n:
		var a := lerpf(x0 + 9, x1 - 9, float(i) / n)
		var b := lerpf(x0 - 2, x1 + 2, float(i) / n)
		dark += "M%.1f %.1fL%.1f %.1fh%.1fL%.1f %.1fZ" % [a, y - 14, b, y - 2, (x1 - x0) / n * 0.5, a + (x1 - x0 - 18) / n * 0.5, y - 14]
		folds += "M%.1f %.1fL%.1f %.1f" % [a, y - 14, b, y - 3]
	s += '<path fill="#0d0614" opacity=".28" d="%s"/><path stroke="%s" stroke-width="1" opacity=".7" d="%s"/>' % [dark, _p.wall[3], folds]
	s += _r(x0 - 3, y - 3, x1 - x0 + 6, 6, _p.wall[1], 'stroke="%s" stroke-width="1.8"' % K)
	return s + _tube("M%.0f %.1fH%.0f" % [x0 + 3, y + 4.5, x1 - 3], color, 2.0)


## Cocinero con visera de datos y brazo mecánico.
static func _cook(c: String) -> String:
	return '<g stroke="%s" stroke-width="1.6"><path fill="#4a2f52" d="M-14 0Q-14 -15 -4 -16H4Q14 -15 14 0Z"/><path fill="#e8d8c8" d="M-6 -15H6L5 0H-5Z"/><path fill="#d08a68" d="M-8 -27Q-8 -36 0 -36T8 -27Q8 -17 0 -17T-8 -27Z"/><path fill="#26142e" d="M-9 -28Q-10 -39 0 -39T9 -28L6 -32H-6Z"/><path fill="%s" d="M-9 -29H9V-24Q5 -22 0 -24Q-5 -22 -9 -24Z"/><path fill="none" stroke="#fff" stroke-width="1.1" d="M-6 -27H-2"/><path fill="none" d="M-2 -19.500H3"/><path fill="none" stroke="#b9a3bd" stroke-width="3.4" d="M12 -9L20 -14L18 -23"/><path fill="none" stroke-width="1.2" d="M18 -23l-3 -4m3 4l4 -3"/></g>' % [K, c]


## Cliente de espaldas con chubasquero de ribete luminoso.
static func _patron(c: String) -> String:
	return '<path fill="#2d1b38" stroke="%s" stroke-width="1.8" d="M-12 2L-11 -13Q-9 -23 0 -23Q9 -23 11 -13L12 2Q0 5 -12 2Z"/><path fill="#3f2a4c" stroke="%s" stroke-width="1.6" d="M-8 -22Q-10 -37 0 -38Q10 -37 8 -22Q0 -17 -8 -22Z"/><path fill="none" stroke="%s" stroke-width="1.7" d="M-8 -22Q-10 -37 0 -38Q10 -37 8 -22M-11 -1Q0 2 11 -1"/><path stroke="%s" stroke-width="1.2" opacity=".7" d="M0 -18V-2"/>' % [K, K, c, c]


## Clínica de implantes: cápsula baja de cantos redondos. En el tejado, el proyector del anuncio.
func _mod_clinic() -> String:
	var c: String = _p.clinic
	var holo: String = _p.holo
	# Tejado: haz, proyector, placas y extractor.
	var s := '<defs><linearGradient id="beam" x2="0" y2="1"><stop stop-color="%s" stop-opacity="0"/><stop offset="1" stop-color="%s" stop-opacity=".42"/></linearGradient></defs><path fill="url(#beam)" d="M78 -92L4 -205H190L116 -92Z"/>' % [holo, holo]
	s += _g(30, -77, '<path stroke="%s" stroke-width="3" d="M-14 0L-6 -16M16 0L12 -16"/><path fill="#3a2a48" stroke="%s" stroke-width="1.8" d="M-24 -4L-12 -22H24L14 -4Z"/><path stroke="%s" stroke-width="1" opacity=".8" d="M-18 -13H19M-12 -4L-1 -22M1 -4L12 -22"/>' % [K, K, _p.wall[3]])
	s += _g(164, -77, _r(-15, -16, 30, 16, _p.wall[2], 'stroke="%s" stroke-width="1.8"' % K) + '<path fill="%s" stroke="%s" stroke-width="1.6" d="M-11 -16V-24H11V-16Z"/><path stroke="%s" stroke-width="1.3" d="M-10 -20H10M-11 -11H11M-11 -7H11M-11 -3H11"/><path fill="none" stroke="%s" stroke-width="1.8" d="M20 0v-34m-5 6h10m-8 6h6"/>' % [_p.wall[3], K, _p.wall[0], K])
	s += _g(97, -77, '<path fill="%s" stroke="%s" stroke-width="2" d="M-32 0L-24 -9H24L32 0Z"/><path fill="%s" stroke="%s" stroke-width="1.8" d="M-20 -9L-15 -15H15L20 -9Z"/>' % [_p.wall[2], K, _p.wall[1], K] + _halo(0, -15, 34, 13, holo, 0.8) + '<ellipse cy="-15" rx="15" ry="3.600" fill="%s"/>' % _mix(holo, "#ffffff", 0.65) + '<path stroke="%s" stroke-width="1.6" d="M-22 -4H-16M16 -4H22"/>' % holo)
	s += '<path fill="%s" stroke="%s" stroke-width="2.4" d="M0 0V-62Q0 -78 16 -78H179Q195 -78 195 -62V0Z"/><path fill="#0d0614" opacity=".30" d="M172 -76Q193 -76 193 -60V0H172Z"/><path fill="none" stroke="%s" stroke-width="1.6" opacity=".9" d="M2.500 -20V-60Q3 -75.500 18 -75.500H150"/>' % [_p.wall[2], K, _mix(c, "#ffffff", 0.35)]
	s += _tube("M12 -70H182", c, 1.8)
	s += _halo(66, -36, 84, 46, c, 0.35) + _r(9, -64, 116, 54, K, 'rx="13"') + _r(12, -61, 110, 48, "url(#in_clinic)", 'rx="10"')
	var ink := _mix(c, "#1a1026", 0.82)
	# Vitrina: brazo robótico que presenta una mano, ojos de repuesto y camilla con paciente.
	s += '<path fill="none" stroke="%s" stroke-width="7" d="M40 -60V-50L56 -42L49 -31"/><path fill="none" stroke="#e8dcea" stroke-width="3.600" d="M40 -60V-50L56 -42L49 -31"/><g fill="%s" stroke="%s" stroke-width="1.5"><circle cx="40" cy="-50" r="4"/><circle cx="56" cy="-42" r="3.600"/></g>' % [K, _p.noodle if not _dark else _p.shop, K]
	s += '<path fill="#d8c8dc" stroke="%s" stroke-width="1.6" d="M43 -31H55L56 -22L52 -14L50 -21L48 -13L46 -21L43 -14L41 -22Z"/><path stroke="%s" stroke-width="1.4" d="M45 -27H53"/>' % [K, c]
	s += '<circle cx="19" cy="-22" r="5" fill="#fff4ea" stroke="%s" stroke-width="1.500"/><circle cx="19.500" cy="-22" r="2.200" fill="%s"/>' % [K, _p.sign]
	s += '<circle cx="31" cy="-21" r="4" fill="#fff4ea" stroke="%s" stroke-width="1.500"/><circle cx="31.500" cy="-21" r="1.800" fill="%s"/>' % [K, _p.guide]
	s += '<path fill="%s" d="M13 -16H36V-13H13Z"/><path fill="%s" stroke="%s" stroke-width="1.6" d="M70 -18L78 -34L84 -32L84 -22H116V-15H72Z"/>' % [ink, ink, K]
	s += '<path fill="#4a2f52" stroke="%s" stroke-width="1.5" d="M85 -22V-29H112V-22Z"/><circle cx="83" cy="-37" r="6.500" fill="#d08a68" stroke="%s" stroke-width="1.5"/><path fill="%s" stroke="%s" stroke-width="1.2" d="M77 -41H88V-37H77Z"/><path fill="none" stroke="%s" stroke-width="1.3" d="M98 -58V-46H90l-4 4"/>' % [K, K, _p.sign if not _dark else _p.noodle, K, ink]
	s += '<path fill="#fff" opacity=".30" d="M20 -60H36L20 -26H13V-46ZM42 -60H47L28 -20H23Z"/><path stroke="%s" stroke-width="2" d="M66 -61V-13"/>' % K
	# Puerta corredera y rótulo: ojo con circuito.
	s += _r(134, -48, 46, 48, K, 'rx="6"') + _r(137, -45, 40, 45, _mix(c, "#1a1026", 0.55), 'rx="4"') + '<path stroke="%s" stroke-width="2" d="M157 -45V0"/><path stroke="%s" stroke-width="1.600" opacity=".8" d="M142 -8L152 -38M163 -8L172 -34"/>' % [K, _mix(c, "#ffffff", 0.5)]
	s += _tube("M133 -2V-44Q133 -50 140 -50H174Q181 -50 181 -44V-2", c, 1.5)
	return s + _halo(157, -60, 30, 14, c, 0.5) + _tube("M143 -60Q157 -69 171 -60Q157 -51 143 -60Z", c, 1.6) + _tube("M157 -61v2M171 -60h7M143 -60h-7", _p.sign, 1.8)


## Edificio de la esquina: escalera de incendios, persiana pintada y la ventana del vecino gruñón.
func _mod_corner() -> String:
	var rim: String = _p.sign
	var s := '<path fill="none" stroke="%s" stroke-width="2" d="M88 -152v-26m-8 6h16"/>' % K + _g(34, -154, '<path stroke="%s" stroke-width="2.4" d="M-10 0V-10M10 0V-10"/><path fill="%s" stroke="%s" stroke-width="1.8" d="M-17 -10Q-14 -28 4 -28L16 -12Z"/><path stroke="%s" stroke-width="1.6" d="M0 -20L-10 -34"/>' % [K, _p.wall[3], K, K])
	s += _block(118, 149, 16, rim, "wb")
	s += _pane(12, -138, 30, 20, _p.win[1], 1, not _dark)
	# Escalera de incendios: dos rellanos y un tramo final hasta la acera.
	s += _balcony(8, -108, 42, rim) + _balcony(8, -74, 42, rim)
	for z: Array in [[12, -74, 44, -108], [46, 0, 14, -74]]:
		var rungs := ""
		for i in 9:
			var q := Vector2(z[0], z[1]).lerp(Vector2(z[2], z[3]), (i + 0.5) / 9.0)
			rungs += "M%.1f %.1fh7" % [q.x - 3, q.y]
		s += '<path stroke="%s" stroke-width="3" d="M%d %dL%d %dM%d %dL%d %d"/><path stroke="%s" stroke-width="1.5" d="%s"/>' % [K, z[0] - 4, z[1], z[2] - 4, z[3], z[0] + 4, z[1], z[2] + 4, z[3], _p.wall[3], rungs]
	# Nicho de ladrillo de hierro con el tanque de la alquimista: sus tubos entran en las dos paredes y en la acera.
	s += '<path fill="%s" stroke="%s" stroke-width="2.200" d="M52 0V-70Q52 -84 66 -84H92Q106 -84 106 -70V0Z"/>' % [_mix(_p.brew, "#0d1418", 0.86), K]
	s += _halo(77, -36, 46, 52, _p.brew, 0.55)
	return s + _g(54.5, -81, _vat(), 0.54)


## Tanque alquímico (dibujo de Antigravity). El verde del original se lleva al color que tenga el brebaje en esta ronda.
func _vat() -> String:
	var s := VAT
	var hue := Color(_p.brew).h
	for green: String in ["8aff5c", "3bd46d", "1d8052", "dcff6e", "7df553", "28b85c", "125e42", "cfff6b", "baff73", "dfff7d", "75e356", "a8ff6e", "dcff9c", "c7ff7d", "9cf56e", "b4ff78", "8ff569", "99ff6b"]:
		var c := Color(green)
		s = s.replace("#" + green, "#" + Color.from_hsv(hue, c.s, c.v).to_html(false))
	return s


## Taller de drones: portón abierto, cajonera, mecánica con careta, lona tensada y placas en la azotea.
func _mod_shop() -> String:
	var c: String = _p.shop
	var on := not _dark
	var s := ""
	for i in 3: # Placas solares.
		s += _g(24 + i * 42, -126, '<path stroke="%s" stroke-width="2.600" d="M-8 0V-10M12 0V-14"/><path fill="#3a2a48" stroke="%s" stroke-width="1.8" d="M-17 -2L-8 -20H24L16 -2Z"/><path fill="none" stroke="%s" stroke-width="1" d="M-13 -11H20M-6 -2L3 -20M5 -2L14 -20"/><path stroke="%s" stroke-width="1.300" d="M-8 -20H23"/>' % [K, K, _p.wall[3], _p.avenue], 0.95)
	s += _g(160, -126, '<path fill="none" stroke="%s" stroke-width="2.4" d="M0 0V-52M-9 -44H9M-7 -36H7M-5 -28H5"/>' % K + _halo(0, -53, 9, 9, "#ff5a5a", 0.8) + '<circle cy="-53" r="1.800" fill="#ffd0b0"/>')
	s += _block(185, 121, 20, _p.avenue, "wb")
	s += _ac(76, -112, 0.95) + _ac(78, -92, 0.8) + _pipe(172, -112, -8, 8, _p.pods, -1)
	# Icono de neón: dron de cuatro rotores.
	s += _rack(130, 146, -110, -80) + _halo(138, -94, 38, 26, c, 0.40 if on else 0.0) + _tube("M128 -96H148L144 -84H132ZM128 -96L118 -104M148 -96L158 -104", c, 2.2, on) + _tube("M109 -105H127M149 -105H167", _p.sign, 2.0, on)
	s += _r(6, -66, 142, 66, K) + _r(9, -58, 136, 58, "url(#in_shop)")
	for i in 3:
		s += _r(8, -66 + i * 4, 138, 4, _p.wall[2], 'stroke="%s" stroke-width="1.1"' % K)
	# Cajonera de repuestos al fondo.
	for r in 4:
		for q in 7:
			var hue: String = [_p.noodle, _p.wall[3], _p.sign, _p.wall[2], _p.clinic][(r * 3 + q * 2) % 5]
			s += _r(82 + q * 8.6, -51 + r * 8, 7.4, 6.6, _mix(hue, "#2a1734", 0.35 if on else 0.8), 'stroke="%s" stroke-width="1"' % K) + '<path stroke="#ffe9c0" stroke-width="1" opacity="%.1f" d="M%.1f %.1fh2.500"/>' % [0.8 if on else 0.2, 84.4 + q * 8.6, -47.5 + r * 8]
	# Drones colgados y banco con uno abierto.
	for x in [22.0, 62.0]:
		s += _g(x, -44, '<path stroke="%s" stroke-width="1.4" d="M0 -12V-3"/><path fill="%s" stroke="%s" stroke-width="1.500" d="M-7 -4H7L4 3H-4Z"/><path stroke="%s" stroke-width="2" d="M-13 -6H-5M5 -6H13"/><circle cy="0" r="1.500" fill="%s"/>' % [K, _p.wall[3], K, K, _p.sign])
	s += _g(44, -17, _welder(c, on), 0.9)
	s += _r(14, -19, 74, 5, _p.wall[3], 'stroke="%s" stroke-width="1.700"' % K) + _r(18, -14, 5, 14, _p.wall[1], 'stroke="%s" stroke-width="1.300"' % K) + _r(80, -14, 5, 14, _p.wall[1], 'stroke="%s" stroke-width="1.300"' % K) + _r(30, -13, 40, 13, _p.wall[0], 'stroke="%s" stroke-width="1.400"' % K)
	s += _g(70, -20, '<path fill="%s" stroke="%s" stroke-width="1.500" d="M-10 0L-7 -7H7L10 0Z"/><path stroke="%s" stroke-width="1.800" d="M-15 -9H-5M5 -9H15"/><path fill="none" stroke="%s" stroke-width="1.200" d="M0 -7q3 -6 8 -5"/>' % [_p.wall[2], K, K, _p.noodle])
	s += _g(118, 0, _r(-16, -16, 32, 16, _mix(_p.noodle, "#3a1c3a", 0.45), 'stroke="%s" stroke-width="1.700"' % K) + '<path stroke="%s" stroke-width="1.300" d="M-16 -8H16M-6 -16V0"/>' % K + _r(-10, -28, 22, 12, _mix(_p.clinic, "#3a1c3a", 0.55), 'stroke="%s" stroke-width="1.700"' % K))
	# Lona translúcida tensada con cables.
	s += '<path fill="%s" opacity=".50" stroke="none" d="M2 -82Q40 -73 78 -79T152 -82L164 -59Q120 -69 82 -62T-12 -58Z"/><path fill="none" stroke="%s" stroke-width="1.800" d="M2 -82Q40 -73 78 -79T152 -82L164 -59Q120 -69 82 -62T-12 -58Z"/><path stroke="%s" stroke-width="1.200" opacity=".7" d="M40 -77L30 -60M78 -79L82 -62M116 -81L124 -65"/>' % [_mix(_p.sign, _p.avenue, 0.35), K, K]
	s += '<path stroke="%s" stroke-width="1.500" d="M-12 -58V0M164 -59L178 -74M2 -82L10 -98M152 -82L160 -98"/>' % K + _tube("M-10 -56.500Q42 -54 82 -60.500T162 -57.500", c, 1.7, on)
	return s


## Mecánica con careta de soldar y mono con ribetes.
static func _welder(c: String, on: bool) -> String:
	return '<g stroke="%s" stroke-width="1.600"><path fill="#5a3550" d="M-13 0Q-13 -15 -4 -16H4Q13 -15 13 0Z"/><path fill="none" stroke="%s" d="M-8 -13L-6 0M8 -13L6 0"/><path fill="#7a2f4a" d="M-10 -26Q-15 -36 -4 -39Q10 -41 10 -27L12 -16L6 -18H-6Z"/><path fill="#a893ae" d="M-8 -33Q0 -37 8 -33L7 -21Q0 -14 -7 -21Z"/><path fill="%s" d="M-5 -30H5V-25H-5Z"/><path fill="none" stroke-width="4.500" d="M11 -9L20 -6"/><path fill="none" stroke="#d08a68" stroke-width="2.200" d="M11 -9L20 -6"/></g>' % [K, c, "#fff3b0" if on else c]


## Hotel cápsula: exoesqueleto con módulos de ventana redonda que se pierden por arriba.
func _mod_pods() -> String:
	var c: String = _p.pods
	var s := _block(160, 330, 14, c)
	for r in 8:
		for q in 3 if r else 2:
			var x := 10.0 + q * 44 + (8 if r % 2 else 0)
			var y := -96.0 - r * 33
			var on := (r * 5 + q * 3 + int(_flip)) % 7 < 4 if not _dark else (r + q * 3) % 8 == 0
			var tint: String = [_p.win[0], c, _p.win[0]][(r + q) % 3]
			s += '<path fill="%s" stroke="%s" stroke-width="1.800" d="M%.0f %.0fh32q5 0 5 5v17q0 5 -5 5h-32q-5 0 -5 -5v-17q0 -5 5 -5z"/><path stroke="%s" stroke-width="1.200" opacity=".8" d="M%.0f %.0fh28"/>' % [_p.wall[2], K, x, y, _p.wall[3], x + 2, y + 2]
			s += _r(x + 4, y + 5, 24, 17, _mix(tint, "#ffe9c0", 0.3) if on else _mix(c, "#170c20", 0.9), 'rx="7.500" stroke="%s" stroke-width="1.800"' % K)
			if on:
				var ink := _mix(tint, "#26102c", 0.76)
				match (r + q * 2) % 3:
					0: s += '<path fill="%s" d="M%.1f %.1fh20v-3q-2 -4 -9 -4h-4a4 4 0 1 0 -7 4z"/>' % [ink, x + 6, y + 21]
					1: s += '<path fill="%s" d="M%.1f %.1fv-4q0 -4 4 -5a4 4 0 1 1 5 0q4 1 4 5v4z"/>' % [ink, x + 10, y + 21]
					2: s += '<path fill="%s" opacity=".8" d="M%.1f %.1fh20v6h-20z"/>' % [ink, x + 6, y + 6]
	s += '<path stroke="%s" stroke-width="5" d="M146 -330V-70"/><path stroke="%s" stroke-width="2" d="M146 -330V-70"/>' % [K, _p.wall[3]]
	# Recepción: puerta ovalada, luna de neón y robot conserje tras el cristal.
	s += _r(-4, -70, 168, 7, _p.wall[2], 'stroke="%s" stroke-width="1.800"' % K) + _tube("M2 -60.500H154", c, 1.8, not _dark)
	s += _r(16, -54, 78, 46, K, 'rx="8"') + _r(19, -51, 72, 40, "url(#in_pods)", 'rx="6"')
	s += _g(48, -12, '<g stroke="%s" stroke-width="1.600"><path fill="%s" d="M-13 0Q-13 -13 0 -13T13 0Z"/><rect x="-11" y="-30" width="22" height="16" rx="6" fill="#d8c8dc"/><rect x="-8" y="-26" width="16" height="7" rx="3" fill="#26142e"/><path stroke="%s" stroke-width="2" d="M-4 -23V-22M4 -23V-22"/><path d="M0 -30V-35"/></g><circle cy="-36" r="2" fill="%s"/>' % [K, _p.wall[3], _p.shop, _p.noodle])
	s += '<path fill="%s" d="M66 -11V-32H84V-11Z"/><path fill="#fff" opacity=".25" d="M24 -50H38L24 -20H19V-40Z"/>' % _mix(c, "#26102c", 0.7)
	s += _r(104, -52, 40, 52, K, 'rx="19"') + _r(107, -49, 34, 49, _mix(c, "#1c1026", 0.5 if not _dark else 0.85), 'rx="16"') + '<path stroke="%s" stroke-width="1.800" d="M124 -48V0"/>' % K
	s += _r(104, -98, 30, 27, _p.wall[0], 'rx="5" stroke="%s" stroke-width="1.800"' % K) # Luna en su caja.
	return s + _halo(119, -85, 28, 24, _p.noodle, 0.0 if _dark else 0.4) + _tube("M122 -93A8.500 8.500 0 1 0 126 -79A11 11 0 0 1 122 -93Z", _p.noodle, 2.0, not _dark)


## Edificio del extremo: pantalla publicitaria con marco, balcones con ropa y local enrejado.
func _mod_end() -> String:
	var c: String = _p.end
	var on := not _dark
	var s := _block(145, 185, 18, c, "wb")
	# Pantalla: un ojo mecánico que vigila la calle, en un marco sujeto a la fachada.
	s += '<path stroke="%s" stroke-width="5" d="M30 -120V-112M108 -120V-112M30 -180V-188M108 -180V-188"/><path fill="none" stroke="%s" stroke-width="2" d="M120 -140Q130 -136 130 -124V-112"/>' % [K, K]
	s += _g(69, -149, (_halo(0, 0, 84, 50, c, 0.4) if on else "") + _r(-50, -31, 100, 60, _p.wall[2], 'rx="4" stroke="%s" stroke-width="2.200"' % K) + _r(-46, -27, 92, 52, _mix(c, "#1a0c22", 0.75), 'rx="2"') + '<path stroke="%s" stroke-width=".8" opacity="%.2f" d="M-45 -21H45M-45 -15H45M-45 -9H45M-45 9H45M-45 15H45M-45 21H45"/>' % [c, 0.5 if on else 0.1] + _tube("M-36 0Q0 -30 36 0Q0 30 -36 0Z", c, 2.4, on) + _tube("M-9 0A9 9 0 1 0 9 0A9 9 0 1 0 -9 0M0 -3V3", _p.clinic, 2.4, on))
	s += _pane(12, -108, 42, 20, _p.win[1], 2, on) + _balcony(8, -84, 50, c)
	s += _pane(80, -110, 36, 20, _p.win[0], 3) + _balcony(76, -86, 44, _p.win[0])
	# Ropa tendida entre los dos balcones.
	s += '<path fill="none" stroke="%s" stroke-width="1.300" d="M58 -97Q67 -92 76 -99"/><path fill="%s" stroke="%s" stroke-width="1.200" d="M62 -95L71 -95L70 -84L63 -84Z"/>' % [K, _p.clinic, K]
	s += _pipe(134, -176, -10, 9, c, -1)
	s += _r(10, -62, 84, 62, K) + _r(13, -56, 78, 44, "url(#in_end)")
	s += '<path fill="%s" d="M20 -12v-14q0 -7 6 -8a6 6 0 1 1 8 0q6 1 6 8v14zM52 -12v-10q0 -7 6 -8a6 6 0 1 1 8 0q6 1 6 8v10z"/>' % _mix(c, "#26102c", 0.82)
	for i in 8:
		s += '<path stroke="%s" stroke-width="1.800" d="M%d -56V-12"/>' % [K, 18 + i * 10]
	s += _r(10, -12, 84, 12, _p.wall[1], 'stroke="%s" stroke-width="1.800"' % K) + _r(100, -46, 26, 46, _p.wall[0], 'stroke="%s" stroke-width="2"' % K) + '<path stroke="%s" stroke-width="1.600" d="M105 -38H121M105 -30H121"/><circle cx="121" cy="-20" r="1.800" fill="%s"/>' % [_p.wall[3], _p.shop]
	return s + _canopy(4, 100, -60, c if on else _mix(c, "#2a1a33", 0.7))


## Haces de cables: cruzan la avenida y unen fachadas, siempre de caja a caja.
func _cables() -> String:
	var s := ""
	var a: float = _at.corner + (0.0 if _flip else 118.0)
	var b: float = _at.shop + (185.0 if _flip else 0.0)
	for q: Array in [[Vector2(a, 70), Vector2(b, 96), 22.0, 2.2], [Vector2(a, 76), Vector2(b, 101), 30.0, 1.4], [Vector2(_at.noodle + (0.0 if _flip else 175.0), 118), Vector2(_at.clinic + (195.0 if _flip else 0.0), 140), 8.0, 1.8]]:
		var mid: Vector2 = (q[0] + q[1]) * 0.5 + Vector2(0, q[2])
		s += '<path fill="none" stroke="%s" stroke-width="%.1f" d="M%.1f %.1fQ%.1f %.1f %.1f %.1f"/>' % [K, q[3], q[0].x, q[0].y, mid.x, mid.y, q[1].x, q[1].y]
		for e: Vector2 in [q[0], q[1]]:
			s += _r(e.x - 4, e.y - 4, 8, 8, _p.wall[3], 'stroke="%s" stroke-width="1.400"' % K)
	return s


# ================================================================ calle

## Trozo de calle entre dos distancias al eje.
func _lane(u0: float, u1: float, y0: float, y1: float) -> String:
	var a := _road(u0, y0)
	var b := _road(u1, y0)
	var c := _road(u1, y1)
	var d := _road(u0, y1)
	return "M%.1f %.1fL%.1f %.1fL%.1f %.1fL%.1f %.1fZ" % [a.x, a.y, b.x, b.y, c.x, c.y, d.x, d.y]


## Pintura tumbada en la calle, con la fuga y el escorzo de ese punto.
func _decal(u: float, y: float, k: float, body: String) -> String:
	var p := _road(u, y)
	var s := (y + 142.0) / 716.0 * k
	return '<g transform="matrix(%.3f 0 %.3f %.3f %.1f %.1f)">%s</g>' % [s, u / 716.0 * k * 0.5, s * 0.5, p.x, p.y, body]


## Charco: un cuerpo muy plano con brazos que se escurren hacia los lados. Contorno suave y nunca un óvalo limpio.
func _blob(x: float, y: float, rx: float, ry: float) -> String:
	var pts: Array[Vector2] = []
	for i in 14:
		var a := TAU * i / 14.0
		var reach := 1.0 if i % 2 else rng.randf_range(0.34, 0.72)
		pts.append(Vector2(x + cos(a) * rx * reach * rng.randf_range(0.72, 1.18) + sin(a * 2.0) * rx * 0.12, y + sin(a) * ry * lerpf(1.0, reach, 0.7) * rng.randf_range(0.7, 1.2)))
	var from := (pts[13] + pts[0]) * 0.5
	var d := "M%.1f %.1f" % [from.x, from.y]
	for i in 14:
		var to := (pts[i] + pts[(i + 1) % 14]) * 0.5
		d += "Q%.1f %.1f %.1f %.1f" % [pts[i].x, pts[i].y, to.x, to.y]
	return d + "Z"


## Reflejo de una luz: columna vertical rota en trazos horizontales que se separan y se apagan al acercarse.
func _ripple(x: float, w: float, color: String, y0: float, y1: float, power: float) -> String:
	var s := ""
	var y := y0
	while y < y1:
		var k := (y - y0) / (y1 - y0)
		var fade := power * pow(1.0 - k, 1.3)
		var d := ""
		for i in 2:
			var span := w * rng.randf_range(0.22, 0.62) * (1.0 - k * 0.25)
			d += "M%.1f %.1fh%.1f" % [x + rng.randf_range(-0.5, 0.5) * (w - span) - span * 0.5, y + rng.randf_range(-0.8, 0.8), span]
		s += '<path stroke="%s" stroke-width="%.1f" stroke-opacity="%.2f" d="%s"/>' % [color, 1.6 + 2.2 * k, fade, d]
		if k < 0.55:
			s += '<path stroke="%s" stroke-width="%.1f" stroke-opacity="%.2f" d="M%.1f %.1fh%.1f"/>' % [_mix(color, "#fff4dc", 0.6), 1.0 + k, fade * 0.9, x - w * 0.12 + rng.randf_range(-6, 6), y, w * 0.24]
		y += 3.4 + 4.5 * k
	return s


func _street() -> String:
	var wet := 0.62 if _dark else 1.0
	var cold := "#13262b"
	var s := '<defs><linearGradient id="sides" x2="1" y2="0"><stop stop-color="%s" stop-opacity=".36"/><stop offset=".30" stop-color="%s" stop-opacity=".04"/><stop offset=".70" stop-color="%s" stop-opacity=".04"/><stop offset="1" stop-color="%s" stop-opacity=".36"/></linearGradient>' % [cold, cold, cold, cold]
	s += _ramp("warm", 203, 330, _p.glow, _p.glow, 0.30, 0.0) + '</defs><path fill="url(#street)" d="M-210 203H1362V600H-210Z"/>'
	s += '<g stroke-linecap="round" stroke-linejoin="round" fill="none">'
	# Plaza de hierro: chapas roblonadas alrededor de un engranaje de latón gastado por miles de botas.
	s += '<path fill="#2b2f3a" fill-opacity=".16" d="%s"/>' % _lane(-285, 285, 203, 600)
	s += _plates() + _medallion() + _wear()
	s += '<path fill="url(#warm)" d="M-210 203H1362V330H-210Z"/><path fill="url(#sides)" d="M-210 203H1362V600H-210Z"/>'
	s += _guides() + _markings()
	# Agua: primero la columna tenue de cada luz y encima los charcos, que la devuelven nítida.
	s += '<defs><clipPath id="ground"><path d="M-210 213H1362V592H-210Z"/></clipPath></defs><g clip-path="url(#ground)">'
	var columns := ""
	for l: Array in _lights:
		s += _halo(l[0], 214, l[1] * 0.62, 230, l[2], 0.50 * l[3] * wet)
		s += _ripple(l[0], l[1], l[2], 214, 318, 0.42 * l[3] * wet)
		columns += _ripple(l[0], l[1] * 1.15, l[2], 212, 352, 0.95 * l[3])
	return s + _puddles(columns, wet) + "</g>" + _kerb() + "</g>"


## Acera de placas metálicas: juntas en fuga a distancias desiguales y cortes al tresbolillo, con bisel.
func _plates() -> String:
	var dark := ""
	var light := ""
	var faces := ["", ""]
	var tread := ""
	var rivets := ""
	var us := [0.0, 285.0, 408.0, 610.0, 742.0, 1010.0, 1320.0, 1700.0]
	for side in [-1, 1]:
		for i in us.size() - 1:
			var u0: float = us[i] * side
			var u1: float = us[i + 1] * side
			if i > 0:
				var a := _road(u0, 203)
				var b := _road(u0, 600)
				dark += "M%.1f %.1fL%.1f %.1f" % [a.x, a.y, b.x, b.y]
				light += "M%.1f %.1fL%.1f %.1f" % [a.x + 1.4, a.y, b.x + 2.0, b.y]
			var y := 203.0
			var step := rng.randf_range(26, 60)
			while y < 600.0:
				var y2 := minf(y + step, 600.0)
				step = step * rng.randf_range(1.15, 1.7) if step < 120 else rng.randf_range(70, 120)
				if y2 < 598.0:
					var a := _road(u0, y2)
					var b := _road(u1, y2)
					dark += "M%.1f %.1fH%.1f" % [a.x, y2, b.x]
					light += "M%.1f %.1fH%.1f" % [a.x, y2 + 1.5, b.x]
					var k := (y2 + 142.0) / 716.0
					for q in int(absf(u1 - u0) / 38.0): # Roblones de la solapa, pequeños y casi del color de la chapa.
						rivets += "M%.1f %.1fv.1" % [a.x + (b.x - a.x) * (q + 0.5) / floorf(absf(u1 - u0) / 38.0), y2 - 5.0 * k]
				var pick := rng.randf()
				if pick < 0.42:
					faces[int(pick < 0.2)] += _lane(u0, u1, y, y2)
				elif pick < 0.62: # Chapa estriada: marcas cortas alternas.
					for q in 26:
						var p := _road(lerpf(u0, u1, rng.randf_range(0.08, 0.92)), rng.randf_range(y + 4, maxf(y2 - 4, y + 5)))
						var k := (p.y + 142.0) / 716.0 * 7.0
						tread += "M%.1f %.1fl%.1f %.1f" % [p.x, p.y, k, k * 0.28 * (1 if q % 2 else -1)]
				y = y2
	return '<path fill="#fff" fill-opacity=".050" d="%s"/><path fill="#1c1a26" fill-opacity=".08" d="%s"/><path stroke="#1c1a26" stroke-width="2" stroke-opacity=".26" d="%s"/><path stroke="#f0e6d4" stroke-width="1.100" stroke-opacity=".17" d="%s"/><path stroke="#f0e6d4" stroke-width="1.500" stroke-opacity=".12" d="%s"/><path stroke="#1c1a26" stroke-width="3.400" stroke-opacity=".20" d="%s"/><path stroke="#f0dcb8" stroke-width="1.500" stroke-opacity=".28" d="%s"/>' % [faces[0], faces[1], dark, light, tread, rivets, rivets]


## Punto del suelo a `r` del centro del engranaje: es un círculo de verdad visto en perspectiva, no un óvalo.
func _dial(r: float, a: float) -> Vector2:
	var z := 1.34 - r * sin(a) / 1200.0
	return Vector2(_ave + r * cos(a) / z, 716.0 / z - 142.0)


func _ring(r: float, teeth := 0) -> String:
	var d := ""
	var steps := teeth * 8 if teeth else 64
	for i in steps:
		var rr := r
		if teeth: # Diente trapezoidal: sube, corona, baja y valle.
			rr += [0.0, 0.0, 0.0, 0.0, 27.0, 28.0, 28.0, 27.0][i % 8]
		var p := _dial(rr, TAU * i / steps)
		d += ("L" if i else "M") + "%.1f %.1f" % [p.x, p.y]
	return d + "Z"


## Engranaje de latón incrustado en el centro de la plaza, con nervios curvos y un ojo de cristal por el que se ve
## correr el líquido. Muy gastado: hay tramos de latón perdidos y óxido, y casi no contrasta con la chapa.
func _medallion() -> String:
	var brass: String = _mix(_p.wall[3], "#ffdf9a", 0.35)
	var s := '<path fill="%s" stroke="#1c1a26" stroke-width="2.600" stroke-opacity=".34" d="%s"/><path fill="%s" fill-opacity=".20" fill-rule="evenodd" d="%s%s"/>' % [_mix(_mix(_p.floor[0], _p.floor[1], 0.5), "#1c1a26", 0.13), _ring(318, 22), brass, _ring(314, 22), _ring(262)]
	s += '<path stroke="%s" stroke-width="1.600" stroke-opacity=".42" d="%s"/><path stroke="#1c1a26" stroke-width="1.800" stroke-opacity=".28" d="%s%s"/><path stroke="%s" stroke-width="2.600" stroke-opacity=".30" d="%s"/>' % [brass, _ring(313, 22), _ring(262), _ring(232), brass, _ring(247)]
	var ribs := ""
	var leaves := ""
	for i in 8:
		var a := TAU * i / 8.0 + 0.2
		for side in [-1.0, 1.0]:
			for t in 13:
				var k := t / 12.0
				var p := _dial(lerpf(92, 230, k), a + side * (0.30 * sin(k * PI) + 0.05))
				ribs += ("L" if t else "M") + "%.1f %.1f" % [p.x, p.y]
		var tip := _dial(214, a)
		var root := _dial(128, a)
		var l := _dial(168, a - 0.13)
		var r := _dial(168, a + 0.13)
		leaves += "M%.1f %.1fQ%.1f %.1f %.1f %.1fQ%.1f %.1f %.1f %.1fZ" % [root.x, root.y, l.x, l.y, tip.x, tip.y, r.x, r.y, root.x, root.y]
	s += '<path stroke="#1c1a26" stroke-width="5" stroke-opacity=".16" d="%s"/><path stroke="%s" stroke-width="2.600" stroke-opacity=".34" d="%s"/><path fill="%s" fill-opacity=".15" stroke="#1c1a26" stroke-width="1.300" stroke-opacity=".22" d="%s"/>' % [ribs, brass, ribs, brass, leaves]
	var hub := _dial(0, 0)
	s += _halo(hub.x, hub.y, 120, 52, _p.brew, 0.20)
	s += '<path fill="%s" fill-opacity=".22" stroke="#1c1a26" stroke-width="2.200" stroke-opacity=".34" d="%s"/><path fill="%s" fill-opacity=".26" d="%s"/><path stroke="%s" stroke-width="1.800" stroke-opacity=".5" d="%s"/>' % [brass, _ring(88), _p.brew, _ring(62), brass, _ring(66)]
	var bars := ""
	for i in 3: # Reja del ojo.
		var a := _dial(62, PI * i / 3.0 + 0.3)
		var b := _dial(62, PI * i / 3.0 + 0.3 + PI)
		bars += "M%.1f %.1fL%.1f %.1f" % [a.x, a.y, b.x, b.y]
	s += '<path stroke="#1c1a26" stroke-width="3" stroke-opacity=".30" d="%s"/>' % bars
	for i in 9: # Pisadas y óxido se comen el dibujo a trozos.
		var p := _dial(rng.randf_range(120, 310), rng.randf() * TAU)
		s += '<path fill="%s" fill-opacity="%.2f" d="%s"/>' % [_mix(_p.floor[0], _p.floor[1], 0.6) if i % 3 else _p.copper, 0.50 if i % 3 else 0.12, _blob(p.x, p.y, rng.randf_range(24, 52), rng.randf_range(7, 13))]
	return s


## Desgaste: arañazos de arrastrar cajas, cardenillo en las juntas y arenilla.
func _wear() -> String:
	var s := ""
	var scratch := ""
	for i in 14:
		var p := _road(rng.randf_range(-700, 700), rng.randf_range(250, 560))
		var k := (p.y + 142.0) / 716.0
		var run := rng.randf_range(24, 60) * k
		scratch += "M%.1f %.1fl%.1f %.1fm%.1f %.1fl%.1f %.1f" % [p.x, p.y, run, -run * 0.16, -run * 0.7, run * 0.2, run * 0.6, -run * 0.10]
	s += '<path stroke="#f0e6d4" stroke-width="1.300" stroke-opacity=".20" d="%s"/>' % scratch
	for i in 10:
		var p := _road(rng.randf_range(300, 900) * (1 if i % 2 else -1), rng.randf_range(250, 580))
		s += '<path fill="%s" fill-opacity=".13" d="%s"/>' % [_p.patina if i % 3 else _p.copper, _blob(p.x, p.y, rng.randf_range(40, 80), rng.randf_range(8, 15))]
	var grit := ["", ""]
	for i in 150:
		var p := _road(rng.randf_range(-280, 280), 214.0 + 380.0 * pow(rng.randf(), 0.8))
		grit[i % 2] += "M%.1f %.1fh%.1f" % [p.x, p.y, (p.y + 142.0) / 716.0 * rng.randf_range(2, 6)]
	return s + '<path stroke="#f3dcef" stroke-width="1.300" stroke-opacity=".16" d="%s"/><path stroke="#1c0f26" stroke-width="1.500" stroke-opacity=".17" d="%s"/>' % grit


## Desagüe con rejilla a un lado de la calzada y guías de luz embutidas al otro.
func _guides() -> String:
	var side := 1.0 if _flip else -1.0
	var s := '<path fill="#1c0f26" fill-opacity=".34" d="%s"/>' % _lane(side * 395, side * 413, 203, 600)
	var slots := ""
	var y := 206.0
	while y < 598.0:
		var k := (y + 142.0) / 716.0
		slots += _lane(side * 398, side * 410, y, y + 4.6 * k)
		y += 11.0 * k
	s += '<path fill="%s" fill-opacity=".30" d="%s"/>' % [_mix(_p.guide, "#7a6a84", 0.45), slots]
	s += '<defs><linearGradient id="led" gradientUnits="userSpaceOnUse" x1="0" y1="212" x2="0" y2="594"><stop stop-color="%s" stop-opacity=".9"/><stop offset=".20" stop-color="%s" stop-opacity=".26"/><stop offset=".82" stop-color="%s" stop-opacity=".18"/><stop offset="1" stop-color="%s" stop-opacity=".75"/></linearGradient></defs>' % [_p.led, _p.led, _p.led, _p.led]
	for u: float in [-side * 402.0]:
		for w: Array in [[5.0, 0.22], [2.2, 0.35], [0.8, 1.0]]:
			s += '<path fill="url(#led)" fill-opacity="%.2f" d="%s"/>' % [w[1], _lane(u - w[0], u + w[0], 212, 594)]
	return s


## Reja en el suelo con el canal de líquido corriendo por debajo: marco de hierro, luz y barrotes en fuga.
func _grate(u0: float, u1: float, y0: float, y1: float, power: float) -> String:
	var mid := (_road(u0, y0) + _road(u1, y1)) * 0.5
	var k := (y1 + 142.0) / 716.0
	var s := _halo(mid.x, mid.y, (u1 - u0) * k * 0.62, (y1 - y0) * 1.7 + 10, _p.brew, 0.42 * power)
	s += '<path fill="%s" fill-opacity=".85" stroke="#1c1a26" stroke-width="%.1f" stroke-opacity=".7" d="%s"/>' % [_mix(_p.brew, "#14302a", 1.0 - 0.72 * power), 2.0 + 2.0 * k, _lane(u0, u1, y0, y1)]
	s += '<path fill="%s" fill-opacity="%.2f" d="%s"/>' % [_mix(_p.brew, "#ffffff", 0.4), 0.6 * power, _lane(u0 + 8, u1 - 8, lerpf(y0, y1, 0.36), lerpf(y0, y1, 0.56))]
	var bars := ""
	var u := u0 + 13.0
	while u < u1 - 6.0:
		bars += _lane(u, u + 6.5, y0, y1)
		u += 15.0
	return s + '<path fill="#262a33" fill-opacity=".92" d="%s"/><path stroke="%s" stroke-width="1.400" stroke-opacity=".7" d="M%.1f %.1fH%.1f"/>' % [bars, _mix(_p.wall[3], "#ffdf9a", 0.4), _road(u0, y0).x, y0 - 1.0, _road(u1, y0).x]


## Rejas sobre el canal junto a los dos bordes, registros con luz y glifos de taller casi borrados.
func _markings() -> String:
	var side := -1.0 if _flip else 1.0
	var s := _grate(-250, -96, 221, 235, 1.0) + _grate(-70, 252, 221, 235, 1.0) + _grate(side * 640 - 90, side * 640 + 90, 222, 234, 0.8)
	s += _grate(-560, -330, 566, 588, 0.75) + _grate(-120, 190, 566, 588, 0.75) + _grate(400, 560, 566, 588, 0.75)
	var glyph: String = GLYPHS[rng.randi() % GLYPHS.size()]
	s += _decal(side * 560, 470, 7.0, '<g stroke="#ffe3c4" stroke-opacity=".11"><path stroke-width="2.400" d="%s"/><path stroke-width="1.200" d="M-14 -13V13M14 -13V13"/></g>' % glyph)
	for m: Array in [[side * 440, 226, 0.9], [-side * 470, 250, 0.9]]:
		s += _decal(m[0], m[1], m[2], '<circle r="32" fill="%s" fill-opacity=".06"/><circle r="26" fill="#3a2744" fill-opacity=".75" stroke="#1c0f26" stroke-width="3"/><circle r="21" stroke="#b79ab5" stroke-width="1.500" stroke-opacity=".6"/><path stroke="%s" stroke-width="3.600" stroke-opacity=".85" d="M-13 -7H13M-16 0H16M-13 7H13"/>' % [_p.guide, _p.guide])
	return s


func _puddles(columns: String, wet: float) -> String:
	var spots: Array[Array] = []
	for l: Array in _lights:
		spots.append([l[0] + rng.randf_range(-24, 24), rng.randf_range(224, 236), l[1] * rng.randf_range(0.65, 0.95), rng.randf_range(7, 10), 0.46])
		spots.append([l[0] + rng.randf_range(-40, 40), rng.randf_range(262, 306), l[1] * rng.randf_range(0.7, 1.0), rng.randf_range(9, 14), 0.27])
	for i in 7: # Más cerca solo queda una película de agua, casi sin contraste.
		spots.append([-150.0 + i * 235.0 + rng.randf_range(-60, 60), rng.randf_range(350, 545), rng.randf_range(90, 170), rng.randf_range(7, 12), 0.10])
	for i in 6:
		spots.append([-130.0 + i * 280.0 + rng.randf_range(-70, 70), rng.randf_range(570, 582), rng.randf_range(90, 150), rng.randf_range(7, 10), 0.34])
	var shape := ""
	var s := ""
	for q: Array in spots:
		var d := _blob(q[0], q[1], q[2], q[3]) + _blob(q[0] + q[2] * rng.randf_range(-0.9, 0.9), q[1] + q[3] * rng.randf_range(0.7, 1.3), q[2] * 0.5, q[3] * 0.55)
		if q[4] > 0.2:
			shape += d
		s += '<path fill="%s" fill-opacity="%.2f" d="%s"/>' % ["#2b1738" if q[4] > 0.2 else "#e9cbe6", q[4] * wet, d]
		if q[4] > 0.2: # Solo brilla el borde lejano.
			s += '<path stroke="#ffe3f2" stroke-width="1.300" stroke-opacity="%.2f" d="M%.1f %.1fq%.1f %.1f %.1f %.1f"/>' % [q[4] * 0.7 * wet, q[0] - q[2] * 0.5, q[1] - q[3] * 0.82, q[2] * 0.3, -q[3] * 0.24, q[2] * 0.7, -q[3] * 0.04]
	var close := ""
	for i in 7: # El canto cercano también deja su luz en los charcos de abajo.
		close += _ripple(-150.0 + i * 235.0, 120, [_p.sign, _p.noodle, _p.shop][i % 3], 562, 596, 0.5 * wet)
	return s + '<defs><clipPath id="pools"><path d="%s"/></clipPath></defs><g clip-path="url(#pools)" opacity="%.2f">%s%s</g>' % [shape, lerpf(0.55, 1.0, wet), columns, close]


## Bordillo pegado a la fachada, con sus esquinas hacia la avenida y una rejilla que respira.
func _kerb() -> String:
	var a := _ave - 112.0
	var b := _ave + 112.0
	var s := ""
	for q: Array in [["M-210 202H%.0fQ%.0f 203 %.0f 209L%.0f 213H-210Z" % [a - 8, a + 3, a - 2, a - 10], "M-210 213H%.0f" % (a - 10)], ["M1362 202H%.0fQ%.0f 203 %.0f 209L%.0f 213H1362Z" % [b + 8, b - 3, b + 2, b + 10], "M1362 213H%.0f" % (b + 10)]]:
		s += '<path fill="%s" d="%s"/><path stroke="%s" stroke-width="3.400" d="%s"/>' % [_mix(_p.wall[3], _p.floor[0], 0.45), q[0], K, q[1]]
	var joints := ""
	for i in 40:
		var x := -196.0 + i * 39.0 + rng.randf_range(-9, 9)
		if absf(x - _ave) > 124.0:
			joints += "M%.0f 203L%.1f 212" % [x, x + (x - _ave) * 0.026]
	s += '<path stroke="%s" stroke-width="1.300" stroke-opacity=".5" d="%s"/>' % [K, joints]
	for l: Array in _lights:
		if absf(l[0] - _ave) > 10.0:
			s += '<path stroke="%s" stroke-width="1.800" stroke-opacity="%.2f" d="M%.1f 211H%.1f"/>' % [_mix(l[2], "#ffffff", 0.35), 0.85 * l[3], l[0] - l[1] * 0.62, l[0] + l[1] * 0.62]
	var vent: float = _at.corner + 24.0
	_vents = [Vector2(vent, 207), Vector2(_at.clinic + 164.0, 104), Vector2(_cat_x + (170.0 if _cat_x < 640 else -170.0), 594)]
	return s + _r(vent - 15, 204, 30, 6, "#1c0f26", 'stroke="%s" stroke-width="1.200"' % K) + '<path stroke="%s" stroke-width="1.300" d="M%.0f 205v4m5 -4v4m5 -4v4m5 -4v4m5 -4v4"/>' % [_p.wall[3], vent - 10]


# ================================================================ canto cercano

## La calle cortada: bordillo, asfalto, hormigón y la galería con tuberías, cables y tubos de luz.
func _edge() -> String:
	var s := '<g stroke-linejoin="round" stroke-linecap="round">'
	s += '<path fill="%s" d="M-210 602H1362V770H-210Z"/>' % _p.wall[0]
	s += '<path fill="#43304c" d="M-210 602H1362V611H-210Z"/><path fill="%s" d="M-210 611H1362V619H-210Z"/>' % _mix(_p.wall[3], "#43304c", 0.25)
	var grit := ""
	var drip := ""
	for i in 120:
		grit += "M%.0f %.1fh%.1f" % [rng.randf_range(-200, 1350), rng.randf_range(605, 609), rng.randf_range(1.5, 5)]
	for i in 34:
		drip += "M%.0f 612v%.0f" % [rng.randf_range(-200, 1350), rng.randf_range(3, 7)]
	s += '<path stroke="#8a6c8c" stroke-width="1.800" stroke-opacity=".6" d="%s"/><path stroke="%s" stroke-width="2.600" stroke-opacity=".5" d="%s"/>' % [grit, _p.wall[0], drip]
	s += '<path fill="#0f0716" d="M-210 619H1362V650H-210Z"/><path stroke="%s" stroke-width="2.600" d="M-210 602H1362M-210 611H1362M-210 619H1362"/>' % K
	# Tubos de luz sujetos al techo de la galería, de largos distintos.
	var colors: Array[String] = [_p.sign, _p.noodle, _p.guide]
	var x := -190.0
	var n := 0
	while x < 1340.0:
		var w := rng.randf_range(54, 170)
		var on := not _dark or n % 3 != 1
		s += _halo(x + w * 0.5, 629, w * 0.62, 24, colors[n % 3], 0.45 if on else 0.0) + '<path stroke="%s" stroke-width="3" d="M%.0f 619v9M%.0f 619v9"/>' % [_p.wall[3], x + 8, x + w - 8] + _tube("M%.0f 629H%.0f" % [x, x + w], colors[n % 3], 3.0, on)
		x += w + rng.randf_range(40, 130)
		n += 1
	# Tubería general con bridas, y codos que bajan al nivel inferior.
	s += '<g stroke-linecap="butt"><path stroke="%s" stroke-width="15" d="M-210 640H1362"/><path stroke="%s" stroke-width="10.500" d="M-210 640H1362"/><path stroke="%s" stroke-width="2.200" d="M-210 637.500H1362"/></g>' % [K, _p.wall[2], _p.wall[3]]
	x = -170.0
	while x < 1340.0:
		s += _r(x, 631, 9, 18, _p.wall[3], 'stroke="%s" stroke-width="2.400"' % K)
		x += rng.randf_range(90, 190)
	# Mazo de cables grapado al hormigón.
	var knots: Array[float] = [-210.0]
	while knots[-1] < 1360.0:
		knots.append(knots[-1] + rng.randf_range(80, 150))
	for c: Array in [[K, 11.0, 2.0], [_mix(_p.wall[3], "#2a1734", 0.25), 2.6, -1.4], [_mix(_p.sign, "#2a1734", 0.62), 2.6, 2.0], [_mix(_p.wall[3], "#2a1734", 0.6), 2.4, 5.2]]:
		var d := "M%.0f %.1f" % [knots[0], 613 + c[2]]
		for i in knots.size() - 1:
			d += "Q%.1f %.1f %.1f %.1f" % [(knots[i] + knots[i + 1]) * 0.5, 621 + c[2] * 1.25 + (i * 7) % 5, knots[i + 1], 613 + c[2]]
		s += '<path fill="none" stroke="%s" stroke-width="%.1f" d="%s"/>' % [c[0], c[1], d]
	for k in knots:
		s += _r(k - 5, 608, 10, 14, _p.wall[3], 'rx="2" stroke="%s" stroke-width="2"' % K)
	s += _under()
	# Labio de la acera: lo pisa la gata.
	s += '<path fill="%s" stroke="%s" stroke-width="3" d="M-210 591H1362V602H-210Z"/><path stroke="%s" stroke-width="2" stroke-opacity=".75" d="M-210 593.500H1362"/>' % [_p.wall[3], K, _mix(_p.sign, "#ffe6f0", 0.45)]
	var seams := ""
	var warn := ""
	x = -188.0
	while x < 1350.0:
		seams += "M%.0f 592V601" % x
		if rng.randf() < 0.28:
			for i in 5:
				warn += "M%.0f 600.500l5 -7h6l-5 7z" % (x + 8 + i * 12)
		x += rng.randf_range(74, 128)
	s += '<path stroke="%s" stroke-width="2" d="%s"/><path fill="%s" fill-opacity=".7" d="%s"/>' % [K, seams, _p.noodle, warn]
	var v := _vents[2]
	s += _r(v.x - 26, 592, 52, 9, "#1c0f26", 'stroke="%s" stroke-width="2"' % K) + '<path stroke="%s" stroke-width="2.200" d="M%.0f 594v5m9 -5v5m9 -5v5m9 -5v5m9 -5v5"/>' % [_mix(_p.guide, _p.wall[3], 0.4), v.x - 18]
	return s + "</g>"


## Nivel inferior, que solo asoma en pantallas altas: vigas, puertas de servicio y rótulos.
func _under() -> String:
	var s := '<path fill="%s" stroke="%s" stroke-width="3" d="M-210 650H1362V660H-210Z"/>' % [_p.wall[2], K]
	for i in 9:
		var x := -196.0 + i * 178.0
		s += '<path fill="%s" stroke="%s" stroke-width="3" d="M%.0f 660h18v110h-18z"/><path stroke="%s" stroke-width="2" stroke-opacity=".6" d="M%.0f 662V760"/>' % [_p.wall[2], K, x, _p.wall[3], x + 4]
		var c: String = [_p.noodle, _p.sign, _p.clinic, _p.shop][(i * 3) % 4]
		var on := not _dark or i % 3 == 0
		match i % 3:
			0: s += _pane(x + 40, 682, 56, 34, c, 2, on) + _ac(x + 116, 690, 1.3) + '<path fill="none" stroke="%s" stroke-width="4" d="M%.0f 720V740H%.0fV770"/>' % [K, x + 130, x + 104]
			1: s += _g(x + 66, 706, _panel(70, 46, 3, 1, c, on)) + '<path stroke="%s" stroke-width="3" d="M%.0f 660v22M%.0f 660v22"/>' % [K, x + 42, x + 90] + _r(x + 118, 684, 44, 90, _p.wall[1], 'stroke="%s" stroke-width="3"' % K) + _tube("M%.0f 676H%.0f" % [x + 120, x + 160], c, 2.4, on)
			2:
				s += _r(x + 34, 678, 112, 92, "#140a1b", 'stroke="%s" stroke-width="3"' % K)
				for k in 9:
					s += '<path stroke="%s" stroke-width="3" d="M%.0f %dH%.0f"/>' % [_p.wall[1], x + 38, 686 + k * 9, x + 142]
	return s


# ================================================================ lo que se mueve

func build() -> void:
	_traffic()
	_train = sprite(piece("maglev" + str(turn), Vector2(1900, 104), _train_svg(), 5.0), Vector2(-900, TRACK - 16), 740, far)
	_hologram()
	_broken_sign()
	_glints()
	_delivery()
	_bot = sprite(piece("robot" + str(turn), Vector2(90, 80), _bot_svg(), 4.5), Vector2(_ave, 194), 34, near)
	_brew()
	_steam()
	_feline()
	if _dark:
		_mist()
	else:
		_rain()


## Dirigibles de carga en dos alturas: bajan mercancía de la ciudad de arriba.
func _traffic() -> void:
	for lane in 2:
		var d := 1 if lane == 0 else -1
		var skin := _mix(_p.copper, _p.planes[1][0], 0.45)
		var body := '<path fill="%s" stroke-width="3" d="M26 48L8 32Q14 48 10 64Z"/><path fill="%s" stroke-width="3" d="M16 48Q30 24 72 24Q112 26 122 48Q112 70 72 72Q30 72 16 48Z"/><path stroke="none" fill="#fff" fill-opacity=".20" d="M30 40Q50 27 78 28Q100 30 110 40Q70 32 30 40Z"/><path stroke-width="2" d="M48 27Q40 48 48 69M94 28Q104 48 94 68"/>' % [_p.patina, skin]
		body += '<path stroke-width="2" d="M56 71V82M92 70V82"/><path fill="%s" stroke-width="3" d="M46 82H102L96 96H54Z"/><path stroke="none" fill="%s" d="M58 85H66V91H58ZM71 85H79V91H71ZM84 85H92V91H84Z"/><circle cx="104" cy="86" r="4" stroke="none" fill="#fff6d8"/>' % [_p.wall[2], _p.win[0]]
		if d < 0:
			body = '<g transform="matrix(-1 0 0 1 128 0)">%s</g>' % body
		motes(piece("coche%d%d" % [lane, turn], Vector2(128, 128), '<g transform="matrix(1 0 0 -1 0 128)">%s</g>' % body, 3.0), 4, """
	float k = fract(seconds * %.4f + i * 0.27 + r1 * 0.1);
	at = vec2(mix(-260.0, 1410.0, %s), %.1f + 6.0 * r2 + sin(seconds * 0.7 + i * 2.0) * 1.5);
	size = %.1f;
""" % [0.030 + lane * 0.012, "k" if d > 0 else "1.0 - k", 46.0 - lane * 26.0, 24.0 + lane * 8.0], far)


func _train_svg() -> String:
	var c: String = _p.guide
	var s := '<defs><linearGradient id="w"><stop stop-color="#fff" stop-opacity="0"/><stop offset="1" stop-color="#fff" stop-opacity=".55"/></linearGradient><linearGradient id="b" x2="0" y2="1"><stop stop-color="#d9c4dc"/><stop offset=".45" stop-color="#9a7f9f"/><stop offset="1" stop-color="#4c3556"/></linearGradient></defs>'
	# Estela de vapor y lluvia.
	s += '<path stroke="none" fill="url(#w)" d="M20 34H410V38H20ZM120 52H410V60H120ZM0 78H410V84H0ZM200 20H410V23H200ZM240 68H410V71H240Z"/>'
	s += '<path fill="#2b1a36" d="M420 78H1830L1800 96H450Z"/><path fill="url(#b)" d="M404 74V34Q404 14 426 14H1560Q1730 16 1868 66Q1886 76 1866 82H416Q404 82 404 74Z"/>'
	s += '<path fill="#1c1026" stroke-width="3" d="M424 26H1540Q1650 28 1740 54L1700 58H424Z"/>'
	for i in 17:
		var x := 436 + i * 64
		if i in [5, 11]:
			continue
		s += '<path stroke="none" fill="%s" d="M%d 31h52v23h-52z"/>' % [_p.win[0] if i % 4 else _p.win[1], x]
		if (i * 7) % 5 < 3:
			s += '<path stroke="none" fill="#3a1c3a" d="M%d 54v-8q0 -5 6 -6a7 7 0 1 1 9 0q6 1 6 6v8z"/>' % (x + 6 + (i * 13) % 24)
	s += '<path stroke="none" fill="%s" d="M1560 31Q1640 34 1712 54H1560Z"/><path stroke-width="3" d="M780 15V80M1164 15V80"/>' % _mix(c, "#ffffff", 0.45)
	s += '<path stroke="%s" stroke-opacity=".35" stroke-width="13" d="M416 69H1840"/><path stroke="%s" stroke-width="5" d="M416 69H1846"/><path stroke="#fff" stroke-opacity=".7" stroke-width="3" d="M440 19H1540"/>' % [c, _mix(c, "#ffffff", 0.35)]
	return s + '<path stroke="%s" stroke-opacity=".5" stroke-width="5" d="M470 97H1790"/>' % _p.sign


## Busto de la soldado: `base` es lo fijo y `_visage` lo que se desliza al girar la cabeza.
## El rojo del dibujo es la luz y lo que tenga más azul que rojo sale en el color de acento.
const BUST := """<g stroke="#fff" stroke-width="3.500">
<path fill="#4a4a4a" d="M214 84Q258 86 272 136Q282 184 256 214Q262 168 232 142Z"/><path stroke-width="2" d="M232 100Q262 124 262 180M226 116Q250 140 254 190"/>
<path fill="#3c3c3c" d="M8 262Q12 208 84 194L128 178H192L236 194Q308 208 312 262Z"/>
<path fill="#5c5c5c" d="M10 262Q14 214 70 200Q92 214 92 262ZM310 262Q306 214 250 200Q228 214 228 262Z"/><path stroke="#ff00ff" stroke-width="5" d="M30 236Q44 214 74 208M290 236Q276 214 246 208"/>
<path fill="#707070" d="M130 150H190V188L160 210L130 188Z"/><path fill="#2e2e2e" stroke="none" d="M132 168Q160 192 188 168V184L160 206L132 184Z"/>
<path fill="#6a6a6a" d="M112 190L128 176L160 204L192 176L208 190L200 240L160 254L120 240Z"/><path stroke-width="2.500" d="M160 206V252M128 214L148 224M192 214L172 224"/>
<path fill="#a8a8a8" d="M106 90Q102 136 124 160Q146 184 160 184T196 160Q218 136 214 90Z"/>
<path fill="#6a6a6a" stroke="none" d="M196 100H212Q214 136 194 160Q176 180 164 182Q190 150 196 100Z"/>
<path fill="#505050" d="M104 92Q90 130 106 166Q120 146 116 104ZM216 92Q230 130 214 166Q200 146 204 104Z"/>
</g>"""
const HELMET := """<g stroke="#fff" stroke-width="3.500"><path fill="#6e6e6e" d="M86 104Q74 12 160 8Q246 12 234 104L222 110Q160 88 98 110Z"/><path fill="#9c9c9c" stroke="none" d="M100 88Q94 30 150 18Q118 36 116 86Z"/><path stroke-width="2.200" d="M160 9V34M112 34Q160 14 208 34"/>
<path fill="#858585" d="M78 84H96V126H84Q76 126 76 116ZM242 84H224V126H236Q244 126 244 116Z"/><path stroke-width="3" d="M240 86V44M236 46H244"/></g>"""


static func _visage(wink: bool) -> String:
	var eyes := '<path fill="#202020" stroke="none" d="M122 106Q132 97 143 107Q132 114 122 106ZM177 107Q188 97 198 106Q188 114 177 107Z"/><path stroke="#fff" stroke-width="2.500" d="M120 105Q132 94 145 106M175 106Q188 94 200 105"/><circle cx="133" cy="106" r="4" fill="#fff" stroke="none"/><circle cx="187" cy="106" r="4" fill="#fff" stroke="none"/>'
	if wink:
		eyes = '<path fill="#202020" stroke="none" d="M122 106Q132 97 143 107Q132 114 122 106Z"/><path stroke="#fff" stroke-width="2.500" d="M120 105Q132 94 145 106"/><circle cx="133" cy="106" r="4" fill="#fff" stroke="none"/><path stroke="#fff" stroke-width="4" d="M175 104Q187 113 200 103"/>'
	return """<path fill="#8a00ff" fill-opacity=".62" stroke="#ff00ff" stroke-width="4" d="M98 92Q160 74 222 92L218 118Q192 128 172 120L160 112L148 120Q128 128 102 118Z"/>
<path fill="#fff" fill-opacity=".5" stroke="none" d="M106 94L128 89L116 118L106 115Z"/>%s
<path stroke="#e8e8e8" stroke-width="2.600" d="M160 122L155 137L162 140"/><path fill="#e0e0e0" stroke="#fff" stroke-width="1.600" d="M%s"/>
<path stroke="#ff00ff" stroke-width="3.500" d="M112 134L128 140M112 142L124 147"/><path fill="#d000ff" stroke="#fff" stroke-width="2.500" d="M160 44L172 58L166 58L160 51L154 58L148 58ZM160 58L172 72L166 72L160 65L154 72L148 72Z"/>""" % [
			eyes, "144 156Q152 151 160 154Q170 150 180 151Q170 166 158 164Q149 163 144 156Z" if wink else "146 156Q153 151 160 154Q167 151 174 156Q166 164 160 164T146 156Z"]


func _hologram() -> void:
	var dims := Vector2(320, 264)
	_holo = sprite(piece("busto", dims, BUST + HELMET, 3.0), Vector2(_at.clinic + 97.0, 66), 160, far)
	_holo_mat = ShaderMaterial.new()
	_holo_mat.shader = Shader.new()
	_holo_mat.shader.code = """shader_type canvas_item;
uniform float seconds;
uniform sampler2D face : filter_linear_mipmap;
uniform sampler2D wink : filter_linear_mipmap;
uniform float look = 0.0;
uniform float shut = 0.0;
uniform vec3 tone;
uniform vec3 accent;
void fragment() {
	vec2 uv = UV;
	float slip = smoothstep(0.93, 1.0, sin(seconds * 0.8)) * smoothstep(0.06, 0.0, abs(uv.y - 0.36 - 0.25 * sin(seconds * 0.31)));
	uv.x += 0.022 * slip;
	vec4 b = texture(TEXTURE, uv);
	vec2 f = vec2((uv.x - 0.5) * (1.0 + 0.13 * abs(look)) + 0.5 - look * 0.05, uv.y);
	vec4 t = mix(texture(face, f), texture(wink, f), shut) * step(0.3, uv.x) * step(uv.x, 0.71);
	t.a *= b.a;
	vec3 mark = mix(b.rgb, t.rgb, t.a);
	float extra = clamp((mark.b - mark.g) * 1.3, 0.0, 1.0);
	float glow = mix(mark.r, max(mark.r, mark.b) * 0.8, extra);
	float lines = 0.62 + 0.38 * smoothstep(-0.35, 0.35, sin(uv.y * 330.0 - seconds * 1.6));
	float sweep = 1.0 - smoothstep(0.0, 0.09, abs(uv.y - fract(seconds * 0.09) * 1.4 + 0.2));
	vec3 color = mix(tone * (0.16 + 0.95 * glow), accent * (0.35 + 0.8 * glow), extra);
	color = mix(color, vec3(1.0, 1.0, 0.96), smoothstep(0.80, 1.0, glow) * 0.62 * (1.0 - extra * 0.5) + sweep * 0.22);
	COLOR = vec4(color, b.a * lines * smoothstep(1.0, 0.80, uv.y) * (0.78 + 0.22 * smoothstep(0.1, 0.7, glow)));
}"""
	_holo_mat.set_shader_parameter("face", piece("rostro", dims, _visage(false), 3.0))
	_holo_mat.set_shader_parameter("wink", piece("guiño", dims, _visage(true), 3.0))
	for key: Array in [["tone", _p.holo], ["accent", _p.accent]]:
		var c := Color(key[1])
		_holo_mat.set_shader_parameter(key[0], Vector3(c.r, c.g, c.b))
	_holo.material = _holo_mat
	_moving.append(_holo_mat)


## El cartel de la esquina falla y se recupera con calma. Su reflejo es otro sprite que sigue el mismo pulso.
func _broken_sign() -> void:
	var arms := 1 if _flip else -1
	var state := rng.state
	var body := _panel(32, 100, 1, 4, _p.sign, true, arms)
	rng.state = state
	var off := _panel(32, 100, 1, 4, _p.sign, false, arms)
	var dims := Vector2(110, 200)
	sprite(piece("cartel_off" + str(turn), dims, _g(55, 100, off), 2.0), _sign_at, dims.x, near)
	_sign = sprite(piece("cartel" + str(turn), dims, _g(55, 100, body), 2.0), _sign_at, dims.x, near)
	_sign_wet = sprite(piece("charco_cartel" + str(turn), Vector2(80, 120), _ripple(40, 44, _p.sign, 8, 112, 0.9), 2.0), Vector2(_sign_at.x, 272), 80, near)


## Brillos que resbalan despacio por los reflejos y pulsos que recorren las guías de luz.
func _glints() -> void:
	var xs := PackedStringArray()
	var cs := PackedStringArray()
	for l: Array in _lights:
		var c := Color(l[2]).lerp(Color.WHITE, 0.35)
		xs.append("%.1f" % l[0])
		cs.append("vec4(%.2f, %.2f, %.2f, %.2f)" % [c.r, c.g, c.b, l[3]])
	motes(piece("brizna", Vector2(64, 64), '<path stroke="#fff" stroke-width="4.500" d="M6 32H58"/>'), 18, """
	float xs[7] = float[](%s);
	vec4 cs[7] = vec4[](%s);
	int k = INSTANCE_ID %% 7;
	float beat = seconds * (0.10 + 0.06 * r2) + r1;
	float deep = rnd(i + floor(beat) * 3.1);
	at = vec2(xs[k] + (rnd(i * 2.3 + floor(beat)) - 0.5) * 84.0 + 5.0 * sin(seconds * 0.8 + i), 220.0 + deep * 104.0);
	size = 16.0 + 26.0 * deep;
	alpha = 0.75 * sin(fract(beat) * 3.1416) * (1.0 - deep * 0.7) * cs[k].a;
	COLOR.rgb = cs[k].rgb;
""" % [", ".join(xs), ", ".join(cs)], near)
	var side := 1.0 if _flip else -1.0
	motes(FxArt.tex("brillo"), 2, """
	float u = %.1f;
	float k = fract(seconds * 0.055 + i * 0.5);
	float y = mix(212.0, 592.0, k * k);
	at = vec2(%.1f + u * (y + 142.0) / 716.0, y);
	size = 9.0 + 12.0 * k;
	alpha = 0.42 * smoothstep(0.0, 0.1, k) * smoothstep(1.0, 0.9, k);
""" % [-side * 402.0, _ave], near, Color(_p.led))


# ---------------------------------------------------------------- historia del reparto

## Ventana con vecino. `up` lo asoma, `pose`: 0 quieto, 1 y 2 regaña, 3 señala, 4 brazos arriba, 5 con el paquete.
func _neighbor(grump: bool, up: float, pose: int) -> String:
	var tint: String = _p.win[0] if grump else _p.shop
	var glow := _mix(_mix(tint, "#1a0f22", 0.86), _mix(tint, "#ffe9c0", 0.25), minf(up * 1.6, 1.0))
	var s := '<g transform="translate(20 24)">' + _r(14, 30, 92, 60, glow, 'stroke-width="5"')
	if up < 0.1: # Persiana bajada.
		s += '<path stroke="%s" stroke-width="3" d="M18 40H102M18 50H102M18 60H102M18 70H102M18 80H102"/>' % _p.wall[2]
	else:
		var y := 90.0 - 44.0 * up
		var skin := "#b87858" if grump else "#e8b088"
		var coat := "#6a3350" if grump else "#3a2648"
		s += '<g stroke-width="4"><path fill="%s" d="M34 90V%.0fQ36 %.0f 60 %.0fQ84 %.0f 86 %.0fV90Z"/>' % [coat, y + 26, y + 14, y + 14, y + 14, y + 26]
		s += '<path fill="%s" d="M44 %.0fQ44 %.0f 60 %.0fT76 %.0fQ76 %.0f 60 %.0fT44 %.0fZ"/>' % [skin, y, y - 18, y - 18, y, y + 20, y + 20, y]
		if grump: # Cresta, ojo mecánico y respirador.
			s += '<path fill="%s" d="M50 %.0fQ46 %.0f 60 %.0fQ78 %.0f 72 %.0fQ60 %.0f 50 %.0fZ"/><path stroke-width="3.500" d="M48 %.0fL57 %.0fM73 %.0fL65 %.0f"/><circle cx="67" cy="%.0f" r="4.500" fill="%s" stroke-width="2.500"/><path d="M53 %.0fv.1"/><path fill="#8a7492" d="M50 %.0fH70L67 %.0fH53Z"/>' % [
					_p.sign, y - 13, y - 30, y - 28, y - 30, y - 11, y - 20, y - 13, y - 8, y - 4, y - 8, y - 4, y, _p.guide, y + 1, y + 7, y + 18]
		else: # Capucha con ribete y visera de datos.
			s += '<path fill="#4a305c" d="M40 %.0fQ36 %.0f 60 %.0fQ84 %.0f 80 %.0fL74 %.0fQ72 %.0f 60 %.0fT46 %.0fZ"/><path stroke="%s" stroke-width="3" d="M46 %.0fQ48 %.0f 60 %.0fT74 %.0f"/><path fill="%s" stroke-width="3" d="M45 %.0fH75V%.0fH45Z"/><path stroke-width="3" d="M55 %.0fq5 4 10 0"/>' % [
					y + 14, y - 26, y - 26, y - 26, y + 14, y + 12, y - 14, y - 14, y + 12, _p.shop, y + 10, y - 14, y - 14, y + 10, _p.sign, y - 5, y + 3, y + 11]
		s += "</g>"
		var arm := ""
		match pose:
			1: arm = "M84 %.0fL104 58L98 34" % (y + 30)
			2: arm = "M84 %.0fL108 56L116 36" % (y + 30)
			3: arm = "M84 %.0fL104 66L126 62" % (y + 30) if not _flip else "M36 %.0fL16 66L-6 62" % (y + 30)
			4: arm = "M36 %.0fL24 52L36 24M84 %.0fL96 52L84 24" % [y + 30, y + 30]
			5: arm = "M36 %.0fL30 82L46 80M84 %.0fL90 82L74 80" % [y + 30, y + 30]
		if arm != "":
			s += '<path stroke-width="13" d="%s"/><path stroke="%s" stroke-width="7" d="%s"/>' % [arm, coat if pose != 3 else skin, arm]
		if pose == 5:
			s += _r(44, 62, 32, 24, "#d98a4a", 'stroke-width="4"') + '<path stroke="%s" stroke-width="4" d="M60 62V86"/>' % _p.sign
		if pose in [1, 2]: # Aviso que proyecta su ojo mecánico: por aquí no.
			s += '<path stroke="none" fill="%s" fill-opacity=".25" d="M67 %.0fL4 4H34Z"/>' % [_p.noodle, y] + _tube("M7 -4A12 12 0 1 0 31 -4A12 12 0 1 0 7 -4M11 4L27 -12", _p.noodle, 4.0)
	return s + _r(7, 87, 106, 10, _p.wall[3], 'stroke-width="4.500"') + "</g>"


func _delivery() -> void:
	for f: Array in [[0.0, 0], [0.4, 0], [0.75, 0], [1.0, 0], [1.0, 1], [1.0, 2], [1.0, 3]]:
		_grump_art.append(piece("vecino%d" % turn, Vector2(160, 126), _neighbor(true, f[0], f[1]), 4.0))
	for f: Array in [[0.0, 0], [0.4, 0], [0.75, 0], [1.0, 0], [1.0, 4], [1.0, 5]]:
		_buyer_art.append(piece("cliente%d" % turn, Vector2(160, 126), _neighbor(false, f[0], f[1]), 4.0))
	_grump = sprite(_grump_art[0], _wrong, 62, near)
	_buyer = sprite(_buyer_art[0], _right, 62, near)
	_scan = sprite(piece("escaner", Vector2(100, 100), '<defs><linearGradient id="s" x2="0" y2="1"><stop stop-color="#fff" stop-opacity=".9"/><stop offset="1" stop-color="#fff" stop-opacity=".12"/></linearGradient></defs><path stroke="none" fill="url(#s)" d="M46 0H54L94 100H6Z"/>'), Vector2.ZERO, 44, near)
	_scan.offset.y = 50
	_parcel = sprite(piece("paquete" + str(turn), Vector2(70, 114), '<path stroke-width="8" d="M35 4V60"/><path stroke="#d8c8dc" stroke-width="3.500" d="M35 4V60"/><rect x="6" y="58" width="58" height="50" rx="5" fill="#b06a40"/><path stroke="none" fill="#e8a05a" d="M10 62H48V103H10Z"/><path stroke="%s" stroke-width="7" d="M20 61V105"/><path stroke="none" fill="#fff0da" d="M31 72H54V84H31Z"/><path stroke="#6a3b30" stroke-width="3" d="M35 76H49M35 80H44"/>' % _p.sign), Vector2.ZERO, 19, near)
	_drone = sprite(piece("dron" + str(turn), Vector2(170, 90), """
<path stroke-width="9" d="M52 42L26 26M118 42L144 26"/><path fill="#e8d8ea" stroke-width="4" d="M2 22Q26 12 50 22Q26 30 2 22ZM120 22Q144 12 168 22Q144 30 120 22Z"/><path stroke-width="7" d="M26 22V14M144 22V14"/>
<path fill="#8a6a92" d="M44 34Q50 22 70 22H100Q120 22 126 34L116 62Q112 70 100 70H70Q58 70 54 62Z"/><path stroke="none" fill="#d8bfdc" d="M52 34Q56 27 70 27H98Q108 27 114 32Z"/>
<path fill="#1c1026" stroke-width="4" d="M60 40H110L104 58H66Z"/><path stroke="%s" stroke-width="6" d="M76 48V51M94 48V51"/><path stroke="%s" stroke-width="4" d="M52 74H118"/><path stroke-width="4" d="M76 70V80H94V70"/>""" % [_p.guide, _p.sign], 5.5), Vector2.ZERO, 50, near)


func _deliver() -> void:
	var t := fposmod(time - 2.0, VISIT)
	var gate := Vector2(_ave, -70)
	var over := Vector2(0, -44)
	var wrong := _wrong + over
	var right := _right + over
	var hover := Vector2(sin(time * 1.7) * 1.6, sin(time * 2.3) * 1.8)
	# Llega, se equivoca, da un respingo, cambia de casa, entrega y se va por donde vino.
	var at := gate.lerp(wrong, smoothstep(0.0, 2.6, t))
	var hop := smoothstep(5.0, 5.3, t) * (1.0 - smoothstep(6.6, 7.6, t))
	at += Vector2(sin(t * 9.0) * 1.6, -9.0) * hop
	var going := smoothstep(8.6, 11.2, t)
	at = at.lerp(right, going) + Vector2(0, -26) * sin(going * PI)
	at = at.lerp(gate, smoothstep(16.2, 19.0, t))
	_drone.position = at + hover
	var dir := signf(_right.x - _wrong.x)
	_drone.rotation = 0.20 * dir * sin(going * PI) + 0.16 * hop * sin(t * 4.0) - 0.18 * dir * sin(smoothstep(16.2, 19.0, t) * PI)
	_drone.visible = t < 19.0
	var first := smoothstep(2.6, 2.9, t) * (1.0 - smoothstep(4.7, 5.0, t))
	var second := smoothstep(11.3, 11.6, t) * (1.0 - smoothstep(12.8, 13.1, t))
	_scan.position = _drone.position + Vector2(0, 8)
	_scan.rotation = 0.30 * sin(t * 2.6) * (first + second)
	_scan.modulate = Color(Color(_p.noodle if t < 8.0 else _p.guide), 0.62 * (first + second))
	var drop := smoothstep(13.2, 14.4, t)
	_parcel.visible = t < 14.5
	_parcel.position = _drone.position + Vector2(0, 11.5 + 15.0 * drop)
	_parcel.rotation = -_drone.rotation * 0.7
	var up := smoothstep(4.6, 5.3, t) * (1.0 - smoothstep(10.6, 11.4, t))
	var frame := roundi(up * 3.0)
	if t > 5.4 and t < 8.0:
		frame = 4 + int(fposmod(t * 2.2, 2.0))
	elif t >= 8.0 and t < 9.8:
		frame = 6
	_grump.texture = _grump_art[frame]
	up = smoothstep(12.2, 13.0, t) * (1.0 - smoothstep(17.6, 18.4, t))
	frame = roundi(up * 3.0)
	if t > 13.2 and t < 14.5:
		frame = 4
	elif t >= 14.5 and t < 17.6:
		frame = 5
	_buyer.texture = _buyer_art[frame]


# ---------------------------------------------------------------- ambiente

func _bot_svg() -> String:
	return '<ellipse cx="46" cy="72" rx="36" ry="5" stroke="none" fill="#1c0f26" fill-opacity=".5"/><path fill="#4c3556" d="M18 60H74L68 72H24Z"/><path stroke="%s" stroke-width="4" d="M24 66H68"/><path fill="#d8c8dc" d="M22 60V34Q22 14 46 14T70 34V60Z"/><path stroke="none" fill="#8a7492" d="M54 18Q67 22 67 36V57H56Z"/><path fill="#1c1026" stroke-width="3.500" d="M28 30H64V44H28Z"/><path stroke="%s" stroke-width="5" d="M39 36V38M53 36V38"/><path stroke-width="3.500" d="M46 14V5"/><circle cx="46" cy="5" r="4" fill="%s" stroke-width="2.500"/><path stroke-width="6" d="M70 46L80 52V62"/>' % [_p.guide, _p.guide, _p.noodle]


static func _puff() -> Texture2D:
	return piece("vapor", Vector2(128, 128), '<g stroke="none" transform="matrix(1 0 0 -1 0 128)"><circle cx="64" cy="64" r="60" fill="#b8a8c0"/><circle cx="58" cy="57" r="52" fill="#d8cce0"/><circle cx="54" cy="50" r="42" fill="#fff"/></g>')


## Burbujas que suben despacio por el tanque y luz que respira desde el canal, bajo las rejas de los dos bordes.
func _brew() -> void:
	motes(piece("burbuja", Vector2(64, 64), '<circle cx="32" cy="32" r="24" stroke="none" fill="#fff" fill-opacity=".45"/><circle cx="32" cy="32" r="24" stroke="#fff" stroke-width="6"/><circle cx="24" cy="40" r="6" stroke="none" fill="#fff"/>'), 7, """
	float k = fract(seconds * (0.10 + 0.07 * r2) + r1);
	at = vec2(%.1f + (r2 - 0.5) * 17.0 + sin(seconds * 1.3 + i * 2.0) * 1.2, mix(182.0, 157.0, k));
	size = (2.2 + 3.0 * r1) * smoothstep(0.0, 0.15, k);
	alpha = 0.85 * smoothstep(1.0, 0.86, k);
""" % (_at.corner + 78.3), near, Color(_p.brew).lerp(Color.WHITE, 0.55))
	motes(FxArt.tex("brillo"), 6, """
	float low = step(3.0, i);
	float u = mix(-170.0 + i * 260.0, (i - 3.0) * 480.0 - 445.0, low);
	float y = mix(226.0, 574.0, low);
	at = vec2(%.1f + u * (y + 142.0) / 716.0, y - 6.0);
	size = mix(110.0, 210.0, low);
	alpha = 0.20 + 0.10 * sin(seconds * 0.7 + i * 1.9);
""" % _ave, near, Color(_p.brew))


## Vapor de la rejilla de la acera, del extractor de la clínica y del canto cercano.
func _steam() -> void:
	motes(_puff(), 12, """
	float xs[3] = float[](%.1f, %.1f, %.1f);
	float ys[3] = float[](%.1f, %.1f, %.1f);
	int spot = INSTANCE_ID %% 3;
	float k = fract(floor(i / 3.0) / 4.0 + seconds * 0.13 + float(spot) * 0.09);
	at = vec2(xs[spot] + k * k * 20.0 + sin(i * 2.1 + k * 4.0) * 5.0, ys[spot] - k * (spot == 2 ? 34.0 : 50.0));
	size = (6.0 + 17.0 * k) * (spot == 2 ? 1.25 : 1.0) * smoothstep(0.0, 0.12, k);
	alpha = 0.46 * (1.0 - smoothstep(0.35, 1.0, k));
""" % [_vents[0].x, _vents[1].x, _vents[2].x, _vents[0].y, _vents[1].y, _vents[2].y], near, Color(_p.glow).lerp(Color("f2e2ee"), 0.72))


func _feline() -> void:
	var tail := '<path stroke-width="24" d="M30 12Q18 44 32 72Q40 92 26 100"/><path stroke="#e8954f" stroke-width="14" d="M30 12Q18 44 32 72Q40 92 26 100"/><path stroke="#ffedc5" stroke-width="12" d="M34 88Q34 95 26 100"/>'
	_tail = sprite(piece("cola", Vector2(60, 116), tail), Vector2(_cat_x + 29, 598), 22, near)
	_tail.offset = Vector2(0, 46) # Gira desde la grupa.
	for open in [false, true]:
		var eyes := '<ellipse cx="25" cy="57" rx="4.500" ry="6.500" fill="#402033" stroke="none"/><circle cx="24" cy="55" r="1.800" stroke="none" fill="#fff"/>' if open else '<path stroke-width="4.500" d="M20 57Q25 62 30 57"/>'
		var eye := '<circle cx="50" cy="57" r="8.500" fill="#4c3556" stroke-width="3.500"/><circle cx="50" cy="57" r="%.1f" fill="%s" stroke="none"/>' % [5.0 if open else 2.6, _p.guide]
		_cat_art.append(piece("gata%d" % turn, Vector2(170, 104), """<ellipse cx="86" cy="95" rx="72" ry="6" stroke="none" fill="#140a1b" fill-opacity=".5"/>
<path fill="#e8954f" d="M22 94Q10 60 44 50Q90 26 134 58Q160 74 148 94Z"/><path stroke="none" fill="#a95437" d="M84 44L95 43L93 63ZM106 47L117 52L111 69ZM74 92Q135 87 134 62Q151 75 146 92Z"/><path stroke="%s" stroke-width="3" d="M66 42Q96 34 128 53"/>
<path stroke-width="13" d="M20 84Q38 94 60 82"/><path stroke="%s" stroke-width="6.500" d="M20 84Q38 94 60 82"/>
<path fill="#e8954f" d="M12 66L10 28L26 42Q38 38 50 42L64 26L64 66Q62 84 38 84Q14 84 12 66Z"/><path stroke="none" fill="#ffb070" d="M15 34L24 43L16 46ZM60 33L52 43L61 46Z"/><path stroke="none" fill="#ffe2ac" d="M26 70Q38 61 50 70Q50 81 38 81T26 70Z"/><path stroke-width="4" d="M36 68H40"/>
<path fill="#ffe5bf" d="M23 94Q20 84 36 84L64 80Q79 80 77 94Z"/>""" % [_mix(_p.sign, "#ffffff", 0.3), _p.guide] + eyes + eye, 5.5))
	_cat = sprite(_cat_art[0], Vector2(_cat_x, 577), 74, near)


## Lluvia fina y anillos donde cae, junto a los dos bordes.
func _rain() -> void:
	motes(piece("lluvia", Vector2(64, 64), '<g transform="matrix(1 0 0 -1 0 64)"><path stroke="#fff" stroke-width="2.200" d="M40 4L26 60"/></g>'), 30, """
	float fall = fract(r2 + seconds * (0.85 + 0.35 * r1));
	at = vec2(r1 * 1700.0 - 200.0 - fall * 210.0, fall * 880.0 - 120.0);
	size = 24.0 + 12.0 * r2;
	alpha = 0.36;
""", near, Color("ffe0ec"))
	motes(piece("anillo", Vector2(96, 96), '<ellipse cx="48" cy="48" rx="40" ry="13" stroke="#fff" stroke-width="4.500"/>'), 14, """
	float n = seconds * (0.55 + 0.25 * r2) + r1;
	float k = fract(n);
	at = vec2(rnd(i + floor(n)) * 1540.0 - 190.0, mix(218.0 + 90.0 * r2, 566.0 + 20.0 * r2, step(0.62, r1)));
	size = (5.0 + 24.0 * k) * mix(0.65, 1.0, step(0.62, r1));
	alpha = 0.5 * (1.0 - k);
""", near, Color("ffe6f2"))


## Niebla baja: bancos anchos y tenues que se arrastran junto a la fachada y el canto.
func _mist() -> void:
	motes(piece("niebla", Vector2(256, 256), '<defs><radialGradient id="n"><stop stop-color="#fff" stop-opacity=".8"/><stop offset=".5" stop-color="#fff" stop-opacity=".32"/><stop offset="1" stop-color="#fff" stop-opacity="0"/></radialGradient></defs><ellipse cx="128" cy="128" rx="126" ry="17" stroke="none" fill="url(#n)"/>'), 12, """
	float low = step(8.0, i);
	at = vec2(mod(i * 211.0 + r1 * 90.0 + seconds * (7.0 + 6.0 * r2), 1980.0) - 420.0, mix(198.0 + 40.0 * r2, 588.0 + 12.0 * r2, low));
	size = mix(420.0, 560.0, r1);
	alpha = 0.62 + 0.14 * sin(seconds * 0.3 + i);
""", near, Color(_p.haze).lerp(Color("e8f0dc"), 0.55))


func move(_delta: float) -> void:
	# El maglev cruza en unos doce segundos y descansa ocho; una vez va y otra vuelve.
	var lap := (time + 5.0) / 20.0
	var u := minf(fposmod(lap, 1.0) / 0.6, 1.0)
	var back := int(lap) % 2 == 1
	_train.position.x = lerpf(-640.0, 1790.0, 1.0 - u if back else u)
	_train.scale.x = absf(_train.scale.y) * (-1.0 if back else 1.0)
	# Anuncio: mira a un lado, vuelve y guiña.
	_holo_mat.set_shader_parameter("look", beat(17.0, 2.0, 1.6, 2.6, 1.6) - beat(17.0, 9.5, 1.6, 2.2, 1.6))
	_holo_mat.set_shader_parameter("shut", beat(17.0, 6.6, 0.18, 0.55, 0.22))
	_holo.position.y = 66.0 + sin(time * 0.6) * 1.2
	# Cartel averiado: en la primera ronda falla a ratos; con el apagón solo consigue encenderse a ratos.
	var fault := beat(FAIL, 6.0, 1.4, 1.2, 0.9) * 0.88 + beat(FAIL, 10.4, 0.8, 0.7, 1.8) * 0.6
	var power := 0.16 + 0.84 * beat(FAIL, 2.0, 2.2, 9.0, 2.4) if _dark else 1.0 - fault
	_sign.modulate.a = power
	_sign_wet.modulate.a = power * (0.6 if _dark else 0.85)
	# El robot de servicio patrulla la boca de la avenida y se para a mirar en cada extremo.
	var go := fposmod(time / 26.0, 1.0)
	var walk := smoothstep(0.04, 0.44, go) - smoothstep(0.54, 0.94, go)
	_bot.position = Vector2(_ave - 78.0 + 156.0 * walk, 196.0 + absf(sin(time * 3.0)) * -0.8)
	_bot.flip_h = go > 0.5
	var near_train := 1.0 - smoothstep(120.0, 360.0, absf(_train.position.x - _cat_x))
	_tail.rotation = 0.5 + sin(time * 1.1) * 0.24 + near_train * 0.4 * sin(time * 2.4)
	_cat.texture = _cat_art[int(near_train > 0.5)]
	_deliver()
