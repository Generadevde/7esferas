class_name TelaCraft
extends TelaJogo
## Fabricar numa estação (forja, bancada, lareira): as receitas dela, o que
## falta, e Fazer (gasta os itens, passa o tempo do mundo e treina quem faz).
## Em cima, o que dá para consertar aqui (forja: metal; bancada: tecido e couro).

var jogador: Pessoa
var funcao := ""
var _lista: VBoxContainer
var _info: Label


func _init() -> void:
	super()
	titulo = "Fabricar"
	margem = Vector2(180, 70)


func montar() -> void:
	titulo = {"fabricar": "Forja", "trabalhar": "Bancada", "cozinhar": "Cozinha"}.get(funcao, "Fabricar")
	var v := VBoxContainer.new()
	v.set_anchors_preset(Control.PRESET_FULL_RECT)
	conteudo.add_child(v)
	_info = Label.new()
	_info.add_theme_color_override("font_color", Config.DOURADO)
	v.add_child(_info)
	var rol := ScrollContainer.new()
	rol.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(rol)
	_lista = VBoxContainer.new()
	_lista.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rol.add_child(_lista)
	_atualizar()


func _atualizar() -> void:
	for c: Node in _lista.get_children():
		c.queue_free()
	var gastos := Equipamento.gastos(jogador.ficha).filter(func(g: Dictionary) -> bool: return str((g["custo"] as Dictionary).get("estacao", "")) == funcao)
	if not gastos.is_empty():
		_lista.add_child(Config.titulo("Consertar", 16))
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
		_lista.add_child(HSeparator.new())
	for r: Dictionary in Registro.todos("receitas"):
		if str(r.get("estacao", "")) != funcao:
			continue
		var pode := Craft.pode(jogador.ficha, r)
		var hb := HBoxContainer.new()
		var t := RichTextLabel.new()
		t.bbcode_enabled = true
		t.fit_content = true
		t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var ent: Array = []
		for e: Dictionary in r.get("entradas", []):
			var tem := Inventario.quantos(jogador.ficha, str(e["id"]))
			ent.append("[color=%s]%s %d/%d[/color]" % ["#9ee07a" if tem >= int(e["qtd"]) else "#e08a7a", Inventario.item(str(e["id"])).get("nome", e["id"]), tem, int(e["qtd"])])
		var s: Dictionary = r.get("saida", {})
		t.text = "[b]%s[/b] → %d× %s  [color=#9a9488](%d min)[/color]\n%s" % [r.get("nome", ""), int(s.get("qtd", 1)), Inventario.item(str(s.get("id", ""))).get("nome", ""), int(r.get("minutos", 30)), ", ".join(ent)]
		hb.add_child(t)
		var b := Button.new()
		b.text = "Fazer"
		b.disabled = not pode
		var rr := r
		b.pressed.connect(func() -> void:
			_info.text = Craft.fazer(jogador, rr)
			_atualizar())
		hb.add_child(b)
		_lista.add_child(hb)
