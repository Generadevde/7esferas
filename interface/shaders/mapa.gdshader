shader_type canvas_item;
// Mapa do mundo: o que já foi visto aparece pintado; o resto fica coberto
// por um pergaminho escuro, com a borda irregular como tinta.

uniform sampler2D nevoa : filter_linear;
uniform vec4 papel : source_color = vec4(0.27, 0.23, 0.18, 1.0);

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }

float ruido(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x),
		mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

void fragment() {
	vec3 mundo = texture(TEXTURE, UV).rgb;
	float n = ruido(UV * 9.0) * 0.45 + ruido(UV * 42.0) * 0.35 + ruido(UV * 150.0) * 0.2;
	// névoa suavizada (média de vários pontos em volta) para a borda não ficar em degraus
	vec2 px = 1.0 / vec2(textureSize(nevoa, 0));
	float v = texture(nevoa, UV).r * 0.2;
	for (int i = 0; i < 8; i++) {
		float a = float(i) * 0.785398;
		vec2 d = vec2(cos(a), sin(a));
		v += texture(nevoa, UV + d * px * 1.1).r * 0.06;
		v += texture(nevoa, UV + d * px * 2.2).r * 0.04;
	}
	float visto = smoothstep(0.22 + n * 0.25, 0.6 + n * 0.2, v);
	vec3 papel_c = papel.rgb * (0.72 + 0.5 * n);
	vec3 pintado = mix(mundo, mundo * vec3(1.06, 0.98, 0.86), 0.22);
	vec3 cor = mix(papel_c, pintado, visto);
	float tinta = 1.0 - abs(visto - 0.5) * 2.0;
	cor = mix(cor, vec3(0.12, 0.09, 0.05), tinta * 0.45);
	COLOR = vec4(cor, 1.0);
}
