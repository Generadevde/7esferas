class_name EditorMundo
extends Control
## Editor de mundo (um modo só): ferramentas à esquerda, o mundo em 3D no
## meio, propriedades à direita. Esculpir e pintar o chão, tirar e devolver
## plantas, estradas, regiões com nome (e zonas intocáveis), lagos, o gerador
## por semente (refaz a base e mantém o que foi feito à mão), nível do mar,
## céu, clima e calendário. Câmera livre: botão direito gira, WASD anda,
## Q/E sobe e desce, Shift corre, roda aproxima; "Vista de cima" olha o mapa.

var vista: SubViewportContainer
var vp: SubViewport
var mundo: Mundo
var cam: Camera3D
var ferramenta := "elevar"
var raio := 6.0
var forca := 4.0
var queda := 0.5
var degrau := 2.0
var largura_estrada := 3.0
var _botoes := {}
var _props: VBoxContainer
var _status: Label
var _cursor: MeshInstance3D
var _mira := Vector3.INF
var _pintando := false
var _registro: Dictionary = {}
var _mexidos := {}
var _alvo_h := 0.0
var _pontos: Array = []       # estrada e região em construção
var _marcas_pontos: Array = []
var _girando := false
var _guinada := 0.6
var _arfagem := -0.5
var _de_cima := false
var _sujo := false
var _cons: FerramentasConstrucao
var _pes: FerramentasPessoas
var _ter: FerramentasTerreno
var _bioma_pincel := ""
var largura_rio := 6.0
var profundidade_rio := 1.8
var velocidade_rio := 1.5
var fluido := "agua"
var _bioma_editando := ""


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var h := HSplitContainer.new()
	h.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(h)
	var esq := _ferramentas()
	h.add_child(esq)
	var dir_split := HSplitContainer.new()
	h.add_child(dir_split)
	var meio := VBoxContainer.new()
	meio.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	dir_split.add_child(meio)
	var barra := HBoxContainer.new()
	meio.add_child(barra)
	var titulo := Config.titulo("Mundo: " + str(Projeto.info.get("nome", "")), 20)
	titulo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	barra.add_child(titulo)
	var ver := OptionButton.new()
	for t in ["Ver: normal", "Temperatura", "Umidade", "Biomas", "Curvas de nível"]:
		ver.add_item(t)
	ver.focus_mode = Control.FOCUS_NONE
	ver.item_selected.connect(func(i: int) -> void: mundo.terreno.material.set_shader_parameter("ver", i))
	barra.add_child(ver)
	for a: Array in [["Mapa", abrir_mapa], ["Vista de cima", _alternar_cima], ["↶", func() -> void: Comandos.desfazer()], ["↷", func() -> void: Comandos.refazer()], ["Salvar", salvar]]:
		var b := Button.new()
		b.text = a[0]
		b.focus_mode = Control.FOCUS_NONE
		b.pressed.connect(a[1])
		barra.add_child(b)
	vista = SubViewportContainer.new()
	vista.stretch = true
	vista.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vista.custom_minimum_size = Vector2(400, 300)
	vista.mouse_filter = Control.MOUSE_FILTER_STOP
	vista.gui_input.connect(_entrada_vista)
	meio.add_child(vista)
	vp = SubViewport.new()
	vp.own_world_3d = true
	vista.add_child(vp)
	_status = Label.new()
	_status.add_theme_color_override("font_color", Color(0.75, 0.72, 0.64))
	meio.add_child(_status)
	var rol := ScrollContainer.new()
	rol.custom_minimum_size = Vector2(320, 0)
	rol.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	dir_split.add_child(rol)
	_props = VBoxContainer.new()
	_props.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rol.add_child(_props)
	# o mundo
	mundo = Mundo.new()
	vp.add_child(mundo)
	mundo.montar()
	var pivo := Node3D.new()
	pivo.name = "Camera"
	vp.add_child(pivo)
	cam = Camera3D.new()
	cam.far = 4000.0
	cam.fov = 60.0
	pivo.add_child(cam)
	var p0 := mundo.dados.ponto_inicial()
	pivo.global_position = p0 + Vector3(-30, 40, 40)
	mundo.alvo = pivo
	_cursor = MeshInstance3D.new()
	_cursor.mesh = VisualMagia.malha("plano")
	var mc := ShaderMaterial.new()
	mc.shader = VisualMagia.shader(VisualMagia.SH_ANEL)
	mc.set_shader_parameter("cor", Color(1.0, 0.9, 0.6))
	mc.set_shader_parameter("raio", 0.97)
	mc.set_shader_parameter("espessura", 0.05)
	mc.set_shader_parameter("intensidade", 2.0)
	_cursor.material_override = mc
	vp.add_child(_cursor)
	_cons = FerramentasConstrucao.new()
	_cons.ed = self
	add_child(_cons)
	_pes = FerramentasPessoas.new()
	_pes.ed = self
	add_child(_pes)
	_ter = FerramentasTerreno.new()
	_ter.ed = self
	add_child(_ter)
	_escolher("elevar")
	Comandos.limpar()


func _exit_tree() -> void:
	if _sujo:
		salvar()


# ---------------------------------------------------------------- ferramentas

func _ferramentas() -> Control:
	var rol := ScrollContainer.new()
	rol.custom_minimum_size = Vector2(170, 0)
	rol.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rol.add_child(v)
	var grupos := [["Esculpir", PincelTerreno.ESCULPIR + FerramentasTerreno.FERRAMENTAS], ["Pintar o chão", PincelTerreno.PINTAR.keys() + ["bioma"]],
		["Natureza", ["tirar_plantas", "devolver_plantas"]], ["Linhas e áreas", ["estrada", "rio", "regiao", "lago"]],
		["Construir", FerramentasConstrucao.FERRAMENTAS],
		["Pessoas", FerramentasPessoas.FERRAMENTAS],
		["Mundo", ["biomas", "materiais", "gerador", "agua", "ceu"]]]
	var nomes := {"tirar_plantas": "Tirar plantas", "devolver_plantas": "Devolver plantas", "estrada": "Estrada", "regiao": "Região com nome",
		"lago": "Lago", "rio": "Rio (curva)", "bioma": "Bioma", "biomas": "Biomas (editar)", "materiais": "Materiais do chão", "gerador": "Gerador (semente)", "agua": "Nível do mar", "ceu": "Céu, clima e tempo"}
	for g: Array in grupos:
		var l := Label.new()
		l.text = g[0]
		l.add_theme_color_override("font_color", Config.DOURADO)
		v.add_child(l)
		for id: String in g[1]:
			var b := Button.new()
			b.text = PincelTerreno.NOMES.get(id, nomes.get(id, FerramentasConstrucao.NOMES.get(id, FerramentasPessoas.NOMES.get(id, FerramentasTerreno.NOMES.get(id, id)))))
			b.toggle_mode = true
			b.focus_mode = Control.FOCUS_NONE
			b.alignment = HORIZONTAL_ALIGNMENT_LEFT
			b.pressed.connect(_escolher.bind(id))
			v.add_child(b)
			_botoes[id] = b
	return rol


func _escolher(id: String) -> void:
	if _cons:
		_cons.sair()
	if _ter:
		_ter.sair()
	ferramenta = id
	for k: String in _botoes:
		(_botoes[k] as Button).button_pressed = k == id
	_pontos.clear()
	_limpar_pontos()
	_montar_props()


