class_name EditorLoot
extends HSplitContainer
## Tabelas de loot (ITENS 06), dentro do editor de itens. Um modo só: lista
## à esquerda, a tabela à direita. Em cima: rolagens, ouro, sorte. Depois os
## garantidos e o sorteio: cada linha é um item, um filtro ("qualquer item
## raro"), outra tabela ou "nada", com peso (ou chance própria), quantidade
## (ou pesos de quantidade), grupo, limite, única e condição. Embaixo, a
## prévia: simula a tabela muitas vezes com uma semente (dá para mudar o
## lugar, a hora e o nível) e mostra a chance real de cada coisa. Simular não
## mexe no mundo.

var atual := ""
var _lista: VBoxContainer
var _dir: VBoxContainer
var _resultado: VBoxContainer
var semente := 12345
var vezes := 3000
var ctx_bioma := ""
var ctx_noite := false
var ctx_nivel := 1


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var esq := VBoxContainer.new()
	esq.custom_minimum_size = Vector2(220, 0)
	add_child(esq)
	var nova := Button.new()
	nova.text = "+ Nova tabela"
	nova.pressed.connect(_nova)
	esq.add_child(nova)
	var dup := Button.new()
	dup.text = "Duplicar"
	dup.pressed.connect(_duplicar)
	esq.add_child(dup)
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
	_dir.add_theme_constant_override("separation", 6)
	rol2.add_child(_dir)
	if atual == "" and not Registro.todos("loot").is_empty():
		atual = str(Registro.todos("loot")[0]["id"])
	montar()


func montar() -> void:
	for c: Node in _lista.get_children():
		c.queue_free()
	for d: Dictionary in Registro.todos("loot"):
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
	var t := tabela()
	if t.is_empty():
		return
	_ficha(t)


func tabela() -> Dictionary:
	return Registro.obter("loot", atual) if Registro.existe("loot", atual) else {}


## Muda a tabela (com desfazer) e refaz a tela.
func mudar(desc: String, f: Callable, refazer := true) -> void:
	var antes := tabela().duplicate(true)
	var depois := antes.duplicate(true)
	f.call(depois)
	Comandos.executar(desc, func() -> void: Registro.registrar("loot", depois, true), func() -> void: Registro.registrar("loot", antes, true))
	if refazer:
		montar()
	else:
		_simular()


func _nova() -> void:
	var id := Registro.novo_id("loot", "tabela nova")
	Comandos.executar("Nova tabela", func() -> void: Registro.registrar("loot", {"id": id, "nome": "Tabela nova", "rolagens": 1, "ouro": [0, 0], "itens": []}, true),
		func() -> void: Registro.remover("loot", id))
	atual = id
	montar()


func _duplicar() -> void:
	var t := tabela()
	if t.is_empty():
		return
	var d := t.duplicate(true)
	d["id"] = Registro.novo_id("loot", str(t.get("nome", "tabela")) + " cópia")
	d["nome"] = str(t.get("nome", "")) + " (cópia)"
	Comandos.executar("Duplicar tabela", func() -> void: Registro.registrar("loot", d, true), func() -> void: Registro.remover("loot", str(d["id"])))
	atual = str(d["id"])
	montar()


# ---------------------------------------------------------------- ficha

