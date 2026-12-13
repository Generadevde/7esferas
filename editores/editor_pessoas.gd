class_name EditorPessoas
extends Control
## Editor de pessoas (um modo só). No topo escolhe o que editar: Pessoas,
## Culturas, Personalidade, Falas, Profissões, Espécies, Bichos, Reinos
## (números da simulação e da economia) e Leis e crimes.
## Pessoas: lista à esquerda, o corpo em 3D no meio (frente, lado, costas) e
## as abas à direita: Aparência, Identidade, Comportamento, Habilidades,
## Equipamentos, Marcas, Rotina e Renome e legado (com a crônica da pessoa).

const SECOES := [["pessoas", "Pessoas"], ["culturas", "Culturas"], ["personalidade", "Personalidade"], ["falas", "Falas"],
	["profissoes", "Profissões"], ["especies", "Espécies"], ["bichos", "Bichos"], ["reinos", "Reinos"], ["leis", "Leis e crimes"], ["luta", "Regras da luta"], ["niveis", "Níveis dos bichos"], ["vida", "Vida e gerações"], ["vivencias", "Vivências"], ["diplomacia", "Diplomacia"], ["moedas", "Moedas"]]

var secao := "pessoas"
var atual := ""             # id do habitante sendo editado
var _corpo_area: Control
var _lista: VBoxContainer
var _dir: Control
var _vp: SubViewport
var _corpo: Corpo
var _giro := 0.0
var _secao_box: Control
var _busca_falas := ""
var _filtro_falas := {"reino": "", "perfil": "", "contexto": ""}
var _cultura_sel := "SOL"


func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)


func _ready() -> void:
	var v := VBoxContainer.new()
	v.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(v)
	var topo := HBoxContainer.new()
	v.add_child(topo)
	var g := ButtonGroup.new()
	for s: Array in SECOES:
		var b := Button.new()
		b.text = s[1]
		b.toggle_mode = true
		b.button_group = g
		b.button_pressed = s[0] == secao
		b.focus_mode = Control.FOCUS_NONE
		var id: String = s[0]
		b.pressed.connect(func() -> void:
			secao = id
			_montar())
		topo.add_child(b)
	_secao_box = Control.new()
	_secao_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(_secao_box)
	_montar()


func _limpar() -> void:
	for c: Node in _secao_box.get_children():
		c.queue_free()
	_corpo = null


func _montar() -> void:
	_limpar()
	match secao:
		"pessoas":
			_montar_pessoas()
		"culturas":
			_montar_culturas()
		"personalidade":
			_montar_personalidade()
		"falas":
			_montar_falas()
		"profissoes":
			_montar_simples("profissoes", [["nome", "Nome", "texto"], ["acao", "O que faz no turno (trabalhar, patrulhar, treinar)", "texto"],
				["estacoes", "Onde trabalha (funções das peças, separadas por vírgula)", "lista"], ["horario", "Horário (de, até)", "faixa"],
				["perfil_fala", "Voz nas falas (Adulto, Soldado, Comerciante)", "texto"], ["luta", "Encara briga", "bool"],
				["equipamento", "O que costuma vestir (ids de itens com chance, ex.: elmo_ferro:0.8)", "lista"]])
		"bichos":
			var eb := EditorBichos.new()
			_secao_box.add_child(eb)
		"reinos":
			_montar_simples("reinos", [["nome", "Nome", "texto"], ["tesouro", "Tesouro (ouro)", "numero"], ["comida", "Comida", "numero"],
				["exercito", "Exército", "numero"], ["populacao", "População", "numero"], ["animo", "Ânimo (0 a 1)", "numero"], ["imposto", "Imposto (0 a 1)", "numero"],
				["aceita_esferas", "Aceita gente destas outras esferas (vírgula)", "lista"], ["funcoes_proibidas", "Funções proibidas (ids, vírgula)", "lista"],
				["preco_regional", "Preço regional (1 = normal)", "numero"], ["taxa_comercio", "Taxa de comércio (0 a 1)", "numero"],
				["oferta_demanda", "Oferta e demanda (preço muda com a falta)", "bool"],
				["nome_moeda", "Como o ouro se chama aqui (vazio = ouro; o mesmo saldo)", "texto"],
				["moeda", "Moeda própria (id em Moedas; vazio = ouro)", "texto"]])
		"leis":
			_montar_leis()
		"luta":
			_montar_luta()
		"niveis":
			_painel_numeros("niveis", "Níveis dos bichos", "Níveis dos bichos (cada região sobe com os dias; no editor de mundo, cada região pode somar níveis)", CAMPOS_NIVEIS, NivelRegiao.regras(), func() -> void: pass)
		"vida":
			_montar_vida()
		"vivencias":
			_montar_vivencias()
		"diplomacia":
			_montar_diplomacia()
		"moedas":
			_montar_moedas()
		"especies":
			_montar_simples("especies", [["nome", "Nome", "texto"], ["descricao", "Descrição", "texto"], ["necessidades", "Necessidades (vírgula)", "lista"],
				["locomocao", "Locomoção (vírgula)", "lista"], ["maioridade", "Maioridade (anos)", "numero"], ["escala", "Tamanho", "numero"], ["vida_anos", "Vive (de, até anos)", "faixa"]])


# ================================================================ pessoas

func _montar_pessoas() -> void:
	var h := HSplitContainer.new()
	h.set_anchors_preset(Control.PRESET_FULL_RECT)
	_secao_box.add_child(h)
	var esq := VBoxContainer.new()
	esq.custom_minimum_size = Vector2(230, 0)
	h.add_child(esq)
	var nova := Button.new()
	nova.text = "+ Nova pessoa"
	nova.pressed.connect(_nova_pessoa)
	esq.add_child(nova)
	var rol := ScrollContainer.new()
	rol.size_flags_vertical = Control.SIZE_EXPAND_FILL
	esq.add_child(rol)
	_lista = VBoxContainer.new()
	_lista.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rol.add_child(_lista)
	var h2 := HSplitContainer.new()
	h.add_child(h2)
	var meio := VBoxContainer.new()
	meio.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	meio.custom_minimum_size = Vector2(300, 0)
	h2.add_child(meio)
	var cont := SubViewportContainer.new()
	cont.stretch = true
	cont.size_flags_vertical = Control.SIZE_EXPAND_FILL
	meio.add_child(cont)
	_vp = SubViewport.new()
	_vp.own_world_3d = true
	cont.add_child(_vp)
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color("1d1b18")
	e.ambient_light_color = Color("a89880")
	e.ambient_light_energy = 0.75
	env.environment = e
	_vp.add_child(env)
	var luz := DirectionalLight3D.new()
	luz.rotation_degrees = Vector3(-35, 30, 0)
	luz.light_color = Color("ffe3bd")
	_vp.add_child(luz)
	var cam := Camera3D.new()
	cam.fov = 32
	cam.look_at_from_position(Vector3(0, 1.0, 3.8), Vector3(0, 0.9, 0))
	_vp.add_child(cam)
	var vistas := HBoxContainer.new()
	vistas.alignment = BoxContainer.ALIGNMENT_CENTER
	meio.add_child(vistas)
	for par: Array in [["Frente", 0.0], ["Lado", PI * 0.5], ["Costas", PI]]:
		var b := Button.new()
		b.text = par[0]
		var ang: float = par[1]
		b.pressed.connect(func() -> void: _giro = ang)
		vistas.add_child(b)
	_dir = ScrollContainer.new()
	_dir.custom_minimum_size = Vector2(380, 0)
	(_dir as ScrollContainer).horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	h2.add_child(_dir)
	_preencher_lista()
	if atual == "" and not Registro.todos("habitantes").is_empty():
		atual = str(Registro.todos("habitantes")[0]["id"])
	_mostrar_pessoa()


