class_name TelaSaque
extends TelaJogo
## Saque (ITENS 06): o que tem na bolsa, no corpo ou no baú. Cada coisa com
## nome na cor da raridade, quantidade, o que faz e, se veste, a comparação
## com o que está no corpo. Pegar uma, pegar tudo, dividir com o grupo ou
## deixar (Esc). Coisa comum (sem equipamento) nem abre esta tela: vai direto.

var jogador: Pessoa
var bolsa: ItemNoChao
var _lista: VBoxContainer
var _info: RichTextLabel
var _sel := -1


func _init() -> void:
	super()
	titulo = "Saque"
	margem = Vector2(220, 80)


func montar() -> void:
	var h := HBoxContainer.new()
	h.set_anchors_preset(Control.PRESET_FULL_RECT)
	h.add_theme_constant_override("separation", 14)
	conteudo.add_child(h)
	var esq := VBoxContainer.new()
	esq.custom_minimum_size = Vector2(380, 0)
	h.add_child(esq)
	var rol := ScrollContainer.new()
	rol.size_flags_vertical = Control.SIZE_EXPAND_FILL
	rol.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	esq.add_child(rol)
	_lista = VBoxContainer.new()
	_lista.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rol.add_child(_lista)
	var botoes := HBoxContainer.new()
	esq.add_child(botoes)
	var tudo := Button.new()
	tudo.text = "Pegar tudo (F)"
	tudo.pressed.connect(pegar_tudo)
	botoes.add_child(tudo)
	if not grupo().is_empty():
		var div := Button.new()
		div.text = "Dividir com o grupo"
		div.tooltip_text = "O ouro é dividido por igual; cada companheiro escolhe o que serve para ele"
		div.pressed.connect(dividir_com_grupo)
		botoes.add_child(div)
	var deixar := Button.new()
	deixar.text = "Deixar (Esc)"
	deixar.pressed.connect(fechar)
	botoes.add_child(deixar)
	_info = RichTextLabel.new()
	_info.bbcode_enabled = true
	_info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_info.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_info.add_theme_font_size_override("normal_font_size", 15)
	h.add_child(_info)
	_atualizar()


func _unhandled_key_input(e: InputEvent) -> void:
	if e is InputEventKey and e.pressed and not e.echo and (e as InputEventKey).keycode == KEY_F:
		pegar_tudo()
		get_viewport().set_input_as_handled()


func _atualizar() -> void:
	if bolsa == null or not is_instance_valid(bolsa) or bolsa.vazio():
		fechar()
		return
	for c: Node in _lista.get_children():
		c.queue_free()
	var ouro := int(bolsa.conteudo.get("ouro", 0))
	if ouro > 0:
		var b := Button.new()
		b.text = "  %d de ouro" % ouro
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.add_theme_color_override("font_color", Config.DOURADO)
		b.pressed.connect(func() -> void:
			bolsa.pegar_ouro(jogador)
			_atualizar())
		_lista.add_child(b)
	var itens: Array = bolsa.conteudo.get("itens", [])
	for i in itens.size():
		var e: Dictionary = itens[i]
		var d := Inventario.item(str(e["id"]))
		var linha := HBoxContainer.new()
		var nome := Button.new()
		nome.text = "  %s%s" % [d.get("nome", e["id"]), ("  ×%d" % int(e["qtd"])) if int(e.get("qtd", 1)) > 1 else ""]
		nome.alignment = HORIZONTAL_ALIGNMENT_LEFT
		nome.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		nome.toggle_mode = true
		nome.button_pressed = i == _sel
		nome.add_theme_color_override("font_color", Raridade.cor(d).lightened(0.1))
		nome.add_theme_color_override("font_pressed_color", Raridade.cor(d).lightened(0.3))
		var idx := i
		nome.pressed.connect(func() -> void:
			_sel = idx
			_atualizar())
		linha.add_child(nome)
		var pg := Button.new()
		pg.text = "Pegar"
		pg.pressed.connect(func() -> void:
			var erro := bolsa.pegar_um(jogador, idx)
			_sel = -1
			_atualizar()
			if erro != "" and is_instance_valid(_info):
				_info.text += "\n[color=#e08a7a]%s[/color]" % erro)
		linha.add_child(pg)
		_lista.add_child(linha)
	_mostrar()


