class_name EditorLojas
extends HSplitContainer
## Lojas e serviços (I-17, I-19), dentro do editor de itens. Um modo só:
## lista à esquerda, ficha à direita. Loja: nome, profissões que usam esse
## modelo (ou escolhido na ficha da pessoa), horário, caixa, estoque (item e
## quantidade), o que compra do jogador, quanto paga na revenda e os serviços.
## Serviço: nome, descrição, preço, o que faz, quem presta e o detalhe da
## ação (bicho vendido, minutos de treino, dias de escolta).
## Criar uma loja nova: "+ Nova", escolher itens e quantidades — pronto.

const ACOES := [["descansar", "Descansar até de manhã"], ["curar", "Curar"], ["treinar", "Treinar"], ["ensinar", "Ensinar uma função"],
	["contratar", "Contratar como escolta"], ["viajar", "Viajar"], ["treinar_bicho", "Treinar o bicho"], ["dar_bicho", "Vender um bicho"]]

var tipo := "lojas"
var atual := ""
var _lista: VBoxContainer
var _dir: VBoxContainer


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var esq := VBoxContainer.new()
	esq.custom_minimum_size = Vector2(240, 0)
	add_child(esq)
	var nova := Button.new()
	nova.text = "+ Nova loja" if tipo == "lojas" else "+ Novo serviço"
	nova.pressed.connect(_novo)
	esq.add_child(nova)
	var rol := ScrollContainer.new()
	rol.size_flags_vertical = Control.SIZE_EXPAND_FILL
	esq.add_child(rol)
	_lista = VBoxContainer.new()
	_lista.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rol.add_child(_lista)
	var rol2 := ScrollContainer.new()
	rol2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rol2.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(rol2)
	_dir = VBoxContainer.new()
	_dir.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rol2.add_child(_dir)
	if atual == "" and not Registro.todos(tipo).is_empty():
		atual = str(Registro.todos(tipo)[0]["id"])
	_montar()


func _montar() -> void:
	for c: Node in _lista.get_children():
		c.queue_free()
	for d: Dictionary in Registro.todos(tipo):
		var b := Button.new()
		b.text = str(d.get("nome", d["id"]))
		b.toggle_mode = true
		b.button_pressed = str(d["id"]) == atual
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		var id := str(d["id"])
		b.pressed.connect(func() -> void:
			atual = id
			_montar())
		_lista.add_child(b)
	for c2: Node in _dir.get_children():
		c2.queue_free()
	var d2 := Registro.obter(tipo, atual)
	if d2.is_empty():
		return
	if tipo == "lojas":
		_ficha_loja(d2)
	else:
		_ficha_servico(d2)


func _def() -> Dictionary:
	return Registro.obter(tipo, atual)


func mudar(k: String, v: Variant) -> void:
	var antes := _def().duplicate(true)
	var depois := antes.duplicate(true)
	if v == null:
		depois.erase(k)
	else:
		depois[k] = v
	Comandos.executar("Editar " + tipo, func() -> void: Registro.registrar(tipo, depois, true), func() -> void: Registro.registrar(tipo, antes, true))


func _novo() -> void:
	var d := {"id": Registro.novo_id(tipo, "nova loja" if tipo == "lojas" else "novo servico"), "nome": "Nova loja" if tipo == "lojas" else "Novo serviço"}
	if tipo == "lojas":
		d.merge({"profissoes": [], "estoque": [], "caixa": 100, "horario": [7, 19], "compra": [], "revenda": 0.45, "servicos": []})
	else:
		d.merge({"preco": 10, "acao": "curar", "prestadores": [], "descricao": ""})
	Comandos.executar("Novo", func() -> void: Registro.registrar(tipo, d, true), func() -> void: Registro.remover(tipo, str(d["id"])))
	atual = str(d["id"])
	_montar()


# ------------------------------------------------------------ campos

func _rot(t: String) -> void:
	var l := Label.new()
	l.text = t
	l.add_theme_color_override("font_color", Config.DOURADO)
	_dir.add_child(l)


func _texto(k: String, titulo: String) -> void:
	_rot(titulo)
	var le := LineEdit.new()
	le.text = str(_def().get(k, ""))
	le.text_submitted.connect(func(t: String) -> void:
		mudar(k, t)
		_montar())
	le.focus_exited.connect(func() -> void:
		if le.text != str(_def().get(k, "")):
			mudar(k, le.text))
	_dir.add_child(le)


func _num(k: String, titulo: String, padrao: float, mn: float, mx: float, passo: float, idx := -1) -> void:
	var h := HBoxContainer.new()
	var l := Label.new()
	l.text = titulo
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(l)
	var s := SpinBox.new()
	s.min_value = mn
	s.max_value = mx
	s.step = passo
	var v: Variant = _def().get(k, padrao)
	s.value = float((v as Array)[idx]) if idx >= 0 and v is Array else float(v)
	s.custom_minimum_size = Vector2(110, 0)
	s.value_changed.connect(func(x: float) -> void:
		if idx >= 0:
			var a: Array = (_def().get(k, [0, 0]) as Array).duplicate()
			a[idx] = x
			mudar(k, a)
		else:
			mudar(k, x))
	h.add_child(s)
	_dir.add_child(h)


