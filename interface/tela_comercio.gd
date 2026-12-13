class_name TelaComercio
extends TelaJogo
## Comércio com um NPC, numa tela só: o que ele vende (comprar), o que você
## tem (vender, só o que a loja aceita) e os serviços dele. O ouro é de verdade
## dos dois lados; o preço sai da Economia (base × regional × oferta ×
## reputação) e aparece antes de confirmar. Fora do horário, a loja fecha
## (serviços continuam).

var jogador: Pessoa
var npc: Pessoa
var _esq: VBoxContainer
var _dir: VBoxContainer
var _serv: VBoxContainer
var _info: Label
var _msg: Label
var _opcao := {}            # serviço -> opção escolhida (destino, magia)


func _init() -> void:
	super()
	titulo = "Comércio"
	margem = Vector2(90, 50)


func montar() -> void:
	var m := Loja.modelo(npc.ficha)
	titulo = "%s — %s" % [m.get("nome", "Serviços"), npc.ficha.get("nome", "")]
	Loja.preparar(npc)
	var v := VBoxContainer.new()
	v.set_anchors_preset(Control.PRESET_FULL_RECT)
	conteudo.add_child(v)
	_info = Label.new()
	_info.add_theme_color_override("font_color", Config.DOURADO)
	v.add_child(_info)
	_msg = Label.new()
	_msg.add_theme_color_override("font_color", Color("f0dfb0"))
	v.add_child(_msg)
	var h := HBoxContainer.new()
	h.size_flags_vertical = Control.SIZE_EXPAND_FILL
	h.add_theme_constant_override("separation", 20)
	v.add_child(h)
	var colunas := [["Ele vende", "esq"], ["Você vende", "dir"], ["Serviços", "serv"]]
	for c: Array in colunas:
		var col := VBoxContainer.new()
		col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		col.add_child(Config.titulo(str(c[0]), 18))
		var rol := ScrollContainer.new()
		rol.size_flags_vertical = Control.SIZE_EXPAND_FILL
		rol.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		col.add_child(rol)
		var lista := VBoxContainer.new()
		lista.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		rol.add_child(lista)
		h.add_child(col)
		match str(c[1]):
			"esq": _esq = lista
			"dir": _dir = lista
			"serv": _serv = lista
	_atualizar()


