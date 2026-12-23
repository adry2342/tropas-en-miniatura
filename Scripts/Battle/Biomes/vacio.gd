extends Biome
## Expansión de dominio de juguete: una losa que flota en un vacío sin arriba ni abajo, vigilada por un eclipse
## que es un ojo. Alrededor flotan copias en miniatura del propio campo. En la segunda ronda el dominio se
## cierra: el ojo se entorna, cambia el color y una cúpula rota deja pasar la luz.
##  El fondo ocupa todo EXTENT: por debajo del borde de la losa sigue habiendo vacío.

const OPEN := {
	"sky": ["#2a2240", "#4a3b6b", "#8d74ad", "#cdb3d6"], "deep": ["#4a3b6b", "#2a2240"], "slab": ["#b9afd0", "#998db4"], "side": ["#75698f", "#584c74", "#40355a"],
	"stone": ["#cbc2dc", "#9d91b8", "#6e6190"], "gold": "#f5d07a", "star": Color("fff0c9"), "card": ["#4a3b6b", "#8d74ad"],
}
const CLOSED := {
	"sky": ["#35183a", "#6b2f58", "#b8586f", "#f0a583"], "deep": ["#6b2f58", "#2e1633"], "slab": ["#c9adb6", "#ab8f9d"], "side": ["#8a6079", "#684560", "#472d48"],
	"stone": ["#dcbcc2", "#b18a9b", "#7d5873"], "gold": "#ffe2a0", "star": Color("ffd9b8"), "card": ["#6b2f58", "#c8697a"],
}
const ACT := 18.0                 ## Lo que dura cada juguete delante del ojo
const EYE := Vector2(470, 200)    ## Hueco que ocupa el ojo

const SYMBOLS := """
<g id="speck"><path fill="#4a3b5f" opacity=".22" d="M-14 2l6 -3h13l6 3zM12 4l3 -2h6l2 2z"/><path fill="#fff" opacity=".38" d="M-10 -1l5 -3h8l3 3zM12 2l3 -2h3l2 2z"/></g>
<g id="crack"><path fill="none" stroke="#4a3b5f" stroke-width="2.4" stroke-linecap="round" stroke-linejoin="round" opacity=".22" d="M-52 2L-28 -3L-8 3L16 -4L46 0M-8 3L6 10L24 11"/></g>
<g id="star"><path fill="#fff3d6" d="M0 -5L1.2 -1.2L5 0L1.2 1.2L0 5L-1.2 1.2L-5 0L-1.2 -1.2Z"/></g>
<g id="vein"><path fill="none" stroke="#e8def4" stroke-width="2.600" stroke-linecap="round" opacity=".30" d="M-58 3Q-30 -7 -4 1T52 -4M-10 0Q4 8 24 9"/></g>
<g id="glint"><path fill="#fffbe8" opacity=".55" d="M0 -5L1.600 -1.400L9 0L1.600 1.400L0 5L-1.600 1.400L-9 0L-1.600 -1.400Z"/><circle cx="13" cy="4" r="1.200" fill="#4a3b5f" opacity=".3"/></g>
"""

var _p := OPEN
var _eye_x := 576.0
var _eye: ColorRect
var _look := Vector2.ZERO
var _isles: Array[Sprite2D] = []  ## Las cuatro copias grandes, cada una por su lado
var _clock: Sprite2D
var _swarm: Array[Node2D] = []     ## Las copias pequeñas se mueven en dos grupos
var _moon: Sprite2D
var _actor: Sprite2D               ## El juguete que vigila el ojo
var _cast: Array[Texture2D] = []
var _first_side := 1.0


func _init() -> void:
	name = "Vacio"


## Punto del suelo: `u` a lo ancho y `v` hacia el fondo, con la misma fuga que `depth()`.
static func ground(u: float, v: float) -> Vector2:
	var s := 1.0 / (1.0 + v / 2050.0)
	return Vector2(576.0 + u * s, -142.0 + 716.0 * s)


# ================================================================ el vacío

func chalk() -> Color:
	return Color("3e2b54")


func back_svg() -> String:
	_p = CLOSED if turn == 1 else OPEN
	_eye_x = rng.randf_range(530, 622)
	var s := '<defs>%s<linearGradient id="sky" gradientUnits="userSpaceOnUse" x1="0" y1="-110" x2="0" y2="205"><stop stop-color="%s"/><stop offset=".42" stop-color="%s"/><stop offset=".8" stop-color="%s"/><stop offset="1" stop-color="%s"/></linearGradient>' % ([SYMBOLS] + _p.sky)
	s += '<linearGradient id="deep" gradientUnits="userSpaceOnUse" x1="0" y1="570" x2="0" y2="760"><stop stop-color="%s"/><stop offset="1" stop-color="%s"/></linearGradient>' % _p.deep
	s += '<radialGradient id="halo"><stop offset=".25" stop-color="%s" stop-opacity=".62"/><stop offset="1" stop-color="%s" stop-opacity="0"/></radialGradient></defs>' % [_p.gold, _p.gold]
	s += '<path fill="url(#sky)" d="M-200 -110H1352V400H-200Z"/><path fill="url(#deep)" d="M-200 400H1352V760H-200Z"/>'
	# Haces que salen del ojo: todo el espacio parece estirarse desde él.
	var rays := ["", ""]
	var a := rng.randf() * 0.2
	while a < TAU:
		var w := rng.randf_range(0.03, 0.085)
		var o := Vector2(_eye_x, 92)
		var p := o + Vector2.from_angle(a) * 1500.0
		var q := o + Vector2.from_angle(a + w) * 1500.0
		rays[rng.randi() % 2] += "M%.0f %.0fL%.0f %.0fL%.0f %.0fZ" % [o.x, o.y, p.x, p.y, q.x, q.y]
		a += w + rng.randf_range(0.05, 0.13)
	s += '<path fill="#fff" opacity=".06" d="%s"/><path fill="#1c1033" opacity=".10" d="%s"/>' % rays
	s += _veils()
	for i in 4: # Ondas concéntricas, cada vez más abiertas.
		s += '<ellipse cx="%.0f" cy="92" rx="%d" ry="%d" fill="none" stroke="%s" stroke-width="%.1f" opacity=".%d"/>' % [_eye_x, 470 + i * 118, 190 + i * 52, _p.gold, 1.6 + i * 0.3, 26 - i * 3]
	s += '<ellipse cx="%.0f" cy="92" rx="380" ry="170" fill="url(#halo)"/>' % _eye_x
	for i in 110:
		var y := rng.randf_range(-105, 190) if i < 74 else rng.randf_range(600, 756)
		s += '<use xlink:href="#star" transform="translate(%.0f %.0f) scale(%.2f)" opacity=".%d"/>' % [rng.randf_range(-195, 1347), y, rng.randf_range(0.3, 1.0), rng.randi_range(35, 90)]
	s += _constellations()
	if turn == 1:
		var kept := rng.state # la cúpula no gasta azar: el resto queda donde estaba en la primera ronda
		s += _dome()
		rng.state = kept
	# Más pistas iguales a esta, cada una más honda.
	s += _echo(166, 7, 0.36) + _echo(181, 10, 0.66)
	s += _echo(746, 26, 0.34) + _echo(694, 34, 0.55)
	for i in 2:
		s += _ring(i)
	return s


## Jirones de nebulosa recortados como papel, para dar lejanía al vacío.
func _veils() -> String:
	var s := ""
	for i in 3:
		var y := -62.0 + i * 74.0
		var top := "M-210 %.0f" % y
		var low := ""
		var x := -210.0
		while x < 1360.0:
			var w := rng.randf_range(90, 190)
			var h := rng.randf_range(14, 40)
			top += "q%.0f %.0f %.0f %.0f" % [w * 0.5, -h, w, rng.randf_range(-6, 6)]
			x += w
			low += "t%.0f %.0f" % [-w, rng.randf_range(-5, 5)]
		s += '<path fill="%s" opacity=".%d" d="%sv%.0fq-60 14 -120 0%sZ"/>' % [[_p.sky[2], _p.sky[0], _p.sky[3]][i], [26, 24, 20][i], top, 30.0 + i * 5.0, low]
	return s


