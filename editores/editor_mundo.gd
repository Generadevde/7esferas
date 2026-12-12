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
	for a: Array in [["Vista de cima", _alternar_cima], ["↶", func() -> void: Comandos.desfazer()], ["↷", func() -> void: Comandos.refazer()], ["Salvar", salvar]]:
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
	var grupos := [["Esculpir", PincelTerreno.ESCULPIR], ["Pintar o chão", PincelTerreno.PINTAR.keys()],
		["Natureza", ["tirar_plantas", "devolver_plantas"]], ["Linhas e áreas", ["estrada", "regiao", "lago"]],
		["Mundo", ["gerador", "agua", "ceu"]]]
	var nomes := {"tirar_plantas": "Tirar plantas", "devolver_plantas": "Devolver plantas", "estrada": "Estrada", "regiao": "Região com nome",
		"lago": "Lago", "gerador": "Gerador (semente)", "agua": "Nível do mar", "ceu": "Céu, clima e tempo"}
	for g: Array in grupos:
		var l := Label.new()
		l.text = g[0]
		l.add_theme_color_override("font_color", Config.DOURADO)
		v.add_child(l)
		for id: String in g[1]:
			var b := Button.new()
			b.text = PincelTerreno.NOMES.get(id, nomes.get(id, id))
			b.toggle_mode = true
			b.focus_mode = Control.FOCUS_NONE
			b.alignment = HORIZONTAL_ALIGNMENT_LEFT
			b.pressed.connect(_escolher.bind(id))
			v.add_child(b)
			_botoes[id] = b
	return rol


func _escolher(id: String) -> void:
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
	if ferramenta in PincelTerreno.ESCULPIR or PincelTerreno.PINTAR.has(ferramenta) or ferramenta in ["tirar_plantas", "devolver_plantas"]:
		_num("Raio (m)", raio, 0.5, 80, 0.5, func(v: float) -> void: raio = v)
		if not ferramenta in ["tirar_plantas", "devolver_plantas"]:
			_num("Força", forca, 0.1, 30, 0.1, func(v: float) -> void: forca = v)
			_num("Queda na borda (0 a 1)", queda, 0.0, 1.0, 0.05, func(v: float) -> void: queda = v)
		if ferramenta == "terracear":
			_num("Altura dos degraus (m)", degrau, 0.25, 20, 0.25, func(v: float) -> void: degrau = v)
		_dica("Clique e arraste no mundo. As regiões marcadas como intocáveis não mudam.")
	match ferramenta:
		"estrada":
			_num("Largura (m)", largura_estrada, 1, 20, 0.5, func(v: float) -> void: largura_estrada = v)
			_dica("Clique os pontos da estrada. Botão direito ou Enter termina.")
		"regiao":
			_dica("Clique os cantos da região. Botão direito ou Enter termina e pede o nome.")
			_lista_regioes()
		"lago":
			_num("Raio do lago (m)", raio, 2, 400, 1, func(v: float) -> void: raio = v)
			_dica("Clique no centro. O nível começa um pouco acima do chão ali; ajuste abaixo.")
			_lista_lagos()
		"gerador":
			_props_gerador()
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
		["detalhe", "Detalhe pequeno (m)", 0, 10, 0.1]]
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
	var todos: Array = []
	for cz in mundo.dados.pedacos:
		for cx in mundo.dados.pedacos:
			todos.append(Vector2i(cx, cz))
	mundo.natureza.refazer(todos)


func _props_ceu() -> void:
	var cal := Relogio.calendario
	_num("Hora agora (prévia)", Relogio.hora(), 0, 23.99, 0.25, func(v: float) -> void:
		Relogio.minutos = floorf(Relogio.minutos / Relogio.mpd()) * Relogio.mpd() + v / 24.0 * Relogio.mpd())
	_num("Hora em que o jogo começa", float(Projeto.info.get("hora_inicial", 8.0)), 0, 23.5, 0.5, func(v: float) -> void:
		Projeto.info["hora_inicial"] = v
		_sujo = true)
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
		var x := Button.new()
		x.text = "✕"
		x.pressed.connect(func() -> void:
			Registro.remover("regioes", str(def["id"]))
			_montar_props())
		h.add_child(x)
		_props.add_child(h)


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
	else:
		_arfagem = -0.5
	mundo.ceu.fator_nevoa = 0.08 if _de_cima else 1.0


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
	_cursor.visible = _mira != Vector3.INF and not ferramenta in ["gerador", "agua", "ceu"]
	if _mira != Vector3.INF:
		_cursor.global_position = _mira + Vector3(0, 0.15, 0)
		_cursor.scale = Vector3.ONE * (raio if not ferramenta in ["estrada", "regiao"] else 1.0)
		var reg := mundo.nome_lugar(_mira)
		_status.text = "x %d  z %d  ·  altura %.1f m  ·  inclinação %.0f%%  ·  pedaço %s  ·  %s" % [_mira.x, _mira.z, _mira.y,
			mundo.dados.inclinacao(_mira.x, _mira.z) * 100.0, str(mundo.dados.pedaco_de(_mira.x, _mira.z)), reg]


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
			if ferramenta in ["estrada", "regiao"] and b.pressed and not _pontos.is_empty():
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
	elif e is InputEventMouseMotion and _girando:
		var m := e as InputEventMouseMotion
		_guinada -= m.relative.x * 0.005
		_arfagem = clampf(_arfagem - m.relative.y * 0.005, -1.55, 0.6)
	elif e is InputEventKey and e.pressed and (e as InputEventKey).keycode in [KEY_ENTER, KEY_KP_ENTER] and not _pontos.is_empty():
		_terminar_linha()
	elif e is InputEventKey and e.pressed and (e as InputEventKey).ctrl_pressed:
		var k := (e as InputEventKey).keycode
		if k == KEY_Z:
			Comandos.desfazer()
		elif k == KEY_Y:
			Comandos.refazer()
		elif k == KEY_S:
			salvar()


func _clique() -> void:
	if _mira == Vector3.INF:
		return
	match ferramenta:
		"estrada", "regiao":
			_pontos.append(_mira)
			_marcar_ponto(_mira)
		"lago":
			var n := Registro.todos("lagos").size() + 1
			var d := {"id": Registro.novo_id("lagos", "lago %d" % n), "nome": "Lago %d" % n, "centro": [_mira.x, _mira.z],
				"raio": raio, "nivel": _mira.y + 0.6}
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
	if ferramenta in ["tirar_plantas", "devolver_plantas"]:
		var mud := mundo.natureza.pincel(_mira, raio, ferramenta == "tirar_plantas")
		for k: String in mud:
			if not _registro.has("plantas"):
				_registro["plantas"] = {}
			if not (_registro["plantas"] as Dictionary).has(k):
				_registro["plantas"][k] = mud[k]
		return
	var chunks := PincelTerreno.aplicar(d, ferramenta, _mira, raio, forca, queda, minf(dt, 0.1), _alvo_h, degrau, _registro, _protegido)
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
