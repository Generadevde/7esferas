class_name TelaConfig
extends Control
## Configurações: teclas (remapear), gráficos, som e acessibilidade.

var _esperando := ""      # ação esperando uma tecla nova
var _botoes := {}


func _init() -> void:
	name = "Configuracoes"
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_preset(Control.PRESET_FULL_RECT)


func _ready() -> void:
	var fundo := ColorRect.new()
	fundo.color = Color(0.02, 0.02, 0.03, 0.85)
	fundo.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(fundo)
	var painel := PanelContainer.new()
	painel.set_anchors_preset(Control.PRESET_FULL_RECT)
	painel.offset_left = 120
	painel.offset_right = -120
	painel.offset_top = 50
	painel.offset_bottom = -50
	add_child(painel)
	var v := VBoxContainer.new()
	painel.add_child(v)
	var topo := HBoxContainer.new()
	v.add_child(topo)
	topo.add_child(Config.titulo("Configurações", 24))
	var esp := Control.new()
	esp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	topo.add_child(esp)
	var fechar := Button.new()
	fechar.text = "Fechar"
	fechar.pressed.connect(func() -> void:
		Config.salvar()
		Sons.tocar("fechar")
		queue_free())
	topo.add_child(fechar)
	var abas := TabContainer.new()
	abas.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(abas)
	abas.add_child(_aba_teclas())
	abas.add_child(_aba_graficos())
	abas.add_child(_aba_som())
	abas.add_child(_aba_acessibilidade())


func _aba_teclas() -> Control:
	var rol := ScrollContainer.new()
	rol.name = "Teclas"
	var g := GridContainer.new()
	g.columns = 3
	g.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	g.add_theme_constant_override("h_separation", 14)
	rol.add_child(g)
	for acao: String in Config.TECLAS_PADRAO:
		var l := Label.new()
		l.text = Config.NOMES_ACOES.get(acao, acao)
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		g.add_child(l)
		for i in 2:
			var b := Button.new()
			b.custom_minimum_size = Vector2(150, 30)
			var lista: Array = Config.teclas.get(acao, [])
			b.text = Config.nome_codigo(lista[i]) if i < lista.size() else "—"
			b.pressed.connect(_esperar.bind(acao, i, b))
			g.add_child(b)
			_botoes["%s#%d" % [acao, i]] = b
	var rest := Button.new()
	rest.text = "Voltar às teclas de fábrica"
	rest.pressed.connect(func() -> void:
		Config.restaurar_teclas()
		_atualizar_botoes())
	g.add_child(rest)
	return rol


func _atualizar_botoes() -> void:
	for chave: String in _botoes:
		var partes := chave.split("#")
		var lista: Array = Config.teclas.get(partes[0], [])
		var i := int(partes[1])
		(_botoes[chave] as Button).text = Config.nome_codigo(lista[i]) if i < lista.size() else "—"


func _esperar(acao: String, i: int, b: Button) -> void:
	_esperando = "%s#%d" % [acao, i]
	b.text = "aperte uma tecla…"


func _input(e: InputEvent) -> void:
	if _esperando == "":
		return
	if (e is InputEventKey and e.pressed) or (e is InputEventMouseButton and e.pressed):
		var partes := _esperando.split("#")
		var codigo := Config.codigo_de(e)
		if e is InputEventKey and (e as InputEventKey).keycode == KEY_ESCAPE and partes[0] != "pausa":
			codigo = ""   # Esc apaga
		Config.trocar_tecla(partes[0], int(partes[1]), codigo)
		_esperando = ""
		_atualizar_botoes()
		get_viewport().set_input_as_handled()


func _deslizador(pai: Control, nome: String, de: float, ate: float, passo: float, valor: float, ao_mudar: Callable) -> void:
	var h := HBoxContainer.new()
	pai.add_child(h)
	var l := Label.new()
	l.text = nome
	l.custom_minimum_size = Vector2(260, 0)
	h.add_child(l)
	var s := HSlider.new()
	s.min_value = de
	s.max_value = ate
	s.step = passo
	s.value = valor
	s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(s)
	var n := Label.new()
	n.text = str(valor)
	n.custom_minimum_size = Vector2(50, 0)
	h.add_child(n)
	s.value_changed.connect(func(x: float) -> void:
		n.text = str(snappedf(x, passo))
		ao_mudar.call(x))


func _caixa(pai: Control, nome: String, valor: bool, ao_mudar: Callable) -> void:
	var c := CheckBox.new()
	c.text = nome
	c.button_pressed = valor
	c.toggled.connect(ao_mudar)
	pai.add_child(c)