## Un caballito y un soldado de plomo dibujados con estrellas.
func _constellations() -> String:
	var shapes := [
		[[0, 30], [10, 14], [6, 0], [16, -14], [30, -10], [24, 0], [28, 14], [52, 12], [64, 2], [60, 30], [28, 14], [10, 14]],
		[[0, 34], [6, 12], [16, 12], [20, 34], [16, 12], [18, -4], [40, -8], [18, -4], [12, -16], [4, -4], [6, 12]],
	]
	var s := ""
	for i in 2:
		var at := Vector2([390.0, 700.0][i] + rng.randf_range(-20, 20), -72.0)
		if i == 1:
			at = Vector2(1180.0 + rng.randf_range(-10, 10), 120.0)
		var d := ""
		var dots := ""
		for p: Array in shapes[i]:
			d += "%s%.0f %.0f" % ["M" if d == "" else "L", at.x + p[0], at.y + p[1]]
			dots += '<use xlink:href="#star" transform="translate(%.0f %.0f) scale(.8)"/>' % [at.x + p[0], at.y + p[1]]
		s += '<g opacity=".6"><path fill="none" stroke="#fff3d6" stroke-width="1" opacity=".6" d="%s"/>%s</g>' % [d, dots]
	return s


## Aro de reloj tumbado alrededor del ojo: canto, cara grabada y filetes dorados. Las cuentas que lo recorren van en `far`.
func _ring(i: int) -> String:
	var o := _orbit(i)
	var r: Vector2 = o.radius
	var k: Vector2 = r / r.x
	var band := func(outer: float, inner: float, dy: float) -> String:
		var d := ""
		for w: float in [outer, inner]:
			var q := k * (r.x + w)
			d += "M%.1f %.1fa%.1f %.1f 0 1 0 %.1f 0a%.1f %.1f 0 1 0 %.1f 0Z" % [-q.x, dy, q.x, q.y, q.x * 2.0, q.x, q.y, -q.x * 2.0]
		return d
	var s := '<g transform="translate(%.1f 92) rotate(%.1f)" fill-rule="evenodd" stroke-linejoin="round">' % [_eye_x, rad_to_deg(o.tilt)]
	s += '<path fill="#271a34" d="%s"/><path fill="%s" d="%s"/>' % [band.call(17, -17, 6), _p.side[1], band.call(14.5, -14.5, 5)]
	s += '<path fill="#271a34" d="%s"/><path fill="%s" d="%s"/>' % [band.call(17, -17, -1), _p.stone[1], band.call(14.5, -14.5, -1)]
	s += '<path fill="%s" d="%s"/><path fill="%s" d="%s"/>' % [_p.stone[2], band.call(-9, -12.5, -1), _p.gold, band.call(12.5, 10, -1)]
	var ticks := ""
	var lit := ""
	for j in 48:
		var a := TAU * j / 48.0
		var u := Vector2(cos(a), sin(a) * k.y)
		var p := u * (r.x + 8.0)
		var q := u * (r.x - (7.0 if j % 4 == 0 else 2.0))
		ticks += "M%.1f %.1fL%.1f %.1f" % [p.x, p.y - 1.0, q.x, q.y - 1.0]
	for w: float in [14.0, 8.0]: # media vuelta iluminada: arriba a la izquierda
		var q := k * (r.x + w)
		lit += "M%.1f %.1fA%.1f %.1f 0 0 1 %.1f %.1f" % [-q.x, q.y * 0.05, q.x, q.y, q.x * 0.35, -q.y * 0.94]
	s += '<path fill="none" stroke="#3d2f57" stroke-width="1.800" d="%s"/><path fill="none" stroke="#fff6e4" stroke-width="2" stroke-linecap="round" opacity=".75" d="%s"/>' % [ticks, lit]
	return s + "</g>"


## Medidas del aro: radios de la línea media e inclinación.
func _orbit(i: int) -> Dictionary:
	var open := turn == 0
	return {"radius": [Vector2(312, 96), Vector2(392, 150)][i] * (1.0 if open else 0.94), "tilt": [-0.10, 0.13][i] * (1.0 if open else -1.4)}


## Otra losa infinita vista de canto.
func _echo(y: float, thick: float, alpha: float) -> String:
	var top := "M-200 %.0f" % y
	var x := -200.0
	var low := ""
	var rim := "M-200 %.1f" % (y - thick * 0.3)
	while x < 1360.0:
		var w := rng.randf_range(26, 74)
		x += w
		rim += "L%.0f %.1f" % [x, y - thick * rng.randf_range(0.15, 0.5)]
		low = "L%.0f %.1fL%.0f %.1f" % [x, y + thick * rng.randf_range(0.8, 1.7), x - w * 0.5, y + thick * rng.randf_range(0.8, 1.9)] + low
	var mist := Color(_p.sky[2] if y < 400.0 else _p.deep[0])
	return '<path fill="#%s" d="%sH1360%sZ"/><path fill="#%s" d="%sV%.1fH-200Z"/>' % [
			mist.lerp(Color(_p.side[2]), alpha).to_html(false), top, low, mist.lerp(Color(_p.stone[1]), alpha).to_html(false), rim, y + thick * 0.2]


## Cúpula que se cierra: un cascarón nervado con un boquete roto alrededor del ojo, por donde aún entra luz.
func _dome() -> String:
	const TEETH := 30
	var edge: Array[Vector2] = []
	for i in TEETH:
		var a := TAU * (i + rng.randf_range(-0.22, 0.22)) / TEETH
		edge.append(Vector2.from_angle(a) * Vector2(462, 196) * (rng.randf_range(0.90, 0.97) if i % 2 else rng.randf_range(1.04, 1.13)))
	var o := Vector2(_eye_x, 92)
	var hole := func(k: float, shift := Vector2.ZERO) -> String:
		var d := ""
		for p in edge:
			var q := o + p * k + shift
			d += "%s%.1f %.1f" % ["M" if d == "" else "L", q.x, q.y]
		return d + "Z"
	var sheet := "M-210 -120H1360V260H-210Z"
	var s := '<g fill-rule="evenodd" stroke-linejoin="round"><path fill="#7d4060" d="%s%s"/>' % [sheet, hole.call(1.0)]
	# Gajos alternos, más oscuros hacia fuera, y las costillas que los separan.
	var pale := ""
	var ribs := ""
	var out := func(p: Vector2) -> Vector2: # hacia fuera, sin asomar por debajo de la losa
		return o + p * (minf(3.2, 168.0 / p.y) if p.y > 1.0 else 3.2)
	for i in range(0, TEETH, 2):
		var a := edge[i]
		var b := edge[(i + 2) % TEETH]
		var mid := edge[i + 1]
		var far_a: Vector2 = out.call(a)
		var far_b: Vector2 = out.call(b)
		if i % 4 == 0:
			pale += "M%.1f %.1fL%.1f %.1fL%.1f %.1fL%.1f %.1fL%.1f %.1fZ" % [o.x + a.x, o.y + a.y, o.x + mid.x, o.y + mid.y, o.x + b.x, o.y + b.y, far_b.x, far_b.y, far_a.x, far_a.y]
		ribs += "M%.1f %.1fL%.1f %.1f" % [o.x + a.x, o.y + a.y, far_a.x, far_a.y]
	s += '<path fill="#93506c" d="%s"/>' % pale
	for k: float in [1.32, 1.72]:
		s += '<path fill="#2e1633" opacity=".26" d="%sM%.1f 92a%.1f %.1f 0 1 0 %.1f 0a%.1f %.1f 0 1 0 %.1f 0Z"/>' % [sheet, o.x - 470 * k, 470 * k, 204 * k, 940 * k, 470 * k, 204 * k, -940 * k]
	s += '<path fill="none" stroke="#3a1a3e" stroke-width="5" d="%s"/><path fill="none" stroke="#c47f8c" stroke-width="1.600" transform="translate(-2.500 -2)" d="%s"/>' % [ribs, ribs]
	# Grueso del cascarón: canto en sombra arriba, encendido abajo, y filo de luz.
	s += '<path fill="#3a1a3e" d="%s%s"/><path fill="#d98a7c" d="%s%s"/>' % [hole.call(1.055), hole.call(1.0), hole.call(1.02, Vector2(0, 2)), hole.call(1.0)]
	s += '<path fill="none" stroke="#271a34" stroke-width="3" d="%s"/><path fill="none" stroke="%s" stroke-width="2.200" d="%s"/></g>' % [hole.call(1.055), _p.gold, hole.call(1.0)]
	return s


# ================================================================ la losa

func land_svg() -> String:
	var s := "<defs>%s" % SYMBOLS
	s += '<linearGradient id="slab" gradientUnits="userSpaceOnUse" x1="0" y1="200" x2="0" y2="600"><stop stop-color="%s"/><stop offset="1" stop-color="%s"/></linearGradient>' % _p.slab
	s += '<linearGradient id="rim" gradientUnits="userSpaceOnUse" x1="0" y1="200" x2="0" y2="246"><stop stop-color="%s" stop-opacity=".42"/><stop offset="1" stop-color="%s" stop-opacity="0"/></linearGradient></defs>' % [_p.gold, _p.gold]
	var kinds := [0, 1, 2]
	kinds.remove_at(rng.randi() % 3)
	if rng.randf() < 0.5:
		kinds.reverse()
	var built := ""
	var shadows := ""
	for i in 2:
		var x := rng.randf_range(182, 206) if i == 0 else rng.randf_range(946, 970)
		built += [_portal(x), _tribar(x), _stairs(x)][kinds[i]]
		shadows += '<g transform="translate(%.1f 205) scale(1 .42)">%s</g>' % [x, contact(0, 0, [127, 164, 188][kinds[i]], "#33244f", .21)]
	s += built + _slab() + shadows + _joints()
	s += strew(["crack", "speck", "glint", "glint", "vein"], 64, 218, 572, 0.95)
	return s + _marble()


