class_name Hud
extends Control
## HUD do jogo, seguindo a referência do criador:
## em cima à esquerda, retrato com moldura, nível e brasão da esfera, nome,
## barras de vida e energia (refinadas) e estamina (menor), fome em coxinhas,
## e os objetivos; em cima no meio, a bússola; em cima à direita, o dia, a
## estação e a hora com sol ou lua, e o minimapa redondo (M abre o mapa);
## embaixo, a barra de armas e magias (1 a 0, a rodinha passa), os atalhos
## (I B K M) e o emblema da esfera (T).

const COR_VIDA := Color("d8434a")
const COR_ENERGIA := Color("3f86e8")
const COR_ESTAMINA := Color("e0b43a")
const ICONES := "res://assets/interface/"

var pessoa: Pessoa:
	set(v):
		pessoa = v
		_retrato_sujo = true
var mundo: Mundo
var camera: CameraOmbro
var slots: Array = []
var pocoes: Array = []
var aviso: Label
var _tex := {}
var _t_aviso := 0.0
var _valores := {"vida": 1.0, "energia": 1.0, "estamina": 1.0}
var _atraso := {"vida": 1.0, "energia": 1.0, "estamina": 1.0}
# retrato
var _ret_vp: SubViewport
var _ret_corpo: Corpo
var _retrato_sujo := true
# minimapa
var _mapa_vp: SubViewport
var _mapa_cam: Camera3D
var _t_mapa := 0.0
var zoom_mapa := 140.0
# camadas de desenho
var _topo: Control
var _sobre: Control
var _botoes_atalho: Array = []
var _fome_antes := 100.0


func _init() -> void:
	name = "HUD"
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func tex(nome: String) -> Texture2D:
	if not _tex.has(nome):
		var arq := ICONES + nome + ".png"
		_tex[nome] = load(arq) if ResourceLoader.exists(arq) else null
	return _tex[nome]


func _ready() -> void:
	# trocou o tema nas Opções: tudo do HUD se desenha de novo
	Config.mudou.connect(_redesenhar_tudo)
	_sobre = _camada()
	_sobre.draw.connect(_desenhar_sobre)
	_montar_retrato()
	_montar_mapa()
	_topo = _camada()
	_topo.draw.connect(_desenhar_topo)
	_montar_botoes_mapa()
	_montar_barra_magias()
	_montar_atalhos()
	Barramento.ouvir("magia_negada", _ao_negar)
	Barramento.ouvir("magia_lancada", _ao_lancar)
	aviso = Label.new()
	aviso.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	aviso.position.y = 150
	aviso.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	aviso.add_theme_font_override("font", Config.fonte_titulo)
	aviso.add_theme_font_size_override("font_size", 28)
	aviso.add_theme_color_override("font_color", Color("f3e2b8"))
	aviso.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	aviso.add_theme_constant_override("outline_size", 7)
	aviso.grow_horizontal = Control.GROW_DIRECTION_BOTH
	add_child(aviso)


func _camada() -> Control:
	var c := Control.new()
	c.set_anchors_preset(Control.PRESET_FULL_RECT)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(c)
	return c


# ---------------------------------------------------------------- retrato 3D

func _montar_retrato() -> void:
	_ret_vp = SubViewport.new()
	_ret_vp.size = Vector2i(160, 160)
	_ret_vp.own_world_3d = true
	_ret_vp.transparent_bg = true
	_ret_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(_ret_vp)
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0, 0, 0, 0)
	e.ambient_light_color = Color("a89880")
	e.ambient_light_energy = 0.8
	env.environment = e
	_ret_vp.add_child(env)
	var luz := DirectionalLight3D.new()
	luz.light_color = Color("ffe3bd")
	luz.rotation_degrees = Vector3(-25, 30, 0)
	_ret_vp.add_child(luz)
	var cam := Camera3D.new()
	cam.name = "Cam"
	cam.fov = 22
	_ret_vp.add_child(cam)


func _atualizar_retrato() -> void:
	_retrato_sujo = false
	if pessoa == null or _ret_vp == null:
		return
	if _ret_corpo:
		_ret_corpo.queue_free()
	_ret_corpo = Corpo.criar(pessoa.ficha.get("aparencia", {}))
	_ret_vp.add_child(_ret_corpo)
	_ret_corpo.rotation.y = 0.35
	_ret_corpo.tocar("parado", 0.0)
	var esc := pessoa.escala()
	_ret_corpo.scale = Vector3.ONE * esc
	var cam := _ret_vp.get_node("Cam") as Camera3D
	var h := 1.6 * esc
	cam.look_at_from_position(Vector3(0.05, h + 0.02, 1.15 * maxf(esc, 0.7)), Vector3(0, h - 0.04, 0))
	_ret_vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	get_tree().create_timer(0.3).timeout.connect(func() -> void: _ret_vp.render_target_update_mode = SubViewport.UPDATE_ONCE)


# ---------------------------------------------------------------- minimapa

func _montar_mapa() -> void:
	_mapa_vp = SubViewport.new()
	_mapa_vp.size = Vector2i(200, 200)
	_mapa_vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	add_child(_mapa_vp)
	_mapa_cam = Camera3D.new()
	_mapa_cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	_mapa_cam.size = zoom_mapa
	_mapa_cam.far = 800.0
	_mapa_cam.cull_mask = 0xFFFFF & ~Corpo.CAMADA_CABECA
	_mapa_vp.add_child(_mapa_cam)
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color("2a3a2a")
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color("d8d2c0")
	e.ambient_light_energy = 0.3
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	e.adjustment_enabled = true
	e.adjustment_saturation = 0.72
	e.adjustment_brightness = 0.92
	_mapa_cam.environment = e


