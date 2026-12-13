class_name EditorNatureza
extends HBoxContainer
## Criador de árvores, arbustos, pedras e cristais (PLANO_100, parte 16).
## Um modo só: a lista à esquerda; no meio a prévia (três tamanhos lado a
## lado e uma pessoa de 1,8 m para comparar; arraste para girar, a roda
## aproxima); à direita a ficha: forma e os ajustes dela, cores, tamanho,
## onde nasce e o que dá ao colher. As plantas novas entram sozinhas nos
## biomas do editor de mundo (e no mundo, onde o bioma deixar).

const FORMAS := ["copa", "pinheiro", "arbusto", "pedra", "cristal"]
const FERRAMENTAS := [["", "Do jeito da forma (árvore: machado; pedra e cristal: picareta)"], ["machado", "Machado"], ["picareta", "Picareta"], ["nenhuma", "Não dá para colher"]]

var atual := ""
var _lista: VBoxContainer
var _ficha: VBoxContainer
var _forma_nova := "copa"
var _variar := 0
# prévia
var _vp: SubViewport
var _cam: Camera3D
var _raiz: Node3D
var _giro := 0.7
var _alt := 0.35
var _zoom := 9.0
var _arrasta := false
var _mat: StandardMaterial3D
var _foco := 1.4


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_theme_constant_override("separation", 10)
	# esquerda: lista
	var esq := VBoxContainer.new()
	esq.custom_minimum_size = Vector2(230, 0)
	add_child(esq)
	var hn := HBoxContainer.new()
	esq.add_child(hn)
	var forma := OptionButton.new()
	for f: String in FORMAS:
		forma.add_item(str(Formas.NOMES_FORMAS[f]))
	forma.item_selected.connect(func(i: int) -> void: _forma_nova = FORMAS[i])
	forma.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hn.add_child(forma)
	var nova := Button.new()
	nova.text = "+ Nova"
	nova.pressed.connect(_nova)
	hn.add_child(nova)
	var rol := ScrollContainer.new()
	rol.size_flags_vertical = Control.SIZE_EXPAND_FILL
	esq.add_child(rol)
	_lista = VBoxContainer.new()
	_lista.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rol.add_child(_lista)
	# meio: prévia
	var meio := VBoxContainer.new()
	meio.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_child(meio)
	var svc := SubViewportContainer.new()
	svc.stretch = true
	svc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	svc.custom_minimum_size = Vector2(360, 300)
	svc.gui_input.connect(_entrada_previa)
	meio.add_child(svc)
	_montar_previa(svc)
	var hb := HBoxContainer.new()
	meio.add_child(hb)
	var variar := Button.new()
	variar.text = "Outras variações"
	variar.pressed.connect(func() -> void:
		_variar += 3
		_atualizar_previa())
	hb.add_child(variar)
	var dica := Label.new()
	dica.text = "Do menor ao maior tamanho. A figura cinza tem 1,8 m."
	dica.add_theme_color_override("font_color", Color(0.6, 0.58, 0.52))
	hb.add_child(dica)
	# direita: ficha
	var rol2 := ScrollContainer.new()
	rol2.custom_minimum_size = Vector2(360, 0)
	rol2.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(rol2)
	_ficha = VBoxContainer.new()
	_ficha.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rol2.add_child(_ficha)
	if atual == "" and not Registro.todos("plantas").is_empty():
		atual = str(Registro.todos("plantas")[0]["id"])
	montar()


func _process(_dt: float) -> void:
	if _cam:
		var alvo := Vector3(0, _foco, 0)
		_cam.look_at_from_position(alvo + Vector3(sin(_giro) * cos(_alt), sin(_alt), cos(_giro) * cos(_alt)) * _zoom, alvo, Vector3.UP)


# ---------------------------------------------------------------- lista

