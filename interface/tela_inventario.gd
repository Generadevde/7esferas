class_name TelaInventario
extends TelaJogo
## Inventário (tecla B): os itens à esquerda; à direita o que está vestido
## (com durabilidade, esconder, gemas e a camada de aparência), o resumo da
## proteção e o item escolhido com a comparação de troca (o que ganha e o que
## perde, sem esconder penalidade) e Equipar, Vestir por cima, Encaixar,
## Usar e Largar.

var jogador: Pessoa
var _grade: GridContainer
var _equip: VBoxContainer
var _resumo: RichTextLabel
var _detalhe: RichTextLabel
var _acoes: HFlowContainer
var _sel := -1
var _topo: Label


func _init() -> void:
	super()
	titulo = "Inventário"
	acao_fechar = "inventario"
	margem = Vector2(70, 34)


func montar() -> void:
	var h := HBoxContainer.new()
	h.set_anchors_preset(Control.PRESET_FULL_RECT)
	h.add_theme_constant_override("separation", 18)
	conteudo.add_child(h)
	var esq := VBoxContainer.new()
	esq.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(esq)
	_topo = Label.new()
	_topo.add_theme_color_override("font_color", Config.DOURADO)
	esq.add_child(_topo)
	var rol := ScrollContainer.new()
	rol.size_flags_vertical = Control.SIZE_EXPAND_FILL
	esq.add_child(rol)
	_grade = GridContainer.new()
	_grade.columns = 6
	_grade.add_theme_constant_override("h_separation", 6)
	_grade.add_theme_constant_override("v_separation", 6)
	rol.add_child(_grade)
	esq.add_child(HSeparator.new())
	_detalhe = RichTextLabel.new()
	_detalhe.bbcode_enabled = true
	_detalhe.fit_content = true
	_detalhe.custom_minimum_size = Vector2(0, 120)
	esq.add_child(_detalhe)
	_acoes = HFlowContainer.new()
	esq.add_child(_acoes)
	var rol2 := ScrollContainer.new()
	rol2.custom_minimum_size = Vector2(400, 0)
	rol2.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	h.add_child(rol2)
	var dir := VBoxContainer.new()
	dir.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rol2.add_child(dir)
	dir.add_child(Config.titulo("Vestido", 18))
	_equip = VBoxContainer.new()
	dir.add_child(_equip)
	dir.add_child(HSeparator.new())
	_resumo = RichTextLabel.new()
	_resumo.bbcode_enabled = true
	_resumo.fit_content = true
	dir.add_child(_resumo)
	_atualizar()


func _atualizar() -> void:
	for c: Node in _grade.get_children():
		c.queue_free()
	var f := jogador.ficha
	var l := Inventario.lista(f)
	_topo.text = "Ouro: %d   ·   %d / %d espaços" % [Inventario.ouro(f), l.size(), Inventario.capacidade(f)]
	for i in Inventario.capacidade(f):
		var b := Button.new()
		b.custom_minimum_size = Vector2(76, 76)
		b.toggle_mode = true
		b.button_pressed = i == _sel
		if i < l.size():
			var e: Dictionary = l[i]
			var d := Inventario.item(str(e["id"]))
			var marca := ""
			if e.has("dur") and Equipamento.dur_max(d) > 0.0:
				var fr := float(e["dur"]) / Equipamento.dur_max(d)
				marca = "\n[quebrado]" if fr <= 0.0 else ("\n%d%%" % int(fr * 100.0) if fr < 0.999 else "")
			b.text = "%s\n×%d%s" % [_curto(str(d.get("nome", e["id"]))), int(e.get("qtd", 1)), marca]
			b.add_theme_font_size_override("font_size", 11)
			# a cor do nome é a da raridade (o comum fica na cor do item)
			b.add_theme_color_override("font_color", Raridade.cor(d).lightened(0.1) if Raridade.ordem(d) > 0 else Color.html(str(d.get("cor", "cccccc"))).lightened(0.35))
			b.tooltip_text = str(d.get("nome", ""))
			var idx := i
			b.pressed.connect(func() -> void:
				_sel = idx
				_atualizar())
		else:
			b.disabled = true
		_grade.add_child(b)
	_montar_vestido()
	_montar_resumo()
	_mostrar()