## Suelo con el canto roto por delante y por detrás.
func _slab() -> String:
	var far_edge := "M-200 206"
	var x := -200.0
	while x < 1352.0:
		x += rng.randf_range(24, 70)
		far_edge += "L%.0f %.1f" % [x, rng.randf_range(199, 204)]
	var tops: Array[Vector2] = []
	x = 1372.0
	while x > -210.0:
		tops.append(Vector2(x, rng.randf_range(585, 595)))
		x -= rng.randf_range(34, 90)
	tops.append(Vector2(-210, 590))
	var near_edge := ""
	var under := ""
	var faces := ["", ""]
	var bottoms: Array[Vector2] = []
	for p in tops:
		near_edge += "L%.0f %.1f" % [p.x, p.y]
		bottoms.append(Vector2(p.x + rng.randf_range(-8, 8), p.y + rng.randf_range(32, 48)))
	for i in range(tops.size() - 1, -1, -1):
		under = "L%.0f %.1f" % [bottoms[i].x, bottoms[i].y] + under
	for i in tops.size() - 1:
		if i % 2 == 0:
			faces[int(i % 4 == 0)] += "M%.0f %.1fL%.0f %.1fL%.0f %.1fL%.0f %.1fZ" % [tops[i].x, tops[i].y, tops[i + 1].x, tops[i + 1].y, bottoms[i + 1].x, bottoms[i + 1].y, bottoms[i].x, bottoms[i].y]
	var s := '<path fill="%s" stroke="#271a34" stroke-width="4" stroke-linejoin="round" d="M1372 580%sL-210 580Z"/>' % [_p.side[1], under]
	s += '<path fill="%s" d="%s"/><path fill="%s" d="%s"/>' % [_p.side[0], faces[0], _p.side[2], faces[1]]
	# Estratos de la piedra a la vista.
	for band: Array in [[0.16, 0.24, "#fff", ".20"], [0.52, 0.72, "#1c1033", ".20"], [0.72, 0.76, "#fff", ".16"]]:
		var ahead := ""
		var back := ""
		for i in tops.size():
			var a := tops[i].lerp(bottoms[i], band[0])
			var b := tops[i].lerp(bottoms[i], band[1])
			ahead += "%s%.0f %.1f" % ["M" if i == 0 else "L", a.x, a.y]
			back = "L%.0f %.1f" % [b.x, b.y] + back
		s += '<path fill="%s" opacity="%s" d="%s%sZ"/>' % [band[2], band[3], ahead, back]
	s += '<path fill="url(#slab)" stroke="#271a34" stroke-width="3.5" stroke-linejoin="round" d="%sL1372 206%sZ"/>' % [far_edge, near_edge]
	s += '<path fill="none" stroke="#fff4e0" stroke-width="2.200" stroke-linejoin="round" opacity=".55" transform="translate(0 -3.500)" d="M%s"/>' % near_edge.substr(1)
	s += '<path fill="url(#rim)" d="M-200 206H1352V246H-200Z"/>'
	if turn == 1: # El borde se abre y por dentro hay luz.
		var kept := rng.state
		var light := ""
		for i in range(1, tops.size() - 1):
			if i % 2 == 0:
				light += _fissure(tops[i], -1.0, rng.randf_range(0.45, 0.8)) + _fissure(tops[i], 1.0, 0.8)
		for i in 9:
			light += _fissure(Vector2(-150.0 + i * 170.0 + rng.randf_range(-60, 60), 205), 1.0, 0.6)
		s += '<path fill="none" stroke="%s" stroke-width="7" stroke-linejoin="round" opacity=".16" d="%s"/><path fill="#fff1c4" stroke="#7a4a55" stroke-width="1.8" stroke-linejoin="round" d="%s"/>' % [_p.gold, light, light]
		rng.state = kept
	return s


## Grieta afilada que nace en `p` y serpentea hacia dentro (`way` -1 sube, 1 baja).
func _fissure(p: Vector2, way: float, k: float) -> String:
	var left := "M%.1f %.1f" % [p.x - 7 * k, p.y]
	var right := ""
	var x := p.x
	var lean := rng.randf_range(-9, 9)
	for i in range(1, 5):
		x += (lean + (5.0 if i % 2 else -5.0)) * k
		var half := (5.5 - i * 1.3) * k
		var y := p.y + way * i * 7.5 * k
		left += "L%.1f %.1f" % [x - maxf(half, 0.0), y]
		right = "L%.1f %.1f" % [x + maxf(half, 0.0), y] + right
	return left + right + "L%.1f %.1fZ" % [p.x + 7 * k, p.y]


## Vetas de mármol pulido. Las bandas se deshilachan en hebras y pequeños granos de mineral.
func _marble() -> String:
	var s := ""
	for patch: Array in [[-176, 274, 1.3, -6], [301, 232, -.88, 3], [766, 286, 1.2, -8], [1127, 227, .72, 4],
			[49, 435, -1.05, -11], [498, 373, .74, -6], [950, 464, -1.4, -10], [-191, 556, .83, 2], [334, 537, 1.36, -4], [1142, 554, .9, 3]]:
		var y: float = patch[1]
		var k: float = patch[2] * depth(y)
		s += '<g transform="translate(%.1f %.1f) rotate(%d) scale(%.2f %.2f)">' % [patch[0] + rng.randf_range(-40, 40), y, patch[3], absf(k), k * rng.randf_range(.66, 1.1)]
		s += '<path fill="%s" opacity=".075" d="M-67 15C40 -18 88 16 153 -14S284 -9 404 -33Q339 -11 249 -14C162 -17 173 24 68 11Q9 4 -67 15Z"/>' % _p.side[1]
		s += '<path fill="#fff5ec" opacity=".105" d="M-22 8C61 -12 95 14 150 -16S266 -7 355 -28Q288 -10 236 -20C164 -32 160 9 101 5Q38 -1 -22 8ZM102 16Q138 13 173 -5Q143 18 102 16Z"/>'
		var flakes := ""
		for i in rng.randi_range(3, 8):
			var x := rng.randf_range(92, 178)
			flakes += "M%.1f %.1fl5 -2 6 1 -8 2Z" % [x, 47 - x * .32 + rng.randf_range(-6, 6)]
		s += '<path fill="#fff5ec" opacity=".17" d="%s"/></g>' % flakes
	return s