func montar() -> void:
	for c: Node in _lista.get_children():
		c.queue_free()
	var defs: Array = Registro.todos("plantas").duplicate()
	defs.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a.get("ordem", 99)) < int(b.get("ordem", 99)) or (int(a.get("ordem", 99)) == int(b.get("ordem", 99)) and str(a.get("nome", "")) < str(b.get("nome", ""))))
	for d: Dictionary in defs:
		var b := Button.new()
		var nf := str(Formas.NOMES_FORMAS.get(str(d.get("forma", "")), ""))
		b.text = str(d.get("nome", d["id"])) if nf == "" or str(d.get("nome", "")).begins_with(nf.split(" ")[0]) else "%s  ·  %s" % [str(d.get("nome", d["id"])), nf]
		b.toggle_mode = true
		b.button_pressed = str(d["id"]) == atual
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		var id := str(d["id"])
		b.pressed.connect(func() -> void:
			atual = id
			montar())
		_lista.add_child(b)
	for c2: Node in _ficha.get_children():
		c2.queue_free()
	if Registro.existe("plantas", atual):
		_montar_ficha(Registro.obter("plantas", atual))
	_atualizar_previa()


func _nova() -> void:
	var nomes := {"copa": "Árvore nova", "pinheiro": "Pinheiro novo", "arbusto": "Arbusto novo", "pedra": "Pedra nova", "cristal": "Cristal novo"}
	var cores := {"copa": ["5a3e2a", ["4a7d38", "5c9142", "3c6a30"]], "pinheiro": ["5a3e2a", ["2c5a34", "23502d", "335f38"]],
		"arbusto": ["4a3424", ["3d6629", "487433", "345a26"]], "pedra": ["8f8a80", ["8f8a80", "7f7b73", "9b968c"]],
		"cristal": ["6f6a66", ["7fd3e8", "a98be0", "8fe0c0"]]}
	var alturas := {"copa": [2.8, 4.6], "pinheiro": [4.5, 8.5], "arbusto": [0.45, 0.95], "pedra": [0.4, 1.8], "cristal": [0.6, 1.6]}
	var f := _forma_nova
	var nome := str(nomes[f])
	var id := Registro.novo_id("plantas", nome)
	var d := {"id": id, "nome": nome, "forma": f, "ordem": 50, "altura": alturas[f], "solido": f != "arbusto",
		"raio_tronco": 0.28 if f in ["copa", "pinheiro"] else 0.5, "cores": {"tronco": cores[f][0], "folhas": cores[f][1]},
		"densidade": 0.2 if f != "cristal" else 0.05, "floresta": 0.5 if f in ["copa", "pinheiro"] else 0.0,
		"regras": {"altura_min": 1.0, "altura_max": 120.0, "inclinacao_max": 0.4 if f != "pedra" and f != "cristal" else 1.0, "evita_terra": 0.0, "evita_areia": 0.0},
		"params": {}}
	Comandos.executar("Nova planta", func() -> void: Registro.registrar("plantas", d, true), func() -> void: Registro.remover("plantas", id))
	atual = id
	montar()


func mudar(desc: String, f: Callable, refazer_ficha := false) -> void:
	var antes := Registro.obter("plantas", atual).duplicate(true)
	var depois := antes.duplicate(true)
	f.call(depois)
	var id := atual
	Comandos.executar(desc, func() -> void: Registro.registrar("plantas", depois, true), func() -> void: Registro.registrar("plantas", antes, true))
	if refazer_ficha:
		montar()
	else:
		_atualizar_previa()
		atual = id


# ---------------------------------------------------------------- ficha

