shader_type spatial;
// Construções low poly: cor do vértice (sRGB), um pouco de variação,
// rachaduras quando danificada, preto de queimado, brilho (UV.x) para
// cristal, brasa e lanternas.

uniform float dano : hint_range(0.0, 1.0) = 0.0;
uniform float queimado : hint_range(0.0, 1.0) = 0.0;

varying vec3 wp;

float h3(vec3 p) { return fract(sin(dot(p, vec3(127.1, 311.7, 74.7))) * 43758.5453); }
float n3(vec3 p) {
	vec3 i = floor(p); vec3 f = fract(p); vec3 u = f * f * (3.0 - 2.0 * f);
	float a = mix(mix(h3(i), h3(i + vec3(1, 0, 0)), u.x), mix(h3(i + vec3(0, 1, 0)), h3(i + vec3(1, 1, 0)), u.x), u.y);
	float b = mix(mix(h3(i + vec3(0, 0, 1)), h3(i + vec3(1, 0, 1)), u.x), mix(h3(i + vec3(0, 1, 1)), h3(i + vec3(1, 1, 1)), u.x), u.y);
	return mix(a, b, u.z);
}

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec3 base = pow(max(COLOR.rgb, vec3(0.0)), vec3(2.2));
	float n = n3(wp * 1.7) * 0.6 + n3(wp * 5.3) * 0.4;
	vec3 c = base * (0.88 + 0.22 * n);
	// rachaduras: linhas finas onde o ruído cruza um valor
	float r = abs(n3(wp * 2.6) - 0.5);
	float racha = (1.0 - smoothstep(0.0, 0.03 + dano * 0.05, r)) * step(0.05, dano);
	c = mix(c, c * 0.25, racha * min(1.0, dano * 1.6));
	c = mix(c, c * 0.6, dano * 0.35);
	c = mix(c, vec3(0.04, 0.035, 0.03), queimado * 0.88);
	ALBEDO = c;
	ROUGHNESS = 0.88;
	SPECULAR = 0.25;
	EMISSION = base * UV.x * (1.0 - queimado);
}