## Botões do minimapa (+, −, M): ficam por cima do desenho.
func _montar_botoes_mapa() -> void:
	for i in 2:
		var b := Button.new()
		b.text = "+" if i == 0 else "−"
		b.flat = true
		b.focus_mode = Control.FOCUS_NONE
		b.tooltip_text = "Aproximar" if i == 0 else "Afastar"
		b.add_theme_font_size_override("font_size", 18)
		ancorar(b, Vector2(1, 0), Vector2(-250, 124 + i * 34), Vector2(28, 28))
		b.pressed.connect(func() -> void: zoom_minimapa(0.7 if i == 0 else 1.4))
		add_child(b)
	var bm := Button.new()
	bm.flat = true
	bm.focus_mode = Control.FOCUS_NONE
	bm.tooltip_text = "Mapa do mundo"
	ancorar(bm, Vector2(1, 0), Vector2(-206, 190), Vector2(32, 32))
	bm.pressed.connect(func() -> void:
		var ev := InputEventAction.new()
		ev.action = "mapa"
		ev.pressed = true
		Input.parse_input_event(ev))
	add_child(bm)


func zoom_minimapa(fator: float) -> void:
	zoom_mapa = clampf(zoom_mapa * fator, 50.0, 600.0)


## Prende um controle num canto/meio da tela (âncora 0..1) com posição e tamanho a partir dele.
static func ancorar(c: Control, ancora: Vector2, pos: Vector2, tam: Vector2) -> void:
	c.anchor_left = ancora.x
	c.anchor_right = ancora.x
	c.anchor_top = ancora.y
	c.anchor_bottom = ancora.y
	c.offset_left = pos.x
	c.offset_top = pos.y
	c.offset_right = pos.x + tam.x
	c.offset_bottom = pos.y + tam.y


# ---------------------------------------------------------------- barra de magias

func _montar_barra_magias() -> void:
	var n := BarraRapida.TAM
	var lado := 54
	var esp := 6
	var largura := n * lado + (n - 1) * esp + 28
	var base := Control.new()
	ancorar(base, Vector2(0.5, 1), Vector2(-largura * 0.5, -lado - 40), Vector2(largura, lado + 26))
	base.mouse_filter = Control.MOUSE_FILTER_IGNORE
	base.draw.connect(func() -> void: _moldura_ornada(base, Rect2(Vector2.ZERO, base.size)))
	add_child(base)
	for i in n:
		var s := SlotHud.new()
		s.tecla = Config.nome_tecla("barra_%d" % (i + 1))
		s.tecla_no_canto = true
		s.position = Vector2(14 + i * (lado + esp), 13)
		s.size = Vector2(lado, lado)
		base.add_child(s)
		slots.append(s)
	for i in 2:
		var s2 := SlotHud.new()
		s2.redondo = true
		s2.tecla = Config.nome_tecla(["pocao_1", "pocao_2"][i])
		s2.cor = COR_VIDA if i == 0 else COR_ENERGIA
		ancorar(s2, Vector2(0.5, 1), Vector2(largura * 0.5 + 18 + i * 60, -lado - 28), Vector2(50, 50))
		add_child(s2)
		pocoes.append(s2)


## Moldura dourada com cantos (barra de magias, painéis).
func _moldura_ornada(c: Control, r: Rect2) -> void:
	TemaRpg.moldura_hud(c, r)


static func losango(c: CanvasItem, p: Vector2, t: float, cor: Color, borda: Color) -> void:
	var pts := PackedVector2Array([p + Vector2(0, -t), p + Vector2(t, 0), p + Vector2(0, t), p + Vector2(-t, 0)])
	c.draw_colored_polygon(pts, cor)
	pts.append(pts[0])
	c.draw_polyline(pts, borda, 1.5, true)


# ---------------------------------------------------------------- atalhos

func _montar_atalhos() -> void:
	var itens := [["capacete", "personagem", "Personagem"], ["bolsa", "inventario", "Inventário"],
		["livro", "grimorio", "Magias"], ["mapa", "mapa", "Mapa do mundo"]]
	for i in itens.size():
		var it: Array = itens[i]
		var b := BotaoLosango.new()
		b.icone = tex(it[0])
		b.acao = it[1]
		b.tecla = Config.nome_tecla(it[1])
		b.tooltip_text = it[2]
		ancorar(b, Vector2(0, 1), Vector2(26 + i * 70, -98), Vector2(62, 76))
		add_child(b)
		_botoes_atalho.append(b)
	var em := BotaoLosango.new()
	em.redondo = true
	em.acao = "meditar"
	em.tecla = Config.nome_tecla("meditar")
	em.tooltip_text = "Meditar"
	ancorar(em, Vector2(1, 1), Vector2(-104, -110), Vector2(84, 96))
	add_child(em)
	_botoes_atalho.append(em)


# ---------------------------------------------------------------- desenho do topo

func _desenhar_topo() -> void:
	if pessoa == null:
		return
	for b: BotaoLosango in _botoes_atalho:
		if b.redondo:
			b.icone = tex("emblema_" + str(pessoa.ficha.get("esfera", "")))
	_desenhar_status()
	_desenhar_objetivos()
	_desenhar_bussola()
	_desenhar_dia()
	_desenhar_minimapa()


