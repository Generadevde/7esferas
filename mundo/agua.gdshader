shader_type spatial;
render_mode cull_disabled, depth_draw_always;
// Água do mar, dos lagos e dos rios: ondas, reflexo do céu (fresnel), brilho
// do sol. Também lava, ácido e fluidos mágicos (brilho próprio).
// Rio: UV.x = metros ao longo do curso, UV.y = metros de lado; corre com `velocidade`.

uniform vec3 raso : source_color = vec3(0.24, 0.55, 0.58);
uniform vec3 fundo : source_color = vec3(0.07, 0.22, 0.32);
uniform float transparencia : hint_range(0.0, 1.0) = 0.78;
uniform float ondas = 0.25;
uniform float claridade = 1.0;
uniform float brilho = 0.0;       // fluidos que brilham (lava, magia)
uniform float lava = 0.0;         // 1 = casca escura com rachaduras quentes
uniform bool rio = false;
uniform float velocidade = 1.5;

varying vec3 wp;
varying vec2 uv_rio;
varying float queda;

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
	uv_rio = UV;
	queda = 1.0 - clamp(NORMAL.y, 0.0, 1.0);
	if (!rio) {
		VERTEX.y += onda(wp.xz, TIME) * ondas;
	}
}

void fragment() {
	float t = TIME;
	vec2 p = wp.xz;
	if (rio) {
		p = vec2(uv_rio.y * 1.3, uv_rio.x * 0.6 - t * velocidade * 0.6);
		t *= 0.4;
	}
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
	if (rio) {
		// espuma onde a água desce (cachoeira) e nas beiradas
		float esp = smoothstep(0.25, 0.6, queda) * (0.6 + 0.4 * n2(p * 3.0 + vec2(0.0, -t * 6.0)));
		esp = max(esp, smoothstep(0.35, 0.5, abs(fract(uv_rio.y) - 0.5)) * 0.0);
		ALBEDO = mix(ALBEDO, vec3(0.9, 0.95, 0.97) * (0.4 + 0.6 * claridade), esp);
		ALPHA = max(ALPHA, esp);
	}
	if (lava > 0.0) {
		float rach = n2(p * 0.5 + vec2(t * 0.05, 0.0)) * 0.6 + n2(p * 1.7 - vec2(0.0, t * 0.08)) * 0.4;
		float quente = smoothstep(0.42, 0.62, rach);
		ALBEDO = mix(fundo * 0.25, raso, quente * lava);
		EMISSION = raso * brilho * (0.25 + quente * 1.4);
		ROUGHNESS = mix(0.9, 0.4, quente);
		SPECULAR = 0.2;
		ALPHA = 1.0;
	} else if (brilho > 0.0) {
		EMISSION = raso * brilho * (0.35 + 0.65 * a * 0.4);
	}
}
