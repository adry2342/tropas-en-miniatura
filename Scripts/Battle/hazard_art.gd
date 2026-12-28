extends Node2D
## Parches en perspectiva. La misma caché de SVG que los biomas conserva una textura
## por suelo. Solo se animan los detalles, sin partículas ni nodos por fotograma.
const SIZE := Vector2(100, 68)
const INK := Color("241b30")
const LIGHT := {
	"pradera": Color("cfe860"), "nieve": Color("ebffff"), "desierto": Color("ffd97a"),
	"volcan": Color("ffcb46"), "bajamar": Color("b4fcff"), "laboratorio": Color("c5ff55"),
	"vacio": Color("e6a1ff"), "neon": Color("8effff")
}

const POOL := """
<path fill="#%s" d="M5 35Q4 29 16 26Q14 20 24 18L38 17Q48 10 69 16Q85 14 84 24Q101 28 90 38Q96 48 77 48Q71 57 53 53Q31 61 24 52Q5 52 11 42Q3 41 5 35Z"/>
<path stroke="none" fill="#%s" d="M9 35Q10 30 23 29Q15 23 33 21Q45 21 51 18Q71 16 76 21L73 25Q95 27 85 34Q77 36 85 39Q89 44 73 44Q68 51 49 48Q29 55 27 48Q11 48 17 42Q23 38 9 35Z"/>
<path stroke="#%s" stroke-width="2.4" d="M26 27Q25 23 42 23M37 47L44 46M65 45Q72 44 71 41L80 40"/>
"""
const DETAILS := {
	"volcan": """
<path fill="#732e36" d="M8 32L4 25L14 17L26 19L31 24L19 30ZM67 17L74 10L84 13L88 23L76 23ZM61 49L72 45L78 47L85 55L71 53L64 57ZM15 48L19 42L30 45L33 52L24 55Z"/>
<path stroke="none" fill="#cc5840" d="M7 25L14 19L25 21L17 25ZM72 16L76 12L82 14L83 17ZM65 49L73 47L78 50L70 50ZM19 47L21 44L28 46L26 49Z"/>
<path stroke="#ffe76b" stroke-width="3" d="M14 35L28 32L37 36L55 29L68 31L80 26M38 36L43 43L53 49M60 30L55 23"/>
<path stroke="#822f26" stroke-width="2" d="M18 29L10 36L3 37M75 50L83 57L91 55L96 59M68 20L65 12L58 8"/>
""",
	"laboratorio": """
<path fill="#34453e" d="M37 36Q39 25 50 25T63 36L58 40V44H43V40Z"/>
<path fill="#d7ff70" stroke="none" d="M41 32L48 34V38Q40 39 41 32ZM53 34L60 32Q61 39 53 38ZM46 41H48V44H46ZM52 41H54V44H52Z"/>
<path fill="#82cb33" d="M6 48Q1 44 7 42L12 45ZM84 52Q80 49 90 47Q99 51 84 52Z"/>
""",
	"bajamar": """
<path fill="none" stroke="#92f3ff" stroke-width="3" d="M15 36Q19 37 25 34Q31 31 35 33M56 23Q63 21 69 23M48 43Q57 44 61 41"/>
<path fill="#fff" stroke="none" d="M26 37L43 25H52L35 37ZM51 33L60 27H65L56 33Z"/>
<path fill="#47bee3" d="M5 47Q2 43 9 43L13 48ZM79 53Q84 47 91 51Q88 56 79 53Z"/>
""",
	"desierto": """
<path stroke="#713e2c" fill="#a65628" d="M26 34C31 18 82 22 79 33C76 50 35 51 34 39C33 31 65 29 62 35C61 39 46 41 49 37C44 40 56 45 67 38C83 26 52 23 26 34Z"/>
<path stroke="#ffda79" stroke-width="3" d="M14 33Q26 20 50 20M84 33Q81 44 62 48M23 39Q26 44 35 45"/>
<path fill="#c47b36" d="M12 30L5 20L12 16L22 24L19 29ZM77 46L88 43L95 49L82 52Z"/>
<path stroke="#ffde88" d="M9 21L12 19L17 23M82 47L87 46"/>
""",
	"pradera": """
<path fill="#394829" d="M5 35L16 26L26 28L35 16L59 20L74 17L92 28L87 38L95 44L68 48L62 55L25 51L18 45L4 44Z"/>
<path stroke="#253021" stroke-width="10" d="M12 39Q25 12 48 34T89 28M14 27Q38 57 55 32T84 43"/>
<path stroke="#839840" stroke-width="5" d="M12 38Q25 11 48 33T89 27M14 26Q38 56 55 31T84 42"/>
<path fill="#ffe4a0" d="M21 25L18 12L30 23ZM38 25L43 13L46 30ZM59 24L65 10L68 23ZM77 25L84 14L84 31ZM41 41L34 52L32 41ZM67 40L74 50L75 37Z"/>
<path fill="#a0c941" d="M8 36Q4 31 2 24Q17 25 16 34ZM46 47Q56 38 62 48Q57 55 46 47ZM85 41Q86 26 98 32Q96 43 85 41Z"/>
<path stroke="#f44e58" stroke-width="5" d="M30 30L32 30M67 28L68 28M23 44L24 44"/>
""",
	"nieve": """
<path fill="#318bbf" d="M4 33L19 19L52 12L83 18L96 31L93 39L72 52L40 56L10 47Z"/>
<path fill="#95ecff" stroke="#286999" d="M5 33L19 19L52 12L83 18L95 31L70 46L39 49L11 42Z"/>
<path fill="#4fc1ea" stroke="none" d="M16 33L46 17L68 19L36 42L22 40ZM55 43L81 24L91 30L69 43Z"/>
<path stroke="#fff" stroke-width="3" d="M12 32L21 21L48 15M28 34L45 22M38 33L47 27M60 45L70 43L87 33"/>
<path stroke="#166992" stroke-width="1.8" d="M15 45L38 39L32 36L56 33L74 18M51 34L63 37L82 32M45 48L51 39L46 35"/>
""",
	"vacio": """
<path fill="#492582" d="M5 34C4 27 25 15 43 16L39 12Q83 9 96 29L87 28Q104 47 59 51L65 55Q21 59 7 41L14 42Z"/>
<path fill="#aa60f2" stroke="none" d="M12 35C22 14 82 13 83 29C74 20 36 20 32 32Q23 39 36 44Q14 41 24 33ZM92 33C84 52 25 53 18 39C40 53 76 39 70 29Q84 31 77 39Z"/>
<ellipse cx="50" cy="33" rx="19" ry="10" fill="#160f31" stroke="#ffadef" stroke-width="3"/>
<path stroke="#ffe7ff" stroke-width="2" d="M19 27Q25 20 44 19M74 43Q64 48 55 47"/>
""",
	"neon": """
<path fill="#332549" d="M5 35L22 15H78L95 35V43L80 53H20L5 43Z"/>
<path fill="#24427a" stroke="#37dfff" d="M10 34L25 19H75L90 34L77 44H23Z"/>
<path stroke="#ff77cf" stroke-width="3" d="M18 28L25 21H37M63 21H75L82 28M30 48H40M60 48H70"/>
<path fill="#ffef65" d="M52 13L34 35L47 34L41 49L68 25H54L62 13Z"/>
<path stroke="#d4ffff" d="M24 34H29M73 34H78"/>
"""
}

