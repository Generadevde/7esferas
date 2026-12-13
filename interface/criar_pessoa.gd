class_name CriarPessoa
extends Control
## Criar a pessoa do jogador: nome, sexo, esfera (que decide o reino), idade,
## roupa, cabelo, cor do cabelo, ofício e ambição. Prévia 3D girando. O
## ofício e a ambição decidem onde começa e com o quê (Comeco).
## O criador completo de pessoas (todas as abas) é o do editor (etapa 7).

signal pronto(ficha: Dictionary)
signal cancelado

const AMBICOES := ["Ser o mais forte", "Descobrir as funções lendárias", "Fundar uma ordem", "Chegar ao trono", "Vingança"]

var ficha: Dictionary = {}
var permitir_cancelar := false
var _vp: SubViewport
var _corpo: Corpo
var _palco: Node3D
var _nome: LineEdit
var _botoes_esfera := {}
var _reino: Label
var _idade: HSlider
var _idade_txt: Label
var _sexo: OptionButton
var _traje: OptionButton
var _cabelo: OptionButton
var _cor := "3a281c"
var _ambicao: OptionButton
var _oficio: OptionButton
var _oficios: Array = []
var _comeco: Label
var _giro := 0.0


func _init() -> void:
	name = "CriarPessoa"
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_preset(Control.PRESET_FULL_RECT)


