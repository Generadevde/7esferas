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
## 1.5: os itens aparecem pelo desenho (o modelo do item), não pelo nome.
## Arraste um item para o corpo (veste), para a barra de baixo (armas) ou
## para Z e X (comida e poção); arraste entre os espaços para arrumar.
## Clique escolhe; clique duplo ou botão direito equipa ou usa.

var _vestido: GridContainer
var _barra: HBoxContainer
var _sel_slot := ""




func _init() -> void:
	super()
	titulo = "Inventário"
	acao_fechar = "inventario"
	margem = Vector2(56, 26)


func montar() -> void:
	var h := HBoxContainer.new()
	h.set_anchors_preset(Control.PRESET_FULL_RECT)
	h.add_theme_constant_override("separation", 18)
	conteudo.add_child(h)
	var esq := VBoxContainer.new()
	esq.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(esq)
	_topo = Label.new()
	_topo.add_theme_color_override("font_color", Config.tema_cores()["ouro"])
	esq.add_child(_topo)
	var rol := ScrollContainer.new()
	rol.size_flags_vertical = Control.SIZE_EXPAND_FILL
	rol.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	esq.add_child(rol)
	_grade = GridContainer.new()
	_grade.columns = 8
	_grade.add_theme_constant_override("h_separation", 6)
	_grade.add_theme_constant_override("v_separation", 6)
	rol.add_child(_grade)
	var lb := Label.new()
	lb.text = "Barra (arraste as armas; as magias se arrumam em %s)  ·  Z e X: comida e poção" % Config.nome_tecla("grimorio")
	lb.add_theme_font_size_override("font_size", 12)
	lb.add_theme_color_override("font_color", Config.tema_cores()["fraco"])
	esq.add_child(lb)
	_barra = HBoxContainer.new()
	_barra.add_theme_constant_override("separation", 5)
	esq.add_child(_barra)
	esq.add_child(HSeparator.new())
	_detalhe = RichTextLabel.new()
	_detalhe.bbcode_enabled = true
	_detalhe.fit_content = true
	_detalhe.custom_minimum_size = Vector2(0, 96)
	esq.add_child(_detalhe)
	_acoes = HFlowContainer.new()
	esq.add_child(_acoes)
	var rol2 := ScrollContainer.new()
	rol2.custom_minimum_size = Vector2(330, 0)
	rol2.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	h.add_child(rol2)
	var dir := VBoxContainer.new()
	dir.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rol2.add_child(dir)
	dir.add_child(Config.titulo("Vestido", 18))
	_vestido = GridContainer.new()
	_vestido.columns = 4
	_vestido.add_theme_constant_override("h_separation", 6)
	_vestido.add_theme_constant_override("v_separation", 6)
	dir.add_child(_vestido)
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
		var c := CelulaItem.new()
		c.custom_minimum_size = Vector2(66, 66)
		var idx := i
		if i < l.size():
			var e: Dictionary = l[i]
			var id := str(e["id"])
			var d := Inventario.item(id)
			c.mudar_item(id)
			c.quantidade = int(e.get("qtd", 1))
			if e.has("dur") and Equipamento.dur_max(d) > 0.0:
				c.durabilidade = float(e["dur"]) / Equipamento.dur_max(d)
			c.cor_borda = Raridade.cor(d) if Raridade.ordem(d) > 0 else Config.tema_cores()["borda"].darkened(0.35)
			c.escolhida = i == _sel
			c.tooltip_text = "%s\n%s" % [d.get("nome", id), _dica_acao(d)]
			c.dado_arrasto = {"de": "inv", "i": idx, "id": id}
			c.ao_clicar = func(botao: int, duplo: bool) -> void:
				if botao == 2 or duplo:
					_acao_rapida(idx)
				else:
					_sel = idx
					_sel_slot = ""
					_atualizar()
		else:
			c.cor_borda = Config.tema_cores()["borda"].darkened(0.6)
		c.aceita = func(dado: Variant) -> bool: return dado is Dictionary and str(dado.get("de", "")) in ["inv", "eq"]
		c.ao_soltar = func(dado: Variant) -> void: _soltar_na_bolsa(dado, idx)
		_grade.add_child(c)
	_montar_barra()
	_montar_vestido()
	_montar_resumo()
	if _sel_slot != "":
		_mostrar_vestido(_sel_slot)
	else:
		_mostrar()