func _preencher_lista() -> void:
	for c: Node in _lista.get_children():
		c.queue_free()
	var todos := Registro.todos("habitantes")
	todos.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return str(a["ficha"].get("nome", "")) < str(b["ficha"].get("nome", "")))
	for d: Dictionary in todos:
		var b := Button.new()
		var f: Dictionary = d.get("ficha", {})
		b.text = "%s (%d)" % [f.get("nome", "?"), int(Idade.anos(f))]
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.toggle_mode = true
		b.button_pressed = str(d["id"]) == atual
		var id := str(d["id"])
		b.pressed.connect(func() -> void:
			atual = id
			_preencher_lista()
			_mostrar_pessoa())
		_lista.add_child(b)
	if todos.is_empty():
		var l := Label.new()
		l.text = "Ninguém ainda. Crie aqui ou ponha moradores no editor de mundo."
		l.autowrap_mode = TextServer.AUTOWRAP_WORD
		_lista.add_child(l)


func _nova_pessoa() -> void:
	var f := GeradorPessoas.gerar(randi(), {"idade": 25.0})
	f.erase("idade")
	var d := {"id": Registro.novo_id("habitantes", str(f["nome"])), "ficha": f, "pos": [0, 0, 0]}
	Comandos.executar("Nova pessoa", func() -> void: Registro.registrar("habitantes", d, true), func() -> void: Registro.remover("habitantes", str(d["id"])))
	atual = str(d["id"])
	_preencher_lista()
	_mostrar_pessoa()


func _def() -> Dictionary:
	return Registro.obter("habitantes", atual).duplicate(true) if Registro.existe("habitantes", atual) else {}


func _salvar_ficha(f: Dictionary, desc := "Pessoa") -> void:
	var antes := _def()
	if antes.is_empty():
		return
	var depois := antes.duplicate(true)
	depois["ficha"] = f.duplicate(true)
	Comandos.executar(desc, func() -> void: Registro.registrar("habitantes", depois, true), func() -> void: Registro.registrar("habitantes", antes, true))


func _mostrar_pessoa() -> void:
	for c: Node in _dir.get_children():
		c.queue_free()
	if _corpo:
		_corpo.queue_free()
		_corpo = null
	var d := _def()
	if d.is_empty():
		return
	var f: Dictionary = d["ficha"]
	_corpo = Corpo.criar(f.get("aparencia", {}))
	var anos := Idade.anos(f)
	var esc := 1.0 if anos >= 17.0 else clampf(0.5 + anos / 17.0 * 0.48, 0.5, 0.98)
	_corpo.scale = Vector3.ONE * esc
	_vp.add_child(_corpo)
	_corpo.tocar("parado", 0.0)
	var abas := TabContainer.new()
	abas.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	abas.custom_minimum_size = Vector2(360, 600)
	_dir.add_child(abas)
	_aba_aparencia(abas, f)
	_aba_identidade(abas, f, d)
	_aba_comportamento(abas, f)
	_aba_habilidades(abas, f)
	_aba_equipamentos(abas, f)
	_aba_marcas(abas, f)
	_aba_rotina(abas, f)
	_aba_renome(abas, f)


func _aba(abas: TabContainer, nome: String) -> VBoxContainer:
	var v := VBoxContainer.new()
	v.name = nome
	v.add_theme_constant_override("separation", 4)
	abas.add_child(v)
	return v


func _rotulo(v: Control, t: String) -> void:
	var l := Label.new()
	l.text = t
	l.add_theme_color_override("font_color", Color(0.8, 0.77, 0.7))
	v.add_child(l)


func _opcoes(v: Control, titulo: String, itens: Array, atual_v: String, ao_mudar: Callable) -> void:
	_rotulo(v, titulo)
	var op := OptionButton.new()
	var sel := 0
	for it: Array in itens:
		op.add_item(str(it[1]))
		op.set_item_metadata(op.item_count - 1, str(it[0]))
		if str(it[0]) == atual_v:
			sel = op.item_count - 1
	if op.item_count > 0:
		op.select(sel)
	op.item_selected.connect(func(i: int) -> void: ao_mudar.call(str(op.get_item_metadata(i))))
	v.add_child(op)


func _numero(v: Control, titulo: String, valor: float, mn: float, mx: float, passo: float, ao_mudar: Callable) -> void:
	_rotulo(v, titulo)
	var s := SpinBox.new()
	s.min_value = mn
	s.max_value = mx
	s.step = passo
	s.value = valor
	s.value_changed.connect(ao_mudar)
	v.add_child(s)


func _texto(v: Control, titulo: String, valor: String, ao_mudar: Callable, longo := false) -> void:
	_rotulo(v, titulo)
	if longo:
		var te := TextEdit.new()
		te.text = valor
		te.custom_minimum_size = Vector2(0, 90)
		te.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
		te.focus_exited.connect(func() -> void: ao_mudar.call(te.text))
		v.add_child(te)
		return
	var le := LineEdit.new()
	le.text = valor
	le.text_submitted.connect(func(t: String) -> void: ao_mudar.call(t))
	le.focus_exited.connect(func() -> void:
		if le.text != valor:
			ao_mudar.call(le.text))
	v.add_child(le)


func _aba_aparencia(abas: TabContainer, f: Dictionary) -> void:
	var v := _aba(abas, "Aparência")
	var ap: Dictionary = f.get("aparencia", {})
	var mudar := func(k: String, val: Variant) -> void:
		var f2 := f.duplicate(true)
		var a2: Dictionary = f2.get("aparencia", {})
		a2[k] = val
		if k == "sexo":
			f2["sexo"] = val
			a2["partes"] = ((GeradorPessoas.PECAS if val == "Male" else GeradorPessoas.PECAS_F)[str(a2.get("traje", "Peasant"))] as Array).duplicate()
			var cab: Array = GeradorPessoas.CABELOS_H if val == "Male" else GeradorPessoas.CABELOS_M
			if not cab.has(str(a2.get("cabelo", ""))):
				a2["cabelo"] = cab[0]
		if k == "traje":
			a2["partes"] = ((GeradorPessoas.PECAS if str(a2.get("sexo", "Male")) == "Male" else GeradorPessoas.PECAS_F)[val] as Array).duplicate()
		f2["aparencia"] = a2
		_salvar_ficha(f2, "Aparência")
		_mostrar_pessoa()
	_opcoes(v, "Corpo", [["Male", "Homem"], ["Female", "Mulher"]], str(ap.get("sexo", f.get("sexo", "Male"))), func(x: String) -> void: mudar.call("sexo", x))
	_opcoes(v, "Roupa", [["Peasant", "Camponês"], ["Ranger", "Viajante"]], str(ap.get("traje", "Peasant")), func(x: String) -> void: mudar.call("traje", x))
	var cabs: Array = GeradorPessoas.CABELOS_H if str(ap.get("sexo", "Male")) == "Male" else GeradorPessoas.CABELOS_M
	_opcoes(v, "Cabelo", cabs.map(func(c: String) -> Array: return [c, c.trim_prefix("Hair_") if c != "" else "Careca"]), str(ap.get("cabelo", "")), func(x: String) -> void: mudar.call("cabelo", x))
	_rotulo(v, "Cor do cabelo")
	var cor := ColorPickerButton.new()
	cor.color = Color.html(str(ap.get("cor_cabelo", "3a281c")))
	cor.custom_minimum_size = Vector2(0, 30)
	cor.popup_closed.connect(func() -> void: mudar.call("cor_cabelo", cor.color.to_html(false)))
	v.add_child(cor)
	_numero(v, "Idade (anos)", snappedf(Idade.anos(f), 1.0), 0, 120, 1, func(x: float) -> void:
		var f3 := f.duplicate(true)
		f3["nascimento"] = Idade.nascimento_para(x)
		_salvar_ficha(f3, "Idade")
		_mostrar_pessoa())
	var sortear := Button.new()
	sortear.text = "Sortear aparência"
	sortear.pressed.connect(func() -> void:
		var g := GeradorPessoas.gerar(randi(), {"sexo": str(ap.get("sexo", "Male")), "idade": Idade.anos(f)})
		var f4 := f.duplicate(true)
		f4["aparencia"] = g["aparencia"]
		_salvar_ficha(f4, "Aparência")
		_mostrar_pessoa())
	v.add_child(sortear)


