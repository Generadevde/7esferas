class_name TelaCraft
extends TelaJogo
## Fabricar numa estação (forja, bancada, lareira), ITENS 06. Em cima: o fogo
## (forja e lareira gastam lenha), o que está sendo feito (barra; fechar a
## tela ou sair de perto cancela e devolve o material). Depois: consertar,
## as receitas que sabe (com o que falta), desmontar o que carrega,
## experimentar (juntar itens para descobrir receita) e, na bancada, encantar
## a arma ou a armadura vestida.

var jogador: Pessoa
var funcao := ""
var estacao: Node3D
var _lista: VBoxContainer
var _info: Label
var _barra: ProgressBar
var _juntando: Array = []


func _init() -> void:
	super()
	titulo = "Fabricar"
	margem = Vector2(180, 60)


func montar() -> void:
	titulo = {"fabricar": "Forja", "trabalhar": "Bancada", "cozinhar": "Cozinha"}.get(funcao, "Fabricar")
	var v := VBoxContainer.new()
	v.set_anchors_preset(Control.PRESET_FULL_RECT)
	conteudo.add_child(v)
	_info = Label.new()
	_info.add_theme_color_override("font_color", Config.DOURADO)
	_info.autowrap_mode = TextServer.AUTOWRAP_WORD
	v.add_child(_info)
	_barra = ProgressBar.new()
	_barra.max_value = 1.0
	_barra.visible = false
	v.add_child(_barra)
	var rol := ScrollContainer.new()
	rol.size_flags_vertical = Control.SIZE_EXPAND_FILL
	rol.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(rol)
	_lista = VBoxContainer.new()
	_lista.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rol.add_child(_lista)
	_atualizar()


## A tela pausa o mundo, então o tempo de fazer passa aqui.
func _process(dt: float) -> void:
	if jogador == null or not jogador.ficha.has("craft_atual"):
		if _barra:
			_barra.visible = false
		return
	var c: Dictionary = jogador.ficha["craft_atual"]
	_barra.visible = true
	_barra.value = float(c["t"]) / maxf(0.01, float(c["dur"]))
	var t := Craft.processar(jogador, dt)
	if t != "":
		_info.text = t
		_atualizar()


func fechar() -> void:
	# fechou no meio: devolve o material (nada se perde nem duplica)
	if jogador and jogador.ficha.has("craft_atual"):
		Craft.cancelar(jogador)
	super()


func _titulo(t: String) -> void:
	_lista.add_child(Config.titulo(t, 16))


func _atualizar() -> void:
	for c: Node in _lista.get_children():
		c.queue_free()
	var f := jogador.ficha
	# fogo
	if estacao != null and funcao in Craft.ESTACOES_FOGO:
		var h := HBoxContainer.new()
		var l := Label.new()
		var fogo := Craft.combustivel(estacao)
		l.text = "Fogo: %d%%%s" % [int(fogo), "  (apagado: ponha lenha)" if fogo <= 0.0 else ""]
		l.add_theme_color_override("font_color", Color(1.0, 0.6, 0.3) if fogo > 0.0 else Color(0.7, 0.7, 0.7))
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(l)
		var b := Button.new()
		b.text = "Pôr lenha (%d toras)" % Inventario.quantos(f, "tora")
		b.disabled = Inventario.quantos(f, "tora") <= 0
		b.pressed.connect(func() -> void:
			_info.text = Craft.por_lenha(jogador, estacao)
			_atualizar())
		h.add_child(b)
		_lista.add_child(h)
	_consertos()
	# receitas que sabe
	_titulo("Receitas")
	for r: Dictionary in Craft.da_estacao(f, funcao):
		_linha_receita(r)
	var nao_sabe := Registro.todos("receitas").filter(func(r: Dictionary) -> bool: return str(r.get("estacao", "")) == funcao and not Craft.conhece(f, r)).size()
	if nao_sabe > 0:
		var dica := Label.new()
		dica.text = "Há %d receita%s aqui que você ainda não sabe: livros, mestres, acontecimentos ou experimentando." % [nao_sabe, "" if nao_sabe == 1 else "s"]
		dica.add_theme_color_override("font_color", Color(0.6, 0.6, 0.6))
		dica.autowrap_mode = TextServer.AUTOWRAP_WORD
		_lista.add_child(dica)
	# desmontar
	var des := Craft.desmontaveis(f, funcao)
	if not des.is_empty():
		_titulo("Desmontar")
		for rd: Dictionary in des:
			_linha_receita(rd)
	_experimentar()
	if funcao == "trabalhar":
		_encantar()


