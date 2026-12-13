class_name TelaGrimorio
extends TelaJogo
## Magias (tecla K): as que a pessoa conhece, a ficha de cada uma (o que faz,
## custo, recarga, dano, alcance, escala, mãos e as peças) e a barra de baixo
## (1 a 0, armas e magias juntas). Arraste a magia para a barra (ou escolha e
## clique no espaço); botão direito tira. Na arena dá para ver e aprender todas.

var jogador: Pessoa
var arena := false
var _lista: VBoxContainer
var _detalhe: RichTextLabel
var _nome: Label
var _pecas: HBoxContainer
var _aprender: Button
var _slots: Array = []
var _sel := ""
var _todas := false
var _grupo := ButtonGroup.new()
var _marcas_box: VBoxContainer


func _init() -> void:
	super()
	titulo = "Magias"
	acao_fechar = "grimorio"


func montar() -> void:
	var raiz := VBoxContainer.new()
	raiz.set_anchors_preset(Control.PRESET_FULL_RECT)
	raiz.add_theme_constant_override("separation", 10)
	conteudo.add_child(raiz)
	var h := HBoxContainer.new()
	h.size_flags_vertical = Control.SIZE_EXPAND_FILL
	h.add_theme_constant_override("separation", 18)
	raiz.add_child(h)
	var esq := VBoxContainer.new()
	esq.custom_minimum_size = Vector2(340, 0)
	h.add_child(esq)
	if arena:
		var todas := CheckBox.new()
		todas.text = "Mostrar todas (teste)"
		todas.toggled.connect(func(v: bool) -> void:
			_todas = v
			_preencher())
		esq.add_child(todas)
	var rol := ScrollContainer.new()
	rol.size_flags_vertical = Control.SIZE_EXPAND_FILL
	rol.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	esq.add_child(rol)
	_lista = VBoxContainer.new()
	_lista.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_lista.add_theme_constant_override("separation", 4)
	rol.add_child(_lista)
	var dir := VBoxContainer.new()
	dir.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	dir.add_theme_constant_override("separation", 8)
	h.add_child(dir)
	_nome = Config.titulo("", 28, Color("f6ecd2"))
	dir.add_child(_nome)
	_pecas = HBoxContainer.new()
	_pecas.add_theme_constant_override("separation", 6)
	dir.add_child(_pecas)
	_detalhe = RichTextLabel.new()
	_detalhe.bbcode_enabled = true
	_detalhe.size_flags_vertical = Control.SIZE_EXPAND_FILL
	dir.add_child(_detalhe)
	var lm := Label.new()
	lm.text = "Marcas que você pôs (cancelar de qualquer distância):"
	lm.add_theme_color_override("font_color", Config.DOURADO)
	dir.add_child(lm)
	_marcas_box = VBoxContainer.new()
	dir.add_child(_marcas_box)
	_mostrar_marcas()
	_aprender = Button.new()
	_aprender.text = "Aprender (teste)"
	_aprender.visible = false
	_aprender.pressed.connect(func() -> void:
		jogador.conjurador.aprender(_sel)
		_preencher()
		_mostrar(_sel))
	dir.add_child(_aprender)
	# barra
	var dica := Label.new()
	dica.text = "Arraste uma magia para a barra (ou escolha e clique no espaço). Botão direito tira. As armas se põem no Inventário."
	dica.add_theme_color_override("font_color", Color(0.7, 0.66, 0.58))
	dica.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	raiz.add_child(dica)
	var barra := HBoxContainer.new()
	barra.alignment = BoxContainer.ALIGNMENT_CENTER
	barra.add_theme_constant_override("separation", 8)
	raiz.add_child(barra)
	for i in BarraRapida.TAM:
		var s := CelulaItem.new()
		s.custom_minimum_size = Vector2(60, 60)
		s.tecla = Config.nome_tecla("barra_%d" % (i + 1))
		var idx := i
		s.ao_clicar = func(botao: int, _duplo: bool) -> void: _clique_slot(botao, idx)
		s.aceita = func(dado: Variant) -> bool: return dado is Dictionary and str(dado.get("de", "")) in ["magia", "barra"]
		s.ao_soltar = func(dado: Variant) -> void:
			if str(dado["de"]) == "magia":
				BarraRapida.por(jogador.ficha, idx, "magia", str(dado["id"]))
			else:
				var a := BarraRapida.lista(jogador.ficha)
				var tmp: Variant = a[int(dado["i"])]
				a[int(dado["i"])] = a[idx]
				a[idx] = tmp
			Sons.tocar("clique")
			_atualizar_barra()
		barra.add_child(s)
		_slots.append(s)
	_preencher()
	var conh: Array = jogador.conjurador.conhecidas()
	if not conh.is_empty():
		_mostrar(str(conh[0]))
	else:
		_nome.text = "Nenhuma magia ainda"
		_detalhe.text = "[color=#b8b0a0]As magias se aprendem com alguém que ensina ou se descobrem meditando.[/color]"