func _ficha(t: Dictionary) -> void:
	var cab := HBoxContainer.new()
	_dir.add_child(cab)
	var nome := LineEdit.new()
	nome.text = str(t.get("nome", ""))
	nome.custom_minimum_size = Vector2(260, 0)
	nome.text_submitted.connect(func(s: String) -> void: mudar("Nome", func(d: Dictionary) -> void: d["nome"] = s))
	cab.add_child(_rot("Nome"))
	cab.add_child(nome)
	var lin := HFlowContainer.new()
	_dir.add_child(lin)
	var rol: Variant = t.get("rolagens", 1)
	var r0 := int(rol[0]) if rol is Array else int(rol)
	var r1 := int(rol[1]) if rol is Array else int(rol)
	_num(lin, "Rolagens de", r0, 0, 20, 1, func(v: float) -> void: mudar("Rolagens", func(d: Dictionary) -> void: d["rolagens"] = [int(v), maxi(int(v), r1)] if int(v) != r1 else int(v)))
	_num(lin, "até", r1, 0, 20, 1, func(v: float) -> void: mudar("Rolagens", func(d: Dictionary) -> void: d["rolagens"] = [mini(r0, int(v)), int(v)] if r0 != int(v) else int(v)))
	var o: Array = t.get("ouro", [0, 0])
	_num(lin, "Ouro de", float(o[0]), 0, 100000, 1, func(v: float) -> void: mudar("Ouro", func(d: Dictionary) -> void: d["ouro"] = [int(v), maxi(int(v), int(o[1]))]))
	_num(lin, "até", float(o[1]), 0, 100000, 1, func(v: float) -> void: mudar("Ouro", func(d: Dictionary) -> void: d["ouro"] = [mini(int(o[0]), int(v)), int(v)]))
	_num(lin, "Chance do ouro", float(t.get("chance_ouro", 1.0)), 0, 1, 0.05, func(v: float) -> void: mudar("Chance do ouro", func(d: Dictionary) -> void: d["chance_ouro"] = v))
	_num(lin, "Sorte (puxa para o raro)", float(t.get("sorte", 0.0)), 0, 5, 0.1, func(v: float) -> void: mudar("Sorte", func(d: Dictionary) -> void: d["sorte"] = v))
	_num(lin, "Máximo de coisas (0 = sem)", float(t.get("max_itens", 0)), 0, 100, 1, func(v: float) -> void: mudar("Máximo", func(d: Dictionary) -> void: d["max_itens"] = int(v)))
	_dir.add_child(Config.titulo("Sempre vem", 16))
	for i in (t.get("garantidos", []) as Array).size():
		_linha("garantidos", i, t["garantidos"][i])
	_botao_mais("garantidos", "+ Garantido")
	_dir.add_child(Config.titulo("Sorteio", 16))
	var dica := Label.new()
	dica.text = "Cada rolagem sorteia uma entrada pelos pesos. Entrada com \"chance\" tenta sozinha em cada rolagem."
	dica.autowrap_mode = TextServer.AUTOWRAP_WORD
	dica.add_theme_color_override("font_color", Color(0.6, 0.6, 0.6))
	_dir.add_child(dica)
	for i2 in (t.get("itens", []) as Array).size():
		_linha("itens", i2, t["itens"][i2])
	_botao_mais("itens", "+ Entrada")
	_dir.add_child(Config.titulo("Prévia (simulação)", 16))
	var sim := HFlowContainer.new()
	_dir.add_child(sim)
	_num(sim, "Semente", semente, 0, 999999, 1, func(v: float) -> void:
		semente = int(v)
		_simular())
	_num(sim, "Vezes", vezes, 100, 50000, 100, func(v: float) -> void:
		vezes = int(v)
		_simular())
	var bi := OptionButton.new()
	bi.add_item("(qualquer lugar)")
	var biomas: Array = Registro.todos("biomas").map(func(b: Dictionary) -> String: return str(b["id"]))
	for b2: String in biomas:
		bi.add_item(str(Registro.obter("biomas", b2).get("nome", b2)))
		if b2 == ctx_bioma:
			bi.select(bi.item_count - 1)
	bi.item_selected.connect(func(k: int) -> void:
		ctx_bioma = "" if k == 0 else str(biomas[k - 1])
		_simular())
	sim.add_child(_rot("Lugar"))
	sim.add_child(bi)
	var nt := CheckBox.new()
	nt.text = "De noite"
	nt.button_pressed = ctx_noite
	nt.toggled.connect(func(v: bool) -> void:
		ctx_noite = v
		_simular())
	sim.add_child(nt)
	_num(sim, "Nível", ctx_nivel, 1, 100, 1, func(v: float) -> void:
		ctx_nivel = int(v)
		_simular())
	_resultado = VBoxContainer.new()
	_dir.add_child(_resultado)
	_simular()