func _atualizar() -> void:
	var reino_l := _reino()
	_info.text = "Você: %s   ·   %s: %d %s" % [Moedas.resumo(jogador.ficha), npc.ficha.get("nome", ""), Inventario.ouro(npc.ficha), Moedas.nome_ouro(reino_l)]
	for lista: VBoxContainer in [_esq, _dir, _serv]:
		for c: Node in lista.get_children():
			c.queue_free()
	var jid := Relacoes._id_de(jogador)
	var onde := npc.global_position
	var vende := Loja.vende(npc.ficha)
	if vende and not Loja.aberta(npc.ficha):
		_nota(_esq, "Fechado. Abre %s." % Loja.texto_horario(npc.ficha))
		_nota(_dir, "")
	elif vende:
		for e: Dictionary in _juntar(npc.ficha):
			var id := str(e["id"])
			var p := Inventario.preco(id, npc.ficha, jid, false, jogador.ficha, onde)
			_linha(_esq, id, int(e["qtd"]), p, "Comprar", func() -> void:
				var p_agora := Inventario.preco(id, npc.ficha, jid, false, jogador.ficha, onde)
				if Inventario.quantos(npc.ficha, id) <= 0:
					_msg.text = "Acabou."
				elif Inventario.dar(jogador.ficha, id, 1) > 0:
					_msg.text = "Não cabe mais nada."
				else:
					var erro := Moedas.pagar(jogador.ficha, npc.ficha, p_agora, reino_l)
					if erro != "":
						Inventario.tirar(jogador.ficha, id, 1)
						_msg.text = erro
					else:
						Inventario.tirar(npc.ficha, id, 1)
						Relacoes.mudar_afinidade(npc, jogador, 0.5)
						_msg.text = "Comprou %s por %s." % [Inventario.item(id).get("nome", id), Moedas.texto(p_agora, reino_l)]
				_atualizar())
		for e2: Dictionary in _juntar(jogador.ficha):
			var id2 := str(e2["id"])
			if not Loja.compra(npc.ficha, id2):
				continue
			var p2 := Inventario.preco(id2, npc.ficha, jid, true, jogador.ficha, onde)
			_linha(_dir, id2, int(e2["qtd"]), p2, "Vender", func() -> void:
				if Inventario.ouro(npc.ficha) < p2:
					_msg.text = "%s não tem dinheiro para isso." % npc.ficha.get("nome", "")
				else:
					Inventario.tirar(jogador.ficha, id2, 1)
					Inventario.dar(npc.ficha, id2, 1)
					Moedas.receber(jogador.ficha, npc.ficha, p2, reino_l)
					_msg.text = "Vendeu %s por %s." % [Inventario.item(id2).get("nome", id2), Moedas.texto(p2, reino_l)]
				_atualizar())
		if _dir.get_child_count() == 0:
			_nota(_dir, "Ele não compra nada do que você tem.")
	else:
		_nota(_esq, "Não vende nada.")
		_nota(_dir, "")
	# serviços
	var ss := Economia.servicos_de(npc.ficha)
	if ss.is_empty():
		_nota(_serv, "Nenhum.")
	for sid: String in ss:
		var s := Registro.obter("servicos", sid)
		var av := Economia.avaliar(sid, npc, jogador, str(_opcao.get(sid, "")))
		var caixa := VBoxContainer.new()
		var hb := HBoxContainer.new()
		var l := Label.new()
		l.text = str(s.get("nome", sid))
		l.tooltip_text = str(s.get("descricao", ""))
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		hb.add_child(l)
		var pr := Label.new()
		pr.custom_minimum_size = Vector2(80, 0)
		hb.add_child(pr)
		var b := Button.new()
		b.text = "Contratar"
		hb.add_child(b)
		caixa.add_child(hb)
		if bool(av.get("pode", false)):
			pr.text = Moedas.texto(Economia.preco_servico(sid, npc.ficha, jid, jogador.ficha, float(av.get("extra", 0.0)), onde), reino_l)
		else:
			pr.text = "—"
			b.disabled = true
			var lm := Label.new()
			lm.text = str(av.get("motivo", ""))
			lm.modulate = Color(1, 1, 1, 0.6)
			lm.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			caixa.add_child(lm)
		# escolhas: destino da viagem, qual função aprender
		var acao := str(s.get("acao", ""))
		if acao == "viajar":
			var op := OptionButton.new()
			op.add_item("— destino —")
			op.set_item_metadata(0, "")
			for reg: Dictionary in Economia.destinos(jogador):
				op.add_item(str(reg.get("nome", reg["id"])))
				op.set_item_metadata(op.item_count - 1, str(reg["id"]))
				if str(reg["id"]) == str(_opcao.get(sid, "")):
					op.select(op.item_count - 1)
			var sid2 := sid
			op.item_selected.connect(func(i: int) -> void:
				_opcao[sid2] = str(op.get_item_metadata(i))
				_atualizar())
			caixa.add_child(op)
		elif acao == "trocar_moedas" and bool(av.get("pode", false)):
			var op3 := OptionButton.new()
			for par: Array in [["comprar", "Comprar 10 %s com ouro"], ["vender", "Trocar todas as %s por ouro"]]:
				op3.add_item(str(par[1]) % str(av.get("nome", "moedas")).to_lower())
				op3.set_item_metadata(op3.item_count - 1, str(par[0]))
				if str(par[0]) == str(_opcao.get(sid, "comprar")):
					op3.select(op3.item_count - 1)
			var sid5 := sid
			op3.item_selected.connect(func(i: int) -> void:
				_opcao[sid5] = str(op3.get_item_metadata(i))
				_atualizar())
			caixa.add_child(op3)
		elif acao == "ensinar" and (av.get("opcoes", []) as Array).size() > 1:
			var op2 := OptionButton.new()
			for mid: String in av["opcoes"]:
				op2.add_item(str(Registro.obter("magias", mid).get("nome", mid)))
				op2.set_item_metadata(op2.item_count - 1, mid)
				if mid == str(av.get("alvo", "")):
					op2.select(op2.item_count - 1)
			var sid3 := sid
			op2.item_selected.connect(func(i: int) -> void:
				_opcao[sid3] = str(op2.get_item_metadata(i))
				_atualizar())
			caixa.add_child(op2)
		var sid4 := sid
		b.pressed.connect(func() -> void:
			_msg.text = Economia.contratar_servico(sid4, npc, jogador, str(_opcao.get(sid4, "")))
			_atualizar())
		_serv.add_child(caixa)


## Uma linha por item (pilhas iguais juntas), na ordem em que aparecem.
func _juntar(f: Dictionary) -> Array:
	var ordem: Array = []
	var q := {}
	for e: Dictionary in Inventario.lista(f):
		var id := str(e["id"])
		if not q.has(id):
			ordem.append(id)
			q[id] = 0
		q[id] = int(q[id]) + int(e.get("qtd", 1))
	return ordem.map(func(id: String) -> Dictionary: return {"id": id, "qtd": q[id]})


func _nota(onde: VBoxContainer, t: String) -> void:
	var l := Label.new()
	l.text = t
	l.modulate = Color(1, 1, 1, 0.65)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	onde.add_child(l)


func _linha(onde: VBoxContainer, id: String, qtd: int, preco: int, verbo: String, f: Callable) -> void:
	var d := Inventario.item(id)
	var hb := HBoxContainer.new()
	var l := Label.new()
	l.text = "%s ×%d" % [d.get("nome", id), qtd]
	l.tooltip_text = str(d.get("descricao", ""))
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.clip_text = true
	l.add_theme_color_override("font_color", Color.html(str(d.get("cor", "cccccc"))).lightened(0.4))
	hb.add_child(l)
	var pr := Label.new()
	pr.text = Moedas.texto(preco, _reino())
	pr.custom_minimum_size = Vector2(80, 0)
	hb.add_child(pr)
	var b := Button.new()
	b.text = verbo
	b.pressed.connect(f)
	hb.add_child(b)
	onde.add_child(hb)


## O reino de quem vende (a moeda e o nome dela vêm dele).
func _reino() -> String:
	var r := str(npc.ficha.get("reino", ""))
	if Sociedade.atual:
		var aqui := Sociedade.atual.reino_em(npc.global_position)
		if aqui != "":
			r = aqui
	return r
