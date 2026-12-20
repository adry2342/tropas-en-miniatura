class_name BattlefieldBackground
extends CanvasLayer
## Terreno de maqueta. Se vuelve a pintar al cambiar la superficie de dibujo.
## Un solo pase de textura por fotograma, sin repetir el ruido ni la vegetación.

const Art := preload("res://Scripts/Troops/figurine_art.gd")
const SHADER_CODE := """
shader_type canvas_item;

uniform vec4 grass_light : source_color = vec4(0.59, 0.73, 0.35, 1.0);
uniform vec4 grass_dark : source_color = vec4(0.33, 0.54, 0.30, 1.0);
uniform vec4 dirt : source_color = vec4(0.86, 0.68, 0.43, 1.0);
uniform vec4 dirt_dark : source_color = vec4(0.70, 0.50, 0.34, 1.0);
uniform vec2 screen_size = vec2(1152.0, 648.0);
uniform float seed = 0.0;

float hash(vec2 p) {
	// Las cuatro esquinas compartidas deben producir exactamente el mismo valor.
	uvec2 grid = uvec2(ivec2(round(p)));
	uint n = grid.x * 1597334677u + grid.y * 3812015801u + uint(seed * 10000.0);
	n = (n ^ (n >> 16u)) * 2246822519u;
	n = (n ^ (n >> 13u)) * 3266489917u;
	return float(n ^ (n >> 16u)) / 4294967295.0;
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), u.x),
			mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), u.x), u.y);
}

void fragment() {
	vec2 px = UV * screen_size;
	float g = noise(px / 116.0) * 0.8 + noise(px / 34.0) * 0.2;
	float tone = 0.26 + 0.30 * smoothstep(0.35, 0.37, g) + 0.28 * smoothstep(0.66, 0.68, g);
	vec3 col = mix(grass_dark.rgb, grass_light.rgb, tone);
	float cx = abs(UV.x - 0.5 + 0.045 * sin(UV.y * 6.0 + seed));
	float bank = cx - 0.09 - 0.039 * (noise(px / 70.0) - 0.5) - 0.012 * noise(px / 19.0);
	float aa = max(fwidth(bank), 0.0004);
	float path = 1.0 - smoothstep(-aa, aa, bank);
	float dirt_tone = smoothstep(0.36, 0.38, noise(px / vec2(56.0, 26.0)));
	// Labio de hierba, borde de tierra y dos huellas de rodadura discontinuas.
	col *= 1.0 + .115 * (1.0 - smoothstep(.007, .012, bank));
	col = mix(col, dirt_dark.rgb * .69, 1.0 - smoothstep(.004-aa, .004+aa, bank));
	col = mix(col, mix(dirt_dark.rgb, dirt.rgb, 0.38 + 0.4 * dirt_tone), path);
	float track = abs(cx - .038 + noise(px / vec2(400., 96.)) * .007);
	float tyre = (1. - smoothstep(.004, .006, track)) * smoothstep(.33, .63, g);
	col *= 1. - .073 * tyre + .070 * (1. - smoothstep(.001, .002, abs(track - .006))) * tyre;
	col *= .94 + .125 * (1. - UV.y);
	vec2 q = UV - 0.5;
	col *= 1.0 - dot(q, q) * 0.31;
	COLOR = vec4(col, 1.0);
}
"""

