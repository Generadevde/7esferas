class_name EditorMagias
extends Control
## Editor de magias (um modo só): esferas no topo, a biblioteca à esquerda,
## a prévia 3D no meio com a corrente de peças embaixo (a ordem das peças é a
## combinação secreta), e as propriedades à direita: a ficha da magia ou a
## peça escolhida. Testar roda a magia no mesmo executor do jogo e mostra o
## balanceamento (dano, DPS, alvos, consumo).

var def: Dictionary = {}
var _filtro := ""
var _peca_sel := -1
var _busca: LineEdit
var _lista: VBoxContainer
var _grupo := ButtonGroup.new()
var _previa: PreviaMagia
var _corrente: HBoxContainer
var _props: VBoxContainer
var _avisos: Label
var _balanco: Label
var _segurar: SpinBox
var _dist: HSlider
var _titulo: Label
var _sujo := false
var _esferas_bar: HBoxContainer
var _linha: LinhaTempoMagia
var _lento: CheckBox
## Sons que dá para escolher em cada peça (os do jogo; arquivos novos em
## assets/sons entram pelo nome).
const SONS_FASE := [["", "nenhum"], ["magia_carga", "carga (zumbido subindo)"], ["magia_lancar", "lançar"], ["magia_explosao", "explosão"],
	["magia_feixe", "feixe"], ["trovao", "trovão"], ["chamado", "chamado"], ["acerto_forte", "pancada"], ["defesa", "metal"],
	["aparar", "metal agudo"], ["esquiva", "sopro"], ["queda", "baque"]]


func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)


func _ready() -> void:
	var raiz := VBoxContainer.new()
	raiz.set_anchors_preset(Control.PRESET_FULL_RECT)
	raiz.add_theme_constant_override("separation", 6)
	add_child(raiz)
	# esferas e ações no topo
	var topo := HBoxContainer.new()
	topo.add_theme_constant_override("separation", 6)
	raiz.add_child(topo)
	_esferas_bar = HBoxContainer.new()
	_esferas_bar.add_theme_constant_override("separation", 4)
	topo.add_child(_esferas_bar)
	_botao_esfera("", "Todas", Config.DOURADO)
	var esferas := Registro.todos("esferas")
	esferas.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a.get("ordem", 0)) < int(b.get("ordem", 0)))
	for e: Dictionary in esferas:
		_botao_esfera(str(e["id"]), str(e.get("nome", e["id"])), Config.cor_esfera(str(e["id"])))
	# corpo: biblioteca | prévia + corrente | propriedades
	var corpo := HSplitContainer.new()
	corpo.size_flags_vertical = Control.SIZE_EXPAND_FILL
	raiz.add_child(corpo)
	var esq := VBoxContainer.new()
	esq.custom_minimum_size = Vector2(250, 0)
	corpo.add_child(esq)
	_busca = LineEdit.new()
	_busca.placeholder_text = "Procurar magia…"
	_busca.text_changed.connect(func(_t: String) -> void: _preencher_lista())
	esq.add_child(_busca)
	var rol := ScrollContainer.new()
	rol.size_flags_vertical = Control.SIZE_EXPAND_FILL
	rol.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	esq.add_child(rol)
	_lista = VBoxContainer.new()
	_lista.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rol.add_child(_lista)
	var dir_split := HSplitContainer.new()
	dir_split.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	corpo.add_child(dir_split)
	var meio := VBoxContainer.new()
	meio.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	meio.add_theme_constant_override("separation", 6)
	dir_split.add_child(meio)
	var linha_titulo := HBoxContainer.new()
	meio.add_child(linha_titulo)
	_titulo = Config.titulo("", 22, Color("f6ecd2"))
	_titulo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_titulo.clip_text = true
	linha_titulo.add_child(_titulo)
	for a: Array in [["Nova", _nova], ["Duplicar", _duplicar], ["Apagar", _apagar], ["↶", func() -> void: Comandos.desfazer()],
			["↷", func() -> void: Comandos.refazer()], ["Salvar", _salvar]]:
		var b := Button.new()
		b.text = a[0]
		b.focus_mode = Control.FOCUS_NONE
		b.tooltip_text = {"↶": "Desfazer (Ctrl+Z)", "↷": "Refazer (Ctrl+Y)", "Salvar": "Salvar (Ctrl+S)"}.get(a[0], "")
		b.pressed.connect(a[1])
		linha_titulo.add_child(b)
	_previa = PreviaMagia.new()
	_previa.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_previa.custom_minimum_size = Vector2(380, 240)
	_previa.terminou.connect(_ao_terminar_teste)
	meio.add_child(_previa)
	var testes := HBoxContainer.new()
	testes.add_theme_constant_override("separation", 8)
	meio.add_child(testes)
	var bt := Button.new()
	bt.text = "▶ Testar"
	bt.custom_minimum_size = Vector2(110, 0)
	bt.pressed.connect(_testar)
	testes.add_child(bt)
	var br := Button.new()
	br.text = "Recomeçar"
	br.pressed.connect(func() -> void: _previa.recomecar())
	testes.add_child(br)
	var lb := Label.new()
	lb.text = "Segurar (s):"
	testes.add_child(lb)
	_segurar = SpinBox.new()
	_segurar.min_value = 0.0
	_segurar.max_value = 6.0
	_segurar.step = 0.1
	testes.add_child(_segurar)
	var ld := Label.new()
	ld.text = "Alvos a:"
	testes.add_child(ld)
	_dist = HSlider.new()
	_dist.min_value = 2.0
	_dist.max_value = 60.0
	_dist.value = 10.0
	_dist.custom_minimum_size = Vector2(110, 0)
	_dist.value_changed.connect(func(v: float) -> void: _previa.distancia_alvos = v)
	testes.add_child(_dist)
	var lento := CheckBox.new()
	lento.text = "Lento"
	lento.toggled.connect(func(v: bool) -> void:
		if not _linha.parado:
			Engine.time_scale = 0.3 if v else 1.0)
	testes.add_child(lento)
	_lento = lento
	# linha do tempo: uma faixa por peça; clique para ir ao instante
	_linha = LinhaTempoMagia.new()
	_linha.ir_para.connect(func(t: float) -> void:
		if Magias.validar(def).is_empty():
			_linha.marcar_parado(true)
			_previa.ir_para(def, _segurar.value, t))
	_linha.pausar.connect(func(v: bool) -> void:
		if v:
			Engine.time_scale = 0.0
		else:
			_previa.parar_corrida()
			Engine.time_scale = 0.3 if _lento.button_pressed else 1.0)
	meio.add_child(_linha)
	_balanco = Label.new()
	_balanco.add_theme_color_override("font_color", Color("c9b98a"))
	_balanco.autowrap_mode = TextServer.AUTOWRAP_WORD
	_balanco.text = "Teste a magia para ver o dano, o DPS e o consumo."
	meio.add_child(_balanco)
	# a corrente de peças (a combinação)
	var cab := HBoxContainer.new()
	meio.add_child(cab)
	var lc := Label.new()
	lc.text = "Peças (a ordem é a combinação secreta da meditação):"
	lc.add_theme_color_override("font_color", Config.DOURADO)
	cab.add_child(lc)
	var vao2 := Control.new()
	vao2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cab.add_child(vao2)
	var add := MenuButton.new()
	add.text = "+ Peça"
	add.flat = false
	for pd: Dictionary in _pecas_ordenadas():
		add.get_popup().add_item("%s  %s" % [pd.get("icone", ""), pd.get("nome", "")])
	add.get_popup().id_pressed.connect(func(i: int) -> void: _adicionar_peca(str(_pecas_ordenadas()[i]["id"])))
	cab.add_child(add)
	var rol2 := ScrollContainer.new()
	rol2.custom_minimum_size = Vector2(0, 96)
	rol2.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	meio.add_child(rol2)
	_corrente = HBoxContainer.new()
	_corrente.add_theme_constant_override("separation", 4)
	rol2.add_child(_corrente)
	# propriedades
	var dir := VBoxContainer.new()
	dir.custom_minimum_size = Vector2(300, 0)
	dir_split.add_child(dir)
	var rol3 := ScrollContainer.new()
	rol3.size_flags_vertical = Control.SIZE_EXPAND_FILL
	rol3.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	dir.add_child(rol3)
	_props = VBoxContainer.new()
	_props.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_props.add_theme_constant_override("separation", 4)
	rol3.add_child(_props)
	_avisos = Label.new()
	_avisos.autowrap_mode = TextServer.AUTOWRAP_WORD
	_avisos.add_theme_color_override("font_color", Color("e0a090"))
	dir.add_child(_avisos)
	Comandos.mudou.connect(_ao_mudar_historico)
	_preencher_lista()
	var primeira := Registro.todos("magias")
	if not primeira.is_empty():
		_abrir(str(primeira[0]["id"]))


