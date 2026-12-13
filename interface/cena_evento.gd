class_name CenaEvento
extends Control
## Cena de evento: a câmera vai para um ponto olhando para outro, com faixas
## pretas e um texto embaixo. O controle do jogador volta sempre no fim
## (também ao pular com Esc).

var jogo: Node
var dados: Dictionary
var _cam: Camera3D
var _t := 0.0
var _acabou := false


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	for cima: bool in [true, false]:
		var faixa := ColorRect.new()
		faixa.color = Color(0, 0, 0, 0.92)
		faixa.anchor_right = 1.0
		faixa.anchor_top = 0.0 if cima else 1.0
		faixa.anchor_bottom = 0.0 if cima else 1.0
		faixa.offset_top = 0.0 if cima else -84.0
		faixa.offset_bottom = 84.0 if cima else 0.0
		add_child(faixa)
	var l := Label.new()
	l.text = str(dados.get("texto", ""))
	l.anchor_left = 0.1
	l.anchor_right = 0.9
	l.anchor_top = 1.0
	l.anchor_bottom = 1.0
	l.offset_top = -70
	l.offset_bottom = -20
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_font_size_override("font_size", 22)
	l.add_theme_color_override("font_color", Color("f0dfb0"))
	add_child(l)
	var dica := Label.new()
	dica.text = "Esc pula"
	dica.anchor_left = 1.0
	dica.anchor_right = 1.0
	dica.offset_left = -120
	dica.offset_top = 30
	dica.add_theme_color_override("font_color", Color(1, 1, 1, 0.5))
	add_child(dica)
	var mundo: Node3D = jogo.get("mundo")
	_cam = Camera3D.new()
	_cam.fov = 55
	_cam.far = 1200
	mundo.add_child(_cam)
	_cam.look_at_from_position(dados["camera"], dados["alvo"])
	_cam.current = true
	var ctl: Node = (jogo.get("jogador") as Node).get_node_or_null("ControleJogador") if jogo.get("jogador") else null
	if ctl:
		ctl.process_mode = Node.PROCESS_MODE_DISABLED
	var j: Pessoa = jogo.get("jogador")
	if j:
		j.querer_dir = Vector3.ZERO
		j.querer_correr = false
	var hud: CanvasItem = jogo.get("hud")
	if hud:
		hud.visible = false


func _process(delta: float) -> void:
	_t += delta
	if _cam:
		# um movimento lento em volta do alvo
		var alvo: Vector3 = dados["alvo"]
		var base: Vector3 = dados["camera"]
		var giro := sin(_t * 0.25) * 0.08
		var rel := (base - alvo).rotated(Vector3.UP, giro)
		_cam.look_at_from_position(alvo + rel, alvo)
	if _t >= float(dados.get("segundos", 4.0)):
		terminar()


func _unhandled_input(e: InputEvent) -> void:
	if e.is_action_pressed("pausa"):
		get_viewport().set_input_as_handled()
		terminar()


func terminar() -> void:
	if _acabou:
		return
	_acabou = true
	var cam: CameraOmbro = jogo.get("camera")
	if cam and cam.camera:
		cam.camera.current = true
	if _cam:
		_cam.queue_free()
	var j: Node = jogo.get("jogador")
	var ctl: Node = j.get_node_or_null("ControleJogador") if j else null
	if ctl:
		ctl.process_mode = Node.PROCESS_MODE_INHERIT
	var hud: CanvasItem = jogo.get("hud")
	if hud:
		hud.visible = true
	queue_free()
