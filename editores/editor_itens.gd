class_name EditorItens
extends Control
## Editor de itens (um modo só): Itens, Tabelas de loot, Receitas, Lojas e Serviços.
## Item: lista à esquerda, prévia 3D no meio, ficha à direita com os
## componentes opcionais (golpe da arma, atributos, poder, consumível,
## ensina, Marca, ferramenta, chave, armazenamento).

const TIPOS := ["arma", "armadura", "roupa", "acessorio", "consumivel", "recurso", "ferramenta", "chave", "livro", "especial", "equipamento"]
const FORMAS := ["espada", "adaga", "machado", "picareta", "martelo", "lanca", "cajado", "arco", "escudo", "frasco", "pao", "carne", "tora",
	"lingote", "livro", "chave", "anel", "ovo", "ovo_comum", "pena", "sela", "armadura", "capuz", "manto", "botas", "bolsa", "pedra", "feixe", "pano"]

var secao := "itens"
var atual := ""
var _box: Control
var _vp: SubViewport
var _previa: MeshInstance3D


func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)


func _ready() -> void:
	var v := VBoxContainer.new()
	v.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(v)
	var topo := HBoxContainer.new()
	v.add_child(topo)
	var g := ButtonGroup.new()
	for s: Array in [["itens", "Itens"], ["loot", "Tabelas de loot"], ["receitas", "Receitas"], ["lojas", "Lojas"], ["servicos", "Serviços"]]:
		var b := Button.new()
		b.text = s[1]
		b.toggle_mode = true
		b.button_group = g
		b.button_pressed = s[0] == secao
		var id: String = s[0]
		b.pressed.connect(func() -> void:
			secao = id
			_montar())
		topo.add_child(b)
	_box = Control.new()
	_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(_box)
	_montar()


func _montar() -> void:
	for c: Node in _box.get_children():
		c.queue_free()
	match secao:
		"itens":
			_montar_itens()
		"loot":
			_montar_loot()
		"receitas":
			_montar_receitas()
		"lojas", "servicos":
			var el := EditorLojas.new()
			el.tipo = secao
			_box.add_child(el)


func _salvar(tipo: String, depois: Dictionary, desc: String) -> void:
	var antes := Registro.obter(tipo, str(depois["id"])).duplicate(true)
	Comandos.executar(desc, func() -> void: Registro.registrar(tipo, depois, true), func() -> void:
		if antes.is_empty():
			Registro.remover(tipo, str(depois["id"]))
		else:
			Registro.registrar(tipo, antes, true))


# ================================================================ itens

func _montar_itens() -> void:
	var h := HSplitContainer.new()
	h.set_anchors_preset(Control.PRESET_FULL_RECT)
	_box.add_child(h)
	var esq := VBoxContainer.new()
	esq.custom_minimum_size = Vector2(240, 0)
	h.add_child(esq)
	var novo := Button.new()
	novo.text = "+ Novo item"
	novo.pressed.connect(func() -> void:
		var d := {"id": Registro.novo_id("itens", "item novo"), "nome": "Item novo", "tipo": "recurso", "forma": "pedra", "cor": "a0a0a0", "valor": 1, "peso": 1.0}
		_salvar("itens", d, "Novo item")
		atual = str(d["id"])
		_montar())
	esq.add_child(novo)
	var rol := ScrollContainer.new()
	rol.size_flags_vertical = Control.SIZE_EXPAND_FILL
	esq.add_child(rol)
	var lista := VBoxContainer.new()
	lista.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rol.add_child(lista)
	var todos := Registro.todos("itens")
	todos.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return str(a.get("tipo", "")) + str(a.get("nome", "")) < str(b.get("tipo", "")) + str(b.get("nome", "")))
	if atual == "" and not todos.is_empty():
		atual = str(todos[0]["id"])
	for d: Dictionary in todos:
		var b := Button.new()
		b.text = "%s  · %s" % [d.get("nome", d["id"]), d.get("tipo", "")]
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.toggle_mode = true
		b.button_pressed = str(d["id"]) == atual
		b.add_theme_color_override("font_color", Color.html(str(d.get("cor", "cccccc"))).lightened(0.4))
		var id := str(d["id"])
		b.pressed.connect(func() -> void:
			atual = id
			_montar())
		lista.add_child(b)
	var h2 := HSplitContainer.new()
	h.add_child(h2)
	var cont := SubViewportContainer.new()
	cont.stretch = true
	cont.custom_minimum_size = Vector2(280, 0)
	cont.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h2.add_child(cont)
	_vp = SubViewport.new()
	_vp.own_world_3d = true
	cont.add_child(_vp)
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color("1d1b18")
	e.ambient_light_color = Color("b0a088")
	e.ambient_light_energy = 0.8
	env.environment = e
	_vp.add_child(env)
	var luz := DirectionalLight3D.new()
	luz.rotation_degrees = Vector3(-40, 30, 0)
	_vp.add_child(luz)
	var cam := Camera3D.new()
	cam.fov = 35
	_vp.add_child(cam)
	_previa = MeshInstance3D.new()
	FormaPeca.materiais()
	_previa.material_override = FormaPeca.mat_normal
	_vp.add_child(_previa)
	var rol2 := ScrollContainer.new()
	rol2.custom_minimum_size = Vector2(400, 0)
	rol2.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	h2.add_child(rol2)
	var fic := VBoxContainer.new()
	fic.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rol2.add_child(fic)
	if not Registro.existe("itens", atual):
		return
	var d2 := Registro.obter("itens", atual).duplicate(true)
	_previa.mesh = FormaItem.malha(d2)
	var tam := _previa.mesh.get_aabb().size.length()
	cam.look_at_from_position(Vector3(0, tam * 0.5, tam * 1.6 + 0.3), _previa.mesh.get_aabb().get_center())
	_ficha(fic, d2)