func _process(_dt: float) -> void:
	if _linha == null:
		return
	if (def.get("pecas", []) as Array).size() != int((_linha.def.get("pecas", []) as Array).size()) or _linha.def != def:
		_linha.definir(def)
	var inst := _previa.atual
	if inst and is_instance_valid(inst):
		_linha.atualizar(inst.linha_tempo, inst.duracao_total, inst.duracao_total if not inst.acabou() else inst.duracao_total)
		if _previa.chegou_no_ponto():
			Engine.time_scale = 0.0
			_linha.marcar_parado(true)


func _exit_tree() -> void:
	Engine.time_scale = 1.0
	if _previa:
		_previa.parar_corrida()
	if Comandos.mudou.is_connected(_ao_mudar_historico):
		Comandos.mudou.disconnect(_ao_mudar_historico)


func _unhandled_key_input(e: InputEvent) -> void:
	var k := e as InputEventKey
	if k == null or not k.pressed:
		return
	if k.ctrl_pressed and k.keycode == KEY_Z and not k.shift_pressed:
		Comandos.desfazer()
		get_viewport().set_input_as_handled()
	elif k.ctrl_pressed and (k.keycode == KEY_Y or (k.shift_pressed and k.keycode == KEY_Z)):
		Comandos.refazer()
		get_viewport().set_input_as_handled()
	elif k.ctrl_pressed and k.keycode == KEY_S:
		_salvar()
	elif k.keycode == KEY_F5:
		_testar()


func _botao_esfera(id: String, nome: String, cor: Color) -> void:
	var b := Button.new()
	b.text = nome
	b.toggle_mode = true
	b.button_pressed = id == ""
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_color_override("font_color", cor.lightened(0.2))
	b.add_theme_font_size_override("font_size", 14)
	b.add_theme_color_override("font_pressed_color", Color.WHITE)
	var sb := StyleBoxFlat.new()
	sb.bg_color = cor.darkened(0.55)
	sb.border_color = cor
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(4)
	sb.content_margin_left = 10
	sb.content_margin_right = 10
	b.add_theme_stylebox_override("pressed", sb)
	b.pressed.connect(func() -> void:
		_filtro = id
		for c: Node in _esferas_bar.get_children():
			(c as Button).button_pressed = c == b
		_preencher_lista())
	_esferas_bar.add_child(b)


func _pecas_ordenadas() -> Array:
	var ordem := ["condensar", "lancar", "explodir", "feixe", "onda", "campo", "barreira", "avancar", "orbitais", "corrente", "efeito",
		"marcar", "esperar", "tempo", "portal", "trocar", "gravidade", "invocar", "anular", "ambiente", "torre", "colosso", "copiar", "bolsao", "chao"]
	var r: Array = []
	for id: String in ordem:
		var pd := Magias.peca_def(id)
		if not pd.is_empty():
			r.append(pd)
	return r


