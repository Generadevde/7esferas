shader_type spatial;
// Círculo mágico: anéis, marcas em volta, uma estrela de sete pontas (as
// sete esferas) e pequenas runas, tudo girando devagar.
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

uniform vec4 cor : source_color = vec4(1.0, 0.5, 0.4, 1.0);
uniform float intensidade = 1.6;
uniform float giro = 0.4;
uniform float aparecer = 1.0;

float linha(float v, float alvo, float larg) {
	return 1.0 - smoothstep(0.0, larg, abs(v - alvo));
}

float seg(vec2 p, vec2 a, vec2 b, float larg) {
	vec2 pa = p - a;
	vec2 ba = b - a;
	float h = clamp(dot(pa, ba) / dot(ba, ba), 0.0, 1.0);
	return 1.0 - smoothstep(0.0, larg, length(pa - ba * h));
}

void fragment() {
	vec2 d = UV * 2.0 - 1.0;
	float r = length(d);
	float a = atan(d.y, d.x) + TIME * giro;
	float v = 0.0;
	v += linha(r, 0.96, 0.012) + linha(r, 0.88, 0.008) + linha(r, 0.62, 0.008) * 0.8 + linha(r, 0.3, 0.008) * 0.6;
	// marcas entre os dois anéis de fora
	float m = fract(a / 6.2831853 * 48.0);
	v += step(0.88, r) * step(r, 0.96) * (1.0 - smoothstep(0.0, 0.1, abs(m - 0.5))) * 0.8;
	// runas: blocos curtos entre 0.66 e 0.84
	float s = floor(a / 6.2831853 * 21.0);
	float h = fract(sin(s * 12.9898) * 43758.5);
	float banda = step(0.68, r) * step(r, 0.84);
	float fr = fract(a / 6.2831853 * 21.0);
	v += banda * step(0.15, fr) * step(fr, 0.85) * step(0.5, fract(h * 7.0 + floor((r - 0.68) * 30.0) * 0.37)) * 0.55;
	// estrela de sete pontas
	vec2 q = vec2(cos(a), sin(a)) * r;
	for (int i = 0; i < 7; i++) {
		float a1 = float(i) * 6.2831853 / 7.0;
		float a2 = float(i + 3) * 6.2831853 / 7.0;
		v += seg(q, vec2(cos(a1), sin(a1)) * 0.6, vec2(cos(a2), sin(a2)) * 0.6, 0.01) * 0.7;
	}
	v *= step(r, 1.0);
	float sobe = smoothstep(aparecer * 1.15 - 0.15, aparecer * 1.15, r);
	ALBEDO = cor.rgb * v * intensidade * (1.0 - sobe);
}
