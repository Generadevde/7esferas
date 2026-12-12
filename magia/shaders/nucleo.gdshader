shader_type spatial;
// Núcleo de uma magia: superfície viva (ruído que corre), borda brilhante
// (fresnel) e brilho acima de 1 para o glow. Os presets (plasma, fogo, gelo,
// sombra, vazio, cósmica, tempo, eletricidade…) são só valores destes uniforms.
render_mode unshaded, cull_back, shadows_disabled;
#include "res://magia/shaders/ruido.gdshaderinc"

uniform vec4 cor : source_color = vec4(0.9, 0.25, 0.25, 1.0);
uniform vec4 cor2 : source_color = vec4(1.0, 0.85, 0.75, 1.0);
uniform float brilho = 2.0;
uniform float ruido_escala = 3.0;
uniform float ruido_vel = 1.0;
uniform float fresnel_pot = 2.0;
uniform float escuro = 0.0;
uniform float bandas = 0.0;
uniform float estrelas = 0.0;
uniform float tremor = 0.0;
uniform float facetas = 0.0;
uniform float dissolve = 0.0;

varying vec3 pos_obj;

void vertex() {
	pos_obj = VERTEX;
}

void fragment() {
	float t = TIME * ruido_vel;
	vec3 n0 = normalize(pos_obj + vec3(0.0001));
	vec3 p = n0 * ruido_escala + vec3(0.0, -t, t * 0.4);
	float n = fbm3(p + fbm3(p + vec3(t * 0.3)) * 1.5);
	vec3 nrm = NORMAL;
	if (facetas > 0.0) {
		nrm = normalize(cross(dFdx(VERTEX), dFdy(VERTEX)));
	}
	float fres = pow(1.0 - clamp(abs(dot(nrm, VIEW)), 0.0, 1.0), fresnel_pot);
	vec3 base = mix(cor.rgb, cor2.rgb, smoothstep(0.45, 0.85, n));
	float faixa = 0.0;
	if (bandas > 0.0) {
		faixa = pow(0.5 + 0.5 * sin(length(pos_obj) * bandas * 12.0 - TIME * 5.0), 6.0);
	}
	float miolo = pow(clamp(abs(dot(nrm, VIEW)), 0.0, 1.0), 5.0);
	vec3 c = base * (0.5 + n * 0.8) + cor2.rgb * fres * 1.2 + cor2.rgb * faixa + mix(cor.rgb, cor2.rgb, 0.6) * miolo * 1.3 * (0.6 + n);
	c = mix(c, cor.rgb * 0.04, escuro * (1.0 - smoothstep(0.0, 0.55, fres)));
	if (estrelas > 0.0) {
		float s = step(0.975, hash3(floor(pos_obj * 26.0) + vec3(floor(TIME * 3.0))));
		c += vec3(s) * estrelas * 3.0;
	}
	if (tremor > 0.0) {
		c *= 1.0 + tremor * (step(0.5, fract(sin(floor(TIME * 30.0)) * 43758.5)) - 0.35);
	}
	if (dissolve > 0.0) {
		if (n < dissolve) {
			discard;
		}
		c += cor2.rgb * (1.0 - smoothstep(dissolve, dissolve + 0.07, n)) * 4.0;
	}
	ALBEDO = c * brilho;
}