## Juntas en perspectiva y, grabados muy suaves, un reloj, el ojo, las fases de la luna y dos constelaciones.
func _joints() -> String:
	var cols := ""
	var rows := ""
	var shades := ["", ""]
	var vs: Array[float] = [-40.0, 190.0, 440.0, 720.0, 1030.0, 1380.0, 1770.0, 2140.0]
	for r in vs.size() - 1:
		var a := ground(0, vs[r])
		if r > 0: # Juntas gastadas: se borran a trozos y no compiten con la cuadrícula.
			var x := -200.0
			while x < 1352.0:
				var w := rng.randf_range(120, 330)
				rows += "M%.0f %.1fh%.0f" % [x, a.y, w]
				x += w + rng.randf_range(16, 90)
		var shift := 118.0 if r % 2 else 0.0
		for k in range(-9, 10):
			var u := k * 236.0 + shift
			var p := ground(u, vs[r])
			var q := ground(u, vs[r + 1])
			if maxf(p.x, q.x) < -200.0 or minf(p.x, q.x) > 1352.0:
				continue
			if rng.randf() < 0.62:
				cols += "M%.1f %.1fL%.1f %.1f" % [p.x, p.y, q.x, q.y]
			if rng.randf() < 0.2:
				var p2 := ground(u + 236.0, vs[r])
				var q2 := ground(u + 236.0, vs[r + 1])
				shades[rng.randi() % 2] += "M%.1f %.1fL%.1f %.1fL%.1f %.1fL%.1f %.1fZ" % [p.x, p.y, q.x, q.y, q2.x, q2.y, p2.x, p2.y]
	var s := '<path fill="#fff" opacity=".055" d="%s"/><path fill="#33244f" opacity=".04" d="%s"/>' % shades
	s += '<path fill="none" stroke="#453759" stroke-width="2" stroke-linecap="round" opacity=".145" d="%s"/><path fill="none" stroke="#fff" stroke-width="1.300" stroke-linecap="round" opacity=".17" transform="translate(1.500 1.800)" d="%s"/>' % [rows + cols, rows + cols]
	# Reflejos satinados en media luna, siempre con la misma luz.
	for i in 5:
		s += '<path fill="#fff" opacity=".09" transform="translate(%.0f %.0f) scale(%.2f)" d="M-120 10Q-60 -22 60 -18Q110 -16 132 -4Q40 -12 -30 0Q-80 8 -120 10Z"/>' % [rng.randf_range(-60, 1210), 250.0 + i * 72.0 + rng.randf_range(-16, 16), rng.randf_range(0.7, 1.3)]
	# Esfera de reloj grabada: anillos, doce marcas y dos agujas que no coinciden con ninguna hora.
	for i in 5:
		var k := 1.0 + i * 0.62
		s += '<ellipse cx="576" cy="%.0f" rx="%.0f" ry="%.0f" fill="none" stroke="%s" stroke-width="%.1f" opacity=".%d"/>' % [382 + i * 5, 128 * k, 44 * k, "#fff6dc" if i % 2 == 0 else "#4a3b6b", 3.0 - i * 0.2, 22 - i * 2 if i % 2 == 0 else 13]
	var marks := ""
	for i in 60:
		var a := TAU * i / 60.0
		var u := Vector2(cos(a), sin(a) * 0.344)
		var p := Vector2(576, 398) + u * 400.0
		var q := Vector2(576, 395) + u * (352.0 if i % 5 == 0 else 386.0)
		var side := Vector2(-sin(a), cos(a) * 0.344) * (5.0 if i % 5 == 0 else 1.2)
		marks += "M%.1f %.1fL%.1f %.1fL%.1f %.1fZ" % [p.x - side.x, p.y - side.y, p.x + side.x, p.y + side.y, q.x, q.y]
	s += '<path fill="#4a3b6b" opacity=".15" d="%s"/>' % marks
	# En el centro, el mismo ojo grabado; alrededor, las fases de la luna y constelaciones que cruzan la losa.
	var o := Vector2(576, 383)
	s += '<g fill="none" stroke-linecap="round" stroke-linejoin="round" transform="translate(%.0f %.0f)">' % [o.x, o.y]
	for ink: Array in [["#4a3b6b", ".20", 0.0], ["#fff6dc", ".24", 1.8]]:
		s += '<g stroke="%s" stroke-width="2.200" opacity="%s" transform="translate(0 %.1f)"><path d="M-104 0Q0 -58 104 0Q0 46 -104 0Z"/><ellipse cy="-2" rx="36" ry="19"/><ellipse cy="-2" rx="17" ry="9"/><path d="M-126 -14L-108 -8M-92 -30L-80 -20M-50 -40L-44 -30M0 -44V-33M50 -40L44 -30M92 -30L80 -20M126 -14L108 -8"/></g>' % ink
	s += "</g>"
	for i in 8:
		var a := TAU * (i + 0.5) / 8.0
		var p := Vector2(576, 392) + Vector2(cos(a), sin(a) * 0.344) * 282.0
		var fill := 15.0 * cos(TAU * i / 8.0)
		var k := 0.85 + 0.25 * sin(a)
		s += '<g transform="translate(%.1f %.1f) scale(%.2f %.2f)"><circle r="15" fill="#4a3b6b" opacity=".12"/><path fill="#fff6dc" opacity=".30" d="M0 -15A15 15 0 0 %d 0 15A%.1f 15 0 0 %d 0 -15Z"/></g>' % [p.x, p.y, k, k * 0.52, int(i < 4), absf(fill), int((fill > 0.0) != (i < 4))]
	for side: float in [-1.0, 1.0]:
		var d := ""
		var x := 576.0 + side * 470.0
		for i in 6:
			var p := Vector2(x + side * rng.randf_range(-30, 120), 232.0 + i * 62.0 + rng.randf_range(-16, 16))
			d += "%s%.0f %.0f" % ["M" if d == "" else "L", p.x, p.y]
			s += '<use xlink:href="#glint" transform="translate(%.0f %.0f) scale(%.2f)"/>' % [p.x, p.y, 1.3 * depth(p.y)]
		s += '<path fill="none" stroke="#fff6dc" stroke-width="1.600" stroke-dasharray="8 6" opacity=".30" d="%s"/>' % d
	return s


## Arcos encajados: por el hueco se ve otro de los mundos del juego.
func _portal(x: float) -> String:
	var worlds := [
		["#7fd0ee", "#fff3c0", "#8fbf63", "#d9ab66", '<path fill="#f3e6cc" stroke="#6b4a3a" stroke-width="1.500" d="M-13 -9L-10 -31H-1L2 -9Z"/><path fill="#c9553f" d="M-11.500 -31L-5.500 -38L.5 -31Z"/><path stroke="#6b4a3a" stroke-width="2.400" stroke-linecap="round" d="M-5.500 -29L-17 -40M-5.500 -29L6 -18M-5.500 -29L6 -40M-5.500 -29L-17 -18"/><path fill="#5d8f45" d="M10 -8L15 -22L20 -8Z"/>'],
		["#a9d8f0", "#ffffff", "#e8f4fa", "#c3dbe8", '<path fill="#5c84a0" d="M10 -14L16 -36L22 -14ZM-22 -16L-18 -30L-13 -16Z"/><path fill="#c74a36" stroke="#4a2230" stroke-width="1.500" d="M-15 -8V-22H-6V-18H7V-8Z"/><path fill="#f5b556" stroke="#4a2230" stroke-width="1.300" d="M2 -18V-26H6V-18ZM-13 -20H-8V-15H-13Z"/><g fill="#3a3346"><circle cx="-10" cy="-7" r="3.600"/><circle cx="-1" cy="-7" r="3"/><circle cx="6" cy="-7" r="3"/></g><path fill="#fff" d="M4 -31a4 4 0 1 0 6 -4a5 5 0 1 0 6 -5a4 4 0 0 0 -8 0a5 5 0 0 0 -4 9Z"/>'],
		["#f7c777", "#fff1c4", "#e2a457", "#c98544", '<path fill="#b5654f" stroke="#7a3d3c" stroke-width="1.500" d="M-21 -8V-30Q-16 -40 -2 -38Q12 -39 13 -26V-8H3V-20Q2 -28 -5 -28Q-11 -28 -11 -18V-8Z"/><path fill="#5e8a62" stroke="#31543f" stroke-width="1.300" d="M16 -7V-24Q18.500 -28 21 -24V-7Z"/>'],
	]
	var world: Array = worlds[rng.randi() % 3]
	var s := '<g transform="translate(%.0f 205)" stroke="#271a34" stroke-width="3" stroke-linejoin="round">' % x
	for k: float in [1.0, 0.78, 0.6]:
		var w := 62.0 * k
		s += '<path fill="%s" d="M%.1f -5V%.1fA%.1f %.1f 0 0 1 %.1f %.1fV-5Z"/>' % [_p.stone[0] if k != 0.78 else _p.stone[2], -w, -72 * k, w, w, w, -72 * k]
		s += '<path stroke="none" fill="#3d2458" opacity=".22" d="M%.1f -6V%.1fA%.1f %.1f 0 0 0 %.1f %.1fA%.1f %.1f 0 0 1 %.1f %.1fV-6Z"/>' % [w - 9 * k, -72 * k, w - 9 * k, w - 9 * k, w * 0.1, -72 * k - w + 9 * k, w - 1.5, w - 1.5, w - 1.5, -72 * k]
		s += '<path fill="none" stroke="#fff8ea" stroke-width="2" stroke-linecap="round" opacity=".7" d="M%.1f -14V%.1fA%.1f %.1f 0 0 1 %.1f %.1f"/>' % [-w + 3.4, -72 * k, w - 3.4, w - 3.4, -w * 0.28, -72 * k - w * 0.90]
	s += '<path fill="%s" d="M-28 -4V-42A28 28 0 0 1 28 -42V-4Z"/><g stroke="none"><circle cx="9" cy="-52" r="8" fill="%s"/><path fill="%s" d="M-26.500 -24L-10 -36L4 -26L14 -33L26.500 -22V-5.500H-26.500Z"/><path fill="%s" d="M-26.500 -10Q0 -15 26.500 -9V-5.500H-26.500Z"/>%s</g>' % world
	s += '<path fill="none" stroke="#fff" stroke-width="3" stroke-linecap="round" opacity=".45" d="M-20 -40A21 21 0 0 1 -8 -58"/>'
	for i in 7:
		var a := PI + PI * (i + 0.5) / 7.0
		if i != 3:
			s += '<path stroke-width="1.800" d="M%.1f %.1fL%.1f %.1f"/>' % [cos(a) * 50, -72 + sin(a) * 50, cos(a) * 61, -72 + sin(a) * 61]
	s += '<path stroke-width="1.800" d="M-61 -52H-50M-61 -30H-50M50 -52H61M50 -30H61"/>'
	s += '<path fill="%s" d="M-9 -138H9L6 -119H-6Z"/><path stroke="none" fill="#fff" opacity=".5" d="M-7 -136H-2L-3 -121H-5Z"/>' % _p.gold
	return s + "</g>"


