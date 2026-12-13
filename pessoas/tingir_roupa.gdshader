// Roupa tingida pelo equipamento: guarda o desenho da textura (claro e escuro)
// e troca a cor pela do item.
shader_type spatial;

uniform sampler2D textura : source_color, filter_linear_mipmap;
uniform vec4 cor : source_color = vec4(0.5, 0.4, 0.3, 1.0);
uniform float rugosidade = 0.9;
uniform float metalico = 0.0;
uniform float gasto = 0.0;

void fragment() {
	vec3 t = texture(textura, UV).rgb;
	float l = dot(t, vec3(0.299, 0.587, 0.114));
	vec3 c = cor.rgb * (0.42 + 1.15 * l);
	c = mix(c, c * vec3(0.55, 0.5, 0.45), gasto);
	ALBEDO = c;
	ROUGHNESS = rugosidade;
	METALLIC = metalico;
}
