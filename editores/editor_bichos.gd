class_name EditorBichos
extends HSplitContainer
## Editor de bichos (um modo só): lista das espécies à esquerda, o bicho em 3D
## no meio (girando, com a animação escolhida) e à direita tudo o que ele é,
## em grupos: Identidade, Corpo, Cores, Atributos, Comportamento, Ataques,
## Produção e loot, Domesticação e montaria, Vida. Comuns aparecem sozinhos
## no mundo pelo bioma; os outros só onde o criador põe (editor de mundo →
## Pessoas → Pôr bichos). Cada mudança vale na hora e se desfaz com Ctrl+Z.

const GRUPOS := ["Identidade", "Corpo", "Cores", "Atributos", "Comportamento", "Ataques", "Poderes e chefe", "Produção e loot", "Domesticação e montaria", "Vida"]
const ANIMS := ["parado", "andar", "trotar", "correr", "comer", "deitado", "morder", "investir", "patada", "rugir", "morrer", "nadar", "voar", "planar"]
const CORES := [["corpo", "Corpo"], ["barriga", "Barriga"], ["detalhe", "Detalhes e manchas"], ["pernas", "Pernas"], ["cascos", "Cascos e patas"],
	["focinho", "Focinho"], ["nariz", "Nariz"], ["olhos", "Olhos"], ["chifre", "Chifres"], ["bico", "Bico"], ["crista", "Crista"],
	["crina", "Crina"], ["la", "Lã"], ["pele", "Pele sob a lã"], ["asas", "Asas"], ["cauda", "Cauda"]]

var atual := ""
var grupo := "Corpo"
var _raio_previa := 0.0
var anim := "andar"
var _lista: VBoxContainer
var _dir: VBoxContainer
var _vp: SubViewport
var _corpo: CorpoBicho
var _cam: Camera3D
var _giro := 0.0
var _t_previa := -1.0


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var esq := VBoxContainer.new()
	esq.custom_minimum_size = Vector2(220, 0)
	add_child(esq)
	var nova := Button.new()
	nova.text = "+ Nova espécie (cópia)"
	nova.tooltip_text = "Copia a espécie escolhida para começar"
	nova.pressed.connect(_nova)
	esq.add_child(nova)
	var rol := ScrollContainer.new()
	rol.size_flags_vertical = Control.SIZE_EXPAND_FILL
	esq.add_child(rol)
	_lista = VBoxContainer.new()
	_lista.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rol.add_child(_lista)
	var h2 := HSplitContainer.new()
	add_child(h2)
	var meio := VBoxContainer.new()
	meio.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	meio.custom_minimum_size = Vector2(320, 0)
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
	e.ambient_light_color = Color("b0a890")
	e.ambient_light_energy = 0.8
	env.environment = e
	_vp.add_child(env)
	var luz := DirectionalLight3D.new()
	luz.rotation_degrees = Vector3(-40, 35, 0)
	luz.light_color = Color("ffe8c8")
	luz.shadow_enabled = true
	_vp.add_child(luz)
	var chao := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 2.2
	cm.bottom_radius = 2.2
	cm.height = 0.04
	cm.radial_segments = 24
	chao.mesh = cm
	chao.position.y = -0.02
	var mc := StandardMaterial3D.new()
	mc.albedo_color = Color("4a5a34")
	chao.material_override = mc
	_vp.add_child(chao)
	_cam = Camera3D.new()
	_cam.fov = 32
	_vp.add_child(_cam)
	var barra := HBoxContainer.new()
	barra.alignment = BoxContainer.ALIGNMENT_CENTER
	meio.add_child(barra)
	var la := Label.new()
	la.text = "Animação:"
	barra.add_child(la)
	var op := OptionButton.new()
	for a: String in ANIMS:
		op.add_item(a)
	op.select(ANIMS.find(anim))
	op.item_selected.connect(func(i: int) -> void:
		anim = ANIMS[i]
		if _corpo:
			_corpo.tocar(anim, 0.2, 1.0, true))
	barra.add_child(op)
	var rol2 := ScrollContainer.new()
	rol2.custom_minimum_size = Vector2(420, 0)
	rol2.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	h2.add_child(rol2)
	_dir = VBoxContainer.new()
	_dir.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rol2.add_child(_dir)
	var lista := _especies()
	if atual == "" and not lista.is_empty():
		atual = str(lista[0]["id"])
	_montar_lista()
	_montar_dir()
	_previa()
	Registro.mudou.connect(_ao_mudar)


