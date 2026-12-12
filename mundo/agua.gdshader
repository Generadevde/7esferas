shader_type spatial;
render_mode cull_disabled, depth_draw_always;
// Água do mar e dos lagos: ondas, reflexo do céu (fresnel), brilho do sol.

uniform vec3 raso : source_color = vec3(0.24, 0.55, 0.58);
uniform vec3 fundo : source_color = vec3(0.07, 0.22, 0.32);
uniform float transparencia : hint_range(0.0, 1.0) = 0.78;
uniform float ondas = 0.25;
uniform float claridade = 1.0;

varying vec3 wp;

float h(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float n2(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(h(i), h(i + vec2(1, 0)), u.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), u.x), u.y);
}

float onda(vec2 p, float t) {
	return sin(p.x * 0.18 + t * 0.9) * 0.5 + sin(p.y * 0.23 - t * 1.1) * 0.35 + sin((p.x + p.y) * 0.41 + t * 1.7) * 0.15;
}

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	VERTEX.y += onda(wp.xz, TIME) * ondas;
}

void fragment() {
	float t = TIME;
	vec2 p = wp.xz;
	float e = 0.6;
	float a = onda(p, t) + n2(p * 0.9 + vec2(t * 0.4, t * 0.3)) * 0.6 + n2(p * 2.3 - vec2(t * 0.6, 0.0)) * 0.3;
	float ax = onda(p + vec2(e, 0.0), t) + n2((p + vec2(e, 0.0)) * 0.9 + vec2(t * 0.4, t * 0.3)) * 0.6 + n2((p + vec2(e, 0.0)) * 2.3 - vec2(t * 0.6, 0.0)) * 0.3;
	float az = onda(p + vec2(0.0, e), t) + n2((p + vec2(0.0, e)) * 0.9 + vec2(t * 0.4, t * 0.3)) * 0.6 + n2((p + vec2(0.0, e)) * 2.3 - vec2(t * 0.6, 0.0)) * 0.3;
	vec3 nw = normalize(vec3(a - ax, 3.5, a - az));
	NORMAL = (VIEW_MATRIX * vec4(nw, 0.0)).xyz;
	float fres = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 4.0);
	vec3 c = mix(raso, fundo, 0.55 + 0.45 * fres);
	ALBEDO = c * (0.35 + 0.65 * claridade);
	ROUGHNESS = 0.06;
	METALLIC = 0.0;
	SPECULAR = 0.65;
	ALPHA = mix(transparencia, 0.97, fres);
}