## Detalhe da coisa escolhida: raridade, o que faz e a comparação.
func _mostrar() -> void:
	var itens: Array = bolsa.conteudo.get("itens", [])
	if _sel < 0 or _sel >= itens.size():
		_info.text = "[color=#9a9488]Escolha uma coisa para ver o que é.\nF pega tudo; Esc deixa o resto aqui.[/color]\n\n[color=#9a9488]Espaço livre: %d de %d[/color]" % [Inventario.capacidade(jogador.ficha) - Inventario.lista(jogador.ficha).size(), Inventario.capacidade(jogador.ficha)]
		return
	_info.text = "\n".join(descrever(jogador, itens[_sel]))


static func descrever(quem: Pessoa, e: Dictionary) -> Array:
	var d := Inventario.item(str(e["id"]))
	var r := Raridade.de(d)
	var linhas: Array = ["[b][color=#%s]%s[/color][/b]" % [Raridade.cor(d).to_html(false), d.get("nome", e["id"])],
		"[color=#%s]%s[/color] · %s" % [Raridade.cor(d).to_html(false), r["nome"], d.get("tipo", "")]]
	if bool(d.get("unico", false)):
		linhas.append("[color=#ff8a6a]Única no mundo[/color]")
	if str(d.get("descricao", "")) != "":
		linhas.append(str(d["descricao"]))
	if d.has("ataque"):
		var at: Dictionary = d["ataque"]
		linhas.append("Golpe: dano %d, alcance %.1f m, %s" % [int(at.get("dano", 0)), float(at.get("alcance", 1.0)), at.get("tipo", "")])
	for k: String in (d.get("atributos", {}) as Dictionary):
		linhas.append("%s %s" % [Equipamento._sinal(float(d["atributos"][k])), Atributos.NOMES.get(k, k)])
	linhas.append_array(Equipamento.descrever(d, e))
	if d.has("consumivel"):
		linhas.append("Ao usar: " + ", ".join((d["consumivel"] as Dictionary).keys().map(func(k: String) -> String: return "%s %s" % [k, str(d["consumivel"][k])])))
	linhas.append("[color=#9a9488]Vale %d de ouro · pesa %.1f[/color]" % [int(d.get("valor", 0)), float(d.get("peso", 0))])
	if d.has("slot") and str(d["slot"]) != "sela" and not bool(d.get("cosmetico", false)) and quem:
		var slot := Equipamento.slot_para(quem.ficha, d)
		var no_lugar := str((quem.ficha.get("equip", {}) as Dictionary).get(slot, ""))
		linhas.append("[b]Comparando%s:[/b]" % ((" com %s" % Inventario.item(no_lugar).get("nome", no_lugar)) if no_lugar != "" else " (lugar vazio)"))
		var est := {}
		for k2: String in Inventario.CAMPOS_PECA:
			if e.has(k2):
				est[k2] = e[k2]
		for c: Dictionary in Equipamento.comparar(quem, str(e["id"]), est, slot):
			linhas.append("  [color=%s]%s[/color]" % ["#9ee07a" if bool(c["bom"]) else "#e08a7a", c["texto"]])
	return linhas


func pegar_tudo() -> void:
	if bolsa and is_instance_valid(bolsa):
		var txt := bolsa.pegar(jogador)
		if not bolsa.vazio() and is_instance_valid(_info):
			_atualizar()
			_info.text = "[color=#e08a7a]%s[/color]" % txt
			return
	fechar()


## Companheiros do jogador perto (o grupo).
func grupo() -> Array:
	if jogador == null:
		return []
	return Saque.grupo(jogador)


func dividir_com_grupo() -> void:
	Saque.dividir(jogador, bolsa)
	_sel = -1
	_atualizar()