func _exit_tree() -> void:
	if Registro.mudou.is_connected(_ao_mudar):
		Registro.mudou.disconnect(_ao_mudar)


func _especies() -> Array:
	return Registro.todos("especies").filter(func(d: Dictionary) -> bool: return bool(d.get("bicho", false)))


func _ao_mudar(tipo: String, _id: String) -> void:
	if tipo == "especies":
		_t_previa = 0.15


func _process(delta: float) -> void:
	_giro += delta * 0.4
	if _corpo:
		if _raio_previa <= 0.0:
			# o tamanho de verdade (cauda, pescoço e asas contam)
			var caixa := AABB()
			var primeira := true
			for n: Node in _corpo.find_children("*", "VisualInstance3D", true, false):
				var vi := n as VisualInstance3D
				var bx := _corpo.global_transform.affine_inverse() * vi.global_transform * vi.get_aabb()
				caixa = bx if primeira else caixa.merge(bx)
				primeira = false
			_raio_previa = maxf(caixa.size.x, maxf(caixa.size.z, caixa.size.y)) if not primeira else maxf(_corpo.comprimento, _corpo.altura_total)
		var r := _raio_previa * 1.35 + 1.0
		_cam.look_at_from_position(Vector3(sin(_giro) * r, _corpo.altura_total * 0.75 + 0.4, cos(_giro) * r), Vector3(0, _corpo.altura_total * 0.45, 0))
	if _t_previa > 0.0:
		_t_previa -= delta
		if _t_previa <= 0.0:
			_previa()


func _def() -> Dictionary:
	return Registro.obter("especies", atual)


func _previa() -> void:
	if _corpo:
		_corpo.queue_free()
		_corpo = null
	var d := _def()
	if d.is_empty():
		return
	CorpoBicho._libs.clear()
	_corpo = CorpoBicho.criar_bicho(d, {"id": "previa", "aparencia": {"cores": d.get("cores", {})}})
	_raio_previa = 0.0
	_vp.add_child(_corpo)
	_corpo.tocar(anim, 0.0, 1.0, true)


func _montar_lista() -> void:
	for c: Node in _lista.get_children():
		c.queue_free()
	for d: Dictionary in _especies():
		var b := Button.new()
		b.text = "%s%s" % [d.get("nome", d["id"]), "" if bool(d.get("comum", false)) else "  ✦"]
		b.tooltip_text = "Aparece sozinho no mundo" if bool(d.get("comum", false)) else "Só onde o criador põe"
		b.toggle_mode = true
		b.button_pressed = str(d["id"]) == atual
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		var id := str(d["id"])
		b.pressed.connect(func() -> void:
			atual = id
			_montar_lista()
			_montar_dir()
			_previa())
		_lista.add_child(b)


func _nova() -> void:
	var base := _def().duplicate(true)
	if base.is_empty():
		return
	base["id"] = Registro.novo_id("especies", "bicho")
	base["nome"] = "Novo bicho"
	base["comum"] = false
	Comandos.executar("Nova espécie", func() -> void: Registro.registrar("especies", base, true), func() -> void: Registro.remover("especies", str(base["id"])))
	atual = str(base["id"])
	_montar_lista()
	_montar_dir()
	_previa()


# ------------------------------------------------------------ edição