## Triángulo imposible, levantado como un monumento.
func _tribar(x: float) -> String:
	var n: Array[Vector2] = []
	for i in 3:
		n.append(Vector2.from_angle(PI * 0.5 + TAU * i / 3.0))
	var d := [12.0, 27.0, 42.0]
	var face := [[_p.stone[0], _p.stone[1]], [_p.gold, "#c98f45"], [_p.stone[2], _p.side[1]]]
	var s := '<g transform="translate(%.0f 172)" stroke="#271a34" stroke-width="3" stroke-linejoin="round">' % x
	for i in 3:
		var j := (i + 1) % 3
		var k := (i + 2) % 3
		var path := ""
		for q: Array in [[i, 2, k, 1], [i, 2, j, 1], [i, 1, j, 2], [i, 1, k, 0], [k, 0, j, 0], [k, 1, j, 0]]:
			var a: Vector2 = n[q[0]]
			var b: Vector2 = n[q[2]]
			var det := a.cross(b)
			var p := Vector2(d[q[1]] * b.y - d[q[3]] * a.y, a.x * d[q[3]] - b.x * d[q[1]]) / det
			path += ("M" if path == "" else "L") + "%.1f %.1f" % [p.x, p.y - 6]
		s += '<path fill="%s" d="%sZ"/>' % [face[i][0], path]
		# Veta de la piedra y una junta por cara.
		var along := n[i].orthogonal()
		var line := func(from: float, to: float, depth_a: float, depth_b: float) -> String:
			var p := n[i] * depth_a + along * from + Vector2(0, -6)
			var q := n[i] * depth_b + along * to + Vector2(0, -6)
			return "M%.1f %.1fL%.1f %.1f" % [p.x, p.y, q.x, q.y]
		s += '<path fill="none" stroke="%s" stroke-width="1.700" stroke-linecap="round" d="%s"/>' % [face[i][1], line.call(-34, -8, 38, 38) + line.call(-28, 2, 33, 32) + line.call(14, 34, 37, 38) + line.call(10, 26, 32, 32)]
		s += '<path fill="none" stroke-width="2" d="%s"/>' % (line.call(-14 + i * 9, -14 + i * 9, 27.5, 41.5) as String)
	return s + "</g>"


## Dos escaleras que comparten peldaños: una sube a un arco y la otra cuelga del revés.
func _stairs(x: float) -> String:
	var s := '<g transform="translate(%.0f 207)" stroke="#271a34" stroke-width="2.6" stroke-linejoin="round">' % x
	var d := "M-96 0"
	var tread := ""
	var shine := ""
	var rail := ""
	for i in 8:
		var at := Vector2(-96 + i * 17, -(i + 1) * 11)
		d += "V%.0fH%.0f" % [at.y, at.x + 17]
		tread += "M%.0f %.0fh17l6 -5h-17z" % [at.x, at.y]
		shine += "M%.0f %.0fh11" % [at.x + 5.5, at.y - 3.4]
		if i % 2 == 0:
			rail += "M%.0f %.0fv-17" % [at.x + 12, at.y - 4]
	s += '<path fill="%s" d="%sV-74L-62 0Z"/><path stroke="none" fill="#3d2458" opacity=".24" d="M-60 -1L40 -73V-60L-34 -1Z"/><path fill="none" stroke-width="1.500" opacity=".55" d="M-66 -9L-50 -9M-45 -26H-24M-28 -40H-6M-10 -56H14"/>' % [_p.stone[1], d]
	s += '<path fill="%s" d="%s"/><path fill="none" stroke="#fff8ea" stroke-width="1.700" stroke-linecap="round" d="%s"/>' % [_p.stone[0], tread, shine]
	s += '<path fill="none" stroke-width="5" stroke-linecap="round" d="%sM-84 -32L35 -109V-90"/><path fill="none" stroke="%s" stroke-width="2.200" stroke-linecap="round" d="%sM-84 -32L35 -109V-90"/>' % [rail, _p.gold, rail]
	s += '<path fill="%s" d="M36 -88H98V-78H36Z"/><path stroke="none" fill="#fff8ea" opacity=".6" d="M38 -86.500H92V-84.500H38Z"/><path fill="%s" d="M44 -88V-122A20 20 0 0 1 84 -122V-88Z"/><path stroke="none" fill="#3d2458" opacity=".22" d="M77 -89V-122Q76 -136 64 -140.500A19 19 0 0 1 82.500 -122V-89Z"/>' % [_p.stone[1], _p.stone[0]]
	s += '<path fill="none" stroke="#fff8ea" stroke-width="2" stroke-linecap="round" opacity=".8" d="M47.500 -94V-122A16.500 16.500 0 0 1 58 -137.500"/><path fill="%s" stroke-width="2.200" d="M53 -88V-120A11 11 0 0 1 75 -120V-88Z"/><path stroke="none" fill="#fff6d0" d="M57 -89V-118A8 8 0 0 1 63 -126Q61 -108 65 -89Z"/>' % _p.gold
	var u := "M98 -78"
	var under := ""
	for i in 5:
		u += "V%dH%d" % [-78 + (i + 1) * 11, 98 - (i + 1) * 13]
		under += "M%d %dh-10" % [96 - i * 13, -78 + (i + 1) * 11 - 2]
	return s + '<path fill="%s" d="%sL46 -78Z"/><path stroke="#fff8ea" stroke-width="1.300" opacity=".35" d="%s"/></g>' % [_p.stone[2], u, under]


# ================================================================ lo que se mueve

func build() -> void:
	# Cuentas doradas que recorren los dos aros, mayores cuanto más cerca pasan.
	var a := _orbit(0)
	var b := _orbit(1)
	motes(piece("cuenta", Vector2(48, 48), '<circle cx="24" cy="24" r="19" fill="#e8b552" stroke-width="6"/><path stroke="none" fill="#b97a35" d="M39 14A17 17 0 0 1 10 33Q34 36 39 14Z"/><circle cx="24" cy="24" r="7" fill="#fff0b8" stroke="#8a5a2c" stroke-width="3"/><circle stroke="none" cx="17" cy="31" r="4" fill="#fffbe6"/>'), 21, """
	bool wide = i >= 9.0;
	float w = wide ? i * 0.5236 - seconds * 0.05 : i * 0.6981 + seconds * 0.07;
	vec2 r = wide ? vec2(%.1f, %.1f) : vec2(%.1f, %.1f);
	float tilt = wide ? %.4f : %.4f;
	vec2 q = vec2(cos(w) * r.x, sin(w) * r.y - 1.0);
	at = vec2(%.1f, 92.0) + vec2(q.x * cos(tilt) - q.y * sin(tilt), q.x * sin(tilt) + q.y * cos(tilt));
	size = 13.0 + 3.0 * sin(w);
""" % [b.radius.x, b.radius.y, a.radius.x, a.radius.y, b.tilt, a.tilt, _eye_x], far)
	_moon = sprite(piece("luna", Vector2(64, 64), '<circle cx="32" cy="32" r="27" fill="#8fd0c0"/><path stroke="none" fill="#4a9a98" d="M54 18A26 26 0 0 1 12 48Q46 52 54 18Z"/><path stroke="none" fill="#c9f0dc" d="M10 26Q15 11 31 9Q18 16 15 30Z"/><g stroke="#4a9a98" stroke-width="2.500" fill="#6fb8ae"><circle cx="26" cy="27" r="6"/><circle cx="41" cy="38" r="4.500"/><circle cx="42" cy="20" r="3"/><circle cx="25" cy="44" r="3.500"/></g>', 6.0), Vector2.ZERO, 24, far)
	_isles_up()
	_lids()
	_eye = surface(Rect2(Vector2(_eye_x, 92) - EYE * 0.5, EYE), _eye_code(), far)
	_first_side = -1.0 if rng.randf() < 0.5 else 1.0
	_toy_drift()
	# Polvo que cae en espiral hacia el ojo.
	motes(FxArt.tex("disco"), 26, """
	float k = fract(r1 + seconds * (0.010 + 0.010 * r2));
	float a = r2 * 6.283 + k * 2.6 + i;
	float r = mix(900.0, 190.0, k);
	at = vec2(%.1f + cos(a) * r, 92.0 + sin(a) * r * 0.42);
	size = 2.0 + 3.4 * r1;
	alpha = smoothstep(0.0, 0.2, k) * (1.0 - smoothstep(0.8, 1.0, k)) * (0.65 + 0.35 * sin(seconds * 0.8 + i));
""" % _eye_x, far, _p.star)
	motes(FxArt.tex("disco"), 18, """
	at = vec2(mod(r1 * 1560.0 + seconds * (4.0 + 5.0 * r2), 1560.0) - 200.0, 592.0 + mod(r2 * 170.0 - seconds * 5.0, 170.0) + sin(seconds * 0.5 + i) * 6.0);
	size = 2.0 + 2.8 * r1;
	alpha = 0.6 * (0.5 + 0.5 * sin(seconds * 0.7 + i * 2.1));
""", near, _p.star)


