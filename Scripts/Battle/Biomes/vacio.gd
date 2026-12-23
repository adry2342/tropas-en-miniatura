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
const EYE := Vector2(470, 200)    ## Hueco que ocupa el ojo

const SYMBOLS := """
<g id="speck"><path fill="#4a3b5f" opacity=".22" d="M-14 2l6 -3h13l6 3zM12 4l3 -2h6l2 2z"/><path fill="#fff" opacity=".38" d="M-10 -1l5 -3h8l3 3zM12 2l3 -2h3l2 2z"/></g>
<g id="crack"><path fill="none" stroke="#4a3b5f" stroke-width="2.4" stroke-linecap="round" stroke-linejoin="round" opacity=".22" d="M-52 2L-28 -3L-8 3L16 -4L46 0M-8 3L6 10L24 11"/></g>
<g id="star"><path fill="#fff3d6" d="M0 -5L1.2 -1.2L5 0L1.2 1.2L0 5L-1.2 1.2L-5 0L-1.2 -1.2Z"/></g>
<g id="shard"><path fill="#9d91b8" stroke="#271a34" stroke-width="3" stroke-linejoin="round" d="M-20 -4L-8 -11L14 -9L22 -1L9 8L-3 15L-13 6Z"/><path fill="#d5cce4" d="M-15 -4L-7 -8L12 -7L17 -2L-2 0Z"/></g>
"""

var _p := OPEN
var _eye_x := 576.0
var _eye: ColorRect
var _look := Vector2.ZERO
var _rings: Array[Node2D] = []
var _isles: Array[Sprite2D] = []  ## Las cuatro copias grandes, cada una por su lado
var _toys: Array[Sprite2D] = []
var _swarm: Array[Node2D] = []     ## Las copias pequeñas se mueven en dos grupos
var _follow: Array[int] = []      ## Orden en que mira a los lados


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
	_eye_x = rng.randf_range(500, 652)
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
	for i in 5: # Ondas concéntricas, cada vez más abiertas.
		s += '<ellipse cx="%.0f" cy="92" rx="%d" ry="%d" fill="none" stroke="%s" stroke-width="%.1f" opacity=".%d"/>' % [_eye_x, 290 + i * 118, 118 + i * 52, _p.gold, 1.6 + i * 0.3, 26 - i * 3]
	s += '<ellipse cx="%.0f" cy="92" rx="330" ry="150" fill="url(#halo)"/>' % _eye_x
	for i in 110:
		var y := rng.randf_range(-105, 190) if i < 74 else rng.randf_range(600, 756)
		s += '<use xlink:href="#star" transform="translate(%.0f %.0f) scale(%.2f)" opacity=".%d"/>' % [rng.randf_range(-195, 1347), y, rng.randf_range(0.3, 1.0), rng.randi_range(35, 90)]
	if turn == 1:
		s += _dome()
	# Más pistas iguales a esta, cada una más honda.
	s += _echo(168, 7, 0.42) + _echo(182, 9, 0.7)
	s += _echo(746, 26, 0.34) + _echo(694, 34, 0.55)
	return s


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