func _rot(t: String) -> Label:
	var l := Label.new()
	l.text = t
	return l


func _num(pai: Control, nome: String, v: float, mn: float, mx: float, passo: float, f: Callable) -> SpinBox:
	var h := HBoxContainer.new()
	h.add_child(_rot(nome))
	var s := SpinBox.new()
	s.min_value = mn
	s.max_value = mx
	s.step = passo
	s.value = v
	s.custom_minimum_size = Vector2(90, 0)
	s.value_changed.connect(f)
	h.add_child(s)
	pai.add_child(h)
	return s


func _botao_mais(lista: String, texto: String) -> void:
	var b := Button.new()
	b.text = texto
	b.pressed.connect(func() -> void:
		mudar("Nova entrada", func(d: Dictionary) -> void:
			if not d.has(lista):
				d[lista] = []
			var ids := Registro.todos("itens")
			var nova := {"id": str(ids[0]["id"]) if not ids.is_empty() else "", "qtd": [1, 1]}
			if lista == "itens":
				nova["peso"] = 10
			(d[lista] as Array).append(nova)))
	_dir.add_child(b)


## Uma entrada: o que é, quanto pesa, quantidade e regras.
func _linha(lista: String, i: int, e: Dictionary) -> void:
	var caixa := PanelContainer.new()
	_dir.add_child(caixa)
	var v := VBoxContainer.new()
	caixa.add_child(v)
	var l1 := HFlowContainer.new()
	v.add_child(l1)
	var tipos := ["id", "de", "tabela", "nada"]
	var nomes := ["Item", "Qualquer item que…", "Outra tabela", "Nada"]
	var tipo := "nada" if bool(e.get("nada", false)) else ("tabela" if e.has("tabela") else ("de" if e.has("de") else "id"))
	var ot := OptionButton.new()
	for k in tipos.size():
		ot.add_item(nomes[k])
	ot.select(tipos.find(tipo))
	ot.item_selected.connect(func(k: int) -> void:
		_editar(lista, i, "Tipo da entrada", func(x: Dictionary) -> void:
			for c: String in ["id", "de", "tabela", "nada"]:
				x.erase(c)
			var novo := str(tipos[k])
			if novo == "id":
				x["id"] = str(Registro.todos("itens")[0]["id"])
			elif novo == "de":
				x["de"] = {"raridade": "rara"}
			elif novo == "tabela":
				x["tabela"] = "regiao"
			else:
				x["nada"] = true))
	l1.add_child(ot)
	match tipo:
		"id":
			var oi := OptionButton.new()
			var ids: Array = Registro.todos("itens").map(func(d: Dictionary) -> String: return str(d["id"]))
			for k2 in ids.size():
				oi.add_item(str(Inventario.item(ids[k2]).get("nome", ids[k2])))
				oi.set_item_metadata(k2, ids[k2])
				if ids[k2] == str(e.get("id", "")):
					oi.select(k2)
			oi.add_theme_color_override("font_color", Raridade.cor(str(e.get("id", ""))))
			oi.item_selected.connect(func(k3: int) -> void: _editar(lista, i, "Item", func(x: Dictionary) -> void: x["id"] = str(ids[k3])))
			l1.add_child(oi)
		"de":
			var fe := LineEdit.new()
			fe.text = _filtro_texto(e.get("de", {}))
			fe.placeholder_text = "raridade=rara tipo=arma material=ferro"
			fe.custom_minimum_size = Vector2(300, 0)
			fe.tooltip_text = "Campos: raridade, tipo, material, slot, etiqueta, conjunto. Vários valores: raridade=rara,epica"
			fe.text_submitted.connect(func(s: String) -> void: _editar(lista, i, "Filtro", func(x: Dictionary) -> void: x["de"] = _texto_filtro(s)))
			l1.add_child(fe)
			var n := Loot.itens_do_filtro(e.get("de", {})).size()
			l1.add_child(_rot("(%d itens)" % n))
		"tabela":
			var otb := OptionButton.new()
			var tabs: Array = Registro.todos("loot").map(func(d: Dictionary) -> String: return str(d["id"])).filter(func(x: String) -> bool: return x != atual)
			for k4 in tabs.size():
				otb.add_item(str(Registro.obter("loot", tabs[k4]).get("nome", tabs[k4])))
				if tabs[k4] == str(e.get("tabela", "")):
					otb.select(k4)
			otb.item_selected.connect(func(k5: int) -> void: _editar(lista, i, "Tabela", func(x: Dictionary) -> void: x["tabela"] = str(tabs[k5])))
			l1.add_child(otb)
	if lista == "itens":
		if e.has("chance") and not e.has("peso"):
			_num(l1, "Chance", float(e["chance"]), 0, 1, 0.01, func(x: float) -> void: _editar(lista, i, "Chance", func(y: Dictionary) -> void: y["chance"] = x, false))
		else:
			_num(l1, "Peso", float(e.get("peso", 10)), 0, 10000, 1, func(x: float) -> void: _editar(lista, i, "Peso", func(y: Dictionary) -> void: y["peso"] = x, false))
		var troca := Button.new()
		troca.text = "usar chance" if e.has("peso") or not e.has("chance") else "usar peso"
		troca.tooltip_text = "Peso: entra no sorteio da rolagem. Chance: tenta sozinha em cada rolagem."
		troca.pressed.connect(func() -> void:
			_editar(lista, i, "Peso ou chance", func(y: Dictionary) -> void:
				if y.has("peso"):
					y.erase("peso")
					y["chance"] = 0.25
				else:
					y.erase("chance")
					y["peso"] = 10))
		l1.add_child(troca)
	if tipo in ["id", "de"]:
		var q: Variant = e.get("qtd", [1, 1])
		var q0 := int(q[0]) if q is Array else int(q)
		var q1 := int(q[1]) if q is Array else int(q)
		_num(l1, "Qtd", q0, 1, 999, 1, func(x: float) -> void: _editar(lista, i, "Quantidade", func(y: Dictionary) -> void: y["qtd"] = [int(x), maxi(int(x), q1)]))
		_num(l1, "a", q1, 1, 999, 1, func(x: float) -> void: _editar(lista, i, "Quantidade", func(y: Dictionary) -> void: y["qtd"] = [mini(q0, int(x)), int(x)]))
	var ap := Button.new()
	ap.text = "✕"
	ap.tooltip_text = "Tirar a entrada"
	ap.pressed.connect(func() -> void: mudar("Tirar entrada", func(d: Dictionary) -> void: (d[lista] as Array).remove_at(i)))
	l1.add_child(ap)
	if tipo == "nada":
		return
	var l2 := HFlowContainer.new()
	v.add_child(l2)
	var gr := LineEdit.new()
	gr.text = str(e.get("grupo", ""))
	gr.placeholder_text = "grupo"
	gr.tooltip_text = "Só uma entrada de cada grupo vem por vez"
	gr.custom_minimum_size = Vector2(90, 0)
	gr.text_submitted.connect(func(s: String) -> void: _editar(lista, i, "Grupo", func(y: Dictionary) -> void:
		if s.strip_edges() == "":
			y.erase("grupo")
		else:
			y["grupo"] = s.strip_edges()))
	l2.add_child(_rot("Grupo"))
	l2.add_child(gr)
	_num(l2, "Limite (0 = sem)", float(e.get("limite", 0)), 0, 99, 1, func(x: float) -> void: _editar(lista, i, "Limite", func(y: Dictionary) -> void: y["limite"] = int(x)))
	if tipo == "id":
		var un := CheckBox.new()
		un.text = "Única no mundo"
		un.button_pressed = bool(e.get("unico", false))
		un.toggled.connect(func(x: bool) -> void: _editar(lista, i, "Única", func(y: Dictionary) -> void: y["unico"] = x))
		l2.add_child(un)
	var co := LineEdit.new()
	co.text = _filtro_texto(e.get("condicao", {}))
	co.placeholder_text = "bioma=deserto,savana noite=sim nivel_min=3"
	co.tooltip_text = "Só vem se: bioma, noite/dia, nivel_min, nivel_max, reino, esfera, inimigo"
	co.custom_minimum_size = Vector2(280, 0)
	co.text_submitted.connect(func(s: String) -> void: _editar(lista, i, "Condição", func(y: Dictionary) -> void:
		var c := _texto_filtro(s)
		if c.is_empty():
			y.erase("condicao")
		else:
			y["condicao"] = c))
	l2.add_child(_rot("Só se"))
	l2.add_child(co)