func _desenhar_status() -> void:
	var c := _topo
	var centro := Vector2(76, 70)
	var esfera := str(pessoa.ficha.get("esfera", ""))
	var cor_esf := Config.cor_esfera(esfera)
	# estandarte da esfera embaixo do retrato
	var bx := centro.x
	var by := centro.y + 62
	var band := PackedVector2Array([Vector2(bx - 20, by - 6), Vector2(bx + 20, by - 6), Vector2(bx + 20, by + 40), Vector2(bx, by + 52), Vector2(bx - 20, by + 40)])
	c.draw_colored_polygon(band, cor_esf.darkened(0.45))
	var band2 := band.duplicate()
	band2.append(band[0])
	c.draw_polyline(band2, TemaRpg.cor("acento"), 2.0, true)
	var em := tex("emblema_" + esfera)
	if em:
		c.draw_texture_rect(em, Rect2(bx - 15, by + 8, 30, 30), false)
	# moldura do retrato
	c.draw_circle(centro, 58, Color(0, 0, 0, 0.55))
	for i in 8:
		var a := i * TAU / 8.0 + TAU / 16.0
		losango(c, centro + Vector2(cos(a), sin(a)) * 56, 6.0 if i % 2 == 0 else 4.0, TemaRpg.cor("acento"), TemaRpg.cor("contorno"))
	c.draw_circle(centro, 51, TemaRpg.cor("acento_escuro"))
	c.draw_arc(centro, 51, 0, TAU, 64, TemaRpg.cor("acento_claro"), 2.5, true)
	c.draw_circle(centro, 47, Color("1a1c22"))
	var rt := _ret_vp.get_texture()
	if rt:
		c.draw_texture_rect(rt, Rect2(centro - Vector2(46, 46), Vector2(92, 92)), false)
	c.draw_arc(centro, 47, 0, TAU, 64, TemaRpg.cor("contorno"), 2.0, true)
	c.draw_arc(centro, 44, 0, TAU, 64, cor_esf, 1.5, true)
	# nível
	var nv := "Nv. %d" % int(pessoa.ficha.get("nivel", 1))
	var f := Config.fonte_titulo
	var nr := Rect2(centro.x - 32, centro.y + 40, 64, 22)
	var placa := StyleBoxFlat.new()
	placa.bg_color = Color("2a2010")
	placa.border_color = TemaRpg.cor("acento")
	placa.set_border_width_all(2)
	placa.set_corner_radius_all(5)
	c.draw_style_box(placa, nr)
	var w := f.get_string_size(nv, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x
	c.draw_string(f, Vector2(centro.x - w * 0.5, nr.position.y + 17), nv, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color("f3e2b8"))
	# nome
	var nome := str(pessoa.ficha.get("nome", ""))
	c.draw_string_outline(f, Vector2(144, 34), nome, HORIZONTAL_ALIGNMENT_LEFT, -1, 24, 5, Color(0, 0, 0, 0.75))
	c.draw_string(f, Vector2(144, 34), nome, HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Color("f6ecd2"))
	# barras
	var a2 := pessoa.atributos
	_barra(Vector2(140, 46), Vector2(300, 22), "vida", a2.vida, a2.valor("vida_max"), COR_VIDA, "coracao")
	_barra(Vector2(140, 74), Vector2(272, 19), "energia", a2.energia, a2.valor("energia_max"), COR_ENERGIA, "gota")
	_barra(Vector2(140, 99), Vector2(214, 13), "estamina", a2.estamina, a2.valor("estamina_max"), COR_ESTAMINA, "raio")
	# experiência (fiozinho dourado)
	var xp := float(pessoa.ficha.get("xp", 0.0)) / maxf(float(Evolucao.xp_para(int(pessoa.ficha.get("nivel", 1)))), 1.0)
	c.draw_rect(Rect2(160, 116, 180, 3), Color(0, 0, 0, 0.6))
	c.draw_rect(Rect2(160, 116, 180 * clampf(xp, 0.0, 1.0), 3), TemaRpg.cor("acento_claro"))
	# fome: 5 coxinhas
	var fome := float(pessoa.ficha.get("fome", 100.0))
	for i in 5:
		var cheia := fome > i * 20.0 + 10.0
		var meia := not cheia and fome > i * 20.0
		var t := tex("coxa_cheia" if cheia or meia else "coxa_vazia")
		if t:
			c.draw_texture_rect(t, Rect2(146 + i * 30, 123, 28, 28), false, Color(1, 1, 1, 0.55) if meia else Color.WHITE)
	# sede: 5 gotas (ITENS 05)
	var sede := float(pessoa.ficha.get("sede", 100.0))
	for i2 in 5:
		var cheia2 := sede > i2 * 20.0 + 10.0
		var meia2 := not cheia2 and sede > i2 * 20.0
		var cg := Vector2(312 + i2 * 20, 137)
		var cor_g := Color(0.35, 0.65, 1.0, 1.0 if cheia2 else (0.55 if meia2 else 0.0))
		c.draw_colored_polygon(PackedVector2Array([cg + Vector2(0, -9), cg + Vector2(6, 1), cg + Vector2(4, 6), cg + Vector2(-4, 6), cg + Vector2(-6, 1)]), Color(0.05, 0.06, 0.09, 0.85))
		if cor_g.a > 0.0:
			c.draw_colored_polygon(PackedVector2Array([cg + Vector2(0, -6), cg + Vector2(4, 1), cg + Vector2(2.5, 4.5), cg + Vector2(-2.5, 4.5), cg + Vector2(-4, 1)]), cor_g)
	# temperatura do corpo: só aparece quando sai do normal
	var temp := float(pessoa.ficha.get("temperatura", 50.0))
	if temp < 38.0 or temp > 62.0:
		var frio := temp < 50.0
		var ct := Color(0.55, 0.8, 1.0) if frio else Color(1.0, 0.55, 0.3)
		var pt := Vector2(420, 137)
		c.draw_circle(pt + Vector2(0, 5), 5, ct)
		c.draw_rect(Rect2(pt + Vector2(-2, -9), Vector2(4, 13)), ct)
		c.draw_string(get_theme_default_font(), pt + Vector2(10, 9), "Frio" if frio else "Calor", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, ct)


## Barra inclinada com moldura dourada, ícone e números.
func _barra(pos: Vector2, tam: Vector2, chave: String, v: float, m: float, cor: Color, icone: String) -> void:
	var c := _topo
	var frac := clampf(v / maxf(m, 1.0), 0.0, 1.0)
	_valores[chave] = lerpf(float(_valores[chave]), frac, 0.35)
	if frac < float(_atraso[chave]):
		_atraso[chave] = maxf(frac, float(_atraso[chave]) - get_process_delta_time() * 0.35)
	else:
		_atraso[chave] = frac
	var inc := tam.y * 0.6
	var x0 := pos.x
	var y0 := pos.y
	var y1 := pos.y + tam.y
	c.draw_colored_polygon(_inclinada(x0 - 2, x0 + tam.x + 2, y0 - 2, y1 + 2, inc), TemaRpg.cor("acento_escuro"))
	c.draw_colored_polygon(_inclinada(x0, x0 + tam.x, y0, y1, inc), Color(0.04, 0.035, 0.04, 0.92))
	var la := tam.x * float(_atraso[chave])
	if la > 1.0:
		c.draw_colored_polygon(_inclinada(x0, x0 + la, y0 + 2, y1 - 2, inc), Color(1, 0.95, 0.85, 0.55))
	var l := tam.x * float(_valores[chave])
	if l > 1.0:
		var pts := _inclinada(x0, x0 + l, y0 + 2, y1 - 2, inc)
		c.draw_polygon(pts, PackedColorArray([cor.lightened(0.35), cor.lightened(0.35), cor.darkened(0.35), cor.darkened(0.35)]))
		c.draw_line(Vector2(x0 + 2, y0 + 3), Vector2(x0 + l + inc - 2, y0 + 3), Color(1, 1, 1, 0.35), 1.0)
	var borda := _inclinada(x0, x0 + tam.x, y0, y1, inc)
	borda.append(borda[0])
	c.draw_polyline(borda, TemaRpg.cor("acento_claro"), 1.2, true)
	var t := tex(icone)
	if t:
		var s := tam.y + 12
		c.draw_texture_rect(t, Rect2(x0 - s * 0.62, y0 + tam.y * 0.5 - s * 0.5, s, s), false)
	if tam.y < 16.0:
		return
	var f := get_theme_default_font()
	var txt := "%s / %s" % [_mil(ceilf(v)), _mil(m)]
	var tsz := int(tam.y * 0.68)
	var w := f.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, tsz).x
	var p := Vector2(x0 + tam.x * 0.5 - w * 0.5, y0 + tam.y * 0.5 + tsz * 0.36)
	c.draw_string_outline(f, p, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, tsz, 3, Color(0, 0, 0, 0.8))
	c.draw_string(f, p, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, tsz, Color(1, 1, 1, 0.95))


