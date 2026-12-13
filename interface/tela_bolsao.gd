class_name TelaBolsao
extends TelaJogo
## O bolsão (peça Bolsão): o que está na bolsa à esquerda (guardar) e o que
## está no bolsão à direita (tirar).

var jogador: Pessoa
var _esq: VBoxContainer
var _dir: VBoxContainer
var _msg: Label


func _init() -> void:
	super()
	margem = Vector2(300, 140)


func montar() -> void:
	titulo = "Bolsão"
	var v := VBoxContainer.new()
	v.set_anchors_preset(Control.PRESET_FULL_RECT)
	conteudo.add_child(v)
	var h := HBoxContainer.new()
	h.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(h)
	for lado: int in 2:
		var col := VBoxContainer.new()
		col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		col.add_child(Config.titulo("Na bolsa" if lado == 0 else "No bolsão", 16))
		var rol := ScrollContainer.new()
		rol.size_flags_vertical = Control.SIZE_EXPAND_FILL
		col.add_child(rol)
		var lista := VBoxContainer.new()
		lista.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		rol.add_child(lista)
		if lado == 0:
			_esq = lista
		else:
			_dir = lista
		h.add_child(col)
	_msg = Label.new()
	_msg.add_theme_color_override("font_color", Color("e2c27a"))
	v.add_child(_msg)
	_atualizar()


func _atualizar() -> void:
	for l: VBoxContainer in [_esq, _dir]:
		for c: Node in l.get_children():
			c.queue_free()
	var f := jogador.ficha
	var vistos := {}
	for e: Dictionary in Inventario.lista(f):
		var id := str(e["id"])
		if vistos.has(id):
			continue
		vistos[id] = true
		_linha(_esq, id, Inventario.quantos(f, id), "Guardar", func() -> void:
			_msg.text = PecaBolsao.guardar(f, id, 1)
			_atualizar())
	for e2: Dictionary in f.get("bolsao", []):
		var id2 := str(e2["id"])
		_linha(_dir, id2, int(e2.get("qtd", 1)), "Tirar", func() -> void:
			_msg.text = PecaBolsao.tirar(f, id2, 1)
			_atualizar())
	var usados := (f.get("bolsao", []) as Array).size()
	if _msg.text == "":
		_msg.text = "%d de %d espaços usados." % [usados, int(f.get("bolsao_espacos", 0))]


func _linha(onde: VBoxContainer, id: String, qtd: int, verbo: String, acao: Callable) -> void:
	var hb := HBoxContainer.new()
	var l := Label.new()
	l.text = "%s ×%d" % [Inventario.item(id).get("nome", id), qtd]
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hb.add_child(l)
	var b := Button.new()
	b.text = verbo
	b.pressed.connect(acao)
	hb.add_child(b)
	onde.add_child(hb)