## Párpados y pestañas: el ojo está vivo, así que lo rodea piel con pliegues.
func _lids() -> void:
	var skin := Color("735c9e") if turn == 0 else Color("a04d70")
	var hue := func(k: float) -> String:
		return "#" + (skin.lightened(k) if k > 0.0 else skin.darkened(-k)).to_html(false)
	var lashes := ""
	for i in 13:
		var u := -0.9 + i * 0.15
		var root := Vector2(u * 246.0, -98.0 * (1.0 - u * u) + 3.0)
		var tip := root + Vector2(u * 40.0 + 5.0 * (i % 2), -20.0 - 9.0 * (1.0 - absf(u)))
		var bow := root.lerp(tip, 0.5) + Vector2(-7.0 * signf(u), 5.0)
		lashes += "M%.1f %.1fQ%.1f %.1f %.1f %.1fQ%.1f %.1f %.1f %.1fZ" % [root.x - 6.0, root.y, bow.x - 3.0, bow.y, tip.x, tip.y, bow.x + 4.0, bow.y + 1.0, root.x + 6.0, root.y]
	var body := '<g transform="translate(280 136)"><path fill="#271a34" stroke-width="3" d="%s"/>' % lashes
	body += '<path fill="%s" stroke-width="6" d="M-262 6Q-236 -8 -214 -28Q0 -188 214 -28Q236 -8 262 6Q236 12 214 28Q0 158 -214 28Q-236 12 -262 6Z"/>' % hue.call(0.0)
	body += '<path stroke="none" fill="%s" d="M-256 5Q-232 -8 -212 -27Q-30 -166 160 -61Q0 -136 -196 -21Q-226 2 -256 5Z"/>' % hue.call(0.24)
	body += '<path stroke="none" fill="%s" d="M256 7Q234 13 212 27Q0 154 -210 27L-196 22Q0 128 200 14Q232 2 256 7Z"/>' % hue.call(-0.24)
	body += '<path stroke="%s" stroke-width="3" d="M-222 -8Q-120 -92 10 -97Q130 -92 224 -6M-150 47Q0 108 152 45M-96 74Q0 92 92 74"/>' % hue.call(-0.42)
	body += '<path stroke="%s" stroke-width="2.500" d="M-206 -28Q-120 -96 -20 -108M-150 -58Q-90 -88 -40 -94"/></g>' % hue.call(0.45)
	sprite(piece("parpados%d" % turn, Vector2(560, 240), body), Vector2(_eye_x, 76), 560, far)


func _eye_code() -> String:
	var tint := ["vec3(0.97,0.93,0.98)", "vec3(0.70,0.62,0.84)", "vec3(0.96,0.80,0.45)", "vec3(0.90,0.52,0.36)", "vec3(0.45,0.36,0.62)", "vec3(0.36,0.28,0.53)"]
	if turn == 1:
		tint = ["vec3(1.0,0.92,0.86)", "vec3(0.90,0.62,0.66)", "vec3(1.0,0.66,0.52)", "vec3(0.80,0.24,0.38)", "vec3(0.56,0.25,0.43)", "vec3(0.38,0.15,0.32)"]
	return """shader_type canvas_item;
uniform float seconds;
uniform float lid = 1.0;
uniform float pupil = 1.0;
uniform vec2 look = vec2(0.0);
const vec3 INK = vec3(0.13, 0.08, 0.19);
void fragment() {
	vec2 p = (UV - 0.5) * vec2(%d.0, %d.0);
	float k = 1.0 - (p.x * p.x) / 47961.0;
	float slope = 1.0 / sqrt(1.0 + p.x * p.x * 0.00006);
	float top = -84.0 * k;
	float low = 66.0 * k;
	float shut = 26.0 * k;
	float up = mix(shut, top, lid);
	float down = mix(shut, low, lid);
	float whole = min(p.y - top, low - p.y) * slope;
	float gap = min(p.y - up, down - p.y) * slope;
	// Globo en tres tonos y sombra bajo el párpado.
	vec3 white = %s;
	vec3 shade = %s;
	float round_x = p.y + abs(p.x) * 0.30 + p.x * 0.06;
	vec3 c = mix(white, mix(white, shade, 0.5), smoothstep(26.0, 28.0, round_x));
	c = mix(c, shade, smoothstep(58.0, 60.0, round_x));
	c = mix(c, c * 0.74, 1.0 - smoothstep(10.0, 12.0, p.y - up));
	c = mix(c, vec3(0.93, 0.60, 0.62), 0.8 * (1.0 - smoothstep(9.0, 10.5, length((p - vec2(-203.0, 1.0)) * vec2(0.8, 1.3)))));
	// El iris es el eclipse: corona de llamas, anillo de luz y disco oscuro.
	vec2 q = p - look * vec2(86.0, 9.0) + vec2(0.0, 8.0);
	float r = length(q);
	float a = atan(q.y, q.x) + seconds * 0.05;
	float light = dot(q / max(r, 1.0), vec2(-0.6, -0.8));
	float flare = 64.0 + 4.5 * sin(a * 9.0 + seconds * 0.22) + 3.0 * sin(a * 14.0 - seconds * 0.3);
	vec3 gold = %s;
	vec3 deep = %s;
	c = mix(c, c * 0.78, 1.0 - smoothstep(flare + 6.0, flare + 8.0, length(q - vec2(5.0, 6.0))));
	c = mix(c, INK, 1.0 - smoothstep(flare + 2.0, flare + 4.0, r));
	float fiber = sin(a * 26.0 + sin(r * 0.16) * 1.4) + 0.6 * sin(a * 17.0 - r * 0.07);
	vec3 enamel = mix(deep, gold, smoothstep(-0.55, -0.35, fiber));
	enamel = mix(enamel, mix(gold, vec3(1.0, 0.97, 0.86), 0.65), smoothstep(0.75, 0.95, fiber));
	enamel = mix(enamel, deep * 0.8, 1.0 - smoothstep(51.0, 55.0, r));
	enamel *= 1.0 + 0.16 * smoothstep(-0.1, 0.1, light) - 0.16 * (1.0 - smoothstep(-0.55, -0.35, light));
	c = mix(c, enamel, 1.0 - smoothstep(flare - 1.0, flare + 0.5, r));
	c = mix(c, INK, 1.0 - smoothstep(49.5, 51.0, r));
	c = mix(c, mix(gold * 0.72, mix(gold, vec3(1.0), 0.6), smoothstep(-0.25, 0.25, light)), 1.0 - smoothstep(47.0, 48.5, r));
	c = mix(c, INK, 1.0 - smoothstep(40.5, 42.0, r));
	c = mix(c, vec3(0.24, 0.16, 0.36), (1.0 - smoothstep(34.0, 35.5, length(q - vec2(3.0, 4.0)))));
	c = mix(c, INK * 0.8, 1.0 - smoothstep(25.0 * pupil, 25.0 * pupil + 1.5, r));
	vec2 bead = q - 44.0 * vec2(cos(seconds * 0.16 - 0.9), sin(seconds * 0.16 - 0.9));
	c = mix(c, vec3(1.0, 0.98, 0.90), 1.0 - smoothstep(6.5, 8.0, length(bead)));
	c = mix(c, vec3(1.0), 0.95 * (1.0 - smoothstep(7.5, 9.0, length(q + vec2(15.0, 17.0)))));
	c = mix(c, vec3(1.0), 0.55 * (1.0 - smoothstep(3.0, 4.5, length(q - vec2(14.0, 15.0)))));
	// Brillo húmedo: no se mueve con la pupila.
	float glass = (1.0 - smoothstep(0.98, 1.0, length((p - vec2(-14.0, 6.0)) / vec2(196.0, 72.0)))) * smoothstep(0.98, 1.0, length((p - vec2(4.0, 18.0)) / vec2(200.0, 76.0)));
	c = mix(c, vec3(1.0), 0.55 * glass * step(p.x + p.y * 1.4, -78.0));
	// Párpado con su pliegue.
	vec3 lit = %s;
	vec3 dim = %s;
	vec3 skin = mix(mix(lit, vec3(1.0), 0.14), lit, smoothstep(-2.0, 0.0, p.y - mix(up, top, 0.62)));
	skin = mix(skin, dim, smoothstep(-1.0, 1.0, p.y - mix(up, top, 0.20) + 2.0));
	float fold = abs(p.y - mix(up, top, 0.62)) * slope;
	skin = mix(skin, INK, 0.55 * (1.0 - smoothstep(1.0, 2.2, fold)) * step(lid, 0.93) * (1.0 - smoothstep(110.0, 172.0, abs(p.x))));
	c = mix(c, skin, 1.0 - smoothstep(-0.7, 0.7, gap));
	c = mix(c, INK, 1.0 - smoothstep(3.0, 4.4, abs(gap)));
	c = mix(c, INK, 1.0 - smoothstep(4.0, 5.4, whole));
	COLOR = vec4(c, smoothstep(-0.8, 0.8, whole));
}""" % ([int(EYE.x), int(EYE.y)] + tint)


