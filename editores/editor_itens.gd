class_name EditorItens
extends Control
## Editor de itens (um modo só): Itens, Conjuntos, Lugares do corpo, Tabelas
## de loot, Receitas, Lojas e Serviços.
## Item: lista à esquerda, prévia 3D no meio (peça vestida num corpo quando se
## veste), ficha à direita com os componentes opcionais (golpe da arma,
## atributos, proteção, encaixe de gema, poder, consumível, ensina, Marca,
## ferramenta, chave, armazenamento).

const TIPOS := ["arma", "armadura", "roupa", "acessorio", "consumivel", "recurso", "ferramenta", "chave", "livro", "especial", "equipamento", "gema", "runa", "municao"]
const MATERIAIS := [["", "—"], ["tecido", "tecido"], ["couro", "couro"], ["ferro", "ferro"], ["aco", "aço"], ["escama", "escama"],
	["osso", "osso"], ["madeira", "madeira"], ["cristal", "cristal"]]
const FORMAS := ["espada", "adaga", "machado", "picareta", "martelo", "lanca", "cajado", "arco", "escudo", "frasco", "pao", "carne", "tora",
	"lingote", "livro", "chave", "anel", "ovo", "ovo_comum", "pena", "sela", "armadura", "capuz", "manto", "botas", "bolsa", "pedra", "feixe", "pano",
	"gema", "runa", "elmo", "luvas", "calca", "cinto", "ombreira", "foice", "chicote", "garras", "besta", "faca", "machadinha", "flecha", "virote"]

var secao := "itens"
var atual := ""
var _box: Control
var _vp: SubViewport
var _previa: MeshInstance3D
var _previa_no: Node3D


func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)


func _ready() -> void:
	var v := VBoxContainer.new()
	v.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(v)
	var topo := HBoxContainer.new()
	v.add_child(topo)
	var g := ButtonGroup.new()
	for s: Array in [["itens", "Itens"], ["conjuntos", "Conjuntos"], ["slots", "Lugares do corpo"], ["loot", "Tabelas de loot"], ["receitas", "Receitas"], ["lojas", "Lojas"], ["servicos", "Serviços"]]:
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
		"conjuntos":
			_montar_conjuntos()
		"slots":
			_montar_slots()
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
	var slot_v := Equipamento.slot_para({}, d2)
	if slot_v != "" and slot_v != "sela" and slot_v != "arma":
		# a peça vestida num corpo (o mesmo que aparece no jogo)
		_previa.visible = false
		var corpo := Corpo.criar({"sexo": "Male", "traje": "Peasant", "partes": ["Arms", "Legs", "Feet"], "cabelo": "Hair_SimpleParted"})
		_vp.add_child(corpo)
		VisualEquipamento.refazer_corpo(corpo, {"equip": {slot_v: str(d2["id"])}})
		_previa_no = corpo
		var foco := {"cabeca": 1.65, "amuleto": 1.4, "ombros": 1.45, "corpo": 1.2, "capa": 1.1, "costas": 1.2, "maos": 1.3, "cinto": 1.0,
			"pernas": 0.6, "pes": 0.25, "anel_1": 1.35, "anel_2": 1.35, "mao_esquerda": 1.3}.get(slot_v, 1.0) as float
		var dist := 1.0 if slot_v in ["anel_1", "anel_2", "amuleto", "cabeca", "pes"] else 2.3
		cam.look_at_from_position(Vector3(0.35, foco + 0.25, dist), Vector3(0, foco, 0))
	else:
		_previa.mesh = FormaItem.malha(d2)
		_previa_no = _previa
		var tam := _previa.mesh.get_aabb().size.length()
		cam.look_at_from_position(Vector3(0, tam * 0.5, tam * 1.6 + 0.3), _previa.mesh.get_aabb().get_center())
	_ficha(fic, d2)


func _process(delta: float) -> void:
	if _previa_no and is_instance_valid(_previa_no):
		_previa_no.rotation.y += delta * 0.8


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


