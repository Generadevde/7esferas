class_name TelaEscolha
extends TelaJogo
## Pergunta de um evento ao jogador (ação "Escolha do jogador"): a pergunta e
## um botão por opção. Fechar sem escolher segue a primeira opção.

var pedido: Dictionary
## Quando vem de fora de um evento (decidir sobre quem se rendeu): recebe o
## índice da opção. Fechar sem escolher não faz nada.
var ao_escolher: Callable
var _escolheu := false


func _init() -> void:
	super()
	margem = Vector2(360, 220)


func montar() -> void:
	var a: Dictionary = pedido.get("acao", {})
	titulo = str((pedido.get("evento", {}) as Dictionary).get("nome", "Escolha"))
	var v := VBoxContainer.new()
	v.set_anchors_preset(Control.PRESET_FULL_RECT)
	v.add_theme_constant_override("separation", 12)
	conteudo.add_child(v)
	var l := Label.new()
	l.text = str(a.get("pergunta", ""))
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_font_size_override("font_size", 18)
	v.add_child(l)
	var ops: Array = a.get("opcoes", [])
	for i in ops.size():
		var b := Button.new()
		b.text = str(ops[i])
		var idx := i
		b.pressed.connect(func() -> void:
			_escolheu = true
			fechar()
			if ao_escolher.is_valid():
				ao_escolher.call(idx)
			else:
				Eventos.escolheu(pedido, idx))
		v.add_child(b)


func fechar() -> void:
	var sem := not _escolheu and not _fechando
	super.fechar()
	if sem and not ao_escolher.is_valid():
		Eventos.escolheu(pedido, 0)