func _aba_identidade(abas: TabContainer, f: Dictionary, d: Dictionary) -> void:
	var v := _aba(abas, "Identidade")
	var mudar := func(k: String, val: Variant) -> void:
		var f2 := f.duplicate(true)
		f2[k] = val
		if k == "cultura" and not bool(f2.get("fora_da_lei", false)):
			f2["esfera"] = str(Registro.obter("culturas", str(val)).get("esfera_id", f2.get("esfera", "")))
			f2["reino"] = str(val)
		_salvar_ficha(f2, "Identidade")
		_mostrar_pessoa()
	_texto(v, "Nome", str(f.get("nome", "")), func(x: String) -> void: mudar.call("nome", x))
	_texto(v, "Título", str(f.get("titulo", "")), func(x: String) -> void: mudar.call("titulo", x))
	_opcoes(v, "Cultura (o reino vem da esfera)", Registro.todos("culturas").map(func(c: Dictionary) -> Array: return [str(c["id"]), "%s — %s" % [c.get("nome", ""), c.get("esfera_id", "")]]),
		str(f.get("cultura", "")), func(x: String) -> void: mudar.call("cultura", x))
	var fl := CheckBox.new()
	fl.text = "Fora da lei (pode ser de qualquer esfera)"
	fl.button_pressed = bool(f.get("fora_da_lei", false))
	fl.toggled.connect(func(x: bool) -> void: mudar.call("fora_da_lei", x))
	v.add_child(fl)
	if bool(f.get("fora_da_lei", false)):
		_opcoes(v, "Esfera", Registro.todos("esferas").map(func(e: Dictionary) -> Array: return [str(e["id"]), str(e.get("nome", e["id"]))]), str(f.get("esfera", "")), func(x: String) -> void: mudar.call("esfera", x))
	else:
		_rotulo(v, "Esfera: %s (da cultura)" % f.get("esfera", ""))
	_opcoes(v, "Profissão", Registro.todos("profissoes").map(func(p: Dictionary) -> Array: return [str(p["id"]), str(p.get("nome", p["id"]))]), str(f.get("profissao", "sem_oficio")), func(x: String) -> void: mudar.call("profissao", x))
	var lojas: Array = [["", "Pela profissão"]]
	for l: Dictionary in Registro.todos("lojas"):
		lojas.append([str(l["id"]), str(l.get("nome", l["id"]))])
	_opcoes(v, "Loja (o que vende e os serviços)", lojas, str(f.get("loja", "")), func(x: String) -> void: mudar.call("loja", x))
	_opcoes(v, "Espécie", Registro.todos("especies").map(func(e: Dictionary) -> Array: return [str(e["id"]), str(e.get("nome", e["id"]))]), str(f.get("especie", "humano")), func(x: String) -> void: mudar.call("especie", x))
	_texto(v, "História", str(f.get("historia", "")), func(x: String) -> void: mudar.call("historia", x), true)
	var casa: Dictionary = d.get("casa", {})
	_rotulo(v, "Mora em: %s" % (Registro.obter("construcoes", str(casa.get("c", ""))).get("nome", "—") if not casa.is_empty() else "— (sem casa)"))
	var trab: Dictionary = d.get("trabalho", {})
	_rotulo(v, "Trabalha em: %s" % (Registro.obter("construcoes", str(trab.get("c", ""))).get("nome", "—") if not trab.is_empty() else "—"))
	var x := Button.new()
	x.text = "Tirar esta pessoa do mundo"
	x.pressed.connect(func() -> void:
		var dd := _def()
		Comandos.executar("Tirar pessoa", func() -> void: Registro.remover("habitantes", atual), func() -> void: Registro.registrar("habitantes", dd, true))
		atual = ""
		_montar())
	v.add_child(x)


func _aba_comportamento(abas: TabContainer, f: Dictionary) -> void:
	var v := _aba(abas, "Comportamento")
	_rotulo(v, "Os traços pesam nas decisões, mas não decidem sozinhos.")
	var p: Dictionary = f.get("personalidade", {})
	for t: Dictionary in Registro.todos("personalidade"):
		var id := str(t["id"])
		var h := HBoxContainer.new()
		var l := Label.new()
		l.text = str(t.get("nome", id))
		l.custom_minimum_size = Vector2(120, 0)
		l.tooltip_text = str(t.get("descricao", ""))
		h.add_child(l)
		var s := HSlider.new()
		s.min_value = 0.0
		s.max_value = 1.0
		s.step = 0.01
		s.value = float(p.get(id, 0.5))
		s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var val := Label.new()
		val.text = "%.2f" % s.value
		val.custom_minimum_size = Vector2(40, 0)
		s.value_changed.connect(func(x: float) -> void: val.text = "%.2f" % x)
		s.drag_ended.connect(func(_m: bool) -> void:
			var f2 := f.duplicate(true)
			var p2: Dictionary = f2.get("personalidade", {})
			p2[id] = snappedf(s.value, 0.01)
			f2["personalidade"] = p2
			_salvar_ficha(f2, "Personalidade"))
		h.add_child(s)
		h.add_child(val)
		v.add_child(h)
	var b := Button.new()
	b.text = "Sortear pela distribuição"
	b.pressed.connect(func() -> void:
		var rng := RandomNumberGenerator.new()
		rng.randomize()
		var f3 := f.duplicate(true)
		f3["personalidade"] = GeradorPessoas.personalidade(rng)
		_salvar_ficha(f3, "Personalidade")
		_mostrar_pessoa())
	v.add_child(b)


func _aba_habilidades(abas: TabContainer, f: Dictionary) -> void:
	var v := _aba(abas, "Habilidades")
	_numero(v, "Nível", float(f.get("nivel", 1)), 1, 200, 1, func(x: float) -> void:
		var g := GeradorPessoas.gerar(int(f.get("semente", 1)), {"nivel": int(x), "esfera": str(f.get("esfera", ""))})
		var f2 := f.duplicate(true)
		f2["nivel"] = int(x)
		if g.has("atributos_base"):
			f2["atributos_base"] = g["atributos_base"]
		else:
			f2.erase("atributos_base")
		_salvar_ficha(f2, "Nível"))
	_rotulo(v, "Magias que já sabe (da esfera dela)")
	var sabe: Array = f.get("magias", [])
	for m: Dictionary in Registro.todos("magias"):
		if str(m.get("esfera", "")) != str(f.get("esfera", "")):
			continue
		var cb := CheckBox.new()
		cb.text = str(m.get("nome", m["id"]))
		cb.button_pressed = sabe.has(str(m["id"]))
		var mid := str(m["id"])
		cb.toggled.connect(func(x: bool) -> void:
			var f2 := f.duplicate(true)
			var s2: Array = (f2.get("magias", []) as Array).duplicate()
			if x and not s2.has(mid):
				s2.append(mid)
			elif not x:
				s2.erase(mid)
			f2["magias"] = s2
			_salvar_ficha(f2, "Magias"))
		v.add_child(cb)


func _aba_equipamentos(abas: TabContainer, f: Dictionary) -> void:
	var v := _aba(abas, "Equipamentos")
	_rotulo(v, "O que a pessoa veste e carrega (os itens vêm do editor de itens)")
	var eq: Dictionary = f.get("equip", {})
	for sd: Dictionary in Inventario.slots():
		var slot := str(sd["id"])
		var aceita: Array = sd.get("aceita", [slot])
		var h := HBoxContainer.new()
		var l := Label.new()
		l.text = str(sd.get("nome", slot))
		l.custom_minimum_size = Vector2(120, 0)
		h.add_child(l)
		var op := OptionButton.new()
		op.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		op.add_item("— nada —")
		op.set_item_metadata(0, "")
		var sel := 0
		for it: Dictionary in Registro.todos("itens"):
			if aceita.has(str(it.get("slot", ""))) or (slot == "arma" and str(it.get("tipo", "")) == "arma" and str(it.get("slot", "")) == ""):
				op.add_item(str(it.get("nome", it["id"])))
				op.set_item_metadata(op.item_count - 1, str(it["id"]))
				if str(eq.get(slot, "")) == str(it["id"]):
					sel = op.item_count - 1
		op.select(sel)
		var s2 := slot
		op.item_selected.connect(func(i: int) -> void:
			var f2 := f.duplicate(true)
			var e2: Dictionary = (f2.get("equip", {}) as Dictionary).duplicate()
			var novo := str(op.get_item_metadata(i))
			if novo == "":
				e2.erase(s2)
			else:
				e2[s2] = novo
			f2["equip"] = e2
			_salvar_ficha(f2, "Equipamento"))
		h.add_child(op)
		v.add_child(h)