func _mostrar_marcas() -> void:
	for c: Node in _marcas_box.get_children():
		c.queue_free()
	var lista := MarcasPessoa.criadas_por(str(jogador.ficha.get("id", "")))
	if lista.is_empty():
		var l := Label.new()
		l.text = "nenhuma"
		l.add_theme_color_override("font_color", Color(0.55, 0.53, 0.5))
		_marcas_box.add_child(l)
		return
	for it: Dictionary in lista:
		var m: Dictionary = it["marca"]
		var h := HBoxContainer.new()
		var l2 := Label.new()
		var onde := "num lugar" if it.has("lugar") else ("em você" if it.get("portador") == jogador else "em " + str((it["portador"] as Pessoa).ficha.get("nome", "")))
		l2.text = "%s — %s" % [m.get("nome", ""), onde]
		l2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(l2)
		var b := Button.new()
		b.text = "Cancelar"
		b.pressed.connect(func() -> void:
			if it.has("lugar"):
				(it["lugar"] as MarcaLugar).desfazer()
			else:
				(it["portador"] as Pessoa).marcas.remover(str(m["uid"]), "cancelada")
			Sons.tocar("fechar")
			_mostrar_marcas.call_deferred())
		h.add_child(b)
		_marcas_box.add_child(h)


func _ids() -> Array:
	if _todas:
		var r: Array = []
		for d: Dictionary in Registro.todos("magias"):
			r.append(str(d["id"]))
		r.sort_custom(func(a: String, b: String) -> bool:
			var da := Registro.obter("magias", a)
			var db := Registro.obter("magias", b)
			return str(da.get("esfera", "")) + str(da.get("nome", "")) < str(db.get("esfera", "")) + str(db.get("nome", "")))
		return r
	return jogador.conjurador.conhecidas()


func _preencher() -> void:
	for c: Node in _lista.get_children():
		c.queue_free()
	for id: String in _ids():
		var def := Registro.obter("magias", id)
		if def.is_empty():
			continue
		var b := CartaoMagia.new()
		b.def = def
		b.conhecida = jogador.conjurador.conhece(id)
		b.button_group = _grupo
		b.toggle_mode = true
		b.button_pressed = id == _sel
		b.pressed.connect(_mostrar.bind(id))
		_lista.add_child(b)
	_atualizar_barra()


func _atualizar_barra() -> void:
	var f := jogador.ficha
	for i in _slots.size():
		var s: CelulaItem = _slots[i]
		var e := BarraRapida.entrada(f, i)
		s.magia = {}
		s.mudar_item("")
		s.dado_arrasto = null
		s.cor_borda = Config.tema_cores()["borda"].darkened(0.5)
		s.tooltip_text = ""
		if str(e["tipo"]) == "magia":
			s.magia = Registro.obter("magias", str(e["id"]))
			s.cor_borda = Config.cor_esfera(str(s.magia.get("esfera", "")))
			s.tooltip_text = str(s.magia.get("nome", ""))
		elif str(e["tipo"]) == "arma":
			s.mudar_item(str(e["id"]))
			s.cor_borda = Config.tema_cores()["borda"]
			s.tooltip_text = str(Inventario.item(str(e["id"])).get("nome", ""))
		if str(e["tipo"]) != "":
			s.dado_arrasto = {"de": "barra", "i": i}
		s.queue_redraw()


