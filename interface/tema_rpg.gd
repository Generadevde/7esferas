class_name TemaRpg
extends RefCounted
## O desenho dos temas (1.5): texturas feitas por código (couro, pergaminho,
## pedra, ferro, madeira, bronze — sem imagem de fora), a moldura das janelas
## e do HUD, os cantos e a placa do título de cada tema. As cores ficam em
## Config.TEMAS; aqui fica o jeito de desenhar.

static var _tex := {}
const TAM := 256


static func cores() -> Dictionary:
	return Config.tema_cores()


static func cor(k: String) -> Color:
	var t := Config.tema_cores()
	return t.get(k, Config.TEMAS["classico"].get(k, Color.MAGENTA))


# ---------------------------------------------------------------- texturas

static func textura(nome: String) -> Texture2D:
	if nome == "":
		return null
	if _tex.has(nome):
		return _tex[nome]
	var img := _gerar(nome)
	var t := ImageTexture.create_from_image(img)
	_tex[nome] = t
	return t


static func _ruido(semente: int, freq: float, tipo := FastNoiseLite.TYPE_SIMPLEX_SMOOTH, oitavas := 4) -> Image:
	var n := FastNoiseLite.new()
	n.seed = semente
	n.noise_type = tipo
	n.frequency = freq
	n.fractal_octaves = oitavas
	return n.get_seamless_image(TAM, TAM, false, false, 0.1, true)


static func _gerar(nome: String) -> Image:
	var img := Image.create(TAM, TAM, false, Image.FORMAT_RGBA8)
	var a := _ruido(hash(nome), 0.012)
	var b := _ruido(hash(nome) + 7, 0.06, FastNoiseLite.TYPE_SIMPLEX_SMOOTH, 2)
	var cel: Image = null
	if nome in ["pedra", "couro"]:
		var nc := FastNoiseLite.new()
		nc.seed = hash(nome) + 3
		nc.noise_type = FastNoiseLite.TYPE_CELLULAR
		nc.frequency = 0.045 if nome == "pedra" else 0.16
		nc.cellular_return_type = FastNoiseLite.RETURN_DISTANCE2_SUB
		cel = nc.get_seamless_image(TAM, TAM, false, false, 0.1, true)
	for y in TAM:
		for x in TAM:
			var va := a.get_pixel(x, y).r
			var vb := b.get_pixel(x, y).r
			var c := Color.BLACK
			match nome:
				"couro":
					var poro := cel.get_pixel(x, y).r
					var base := Color(0.24, 0.14, 0.08).lerp(Color(0.32, 0.19, 0.1), va)
					c = base.darkened(0.25 * (1.0 - poro) + 0.08 * vb)
				"pergaminho":
					c = Color(0.88, 0.79, 0.6).lerp(Color(0.76, 0.64, 0.44), va * 0.8 + vb * 0.25)
					# fibras
					var fib := absf(sin(float(x) * 0.9 + vb * 9.0))
					c = c.darkened(0.04 * fib)
				"pedra":
					var rach := cel.get_pixel(x, y).r
					c = Color(0.16, 0.16, 0.17).lerp(Color(0.25, 0.25, 0.26), va * 0.7 + vb * 0.3)
					c = c.darkened(0.45 * clampf(1.0 - rach * 3.0, 0.0, 1.0))
				"ferro":
					var risco := _ruido_linha(x, y, vb)
					c = Color(0.25, 0.26, 0.28).lerp(Color(0.36, 0.37, 0.4), va * 0.6 + risco * 0.4)
				"madeira":
					# tábuas deitadas de 64 px, veios esticados
					var tabua := int(y / 64)
					# veio que fecha certo nas bordas (a textura se repete sem emenda)
					var veio := sin(float(x) * TAU / 256.0 * 3.0 + float(y % 64) * 0.22 + va * 7.0 + float(tabua) * 2.3)
					var tom := 0.5 + 0.18 * veio + 0.35 * (va - 0.5) + 0.12 * (vb - 0.5) + (0.06 if tabua % 2 == 0 else -0.04)
					c = Color(0.19, 0.115, 0.065).lerp(Color(0.34, 0.215, 0.12), clampf(tom, 0.0, 1.0))
					if y % 64 < 2:
						c = c.darkened(0.55)
					elif y % 64 == 2:
						c = c.lightened(0.08)
				"bronze":
					var risco2 := _ruido_linha(x, y, vb)
					c = Color(0.5, 0.31, 0.14).lerp(Color(0.7, 0.47, 0.22), va * 0.5 + risco2 * 0.5)
				_:
					c = Color(0.08, 0.085, 0.1)
			c.a = 1.0
			img.set_pixel(x, y, c)
	return img