func _aba_marcas(abas: TabContainer, f: Dictionary) -> void:
	var v := _aba(abas, "Marcas")
	_rotulo(v, "Marcas que a pessoa já sabe pôr (magias com a peça Marcar)")
	var sabe: Array = f.get("magias", [])
	var achou := false
	for m: Dictionary in Registro.todos("magias"):
		var tem := false
		for pc: Dictionary in m.get("pecas", []):
			if str(pc.get("tipo", "")) == "marcar":
				tem = true
		if not tem:
			continue
		achou = true
		var cb := CheckBox.new()
		cb.text = "%s (%s)" % [m.get("nome", m["id"]), m.get("esfera", "")]
		cb.button_pressed = sabe.has(str(m["id"]))
		var mid := str(m["id"])
		cb.toggled.connect(func(x: bool) -> void:
			var f2 := f.duplicate(true)
			var s2: Array = (f2.get("magias", []) as Array).duplicate()
			if x and not s2.has(mid):
				s2.append(mid)
			elif not x:
				s2.erase(mid)
			f2["magias"] = s2
			_salvar_ficha(f2, "Marcas"))
		v.add_child(cb)
	if not achou:
		_rotulo(v, "Nenhuma magia de Marca ainda.")


func _aba_rotina(abas: TabContainer, f: Dictionary) -> void:
	var v := _aba(abas, "Rotina")
	_rotulo(v, "Vazio = segue a profissão. A pessoa ainda decide pela fome, sono e perigo.")
	var r: Dictionary = f.get("rotina", {})
	var prof := Registro.obter("profissoes", str(f.get("profissao", ""))) if Registro.existe("profissoes", str(f.get("profissao", ""))) else {}
	var hor: Array = r.get("trabalho", prof.get("horario", [8, 17]))
	var mudar := func(k: String, val: Variant) -> void:
		var f2 := f.duplicate(true)
		var r2: Dictionary = f2.get("rotina", {})
		r2[k] = val
		f2["rotina"] = r2
		_salvar_ficha(f2, "Rotina")
	_numero(v, "Começa a trabalhar (hora)", float(hor[0]), 0, 24, 0.5, func(x: float) -> void: mudar.call("trabalho", [x, float(hor[1])]))
	_numero(v, "Para de trabalhar (hora)", float(hor[1]), 0, 24, 0.5, func(x: float) -> void: mudar.call("trabalho", [float(hor[0]), x]))
	_numero(v, "Vai dormir (hora)", float(r.get("dormir", 21.5)), 0, 24, 0.5, func(x: float) -> void: mudar.call("dormir", x))
	_numero(v, "Acorda (hora)", float(r.get("acordar", 5.5)), 0, 24, 0.5, func(x: float) -> void: mudar.call("acordar", x))


func _aba_renome(abas: TabContainer, f: Dictionary) -> void:
	var v := _aba(abas, "Renome e legado")
	var rv := float(f.get("renome", 0.0))
	_numero(v, "Renome (%s)" % Renome.faixa(rv), rv, 0, 1000000, 10, func(x: float) -> void:
		var f2 := f.duplicate(true)
		f2["renome"] = x
		_salvar_ficha(f2, "Renome"))
	_rotulo(v, "Títulos")
	var ts: Array = f.get("titulos", [])
	for t: Dictionary in Registro.todos("titulos"):
		var cb := CheckBox.new()
		cb.text = str(t.get("nome", t["id"]))
		cb.button_pressed = ts.has(str(t["id"]))
		var tid := str(t["id"])
		cb.toggled.connect(func(x: bool) -> void:
			var f2 := f.duplicate(true)
			var t2: Array = (f2.get("titulos", []) as Array).duplicate()
			if x and not t2.has(tid):
				t2.append(tid)
			elif not x:
				t2.erase(tid)
			f2["titulos"] = t2
			_salvar_ficha(f2, "Títulos"))
		v.add_child(cb)
	_rotulo(v, "Crônica (o que se sabe desta pessoa)")
	var cr := RichTextLabel.new()
	cr.fit_content = true
	cr.custom_minimum_size = Vector2(0, 80)
	var linhas: Array = []
	for e: Dictionary in Cronica.sobre(atual):
		linhas.append("%s — %s" % [e.get("data", ""), e.get("texto", "")])
	cr.text = "\n".join(linhas) if not linhas.is_empty() else "Nada registrado ainda."
	v.add_child(cr)


func _process(delta: float) -> void:
	if _corpo and is_instance_valid(_corpo):
		_corpo.rotation.y = lerp_angle(_corpo.rotation.y, _giro, clampf(delta * 6.0, 0.0, 1.0))


# ================================================================ culturas

func _montar_culturas() -> void:
	var h := HSplitContainer.new()
	h.set_anchors_preset(Control.PRESET_FULL_RECT)
	_secao_box.add_child(h)
	var esq := VBoxContainer.new()
	esq.custom_minimum_size = Vector2(200, 0)
	h.add_child(esq)
	for c: Dictionary in Registro.todos("culturas"):
		var b := Button.new()
		b.text = str(c.get("nome", c["id"]))
		b.toggle_mode = true
		b.button_pressed = str(c["id"]) == _cultura_sel
		b.add_theme_color_override("font_color", Config.cor_esfera(str(c.get("esfera_id", ""))).lightened(0.3))
		var id := str(c["id"])
		b.pressed.connect(func() -> void:
			_cultura_sel = id
			_montar())
		esq.add_child(b)
	var rol := ScrollContainer.new()
	rol.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rol.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	h.add_child(rol)
	var cols := HBoxContainer.new()
	cols.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cols.add_theme_constant_override("separation", 20)
	rol.add_child(cols)
	var c := Registro.obter("culturas", _cultura_sel).duplicate(true)
	if c.is_empty():
		return
	var mudar := func(k: String, val: Variant) -> void:
		var antes := Registro.obter("culturas", _cultura_sel).duplicate(true)
		var depois := antes.duplicate(true)
		depois[k] = val
		Comandos.executar("Cultura", func() -> void: Registro.registrar("culturas", depois, true), func() -> void: Registro.registrar("culturas", antes, true))
	var v1 := VBoxContainer.new()
	v1.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cols.add_child(v1)
	v1.add_child(Config.titulo("Identidade", 18))
	for par: Array in [["nome", "Nome do povo"], ["reino_nome", "Reino"], ["capital", "Capital"], ["regiao", "Região"]]:
		var k: String = par[0]
		_texto(v1, str(par[1]), str(c.get(k, "")), func(x: String) -> void: mudar.call(k, x))
	_opcoes(v1, "Esfera do reino", Registro.todos("esferas").map(func(e: Dictionary) -> Array: return [str(e["id"]), str(e.get("nome", e["id"]))]), str(c.get("esfera_id", "")), func(x: String) -> void: mudar.call("esfera_id", x))
	_texto(v1, "Descrição", str(c.get("descricao", "")), func(x: String) -> void: mudar.call("descricao", x), true)
	v1.add_child(Config.titulo("Povo e roupas", 18))
	var pal := HBoxContainer.new()
	var paleta: Array = c.get("paleta", [])
	for i in paleta.size():
		var cb := ColorPickerButton.new()
		cb.color = Color.html(str(paleta[i]))
		cb.custom_minimum_size = Vector2(44, 30)
		var idx := i
		cb.popup_closed.connect(func() -> void:
			var p2: Array = (Registro.obter("culturas", _cultura_sel).get("paleta", []) as Array).duplicate()
			p2[idx] = cb.color.to_html(false)
			mudar.call("paleta", p2))
		pal.add_child(cb)
	v1.add_child(pal)
	var v2 := VBoxContainer.new()
	v2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cols.add_child(v2)
	v2.add_child(Config.titulo("Voz e linguagem", 18))
	_texto(v2, "Saudação", str(c.get("saudacao", "")), func(x: String) -> void: mudar.call("saudacao", x))
	_texto(v2, "Provérbio", str(c.get("proverbio", "")), func(x: String) -> void: mudar.call("proverbio", x))
	_texto(v2, "Nomes (vírgula)", ", ".join(c.get("nomes", [])), func(x: String) -> void:
		mudar.call("nomes", Array(x.split(",")).map(func(s: String) -> String: return s.strip_edges()).filter(func(s: String) -> bool: return s != "")))
	v2.add_child(Config.titulo("Costumes", 18))
	for par2: Array in [["comida", "Comida"], ["festa", "Festa"], ["material", "Material"], ["oficio", "Ofício"], ["guilda", "Guilda"], ["guarda", "Guarda"], ["marco", "Marco"], ["lenda", "Lenda"], ["perigo", "Perigo"]]:
		var k2: String = par2[0]
		_texto(v2, str(par2[1]), str(c.get(k2, "")), func(x: String) -> void: mudar.call(k2, x))
	# prévia: as 5 vozes, com nome e uma fala de cada
	var v3 := VBoxContainer.new()
	v3.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cols.add_child(v3)
	v3.add_child(Config.titulo("Prévia: 5 perfis", 18))
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(_cultura_sel)
	for perfil: Array in [["Criança", 9.0, "sem_oficio"], ["Adulto", 32.0, "lavrador"], ["Idoso", 70.0, "sem_oficio"], ["Soldado", 28.0, "soldado"], ["Comerciante", 40.0, "comerciante"]]:
		var g := GeradorPessoas.gerar(rng.randi(), {"esfera": str(c.get("esfera_id", "")), "idade": float(perfil[1]), "profissao": str(perfil[2])})
		g["cultura"] = _cultura_sel
		var fala := Falas.escolher(g, ["social", "rotina", "oficio"], {}, rng)
		var l := RichTextLabel.new()
		l.bbcode_enabled = true
		l.fit_content = true
		l.text = "[b]%s[/b] — %s, %d anos\n[color=#f0dfb0]“%s”[/color]" % [perfil[0], g.get("nome", ""), int(perfil[1]), fala.get("texto", "…")]
		v3.add_child(l)


