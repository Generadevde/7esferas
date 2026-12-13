class_name LinhaTempoMagia
extends Control
## Linha do tempo da magia no editor (PLANO_100, parte 16): uma faixa por
## peça, do momento em que começou ao momento em que acabou no último teste,
## e a agulha do tempo. Clique ou arraste na régua para ir àquele instante
## (a prévia roda de novo depressa até ali e para); "▶" continua, "⏸" para.
## As peças com som ao começar mostram um ♪ no começo da faixa.

signal ir_para(t: float)
signal pausar(parado: bool)

const ALTURA_LINHA := 18.0
const ESQ := 150.0

var def: Dictionary = {}
var linha: Dictionary = {}     # índice -> [início, fim] (fim < 0 = ainda rodando)
var total := 3.0
var agora := 0.0
var parado := false
var cor_esfera := Color("e8c880")
var _arrastando := false
var _botao: Button
var _rotulo: Label


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	_botao = Button.new()
	_botao.text = "⏸"
	_botao.focus_mode = Control.FOCUS_NONE
	_botao.tooltip_text = "Parar / continuar"
	_botao.position = Vector2(2, 0)
	_botao.size = Vector2(30, 22)
	_botao.pressed.connect(func() -> void:
		parado = not parado
		_botao.text = "▶" if parado else "⏸"
		pausar.emit(parado))
	add_child(_botao)
	_rotulo = Label.new()
	_rotulo.position = Vector2(38, 1)
	_rotulo.add_theme_font_size_override("font_size", 12)
	_rotulo.add_theme_color_override("font_color", Color(0.8, 0.78, 0.7))
	add_child(_rotulo)


func definir(d: Dictionary) -> void:
	def = d
	var esf := Registro.obter("esferas", str(d.get("esfera", "")))
	var ce := str(esf.get("cor", "e8c880"))
	cor_esfera = Color(ce) if Color.html_is_valid(ce) else Color("e8c880")
	var n := (d.get("pecas", []) as Array).size()
	custom_minimum_size = Vector2(0, 26.0 + n * ALTURA_LINHA)
	queue_redraw()


func atualizar(lt: Dictionary, t: float, dur_total: float) -> void:
	linha = lt
	agora = t
	total = maxf(maxf(dur_total, t), 0.5)
	_rotulo.text = "%.2f s de %.2f s  ·  clique na régua para ir ao instante" % [agora, total]
	queue_redraw()


func marcar_parado(v: bool) -> void:
	parado = v
	if _botao:
		_botao.text = "▶" if parado else "⏸"


func _x(t: float) -> float:
	return ESQ + (size.x - ESQ - 8.0) * clampf(t / maxf(total, 0.01), 0.0, 1.0)


func _t(x: float) -> float:
	return clampf((x - ESQ) / maxf(size.x - ESQ - 8.0, 1.0), 0.0, 1.0) * total


func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and (e as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		var b := e as InputEventMouseButton
		_arrastando = b.pressed and b.position.x >= ESQ - 4.0
		if not b.pressed and b.position.x >= ESQ - 4.0:
			ir_para.emit(_t(b.position.x))
		elif _arrastando:
			agora = _t(b.position.x)
			queue_redraw()
	elif e is InputEventMouseMotion and _arrastando:
		agora = _t((e as InputEventMouseMotion).position.x)
		_rotulo.text = "ir para %.2f s (solte para ver)" % agora
		queue_redraw()


func _draw() -> void:
	var fonte := get_theme_default_font()
	var y0 := 26.0
	draw_rect(Rect2(Vector2(ESQ, y0 - 4), Vector2(size.x - ESQ - 8, size.y - y0 + 4)), Color(0.1, 0.11, 0.13))
	# régua: um traço a cada 0,5 s
	var passo := 0.5 if total <= 6.0 else (1.0 if total <= 15.0 else 5.0)
	var t := 0.0
	while t <= total + 0.001:
		var x := _x(t)
		draw_line(Vector2(x, y0 - 4), Vector2(x, size.y), Color(1, 1, 1, 0.06))
		t += passo
	var pecas: Array = def.get("pecas", [])
	for i in pecas.size():
		var p: Dictionary = pecas[i]
		var pd := Magias.peca_def(str(p.get("tipo", "")))
		var y := y0 + i * ALTURA_LINHA
		var nome := "%d %s %s" % [i + 1, str(pd.get("icone", "")), str(pd.get("nome", p.get("tipo", "")))]
		draw_string(fonte, Vector2(4, y + 13), nome, HORIZONTAL_ALIGNMENT_LEFT, ESQ - 8, 12, Color(0.85, 0.83, 0.78))
		var cs := str(p.get("cor", ""))
		var cor := Color(cs) if Color.html_is_valid(cs) else cor_esfera
		if linha.has(i):
			var par: Array = linha[i]
			var a := _x(float(par[0]))
			var b := _x(float(par[1]) if float(par[1]) >= 0.0 else agora)
			draw_rect(Rect2(Vector2(a, y + 3), Vector2(maxf(b - a, 3.0), ALTURA_LINHA - 6)), cor.darkened(0.15))
			if str(p.get("som", "")) != "":
				draw_string(fonte, Vector2(a + 2, y + 13), "♪", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color.WHITE)
		else:
			draw_string(fonte, Vector2(ESQ + 4, y + 13), "não rodou neste teste", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(0.5, 0.5, 0.5))
	var xa := _x(agora)
	draw_line(Vector2(xa, y0 - 6), Vector2(xa, size.y), Color("ff6a5a"), 2.0)