# ---------------------------------------------------------------- propriedades

func _montar_props() -> void:
	for c: Node in _props.get_children():
		c.queue_free()
	_props.add_child(Config.titulo(str(_botoes[ferramenta].text) if _botoes.has(ferramenta) else ferramenta, 18))
	if _cons and _cons.ativa(ferramenta):
		_cons.props(ferramenta, _props)
		return
	if _pes and _pes.ativa(ferramenta):
		_pes.props(ferramenta, _props)
		return
	if _ter and _ter.ativa(ferramenta):
		_ter.props(ferramenta, _props)
		return
	if ferramenta in PincelTerreno.ESCULPIR or PincelTerreno.PINTAR.has(ferramenta) or ferramenta in ["tirar_plantas", "devolver_plantas", "bioma"]:
		if ferramenta == "bioma":
			_escolha_bioma()
		_num("Raio (m)", raio, 0.5, 80, 0.5, func(v: float) -> void: raio = v)
		if not ferramenta in ["tirar_plantas", "devolver_plantas", "bioma"]:
			_num("Força", forca, 0.1, 30, 0.1, func(v: float) -> void: forca = v)
			_num("Queda na borda (0 a 1)", queda, 0.0, 1.0, 0.05, func(v: float) -> void: queda = v)
		if ferramenta == "terracear":
			_num("Altura dos degraus (m)", degrau, 0.25, 20, 0.25, func(v: float) -> void: degrau = v)
		_dica("Clique e arraste no mundo. As regiões marcadas como intocáveis não mudam.")
		if ferramenta != "bioma" and not ferramenta in ["tirar_plantas", "devolver_plantas"]:
			_ter.props_extra(_props)
	match ferramenta:
		"estrada":
			_num("Largura (m)", largura_estrada, 1, 20, 0.5, func(v: float) -> void: largura_estrada = v)
			_dica("Clique os pontos da estrada. Botão direito ou Enter termina.")
		"regiao":
			_dica("Clique os cantos da região. Botão direito ou Enter termina e pede o nome.")
			_lista_regioes()
		"rio":
			_num("Largura (m)", largura_rio, 1, 60, 0.5, func(v: float) -> void: largura_rio = v)
			_num("Profundidade (m)", profundidade_rio, 0.2, 12, 0.1, func(v: float) -> void: profundidade_rio = v)
			_num("Corrente (m/s)", velocidade_rio, 0, 12, 0.1, func(v: float) -> void: velocidade_rio = v)
			_escolha_fluido()
			_dica("Clique da nascente até a foz. Botão direito ou Enter termina. A água só desce; onde cai rápido vira cachoeira. O leito é cavado sozinho.")
			_lista_rios()
		"lago":
			_escolha_fluido()
			_num("Raio do lago (m)", raio, 2, 400, 1, func(v: float) -> void: raio = v)
			_dica("Clique no centro. O nível começa um pouco acima do chão ali; ajuste abaixo.")
			_lista_lagos()
		"gerador":
			_props_gerador()
		"biomas":
			_props_biomas()
		"materiais":
			_props_materiais()
		"agua":
			_num("Nível do mar (m)", mundo.dados.nivel_mar, -50, 100, 0.25, func(v: float) -> void:
				var antes := mundo.dados.nivel_mar
				_mudar_valor("Nível do mar", func() -> void: _aplicar_mar(v), func() -> void: _aplicar_mar(antes)))
		"ceu":
			_props_ceu()


func _num(nome: String, valor: float, mn: float, mx: float, passo: float, ao_mudar: Callable) -> SpinBox:
	var l := Label.new()
	l.text = nome
	l.add_theme_color_override("font_color", Color(0.8, 0.77, 0.7))
	_props.add_child(l)
	var s := SpinBox.new()
	s.min_value = mn
	s.max_value = mx
	s.step = passo
	s.value = valor
	s.value_changed.connect(ao_mudar)
	_props.add_child(s)
	return s


func _dica(t: String) -> void:
	var l := Label.new()
	l.text = t
	l.autowrap_mode = TextServer.AUTOWRAP_WORD
	l.add_theme_color_override("font_color", Color(0.6, 0.58, 0.52))
	_props.add_child(l)


func _mudar_valor(desc: String, fazer: Callable, desfazer: Callable) -> void:
	Comandos.executar(desc, fazer, desfazer)
	_sujo = true


func _aplicar_mar(v: float) -> void:
	mundo.dados.nivel_mar = v
	mundo.agua.nivel = v
	mundo.dados.versao += 1
	Projeto.info["nivel_mar"] = v


func _props_gerador() -> void:
	var g := mundo.dados.gerador
	var campos := [["colinas", "Colinas (m)", 0, 200, 1], ["base", "Altura base (m)", -20, 100, 0.5], ["montanhas", "Montanhas (m)", 0, 600, 5],
		["area_montanhas", "Quanto do mapa tem montanha (0 a 1)", 0, 1, 0.05], ["costa", "Onde começa o mar (0 a 1)", 0.3, 1.2, 0.01],
		["detalhe", "Detalhe pequeno (m)", 0, 10, 0.1], ["temperatura", "Calor médio (0 gelado, 1 quente)", 0, 1, 0.01],
		["umidade", "Umidade média (0 seco, 1 encharcado)", 0, 1, 0.01], ["variacao_clima", "Quanto o clima varia pelo mapa", 0, 1, 0.01],
		["frio_altitude", "Quanto esfria por metro de altura", 0, 0.02, 0.0005], ["transicao", "Largura das bordas entre biomas", 0.005, 0.3, 0.005]]
	var valores := g.duplicate()
	var sem := _num("Semente", mundo.dados.semente, 0, 999999, 1, func(v: float) -> void: valores["_semente"] = int(v))
	sem.allow_greater = true
	for c: Array in campos:
		var k: String = c[0]
		_num(str(c[1]), float(g.get(k, 0.0)), float(c[2]), float(c[3]), float(c[4]), func(v: float) -> void: valores[k] = v)
	var b := Button.new()
	b.text = "Aplicar o gerador"
	b.pressed.connect(func() -> void:
		var antes := g.duplicate()
		antes["_semente"] = mundo.dados.semente
		var depois := valores.duplicate()
		if not depois.has("_semente"):
			depois["_semente"] = mundo.dados.semente
		_mudar_valor("Gerador", func() -> void: _aplicar_gerador(depois), func() -> void: _aplicar_gerador(antes)))
	_props.add_child(b)
	_dica("Refaz a base do terreno pela semente. Tudo o que foi esculpido e pintado à mão continua por cima.")


func _aplicar_gerador(v: Dictionary) -> void:
	for k: String in v:
		if k != "_semente":
			mundo.dados.gerador[k] = v[k]
	var sem := int(v.get("_semente", mundo.dados.semente))
	mundo.dados.configurar(mundo.dados.tamanho, sem)
	Projeto.info["semente"] = sem
	mundo.refazer_tudo()