# ================================================================ personalidade

func _montar_personalidade() -> void:
	var rol := ScrollContainer.new()
	rol.set_anchors_preset(Control.PRESET_FULL_RECT)
	_secao_box.add_child(rol)
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rol.add_child(v)
	v.add_child(Config.titulo("Como os traços são sorteados (média e espalhamento)", 18))
	var rng := RandomNumberGenerator.new()
	for t: Dictionary in Registro.todos("personalidade"):
		var id := str(t["id"])
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 10)
		var l := Label.new()
		l.text = str(t.get("nome", id))
		l.custom_minimum_size = Vector2(130, 0)
		l.tooltip_text = str(t.get("descricao", ""))
		h.add_child(l)
		var mudar := func(k: String, x: float) -> void:
			var antes := Registro.obter("personalidade", id).duplicate(true)
			var depois := antes.duplicate(true)
			depois[k] = x
			Comandos.executar("Traço", func() -> void: Registro.registrar("personalidade", depois, true), func() -> void: Registro.registrar("personalidade", antes, true))
		for par: Array in [["media", "média"], ["desvio", "espalha"], ["min", "mín"], ["max", "máx"]]:
			var k: String = par[0]
			var s := SpinBox.new()
			s.min_value = 0
			s.max_value = 1
			s.step = 0.01
			s.value = float(t.get(k, 0.5))
			s.prefix = str(par[1])
			s.value_changed.connect(func(x: float) -> void: mudar.call(k, x))
			h.add_child(s)
		# histograma de 200 pessoas sorteadas
		var hist := Control.new()
		hist.custom_minimum_size = Vector2(180, 30)
		var baldes := PackedInt32Array()
		baldes.resize(10)
		rng.seed = hash(id)
		for i in 200:
			var x := clampf(rng.randfn(float(t.get("media", 0.5)), float(t.get("desvio", 0.2))), float(t.get("min", 0.0)), float(t.get("max", 1.0)))
			baldes[mini(9, int(x * 10.0))] += 1
		hist.draw.connect(func() -> void:
			var mx := 1
			for b: int in baldes:
				mx = maxi(mx, b)
			for i2 in 10:
				var alt := float(baldes[i2]) / mx * 28.0
				hist.draw_rect(Rect2(i2 * 18, 30 - alt, 15, alt), Config.DOURADO.darkened(0.2)))
		h.add_child(hist)
		v.add_child(h)


# ================================================================ falas

func _montar_falas() -> void:
	var v := VBoxContainer.new()
	v.set_anchors_preset(Control.PRESET_FULL_RECT)
	_secao_box.add_child(v)
	var filtros := HBoxContainer.new()
	v.add_child(filtros)
	var busca := LineEdit.new()
	busca.placeholder_text = "Procurar texto ou ID…"
	busca.text = _busca_falas
	busca.custom_minimum_size = Vector2(240, 0)
	busca.text_submitted.connect(func(t: String) -> void:
		_busca_falas = t
		_montar())
	filtros.add_child(busca)
	for par: Array in [["reino", ["", "SOL", "FER", "VER", "ANC", "PEC", "ESP", "TEM"]], ["perfil", ["", "Criança", "Adulto", "Idoso", "Soldado", "Comerciante"]],
		["contexto", ["", "social", "rotina", "oficio", "magia", "perigo", "ruinas", "relacoes", "comercio", "viagem", "memoria"]]]:
		var k: String = par[0]
		var op := OptionButton.new()
		for x: String in par[1]:
			op.add_item(x if x != "" else "(%s: todos)" % k)
		op.select(maxi(0, (par[1] as Array).find(str(_filtro_falas[k]))))
		var lista: Array = par[1]
		op.item_selected.connect(func(i: int) -> void:
			_filtro_falas[k] = lista[i]
			_montar())
		filtros.add_child(op)
	var rol := ScrollContainer.new()
	rol.size_flags_vertical = Control.SIZE_EXPAND_FILL
	rol.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(rol)
	var lista_v := VBoxContainer.new()
	lista_v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rol.add_child(lista_v)
	var n := 0
	for f: Dictionary in Registro.todos("falas"):
		if _filtro_falas["reino"] != "" and str(f.get("reino", "")) != _filtro_falas["reino"]:
			continue
		if _filtro_falas["perfil"] != "" and str(f.get("perfil", "")) != _filtro_falas["perfil"]:
			continue
		if _filtro_falas["contexto"] != "" and str(f.get("contexto", "")) != _filtro_falas["contexto"]:
			continue
		if _busca_falas != "" and not (str(f.get("texto", "")).to_lower().contains(_busca_falas.to_lower()) or str(f["id"]).to_lower().contains(_busca_falas.to_lower())):
			continue
		n += 1
		if n > 120:
			break
		var h := HBoxContainer.new()
		var id := Label.new()
		id.text = str(f["id"])
		id.custom_minimum_size = Vector2(140, 0)
		id.add_theme_color_override("font_color", Color(0.6, 0.58, 0.52))
		h.add_child(id)
		var te := LineEdit.new()
		te.text = str(f.get("texto", ""))
		te.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var def := f
		te.text_submitted.connect(func(t: String) -> void:
			var antes := def.duplicate(true)
			var depois := def.duplicate(true)
			depois["texto"] = t
			Comandos.executar("Fala", func() -> void: Registro.registrar("falas", depois, true), func() -> void: Registro.registrar("falas", antes, true)))
		h.add_child(te)
		var peso := SpinBox.new()
		peso.min_value = 0
		peso.max_value = 10
		peso.step = 0.5
		peso.value = float(f.get("peso", 1.0))
		peso.prefix = "peso"
		peso.value_changed.connect(func(x: float) -> void:
			var d2 := def.duplicate(true)
			d2["peso"] = x
			Registro.registrar("falas", d2, true))
		h.add_child(peso)
		lista_v.add_child(h)
	var rodape := Label.new()
	rodape.text = "%s falas mostradas (até 120). Os IDs não mudam; editar aqui grava no projeto." % (str(n) if n <= 120 else "120+")
	v.add_child(rodape)