func _montar_ficha(d: Dictionary) -> void:
	_titulo("Planta")
	var nome := LineEdit.new()
	nome.text = str(d.get("nome", ""))
	nome.text_submitted.connect(func(t: String) -> void: mudar("Nome", func(x: Dictionary) -> void: x["nome"] = t, true))
	nome.focus_exited.connect(func() -> void:
		if nome.text != str(Registro.obter("plantas", atual).get("nome", "")):
			mudar("Nome", func(x: Dictionary) -> void: x["nome"] = nome.text, true))
	_ficha.add_child(nome)
	var hf := HBoxContainer.new()
	_ficha.add_child(hf)
	var lf := Label.new()
	lf.text = "Forma"
	hf.add_child(lf)
	var of := OptionButton.new()
	for f: String in FORMAS:
		of.add_item(str(Formas.NOMES_FORMAS[f]))
	of.selected = maxi(0, FORMAS.find(str(d.get("forma", "copa"))))
	of.item_selected.connect(func(i: int) -> void: mudar("Forma", func(x: Dictionary) -> void:
		x["forma"] = FORMAS[i]
		x["params"] = {}, true))
	hf.add_child(of)
	var botoes := HBoxContainer.new()
	_ficha.add_child(botoes)
	var dup := Button.new()
	dup.text = "Duplicar"
	dup.pressed.connect(func() -> void:
		var c := Registro.obter("plantas", atual).duplicate(true)
		c["id"] = Registro.novo_id("plantas", str(c.get("nome", "planta")) + " cópia")
		c["nome"] = str(c.get("nome", "")) + " (cópia)"
		var cid := str(c["id"])
		Comandos.executar("Duplicar planta", func() -> void: Registro.registrar("plantas", c, true), func() -> void: Registro.remover("plantas", cid))
		atual = cid
		montar())
	botoes.add_child(dup)
	var apagar := Button.new()
	var orig := Registro.origem("plantas", atual)
	if orig == "base":
		apagar.text = "Original do jogo"
		apagar.disabled = true
		apagar.tooltip_text = "Mude à vontade: a mudança fica no seu mundo, e dá para voltar ao original."
	elif _na_base(atual):
		apagar.text = "Voltar ao original"
	else:
		apagar.text = "Apagar"
	apagar.pressed.connect(func() -> void:
		var antes := Registro.obter("plantas", atual).duplicate(true)
		var id := atual
		Comandos.executar("Apagar planta", func() -> void: Registro.remover("plantas", id), func() -> void: Registro.registrar("plantas", antes, true))
		if not Registro.existe("plantas", id):
			atual = ""
		montar())
	botoes.add_child(apagar)
	# ajustes da forma
	var forma := str(d.get("forma", "copa"))
	_titulo("Jeito (%s)" % str(Formas.NOMES_FORMAS.get(forma, forma)))
	var pr: Dictionary = d.get("params", {})
	for a: Array in Formas.AJUSTES.get(forma, []):
		var k: String = a[0]
		_num(str(a[1]), float(pr.get(k, a[5])), float(a[2]), float(a[3]), float(a[4]), func(v: float) -> void:
			mudar(str(a[1]), func(x: Dictionary) -> void:
				if not x.has("params"):
					x["params"] = {}
				x["params"][k] = v))
	# cores
	_titulo("Cores")
	var cores: Dictionary = d.get("cores", {})
	_cor("Tronco / base" if forma != "pedra" else "Base", str(cores.get("tronco", "5a3e2a")), func(c: Color) -> void:
		mudar("Cor", func(x: Dictionary) -> void: x["cores"]["tronco"] = c.to_html(false)))
	var folhas: Array = cores.get("folhas", ["4a7d38"])
	for i in 3:
		var fi := i
		_cor(("Folhas" if forma in ["copa", "pinheiro", "arbusto"] else ("Pontas" if forma == "cristal" else "Pedra")) + " %d" % (i + 1), str(folhas[i % folhas.size()]), func(c: Color) -> void:
			mudar("Cor", func(x: Dictionary) -> void:
				var fl: Array = (x["cores"].get("folhas", []) as Array).duplicate()
				while fl.size() < 3:
					fl.append(fl[0] if not fl.is_empty() else "4a7d38")
				fl[fi] = c.to_html(false)
				x["cores"]["folhas"] = fl))
	# tamanho
	_titulo("Tamanho")
	var alt: Array = d.get("altura", [1.0, 2.0])
	_num("Altura menor (m)", float(alt[0]), 0.1, 40.0, 0.05, func(v: float) -> void: mudar("Altura", func(x: Dictionary) -> void: x["altura"] = [v, maxf(v, float(x["altura"][1]))]))
	_num("Altura maior (m)", float(alt[1]), 0.1, 40.0, 0.05, func(v: float) -> void: mudar("Altura", func(x: Dictionary) -> void: x["altura"] = [minf(v, float(x["altura"][0])), v]))
	var sol := CheckBox.new()
	sol.text = "Sólido (não dá para atravessar)"
	sol.button_pressed = bool(d.get("solido", false))
	sol.toggled.connect(func(v: bool) -> void: mudar("Sólido", func(x: Dictionary) -> void: x["solido"] = v))
	_ficha.add_child(sol)
	_num("Raio que bloqueia (m)", float(d.get("raio_tronco", 0.3)), 0.05, 3.0, 0.05, func(v: float) -> void: mudar("Raio", func(x: Dictionary) -> void: x["raio_tronco"] = v))
	# onde nasce
	_titulo("Onde nasce")
	var reg: Dictionary = d.get("regras", {})
	_num("Quantidade (densidade)", float(d.get("densidade", 0.3)), 0.0, 1.5, 0.01, func(v: float) -> void: mudar("Densidade", func(x: Dictionary) -> void: x["densidade"] = v))
	_num("Junta em mata (0 = espalhado)", float(d.get("floresta", 0.5)), 0.0, 1.0, 0.05, func(v: float) -> void: mudar("Mata", func(x: Dictionary) -> void: x["floresta"] = v))
	for r: Array in [["altura_min", "Altitude mínima acima do mar (m)", -50.0, 400.0, 1.0, 1.0], ["altura_max", "Altitude máxima (m)", -50.0, 600.0, 1.0, 120.0],
			["inclinacao_max", "Inclinação máxima (0 plano, 1 parede)", 0.0, 1.0, 0.01, 0.4], ["evita_terra", "Evita chão de terra (0 = não)", 0.0, 1.0, 0.05, 0.0],
			["evita_areia", "Evita areia (0 = não)", 0.0, 1.0, 0.05, 0.0]]:
		var rk: String = r[0]
		_num(str(r[1]), float(reg.get(rk, r[5])), float(r[2]), float(r[3]), float(r[4]), func(v: float) -> void:
			mudar(str(r[1]), func(x: Dictionary) -> void:
				if not x.has("regras"):
					x["regras"] = {}
				x["regras"][rk] = v))
	var dica := Label.new()
	dica.text = "Em quais biomas ela aparece, e quanto, se ajusta no editor de mundo (Biomas → Plantas)."
	dica.autowrap_mode = TextServer.AUTOWRAP_WORD
	dica.add_theme_color_override("font_color", Color(0.6, 0.58, 0.52))
	_ficha.add_child(dica)
	# colheita
	_titulo("Ao colher")
	var col: Dictionary = d.get("colheita", {})
	var of2 := OptionButton.new()
	var ferr_atual := str(col.get("ferramenta", "")) if not col.is_empty() else ""
	for i2 in FERRAMENTAS.size():
		of2.add_item(str(FERRAMENTAS[i2][1]))
		if FERRAMENTAS[i2][0] == ferr_atual:
			of2.selected = i2
	of2.item_selected.connect(func(i: int) -> void: mudar("Colheita", func(x: Dictionary) -> void:
		var f: String = FERRAMENTAS[i][0]
		if f == "":
			x.erase("colheita")
		else:
			var c0: Dictionary = x.get("colheita", {"item": "tora", "qtd": 2})
			c0["ferramenta"] = f
			x["colheita"] = c0, true))
	_ficha.add_child(of2)
	if not col.is_empty() and str(col.get("ferramenta", "")) != "nenhuma":
		var oi := OptionButton.new()
		var itens: Array = Registro.todos("itens").filter(func(it: Dictionary) -> bool: return str(it.get("tipo", "")) in ["recurso", "consumivel", "gema"])
		for i3 in itens.size():
			oi.add_item(str(itens[i3].get("nome", itens[i3]["id"])))
			if str(itens[i3]["id"]) == str(col.get("item", "")):
				oi.selected = i3
		oi.item_selected.connect(func(i: int) -> void: mudar("Item colhido", func(x: Dictionary) -> void: x["colheita"]["item"] = str(itens[i]["id"])))
		_ficha.add_child(oi)
		_num("Quantidade (a de tamanho médio)", float(col.get("qtd", 1)), 1, 20, 1, func(v: float) -> void: mudar("Quantidade", func(x: Dictionary) -> void: x["colheita"]["qtd"] = int(v)))


