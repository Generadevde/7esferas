class_name MenuPausa
extends Control
## Menu de pausa (Esc).

var jogo: Node


func _init() -> void:
	name = "Pausa"
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_preset(Control.PRESET_FULL_RECT)


func _ready() -> void:
	var fundo := ColorRect.new()
	fundo.color = Color(0.02, 0.02, 0.03, 0.62)
	fundo.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(fundo)
	var caixa := PanelContainer.new()
	caixa.set_anchors_preset(Control.PRESET_CENTER)
	caixa.custom_minimum_size = Vector2(340, 0)
	caixa.grow_horizontal = Control.GROW_DIRECTION_BOTH
	caixa.grow_vertical = Control.GROW_DIRECTION_BOTH
	add_child(caixa)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	caixa.add_child(v)
	var t := Config.titulo("Pausa", 28)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(t)
	var info := Label.new()
	info.text = "%s\n%s" % [Projeto.info.get("nome", ""), Relogio.texto_data()]
	info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	info.add_theme_color_override("font_color", Color(0.75, 0.72, 0.65))
	v.add_child(info)
	for par: Array in [["Continuar", _continuar], ["Salvar o jogo", _salvar], ["Configurações", _config], ["Sair para o menu", _sair]]:
		var b := Button.new()
		b.text = par[0]
		b.custom_minimum_size = Vector2(0, 40)
		b.pressed.connect(par[1])
		v.add_child(b)
	await get_tree().process_frame
	if is_inside_tree():
		(v.get_child(2) as Button).grab_focus()


func _continuar() -> void:
	Sons.tocar("fechar")
	jogo.call("alternar_pausa")


func _salvar() -> void:
	Sons.tocar("clique")
	Projeto.salvar_jogo()


func _config() -> void:
	Sons.tocar("abrir")
	var c := TelaConfig.new()
	add_child(c)


func _sair() -> void:
	jogo.call("sair_para_menu")