# ================================================================ simples

func _montar_simples(tipo: String, campos: Array, dentro: VBoxContainer = null) -> void:
	var v := dentro
	if v == null:
		var rol := ScrollContainer.new()
		rol.set_anchors_preset(Control.PRESET_FULL_RECT)
		rol.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		_secao_box.add_child(rol)
		v = VBoxContainer.new()
		v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		rol.add_child(v)
	for d: Dictionary in Registro.todos(tipo):
		if bool(d.get("bicho", false)):
			continue
		var caixa := VBoxContainer.new()
		v.add_child(Config.titulo(str(d.get("nome", d["id"])), 17))
		v.add_child(caixa)
		var def := d
		var mudar := func(k: String, val: Variant) -> void:
			var antes := Registro.obter(tipo, str(def["id"])).duplicate(true)
			var depois := antes.duplicate(true)
			depois[k] = val
			Comandos.executar("Editar", func() -> void: Registro.registrar(tipo, depois, true), func() -> void: Registro.registrar(tipo, antes, true))
		var g := GridContainer.new()
		g.columns = 2
		caixa.add_child(g)
		for c: Array in campos:
			var k: String = c[0]
			var l := Label.new()
			l.text = str(c[1])
			l.custom_minimum_size = Vector2(320, 0)
			g.add_child(l)
			match str(c[2]):
				"texto":
					var le := LineEdit.new()
					le.text = str(d.get(k, ""))
					le.custom_minimum_size = Vector2(280, 0)
					le.text_submitted.connect(func(t: String) -> void: mudar.call(k, t))
					g.add_child(le)
				"lista":
					var le2 := LineEdit.new()
					le2.text = ", ".join(d.get(k, []))
					le2.custom_minimum_size = Vector2(280, 0)
					le2.text_submitted.connect(func(t: String) -> void:
						mudar.call(k, Array(t.split(",")).map(func(s: String) -> String: return s.strip_edges()).filter(func(s: String) -> bool: return s != "")))
					g.add_child(le2)
				"numero":
					var sp := SpinBox.new()
					sp.max_value = 10000
					sp.step = 0.05
					sp.value = float(d.get(k, 0))
					sp.value_changed.connect(func(x: float) -> void: mudar.call(k, x))
					g.add_child(sp)
				"faixa":
					var hb := HBoxContainer.new()
					var fx: Array = d.get(k, [0, 0])
					for i in 2:
						var sp2 := SpinBox.new()
						sp2.max_value = 1000
						sp2.step = 0.5
						sp2.value = float(fx[i])
						var idx := i
						sp2.value_changed.connect(func(x: float) -> void:
							var f2: Array = (Registro.obter(tipo, str(def["id"])).get(k, [0, 0]) as Array).duplicate()
							f2[idx] = x
							mudar.call(k, f2))
						hb.add_child(sp2)
					g.add_child(hb)
				"bool":
					var cb := CheckBox.new()
					cb.button_pressed = bool(d.get(k, false))
					cb.toggled.connect(func(x: bool) -> void: mudar.call(k, x))
					g.add_child(cb)


# ================================================================ leis e crimes

## Leis: em cada reino, o que é crime (marcado) e, embaixo, cada crime com
## gravidade, multa e recompensa por quem fez.
## Os números da luta que valem para todo mundo (Rendicao.PADRAO):
## rendição, reforço, aparo perfeito, contra-ataque e luta montada.
const CAMPOS_LUTA := [
	["Rendição", ""],
	["render_vida", "Vida (parte, 0 a 1) em que pensa em se render ou fugir", 0.0, 1.0, 0.05],
	["rendido_seg", "Quanto tempo fica rendido se ninguém decide (s)", 5.0, 600.0, 5.0],
	["derrotado_seg", "Quanto tempo o derrotado fica no chão antes de levantar (s)", 10.0, 3600.0, 10.0],
	["raio_rendido", "Se quem venceu se afasta disto, fica livre (m)", 3.0, 60.0, 1.0],
	["pedir_alcance", "Até onde dá para pedir rendição (m)", 2.0, 40.0, 1.0],
	["pedir_espera", "Depois de recusar, espera para ouvir de novo (s)", 0.0, 120.0, 1.0],
	["segurar_render", "Segurar a tecla para o jogador se render (s)", 0.2, 3.0, 0.1],
	["bandido_leva", "Parte do ouro que o bandido leva de quem se rende (0 a 1)", 0.0, 1.0, 0.05],
	["Reforço", ""],
	["reforco_raio", "Até onde o pedido de ajuda é ouvido (m)", 5.0, 120.0, 1.0],
	["reforco_espera", "Tempo entre um pedido e outro (s)", 0.0, 300.0, 5.0],
	["Aparar", ""],
	["aparo_perfeito", "Janela do aparo perfeito (s)", 0.0, 0.22, 0.01],
	["aparo_perfeito_atordoa", "Quem foi aparado em cheio fica aberto (s)", 0.2, 4.0, 0.1],
	["aparo_perfeito_estamina", "Estamina que volta no aparo perfeito", 0.0, 100.0, 1.0],
	["contra_ataque", "Dano em quem está de guarda aberta (vezes)", 1.0, 4.0, 0.05],
	["Luta montada", ""],
	["montado_alcance", "Alcance a mais de quem bate montado (m)", 0.0, 3.0, 0.1],
	["montado_carga", "Dano a mais por m/s da montaria (parte)", 0.0, 0.3, 0.01],
	["montado_carga_max", "Máximo da carga (vezes)", 1.0, 4.0, 0.05],
	["montado_divide", "Parte do golpe que a montaria leva (0 a 1)", 0.0, 1.0, 0.05],
	["montado_queda", "Empurrão que derruba da montaria", 1.0, 30.0, 0.5],
]


const CAMPOS_NIVEIS := [
	["Como sobe", ""],
	["dias_por_nivel", "Dias do mundo para a região subir 1 nível", 1.0, 60.0, 1.0],
	["nivel_max", "Nível mais alto", 1.0, 200.0, 1.0],
	["domesticos", "Bichos mansos e de dono também sobem (0 = não, 1 = sim)", 0.0, 1.0, 1.0],
	["Quanto cada nível soma (sobre a espécie)", ""],
	["vida_max", "Vida (0,12 = +12% por nível)", 0.0, 1.0, 0.01],
	["forca", "Força", 0.0, 1.0, 0.01],
	["resistencia", "Resistência", 0.0, 1.0, 0.01],
	["defesa", "Defesa", 0.0, 1.0, 0.01],
	["agilidade", "Agilidade", 0.0, 1.0, 0.01],
	["percepcao", "Percepção", 0.0, 1.0, 0.01],
]


func _montar_luta() -> void:
	_painel_numeros("combate", "Regras da luta", "Regras da luta (valem para o jogador e para todos os NPCs)", CAMPOS_LUTA, Rendicao.regras(), Rendicao.esquecer_cache)