const SOLDIER := '<g transform="translate(%d %d) scale(%s 1)" stroke-width="3"><ellipse cx="3" cy="1" rx="13" ry="4" fill="#271a34" fill-opacity=".32" stroke="none"/><path fill="%s" d="M-6 0V-13H6V0ZM-8 -13V-25H8V-13Z"/><circle cx="0" cy="-30" r="7" fill="#e6b58c"/><path fill="%s" d="M-10 -31Q-9 -42 0 -42T10 -31Z"/><path stroke="#fff" stroke-opacity=".55" stroke-width="2" d="M-5.500 -35Q-4 -39 0 -39"/><path stroke-width="4" d="M2 -20H18"/></g>'


## Otros mundos del juego en miniatura, a la deriva: pradera, desierto, volcán y una copia de este mismo.
func _isles_up() -> void:
	var team := func(x: int, y: int, foe: bool) -> String:
		return SOLDIER % [x, y, "-1" if foe else "1", "#54688f" if foe else "#79a05c", "#3f5079" if foe else "#557a41"]
	var island := func(top: String, lip: String, path: String) -> String:
		return '<path fill="%s" d="M10 178L38 214L74 222L104 262L140 236L172 290L206 240L238 252L270 212L322 208L350 178Z"/><path stroke="none" fill="%s" d="M172 286L204 238L236 249L268 210L318 206L343 181H196Z"/><path stroke="none" fill="%s" d="M20 183L42 210L70 218L62 190ZM106 256L138 232L132 200L98 214Z"/><path fill="%s" d="M10 170H350L342 184L322 180L304 192L282 182L250 186L226 198L204 183L168 186L148 200L122 184L92 187L72 196L52 183L24 187Z"/><path fill="%s" d="M66 124H294L350 172H10Z"/><path stroke="none" fill="%s" d="M96 128H150L118 169H40Z"/><path stroke="#fff" stroke-opacity=".55" stroke-width="3" d="M70 128H250"/>' % [
				_p.side[0], _p.side[2], "#" + Color(_p.side[0]).lightened(0.18).to_html(false), lip, top, path]
	var pine := func(x: int, y: int, k: float) -> String:
		return '<g transform="translate(%d %d) scale(%.2f)"><path fill="#7a4a35" stroke-width="4" d="M-5 0V-14H5V0Z"/><path fill="#3f8064" stroke-width="5" d="M-26 -10L0 -48L26 -10ZM-20 -34L0 -70L20 -34Z"/><path stroke="none" fill="#73b58a" d="M-19 -13L-1 -41L-3 -13ZM-13 -37L-1 -62L-3 -37Z"/></g>' % [x, y, k]
	var card := '<path fill="%s" d="M72 126V34H288V126Z"/><path stroke="none" fill="%s" d="M76 122V92Q180 70 284 92V122Z"/><path fill="#f6edfb" stroke-width="5" d="M112 78Q180 26 248 78Q180 116 112 78Z"/><circle cx="180" cy="74" r="20" fill="%s" stroke-width="5"/><circle cx="180" cy="74" r="8" fill="#271a34" stroke="none"/><circle cx="173" cy="67" r="4" fill="#fff" stroke="none"/><path stroke="none" fill="#fff" opacity=".22" d="M76 38H140L104 122H76Z"/>' % [_p.card[0], _p.card[1], _p.gold]
	var art := [
		piece("isla_ojo%d" % turn, Vector2(360, 300), card + island.call(_p.slab[0], _p.stone[2], _p.slab[1]) + team.call(84, 162, false) + team.call(134, 144, false) + team.call(236, 146, true) + team.call(286, 164, true), 6.0),
		piece("isla_pradera%d" % turn, Vector2(360, 300), pine.call(96, 130, 1.0) + pine.call(262, 128, 1.25) + pine.call(222, 130, 0.8) + island.call("#9cc768", "#b98749", "#e6c385") + team.call(100, 162, false) + team.call(170, 146, false) + team.call(268, 162, true), 6.0),
		piece("isla_desierto%d" % turn, Vector2(360, 300), '<path fill="#c9694f" d="M178 126V76Q182 46 226 48Q282 46 284 84V126H258V94Q256 74 232 74Q208 74 206 96V126Z"/><path stroke="none" fill="#eb9a6c" d="M182 122V78Q186 52 222 52Q198 60 194 84V122Z"/><path fill="#5e9468" stroke-width="5" d="M98 126V60Q108 48 118 60V84H130V70Q138 62 144 70V98H118V126Z"/><path stroke="#a6d39a" stroke-width="3" d="M105 118V66"/>' + island.call("#f0c078", "#a85f48", "#d99a58") + team.call(76, 162, false) + team.call(156, 150, false) + team.call(276, 158, true), 6.0),
		piece("isla_volcan%d" % turn, Vector2(360, 300), '<path fill="#8a5a58" d="M104 126L158 42H212L262 126Z"/><path stroke="none" fill="#5f3b48" d="M200 46H210L257 123H214Z"/><path stroke="none" fill="#b98274" d="M112 122L158 50L160 122Z"/><path fill="#ff9a45" stroke-width="5" d="M158 42Q185 32 212 42Q206 54 200 52Q198 78 190 80Q184 60 176 58Q172 68 168 54Q162 54 158 42Z"/><g fill="#efe4ee" stroke-width="5"><path d="M172 28Q160 26 164 14Q170 4 182 8Q192 -2 202 8Q214 10 210 22Q206 32 194 28Q184 34 172 28Z"/></g>' + island.call("#a99aa0", "#6b4a52", "#8d7f88") + team.call(70, 162, false) + team.call(226, 156, true) + team.call(292, 164, true), 6.0),
	]
	# [x, y, ancho, dibujo, boca abajo]; en la segunda ronda algunos han dado la vuelta.
	var spots := [[64, 74, 122, 1, 0], [262, 24, 84, 3, 0], [1088, 70, 124, 2, 0], [888, 24, 86, 0, 1], [334, 140, 50, 2, 0], [836, 146, 48, 1, 0], [-104, 52, 116, 0, 1], [1254, 96, 112, 3, 0], [150, -62, 104, 0, 0], [990, -64, 112, 1, 1]]
	if turn == 1:
		spots = [[64, 58, 122, 1, 1], [262, 30, 84, 3, 1], [1088, 62, 124, 2, 1], [888, 26, 86, 0, 0], [334, 144, 50, 2, 1], [836, 142, 48, 1, 1], [-104, 70, 116, 0, 0], [1254, 70, 112, 3, 1], [150, -62, 104, 0, 1], [990, -64, 112, 1, 0]]
	var shift := rng.randi() % 4
	for i in 2:
		_swarm.append(Node2D.new())
		far.add_child(_swarm[i])
	for i in spots.size():
		var d: Array = spots[i]
		var big := i < 4
		var at := Vector2(d[0] + rng.randf_range(-7, 7), d[1] + rng.randf_range(-6, 6))
		var s := sprite(art[(int(d[3]) + shift) % 4], at, float(d[2]) * rng.randf_range(0.95, 1.05), far if big else _swarm[i % 2])
		s.flip_v = d[4] == 1
		s.modulate = Color(_p.sky[2]).lerp(Color.WHITE, clampf(float(d[2]) / 120.0, 0.6, 1.0) if big else 0.62)
		if big:
			s.set_meta("home", at)
			_isles.append(s)