static func _inclinada(x0: float, x1: float, y0: float, y1: float, inc: float) -> PackedVector2Array:
	return PackedVector2Array([Vector2(x0, y0), Vector2(x1 + inc, y0), Vector2(x1, y1), Vector2(x0, y1)])


static func _mil(n: float) -> String:
	var s := str(int(n))
	var r := ""
	var k := 0
	for i in range(s.length() - 1, -1, -1):
		r = s[i] + r
		k += 1
		if k % 3 == 0 and i > 0 and s[i - 1] != "-":
			r = "." + r
	return r


func _desenhar_objetivos() -> void:
	var c := _topo
	var m := Missoes.rastreada()
	if m.is_empty():
		return
	var y := 200.0
	var objs: Array = m.get("objetivos", [])
	var desc := str(m.get("descricao", ""))
	var alto := 36.0 + objs.size() * 26.0 + (24.0 if desc != "" and objs.is_empty() else 0.0)
	var g := PackedColorArray([Color(0, 0, 0, 0.7), Color(0, 0, 0, 0.0), Color(0, 0, 0, 0.0), Color(0, 0, 0, 0.7)])
	c.draw_polygon(PackedVector2Array([Vector2(14, y), Vector2(380, y), Vector2(380, y + alto), Vector2(14, y + alto)]), g)
	c.draw_line(Vector2(14, y + 30), Vector2(300, y + 30), TemaRpg.cor("acento_escuro"), 1.0)
	var ex := tex("exclamacao")
	if ex:
		c.draw_texture_rect(ex, Rect2(18, y + 2, 26, 26), false)
	var f := Config.fonte_titulo
	var titulo := str(m.get("titulo", ""))
	c.draw_string_outline(f, Vector2(52, y + 22), titulo, HORIZONTAL_ALIGNMENT_LEFT, 300, 17, 4, Color(0, 0, 0, 0.7))
	c.draw_string(f, Vector2(52, y + 22), titulo, HORIZONTAL_ALIGNMENT_LEFT, 300, 17, Color("f0dca8"))
	var tj := Config.nome_tecla("diario")
	var ft0 := get_theme_default_font()
	c.draw_string_outline(ft0, Vector2(304, y + 21), "[%s]" % tj, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, 3, Color(0, 0, 0, 0.7))
	c.draw_string(ft0, Vector2(304, y + 21), "[%s]" % tj, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(0.85, 0.8, 0.68))
	var ft := get_theme_default_font()
	var yy := y + 52
	if objs.is_empty() and desc != "":
		c.draw_string_outline(ft, Vector2(24, yy), desc, HORIZONTAL_ALIGNMENT_LEFT, 320, 14, 3, Color(0, 0, 0, 0.6))
		c.draw_string(ft, Vector2(24, yy), desc, HORIZONTAL_ALIGNMENT_LEFT, 320, 14, Color(0.92, 0.9, 0.84))
	for o: Dictionary in objs:
		var feito := bool(o.get("feito", false))
		var caixa := Rect2(24, yy - 12, 14, 14)
		c.draw_rect(caixa, Color(0, 0, 0, 0.5))
		c.draw_rect(caixa, Color(0.85, 0.82, 0.75), false, 1.5)
		if feito:
			c.draw_polyline(PackedVector2Array([caixa.position + Vector2(3, 7), caixa.position + Vector2(6, 11), caixa.position + Vector2(12, 2)]), Color("9ee07a"), 2.0)
		var txt := str(o.get("texto", ""))
		if int(o.get("total", 0)) > 0:
			txt += " (%d/%d)" % [int(o.get("atual", 0)), int(o["total"])]
		c.draw_string_outline(ft, Vector2(46, yy), txt, HORIZONTAL_ALIGNMENT_LEFT, 300, 14, 3, Color(0, 0, 0, 0.6))
		c.draw_string(ft, Vector2(46, yy), txt, HORIZONTAL_ALIGNMENT_LEFT, 300, 14, Color(0.7, 0.75, 0.68) if feito else Color(0.95, 0.93, 0.88))
		yy += 26


