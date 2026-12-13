class_name TelaConstruir
extends TelaJogo
## Construir jogando (tecla N): as construções que dá para fazer, com o
## material de cada fase e o que você tem. Escolha uma e ponha no chão (a
## prévia fica verde onde dá); depois é só ir até a obra e trabalhar (F).

var jogador: Pessoa
var ao_escolher: Callable


func _init() -> void:
	super()
	titulo = "Construir"
	margem = Vector2(140, 60)


func montar() -> void:
	var rol := ScrollContainer.new()
	rol.set_anchors_preset(Control.PRESET_FULL_RECT)
	rol.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	conteudo.add_child(rol)
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation", 10)
	rol.add_child(v)
	var dica := Label.new()
	dica.text = "Escolha, ponha no chão (roda do mouse gira, clique põe, botão direito desiste) e trabalhe na obra com %s. Cada fase se paga quando começa." % Config.nome_tecla("interagir")
	dica.autowrap_mode = TextServer.AUTOWRAP_WORD
	dica.add_theme_color_override("font_color", Color(0.7, 0.68, 0.6))
	v.add_child(dica)
	for pref: Dictionary in Obra.prefabs():
		var fases := Obra.custo_fases(pref.get("pecas", []))
		var total := Obra.custo_total(pref.get("pecas", []))
		var tem_tudo := true
		for it: String in total:
			if Inventario.quantos(jogador.ficha, it) < int(total[it]):
				tem_tudo = false
		var linha := HBoxContainer.new()
		linha.add_theme_constant_override("separation", 12)
		v.add_child(linha)
		var info := Label.new()
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info.autowrap_mode = TextServer.AUTOWRAP_WORD
		var partes: Array = []
		for f in 3:
			partes.append("%s: %s" % [Obra.FASES[f], Obra.texto_custo(fases[f])])
		info.text = "%s  ·  %d peças\n%s" % [str(pref.get("nome", pref["id"])), (pref.get("pecas", []) as Array).size(), "   ".join(partes)]
		info.add_theme_color_override("font_color", Color("f0dfb0") if tem_tudo else Color(0.8, 0.78, 0.72))
		linha.add_child(info)
		var b := Button.new()
		b.text = "Pôr no chão" if tem_tudo else "Pôr (falta material)"
		b.tooltip_text = "Dá para começar sem tudo: cada fase pede o material dela quando começa."
		var pid := str(pref["id"])
		b.pressed.connect(func() -> void:
			fechar()
			if ao_escolher.is_valid():
				ao_escolher.call(pid))
		linha.add_child(b)