static func _ruido_linha(x: int, y: int, v: float) -> float:
	return 0.5 + 0.5 * sin(float(y) * 1.7 + v * 6.0 + float(x) * 0.01)


# ---------------------------------------------------------------- molduras

## Fundo e moldura de uma janela (as telas por cima do jogo e o menu).
static func moldura(ci: CanvasItem, r: Rect2, titulo := "", tam_titulo := 26) -> void:
	var t := cores()
	var estilo := str(t.get("estilo", "classico"))
	# sombra
	for k in 4:
		ci.draw_rect(r.grow(4 + k * 4), Color(0, 0, 0, 0.12))
	var tex := textura(str(t.get("textura", "")))
	if tex:
		ci.draw_texture_rect(tex, r, true, t.get("tinta", Color.WHITE))
		_sombra_dentro(ci, r, 26.0, 0.45)
	else:
		var s := StyleBoxFlat.new()
		s.bg_color = t["painel"]
		s.set_corner_radius_all(6)
		ci.draw_style_box(s, r)
	_borda(ci, r, estilo, 1.0)
	if titulo != "":
		_titulo(ci, r, titulo, estilo, tam_titulo)


## Moldura menor do HUD (a barra de baixo).
static func moldura_hud(ci: CanvasItem, r: Rect2) -> void:
	var t := cores()
	var estilo := str(t.get("estilo", "classico"))
	var tex := textura(str(t.get("textura_hud", t.get("textura", ""))))
	if tex:
		ci.draw_texture_rect(tex, r, true, Color(t.get("tinta", Color.WHITE), 0.94))
		_sombra_dentro(ci, r, 10.0, 0.4)
	else:
		var s := StyleBoxFlat.new()
		s.bg_color = t["hud"]
		s.set_corner_radius_all(4)
		ci.draw_style_box(s, r)
	_borda(ci, r, estilo, 0.6)


static func _sombra_dentro(ci: CanvasItem, r: Rect2, largura: float, forca: float) -> void:
	var n := 6
	for k in n:
		var d := largura * float(k) / n
		var a := forca * (1.0 - float(k) / n) / n * 2.0
		ci.draw_rect(Rect2(r.position + Vector2(d, d), r.size - Vector2(d, d) * 2.0), Color(0, 0, 0, a), false, largura / n)


static func _borda(ci: CanvasItem, r: Rect2, estilo: String, escala: float) -> void:
	var t := cores()
	var ac: Color = t["acento"]
	var ae: Color = t["acento_escuro"]
	var cont: Color = t["contorno"]
	match estilo:
		"couro":
			ci.draw_rect(r, cont, false, 3.0 * escala + 1.0)
			# costura
			var dentro := r.grow(-8.0 * escala)
			_tracejado(ci, dentro, Color(t["costura"]), 7.0 * escala, 5.0 * escala, 1.6 * escala + 0.4)
			for canto: Vector2 in _cantos(r):
				_chapa(ci, canto, 12.0 * escala, ac, ae, cont)
		"ferro":
			var faixa := 7.0 * escala
			ci.draw_rect(r, cont, false, faixa + 2.0)
			ci.draw_rect(r.grow(-faixa * 0.5), ae, false, faixa)
			ci.draw_rect(r.grow(-faixa * 0.5 - faixa * 0.35), ac.darkened(0.25), false, 1.0)
			# rebites pela borda
			var passo := 46.0 * maxf(escala, 0.7)
			var x := r.position.x + passo
			while x < r.end.x - passo * 0.5:
				_rebite(ci, Vector2(x, r.position.y + faixa * 0.5), 2.6 * escala + 0.8, ac)
				_rebite(ci, Vector2(x, r.end.y - faixa * 0.5), 2.6 * escala + 0.8, ac)
				x += passo
			var y := r.position.y + passo
			while y < r.end.y - passo * 0.5:
				_rebite(ci, Vector2(r.position.x + faixa * 0.5, y), 2.6 * escala + 0.8, ac)
				_rebite(ci, Vector2(r.end.x - faixa * 0.5, y), 2.6 * escala + 0.8, ac)
				y += passo
			for canto2: Vector2 in _cantos(r):
				_chapa(ci, canto2, 13.0 * escala, ae.lightened(0.1), cont, cont)
				_rebite(ci, canto2, 3.6 * escala + 1.0, ac)
		"bronze":
			ci.draw_rect(r, cont, false, 2.0)
			ci.draw_rect(r.grow(-2.5 * escala), ac, false, 3.0 * escala + 0.5)
			ci.draw_rect(r.grow(-6.0 * escala), ae, false, 1.0)
			for canto3: Vector2 in _cantos(r):
				_cantoneira(ci, r, canto3, 22.0 * escala + 6.0, ac, cont)
		_:
			ci.draw_rect(r, Color("8c6a2c"), false, 2.0)
			ci.draw_rect(r.grow(-6.0 * escala), Color("d8b36a", 0.75), false, 1.0)
			for canto4: Vector2 in _cantos(r):
				Hud.losango(ci, canto4, 9.0 * escala + 1.0, Color("e2c27a"), Color("3a2a0c"))