## Cúpula que se cierra: gajos oscuros con el canto encendido que dejan un claro alrededor del ojo.
func _dome() -> String:
	var s := ""
	var o := Vector2(_eye_x, 96)
	for ring in 3:
		var inner: float = [560.0, 420.0, 318.0][ring]
		var count: int = [18, 16, 14][ring]
		var shell := ""
		var lit := ""
		for i in count:
			var a0 := TAU * (i + 0.06 + rng.randf() * 0.10) / count
			var a1 := TAU * (i + 0.94 - rng.randf() * 0.10) / count
			if sin((a0 + a1) * 0.5) > 0.35 or (ring == 2 and rng.randf() < 0.35):
				continue
			var near_r := inner * rng.randf_range(0.94, 1.12)
			var squash := Vector2(1.0, 0.46)
			var p: Array[Vector2] = []
			for q: Vector2 in [Vector2(a0, near_r), Vector2((a0 + a1) * 0.5, near_r * rng.randf_range(0.86, 0.97)), Vector2(a1, near_r * 1.03), Vector2(a1, inner * 1.36), Vector2(a0, inner * 1.36)]:
				p.append(o + Vector2.from_angle(q.x) * q.y * squash)
			shell += "M%.0f %.0fL%.0f %.0fL%.0f %.0fL%.0f %.0fL%.0f %.0fZ" % [p[0].x, p[0].y, p[1].x, p[1].y, p[2].x, p[2].y, p[3].x, p[3].y, p[4].x, p[4].y]
			lit += "M%.0f %.0fL%.0f %.0fL%.0f %.0f" % [p[0].x, p[0].y, p[1].x, p[1].y, p[2].x, p[2].y]
		s += '<path fill="%s" stroke="#271a34" stroke-width="3" stroke-linejoin="round" d="%s"/><path fill="none" stroke="%s" stroke-width="%.1f" stroke-linejoin="round" stroke-linecap="round" d="%s"/>' % [
				["#3a1a3e", "#54254c", "#77375c"][ring], shell, _p.gold, [2.0, 2.6, 3.2][ring], lit]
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
	for i in 2:
		var x := rng.randf_range(120, 200) if i == 0 else rng.randf_range(952, 1032)
		s += [_portal(x), _tribar(x), _stairs(x, i == 1)][kinds[i]]
	s += _slab()
	s += _joints()
	s += strew(["crack", "speck", "speck"], 58, 218, 572, 0.95)
	return s


## Suelo con el canto roto por delante y por detrás.
func _slab() -> String:
	var far_edge := "M-200 206"
	var x := -200.0
	while x < 1352.0:
		x += rng.randf_range(24, 70)
		far_edge += "L%.0f %.1f" % [x, rng.randf_range(199, 205)]
	var tops: Array[Vector2] = []
	x = 1372.0
	while x > -210.0:
		tops.append(Vector2(x, rng.randf_range(585, 597)))
		x -= rng.randf_range(26, 84)
	tops.append(Vector2(-210, 590))
	var near_edge := ""
	var under := ""
	var faces := ["", ""]
	var bottoms: Array[Vector2] = []
	for p in tops:
		near_edge += "L%.0f %.1f" % [p.x, p.y]
		bottoms.append(Vector2(p.x + rng.randf_range(-8, 8), p.y + rng.randf_range(17, 34)))
	for i in range(tops.size() - 1, -1, -1):
		under = "L%.0f %.1f" % [bottoms[i].x, bottoms[i].y] + under
	for i in tops.size() - 1:
		if i % 2 == 0:
			faces[int(i % 4 == 0)] += "M%.0f %.1fL%.0f %.1fL%.0f %.1fL%.0f %.1fZ" % [tops[i].x, tops[i].y, tops[i + 1].x, tops[i + 1].y, bottoms[i + 1].x, bottoms[i + 1].y, bottoms[i].x, bottoms[i].y]
	var s := '<path fill="%s" stroke="#271a34" stroke-width="4" stroke-linejoin="round" d="M1372 580%sL-210 580Z"/>' % [_p.side[1], under]
	s += '<path fill="%s" d="%s"/><path fill="%s" d="%s"/>' % [_p.side[0], faces[0], _p.side[2], faces[1]]
	var d := "%sL1372 206%sZ" % [far_edge, near_edge]
	s += '<path fill="url(#slab)" stroke="#271a34" stroke-width="3.5" stroke-linejoin="round" d="%s"/>' % d
	s += '<path fill="url(#rim)" d="M-200 206H1352V246H-200Z"/>'
	if turn == 1: # El borde se abre y por dentro hay luz.
		var light := ""
		for i in range(1, tops.size() - 1):
			if i % 2 == 0:
				light += _fissure(tops[i], -1.0, rng.randf_range(0.7, 1.3)) + _fissure(tops[i], 1.0, 0.5)
		for i in 9:
			light += _fissure(Vector2(-150.0 + i * 170.0 + rng.randf_range(-60, 60), 205), 1.0, 0.6)
		s += '<path fill="none" stroke="%s" stroke-width="7" stroke-linejoin="round" opacity=".16" d="%s"/><path fill="#fff1c4" stroke="#7a4a55" stroke-width="1.8" stroke-linejoin="round" d="%s"/>' % [_p.gold, light, light]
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