## O que o clique duplo faz com este item (para a dica).
func _dica_acao(d: Dictionary) -> String:
	if d.has("slot") and not bool(d.get("cosmetico", false)):
		return "Clique duplo: equipar · arraste para o corpo ou a barra"
	if d.has("consumivel"):
		return "Clique duplo: usar · arraste para Z ou X"
	if d.has("ensina") or d.has("ensina_peca"):
		return "Clique duplo: ler"
	return ""


func _acao_rapida(idx: int) -> void:
	var l := Inventario.lista(jogador.ficha)
	if idx < 0 or idx >= l.size():
		return
	var id := str((l[idx] as Dictionary)["id"])
	var d := Inventario.item(id)
	var t := ""
	if d.has("slot") and not bool(d.get("cosmetico", false)):
		t = Inventario.equipar(jogador, id, "", idx)
		if t == "":
			t = "Vestiu %s." % d.get("nome", id) if str(d["slot"]) != "arma" else "%s na mão." % d.get("nome", id)
			if str(d["slot"]) == "arma":
				BarraRapida.por_no_vazio(jogador.ficha, "arma", id)
	elif d.has("ensina") or d.has("ensina_peca"):
		t = Inventario.usar(jogador, id)
	elif d.has("consumivel") and str((d["consumivel"] as Dictionary).get("uso", "")) != "arremessar":
		t = Consumo.comecar(jogador, id)
	_sel = -1
	_atualizar()
	if t != "":
		_detalhe.text += "\n[color=#9ee07a]%s[/color]" % t


func _soltar_na_bolsa(dado: Dictionary, idx: int) -> void:
	var l := Inventario.lista(jogador.ficha)
	match str(dado.get("de", "")):
		"inv":
			var de := int(dado["i"])
			if de == idx or de < 0 or de >= l.size():
				return
			var e: Dictionary = l[de]
			l.remove_at(de)
			l.insert(mini(idx, l.size()), e)
			_sel = mini(idx, l.size() - 1)
		"eq":
			Inventario.desequipar(jogador, str(dado["slot"]))
			_sel_slot = ""
	_atualizar()


