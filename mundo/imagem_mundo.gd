class_name ImagemMundo
extends RefCounted
## Desenha o mundo inteiro visto de cima, como um mapa pintado (relevo com
## sombra, água, areia, grama, pedra e neve). Roda numa thread quando o jogo
## começa; o mapa do mundo usa a imagem pronta.

const RES := 512

var imagem: Image
var _tarefa := -1
var _dados: DadosTerreno


func comecar(d: DadosTerreno) -> void:
	_dados = d
	_tarefa = WorkerThreadPool.add_task(_gerar, false, "mapa do mundo")


func pronta() -> bool:
	if imagem != null:
		return true
	if _tarefa >= 0 and WorkerThreadPool.is_task_completed(_tarefa):
		WorkerThreadPool.wait_for_task_completion(_tarefa)
		_tarefa = -1
	return imagem != null


## Espera terminar (quando a thread ainda está no meio).
func esperar() -> void:
	if _tarefa >= 0:
		WorkerThreadPool.wait_for_task_completion(_tarefa)
		_tarefa = -1


func _gerar() -> void:
	imagem = ImagemMundo.desenhar(_dados, RES)


static func desenhar(d: DadosTerreno, res: int) -> Image:
	var passo := float(d.tamanho) / res
	var alt := PackedFloat32Array()
	alt.resize(res * res)
	for j in res:
		for i in res:
			var x := (i + 0.5) * passo
			var z := (j + 0.5) * passo
			var c := d.pedaco_de(x, z)
			alt[j * res + i] = d.altura(x, z) if d.edicoes.has(c) else d.altura_base(x, z)
	var img := Image.create(res, res, false, Image.FORMAT_RGB8)
	var luz := Vector3(-0.6, 0.75, -0.45).normalized()
	var mar := d.nivel_mar
	var grama1 := Color("5f8f45")
	var grama2 := Color("86a356")
	var mato := Color("4c7a3a")
	var pedra := Color("8d8478")
	var neve := Color("eef0ec")
	var areia := Color("d8c693")
	var raso := Color("6fb0bd")
	var fundo := Color("21507a")
	for j in res:
		for i in res:
			var h := alt[j * res + i]
			var hl := alt[j * res + maxi(i - 1, 0)]
			var hr := alt[j * res + mini(i + 1, res - 1)]
			var hu := alt[maxi(j - 1, 0) * res + i]
			var hd := alt[mini(j + 1, res - 1) * res + i]
			var n := Vector3(hl - hr, 2.0 * passo, hu - hd).normalized()
			var inc := 1.0 - n.y
			var cor: Color
			if h < mar:
				var prof := clampf((mar - h) / 18.0, 0.0, 1.0)
				cor = raso.lerp(fundo, sqrt(prof))
				# borda da costa um pouco mais clara
				if maxf(maxf(hl, hr), maxf(hu, hd)) >= mar:
					cor = cor.lerp(Color("cfe6e0"), 0.35)
			else:
				var sobe := h - mar
				var t := clampf(sobe / 60.0, 0.0, 1.0)
				cor = mato.lerp(grama1, clampf(sobe / 8.0, 0.0, 1.0)).lerp(grama2, t * 0.7)
				if not d.biomas.is_empty():
					var mb := d.mistura_bioma((i + 0.5) * passo, (j + 0.5) * passo, h)
					var gb := Color(mb[0], mb[1], mb[2]).linear_to_srgb()
					cor = gb.lightened(0.08).lerp(gb.darkened(0.08), clampf(sobe / 40.0, 0.0, 1.0))
					cor = cor.lerp(Color("8a6a46"), clampf(mb[3], 0.0, 1.0) * 0.5)
					cor = cor.lerp(areia, clampf(mb[5], 0.0, 1.0) * 0.8)
					cor = cor.lerp(neve, clampf(mb[6], 0.0, 1.0))
				cor = cor.lerp(areia, clampf(1.0 - sobe / 1.6, 0.0, 1.0))
				cor = cor.lerp(pedra, clampf((inc - 0.12) * 6.0, 0.0, 1.0) * 0.85)
				cor = cor.lerp(pedra, clampf((h - 70.0) / 25.0, 0.0, 1.0) * 0.6)
				cor = cor.lerp(neve, clampf((h - 95.0) / 14.0, 0.0, 1.0))
				var sombra := clampf(n.dot(luz), 0.0, 1.0)
				cor = cor * (0.62 + 0.55 * sombra)
				# curvas de nível bem leves (a cada 20 m)
				var nivel := fposmod(h, 20.0)
				if nivel < 0.9 and sobe > 3.0:
					cor = cor.darkened(0.12)
			cor.a = 1.0
			img.set_pixel(i, j, cor)
	return img