func _campo_bool(v: Control, d: Dictionary, k: String, titulo: String) -> void:
	var cb := CheckBox.new()
	cb.text = titulo
	cb.button_pressed = bool(d.get(k, false))
	cb.toggled.connect(func(x: bool) -> void:
		var d2 := d.duplicate(true)
		if x:
			d2[k] = true
		else:
			d2.erase(k)
		_salvar("itens", d2, titulo.strip_edges()))
	v.add_child(cb)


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
	_campo_opcao(v, d, ["slot"], "Onde se veste", [["", "Não se veste"]] + Inventario.tipos_slot(), true)
	_campo_opcao(v, d, ["raridade"], "Raridade", Raridade.todas().map(func(r: Dictionary) -> Array: return [str(r["id"]), str(r["nome"])]))
	_campo_bool(v, d, "unico", "Única no mundo (relíquia)")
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
		# o jeito da arma (ITENS 03): família, mãos, crítico e o resto
		var fams: Array = [["", "pela forma"]] + Registro.todos("familias_arma").map(func(f: Dictionary) -> Array: return [str(f["id"]), str(f["nome"])])
		_campo_opcao(v, d, ["familia"], "  Família (golpes)", fams)
		_campo_opcao(v, d, ["maos"], "  Mãos", [["", "pela família"], ["uma", "uma mão"], ["duas", "duas mãos"]])
		_campo_num(v, d, ["critico"], "  Chance de crítico", 1, 0.01)
		_campo_num(v, d, ["critico_mult"], "  Crítico multiplica", 5, 0.1)
		_campo_num(v, d, ["perfura_armadura"], "  Rompe armadura (0–1)", 1, 0.05)
		_campo_num(v, d, ["perfura_alvos"], "  Atravessa quantos", 10)
		_campo_opcao(v, d, ["municao"], "  Munição", [["", "nenhuma"]] + Registro.todos("itens").filter(func(i: Dictionary) -> bool: return str(i.get("tipo", "")) == "municao").map(func(i: Dictionary) -> Array: return [str(i["id"]), str(i.get("nome", i["id"]))]))
		_campo_bool(v, d, "retorna", "  Projétil volta para o dono")
		_campo_opcao(v, d, ["poder_carregado"], "  Poder no golpe forte", magias)
		_campo_num(v, d, ["recarga_poder"], "  Recarga do poder (s)", 120, 0.5)
		_campo_num(v, d, ["durabilidade"], "  Durabilidade", 5000)
	if _componente(v, d, "atributos", "Soma atributos quando vestido", {"defesa": 1}):
		for k: String in ["forca", "agilidade", "resistencia", "defesa", "percepcao", "fluxo", "velocidade"]:
			_campo_num(v, d, ["atributos", k], "  " + str(Atributos.NOMES.get(k, k)), 100, 0.5)
	if str(d.get("slot", "")) != "" and str(d.get("slot", "")) != "arma":
		_proteção(v, d)
	if _componente(v, d, "encaixe", "É gema/runa (vai num encaixe)", {"regra": "somar", "atributos": {}, "defesas": {}}):
		_campo_opcao(v, d, ["encaixe", "regra"], "  Regra de acúmulo", Equipamento.REGRAS.map(func(r: String) -> Array: return [r, Equipamento.NOMES_REGRA[r]]))
		_campo_num(v, d, ["encaixe", "limite"], "  Limite (regra limitar)", 999)
		_campo_texto_em(v, d, ["encaixe", "grupo"], "  Grupo (as do mesmo grupo seguem a regra juntas)")
		_campo_opcao(v, d, ["encaixe", "em"], "  Cabe em", [["", "qualquer peça"], [["armadura"], "só armadura"], [["arma"], "só arma"]])
		for k3: String in ["forca", "agilidade", "resistencia", "defesa", "percepcao", "fluxo", "velocidade", "energia_max", "vida_max"]:
			_campo_num(v, d, ["encaixe", "atributos", k3], "  + " + str(Atributos.NOMES.get(k3, k3)), 200, 0.5)
		for k4: String in ["regen_vida", "regen_energia"]:
			_campo_num(v, d, ["encaixe", "atributos_mult", k4], "  × " + str(Atributos.NOMES.get(k4, k4)) + " (multiplicar)", 10, 0.05)
		for t2: String in Equipamento.TIPOS_DANO:
			_campo_num(v, d, ["encaixe", "defesas", t2], "  Defesa %s (%%)" % Equipamento.NOMES_DANO[t2], 100, 1.0)
		_campo_num(v, d, ["encaixe", "absorcao"], "  Absorve por golpe", 50, 0.5)
		_campo_num(v, d, ["encaixe", "impacto"], "  Menos empurrão (%)", 80)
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


