extends Control
## Menu inicial: Continuar (o último jogo, com a pessoa e o dia), Novo jogo
## (mundo novo: nome, tamanho, semente e povoados; a pessoa é criada ao
## entrar), Carregar (os mundos salvos, com quem joga e o dia), Opções,
## Editores, Arena de testes, Atualizar (pelo GitHub), Créditos e Sair.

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
	titulo.position = Vector2(90, 70)
	titulo.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.6))
	titulo.add_theme_constant_override("outline_size", 8)
	add_child(titulo)
	var sub := Label.new()
	sub.text = "Magia, luta e sete reinos"
	sub.position = Vector2(96, 150)
	sub.add_theme_color_override("font_color", Config.DOURADO)
	sub.add_theme_font_size_override("font_size", 17)
	add_child(sub)
	_botoes = VBoxContainer.new()
	_botoes.position = Vector2(90, 205)
	_botoes.custom_minimum_size = Vector2(300, 0)
	_botoes.add_theme_constant_override("separation", 6)
	add_child(_botoes)
	var lista := Projeto.listar()
	var ultimo: Dictionary = lista[0] if not lista.is_empty() else {}
	for p: Dictionary in lista:
		if str(p.get("aberto_em", "")) > str(ultimo.get("aberto_em", "")):
			ultimo = p
	var res := resumo_save(str(ultimo.get("id", "")))
	if not ultimo.is_empty():
		var bc := _botao("Continuar", _continuar.bind(str(ultimo.get("id", Projeto.ID_PRINCIPAL))))
		bc.tooltip_text = str(res.get("texto", ""))
		var info := Label.new()
		info.text = "%s%s" % [str(ultimo.get("nome", "")), ("  ·  " + str(res["texto"])) if str(res.get("texto", "")) != "" else ""]
		info.add_theme_color_override("font_color", Color(0.62, 0.6, 0.54))
		info.add_theme_font_size_override("font_size", 13)
		_botoes.add_child(info)
	_botao("Novo jogo", _novo_mundo)
	_botao("Carregar", _abrir_mundo)
	_botao("Opções", func() -> void: add_child(TelaConfig.new()))
	_botao("Editores", func() -> void:
		TelaEditores.voltar_para_jogo = false
		get_tree().change_scene_to_file("res://editores/editor.tscn"))
	_botao("Arena de testes", func() -> void:
		Jogo.modo_inicial = "arena"
		get_tree().change_scene_to_file("res://interface/jogo.tscn"))
	_botao("Atualizar", _atualizar)
	_botao("Créditos", _creditos)
	_botao("Sair", func() -> void: get_tree().quit())
	var versao := Label.new()
	var va := Atualizador.versao_atual()
	versao.text = ("Versão %s (%s) · " % [va["curta"], va["data"]] if not va.is_empty() else "Versão 1.0 · ") + "Godot " + Engine.get_version_info()["string"]
	versao.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	versao.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	versao.grow_vertical = Control.GROW_DIRECTION_BEGIN
	versao.offset_right = -16
	versao.offset_bottom = -10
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
	b.custom_minimum_size = Vector2(320, 40)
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


## O que o save de um mundo diz: a pessoa, o nível e o dia.
static func resumo_save(id: String) -> Dictionary:
	if id == "":
		return {}
	var e: Variant = Projeto.ler_json(Projeto.PASTA.path_join(id).path_join("save/estado.json"), {})
	if not e is Dictionary or (e as Dictionary).is_empty():
		return {"texto": "ainda sem jogo salvo"}
	var j: Dictionary = (e as Dictionary).get("jogador", {})
	var rel: Dictionary = (e as Dictionary).get("relogio", {})
	var dia := int(float(rel.get("minutos", 0.0)) / 1440.0) + 1
	if j.is_empty() or str(j.get("estado", "")) == "morto":
		return {"texto": "dia %d · sem pessoa viva (cria outra ao entrar)" % dia, "dia": dia}
	return {"texto": "%s, nível %d · dia %d" % [str(j.get("nome", "?")), int(j.get("nivel", 1)), dia], "dia": dia, "nome": str(j.get("nome", ""))}


# ---------------------------------------------------------------- atualizar

var _thread: Thread


