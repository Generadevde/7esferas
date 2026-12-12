shader_type spatial;
render_mode cull_disabled;
// Árvores, arbustos, pedras e capim: cor do vértice, variação por instância
// (calculada pela posição, então funciona no renderizador Compatibility) e vento.

uniform float vento : hint_range(0.0, 3.0) = 1.0;
uniform float balanco = 0.04;      // quanto balança por metro de altura
uniform float rigidez = 1.0;
uniform bool some_longe = false;   // capim: some aos poucos longe da câmera
uniform float raio = 30.0;
uniform bool varia_tom = true;
uniform bool capim = false;        // capim: a cor vem daqui (manchas no chão)
uniform vec3 cor1 : source_color = vec3(0.30, 0.47, 0.20);
uniform vec3 cor2 : source_color = vec3(0.42, 0.58, 0.25);
uniform vec3 seca : source_color = vec3(0.62, 0.60, 0.33);
uniform float estacao_seca : hint_range(0.0, 1.0) = 0.0;
uniform vec3 tom : source_color = vec3(1.0);

float h1(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
float n2(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(h1(i), h1(i + vec2(1, 0)), u.x), mix(h1(i + vec2(0, 1)), h1(i + vec2(1, 1)), u.x), u.y);
}

void vertex() {
	vec3 base = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	vec3 wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float t = TIME * (1.2 + 0.3 * sin(base.x * 0.13));
	float ondas = sin(t + base.x * 0.21 + base.z * 0.17) + 0.5 * sin(t * 2.3 + base.z * 0.4);
	float rajada = 0.6 + 0.4 * n2(base.xz * 0.02 + vec2(TIME * 0.15, TIME * 0.05));
	float alt = max(VERTEX.y, 0.0);
	vec3 desloc = vec3(ondas, 0.0, ondas * 0.6) * balanco * vento * rajada * pow(alt, 1.5) / rigidez;
	VERTEX += (inverse(MODEL_MATRIX) * vec4(desloc, 0.0)).xyz;
	float hh = h1(base.xz * 0.731 + base.y);
	// a cor do vértice vem em sRGB (como no editor); o shader trabalha em linear
	COLOR.rgb = pow(max(COLOR.rgb, vec3(0.0)), vec3(2.2));
	if (capim) {
		float mancha = n2(base.xz * 0.045) * 0.7 + n2(base.xz * 0.21) * 0.3;
		vec3 c = mix(cor1, cor2, smoothstep(0.25, 0.75, mancha));
		c = mix(c, seca, clamp(hh * 0.35 + estacao_seca * 0.7 - 0.1, 0.0, 1.0) * (0.5 + 0.5 * n2(base.xz * 0.08)));
		COLOR.rgb *= c * (0.9 + 0.2 * hh);
	} else if (varia_tom) {
		COLOR.rgb *= 0.86 + 0.26 * hh;
	}
	if (some_longe) {
		float d = length(wp.xz - CAMERA_POSITION_WORLD.xz);
		VERTEX *= 1.0 - smoothstep(raio * 0.7, raio, d);
	}
}

void fragment() {
	ALBEDO = COLOR.rgb * tom;
	ROUGHNESS = 0.9;
	SPECULAR = 0.12;
	if (!FRONT_FACING) {
		NORMAL = -NORMAL;
	}
}