func _editar(lista: String, i: int, desc: String, f: Callable, refazer := true) -> void:
	mudar(desc, func(d: Dictionary) -> void: f.call(d[lista][i]), refazer)


## "raridade=rara,epica tipo=arma" <-> {"raridade": ["rara","epica"], "tipo": "arma"}
static func _texto_filtro(s: String) -> Dictionary:
	var r := {}
	for parte in s.split(" ", false):
		if not parte.contains("="):
			continue
		var k := parte.get_slice("=", 0).strip_edges()
		var v := parte.get_slice("=", 1).strip_edges()
		if v in ["sim", "true"]:
			r[k] = true
		elif v in ["nao", "não", "false"]:
			r[k] = false
		elif v.contains(","):
			r[k] = Array(v.split(",", false))
		elif v.is_valid_int() and k.begins_with("nivel"):
			r[k] = int(v)
		else:
			r[k] = v
	return r


static func _filtro_texto(f: Dictionary) -> String:
	var partes: Array = []
	for k: String in f:
		var v: Variant = f[k]
		var t := ",".join(PackedStringArray(v)) if v is Array else ("sim" if v is bool and v else ("nao" if v is bool else str(v)))
		partes.append("%s=%s" % [k, t])
	return " ".join(partes)


# ---------------------------------------------------------------- prévia

