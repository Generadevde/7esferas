class_name TelaInventario
extends TelaJogo
## Inventário (tecla B): os itens à esquerda, o que está vestido e o ouro à
## direita, e o item escolhido com Usar, Equipar e Largar.

var jogador: Pessoa
var _grade: GridContainer
var _equip: VBoxContainer
var _detalhe: RichTextLabel
var _acoes: HBoxContainer
var _sel := -1
var _topo: Label


func _init() -> void:
	super()
	titulo = "Inventário"
	acao_fechar = "inventario"
	margem = Vector2(90, 40)


func montar() -> void:
	var h := HBoxContainer.new()
	h.set_anchors_preset(Control.PRESET_FULL_RECT)
	h.add_theme_constant_override("separation", 18)
	conteudo.add_child(h)
	var esq := VBoxContainer.new()
	esq.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(esq)
	_topo = Label.new()
	_topo.add_theme_color_override("font_color", Config.DOURADO)
	esq.add_child(_topo)
	var rol := ScrollContainer.new()
	rol.size_flags_vertical = Control.SIZE_EXPAND_FILL
	esq.add_child(rol)
	_grade = GridContainer.new()
	_grade.columns = 6
	_grade.add_theme_constant_override("h_separation", 6)
	_grade.add_theme_constant_override("v_separation", 6)
	rol.add_child(_grade)
	var dir := VBoxContainer.new()
	dir.custom_minimum_size = Vector2(330, 0)
	h.add_child(dir)
	dir.add_child(Config.titulo("Vestido", 18))
	_equip = VBoxContainer.new()
	dir.add_child(_equip)
	dir.add_child(HSeparator.new())
	_detalhe = RichTextLabel.new()
	_detalhe.bbcode_enabled = true
	_detalhe.fit_content = true
	_detalhe.custom_minimum_size = Vector2(0, 140)
	dir.add_child(_detalhe)
	_acoes = HBoxContainer.new()
	dir.add_child(_acoes)
	_atualizar()


func _atualizar() -> void:
	for c: Node in _grade.get_children():
		c.queue_free()
	var f := jogador.ficha
	var l := Inventario.lista(f)
	_topo.text = "Ouro: %d   ·   %d / %d espaços" % [Inventario.ouro(f), l.size(), Inventario.capacidade(f)]
	for i in Inventario.capacidade(f):
		var b := Button.new()
		b.custom_minimum_size = Vector2(76, 76)
		b.toggle_mode = true
		b.button_pressed = i == _sel
		if i < l.size():
			var e: Dictionary = l[i]
			var d := Inventario.item(str(e["id"]))
			b.text = "%s\n×%d" % [_curto(str(d.get("nome", e["id"]))), int(e.get("qtd", 1))]
			b.add_theme_font_size_override("font_size", 11)
			b.add_theme_color_override("font_color", Color.html(str(d.get("cor", "cccccc"))).lightened(0.35))
			b.tooltip_text = str(d.get("nome", ""))
			var idx := i
			b.pressed.connect(func() -> void:
				_sel = idx
				_atualizar())
		else:
			b.disabled = true
		_grade.add_child(b)
	for c2: Node in _equip.get_children():
		c2.queue_free()
	var eq: Dictionary = f.get("equip", {})
	for slot: String in Inventario.SLOTS:
		var hb := HBoxContainer.new()
		var ln := Label.new()
		ln.text = str(Inventario.NOMES_SLOT[slot])
		ln.custom_minimum_size = Vector2(110, 0)
		ln.add_theme_color_override("font_color", Color(0.7, 0.68, 0.62))
		hb.add_child(ln)
		var li := Label.new()
		li.text = str(Inventario.item(str(eq.get(slot, ""))).get("nome", "—")) if eq.has(slot) else "—"
		li.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		hb.add_child(li)
		if eq.has(slot):
			var tb := Button.new()
			tb.text = "Tirar"
			var s := slot
			tb.pressed.connect(func() -> void:
				Inventario.desequipar(jogador, s)
				_atualizar())
			hb.add_child(tb)
		_equip.add_child(hb)
	_mostrar()


func _curto(n: String) -> String:
	return n if n.length() <= 14 else n.substr(0, 13) + "…"


func _mostrar() -> void:
	for c: Node in _acoes.get_children():
		c.queue_free()
	var l := Inventario.lista(jogador.ficha)
	if _sel < 0 or _sel >= l.size():
		_detalhe.text = "[color=#9a9488]Escolha um item.[/color]"
		return
	var e: Dictionary = l[_sel]
	var d := Inventario.item(str(e["id"]))
	var linhas: Array = ["[b][color=#f0dfb0]%s[/color][/b]  [color=#9a9488](%s%s)[/color]" % [d.get("nome", ""), d.get("tipo", ""), (", " + str(d["raridade"])) if d.has("raridade") else ""]]
	if str(d.get("descricao", "")) != "":
		linhas.append(str(d["descricao"]))
	if d.has("ataque"):
		var at: Dictionary = d["ataque"]
		linhas.append("Golpe: dano %d, alcance %.1f m, %s" % [int(at.get("dano", 0)), float(at.get("alcance", 1.0)), at.get("tipo", "")])
	for k: String in (d.get("atributos", {}) as Dictionary):
		linhas.append("+%s %s" % [str(d["atributos"][k]), Atributos.NOMES.get(k, k)])
	if d.has("poder"):
		linhas.append("Poder: %s (recarga %d s)" % [Registro.obter("magias", str(d["poder"].get("magia", ""))).get("nome", "?"), int(d["poder"].get("recarga", 0))])
	if d.has("consumivel"):
		linhas.append("Ao usar: " + ", ".join((d["consumivel"] as Dictionary).keys().map(func(k: String) -> String: return "%s %s" % [k, str(d["consumivel"][k])])))
	linhas.append("[color=#9a9488]Vale %d de ouro · pesa %.1f[/color]" % [int(d.get("valor", 0)), float(d.get("peso", 0))])
	_detalhe.text = "\n".join(linhas)
	var id := str(e["id"])
	if d.has("slot"):
		_botao("Equipar", func() -> void:
			var erro := Inventario.equipar(jogador, id)
			if erro != "":
				_detalhe.text += "\n[color=#e08a7a]%s[/color]" % erro
			_sel = -1
			_atualizar())
	if d.has("consumivel") or d.has("ensina"):
		_botao("Usar", func() -> void:
			var t := Inventario.usar(jogador, id)
			_atualizar()
			_detalhe.text += "\n[color=#9ee07a]%s[/color]" % t)
	_botao("Largar", func() -> void:
		var q := int(e.get("qtd", 1))
		Inventario.tirar(jogador.ficha, id, q)
		ItemNoChao.criar(jogador.global_position + jogador.frente() * 0.8, {"itens": [{"id": id, "qtd": q}], "ouro": 0}, jogador.mundo)
		_sel = -1
		_atualizar())


func _botao(t: String, f: Callable) -> void:
	var b := Button.new()
	b.text = t
	b.pressed.connect(f)
	_acoes.add_child(b)
