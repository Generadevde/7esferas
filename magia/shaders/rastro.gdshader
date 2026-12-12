shader_type spatial;
// Rastro (fita) e raios: a cor vem do vértice; o brilho passa de 1 para o glow.
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

uniform float brilho = 2.0;

void fragment() {
	float borda = 1.0 - abs(UV.y * 2.0 - 1.0);
	ALBEDO = COLOR.rgb * COLOR.a * brilho * (0.35 + 0.65 * borda);
}