var _kind: String
var _tile: Texture2D
var _age := 0.0
var _hit := 1.0
var _tick := 0.0
var _tint: Color


func setup(biome: String, footprint: Vector2, variation: int) -> void:
	_kind = biome
	_age = posmod(variation, 79) * 0.53
	_tint = LIGHT[biome]
	var body := Biome.contact(50, 46, 76)
	match biome:
		"volcan": body += POOL % ["932833","ff7118","fff486"]
		"bajamar": body += POOL % ["217aab","36bbe7","c7fbff"]
		"laboratorio": body += POOL % ["367a33","9de926","edff9b"]
		"desierto": body += POOL % ["864928","db8839","ffc359"]
	body += DETAILS[biome]
	_tile = Biome.piece("peligro_" + biome, SIZE, body, 2.5)
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	scale = footprint / SIZE
	queue_redraw()


func trigger() -> void:
	_hit = 0.0
	queue_redraw()


func _process(delta: float) -> void:
	_age += delta
	_hit = minf(1.0, _hit + delta * 2.2)
	_tick += delta
	if _tick >= 1.0 / 30.0:
		_tick = fmod(_tick, 1.0 / 30.0)
		queue_redraw()


func _draw() -> void:
	if not _tile:
		return
	draw_set_transform(-SIZE * 0.5)
	var spring := sin(_hit * TAU * 1.5) * (1.0 - _hit) * 0.10
	var extent := SIZE * Vector2(1.0 + spring, 1.0 - spring)
	draw_texture_rect(_tile, Rect2((SIZE - extent) * 0.5, extent), false)
	match _kind:
		"volcan", "laboratorio":
			for i in 3:
				var p := fposmod(_age * 0.72 + i * 0.38, 1.0)
				var at := Vector2(25 + 25 * i, 31 - 17 * p + (8 if i != 1 else -6))
				var r := 4.5 * sin(PI * p)
				if r < 0.6:
					continue
				draw_circle(at, r + 1.5, INK, true, -1, true)
				draw_circle(at, r, _tint, true, -1, true)
				draw_arc(at, r * 0.74, 0.2, 1.65, 8, Color(INK, 0.32), 1.2, true)
				draw_circle(at - Vector2.ONE * r * 0.34, r * 0.31, Color.WHITE, true, -1, true)
			if _kind == "volcan":
				for i in 2:
					var heat := fposmod(_age * 0.63 + i * 0.55, 1.0)
					var wisp := Vector2(26 + i * 47 + 6 * sin(heat * 3.8), 27 - 25 * heat)
					draw_circle(wisp, 3 + heat * 4, Color("433249", sin(PI * heat) * 0.36), true, -1, true)
					draw_line(wisp + Vector2(-4, 2), wisp + Vector2(-3, 5), Color("ffed86", sin(PI * heat)), 2, true)
		"neon":
			for side in [-1, 1]:
				var from := Vector2(50 + 34 * side, 33)
				var path := PackedVector2Array([from, from + Vector2(-7 * side, sin(_age * 16) * 8), from + Vector2(-12 * side, -3), from + Vector2(-19 * side, 2)])
				draw_polyline(path, Color("128bff"), 5, true)
				draw_polyline(path, _tint, 2, true)
		"desierto", "vacio", "bajamar":
			for i in 3:
				var water := _kind == "bajamar"
				var p := fposmod(_age * 0.61 + i / 3.0, 1.0)
				var r := 12.0 + 26.0 * (p if water else 1.0 - p)
				var a := PI * i + (0.0 if water else _age * 2.9)
				draw_set_transform(Vector2.ZERO, 0, Vector2(1, 0.42))
				draw_arc(Vector2.ZERO, r, a, a + 1.75, 12, Color(_tint, sin(PI * p)), 3.6, true)
		"pradera", "nieve":
			for i in 3:
				var at := Vector2(20 + 30 * i, 17 + 20 * (i % 2))
				var r := maxf(0, sin(_age * 3.7 + i * 2.1)) * 6
				if r > 1:
					if _kind == "nieve":
						var star := PackedVector2Array()
						for j in 8:
							star.append(at + Vector2.from_angle(j * PI / 4) * r * (1.25 if j % 2 == 0 else 0.32))
						draw_colored_polygon(star, Color.WHITE)
					else:
						var leaf := Vector2.from_angle(-0.7 + 0.3 * sin(_age * 3 + i)) * r
						draw_line(at, at + leaf, Color("344422"), 5.0, true)
						draw_line(at, at + leaf, _tint, 2.5, true)
	if _hit < 1:
		draw_set_transform(Vector2.ZERO, 0, Vector2(1, 0.45))
		draw_arc(Vector2.ZERO, 16 + 32 * _hit, 0, TAU, 40, Color(_tint, 0.8 * (1 - _hit)), 3, true)
		draw_set_transform(Vector2.ZERO)
		for i in 9:
			var dir := Vector2.from_angle(i * TAU / 9.0) * Vector2(1.0, 0.46)
			var pos := dir * (17 + 31 * _hit) + Vector2.UP * (22 * sin(PI * _hit))
			draw_line(pos, pos + dir * 8, Color(_tint, 1.0 - _hit), 3.5, true)