const DECALS := [
	"""<ellipse cx="46" cy="48" rx="33" ry="6" fill="#355035" opacity=".29"/>
	<path d="M37 48Q26 26 10 23Q29 19 42 36Q39 19 52 5L53 36Q63 22 85 25L59 48Z" fill="#416a39"/>
	<path d="M40 43L20 26L37 33L48 42L50 20L54 43L78 28L57 47Z" fill="#adcc49"/>""",
	"""<path d="M6 38Q21 39 29 48L42 18L41 49L57 35L48 52H25Z M63 48L75 30L72 48Z" fill="#446937"/>
	<path d="M18 37L24 42L10 38Z M48 24L55 13L58 17Z" fill="#dbdf72"/>""",
	"""<path d="M2 42L13 34H58L74 43L54 53H21ZM76 26L87 24L93 32H72Z" fill="#895237"/>
	<path d="M12 38L29 21L53 23L63 36L40 44ZM73 26L80 18L91 21L86 27Z" fill="#e1ae6d"/>
	<path d="M13 38L30 21L52 23L30 29ZM74 25L81 18H89Z" fill="#ffe2a0"/>""",
	"""<path d="M4 28L55 25L43 31ZM54 41H88L79 46H52Z" fill="#794325"/>
	<path d="M6 32H44L30 35ZM55 45H76L64 48Z" fill="#ffdb8d"/>""",
	"""<ellipse cx="50" cy="49" rx="34" ry="6" fill="#395530" opacity=".34"/>
	<path d="M40 52Q28 28 9 32Q28 28 42 38L36 20L54 40L80 22L61 49Z" fill="#3b623b"/>
	<path d="M34 22Q27 11 41 13Q51 2 56 13Q69 22 52 23Q48 35 40 22ZM69 25L75 13L86 22L82 30Z" fill="#ffe295"/>
	<circle cx="47" cy="18" r="6" fill="#e58b38"/>"""
]

var _surface := SubViewport.new()
var _ground := ColorRect.new()
var _dressing := Node2D.new()
var _land_seed := 0.0
var _art_size := Vector2.ZERO


func _ready() -> void:
	layer = -10
	_land_seed = randf() * 10.0
	_surface.name = "GroundCache"
	_surface.disable_3d = true
	_surface.gui_disable_input = true
	_surface.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(_surface)
	_ground.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var shader := Shader.new()
	shader.code = SHADER_CODE
	var mat := ShaderMaterial.new()
	mat.shader = shader
	mat.set_shader_parameter("seed", _land_seed)
	_ground.material = mat
	_surface.add_child(_ground)
	_surface.add_child(_dressing)
	_dressing.draw.connect(_scatter)
	var screen := TextureRect.new()
	screen.name = "Ground"
	screen.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	screen.set_anchors_preset(Control.PRESET_FULL_RECT)
	screen.mouse_filter = Control.MOUSE_FILTER_IGNORE
	screen.texture = _surface.get_texture()
	add_child(screen)
	get_viewport().size_changed.connect(_update_size)
	_update_size()


func _update_size() -> void:
	var visible := get_viewport().get_visible_rect().size
	var pixels := Vector2i((visible * get_viewport().get_screen_transform().get_scale()).round())
	if visible.x <= 0 or visible.y <= 0 or pixels.x < 2 or pixels.y < 2:
		return
	if visible == _art_size and pixels == _surface.size:
		return
	_art_size = visible
	_surface.size = pixels
	_surface.canvas_transform = Transform2D(0.0, Vector2(pixels) / visible, 0, Vector2.ZERO)
	_ground.size = visible
	(_ground.material as ShaderMaterial).set_shader_parameter("screen_size", visible)
	_dressing.queue_redraw()
	_surface.render_target_update_mode = SubViewport.UPDATE_ONCE


func _scatter() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = int(_land_seed * 10000)
	var stamps: Array[Texture2D] = []
	for i in DECALS.size():
		stamps.append(Art.texture("ground%d" % i, Rect2i(0,0,96,60), '<g stroke="none">' + DECALS[i] + '</g>'))
	for y in range(0, ceili(_art_size.y), 50):
		for x in range(0, ceili(_art_size.x), 69):
			if rng.randf() < .38:
				continue
			var point := Vector2(x + rng.randf_range(7,62), y + rng.randf_range(6,44))
			var distance := absf(point.x / _art_size.x - .5 + .045 * sin(point.y / _art_size.y * 6 + _land_seed))
			var road := distance < .072
			if not road and distance < .128:
				continue
			var i := rng.randi_range(0,1) + (2 if road else 0)
			if not road and rng.randf() < .075:
				i = 4
			var k := rng.randf_range(.15, .31)
			_dressing.draw_set_transform(point, rng.randf_range(-.12, .12), Vector2(k if rng.randf() < .5 else -k, k))
			_dressing.draw_texture(stamps[i], Vector2(-48,-30), Color(1,1,1,.76 if i != 3 else .42))
