shader_type canvas_item;
// Oscurece la pantalla salvo hasta dos ventanas redondeadas con borde dorado.
uniform vec2 screen = vec2(1152.0, 648.0);
uniform vec4 hole_a = vec4(0.0); // x, y, ancho y alto
uniform vec4 hole_b = vec4(0.0);
uniform vec4 dim : source_color = vec4(0.03, 0.07, 0.15, 0.76);
uniform vec4 edge : source_color = vec4(1.0, 0.82, 0.25, 1.0);
uniform float pulse = 0.0;

float box(vec2 p, vec4 r) {
	vec2 h = r.zw * 0.5;
	float k = min(14.0, min(h.x, h.y));
	vec2 q = abs(p - r.xy - h) - h + k;
	return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - k;
}

void fragment() {
	vec2 p = UV * screen;
	float d = min(box(p, hole_a), box(p, hole_b));
	float line = 1.0 - smoothstep(1.2, 2.2, abs(d - 1.5));
	float glow = 0.5 * (0.6 + 0.4 * pulse) * exp(-max(d, 0.0) / 9.0) * step(0.0, d);
	vec4 shade = vec4(dim.rgb, dim.a * smoothstep(0.0, 1.5, d));
	COLOR = mix(shade, edge, max(line, glow));
}
