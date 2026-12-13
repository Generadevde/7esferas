class_name TelaMeditacao
extends TelaJogo
## Meditação (tecla T), 1.5: a mesa de ligar peças (parecida com a criação
## do New Begins, não igual). O núcleo da esfera fica no meio; em volta, as
## peças que a pessoa conhece; mais para fora, os selos das sete esferas.
## Clique nas peças em ordem: uma linha liga uma na outra (a ordem é a senha
## da magia). Clique no núcleo para meditar nesta ordem: acertar a senha de
## uma magia da sua esfera descobre a magia. As regras de antes continuam:
## com 2 certas no lugar certo a energia vibra; com percepção alta mostra
## quantas estão certas; cada tentativa passa 15 minutos e gasta energia.
## As peças que faltam aparecem apagadas: se aprendem em livros.

var jogador: Pessoa
var _seq: Array = []
var _mesa: Control
var _resultado: Label
var _historico: RichTextLabel
var _info: Label
var _vibrar := 0.0
var _brilho := 0.0
var _descoberta := {}          # a magia que acabou de aparecer no núcleo
var _t_descoberta := 0.0
var _pos := {}                 # símbolo -> posição na mesa
var _por_cima := ""
var _mouse := Vector2.ZERO
var _faltam: Array = []        # peças da esfera que a pessoa ainda não sabe

const RAIO_NUCLEO := 54.0
const RAIO_PECA := 30.0
const RAIO_SELO := 20.0


func _init() -> void:
	super()
	titulo = "Meditação"
	acao_fechar = "meditar"
	margem = Vector2(80, 26)


func montar() -> void:
	jogador.comecar_meditacao()
	var h := HBoxContainer.new()
	h.set_anchors_preset(Control.PRESET_FULL_RECT)
	h.add_theme_constant_override("separation", 18)
	conteudo.add_child(h)
	var esq := VBoxContainer.new()
	esq.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(esq)
	_mesa = Control.new()
	_mesa.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_mesa.mouse_filter = Control.MOUSE_FILTER_STOP
	_mesa.draw.connect(_desenhar_mesa)
	_mesa.gui_input.connect(_entrada_mesa)
	_mesa.resized.connect(_arrumar)
	esq.add_child(_mesa)
	_resultado = Label.new()
	_resultado.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_resultado.add_theme_font_override("font", Config.fonte_titulo)
	_resultado.add_theme_font_size_override("font_size", 20)
	_resultado.text = " "
	esq.add_child(_resultado)
	var acoes := HBoxContainer.new()
	acoes.alignment = BoxContainer.ALIGNMENT_CENTER
	acoes.add_theme_constant_override("separation", 10)
	esq.add_child(acoes)
	for par: Array in [["Tirar a última", _tirar_ultima], ["Limpar", func() -> void:
			_seq.clear()
			_mesa.queue_redraw()], ["Meditar nesta ordem", _tentar]]:
		var b := Button.new()
		b.text = par[0]
		b.focus_mode = Control.FOCUS_NONE
		b.pressed.connect(par[1])
		if par[0] == "Meditar nesta ordem":
			b.custom_minimum_size = Vector2(200, 38)
		acoes.add_child(b)
	var dir := VBoxContainer.new()
	dir.custom_minimum_size = Vector2(300, 0)
	h.add_child(dir)
	var dica := Label.new()
	dica.text = "Clique nas peças na ordem: a linha liga uma na outra. Clique no núcleo para meditar. Botão direito tira a última. As peças apagadas você ainda não sabe: aprenda em livros."
	dica.autowrap_mode = TextServer.AUTOWRAP_WORD
	dica.add_theme_color_override("font_color", Color(TemaRpg.cor("fraco")).lightened(0.15))
	dir.add_child(dica)
	_info = Label.new()
	_info.autowrap_mode = TextServer.AUTOWRAP_WORD
	_info.add_theme_color_override("font_color", TemaRpg.cor("ouro"))
	dir.add_child(_info)
	var lh := Label.new()
	lh.text = "Tentativas"
	lh.add_theme_color_override("font_color", Color(0.8, 0.77, 0.7))
	dir.add_child(lh)
	_historico = RichTextLabel.new()
	_historico.bbcode_enabled = true
	_historico.scroll_following = true
	_historico.size_flags_vertical = Control.SIZE_EXPAND_FILL
	dir.add_child(_historico)
	var esf := str(jogador.ficha.get("esfera", ""))
	_faltam = Conhecimento.pecas_da_esfera(esf).filter(func(t: String) -> bool: return not Conhecimento.conhece_peca(jogador.ficha, t))
	_atualizar_info()