# ---------------------------------------------------------------- biblioteca

func _preencher_lista() -> void:
	for c: Node in _lista.get_children():
		c.queue_free()
	var todas := Registro.todos("magias")
	todas.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return str(a.get("nome", "")) < str(b.get("nome", "")))
	var busca := _busca.text.strip_edges().to_lower()
	for d: Dictionary in todas:
		if _filtro != "" and str(d.get("esfera", "")) != _filtro:
			continue
		if busca != "" and not str(d.get("nome", "")).to_lower().contains(busca):
			continue
		var b := TelaGrimorio.CartaoMagia.new()
		b.def = d
		b.toggle_mode = true
		b.button_group = _grupo
		b.button_pressed = str(d["id"]) == str(def.get("id", ""))
		b.tooltip_text = "Do projeto" if Registro.origem("magias", str(d["id"])) == "projeto" else "Base do jogo"
		b.pressed.connect(_abrir.bind(str(d["id"])))
		_lista.add_child(b)


func _abrir(id: String) -> void:
	if _sujo and not def.is_empty():
		_salvar()
	def = Magias.normalizar(Registro.obter("magias", id))
	_peca_sel = -1
	_sujo = false
	Comandos.limpar()
	_atualizar_tudo()


func _atualizar_tudo() -> void:
	_titulo.text = str(def.get("nome", "")) + ("  •" if _sujo else "")
	_titulo.add_theme_color_override("font_color", Config.cor_esfera(str(def.get("esfera", ""))).lightened(0.35))
	_montar_corrente()
	_montar_props()
	var problemas := Magias.validar(def)
	_avisos.text = "\n".join(problemas)


# ---------------------------------------------------------------- mudanças (com desfazer)

func _mudar(desc: String, mudanca: Callable) -> void:
	var antes := def.duplicate(true)
	mudanca.call()
	var depois := def.duplicate(true)
	_sujo = true
	Comandos.registrar(desc, func() -> void: _definir(depois), func() -> void: _definir(antes))
	_titulo.text = str(def.get("nome", "")) + "  •"
	var problemas := Magias.validar(def)
	_avisos.text = "\n".join(problemas)


func _definir(d: Dictionary) -> void:
	def = d.duplicate(true)
	_sujo = true
	if _peca_sel >= (def["pecas"] as Array).size():
		_peca_sel = -1
	_atualizar_tudo()


func _ao_mudar_historico() -> void:
	pass


func _nova() -> void:
	if _sujo:
		_salvar()
	var esf := _filtro if _filtro != "" else "energia"
	var nome := "Magia nova"
	def = Magias.normalizar({"id": Registro.novo_id("magias", nome), "nome": nome, "esfera": esf, "custo": 15, "recarga": 3,
		"pecas": [Magias.padrao_peca("condensar"), Magias.padrao_peca("lancar")]})
	_peca_sel = -1
	_sujo = true
	Comandos.limpar()
	_salvar()


func _duplicar() -> void:
	if def.is_empty():
		return
	var novo := def.duplicate(true)
	novo["nome"] = str(def["nome"]) + " (cópia)"
	novo["id"] = Registro.novo_id("magias", str(novo["nome"]))
	novo["inicial"] = false
	def = novo
	_sujo = true
	_salvar()


func _apagar() -> void:
	if def.is_empty():
		return
	var id := str(def["id"])
	var base := Registro.origem("magias", id) != "projeto"
	var dlg := ConfirmationDialog.new()
	dlg.title = "Apagar magia"
	dlg.dialog_text = ("\"%s\" é uma magia base do jogo: não dá para apagar, só desfazer as suas mudanças nela." if base else "Apagar \"%s\" deste mundo? Quem conhece esta magia vai esquecer.") % def["nome"]
	dlg.ok_button_text = "Desfazer mudanças" if base else "Apagar"
	dlg.confirmed.connect(func() -> void:
		Registro.remover("magias", id)
		_sujo = false
		var todas := Registro.todos("magias")
		if Registro.existe("magias", id):
			_abrir(id)
		elif not todas.is_empty():
			_abrir(str(todas[0]["id"]))
		_preencher_lista())
	add_child(dlg)
	dlg.popup_centered()


func _salvar() -> void:
	if def.is_empty():
		return
	Registro.registrar("magias", def.duplicate(true), Projeto.aberto_algum())
	_sujo = false
	_titulo.text = str(def.get("nome", ""))
	_preencher_lista()
	Barramento.emitir("magia_salva", {"magia": def.get("id", "")})


# ---------------------------------------------------------------- corrente de peças

func _montar_corrente() -> void:
	for c: Node in _corrente.get_children():
		c.queue_free()
	var ficha := Button.new()
	ficha.text = "Ficha"
	ficha.toggle_mode = true
	ficha.button_pressed = _peca_sel < 0
	ficha.custom_minimum_size = Vector2(70, 84)
	ficha.pressed.connect(func() -> void:
		_peca_sel = -1
		_atualizar_tudo())
	_corrente.add_child(ficha)
	var pecas: Array = def.get("pecas", [])
	for i in pecas.size():
		var p: Dictionary = pecas[i]
		if i > 0:
			var seta := Label.new()
			var q := str(p.get("quando", "depois"))
			seta.text = {"depois": "→", "junto": "⇉", "ao_acertar": "→✦"}.get(q, "→")
			seta.tooltip_text = {"depois": "começa quando a de antes termina", "junto": "começa junto com a de antes", "ao_acertar": "só se a de antes acertou"}.get(q, "")
			seta.add_theme_color_override("font_color", Config.DOURADO)
			seta.add_theme_font_size_override("font_size", 20)
			seta.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			_corrente.add_child(seta)
		var card := CartaoPeca.new()
		card.p = p
		card.cor = Magias.cor(def, p, "cor")
		card.indice = i
		card.selecionada = i == _peca_sel
		card.escolher.connect(func(k: int) -> void:
			_peca_sel = k
			_atualizar_tudo())
		card.mover.connect(_mover_peca)
		card.apagar.connect(_apagar_peca)
		_corrente.add_child(card)