## Juntas en perspectiva y ondas del dominio grabadas muy suaves en el suelo.
func _joints() -> String:
	var cols := ""
	var rows := ""
	var tones := ["", ""]
	var vs: Array[float] = [-40.0, 190.0, 440.0, 720.0, 1030.0, 1380.0, 1770.0, 2140.0]
	for r in vs.size() - 1:
		var a := ground(0, vs[r])
		if r > 0:
			rows += "M-200 %.1fH1352" % a.y
		var shift := 118.0 if r % 2 else 0.0
		for k in range(-9, 10):
			var u := k * 236.0 + shift
			var p := ground(u, vs[r])
			var q := ground(u, vs[r + 1])
			if maxf(p.x, q.x) < -200.0 or minf(p.x, q.x) > 1352.0:
				continue
			if rng.randf() < 0.85:
				cols += "M%.1f %.1fL%.1f %.1f" % [p.x, p.y, q.x, q.y]
			if rng.randf() < 0.24:
				var p2 := ground(u + 236.0, vs[r])
				var q2 := ground(u + 236.0, vs[r + 1])
				tones[rng.randi() % 2] += "M%.1f %.1fL%.1f %.1fL%.1f %.1fL%.1f %.1fZ" % [p.x, p.y, q.x, q.y, q2.x, q2.y, p2.x, p2.y]
	var s := '<path fill="#fff" opacity=".07" d="%s"/><path fill="#33244f" opacity=".05" d="%s"/>' % tones
	s += '<path fill="none" stroke="#453759" stroke-width="2" opacity=".17" d="%s"/>' % (rows + cols)
	for i in 5:
		var k := 1.0 + i * 0.62
		s += '<ellipse cx="576" cy="%.0f" rx="%.0f" ry="%.0f" fill="none" stroke="%s" stroke-width="%.1f" opacity=".%d"/>' % [382 + i * 5, 128 * k, 44 * k, "#fff6dc" if i % 2 == 0 else "#4a3b6b", 3.0 - i * 0.2, 20 - i * 2 if i % 2 == 0 else 13]
	return s


## Arcos encajados: por el hueco se ve otro de los mundos del juego.
func _portal(x: float) -> String:
	var world: Array = [["#7fd0ee", "#f6efc0", "#9cc35f", "#d9ab66"], ["#bfe3f2", "#ffffff", "#e6f2f7", "#b9d3e0"], ["#f7c777", "#ffe9b0", "#e2a457", "#c98544"]][rng.randi() % 3]
	var s := '<g transform="translate(%.0f 203)" stroke="#271a34" stroke-width="3" stroke-linejoin="round">' % x
	for k: float in [1.0, 0.78, 0.6]:
		s += '<path fill="%s" d="M%.1f 0V%.1fA%.1f %.1f 0 0 1 %.1f %.1fV0Z"/>' % [_p.stone[0] if k != 0.78 else _p.stone[1], -62 * k, -72 * k, 62 * k, 62 * k, 62 * k, -72 * k]
	s += '<path fill="%s" d="M-28 0V-42A28 28 0 0 1 28 -42V0Z"/><g stroke="none"><circle cx="8" cy="-46" r="9" fill="%s"/><path fill="%s" d="M-26.500 -22L-10 -36L4 -24L14 -31L26.500 -20V-1.500H-26.500Z"/><path fill="%s" d="M-7 -14H5L22 -1.500H-20Z"/></g>' % world
	for i in 7:
		var a := PI + PI * (i + 0.5) / 7.0
		s += '<path stroke-width="2" d="M%.1f %.1fL%.1f %.1f"/>' % [cos(a) * 50, -72 + sin(a) * 50, cos(a) * 61, -72 + sin(a) * 61]
	return s + "</g>"


