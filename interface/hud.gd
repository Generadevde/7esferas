class_name Hud
extends Control
## HUD do jogo (como a imagem de referência do criador): retrato com nível e
## nome, barras de vida, energia e estamina em cima à esquerda; minimapa com o
## chão de verdade e o nome do lugar em cima à direita; barra de magias
## (1 2 3 4 Q E R) embaixo no meio; poções (Z X) embaixo à esquerda; mira no centro.

const SLOTS := ["magia_1", "magia_2", "magia_3", "magia_4", "magia_q", "magia_e", "magia_r"]
const COR_VIDA := Color("d8434a")
const COR_ENERGIA := Color("4a86e8")
const COR_ESTAMINA := Color("d9b43a")

var pessoa: Pessoa
var mundo: Mundo
var barras := {}
var textos := {}
var nome_lugar: Label
var hora: Label
var nivel: Label
var nome: Label
var retrato: Control
var slots: Array = []
var pocoes: Array = []
var mira: Control
var aviso: Label
var _mapa_vp: SubViewport
var _mapa_cam: Camera3D
var _mapa_tex: TextureRect
var _t_mapa := 0.0
var _t_aviso := 0.0


func _init() -> void:
	name = "HUD"
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _ready() -> void:
	_montar_status()
	_montar_mapa()
	_montar_barra_magias()
	_montar_pocoes()
	_montar_mira()
	aviso = Label.new()
	aviso.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	aviso.position.y = 120
	aviso.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	aviso.add_theme_font_override("font", Config.fonte_titulo)
	aviso.add_theme_font_size_override("font_size", 26)
	aviso.add_theme_color_override("font_color", Config.DOURADO.lightened(0.3))
	aviso.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	aviso.add_theme_constant_override("outline_size", 6)
	aviso.grow_horizontal = Control.GROW_DIRECTION_BOTH
	add_child(aviso)


func _painel(cor_borda := Config.DOURADO) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = Color(0.05, 0.055, 0.07, 0.72)
	s.border_color = cor_borda.darkened(0.25)
	s.set_border_width_all(1)
	s.set_corner_radius_all(6)
	return s


func _montar_status() -> void:
	var caixa := Control.new()
	caixa.position = Vector2(18, 16)
	caixa.size = Vector2(380, 110)
	caixa.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(caixa)
	retrato = Control.new()
	retrato.position = Vector2(0, 0)
	retrato.size = Vector2(92, 92)
	retrato.mouse_filter = Control.MOUSE_FILTER_IGNORE
	retrato.draw.connect(_desenhar_retrato)
	caixa.add_child(retrato)
	nome = Label.new()
	nome.position = Vector2(104, 0)
	nome.add_theme_font_override("font", Config.fonte_titulo)
	nome.add_theme_font_size_override("font_size", 19)
	nome.add_theme_color_override("font_color", Color("efe6cf"))
	nome.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.7))
	nome.add_theme_constant_override("outline_size", 4)
	caixa.add_child(nome)
	nivel = Label.new()
	nivel.position = Vector2(4, 70)
	nivel.size = Vector2(84, 24)
	nivel.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	nivel.add_theme_font_size_override("font_size", 13)
	nivel.add_theme_color_override("font_color", Color("1a1408"))
	var fundo_nivel := StyleBoxFlat.new()
	fundo_nivel.bg_color = Config.DOURADO
	fundo_nivel.set_corner_radius_all(9)
	fundo_nivel.content_margin_left = 6
	fundo_nivel.content_margin_right = 6
	nivel.add_theme_stylebox_override("normal", fundo_nivel)
	caixa.add_child(nivel)
	var y := 30
	for par: Array in [["vida", COR_VIDA, 250], ["energia", COR_ENERGIA, 230], ["estamina", COR_ESTAMINA, 200]]:
		var b := ProgressBar.new()
		b.position = Vector2(104, y)
		b.size = Vector2(par[2], 16 if par[0] == "vida" else 13)
		b.show_percentage = false
		var cheio := StyleBoxFlat.new()
		cheio.bg_color = par[1]
		cheio.set_corner_radius_all(3)
		cheio.border_color = (par[1] as Color).lightened(0.35)
		cheio.border_width_top = 1
		b.add_theme_stylebox_override("fill", cheio)
		var fundo := StyleBoxFlat.new()
		fundo.bg_color = Color(0, 0, 0, 0.6)
		fundo.border_color = Color(0, 0, 0, 0.9)
		fundo.set_border_width_all(1)
		fundo.set_corner_radius_all(3)
		b.add_theme_stylebox_override("background", fundo)
		b.mouse_filter = Control.MOUSE_FILTER_IGNORE
		caixa.add_child(b)
		barras[par[0]] = b
		var t := Label.new()
		t.position = Vector2(108, y - 2)
		t.add_theme_font_size_override("font_size", 11)
		t.add_theme_color_override("font_color", Color(1, 1, 1, 0.92))
		t.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
		t.add_theme_constant_override("outline_size", 3)
		caixa.add_child(t)
		textos[par[0]] = t
		y += 20 if par[0] == "vida" else 17


