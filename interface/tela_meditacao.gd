class_name TelaMeditacao
extends TelaJogo
## Meditação (tecla T): a pessoa senta e tenta ordens de peças. Acertar a
## combinação de uma magia da sua esfera descobre a magia. Com 2 peças certas
## no lugar certo a energia vibra; com percepção alta mostra quantas estão
## certas. Cada tentativa passa 15 minutos no mundo.

var jogador: Pessoa
var _seq: Array = []
var _seq_box: HBoxContainer
var _resultado: Label
var _historico: RichTextLabel
var _orbe: Control
var _vibrar := 0.0
var _info: Label


func _init() -> void:
	super()
	titulo = "Meditação"
	acao_fechar = "meditar"
	margem = Vector2(120, 40)


func montar() -> void:
	jogador.comecar_meditacao()
	var h := HBoxContainer.new()
	h.set_anchors_preset(Control.PRESET_FULL_RECT)
	h.add_theme_constant_override("separation", 20)
	conteudo.add_child(h)
	var esq := VBoxContainer.new()
	esq.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	esq.add_theme_constant_override("separation", 10)
	h.add_child(esq)
	var dica := Label.new()
	dica.text = "Escolha as peças e os selos na ordem e tente. A senha de uma magia é a ordem das peças dela, completada com selos (de 4 a 6 passos). Acertar a senha de uma magia da sua esfera descobre a magia."
	dica.autowrap_mode = TextServer.AUTOWRAP_WORD
	dica.add_theme_color_override("font_color", Color(0.8, 0.77, 0.7))
	esq.add_child(dica)
	_orbe = Control.new()
	_orbe.custom_minimum_size = Vector2(0, 150)
	_orbe.draw.connect(_desenhar_orbe)
	esq.add_child(_orbe)
	_seq_box = HBoxContainer.new()
	_seq_box.alignment = BoxContainer.ALIGNMENT_CENTER
	_seq_box.add_theme_constant_override("separation", 6)
	_seq_box.custom_minimum_size = Vector2(0, 46)
	esq.add_child(_seq_box)
	var grade := GridContainer.new()
	grade.columns = 5
	grade.add_theme_constant_override("h_separation", 6)
	grade.add_theme_constant_override("v_separation", 6)
	esq.add_child(grade)
	for pd: Dictionary in Registro.todos("pecas"):
		var b := Button.new()
		b.text = "%s %s" % [pd.get("icone", ""), pd.get("nome", "")]
		b.tooltip_text = str(pd.get("descricao", ""))
		b.focus_mode = Control.FOCUS_NONE
		b.custom_minimum_size = Vector2(128, 34)
		var id := str(pd["id"])
		b.pressed.connect(func() -> void:
			if _seq.size() < Meditacao.MAX_PECAS:
				_seq.append(id)
				Sons.tocar("clique")
				_mostrar_seq())
		grade.add_child(b)
	# os selos (um por esfera)
	for sl: String in Magias.selos():
		var bs := Button.new()
		var eid := sl.trim_prefix("selo:")
		bs.text = "◈ " + Magias.nome_simbolo(sl)
		bs.add_theme_color_override("font_color", Config.cor_esfera(eid).lightened(0.25))
		bs.focus_mode = Control.FOCUS_NONE
		bs.custom_minimum_size = Vector2(128, 34)
		bs.pressed.connect(func() -> void:
			if _seq.size() < Meditacao.MAX_PECAS:
				_seq.append(sl)
				Sons.tocar("clique")
				_mostrar_seq())
		grade.add_child(bs)
	var acoes := HBoxContainer.new()
	acoes.alignment = BoxContainer.ALIGNMENT_CENTER
	acoes.add_theme_constant_override("separation", 10)
	esq.add_child(acoes)
	var volta := Button.new()
	volta.text = "Tirar a última"
	volta.pressed.connect(func() -> void:
		if not _seq.is_empty():
			_seq.pop_back()
			_mostrar_seq())
	acoes.add_child(volta)
	var limpa := Button.new()
	limpa.text = "Limpar"
	limpa.pressed.connect(func() -> void:
		_seq.clear()
		_mostrar_seq())
	acoes.add_child(limpa)
	var tenta := Button.new()
	tenta.text = "Meditar nesta ordem"
	tenta.custom_minimum_size = Vector2(200, 40)
	tenta.pressed.connect(_tentar)
	acoes.add_child(tenta)
	_resultado = Label.new()
	_resultado.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_resultado.add_theme_font_override("font", Config.fonte_titulo)
	_resultado.add_theme_font_size_override("font_size", 20)
	esq.add_child(_resultado)
	var dir := VBoxContainer.new()
	dir.custom_minimum_size = Vector2(300, 0)
	h.add_child(dir)
	_info = Label.new()
	_info.add_theme_color_override("font_color", Config.DOURADO)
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
	_mostrar_seq()


func fechar() -> void:
	jogador.parar_meditacao()
	super()


func _mostrar_seq() -> void:
	for c: Node in _seq_box.get_children():
		c.queue_free()
	if _seq.is_empty():
		var l := Label.new()
		l.text = "(nenhuma peça)"
		l.add_theme_color_override("font_color", Color(0.55, 0.53, 0.5))
		_seq_box.add_child(l)
	for i in _seq.size():
		var simb := str(_seq[i])
		var l2 := Label.new()
		l2.text = "%s %s" % [Magias.icone_simbolo(simb), Magias.nome_simbolo(simb)]
		var cor_s := Config.cor_esfera(simb.trim_prefix("selo:")) if Magias.eh_selo(simb) else Config.cor_esfera(str(jogador.ficha.get("esfera", "")))
		l2.add_theme_color_override("font_color", cor_s.lightened(0.3))
		_seq_box.add_child(l2)
		if i < _seq.size() - 1:
			var s := Label.new()
			s.text = "→"
			s.add_theme_color_override("font_color", Config.DOURADO)
			_seq_box.add_child(s)
	_info.text = "Energia %d · %s · Dia %d" % [int(jogador.atributos.energia), Relogio.texto_hora(), Relogio.dia()]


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
		_vibrar = 2.0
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
	_mostrar_seq()


func _process(delta: float) -> void:
	_vibrar = maxf(0.0, _vibrar - delta * 0.8)
	_orbe.queue_redraw()


func _desenhar_orbe() -> void:
	var c := _orbe
	var cor := Config.cor_esfera(str(jogador.ficha.get("esfera", "")))
	var t := Time.get_ticks_msec() / 1000.0
	var centro := c.size * 0.5 + Vector2(sin(t * 60.0), cos(t * 47.0)) * _vibrar * 4.0
	var r := 46.0 + sin(t * 1.5) * 4.0 + _vibrar * 10.0
	for k in 10:
		c.draw_circle(centro, r * (1.6 - k * 0.1), Color(cor, 0.03 + k * 0.012 + _vibrar * 0.02))
	c.draw_circle(centro, r * 0.55, cor.lightened(0.2))
	c.draw_circle(centro, r * 0.3, cor.lerp(Color.WHITE, 0.6))
	for i in 7:
		var a := t * 0.4 + i * TAU / 7.0
		c.draw_circle(centro + Vector2(cos(a), sin(a)) * (r + 22.0), 4.0 + _vibrar * 2.0, Config.CORES_ESFERAS.values()[i])