func _props_ceu() -> void:
	var cal := Relogio.calendario
	_num("Hora agora (prévia)", Relogio.hora(), 0, 23.99, 0.25, func(v: float) -> void:
		Relogio.minutos = floorf(Relogio.minutos / Relogio.mpd()) * Relogio.mpd() + v / 24.0 * Relogio.mpd())
	_num("Hora em que o jogo começa", float(Projeto.info.get("hora_inicial", 8.0)), 0, 23.5, 0.5, func(v: float) -> void:
		Projeto.info["hora_inicial"] = v
		_sujo = true)
	var lt := Label.new()
	lt.text = "Tempo agora (prévia, não salva)"
	_props.add_child(lt)
	var op := OptionButton.new()
	op.add_item("Como o bioma sortear")
	for t: String in Clima.TIPOS:
		op.add_item(Clima.NOMES[t])
	op.select(Clima.TIPOS.find(mundo.clima.previa) + 1)
	op.item_selected.connect(func(i: int) -> void:
		mundo.clima.previa = "" if i == 0 else Clima.TIPOS[i - 1]
		if i > 0:
			mundo.clima.forcar(Clima.TIPOS[i - 1])
			mundo.clima.intensidade = 0.9
		mundo.clima._t_olhar = 0.0)
	_props.add_child(op)
	var lf := Label.new()
	lf.text = "Tempo fixo no mundo todo"
	_props.add_child(lf)
	var fx := OptionButton.new()
	fx.add_item("Não (cada bioma sorteia o seu)")
	for t2: String in Clima.TIPOS:
		fx.add_item(Clima.NOMES[t2])
	fx.select(Clima.TIPOS.find(str((Projeto.info.get("clima", {}) as Dictionary).get("fixo", ""))) + 1)
	fx.item_selected.connect(func(i: int) -> void:
		var cl: Dictionary = Projeto.info.get("clima", {})
		cl["fixo"] = "" if i == 0 else Clima.TIPOS[i - 1]
		Projeto.info["clima"] = cl
		_sujo = true)
	_props.add_child(fx)
	_num("Minutos de jogo por segundo", Relogio.escala, 0, 120, 0.5, func(v: float) -> void: Relogio.escala = v)
	_num("Minutos num dia", float(cal["minutos_por_dia"]), 60, 10000, 10, func(v: float) -> void: _cal("minutos_por_dia", int(v)))
	_num("Dias num mês", float(cal["dias_por_mes"]), 1, 400, 1, func(v: float) -> void: _cal("dias_por_mes", int(v)))
	_num("Sol nasce (hora)", float(cal["nascer"]), 0, 12, 0.25, func(v: float) -> void: _cal("nascer", v))
	_num("Sol se põe (hora)", float(cal["por"]), 12, 24, 0.25, func(v: float) -> void: _cal("por", v))
	var lm := Label.new()
	lm.text = "Meses (separe por vírgula)"
	_props.add_child(lm)
	var meses := LineEdit.new()
	meses.text = ", ".join(cal["meses"])
	meses.text_submitted.connect(func(t: String) -> void: _cal("meses", _lista(t)))
	meses.focus_exited.connect(func() -> void: _cal("meses", _lista(meses.text)))
	_props.add_child(meses)
	var le := Label.new()
	le.text = "Estações (separe por vírgula)"
	_props.add_child(le)
	var est := LineEdit.new()
	est.text = ", ".join(cal["estacoes"])
	est.focus_exited.connect(func() -> void: _cal("estacoes", _lista(est.text)))
	_props.add_child(est)
	_props.add_child(HSeparator.new())
	var clima: Dictionary = Projeto.info.get("clima", {})
	_num("Nuvens (0 a 1)", float(clima.get("nublado", mundo.ceu.nublado)), 0, 1, 0.05, func(v: float) -> void:
		mundo.ceu.nublado = v
		_clima("nublado", v))
	_num("Névoa", float(clima.get("nevoa", mundo.ceu.nevoa_base)) * 1000.0, 0, 30, 0.1, func(v: float) -> void:
		mundo.ceu.nevoa_base = v / 1000.0
		_clima("nevoa", v / 1000.0))


func _lista(t: String) -> Array:
	var r: Array = []
	for parte in t.split(","):
		var s := parte.strip_edges()
		if s != "":
			r.append(s)
	return r


func _cal(chave: String, v: Variant) -> void:
	if v is Array and (v as Array).is_empty():
		return
	Relogio.calendario[chave] = v
	if not Projeto.info.has("calendario"):
		Projeto.info["calendario"] = {}
	Projeto.info["calendario"][chave] = v
	_sujo = true


func _clima(chave: String, v: float) -> void:
	if not Projeto.info.has("clima"):
		Projeto.info["clima"] = {}
	Projeto.info["clima"][chave] = v
	_sujo = true


func _lista_regioes() -> void:
	_props.add_child(HSeparator.new())
	for r: Dictionary in Registro.todos("regioes"):
		var h := HBoxContainer.new()
		var nome := LineEdit.new()
		nome.text = str(r.get("nome", ""))
		nome.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var def := r
		nome.text_submitted.connect(func(t: String) -> void:
			var d2 := def.duplicate(true)
			d2["nome"] = t
			Registro.registrar("regioes", d2, true))
		h.add_child(nome)
		var toc := CheckBox.new()
		toc.text = "Intocável"
		toc.button_pressed = bool(r.get("intocavel", false))
		toc.toggled.connect(func(v: bool) -> void:
			var d3 := def.duplicate(true)
			d3["intocavel"] = v
			Registro.registrar("regioes", d3, true))
		h.add_child(toc)
		# nível dos bichos da região: soma ao nível que sobe com os dias
		var nx := SpinBox.new()
		nx.min_value = -20
		nx.max_value = 60
		nx.value = int(r.get("nivel_extra", 0))
		nx.prefix = "Nível +"
		nx.tooltip_text = "Níveis a mais (ou a menos) dos bichos daqui, somados ao nível que sobe com os dias"
		nx.value_changed.connect(func(v: float) -> void:
			var d8 := def.duplicate(true)
			d8["nivel_extra"] = int(v)
			Registro.registrar("regioes", d8, true))
		h.add_child(nx)
		var x := Button.new()
		x.text = "✕"
		x.pressed.connect(func() -> void:
			Registro.remover("regioes", str(def["id"]))
			_montar_props())
		h.add_child(x)
		_props.add_child(h)
		var h2 := HBoxContainer.new()
		var tf := OptionButton.new()
		tf.add_item("Tempo do bioma")
		for t: String in Clima.TIPOS:
			tf.add_item("Sempre: " + str(Clima.NOMES[t]))
		tf.select(Clima.TIPOS.find(str(r.get("clima_fixo", ""))) + 1)
		tf.item_selected.connect(func(i: int) -> void:
			var d4 := def.duplicate(true)
			d4["clima_fixo"] = "" if i == 0 else Clima.TIPOS[i - 1]
			Registro.registrar("regioes", d4, true))
		h2.add_child(tf)
		var rn := OptionButton.new()
		rn.add_item("Sem reino")
		rn.set_item_metadata(0, "")
		var sel_r := 0
		for rd: Dictionary in Registro.todos("reinos"):
			rn.add_item(str(rd.get("nome", rd["id"])))
			rn.set_item_metadata(rn.item_count - 1, str(rd["id"]))
			if str(rd["id"]) == str(r.get("reino", "")):
				sel_r = rn.item_count - 1
		rn.select(sel_r)
		rn.item_selected.connect(func(i: int) -> void:
			var d7 := def.duplicate(true)
			d7["reino"] = str(rn.get_item_metadata(i))
			Registro.registrar("regioes", d7, true))
		h2.add_child(rn)
		var so := OptionButton.new()
		var sons := ["", "campo", "floresta", "vento", "pantano", "mar", "nenhum"]
		for s: String in sons:
			so.add_item("Som do bioma" if s == "" else "Som: " + s)
		so.select(maxi(0, sons.find(str(r.get("som", "")))))
		so.item_selected.connect(func(i: int) -> void:
			var d5 := def.duplicate(true)
			d5["som"] = sons[i]
			Registro.registrar("regioes", d5, true))
		h2.add_child(so)
		_props.add_child(h2)
		# música do lugar: um momento da trilha ou um arquivo seu
		var hm := HBoxContainer.new()
		var lm := Label.new()
		lm.text = "Música"
		hm.add_child(lm)
		var om := OptionButton.new()
		var momentos: Array = [["", "automática (pelo que acontece)"], ["explorar", "explorar"], ["vila", "vila"], ["perigo", "perigo"],
			["luta", "luta"], ["chefe", "chefe"], ["menu", "a do menu"]]
		var atual_m := str(r.get("musica", ""))
		for im in momentos.size():
			om.add_item(str(momentos[im][1]))
			if momentos[im][0] == atual_m:
				om.selected = im
		om.item_selected.connect(func(i: int) -> void:
			var d7 := def.duplicate(true)
			d7["musica"] = str(momentos[i][0])
			Registro.registrar("regioes", d7, true))
		hm.add_child(om)
		_props.add_child(hm)
		var mus := LineEdit.new()
		mus.placeholder_text = "ou um arquivo seu (.ogg, .mp3)"
		mus.text = atual_m if atual_m.get_extension() != "" else ""
		mus.text_submitted.connect(func(t: String) -> void:
			var d6 := def.duplicate(true)
			d6["musica"] = t.strip_edges()
			Registro.registrar("regioes", d6, true))
		_props.add_child(mus)