func _aba_graficos() -> Control:
	var v := VBoxContainer.new()
	v.name = "Gráficos"
	var g := Config.graficos
	# atalho: baixa / média / alta muda distância, capim, sombras e partículas das magias
	var hq := HBoxContainer.new()
	var lq := Label.new()
	lq.text = "Qualidade"
	lq.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hq.add_child(lq)
	var oq := OptionButton.new()
	var niveis := ["baixa", "media", "alta"]
	for nq: String in ["Baixa (notebook mais fraco)", "Média", "Alta"]:
		oq.add_item(nq)
	oq.selected = maxi(0, niveis.find(str(g.get("qualidade", "media"))))
	oq.item_selected.connect(func(i: int) -> void:
		Config.aplicar_qualidade(niveis[i])
		Config.salvar()
		_reabrir_aba.call_deferred())
	hq.add_child(oq)
	v.add_child(hq)
	_deslizador(v, "Distância de visão (pedaços de 64 m)", 3, 14, 1, float(g["distancia_visao"]), func(x: float) -> void: g["distancia_visao"] = int(x))
	_deslizador(v, "Capim (densidade)", 0, 2, 0.1, float(g["capim"]), func(x: float) -> void: g["capim"] = x)
	_deslizador(v, "Campo de visão", 55, 100, 1, float(g["fov"]), func(x: float) -> void: g["fov"] = x)
	_caixa(v, "Sombras", bool(g["sombras"]), func(b: bool) -> void: g["sombras"] = b)
	_deslizador(v, "Quadros por segundo desejados (quanta gente aparece perto: o jogo põe gente enquanto mantém isso)", 30, 120, 5,
		float(g.get("fps_alvo", 60)), func(x: float) -> void: g["fps_alvo"] = int(x))
	_caixa(v, "Tela cheia", bool(g["tela_cheia"]), func(b: bool) -> void:
		g["tela_cheia"] = b
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if b else DisplayServer.WINDOW_MODE_WINDOWED))
	var c := Config.controle
	_deslizador(v, "Sensibilidade do mouse", 0.05, 1.0, 0.01, float(c["sensibilidade"]), func(x: float) -> void: c["sensibilidade"] = x)
	_caixa(v, "Inverter o mouse para cima/baixo", bool(c["inverter_y"]), func(b: bool) -> void: c["inverter_y"] = b)
	var nota := Label.new()
	nota.text = "Distância, capim e sombras valem ao entrar de novo no mundo."
	nota.add_theme_color_override("font_color", Color(0.6, 0.6, 0.6))
	v.add_child(nota)
	return v


func _aba_som() -> Control:
	var v := VBoxContainer.new()
	v.name = "Som"
	var a := Config.audio
	for par: Array in [["geral", "Volume geral"], ["musica", "Música"], ["efeitos", "Efeitos"], ["ambiente", "Ambiente"]]:
		_deslizador(v, par[1], 0, 1, 0.05, float(a[par[0]]), func(x: float) -> void:
			a[par[0]] = x
			Sons.aplicar_volumes())
	return v


func _aba_acessibilidade() -> Control:
	var v := VBoxContainer.new()
	v.name = "Acessibilidade"
	var a := Config.acessibilidade
	_deslizador(v, "Tremor da câmera", 0, 1, 0.05, float(a["tremor"]), func(x: float) -> void: a["tremor"] = x)
	_deslizador(v, "Clarões (magias fortes)", 0, 1, 0.05, float(a["flashes"]), func(x: float) -> void: a["flashes"] = x)
	_deslizador(v, "Tamanho da interface", 0.8, 1.5, 0.05, float(a["escala_interface"]), func(x: float) -> void:
		a["escala_interface"] = x
		get_tree().root.content_scale_factor = x)
	_caixa(v, "Dicas do tutorial na hora certa", bool(a.get("dicas", true)), func(b: bool) -> void: a["dicas"] = b)
	# o tema das janelas e do HUD (1.5)
	var ht := HBoxContainer.new()
	var lt := Label.new()
	lt.text = "Tema das janelas e do HUD"
	lt.custom_minimum_size = Vector2(260, 0)
	ht.add_child(lt)
	var ot := OptionButton.new()
	var ids: Array = Config.TEMAS.keys()
	for k in ids.size():
		ot.add_item(str(Config.TEMAS[ids[k]]["nome"]), k)
	ot.selected = maxi(0, ids.find(str(Config.aparencia.get("tema", "classico"))))
	ot.item_selected.connect(func(k: int) -> void:
		Config.aplicar_tema(str(ids[k]))
		Config.salvar())
	ht.add_child(ot)
	v.add_child(ht)
	var de_novo := Button.new()
	de_novo.text = "Mostrar as dicas de novo"
	de_novo.pressed.connect(func() -> void:
		a["dicas_vistas"] = []
		a["dicas"] = true
		Config.salvar()
		de_novo.text = "As dicas vão aparecer de novo")
	v.add_child(de_novo)
	return v



## Redesenha depois de um atalho que muda vários valores (volta na aba Gráficos).
func _reabrir_aba() -> void:
	for c: Node in get_children():
		c.free()
	_ready()
	for t: Node in find_children("*", "TabContainer", true, false):
		(t as TabContainer).current_tab = 1