func _process(delta: float) -> void:
	if _previa and is_instance_valid(_previa):
		_previa.rotation.y += delta * 0.8


func _campo_texto(v: Control, d: Dictionary, k: String, titulo: String) -> void:
	var l := Label.new()
	l.text = titulo
	v.add_child(l)
	var le := LineEdit.new()
	le.text = str(d.get(k, ""))
	le.text_submitted.connect(func(t: String) -> void:
		var d2 := d.duplicate(true)
		d2[k] = t
		_salvar("itens", d2, titulo)
		_montar())
	v.add_child(le)


func _campo_num(v: Control, d: Dictionary, caminho: Array, titulo: String, mx := 10000.0, passo := 1.0) -> void:
	var h := HBoxContainer.new()
	var l := Label.new()
	l.text = titulo
	l.custom_minimum_size = Vector2(200, 0)
	h.add_child(l)
	var s := SpinBox.new()
	s.max_value = mx
	s.min_value = -mx
	s.step = passo
	var atualv: Variant = d
	for k: String in caminho:
		atualv = (atualv as Dictionary).get(k, 0.0) if atualv is Dictionary else 0.0
	s.value = float(atualv) if (atualv is float or atualv is int) else 0.0
	s.value_changed.connect(func(x: float) -> void:
		var d2 := d.duplicate(true)
		var alvo: Dictionary = d2
		for i in caminho.size() - 1:
			if not alvo.has(caminho[i]):
				alvo[caminho[i]] = {}
			alvo = alvo[caminho[i]]
		alvo[caminho[caminho.size() - 1]] = x
		_salvar("itens", d2, titulo))
	h.add_child(s)
	v.add_child(h)


func _campo_opcao(v: Control, d: Dictionary, caminho: Array, titulo: String, opcoes: Array, recarregar := false) -> void:
	var h := HBoxContainer.new()
	var l := Label.new()
	l.text = titulo
	l.custom_minimum_size = Vector2(200, 0)
	h.add_child(l)
	var op := OptionButton.new()
	var atualv: Variant = d
	for k: String in caminho:
		atualv = (atualv as Dictionary).get(k, "") if atualv is Dictionary else ""
	var sel := 0
	for i in opcoes.size():
		var o: Array = opcoes[i] if opcoes[i] is Array else [opcoes[i], opcoes[i]]
		op.add_item(str(o[1]))
		op.set_item_metadata(i, o[0])
		if str(o[0]) == str(atualv):
			sel = i
	op.select(sel)
	op.item_selected.connect(func(i: int) -> void:
		var d2 := d.duplicate(true)
		var alvo: Dictionary = d2
		for j in caminho.size() - 1:
			if not alvo.has(caminho[j]):
				alvo[caminho[j]] = {}
			alvo = alvo[caminho[j]]
		var val: Variant = op.get_item_metadata(i)
		if str(val) == "":
			alvo.erase(caminho[caminho.size() - 1])
		else:
			alvo[caminho[caminho.size() - 1]] = val
		_salvar("itens", d2, titulo)
		if recarregar:
			_montar())
	h.add_child(op)
	v.add_child(h)


