shader_type spatial;
// Casca que brilha (aditiva): aura em volta do núcleo, ondas de choque,
// cúpulas de barreira. `intensidade` apaga e acende; `hexagonos` desenha a
// grade da barreira; `pulso` faz a borda pulsar.
render_mode unshaded, blend_add, depth_draw_never, cull_back, shadows_disabled, fog_disabled;
#include "res://magia/shaders/ruido.gdshaderinc"

uniform vec4 cor : source_color = vec4(1.0, 0.4, 0.3, 1.0);
uniform float intensidade = 1.0;
uniform float fresnel_pot = 1.6;
uniform float ruido_escala = 2.5;
uniform float ruido_vel = 1.2;
uniform float hexagonos = 0.0;
uniform float pulso = 0.0;
uniform float dentro = 0.15;

varying vec3 pos_obj;

void vertex() {
	pos_obj = VERTEX;
}

void fragment() {
	float fres = pow(1.0 - clamp(abs(dot(NORMAL, VIEW)), 0.0, 1.0), fresnel_pot);
	vec3 p = normalize(pos_obj + vec3(0.0001)) * ruido_escala + vec3(0.0, TIME * ruido_vel, 0.0);
	float n = fbm3(p);
	float v = fres * (0.55 + n * 0.9) + dentro;
	if (hexagonos > 0.0) {
		vec2 uv = vec2(atan(pos_obj.z, pos_obj.x) * 3.0, pos_obj.y * 3.0) * hexagonos;
		vec2 g = abs(fract(uv + vec2(0.5 * floor(uv.y), 0.0)) - 0.5);
		float linha = smoothstep(0.42, 0.5, max(g.x, g.y));
		v += linha * 0.6 * (0.6 + 0.4 * sin(TIME * 2.0 + uv.y));
	}
	if (pulso > 0.0) {
		v *= 1.0 + pulso * sin(TIME * 7.0);
	}
	ALBEDO = cor.rgb * v * intensidade;
}