func _adicionar_peca(tipo: String) -> void:
	_mudar("Adicionar peça", func() -> void:
		var n := Magias.padrao_peca(tipo)
		if (def["pecas"] as Array).is_empty() and str(n.get("origem")) == "anterior":
			n["origem"] = "mao"
		(def["pecas"] as Array).append(n))
	_peca_sel = (def["pecas"] as Array).size() - 1
	_atualizar_tudo()


func _mover_peca(i: int, passo: int) -> void:
	var pecas: Array = def["pecas"]
	var j := i + passo
	if j < 0 or j >= pecas.size():
		return
	_mudar("Mudar a ordem das peças", func() -> void:
		var tmp: Variant = pecas[i]
		pecas[i] = pecas[j]
		pecas[j] = tmp)
	_peca_sel = j
	_atualizar_tudo()


func _apagar_peca(i: int) -> void:
	_mudar("Tirar peça", func() -> void: (def["pecas"] as Array).remove_at(i))
	_peca_sel = -1
	_atualizar_tudo()


# ---------------------------------------------------------------- propriedades

func _montar_props() -> void:
	for c: Node in _props.get_children():
		c.queue_free()
	if _peca_sel < 0 or _peca_sel >= (def["pecas"] as Array).size():
		_props_ficha()
	else:
		_props_peca(_peca_sel)


func _rotulo(texto: String, dica := "") -> Label:
	var l := Label.new()
	l.text = texto
	l.tooltip_text = dica
	l.mouse_filter = Control.MOUSE_FILTER_PASS
	l.add_theme_color_override("font_color", Color(0.8, 0.77, 0.7))
	_props.add_child(l)
	return l


func _cabecalho(texto: String) -> void:
	var t := Config.titulo(texto, 18)
	_props.add_child(t)


func _props_ficha() -> void:
	_cabecalho("Ficha da magia")
	_campo_texto("Nome", "nome", false)
	_campo_escolha("Esfera", "esfera", Registro.todos("esferas").map(func(e: Dictionary) -> String: return str(e["id"])),
		Registro.todos("esferas").map(func(e: Dictionary) -> String: return str(e.get("nome", e["id"]))))
	_campo_escolha("Tipo", "tipo", Magias.TIPOS.keys(), Magias.TIPOS.values())
	_campo_texto("Descrição", "descricao", true)
	_campo_escolha("Raridade", "raridade", Magias.RARIDADES.keys(), Magias.RARIDADES.values())
	_campo_escolha("Escala de poder", "escala", Magias.ESCALAS, Magias.ESCALAS.map(func(e: String) -> String: return Magias.NOMES_ESCALAS[e]))
	_campo_escolha("Como se aprende", "aprender", Magias.APRENDER.keys(), Magias.APRENDER.values())
	_campo_escolha("Mãos que ocupa", "maos", Magias.MAOS.keys(), Magias.MAOS.values(), -1,
		"Com uma arma de uma mão dá para usar junto as magias de uma mão. Magia de duas mãos guarda a arma; a de nenhuma mão vai com qualquer arma. Pela regra: agora %s." % Magias.nome_maos(Magias.maos(_atual_def_sem_maos())))
	_campo_bool("Quem nasce na esfera já sabe", "inicial")
	_campo_numero("Custo (energia)", "custo", 0, 100000, 1)
	_campo_numero("Recarga (s)", "recarga", 0, 3600, 0.1)
	_campo_numero("Cargas", "cargas", 1, 20, 1)
	var l := _rotulo("Senha da meditação: " + Magias.texto_senha(def) + ("  (escolhida)" if Magias.senha_propria_valida(def) and def.has("senha") else "  (automática)"))
	l.add_theme_color_override("font_color", Config.DOURADO)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD
	l.tooltip_text = "A ordem das peças, completada com selos (os símbolos das esferas) até 4 a 6 passos; única na esfera."
	var hs := HBoxContainer.new()
	var sorteia := Button.new()
	sorteia.text = "Outra senha"
	sorteia.tooltip_text = "Sorteia outros selos (as peças ficam)."
	sorteia.pressed.connect(func() -> void:
		var usadas := Magias.senhas_usadas(str(def.get("esfera", "")), str(def.get("id", "")))
		var nova := Magias.senha_automatica(def, usadas, randi() % 1000 + 1)
		_mudar("Outra senha", func() -> void: def["senha"] = nova)
		_montar_props())
	hs.add_child(sorteia)
	if def.has("senha"):
		var auto := Button.new()
		auto.text = "Voltar à automática"
		auto.pressed.connect(func() -> void:
			_mudar("Senha automática", func() -> void: def.erase("senha"))
			_montar_props())
		hs.add_child(auto)
	_props.add_child(hs)
	var r := _rotulo(Magias.resumo(def))
	r.autowrap_mode = TextServer.AUTOWRAP_WORD
	var pid := _rotulo("ID: " + str(def.get("id", "")))
	pid.add_theme_color_override("font_color", Color(0.5, 0.5, 0.5))
	_props_global()
	_props_maestria()


# ---------------------------------------------------------------- maestria (vale para todas)