func _lista_lagos() -> void:
	_props.add_child(HSeparator.new())
	for d: Dictionary in Registro.todos("lagos"):
		var l := Label.new()
		l.text = str(d.get("nome", d["id"]))
		_props.add_child(l)
		var h := HBoxContainer.new()
		var def := d
		var nv := SpinBox.new()
		nv.min_value = -50
		nv.max_value = 400
		nv.step = 0.1
		nv.value = float(d.get("nivel", 0.0))
		nv.prefix = "nível"
		nv.value_changed.connect(func(v: float) -> void:
			var d2 := def.duplicate(true)
			d2["nivel"] = v
			Registro.registrar("lagos", d2, true))
		h.add_child(nv)
		var x := Button.new()
		x.text = "✕"
		x.pressed.connect(func() -> void:
			Registro.remover("lagos", str(def["id"]))
			_montar_props())
		h.add_child(x)
		_props.add_child(h)


# ---------------------------------------------------------------- câmera e mira

func _alternar_cima() -> void:
	_de_cima = not _de_cima
	var pivo := cam.get_parent() as Node3D
	if _de_cima:
		pivo.global_position.y = maxf(pivo.global_position.y, 260.0)
		_arfagem = -1.5
		_guinada = 0.0
	else:
		_arfagem = -0.5
	mundo.ceu.fator_nevoa = 0.0 if _de_cima else 1.0
	mundo.terreno.distancia = 14 if _de_cima else 8


func _process(delta: float) -> void:
	var pivo := cam.get_parent() as Node3D
	var mover := Vector3.ZERO
	if vista.has_focus() or vista.get_global_rect().has_point(get_global_mouse_position()):
		if Input.is_key_pressed(KEY_W):
			mover.z -= 1
		if Input.is_key_pressed(KEY_S):
			mover.z += 1
		if Input.is_key_pressed(KEY_A):
			mover.x -= 1
		if Input.is_key_pressed(KEY_D):
			mover.x += 1
		if Input.is_key_pressed(KEY_E):
			mover.y += 1
		if Input.is_key_pressed(KEY_Q):
			mover.y -= 1
	var vel := 40.0 if Input.is_key_pressed(KEY_SHIFT) else 14.0
	vel *= maxf(1.0, (pivo.global_position.y - mundo.altura(pivo.global_position.x, pivo.global_position.z)) / 40.0)
	var base := Basis(Vector3.UP, _guinada)
	pivo.global_position += (base * Vector3(mover.x, 0, mover.z) + Vector3(0, mover.y, 0)) * vel * delta
	var chao := mundo.altura(pivo.global_position.x, pivo.global_position.z)
	pivo.global_position.y = maxf(pivo.global_position.y, chao + 1.5)
	pivo.rotation = Vector3(_arfagem, _guinada, 0)
	_atualizar_mira()
	if _cons and _cons.ativa(ferramenta):
		_cons.atualizar(_mira)
		if ferramenta == "destruir":
			_cursor.scale = Vector3.ONE * _cons.raio_dano
	if _ter and _ter.ativa(ferramenta):
		_ter.atualizar(_mira)
	if _pintando and _mira != Vector3.INF:
		_pincelar(delta)


func _atualizar_mira() -> void:
	var m := vista.get_local_mouse_position()
	if not Rect2(Vector2.ZERO, vista.size).has_point(m):
		_cursor.visible = false
		return
	var escala := Vector2(vp.size) / vista.size
	var origem := cam.project_ray_origin(m * escala)
	var dir := cam.project_ray_normal(m * escala)
	_mira = _raio_chao(origem, dir)
	_cursor.visible = _mira != Vector3.INF and not ferramenta in ["gerador", "agua", "ceu", "biomas", "materiais", "peca", "prefab", "apagar_peca", "conectar"]
	if _mira != Vector3.INF:
		_cursor.global_position = _mira + Vector3(0, 0.15, 0)
		_cursor.scale = Vector3.ONE * (raio if not ferramenta in ["estrada", "regiao", "rio"] else (largura_rio * 0.5 if ferramenta == "rio" else 1.0))
		var reg := mundo.nome_lugar(_mira)
		var cl := mundo.dados.clima_em(_mira.x, _mira.z)
		var bio := mundo.dados.bioma_em(_mira.x, _mira.z)
		_status.text = "x %d  z %d  ·  altura %.1f m  ·  inclinação %.0f%%  ·  %s  ·  calor %.2f  umidade %.2f  ·  %s" % [_mira.x, _mira.z, _mira.y,
			mundo.dados.inclinacao(_mira.x, _mira.z) * 100.0, str(bio.get("nome", "")), cl.x, cl.y, reg]


## Anda pelo raio até entrar no chão (funciona longe da câmera, onde ainda não há colisão).
func _raio_chao(origem: Vector3, dir: Vector3) -> Vector3:
	var t := 0.0
	var passo := 1.0
	var antes := origem
	while t < 3000.0:
		var p := origem + dir * t
		if not mundo.dados.dentro(p.x, p.z) and t > 50.0:
			return Vector3.INF
		if p.y <= mundo.altura(p.x, p.z):
			var a := antes
			var b := p
			for i in 10:
				var meio := (a + b) * 0.5
				if meio.y <= mundo.altura(meio.x, meio.z):
					b = meio
				else:
					a = meio
			return b
		antes = p
		t += passo
		passo = minf(passo * 1.05, 6.0)
	return Vector3.INF


