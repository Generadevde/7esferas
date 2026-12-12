shader_type sky;
// Céu do mundo: degradê que muda com a hora, sol, lua, estrelas e nuvens leves.

uniform vec3 topo_dia : source_color = vec3(0.45, 0.62, 0.84);
uniform vec3 horizonte_dia : source_color = vec3(0.96, 0.88, 0.75);
uniform vec3 topo_noite : source_color = vec3(0.02, 0.03, 0.08);
uniform vec3 horizonte_noite : source_color = vec3(0.08, 0.10, 0.18);
uniform vec3 por_do_sol : source_color = vec3(1.0, 0.52, 0.28);
uniform float dia : hint_range(0.0, 1.0) = 1.0;       // claridade
uniform float crepusculo : hint_range(0.0, 1.0) = 0.0;
uniform vec3 dir_sol = vec3(0.0, 0.5, 0.8);
uniform vec3 dir_lua = vec3(0.0, -0.5, -0.8);
uniform float nuvens : hint_range(0.0, 1.0) = 0.35;
uniform vec3 tinta_magica : source_color = vec3(1.0);  // eventos e magias globais podem tingir o céu
uniform float forca_tinta : hint_range(0.0, 1.0) = 0.0;

float h(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float n2(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(h(i), h(i + vec2(1, 0)), u.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), u.x), u.y);
}
float fbm(vec2 p) { return n2(p) * 0.5 + n2(p * 2.03) * 0.25 + n2(p * 4.1) * 0.125 + n2(p * 8.2) * 0.0625; }

void sky() {
	vec3 d = EYEDIR;
	float alt = clamp(d.y, -1.0, 1.0);
	float sobe = pow(max(alt, 0.0), 0.45);
	vec3 topo = mix(topo_noite, topo_dia, dia);
	vec3 hor = mix(horizonte_noite, horizonte_dia, dia);
	vec3 c = mix(hor, topo, sobe);
	// tom de nascer/pôr do sol perto do sol
	float perto_sol = pow(max(dot(d, normalize(dir_sol)), 0.0), 3.0);
	c = mix(c, por_do_sol, crepusculo * perto_sol * (1.0 - sobe * 0.6));
	c = mix(c, por_do_sol * 0.8, crepusculo * 0.35 * (1.0 - sobe));
	// chão abaixo do horizonte
	if (alt < 0.0) {
		c = mix(hor, hor * 0.55, clamp(-alt * 3.0, 0.0, 1.0));
	}
	// sol
	float s = dot(d, normalize(dir_sol));
	c += vec3(1.0, 0.9, 0.7) * smoothstep(0.9993, 0.9997, s) * 6.0;
	c += vec3(1.0, 0.8, 0.55) * pow(max(s, 0.0), 120.0) * 0.6 * (0.3 + dia);
	// lua
	float l = dot(d, normalize(dir_lua));
	c += vec3(0.85, 0.9, 1.0) * smoothstep(0.9990, 0.9994, l) * 1.6 * (1.0 - dia);
	c += vec3(0.5, 0.6, 0.8) * pow(max(l, 0.0), 60.0) * 0.15 * (1.0 - dia);
	// estrelas
	if (alt > 0.0) {
		vec2 sp = d.xz / (d.y + 0.25) * 90.0;
		float st = step(0.9965, h(floor(sp))) * (0.6 + 0.4 * sin(TIME * 2.0 + h(floor(sp) + 3.0) * 20.0));
		c += vec3(st) * (1.0 - dia) * smoothstep(0.0, 0.25, alt);
	}
	// nuvens
	if (alt > 0.0) {
		vec2 np = d.xz / (d.y + 0.15) * 1.6 + vec2(TIME * 0.006, TIME * 0.002);
		float nv = smoothstep(1.0 - nuvens, 1.0 - nuvens + 0.35, fbm(np));
		vec3 cor_n = mix(vec3(0.16, 0.18, 0.24), vec3(1.0, 0.97, 0.93), dia);
		cor_n = mix(cor_n, por_do_sol * 1.1, crepusculo * 0.6);
		c = mix(c, cor_n, nv * 0.85 * smoothstep(0.0, 0.2, alt));
	}
	c = mix(c, c * tinta_magica * 1.4, forca_tinta);
	COLOR = c;
}
