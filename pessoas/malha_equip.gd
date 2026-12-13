class_name MalhaEquip
extends RefCounted
## Construtor de malhas low poly para o equipamento no corpo (elmo, peitoral,
## ombreira, manopla, capa…). Faces chapadas, normal para fora calculada por
## triângulo (cada forma diz um ponto de dentro), no espaço do esqueleto.

var st := SurfaceTool.new()
var _n := 0


func _init() -> void:
	st.begin(Mesh.PRIMITIVE_TRIANGLES)


func tri(a: Vector3, b: Vector3, c: Vector3, dentro: Vector3) -> void:
	var n := (b - a).cross(c - a)
	if n.length_squared() < 1e-12:
		return
	if n.dot((a + b + c) / 3.0 - dentro) < 0.0:
		var t := b
		b = c
		c = t
		n = -n
	n = n.normalized()
	# o Godot desenha a frente no sentido horário: a, c, b
	st.set_normal(n)
	st.add_vertex(a)
	st.set_normal(n)
	st.add_vertex(c)
	st.set_normal(n)
	st.add_vertex(b)
	_n += 1


func quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, dentro: Vector3) -> void:
	tri(a, b, c, dentro)
	tri(a, c, d, dentro)


## Folha de dois lados (capa): grade de pontos [linha][coluna].
func folha(g: Array, lado_de_tras: Vector3) -> void:
	for i in g.size() - 1:
		var l0: Array = g[i]
		var l1: Array = g[i + 1]
		for j in l0.size() - 1:
			var a: Vector3 = l0[j]
			var b: Vector3 = l0[j + 1]
			var c: Vector3 = l1[j + 1]
			var d: Vector3 = l1[j]
			var meio := (a + b + c + d) / 4.0
			quad(a, b, c, d, meio + lado_de_tras * 0.05)
			quad(a, b, c, d, meio - lado_de_tras * 0.05)


## Anel elíptico: centro, eixos u e v, raios.
static func anel(c: Vector3, u: Vector3, v: Vector3, ru: float, rv: float, lados: int, giro := 0.0) -> Array:
	var r: Array = []
	for i in lados:
		var a := TAU * float(i) / float(lados) + giro
		r.append(c + u * cos(a) * ru + v * sin(a) * rv)
	return r


## Tubo por anéis [{c, ru, rv}] com os mesmos eixos u, v (casca aberta, ou com tampas).
func tubo(aneis: Array, u: Vector3, v: Vector3, lados: int, tampa_ini := false, tampa_fim := false, giro := 0.0) -> void:
	var pts: Array = []
	for an: Dictionary in aneis:
		pts.append(anel(an["c"], u, v, float(an["ru"]), float(an["rv"]), lados, giro))
	for i in pts.size() - 1:
		var p0: Array = pts[i]
		var p1: Array = pts[i + 1]
		var dentro: Vector3 = ((aneis[i] as Dictionary)["c"] + (aneis[i + 1] as Dictionary)["c"]) * 0.5
		for j in lados:
			var k := (j + 1) % lados
			quad(p0[j], p0[k], p1[k], p1[j], dentro)
	if tampa_ini:
		_tampa(pts[0], (aneis[0] as Dictionary)["c"], (aneis[1] as Dictionary)["c"])
	if tampa_fim:
		var n := aneis.size()
		_tampa(pts[n - 1], (aneis[n - 1] as Dictionary)["c"], (aneis[n - 2] as Dictionary)["c"])


func _tampa(pts: Array, c: Vector3, dentro: Vector3) -> void:
	for j in pts.size():
		tri(c, pts[j], pts[(j + 1) % pts.size()], dentro)


## Faixa curva entre dois arcos (aba do elmo, saia): ângulos em graus, em
## volta do eixo, de a0 a a1 (u = 0°, v = 90°).
func faixa(c0: Vector3, c1: Vector3, u: Vector3, v: Vector3, ru0: float, rv0: float, ru1: float, rv1: float, a0: float, a1: float, seg := 8) -> void:
	var dentro := (c0 + c1) * 0.5
	for i in seg:
		var t0 := deg_to_rad(lerpf(a0, a1, float(i) / float(seg)))
		var t1 := deg_to_rad(lerpf(a0, a1, float(i + 1) / float(seg)))
		var p00 := c0 + u * cos(t0) * ru0 + v * sin(t0) * rv0
		var p01 := c0 + u * cos(t1) * ru0 + v * sin(t1) * rv0
		var p10 := c1 + u * cos(t0) * ru1 + v * sin(t0) * rv1
		var p11 := c1 + u * cos(t1) * ru1 + v * sin(t1) * rv1
		quad(p00, p01, p11, p10, dentro)
		quad(p00, p01, p11, p10, dentro + (p00 - dentro) * 2.2)   # dois lados


