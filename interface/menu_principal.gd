extends Control
## Menu principal: continuar, mundos (novo, abrir, apagar), editores, configurações.

var _lista_mundos: ItemList
var _janela: Control
var _t := 0.0
var _fundo: Control
var _botoes: VBoxContainer


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	Projeto.garantir_principal()
	Sons.momento("menu")
	_fundo = Control.new()
	_fundo.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fundo.draw.connect(_desenhar_fundo)
	_fundo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_fundo)
	var titulo := Config.titulo("7 Esferas", 64, Color("efe2bf"))
	titulo.position = Vector2(90, 120)
	titulo.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.6))
	titulo.add_theme_constant_override("outline_size", 8)
	add_child(titulo)
	var sub := Label.new()
	sub.text = "Magia, luta e sete reinos"
	sub.position = Vector2(96, 200)
	sub.add_theme_color_override("font_color", Config.DOURADO)
	sub.add_theme_font_size_override("font_size", 17)
	add_child(sub)
	_botoes = VBoxContainer.new()
	_botoes.position = Vector2(90, 270)
	_botoes.custom_minimum_size = Vector2(300, 0)
	_botoes.add_theme_constant_override("separation", 10)
	add_child(_botoes)
	var lista := Projeto.listar()
	var ultimo: Dictionary = lista[0] if not lista.is_empty() else {}
	for p: Dictionary in lista:
		if str(p.get("aberto_em", "")) > str(ultimo.get("aberto_em", "")):
			ultimo = p
	_botao("Continuar — " + str(ultimo.get("nome", "")), _continuar.bind(str(ultimo.get("id", Projeto.ID_PRINCIPAL))))
	_botao("Novo mundo", _novo_mundo)
	_botao("Abrir mundo", _abrir_mundo)
	_botao("Arena de testes", func() -> void:
		Jogo.modo_inicial = "arena"
		get_tree().change_scene_to_file("res://interface/jogo.tscn"))
	_botao("Editores", func() -> void:
		TelaEditores.voltar_para_jogo = false
		get_tree().change_scene_to_file("res://editores/editor.tscn"))
	_botao("Configurações", func() -> void: add_child(TelaConfig.new()))
	_botao("Sair", func() -> void: get_tree().quit())
	var versao := Label.new()
	versao.text = "Versão 1.0 (10 etapas) · Godot " + Engine.get_version_info()["string"]
	versao.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	versao.position = Vector2(16, -30)
	versao.add_theme_color_override("font_color", Color(0.5, 0.5, 0.5))
	versao.add_theme_font_size_override("font_size", 12)
	add_child(versao)
	await get_tree().process_frame
	if is_inside_tree():
		(_botoes.get_child(0) as Button).grab_focus()


func _botao(texto: String, acao: Callable) -> Button:
	var b := Button.new()
	b.text = texto
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.custom_minimum_size = Vector2(320, 44)
	b.add_theme_font_size_override("font_size", 17)
	b.pressed.connect(func() -> void:
		Sons.tocar("clique")
		acao.call())
	_botoes.add_child(b)
	return b


func _process(delta: float) -> void:
	_t += delta
	_fundo.queue_redraw()


func _desenhar_fundo() -> void:
	var s := size
	# degradê escuro
	for i in 24:
		var y := s.y * i / 24.0
		var c := Color("0b0d12").lerp(Color("1a1712"), float(i) / 24.0)
		_fundo.draw_rect(Rect2(0, y, s.x, s.y / 24.0 + 1), c)
	var centro := Vector2(s.x * 0.68, s.y * 0.5)
	var raio := minf(s.x, s.y) * 0.3
	_fundo.draw_arc(centro, raio, 0, TAU, 128, Config.DOURADO.darkened(0.45), 1.5, true)
	_fundo.draw_arc(centro, raio * 0.62, 0, TAU, 96, Config.DOURADO.darkened(0.6), 1.0, true)
	var ids := Config.CORES_ESFERAS.keys()
	for i in ids.size():
		var ang := -PI * 0.5 + TAU * i / ids.size() + _t * 0.05
		var p := centro + Vector2(cos(ang), sin(ang)) * raio
		var cor: Color = Config.CORES_ESFERAS[ids[i]]
		var pulso := 0.5 + 0.5 * sin(_t * 1.5 + i)
		for k in 6:
			_fundo.draw_circle(p, 34.0 - k * 4.0 + pulso * 3.0, Color(cor, 0.05 + k * 0.012))
		_fundo.draw_circle(p, 15, cor.darkened(0.2))
		_fundo.draw_circle(p, 10, cor.lightened(0.2))
		_fundo.draw_circle(p + Vector2(-3, -3), 3.5, Color(1, 1, 1, 0.7))
		_fundo.draw_line(centro, p, Color(cor, 0.12), 1.0, true)
	for k in 8:
		_fundo.draw_circle(centro, 26.0 - k * 3.0, Color(Config.DOURADO, 0.05 + k * 0.02))
	_fundo.draw_circle(centro, 9, Config.DOURADO.lightened(0.2))


func _continuar(id: String) -> void:
	if Projeto.abrir(id):
		get_tree().change_scene_to_file("res://interface/jogo.tscn")


func _fechar_janela() -> void:
	if _janela and is_instance_valid(_janela):
		_janela.queue_free()
	_janela = null