func _linha_receita(r: Dictionary) -> void:
	var hb := HBoxContainer.new()
	var t := RichTextLabel.new()
	t.bbcode_enabled = true
	t.fit_content = true
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var ent: Array = []
	for e: Dictionary in r.get("entradas", []):
		var tem := Craft._quantos(jogador.ficha, e)
		var nome := str(Inventario.item(str(e["id"])).get("nome", e["id"])) if e.has("id") else EditorLoot._filtro_texto(e.get("de", {}))
		ent.append("[color=%s]%s %d/%d[/color]" % ["#9ee07a" if tem >= int(e.get("qtd", 1)) else "#e08a7a", nome, tem, int(e.get("qtd", 1))])
	var sai: Array = Craft.saidas(r).map(func(s: Dictionary) -> String: return "%d× %s%s" % [int(s.get("qtd", 1)), Inventario.item(str(s["id"])).get("nome", ""), (" (%d%%)" % int(float(s["chance"]) * 100.0)) if s.has("chance") else ""])
	var extra: Array = []
	if not (r.get("ferramentas", []) as Array).is_empty():
		extra.append("ferramenta: " + ", ".join((r["ferramentas"] as Array).map(func(x: Variant) -> String: return str(Inventario.item(str(x)).get("nome", x)))))
	if float(r.get("dificuldade", 0.0)) > 0.0:
		var ch := clampf(float(r["dificuldade"]) - Craft.pericia(jogador.ficha, funcao) * 0.04 - jogador.atributos.valor("percepcao") / 200.0, 0.0, 0.9)
		extra.append("chance de dar errado: %d%%" % int(ch * 100.0))
	t.text = "[b]%s[/b] → %s  [color=#9a9488](%d min)[/color]\n%s%s" % [r.get("nome", ""), ", ".join(sai), int(r.get("minutos", 30)), ", ".join(ent),
		("\n[color=#9a9488]%s[/color]" % " · ".join(extra)) if not extra.is_empty() else ""]
	hb.add_child(t)
	var b := Button.new()
	b.text = "Fazer"
	var motivo := Craft.falta(jogador.ficha, r)
	b.disabled = motivo != "" or jogador.ficha.has("craft_atual")
	b.tooltip_text = motivo
	var rr := r
	b.pressed.connect(func() -> void:
		var e2 := Craft.comecar(jogador, rr, estacao)
		_info.text = e2 if e2 != "" else "Fazendo %s…" % rr.get("nome", "")
		_atualizar())
	hb.add_child(b)
	_lista.add_child(hb)


func _consertos() -> void:
	var gastos := Equipamento.gastos(jogador.ficha).filter(func(g: Dictionary) -> bool: return str((g["custo"] as Dictionary).get("estacao", "")) == funcao)
	if gastos.is_empty():
		return
	_titulo("Consertar")
	for g: Dictionary in gastos:
		var cst: Dictionary = g["custo"]
		var hb0 := HBoxContainer.new()
		var t0 := RichTextLabel.new()
		t0.bbcode_enabled = true
		t0.fit_content = true
		t0.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var tem := Inventario.quantos(jogador.ficha, str(cst["item"]))
		t0.text = "[b]%s[/b] %s — %d%% gasto\n[color=%s]%s %d/%d[/color]" % [Inventario.item(str(g["id"])).get("nome", g["id"]),
			"(vestido)" if str(g["onde"]) == "equip" else "", int(roundf(float(cst["falta"]) * 100.0)),
			"#9ee07a" if tem >= int(cst["qtd"]) else "#e08a7a", Inventario.item(str(cst["item"])).get("nome", cst["item"]), tem, int(cst["qtd"])]
		hb0.add_child(t0)
		var b0 := Button.new()
		b0.text = "Consertar"
		b0.disabled = tem < int(cst["qtd"])
		var gg := g
		b0.pressed.connect(func() -> void:
			_info.text = Equipamento.consertar(jogador, gg, true)
			if not Relogio.pausado:
				Relogio.avancar(20.0)
			_atualizar())
		hb0.add_child(b0)
		_lista.add_child(hb0)