func _desenhar_retrato() -> void:
	var c := Vector2(46, 46)
	var esfera := str(pessoa.ficha.get("esfera", "")) if pessoa else ""
	var cor := Config.cor_esfera(esfera)
	retrato.draw_circle(c, 45, Color(0, 0, 0, 0.6))
	retrato.draw_circle(c, 40, Color("1c1f27"))
	retrato.draw_arc(c, 42, 0, TAU, 48, Config.DOURADO, 2.5, true)
	retrato.draw_arc(c, 38, 0, TAU, 48, cor, 2.0, true)
	if pessoa:
		var letra := str(pessoa.ficha.get("nome", "?")).substr(0, 1).to_upper()
		var f := Config.fonte_titulo
		var tam := 36
		var w := f.get_string_size(letra, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x
		retrato.draw_string(f, c + Vector2(-w * 0.5, 13), letra, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, Color("efe6cf"))


func _montar_mapa() -> void:
	var tam := 190
	var base := Control.new()
	base.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	base.position = Vector2(-tam - 22, 16)
	base.size = Vector2(tam, tam + 40)
	base.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(base)
	_mapa_vp = SubViewport.new()
	_mapa_vp.size = Vector2i(tam, tam)
	_mapa_vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	_mapa_vp.own_world_3d = false
	base.add_child(_mapa_vp)
	_mapa_cam = Camera3D.new()
	_mapa_cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	_mapa_cam.size = 140.0
	_mapa_cam.far = 800.0
	_mapa_cam.cull_mask = 0xFFFFF & ~Corpo.CAMADA_CABECA
	_mapa_vp.add_child(_mapa_cam)
	_mapa_tex = TextureRect.new()
	_mapa_tex.texture = _mapa_vp.get_texture()
	_mapa_tex.size = Vector2(tam, tam)
	_mapa_tex.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var mat := ShaderMaterial.new()
	var sh := Shader.new()
	sh.code = """shader_type canvas_item;
void fragment() {
	vec2 d = UV - vec2(0.5);
	float r = length(d);
	vec4 c = texture(TEXTURE, UV);
	c.rgb = mix(c.rgb, c.rgb * 0.75, smoothstep(0.3, 0.5, r));
	c.a *= 1.0 - smoothstep(0.485, 0.5, r);
	COLOR = c;
}"""
	mat.shader = sh
	_mapa_tex.material = mat
	base.add_child(_mapa_tex)
	var moldura := Control.new()
	moldura.size = Vector2(tam, tam)
	moldura.mouse_filter = Control.MOUSE_FILTER_IGNORE
	moldura.draw.connect(func() -> void:
		var c := Vector2(tam, tam) * 0.5
		moldura.draw_arc(c, tam * 0.5 - 1, 0, TAU, 64, Config.DOURADO, 2.5, true)
		moldura.draw_arc(c, tam * 0.5 - 5, 0, TAU, 64, Color(0, 0, 0, 0.5), 2.0, true)
		# pontos cardeais
		var f := Config.fonte_titulo
		moldura.draw_string(f, c + Vector2(-5, -tam * 0.5 + 18), "N", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Config.DOURADO.lightened(0.2))
		# a seta do jogador
		if pessoa:
			var ang := -pessoa.rotation.y
			var p1 := c + Vector2(0, -9).rotated(ang)
			var p2 := c + Vector2(-6, 7).rotated(ang)
			var p3 := c + Vector2(0, 3).rotated(ang)
			var p4 := c + Vector2(6, 7).rotated(ang)
			moldura.draw_colored_polygon(PackedVector2Array([p1, p2, p3, p4]), Color("fff4d6"))
			moldura.draw_polyline(PackedVector2Array([p1, p2, p3, p4, p1]), Color(0, 0, 0, 0.8), 1.2, true))
	base.add_child(moldura)
	nome_lugar = Label.new()
	nome_lugar.position = Vector2(-20, tam + 4)
	nome_lugar.size = Vector2(tam + 40, 20)
	nome_lugar.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	nome_lugar.add_theme_font_override("font", Config.fonte_titulo)
	nome_lugar.add_theme_font_size_override("font_size", 14)
	nome_lugar.add_theme_color_override("font_color", Color("efe6cf"))
	nome_lugar.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	nome_lugar.add_theme_constant_override("outline_size", 4)
	base.add_child(nome_lugar)
	hora = Label.new()
	hora.position = Vector2(-20, tam + 22)
	hora.size = Vector2(tam + 40, 18)
	hora.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hora.add_theme_font_size_override("font_size", 12)
	hora.add_theme_color_override("font_color", Color(0.85, 0.82, 0.74))
	hora.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	hora.add_theme_constant_override("outline_size", 3)
	base.add_child(hora)
	moldura.set_meta("redesenhar", true)
	set_meta("moldura", moldura)


func _montar_barra_magias() -> void:
	var n := SLOTS.size()
	var lado := 58
	var esp := 6
	var largura := n * lado + (n - 1) * esp + 24
	var fundo := Panel.new()
	fundo.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	fundo.size = Vector2(largura, lado + 22)
	fundo.position = Vector2(-largura * 0.5, -lado - 34)
	fundo.add_theme_stylebox_override("panel", _painel())
	fundo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(fundo)
	for i in n:
		var s := SlotHud.new()
		s.tecla = Config.nome_tecla(SLOTS[i])
		s.position = Vector2(12 + i * (lado + esp), 8)
		s.size = Vector2(lado, lado)
		fundo.add_child(s)
		slots.append(s)


func _montar_pocoes() -> void:
	var nomes := ["pocao_1", "pocao_2"]
	for i in 2:
		var s := SlotHud.new()
		s.redondo = true
		s.tecla = Config.nome_tecla(nomes[i])
		s.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
		s.position = Vector2(24 + i * 66, -88)
		s.size = Vector2(56, 56)
		s.cor = COR_VIDA if i == 0 else COR_ENERGIA
		add_child(s)
		pocoes.append(s)


func _montar_mira() -> void:
	mira = Control.new()
	mira.set_anchors_preset(Control.PRESET_CENTER)
	mira.size = Vector2(24, 24)
	mira.position = Vector2(-12, -12)
	mira.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mira.draw.connect(func() -> void:
		var c := Vector2(12, 12)
		mira.draw_circle(c, 2.2, Color(1, 1, 1, 0.9))
		mira.draw_arc(c, 8, 0.3, PI * 0.5 - 0.3, 8, Color(1, 1, 1, 0.55), 1.5, true)
		mira.draw_arc(c, 8, PI + 0.3, PI * 1.5 - 0.3, 8, Color(1, 1, 1, 0.55), 1.5, true))
	add_child(mira)


func avisar(texto: String, seg := 2.5) -> void:
	aviso.text = texto
	aviso.modulate.a = 1.0
	_t_aviso = seg


func _process(delta: float) -> void:
	if pessoa == null:
		return
	var a := pessoa.atributos
	_barra("vida", a.vida, a.valor("vida_max"))
	_barra("energia", a.energia, a.valor("energia_max"))
	_barra("estamina", a.estamina, a.valor("estamina_max"))
	nome.text = str(pessoa.ficha.get("nome", ""))
	nivel.text = "Nv. %d" % int(pessoa.ficha.get("nivel", 1))
	hora.text = "%s  ·  Dia %d" % [Relogio.texto_hora(), Relogio.dia()]
	if mundo:
		nome_lugar.text = mundo.nome_lugar(pessoa.global_position)
	_t_mapa -= delta
	if _t_mapa <= 0.0:
		_t_mapa = 0.12
		var p := pessoa.global_position
		_mapa_cam.global_transform = Transform3D(Basis.from_euler(Vector3(-PI * 0.5, 0, 0)), p + Vector3(0, 300, 0))
		_mapa_vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	(get_meta("moldura") as Control).queue_redraw()
	retrato.queue_redraw()
	if _t_aviso > 0.0:
		_t_aviso -= delta
		aviso.modulate.a = clampf(_t_aviso * 2.0, 0.0, 1.0)
	mira.visible = pessoa.viva()


func _barra(k: String, v: float, m: float) -> void:
	var b: ProgressBar = barras[k]
	b.max_value = maxf(m, 1.0)
	b.value = lerpf(b.value, v, 0.35)
	(textos[k] as Label).text = "%d / %d" % [int(ceilf(v)), int(m)]
