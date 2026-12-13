class_name TelaMapa
extends TelaJogo
## Mapa do mundo (tecla M): o mundo pintado de cima, só onde o jogador já
## andou; o resto fica coberto. Roda do mouse aproxima, arrastar move.
## 1.5: as terras de cada reino aparecem na cor da esfera dele (botão
## "Esferas" liga e desliga), com a legenda das esferas no canto.

var mundo: Mundo
var jogador: Pessoa
var exploracao: Exploracao
var imagem_mundo: ImagemMundo
var _vista: Control
var _img: TextureRect
var _marcas: Control
var _info: Label
var _explorado: Label
var _zoom := 2.5
var _origem := Vector2.ZERO    # canto de cima do mapa dentro da vista
var _arrastando := false
var _iniciado := false
var _tex_nevoa: ImageTexture
var _esferas := true
var _terras: Array = []   # [{poli, esfera, reino, nome}] (calculado uma vez)


func _init() -> void:
	super()
	titulo = "Mapa do mundo"
	acao_fechar = "mapa"


func montar() -> void:
	_vista = Control.new()
	_vista.clip_contents = true
	_vista.set_anchors_preset(Control.PRESET_FULL_RECT)
	_vista.offset_bottom = -46
	_vista.mouse_filter = Control.MOUSE_FILTER_STOP
	_vista.gui_input.connect(_entrada_vista)
	_vista.resized.connect(_ajustar)
	conteudo.add_child(_vista)
	var fundo := ColorRect.new()
	fundo.color = Color(0.07, 0.065, 0.06)
	fundo.set_anchors_preset(Control.PRESET_FULL_RECT)
	fundo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_vista.add_child(fundo)
	_img = TextureRect.new()
	_img.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_img.stretch_mode = TextureRect.STRETCH_SCALE
	_img.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_img.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	var mat := ShaderMaterial.new()
	mat.shader = load("res://interface/shaders/mapa.gdshader")
	_img.material = mat
	_vista.add_child(_img)
	_marcas = Control.new()
	_marcas.set_anchors_preset(Control.PRESET_FULL_RECT)
	_marcas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_marcas.draw.connect(_desenhar_marcas)
	_vista.add_child(_marcas)
	# barra de baixo
	var barra := HBoxContainer.new()
	barra.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	barra.offset_top = -36
	barra.add_theme_constant_override("separation", 14)
	conteudo.add_child(barra)
	_info = Label.new()
	_info.add_theme_color_override("font_color", Color("efe6cf"))
	barra.add_child(_info)
	_explorado = Label.new()
	_explorado.add_theme_color_override("font_color", Config.DOURADO)
	barra.add_child(_explorado)
	var vao := Control.new()
	vao.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	barra.add_child(vao)
	var be := Button.new()
	be.text = "Esferas"
	be.toggle_mode = true
	be.button_pressed = _esferas
	be.focus_mode = Control.FOCUS_NONE
	be.tooltip_text = "Mostra as terras de cada reino na cor da esfera dele"
	be.toggled.connect(func(v: bool) -> void: _esferas = v)
	barra.add_child(be)
	for t: Array in [["−", func() -> void: _zoom_em(_vista.size * 0.5, 1.0 / 1.4)], ["+", func() -> void: _zoom_em(_vista.size * 0.5, 1.4)],
			["Centralizar em mim", _centralizar]]:
		var b := Button.new()
		b.text = t[0]
		b.focus_mode = Control.FOCUS_NONE
		b.custom_minimum_size = Vector2(38, 30)
		b.pressed.connect(t[1])
		barra.add_child(b)
	if exploracao:
		_tex_nevoa = ImageTexture.create_from_image(exploracao.imagem())
		mat.set_shader_parameter("nevoa", _tex_nevoa)
	_terras = terras_das_esferas(mundo)


## As terras dos reinos: cada região com reino (ou conquistada) e a esfera
## do reino dono agora.
static func terras_das_esferas(m: Mundo) -> Array:
	var r: Array = []
	if m == null:
		return r
	for reg: Dictionary in Registro.todos("regioes"):
		var area: Array = reg.get("area", [])
		if area.size() < 3 or not Mundo.desta_dimensao(reg):
			continue
		var rid := str(reg.get("id", ""))
		var reino := str(reg.get("reino", ""))
		if m.sociedade and m.sociedade.regioes_reino.has(rid):
			reino = str(m.sociedade.regioes_reino[rid])
		if reino == "" or not Registro.existe("reinos", reino):
			continue
		var rd := Registro.obter("reinos", reino)
		var poli := PackedVector2Array()
		for v: Variant in area:
			poli.append(Vector2(float(v[0]), float(v[1])))
		r.append({"poli": poli, "esfera": str(rd.get("esfera", "")), "reino": reino, "nome": str(rd.get("nome", reino)),
			"territorio": str(reg.get("tipo", "")) == "territorio"})
	# com as terras inteiras dos reinos marcadas, as regiões menores (as cidades) não pintam por cima
	if r.any(func(t: Dictionary) -> bool: return bool(t["territorio"])):
		r = r.filter(func(t: Dictionary) -> bool: return bool(t["territorio"]))
	return r