func _montar_vestido() -> void:
	for c2: Node in _equip.get_children():
		c2.queue_free()
	var f := jogador.ficha
	var eq: Dictionary = f.get("equip", {})
	var ap: Dictionary = f.get("aparencia_equip", {})
	var esc: Array = f.get("esconder", [])
	var est: Dictionary = f.get("equip_estado", {})
	for sd: Dictionary in Inventario.slots():
		var slot := str(sd["id"])
		var hb := HBoxContainer.new()
		var ln := Label.new()
		ln.text = str(sd.get("nome", slot))
		ln.custom_minimum_size = Vector2(96, 0)
		ln.add_theme_color_override("font_color", Color(0.7, 0.68, 0.62))
		hb.add_child(ln)
		var li := Label.new()
		li.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		li.clip_text = true
		if eq.has(slot):
			var d := Inventario.item(str(eq[slot]))
			var t := str(d.get("nome", "?"))
			var mx := Equipamento.dur_max(d)
			if mx > 0.0:
				var fr := Equipamento.dur(f, slot) / mx
				t += "  (quebrado)" if fr <= 0.0 else ("  %d%%" % int(fr * 100.0) if fr < 0.999 else "")
				if fr <= 0.0:
					li.add_theme_color_override("font_color", Color("e08a7a"))
				elif fr < 0.3:
					li.add_theme_color_override("font_color", Color("e0c07a"))
			li.text = t
			li.tooltip_text = "\n".join(Equipamento.descrever(d, est.get(slot, {})))
		else:
			li.text = "—"
		hb.add_child(li)
		if eq.has(slot) or ap.has(slot):
			var vb := Button.new()
			vb.text = "Mostrar" if esc.has(slot) else "Esconder"
			vb.tooltip_text = "Só o visual: continua vestido e protegendo."
			var s0 := slot
			vb.pressed.connect(func() -> void:
				Inventario.alternar_esconder(jogador, s0)
				_atualizar())
			hb.add_child(vb)
		if eq.has(slot):
			var d2 := Inventario.item(str(eq[slot]))
			if int(d2.get("encaixes", 0)) > 0 and not ((est.get(slot, {}) as Dictionary).get("encaixes", []) as Array).is_empty():
				var gb := Button.new()
				gb.text = "Tirar gemas"
				var s1 := slot
				gb.pressed.connect(func() -> void:
					Equipamento.desencaixar(jogador, s1)
					_atualizar())
				hb.add_child(gb)
			var tb := Button.new()
			tb.text = "Tirar"
			var s := slot
			tb.tooltip_text = "\n".join(Equipamento.comparar_tirar(jogador, slot).map(func(x: Dictionary) -> String: return str(x["texto"])))
			tb.pressed.connect(func() -> void:
				Inventario.desequipar(jogador, s)
				_atualizar())
			hb.add_child(tb)
		_equip.add_child(hb)
		if ap.has(slot):
			var ha := HBoxContainer.new()
			var la := Label.new()
			la.text = "    por cima: %s" % Inventario.item(str(ap[slot])).get("nome", ap[slot])
			la.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			la.add_theme_color_override("font_color", Color(0.75, 0.7, 0.9))
			ha.add_child(la)
			var ta := Button.new()
			ta.text = "Tirar aparência"
			var s2 := slot
			ta.pressed.connect(func() -> void:
				Inventario.tirar_aparencia(jogador, s2)
				_atualizar())
			ha.add_child(ta)
			_equip.add_child(ha)


func _montar_resumo() -> void:
	var r := Equipamento.calc(jogador)
	if r.is_empty():
		_resumo.text = ""
		return
	var l: Array = ["[b]Proteção[/b]"]
	var defs: Array = []
	for t: String in Equipamento.TIPOS_DANO:
		var v := float((r["defesas"] as Dictionary).get(t, 0.0))
		if absf(v) >= 0.5:
			defs.append("[color=%s]%s %d%%[/color]" % ["#9ee07a" if v > 0.0 else "#e08a7a", Equipamento.NOMES_DANO[t], int(roundf(v))])
	l.append("Defesa geral %d · %s" % [int(jogador.atributos.valor("defesa")), ", ".join(defs) if not defs.is_empty() else "sem defesa por tipo"])
	if float(r["absorcao"]) > 0.0:
		l.append("Absorve %.1f por golpe" % float(r["absorcao"]))
	var peso_cor := "#e08a7a" if float(r["mobilidade"]) < 1.0 else "#c8c0b0"
	l.append("[color=%s]Peso %.1f de %.0f · mobilidade %d%%[/color]" % [peso_cor, float(r["peso"]), float(r["limite_peso"]), int(roundf(float(r["mobilidade"]) * 100.0))])
	l.append("Notado de %d%% da distância (barulho)" % int(roundf(float(r["notado"]) * 100.0)))
	var cl: Dictionary = r["clima"]
	if float(cl.get("frio", 0.0)) != 0.0 or float(cl.get("calor", 0.0)) != 0.0:
		l.append("Frio %d%% · Calor %d%%" % [int(roundf(float(cl.get("frio", 0.0)) * 100.0)), int(roundf(float(cl.get("calor", 0.0)) * 100.0))])
	for c: Dictionary in r["conjuntos"]:
		var lig: Array = c["ligados"]
		l.append("[color=#f0dfb0]%s %d/%d[/color]%s" % [c["nome"], int(c["tem"]), int(c["total"]), ("  · bônus de " + ", ".join(lig.map(func(x: int) -> String: return str(x))) + " peças") if not lig.is_empty() else ""])
	for q: String in r["quebrados"]:
		l.append("[color=#e08a7a]%s quebrado: não protege (conserte na forja, na bancada ou com o ferreiro)[/color]" % Inventario.nome_slot(q))
	_resumo.text = "\n".join(l)