func _ready() -> void:
	if ficha.is_empty():
		ficha = GeradorPessoas.gerar(randi(), {"idade": 20.0})
	var fundo := ColorRect.new()
	fundo.color = Color("0d0f14")
	fundo.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(fundo)
	var h := HBoxContainer.new()
	h.set_anchors_preset(Control.PRESET_FULL_RECT)
	h.offset_left = 40
	h.offset_right = -40
	h.offset_top = 30
	h.offset_bottom = -30
	h.add_theme_constant_override("separation", 30)
	add_child(h)
	# prévia
	var pv := SubViewportContainer.new()
	pv.stretch = true
	pv.custom_minimum_size = Vector2(520, 0)
	pv.size_flags_vertical = Control.SIZE_EXPAND_FILL
	h.add_child(pv)
	_vp = SubViewport.new()
	_vp.own_world_3d = true
	_vp.transparent_bg = false
	pv.add_child(_vp)
	_montar_palco()
	# formulário
	var painel := PanelContainer.new()
	painel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(painel)
	var rol := ScrollContainer.new()
	painel.add_child(rol)
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation", 12)
	rol.add_child(v)
	v.add_child(Config.titulo("Criar uma pessoa", 28))
	# nome
	var hn := HBoxContainer.new()
	v.add_child(hn)
	_nome = LineEdit.new()
	_nome.text = str(ficha.get("nome", ""))
	_nome.placeholder_text = "Nome"
	_nome.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hn.add_child(_nome)
	var sug := Button.new()
	sug.text = "Sugerir"
	sug.tooltip_text = "Um nome de exemplo da cultura do reino"
	sug.pressed.connect(_sugerir_nome)
	hn.add_child(sug)
	# esfera
	v.add_child(_rotulo("Esfera de nascença (decide o reino)"))
	var ge := GridContainer.new()
	ge.columns = 4
	v.add_child(ge)
	for e: Dictionary in Registro.todos("esferas"):
		var b := Button.new()
		b.text = str(e["nome"])
		b.toggle_mode = true
		b.custom_minimum_size = Vector2(150, 34)
		var cor := Color(str(e["cor"]))
		var sb := StyleBoxFlat.new()
		sb.bg_color = cor.darkened(0.65)
		sb.border_color = cor
		sb.set_border_width_all(2)
		sb.set_corner_radius_all(5)
		b.add_theme_stylebox_override("pressed", sb)
		b.add_theme_stylebox_override("hover_pressed", sb)
		b.pressed.connect(_escolher_esfera.bind(str(e["id"])))
		ge.add_child(b)
		_botoes_esfera[str(e["id"])] = b
	_reino = Label.new()
	_reino.add_theme_color_override("font_color", Config.DOURADO)
	v.add_child(_reino)
	# sexo, idade
	var g := GridContainer.new()
	g.columns = 2
	g.add_theme_constant_override("h_separation", 16)
	v.add_child(g)
	g.add_child(_rotulo("Sexo"))
	_sexo = OptionButton.new()
	_sexo.add_item("Homem")
	_sexo.add_item("Mulher")
	_sexo.select(0 if str(ficha.get("sexo")) == "Male" else 1)
	_sexo.item_selected.connect(func(_i: int) -> void: _atualizar_corpo())
	g.add_child(_sexo)
	g.add_child(_rotulo("Idade"))
	var hi := HBoxContainer.new()
	g.add_child(hi)
	_idade = HSlider.new()
	_idade.min_value = 6
	_idade.max_value = 85
	_idade.value = float(ficha.get("idade", 20))
	_idade.custom_minimum_size = Vector2(240, 0)
	_idade.value_changed.connect(func(_x: float) -> void: _atualizar_corpo())
	hi.add_child(_idade)
	_idade_txt = Label.new()
	hi.add_child(_idade_txt)
	g.add_child(_rotulo("Roupa"))
	_traje = OptionButton.new()
	_traje.add_item("Camponês")
	_traje.add_item("Patrulheiro")
	_traje.select(0 if str(ficha["aparencia"].get("traje")) == "Peasant" else 1)
	_traje.item_selected.connect(func(_i: int) -> void: _atualizar_corpo())
	g.add_child(_traje)
	g.add_child(_rotulo("Cabelo"))
	_cabelo = OptionButton.new()
	g.add_child(_cabelo)
	_cabelo.item_selected.connect(func(_i: int) -> void: _atualizar_corpo())
	g.add_child(_rotulo("Cor do cabelo"))
	var hc := HBoxContainer.new()
	g.add_child(hc)
	for c: String in GeradorPessoas.CORES_CABELO:
		var b2 := Button.new()
		b2.custom_minimum_size = Vector2(28, 28)
		var sb2 := StyleBoxFlat.new()
		sb2.bg_color = Color(c)
		sb2.set_corner_radius_all(14)
		sb2.border_color = Color(1, 1, 1, 0.25)
		sb2.set_border_width_all(1)
		b2.add_theme_stylebox_override("normal", sb2)
		b2.add_theme_stylebox_override("hover", sb2)
		b2.add_theme_stylebox_override("pressed", sb2)
		b2.pressed.connect(func() -> void:
			_cor = c
			_atualizar_corpo())
		hc.add_child(b2)
	g.add_child(_rotulo("Ofício"))
	_oficio = OptionButton.new()
	_oficios = Registro.todos("profissoes").duplicate()
	_oficios.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a.get("ordem", 99)) < int(b.get("ordem", 99)))
	for o: Dictionary in _oficios:
		_oficio.add_item(str(o.get("nome", o["id"])))
	var i_sem := _oficios.map(func(o: Dictionary) -> String: return str(o["id"])).find("sem_oficio")
	_oficio.selected = maxi(0, i_sem)
	_oficio.item_selected.connect(func(_i: int) -> void: _atualizar_comeco())
	g.add_child(_oficio)
	g.add_child(_rotulo("Ambição"))
	_ambicao = OptionButton.new()
	for a: String in AMBICOES:
		_ambicao.add_item(a)
	_ambicao.item_selected.connect(func(_i: int) -> void: _atualizar_comeco())
	g.add_child(_ambicao)
	_comeco = Label.new()
	_comeco.autowrap_mode = TextServer.AUTOWRAP_WORD
	_comeco.custom_minimum_size = Vector2(300, 0)
	_comeco.add_theme_color_override("font_color", Color(0.72, 0.8, 0.66))
	_comeco.add_theme_font_size_override("font_size", 13)
	v.add_child(_comeco)
	_atualizar_comeco()
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 10)
	v.add_child(hb)
	if permitir_cancelar:
		var canc := Button.new()
		canc.text = "Voltar"
		canc.pressed.connect(func() -> void:
			cancelado.emit()
			queue_free())
		hb.add_child(canc)
	var ok := Button.new()
	ok.text = "Começar"
	ok.custom_minimum_size = Vector2(220, 44)
	ok.add_theme_font_size_override("font_size", 18)
	ok.pressed.connect(_confirmar)
	hb.add_child(ok)
	_cor = str(ficha["aparencia"].get("cor_cabelo", "3a281c"))
	_escolher_esfera(str(ficha.get("esfera", "energia")))
	_preencher_cabelos(str(ficha["aparencia"].get("cabelo", "")))
	_atualizar_corpo()


func _oficio_id() -> String:
	if _oficio == null or _oficios.is_empty():
		return "sem_oficio"
	return str(_oficios[_oficio.selected]["id"])


func _atualizar_comeco() -> void:
	if _comeco and _ambicao:
		_comeco.text = Comeco.resumo(_oficio_id(), str(Objetivos.AMBICOES.keys()[_ambicao.selected]))


func _rotulo(t: String) -> Label:
	var l := Label.new()
	l.text = t
	l.add_theme_color_override("font_color", Color(0.75, 0.72, 0.65))
	return l