func _na_base(id: String) -> bool:
	var t := FileAccess.get_file_as_string("res://dados/plantas/base.json")
	return t.contains("\"id\": \"%s\"" % id)


func _titulo(t: String) -> void:
	var l := Label.new()
	l.text = t
	l.add_theme_color_override("font_color", Config.DOURADO)
	_ficha.add_child(l)


func _num(nome: String, v: float, mn: float, mx: float, passo: float, ao_mudar: Callable) -> void:
	var h := HBoxContainer.new()
	_ficha.add_child(h)
	var l := Label.new()
	l.text = nome
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.autowrap_mode = TextServer.AUTOWRAP_WORD
	h.add_child(l)
	var s := SpinBox.new()
	s.min_value = mn
	s.max_value = mx
	s.step = passo
	s.value = v
	s.custom_minimum_size = Vector2(100, 0)
	s.value_changed.connect(func(x: float) -> void: ao_mudar.call(x))
	h.add_child(s)


func _cor(nome: String, html: String, ao_mudar: Callable) -> void:
	var h := HBoxContainer.new()
	_ficha.add_child(h)
	var l := Label.new()
	l.text = nome
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(l)
	var b := ColorPickerButton.new()
	b.color = Color(html)
	b.custom_minimum_size = Vector2(80, 26)
	b.popup_closed.connect(func() -> void: ao_mudar.call(b.color))
	h.add_child(b)