func _desenhar_bussola() -> void:
	if camera == null:
		return
	var c := _topo
	var largura := 440.0
	var cx := size.x * 0.5
	var y := 14.0
	var alto := 30.0
	var x0 := cx - largura * 0.5
	var x1 := cx + largura * 0.5
	var m1 := x0 + largura * 0.2
	var m2 := x1 - largura * 0.2
	var esc := Color(0, 0, 0, 0.62)
	var cla := Color(0, 0, 0, 0.0)
	c.draw_polygon(PackedVector2Array([Vector2(x0, y), Vector2(m1, y), Vector2(m1, y + alto), Vector2(x0, y + alto)]), PackedColorArray([cla, esc, esc, cla]))
	c.draw_rect(Rect2(m1, y, m2 - m1, alto), esc)
	c.draw_polygon(PackedVector2Array([Vector2(m2, y), Vector2(x1, y), Vector2(x1, y + alto), Vector2(m2, y + alto)]), PackedColorArray([esc, cla, cla, esc]))
	c.draw_line(Vector2(m1 - 60, y), Vector2(m2 + 60, y), TemaRpg.cor("acento_escuro"), 1.0)
	c.draw_line(Vector2(m1 - 60, y + alto), Vector2(m2 + 60, y + alto), TemaRpg.cor("acento_escuro"), 1.0)
	# rumo da câmera: 0 = norte (-z), cresce para o leste (+x)
	var rumo := fposmod(rad_to_deg(-camera.guinada), 360.0)
	var px_grau := largura / 180.0
	var nomes := {0: "N", 45: "NE", 90: "L", 135: "SE", 180: "S", 225: "SO", 270: "O", 315: "NO"}
	var f := Config.fonte_titulo
	for grau in range(0, 360, 15):
		var d := wrapf(float(grau) - rumo, -180.0, 180.0)
		if absf(d) > 90.0:
			continue
		var x := cx + d * px_grau
		var a := minf(1.0, clampf(1.0 - absf(d) / 90.0, 0.0, 1.0) * 1.4)
		if nomes.has(grau):
			var t: String = nomes[grau]
			var tam := 18 if t.length() == 1 else 14
			var w := f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x
			var cor := TemaRpg.cor("acento_claro") if t == "N" else Color("efe6cf")
			c.draw_string(f, Vector2(x - w * 0.5, y + 21), t, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, Color(cor, a))
		else:
			c.draw_line(Vector2(x, y + 9), Vector2(x, y + 21), Color(1, 1, 1, a * 0.5), 1.0)
	for mk: Dictionary in Missoes.marcas_bussola():
		var alvo: Vector3 = mk["posicao"]
		var dd := alvo - pessoa.global_position
		var ang := fposmod(rad_to_deg(atan2(dd.x, -dd.z)), 360.0)
		var d2 := wrapf(ang - rumo, -180.0, 180.0)
		if absf(d2) < 90.0:
			losango(c, Vector2(cx + d2 * px_grau, y + alto + 2), 5.0, Color("f0c050"), Color.BLACK)
	losango(c, Vector2(cx, y), 6.0, TemaRpg.cor("acento_claro"), TemaRpg.cor("contorno"))
	losango(c, Vector2(cx, y + alto), 6.0, TemaRpg.cor("acento_claro"), TemaRpg.cor("contorno"))


func _desenhar_dia() -> void:
	var c := _topo
	var r := Rect2(size.x - 458, 14, 210, 54)
	var s := StyleBoxFlat.new()
	s.bg_color = Color(0.05, 0.05, 0.065, 0.8)
	s.border_color = TemaRpg.cor("acento_escuro")
	s.set_border_width_all(2)
	s.set_corner_radius_all(4)
	c.draw_style_box(s, r)
	c.draw_rect(r.grow(-4), Color(TemaRpg.cor("acento"), 0.6), false, 1.0)
	losango(c, Vector2(r.position.x, r.get_center().y), 6.0, TemaRpg.cor("acento_claro"), TemaRpg.cor("contorno"))
	losango(c, Vector2(r.end.x, r.get_center().y), 6.0, TemaRpg.cor("acento_claro"), TemaRpg.cor("contorno"))
	var t := tex("sol" if Relogio.claridade() > 0.3 else "lua")
	if t:
		c.draw_texture_rect(t, Rect2(r.position.x + 10, r.position.y + 7, 40, 40), false)
	var f := Config.fonte_titulo
	c.draw_string(f, Vector2(r.position.x + 58, r.position.y + 23), "Dia %d • %s" % [Relogio.dia(), Relogio.nome_estacao()], HORIZONTAL_ALIGNMENT_LEFT, 150, 15, Color("f6ecd2"))
	var ft := get_theme_default_font()
	var rc := Vector2(r.position.x + 64, r.position.y + 38)
	c.draw_arc(rc, 5.5, 0, TAU, 16, Color(0.8, 0.78, 0.7), 1.2, true)
	c.draw_line(rc, rc + Vector2(0, -3), Color(0.8, 0.78, 0.7), 1.2)
	c.draw_line(rc, rc + Vector2(2.5, 0), Color(0.8, 0.78, 0.7), 1.2)
	c.draw_string(ft, Vector2(r.position.x + 76, r.position.y + 43), Relogio.texto_hora(), HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(0.9, 0.88, 0.8))


