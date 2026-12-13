class_name TelaEditores
extends Control
## Os editores do jogo, com as abas no topo (Mundo, Magias, Eventos, Pessoas,
## Itens, Natureza, Sistema). Cada editor tem um modo só, fácil de entender e completo.
## Editam o mundo aberto (o principal, se nenhum estiver aberto).

## Quando veio do jogo (F2), "Voltar" volta para o jogo.
static var voltar_para_jogo := false

const ABAS := [["mundo", "Mundo", 5], ["magias", "Magias", 0], ["eventos", "Eventos", 9], ["pessoas", "Pessoas", 7],
	["itens", "Itens", 8], ["natureza", "Natureza", 16], ["sistema", "Sistema", 10]]

var _conteudo: Control
var _botoes := {}


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	Mundo.dimensao = ""
	Sons.momento("")
	if not Projeto.aberto_algum():
		Projeto.garantir_principal()
		Projeto.abrir(Projeto.ID_PRINCIPAL)
	var fundo := ColorRect.new()
	fundo.color = Color("101217")
	fundo.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(fundo)
	var v := VBoxContainer.new()
	v.set_anchors_preset(Control.PRESET_FULL_RECT)
	v.offset_left = 10
	v.offset_right = -10
	v.offset_top = 8
	v.offset_bottom = -8
	add_child(v)
	var topo := HBoxContainer.new()
	topo.add_theme_constant_override("separation", 4)
	v.add_child(topo)
	var t := Config.titulo("7 Esferas · Editores", 20)
	topo.add_child(t)
	var vao := Control.new()
	vao.custom_minimum_size = Vector2(24, 0)
	topo.add_child(vao)
	for a: Array in ABAS:
		var b := Button.new()
		b.text = a[1]
		b.toggle_mode = true
		b.focus_mode = Control.FOCUS_NONE
		b.custom_minimum_size = Vector2(96, 34)
		b.pressed.connect(_abrir.bind(str(a[0])))
		topo.add_child(b)
		_botoes[a[0]] = b
	var vao2 := Control.new()
	vao2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	topo.add_child(vao2)
	var mundo := Label.new()
	mundo.text = "Mundo: " + str(Projeto.info.get("nome", ""))
	mundo.add_theme_color_override("font_color", Color(0.65, 0.62, 0.55))
	topo.add_child(mundo)
	var voltar := Button.new()
	voltar.text = "Voltar ao jogo" if voltar_para_jogo else "Voltar ao menu"
	voltar.pressed.connect(_voltar)
	topo.add_child(voltar)
	v.add_child(HSeparator.new())
	_conteudo = Control.new()
	_conteudo.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(_conteudo)
	_abrir("magias")


func _abrir(id: String) -> void:
	for k: String in _botoes:
		(_botoes[k] as Button).button_pressed = k == id
	for c: Node in _conteudo.get_children():
		c.queue_free()
	var ed: Control
	match id:
		"magias":
			ed = EditorMagias.new()
		"mundo":
			ed = EditorMundo.new()
		"pessoas":
			ed = EditorPessoas.new()
		"itens":
			ed = EditorItens.new()
		"eventos":
			ed = EditorEventos.new()
		"sistema":
			ed = EditorSistema.new()
		"natureza":
			ed = EditorNatureza.new()
		_:
			var etapa := 0
			for a: Array in ABAS:
				if a[0] == id:
					etapa = int(a[2])
			var l := Label.new()
			l.text = "Este editor chega na etapa %d do plano." % etapa
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			l.add_theme_color_override("font_color", Color(0.6, 0.58, 0.52))
			ed = l
	ed.set_anchors_preset(Control.PRESET_FULL_RECT)
	_conteudo.add_child(ed)


## Desfazer e refazer valem em todos os editores (o de mundo e o de magias
## também tratam as teclas deles antes, com a mesma ação).
func _unhandled_key_input(e: InputEvent) -> void:
	var k := e as InputEventKey
	if k == null or not k.pressed or k.echo or not k.ctrl_pressed:
		return
	if k.keycode == KEY_Z and not k.shift_pressed:
		Comandos.desfazer()
		get_viewport().set_input_as_handled()
	elif k.keycode == KEY_Y or (k.shift_pressed and k.keycode == KEY_Z):
		Comandos.refazer()
		get_viewport().set_input_as_handled()


func _voltar() -> void:
	Engine.time_scale = 1.0
	Comandos.limpar()
	if voltar_para_jogo:
		voltar_para_jogo = false
		Projeto.abrir(str(Projeto.info.get("id", Projeto.ID_PRINCIPAL)))
		get_tree().change_scene_to_file("res://interface/jogo.tscn")
	else:
		get_tree().change_scene_to_file("res://interface/menu_principal.tscn")
