shader_type canvas_item;
render_mode unshaded;

uniform vec4 near_leg;
uniform vec4 far_leg;
uniform vec2 hip;
uniform vec2 head;
uniform vec2 gun;
uniform float strength;

// Distancia a una pieza articulada. Se funden antes de aplicar la opacidad.
float limb(vec2 p, vec2 a, vec2 b, float radius) {
	vec2 v = b - a;
	float t = clamp(dot(p-a, v) / max(dot(v,v), .001), 0., 1.);
	return length(p - a - t * v) - radius;
}

float leg(vec2 p, vec4 pose, vec2 pelvis) {
	float d = limb(p, pelvis, pose.xy, 10.);
	d = min(d, limb(p, pose.xy, pose.zw, 8.));
	return min(d, limb(p, pose.zw - vec2(6.,0.), pose.zw + vec2(10.,0.), 6.));
}

void fragment() {
	vec2 q = UV * vec2(220., 100.) - vec2(157., 21.);
	float height = smoothstep(0., 34., q.y);
	vec2 stretch = vec2(1., 1.85);
	vec2 p = q * stretch;
	vec4 axes = stretch.xyxy;
	float d = min(leg(p, near_leg * axes, hip * stretch), leg(p, far_leg * axes, hip * stretch));
	vec2 shoulder = mix(hip, head, .58);
	d = min(d, limb(p, hip * stretch, shoulder * stretch, 18.));
	d = min(d, limb(p, shoulder * stretch, gun * stretch, 10.));
	d = min(d, limb(p, gun * stretch - vec2(18.,0.), gun * stretch + vec2(45.,0.), 6.));
	d = min(d, length((q - head) * vec2(1., 1.65)) - 30.);
	float blur = mix(4., 15., height);
	float shade = 1. - smoothstep(-blur, blur, d);
	COLOR = vec4(.14, .085, .12, strength * shade * mix(.26, .13, height));
}
