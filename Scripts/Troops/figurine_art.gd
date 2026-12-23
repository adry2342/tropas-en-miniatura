extends RefCounted
## Piezas originales del esqueleto. Coordenadas de ilustración, a media escala
## respecto al rig. Cada clave describe una pieza reutilizable, nunca un recluta.
const INK := "271a20"
static var _cache: Dictionary[String, Texture2D] = {}

static func texture(key: String, bounds: Rect2i, paths: String) -> Texture2D:
	if _cache.has(key):
		return _cache[key]
	var svg := '<svg xmlns="http://www.w3.org/2000/svg" width="%d" height="%d" viewBox="%d %d %d %d"><g stroke="#%s" stroke-width="9" stroke-linejoin="round" stroke-linecap="round">%s</g></svg>' % [
			bounds.size.x, bounds.size.y, bounds.position.x, bounds.position.y, bounds.size.x, bounds.size.y, INK, paths]
	var img := Image.new()
	if img.load_svg_from_string(svg) != OK:
		push_error("Pieza de tropa inválida: " + key)
		return null
	img.fix_alpha_edges()
	img.generate_mipmaps()
	_cache[key] = ImageTexture.create_from_image(img)
	return _cache[key]


static func layer(key: String, bounds: Rect2i, paths: String) -> Sprite2D:
	var sprite := Sprite2D.new()
	sprite.centered = false
	sprite.position = bounds.position
	sprite.texture = texture(key, bounds, paths)
	return sprite


static func tint(color: Color) -> String:
	return color.to_html(false)


static func cloth(enemy: bool) -> Color:
	return Color("455880") if enemy else Color("618649")


static func tunic(enemy: bool) -> Texture2D:
	var fabric := cloth(enemy)
	var accent := "fc594b" if enemy else "ffc54c"
	return texture("tunic"+str(enemy), Rect2i(142,313,282,236), """
<path fill="#%s" d="M197 478L184 405Q174 355 235 337L284 328Q366 336 373 393L369 441L380 481Q292 505 197 478Z"/>
<path stroke="none" fill="#%s" d="M201 417Q232 454 293 445L256 430Q308 439 358 410L366 477L202 479Z"/>
<path d="M311 400L315 464M303 408L265 382M326 395L353 373" stroke-width="5" stroke="#262337" opacity=".54"/>
<path d="M246 407H286V435L265 443L245 435ZM325 402L356 399L354 432L340 438L325 433Z" stroke-width="4" fill="#%s"/>
<path d="M247 414L266 421L285 414M326 408L341 415L355 407" stroke-width="4" fill="none"/>
<path stroke="none" fill="#%s" d="M197 478Q284 464 373 478L370 504L309 509L283 529L253 509L196 506Z"/>
<path fill="#624136" d="M190 461Q279 470 377 460L378 497Q281 505 190 497Z"/>
<path stroke="#b1744b" stroke-width="5" d="M245 471L365 469" fill="none"/>
<path fill="#8995a2" d="M275 461H326V500H275Z"/><path d="M283 472H316V488H283Z" fill="#3c3540" stroke-width="4"/>
<path d="M305 479H319M281 467H312" stroke="#ffeabe" stroke-width="5"/>
<path fill="#99623c" d="M200 455H258V509H200Z"/><path d="M201 459H258L254 477L229 485L202 476Z" fill="#c38a55" stroke-width="5"/>
<circle cx="229" cy="480" r="6" fill="#f3c668" stroke-width="3"/>
<path d="M343 461V496" stroke-width="10"/>
<path fill="#%s" d="M227 339L284 325L346 342L313 395L231 362Z"/>
<path stroke="none" d="M248 350L324 353L312 369Z" fill="#fff" opacity=".45"/>
""" % [tint(fabric),tint(fabric.darkened(.32)),tint(fabric.lightened(.12)),tint(trouser(enemy)),accent])


## Complexiones del brazo, en unidades del rig: normal, atlético y musculoso.
## Radio del hombro, tríceps, bíceps, codo, antebrazo exterior e interior y muñeca.
const BUILDS := [
	[33.0, 34.0, 37.0, 33.0, 36.0, 35.0, 30.0],
	[36.0, 39.0, 46.0, 35.0, 43.0, 41.0, 31.0],
	[40.0, 48.0, 60.0, 38.0, 55.0, 49.0, 34.0],
]