func _process(_d: float) -> void:
	if not _iniciado:
		_ajustar()
	if _img.texture == null and imagem_mundo and imagem_mundo.pronta():
		_img.texture = ImageTexture.create_from_image(imagem_mundo.imagem)
	if jogador:
		var p := jogador.global_position
		_info.text = "%s   ·   x %d  z %d" % [mundo.nome_lugar(p), int(p.x), int(p.z)]
	if exploracao:
		_explorado.text = "Explorado: %.1f%%" % (exploracao.fracao() * 100.0)
	_marcas.queue_redraw()


func _base() -> float:
	return minf(_vista.size.x, _vista.size.y)


func _ajustar() -> void:
	if _img == null:
		return
	if not _iniciado and _vista.size.x > 10:
		_iniciado = true
		_centralizar()
	_aplicar()


func _aplicar() -> void:
	if _img == null:
		return
	var lado := _base() * _zoom
	_img.position = _origem
	_img.size = Vector2(lado, lado)


func _para_tela(p: Vector3) -> Vector2:
	var t := float(mundo.dados.tamanho)
	return _origem + Vector2(p.x, p.z) / t * _base() * _zoom


func _centralizar() -> void:
	if jogador == null or _vista.size.x < 10:
		return
	var t := float(mundo.dados.tamanho)
	var lado := _base() * _zoom
	_origem = _vista.size * 0.5 - Vector2(jogador.global_position.x, jogador.global_position.z) / t * lado
	_aplicar()


func _zoom_em(ponto: Vector2, fator: float) -> void:
	var novo := clampf(_zoom * fator, 0.9, 24.0)
	var k := novo / _zoom
	_origem = ponto - (ponto - _origem) * k
	_zoom = novo
	_aplicar()


func _entrada_vista(e: InputEvent) -> void:
	if e is InputEventMouseButton:
		var b := e as InputEventMouseButton
		if b.pressed and b.button_index == MOUSE_BUTTON_WHEEL_UP:
			_zoom_em(b.position, 1.18)
		elif b.pressed and b.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_zoom_em(b.position, 1.0 / 1.18)
		elif b.button_index == MOUSE_BUTTON_LEFT:
			_arrastando = b.pressed
	elif e is InputEventMouseMotion and _arrastando:
		_origem += (e as InputEventMouseMotion).relative
		_aplicar()


