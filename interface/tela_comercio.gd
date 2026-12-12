class_name TelaComercio
extends TelaJogo
## Comércio com um NPC: o estoque dele à esquerda (comprar), o seu à direita
## (vender). O ouro é de verdade dos dois lados; o preço melhora com a afinidade.

var jogador: Pessoa
var npc: Pessoa
var _esq: VBoxContainer
var _dir: VBoxContainer
var _info: Label


func _init() -> void:
	super()
	titulo = "Comércio"
	margem = Vector2(140, 60)


func montar() -> void:
	titulo = "Comércio — %s" % npc.ficha.get("nome", "")
	Loja.preparar(npc)
	var v := VBoxContainer.new()
	v.set_anchors_preset(Control.PRESET_FULL_RECT)
	conteudo.add_child(v)
	_info = Label.new()
	_info.add_theme_color_override("font_color", Config.DOURADO)
	v.add_child(_info)
	var h := HBoxContainer.new()
	h.size_flags_vertical = Control.SIZE_EXPAND_FILL
	h.add_theme_constant_override("separation", 20)
	v.add_child(h)
	for lado: int in 2:
		var col := VBoxContainer.new()
		col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		col.add_child(Config.titulo("Ele vende" if lado == 0 else "Você vende", 18))
		var rol := ScrollContainer.new()
		rol.size_flags_vertical = Control.SIZE_EXPAND_FILL
		col.add_child(rol)
		var lista := VBoxContainer.new()
		lista.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		rol.add_child(lista)
		h.add_child(col)
		if lado == 0:
			_esq = lista
		else:
			_dir = lista
	_atualizar()


func _atualizar() -> void:
	_info.text = "Seu ouro: %d   ·   Ouro de %s: %d" % [Inventario.ouro(jogador.ficha), npc.ficha.get("nome", ""), Inventario.ouro(npc.ficha)]
	for c: Node in _esq.get_children():
		c.queue_free()
	for c2: Node in _dir.get_children():
		c2.queue_free()
	var jid := Relacoes._id_de(jogador)
	for e: Dictionary in Inventario.lista(npc.ficha):
		var id := str(e["id"])
		var p := Inventario.preco(id, npc.ficha, jid, false)
		_linha(_esq, id, int(e["qtd"]), p, "Comprar", func() -> void:
			if Inventario.ouro(jogador.ficha) < p:
				_info.text = "Ouro não dá."
				return
			if Inventario.dar(jogador.ficha, id, 1) > 0:
				_info.text = "Não cabe mais nada."
				return
			Inventario.tirar(npc.ficha, id, 1)
			Inventario.mudar_ouro(jogador.ficha, -p)
			Inventario.mudar_ouro(npc.ficha, p)
			Relacoes.mudar_afinidade(npc, jogador, 0.5)
			_atualizar())
	for e2: Dictionary in Inventario.lista(jogador.ficha):
		var id2 := str(e2["id"])
		var p2 := Inventario.preco(id2, npc.ficha, jid, true)
		_linha(_dir, id2, int(e2["qtd"]), p2, "Vender", func() -> void:
			if Inventario.ouro(npc.ficha) < p2:
				_info.text = "%s não tem ouro para isso." % npc.ficha.get("nome", "")
				return
			Inventario.tirar(jogador.ficha, id2, 1)
			Inventario.dar(npc.ficha, id2, 1)
			Inventario.mudar_ouro(jogador.ficha, p2)
			Inventario.mudar_ouro(npc.ficha, -p2)
			_atualizar())


func _linha(onde: VBoxContainer, id: String, qtd: int, preco: int, verbo: String, f: Callable) -> void:
	var d := Inventario.item(id)
	var hb := HBoxContainer.new()
	var l := Label.new()
	l.text = "%s ×%d" % [d.get("nome", id), qtd]
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.add_theme_color_override("font_color", Color.html(str(d.get("cor", "cccccc"))).lightened(0.4))
	hb.add_child(l)
	var pr := Label.new()
	pr.text = "%d ouro" % preco
	pr.custom_minimum_size = Vector2(80, 0)
	hb.add_child(pr)
	var b := Button.new()
	b.text = verbo
	b.pressed.connect(f)
	hb.add_child(b)
	onde.add_child(hb)