## Domo (meia esfera achatada): w é o "para cima" do domo. lat_ini < 0 desce
## abaixo do equador (−0.5 = até 45° abaixo).
func domo(c: Vector3, u: Vector3, v: Vector3, w: Vector3, ru: float, rv: float, rw: float, lados := 10, aneis := 5, lat_ini := 0.0) -> void:
	var linhas: Array = []
	for i in aneis + 1:
		var lat := lerpf(lat_ini, 1.0, float(i) / float(aneis)) * PI * 0.5
		var l: Array = []
		for j in lados:
			var lon := TAU * float(j) / float(lados)
			l.append(c + u * cos(lat) * cos(lon) * ru + v * cos(lat) * sin(lon) * rv + w * sin(lat) * rw)
		linhas.append(l)
	var dentro := c - w * rw * 0.2
	for i in aneis:
		var a0: Array = linhas[i]
		var a1: Array = linhas[i + 1]
		for j in lados:
			var k := (j + 1) % lados
			if i == aneis - 1:
				tri(a0[j], a0[k], a1[0], dentro)   # o topo é um ponto só
			else:
				quad(a0[j], a0[k], a1[k], a1[j], dentro)


## Caixa (afina < 1 estreita o lado de cima, em w).
func caixa(c: Vector3, u: Vector3, v: Vector3, w: Vector3, hu: float, hv: float, hw: float, afina := 1.0) -> void:
	var p: Array = []
	for sw: float in [-1.0, 1.0]:
		var f := afina if sw > 0.0 else 1.0
		for su: float in [-1.0, 1.0]:
			for sv: float in [-1.0, 1.0]:
				p.append(c + u * su * hu * f + v * sv * hv * f + w * sw * hw)
	# índices: [w][u][v] -> w*4 + u*2 + v
	var faces := [[0, 1, 3, 2], [4, 5, 7, 6], [0, 1, 5, 4], [2, 3, 7, 6], [0, 2, 6, 4], [1, 3, 7, 5]]
	for fc: Array in faces:
		quad(p[fc[0]], p[fc[1]], p[fc[2]], p[fc[3]], c)


## Disco grosso (escudo redondo): face para w.
func disco(c: Vector3, u: Vector3, v: Vector3, w: Vector3, r: float, alt: float, lados := 12) -> void:
	tubo([{"c": c - w * alt * 0.5, "ru": r, "rv": r}, {"c": c + w * alt * 0.5, "ru": r, "rv": r}], u, v, lados, true, true)


## Rosca (anel do dedo, cordão, aro): em volta do eixo w.
func toro(c: Vector3, u: Vector3, v: Vector3, w: Vector3, raio: float, grossura: float, lados := 10, seg := 4) -> void:
	for i in lados:
		var a0 := TAU * float(i) / float(lados)
		var a1 := TAU * float(i + 1) / float(lados)
		var d0 := u * cos(a0) + v * sin(a0)
		var d1 := u * cos(a1) + v * sin(a1)
		var c0 := c + d0 * raio
		var c1 := c + d1 * raio
		for j in seg:
			var b0 := TAU * float(j) / float(seg)
			var b1 := TAU * float(j + 1) / float(seg)
			var p00 := c0 + (d0 * cos(b0) + w * sin(b0)) * grossura
			var p01 := c0 + (d0 * cos(b1) + w * sin(b1)) * grossura
			var p10 := c1 + (d1 * cos(b0) + w * sin(b0)) * grossura
			var p11 := c1 + (d1 * cos(b1) + w * sin(b1)) * grossura
			quad(p00, p10, p11, p01, (c0 + c1) * 0.5)


## Gema (octaedro alongado).
func gema(c: Vector3, u: Vector3, v: Vector3, w: Vector3, r: float) -> void:
	var cima := c + w * r * 1.4
	var baixo := c - w * r * 1.4
	var m: Array = [c + u * r, c + v * r, c - u * r, c - v * r]
	for i in 4:
		tri(cima, m[i], m[(i + 1) % 4], c)
		tri(baixo, m[i], m[(i + 1) % 4], c)


## Chifre (cone torto) da base b, apontando para dir.
func chifre(b: Vector3, dir: Vector3, curva: Vector3, r: float, comp: float, lados := 6, seg := 4) -> void:
	var aneis: Array = []
	var u := dir.cross(Vector3.FORWARD if absf(dir.dot(Vector3.FORWARD)) < 0.9 else Vector3.RIGHT).normalized()
	var v := dir.cross(u).normalized()
	var p := b
	var d := dir
	for i in seg + 1:
		aneis.append({"c": p, "ru": r * (1.0 - float(i) / float(seg + 1)), "rv": r * (1.0 - float(i) / float(seg + 1))})
		d = (d + curva * 0.35).normalized()
		p += d * comp / float(seg)
	tubo(aneis, u, v, lados, true, true)


func vazio() -> bool:
	return _n == 0


func malha() -> ArrayMesh:
	return st.commit()