## Triángulo imposible, levantado como un monumento.
func _tribar(x: float) -> String:
	var n: Array[Vector2] = []
	for i in 3:
		n.append(Vector2.from_angle(PI * 0.5 + TAU * i / 3.0))
	var d := [12.0, 27.0, 42.0]
	var s := '<g transform="translate(%.0f 154)" stroke="#271a34" stroke-width="3" stroke-linejoin="round"><path fill="%s" d="M-66 51V43H66V51Z"/><path fill="%s" d="M-48 45L-42 36H42L48 45Z"/>' % [x, _p.stone[2], _p.stone[1]]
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
		s += '<path fill="%s" d="%sZ"/>' % [[_p.stone[0], _p.gold, _p.stone[2]][i], path]
	return s + "</g>"


## Dos escaleras que comparten peldaños: una sube a un arco y la otra cuelga del revés.
func _stairs(x: float, flip: bool) -> String:
	var s := '<g transform="translate(%.0f 203) scale(%s 1)" stroke="#271a34" stroke-width="2.6" stroke-linejoin="round">' % [x, "-1" if flip else "1"]
	var d := "M-96 0"
	var tread := ""
	for i in 8:
		d += "V%dH%d" % [-(i + 1) * 11, -96 + (i + 1) * 17]
		tread += "M%d %dh17l6 -5h-17z" % [-96 + i * 17, -(i + 1) * 11]
	s += '<path fill="%s" d="%sV-74L-62 0Z"/><path fill="%s" d="%s"/>' % [_p.stone[1], d, _p.stone[0], tread]
	s += '<path fill="%s" d="M36 -88H98V-78H36Z"/><path fill="%s" d="M44 -88V-122A20 20 0 0 1 84 -122V-88H75V-120A11 11 0 0 0 53 -120V-88Z"/><path fill="%s" stroke-width="2" d="M53 -88V-120A11 11 0 0 1 75 -120V-88Z"/>' % [_p.stone[2], _p.stone[0], _p.gold]
	var u := "M98 -78"
	for i in 5:
		u += "V%dH%d" % [-78 + (i + 1) * 11, 98 - (i + 1) * 13]
	return s + '<path fill="%s" d="%sL46 -78Z"/></g>' % [_p.stone[2], u]


# ================================================================ lo que se mueve

func build() -> void:
	for i in 2:
		_rings.append(_ring(i))
	_isles_up()
	_eye = surface(Rect2(Vector2(_eye_x, 92) - EYE * 0.5, EYE), _eye_code(), far)
	_follow.assign([-1, 0, 1, 0] if rng.randf() < 0.5 else [1, 0, -1, 0])
	_toy_drift()
	# Polvo que cae en espiral hacia el ojo.
	motes(FxArt.tex("disco"), 34, """
	float k = fract(r1 + seconds * (0.010 + 0.010 * r2));
	float a = r2 * 6.283 + k * 2.6 + i;
	float r = mix(900.0, 150.0, k);
	at = vec2(%.1f + cos(a) * r, 92.0 + sin(a) * r * 0.42);
	size = 2.0 + 3.4 * r1;
	alpha = smoothstep(0.0, 0.2, k) * (1.0 - smoothstep(0.8, 1.0, k)) * (0.65 + 0.35 * sin(seconds * 0.8 + i));
""" % _eye_x, far, _p.star)
	motes(FxArt.tex("disco"), 26, """
	at = vec2(mod(r1 * 1560.0 + seconds * (4.0 + 5.0 * r2), 1560.0) - 200.0, 560.0 + mod(r2 * 210.0 - seconds * 5.0, 210.0) - 10.0 + sin(seconds * 0.5 + i) * 8.0);
	size = 2.0 + 2.8 * r1;
	alpha = 0.6 * (0.5 + 0.5 * sin(seconds * 0.7 + i * 2.1));
""", near, _p.star)