func _entrada_vista(e: InputEvent) -> void:
	if e is InputEventMouseButton:
		var b := e as InputEventMouseButton
		if b.button_index == MOUSE_BUTTON_RIGHT:
			if ferramenta in ["estrada", "regiao", "rio", "muralha"] and b.pressed and not _pontos.is_empty():
				_terminar_linha()
				return
			_girando = b.pressed
		elif b.button_index == MOUSE_BUTTON_WHEEL_UP and b.pressed:
			var pivo := cam.get_parent() as Node3D
			pivo.global_position += -pivo.global_transform.basis.z * 6.0
		elif b.button_index == MOUSE_BUTTON_WHEEL_DOWN and b.pressed:
			var pivo2 := cam.get_parent() as Node3D
			pivo2.global_position += pivo2.global_transform.basis.z * 6.0
		elif b.button_index == MOUSE_BUTTON_LEFT:
			vista.grab_focus()
			if b.pressed:
				_clique()
			elif _pintando:
				_terminar_pincelada()
			elif _ter and _ter.ativa(ferramenta):
				_ter.soltar(_mira)
	elif e is InputEventMouseMotion and _girando:
		var m := e as InputEventMouseMotion
		_guinada -= m.relative.x * 0.005
		_arfagem = clampf(_arfagem - m.relative.y * 0.005, -1.55, 0.6)
	elif e is InputEventKey and e.pressed and (e as InputEventKey).keycode == KEY_R and not (e as InputEventKey).ctrl_pressed:
		if _ter.ativa(ferramenta):
			_ter.girar_tecla(15.0)
		else:
			_cons.girar(15.0 if (e as InputEventKey).shift_pressed else 90.0)
	elif e is InputEventKey and e.pressed and (e as InputEventKey).keycode in [KEY_ENTER, KEY_KP_ENTER] and not _pontos.is_empty():
		_terminar_linha()
	elif e is InputEventKey and e.pressed and (e as InputEventKey).ctrl_pressed:
		var k := (e as InputEventKey).keycode
		if k == KEY_Z:
			Comandos.desfazer()
			if _cons and _cons.ativa(ferramenta):
				_montar_props()
			get_viewport().set_input_as_handled()
		elif k == KEY_Y:
			Comandos.refazer()
			get_viewport().set_input_as_handled()
		elif k == KEY_S:
			salvar()
			get_viewport().set_input_as_handled()


func _clique() -> void:
	if _cons and _cons.ativa(ferramenta):
		_cons.clique(_mira)
		return
	if _pes and _pes.ativa(ferramenta):
		_pes.clique(_mira)
		return
	if _ter and _ter.ativa(ferramenta):
		_ter.clique(_mira)
		return
	if _mira == Vector3.INF:
		return
	match ferramenta:
		"estrada", "regiao", "rio":
			_pontos.append(_mira)
			_marcar_ponto(_mira)
		"lago":
			var n := Registro.todos("lagos").size() + 1
			var d := {"id": Registro.novo_id("lagos", "lago %d" % n), "nome": "Lago %d" % n, "centro": [_mira.x, _mira.z],
				"raio": raio, "nivel": _mira.y + 0.6, "fluido": fluido}
			Comandos.executar("Lago", func() -> void: Registro.registrar("lagos", d, true), func() -> void: Registro.remover("lagos", str(d["id"])))
			_montar_props()
		"gerador", "agua", "ceu":
			pass
		_:
			_pintando = true
			_registro = {}
			_mexidos = {}
			_alvo_h = _mira.y
			Comandos.comecar("Pincel")


func _pincelar(dt: float) -> void:
	var d := mundo.dados
	if ferramenta == "bioma":
		var cs := PincelTerreno.pintar_bioma(d, _bioma_pincel, _mira, raio, _registro, _protegido)
		for c0: Vector2i in cs:
			_mexidos[c0] = true
		mundo.terreno.refazer(cs)
		return
	if ferramenta in ["tirar_plantas", "devolver_plantas"]:
		var mud := mundo.natureza.pincel(_mira, raio, ferramenta == "tirar_plantas")
		for k: String in mud:
			if not _registro.has("plantas"):
				_registro["plantas"] = {}
			if not (_registro["plantas"] as Dictionary).has(k):
				_registro["plantas"][k] = mud[k]
		return
	# máscara e simetria (FerramentasTerreno) valem para todos os pincéis
	var prot := _ter.protecao(_protegido)
	var chunks: Array = []
	for p: Vector3 in _ter.pontos(_mira):
		chunks.append_array(PincelTerreno.aplicar(d, ferramenta, p, raio, forca, queda, minf(dt, 0.1), _alvo_h, degrau, _registro, prot))
	for c: Vector2i in chunks:
		_mexidos[c] = true
	mundo.terreno.refazer(chunks)


func _protegido(vx: int, vz: int) -> bool:
	for r: Dictionary in Registro.todos("regioes"):
		if not bool(r.get("intocavel", false)):
			continue
		var poli := PackedVector2Array()
		for v: Variant in r.get("area", []):
			poli.append(Vector2(float(v[0]), float(v[1])))
		if poli.size() >= 3 and Geometry2D.is_point_in_polygon(Vector2(vx, vz), poli):
			return true
	return false


func _terminar_pincelada() -> void:
	_pintando = false
	var reg := _registro.duplicate(true)
	var mex := _mexidos.keys()
	var nat := mundo.natureza
	var d := mundo.dados
	var ter := mundo.terreno
	if reg.has("plantas"):
		var pl: Dictionary = reg["plantas"]
		Comandos.registrar("Plantas", func() -> void: nat.reverter_pincel(pl, false), func() -> void: nat.reverter_pincel(pl, true))
	else:
		Comandos.registrar("Pincel",
			func() -> void:
				ter.refazer(PincelTerreno.reverter(d, reg, 1.0))
				nat.refazer(mex),
			func() -> void:
				ter.refazer(PincelTerreno.reverter(d, reg, -1.0))
				nat.refazer(mex))
		nat.refazer(mex)
	Comandos.terminar()
	_sujo = true


func _marcar_ponto(p: Vector3) -> void:
	var mi := MeshInstance3D.new()
	var s := SphereMesh.new()
	s.radius = 0.6
	s.height = 1.2
	mi.mesh = s
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(1, 0.85, 0.4)
	m.emission_enabled = true
	m.emission = Color(1, 0.8, 0.3)
	mi.material_override = m
	vp.add_child(mi)
	mi.global_position = p + Vector3(0, 0.6, 0)
	_marcas_pontos.append(mi)


func _limpar_pontos() -> void:
	for n: Node in _marcas_pontos:
		if is_instance_valid(n):
			n.queue_free()
	_marcas_pontos.clear()