func fechar() -> void:
	jogador.parar_meditacao()
	super()


## As peças conhecidas num anel; as que faltam (apagadas) no mesmo anel; os selos por fora.
func _arrumar() -> void:
	_pos.clear()
	var c := _mesa.size * 0.5
	var lado := minf(_mesa.size.x, _mesa.size.y)
	var pecas: Array = Conhecimento.pecas(jogador.ficha).duplicate()
	pecas.append_array(_faltam)
	var r1 := lado * 0.3
	for i in pecas.size():
		var a := -PI * 0.5 + TAU * float(i) / maxf(1.0, pecas.size())
		_pos[str(pecas[i])] = c + Vector2(cos(a), sin(a)) * r1
	var selos := Magias.selos()
	var r2 := lado * 0.46
	for k in selos.size():
		var a2 := -PI * 0.5 + PI / selos.size() + TAU * float(k) / selos.size()
		_pos[str(selos[k])] = c + Vector2(cos(a2), sin(a2)) * r2
	_mesa.queue_redraw()


func _simbolo_em(p: Vector2) -> String:
	for s: String in _pos:
		var rr := RAIO_SELO if Magias.eh_selo(s) else RAIO_PECA
		if (_pos[s] as Vector2).distance_to(p) <= rr + 4.0:
			return s
	return ""


func _entrada_mesa(e: InputEvent) -> void:
	if e is InputEventMouseMotion:
		_mouse = (e as InputEventMouseMotion).position
		var antes := _por_cima
		_por_cima = _simbolo_em(_mouse)
		if _por_cima != antes or not _seq.is_empty():
			_mesa.queue_redraw()
		_mesa.tooltip_text = _dica_de(_por_cima)
		return
	if not (e is InputEventMouseButton and (e as InputEventMouseButton).pressed):
		return
	var b := e as InputEventMouseButton
	if b.button_index == MOUSE_BUTTON_RIGHT:
		_tirar_ultima()
		return
	if b.button_index != MOUSE_BUTTON_LEFT:
		return
	if b.position.distance_to(_mesa.size * 0.5) <= RAIO_NUCLEO + 6.0:
		_tentar()
		return
	var s := _simbolo_em(b.position)
	if s == "":
		return
	if _faltam.has(s):
		_resultado.text = "Você ainda não sabe %s: aprenda num livro." % Magias.nome_simbolo(s)
		_resultado.add_theme_color_override("font_color", Color(0.7, 0.66, 0.6))
		return
	if _seq.size() >= Meditacao.MAX_PECAS:
		return
	_seq.append(s)
	Sons.tocar("clique")
	_mesa.queue_redraw()


func _dica_de(s: String) -> String:
	if s == "":
		return ""
	if Magias.eh_selo(s):
		return "Selo de %s" % Registro.obter("esferas", s.trim_prefix("selo:")).get("nome", s)
	var pd := Magias.peca_def(s)
	if _faltam.has(s):
		return "%s — você ainda não sabe (livro de %s)" % [pd.get("nome", s), Registro.obter("esferas", str(jogador.ficha.get("esfera", ""))).get("nome", "")]
	return "%s — %s" % [pd.get("nome", s), pd.get("descricao", "")]


func _tirar_ultima() -> void:
	if not _seq.is_empty():
		_seq.pop_back()
		_mesa.queue_redraw()


func _atualizar_info() -> void:
	var esf := str(jogador.ficha.get("esfera", ""))
	var total := Conhecimento.pecas_da_esfera(esf).size()
	_info.text = "Energia %d · %s · Dia %d\nVocê sabe %d de %d peças de %s." % [int(jogador.atributos.energia), Relogio.texto_hora(), Relogio.dia(),
		total - _faltam.size(), total, Registro.obter("esferas", esf).get("nome", esf)]