## Os números da maestria: o que cada nível dá e quanto precisa para subir.
## Vale para todas as magias (Registro "maestria", id "padrao").
func _props_maestria() -> void:
	_cabecalho("Maestria (vale para todas as magias)")
	var m := Maestria.regras()
	_rotulo("Quanto mais a pessoa usa uma magia, mais forte e mais barata ela fica.").autowrap_mode = TextServer.AUTOWRAP_WORD
	var pn: Dictionary = m["por_nivel"]
	for c: Array in [["forca", "Força por nível (%)", 0, 50], ["custo", "Energia por nível (% a menos)", 0, 20], ["recarga", "Recarga por nível (% a menos)", 0, 20]]:
		var chave: String = c[0]
		_rotulo(str(c[1]))
		var s := SpinBox.new()
		s.min_value = c[2]
		s.max_value = c[3]
		s.step = 0.5
		s.value = absf(float(pn.get(chave, 0.0))) * 100.0
		s.value_changed.connect(func(v: float) -> void:
			var d := _maestria_atual()
			d["por_nivel"][chave] = (v if chave == "forca" else -v) / 100.0
			_salvar_maestria(d, str(c[1])))
		_props.add_child(s)
	for c2: Array in [["xp_uso", "Experiência por lançamento"], ["xp_acerto", "Experiência a mais no primeiro acerto"]]:
		var ch: String = c2[0]
		_rotulo(str(c2[1]))
		var s2 := SpinBox.new()
		s2.min_value = 0
		s2.max_value = 50
		s2.step = 0.5
		s2.value = float(m.get(ch, 1.0))
		s2.value_changed.connect(func(v: float) -> void:
			var d := _maestria_atual()
			d[ch] = v
			_salvar_maestria(d, str(c2[1])))
		_props.add_child(s2)
	_rotulo("Experiência de cada nível (separe por vírgula):")
	var niv := LineEdit.new()
	niv.text = ", ".join((m["niveis"] as Array).map(func(x: Variant) -> String: return str(int(float(x)))))
	niv.text_submitted.connect(func(t: String) -> void:
		var lista: Array = []
		for parte in t.split(",", false):
			if parte.strip_edges().is_valid_float():
				lista.append(float(parte.strip_edges()))
		lista.sort()
		if lista.is_empty():
			return
		var d := _maestria_atual()
		d["niveis"] = lista
		_salvar_maestria(d, "Níveis da maestria")
		_montar_props())
	_props.add_child(niv)
	var mx := Maestria.nivel_max()
	var tf := _rotulo("No nível máximo (%d): força ×%.2f, energia ×%.2f, recarga ×%.2f." % [mx,
		maxf(0.05, 1.0 + float(pn.get("forca", 0.0)) * mx), maxf(0.05, 1.0 + float(pn.get("custo", 0.0)) * mx), maxf(0.05, 1.0 + float(pn.get("recarga", 0.0)) * mx)])
	tf.add_theme_color_override("font_color", Config.DOURADO)


func _maestria_atual() -> Dictionary:
	var d := Maestria.regras()
	d["id"] = "padrao"
	return d


func _salvar_maestria(depois: Dictionary, desc: String) -> void:
	var antes := Registro.obter("maestria", "padrao").duplicate(true)
	Comandos.executar(desc, func() -> void: Registro.registrar("maestria", depois.duplicate(true), true), func() -> void:
		if antes.is_empty():
			Registro.remover("maestria", "padrao")
		else:
			Registro.registrar("maestria", antes, true))


# ---------------------------------------------------------------- poder global

func _cat() -> Dictionary:
	return def.get("cataclismo", {})


func _props_global() -> void:
	_cabecalho("Poder global")
	if not def.has("cataclismo"):
		_rotulo("Esta magia age só perto de quem lança. Um poder global espalha operações em lote pela escala escolhida (região, reino, planeta…).").autowrap_mode = TextServer.AUTOWRAP_WORD
		var b := Button.new()
		b.text = "Tornar poder global"
		b.pressed.connect(func() -> void:
			_mudar("Tornar poder global", func() -> void:
				def["cataclismo"] = {"operacoes": [], "duracao_h": 1.0, "reversivel": true, "velocidade": 200.0, "dur_seg": 0.0}
				def["global"] = true)
			_montar_props())
		_props.add_child(b)
		return
	_num_cat("Duração (horas do jogo; 0 = permanente)", "duracao_h", 0, 720, 0.25)
	_num_cat("Ou duração em segundos reais (0 = não usa)", "dur_seg", 0, 600, 1)
	_num_cat("Velocidade da frente (m/s)", "velocidade", 5, 999, 5)
	var rv := CheckBox.new()
	rv.text = "Volta ao normal quando acaba"
	rv.button_pressed = bool(_cat().get("reversivel", false))
	rv.toggled.connect(func(v: bool) -> void: _mudar("Reversível", func() -> void: def["cataclismo"]["reversivel"] = v))
	_props.add_child(rv)
	_rotulo("Operações (na ordem):")
	var ops: Array = _cat().get("operacoes", [])
	for i in ops.size():
		_op_linha(i)
	var add := OptionButton.new()
	add.add_item("+ Adicionar operação…")
	var tipos := PoderGlobal.OPERACOES.keys()
	for t: String in tipos:
		add.add_item(str(PoderGlobal.OPERACOES[t][0]))
	add.item_selected.connect(func(k: int) -> void:
		if k <= 0:
			return
		var t2: String = tipos[k - 1]
		var nova := {"tipo": t2}
		nova.merge((PoderGlobal.OPERACOES[t2][1] as Dictionary).duplicate(true))
		_mudar("Adicionar operação", func() -> void: (def["cataclismo"]["operacoes"] as Array).append(nova))
		_montar_props())
	_props.add_child(add)
	var tira := Button.new()
	tira.text = "Deixar de ser poder global"
	tira.pressed.connect(func() -> void:
		_mudar("Tirar poder global", func() -> void:
			def.erase("cataclismo")
			def.erase("global"))
		_montar_props())
	_props.add_child(tira)
	var prev := _rotulo(_texto_previa())
	prev.autowrap_mode = TextServer.AUTOWRAP_WORD
	prev.add_theme_color_override("font_color", Config.DOURADO)