## Muda um valor (caminho "a/b/c" dentro da espécie), com desfazer.
func mudar(caminho: String, valor: Variant) -> void:
	var antes := _def().duplicate(true)
	var depois := antes.duplicate(true)
	var partes := caminho.split("/")
	var no: Variant = depois
	for i in partes.size() - 1:
		var k := partes[i]
		if no is Array and k.is_valid_int():
			no = (no as Array)[int(k)]
			continue
		if not (no as Dictionary).has(k) or not ((no as Dictionary)[k] is Dictionary or (no as Dictionary)[k] is Array):
			(no as Dictionary)[k] = {}
		no = (no as Dictionary)[k]
	var ult := partes[partes.size() - 1]
	if no is Array and ult.is_valid_int():
		(no as Array)[int(ult)] = valor
	elif valor == null:
		(no as Dictionary).erase(ult)
	else:
		(no as Dictionary)[ult] = valor
	Comandos.executar("Editar bicho", func() -> void: Registro.registrar("especies", depois, true), func() -> void: Registro.registrar("especies", antes, true))


func _ler(caminho: String, padrao: Variant) -> Variant:
	var no: Variant = _def()
	for p: String in caminho.split("/"):
		if no is Array and p.is_valid_int() and int(p) < (no as Array).size():
			no = (no as Array)[int(p)]
			continue
		if not no is Dictionary or not (no as Dictionary).has(p):
			return padrao
		no = no[p]
	return no


func _montar_dir() -> void:
	for c: Node in _dir.get_children():
		c.queue_free()
	if _def().is_empty():
		return
	var abas := HFlowContainer.new()
	var g := ButtonGroup.new()
	for nome: String in GRUPOS:
		var b := Button.new()
		b.text = nome
		b.toggle_mode = true
		b.button_group = g
		b.button_pressed = nome == grupo
		var n2 := nome
		b.pressed.connect(func() -> void:
			grupo = n2
			_montar_dir())
		abas.add_child(b)
	_dir.add_child(abas)
	_dir.add_child(HSeparator.new())
	match grupo:
		"Identidade": _g_identidade()
		"Corpo": _g_corpo()
		"Cores": _g_cores()
		"Atributos": _g_atributos()
		"Comportamento": _g_comportamento()
		"Ataques": _g_ataques()
		"Poderes e chefe": _g_poderes()
		"Produção e loot": _g_producao()
		"Domesticação e montaria": _g_domesticacao()
		"Vida": _g_vida()


func _rot(t: String) -> void:
	var l := Label.new()
	l.text = t
	l.add_theme_color_override("font_color", Color(0.8, 0.77, 0.7))
	_dir.add_child(l)


func _sub(t: String) -> void:
	var l := Label.new()
	l.text = t
	l.add_theme_color_override("font_color", Config.DOURADO)
	_dir.add_child(l)


func _num(caminho: String, titulo: String, padrao: float, mn: float, mx: float, passo: float) -> void:
	var h := HBoxContainer.new()
	var l := Label.new()
	l.text = titulo
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(l)
	var s := SpinBox.new()
	s.min_value = mn
	s.max_value = mx
	s.step = passo
	s.value = float(_ler(caminho, padrao))
	s.custom_minimum_size = Vector2(110, 0)
	s.value_changed.connect(func(x: float) -> void: mudar(caminho, x))
	h.add_child(s)
	_dir.add_child(h)


## Número dentro de uma lista da forma (ex.: tronco[0]).
func _num_lista(chave: String, idx: int, titulo: String, padrao: Array, mn: float, mx: float, passo: float) -> void:
	var h := HBoxContainer.new()
	var l := Label.new()
	l.text = titulo
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(l)
	var s := SpinBox.new()
	s.min_value = mn
	s.max_value = mx
	s.step = passo
	var arr: Array = _ler(chave, padrao)
	s.value = float(arr[idx]) if arr.size() > idx else float(padrao[idx])
	s.custom_minimum_size = Vector2(110, 0)
	s.value_changed.connect(func(x: float) -> void:
		var a2: Array = (_ler(chave, padrao) as Array).duplicate()
		while a2.size() < padrao.size():
			a2.append(padrao[a2.size()])
		a2[idx] = x
		mudar(chave, a2))
	h.add_child(s)
	_dir.add_child(h)


func _bool(caminho: String, titulo: String) -> void:
	var c := CheckBox.new()
	c.text = titulo
	c.button_pressed = bool(_ler(caminho, false))
	c.toggled.connect(func(on: bool) -> void: mudar(caminho, on))
	_dir.add_child(c)


