class_name FxArt
extends RefCounted
## Piezas dibujadas de los efectos de combate. Cada SVG se rasteriza una vez y se reutiliza teñido.
## Mismo contorno y materiales que las armas y el Códice (_dev/docs/ANIMACION_RECLUTA.md).

const Symbols := preload("res://Scripts/UI/supply_art.gd")
const INK := Color("241b30")
## Capa de lo que está en el suelo. Las bajas pasan a -2: vainas, trampas y manchas van por debajo de ellas.
const GROUND_Z := -3

## Tamaño de la mesa y dibujo. `voluta` y `disco` son blancos para poder teñirlos.
const ART := {
	"disco": [Vector2(128, 128), '<circle cx="64" cy="64" r="62" fill="#fff" stroke="none"/>'],
	"voluta": [Vector2(128, 128), '<circle cx="64" cy="64" r="62" fill="#fff" stroke="none"/><path stroke="none" fill="#c9c2d2" d="M117 34A62 62 0 1 1 16 104A66 66 0 0 0 117 34Z"/><path stroke="none" fill="#a59cb4" d="M125 58A62 62 0 0 1 38 120A74 74 0 0 0 125 58Z"/>'],
	"brillo": [Vector2(128, 128), '<defs><radialGradient id="g"><stop offset="0" stop-color="#fff" stop-opacity="1"/><stop offset=".35" stop-color="#fff" stop-opacity=".55"/><stop offset="1" stop-color="#fff" stop-opacity="0"/></radialGradient></defs><circle cx="64" cy="64" r="63" fill="url(#g)" stroke="none"/>'],
	"quemado": [Vector2(160, 96), '<g stroke="none" fill="#241b30"><path fill-opacity=".17" d="M12 52C6 40 22 36 27 27C35 14 55 20 70 13C88 6 106 13 120 19C137 22 134 33 146 41C158 52 142 60 135 69C124 82 104 77 87 84C68 91 52 80 37 78C20 76 24 63 12 52Z"/><path fill-opacity=".20" d="M36 50C34 38 52 37 64 31C80 25 96 31 110 36C124 41 124 53 113 60C100 69 84 67 69 69C52 70 38 62 36 50Z"/><ellipse cx="80" cy="50" rx="23" ry="10" fill-opacity=".22"/><circle cx="20" cy="73" r="4" fill-opacity=".2"/><circle cx="147" cy="68" r="3.5" fill-opacity=".2"/><circle cx="132" cy="17" r="3" fill-opacity=".2"/></g>'],
	"cascote": [Vector2(64, 64), '<path fill="#7b5b46" d="M12 22L33 8L54 20L57 42L36 57L11 47Z"/><path stroke="none" fill="#a77f5c" d="M18 24L33 14L48 22L34 32Z"/><path stroke="none" fill="#573d37" d="M36 36L51 27L52 40L37 51Z"/>'],
	"saco": [Vector2(140, 96), '<path fill="#cdab72" d="M9 22Q5 11 17 12Q70 5 123 12Q135 11 131 22Q138 48 131 74Q135 86 122 84Q70 92 18 84Q5 86 9 74Q2 48 9 22Z"/><path stroke="none" fill="#a98452" d="M8 60Q60 76 104 66Q124 60 128 30Q135 50 128 72Q131 81 121 80Q70 88 19 80Q9 81 12 72Z"/><path stroke="none" fill="#ecd6a3" d="M16 20Q66 11 104 16Q68 20 40 25Q20 29 14 44Q11 30 16 20Z"/><path stroke="#8d6a41" stroke-width="5" d="M112 17Q105 48 112 79"/><path stroke="#8d6a41" stroke-width="4" d="M106 28L118 30M104 42L117 43M104 56L117 55M106 69L118 67M30 50Q44 56 58 54M46 38Q56 41 66 39"/>'],
	"saco_verde": [Vector2(140, 96), '<path fill="#aaa36c" d="M9 22Q5 11 17 12Q70 5 123 12Q135 11 131 22Q138 48 131 74Q135 86 122 84Q70 92 18 84Q5 86 9 74Q2 48 9 22Z"/><path stroke="none" fill="#86804f" d="M8 60Q60 76 104 66Q124 60 128 30Q135 50 128 72Q131 81 121 80Q70 88 19 80Q9 81 12 72Z"/><path stroke="none" fill="#cfc995" d="M16 20Q66 11 104 16Q68 20 40 25Q20 29 14 44Q11 30 16 20Z"/><path stroke="#6a6741" stroke-width="5" d="M112 17Q105 48 112 79"/><path stroke="#6a6741" stroke-width="4" d="M106 28L118 30M104 42L117 43M104 56L117 55M106 69L118 67M30 50Q44 56 58 54M46 38Q56 41 66 39"/>'],
	"cepo": [Vector2(180, 110), '<path stroke-width="7" d="M10 58H6M170 58H174"/><path fill="#6d7894" d="M10 58A80 44 0 0 1 170 58L148 58A58 27 0 0 0 32 58Z"/><g fill="#dce7ee" stroke-width="5"><path d="M34 47L50 55L52 33ZM60 34L74 48L80 25ZM100 25L106 48L120 34ZM128 33L130 55L146 47Z"/></g><ellipse cx="90" cy="62" rx="27" ry="12" fill="#c5572f"/><path stroke="none" fill="#f58a4b" d="M70 59Q88 49 108 58Q90 57 72 63Z"/><path fill="#98a5bd" d="M10 58A80 44 0 0 0 170 58L148 58A58 27 0 0 1 32 58Z"/><path stroke="#dce7ee" stroke-width="4" d="M24 74Q44 92 74 95"/><g fill="#f4f8fa" stroke-width="5"><path d="M36 73L46 56L58 82ZM68 86L79 66L90 88ZM98 88L110 65L118 84ZM126 81L137 56L145 72Z"/></g><circle cx="12" cy="58" r="9" fill="#ffc440" stroke-width="5"/><circle cx="168" cy="58" r="9" fill="#ffc440" stroke-width="5"/>'],
	"cepo_cerrado": [Vector2(150, 90), '<path fill="#6d7894" d="M10 70Q14 26 40 18L52 30Q34 40 32 70ZM140 70Q136 26 110 18L98 30Q116 40 118 70Z"/><g fill="#f4f8fa" stroke-width="5"><path d="M40 20L70 27L46 38ZM34 42L66 48L33 60ZM110 20L80 27L104 38ZM116 42L84 48L117 60Z"/></g><path fill="#98a5bd" d="M6 62H144V80H6Z"/><path stroke="#dce7ee" stroke-width="4" d="M20 69H86"/><circle cx="14" cy="71" r="9" fill="#ffc440" stroke-width="5"/><circle cx="136" cy="71" r="9" fill="#ffc440" stroke-width="5"/>'],
	"mina": [Vector2(120, 90), '<path fill="#4f5b3a" d="M8 48A52 28 0 0 1 112 48V58A52 28 0 0 1 8 58Z"/><ellipse cx="60" cy="46" rx="52" ry="28" fill="#7f8f4e"/><path stroke="none" fill="#b0bf6c" d="M16 42Q34 22 70 23Q38 28 26 48Z"/><ellipse cx="60" cy="42" rx="25" ry="13" fill="#596787"/><path d="M22 52L34 48M98 52L86 48M60 72V62"/>'],
	"estaca": [Vector2(60, 110), '<path fill="#a86b3c" d="M17 18L30 7L44 18L41 78L30 104L19 78Z"/><path stroke="none" fill="#7a482d" d="M33 16L39 20L37 77L30 95Z"/><path stroke="none" fill="#dca267" d="M22 21L30 14L31 22L25 27V70L23 66Z"/><path fill="#cdd6e2" d="M12 34H48V46H12Z"/>'],
	"gota": [Vector2(80, 100), '<path fill="#ed4751" d="M40 6Q72 48 72 64Q70 94 40 94Q10 94 8 64Q8 48 40 6Z"/><path stroke="none" fill="#a92c46" d="M44 86Q66 82 65 56Q62 74 34 84Z"/><path stroke="#ffd7cf" stroke-width="7" d="M22 64Q23 50 32 40"/>'],
	"escudo_guardia": [Vector2(100, 116), '<path fill="#ffcb4d" d="M50 7Q70 19 92 20Q95 82 50 109Q5 82 8 20Q30 19 50 7Z"/><path stroke="none" fill="#d98f2b" d="M50 11Q69 23 88 24Q90 80 50 104Z"/><path fill="#3f8fdc" stroke-width="4" d="M50 23Q64 31 80 32Q80 74 50 94Q20 74 20 32Q36 31 50 23Z"/><path stroke="none" fill="#2b69b4" d="M50 26Q64 33 78 34Q77 73 50 91Z"/><path stroke="#a9dcff" stroke-width="4.500" d="M27 40Q27 52 31 61"/><path fill="#fff6dc" stroke-width="4" d="M50 38L55.5 51.500L70 52.500L59 62L62.500 76L50 68.500L37.500 76L41 62L30 52.500L44.500 51.500Z"/>'],
	"escudo_guardia_rival": [Vector2(100, 116), '<path fill="#c9d6e6" d="M50 7Q70 19 92 20Q95 82 50 109Q5 82 8 20Q30 19 50 7Z"/><path stroke="none" fill="#8797b3" d="M50 11Q69 23 88 24Q90 80 50 104Z"/><path fill="#e0483f" stroke-width="4" d="M50 23Q64 31 80 32Q80 74 50 94Q20 74 20 32Q36 31 50 23Z"/><path stroke="none" fill="#a92c46" d="M50 26Q64 33 78 34Q77 73 50 91Z"/><path stroke="#ffb3a6" stroke-width="4.500" d="M27 40Q27 52 31 61"/><path fill="#fff6dc" stroke-width="4" d="M50 38Q68 38 68 55Q68 63 61 66V75H39V66Q32 63 32 55Q32 38 50 38Z"/><g stroke="none" fill="#241b30"><circle cx="43" cy="55" r="4.500"/><circle cx="57" cy="55" r="4.500"/><path d="M47 75V68H49V75ZM52 75V68H54V75Z"/></g>'],
	# Cadena: eslabón de cara y de canto. Blancos por dentro para poder teñirlos.
	"eslabon": [Vector2(96, 60), '<path fill="#f4f4f4" fill-rule="evenodd" d="M30 5H66A25 25 0 0 1 66 55H30A25 25 0 0 1 30 5ZM34 21A9 9 0 0 0 34 39H62A9 9 0 0 0 62 21Z"/><path stroke="none" fill="#b9b2c0" d="M9 36A22 22 0 0 0 30 51H66A22 22 0 0 0 87 36A24 20 0 0 1 66 45H30A24 20 0 0 1 9 36Z"/><path stroke="#fff" stroke-width="5" d="M28 12H60"/>'],
	"astilla": [Vector2(84, 36), '<path fill="#fff" d="M5 18L54 6L79 18L54 30Z"/>'],
	"eslabon_canto": [Vector2(76, 34), '<rect x="5" y="6" width="66" height="22" rx="11" fill="#e2dfe6"/><path stroke="none" fill="#a9a2b2" d="M9 19H67Q64 25 58 25H18Q11 25 9 19Z"/><path stroke="#fff" stroke-width="4" d="M17 12H50"/>'],
	# Equipo de campaña (field_kit.gd)
	"bote_humo_suelo": [Vector2(76, 108), '<path fill="#97a9bd" d="M28 24V9H50V24Z"/><path fill="#e8edf3" d="M12 24H64V98Q38 106 12 98Z"/><path stroke="none" fill="#b3bccd" d="M49 27H61V96L49 99Z"/><path fill="#3bb3c9" d="M12 48H64V76H12Z"/><path stroke="none" fill="#237f9c" d="M49 51H61V73H49Z"/><path stroke="#ffffff" stroke-width="6" d="M22 34V40"/>'],
	"bengala_suelo": [Vector2(60, 110), '<path fill="#ffe08a" d="M20 24L23 8H37L40 24Z"/><path fill="#ed4751" d="M15 24H45V82H15Z"/><path stroke="none" fill="#a92c46" d="M34 27H42V79H34Z"/><path fill="#fff2d8" d="M15 40H45V52H15Z"/><path fill="#596787" d="M19 82H41L30 104Z"/><path stroke="#ffb3a6" stroke-width="5" d="M23 60V72"/>'],
	"caja_suelo": [Vector2(148, 116), '<path fill="#6f8a45" d="M12 40L28 12H120L136 40V104H12Z"/><path stroke="none" fill="#93ad5c" d="M18 40L31 16H117L130 40Z"/><path stroke="none" fill="#506932" d="M16 78H132V100H16Z"/><path d="M12 40H136"/><path fill="#4b5a78" d="M30 40H46V104H30ZM102 40H118V104H102Z"/><path stroke="none" fill="#7f90b0" d="M34 44H39V100H34ZM106 44H111V100H106Z"/><path fill="#ffc440" d="M62 54H86V84H62Z"/><path stroke-width="5" d="M70 62V76M78 62V76"/>'],
	"carga": [Vector2(36, 64), '<path fill="#ffc440" d="M7 26H29V57H7Z"/><path fill="#ff8a45" d="M7 26Q8 10 18 6Q28 10 29 26Z"/><path stroke="none" fill="#fff0b0" d="M11 30H16V53H11Z"/>'],
	"espino": [Vector2(176, 96), '<g stroke-width="13"><ellipse cx="38" cy="50" rx="25" ry="34"/><ellipse cx="72" cy="50" rx="25" ry="34"/><ellipse cx="106" cy="50" rx="25" ry="34"/><ellipse cx="138" cy="50" rx="25" ry="34"/></g><g stroke="#c3d0e0" stroke-width="5.5"><ellipse cx="38" cy="50" rx="25" ry="34"/><ellipse cx="72" cy="50" rx="25" ry="34"/><ellipse cx="106" cy="50" rx="25" ry="34"/><ellipse cx="138" cy="50" rx="25" ry="34"/></g><path stroke-width="4.5" fill="#ffffff" d="M38 5L45 21L31 21ZM89 11L97 26L82 27ZM138 5L145 21L131 21ZM55 93L48 77L63 77ZM122 93L115 77L130 77ZM4 50L18 43V57ZM172 50L158 43V57Z"/>'],
	"caballete": [Vector2(150, 130), '<path fill="#8a5631" d="M113 12L131 22L46 120L28 110Z"/><path fill="#b87a45" d="M19 22L37 12L122 110L104 120Z"/><path stroke="none" fill="#dca267" d="M27 23L35 18L70 58L63 64Z"/><path fill="#c3d0e0" d="M60 52H90V68H60Z"/><path stroke-width="5" d="M70 53V67M80 53V67"/>'],
}