static func _cantos(r: Rect2) -> Array:
	return [r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]


static func _tracejado(ci: CanvasItem, r: Rect2, c: Color, traco: float, vao: float, larg: float) -> void:
	var lados := [[r.position, Vector2(r.end.x, r.position.y)], [Vector2(r.end.x, r.position.y), r.end], [r.end, Vector2(r.position.x, r.end.y)], [Vector2(r.position.x, r.end.y), r.position]]
	for l: Array in lados:
		var a: Vector2 = l[0]
		var b: Vector2 = l[1]
		var comp := a.distance_to(b)
		var dir := (b - a).normalized()
		var s := 0.0
		while s < comp:
			ci.draw_line(a + dir * s, a + dir * minf(s + traco, comp), c, larg, true)
			s += traco + vao


static func _rebite(ci: CanvasItem, p: Vector2, raio: float, c: Color) -> void:
	ci.draw_circle(p + Vector2(0.6, 0.8), raio, Color(0, 0, 0, 0.5))
	ci.draw_circle(p, raio, c.darkened(0.2))
	ci.draw_circle(p - Vector2(raio, raio) * 0.3, raio * 0.45, c.lightened(0.35))


static func _chapa(ci: CanvasItem, p: Vector2, t: float, c: Color, escuro: Color, contorno: Color) -> void:
	var pts := PackedVector2Array([p + Vector2(0, -t), p + Vector2(t, 0), p + Vector2(0, t), p + Vector2(-t, 0)])
	ci.draw_colored_polygon(pts, escuro)
	var pts2 := PackedVector2Array([p + Vector2(0, -t * 0.7), p + Vector2(t * 0.7, 0), p + Vector2(0, t * 0.7), p + Vector2(-t * 0.7, 0)])
	ci.draw_colored_polygon(pts2, c)
	pts.append(pts[0])
	ci.draw_polyline(pts, contorno, 1.5, true)


static func _cantoneira(ci: CanvasItem, r: Rect2, canto: Vector2, t: float, c: Color, contorno: Color) -> void:
	var sx := 1.0 if canto.x <= r.get_center().x else -1.0
	var sy := 1.0 if canto.y <= r.get_center().y else -1.0
	var pts := PackedVector2Array([canto, canto + Vector2(t * sx, 0), canto + Vector2(t * sx, 5 * sy), canto + Vector2(5 * sx, 5 * sy),
		canto + Vector2(5 * sx, t * sy), canto + Vector2(0, t * sy)])
	ci.draw_colored_polygon(pts, c)
	pts.append(pts[0])
	ci.draw_polyline(pts, contorno, 1.2, true)
	_rebite(ci, canto + Vector2(sx, sy) * 9.0, 2.2, c.lightened(0.15))