func _opcao(caminho: String, titulo: String, itens: Array, padrao: String) -> void:
	var h := HBoxContainer.new()
	var l := Label.new()
	l.text = titulo
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(l)
	var op := OptionButton.new()
	var sel := 0
	var atual_v := str(_ler(caminho, padrao))
	for it: Array in itens:
		op.add_item(str(it[1]))
		op.set_item_metadata(op.item_count - 1, it[0])
		if str(it[0]) == atual_v:
			sel = op.item_count - 1
	op.select(sel)
	op.item_selected.connect(func(i: int) -> void: mudar(caminho, op.get_item_metadata(i)))
	h.add_child(op)
	_dir.add_child(h)


func _texto(caminho: String, titulo: String) -> void:
	_rot(titulo)
	var le := LineEdit.new()
	le.text = str(_ler(caminho, ""))
	le.text_submitted.connect(func(t: String) -> void: mudar(caminho, t))
	le.focus_exited.connect(func() -> void:
		if le.text != str(_ler(caminho, "")):
			mudar(caminho, le.text))
	_dir.add_child(le)


func _marcas(caminho: String, titulo: String, itens: Array) -> void:
	_rot(titulo)
	var fl := HFlowContainer.new()
	var sel: Array = _ler(caminho, [])
	for it: Array in itens:
		var c := CheckBox.new()
		c.text = str(it[1])
		c.button_pressed = sel.has(str(it[0]))
		var id := str(it[0])
		c.toggled.connect(func(on: bool) -> void:
			var a: Array = (_ler(caminho, []) as Array).duplicate()
			if on and not a.has(id):
				a.append(id)
			elif not on:
				a.erase(id)
			mudar(caminho, a))
		fl.add_child(c)
	_dir.add_child(fl)


# ------------------------------------------------------------ grupos

func _g_identidade() -> void:
	_texto("nome", "Nome")
	_opcao("tipo", "Corpo", [["quadrupede", "Quatro patas"], ["ave", "Ave (duas pernas e asas)"]], "quadrupede")
	_bool("comum", "Comum: aparece sozinho no mundo, pelo bioma")
	_num("densidade", "Bandos por área de 128 m", 0.1, 0.0, 5.0, 0.01)
	_marcas("biomas", "Onde vive", Registro.todos("biomas").map(func(b: Dictionary) -> Array: return [str(b["id"]), str(b.get("nome", b["id"]))]))
	_texto("descricao", "Descrição")


