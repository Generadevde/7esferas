class_name BotaoLosango
extends Control
## Botão de atalho do HUD: losango dourado com ícone e a tecla embaixo
## (ou redondo, para o emblema da esfera). Clicar faz o mesmo que apertar a tecla.

var icone: Texture2D
var acao := ""
var tecla := ""
var redondo := false
var desligado := false
var _sobre := false
var _brilho := 0.0


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_entered.connect(func() -> void: _sobre = true)
	mouse_exited.connect(func() -> void: _sobre = false)


func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
		accept_event()
		apertar()


## Manda a ação como se a tecla fosse apertada (o jogo escuta num lugar só).
func apertar() -> void:
	_brilho = 1.0
	Sons.tocar("clique")
	if acao == "":
		return
	var ev := InputEventAction.new()
	ev.action = acao
	ev.pressed = true
	Input.parse_input_event(ev)
	var solta := InputEventAction.new()
	solta.action = acao
	solta.pressed = false
	Input.parse_input_event.call_deferred(solta)


func _process(delta: float) -> void:
	_brilho = maxf(0.0, _brilho - delta * 3.0)
	queue_redraw()


func _draw() -> void:
	var lado := minf(size.x, size.y - 14.0)
	var c := Vector2(size.x * 0.5, lado * 0.5)
	var r := lado * 0.5
	var ouro := Color("d8b36a")
	var escuro := Color("3a2a0c")
	var luz := 0.25 if _sobre else 0.0
	luz += _brilho * 0.5
	if redondo:
		draw_circle(c, r, Color(0, 0, 0, 0.55))
		for i in 12:
			var a := i * TAU / 12.0
			Hud.losango(self, c + Vector2(cos(a), sin(a)) * (r - 3), 4.5 if i % 3 == 0 else 3.0, ouro, escuro)
		draw_circle(c, r - 7, Color("6e5220"))
		draw_arc(c, r - 7, 0, TAU, 48, Color("e8c880"), 2.0, true)
		draw_circle(c, r - 11, Color(0.07, 0.07, 0.09, 0.95).lightened(luz * 0.3))
		if icone:
			var s := (r - 14) * 1.6
			draw_texture_rect(icone, Rect2(c - Vector2(s, s) * 0.5, Vector2(s, s)), false, Color(1, 1, 1, 0.5 if desligado else 1.0))
	else:
		var pts := PackedVector2Array([c + Vector2(0, -r), c + Vector2(r, 0), c + Vector2(0, r), c + Vector2(-r, 0)])
		draw_colored_polygon(pts, Color("8c6a2c"))
		var dentro := PackedVector2Array()
		for p: Vector2 in pts:
			dentro.append(c + (p - c) * 0.86)
		draw_colored_polygon(dentro, Color(0.07, 0.07, 0.09, 0.92).lightened(luz * 0.3))
		var b := dentro.duplicate()
		b.append(b[0])
		draw_polyline(b, Color("e8c880"), 1.5, true)
		var fora := pts.duplicate()
		fora.append(fora[0])
		draw_polyline(fora, escuro, 1.5, true)
		if icone:
			var s := r * 0.95
			draw_texture_rect(icone, Rect2(c - Vector2(s, s) * 0.5, Vector2(s, s)), false, Color(1, 1, 1, 0.35 if desligado else 1.0))
	if tecla != "":
		var f := get_theme_default_font()
		var tam := 12
		var w := f.get_string_size(tecla, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x
		var caixa := Rect2(size.x * 0.5 - w * 0.5 - 6, c.y + r - 4, w + 12, 17)
		var s2 := StyleBoxFlat.new()
		s2.bg_color = Color(0.03, 0.03, 0.04, 0.95)
		s2.border_color = ouro
		s2.set_border_width_all(1)
		s2.set_corner_radius_all(3)
		draw_style_box(s2, caixa)
		draw_string(f, Vector2(caixa.position.x + 6, caixa.position.y + 13), tecla, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, Color("efe6cf") if not desligado else Color(0.6, 0.6, 0.6))