func _eye_code() -> String:
	var tint := ["vec3(0.93,0.88,0.97)", "vec3(0.70,0.62,0.84)", "vec3(0.96,0.80,0.45)", "vec3(0.93,0.55,0.32)", "vec3(0.45,0.36,0.62)", "vec3(0.36,0.28,0.53)"]
	if turn == 1:
		tint = ["vec3(1.0,0.90,0.84)", "vec3(0.90,0.62,0.66)", "vec3(1.0,0.62,0.55)", "vec3(0.80,0.22,0.36)", "vec3(0.52,0.22,0.40)", "vec3(0.38,0.15,0.32)"]
	return """shader_type canvas_item;
uniform float seconds;
uniform float lid = 1.0;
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
	float down = mix(shut, low, 0.45 + 0.55 * lid);
	float whole = min(p.y - top, low - p.y) * slope;
	float gap = min(p.y - up, down - p.y) * slope;
	// Globo, con sombra bajo el párpado.
	vec3 c = mix(%s, %s, smoothstep(-20.0, 74.0, p.y + abs(p.x) * 0.22));
	c = mix(c, c * 0.72, 1.0 - smoothstep(9.0, 11.0, p.y - up));
	// El iris es el eclipse: corona, anillo y disco oscuro.
	vec2 q = p - look * vec2(82.0, 9.0) + vec2(0.0, 8.0);
	float r = length(q);
	float a = atan(q.y, q.x);
	float flare = 64.0 + 5.0 * sin(a * 9.0 + seconds * 0.22) + 3.0 * sin(a * 14.0 - seconds * 0.3);
	vec3 gold = %s;
	c = mix(c, INK, 1.0 - smoothstep(flare + 2.0, flare + 4.0, r));
	c = mix(c, mix(%s, gold, smoothstep(0.1, 0.9, 0.5 + 0.5 * sin(a * 18.0 + seconds * 0.12))), 1.0 - smoothstep(flare - 1.0, flare + 0.5, r));
	c = mix(c, mix(gold, vec3(1.0), 0.55), 1.0 - smoothstep(47.0, 48.5, r));
	c = mix(c, INK, 1.0 - smoothstep(40.5, 42.0, r));
	c = mix(c, vec3(0.24, 0.16, 0.36), (1.0 - smoothstep(31.0, 32.5, length(q + vec2(3.0, 4.0)))) * 0.8);
	vec2 bead = q - 44.0 * vec2(cos(seconds * 0.16 - 0.9), sin(seconds * 0.16 - 0.9));
	c = mix(c, vec3(1.0, 0.98, 0.90), 1.0 - smoothstep(8.0, 9.5, length(bead)));
	c = mix(c, vec3(1.0), 0.9 * (1.0 - smoothstep(6.5, 8.0, length(q + vec2(15.0, 17.0)))));
	// Párpados con pliegues.
	vec3 skin = mix(%s, %s, smoothstep(-70.0, 60.0, p.y));
	float fold = abs(p.y - mix(up, top, 0.42)) * slope;
	skin = mix(skin, INK, 0.55 * (1.0 - smoothstep(1.2, 2.4, fold)) * step(lid, 0.93) * step(abs(p.x), 176.0));
	c = mix(c, skin, 1.0 - smoothstep(-0.7, 0.7, gap));
	c = mix(c, INK, 1.0 - smoothstep(3.0, 4.4, abs(gap)));
	c = mix(c, INK, 1.0 - smoothstep(4.0, 5.4, whole));
	COLOR = vec4(c, smoothstep(-0.8, 0.8, whole));
}""" % ([int(EYE.x), int(EYE.y)] + tint)