func _terminar_linha() -> void:
	var pts := _pontos.duplicate()
	_pontos.clear()
	_limpar_pontos()
	if ferramenta == "estrada" and pts.size() >= 2:
		var reg := {}
		var mexidos: Array = []
		for i in pts.size() - 1:
			for c: Vector2i in PincelTerreno.estrada(mundo.dados, pts[i], pts[i + 1], largura_estrada, reg):
				if not mexidos.has(c):
					mexidos.append(c)
		mundo.terreno.refazer(mexidos)
		mundo.natureza.refazer(mexidos)
		var d := mundo.dados
		var ter := mundo.terreno
		var n := Registro.todos("estradas").size() + 1
		var def := {"id": Registro.novo_id("estradas", "estrada %d" % n), "nome": "Estrada %d" % n, "largura": largura_estrada,
			"pontos": pts.map(func(p: Vector3) -> Array: return [p.x, p.z])}
		Registro.registrar("estradas", def, true)
		Comandos.registrar("Estrada",
			func() -> void:
				ter.refazer(PincelTerreno.reverter(d, reg, 1.0))
				Registro.registrar("estradas", def, true),
			func() -> void:
				ter.refazer(PincelTerreno.reverter(d, reg, -1.0))
				Registro.remover("estradas", str(def["id"])))
		_sujo = true
	elif ferramenta == "rio" and pts.size() >= 2:
		criar_rio(pts)
	elif ferramenta == "muralha" and pts.size() >= 2:
		_cons.criar_linha(pts)
	elif ferramenta == "regiao" and pts.size() >= 3:
		var dlg := AcceptDialog.new()
		dlg.title = "Nome da região"
		var le := LineEdit.new()
		le.placeholder_text = "Nome"
		dlg.add_child(le)
		dlg.confirmed.connect(func() -> void:
			var nome := le.text.strip_edges()
			if nome == "":
				return
			var def2 := {"id": Registro.novo_id("regioes", nome), "nome": nome, "area": pts.map(func(p: Vector3) -> Array: return [p.x, p.z])}
			Comandos.executar("Região", func() -> void: Registro.registrar("regioes", def2, true), func() -> void: Registro.remover("regioes", str(def2["id"])))
			_montar_props())
		add_child(dlg)
		dlg.popup_centered(Vector2i(320, 120))
		le.grab_focus()


# ---------------------------------------------------------------- rios e fluidos

func _escolha_fluido() -> void:
	var l := Label.new()
	l.text = "Do que é feito"
	_props.add_child(l)
	var op := OptionButton.new()
	var sel := 0
	for f: Dictionary in Registro.todos("fluidos"):
		op.add_item(str(f.get("nome", f["id"])))
		op.set_item_metadata(op.item_count - 1, str(f["id"]))
		if str(f["id"]) == fluido:
			sel = op.item_count - 1
	if op.item_count > 0:
		op.select(sel)
	op.item_selected.connect(func(i: int) -> void: fluido = str(op.get_item_metadata(i)))
	_props.add_child(op)


## Cria um rio pelos pontos (Vector3) clicados: curva, leito cavado, definição.
func criar_rio(pts: Array) -> Dictionary:
	var p2: Array = []
	for p: Vector3 in pts:
		p2.append([p.x, p.z])
	var d := mundo.dados
	var curva := Rio.calcular_curva(d, p2)
	var reg := {}
	var mex := PincelTerreno.leito(d, curva, largura_rio, profundidade_rio, reg)
	mundo.terreno.refazer(mex)
	mundo.natureza.refazer(mex)
	var n := Registro.todos("rios").size() + 1
	var def := {"id": Registro.novo_id("rios", "rio %d" % n), "nome": "Rio %d" % n, "pontos": p2, "curva": curva,
		"largura": largura_rio, "profundidade": profundidade_rio, "velocidade": velocidade_rio, "fluido": fluido}
	Registro.registrar("rios", def, true)
	var ter := mundo.terreno
	var nat := mundo.natureza
	Comandos.registrar("Rio",
		func() -> void:
			ter.refazer(PincelTerreno.reverter(d, reg, 1.0))
			nat.refazer(mex)
			Registro.registrar("rios", def, true),
		func() -> void:
			ter.refazer(PincelTerreno.reverter(d, reg, -1.0))
			nat.refazer(mex)
			Registro.remover("rios", str(def["id"])))
	_sujo = true
	_montar_props()
	return def


func _lista_rios() -> void:
	_props.add_child(HSeparator.new())
	for d: Dictionary in Registro.todos("rios"):
		var h := HBoxContainer.new()
		var nome := LineEdit.new()
		nome.text = str(d.get("nome", d["id"]))
		nome.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var def := d
		nome.text_submitted.connect(func(t: String) -> void:
			var d2 := def.duplicate(true)
			d2["nome"] = t
			Registro.registrar("rios", d2, true))
		h.add_child(nome)
		var vel := SpinBox.new()
		vel.min_value = 0
		vel.max_value = 12
		vel.step = 0.1
		vel.value = float(d.get("velocidade", 1.5))
		vel.tooltip_text = "Corrente (m/s)"
		vel.value_changed.connect(func(v: float) -> void:
			var d3 := def.duplicate(true)
			d3["velocidade"] = v
			Registro.registrar("rios", d3, true))
		h.add_child(vel)
		var x := Button.new()
		x.text = "✕"
		x.tooltip_text = "Tira a água (o leito cavado fica; use desfazer para voltar o chão)"
		x.pressed.connect(func() -> void:
			Comandos.executar("Tirar rio", func() -> void: Registro.remover("rios", str(def["id"])), func() -> void: Registro.registrar("rios", def, true))
			_montar_props())
		h.add_child(x)
		_props.add_child(h)


# ---------------------------------------------------------------- biomas

func _escolha_bioma() -> void:
	var l := Label.new()
	l.text = "Bioma para pintar"
	_props.add_child(l)
	var op := OptionButton.new()
	op.add_item("Voltar ao do clima")
	op.set_item_metadata(0, "")
	var sel := 0
	for b: Dictionary in mundo.dados.biomas:
		op.add_item(str(b.get("nome", b["id"])))
		op.set_item_metadata(op.item_count - 1, str(b["id"]))
		if str(b["id"]) == _bioma_pincel:
			sel = op.item_count - 1
	op.select(sel)
	_bioma_pincel = str(op.get_item_metadata(sel))
	op.item_selected.connect(func(i: int) -> void: _bioma_pincel = str(op.get_item_metadata(i)))
	_props.add_child(op)
	_dica("Pinta por cima do que o clima escolheu, sem mudar a semente. As bordas se misturam sozinhas.")


