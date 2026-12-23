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
}

static var _cache: Dictionary[String, Texture2D] = {}


static func tex(id: String) -> Texture2D:
	if _cache.has(id):
		return _cache[id]
	if ART.has(id):
		return bake(id, ART[id][0], ART[id][1])
	var symbol: String = {"calavera": Symbols._skull(), "estrella": Symbols._star(), "chispa": Symbols._spark().replace(Symbols.SUN, Symbols.WHITE)}[id]
	return bake(id, Vector2(108, 108), '<g transform="translate(4 4)">%s</g>' % symbol, 6.0)


## Rasteriza un SVG la primera vez y lo guarda con `id`.
static func bake(id: String, dims: Vector2, body: String, edge := 7.0) -> Texture2D:
	if not _cache.has(id):
		var img := Image.new()
		if img.load_svg_from_string(_svg(dims, edge, body)) != OK:
			push_error("SVG no válido para %s" % id)
			return null
		img.fix_alpha_edges()
		img.generate_mipmaps()
		_cache[id] = ImageTexture.create_from_image(img)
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
