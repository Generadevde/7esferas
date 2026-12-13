shader_type spatial;
// Chão do estilo B: grama, terra, pedra, areia e neve, misturados pela pintura
// (COLOR = terra, pedra, areia, neve) e pela inclinação; segunda camada em
// CUSTOM0 = lama, cascalho, musgo, cinzas. Textura procedural.

uniform vec3 grama1 : source_color = vec3(0.33, 0.50, 0.25);
uniform vec3 grama2 : source_color = vec3(0.42, 0.57, 0.30);
uniform vec3 grama_seca : source_color = vec3(0.62, 0.62, 0.36);
uniform vec3 terra : source_color = vec3(0.541, 0.416, 0.275);
uniform vec3 pedra : source_color = vec3(0.486, 0.478, 0.463);
uniform vec3 areia : source_color = vec3(0.80, 0.72, 0.53);
uniform vec3 neve : source_color = vec3(0.93, 0.95, 0.98);
uniform vec3 lama : source_color = vec3(0.25, 0.19, 0.13);
uniform vec3 cascalho : source_color = vec3(0.56, 0.53, 0.49);
uniform vec3 musgo : source_color = vec3(0.21, 0.29, 0.13);
uniform vec3 cinzas : source_color = vec3(0.33, 0.32, 0.31);
uniform float estacao_seca : hint_range(0.0, 1.0) = 0.0;
uniform float molhado : hint_range(0.0, 1.0) = 0.0;
uniform float neve_extra : hint_range(0.0, 1.0) = 0.0;
// editor de mundo: 0 normal, 1 temperatura, 2 umidade, 3 biomas (cor chapada), 4 curvas de nível
uniform int ver = 0;

varying vec3 wp;
varying vec3 wn;
varying vec3 grama_bioma;
varying vec2 clima;
varying vec4 pint2;

float h(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float n2(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(h(i), h(i + vec2(1, 0)), u.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), u.x), u.y);
}
float fbm(vec2 p) { return n2(p) * 0.55 + n2(p * 2.1) * 0.3 + n2(p * 4.3) * 0.15; }

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	grama_bioma = vec3(UV.x, UV.y, UV2.x);
	clima = vec2(floor(UV2.y) / 255.0, fract(UV2.y));
	pint2 = CUSTOM0;
}

void fragment() {
	float dist = length(wp - CAMERA_POSITION_WORLD);
	float detalhe = 1.0 - smoothstep(40.0, 160.0, dist);
	float n = fbm(wp.xz * 0.3);
	float fino = n2(wp.xz * 7.0) * detalhe + 0.5 * (1.0 - detalhe);
	// a grama vem do bioma; grama1/grama2 dão o desenho das manchas
	vec3 base_g = grama_bioma;
	if (dot(base_g, base_g) < 0.0001) base_g = (grama1 + grama2) * 0.5;
	vec3 g = base_g * mix(grama1 / max((grama1 + grama2) * 0.5, vec3(0.01)), grama2 / max((grama1 + grama2) * 0.5, vec3(0.01)), n) * (0.88 + 0.24 * fino);
	g *= 0.92 + 0.16 * step(0.82, n2(wp.xz * 15.0)) * detalhe;
	g = mix(g, grama_seca, clamp(estacao_seca * 0.8 + (fbm(wp.xz * 0.05) - 0.6) * 0.8, 0.0, 1.0));
	vec3 t = terra * (0.82 + 0.3 * fbm(wp.xz * 1.1)) * (0.9 + 0.2 * mix(0.5, n2(wp.xz * 11.0), detalhe));
	t = mix(t, t * 1.22, step(0.88, n2(wp.xz * 9.0)) * detalhe);
	vec3 r = pedra * (0.78 + 0.38 * fbm(wp.xz * 1.6 + wp.y * 0.7));
	r = mix(r, r * 0.8, step(0.7, n2(vec2(wp.x + wp.z, wp.y) * 3.0)) * detalhe);
	vec3 a = areia * (0.9 + 0.16 * fbm(wp.xz * 2.0)) * (0.95 + 0.1 * mix(0.5, n2(wp.xz * 20.0), detalhe));
	vec3 nv = neve * (0.93 + 0.07 * fbm(wp.xz * 0.8));

	float w_terra = clamp(COLOR.r + (n - 0.5) * 0.3, 0.0, 1.0);
	float w_pedra = clamp(max(COLOR.g, smoothstep(0.2, 0.34, 1.0 - wn.y)), 0.0, 1.0);
	float w_areia = clamp(COLOR.b + (n - 0.5) * 0.25, 0.0, 1.0);
	float w_neve = clamp(COLOR.a + neve_extra * smoothstep(0.55, 0.85, wn.y), 0.0, 1.0);

	vec3 c = g;
	c = mix(c, t, smoothstep(0.35, 0.6, w_terra));
	c = mix(c, a, smoothstep(0.3, 0.6, w_areia));
	c = mix(c, r, smoothstep(0.35, 0.65, w_pedra));
	c = mix(c, nv, smoothstep(0.35, 0.6, w_neve));
	// segunda camada
	vec3 lm = lama * (0.85 + 0.25 * fbm(wp.xz * 0.9)) * (0.92 + 0.12 * step(0.75, n2(wp.xz * 6.0)) * detalhe);
	vec3 cs = cascalho * (0.8 + 0.3 * n2(wp.xz * 4.0)) * (0.85 + 0.3 * mix(0.5, n2(wp.xz * 26.0), detalhe));
	vec3 mg = musgo * (0.85 + 0.3 * fbm(wp.xz * 1.4)) * (0.9 + 0.2 * mix(0.5, n2(wp.xz * 14.0), detalhe));
	vec3 cz = cinzas * (0.8 + 0.3 * fbm(wp.xz * 0.7)) * (0.9 + 0.25 * step(0.85, n2(wp.xz * 18.0)) * detalhe);
	c = mix(c, lm, smoothstep(0.3, 0.6, pint2.r + (n - 0.5) * 0.2));
	c = mix(c, cs, smoothstep(0.3, 0.6, pint2.g + (n - 0.5) * 0.2));
	c = mix(c, mg, smoothstep(0.3, 0.6, pint2.b + (n - 0.5) * 0.25));
	c = mix(c, cz, smoothstep(0.3, 0.6, pint2.a + (n - 0.5) * 0.2));
	c *= 1.0 - molhado * 0.35;
	if (ver == 1) {
		c = mix(c * 0.35, mix(vec3(0.1, 0.3, 1.0), vec3(1.0, 0.25, 0.05), clima.x), 0.75);
	} else if (ver == 2) {
		c = mix(c * 0.35, mix(vec3(0.75, 0.55, 0.25), vec3(0.1, 0.45, 1.0), clima.y), 0.75);
	} else if (ver == 3) {
		c = mix(c, base_g, 0.8);
	} else if (ver == 4) {
		float lin = abs(fract(wp.y / 10.0 + 0.5) - 0.5) * 10.0;
		float larg = fwidth(wp.y) * 1.2 + 0.05;
		c = mix(c, vec3(0.25, 0.15, 0.05), (1.0 - smoothstep(0.0, larg, lin)) * 0.85);
	}
	ALBEDO = c;
	ROUGHNESS = mix(mix(0.95, 0.6, smoothstep(0.3, 0.6, pint2.r)), 0.35, molhado);
	SPECULAR = 0.2 + molhado * 0.3;
}