func _atualizar() -> void:
	var v := _janela_base("Atualizar o jogo", 560)
	var va := Atualizador.versao_atual()
	var info := Label.new()
	info.autowrap_mode = TextServer.AUTOWRAP_WORD
	info.text = ("Rodando a versão %s, de %s:\n%s" % [va["curta"], va["data"], va["mensagem"]]) if not va.is_empty() else "Esta cópia do jogo não veio do git, então não dá para atualizar por aqui."
	v.add_child(info)
	var estado := RichTextLabel.new()
	estado.bbcode_enabled = true
	estado.fit_content = true
	estado.custom_minimum_size = Vector2(0, 60)
	estado.text = "Procurando versão nova no GitHub…" if not va.is_empty() else ""
	v.add_child(estado)
	var h := HBoxContainer.new()
	v.add_child(h)
	var voltar := Button.new()
	voltar.text = "Voltar"
	voltar.pressed.connect(_fechar_janela)
	h.add_child(voltar)
	var baixar := Button.new()
	baixar.text = "Baixar e reiniciar"
	baixar.disabled = true
	baixar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(baixar)
	if va.is_empty():
		return
	_rodar_fora(Atualizador.procurar, func(r: Dictionary) -> void:
		if not is_instance_valid(estado):
			return
		if not bool(r.get("ok", false)):
			estado.text = "[color=#e08a7a]%s[/color]" % str(r.get("erro", ""))
		elif int(r["novas"]) == 0:
			estado.text = "[color=#9ee07a]Já está na versão mais nova.[/color]"
		else:
			estado.text = "[color=#f0dfb0]%d %s:[/color]\n%s" % [int(r["novas"]), "novidade" if int(r["novas"]) == 1 else "novidades", "\n".join(r["lista"])]
			baixar.disabled = false)
	baixar.pressed.connect(func() -> void:
		baixar.disabled = true
		estado.text = "Baixando…"
		_rodar_fora(Atualizador.baixar, func(r2: Dictionary) -> void:
			if not is_instance_valid(estado):
				return
			if bool(r2.get("ok", false)):
				estado.text = "[color=#9ee07a]Atualizado. Reiniciando…[/color]"
				await get_tree().create_timer(1.0).timeout
				Atualizador.reiniciar(get_tree())
			else:
				estado.text = "[color=#e08a7a]%s[/color]" % str(r2.get("erro", ""))))


## Roda uma função demorada (git) fora do jogo, sem travar a tela.
func _rodar_fora(f: Callable, depois: Callable) -> void:
	if _thread and _thread.is_started():
		_thread.wait_to_finish()
	_thread = Thread.new()
	_thread.start(func() -> void:
		var r: Dictionary = f.call()
		depois.call_deferred(r))


func _exit_tree() -> void:
	if _thread and _thread.is_started():
		_thread.wait_to_finish()


# ---------------------------------------------------------------- créditos

func _creditos() -> void:
	var v := _janela_base("Créditos", 620)
	var t := RichTextLabel.new()
	t.bbcode_enabled = true
	t.custom_minimum_size = Vector2(0, 420)
	var linhas: Array = ["[b]7 Esferas[/b]", "Criação, regras, poderes e mundo: João", "Programação: Claude (Anthropic)",
		"Modelos de pessoas e trajes: Quaternius (CC0)", "Motor: Godot Engine", "", "[b]Músicas[/b] (todas CC0, do OpenGameArt)"]
	var md := FileAccess.get_file_as_string("res://docs/MUSICAS.md")
	for l: String in md.split("\n"):
		if l.begins_with("## "):
			linhas.append("")
			linhas.append("[color=#e8c880]%s[/color]" % l.trim_prefix("## ").get_slice(" (", 0))
		elif l.begins_with("- **"):
			var titulo := l.trim_prefix("- **").get_slice("**", 0)
			var autor := l.get_slice(" — ", 1)
			linhas.append("%s — %s" % [titulo, autor])
	t.text = "\n".join(linhas)
	v.add_child(t)
	var ok := Button.new()
	ok.text = "Voltar"
	ok.pressed.connect(_fechar_janela)
	v.add_child(ok)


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
	var v := _janela_base("Novo jogo")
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
	var v := _janela_base("Carregar", 620)
	_lista_mundos = ItemList.new()
	_lista_mundos.custom_minimum_size = Vector2(0, 280)
	v.add_child(_lista_mundos)
	var mundos := Projeto.listar()
	for m: Dictionary in mundos:
		var km := float(m.get("tamanho", 0)) / 1000.0
		var rs := resumo_save(str(m["id"]))
		_lista_mundos.add_item("%s   ·   %.0f km   ·   %s" % [m.get("nome", "?"), km, str(rs.get("texto", ""))])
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