## Aro de reloj que gira tumbado alrededor del ojo.
func _ring(i: int) -> Node2D:
	var marks := ""
	for k in 24:
		var a := TAU * k / 24.0
		var r := 208.0 if k % 6 else 196.0
		marks += "M%.1f %.1fL%.1f %.1f" % [240 + cos(a) * r, 240 + sin(a) * r, 240 + cos(a) * 224, 240 + sin(a) * 224]
	var beads := ""
	for k in 3:
		var a := TAU * k / 3.0 + 0.4
		beads += '<circle cx="%.1f" cy="%.1f" r="15" fill="%s"/>' % [240 + cos(a) * 216, 240 + sin(a) * 216, _p.gold]
	var tex := piece("aro%d%d" % [i, turn], Vector2(960, 960), '<g transform="scale(2)"><circle cx="240" cy="240" r="216" stroke-width="24"/><circle cx="240" cy="240" r="216" stroke="%s" stroke-width="13"/><path stroke-width="4" d="%s"/>%s</g>' % [_p.stone[i], marks, beads])
	var plane := Node2D.new()
	plane.position = Vector2(_eye_x, 92)
	plane.rotation = [-0.10, 0.14][i] * (1.0 if turn == 0 else -1.4)
	plane.scale = [Vector2(1.0, 0.27), Vector2(1.0, 0.40)][i]
	far.add_child(plane)
	return sprite(tex, Vector2.ZERO, [560.0, 700.0][i] * (1.0 if turn == 0 else 0.86), plane)


const SOLDIER := '<g transform="translate(%d %d) scale(%s 1)" stroke-width="3"><path fill="%s" d="M-6 0V-13H6V0ZM-8 -13V-25H8V-13Z"/><circle cx="0" cy="-30" r="7" fill="#e6b58c"/><path fill="%s" d="M-10 -31Q-9 -42 0 -42T10 -31Z"/><path stroke-width="4" d="M2 -20H18"/></g>'


## Copias en miniatura del campo: la losa, sus dos bandos y hasta el decorado de cartón con el ojo.
func _isles_up() -> void:
	var rock := '<path fill="%s" d="M12 176L38 214L74 222L104 262L140 236L172 288L206 240L238 252L270 212L322 208L348 176Z"/><path stroke="none" fill="%s" d="M172 284L204 238L236 249L268 210L318 206L342 180H196Z"/>' % [_p.side[0], _p.side[2]]
	var top := '<path fill="%s" d="M62 128H298L350 178H10Z"/><path stroke="#5b4d74" stroke-width="2.5" opacity=".5" d="M120 128L92 178M180 128V178M240 128L268 178M40 150H320"/>' % _p.slab[0]
	var team := func(x: int, y: int, foe: bool) -> String:
		return SOLDIER % [x, y, "-1" if foe else "1", "#54688f" if foe else "#79a05c", "#3f5079" if foe else "#557a41"]
	var card := '<path fill="%s" d="M66 128V36H294V128Z"/><path stroke="none" fill="%s" d="M70 124V92Q180 70 290 92V124Z"/><path fill="#efe4f7" stroke-width="5" d="M112 78Q180 26 248 78Q180 116 112 78Z"/><circle cx="180" cy="74" r="20" fill="%s" stroke-width="5"/><circle cx="180" cy="74" r="8" fill="#271a34" stroke="none"/>' % [_p.card[0], _p.card[1], _p.gold]
	var gate := '<path fill="%s" d="M96 134V66A40 40 0 0 1 176 66V134H156V68A20 20 0 0 0 116 68V134Z"/><path fill="%s" d="M206 134V116H226V98H246V80H266V62H290V134Z"/>' % [_p.stone[0], _p.stone[1]]
	var art := [
		piece("isla_a%d" % turn, Vector2(360, 300), rock + card + top + team.call(84, 168, false) + team.call(128, 148, false) + team.call(236, 150, true) + team.call(282, 170, true), 6.0),
		piece("isla_b%d" % turn, Vector2(360, 300), rock + top + gate + team.call(70, 170, false) + team.call(250, 64, true) + team.call(210, 172, true), 6.0),
		piece("isla_c%d" % turn, Vector2(360, 300), rock + top + team.call(100, 160, false) + team.call(150, 172, false) + team.call(260, 160, true), 6.0),
	]
	# [x, y, ancho, dibujo, boca abajo]; en la segunda ronda se han recolocado.
	var spots := [[70, 66, 158, 0, 0], [262, 26, 92, 1, 1], [1086, 58, 150, 0, 0], [900, 22, 98, 2, 1], [330, 134, 58, 2, 0], [836, 140, 54, 1, 0], [-120, 40, 110, 1, 1], [1270, 96, 104, 2, 0], [180, -58, 120, 0, 1], [980, -62, 130, 1, 0]]
	if turn == 1:
		spots = [[84, 34, 104, 0, 1], [250, 88, 128, 2, 0], [1080, 30, 112, 0, 1], [912, 92, 132, 1, 0], [330, 22, 60, 1, 1], [830, 20, 62, 2, 1], [-120, 100, 120, 0, 0], [1276, 60, 110, 1, 1], [170, -66, 120, 2, 0], [1000, -58, 118, 0, 0]]
	for i in 2:
		_swarm.append(Node2D.new())
		far.add_child(_swarm[i])
	for i in spots.size():
		var d: Array = spots[i]
		var big := i < 4
		var at := Vector2(d[0] + rng.randf_range(-22, 22), d[1] + rng.randf_range(-8, 8))
		var s := sprite(art[(int(d[3]) + _shift()) % 3], at, float(d[2]) * rng.randf_range(0.9, 1.1), far if big else _swarm[i % 2])
		s.flip_h = rng.randf() < 0.5
		s.flip_v = d[4] == 1
		s.modulate = Color(_p.sky[2]).lerp(Color.WHITE, clampf(float(d[2]) / 120.0, 0.45, 1.0))
		if big:
			s.set_meta("home", at)
			_isles.append(s)


