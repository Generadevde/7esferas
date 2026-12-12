shader_type spatial;
// Anel no chão (onda de choque, marca do impacto, onda que se espalha).
// Num plano: `raio` (0..1 da borda) e `espessura`; o ruído quebra o anel.
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
#include "res://magia/shaders/ruido.gdshaderinc"

uniform vec4 cor : source_color = vec4(1.0, 0.6, 0.4, 1.0);
uniform float raio = 0.8;
uniform float espessura = 0.12;
uniform float intensidade = 1.5;
uniform float preenchido = 0.0;

void fragment() {
	vec2 d = UV * 2.0 - 1.0;
	float r = length(d);
	float a = atan(d.y, d.x);
	float n = fbm3(vec3(cos(a) * 3.0, sin(a) * 3.0, TIME * 1.5 + r * 2.0));
	float anel = smoothstep(raio - espessura, raio - espessura * 0.3, r) * (1.0 - smoothstep(raio, raio + espessura * 0.25, r));
	float miolo = preenchido * (1.0 - smoothstep(0.0, raio, r)) * 0.35;
	float v = (anel * (0.5 + n * 1.1) + miolo * n) * step(r, 1.0);
	ALBEDO = cor.rgb * v * intensidade;
}