func _g_corpo() -> void:
	_sub("Tronco")
	_num_lista("forma/tronco", 0, "Comprimento (m)", [1.0, 0.5, 0.5], 0.05, 8.0, 0.01)
	_num_lista("forma/tronco", 1, "Largura", [1.0, 0.5, 0.5], 0.03, 5.0, 0.01)
	_num_lista("forma/tronco", 2, "Altura", [1.0, 0.5, 0.5], 0.03, 5.0, 0.01)
	_num("forma/inclinacao", "De pé (graus, aves pousadas)", 0.0, -30.0, 80.0, 1.0)
	_num("forma/manchas", "Manchas", 0, 0, 20, 1)
	_bool("forma/la", "Lã (dá para tosquiar)")
	_sub("Pernas")
	_num_lista("forma/perna", 0, "Altura", [0.5, 0.1], 0.03, 6.0, 0.01)
	_num_lista("forma/perna", 1, "Grossura", [0.5, 0.1], 0.01, 1.5, 0.005)
	_sub("Pescoço e cabeça")
	_num_lista("forma/pescoco", 0, "Pescoço: comprimento", [0.3, 0.2, 40], 0.0, 6.0, 0.01)
	_num_lista("forma/pescoco", 1, "Pescoço: grossura", [0.3, 0.2, 40], 0.02, 2.0, 0.01)
	_num_lista("forma/pescoco", 2, "Pescoço: ângulo (graus)", [0.3, 0.2, 40], -30, 90, 1)
	_num_lista("forma/cabeca", 0, "Cabeça: comprimento", [0.3, 0.2, 0.2], 0.03, 3.0, 0.01)
	_num_lista("forma/cabeca", 1, "Cabeça: largura", [0.3, 0.2, 0.2], 0.03, 3.0, 0.01)
	_num_lista("forma/cabeca", 2, "Cabeça: altura", [0.3, 0.2, 0.2], 0.03, 3.0, 0.01)
	_num("forma/cabeca_angulo", "Cabeça baixa (graus)", 8.0, -40.0, 80.0, 1.0)
	_num_lista("forma/focinho", 0, "Focinho: comprimento (0 = sem)", [0.0, 0.0, 0.0], 0.0, 2.0, 0.01)
	_num_lista("forma/focinho", 1, "Focinho: largura", [0.0, 0.0, 0.0], 0.0, 2.0, 0.01)
	_num_lista("forma/focinho", 2, "Focinho: altura", [0.0, 0.0, 0.0], 0.0, 2.0, 0.01)
	_num_lista("forma/bico", 0, "Bico: comprimento (0 = sem)", [0.0, 0.0], 0.0, 1.0, 0.005)
	_num_lista("forma/bico", 1, "Bico: grossura", [0.0, 0.0], 0.0, 0.5, 0.005)
	_bool("forma/bico_curvo", "Bico curvo")
	_sub("Orelhas, chifres e enfeites")
	_tipo_lista("forma/orelhas", "Orelhas", [["", "Sem"], ["pontuda", "Pontudas"], ["caida", "Caídas"], ["lateral", "De lado"], ["redonda", "Redondas"]], 0.1)
	_num_lista("forma/orelhas", 1, "Orelhas: tamanho", ["", 0.1], 0.0, 1.5, 0.01)
	_tipo_lista("forma/chifres", "Chifres", [["", "Sem"], ["reto", "Para os lados"], ["curvo_tras", "Curvos para trás"]], 0.15)
	_num_lista("forma/chifres", 1, "Chifres: tamanho", ["", 0.15], 0.0, 3.0, 0.01)
	_bool("forma/crina", "Crina")
	_bool("forma/crista", "Crista")
	_bool("forma/barba", "Barba")
	_bool("forma/cara_clara", "Cara clara")
	_sub("Cauda e asas")
	_num_lista("forma/cauda", 0, "Cauda: comprimento (0 = sem)", [0.0, 0.0, 0.0], 0.0, 6.0, 0.01)
	_num_lista("forma/cauda", 1, "Cauda: grossura", [0.0, 0.0, 0.0], 0.0, 2.0, 0.01)
	_num_lista("forma/cauda", 2, "Cauda: ângulo (graus, + para cima)", [0.0, 0.0, 0.0], -90, 90, 1)
	_bool("forma/cauda_cheia", "Cauda peluda")
	_num_lista("forma/asas", 0, "Asas: envergadura (0 = sem)", [0.0], 0.0, 30.0, 0.05)


## Escolhe o tipo de uma lista [tipo, tamanho] e guarda o tamanho que já tinha.
func _tipo_lista(caminho: String, titulo: String, tipos: Array, tam_padrao: float) -> void:
	var h := HBoxContainer.new()
	var l := Label.new()
	l.text = titulo
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(l)
	var op := OptionButton.new()
	var a: Array = _ler(caminho, ["", tam_padrao])
	var sel := 0
	for t: Array in tipos:
		op.add_item(str(t[1]))
		if a.size() > 0 and str(a[0]) == str(t[0]):
			sel = op.item_count - 1
	op.select(sel)
	op.item_selected.connect(func(i: int) -> void:
		var tam := float(a[1]) if a.size() > 1 and float(a[1]) > 0.0 else tam_padrao
		mudar(caminho, [str(tipos[i][0]), tam]))
	h.add_child(op)
	_dir.add_child(h)