static var _cache: Dictionary[String, Texture2D] = {}


static func tex(id: String) -> Texture2D:
	if _cache.has(id):
		return _cache[id]
	if ART.has(id):
		return bake(id, ART[id][0], ART[id][1])
	var symbol: String = {"calavera": Symbols._skull(), "estrella": Symbols._star(), "chispa": Symbols._spark().replace(Symbols.SUN, Symbols.WHITE)}[id]
	return bake(id, Vector2(108, 108), '<g transform="translate(4 4)">%s</g>' % symbol, 6.0)


## Rasteriza un SVG la primera vez y lo guarda con `id`. Con `sharp` tiene más píxeles, pero la textura sigue
## diciendo que mide `dims`: se ve nítida ampliada sin cambiar ninguna medida de quien la usa.
static func bake(id: String, dims: Vector2, body: String, edge := 7.0, sharp := 1.0) -> Texture2D:
	if not _cache.has(id):
		var img := Image.new()
		if img.load_svg_from_string(_svg(dims, edge, body), sharp) != OK:
			push_error("SVG no válido para %s" % id)
			return null
		img.fix_alpha_edges()
		img.generate_mipmaps()
		var baked := ImageTexture.create_from_image(img)
		if sharp != 1.0:
			baked.set_size_override(Vector2i(dims))
		_cache[id] = baked
	return _cache[id]


