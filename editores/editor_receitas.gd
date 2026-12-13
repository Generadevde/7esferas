class_name EditorReceitas
extends HSplitContainer
## Receitas (ITENS 06), dentro do editor de itens. Um modo só: lista à
## esquerda, a receita à direita: nome, estação, tipo (fabricar, refinar,
## cozinhar, desmontar), minutos, como se aprende (já sabe, livro, NPC,
## evento, experimentando), dificuldade (chance de dar errado), entradas
## (item ou "qualquer item que…"), saídas (com chance = subproduto),
## ferramentas (não gastam), requisitos (nível, ofício) e alternativas.

const ESTACOES := [["fabricar", "Forja"], ["trabalhar", "Bancada"], ["cozinhar", "Cozinha"]]
const TIPOS := [["", "Fabricar"], ["refinar", "Refinar"], ["cozinhar", "Cozinhar"], ["desmontar", "Desmontar"]]
const APRENDER := [["", "Todo mundo já sabe"], ["livro", "Por livro"], ["npc", "Com um mestre (NPC)"], ["evento", "Por acontecimento"], ["experimentar", "Experimentando"]]

var atual := ""
var _lista: VBoxContainer
var _dir: VBoxContainer


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var esq := VBoxContainer.new()
	esq.custom_minimum_size = Vector2(240, 0)
	add_child(esq)
	var nova := Button.new()
	nova.text = "+ Nova receita"
	nova.pressed.connect(func() -> void:
		var id := Registro.novo_id("receitas", "receita nova")
		var ids := Registro.todos("itens")
		var d := {"id": id, "nome": "Receita nova", "estacao": "trabalhar", "minutos": 30, "entradas": [{"id": str(ids[0]["id"]), "qtd": 1}], "saida": {"id": str(ids[0]["id"]), "qtd": 1}}
		Comandos.executar("Nova receita", func() -> void: Registro.registrar("receitas", d, true), func() -> void: Registro.remover("receitas", id))
		atual = id
		montar())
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
	if atual == "" and not Registro.todos("receitas").is_empty():
		atual = str(Registro.todos("receitas")[0]["id"])
	montar()


func montar() -> void:
	for c: Node in _lista.get_children():
		c.queue_free()
	for d: Dictionary in Registro.todos("receitas"):
		var b := Button.new()
		b.text = str(d.get("nome", d["id"]))
		b.toggle_mode = true
		b.button_pressed = str(d["id"]) == atual
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		var id := str(d["id"])
		b.pressed.connect(func() -> void:
			atual = id
			montar())
		_lista.add_child(b)
	for c2: Node in _dir.get_children():
		c2.queue_free()
	if Registro.existe("receitas", atual):
		_ficha(Registro.obter("receitas", atual))


func mudar(desc: String, f: Callable) -> void:
	var antes := Registro.obter("receitas", atual).duplicate(true)
	var depois := antes.duplicate(true)
	f.call(depois)
	Comandos.executar(desc, func() -> void: Registro.registrar("receitas", depois, true), func() -> void: Registro.registrar("receitas", antes, true))
	montar()


