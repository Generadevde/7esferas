class_name SlotHud
extends Control
## Um espaço da barra de magias ou de poções no HUD.

var tecla := ""
var tecla_no_canto := false  # a tecla fica no canto de cima (barra de magias)
var redondo := false
var cor := Color(0.3, 0.3, 0.35)
var icone: Texture2D
var titulo := ""          # nome da magia/item (dica)
var recarga := 0.0        # 0..1 (1 = acabou de usar)
var quantidade := -1      # poções
var vazio := true
var desenho: Callable     # desenha o ícone (magias desenham o próprio símbolo)
var magia: Dictionary = {}  # a magia do espaço (desenha o ícone dela)
var na_mao := ""          # "arma" ou "magia": está na mão agora (contorno forte)
var escolhido := false    # onde a rodinha está
var _brilho := 0.0
var _negado := 0.0


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func piscar() -> void:
	_brilho = 1.0


## Não deu para usar (recarga, vazio…): pisca vermelho.
func negar() -> void:
	_negado = 1.0


func _process(delta: float) -> void:
	if _brilho > 0.0:
		_brilho = maxf(0.0, _brilho - delta * 3.0)
	if _negado > 0.0:
		_negado = maxf(0.0, _negado - delta * 3.0)
	queue_redraw()


func _draw() -> void:
	var r := Rect2(Vector2.ZERO, size)
	var c := size * 0.5
	if redondo:
		draw_circle(c, size.x * 0.5, Color(0.04, 0.045, 0.06, 0.8))
		draw_circle(c, size.x * 0.5 - 5, cor.darkened(0.55) if not vazio else Color(0.1, 0.1, 0.12))
		draw_arc(c, size.x * 0.5 - 1, 0, TAU, 40, TemaRpg.cor("acento_escuro"), 2.0, true)
	else:
		var s := StyleBoxFlat.new()
		s.bg_color = TemaRpg.cor("celula")
		s.border_color = TemaRpg.cor("acento_escuro") if vazio else cor.lightened(0.15)
		s.set_border_width_all(2)
		s.set_corner_radius_all(6)
		draw_style_box(s, r)
		if not vazio and not desenho.is_valid():
			var g := Gradient.new()
			g.set_color(0, cor.darkened(0.2))
			g.set_color(1, cor.darkened(0.75))
			draw_rect(r.grow(-3), cor.darkened(0.6))
			draw_circle(c, size.x * 0.28, cor.darkened(0.1))
			draw_circle(c, size.x * 0.18, cor.lightened(0.25))
			draw_circle(c, size.x * 0.08, Color(1, 1, 1, 0.85))
	if not magia.is_empty():
		Magias.desenhar_icone(self, r.grow(-4), magia)
	if icone:
		draw_texture_rect(icone, r.grow(-6), false)
	if desenho.is_valid():
		# um fundo claro atrás do item (o ferro escuro aparece)
		if not redondo:
			draw_circle(c, size.x * 0.4, Color(0.85, 0.8, 0.7, 0.13))
			draw_circle(c, size.x * 0.26, Color(0.9, 0.85, 0.75, 0.08))
		desenho.call(self)
	if recarga > 0.0:
		var alto := size.y * recarga
		draw_rect(Rect2(0, size.y - alto, size.x, alto), Color(0, 0, 0, 0.62))
	if recarga > 0.0:
		var f2 := get_theme_default_font()
		var txt := "%.0f" % ceilf(recarga * float(magia.get("recarga", 0.0))) if not magia.is_empty() else ""
		if txt != "" and txt != "0":
			var w2 := f2.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x
			draw_string_outline(f2, Vector2(size.x * 0.5 - w2 * 0.5, size.y * 0.5 + 7), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, 4, Color(0, 0, 0, 0.9))
			draw_string(f2, Vector2(size.x * 0.5 - w2 * 0.5, size.y * 0.5 + 7), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color.WHITE)
	if na_mao != "":
		var cm: Color = (Config.tema_cores()["ouro"] as Color).lightened(0.25) if na_mao == "arma" else cor.lightened(0.35)
		draw_rect(r.grow(1), cm, false, 3.0)
		# o sinal de "na mão": ◆ na arma, ✦ na magia
		var fm := get_theme_default_font()
		var letra := "◆" if na_mao == "arma" else "✦"
		draw_string_outline(fm, Vector2(size.x - 14, size.y - 5), letra, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, 3, Color(0, 0, 0, 0.9))
		draw_string(fm, Vector2(size.x - 14, size.y - 5), letra, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, cm)
	if escolhido:
		var tri := PackedVector2Array([Vector2(size.x * 0.5 - 6, -9), Vector2(size.x * 0.5 + 6, -9), Vector2(size.x * 0.5, -3)])
		draw_colored_polygon(tri, Config.tema_cores()["ouro"].lightened(0.3))
	if _brilho > 0.0:
		draw_rect(r, Color(1, 1, 1, _brilho * 0.35))
	if _negado > 0.0:
		draw_rect(r, Color(1, 0.2, 0.15, _negado * 0.45))
	var f := get_theme_default_font()
	if tecla != "":
		var tam := 12
		var w := f.get_string_size(tecla, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x
		var caixa := Rect2(size.x * 0.5 - w * 0.5 - 5, size.y - 9, w + 10, 16)
		if tecla_no_canto:
			caixa = Rect2(-4, -4, w + 10, 16)
		var s2 := StyleBoxFlat.new()
		s2.bg_color = Color(0.03, 0.03, 0.04, 0.95)
		s2.border_color = TemaRpg.cor("acento_escuro")
		s2.set_border_width_all(1)
		s2.set_corner_radius_all(4)
		draw_style_box(s2, caixa)
		draw_string(f, Vector2(caixa.position.x + 5, caixa.position.y + 12), tecla, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, Color("efe6cf"))
	if quantidade >= 0:
		draw_string(f, Vector2(size.x - 18, 14), str(quantidade), HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color.WHITE)