static func _svg(dims: Vector2, edge: float, body: String) -> String:
	return '<svg xmlns="http://www.w3.org/2000/svg" width="%d" height="%d" viewBox="0 0 %d %d"><g stroke="#241b30" stroke-width="%s" stroke-linejoin="round" stroke-linecap="round" fill="none">%s</g></svg>' % [
			dims.x, dims.y, dims.x, dims.y, edge, body]


## Rasteriza todo antes del combate para no dar un tirón con la primera explosión.
static func warm() -> void:
	for id: String in ART:
		tex(id)
	for id in ["calavera", "estrella", "chispa"]:
		tex(id)


## Pieza centrada en `at`, con `width` de ancho.
static func stamp(on: CanvasItem, id: String, at: Vector2, width: float, color := Color.WHITE, squash := 1.0) -> void:
	if width < 0.5:
		return
	var t := tex(id)
	var dims := t.get_size() * (width / t.get_width()) * Vector2(1.0, squash)
	on.draw_texture_rect(t, Rect2(at - dims * 0.5, dims), false, color)


## Humo o fuego de dibujos: primero todo el contorno y después las volutas, así solo se ve el borde exterior.
## Cada voluta es [centro, radio, color].
static func puffs(on: CanvasItem, list: Array, edge := 1.8, ink := INK) -> void:
	for p in list:
		if p[1] > 0.6:
			stamp(on, "disco", p[0], (p[1] + edge) * 2.0, ink)
	for p in list:
		if p[1] > 0.6:
			stamp(on, "voluta", p[0], p[1] * 2.0, p[2])