func _ficha(r: Dictionary) -> void:
	var g := GridContainer.new()
	g.columns = 2
	_dir.add_child(g)
	_texto(g, "Nome", str(r.get("nome", "")), func(s: String) -> void: mudar("Nome", func(d: Dictionary) -> void: d["nome"] = s))
	_opcao(g, "Estação", ESTACOES, str(r.get("estacao", "")), func(v: String) -> void: mudar("Estação", func(d: Dictionary) -> void: d["estacao"] = v))
	_opcao(g, "Tipo", TIPOS, str(r.get("tipo", "")), func(v: String) -> void: mudar("Tipo", func(d: Dictionary) -> void: d["tipo"] = v))
	_opcao(g, "Como se aprende", APRENDER, str(r.get("aprender", "")), func(v: String) -> void: mudar("Aprender", func(d: Dictionary) -> void: d["aprender"] = v))
	_num(g, "Minutos do mundo", float(r.get("minutos", 30)), 1, 2000, 1, func(v: float) -> void: mudar("Minutos", func(d: Dictionary) -> void: d["minutos"] = v))
	_num(g, "Dificuldade (0 = nunca erra)", float(r.get("dificuldade", 0.0)), 0, 1, 0.05, func(v: float) -> void: mudar("Dificuldade", func(d: Dictionary) -> void: d["dificuldade"] = v))
	_num(g, "Nível pedido", float((r.get("requisitos", {}) as Dictionary).get("nivel", 0)), 0, 100, 1, func(v: float) -> void:
		mudar("Nível", func(d: Dictionary) -> void:
			var q: Dictionary = d.get("requisitos", {})
			q["nivel"] = int(v)
			d["requisitos"] = q))
	var profs: Array = [["", "qualquer um"]] + Registro.todos("profissoes").map(func(p: Dictionary) -> Array: return [str(p["id"]), str(p.get("nome", p["id"]))])
	_opcao(g, "Só um ofício faz", profs, str((r.get("requisitos", {}) as Dictionary).get("profissao", "")), func(v: String) -> void:
		mudar("Ofício", func(d: Dictionary) -> void:
			var q: Dictionary = d.get("requisitos", {})
			if v == "":
				q.erase("profissao")
			else:
				q["profissao"] = v
			d["requisitos"] = q))
	_dir.add_child(Config.titulo("Entra (gasta)", 15))
	_itens(r, "entradas")
	_dir.add_child(Config.titulo("Sai (chance < 1 = subproduto)", 15))
	var saidas: Array = Craft.saidas(r)
	for i in saidas.size():
		_linha_saida(i, saidas[i])
	var mais := Button.new()
	mais.text = "+ Saída"
	mais.pressed.connect(func() -> void:
		mudar("Saída", func(d: Dictionary) -> void:
			var l: Array = d.get("saidas", [])
			l.append({"id": str(Registro.todos("itens")[0]["id"]), "qtd": 1, "chance": 0.25})
			d["saidas"] = l))
	_dir.add_child(mais)
	_dir.add_child(Config.titulo("Ferramentas (precisa ter, não gasta)", 15))
	var fer := LineEdit.new()
	fer.text = ", ".join(PackedStringArray((r.get("ferramentas", []) as Array).map(func(x: Variant) -> String: return str(x))))
	fer.placeholder_text = "ids dos itens, separados por vírgula (ex.: machado, picareta)"
	fer.text_submitted.connect(func(s: String) -> void:
		mudar("Ferramentas", func(d: Dictionary) -> void:
			var l: Array = []
			for x in s.split(",", false):
				if Registro.existe("itens", x.strip_edges()):
					l.append(x.strip_edges())
			d["ferramentas"] = l))
	_dir.add_child(fer)
	var prev := Label.new()
	prev.text = "Desmontar: " + ("dá " + ", ".join((Craft.saidas(Craft.desmontar(str((r.get("saida", {}) as Dictionary).get("id", "")))) as Array).map(func(s: Dictionary) -> String: return "%d× %s" % [int(s.get("qtd", 1)), Inventario.item(str(s["id"])).get("nome", "")])) if not Craft.desmontar(str((r.get("saida", {}) as Dictionary).get("id", ""))).is_empty() else "não volta nada")
	prev.add_theme_color_override("font_color", Config.DOURADO)
	_dir.add_child(prev)


