shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;
// Prévia do editor: verde quando encaixa, vermelho quando bate em algo.
uniform vec3 cor : source_color = vec3(0.3, 1.0, 0.45);

void fragment() {
	float borda = pow(1.0 - abs(dot(NORMAL, VIEW)), 2.0);
	ALBEDO = cor;
	ALPHA = 0.28 + 0.45 * borda;
}