func _num_cat(nome: String, chave: String, mn: float, mx: float, passo: float) -> void:
	_rotulo(nome)
	var s := SpinBox.new()
	s.min_value = mn
	s.max_value = mx
	s.step = passo
	s.value = float(_cat().get(chave, mn))
	s.value_changed.connect(func(v: float) -> void: _mudar(nome, func() -> void: def["cataclismo"][chave] = v))
	_props.add_child(s)


## Uma operação: o que faz, os valores dela e botões de ordem/apagar.
func _op_linha(i: int) -> void:
	var a: Dictionary = (_cat()["operacoes"] as Array)[i]
	var caixa := PanelContainer.new()
	var est := StyleBoxFlat.new()
	est.bg_color = Color(1, 1, 1, 0.04)
	est.set_content_margin_all(6)
	est.set_corner_radius_all(4)
	caixa.add_theme_stylebox_override("panel", est)
	_props.add_child(caixa)
	var v := VBoxContainer.new()
	caixa.add_child(v)
	var topo := HBoxContainer.new()
	v.add_child(topo)
	var t := Label.new()
	t.text = "%d. %s" % [i + 1, PoderGlobal.OPERACOES.get(str(a.get("tipo", "")), [str(a.get("tipo", ""))])[0]]
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	t.add_theme_color_override("font_color", Config.DOURADO)
	topo.add_child(t)
	for par: Array in [["▲", -1], ["▼", 1]]:
		var bm := Button.new()
		bm.text = str(par[0])
		bm.flat = true
		var passo: int = par[1]
		bm.pressed.connect(func() -> void:
			var j := i + passo
			var lista: Array = _cat()["operacoes"]
			if j < 0 or j >= lista.size():
				return
			_mudar("Mudar ordem", func() -> void:
				var tmp: Variant = lista[i]
				lista[i] = lista[j]
				lista[j] = tmp)
			_montar_props())
		topo.add_child(bm)
	var bx := Button.new()
	bx.text = "✕"
	bx.flat = true
	bx.pressed.connect(func() -> void:
		_mudar("Apagar operação", func() -> void: (def["cataclismo"]["operacoes"] as Array).remove_at(i))
		_montar_props())
	topo.add_child(bx)
	for k: String in a.keys():
		if k == "tipo":
			continue
		var linha := HBoxContainer.new()
		v.add_child(linha)
		var rk := Label.new()
		rk.text = k.replace("_", " ")
		rk.custom_minimum_size = Vector2(90, 0)
		linha.add_child(rk)
		var val: Variant = a[k]
		var por := func(novo: Variant) -> void:
			_mudar("Mudar " + k, func() -> void: (def["cataclismo"]["operacoes"] as Array)[i][k] = novo)
		if val is bool:
			var c := CheckBox.new()
			c.button_pressed = val
			c.toggled.connect(func(b: bool) -> void: por.call(b))
			linha.add_child(c)
		elif val is float or val is int:
			var s := SpinBox.new()
			s.min_value = -1000
			s.max_value = 100000
			s.step = 0.05 if absf(float(val)) < 10.0 else 1.0
			s.value = float(val)
			s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			s.value_changed.connect(func(n: float) -> void: por.call(n))
			linha.add_child(s)
		elif val is Dictionary:
			# multiplicadores: "vida_max=1.25, forca=1.15"
			var le2 := LineEdit.new()
			var partes: Array = []
			for kk: String in val:
				partes.append("%s=%s" % [kk, str(val[kk])])
			le2.text = ", ".join(partes)
			le2.tooltip_text = "atributo=multiplicador, separados por vírgula"
			le2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			var ler := func(txt: String) -> Dictionary:
				var dd := {}
				for pedaco: String in txt.split(",", false):
					var kv := pedaco.split("=")
					if kv.size() == 2 and kv[1].strip_edges().is_valid_float():
						dd[kv[0].strip_edges()] = float(kv[1].strip_edges())
				return dd
			le2.text_submitted.connect(func(txt: String) -> void: por.call(ler.call(txt)))
			le2.focus_exited.connect(func() -> void: por.call(ler.call(le2.text)))
			linha.add_child(le2)
		elif k == "alvos":
			var o := OptionButton.new()
			for al: String in PoderGlobal.ALVOS:
				o.add_item(al.replace("_", " "))
			o.selected = maxi(0, PoderGlobal.ALVOS.find(str(val)))
			o.item_selected.connect(func(n: int) -> void: por.call(PoderGlobal.ALVOS[n]))
			linha.add_child(o)
		else:
			var le := LineEdit.new()
			le.text = ", ".join(val) if val is Array else str(val)
			le.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			var era_lista := val is Array
			le.text_submitted.connect(func(txt: String) -> void:
				por.call(Array(txt.split(",", false)).map(func(x: String) -> String: return x.strip_edges()) if era_lista else txt))
			le.focus_exited.connect(func() -> void:
				var atual: String = ", ".join(val) if era_lista else str(val)
				if le.text != atual:
					por.call(Array(le.text.split(",", false)).map(func(x: String) -> String: return x.strip_edges()) if era_lista else le.text))
			linha.add_child(le)