func _g_cores() -> void:
	for par: Array in CORES:
		var h := HBoxContainer.new()
		var l := Label.new()
		l.text = str(par[1])
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(l)
		var cb := ColorPickerButton.new()
		cb.custom_minimum_size = Vector2(90, 26)
		cb.edit_alpha = false
		var k := str(par[0])
		var tem := (_ler("cores", {}) as Dictionary).has(k)
		cb.color = Color.html(str(_ler("cores/" + k, "888888")))
		cb.popup_closed.connect(func() -> void: mudar("cores/" + k, cb.color.to_html(false)))
		h.add_child(cb)
		var x := Button.new()
		x.text = "padrão" if tem else "—"
		x.disabled = not tem
		x.tooltip_text = "Volta a usar a cor do corpo"
		x.pressed.connect(func() -> void: mudar("cores/" + k, null))
		h.add_child(x)
		_dir.add_child(h)
	var nota := Label.new()
	nota.text = "Variantes de cor (sorteadas no mundo): %d" % (_ler("variantes", []) as Array).size()
	nota.modulate = Color(1, 1, 1, 0.6)
	_dir.add_child(nota)


func _g_atributos() -> void:
	for par: Array in [["vida_max", "Vida", 1, 5000], ["forca", "Força", 0, 200], ["agilidade", "Agilidade", 0, 200], ["resistencia", "Resistência", 0, 200],
			["percepcao", "Percepção", 0, 200], ["velocidade", "Velocidade", -20, 200], ["estamina_max", "Estamina", 1, 2000], ["defesa", "Defesa", 0, 200],
			["energia_max", "Energia (para magia)", 0, 2000], ["fluxo", "Fluxo", 0, 200], ["forca_funcional", "Força funcional", 0, 200]]:
		_num("atributos/" + str(par[0]), str(par[1]), float(Atributos.PADRAO.get(par[0], 10.0)), float(par[2]), float(par[3]), 1)


func _g_comportamento() -> void:
	_opcao("comportamento/dieta", "Come", [["herbivoro", "Plantas"], ["onivoro", "De tudo"], ["carnivoro", "Carne"]], "herbivoro")
	_opcao("comportamento/grupo", "Vive", [["solitario", "Sozinho"], ["bando", "Em bando"], ["manada", "Em manada"], ["alcateia", "Em alcateia"]], "solitario")
	_num_lista("comportamento/tamanho_grupo", 0, "Grupo: de", [1, 1], 1, 40, 1)
	_num_lista("comportamento/tamanho_grupo", 1, "Grupo: até", [1, 1], 1, 40, 1)
	_num("comportamento/medo", "Medo (0 a 1)", 0.5, 0.0, 1.0, 0.05)
	_num("comportamento/agressividade", "Agressividade (0 a 1)", 0.0, 0.0, 1.0, 0.05)
	_num("comportamento/raio_medo", "Foge de quem chega a (m)", 6.0, 0.0, 60.0, 0.5)
	_num("comportamento/territorio", "Defende o território (m, 0 = não)", 0.0, 0.0, 60.0, 0.5)
	_num("comportamento/raio_caca", "Procura caça a (m)", 22.0, 0.0, 200.0, 1.0)
	var presas: Array = [["pessoa", "Pessoas"]]
	for d: Dictionary in _especies():
		presas.append([str(d["id"]), str(d.get("nome", d["id"]))])
	_marcas("comportamento/presas", "Caça", presas)
	_bool("comportamento/pasta", "Pasta")
	_bool("comportamento/noturno", "Noturno (caça de noite, dorme de dia)")
	_bool("comportamento/guarda", "Guarda o dono")
	_bool("comportamento/voa", "Voa")
	_num("comportamento/altura_voo", "Altura do voo (m)", 20.0, 0.0, 300.0, 1.0)


func _g_ataques() -> void:
	var golpes: Array = Registro.todos("golpes").filter(func(g: Dictionary) -> bool: return bool(g.get("bicho", false))).map(func(g: Dictionary) -> Array: return [str(g["id"]), "%s (dano %s)" % [g.get("nome", g["id"]), g.get("dano", "?")]])
	_opcao("golpes/soco", "Ataque comum", golpes, "mordida")
	_opcao("golpes/chute", "Ataque forte", golpes, "mordida")
	var nota := Label.new()
	nota.text = "Os ataques são os mesmos da luta das pessoas (janela, dano, alcance, empurrão). Magias: põe na aba Atributos a energia e dá a magia pelo editor de pessoas."
	nota.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	nota.modulate = Color(1, 1, 1, 0.65)
	_dir.add_child(nota)


