class_name BattlefieldBackground
extends CanvasLayer
## Suelo del campo de batalla: hierba oliva con manchas de tierra, una franja de tierra de nadie
## en el centro y viñeteado suave. Es un shader procedural (sin texturas) a pantalla completa,
## así que se adapta solo a cualquier tamaño de ventana y no cuesta nada generarlo.
## Vive en una capa por debajo de todo (layer -10) y se mantiene también durante el combate.

const SHADER_CODE := """
shader_type canvas_item;

uniform vec4 grass_light : source_color = vec4(0.53, 0.68, 0.32, 1.0);
uniform vec4 grass_dark : source_color = vec4(0.37, 0.54, 0.28, 1.0);
uniform vec4 dirt : source_color = vec4(0.75, 0.56, 0.33, 1.0);
uniform vec4 dirt_dark : source_color = vec4(0.65, 0.46, 0.28, 1.0);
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
	float path = 1.0 - smoothstep(0.0, 0.002, bank);
	float dirt_tone = smoothstep(0.36, 0.38, noise(px / vec2(56.0, 26.0)));
	col = mix(col, dirt_dark.rgb * 0.84, 1.0 - smoothstep(0.003, 0.006, bank));
	col = mix(col, mix(dirt_dark.rgb, dirt.rgb, 0.38 + 0.4 * dirt_tone), path);
	// Pequeños grupos de hierba y piedrecitas en el camino.
	vec2 cell = vec2(67.0, 46.0);
	vec2 id = floor(px / cell);
	vec2 p = mod(px, cell) - cell * (0.25 + 0.5 * vec2(hash(id), hash(id + 7.0)));
	if (hash(id + 3.0) > 0.53) {
		if (bank > 0.012 && p.y < 0.0 && p.y > -8.0) {
			float h = -p.y / 8.0;
			float blade = min(abs(p.x - 2.0 * h), abs(p.x + 2.0 + 5.0 * h));
			if (blade < (1.0 - h) * 2.6) { col *= 0.74; }
		} else if (bank < -0.01 && abs(p.x) + 2.5 * abs(p.y) < 5.5) {
			col *= p.y > 0.0 ? 0.79 : 1.14;
		}
	}
	vec2 q = UV - 0.5;
	col *= 1.0 - dot(q, q) * 0.31;
	COLOR = vec4(col, 1.0);
}
"""

var _rect: ColorRect


func _ready() -> void:
	layer = -10
	_rect = ColorRect.new()
	_rect.name = "Ground"
	_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var shader := Shader.new()
	shader.code = SHADER_CODE
	var mat := ShaderMaterial.new()
	mat.shader = shader
	mat.set_shader_parameter("seed", randf() * 10.0)
	_rect.material = mat
	add_child(_rect)
	get_viewport().size_changed.connect(_update_size)
	_update_size()


func _update_size() -> void:
	if _rect and _rect.material:
		(_rect.material as ShaderMaterial).set_shader_parameter("screen_size", get_viewport().get_visible_rect().size)