func _itens(r: Dictionary, chave: String) -> void:
	var l: Array = r.get(chave, [])
	var ids: Array = Registro.todos("itens").map(func(d: Dictionary) -> String: return str(d["id"]))
	for i in l.size():
		var e: Dictionary = l[i]
		var h := HBoxContainer.new()
		if e.has("id"):
			var o := OptionButton.new()
			for k in ids.size():
				o.add_item(str(Inventario.item(ids[k]).get("nome", ids[k])))
				if ids[k] == str(e["id"]):
					o.select(k)
			o.item_selected.connect(func(k: int) -> void: mudar("Entrada", func(d: Dictionary) -> void: d[chave][i]["id"] = str(ids[k])))
			h.add_child(o)
		else:
			var fe := LineEdit.new()
			fe.text = EditorLoot._filtro_texto(e.get("de", {}))
			fe.custom_minimum_size = Vector2(260, 0)
			fe.text_submitted.connect(func(s: String) -> void: mudar("Filtro", func(d: Dictionary) -> void: d[chave][i]["de"] = EditorLoot._texto_filtro(s)))
			h.add_child(fe)
		var q := SpinBox.new()
		q.min_value = 1
		q.max_value = 999
		q.value = int(e.get("qtd", 1))
		q.value_changed.connect(func(v: float) -> void: mudar("Quantidade", func(d: Dictionary) -> void: d[chave][i]["qtd"] = int(v)))
		h.add_child(q)
		var x := Button.new()
		x.text = "✕"
		x.pressed.connect(func() -> void: mudar("Tirar entrada", func(d: Dictionary) -> void: (d[chave] as Array).remove_at(i)))
		h.add_child(x)
		_dir.add_child(h)
	var h2 := HBoxContainer.new()
	var b1 := Button.new()
	b1.text = "+ Item"
	b1.pressed.connect(func() -> void: mudar("Entrada", func(d: Dictionary) -> void: (d[chave] as Array).append({"id": str(ids[0]), "qtd": 1})))
	h2.add_child(b1)
	var b2 := Button.new()
	b2.text = "+ Qualquer item que…"
	b2.tooltip_text = "Ex.: material=madeira (qualquer madeira serve)"
	b2.pressed.connect(func() -> void: mudar("Entrada", func(d: Dictionary) -> void: (d[chave] as Array).append({"de": {"tipo": "recurso"}, "qtd": 1})))
	h2.add_child(b2)
	_dir.add_child(h2)


func _linha_saida(i: int, s: Dictionary) -> void:
	var ids: Array = Registro.todos("itens").map(func(d: Dictionary) -> String: return str(d["id"]))
	var h := HBoxContainer.new()
	var o := OptionButton.new()
	for k in ids.size():
		o.add_item(str(Inventario.item(ids[k]).get("nome", ids[k])))
		if ids[k] == str(s.get("id", "")):
			o.select(k)
	var setar := func(d: Dictionary, campo: String, v: Variant) -> void:
		if i == 0 and d.has("saida"):
			d["saida"][campo] = v
		else:
			d["saidas"][i - (1 if d.has("saida") else 0)][campo] = v
	o.item_selected.connect(func(k: int) -> void: mudar("Saída", func(d: Dictionary) -> void: setar.call(d, "id", str(ids[k]))))
	h.add_child(o)
	var q := SpinBox.new()
	q.min_value = 1
	q.max_value = 999
	q.value = int(s.get("qtd", 1))
	q.value_changed.connect(func(v: float) -> void: mudar("Quantidade", func(d: Dictionary) -> void: setar.call(d, "qtd", int(v))))
	h.add_child(q)
	var c := SpinBox.new()
	c.min_value = 0.01
	c.max_value = 1
	c.step = 0.01
	c.prefix = "chance"
	c.value = float(s.get("chance", 1.0))
	c.value_changed.connect(func(v: float) -> void: mudar("Chance", func(d: Dictionary) -> void: setar.call(d, "chance", v)))
	h.add_child(c)
	_dir.add_child(h)


func _rot(t: String) -> Label:
	var l := Label.new()
	l.text = t
	l.custom_minimum_size = Vector2(220, 0)
	return l


func _texto(g: Control, nome: String, v: String, f: Callable) -> void:
	g.add_child(_rot(nome))
	var e := LineEdit.new()
	e.text = v
	e.custom_minimum_size = Vector2(260, 0)
	e.text_submitted.connect(f)
	g.add_child(e)


func _num(g: Control, nome: String, v: float, mn: float, mx: float, passo: float, f: Callable) -> void:
	g.add_child(_rot(nome))
	var s := SpinBox.new()
	s.min_value = mn
	s.max_value = mx
	s.step = passo
	s.value = v
	s.value_changed.connect(f)
	g.add_child(s)


func _opcao(g: Control, nome: String, ops: Array, v: String, f: Callable) -> void:
	g.add_child(_rot(nome))
	var o := OptionButton.new()
	for k in ops.size():
		o.add_item(str(ops[k][1]))
		if str(ops[k][0]) == v:
			o.select(k)
	o.item_selected.connect(func(k: int) -> void: f.call(str(ops[k][0])))
	g.add_child(o)