# ---------------------------------------------------------------- prévia

func _montar_previa(svc: SubViewportContainer) -> void:
	_vp = SubViewport.new()
	_vp.own_world_3d = true
	_vp.msaa_3d = Viewport.MSAA_2X
	svc.add_child(_vp)
	var env := WorldEnvironment.new()
	var e := Environment.new()
	var ceu := Sky.new()
	var cm := ProceduralSkyMaterial.new()
	cm.sky_top_color = Color("6f8fb0")
	cm.sky_horizon_color = Color("c9d6dd")
	cm.ground_horizon_color = Color("c9d6dd")
	ceu.sky_material = cm
	e.background_mode = Environment.BG_SKY
	e.sky = ceu
	e.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	e.ambient_light_energy = 0.45
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.environment = e
	_vp.add_child(env)
	var sol := DirectionalLight3D.new()
	sol.rotation_degrees = Vector3(-50, 35, 0)
	sol.shadow_enabled = true
	sol.light_energy = 0.85
	_vp.add_child(sol)
	var chao := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(40, 40)
	chao.mesh = pm
	var mc := StandardMaterial3D.new()
	mc.albedo_color = Color("4a6236")
	chao.material_override = mc
	_vp.add_child(chao)
	var gente := MeshInstance3D.new()
	var cap := CapsuleMesh.new()
	cap.height = 1.8
	cap.radius = 0.25
	gente.mesh = cap
	gente.position = Vector3(-1.6, 0.9, 1.6)
	var mg := StandardMaterial3D.new()
	mg.albedo_color = Color(0.7, 0.7, 0.72)
	gente.material_override = mg
	_vp.add_child(gente)
	_raiz = Node3D.new()
	_vp.add_child(_raiz)
	_cam = Camera3D.new()
	_cam.current = true
	_vp.add_child(_cam)
	_mat = StandardMaterial3D.new()
	_mat.vertex_color_use_as_albedo = true
	_mat.roughness = 0.9


func _atualizar_previa() -> void:
	if _raiz == null:
		return
	for c: Node in _raiz.get_children():
		c.queue_free()
	if not Registro.existe("plantas", atual):
		return
	var d := Registro.obter("plantas", atual)
	var alt: Array = d.get("altura", [1.0, 2.0])
	var nat := Formas.altura_natural(d)
	var maior := float(alt[1])
	var passo := clampf(maior * 0.9, 1.6, 8.0)
	for i in 3:
		var h := lerpf(float(alt[0]), float(alt[1]), i / 2.0)
		var mi := MeshInstance3D.new()
		mi.mesh = Formas.planta(d, _variar + i)
		mi.material_override = _mat
		var esc := h / maxf(nat, 0.01)
		mi.scale = Vector3.ONE * esc
		mi.position = Vector3((i - 1) * passo, 0, 0)
		_raiz.add_child(mi)
	_zoom = clampf(maior * 1.6 + passo * 1.6, 3.5, 60.0)
	_foco = clampf(maior * 0.45, 0.5, 5.0)


func _entrada_previa(e: InputEvent) -> void:
	if e is InputEventMouseButton:
		var b := e as InputEventMouseButton
		if b.button_index == MOUSE_BUTTON_LEFT:
			_arrasta = b.pressed
		elif b.pressed and b.button_index == MOUSE_BUTTON_WHEEL_UP:
			_zoom = maxf(2.0, _zoom * 0.9)
		elif b.pressed and b.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_zoom = minf(80.0, _zoom * 1.1)
	elif e is InputEventMouseMotion and _arrasta:
		var m := e as InputEventMouseMotion
		_giro -= m.relative.x * 0.01
		_alt = clampf(_alt + m.relative.y * 0.006, 0.05, 1.4)
