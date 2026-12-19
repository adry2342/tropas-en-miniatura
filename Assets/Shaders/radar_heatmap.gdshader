shader_type canvas_item;
uniform vec2 points[16];
uniform int point_count = 0;
uniform vec2 area_size;
uniform vec2 group_mean;
uniform vec3 inv_cov;
uniform float sigma = 110.0;
uniform float phase = 0.0;
// Cuánto calor va a la mancha común del grupo (vaga) y cuánto satura: bajan con el nivel del Radioperador.
uniform float fusion = 0.6;
uniform float gain = 0.8;
// Zona que recorre el barrido (UV): x = inicio/fin horizontal, y = inicio/fin vertical. Solo la zona enemiga.
uniform vec4 scan_rect = vec4(0.0, 1.0, 0.0, 1.0);
float noise2(vec2 p) {
 vec2 i = floor(p); vec2 f = fract(p); f = f*f*(3.0-2.0*f);
 float a = fract(sin(dot(i, vec2(127.1,311.7)))*43758.5453);
 float b = fract(sin(dot(i+vec2(1.0,0.0), vec2(127.1,311.7)))*43758.5453);
 float c = fract(sin(dot(i+vec2(0.0,1.0), vec2(127.1,311.7)))*43758.5453);
 float d = fract(sin(dot(i+vec2(1.0), vec2(127.1,311.7)))*43758.5453);
 return mix(mix(a,b,f.x),mix(c,d,f.x),f.y);
}
void fragment() {
 vec2 p = UV * area_size;
 vec2 q = p + (vec2(noise2(p*0.006), noise2(p*0.006+vec2(51.0,73.0)))-0.5)*52.0;
 float own = 0.0;
 for (int i = 0; i < 16; i++) {
  if (i < point_count) { vec2 d = q-points[i]; own += exp(-dot(d,d)/(2.0*sigma*sigma)); }
 }
 vec2 d = q-group_mean;
 float group = sqrt(float(point_count))*exp(-0.5*(inv_cov.x*d.x*d.x+2.0*inv_cov.y*d.x*d.y+inv_cov.z*d.y*d.y));
 float v = point_count > 1 ? mix(own,group,fusion) : own;
 float t = clamp((1.0-exp(-v*gain)-0.07)/0.93,0.0,1.0);
 vec4 col = mix(vec4(1.0,0.95,0.35,0.0),vec4(1.0,0.85,0.25,0.35),smoothstep(0.0,0.25,t));
 col = mix(col,vec4(1.0,0.5,0.12,0.65),smoothstep(0.25,0.5,t));
 col = mix(col,vec4(0.95,0.15,0.08,0.85),smoothstep(0.5,0.72,t));
 col = mix(col,vec4(0.6,0.0,0.08,1.0),smoothstep(0.72,1.0,t));
 float edge = smoothstep(0.0,0.18,min(min(UV.x,1.0-UV.x),min(UV.y,1.0-UV.y)));
 col.a *= 0.82*edge;
 // Barrido: línea fina + estela que se apaga detrás de ella (más viva sobre el calor).
 float scan_w = (scan_rect.y-scan_rect.x)*area_size.x;
 float u = (UV.x-scan_rect.x)/(scan_rect.y-scan_rect.x);
 float inside = step(0.0,u)*step(u,1.0)*step(scan_rect.z,UV.y)*step(UV.y,scan_rect.w);
 float dx = fract(phase-u);
 float line_glow = exp(-min(dx,1.0-dx)*scan_w/5.0)*inside;
 float trail = exp(-dx*scan_w/110.0)*inside;
 float heat_mask = smoothstep(0.0,0.12,t);
 float sweep = clamp(line_glow*0.9+trail*0.45*heat_mask,0.0,1.0);
 col.rgb = mix(col.rgb,vec3(0.7,1.0,0.78),sweep*0.75);
 col.a = max(col.a,(line_glow*0.4+trail*(0.06+0.3*heat_mask))*edge);
 COLOR = col;
}
