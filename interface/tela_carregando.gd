class_name TelaCarregando
extends Control
## Tela de carregar do próprio jogo: as sete esferas girando, o nome, o que
## está sendo feito, a barra dourada e uma dica dos controles.

var texto := "Preparando o mundo…"
var progresso := 0.0
var _mostrado := 0.0
var _t := 0.0
var _dica := ""
var _saindo := false


func _init() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	z_index = 100


func _ready() -> void:
	var dicas := [
		"Segure %s para defender. Aperte na hora certa do golpe para aparar." % Config.nome_tecla("defender"),
		"%s esquiva. Esquivar e aparar deixam o outro aberto para o contra-ataque." % Config.nome_tecla("esquivar"),
		"Soco e chute em sequência viram combo. Cada golpe gasta estamina.",
		"%s abre o mapa do mundo. Ele só mostra o que você já explorou." % Config.nome_tecla("mapa"),
		"%s abre o diário: missões, crônica do mundo e vidas passadas." % Config.nome_tecla("diario"),
		"%s mostra a sua ficha: esfera, reino, idade e atributos." % Config.nome_tecla("personagem"),
		"Fique de olho nas coxinhas: com fome a vida para de voltar.",
		"%s troca entre primeira e terceira pessoa." % Config.nome_tecla("camera"),
		"Todas as teclas podem ser trocadas em Configurações.",
	]
	_dica = dicas[randi() % dicas.size()]


func definir(t: String, p: float) -> void:
	texto = t
	progresso = maxf(progresso, clampf(p, 0.0, 1.0))


## Some devagar e se apaga.
func terminar() -> void:
	if _saindo:
		return
	_saindo = true
	progresso = 1.0
	var tw := create_tween()
	tw.tween_interval(0.25)
	tw.tween_property(self, "modulate:a", 0.0, 0.45)
	tw.tween_callback(queue_free)


func _process(delta: float) -> void:
	_t += delta
	_mostrado = move_toward(_mostrado, progresso, delta * 1.2)
	queue_redraw()


func _draw() -> void:
	var s := size
	for i in 24:
		var y := s.y * i / 24.0
		draw_rect(Rect2(0, y, s.x, s.y / 24.0 + 1), Color("0b0d12").lerp(Color("1a1712"), float(i) / 24.0))
	var centro := Vector2(s.x * 0.5, s.y * 0.4)
	var raio := minf(s.x, s.y) * 0.17
	draw_arc(centro, raio, 0, TAU, 128, Config.DOURADO.darkened(0.45), 1.5, true)
	draw_arc(centro, raio * 0.6, 0, TAU, 96, Config.DOURADO.darkened(0.6), 1.0, true)
	var ids := Config.CORES_ESFERAS.keys()
	for i in ids.size():
		var ang := -PI * 0.5 + TAU * i / ids.size() + _t * 0.35
		var p := centro + Vector2(cos(ang), sin(ang)) * raio
		var cor: Color = Config.CORES_ESFERAS[ids[i]]
		var pulso := 0.5 + 0.5 * sin(_t * 2.2 + i * 0.9)
		for k in 5:
			draw_circle(p, 24.0 - k * 3.5 + pulso * 3.0, Color(cor, 0.05 + k * 0.014))
		draw_circle(p, 11, cor.darkened(0.2))
		draw_circle(p, 7.5, cor.lightened(0.2))
		draw_circle(p + Vector2(-2.5, -2.5), 2.5, Color(1, 1, 1, 0.7))
		draw_line(centro, p, Color(cor, 0.1), 1.0, true)
	for k in 7:
		draw_circle(centro, 20.0 - k * 2.5, Color(Config.DOURADO, 0.05 + k * 0.02))
	draw_circle(centro, 7, Config.DOURADO.lightened(0.2))
	var f := Config.fonte_titulo
	var tt := "7 Esferas"
	var w := f.get_string_size(tt, HORIZONTAL_ALIGNMENT_LEFT, -1, 54).x
	var yt := centro.y + raio + 82
	draw_string_outline(f, Vector2(s.x * 0.5 - w * 0.5, yt), tt, HORIZONTAL_ALIGNMENT_LEFT, -1, 54, 8, Color(0, 0, 0, 0.6))
	draw_string(f, Vector2(s.x * 0.5 - w * 0.5, yt), tt, HORIZONTAL_ALIGNMENT_LEFT, -1, 54, Color("efe2bf"))
	# barra
	var largura := 440.0
	var by := yt + 46
	var x0 := s.x * 0.5 - largura * 0.5
	draw_rect(Rect2(x0, by, largura, 6), Color(0, 0, 0, 0.6))
	draw_rect(Rect2(x0, by, largura * _mostrado, 6), Config.DOURADO)
	draw_rect(Rect2(x0, by, largura * _mostrado, 2), Color(1, 0.95, 0.8, 0.5))
	draw_rect(Rect2(x0 - 1, by - 1, largura + 2, 8), Color("8c6a2c"), false, 1.0)
	Hud.losango(self, Vector2(x0 - 6, by + 3), 6.0, Color("e2c27a"), Color("3a2a0c"))
	Hud.losango(self, Vector2(x0 + largura + 6, by + 3), 6.0, Color("e2c27a"), Color("3a2a0c"))
	var ft := get_theme_default_font()
	var tx := texto
	var wt := ft.get_string_size(tx, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x
	draw_string(ft, Vector2(s.x * 0.5 - wt * 0.5, by + 34), tx, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(0.85, 0.82, 0.74))
	# dica
	var wd := ft.get_string_size(_dica, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x
	draw_string(ft, Vector2(s.x * 0.5 - wd * 0.5, s.y - 46), _dica, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(0.7, 0.66, 0.58))
	var wd2 := f.get_string_size("Dica", HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x
	draw_string(f, Vector2(s.x * 0.5 - wd2 * 0.5, s.y - 70), "Dica", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Config.DOURADO)