## Mapa topográfico: cores por altitude, curvas de nível (a cada `curva` m, mais
## fortes a cada 5), água, rios, estradas e o contorno das regiões.
static func topografico(d: DadosTerreno, res: int, curva := 10.0) -> Image:
	var passo := float(d.tamanho) / res
	var alt := PackedFloat32Array()
	alt.resize(res * res)
	for j in res:
		for i in res:
			alt[j * res + i] = d.altura((i + 0.5) * passo, (j + 0.5) * passo)
	var img := Image.create(res, res, false, Image.FORMAT_RGB8)
	var faixas := [[0.0, Color("9cc58a")], [15.0, Color("c8d996")], [40.0, Color("e6d9a0")], [80.0, Color("cfa878")],
		[130.0, Color("a98e72")], [180.0, Color("f2f2ee")]]
	var mar := d.nivel_mar
	for j in res:
		for i in res:
			var h := alt[j * res + i]
			var cor: Color
			if h < mar:
				cor = Color("b9dcef").lerp(Color("5d9ccc"), clampf((mar - h) / 20.0, 0.0, 1.0))
			else:
				var s := h - mar
				cor = faixas[faixas.size() - 1][1]
				for k in faixas.size() - 1:
					if s < float(faixas[k + 1][0]):
						var t := (s - float(faixas[k][0])) / (float(faixas[k + 1][0]) - float(faixas[k][0]))
						cor = (faixas[k][1] as Color).lerp(faixas[k + 1][1], clampf(t, 0.0, 1.0))
						break
				# curvas de nível: troca de faixa entre vizinhos
				var b := floorf(h / curva)
				var hr := alt[j * res + mini(i + 1, res - 1)]
				var hd := alt[mini(j + 1, res - 1) * res + i]
				if floorf(hr / curva) != b or floorf(hd / curva) != b:
					var mestra := int(maxf(b, floorf(maxf(hr, hd) / curva))) % 5 == 0
					cor = cor.lerp(Color("6b4a2a"), 0.75 if mestra else 0.4)
			img.set_pixel(i, j, cor)
	var escala := float(res) / d.tamanho
	for r: Dictionary in Registro.todos("rios"):
		var c: Array = r.get("curva", [])
		for k in range(1, c.size()):
			_linha(img, Vector2(float(c[k - 1][0]), float(c[k - 1][2])) * escala, Vector2(float(c[k][0]), float(c[k][2])) * escala, Color("3d7fc0"), maxf(1.0, float(r.get("largura", 6.0)) * escala))
	for e: Dictionary in Registro.todos("estradas"):
		var pts: Array = e.get("pontos", [])
		for k in range(1, pts.size()):
			_linha(img, Vector2(float(pts[k - 1][0]), float(pts[k - 1][1])) * escala, Vector2(float(pts[k][0]), float(pts[k][1])) * escala, Color("7a4a2a"), 1.0)
	for g: Dictionary in Registro.todos("regioes"):
		var area: Array = g.get("area", [])
		for k in area.size():
			var a: Array = area[k]
			var b2: Array = area[(k + 1) % area.size()]
			_linha(img, Vector2(float(a[0]), float(a[1])) * escala, Vector2(float(b2[0]), float(b2[1])) * escala, Color("a03030") if bool(g.get("intocavel", false)) else Color("503070"), 1.0)
	for l: Dictionary in Registro.todos("lagos"):
		var cc: Array = l.get("centro", [0, 0])
		var raio := float(l.get("raio", 5.0)) * escala
		for jj in range(int(float(cc[1]) * escala - raio), int(float(cc[1]) * escala + raio) + 1):
			for ii in range(int(float(cc[0]) * escala - raio), int(float(cc[0]) * escala + raio) + 1):
				if ii >= 0 and jj >= 0 and ii < res and jj < res and Vector2(ii - float(cc[0]) * escala, jj - float(cc[1]) * escala).length() <= raio:
					img.set_pixel(ii, jj, Color("5d9ccc"))
	return img


static func _linha(img: Image, a: Vector2, b: Vector2, cor: Color, larg: float) -> void:
	var n := maxi(1, int(a.distance_to(b) * 2.0))
	var r := int(ceil(larg * 0.5)) - 1
	for k in n + 1:
		var p := a.lerp(b, float(k) / n)
		for oy in range(-r, r + 1):
			for ox in range(-r, r + 1):
				var x := int(p.x) + ox
				var y := int(p.y) + oy
				if x >= 0 and y >= 0 and x < img.get_width() and y < img.get_height():
					img.set_pixel(x, y, cor)


## Mapa de biomas, calor ou umidade do mundo todo (o editor mostra as fronteiras).
static func mapa_clima(d: DadosTerreno, res: int, modo: String) -> Image:
	var passo := float(d.tamanho) / res
	var img := Image.create(res, res, false, Image.FORMAT_RGB8)
	var luz := Vector3(-0.6, 0.75, -0.45).normalized()
	var ultimo := -1
	for j in res:
		for i in res:
			var x := (i + 0.5) * passo
			var z := (j + 0.5) * passo
			var h := d.altura(x, z)
			var cor: Color
			if h < d.nivel_mar:
				cor = Color("3f6f9a")
			elif modo == "biomas":
				var w := d.pesos_bioma(x, z, h)
				var melhor := 0
				for k in w.size():
					if w[k] > w[melhor]:
						melhor = k
				cor = Color.html(str((d.biomas[melhor] as Dictionary).get("grama", "5c8a45")))
				if i > 0 and melhor != ultimo:
					cor = cor.darkened(0.45)
				ultimo = melhor
			else:
				var c := d.clima_em(x, z, h)
				cor = Color(0.1, 0.3, 1.0).lerp(Color(1.0, 0.25, 0.05), c.x) if modo == "temperatura" else Color(0.75, 0.55, 0.25).lerp(Color(0.1, 0.45, 1.0), c.y)
			if h >= d.nivel_mar:
				var n := d.normal(x, z)
				cor = cor * (0.75 + 0.35 * clampf(n.dot(luz), 0.0, 1.0))
			cor.a = 1.0
			img.set_pixel(i, j, cor)
	return img
