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
	return texture("tunic"+str(enemy), Rect2i(142,313,282,236), """
<path fill="#%s" d="M197 478L184 405Q174 355 235 337L284 328Q366 336 373 393L369 441L380 481Q292 505 197 478Z"/>
<path stroke="none" fill="#%s" d="M201 417Q232 454 293 445L256 430Q308 439 358 410L366 477L202 479Z"/>
<path stroke="none" fill="#%s" d="M197 478Q284 464 373 478L370 504L309 509L283 529L253 509L196 506Z"/>
<path fill="#614335" d="M190 461Q279 470 377 460L378 497Q281 505 190 497Z"/>
<path fill="#b5babc" d="M277 461H323V500H277Z"/><path d="M289 472H308" stroke="#edf0dc" stroke-width="6"/>
<path fill="#9a7046" d="M204 455H258V509H204Z"/><path d="M207 475L230 483L255 475" fill="none" stroke-width="6"/>
<path fill="#%s" d="M227 339L284 325L346 342L313 395L231 362Z"/>
<path stroke="none" d="M248 350L324 353L312 369Z" fill="#fff" opacity=".34"/>
""" % [tint(fabric),tint(fabric.darkened(.32)),tint(trouser(enemy)), "f05449" if enemy else "ffce55"])


static func sleeve(enemy: bool, near: bool) -> Texture2D:
	var fabric := cloth(enemy).darkened(0.0 if near else .18)
	return texture("sleeve"+str(enemy)+str(near),Rect2i(-65,-65,130,130),"""
<path fill="#%s" d="M-50 29Q-57 -32 -12 -42Q42 -49 49 24L45 40Q-4 26 -49 44Z"/>
<path fill="#%s" stroke="none" d="M-42 5Q-34 -39 7 -33Q-21 -23 -23 -2Z"/>
<path stroke="#%s" fill="none" stroke-width="7" d="M-43 26Q-1 13 43 23"/>
""" % [tint(fabric),tint(fabric.lightened(.27)),tint(fabric.darkened(.33))])


static func trouser(enemy: bool) -> Color:
	return Color("626884") if enemy else Color("cfb88b")


static func leg_piece(enemy: bool, near: bool, thigh: bool) -> Texture2D:
	var fabric := trouser(enemy).darkened(.0 if near else .18)
	var color := tint(fabric)
	var shadow := tint(fabric.darkened(.24))
	var lit := tint(fabric.lightened(.18))
	var paths := """
<path fill="#%s" d="M-41 -2Q-37 -36 2 -36Q41 -34 44 -1L43 43Q46 83 7 87Q-39 90 -42 56Z"/>
<path stroke="none" fill="#%s" d="M-36 4L-22 40L14 70L32 62Q20 88 -15 79Q-38 68 -36 41Z"/>
<path stroke-width="5" fill="#%s" d="M-43 6L-2 7L-3 40L-41 38Z"/><path stroke-width="4" fill="none" d="M-41 13L-23 20L-4 15"/>
""" % [color,shadow,lit] if thigh else """
<path fill="#%s" d="M-37 -9Q-25 -37 6 -33Q42 -31 40 4L36 24L42 42L33 59L-36 61L-43 41L-35 22Z"/>
<path stroke="none" fill="#%s" d="M-33 -6L-13 12L9 18L-21 25L-9 44L35 41L29 55L-32 55L-37 40L-29 21Z"/>
<path stroke="none" fill="#%s" d="M10 -21Q35 -14 30 8L20 12Z"/>
""" % [color,shadow,lit]
	return texture("leg"+str(enemy)+str(near)+str(thigh),Rect2i(-54,-46,108,140),paths)


static func boot(near: bool) -> Texture2D:
	return texture("boot"+str(near),Rect2i(-56,-36,140,100),"""
<path fill="#%s" d="M-40 -26L32 -24L42 1Q75 6 75 37L74 49H-46Q-50 25 -42 10Z"/>
<path fill="#382a31" d="M-46 33Q17 40 75 32L74 50H-46Z"/>
<path stroke="#927973" stroke-width="6" fill="none" d="M5 -12L29 -10M4 1L32 4M44 14Q56 14 60 21"/>
""" % ("624d4d" if near else "483a40"))