func _shift() -> int:
	return rng.randi() % 3


func _toy_drift() -> void:
	var art := [
		piece("dado", Vector2(120, 130), '<path fill="#fff4dc" d="M60 8L110 34V92L60 122L10 92V34Z"/><path stroke="none" fill="#d9c4cf" d="M60 64L107 37V90L60 118Z"/><path stroke="none" fill="#b79fb6" d="M60 64V118L13 90V37Z"/><path stroke-width="5" d="M12 35L60 63L108 35M60 63V120"/><g fill="#c8455a" stroke="none"><ellipse cx="60" cy="35" rx="11" ry="7"/><circle cx="26" cy="58" r="6"/><circle cx="46" cy="96" r="6"/><circle cx="76" cy="98" r="6"/><circle cx="94" cy="54" r="6"/><circle cx="85" cy="76" r="6"/></g>'),
		piece("bloque", Vector2(150, 120), '<path fill="#e58a4a" d="M12 52L60 34L138 52V92L92 112L12 90Z"/><path stroke="none" fill="#b8603a" d="M92 72L135 54V90L92 108Z"/><path stroke="none" fill="#f7b06c" d="M18 52L60 37L130 53L92 68Z"/><g fill="#f7b06c" stroke-width="5"><path d="M38 46V34A14 7 0 0 1 66 34V46A14 7 0 0 1 38 46ZM82 54V42A14 7 0 0 1 110 42V54A14 7 0 0 1 82 54Z"/><ellipse cx="52" cy="34" rx="14" ry="7"/><ellipse cx="96" cy="42" rx="14" ry="7"/></g>'),
		piece("peonza", Vector2(130, 150), '<path stroke-width="16" d="M65 12V40"/><path stroke="#d9a066" stroke-width="7" d="M65 14V40"/><path fill="#5aa58c" d="M10 56Q65 24 120 56Q112 98 65 138Q18 98 10 56Z"/><path stroke="none" fill="#f5d07a" d="M14 66Q65 86 116 66Q112 80 102 92Q65 106 28 92Q18 80 14 66Z"/><path stroke="none" fill="#fff" opacity=".35" d="M26 52Q44 40 62 40Q42 50 36 64Z"/>'),
		piece("reloj", Vector2(130, 150), '<circle cx="65" cy="18" r="11" stroke-width="14"/><circle cx="65" cy="18" r="11" stroke="#f5d07a" stroke-width="6"/><circle cx="65" cy="86" r="54" fill="#d9a066"/><circle cx="65" cy="86" r="41" fill="#fff4dc" stroke-width="5"/><path stroke-width="6" d="M65 86V58M65 86L84 98M65 50V53M65 119V122M29 86H32M98 86H101"/>'),
	]
	var spots := [Vector2(196, 116), Vector2(956, 118), Vector2(372, 58), Vector2(786, 60)]
	for i in range(3, 0, -1):
		var j := rng.randi_range(0, i)
		var kept: Vector2 = spots[i]
		spots[i] = spots[j]
		spots[j] = kept
	for i in 4:
		var t := sprite(art[i], spots[i] + Vector2(rng.randf_range(-20, 20), rng.randf_range(-8, 8)), rng.randf_range(27, 36), far)
		t.set_meta("home", t.position)
		_toys.append(t)
	# Pedazos desprendidos del borde cercano. `motes` invierte el eje vertical, así que van dibujados del revés.
	var chunk := piece("pedazo%d" % turn, Vector2(200, 200), '<g transform="matrix(1 0 0 -1 0 160)"><path fill="%s" d="M12 34L60 16L150 20L188 40L166 78L118 88L92 110L58 84L28 72Z"/><path stroke="none" fill="%s" d="M20 35L61 20L149 24L180 40L110 48Z"/><path stroke="none" fill="%s" d="M112 50L182 43L163 75L117 84L94 104Z"/></g>' % [_p.side[0], _p.slab[1], _p.side[2]])
	motes(chunk, 7, """
	at = vec2(-150.0 + i * 228.0 + (r1 - 0.5) * 120.0, 634.0 + 14.0 * r2 + sin(seconds * 0.5 + i * 1.9) * 4.0);
	size = 36.0 + 38.0 * r2;
	turn = sin(seconds * 0.33 + i * 2.7) * 0.10;
""", near)