static func _titulo(ci: CanvasItem, r: Rect2, titulo: String, estilo: String, tam: int) -> void:
	var t := cores()
	var f := Config.fonte_titulo
	var w := f.get_string_size(titulo, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x
	var cx := r.position.x + r.size.x * 0.5
	var y := r.position.y + 42.0
	match estilo:
		"couro":
			# fita de pergaminho com as pontas cortadas
			var placa := Rect2(cx - w * 0.5 - 34, r.position.y + 14, w + 68, 38)
			var p := PackedVector2Array([placa.position, Vector2(placa.end.x, placa.position.y), Vector2(placa.end.x - 12, placa.get_center().y),
				placa.end, Vector2(placa.position.x, placa.end.y), Vector2(placa.position.x + 12, placa.get_center().y)])
			var tex := textura("pergaminho")
			var uvs := PackedVector2Array()
			for v in p:
				uvs.append((v - placa.position) / Vector2(TAM, TAM))
			ci.draw_polygon(p, PackedColorArray([Color.WHITE]), uvs, tex)
			p.append(p[0])
			ci.draw_polyline(p, Color(t["contorno"]), 2.0, true)
			ci.draw_string(f, Vector2(cx - w * 0.5, y), titulo, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, Color("4a2a14"))
		"ferro", "bronze":
			var placa2 := Rect2(cx - w * 0.5 - 26, r.position.y + 13, w + 52, 40)
			var tex2 := textura("ferro" if estilo == "ferro" else "bronze")
			ci.draw_texture_rect(tex2, placa2, true)
			ci.draw_rect(placa2, t["contorno"], false, 2.0)
			ci.draw_rect(placa2.grow(-3), Color(t["acento"], 0.6), false, 1.0)
			for canto: Vector2 in [placa2.position + Vector2(8, 8), Vector2(placa2.end.x - 8, placa2.position.y + 8), placa2.end - Vector2(8, 8), Vector2(placa2.position.x + 8, placa2.end.y - 8)]:
				_rebite(ci, canto, 2.4, t["acento"])
			var ct: Color = t["titulo"]
			ci.draw_string_outline(f, Vector2(cx - w * 0.5, y), titulo, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, 4, Color(0, 0, 0, 0.6))
			ci.draw_string(f, Vector2(cx - w * 0.5, y), titulo, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, ct)
		_:
			ci.draw_string(f, Vector2(cx - w * 0.5, y), titulo, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, Color("f0dca8"))
			ci.draw_line(Vector2(cx - w * 0.5 - 150, y - 9), Vector2(cx - w * 0.5 - 18, y - 9), Color("8c6a2c"), 1.5)
			ci.draw_line(Vector2(cx + w * 0.5 + 18, y - 9), Vector2(cx + w * 0.5 + 150, y - 9), Color("8c6a2c"), 1.5)
			Hud.losango(ci, Vector2(cx - w * 0.5 - 12, y - 9), 4.5, Color("e2c27a"), Color("3a2a0c"))
			Hud.losango(ci, Vector2(cx + w * 0.5 + 12, y - 9), 4.5, Color("e2c27a"), Color("3a2a0c"))
	ci.draw_line(Vector2(r.position.x + 24, r.position.y + 58), Vector2(r.end.x - 24, r.position.y + 58), Color(t["acento_escuro"], 0.6), 1.0)


# ---------------------------------------------------------------- botões

## Caixa de botão do tema (couro, ferro, madeira; o clássico é liso).
static func caixa_botao(estado: String) -> StyleBox:
	var t := cores()
	var estilo := str(t.get("estilo", "classico"))
	var nome_tex := str(t.get("textura_botao", ""))
	if nome_tex == "" or estilo == "classico":
		return null
	var s := StyleBoxTexture.new()
	s.texture = _textura_botao(nome_tex)
	s.texture_margin_left = 5
	s.texture_margin_right = 5
	s.texture_margin_top = 5
	s.texture_margin_bottom = 5
	s.axis_stretch_horizontal = StyleBoxTexture.AXIS_STRETCH_MODE_TILE
	s.axis_stretch_vertical = StyleBoxTexture.AXIS_STRETCH_MODE_TILE
	s.content_margin_left = 10
	s.content_margin_right = 10
	s.content_margin_top = 6
	s.content_margin_bottom = 6
	match estado:
		"hover":
			s.modulate_color = Color(1.25, 1.2, 1.12)
		"pressed":
			s.modulate_color = Color(0.85, 0.8, 0.75)
		"disabled":
			s.modulate_color = Color(0.55, 0.55, 0.55, 0.8)
		_:
			s.modulate_color = Color(1, 1, 1)
	return s


## Um pedaço da textura com a borda já desenhada (para o botão esticar sem
## estragar a borda).
static func _textura_botao(nome: String) -> Texture2D:
	var chave := "botao_" + nome
	if _tex.has(chave):
		return _tex[chave]
	var t := cores()
	var base := (textura(nome) as ImageTexture).get_image()
	var img := base.get_region(Rect2i(0, 0, 64, 64))
	img.convert(Image.FORMAT_RGBA8)
	var escuro: Color = t["contorno"]
	var claro: Color = Color(t["acento"])
	for i in 64:
		for k in 2:
			img.set_pixel(i, k, escuro)
			img.set_pixel(i, 63 - k, escuro)
			img.set_pixel(k, i, escuro)
			img.set_pixel(63 - k, i, escuro)
		if i > 2 and i < 61:
			img.set_pixel(i, 2, claro.darkened(0.2))
			img.set_pixel(2, i, claro.darkened(0.2))
			img.set_pixel(i, 61, Color(0, 0, 0, 0.6))
			img.set_pixel(61, i, Color(0, 0, 0, 0.6))
	var tx := ImageTexture.create_from_image(img)
	_tex[chave] = tx
	return tx


## Esquece as texturas (o tema mudou).
static func esquecer() -> void:
	_tex.clear()