## A barra de baixo dentro do inventário: as armas se arrastam para cá.
func _montar_barra() -> void:
	for c: Node in _barra.get_children():
		c.queue_free()
	var f := jogador.ficha
	for i in BarraRapida.TAM:
		var c := CelulaItem.new()
		c.custom_minimum_size = Vector2(50, 50)
		c.tecla = Config.nome_tecla("barra_%d" % (i + 1))
		var e := BarraRapida.entrada(f, i)
		var idx := i
		if str(e["tipo"]) == "arma":
			c.mudar_item(str(e["id"]))
			c.cor_borda = Config.tema_cores()["borda"]
			c.apagada = Inventario.quantos(f, str(e["id"])) <= 0 and str((f.get("equip", {}) as Dictionary).get("arma", "")) != str(e["id"])
			c.tooltip_text = "%s (botão direito tira da barra)" % Inventario.item(str(e["id"])).get("nome", "")
		elif str(e["tipo"]) == "magia":
			var def := Registro.obter("magias", str(e["id"]))
			c.magia = def
			c.cor_borda = Config.cor_esfera(str(def.get("esfera", "")))
			c.tooltip_text = "%s (arrume as magias em %s)" % [def.get("nome", ""), Config.nome_tecla("grimorio")]
		else:
			c.cor_borda = Config.tema_cores()["borda"].darkened(0.5)
		if str(e["tipo"]) != "":
			c.dado_arrasto = {"de": "barra", "i": idx}
		c.ao_clicar = func(botao: int, _duplo: bool) -> void:
			if botao == 2:
				BarraRapida.tirar(jogador.ficha, idx)
				_atualizar()
		c.aceita = func(dado: Variant) -> bool:
			if not dado is Dictionary:
				return false
			if str(dado.get("de", "")) == "barra":
				return true
			return str(dado.get("de", "")) in ["inv", "eq"] and str(Inventario.item(str(dado.get("id", ""))).get("slot", "")) == "arma"
		c.ao_soltar = func(dado: Variant) -> void:
			if str(dado.get("de", "")) == "barra":
				var a := BarraRapida.lista(jogador.ficha)
				var tmp: Variant = a[int(dado["i"])]
				a[int(dado["i"])] = a[idx]
				a[idx] = tmp
			else:
				BarraRapida.por(jogador.ficha, idx, "arma", str(dado["id"]))
			_atualizar()
		_barra.add_child(c)
	var sep := Control.new()
	sep.custom_minimum_size = Vector2(10, 0)
	_barra.add_child(sep)
	for i2 in 2:
		var c2 := CelulaItem.new()
		c2.custom_minimum_size = Vector2(50, 50)
		c2.tecla = Config.nome_tecla(["pocao_1", "pocao_2"][i2])
		var id2 := Consumo.rapido(jogador, i2)
		var ir := i2
		c2.cor_borda = Color("d8434a") if i2 == 0 else Color("3f86e8")
		if id2 != "":
			c2.mudar_item(id2)
			c2.quantidade = Inventario.quantos(f, id2)
			c2.tooltip_text = str(Inventario.item(id2).get("nome", ""))
		c2.aceita = func(dado: Variant) -> bool: return dado is Dictionary and str(dado.get("de", "")) == "inv" and Inventario.item(str(dado.get("id", ""))).has("consumivel")
		c2.ao_soltar = func(dado: Variant) -> void:
			Consumo.definir_rapido(jogador, ir, str(dado["id"]))
			_atualizar()
		_barra.add_child(c2)


func _montar_vestido() -> void:
	for c2: Node in _vestido.get_children():
		c2.queue_free()
	for c3: Node in _equip.get_children():
		c3.queue_free()
	var f := jogador.ficha
	var eq: Dictionary = f.get("equip", {})
	var est: Dictionary = f.get("equip_estado", {})
	for sd: Dictionary in Inventario.slots():
		var slot := str(sd["id"])
		var c := CelulaItem.new()
		c.custom_minimum_size = Vector2(70, 70)
		c.rotulo = str(sd.get("nome", slot)).replace("Mão esquerda", "Mão esq.")
		c.cor_borda = Config.tema_cores()["borda"].darkened(0.3)
		if eq.has(slot):
			var id := str(eq[slot])
			var d := Inventario.item(id)
			c.mudar_item(id)
			var mx := Equipamento.dur_max(d)
			if mx > 0.0:
				c.durabilidade = Equipamento.dur(f, slot) / mx
			c.cor_borda = Raridade.cor(d) if Raridade.ordem(d) > 0 else Config.tema_cores()["borda"]
			c.tooltip_text = "%s · %s\n%s" % [sd.get("nome", slot), d.get("nome", id), "\n".join(Equipamento.descrever(d, est.get(slot, {})))]
			c.dado_arrasto = {"de": "eq", "slot": slot, "id": id}
			if slot == "arma" and jogador.arma_recolhida:
				c.apagada = true
		else:
			c.tooltip_text = "%s (vazio: arraste um item para cá)" % sd.get("nome", slot)
		c.escolhida = slot == _sel_slot
		var s0 := slot
		c.ao_clicar = func(botao: int, duplo: bool) -> void:
			if not eq.has(s0):
				return
			if botao == 2 or duplo:
				Inventario.desequipar(jogador, s0)
				_sel_slot = ""
			else:
				_sel_slot = s0
				_sel = -1
			_atualizar()
		c.aceita = func(dado: Variant) -> bool: return dado is Dictionary and str(dado.get("de", "")) == "inv" and _cabe(str(dado.get("id", "")), s0)
		c.ao_soltar = func(dado: Variant) -> void:
			var erro := Inventario.equipar(jogador, str(dado["id"]), s0, int(dado["i"]))
			_sel = -1
			_sel_slot = ""
			_atualizar()
			if erro != "":
				_detalhe.text += "\n[color=#e08a7a]%s[/color]" % erro
		_vestido.add_child(c)