## Prévia do alcance no mundo aberto (centro do mapa) antes de lançar.
func _texto_previa() -> String:
	var m := get_tree().get_first_node_in_group("mundo") as Mundo if is_inside_tree() else null
	var pg := PoderGlobal.new()
	pg.mundo = m
	var tam := float(Projeto.info.get("tamanho", 1024))
	var centro := Vector3(tam * 0.5, 0, tam * 0.5)
	if m:
		centro = Vector3(m.dados.tamanho * 0.5, 0, m.dados.tamanho * 0.5)
	var p := pg.prever(def, centro)
	pg.free()
	var esc := str(def.get("escala", "regiao"))
	var raio_txt := "o mundo todo" if float(p["raio"]) >= 9000.0 else "%d m" % int(p["raio"])
	var t := "Prévia (lançada no centro do mapa): alcance %s · %d regiões · %d pedaços de chão · espalha em ~%s s" % [raio_txt, (p["regioes"] as Array).size(), int(p["pedacos"]), str(p["segundos"])]
	if m:
		t += " · %d pessoas e %d construções no alcance" % [int(p["pessoas"]), int(p["construcoes"])]
	t += "\nEscala: %s." % Magias.NOMES_ESCALAS.get(esc, esc)
	if bool(p["permanente"]):
		t += "\nAtenção: o que ela muda fica para sempre."
	return t


func _props_peca(i: int) -> void:
	var p: Dictionary = def["pecas"][i]
	var pd := Magias.peca_def(str(p["tipo"]))
	_cabecalho("%s %s" % [pd.get("icone", ""), pd.get("nome", "")])
	var desc := _rotulo(str(pd.get("descricao", "")))
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD
	desc.add_theme_color_override("font_color", Color(0.65, 0.63, 0.58))
	for prm: Dictionary in pd.get("params", []):
		var id := str(prm["id"])
		if i == 0 and id == "quando":
			continue
		match str(prm["tipo"]):
			"numero":
				_campo_numero(str(prm["nome"]), id, float(prm.get("min", 0)), float(prm.get("max", 100)), float(prm.get("passo", 1)), i, str(prm.get("dica", "")))
			"escolha":
				var ops: Array = prm.get("opcoes", [])
				_campo_escolha(str(prm["nome"]), id, ops, ops.map(func(o: String) -> String: return _nome_opcao(o)), i, str(prm.get("dica", "")))
			"bool":
				_campo_bool(str(prm["nome"]), id, i)
			"cor":
				_campo_cor(str(prm["nome"]), id, i, str(prm.get("dica", "")))
			"som":
				var sids: Array = SONS_FASE.map(func(a: Array) -> String: return a[0])
				var snomes: Array = SONS_FASE.map(func(a: Array) -> String: return a[1])
				_campo_escolha(str(prm["nome"]), id, sids, snomes, i, str(prm.get("dica", "")))
				var ouvir := Button.new()
				ouvir.text = "▶ ouvir"
				ouvir.focus_mode = Control.FOCUS_NONE
				var pi := i
				ouvir.pressed.connect(func() -> void:
					var s := str(_alvo_dict(pi).get("som", ""))
					if s != "":
						Sons.tocar(s))
				_props.add_child(ouvir)
			"magia":
				var ids: Array = [""]
				var nomes: Array = ["nenhuma"]
				for dm: Dictionary in Registro.todos("magias"):
					if str(dm["id"]) != str(def.get("id", "")):
						ids.append(str(dm["id"]))
						nomes.append(str(dm.get("nome", dm["id"])))
				_campo_escolha(str(prm["nome"]), id, ids, nomes, i, str(prm.get("dica", "")))


func _nome_opcao(o: String) -> String:
	if o == "":
		return "nenhum"
	var est := Registro.obter("estados", o)
	if not est.is_empty():
		return str(est.get("nome", o))
	return {"depois": "depois da anterior", "junto": "junto com a anterior", "ao_acertar": "se a anterior acertar", "anterior": "onde a anterior parou",
		"mao": "mão", "olhos": "olhos", "peito": "peito", "chao": "chão", "ceu": "céu", "mira": "ponto da mira", "si": "o próprio corpo",
		"reto": "reto", "arco": "em arco", "perseguir": "persegue", "espiral": "espiral", "rasteiro": "rente ao chão",
		"inimigos": "inimigos", "aliados": "aliados", "todos": "todos", "cupula": "cúpula", "parede": "parede",
		"investida": "investida", "teleporte": "teleporte", "aliados_perto": "aliados perto", "alvo_mira": "quem está na mira"}.get(o, o.capitalize())


func _alvo_dict(i: int) -> Dictionary:
	return def if i < 0 else def["pecas"][i]


## A magia sem o campo "maos" (para mostrar o que a regra das peças daria).
func _atual_def_sem_maos() -> Dictionary:
	var d := def.duplicate()
	d.erase("maos")
	return d


func _campo_numero(nome: String, chave: String, mn: float, mx: float, passo: float, i := -1, dica := "") -> void:
	_rotulo(nome, dica)
	var s := SpinBox.new()
	s.min_value = mn
	s.max_value = mx
	s.step = passo
	s.allow_greater = false
	s.value = float(_alvo_dict(i).get(chave, mn))
	s.value_changed.connect(func(v: float) -> void:
		_mudar(nome, func() -> void: _alvo_dict(i)[chave] = int(v) if passo >= 1.0 and is_equal_approx(passo, roundf(passo)) and chave in ["quantidade", "saltos", "cargas"] else v)
		if i >= 0:
			_montar_corrente())
	_props.add_child(s)


func _campo_texto(nome: String, chave: String, longo: bool) -> void:
	_rotulo(nome)
	if longo:
		var t := TextEdit.new()
		t.text = str(def.get(chave, ""))
		t.custom_minimum_size = Vector2(0, 70)
		t.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
		t.focus_exited.connect(func() -> void:
			if t.text != str(def.get(chave, "")):
				_mudar(nome, func() -> void: def[chave] = t.text))
		_props.add_child(t)
	else:
		var l := LineEdit.new()
		l.text = str(def.get(chave, ""))
		l.text_submitted.connect(func(v: String) -> void: _mudar(nome, func() -> void: def[chave] = v))
		l.focus_exited.connect(func() -> void:
			if l.text != str(def.get(chave, "")):
				_mudar(nome, func() -> void: def[chave] = l.text)
				_titulo.text = l.text + "  •")
		_props.add_child(l)