func _componente(v: Control, d: Dictionary, chave: String, titulo: String, padrao: Variant) -> bool:
	var cb := CheckBox.new()
	cb.text = titulo
	cb.button_pressed = d.has(chave)
	cb.toggled.connect(func(x: bool) -> void:
		var d2 := d.duplicate(true)
		if x:
			d2[chave] = padrao
		else:
			d2.erase(chave)
		_salvar("itens", d2, titulo)
		_montar())
	v.add_child(cb)
	return d.has(chave)


func _ficha(v: VBoxContainer, d: Dictionary) -> void:
	v.add_child(Config.titulo(str(d.get("nome", "")), 20))
	_campo_texto(v, d, "nome", "Nome")
	_campo_texto(v, d, "descricao", "Descrição")
	_campo_opcao(v, d, ["tipo"], "Tipo", TIPOS)
	_campo_opcao(v, d, ["forma"], "Forma", FORMAS, true)
	var cl := Label.new()
	cl.text = "Cor"
	v.add_child(cl)
	var cor := ColorPickerButton.new()
	cor.color = Color.html(str(d.get("cor", "a0a0a0")))
	cor.custom_minimum_size = Vector2(0, 28)
	cor.popup_closed.connect(func() -> void:
		var d2 := d.duplicate(true)
		d2["cor"] = cor.color.to_html(false)
		_salvar("itens", d2, "Cor")
		_montar())
	v.add_child(cor)
	_campo_opcao(v, d, ["slot"], "Onde se veste", [["", "Não se veste"]] + Inventario.SLOTS.map(func(s: String) -> Array: return [s, Inventario.NOMES_SLOT[s]]))
	_campo_opcao(v, d, ["raridade"], "Raridade", [["", "comum"], ["rara", "rara"], ["epica", "épica"], ["lendaria", "lendária"]])
	_campo_num(v, d, ["valor"], "Valor (ouro)")
	_campo_num(v, d, ["peso"], "Peso", 1000, 0.1)
	_campo_num(v, d, ["pilha"], "Quantos empilham", 999)
	var magias: Array = [["", "—"]] + Registro.todos("magias").map(func(m: Dictionary) -> Array: return [str(m["id"]), "%s (%s)" % [m.get("nome", ""), m.get("esfera", "")]])
	v.add_child(HSeparator.new())
	if _componente(v, d, "ataque", "Golpe de arma (editor de ataques)", {"dano": 10, "alcance": 1.6, "tipo": "corte", "velocidade": 1.0}):
		_campo_num(v, d, ["ataque", "dano"], "  Dano")
		_campo_num(v, d, ["ataque", "alcance"], "  Alcance (m)", 10, 0.1)
		_campo_num(v, d, ["ataque", "velocidade"], "  Velocidade", 5, 0.05)
		_campo_opcao(v, d, ["ataque", "tipo"], "  Tipo de dano", ["corte", "impacto", "perfura", "fogo", "magia"])
		_campo_num(v, d, ["ataque", "estrutural"], "  Dano em construções (×)", 20, 0.5)
	if _componente(v, d, "atributos", "Soma atributos quando vestido", {"defesa": 1}):
		for k: String in ["forca", "agilidade", "resistencia", "defesa", "percepcao", "fluxo", "velocidade"]:
			_campo_num(v, d, ["atributos", k], "  " + str(Atributos.NOMES.get(k, k)), 100, 0.5)
	if _componente(v, d, "poder", "Poder (lança uma magia)", {"magia": "", "quando": "usar", "recarga": 10}):
		_campo_opcao(v, d, ["poder", "magia"], "  Magia", magias)
		_campo_num(v, d, ["poder", "recarga"], "  Recarga (s)", 600)
	if _componente(v, d, "consumivel", "Consumível", {"fome": 20}):
		for k2: String in ["fome", "vida", "energia"]:
			_campo_num(v, d, ["consumivel", k2], "  " + k2.capitalize(), 500)
		var estados: Array = [["", "—"]] + Registro.todos("estados").map(func(e: Dictionary) -> Array: return [str(e["id"]), str(e.get("nome", e["id"]))])
		_campo_opcao(v, d, ["consumivel", "estado"], "  Põe o estado", estados)
		_campo_opcao(v, d, ["consumivel", "tirar_estado"], "  Tira o estado", estados)
	if _componente(v, d, "ensina", "Ensina uma magia (tomo)", ""):
		_campo_opcao(v, d, ["ensina"], "  Magia", magias)
	if _componente(v, d, "marca", "Dá uma Marca quando vestido", ""):
		_campo_opcao(v, d, ["marca"], "  Marca", magias)
	if _componente(v, d, "ferramenta", "Ferramenta", "machado"):
		_campo_opcao(v, d, ["ferramenta"], "  Serve para", [["machado", "cortar árvore"], ["picareta", "quebrar pedra"]])
	if _componente(v, d, "armazenamento", "Aumenta o inventário", 10):
		_campo_num(v, d, ["armazenamento"], "  Espaços a mais", 200)
	if _componente(v, d, "chave", "É chave", "*"):
		_campo_texto(v, d, "chave", "  Abre (id da fechadura; * abre todas)")
	var dup := Button.new()
	dup.text = "Duplicar"
	dup.pressed.connect(func() -> void:
		var d3 := d.duplicate(true)
		d3["nome"] = str(d.get("nome", "")) + " (cópia)"
		d3["id"] = Registro.novo_id("itens", str(d3["nome"]))
		_salvar("itens", d3, "Duplicar item")
		atual = str(d3["id"])
		_montar())
	v.add_child(dup)


