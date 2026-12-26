shader_type canvas_item;
// Aclara la parte viva igual que hover_outline aclara la imagen fija: sin esto las capas se ven más oscuras.

uniform vec4 glow_color : source_color = vec4(1.0);
uniform float glow : hint_range(0.0, 1.0) = 0.0;

void fragment() {
	COLOR.rgb = COLOR.rgb * (1.0 + 0.10 * glow) + glow_color.rgb * 0.06 * glow;
}