func _campo_escolha(nome: String, chave: String, ids: Array, nomes: Array, i := -1, dica := "") -> void:
	_rotulo(nome, dica)
	var o := OptionButton.new()
	for k in ids.size():
		o.add_item(str(nomes[k]), k)
	var atual := str(_alvo_dict(i).get(chave, ""))
	var idx := ids.find(atual)
	o.selected = maxi(idx, 0)
	o.item_selected.connect(func(k: int) -> void:
		_mudar(nome, func() -> void: _alvo_dict(i)[chave] = ids[k])
		if i >= 0 or chave == "esfera":
			_montar_corrente())
	_props.add_child(o)


func _campo_bool(nome: String, chave: String, i := -1) -> void:
	var c := CheckBox.new()
	c.text = nome
	c.button_pressed = bool(_alvo_dict(i).get(chave, false))
	c.toggled.connect(func(v: bool) -> void: _mudar(nome, func() -> void: _alvo_dict(i)[chave] = v))
	_props.add_child(c)


func _campo_cor(nome: String, chave: String, i: int, dica: String) -> void:
	_rotulo(nome, dica)
	var h := HBoxContainer.new()
	_props.add_child(h)
	var o := OptionButton.new()
	for t: String in ["da esfera", "clara", "escura", "outra"]:
		o.add_item(t)
	var v := str(_alvo_dict(i).get(chave, "esfera"))
	o.selected = {"esfera": 0, "clara": 1, "escura": 2}.get(v, 3)
	h.add_child(o)
	var cp := ColorPickerButton.new()
	cp.custom_minimum_size = Vector2(60, 0)
	cp.color = Magias.cor(def, _alvo_dict(i), chave)
	cp.edit_alpha = false
	cp.disabled = o.selected != 3
	h.add_child(cp)
	o.item_selected.connect(func(k: int) -> void:
		var novo: String = ["esfera", "clara", "escura", cp.color.to_html(false)][k]
		cp.disabled = k != 3
		_mudar(nome, func() -> void: _alvo_dict(i)[chave] = novo)
		_montar_corrente())
	cp.color_changed.connect(func(c: Color) -> void:
		_mudar(nome, func() -> void: _alvo_dict(i)[chave] = c.to_html(false)))


# ---------------------------------------------------------------- testar

func _testar() -> void:
	var problemas := Magias.validar(def)
	if not problemas.is_empty():
		_balanco.text = "Não dá para testar: " + " ".join(problemas)
		return
	_balanco.text = "Testando…"
	_linha.marcar_parado(false)
	_previa.parar_corrida()
	Engine.time_scale = 0.3 if _lento.button_pressed else 1.0
	_previa.testar(def, _segurar.value)


func _ao_terminar_teste(inst: InstanciaMagia) -> void:
	var dur := maxf(inst.duracao_total, 0.01)
	var custo := float(def.get("custo", 0))
	_balanco.text = "Dano total %d · DPS %.1f · alvos %d · cura %d · durou %.1f s · custo %d · dano por energia %.1f" % [
		int(inst.dano_total), inst.dano_total / dur, inst.atingidos.size(), int(inst.cura_total), dur, int(custo),
		inst.dano_total / maxf(custo, 1.0)]


class CartaoPeca extends Control:
	signal escolher(i: int)
	signal mover(i: int, passo: int)
	signal apagar(i: int)
	var p: Dictionary
	var cor := Color.WHITE
	var indice := 0
	var selecionada := false

	func _init() -> void:
		custom_minimum_size = Vector2(104, 84)
		mouse_filter = Control.MOUSE_FILTER_STOP

	func _ready() -> void:
		for b: Array in [["◀", -1, Vector2(4, 58)], ["▶", 1, Vector2(30, 58)]]:
			var bt := Button.new()
			bt.text = b[0]
			bt.flat = true
			bt.focus_mode = Control.FOCUS_NONE
			bt.position = b[2]
			bt.size = Vector2(24, 22)
			bt.tooltip_text = "Mudar a ordem"
			var passo: int = b[1]
			bt.pressed.connect(func() -> void: mover.emit(indice, passo))
			add_child(bt)
		var x := Button.new()
		x.text = "✕"
		x.flat = true
		x.focus_mode = Control.FOCUS_NONE
		x.position = Vector2(76, 58)
		x.size = Vector2(24, 22)
		x.tooltip_text = "Tirar a peça"
		x.pressed.connect(func() -> void: apagar.emit(indice))
		add_child(x)

	func _gui_input(e: InputEvent) -> void:
		if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
			escolher.emit(indice)

	func _draw() -> void:
		var r := Rect2(Vector2.ZERO, size)
		var s := StyleBoxFlat.new()
		s.bg_color = cor.darkened(0.7) if not selecionada else cor.darkened(0.45)
		s.border_color = Color("e8c880") if selecionada else cor.darkened(0.1)
		s.set_border_width_all(2)
		s.set_corner_radius_all(6)
		draw_style_box(s, r)
		var pd := Magias.peca_def(str(p.get("tipo", "")))
		var f := Config.fonte_titulo
		draw_string(f, Vector2(8, 24), str(pd.get("icone", "")), HORIZONTAL_ALIGNMENT_LEFT, -1, 20, cor.lightened(0.5))
		draw_string(get_theme_default_font(), Vector2(30, 23), str(pd.get("nome", "")), HORIZONTAL_ALIGNMENT_LEFT, size.x - 34, 14, Color.WHITE)
		draw_string(get_theme_default_font(), Vector2(8, 46), "%d · %s" % [indice + 1, str(p.get("visual", ""))], HORIZONTAL_ALIGNMENT_LEFT, size.x - 12, 11, Color(0.8, 0.78, 0.72))