func _marcas(k: String, titulo: String, itens: Array) -> void:
	_rot(titulo)
	var fl := HFlowContainer.new()
	var sel: Array = _def().get(k, [])
	for it: Array in itens:
		var c := CheckBox.new()
		c.text = str(it[1])
		c.button_pressed = sel.has(str(it[0]))
		var id := str(it[0])
		c.toggled.connect(func(on: bool) -> void:
			var a: Array = (_def().get(k, []) as Array).duplicate()
			if on and not a.has(id):
				a.append(id)
			elif not on:
				a.erase(id)
			mudar(k, a))
		fl.add_child(c)
	_dir.add_child(fl)


func _profs() -> Array:
	return Registro.todos("profissoes").map(func(p: Dictionary) -> Array: return [str(p["id"]), str(p.get("nome", p["id"]))])


func _itens() -> Array:
	return Registro.todos("itens").map(func(d: Dictionary) -> Array: return [str(d["id"]), str(d.get("nome", d["id"]))])


# ------------------------------------------------------------ fichas

func _ficha_loja(d: Dictionary) -> void:
	_texto("nome", "Nome")
	_marcas("profissoes", "Quem tem esta profissão vende assim (ou escolha a loja na ficha da pessoa)", _profs())
	_rot("Horário")
	_num("horario", "Abre (hora)", 7, 0, 24, 1, 0)
	_num("horario", "Fecha (hora)", 19, 0, 24, 1, 1)
	_num("caixa", "Ouro mínimo no caixa (repõe todo dia)", 100, 0, 100000, 10)
	_rot("Estoque (repõe uma vez por dia; item raro ou lendário não volta)")
	var est: Array = d.get("estoque", [])
	for i in est.size():
		var h := HBoxContainer.new()
		var op := OptionButton.new()
		var sel := 0
		for it: Array in _itens():
			op.add_item(str(it[1]))
			op.set_item_metadata(op.item_count - 1, str(it[0]))
			if str(it[0]) == str(est[i][0]):
				sel = op.item_count - 1
		op.select(sel)
		op.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var idx := i
		op.item_selected.connect(func(j: int) -> void:
			var e2: Array = (_def().get("estoque", []) as Array).duplicate(true)
			e2[idx][0] = str(op.get_item_metadata(j))
			mudar("estoque", e2))
		h.add_child(op)
		var q := SpinBox.new()
		q.min_value = 1
		q.max_value = 999
		q.value = int(est[i][1])
		q.value_changed.connect(func(x: float) -> void:
			var e3: Array = (_def().get("estoque", []) as Array).duplicate(true)
			e3[idx][1] = int(x)
			mudar("estoque", e3))
		h.add_child(q)
		var preco := Label.new()
		preco.text = "%d ouro" % int(Inventario.item(str(est[i][0])).get("valor", 0))
		preco.custom_minimum_size = Vector2(70, 0)
		h.add_child(preco)
		var x := Button.new()
		x.text = "✕"
		x.pressed.connect(func() -> void:
			var e4: Array = (_def().get("estoque", []) as Array).duplicate(true)
			e4.remove_at(idx)
			mudar("estoque", e4)
			_montar())
		h.add_child(x)
		_dir.add_child(h)
	var mais := Button.new()
	mais.text = "+ Item no estoque"
	mais.pressed.connect(func() -> void:
		var e5: Array = (_def().get("estoque", []) as Array).duplicate(true)
		e5.append(["pao_rustico", 1])
		mudar("estoque", e5)
		_montar())
	_dir.add_child(mais)
	_marcas("compra", "Compra do jogador (nada marcado = compra de tudo)", EditorItens.TIPOS.map(func(t: String) -> Array: return [t, t]))
	_num("revenda", "Paga na revenda (parte do preço)", 0.45, 0.0, 1.0, 0.05)
	_marcas("servicos", "Serviços", Registro.todos("servicos").map(func(s: Dictionary) -> Array: return [str(s["id"]), str(s.get("nome", s["id"]))]))


func _ficha_servico(d: Dictionary) -> void:
	_texto("nome", "Nome")
	_texto("descricao", "Descrição")
	_num("preco", "Preço (ouro)", 10, 0, 100000, 1)
	_rot("O que faz")
	var op := OptionButton.new()
	var sel := 0
	for i in ACOES.size():
		op.add_item(str(ACOES[i][1]))
		if str(ACOES[i][0]) == str(d.get("acao", "")):
			sel = i
	op.select(sel)
	op.item_selected.connect(func(i: int) -> void:
		mudar("acao", str(ACOES[i][0]))
		_montar())
	_dir.add_child(op)
	match str(d.get("acao", "")):
		"treinar":
			_num("minutos", "Minutos de treino", 60, 5, 600, 5)
		"contratar":
			_num("dias", "Dias de escolta", 1, 1, 60, 1)
		"dar_bicho":
			_rot("Bicho")
			var ob := OptionButton.new()
			var s2 := 0
			for e: Dictionary in Registro.todos("especies"):
				if not bool(e.get("bicho", false)):
					continue
				ob.add_item(str(e.get("nome", e["id"])))
				ob.set_item_metadata(ob.item_count - 1, str(e["id"]))
				if str(e["id"]) == str(d.get("especie", "")):
					s2 = ob.item_count - 1
			ob.select(s2)
			ob.item_selected.connect(func(i: int) -> void: mudar("especie", str(ob.get_item_metadata(i))))
			_dir.add_child(ob)
	_marcas("prestadores", "Quem presta (pela profissão; lojas também podem ter o serviço)", _profs())
