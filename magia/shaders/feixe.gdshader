shader_type spatial;
// Feixe: cilindro ao longo do eixo Y (UV.y do começo ao fim). O ruído corre
// pelo comprimento, o miolo fica claro e as bordas na cor da magia.
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
#include "res://magia/shaders/ruido.gdshaderinc"

uniform vec4 cor : source_color = vec4(1.0, 0.3, 0.3, 1.0);
uniform vec4 cor2 : source_color = vec4(1.0, 0.9, 0.85, 1.0);
uniform float intensidade = 2.0;
uniform float comprimento = 10.0;
uniform float vel = 6.0;
uniform float miolo = 0.6;

void fragment() {
	float centro = pow(clamp(abs(dot(NORMAL, VIEW)), 0.0, 1.0), 1.5);
	float n = fbm3(vec3(UV.x * 4.0, UV.y * comprimento * 0.6 - TIME * vel, TIME * 0.7));
	float pontas = smoothstep(0.0, 0.02, UV.y) * smoothstep(1.0, 0.97, UV.y);
	vec3 c = mix(cor.rgb, cor2.rgb, smoothstep(miolo, 1.0, centro));
	float v = (0.2 + centro * 0.9) * (0.45 + n * 0.85) * pontas;
	ALBEDO = c * v * intensidade;
}