## Juntar itens para ver se dá alguma coisa (descobre receita).
func _experimentar() -> void:
	_titulo("Experimentar")
	var linha := HFlowContainer.new()
	var vistos := {}
	for e: Dictionary in Inventario.lista(jogador.ficha):
		var id := str(e["id"])
		if vistos.has(id) or Inventario.item(id).has("slot"):
			continue
		vistos[id] = true
		var b := Button.new()
		var n := _juntando.count(id)
		b.text = "%s%s" % [Inventario.item(id).get("nome", id), (" ×%d" % n) if n > 0 else ""]
		b.toggle_mode = true
		b.button_pressed = n > 0
		var iid := id
		b.pressed.connect(func() -> void:
			if _juntando.count(iid) < Inventario.quantos(jogador.ficha, iid) and _juntando.size() < 4:
				_juntando.append(iid)
			else:
				_juntando.erase(iid)
			_atualizar())
		linha.add_child(b)
	_lista.add_child(linha)
	var h := HBoxContainer.new()
	var tentar := Button.new()
	tentar.text = "Tentar (%d itens)" % _juntando.size()
	tentar.disabled = _juntando.is_empty()
	tentar.pressed.connect(func() -> void:
		_info.text = Craft.experimentar(jogador, funcao, _juntando)
		_juntando.clear()
		_atualizar())
	h.add_child(tentar)
	var limpar := Button.new()
	limpar.text = "Limpar"
	limpar.pressed.connect(func() -> void:
		_juntando.clear()
		_atualizar())
	h.add_child(limpar)
	_lista.add_child(h)


func _encantar() -> void:
	var eq: Dictionary = jogador.ficha.get("equip", {})
	if eq.is_empty():
		return
	_titulo("Encantar (o que está vestido)")
	for en: Dictionary in Registro.todos("encantos"):
		var em := str(en.get("em", "arma"))
		for slot: String in eq:
			if (em == "arma") != (slot == "arma") or slot == "sela":
				continue
			var atual := str((((jogador.ficha.get("equip_estado", {}) as Dictionary).get(slot, {})) as Dictionary).get("encanto", ""))
			var hb := HBoxContainer.new()
			var t := RichTextLabel.new()
			t.bbcode_enabled = true
			t.fit_content = true
			t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			var custo: Array = (en.get("custo", []) as Array).map(func(c: Dictionary) -> String:
				var tem := Inventario.quantos(jogador.ficha, str(c["id"]))
				return "[color=%s]%s %d/%d[/color]" % ["#9ee07a" if tem >= int(c.get("qtd", 1)) else "#e08a7a", Inventario.item(str(c["id"])).get("nome", c["id"]), tem, int(c.get("qtd", 1))])
			t.text = "[b][color=#%s]%s[/color][/b] em %s%s — %s\n%s" % [str(en.get("cor", "ffffff")), en.get("nome", ""), Inventario.item(str(eq[slot])).get("nome", ""),
				(" (troca %s)" % Registro.obter("encantos", atual).get("nome", atual)) if atual != "" else "", en.get("descricao", ""), ", ".join(custo)]
			hb.add_child(t)
			var b := Button.new()
			b.text = "Encantar"
			var s2 := slot
			var eid := str(en["id"])
			b.pressed.connect(func() -> void:
				_info.text = Craft.encantar(jogador, s2, eid)
				_atualizar())
			hb.add_child(b)
			_lista.add_child(hb)
			break