func _props_biomas() -> void:
	var lista := ItemList.new()
	lista.custom_minimum_size = Vector2(0, 150)
	var sel := -1
	for b: Dictionary in mundo.dados.biomas:
		lista.add_item(str(b.get("nome", b["id"])))
		lista.set_item_metadata(lista.item_count - 1, str(b["id"]))
		var cor := Color.html(str(b.get("grama", "5c8a45")))
		lista.set_item_icon_modulate(lista.item_count - 1, cor)
		lista.set_item_custom_fg_color(lista.item_count - 1, cor.lightened(0.35))
		if str(b["id"]) == _bioma_editando:
			sel = lista.item_count - 1
	if sel < 0 and lista.item_count > 0:
		sel = 0
		_bioma_editando = str(lista.get_item_metadata(0))
	if sel >= 0:
		lista.select(sel)
	lista.item_selected.connect(func(i: int) -> void:
		_bioma_editando = str(lista.get_item_metadata(i))
		_montar_props())
	_props.add_child(lista)
	var h := HBoxContainer.new()
	for a: Array in [["Novo", _novo_bioma], ["Duplicar", _duplicar_bioma], ["Apagar", _apagar_bioma]]:
		var b := Button.new()
		b.text = a[0]
		b.pressed.connect(a[1])
		h.add_child(b)
	_props.add_child(h)
	if _bioma_editando == "" or not Registro.existe("biomas", _bioma_editando):
		return
	var def := Registro.obter("biomas", _bioma_editando).duplicate(true)
	var mudar := func(chave: String, v: Variant) -> void:
		def[chave] = v
		_salvar_bioma(def)
	_props.add_child(HSeparator.new())
	var ln := Label.new()
	ln.text = "Nome"
	_props.add_child(ln)
	var nome := LineEdit.new()
	nome.text = str(def.get("nome", ""))
	nome.text_submitted.connect(func(t: String) -> void: mudar.call("nome", t))
	nome.focus_exited.connect(func() -> void:
		if nome.text != str(def.get("nome", "")):
			mudar.call("nome", nome.text))
	_props.add_child(nome)
	var lc := Label.new()
	lc.text = "Cor da grama"
	_props.add_child(lc)
	var cor_b := ColorPickerButton.new()
	cor_b.color = Color.html(str(def.get("grama", "5c8a45")))
	cor_b.custom_minimum_size = Vector2(0, 30)
	cor_b.popup_closed.connect(func() -> void: mudar.call("grama", cor_b.color.to_html(false)))
	_props.add_child(cor_b)
	var so := CheckBox.new()
	so.text = "Só aparece onde for pintado"
	so.button_pressed = bool(def.get("so_pintado", false))
	so.toggled.connect(func(v: bool) -> void: mudar.call("so_pintado", v))
	_props.add_child(so)
	if not bool(def.get("so_pintado", false)):
		for faixa: Array in [["temperatura", "Calor (de, até)"], ["umidade", "Umidade (de, até)"]]:
			var f: Array = def.get(faixa[0], [0.0, 1.0])
			var k: String = faixa[0]
			_num(str(faixa[1]) + " — de", float(f[0]), 0, 1, 0.01, func(v: float) -> void:
				var f2: Array = (def.get(k, [0.0, 1.0]) as Array).duplicate()
				f2[0] = v
				mudar.call(k, f2))
			_num(str(faixa[1]) + " — até", float(f[1]), 0, 1, 0.01, func(v: float) -> void:
				var f3: Array = (def.get(k, [0.0, 1.0]) as Array).duplicate()
				f3[1] = v
				mudar.call(k, f3))
		var alt: Array = def.get("altitude", [-9999, 9999])
		_num("Altitude acima do mar — de (m)", float(alt[0]), -9999, 9999, 1, func(v: float) -> void:
			var a2: Array = (def.get("altitude", [-9999, 9999]) as Array).duplicate()
			a2[0] = v
			mudar.call("altitude", a2))
		_num("Prioridade nas bordas", float(def.get("prioridade", 1.0)), 0.1, 10, 0.1, func(v: float) -> void: mudar.call("prioridade", v))
	var ls := Label.new()
	ls.text = "Chão a mais (0 a 1)"
	ls.add_theme_color_override("font_color", Config.DOURADO)
	_props.add_child(ls)
	for canal in ["terra", "pedra", "areia", "neve"]:
		var ch: String = canal
		_num(PincelTerreno.NOMES[ch], float((def.get("solo", {}) as Dictionary).get(ch, 0.0)), 0, 1, 0.05, func(v: float) -> void:
			var s2: Dictionary = (def.get("solo", {}) as Dictionary).duplicate()
			s2[ch] = v
			mudar.call("solo", s2))
	var lv := Label.new()
	lv.text = "Plantas (quantas vezes a base)"
	lv.add_theme_color_override("font_color", Config.DOURADO)
	_props.add_child(lv)
	_num("Capim", float(def.get("densidade", 1.0)), 0, 2, 0.05, func(v: float) -> void: mudar.call("densidade", v))
	for pl: Dictionary in Registro.todos("plantas"):
		var pid := str(pl["id"])
		_num(str(pl.get("nome", pid)), float((def.get("vegetacao", {}) as Dictionary).get(pid, def.get("outras", 0.5))), 0, 2.5, 0.05, func(v: float) -> void:
			var v2: Dictionary = (def.get("vegetacao", {}) as Dictionary).duplicate()
			v2[pid] = v
			mudar.call("vegetacao", v2))
	var lk := Label.new()
	lk.text = "Clima (chance de cada tempo)"
	lk.add_theme_color_override("font_color", Config.DOURADO)
	_props.add_child(lk)
	for tempo: Array in [["chuva", "Chuva"], ["tempestade", "Tempestade"], ["neve", "Neve caindo"], ["neblina", "Neblina"], ["vento", "Vento (força)"]]:
		var tk: String = tempo[0]
		_num(str(tempo[1]), float((def.get("clima", {}) as Dictionary).get(tk, 0.0)), 0, 1, 0.01, func(v: float) -> void:
			var c2: Dictionary = (def.get("clima", {}) as Dictionary).duplicate()
			c2[tk] = v
			mudar.call("clima", c2))
	var lsom := Label.new()
	lsom.text = "Som ambiente"
	_props.add_child(lsom)
	var som := OptionButton.new()
	var sons := ["nenhum", "campo", "floresta", "vento", "pantano", "mar"]
	for s: String in sons:
		som.add_item(s)
	som.select(maxi(0, sons.find(str(def.get("som", "campo")))))
	som.item_selected.connect(func(i: int) -> void: mudar.call("som", sons[i]))
	_props.add_child(som)
	var lp := Label.new()
	lp.text = "Perigos"
	_props.add_child(lp)
	for perigo: Array in [["frio", "Frio (de noite, nevando ou no inverno: mais fome)"], ["calor", "Calor (de dia: estamina volta mais devagar)"]]:
		var pk: String = perigo[0]
		var cb := CheckBox.new()
		cb.text = perigo[1]
		cb.button_pressed = (def.get("perigos", []) as Array).has(pk)
		cb.toggled.connect(func(v: bool) -> void:
			var p2: Array = (def.get("perigos", []) as Array).duplicate()
			if v and not p2.has(pk):
				p2.append(pk)
			elif not v:
				p2.erase(pk)
			mudar.call("perigos", p2))
		_props.add_child(cb)


func _salvar_bioma(def: Dictionary) -> void:
	var antes := Registro.obter("biomas", str(def["id"])).duplicate(true)
	var depois := def.duplicate(true)
	_mudar_valor("Bioma", func() -> void: Registro.registrar("biomas", depois, true), func() -> void: Registro.registrar("biomas", antes, true))


func _novo_bioma() -> void:
	var n := Registro.todos("biomas").size() + 1
	var def := {"id": Registro.novo_id("biomas", "bioma %d" % n), "nome": "Bioma %d" % n, "ordem": 100 + n, "so_pintado": true,
		"grama": "5c8a45", "solo": {}, "densidade": 1.0, "vegetacao": {}, "clima": {}, "som": "campo", "perigos": [], "fauna": []}
	Comandos.executar("Novo bioma", func() -> void: Registro.registrar("biomas", def, true), func() -> void: Registro.remover("biomas", str(def["id"])))
	_bioma_editando = str(def["id"])
	_montar_props()


