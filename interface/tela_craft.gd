class_name TelaCraft
extends TelaJogo
## Fabricar numa estação (forja, bancada, lareira): as receitas dela, o que
## falta, e Fazer (gasta os itens, passa o tempo do mundo e treina quem faz).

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