func _desenhar_minimapa() -> void:
	var c := _topo
	var raio := 92.0
	var centro := Vector2(size.x - 124, 140)
	c.draw_circle(centro, raio + 10, Color(0, 0, 0, 0.5))
	c.draw_circle(centro, raio + 6, TemaRpg.cor("acento_escuro"))
	c.draw_arc(centro, raio + 6, 0, TAU, 96, TemaRpg.cor("acento_claro"), 2.0, true)
	var rt := _mapa_vp.get_texture()
	if rt:
		var pts := PackedVector2Array()
		var uvs := PackedVector2Array()
		for i in 48:
			var a := i * TAU / 48.0
			var d := Vector2(cos(a), sin(a))
			pts.append(centro + d * raio)
			uvs.append(Vector2(0.5, 0.5) + d * 0.5)
		c.draw_colored_polygon(pts, Color.WHITE, uvs, rt)
	c.draw_arc(centro, raio, 0, TAU, 96, TemaRpg.cor("contorno"), 3.0, true)
	c.draw_arc(centro, raio - 3, 0, TAU, 96, Color(0, 0, 0, 0.35), 5.0, true)
	for i in 4:
		var a2 := i * TAU / 4.0
		losango(c, centro + Vector2(cos(a2), sin(a2)) * (raio + 6), 7.0, TemaRpg.cor("acento_claro"), TemaRpg.cor("contorno"))
	var f := Config.fonte_titulo
	c.draw_string_outline(f, centro + Vector2(-6, -raio + 20), "N", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, 4, Color(0, 0, 0, 0.8))
	c.draw_string(f, centro + Vector2(-6, -raio + 20), "N", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, TemaRpg.cor("acento_claro"))
	# pessoas por perto e missões (na borda, quando longe)
	var escala_m := 2.0 * raio / zoom_mapa
	for n: Node in get_tree().get_nodes_in_group("pessoas"):
		var o := n as Pessoa
		if o == pessoa or not o.viva():
			continue
		var d := Vector2(o.global_position.x - pessoa.global_position.x, o.global_position.z - pessoa.global_position.z) * escala_m
		if d.length() > raio - 6:
			continue
		var hostil := Relacoes.hostil(o, pessoa)
		c.draw_circle(centro + d, 4.0, Color("e0503c") if hostil else Color("e8e2d0"))
		c.draw_arc(centro + d, 4.0, 0, TAU, 12, Color(0, 0, 0, 0.8), 1.0, true)
	for mk: Dictionary in Missoes.marcas_bussola():
		var alvo: Vector3 = mk["posicao"]
		var dm := Vector2(alvo.x - pessoa.global_position.x, alvo.z - pessoa.global_position.z) * escala_m
		if dm.length() > raio - 8:
			dm = dm.normalized() * (raio - 8)
		losango(c, centro + dm, 6.0 if mk["seguida"] else 4.5, Color("f0c050"), Color.BLACK)
	var ang := -pessoa.rotation.y
	var p1 := centro + Vector2(0, -11).rotated(ang)
	var p2 := centro + Vector2(-8, 9).rotated(ang)
	var p3 := centro + Vector2(0, 4).rotated(ang)
	var p4 := centro + Vector2(8, 9).rotated(ang)
	c.draw_colored_polygon(PackedVector2Array([p1, p2, p3, p4]), Color("fff4d6"))
	c.draw_polyline(PackedVector2Array([p1, p2, p3, p4, p1]), Color(0, 0, 0, 0.85), 1.5, true)
	for i in 2:
		var bc := Vector2(size.x - 236, 138 + i * 34)
		c.draw_circle(bc, 13, Color(0.05, 0.05, 0.065, 0.85))
		c.draw_arc(bc, 13, 0, TAU, 24, TemaRpg.cor("acento"), 1.5, true)
	var mr := Rect2(size.x - 206, 190, 32, 32)
	var s := StyleBoxFlat.new()
	s.bg_color = Color(0.05, 0.05, 0.065, 0.85)
	s.border_color = TemaRpg.cor("acento")
	s.set_border_width_all(2)
	s.set_corner_radius_all(4)
	c.draw_style_box(s, mr)
	var tm := Config.nome_tecla("mapa")
	var wm := f.get_string_size(tm, HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x
	c.draw_string(f, Vector2(mr.get_center().x - wm * 0.5, mr.position.y + 24), tm, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color("f6ecd2"))
	if mundo:
		var lugar := mundo.nome_lugar(pessoa.global_position)
		var wl := f.get_string_size(lugar, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x
		var pl := centro + Vector2(-wl * 0.5, raio + 32)
		c.draw_string_outline(f, pl, lugar, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, 4, Color(0, 0, 0, 0.85))
		c.draw_string(f, pl, lugar, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color("efe6cf"))


# ---------------------------------------------------------------- por quadro

## A barra: armas e magias, a recarga, se dá para pagar e o que está na mão
## (arma com contorno dourado, magia com contorno da cor da esfera).
func _atualizar_slots() -> void:
	var c := pessoa.conjurador
	if c == null:
		return
	var f := pessoa.ficha
	var eq: Dictionary = f.get("equip", {})
	var mm := BarraRapida.magia_na_mao(pessoa)
	var sel := BarraRapida.selecionado(f)
	for i in slots.size():
		var s: SlotHud = slots[i]
		var e := BarraRapida.entrada(f, i)
		var id := str(e["id"])
		s.escolhido = i == sel
		s.na_mao = ""
		s.desenho = Callable()
		s.magia = {}
		s.recarga = 0.0
		s.modulate = Color.WHITE
		match str(e["tipo"]):
			"magia":
				var def := Registro.obter("magias", id)
				s.magia = def
				s.vazio = def.is_empty() or not c.conhece(id)
				s.cor = Config.cor_esfera(str(def.get("esfera", "")))
				s.recarga = c.recarga(id)
				s.na_mao = "magia" if id == mm else ""
				s.tooltip_text = str(def.get("nome", id))
				if pessoa.atributos.energia < float(def.get("custo", 0.0)):
					s.modulate = Color(1, 0.75, 0.75)
			"arma":
				var tem := Inventario.quantos(f, id) > 0 or str(eq.get("arma", "")) == id
				var d := Inventario.item(id)
				var na_mao := str(eq.get("arma", "")) == id and not pessoa.arma_recolhida
				s.vazio = not tem
				s.cor = Color.html(str(d.get("cor", "9a9a9a"))) if Color.html_is_valid(str(d.get("cor", ""))) else Color("9a9a9a")
				s.na_mao = "arma" if na_mao else ""
				s.tooltip_text = str(d.get("nome", id))
				var fam := Armas.familia_do_item(d)
				var icone_item := IconesItens.de(id)
				if icone_item:
					s.desenho = func(cc: Control) -> void: cc.draw_texture_rect(icone_item, Rect2(Vector2.ZERO, cc.size).grow(-5), false, Color(1, 1, 1, 1.0 if tem else 0.35))
				else:
					s.desenho = func(cc: Control) -> void: desenhar_arma(cc, fam, na_mao)
				if not tem:
					s.modulate = Color(1, 1, 1, 0.5)
			_:
				s.vazio = true
				s.tooltip_text = ""


## Desenho simples da arma no espaço (pela família): cabo e lâmina, cabeça
## do machado ou martelo, arco… Em ouro quando está na mão.
static func desenhar_arma(c: Control, fam: String, na_mao: bool) -> void:
	var w := c.size.x
	var cor := TemaRpg.cor("acento_claro") if na_mao else Color(0.85, 0.85, 0.88)
	var a := Vector2(w * 0.25, w * 0.78)
	var b := Vector2(w * 0.75, w * 0.22)
	match fam:
		"arco", "besta":
			c.draw_arc(Vector2(w * 0.38, w * 0.5), w * 0.3, -PI * 0.42, PI * 0.42, 14, cor, 3.0, true)
			c.draw_line(Vector2(w * 0.38 + cos(-PI * 0.42) * w * 0.3, w * 0.5 + sin(-PI * 0.42) * w * 0.3), Vector2(w * 0.38 + cos(PI * 0.42) * w * 0.3, w * 0.5 + sin(PI * 0.42) * w * 0.3), cor.darkened(0.3), 1.5, true)
		"machado", "arremesso":
			c.draw_line(a, b, Color("8a6a46"), 3.0, true)
			c.draw_colored_polygon(PackedVector2Array([b + Vector2(-4, 2), b + Vector2(-14, -4), b + Vector2(-8, 12)]), cor)
		"martelo":
			c.draw_line(a, b, Color("8a6a46"), 3.0, true)
			c.draw_rect(Rect2(b - Vector2(10, 6), Vector2(14, 12)), cor)
		"lanca", "cajado", "foice":
			c.draw_line(a - Vector2(4, -4), b + Vector2(4, -4), Color("8a6a46"), 2.5, true)
			c.draw_colored_polygon(PackedVector2Array([b + Vector2(4, -4), b + Vector2(-6, 0), b + Vector2(0, 6)]), cor)
		_:
			# espada, adaga e o resto: lâmina, guarda e cabo
			var meio := a.lerp(b, 0.3 if fam != "adaga" else 0.45)
			c.draw_line(meio, b, cor, 4.0, true)
			c.draw_line(meio + Vector2(-6, -6), meio + Vector2(6, 6), Color("c9a24a"), 3.0, true)
			c.draw_line(a, meio, Color("6b4a2a"), 3.0, true)
	if na_mao:
		c.draw_circle(Vector2(w - 8, 8), 4.0, Color("9ee07a"))


## Atalhos Z e X: o item rápido, quantos tem e a cor dele.
func _atualizar_rapidos() -> void:
	for i in pocoes.size():
		var s: SlotHud = pocoes[i]
		var id := Consumo.rapido(pessoa, i)
		if id == "":
			s.desenho = Callable()
			s.vazio = true
			s.quantidade = -1
			s.tooltip_text = ""
			continue
		var d := Inventario.item(id)
		s.vazio = false
		s.cor = Color.html(str(d.get("cor", "aaaaaa")))
		var ic := IconesItens.de(id)
		s.desenho = (func(cc: Control) -> void: cc.draw_texture_rect(ic, Rect2(Vector2.ZERO, cc.size).grow(-9), false)) if ic else Callable()
		s.quantidade = Inventario.quantos(pessoa.ficha, id)
		s.tooltip_text = str(d.get("nome", id))
		s.recarga = clampf(float(pessoa.uso_atual.get("t", 0.0)) / maxf(0.01, float(pessoa.uso_atual.get("dur", 1.0))), 0.0, 1.0) if str(pessoa.uso_atual.get("id", "")) == id else 0.0


func _ao_negar(d: Dictionary) -> void:
	if pessoa == null or str(d.get("alvo", "")) != str(pessoa.ficha.get("id", "")):
		return
	var i := int(d.get("slot", -1))
	if i >= 0 and i < slots.size():
		(slots[i] as SlotHud).negar()
	if str(d.get("motivo", "")) in ["vazio", "sem_magia"]:
		avisar("Nenhuma magia na mão: escolha uma na barra (1 a 0 ou a rodinha). %s abre as magias." % Config.nome_tecla("grimorio"), 2.2)


func _ao_lancar(d: Dictionary) -> void:
	if pessoa == null or str(d.get("origem", "")) != str(pessoa.ficha.get("id", "")):
		return
	var i := BarraRapida.espaco_da_magia(pessoa.ficha, str(d.get("magia", "")))
	if i >= 0 and i < slots.size():
		(slots[i] as SlotHud).piscar()


func _redesenhar_tudo() -> void:
	for n: Node in find_children("*", "CanvasItem", true, false):
		(n as CanvasItem).queue_redraw()


func _exit_tree() -> void:
	if Config.mudou.is_connected(_redesenhar_tudo):
		Config.mudou.disconnect(_redesenhar_tudo)
	Barramento.parar("magia_negada", _ao_negar)
	Barramento.parar("magia_lancada", _ao_lancar)


func avisar(texto: String, seg := 2.5) -> void:
	aviso.text = texto
	aviso.modulate.a = 1.0
	_t_aviso = seg


func _process(delta: float) -> void:
	var _perfil_t := Perfil.t0()
	_process_medido(delta)
	Perfil.soma("hud", _perfil_t)


func _process_medido(delta: float) -> void:
	if pessoa == null:
		return
	if _retrato_sujo:
		_atualizar_retrato()
	_atualizar_slots()
	_atualizar_rapidos()
	_t_mapa -= delta
	if _t_mapa <= 0.0:
		_t_mapa = 0.12
		var p := pessoa.global_position
		_mapa_cam.size = zoom_mapa
		# de dia o sol já ilumina; de noite a luz do minimapa sobe para ele continuar legível
		_mapa_cam.environment.ambient_light_energy = lerpf(1.1, 0.3, Relogio.claridade())
		_mapa_cam.global_transform = Transform3D(Basis.from_euler(Vector3(-PI * 0.5, 0, 0)), p + Vector3(0, 300, 0))
		_mapa_vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	var fome := float(pessoa.ficha.get("fome", 100.0))
	if _fome_antes > 25.0 and fome <= 25.0:
		avisar("Você está com fome", 3.0)
	elif _fome_antes > 0.0 and fome <= 0.0:
		avisar("Faminto: a vida não volta mais", 3.5)
	_fome_antes = fome
	if _t_aviso > 0.0:
		_t_aviso -= delta
		aviso.modulate.a = clampf(_t_aviso * 2.0, 0.0, 1.0)
	_topo.queue_redraw()
	_sobre.queue_redraw()


## Nome, nível e vida de quem está lutando perto, a mira no centro e o aviso de derrota.
func _desenhar_sobre() -> void:
	if camera == null or pessoa == null:
		return
	var c := _sobre
	var cam := camera.camera
	var f := get_theme_default_font()
	if pessoa.viva() and pessoa.estado != "caido":
		var m := size * 0.5
		c.draw_circle(m, 2.2, Color(1, 1, 1, 0.9))
		c.draw_arc(m, 9, 0.35, PI * 0.5 - 0.35, 8, Color(1, 1, 1, 0.5), 1.5, true)
		c.draw_arc(m, 9, PI + 0.35, PI * 1.5 - 0.35, 8, Color(1, 1, 1, 0.5), 1.5, true)
	for n: Node in get_tree().get_nodes_in_group("pessoas"):
		var o := n as Pessoa
		if o == pessoa or not o.viva():
			continue
		var dist := o.global_position.distance_to(pessoa.global_position)
		if dist > 22.0:
			continue
		var hostil := Relacoes.hostil(o, pessoa)
		if not hostil and o.em_combate <= 0.0 and o.atributos.vida >= o.atributos.valor("vida_max") - 0.5:
			continue
		var topo := o.global_position + Vector3(0, 2.05 * o.escala(), 0)
		if cam.is_position_behind(topo):
			continue
		var p := cam.unproject_position(topo)
		var w := 90.0
		var a := clampf(1.3 - dist / 22.0, 0.25, 1.0)
		var nome_t := "%s  Nv.%d" % [o.ficha.get("nome", ""), int(o.ficha.get("nivel", 1))]
		var tw := f.get_string_size(nome_t, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x
		c.draw_string_outline(f, p + Vector2(-tw * 0.5, -9), nome_t, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, 3, Color(0, 0, 0, a))
		c.draw_string(f, p + Vector2(-tw * 0.5, -9), nome_t, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(1, 0.92, 0.85, a) if hostil else Color(0.85, 0.95, 1, a))
		var r := Rect2(p.x - w * 0.5, p.y - 3, w, 7)
		c.draw_rect(r.grow(1.5), Color(TemaRpg.cor("acento_escuro"), 0.9 * a))
		c.draw_rect(r, Color(0, 0, 0, 0.8 * a))
		var frac := clampf(o.atributos.vida / maxf(o.atributos.valor("vida_max"), 1.0), 0.0, 1.0)
		c.draw_rect(Rect2(r.position, Vector2(w * frac, 7)), Color(COR_VIDA, a) if hostil else Color(0.5, 0.8, 0.5, a))
		if o.estado == "caido":
			c.draw_string_outline(f, p + Vector2(-26, 18), "derrotado", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, 3, Color(0, 0, 0, a))
			c.draw_string(f, p + Vector2(-26, 18), "derrotado", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(1, 0.7, 0.5, a))
	if pessoa.estado == "caido":
		var ft := Config.fonte_titulo
		var t1 := "Derrotado"
		var t2 := "Quem venceu decide o seu destino…"
		var w1 := ft.get_string_size(t1, HORIZONTAL_ALIGNMENT_LEFT, -1, 34).x
		var w2 := ft.get_string_size(t2, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x
		var y := size.y * 0.5 + 80
		c.draw_string_outline(ft, Vector2(size.x * 0.5 - w1 * 0.5, y), t1, HORIZONTAL_ALIGNMENT_LEFT, -1, 34, 7, Color(0, 0, 0, 0.9))
		c.draw_string(ft, Vector2(size.x * 0.5 - w1 * 0.5, y), t1, HORIZONTAL_ALIGNMENT_LEFT, -1, 34, Color("e0a090"))
		c.draw_string_outline(ft, Vector2(size.x * 0.5 - w2 * 0.5, y + 30), t2, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, 5, Color(0, 0, 0, 0.9))
		c.draw_string(ft, Vector2(size.x * 0.5 - w2 * 0.5, y + 30), t2, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color("efe6cf"))