## Vida e gerações: casais, filhos, velhice, mestres e discípulos, desafios.
const CAMPOS_VIDA := [
	["Casais e filhos", ""],
	["idade_casar", "Idade para formar casal", 12.0, 60.0, 1.0],
	["casal_afinidade", "Afinidade dos dois para virar casal", 0.0, 100.0, 1.0],
	["casal_chance_dia", "Chance por dia de virar casal", 0.0, 1.0, 0.005],
	["idade_fertil.0", "Pode ter filho a partir de (anos)", 10.0, 60.0, 1.0],
	["idade_fertil.1", "Até (anos)", 10.0, 70.0, 1.0],
	["filho_chance_dia", "Chance por dia de um casal ter filho", 0.0, 0.05, 0.0002],
	["filho_intervalo_dias", "Mínimo de dias entre dois filhos", 0.0, 2000.0, 10.0],
	["max_filhos", "Máximo de filhos por casal", 0.0, 15.0, 1.0],
	["Velhice", ""],
	["velhice_inicio", "Começa a correr risco aos (anos)", 30.0, 150.0, 1.0],
	["velhice_risco", "Risco por ano nessa idade (0 a 1)", 0.0, 1.0, 0.005],
	["velhice_passo", "A cada tantos anos o risco quase triplica", 1.0, 40.0, 0.5],
	["velhice_max", "Ninguém passa de (anos)", 40.0, 300.0, 1.0],
	["Mestres e discípulos", ""],
	["mestre_discipulos", "Discípulos por mestre", 0.0, 20.0, 1.0],
	["discipulo_idade.0", "Discípulo a partir de (anos)", 5.0, 60.0, 1.0],
	["discipulo_idade.1", "Até (anos)", 5.0, 90.0, 1.0],
	["discipulo_chance_dia", "Chance por dia de o mestre aceitar alguém", 0.0, 1.0, 0.01],
	["discipulo_perto", "Até onde o mestre ensina (m)", 10.0, 3000.0, 10.0],
	["aprender_chance_dia", "Chance por dia de aprender uma função (× percepção/10)", 0.0, 1.0, 0.005],
	["formar_parte", "Se forma sabendo esta parte das funções do mestre", 0.1, 1.0, 0.05],
	["desconto_discipulo", "Preço da aula para o discípulo (vezes)", 0.0, 1.0, 0.05],
	["Desafios por posição", ""],
	["desafio_chance_dia", "Chance por dia de um candidato desafiar", 0.0, 1.0, 0.005],
	["desafio_forca", "Precisa ter esta parte da força de quem está no lugar", 0.1, 2.0, 0.05],
	["desafio_ambicao", "Ambição mínima para desafiar", 0.0, 1.0, 0.05],
	["desafio_orgulho", "Orgulho mínimo para desafiar", 0.0, 1.0, 0.05],
]


## O que a vida faz com o jeito das pessoas: cada vivência diz o evento, quem
## muda e quanto. Um traço não anda mais que 0,06 por dia.
func _montar_vivencias() -> void:
	var rol := ScrollContainer.new()
	rol.set_anchors_preset(Control.PRESET_FULL_RECT)
	rol.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_secao_box.add_child(rol)
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rol.add_child(v)
	v.add_child(Config.titulo("Vivências: o jeito das pessoas muda com o que elas vivem", 17))
	var ex := Label.new()
	ex.text = "Quando o evento acontece, quem muda e quanto (traço:quanto, ex.: coragem:0.02). \"Só se\" usa campo:valor do evento (ex.: cruel:true; * = tem). Quem: origem, alvo, familia_do_alvo, amigos_do_alvo, pais, ou outro campo do evento. O jogador não muda sozinho."
	ex.autowrap_mode = TextServer.AUTOWRAP_WORD
	ex.modulate = Color(1, 1, 1, 0.75)
	v.add_child(ex)
	var nova := Button.new()
	nova.text = "+ Nova vivência"
	nova.pressed.connect(func() -> void:
		var id := Registro.novo_id("vivencias", "vivencia")
		Comandos.executar("Nova vivência", func() -> void:
			Registro.registrar("vivencias", {"id": id, "nome": "Nova vivência", "evento": "derrota", "quem": "alvo", "se": [], "mudar": [], "ativo": true}, true), func() -> void:
			Registro.remover("vivencias", id))
		_montar())
	v.add_child(nova)
	_montar_simples("vivencias", [["evento", "Evento", "texto"], ["quem", "Quem muda", "texto"], ["se", "Só se (campo:valor, vírgula)", "lista"],
		["mudar", "Muda (traço:quanto, vírgula)", "lista"], ["ativo", "Ativa", "bool"]], v)


const CAMPOS_DIPLOMACIA := [
	["Estados (pela relação, de -100 a 100)", ""],
	["aliado", "Aliado a partir de", -100.0, 100.0, 1.0],
	["rival", "Rival abaixo de", -100.0, 100.0, 1.0],
	["hostil", "Hostil abaixo de (a guerra começa em -60)", -100.0, 100.0, 1.0],
	["Tratados (os reinos decidem sozinhos)", ""],
	["alianca_chance", "Chance por dia de fazer aliança", 0.0, 1.0, 0.01],
	["comercio_chance", "Chance por dia de abrir comércio", 0.0, 1.0, 0.01],
	["embaixada_chance", "Chance por dia de trocar embaixadas", 0.0, 1.0, 0.01],
	["embaixada_por_dia", "Embaixada sobe a relação por dia", 0.0, 10.0, 0.1],
	["comercio_por_dia", "Comércio rende por dia (parte da população)", 0.0, 0.05, 0.001],
	["tributo_parte", "Tributo: parte do tesouro por dia", 0.0, 0.5, 0.005],
	["tributo_dias", "Tributo dura (dias)", 1.0, 1000.0, 1.0],
	["paz_dias", "Paz garantida depois da guerra (dias)", 0.0, 1000.0, 1.0],
	["aliado_entra_chance", "Aliado entra na guerra (chance)", 0.0, 1.0, 0.05],
	["Batalhas perto do jogador", ""],
	["batalha_chance_hora", "Chance por hora, em terra de reino em guerra", 0.0, 1.0, 0.01],
	["batalha_distancia", "Distância do jogador (m)", 20.0, 200.0, 5.0],
	["batalha_perda_perdedor", "Exército que o perdedor perde (parte)", 0.0, 0.5, 0.005],
	["Caravanas", ""],
	["caravana_chance_dia", "Chance por dia de sair uma caravana", 0.0, 1.0, 0.05],
	["caravana_maximo", "Caravanas na estrada ao mesmo tempo", 0.0, 20.0, 1.0],
	["caravana_velocidade", "Velocidade (m por minuto do jogo)", 0.1, 20.0, 0.1],
	["caravana_saque_chance_hora", "Chance por hora de bandidos saquearem (longe)", 0.0, 1.0, 0.01],
]


## Diplomacia: como os reinos estão agora (no jogo aberto) e os números.
func _montar_diplomacia() -> void:
	var atuais := Diplomacia.regras()
	atuais.merge(Batalhas.regras().duplicate(), false)
	for k: String in Batalhas.PADRAO:
		atuais["batalha_" + k] = Batalhas.regras()[k]
	for k2: String in Caravanas.PADRAO:
		atuais["caravana_" + k2] = Caravanas.regras()[k2]
	_painel_numeros("diplomacia", "Diplomacia", "Diplomacia, batalhas e caravanas", CAMPOS_DIPLOMACIA, atuais, Callable())
	var soc := Sociedade.atual
	if soc == null:
		return
	var rol := _secao_box.get_child(_secao_box.get_child_count() - 1) as ScrollContainer
	var v := rol.get_child(0) as VBoxContainer
	v.add_child(Config.titulo("Agora, no jogo aberto", 15))
	var ids: Array = soc.reinos.keys()
	for i in ids.size():
		for j in range(i + 1, ids.size()):
			var a: String = ids[i]
			var b: String = ids[j]
			var l := Label.new()
			var ts: Array = soc.tratados.filter(func(t: Dictionary) -> bool: return (t["a"] == a and t["b"] == b) or (t["a"] == b and t["b"] == a)).map(func(t: Dictionary) -> String: return str(Diplomacia.TRATADOS.get(str(t["tipo"]), t["tipo"])))
			l.text = "%s × %s: %s (%.0f)%s" % [soc.reinos[a].get("nome", a), soc.reinos[b].get("nome", b), Diplomacia.NOMES.get(Diplomacia.estado(soc, a, b), ""),
				minf(soc.relacao(a, b), soc.relacao(b, a)), (" · " + ", ".join(ts)) if not ts.is_empty() else ""]
			v.add_child(l)