## Proteção de peça que se veste: material, defesa por tipo de dano,
## absorção, impacto, clima, peso e barulho, durabilidade, encaixes, conjunto,
## como aparece no corpo, compatibilidade e se é só aparência.
func _proteção(v: VBoxContainer, d: Dictionary) -> void:
	v.add_child(HSeparator.new())
	v.add_child(Config.titulo("Proteção e aparência no corpo", 15))
	_campo_opcao(v, d, ["material"], "Material", MATERIAIS, true)
	_campo_opcao(v, d, ["visual"], "Como aparece", VisualEquipamento.ESTILOS.map(func(e: String) -> Array: return [e, VisualEquipamento.NOMES_ESTILO[e]]), true)
	_campo_opcao(v, d, ["detalhe"], "Enfeite do elmo", [["", "nenhum"], ["chifres", "chifres"], ["crista", "crista"]], true)
	var cl2 := Label.new()
	cl2.text = "Cor dos detalhes (fivela, aro, borda)"
	v.add_child(cl2)
	var cor2 := ColorPickerButton.new()
	cor2.color = Color.html(str(d.get("cor2", "c9a24a")))
	cor2.custom_minimum_size = Vector2(0, 28)
	cor2.popup_closed.connect(func() -> void:
		var d2 := d.duplicate(true)
		d2["cor2"] = cor2.color.to_html(false)
		_salvar("itens", d2, "Cor dos detalhes")
		_montar())
	v.add_child(cor2)
	for t: String in Equipamento.TIPOS_DANO:
		_campo_num(v, d, ["defesas", t], "Defesa %s (%%)" % Equipamento.NOMES_DANO[t], 100, 1.0)
	_campo_num(v, d, ["absorcao"], "Absorve por golpe", 50, 0.5)
	_campo_num(v, d, ["impacto"], "Menos empurrão (%)", 80)
	_campo_num(v, d, ["clima", "frio"], "Protege do frio (0 a 1)", 1, 0.05)
	_campo_num(v, d, ["clima", "calor"], "Protege do calor (0 a 1)", 1, 0.05)
	_campo_num(v, d, ["ruido"], "Barulho (− silencioso, + chama atenção)", 20, 0.5)
	_campo_num(v, d, ["durabilidade"], "Durabilidade (0 = não gasta)", 2000)
	_campo_num(v, d, ["desgaste"], "Gasta mais rápido (×)", 10, 0.1)
	_campo_num(v, d, ["encaixes"], "Encaixes de gema/runa", 6)
	var conj: Array = [["", "nenhum"]] + Registro.todos("conjuntos").map(func(c: Dictionary) -> Array: return [str(c["id"]), str(c.get("nome", c["id"]))])
	_campo_opcao(v, d, ["conjunto"], "Conjunto", conj)
	_campo_texto_em(v, d, ["etiquetas"], "Etiquetas (separadas por vírgula)", true)
	_campo_texto_em(v, d, ["compativel"], "Só serve em (espécies, vírgula; vazio = todas)", true)
	var cb := CheckBox.new()
	cb.text = "Só aparência (roupa cosmética: não soma nada)"
	cb.button_pressed = bool(d.get("cosmetico", false))
	cb.toggled.connect(func(x: bool) -> void:
		var d2 := d.duplicate(true)
		if x:
			d2["cosmetico"] = true
		else:
			d2.erase("cosmetico")
		_salvar("itens", d2, "Só aparência")
		_montar())
	v.add_child(cb)
	var res := RichTextLabel.new()
	res.bbcode_enabled = true
	res.fit_content = true
	res.text = "[color=#9a9488]" + "\n".join(Equipamento.descrever(d)) + "[/color]"
	v.add_child(res)


## Campo de texto num caminho (lista = separada por vírgula).
func _campo_texto_em(v: Control, d: Dictionary, caminho: Array, titulo: String, lista := false) -> void:
	var l := Label.new()
	l.text = titulo
	v.add_child(l)
	var le := LineEdit.new()
	var atualv: Variant = d
	for k: String in caminho:
		atualv = (atualv as Dictionary).get(k, "") if atualv is Dictionary else ""
	le.text = ", ".join(atualv as Array) if atualv is Array else str(atualv)
	le.text_submitted.connect(func(t: String) -> void:
		var d2 := d.duplicate(true)
		var alvo: Dictionary = d2
		for i in caminho.size() - 1:
			if not alvo.has(caminho[i]):
				alvo[caminho[i]] = {}
			alvo = alvo[caminho[i]]
		var chave: String = caminho[caminho.size() - 1]
		if t.strip_edges() == "":
			alvo.erase(chave)
		elif lista:
			alvo[chave] = Array(t.split(",", false)).map(func(x: String) -> String: return x.strip_edges())
		else:
			alvo[chave] = t.strip_edges()
		_salvar("itens", d2, titulo)
		_montar())
	v.add_child(le)