func _toy_drift() -> void:
	var art := [
		piece("dado", Vector2(120, 130), '<path fill="#fff4dc" d="M60 8L110 34V92L60 122L10 92V34Z"/><path stroke="none" fill="#d9c4cf" d="M60 64L107 37V90L60 118Z"/><path stroke="none" fill="#fffdf4" d="M60 12L104 35L60 59L16 35Z"/><path stroke="none" fill="#b79fb6" d="M100 42L107 37V90L60 118V108L98 86Z"/><path stroke-width="5" d="M12 35L60 63L108 35M60 63V120"/><g fill="#c8455a" stroke="none"><ellipse cx="60" cy="35" rx="11" ry="7"/><circle cx="26" cy="58" r="6"/><circle cx="46" cy="96" r="6"/><circle cx="76" cy="98" r="6"/><circle cx="94" cy="54" r="6"/><circle cx="85" cy="76" r="6"/></g>'),
		piece("peonza", Vector2(130, 150), '<path stroke-width="16" d="M65 12V40"/><path stroke="#d9a066" stroke-width="7" d="M65 14V40"/><path fill="#5aa58c" d="M10 56Q65 24 120 56Q112 98 65 138Q18 98 10 56Z"/><path stroke="none" fill="#3b7a72" d="M92 46Q108 50 116 57Q108 96 66 133Q98 86 92 46Z"/><path stroke="none" fill="#f5d07a" d="M14 66Q65 86 116 66Q112 80 102 92Q65 106 28 92Q18 80 14 66Z"/><path stroke="none" fill="#c98f45" d="M94 74Q108 71 116 66Q112 80 102 92Q92 96 84 98Q92 86 94 74Z"/><path stroke="none" fill="#fff" opacity=".6" d="M26 52Q44 40 62 40Q42 50 36 64Z"/>'),
		piece("bloque", Vector2(150, 120), '<path fill="#e58a4a" d="M12 52L60 34L138 52V92L92 112L12 90Z"/><path stroke="none" fill="#b8603a" d="M92 72L135 54V90L92 108Z"/><path stroke="none" fill="#f7b06c" d="M18 52L60 37L130 53L92 68Z"/><g fill="#f7b06c" stroke-width="5"><path d="M38 46V34A14 7 0 0 1 66 34V46A14 7 0 0 1 38 46ZM82 54V42A14 7 0 0 1 110 42V54A14 7 0 0 1 82 54Z"/><ellipse cx="52" cy="34" rx="14" ry="7"/><ellipse cx="96" cy="42" rx="14" ry="7"/></g>'),
		piece("reloj", Vector2(130, 150), '<circle cx="65" cy="18" r="11" stroke-width="14"/><circle cx="65" cy="18" r="11" stroke="#f5d07a" stroke-width="6"/><circle cx="65" cy="86" r="54" fill="#d9a066"/><path stroke="none" fill="#a86a42" d="M112 66A51 51 0 0 1 30 122A60 60 0 0 0 112 66Z"/><circle cx="65" cy="86" r="41" fill="#fff4dc" stroke-width="5"/><path stroke-width="6" d="M65 86V58M65 86L84 98M65 50V53M65 119V122M29 86H32M98 86H101"/>'),
	]
	# Los tres primeros se turnan delante del ojo; el reloj va a la deriva.
	for i in 3:
		_cast.append(art[(i + rng.randi() % 3) % 3] if i == 0 else art[(art.find(_cast[i - 1]) + 1) % 3])
	_actor = sprite(_cast[0], Vector2.ZERO, 44, far)
	var at := Vector2(576.0 + _first_side * 522.0 + rng.randf_range(-10, 10), 162)
	_clock = sprite(art[3], at, 32, far)
	_clock.set_meta("home", at)
	# Pedazos desprendidos del borde cercano. `motes` invierte el eje vertical, así que van dibujados del revés.
	var chunk := piece("pedazo%d" % turn, Vector2(200, 200), '<g transform="matrix(1 0 0 -1 0 160)"><path fill="%s" d="M12 34L60 16L150 20L188 40L166 78L118 88L92 110L58 84L28 72Z"/><path stroke="none" fill="%s" d="M20 35L61 20L149 24L180 40L110 48Z"/><path stroke="none" fill="%s" d="M112 50L182 43L163 75L117 84L94 104Z"/><path stroke="#fff" stroke-opacity=".5" stroke-width="4" d="M26 50L108 62"/></g>' % [_p.side[0], _p.slab[1], _p.side[2]])
	motes(chunk, 7, """
	at = vec2(-150.0 + i * 228.0 + (r1 - 0.5) * 120.0, 643.0 + 12.0 * r2 + sin(seconds * 0.5 + i * 1.9) * 4.0);
	size = 32.0 + 34.0 * r2;
	turn = sin(seconds * 0.33 + i * 2.7) * 0.10;
""", near)


func move(_delta: float) -> void:
	# El ojo vigila un juguete, entrecierra, parpadea y al abrirse el juguete es otro y está en el lado contrario.
	var t := fposmod(time, ACT)
	var act := int(time / ACT)
	var side := _first_side * (1.0 if act % 2 == 0 else -1.0)
	var squint := smoothstep(ACT - 3.6, ACT - 2.8, t)
	var closed := smoothstep(ACT - 1.1, ACT - 0.4, t) + 1.0 - smoothstep(0.3, 0.75, t)
	var wink := beat(ACT, 8.6, 0.14, 0.05, 0.2)
	var shock := smoothstep(0.6, 0.8, t) * (1.0 - smoothstep(2.6, 3.6, t))
	var lid := (0.92 if turn == 0 else 0.52) + 0.03 * sin(time * 0.6)
	lid = lerpf(lid, 1.0 if turn == 0 else 0.8, shock) - squint * 0.22
	lid *= 1.0 - clampf(closed + wink, 0.0, 1.0)
	# Al abrirse aún mira donde estaba; tarda un momento en dar con el nuevo.
	var aim := lerpf(-side, side, smoothstep(1.5, 1.9, t))
	aim = lerpf(aim, side * 0.15, smoothstep(6.2, 7.2, t) * (1.0 - smoothstep(9.4, 10.0, t)))
	_look = Vector2(aim, 0.25 - 0.55 * smoothstep(1.5, 1.9, t) + 0.25 * sin(time * 0.35))
	var mat: ShaderMaterial = _eye.material
	mat.set_shader_parameter("lid", lid)
	mat.set_shader_parameter("look", _look)
	mat.set_shader_parameter("pupil", 1.0 - 0.38 * shock + 0.22 * squint)
	_actor.texture = _cast[act % _cast.size()]
	_actor.modulate.a = 1.0 - closed
	_actor.scale = Vector2.ONE * 44.0 / _actor.texture.get_width() * (0.5 + 0.5 * smoothstep(0.35, 0.7, t) + 0.18 * beat(ACT, 0.5, 0.2, 0.0, 0.4))
	_actor.position = Vector2(_eye_x + side * lerpf(252.0, 206.0, smoothstep(2.0, 13.0, t)), 65.0 + 5.0 * sin(time * 0.9))
	_actor.rotation = 0.18 * sin(time * 0.7) + 0.10 * sin(time * 11.0) * squint
	# Lunita que recorre el aro grande.
	var o := _orbit(1)
	var a := time * 0.24
	_moon.position = Vector2(_eye_x, 90) + (Vector2(cos(a), sin(a)) * (o.radius as Vector2)).rotated(o.tilt)
	_moon.scale = Vector2.ONE * (22.0 + 5.0 * sin(a)) / 64.0
	_moon.rotation = 0.2 * sin(time * 0.3)
	for i in _isles.size(): # El parpadeo llega a las islas como una onda.
		var home: Vector2 = _isles[i].get_meta("home")
		var bump := beat(ACT, 0.5 + 0.2 * i, 0.22, 0.0, 0.9)
		_isles[i].position = home + Vector2(sin(time * 0.21 + i * 1.7) * 4.0, sin(time * 0.42 + i * 2.3) * 4.0 + 7.0 * bump)
		_isles[i].rotation = sin(time * 0.26 + i) * 0.035 + 0.05 * bump
	# Al parpadear el ojo el reloj se sobresalta y trata de recuperar el compás.
	var startle := beat(ACT, 8.82, .22, .05, 1.1)
	_clock.position = (_clock.get_meta("home") as Vector2) + Vector2(sin(time * .17) * 14.0, cos(time * .23) * 6.0 - 9.0 * startle)
	_clock.rotation = time * .16 + .58 * startle - .18 * beat(ACT, 9.21, .24, 0, .84)
	for i in 2:
		_swarm[i].position = Vector2(sin(time * 0.19 + i * 2.6) * 6.0, sin(time * 0.37 + i * 1.8) * 4.5)