func move(_delta: float) -> void:
	# Mira a un lado, vuelve al centro y mira al otro; parpadea cada nueve segundos.
	var beat := time / 3.4
	var here := _follow[int(beat) % 4]
	var next := _follow[(int(beat) + 1) % 4]
	_look.x = lerpf(here, next, smoothstep(0.55, 1.0, fposmod(beat, 1.0)))
	_look.y = 0.4 + 0.4 * sin(time * 0.35)
	var blink := absf(fposmod(time + 3.0, 9.0) - 7.8)
	var lid := (0.92 if turn == 0 else 0.52) + 0.03 * sin(time * 0.6)
	var mat: ShaderMaterial = _eye.material
	mat.set_shader_parameter("lid", lid * smoothstep(0.08, 1.0, blink))
	mat.set_shader_parameter("look", _look)
	_rings[0].rotation = time * 0.07
	_rings[1].rotation = -time * 0.05
	for i in _isles.size():
		var home: Vector2 = _isles[i].get_meta("home")
		_isles[i].position = home + Vector2(sin(time * 0.21 + i * 1.7) * 5.0, sin(time * 0.42 + i * 2.3) * 5.0)
		_isles[i].rotation = sin(time * 0.26 + i) * 0.045
	for i in _toys.size():
		var home: Vector2 = _toys[i].get_meta("home")
		_toys[i].position = home + Vector2(sin(time * 0.17 + i * 2.0) * 16.0, cos(time * 0.23 + i * 1.3) * 7.0)
		_toys[i].rotation = time * 0.16 * (1.0 if i % 2 else -1.0) + i
	for i in 2:
		_swarm[i].position = Vector2(sin(time * 0.19 + i * 2.6) * 6.0, sin(time * 0.37 + i * 1.8) * 4.5)