# ================================================================ conjuntos

## Conjuntos: bônus por quantidade de peças que batem com um critério
## (mesmo conjunto, material, etiqueta ou esfera); o nível pode dar Marca.
func _montar_conjuntos() -> void:
	var rol := ScrollContainer.new()
	rol.set_anchors_preset(Control.PRESET_FULL_RECT)
	rol.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_box.add_child(rol)
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rol.add_child(v)
	var novo := Button.new()
	novo.text = "+ Novo conjunto"
	novo.pressed.connect(func() -> void:
		var c := {"id": Registro.novo_id("conjuntos", "conjunto novo"), "nome": "Conjunto novo", "criterio": {"campo": "conjunto", "valor": ""},
			"niveis": [{"pecas": 2, "atributos": {"defesa": 2}}]}
		c["criterio"]["valor"] = c["id"]
		_salvar("conjuntos", c, "Novo conjunto")
		_montar())
	v.add_child(novo)
	var magias: Array = [["", "—"]] + Registro.todos("magias").filter(func(m: Dictionary) -> bool:
		return (m.get("pecas", []) as Array).any(func(pc: Dictionary) -> bool: return str(pc.get("tipo", "")) == "marcar")).map(func(m: Dictionary) -> Array: return [str(m["id"]), str(m.get("nome", m["id"]))])
	for c0: Dictionary in Registro.todos("conjuntos"):
		var c: Dictionary = c0.duplicate(true)
		var cid := str(c["id"])
		v.add_child(HSeparator.new())
		var cab := HBoxContainer.new()
		var nome := LineEdit.new()
		nome.text = str(c.get("nome", cid))
		nome.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		nome.text_submitted.connect(func(t: String) -> void:
			var c2 := Registro.obter("conjuntos", cid).duplicate(true)
			c2["nome"] = t
			_salvar("conjuntos", c2, "Nome do conjunto")
			_montar())
		cab.add_child(nome)
		var crit := OptionButton.new()
		for i in Equipamento.CRITERIOS.size():
			crit.add_item({"conjunto": "peças do conjunto", "material": "mesmo material", "etiqueta": "mesma etiqueta", "esfera": "mesma esfera"}[Equipamento.CRITERIOS[i]])
			if Equipamento.CRITERIOS[i] == str((c.get("criterio", {}) as Dictionary).get("campo", "conjunto")):
				crit.select(i)
		crit.item_selected.connect(func(i: int) -> void:
			var c2 := Registro.obter("conjuntos", cid).duplicate(true)
			var cr: Dictionary = c2.get("criterio", {})
			cr["campo"] = Equipamento.CRITERIOS[i]
			c2["criterio"] = cr
			_salvar("conjuntos", c2, "Critério")
			_montar())
		cab.add_child(crit)
		var val := LineEdit.new()
		val.custom_minimum_size = Vector2(140, 0)
		val.placeholder_text = "valor"
		val.text = str((c.get("criterio", {}) as Dictionary).get("valor", ""))
		val.text_submitted.connect(func(t: String) -> void:
			var c2 := Registro.obter("conjuntos", cid).duplicate(true)
			var cr: Dictionary = c2.get("criterio", {})
			cr["valor"] = t.strip_edges()
			c2["criterio"] = cr
			_salvar("conjuntos", c2, "Valor do critério")
			_montar())
		cab.add_child(val)
		var apagar := Button.new()
		apagar.text = "Apagar"
		apagar.pressed.connect(func() -> void:
			var antes := Registro.obter("conjuntos", cid).duplicate(true)
			Comandos.executar("Apagar conjunto", func() -> void: Registro.remover("conjuntos", cid), func() -> void: Registro.registrar("conjuntos", antes, true))
			_montar())
		cab.add_child(apagar)
		v.add_child(cab)
		var pecas: Array = Registro.todos("itens").filter(func(it: Dictionary) -> bool: return Equipamento.bate(it, c)).map(func(it: Dictionary) -> String: return str(it.get("nome", it["id"])))
		var lp := Label.new()
		lp.text = "Peças que contam (%d): %s" % [pecas.size(), ", ".join(pecas) if not pecas.is_empty() else "nenhuma ainda (no item, escolha o conjunto)"]
		lp.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		lp.modulate = Color(1, 1, 1, 0.7)
		v.add_child(lp)
		var niveis: Array = c.get("niveis", [])
		for ni in niveis.size():
			_nivel_conjunto(v, cid, ni, niveis[ni], magias)
		var mais := Button.new()
		mais.text = "+ nível"
		mais.pressed.connect(func() -> void:
			var c2 := Registro.obter("conjuntos", cid).duplicate(true)
			var nl: Array = c2.get("niveis", [])
			nl.append({"pecas": (int(nl[nl.size() - 1].get("pecas", 1)) + 1) if not nl.is_empty() else 2, "atributos": {"defesa": 1}})
			c2["niveis"] = nl
			_salvar("conjuntos", c2, "Novo nível")
			_montar())
		v.add_child(mais)


