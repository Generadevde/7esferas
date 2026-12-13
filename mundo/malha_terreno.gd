class_name MalhaTerreno
extends RefCounted
## Monta a malha de um pedaço do chão (roda em thread).
## Vértice: posição local ao pedaço, normal, COLOR = pintura (terra, pedra, areia, neve),
## UV = grama do bioma (r, g), UV2 = (b da grama, temperatura e umidade juntas).
## Uma "saia" desce em volta do pedaço para esconder frestas entre níveis de detalhe.


static func arrays(dados: DadosTerreno, c: Vector2i, passo: int) -> Array:
	var n := DadosTerreno.PEDACO / passo + 1
	var g := dados.grade(c, passo)
	var w := n + 2
	var vs := PackedVector3Array()
	var ns := PackedVector3Array()
	var cs := PackedColorArray()
	var uv := PackedVector2Array()
	var uv2 := PackedVector2Array()
	var cs2 := PackedFloat32Array()   # CUSTOM0: lama, cascalho, musgo, cinzas
	var idx := PackedInt32Array()
	vs.resize(n * n)
	ns.resize(n * n)
	cs.resize(n * n)
	uv.resize(n * n)
	uv2.resize(n * n)
	cs2.resize(n * n * 4)
	var x0 := c.x * DadosTerreno.PEDACO
	var z0 := c.y * DadosTerreno.PEDACO
	for j in n:
		for i in n:
			var gi := (j + 1) * w + (i + 1)
			var h := g[gi]
			var hl := g[gi - 1]
			var hr := g[gi + 1]
			var hd := g[gi - w]
			var hu := g[gi + w]
			var nrm := Vector3(hl - hr, 2.0 * passo, hd - hu).normalized()
			var k := j * n + i
			vs[k] = Vector3(i * passo, h, j * passo)
			ns[k] = nrm
			var vx := x0 + i * passo
			var vz := z0 + j * passo
			var mis := dados.mistura_bioma(vx, vz, h)
			var p := dados.pintura_vertice(vx, vz, h, 1.0 - nrm.y, mis)
			cs[k] = Color(p[0], p[1], p[2], p[3])
			for ch2 in 4:
				cs2[k * 4 + ch2] = p[4 + ch2]
			var cl := dados.clima_em(vx, vz, h)
			uv[k] = Vector2(mis[0], mis[1])
			uv2[k] = Vector2(mis[2], floorf(cl.x * 255.0) + cl.y * 0.999)
	for j in n - 1:
		for i in n - 1:
			var a := j * n + i
			var b := a + 1
			var d := a + n
			var e := d + 1
			# diagonal de (i+1, j) a (i, j+1), igual a DadosTerreno.altura()
			idx.append_array([a, b, d, b, e, d])
	# saia
	var queda := 2.0 + passo * 1.5
	var borda: Array = []
	for i in n:
		borda.append(i)                       # j = 0
	for j in range(1, n):
		borda.append(j * n + (n - 1))         # i = n-1
	for i in range(n - 2, -1, -1):
		borda.append((n - 1) * n + i)         # j = n-1
	for j in range(n - 2, 0, -1):
		borda.append(j * n)                   # i = 0
	var base := vs.size()
	for k2: int in borda:
		vs.append(vs[k2] - Vector3(0, queda, 0))
		ns.append(ns[k2])
		cs.append(cs[k2])
		uv.append(uv[k2])
		uv2.append(uv2[k2])
		cs2.append_array(cs2.slice(k2 * 4, k2 * 4 + 4))
	var nb := borda.size()
	for t in nb:
		var a2: int = borda[t]
		var b2: int = borda[(t + 1) % nb]
		var a3 := base + t
		var b3 := base + (t + 1) % nb
		idx.append_array([a2, a3, b2, b2, a3, b3])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = vs
	arr[Mesh.ARRAY_NORMAL] = ns
	arr[Mesh.ARRAY_COLOR] = cs
	arr[Mesh.ARRAY_TEX_UV] = uv
	arr[Mesh.ARRAY_TEX_UV2] = uv2
	arr[Mesh.ARRAY_CUSTOM0] = cs2
	arr[Mesh.ARRAY_INDEX] = idx
	return arr


## Formato da malha (a camada 2 da pintura vai em CUSTOM0, 4 floats por vértice).
const FORMATO := Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT
