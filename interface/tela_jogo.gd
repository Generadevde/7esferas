class_name TelaJogo
extends Control
## Base das telas que abrem por cima do jogo (mapa, diário, personagem):
## escurece o fundo, pausa o mundo, desenha a moldura dourada com título e
## fecha com Esc, com a própria tecla ou no X.

signal fechou

var titulo := ""
var acao_fechar := ""          # ação que também fecha (ex.: "mapa")
var margem := Vector2(60, 34)
var conteudo: Control
var _moldura: Control
var _fechando := false


func _init() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP


func _ready() -> void:
	var fundo := ColorRect.new()
	fundo.color = Color(0.01, 0.012, 0.02, 0.62)
	fundo.set_anchors_preset(Control.PRESET_FULL_RECT)
	fundo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(fundo)
	_moldura = Control.new()
	_moldura.set_anchors_preset(Control.PRESET_FULL_RECT)
	_moldura.offset_left = margem.x
	_moldura.offset_right = -margem.x
	_moldura.offset_top = margem.y
	_moldura.offset_bottom = -margem.y
	_moldura.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_moldura.draw.connect(_desenhar_moldura)
	add_child(_moldura)
	conteudo = Control.new()
	conteudo.set_anchors_preset(Control.PRESET_FULL_RECT)
	conteudo.offset_left = 26
	conteudo.offset_right = -26
	conteudo.offset_top = 64
	conteudo.offset_bottom = -22
	_moldura.add_child(conteudo)
	var x := Button.new()
	x.text = "✕"
	x.flat = true
	x.focus_mode = Control.FOCUS_NONE
	x.tooltip_text = "Fechar (Esc)"
	x.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	x.offset_left = -50
	x.offset_right = -14
	x.offset_top = 12
	x.offset_bottom = 48
	x.add_theme_font_size_override("font_size", 22)
	x.pressed.connect(fechar)
	_moldura.add_child(x)
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	Sons.tocar("abrir")
	modulate.a = 0.0
	create_tween().tween_property(self, "modulate:a", 1.0, 0.15)
	montar()


## As telas filhas montam o conteúdo aqui.
func montar() -> void:
	pass


func fechar() -> void:
	if _fechando:
		return
	_fechando = true
	Sons.tocar("fechar")
	get_tree().paused = false
	if not Fotografo.ativo:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	fechou.emit()
	queue_free()


func _unhandled_input(e: InputEvent) -> void:
	if e.is_action_pressed("pausa") or (acao_fechar != "" and e.is_action_pressed(acao_fechar)):
		get_viewport().set_input_as_handled()
		fechar()


func _desenhar_moldura() -> void:
	TemaRpg.moldura(_moldura, Rect2(Vector2.ZERO, _moldura.size), titulo)