const ATRIBUTOS_CONJ := ["defesa", "forca", "agilidade", "resistencia", "percepcao", "velocidade", "fluxo", "vida_max", "energia_max"]


## Um nível do conjunto: com quantas peças, todos os atributos e defesas que
## ele dá (cada um com o seu valor e um x para tirar), impacto, absorção,
## clima e a Marca.
func _nivel_conjunto(v: VBoxContainer, cid: String, idx: int, nv: Dictionary, magias: Array) -> void:
	var caixa := VBoxContainer.new()
	var hn := HBoxContainer.new()
	var sp := SpinBox.new()
	sp.min_value = 1
	sp.max_value = 20
	sp.value = int(nv.get("pecas", 2))
	sp.prefix = "com"
	sp.suffix = "peças"
	sp.value_changed.connect(func(x: float) -> void: _mudar_nivel(cid, idx, "", "pecas", int(x)))
	hn.add_child(sp)
	var mk := OptionButton.new()
	for i5 in magias.size():
		mk.add_item("Marca: " + str(magias[i5][1]) if i5 > 0 else "sem Marca")
		mk.set_item_metadata(i5, magias[i5][0])
		if str(magias[i5][0]) == str(nv.get("marca", "")):
			mk.select(i5)
	mk.item_selected.connect(func(i6: int) -> void: _mudar_nivel(cid, idx, "", "marca", str(mk.get_item_metadata(i6)), true))
	hn.add_child(mk)
	for extra: Array in [["impacto", "empurrão −", "%"], ["absorcao", "absorve", ""]]:
		var se := SpinBox.new()
		se.min_value = 0
		se.max_value = 80
		se.step = 0.5
		se.value = float(nv.get(extra[0], 0.0))
		se.prefix = extra[1]
		se.suffix = extra[2]
		se.custom_minimum_size = Vector2(170, 0)
		var k0: String = extra[0]
		se.value_changed.connect(func(x: float) -> void: _mudar_nivel(cid, idx, "", k0, x, false))
		hn.add_child(se)
	var tira := Button.new()
	tira.text = "− nível"
	tira.pressed.connect(func() -> void:
		var c2 := Registro.obter("conjuntos", cid).duplicate(true)
		(c2["niveis"] as Array).remove_at(idx)
		_salvar("conjuntos", c2, "Tirar nível")
		_montar())
	hn.add_child(tira)
	caixa.add_child(hn)
	# atributos, defesas e clima: um por linha
	var grupos := [["atributos", ATRIBUTOS_CONJ, func(k: String) -> String: return "+ " + str(Atributos.NOMES.get(k, k))],
		["defesas", Equipamento.TIPOS_DANO, func(k: String) -> String: return "defesa %s %%" % Equipamento.NOMES_DANO[k]],
		["clima", ["frio", "calor"], func(k: String) -> String: return "protege do " + k]]
	var linha := HFlowContainer.new()
	for g: Array in grupos:
		var gk: String = g[0]
		var nomeia: Callable = g[2]
		var atual: Dictionary = nv.get(gk, {})
		for k: String in atual:
			var hk := HBoxContainer.new()
			var lk := Label.new()
			lk.text = nomeia.call(k)
			hk.add_child(lk)
			var sk := SpinBox.new()
			sk.min_value = -100
			sk.max_value = 100
			sk.step = 0.05 if gk == "clima" else 0.5
			sk.value = float(atual[k])
			var kk := k
			sk.value_changed.connect(func(x: float) -> void: _mudar_nivel(cid, idx, gk, kk, x, false))
			hk.add_child(sk)
			var xb := Button.new()
			xb.text = "×"
			xb.pressed.connect(func() -> void: _mudar_nivel(cid, idx, gk, kk, null, true))
			hk.add_child(xb)
			linha.add_child(hk)
		var add := OptionButton.new()
		add.add_item("+ " + {"atributos": "atributo", "defesas": "defesa", "clima": "clima"}[gk])
		add.set_item_metadata(0, "")
		for k2: String in g[1]:
			if not atual.has(k2):
				add.add_item(nomeia.call(k2))
				add.set_item_metadata(add.item_count - 1, k2)
		add.item_selected.connect(func(i7: int) -> void:
			var kn := str(add.get_item_metadata(i7))
			if kn != "":
				_mudar_nivel(cid, idx, gk, kn, 0.1 if gk == "clima" else 1.0, true))
		linha.add_child(add)
	caixa.add_child(linha)
	var mg := MarginContainer.new()
	mg.add_theme_constant_override("margin_left", 18)
	mg.add_child(caixa)
	v.add_child(mg)