## O item cabe neste lugar do corpo? (arma de uma mão vai também na mão esquerda)
func _cabe(id: String, slot: String) -> bool:
	var d := Inventario.item(id)
	if not d.has("slot") or bool(d.get("cosmetico", false)):
		return false
	if slot == "mao_esquerda" and str(d["slot"]) == "arma":
		return Armas.maos(d) == "uma"
	for sd: Dictionary in Inventario.slots():
		if str(sd["id"]) == slot:
			return (sd.get("aceita", [slot]) as Array).has(str(d["slot"]))
	return false


## O que está vestido num lugar: detalhes e o que dá para fazer.
func _mostrar_vestido(slot: String) -> void:
	for c: Node in _acoes.get_children():
		c.queue_free()
	var f := jogador.ficha
	var eq: Dictionary = f.get("equip", {})
	if not eq.has(slot):
		_sel_slot = ""
		_mostrar()
		return
	var est: Dictionary = f.get("equip_estado", {})
	var esc: Array = f.get("esconder", [])
	var ap: Dictionary = f.get("aparencia_equip", {})
	var d := Inventario.item(str(eq[slot]))
	var linhas: Array = ["[b][color=#%s]%s[/color][/b]  [color=#9a9488](%s)[/color]" % [Raridade.cor(d).lightened(0.2).to_html(false), d.get("nome", ""), Inventario.nome_slot(slot)]]
	linhas.append_array(Equipamento.descrever(d, est.get(slot, {})))
	if ap.has(slot):
		linhas.append("[color=#c8b8e8]Por cima: %s[/color]" % Inventario.item(str(ap[slot])).get("nome", ap[slot]))
	_detalhe.text = "\n".join(linhas)
	_botao("Tirar", func() -> void:
		Inventario.desequipar(jogador, slot)
		_sel_slot = ""
		_atualizar())
	if str(d.get("slot", "")) == "arma":
		_botao("Pôr na barra", func() -> void:
			var i := BarraRapida.por_no_vazio(jogador.ficha, "arma", str(eq[slot]))
			_atualizar()
			_detalhe.text += "\n[color=%s]%s[/color]" % ["#9ee07a" if i >= 0 else "#e08a7a", ("Está no espaço %s da barra." % Config.nome_tecla("barra_%d" % (i + 1))) if i >= 0 else "A barra está cheia."])
	_botao("Mostrar" if esc.has(slot) else "Esconder", func() -> void:
		Inventario.alternar_esconder(jogador, slot)
		_atualizar())
	if int(d.get("encaixes", 0)) > 0 and not ((est.get(slot, {}) as Dictionary).get("encaixes", []) as Array).is_empty():
		_botao("Tirar gemas", func() -> void:
			Equipamento.desencaixar(jogador, slot)
			_atualizar())
	if ap.has(slot):
		_botao("Tirar aparência", func() -> void:
			Inventario.tirar_aparencia(jogador, slot)
			_atualizar())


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
			_botao("Pôr na barra", func() -> void:
				var i_b := BarraRapida.por_no_vazio(jogador.ficha, "arma", id)
				_detalhe.text += "\n[color=%s]%s[/color]" % ["#9ee07a" if i_b >= 0 else "#e08a7a", ("Está no espaço %s da barra: aperte ou gire a rodinha para pôr na mão." % Config.nome_tecla("barra_%d" % (i_b + 1))) if i_b >= 0 else "A barra está cheia: arraste para um espaço."]
				_montar_barra())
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
	if d.has("ensina") or d.has("ensina_peca"):
		var mot := Conhecimento.motivo_livro(jogador.ficha, d)
		if mot != "":
			_detalhe.text += "\n[color=#e0a07a]%s[/color]" % mot
		_botao("Ler", func() -> void:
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