func _mostrar(id: String) -> void:
	_sel = id
	var def := Magias.normalizar(Registro.obter("magias", id))
	_nome.text = str(def["nome"])
	for c: Node in _pecas.get_children():
		c.queue_free()
	var tipos := Magias.pecas_da_senha(def)
	for i in tipos.size():
		var pd := Magias.peca_def(str(tipos[i]))
		var l := Label.new()
		l.text = "%s %s" % [pd.get("icone", ""), pd.get("nome", tipos[i])]
		l.add_theme_color_override("font_color", Config.cor_esfera(str(def["esfera"])).lightened(0.3))
		_pecas.add_child(l)
		if i < tipos.size() - 1:
			var seta := Label.new()
			seta.text = "→"
			seta.add_theme_color_override("font_color", Config.DOURADO)
			_pecas.add_child(seta)
	var esf := Registro.obter("esferas", str(def["esfera"]))
	var cor := Config.cor_esfera(str(def["esfera"])).lightened(0.2).to_html(false)
	var t := "[color=#%s]Esfera %s[/color]  ·  %s  ·  %s\n\n" % [cor, esf.get("nome", def["esfera"]), Magias.RARIDADES.get(def["raridade"], ""), Magias.APRENDER.get(def["aprender"], "")]
	t += str(def["descricao"]) + "\n\n"
	var mf := jogador.ficha
	t += "[color=#c9a54a]Custo[/color] %d de energia    [color=#c9a54a]Recarga[/color] %.1f s\n" % [int(roundf(float(def["custo"]) * Maestria.mult_custo(mf, id))), float(def["recarga"]) * Maestria.mult_recarga(mf, id)]
	if jogador.conjurador.conhece(id):
		var nv := Maestria.nivel(mf, id)
		var pg := Maestria.progresso(mf, id)
		t += "[color=#c9a54a]Maestria[/color] nível %d de %d%s · força ×%.2f\n" % [nv, Maestria.nivel_max(),
			("  ·  %d/%d para o próximo" % [int(pg[0]), int(pg[1])]) if float(pg[1]) > 0.0 else "  ·  no máximo", Maestria.mult_forca(mf, id)]
	var dano := Magias.dano_estimado(def)
	if dano > 0:
		t += "[color=#c9a54a]Dano[/color] ~%d (com o seu fluxo e a maestria: ~%d)\n" % [int(dano), int(dano * pow(maxf(jogador.atributos.valor("fluxo"), 0.5) / 10.0, 0.7) * Maestria.mult_forca(jogador.ficha, id))]
	t += "[color=#c9a54a]Alcance[/color] %d m    [color=#c9a54a]Escala[/color] %s    [color=#c9a54a]Mãos[/color] %s\n" % [int(Magias.alcance(def)), Magias.NOMES_ESCALAS.get(def["escala"], ""), Magias.nome_maos(Magias.maos(def))]
	var tc := Magias.tempo_conjurar(def)
	if tc > 0.0:
		var nf := _fases(def)
		t += "[color=#c9a54a]Conjurar[/color] %.1f s%s\n" % [tc, (" (segure o botão direito: %d fases, cada uma mais forte)" % nf) if nf >= 2 else (" (segure o botão direito para carregar mais)" if _carregavel(def) else "")]
	if not jogador.conjurador.conhece(id):
		t += "\n[color=#e08a7a]Você não conhece esta magia.[/color]"
	_detalhe.text = t
	_aprender.visible = arena and not jogador.conjurador.conhece(id)


func _fases(def: Dictionary) -> int:
	for p: Dictionary in def["pecas"]:
		if bool(p.get("carregavel", false)):
			return int(p.get("fases", 0))
	return 0


func _carregavel(def: Dictionary) -> bool:
	for p: Dictionary in def["pecas"]:
		if bool(p.get("carregavel", false)):
			return true
	return false


func _clique_slot(botao: int, i: int) -> void:
	if botao == 2:
		BarraRapida.tirar(jogador.ficha, i)
	elif _sel != "" and jogador.conjurador.conhece(_sel):
		BarraRapida.por(jogador.ficha, i, "magia", _sel)
	Sons.tocar("clique")
	_atualizar_barra()


class CartaoMagia extends Button:
	var def: Dictionary
	var conhecida := true

	func _init() -> void:
		custom_minimum_size = Vector2(0, 52)
		focus_mode = Control.FOCUS_NONE

	func _get_drag_data(_p: Vector2) -> Variant:
		if not conhecida:
			return null
		var c := CelulaItem.new()
		c.magia = def
		c.size = Vector2(52, 52)
		c.position = Vector2(-26, -26)
		var raiz := Control.new()
		raiz.add_child(c)
		set_drag_preview(raiz)
		return {"de": "magia", "id": str(def.get("id", ""))}

	func _draw() -> void:
		var cor := Config.cor_esfera(str(def.get("esfera", "")))
		if button_pressed:
			draw_rect(Rect2(Vector2.ZERO, size), Color(cor, 0.18))
			draw_rect(Rect2(Vector2.ZERO, size), Color("d8b36a"), false, 1.5)
		Magias.desenhar_icone(self, Rect2(6, 6, 40, 40), def)
		var f := get_theme_default_font()
		var a := 1.0 if conhecida else 0.5
		draw_string(f, Vector2(56, 23), str(def.get("nome", "")), HORIZONTAL_ALIGNMENT_LEFT, size.x - 60, 16, Color(0.96, 0.93, 0.85, a))
		var info := "%s · %d energia" % [Magias.RARIDADES.get(str(def.get("raridade", "comum")), ""), int(def.get("custo", 0))]
		draw_string(f, Vector2(56, 42), info, HORIZONTAL_ALIGNMENT_LEFT, size.x - 60, 12, Color(cor.lightened(0.3), a * 0.9))