## Muda um valor de um nível: grupo "" = no próprio nível; valor null tira.
func _mudar_nivel(cid: String, idx: int, grupo: String, chave: String, valor: Variant, recarregar := true) -> void:
	var c2 := Registro.obter("conjuntos", cid).duplicate(true)
	var nv: Dictionary = (c2["niveis"] as Array)[idx]
	var alvo: Dictionary = nv
	if grupo != "":
		if not nv.has(grupo):
			nv[grupo] = {}
		alvo = nv[grupo]
	if valor == null or (valor is String and str(valor) == ""):
		alvo.erase(chave)
		if grupo != "" and alvo.is_empty():
			nv.erase(grupo)
	else:
		alvo[chave] = valor
	_salvar("conjuntos", c2, "Nível do conjunto")
	if recarregar:
		_montar()


# ================================================================ lugares do corpo

## Slots: os padrões e os do criador ("slots personalizados"). Cada um aceita
## tipos de peça; dois anéis = dois slots que aceitam "anel".
func _montar_slots() -> void:
	var rol := ScrollContainer.new()
	rol.set_anchors_preset(Control.PRESET_FULL_RECT)
	rol.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_box.add_child(rol)
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rol.add_child(v)
	var dica := Label.new()
	dica.text = "Cada lugar aceita tipos de peça (o \"Onde se veste\" do item). Um tipo novo aqui aparece no editor de itens."
	dica.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(dica)
	var novo := Button.new()
	novo.text = "+ Novo lugar"
	novo.pressed.connect(func() -> void:
		var id := Registro.novo_id("slots", "lugar novo")
		_garantir_slots()
		_salvar("slots", {"id": id, "nome": "Lugar novo", "aceita": [id], "ordem": 50}, "Novo lugar do corpo")
		_montar())
	v.add_child(novo)
	for s0: Dictionary in Inventario.slots():
		var sid := str(s0["id"])
		var h := HBoxContainer.new()
		var le := LineEdit.new()
		le.text = str(s0.get("nome", sid))
		le.custom_minimum_size = Vector2(180, 0)
		le.text_submitted.connect(func(t: String) -> void:
			_garantir_slots()
			var s2 := Registro.obter("slots", sid).duplicate(true)
			s2["nome"] = t
			_salvar("slots", s2, "Nome do lugar")
			_montar())
		h.add_child(le)
		var ac := LineEdit.new()
		ac.text = ", ".join(s0.get("aceita", [sid]) as Array)
		ac.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		ac.tooltip_text = "Tipos de peça aceitos, separados por vírgula"
		ac.text_submitted.connect(func(t: String) -> void:
			_garantir_slots()
			var s2 := Registro.obter("slots", sid).duplicate(true)
			s2["aceita"] = Array(t.split(",", false)).map(func(x: String) -> String: return x.strip_edges())
			_salvar("slots", s2, "Tipos aceitos")
			_montar())
		h.add_child(ac)
		var lid := Label.new()
		lid.text = sid
		lid.modulate = Color(1, 1, 1, 0.5)
		h.add_child(lid)
		v.add_child(h)


## Na primeira mudança, os slots padrões viram dados do Registro (para editar).
func _garantir_slots() -> void:
	if not Registro.todos("slots").is_empty():
		return
	for s: Dictionary in Inventario.SLOTS_PADRAO:
		Registro.registrar("slots", s.duplicate(true), true)


# ================================================================ loot

func _montar_loot() -> void:
	var el := EditorLoot.new()
	_box.add_child(el)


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
