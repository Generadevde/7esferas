class_name MalhaTerreno
extends RefCounted
## Monta a malha de um pedaço do chão (roda em thread).
## Vértice: posição local ao pedaço, normal, COLOR = pintura (terra, pedra, areia, neve).
## Uma "saia" desce em volta do pedaço para esconder frestas entre níveis de detalhe.


static func arrays(dados: DadosTerreno, c: Vector2i, passo: int) -> Array:
	var n := DadosTerreno.PEDACO / passo + 1
	var g := dados.grade(c, passo)
	var w := n + 2
	var vs := PackedVector3Array()
	var ns := PackedVector3Array()
	var cs := PackedColorArray()
	var idx := PackedInt32Array()
	vs.resize(n * n)
	ns.resize(n * n)
	cs.resize(n * n)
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
			var p := dados.pintura_vertice(x0 + i * passo, z0 + j * passo, h, 1.0 - nrm.y)
			cs[k] = Color(p[0], p[1], p[2], p[3])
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
	arr[Mesh.ARRAY_INDEX] = idx
	return arr