func _duplicar_bioma() -> void:
	if not Registro.existe("biomas", _bioma_editando):
		return
	var def := Registro.obter("biomas", _bioma_editando).duplicate(true)
	def["nome"] = str(def.get("nome", "")) + " (cópia)"
	def["id"] = Registro.novo_id("biomas", str(def["nome"]))
	def["ordem"] = int(def.get("ordem", 50)) + 100
	Comandos.executar("Duplicar bioma", func() -> void: Registro.registrar("biomas", def, true), func() -> void: Registro.remover("biomas", str(def["id"])))
	_bioma_editando = str(def["id"])
	_montar_props()


func _apagar_bioma() -> void:
	if not Registro.existe("biomas", _bioma_editando):
		return
	if Registro.origem("biomas", _bioma_editando) != "projeto":
		_status.text = "Os biomas que vêm com o jogo não se apagam; dá para mudar ou marcar \"só aparece onde for pintado\"."
		return
	var def := Registro.obter("biomas", _bioma_editando).duplicate(true)
	Comandos.executar("Apagar bioma", func() -> void: Registro.remover("biomas", str(def["id"])), func() -> void: Registro.registrar("biomas", def, true))
	_bioma_editando = ""
	_montar_props()


# ---------------------------------------------------------------- materiais do chão

var _material_editando := "terra"


func _props_materiais() -> void:
	var op := OptionButton.new()
	var sel := 0
	for d: Dictionary in Registro.todos("materiais_chao"):
		op.add_item(str(d.get("nome", d["id"])))
		op.set_item_metadata(op.item_count - 1, str(d["id"]))
		if str(d["id"]) == _material_editando:
			sel = op.item_count - 1
	op.select(sel)
	op.item_selected.connect(func(i: int) -> void:
		_material_editando = str(op.get_item_metadata(i))
		_montar_props())
	_props.add_child(op)
	if not Registro.existe("materiais_chao", _material_editando):
		return
	var def := Registro.obter("materiais_chao", _material_editando).duplicate(true)
	var mudar := func(chave: String, v: Variant) -> void:
		var antes := Registro.obter("materiais_chao", str(def["id"])).duplicate(true)
		def[chave] = v
		var depois := def.duplicate(true)
		_mudar_valor("Material", func() -> void: Registro.registrar("materiais_chao", depois, true), func() -> void: Registro.registrar("materiais_chao", antes, true))
	if str(def["id"]) == "grama":
		_dica("A cor da grama vem de cada bioma (Biomas). Aqui ficam as duas cores que fazem as manchas.")
	for par: Array in [["cor", "Cor"], ["cor2", "Cor das manchas"]]:
		var k: String = par[0]
		var l := Label.new()
		l.text = par[1]
		_props.add_child(l)
		var cb := ColorPickerButton.new()
		cb.color = Color.html(str(def.get(k, "888888")))
		cb.custom_minimum_size = Vector2(0, 30)
		cb.popup_closed.connect(func() -> void: mudar.call(k, cb.color.to_html(false)))
		_props.add_child(cb)
	_num("Velocidade de quem anda (1 = normal)", float(def.get("velocidade", 1.0)), 0.2, 1.5, 0.02, func(v: float) -> void: mudar.call("velocidade", v))
	var ls := Label.new()
	ls.text = "Som do passo"
	_props.add_child(ls)
	var so := OptionButton.new()
	var sons := ["passo", "passo_pedra"]
	for s: String in sons:
		so.add_item({"passo": "Macio", "passo_pedra": "Duro"}[s])
	so.select(maxi(0, sons.find(str(def.get("som_passo", "passo")))))
	so.item_selected.connect(func(i: int) -> void: mudar.call("som_passo", sons[i]))
	_props.add_child(so)
	_dica("Pinte o chão com as ferramentas de \"Pintar o chão\"; quem anda por cima sente a velocidade e ouve o passo daqui.")


# ---------------------------------------------------------------- mapa

func abrir_mapa(modo := "relevo") -> Window:
	var img := ImagemMundo.topografico(mundo.dados, 768) if modo == "relevo" else ImagemMundo.mapa_clima(mundo.dados, 384, modo).duplicate()
	var lado := int(clampf(get_viewport().get_visible_rect().size.y - 200.0, 320.0, 768.0))
	if img.get_width() != lado:
		img.resize(lado, lado, Image.INTERPOLATE_NEAREST if modo != "relevo" else Image.INTERPOLATE_BILINEAR)
	var w := Window.new()
	w.title = {"relevo": "Mapa topográfico (curvas a cada 10 m)", "biomas": "Mapa de biomas", "temperatura": "Mapa de calor", "umidade": "Mapa de umidade"}[modo]
	w.size = Vector2i(lado + 40, lado + 110)
	w.close_requested.connect(w.queue_free)
	var v := VBoxContainer.new()
	v.set_anchors_preset(Control.PRESET_FULL_RECT)
	w.add_child(v)
	var area := Control.new()
	area.custom_minimum_size = Vector2(lado, lado)
	area.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.add_child(area)
	var tr := TextureRect.new()
	tr.texture = ImageTexture.create_from_image(img)
	tr.size = Vector2(lado, lado)
	area.add_child(tr)
	var esc := float(lado) / mundo.dados.tamanho
	for r: Dictionary in Registro.todos("regioes"):
		var a: Array = r.get("area", [])
		if a.is_empty():
			continue
		var c := Vector2.ZERO
		for p: Variant in a:
			c += Vector2(float(p[0]), float(p[1]))
		c /= a.size()
		var l := Label.new()
		l.text = str(r.get("nome", ""))
		l.add_theme_color_override("font_color", Color("2a1a3a"))
		l.add_theme_font_size_override("font_size", 13)
		l.position = c * esc - Vector2(30, 8)
		area.add_child(l)
	var barra := HBoxContainer.new()
	v.add_child(barra)
	for par: Array in [["relevo", "Relevo"], ["biomas", "Biomas"], ["temperatura", "Calor"], ["umidade", "Umidade"]]:
		var bm := Button.new()
		bm.text = par[1]
		bm.toggle_mode = true
		bm.button_pressed = par[0] == modo
		var mm: String = par[0]
		bm.pressed.connect(func() -> void:
			w.queue_free()
			abrir_mapa(mm))
		barra.add_child(bm)
	var b := Button.new()
	b.text = "Salvar a imagem no projeto"
	b.pressed.connect(func() -> void:
		var arq := Projeto.caminho("mapa_%s.png" % modo)
		img.save_png(arq)
		b.text = "Salvo: mapa_%s.png" % modo)
	barra.add_child(b)
	if modo == "biomas":
		var leg := HFlowContainer.new()
		for bd: Dictionary in mundo.dados.biomas:
			var lb := Label.new()
			lb.text = "■ " + str(bd.get("nome", ""))
			lb.add_theme_color_override("font_color", Color.html(str(bd.get("grama", "5c8a45"))).lightened(0.2))
			leg.add_child(lb)
		v.add_child(leg)
	add_child(w)
	w.popup_centered()
	return w


func salvar() -> void:
	mundo.salvar()
	Projeto.salvar_info()
	if Projeto.estado.is_empty():
		Projeto.estado = {}
	Projeto.estado["natureza"] = mundo.natureza.estado()
	Projeto.estado["relogio"] = Relogio.estado()
	Projeto.salvar_json_atomico(Projeto.caminho("save/estado.json"), Projeto.estado)
	_sujo = false
	Barramento.emitir("mundo_salvo", {"projeto": Projeto.info.get("id", "")})