func _itens() -> Array:
	return Registro.todos("itens").map(func(d: Dictionary) -> Array: return [str(d["id"]), str(d.get("nome", d["id"]))])


func _g_producao() -> void:
	var tem := not (_ler("producao", {}) as Dictionary).is_empty()
	var c := CheckBox.new()
	c.text = "Dá alguma coisa (ovo, leite, lã…)"
	c.button_pressed = tem
	c.toggled.connect(func(on: bool) -> void: mudar("producao", {"item": "ovo", "horas": 24, "metodo": "bota"} if on else null))
	_dir.add_child(c)
	if tem:
		_opcao("producao/item", "O quê", _itens(), "ovo")
		_opcao("producao/metodo", "Como", [["bota", "Deixa no chão sozinho"], ["ordenhar", "Tirar (leite)"], ["tosquiar", "Tosquiar (lã)"]], "bota")
		_num("producao/horas", "A cada (horas do mundo)", 24.0, 1.0, 2000.0, 1.0)
	_sub("O que deixa ao morrer")
	var loot: Array = _ler("loot", [])
	for i in loot.size():
		var h := HBoxContainer.new()
		var op := OptionButton.new()
		var sel := 0
		for it: Array in _itens():
			op.add_item(str(it[1]))
			op.set_item_metadata(op.item_count - 1, str(it[0]))
			if str(it[0]) == str(loot[i][0]):
				sel = op.item_count - 1
		op.select(sel)
		var idx := i
		op.item_selected.connect(func(j: int) -> void:
			var l2: Array = (_ler("loot", []) as Array).duplicate(true)
			l2[idx][0] = str(op.get_item_metadata(j))
			mudar("loot", l2))
		op.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(op)
		for k in [1, 2]:
			var s := SpinBox.new()
			s.max_value = 99
			s.value = float(loot[i][k])
			s.tooltip_text = "mínimo" if k == 1 else "máximo"
			var kk: int = k
			s.value_changed.connect(func(x: float) -> void:
				var l3: Array = (_ler("loot", []) as Array).duplicate(true)
				l3[idx][kk] = int(x)
				mudar("loot", l3))
			h.add_child(s)
		var x2 := Button.new()
		x2.text = "✕"
		x2.pressed.connect(func() -> void:
			var l4: Array = (_ler("loot", []) as Array).duplicate(true)
			l4.remove_at(idx)
			mudar("loot", l4)
			_montar_dir.call_deferred())
		h.add_child(x2)
		_dir.add_child(h)
	var mais := Button.new()
	mais.text = "+ Item"
	mais.pressed.connect(func() -> void:
		var l5: Array = (_ler("loot", []) as Array).duplicate(true)
		l5.append(["carne_crua", 1, 1])
		mudar("loot", l5)
		_montar_dir.call_deferred())
	_dir.add_child(mais)


func _g_domesticacao() -> void:
	var tem := not (_ler("domesticacao", {}) as Dictionary).is_empty()
	var c := CheckBox.new()
	c.text = "Dá para domesticar (dando comida na mão)"
	c.button_pressed = tem
	c.toggled.connect(func(on: bool) -> void:
		mudar("domesticacao", {"comida": ["trigo"], "vezes": 3} if on else null)
		_montar_dir.call_deferred())
	_dir.add_child(c)
	if tem:
		_marcas("domesticacao/comida", "Come na mão", Registro.todos("itens").filter(func(d: Dictionary) -> bool: return str(d.get("tipo", "")) in ["consumivel", "recurso"]).map(func(d: Dictionary) -> Array: return [str(d["id"]), str(d.get("nome", d["id"]))]))
		_num("domesticacao/vezes", "Vezes até ficar seu", 3, 1, 50, 1)
	_dir.add_child(HSeparator.new())
	var mt := not (_ler("montaria", {}) as Dictionary).is_empty()
	var c2 := CheckBox.new()
	c2.text = "Dá para montar"
	c2.button_pressed = mt
	c2.toggled.connect(func(on: bool) -> void:
		mudar("montaria", {"carga": 60, "sela": true} if on else null)
		_montar_dir.call_deferred())
	_dir.add_child(c2)
	if mt:
		_bool("montaria/sela", "Precisa de sela")
		_num("montaria/carga", "Carga (kg)", 60, 0, 5000, 5)


