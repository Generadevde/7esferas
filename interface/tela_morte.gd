class_name TelaMorte
extends Control
## Quando o jogador morre: a vida dele vai para a crônica, e aparece a escolha
## de criar outra pessoa ou escolher entre 5 pessoas do mesmo nível.
## O mundo continua: o corpo e o que ele fez ficam.

signal escolheu(ficha: Dictionary, perto: bool)

var morto: Dictionary = {}
var vida: Dictionary = {}
var candidatos: Array = []
var _caixa: VBoxContainer


func _init() -> void:
	name = "TelaMorte"
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_preset(Control.PRESET_FULL_RECT)


func _ready() -> void:
	var fundo := ColorRect.new()
	fundo.color = Color(0.03, 0.02, 0.02, 0.0)
	fundo.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(fundo)
	fundo.create_tween().tween_property(fundo, "color:a", 0.82, 1.6)
	var p := PanelContainer.new()
	p.set_anchors_preset(Control.PRESET_CENTER)
	p.custom_minimum_size = Vector2(720, 0)
	p.grow_horizontal = Control.GROW_DIRECTION_BOTH
	p.grow_vertical = Control.GROW_DIRECTION_BOTH
	add_child(p)
	_caixa = VBoxContainer.new()
	_caixa.add_theme_constant_override("separation", 12)
	p.add_child(_caixa)
	_inicio()


func _limpar() -> void:
	for c in _caixa.get_children():
		c.queue_free()


func _inicio() -> void:
	_limpar()
	var t := Config.titulo("%s morreu" % morto.get("nome", "Você"), 34, Color("d8a0a0"))
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_caixa.add_child(t)
	var esf := Registro.obter("esferas", str(morto.get("esfera", "")))
	var linhas := PackedStringArray()
	linhas.append("Nível %d · %s · %d anos" % [int(morto.get("nivel", 1)), esf.get("nome", "?"), int(morto.get("idade", 0))])
	var feitos: Array = vida.get("feitos", [])
	if not feitos.is_empty():
		linhas.append("")
		for f: String in feitos.slice(maxi(0, feitos.size() - 5)):
			linhas.append("· " + f)
	var leg: Array = vida.get("legado", [])
	if not leg.is_empty():
		linhas.append("")
		linhas.append("O que fica: " + ", ".join(leg.slice(0, 5)) + ".")
	linhas.append("")
	linhas.append("A história fica na crônica do mundo. A próxima pessoa pode ler.")
	var l := Label.new()
	l.text = "\n".join(linhas)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD
	l.add_theme_color_override("font_color", Color(0.85, 0.82, 0.76))
	_caixa.add_child(l)
	var h := HBoxContainer.new()
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	h.add_theme_constant_override("separation", 14)
	_caixa.add_child(h)
	var b1 := Button.new()
	b1.text = "Criar outra pessoa"
	b1.custom_minimum_size = Vector2(260, 46)
	b1.pressed.connect(_criar)
	h.add_child(b1)
	var b2 := Button.new()
	b2.text = "Escolher entre 5 do mesmo nível"
	b2.custom_minimum_size = Vector2(300, 46)
	b2.pressed.connect(_escolher)
	h.add_child(b2)


func _criar() -> void:
	Sons.tocar("abrir")
	var c := CriarPessoa.new()
	c.permitir_cancelar = true
	c.pronto.connect(func(f: Dictionary) -> void:
		escolheu.emit(f, false)
		queue_free())
	add_child(c)


func _escolher() -> void:
	Sons.tocar("abrir")
	_limpar()
	_caixa.add_child(Config.titulo("Escolha uma pessoa", 26))
	var sub := Label.new()
	sub.text = "Pessoas do mundo com o mesmo nível (%d). Você continua a vida de quem escolher." % int(morto.get("nivel", 1))
	sub.add_theme_color_override("font_color", Color(0.7, 0.68, 0.62))
	_caixa.add_child(sub)
	var g := HBoxContainer.new()
	g.add_theme_constant_override("separation", 8)
	_caixa.add_child(g)
	for f: Dictionary in candidatos:
		var b := Button.new()
		var esf := Registro.obter("esferas", str(f.get("esfera", "")))
		var cult := Registro.obter("culturas", str(f.get("cultura", "")))
		b.text = "%s\n%s\n%s\n%d anos\nNível %d" % [f.get("nome", "?"), esf.get("nome", ""), cult.get("nome", ""), int(f.get("idade", 0)), int(f.get("nivel", 1))]
		b.custom_minimum_size = Vector2(134, 150)
		var cor := Color(str(esf.get("cor", "888888")))
		var sb := StyleBoxFlat.new()
		sb.bg_color = cor.darkened(0.75)
		sb.border_color = cor
		sb.set_border_width_all(2)
		sb.set_corner_radius_all(6)
		b.add_theme_stylebox_override("normal", sb)
		var sb2 := sb.duplicate() as StyleBoxFlat
		sb2.bg_color = cor.darkened(0.55)
		b.add_theme_stylebox_override("hover", sb2)
		b.pressed.connect(func() -> void:
			escolheu.emit(f, true)
			queue_free())
		g.add_child(b)
	var voltar := Button.new()
	voltar.text = "Voltar"
	voltar.pressed.connect(_inicio)
	_caixa.add_child(voltar)