# ================================================================ loot

func _montar_loot() -> void:
	var rol := ScrollContainer.new()
	rol.set_anchors_preset(Control.PRESET_FULL_RECT)
	rol.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_box.add_child(rol)
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rol.add_child(v)
	for t: Dictionary in Registro.todos("loot"):
		v.add_child(Config.titulo("%s — %d rolagens, ouro %s" % [t.get("nome", t["id"]), int(t.get("rolagens", 1)), str(t.get("ouro", [0, 0]))], 17))
		var prev := Loot.previa(str(t["id"]))
		for it: Dictionary in t.get("itens", []):
			var h := HBoxContainer.new()
			var l := Label.new()
			l.text = "%s ×%s" % [Inventario.item(str(it["id"])).get("nome", it["id"]), str(it.get("qtd", [1, 1]))]
			l.custom_minimum_size = Vector2(260, 0)
			h.add_child(l)
			var s := SpinBox.new()
			s.min_value = 0
			s.max_value = 1
			s.step = 0.01
			s.value = float(it.get("chance", 0.0))
			s.prefix = "chance"
			var tid := str(t["id"])
			var iid := str(it["id"])
			s.value_changed.connect(func(x: float) -> void:
				var t2 := Registro.obter("loot", tid).duplicate(true)
				for i2: Dictionary in t2["itens"]:
					if str(i2["id"]) == iid:
						i2["chance"] = x
				_salvar("loot", t2, "Chance")
				_montar())
			h.add_child(s)
			var barra := ProgressBar.new()
			barra.custom_minimum_size = Vector2(160, 0)
			barra.max_value = 1.0
			barra.value = float(prev.get(iid, 0.0))
			barra.tooltip_text = "Chance de aparecer ao menos uma vez"
			h.add_child(barra)
			var pl := Label.new()
			pl.text = "%d%%" % int(float(prev.get(iid, 0.0)) * 100.0)
			h.add_child(pl)
			v.add_child(h)


# ================================================================ receitas

func _montar_receitas() -> void:
	var rol := ScrollContainer.new()
	rol.set_anchors_preset(Control.PRESET_FULL_RECT)
	_box.add_child(rol)
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rol.add_child(v)
	for r: Dictionary in Registro.todos("receitas"):
		var ent: Array = (r.get("entradas", []) as Array).map(func(e: Dictionary) -> String: return "%d× %s" % [int(e["qtd"]), Inventario.item(str(e["id"])).get("nome", e["id"])])
		var s: Dictionary = r.get("saida", {})
		var l := Label.new()
		l.text = "%s  [%s, %d min]:  %s  →  %d× %s" % [r.get("nome", ""), {"fabricar": "forja", "trabalhar": "bancada", "cozinhar": "cozinha"}.get(str(r.get("estacao", "")), r.get("estacao", "")),
			int(r.get("minutos", 0)), ", ".join(ent), int(s.get("qtd", 1)), Inventario.item(str(s.get("id", ""))).get("nome", "")]
		v.add_child(l)
	var dica := Label.new()
	dica.text = "As receitas ficam em dados/receitas (uma por linha: entradas, saída, estação e minutos)."
	dica.add_theme_color_override("font_color", Color(0.6, 0.58, 0.52))
	v.add_child(dica)