func _janela_base(titulo: String, largura := 460) -> VBoxContainer:
	_fechar_janela()
	var fundo := ColorRect.new()
	fundo.color = Color(0, 0, 0, 0.55)
	fundo.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(fundo)
	_janela = fundo
	var p := PanelContainer.new()
	p.set_anchors_preset(Control.PRESET_CENTER)
	p.custom_minimum_size = Vector2(largura, 0)
	p.grow_horizontal = Control.GROW_DIRECTION_BOTH
	p.grow_vertical = Control.GROW_DIRECTION_BOTH
	fundo.add_child(p)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	p.add_child(v)
	v.add_child(Config.titulo(titulo, 22))
	return v


func _novo_mundo() -> void:
	var v := _janela_base("Novo mundo")
	var nome := LineEdit.new()
	nome.placeholder_text = "Nome do mundo"
	v.add_child(nome)
	var tam := OptionButton.new()
	for k: String in Projeto.TAMANHOS:
		tam.add_item(k)
	tam.select(1)
	v.add_child(tam)
	var h := HBoxContainer.new()
	v.add_child(h)
	var l := Label.new()
	l.text = "Semente"
	h.add_child(l)
	var sem := SpinBox.new()
	sem.max_value = 999999
	sem.value = randi() % 100000
	sem.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(sem)
	var sortear := Button.new()
	sortear.text = "Sortear"
	sortear.pressed.connect(func() -> void: sem.value = randi() % 100000)
	h.add_child(sortear)
	var dica := Label.new()
	dica.text = "A semente decide o relevo. A mesma semente faz sempre o mesmo mundo."
	dica.add_theme_color_override("font_color", Color(0.6, 0.6, 0.6))
	dica.add_theme_font_size_override("font_size", 12)
	dica.autowrap_mode = TextServer.AUTOWRAP_WORD
	v.add_child(dica)
	# povoados dos reinos (PovoamentoInicial)
	var povoar := CheckBox.new()
	povoar.text = "Já nascer com os povoados dos reinos"
	povoar.button_pressed = true
	v.add_child(povoar)
	var hp := HBoxContainer.new()
	v.add_child(hp)
	var spins := {}
	for k: String in ["vilas", "aldeias"]:
		var lk := Label.new()
		lk.text = "Vilas por reino" if k == "vilas" else "Aldeias por reino"
		hp.add_child(lk)
		var sk := SpinBox.new()
		sk.min_value = 0
		sk.max_value = 8
		sk.value = PovoamentoInicial.PADRAO[k]
		hp.add_child(sk)
		spins[k] = sk
	povoar.toggled.connect(func(on: bool) -> void: hp.visible = on)
	var dica2 := Label.new()
	dica2.text = "Cada reino ganha a capital, as vilas e as aldeias, com moradores e estradas. Mundos menores têm capitais menores. A primeira abertura demora um pouco."
	dica2.add_theme_color_override("font_color", Color(0.6, 0.6, 0.6))
	dica2.add_theme_font_size_override("font_size", 12)
	dica2.autowrap_mode = TextServer.AUTOWRAP_WORD
	v.add_child(dica2)
	var h2 := HBoxContainer.new()
	v.add_child(h2)
	var cancelar := Button.new()
	cancelar.text = "Cancelar"
	cancelar.pressed.connect(_fechar_janela)
	h2.add_child(cancelar)
	var criar := Button.new()
	criar.text = "Criar e jogar"
	criar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	criar.pressed.connect(func() -> void:
		var n := nome.text.strip_edges()
		if n == "":
			n = "Mundo novo"
		var tamanho: int = Projeto.TAMANHOS[tam.get_item_text(tam.selected)]
		var op := {}
		if povoar.button_pressed:
			op = {"vilas": int(spins["vilas"].value), "aldeias": int(spins["aldeias"].value)}
		var id := Projeto.criar(n, tamanho, int(sem.value), "", op)
		_continuar(id))
	h2.add_child(criar)
	nome.grab_focus()


func _abrir_mundo() -> void:
	var v := _janela_base("Abrir mundo", 560)
	_lista_mundos = ItemList.new()
	_lista_mundos.custom_minimum_size = Vector2(0, 280)
	v.add_child(_lista_mundos)
	var mundos := Projeto.listar()
	for m: Dictionary in mundos:
		var km := float(m.get("tamanho", 0)) / 1000.0
		_lista_mundos.add_item("%s   ·   %.0f km   ·   semente %d" % [m.get("nome", "?"), km, int(m.get("semente", 0))])
		_lista_mundos.set_item_metadata(_lista_mundos.item_count - 1, m["id"])
	if _lista_mundos.item_count > 0:
		_lista_mundos.select(0)
	var h := HBoxContainer.new()
	v.add_child(h)
	var cancelar := Button.new()
	cancelar.text = "Voltar"
	cancelar.pressed.connect(_fechar_janela)
	h.add_child(cancelar)
	var apagar := Button.new()
	apagar.text = "Apagar"
	apagar.pressed.connect(func() -> void:
		var s := _lista_mundos.get_selected_items()
		if s.is_empty():
			return
		var id: String = _lista_mundos.get_item_metadata(s[0])
		if id == Projeto.ID_PRINCIPAL:
			return
		Projeto.remover(id)
		_abrir_mundo())
	h.add_child(apagar)
	var abrir := Button.new()
	abrir.text = "Jogar"
	abrir.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	abrir.pressed.connect(func() -> void:
		var s := _lista_mundos.get_selected_items()
		if not s.is_empty():
			_continuar(_lista_mundos.get_item_metadata(s[0])))
	h.add_child(abrir)
	_lista_mundos.item_activated.connect(func(i: int) -> void: _continuar(_lista_mundos.get_item_metadata(i)))