func _tentar() -> void:
	if _seq.is_empty():
		return
	var r := Meditacao.tentar(jogador, _seq.duplicate())
	var texto_seq := " → ".join(_seq.map(func(x: String) -> String: return Magias.nome_simbolo(x)))
	if str(r["descobriu"]) != "":
		var d := Registro.obter("magias", str(r["descobriu"]))
		_resultado.text = "Você descobriu: %s!" % d.get("nome", "")
		_resultado.add_theme_color_override("font_color", Color("f6d98a"))
		_historico.append_text("[color=#f6d98a]%s — descobriu %s[/color]\n" % [texto_seq, d.get("nome", "")])
		_descoberta = d
		_t_descoberta = 4.0
		_brilho = 1.0
		Sons.tocar("nivel")
		_seq.clear()
	elif bool(r["vibra"]):
		var extra := (" (%d no lugar certo)" % int(r["certas"])) if int(r["certas"]) >= 0 else ""
		_resultado.text = "A energia vibra…" + extra
		_resultado.add_theme_color_override("font_color", Color("e8c880"))
		_historico.append_text("[color=#e8c880]%s — vibrou%s[/color]\n" % [texto_seq, extra])
		_vibrar = 1.0
		Sons.tocar("magia_carga")
	else:
		var extra2 := (" (%d no lugar certo)" % int(r["certas"])) if int(r["certas"]) >= 0 else ""
		_resultado.text = "Nada acontece." + extra2
		_resultado.add_theme_color_override("font_color", Color(0.65, 0.63, 0.58))
		_historico.append_text("[color=#9a9282]%s — nada%s[/color]\n" % [texto_seq, extra2])
	_atualizar_info()
	_mesa.queue_redraw()


func _process(delta: float) -> void:
	_vibrar = maxf(0.0, _vibrar - delta * 0.8)
	_brilho = maxf(0.0, _brilho - delta * 0.5)
	_t_descoberta = maxf(0.0, _t_descoberta - delta)
	if _pos.is_empty() and _mesa and _mesa.size.x > 10:
		_arrumar()
	if _mesa:
		_mesa.queue_redraw()