func _g_vida() -> void:
	_num("maioridade", "Adulto com (anos)", 1.0, 0.05, 200.0, 0.05)
	_num_lista("vida_anos", 0, "Vive: de (anos)", [10, 12], 0.1, 5000, 0.5)
	_num_lista("vida_anos", 1, "Vive: até (anos)", [10, 12], 0.1, 5000, 0.5)



## Magias (o mesmo executor das pessoas), imunidades e o modo chefe com fases.
func _g_poderes() -> void:
	var esferas: Array = [["", "Nenhuma (criatura sem esfera)"]]
	for e: Dictionary in Registro.todos("esferas"):
		esferas.append([str(e["id"]), str(e.get("nome", e["id"]))])
	_opcao("esfera", "Esfera", esferas, "")
	var esf := str(_ler("esfera", ""))
	var mags: Array = []
	for d: Dictionary in Registro.todos("magias"):
		if (esf == "" or str(d.get("esfera", "")) == esf) and not d.has("cataclismo"):
			mags.append([str(d["id"]), str(d.get("nome", d["id"]))])
	_marcas("magias", "Magias que usa na luta (da esfera escolhida)", mags)
	var ests: Array = Registro.todos("estados").map(func(d2: Dictionary) -> Array: return [str(d2["id"]), str(d2.get("nome", d2["id"]))])
	_marcas("imune", "Imune a", ests)
	_sub("Chefe")
	var eh := not (_ler("chefe", {}) as Dictionary).is_empty()
	var cb := CheckBox.new()
	cb.text = "É chefe (fases quando a vida cai)"
	cb.button_pressed = eh
	cb.toggled.connect(func(on: bool) -> void: mudar("chefe", {"titulo": str(_ler("nome", "")), "fases": [{"vida": 0.5, "magia": "", "evento": "", "aviso": ""}]} if on else null))
	_dir.add_child(cb)
	if not eh:
		return
	_texto("chefe/titulo", "Título que aparece na luta")
	var fases: Array = (_ler("chefe/fases", []) as Array).duplicate(true)
	var todas_m: Array = [["", "— nenhuma —"]]
	for d3: Dictionary in Registro.todos("magias"):
		todas_m.append([str(d3["id"]), str(d3.get("nome", d3["id"]))])
	var evs: Array = [["", "— nenhum —"]]
	for d4: Dictionary in Registro.todos("eventos"):
		evs.append([str(d4["id"]), str(d4.get("nome", d4["id"]))])
	for i in fases.size():
		_rot("Fase %d" % (i + 1))
		_num("chefe/fases/%d/vida" % i, "Começa com a vida em (fração)", 0.5, 0.0, 1.0, 0.05)
		_opcao("chefe/fases/%d/magia" % i, "Usa a magia", todas_m, "")
		_opcao("chefe/fases/%d/evento" % i, "Dispara o evento", evs, "")
		_texto("chefe/fases/%d/aviso" % i, "Aviso na tela")
		var tira := Button.new()
		tira.text = "Tirar a fase %d" % (i + 1)
		var idx := i
		tira.pressed.connect(func() -> void:
			var fs: Array = (_ler("chefe/fases", []) as Array).duplicate(true)
			fs.remove_at(idx)
			mudar("chefe/fases", fs))
		_dir.add_child(tira)
	var mais := Button.new()
	mais.text = "+ Fase"
	mais.pressed.connect(func() -> void:
		var fs2: Array = (_ler("chefe/fases", []) as Array).duplicate(true)
		fs2.append({"vida": 0.25, "magia": "", "evento": "", "aviso": ""})
		mudar("chefe/fases", fs2))
	_dir.add_child(mais)