func _montar_palco() -> void:
	_palco = Node3D.new()
	_vp.add_child(_palco)
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color("15171d")
	e.ambient_light_color = Color("8a8070")
	e.ambient_light_energy = 0.7
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.environment = e
	_palco.add_child(env)
	var luz := DirectionalLight3D.new()
	luz.light_color = Color("ffe2b8")
	luz.light_energy = 1.3
	luz.rotation_degrees = Vector3(-35, 35, 0)
	luz.shadow_enabled = true
	_palco.add_child(luz)
	var contra := DirectionalLight3D.new()
	contra.light_color = Color("7fa0ff")
	contra.light_energy = 0.6
	contra.rotation_degrees = Vector3(-20, -150, 0)
	_palco.add_child(contra)
	var chao := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.9
	cm.bottom_radius = 0.95
	cm.height = 0.08
	cm.radial_segments = 32
	chao.mesh = cm
	var mc := StandardMaterial3D.new()
	mc.albedo_color = Color("2a2620")
	chao.material_override = mc
	chao.position.y = -0.04
	_palco.add_child(chao)
	var cam := Camera3D.new()
	cam.fov = 32
	_palco.add_child(cam)
	cam.look_at_from_position(Vector3(0, 1.15, 4.2), Vector3(0, 0.88, 0))


func _preencher_cabelos(atual: String) -> void:
	_cabelo.clear()
	var lista := GeradorPessoas.CABELOS_H if _sexo.selected == 0 else GeradorPessoas.CABELOS_M
	var nomes := {"Hair_SimpleParted": "Repartido", "Hair_Buzzed": "Raspado", "Hair_Long": "Comprido", "Hair_Beard": "Com barba",
		"Hair_Buns": "Coques", "Hair_BuzzedFemale": "Curtinho", "": "Sem cabelo"}
	for c: String in lista:
		_cabelo.add_item(nomes.get(c, c))
		_cabelo.set_item_metadata(_cabelo.item_count - 1, c)
		if c == atual:
			_cabelo.select(_cabelo.item_count - 1)


func _escolher_esfera(id: String) -> void:
	for k: String in _botoes_esfera:
		(_botoes_esfera[k] as Button).button_pressed = k == id
	ficha["esfera"] = id
	var c := GeradorPessoas.cultura_da_esfera(id)
	ficha["cultura"] = str(c.get("id", ""))
	ficha["reino"] = str(c.get("id", ""))
	_reino.text = "Reino: %s  ·  capital %s  ·  \"%s\"" % [c.get("nome", "?"), c.get("capital", "?"), c.get("saudacao", "")] if not c.is_empty() else ""


func _sugerir_nome() -> void:
	var c := GeradorPessoas.cultura_da_esfera(str(ficha.get("esfera", "")))
	var nomes: Array = c.get("nomes", [])
	if not nomes.is_empty():
		_nome.text = str(nomes[randi() % nomes.size()])


func _atualizar_corpo() -> void:
	var sexo := "Male" if _sexo.selected == 0 else "Female"
	var antes := str(ficha["aparencia"].get("cabelo", ""))
	if str(ficha["aparencia"].get("sexo")) != sexo:
		_preencher_cabelos("Hair_SimpleParted" if sexo == "Male" else "Hair_Buns")
	var traje := "Peasant" if _traje.selected == 0 else "Ranger"
	var cab := str(_cabelo.get_item_metadata(_cabelo.selected)) if _cabelo.selected >= 0 else antes
	var pecas: Array = (GeradorPessoas.PECAS if sexo == "Male" else GeradorPessoas.PECAS_F)[traje]
	ficha["sexo"] = sexo
	ficha["aparencia"] = {"sexo": sexo, "traje": traje, "partes": pecas.duplicate(), "cabelo": cab, "cor_cabelo": _cor}
	var anos := _idade.value
	ficha["idade"] = int(anos)
	_idade_txt.text = "%d anos (%s)" % [int(anos), Idade.faixa(anos)[1]]
	if _corpo:
		_corpo.queue_free()
	_corpo = Corpo.criar(ficha["aparencia"])
	var esc := float(Idade.faixa(anos)[2])
	if anos < 17.0:
		esc = clampf(0.5 + anos / 17.0 * 0.48, 0.5, 0.98)
	_corpo.scale = Vector3.ONE * esc
	_palco.add_child(_corpo)
	_corpo.tocar("parado", 0.0)


func _process(delta: float) -> void:
	_giro += delta * 0.5
	if _corpo:
		_corpo.rotation.y = _giro


func _confirmar() -> void:
	var n := _nome.text.strip_edges()
	if n == "":
		_sugerir_nome()
		n = _nome.text
	ficha["nome"] = n
	ficha["nascimento"] = Idade.nascimento_para(_idade.value)
	ficha["ambicao"] = AMBICOES[_ambicao.selected]
	ficha["ambicao_id"] = Objetivos.AMBICOES.keys()[_ambicao.selected]
	ficha["profissao"] = _oficio_id()
	Comeco.aplicar_kit(ficha)
	ficha["nivel"] = 1
	ficha["xp"] = 0.0
	ficha.erase("atributos")
	ficha.erase("atributos_base")
	ficha.erase("posicao")
	Sons.tocar("abrir")
	pronto.emit(ficha)
	queue_free()