func _desenhar_marcas() -> void:
	var c := _marcas
	var f := Config.fonte_titulo
	if _img.texture == null:
		var t := "Desenhando o mapa…"
		var w := f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, 22).x
		c.draw_string(f, c.size * 0.5 - Vector2(w * 0.5, 0), t, HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color("efe6cf"))
		return
	# as terras de cada esfera (o reino e a cor da esfera dele)
	if _esferas:
		_desenhar_terras(c, f)
	# nomes das regiões que já foram vistas
	for r: Dictionary in Registro.todos("regioes"):
		if _esferas and str(r.get("tipo", "")) == "territorio":
			continue
		var area: Array = r.get("area", [])
		if area.size() < 3:
			continue
		var soma := Vector2.ZERO
		for v: Variant in area:
			soma += Vector2(float(v[0]), float(v[1]))
		soma /= area.size()
		if exploracao and not exploracao.visto(soma.x, soma.y):
			continue
		var p := _para_tela(Vector3(soma.x, 0, soma.y))
		var nome := str(r.get("nome", ""))
		var w := f.get_string_size(nome, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x
		c.draw_string_outline(f, p - Vector2(w * 0.5, 0), nome, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, 5, Color(0.1, 0.07, 0.03, 0.85))
		c.draw_string(f, p - Vector2(w * 0.5, 0), nome, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color("f3e2b8"))
	# missões com lugar
	for m: Dictionary in Missoes.marcas_bussola():
		var p2 := _para_tela(m["posicao"])
		Hud.losango(c, p2, 9.0 if m["seguida"] else 6.0, Color("f0c050"), Color.BLACK)
	# jogador
	if jogador:
		var p3 := _para_tela(jogador.global_position)
		var ang := -jogador.rotation.y
		var pts := PackedVector2Array([p3 + Vector2(0, -14).rotated(ang), p3 + Vector2(-10, 11).rotated(ang),
			p3 + Vector2(0, 5).rotated(ang), p3 + Vector2(10, 11).rotated(ang)])
		c.draw_circle(p3, 20, Color(1, 0.9, 0.6, 0.12))
		c.draw_colored_polygon(pts, Color("fff4d6"))
		pts.append(pts[0])
		c.draw_polyline(pts, Color(0.15, 0.1, 0.03), 2.0, true)
	# rosa dos ventos e escala
	var rosa := Vector2(c.size.x - 62, 62)
	c.draw_circle(rosa, 38, Color(0, 0, 0, 0.45))
	c.draw_arc(rosa, 38, 0, TAU, 48, Color("d8b36a"), 1.5, true)
	for i in 4:
		var a := i * TAU / 4.0 - PI * 0.5
		var ponta := rosa + Vector2(cos(a), sin(a)) * 30
		var lado := Vector2(cos(a + PI * 0.5), sin(a + PI * 0.5)) * 6
		c.draw_colored_polygon(PackedVector2Array([ponta, rosa + lado, rosa - lado]), Color("f6d98a") if i == 0 else Color("b89a5a"))
	c.draw_string(f, rosa + Vector2(-6, -42), "N", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color("f6d98a"))
	var m_por_px := float(mundo.dados.tamanho) / (_base() * _zoom)
	var metros := 50.0
	for cand: float in [50.0, 100.0, 250.0, 500.0, 1000.0, 2000.0]:
		if cand / m_por_px <= 160.0:
			metros = cand
	var px := metros / m_por_px
	var y := c.size.y - 22
	c.draw_line(Vector2(20, y), Vector2(20 + px, y), Color("efe6cf"), 2.0)
	c.draw_line(Vector2(20, y - 5), Vector2(20, y + 5), Color("efe6cf"), 2.0)
	c.draw_line(Vector2(20 + px, y - 5), Vector2(20 + px, y + 5), Color("efe6cf"), 2.0)
	var txt := ("%d m" % int(metros)) if metros < 1000 else ("%d km" % int(metros / 1000))
	c.draw_string_outline(get_theme_default_font(), Vector2(26 + px, y + 5), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, 3, Color(0, 0, 0, 0.7))
	c.draw_string(get_theme_default_font(), Vector2(26 + px, y + 5), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color("efe6cf"))


func _desenhar_terras(c: Control, f: Font) -> void:
	var presentes := {}
	for t: Dictionary in _terras:
		var cor := Config.cor_esfera(str(t["esfera"]))
		var pts := PackedVector2Array()
		for v: Vector2 in t["poli"]:
			pts.append(_para_tela(Vector3(v.x, 0, v.y)))
		if pts.size() < 3:
			continue
		c.draw_colored_polygon(pts, Color(cor, 0.2))
		var borda := pts.duplicate()
		borda.append(pts[0])
		c.draw_polyline(borda, Color(cor.lightened(0.2), 0.85), 2.5, true)
		presentes[str(t["esfera"])] = true
		# o nome do reino e a esfera no meio das terras
		var meio := Vector2.ZERO
		for q in pts:
			meio += q
		meio /= pts.size()
		meio.y -= 34.0  # em cima do nome da cidade que fica no meio
		var nome := str(t["nome"])
		var esf := str(Registro.obter("esferas", str(t["esfera"])).get("nome", t["esfera"]))
		var w := f.get_string_size(nome, HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x
		c.draw_string_outline(f, meio - Vector2(w * 0.5, 0), nome, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, 5, Color(0.08, 0.05, 0.02, 0.9))
		c.draw_string(f, meio - Vector2(w * 0.5, 0), nome, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, cor.lightened(0.45))
		var fe := get_theme_default_font()
		var w2 := fe.get_string_size(esf, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x
		c.draw_string_outline(fe, meio + Vector2(-w2 * 0.5, 18), esf, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, 4, Color(0, 0, 0, 0.8))
		c.draw_string(fe, meio + Vector2(-w2 * 0.5, 18), esf, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color("efe6cf"))
	# legenda
	var y := 20.0
	var fl := get_theme_default_font()
	var linhas: Array = []
	for e: Dictionary in Registro.todos("esferas"):
		linhas.append([str(e.get("nome", e["id"])), Config.cor_esfera(str(e["id"])), presentes.has(str(e["id"]))])
	var caixa := Rect2(14, 12, 170, 26 + linhas.size() * 20)
	c.draw_rect(caixa, Color(0, 0, 0, 0.5))
	c.draw_rect(caixa, Color("d8b36a"), false, 1.0)
	c.draw_string(fl, Vector2(24, y + 12), "Esferas" if not _terras.is_empty() else "Esferas (sem reinos aqui)", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color("f3e2b8"))
	for i in linhas.size():
		var ly := y + 32 + i * 20
		var cl: Color = linhas[i][1]
		c.draw_rect(Rect2(24, ly - 10, 12, 12), cl if linhas[i][2] else Color(cl, 0.35))
		c.draw_string(fl, Vector2(44, ly), str(linhas[i][0]), HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color("efe6cf") if linhas[i][2] else Color(0.7, 0.68, 0.62, 0.6))