## Un segmento en blanco sobre su hueso (+X hacia la mano). El lado -Y es el interior
## del codo. `grow` ensancha el contorno. Los grises multiplican el tono de la piel.
## Se rasteriza a media escala, como las demás piezas.
static func arm(build: int, fore: bool, length: float, grow := 0.0) -> Texture2D:
	var b: Array = BUILDS[build]
	var from: float = b[3] if fore else b[0]
	var outer: float = b[4] if fore else b[1]
	var inner: float = b[5] if fore else b[2]
	var to: float = b[6] if fore else b[3]
	# El antebrazo engorda junto al codo y el bíceps, hacia la mitad del húmero.
	var c1 := length * (.12 if fore else .34)
	var c2 := length * (.56 if fore else .80)
	# Los tiradores quedan más lejos que la curva: se compensan para que el pico mida lo indicado.
	var o := (outer - .125 * (from + to)) / .75
	var n := (inner - .125 * (from + to)) / .75
	var under := "C%.1f %.1f %.1f %.1f 0 %.1f" % [c2, o, c1, o, from]
	var paths := '<path fill="#fff" stroke="%s" stroke-width="%.1f" d="M0 %.1fC%.1f %.1f %.1f %.1f %.1f %.1fA%.1f %.1f 0 0 1 %.1f %.1f%sA%.1f %.1f 0 0 1 0 %.1fZ"/>' % [
			"#fff" if grow > 0.0 else "none", grow * 2.0, -from, c1, -n, c2, -n, length, -to, to, to, length, to, under, from, from, -from]
	if grow <= 0.0:
		# Mismo descenso de tono que el puño, para que la sombra continúe en la mano.
		paths += '<path fill="#bfbfbf" stroke="none" d="M%.1f %.1f%sA%.1f %.1f 0 0 1 %.1f %.1fC%.1f %.1f %.1f %.1f %.1f %.1fZ"/>' % [
				length, to, under, from, from, -from * .8, from * .6, c1, o * .46, c2, o * .40, length, to * .62]
		if build == 2 and fore:
			paths += '<path fill="none" stroke="#858585" stroke-width="7" d="M%.1f %.1fQ%.1f %.1f %.1f %.1f"/>' % [
					length * .16, -inner * .34, length * .34, -inner * .42, length * .50, -inner * .16]
	var reach := ceili((maxf(maxf(outer, inner), maxf(from, to)) + grow) * .5) + 2
	return texture("arm%d%s%d_%d" % [build, fore, roundi(length), roundi(grow)],
			Rect2i(-reach, -reach, ceili(length * .5) + 2 * reach, 2 * reach), '<g transform="scale(.5)">%s</g>' % paths)


## Manga corta ceñida al brazo. Solo crece de ancho para alojar el bíceps.
static func sleeve(enemy: bool, near: bool, build := 0) -> Texture2D:
	var fabric := cloth(enemy).darkened(0.0 if near else .18)
	var w: float = [1.0, 1.08, 1.24][build]
	var points := []
	for x: float in [-34, -39, -10, 30, 34, 31, -3, -33, -28, -23, 4, -14, -15, -33, 2, 33, 31, -3, -33]:
		points.append(x * w)
	return texture("sleeve%s%s%d" % [enemy, near, build], Rect2i(-58,-48,116,96),("""
<path fill="#%s" d="M%.1f 18Q%.1f -27 %.1f -32Q%.1f -35 %.1f 15L%.1f 28Q%.1f 19 %.1f 31Z"/>
<path fill="#%s" stroke="none" d="M%.1f 3Q%.1f -25 %.1f -26Q%.1f -17 %.1f -2Z"/>
<path fill="#%s" stroke-width="5" d="M%.1f 12Q%.1f 2 %.1f 9L%.1f 28Q%.1f 19 %.1f 31Z"/>
""" % ([tint(fabric)] + points.slice(0, 8) + [tint(fabric.lightened(.32))] + points.slice(8, 13)
			+ [tint(fabric.darkened(.25))] + points.slice(13))) + """
<path d="M-15 -11L-4 -17L6 -12M-15 -2L-4 -8L6 -3" stroke="#%s" stroke-width="4.5" fill="none"/>
""" % ("ff7b5d" if enemy else "ffdc73"))


static func trouser(enemy: bool) -> Color:
	return Color("626884") if enemy else Color("cfb88b")