## Moedas: o ouro e as moedas próprias (opcionais) dos reinos.
func _montar_moedas() -> void:
	var rol := ScrollContainer.new()
	rol.set_anchors_preset(Control.PRESET_FULL_RECT)
	rol.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_secao_box.add_child(rol)
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rol.add_child(v)
	v.add_child(Config.titulo("Moedas", 17))
	var ex := Label.new()
	ex.text = "O padrão é uma moeda só, o ouro. Uma moeda com saldo próprio vale nos reinos que a escolhem (Reinos → Moeda própria): lá os preços aparecem nela, quem tem paga com ela e quem não tem paga em ouro na hora, com a taxa. Valor = quanto ouro vale uma moeda."
	ex.autowrap_mode = TextServer.AUTOWRAP_WORD
	ex.modulate = Color(1, 1, 1, 0.75)
	v.add_child(ex)
	var nova := Button.new()
	nova.text = "+ Nova moeda"
	nova.pressed.connect(func() -> void:
		var id := Registro.novo_id("moedas", "moeda")
		Comandos.executar("Nova moeda", func() -> void:
			Registro.registrar("moedas", {"id": id, "nome": "Nova moeda", "descricao": "", "valor": 1, "saldo_proprio": true, "taxa": 0.1, "limite": 0}, true), func() -> void:
			Registro.remover("moedas", id))
		_montar())
	v.add_child(nova)
	_montar_simples("moedas", [["nome", "Nome", "texto"], ["descricao", "Descrição", "texto"], ["valor", "Vale quanto ouro", "numero"],
		["saldo_proprio", "Saldo próprio (moeda separada)", "bool"], ["taxa", "Taxa de troca (0 a 1)", "numero"], ["limite", "Limite na carteira (0 = sem)", "numero"]], v)


func _montar_vida() -> void:
	var atuais := Geracoes.regras()
	atuais.merge(Discipulos.regras(), false)
	atuais.merge(Desafio.regras(), false)
	_painel_numeros("vida", "Vida e gerações", "Vida e gerações (casais, filhos, velhice, mestres, desafios)", CAMPOS_VIDA, atuais, Callable())


## Um painel de números de uma definição "padrao" (com desfazer). A chave
## "lista.0" mexe no item 0 de uma lista.
func _painel_numeros(categoria: String, nome: String, titulo: String, campos: Array, atuais: Dictionary, depois_de_mudar: Callable) -> void:
	var rol := ScrollContainer.new()
	rol.set_anchors_preset(Control.PRESET_FULL_RECT)
	rol.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_secao_box.add_child(rol)
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rol.add_child(v)
	v.add_child(Config.titulo(titulo, 17))
	for c: Array in campos:
		if str(c[1]) == "":
			v.add_child(Config.titulo(str(c[0]), 15))
			continue
		var h := HBoxContainer.new()
		var l := Label.new()
		l.text = str(c[1])
		l.custom_minimum_size = Vector2(460, 0)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD
		h.add_child(l)
		var sp := SpinBox.new()
		sp.min_value = float(c[2])
		sp.max_value = float(c[3])
		sp.step = float(c[4])
		var chave := str(c[0]).get_slice(".", 0)
		var idx := int(str(c[0]).get_slice(".", 1)) if str(c[0]).contains(".") else -1
		var atual: Variant = atuais.get(chave, 0.0)
		sp.value = float((atual as Array)[idx]) if idx >= 0 and atual is Array else float(atual)
		var desc := str(c[1])
		sp.value_changed.connect(func(val: float) -> void:
			var antes := Registro.obter(categoria, "padrao").duplicate(true)
			var depois := antes.duplicate(true) if not antes.is_empty() else atuais.duplicate(true)
			depois["id"] = "padrao"
			depois["nome"] = nome
			if idx >= 0:
				var lista: Array = (depois.get(chave, atuais.get(chave, [0.0, 0.0])) as Array).duplicate()
				lista[idx] = val
				depois[chave] = lista
			else:
				depois[chave] = val
			Comandos.executar(desc, func() -> void:
				Registro.registrar(categoria, depois.duplicate(true), true)
				if depois_de_mudar.is_valid():
					depois_de_mudar.call(), func() -> void:
				if antes.is_empty():
					Registro.remover(categoria, "padrao")
				else:
					Registro.registrar(categoria, antes, true)
				if depois_de_mudar.is_valid():
					depois_de_mudar.call()))
		h.add_child(sp)
		v.add_child(h)


func _montar_leis() -> void:
	var rol := ScrollContainer.new()
	rol.set_anchors_preset(Control.PRESET_FULL_RECT)
	rol.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_secao_box.add_child(rol)
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rol.add_child(v)
	v.add_child(Config.titulo("O que é crime em cada reino", 17))
	var crimes := Registro.todos("crimes")
	var reinos := Registro.todos("reinos")
	var g := GridContainer.new()
	g.columns = reinos.size() + 1
	g.add_child(Label.new())
	for rd: Dictionary in reinos:
		var l := Label.new()
		l.text = str(rd.get("nome", rd["id"]))
		g.add_child(l)
	for c: Dictionary in crimes:
		var lc := Label.new()
		lc.text = str(c.get("nome", c["id"]))
		lc.custom_minimum_size = Vector2(200, 0)
		g.add_child(lc)
		for rd2: Dictionary in reinos:
			var cb := CheckBox.new()
			var cid := str(c["id"])
			var rid := str(rd2["id"])
			cb.button_pressed = bool((rd2.get("leis", {}) as Dictionary).get(cid, true))
			cb.toggled.connect(func(on: bool) -> void:
				var antes := Registro.obter("reinos", rid).duplicate(true)
				var depois := antes.duplicate(true)
				var leis: Dictionary = depois.get("leis", {})
				leis[cid] = on
				depois["leis"] = leis
				Comandos.executar("Lei", func() -> void: _aplicar_reino(depois), func() -> void: _aplicar_reino(antes)))
			g.add_child(cb)
	v.add_child(g)
	# substâncias (ITENS 05): o que é proibido em cada reino
	var subs: Array = Registro.todos("itens").filter(func(i: Dictionary) -> bool: return ((i.get("consumivel", {}) as Dictionary).has("substancia")))
	if not subs.is_empty():
		v.add_child(HSeparator.new())
		v.add_child(Config.titulo("Substâncias proibidas em cada reino", 17))
		var g2 := GridContainer.new()
		g2.columns = reinos.size() + 1
		g2.add_child(Label.new())
		for rd3: Dictionary in reinos:
			var l3 := Label.new()
			l3.text = str(rd3.get("nome", rd3["id"]))
			g2.add_child(l3)
		for it: Dictionary in subs:
			var sid := str(((it["consumivel"] as Dictionary)["substancia"] as Dictionary).get("id", it["id"]))
			var ls := Label.new()
			ls.text = str(it.get("nome", it["id"]))
			ls.custom_minimum_size = Vector2(200, 0)
			g2.add_child(ls)
			for rd4: Dictionary in reinos:
				var cb2 := CheckBox.new()
				var rid2 := str(rd4["id"])
				cb2.text = "proibida"
				cb2.button_pressed = (rd4.get("substancias_proibidas", []) as Array).has(sid)
				cb2.toggled.connect(func(on: bool) -> void:
					var antes2 := Registro.obter("reinos", rid2).duplicate(true)
					var depois2 := antes2.duplicate(true)
					var lista: Array = depois2.get("substancias_proibidas", [])
					if on and not lista.has(sid):
						lista.append(sid)
					elif not on:
						lista.erase(sid)
					depois2["substancias_proibidas"] = lista
					Comandos.executar("Substância proibida", func() -> void: _aplicar_reino(depois2), func() -> void: _aplicar_reino(antes2)))
				g2.add_child(cb2)
		v.add_child(g2)
	v.add_child(HSeparator.new())
	v.add_child(Config.titulo("Crimes", 17))
	_montar_simples("crimes", [["nome", "Nome", "texto"], ["gravidade", "Gravidade (1 a 5)", "numero"], ["multa", "Multa (ouro)", "numero"], ["recompensa", "Recompensa por quem fez (ouro)", "numero"]], v)


## Muda o reino no Registro e na simulação que está rodando.
func _aplicar_reino(d: Dictionary) -> void:
	Registro.registrar("reinos", d, true)
	if Sociedade.atual and Sociedade.atual.reinos.has(str(d["id"])):
		for k: String in d:
			if not k in ["tesouro", "comida", "exercito", "populacao", "animo"]:
				Sociedade.atual.reinos[str(d["id"])][k] = d[k]