func _simular() -> void:
	if _resultado == null or not is_instance_valid(_resultado):
		return
	for c: Node in _resultado.get_children():
		c.queue_free()
	var ctx := {"noite": ctx_noite, "nivel": ctx_nivel}
	if ctx_bioma != "":
		ctx["bioma"] = ctx_bioma
	var s := Loot.simular(atual, vezes, semente, ctx)
	var topo := Label.new()
	topo.text = "Em %d vezes: ouro médio %.1f · vem vazio %d%%" % [int(s["n"]), float(s["ouro_medio"]), int(roundf(float(s["vazio"]) * 100.0))]
	topo.add_theme_color_override("font_color", Config.DOURADO)
	_resultado.add_child(topo)
	var ids: Array = (s["itens"] as Dictionary).keys()
	ids.sort_custom(func(a: String, b: String) -> bool: return float(s["itens"][a]["chance"]) > float(s["itens"][b]["chance"]))
	for id: String in ids:
		var h := HBoxContainer.new()
		var l := Label.new()
		l.text = str(Inventario.item(id).get("nome", id))
		l.custom_minimum_size = Vector2(240, 0)
		l.add_theme_color_override("font_color", Raridade.cor(id).lightened(0.1))
		h.add_child(l)
		var barra := ProgressBar.new()
		barra.custom_minimum_size = Vector2(180, 0)
		barra.max_value = 1.0
		barra.value = float(s["itens"][id]["chance"])
		barra.show_percentage = false
		h.add_child(barra)
		var pl := Label.new()
		pl.text = "  %.1f%%  ·  média %.2f" % [float(s["itens"][id]["chance"]) * 100.0, float(s["itens"][id]["media"])]
		h.add_child(pl)
		_resultado.add_child(h)