## `work` sustituye el pantalón del bando por otra tela, como la del peto de trabajo.
static func leg_piece(enemy: bool, near: bool, thigh: bool, work := Color.TRANSPARENT) -> Texture2D:
	var fabric := (work if work.a > 0.0 else trouser(enemy)).darkened(.0 if near else .19)
	var color := tint(fabric)
	var shadow := tint(fabric.darkened(.25))
	var lit := tint(fabric.lightened(.29))
	var paths := """
<path fill="#%s" d="M-41 -2Q-37 -36 2 -36Q41 -34 44 -1L43 43Q46 83 7 87Q-39 90 -42 56Z"/>
<path stroke="none" fill="#%s" d="M-36 4L-22 40L14 70L32 62Q20 88 -15 79Q-38 68 -36 41Z"/>
<path stroke-width="5" fill="#%s" d="M-41 6L-1 7L-3 40L-39 38Z"/><path stroke-width="4" fill="none" d="M-39 13L-23 20L-4 15"/>
<path stroke="none" fill="#%s" d="M13 18Q38 16 35 47Q19 37 7 45L21 35Z"/>
<path stroke="#%s" fill="none" stroke-width="5" d="M9 62L29 57"/>
""" % [color,shadow,lit,lit,shadow] if thigh else """
<path fill="#%s" d="M-37 -9Q-25 -37 6 -33Q42 -31 40 4L36 24L42 42L33 59L-36 61L-43 41L-35 22Z"/>
<path stroke="none" fill="#%s" d="M-33 -6L-13 12L9 18L-21 25L-9 44L35 41L29 55L-32 55L-37 40L-29 21Z"/>
<path stroke="none" fill="#%s" d="M10 -21Q35 -14 30 8L20 12Z"/>
<path stroke="#%s" d="M-14 40L-27 31M16 34L31 26" stroke-width="4"/>
""" % [color,shadow,lit,shadow]
	return texture("leg"+tint(fabric)+str(near)+str(thigh),Rect2i(-54,-46,108,140),paths)


static func boot(near: bool) -> Texture2D:
	return texture("boot"+str(near),Rect2i(-56,-36,140,100),"""
<path fill="#%s" d="M-40 -26L32 -24L42 1Q75 6 75 37L74 49H-46Q-50 25 -42 10Z"/>
<path fill="#352630" stroke="none" d="M-37 -19L-25 -20V7L13 14L-25 16L-30 32H-41Z"/>
<path fill="#382a31" d="M-46 33Q17 40 75 32L74 50H-46Z"/>
<path stroke="#927973" stroke-width="6" fill="none" d="M1 -13L28 -11M0 0L32 3M43 14Q58 13 61 24"/>
<path stroke="#342430" stroke-width="5" fill="none" d="M32 33Q33 18 42 8M-26 39V48M-6 39V48M24 39V48M48 39V48"/>
""" % ("694f49" if near else "4c3b40"))


## Los puños usan tinta constante. Se pinta la piel con su color final para que
## el brillo, el borde y la sombra no se multipliquen por el tono del recluta.
static func fist(tone: Color) -> Texture2D:
	return texture("fist" + tint(tone), Rect2i(-54,-51,108,102), """
<path d="M-44 -9Q-32 -36 -10 -32L12 -30Q43 -28 44 -4L42 15Q37 39 15 39H-14Q-39 39 -44 18Z" fill="#%s"/>
<path stroke="none" d="M-39 2Q-29 27 3 26L35 20Q30 36 13 34H-10Q-36 37 -39 13Z" fill="#%s"/>
<path stroke="none" d="M-14 -17Q23 -34 37 -11L17 -13L-3 -5Z" fill="#%s"/>
<path d="M18 -6L38 -5M17 7H39M14 20L36 18" fill="none" stroke-width="4.3" stroke="#%s"/>
<path d="M-37 3Q-55 -13 -39 -29Q-26 -45 -3 -38Q13 -35 15 -21Q14 -6 -6 -6L-25 -9" fill="#%s" stroke-width="6.8"/>
<path d="M-31 -26Q-20 -34 -7 -29" fill="none" stroke-width="5" stroke="#%s"/>
""" % [tint(tone), tint(tone.darkened(.25)), tint(tone.lightened(.28)), tint(tone.darkened(.48)), tint(tone), tint(tone.lightened(.32))])


static func grenade() -> Texture2D:
	return texture("grenade", Rect2i(-60,-65,120,130), """
<circle cx="34" cy="-41" r="13" fill="none" stroke-width="7"/>
<path fill="#7c8496" d="M-17 -23V-53H15L27 -23Z"/>
<path fill="#5a773c" d="M-26 -24Q-2 -36 23 -24Q45 -10 42 25Q35 58 -3 56Q-43 55 -45 15Q-45 -8 -26 -24Z"/>
<path d="M-20 -20Q-32 17 -16 49M10 -26Q22 11 10 54M-41 -1H38M-43 24H40" fill="none" stroke-width="6"/>
<path fill="#aebdcb" d="M-23 -50H20L44 -21L48 15L35 16L25 -16L10 -35H-23Z" stroke-width="6"/>
<path d="M-30 -9L-23 -16M-33 10H-28" stroke="#e1fa98" stroke-width="6"/>
""")