func _desenhar_mesa() -> void:
	var c := _mesa
	var esf := str(jogador.ficha.get("esfera", ""))
	var cor := Config.cor_esfera(esf)
	var t := Time.get_ticks_msec() / 1000.0
	var centro := c.size * 0.5 + Vector2(sin(t * 60.0), cos(t * 47.0)) * _vibrar * 4.0
	var lado := minf(c.size.x, c.size.y)
	# o círculo da mesa
	c.draw_arc(c.size * 0.5, lado * 0.3, 0, TAU, 96, Color(cor, 0.18), 2.0, true)
	c.draw_arc(c.size * 0.5, lado * 0.46, 0, TAU, 96, Color(TemaRpg.cor("acento"), 0.16), 1.5, true)
	# as linhas da ordem: do núcleo para a primeira, e de uma para a outra
	var antes := centro
	for i in _seq.size():
		var s := str(_seq[i])
		if not _pos.has(s):
			continue
		var p: Vector2 = _pos[s]
		var ct := Config.cor_esfera(s.trim_prefix("selo:")) if Magias.eh_selo(s) else cor
		c.draw_line(antes, p, Color(ct.lightened(0.3), 0.85), 3.0, true)
		# um pontinho correndo na linha (a energia indo)
		var k := fposmod(t * 0.8 - i * 0.15, 1.0)
		c.draw_circle(antes.lerp(p, k), 3.5, Color(1, 1, 1, 0.8))
		var meio := antes.lerp(p, 0.5)
		c.draw_circle(meio, 10, Color(0, 0, 0, 0.6))
		var f0 := get_theme_default_font()
		var num := str(i + 1)
		c.draw_string(f0, meio + Vector2(-4 if num.length() == 1 else -8, 5), num, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color("f6e7c4"))
		antes = p
	# a linha que sai até o mouse
	if not _seq.is_empty() and _por_cima == "" and _mouse != Vector2.ZERO:
		c.draw_dashed_line(antes, _mouse, Color(cor, 0.35), 2.0, 8.0)
	# as peças e os selos
	var f := get_theme_default_font()
	for s2: String in _pos:
		var p2: Vector2 = _pos[s2]
		var selo := Magias.eh_selo(s2)
		var rr := RAIO_SELO if selo else RAIO_PECA
		var falta := _faltam.has(s2)
		var cs := Config.cor_esfera(s2.trim_prefix("selo:")) if selo else cor
		var usada := _seq.has(s2)
		var a := 0.35 if falta else 1.0
		if s2 == _por_cima and not falta:
			c.draw_circle(p2, rr + 7, Color(cs, 0.25))
		if selo:
			var pts := PackedVector2Array([p2 + Vector2(0, -rr), p2 + Vector2(rr, 0), p2 + Vector2(0, rr), p2 + Vector2(-rr, 0)])
			c.draw_colored_polygon(pts, Color(cs.darkened(0.55), 0.95))
			pts.append(pts[0])
			c.draw_polyline(pts, cs.lightened(0.2) if usada else cs, 2.0, true)
		else:
			c.draw_circle(p2, rr, Color(cs.darkened(0.7), 0.95 * a))
			c.draw_arc(p2, rr, 0, TAU, 40, Color(cs.lightened(0.25) if usada else cs, a), 3.0 if usada else 2.0, true)
		var ic := Magias.icone_simbolo(s2) if not falta else "?"
		var tam := 20 if not selo else 14
		var wi := f.get_string_size(ic, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x
		c.draw_string(f, p2 + Vector2(-wi * 0.5, tam * 0.36), ic, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, Color(1, 0.96, 0.88, a))
		if not selo:
			var nome := str(Magias.peca_def(s2).get("nome", s2))
			var wn := f.get_string_size(nome, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x
			c.draw_string_outline(f, p2 + Vector2(-wn * 0.5, rr + 15), nome, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, 3, Color(0, 0, 0, 0.8))
			c.draw_string(f, p2 + Vector2(-wn * 0.5, rr + 15), nome, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(0.95, 0.9, 0.8, a))
		# quantas vezes está na ordem
		var n := _seq.count(s2)
		if n > 1:
			c.draw_circle(p2 + Vector2(rr * 0.75, -rr * 0.75), 8, Color(0, 0, 0, 0.8))
			c.draw_string(f, p2 + Vector2(rr * 0.75 - 4, -rr * 0.75 + 5), str(n), HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color.WHITE)
	# o núcleo
	var rn := RAIO_NUCLEO + sin(t * 1.5) * 3.0 + _vibrar * 10.0 + _brilho * 14.0
	for k2 in 10:
		c.draw_circle(centro, rn * (1.6 - k2 * 0.1), Color(cor, 0.03 + k2 * 0.012 + _vibrar * 0.02 + _brilho * 0.03))
	c.draw_circle(centro, rn * 0.55, cor.lightened(0.2))
	c.draw_circle(centro, rn * 0.3, cor.lerp(Color.WHITE, 0.6))
	if _t_descoberta > 0.0 and not _descoberta.is_empty():
		# a magia nova aparece no núcleo
		var q := rn * 0.9
		Magias.desenhar_icone(c, Rect2(centro - Vector2(q, q) * 0.7, Vector2(q, q) * 1.4), _descoberta)
		var nm := str(_descoberta.get("nome", ""))
		var ft := Config.fonte_titulo
		var wd := ft.get_string_size(nm, HORIZONTAL_ALIGNMENT_LEFT, -1, 22).x
		c.draw_string_outline(ft, centro + Vector2(-wd * 0.5, rn + 30), nm, HORIZONTAL_ALIGNMENT_LEFT, -1, 22, 5, Color(0, 0, 0, 0.85))
		c.draw_string(ft, centro + Vector2(-wd * 0.5, rn + 30), nm, HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color("f6d98a"))
	elif not _seq.is_empty():
		var tx := "meditar"
		var wt := f.get_string_size(tx, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x
		c.draw_string(f, centro + Vector2(-wt * 0.5, 4), tx, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(0.1, 0.05, 0.05, 0.85))