func _curto(n: String) -> String:
	return n if n.length() <= 14 else n.substr(0, 13) + "…"


func _mostrar() -> void:
	for c: Node in _acoes.get_children():
		c.queue_free()
	var l := Inventario.lista(jogador.ficha)
	if _sel < 0 or _sel >= l.size():
		_detalhe.text = "[color=#9a9488]Escolha um item.[/color]"
		return
	var e: Dictionary = l[_sel]
	var d := Inventario.item(str(e["id"]))
	var linhas: Array = ["[b][color=#%s]%s[/color][/b]  [color=#9a9488](%s, [/color][color=#%s]%s[/color][color=#9a9488])[/color]" % [Raridade.cor(d).lightened(0.2).to_html(false), d.get("nome", ""), d.get("tipo", ""), Raridade.cor(d).to_html(false), Raridade.nome(d)]]
	if str(d.get("descricao", "")) != "":
		linhas.append(str(d["descricao"]))
	if d.has("ataque"):
		var at: Dictionary = d["ataque"]
		linhas.append("Golpe: dano %d, alcance %.1f m, %s" % [int(at.get("dano", 0)), float(at.get("alcance", 1.0)), at.get("tipo", "")])
	for k: String in (d.get("atributos", {}) as Dictionary):
		linhas.append("%s %s" % [Equipamento._sinal(float(d["atributos"][k])), Atributos.NOMES.get(k, k)])
	linhas.append_array(Equipamento.descrever(d, e))
	if d.has("poder"):
		linhas.append("Poder: %s (recarga %d s)" % [Registro.obter("magias", str(d["poder"].get("magia", ""))).get("nome", "?"), int(d["poder"].get("recarga", 0))])
	if d.has("consumivel"):
		linhas.append("Ao usar: " + Consumo.descrever(d))
		var fr := Consumo.texto_frescor(e)
		if fr != "":
			linhas.append("[color=%s]%s[/color]%s" % ["#e08a7a" if fr == "Estragado" else ("#e0c07a" if fr == "Passando" else "#9ee07a"), fr, "  (conservado com sal)" if float(e.get("conserva", 1.0)) > 1.0 else ""])
	linhas.append("[color=#9a9488]Vale %d de ouro · pesa %.1f[/color]" % [int(d.get("valor", 0)), float(d.get("peso", 0))])
	var id := str(e["id"])
	var idx := _sel
	# comparação: o resultado líquido da troca
	if d.has("slot") and str(d["slot"]) != "sela" and not bool(d.get("cosmetico", false)):
		var slot := Equipamento.slot_para(jogador.ficha, d)
		var no_lugar := str((jogador.ficha.get("equip", {}) as Dictionary).get(slot, ""))
		linhas.append("[b]Se vestir%s:[/b]" % ((" (no lugar de %s)" % Inventario.item(no_lugar).get("nome", no_lugar)) if no_lugar != "" else ""))
		var est := {}
		for k2: String in Inventario.CAMPOS_PECA:
			if e.has(k2):
				est[k2] = e[k2]
		for c: Dictionary in Equipamento.comparar(jogador, id, est, slot):
			linhas.append("  [color=%s]%s[/color]" % ["#9ee07a" if bool(c["bom"]) else "#e08a7a", c["texto"]])
	_detalhe.text = "\n".join(linhas)
	if d.has("slot"):
		if not bool(d.get("cosmetico", false)):
			_botao("Equipar", func() -> void:
				var erro := Inventario.equipar(jogador, id, "", idx)
				_sel = -1
				_atualizar()
				if erro != "":
					_detalhe.text += "\n[color=#e08a7a]%s[/color]" % erro)
		if str(d["slot"]) == "arma":
			for i_a in Inventario.ATALHOS_ARMA:
				var ia := i_a
				_botao("Atalho %s" % Config.nome_tecla(["arma_1", "arma_2", "arma_3"][ia]), func() -> void:
					Inventario.definir_atalho_arma(jogador.ficha, ia, id)
					_detalhe.text += "\n[color=#9ee07a]Está no atalho %s: aperte para pôr na mão.[/color]" % Config.nome_tecla(["arma_1", "arma_2", "arma_3"][ia]))
		if str(d["slot"]) == "arma" and Armas.maos(d) == "uma":
			_botao("Na mão esquerda", func() -> void:
				var erro4 := Inventario.equipar(jogador, id, "mao_esquerda", idx)
				_sel = -1
				_atualizar()
				if erro4 != "":
					_detalhe.text += "\n[color=#e08a7a]%s[/color]" % erro4)
		if str(d["slot"]) not in ["arma", "sela"]:
			_botao("Vestir por cima (só aparência)", func() -> void:
				var erro2 := Inventario.vestir_aparencia(jogador, id, "", idx)
				_sel = -1
				_atualizar()
				if erro2 != "":
					_detalhe.text += "\n[color=#e08a7a]%s[/color]" % erro2)
	if d.has("encaixe"):
		var eq: Dictionary = jogador.ficha.get("equip", {})
		for s: String in eq:
			var dp := Inventario.item(str(eq[s]))
			var livres := int(dp.get("encaixes", 0)) - (((jogador.ficha.get("equip_estado", {}) as Dictionary).get(s, {}) as Dictionary).get("encaixes", []) as Array).size()
			if livres > 0:
				var s3 := s
				_botao("Encaixar em %s" % dp.get("nome", ""), func() -> void:
					var erro3 := Equipamento.encaixar(jogador, s3, id)
					_sel = -1
					_atualizar()
					_detalhe.text += "\n[color=%s]%s[/color]" % ["#e08a7a" if erro3 != "" else "#9ee07a", erro3 if erro3 != "" else "Encaixou."])
	if d.has("ensina"):
		_botao("Usar", func() -> void:
			var t := Inventario.usar(jogador, id)
			_atualizar()
			_detalhe.text += "\n[color=#9ee07a]%s[/color]" % t)
	if d.has("consumivel"):
		var c: Dictionary = d["consumivel"]
		if str(c.get("uso", "")) != "arremessar" and not c.has("untar"):
			_botao("Usar", func() -> void:
				var t := Consumo.comecar(jogador, id)
				_atualizar()
				_detalhe.text += "\n[color=#9ee07a]%s[/color]" % t)
		if c.has("untar"):
			_botao("Untar a arma", func() -> void:
				var t5 := Consumo.untar_arma(jogador, id)
				_atualizar()
				_detalhe.text += "\n[color=#9ee07a]%s[/color]" % t5)
		if bool(c.get("arremessavel", false)) or str(c.get("uso", "")) == "arremessar":
			_botao("Arremessar (no atalho)", func() -> void:
				Consumo.definir_rapido(jogador, 1, id)
				_detalhe.text += "\n[color=#9ee07a]Está no atalho %s.[/color]" % Config.nome_tecla("pocao_2"))
		for i_r in 2:
			var ir := i_r
			_botao("Atalho %s" % Config.nome_tecla(["pocao_1", "pocao_2"][ir]), func() -> void:
				Consumo.definir_rapido(jogador, ir, id)
				_detalhe.text += "\n[color=#9ee07a]Está no atalho %s.[/color]" % Config.nome_tecla(["pocao_1", "pocao_2"][ir]))
		var perto := Saque.grupo(jogador)
		if not perto.is_empty():
			var outro: Pessoa = perto[0]
			_botao("Dar a %s" % outro.ficha.get("nome", ""), func() -> void:
				var t6 := Consumo.comecar(jogador, id, outro)
				_atualizar()
				_detalhe.text += "\n[color=#9ee07a]%s[/color]" % t6)
		if float(c.get("estraga_em", 0.0)) > 0.0 and Inventario.quantos(jogador.ficha, "sal_conservacao") > 0 and float(e.get("conserva", 1.0)) <= 1.0:
			_botao("Conservar com sal", func() -> void:
				var t7 := Consumo.conservar(jogador, idx)
				_atualizar()
				_detalhe.text += "\n[color=#9ee07a]%s[/color]" % t7)
	_botao("Largar", func() -> void:
		var e2: Dictionary = (Inventario.lista(jogador.ficha)[idx] as Dictionary).duplicate(true)
		Inventario.lista(jogador.ficha).remove_at(idx)
		ItemNoChao.criar(jogador.global_position + jogador.frente() * 0.8, {"itens": [e2], "ouro": 0}, jogador.mundo, str(jogador.ficha.get("id", "")), "largado")
		_sel = -1
		_atualizar())


func _botao(t: String, f: Callable) -> void:
	var b := Button.new()
	b.text = t
	b.pressed.connect(f)
	_acoes.add_child(b)
