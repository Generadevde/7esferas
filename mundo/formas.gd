class_name Formas
extends RefCounted
## Malhas low poly feitas por código (árvores, arbustos, pedras), com cor no vértice.
## A base da malha fica em y = 0, no centro.

static var _cache := {}


static func planta(def: Dictionary, variante := 0) -> ArrayMesh:
	var chave := "%s#%d#%s" % [def.get("id", "?"), variante, str(def.get("cores", {})).hash()]
	if _cache.has(chave):
		return _cache[chave]
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(chave)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var cores: Dictionary = def.get("cores", {})
	var tronco := Color(str(cores.get("tronco", "5a3e2a")))
	var folhas: Array = cores.get("folhas", ["4a7d38"])
	var fc: Array[Color] = []
	for f: Variant in folhas:
		fc.append(Color(str(f)))
	match str(def.get("forma", "copa")):
		"pinheiro":
			_pinheiro(st, rng, tronco, fc)
		"copa":
			_copa(st, rng, tronco, fc)
		"arbusto":
			_arbusto(st, rng, fc)
		"pedra":
			_pedra(st, rng, fc)
		_:
			_copa(st, rng, tronco, fc)
	var m := st.commit()
	_cache[chave] = m
	return m


## Altura natural da malha (para escalar até a altura pedida).
static func altura_natural(def: Dictionary) -> float:
	match str(def.get("forma", "copa")):
		"pinheiro": return 6.0
		"copa": return 4.6
		"arbusto": return 1.0
		"pedra": return 1.0
	return 4.0


static func tri(st: SurfaceTool, a: Vector3, b: Vector3, d: Vector3, cor: Color, centro: Vector3) -> void:
	var nrm := (b - a).cross(d - a).normalized()
	if nrm.dot((a + b + d) / 3.0 - centro) < 0:
		nrm = -nrm
	for v: Vector3 in [a, b, d]:
		st.set_color(cor)
		st.set_normal(nrm)
		st.add_vertex(v)


static func cone(st: SurfaceTool, rng: RandomNumberGenerator, base: Vector3, r: float, h: float, lados: int, cor: Color, varia := 0.0, fundo := true) -> void:
	var topo := base + Vector3(rng.randf_range(-varia, varia), h, rng.randf_range(-varia, varia))
	var centro := base + Vector3(0, h * 0.35, 0)
	var pts: Array[Vector3] = []
	for k in lados:
		var ang := TAU * k / lados + rng.randf_range(-0.15, 0.15)
		pts.append(base + Vector3(cos(ang), 0, sin(ang)) * r * rng.randf_range(0.85, 1.1))
	for k in lados:
		var c2 := cor.lightened(rng.randf_range(-0.05, 0.08))
		tri(st, pts[k], pts[(k + 1) % lados], topo, c2, centro)
		if fundo:
			tri(st, pts[k], pts[(k + 1) % lados], base, cor.darkened(0.35), centro)


static func bola(st: SurfaceTool, rng: RandomNumberGenerator, centro: Vector3, raio: Vector3, cor: Color, jitter := 0.18, subdividir := true) -> void:
	var t := (1.0 + sqrt(5.0)) / 2.0
	var vs := [Vector3(-1, t, 0), Vector3(1, t, 0), Vector3(-1, -t, 0), Vector3(1, -t, 0), Vector3(0, -1, t), Vector3(0, 1, t),
		Vector3(0, -1, -t), Vector3(0, 1, -t), Vector3(t, 0, -1), Vector3(t, 0, 1), Vector3(-t, 0, -1), Vector3(-t, 0, 1)]
	var fs := [[0, 11, 5], [0, 5, 1], [0, 1, 7], [0, 7, 10], [0, 10, 11], [1, 5, 9], [5, 11, 4], [11, 10, 2], [10, 7, 6], [7, 1, 8],
		[3, 9, 4], [3, 4, 2], [3, 2, 6], [3, 6, 8], [3, 8, 9], [4, 9, 5], [2, 4, 11], [6, 2, 10], [8, 6, 7], [9, 8, 1]]
	var pos: Array = []
	for v: Vector3 in vs:
		pos.append(v.normalized())
	var faces: Array = fs
	if subdividir:
		var meio := {}
		var f2: Array = []
		for f: Array in fs:
			var m: Array = []
			for e: Array in [[f[0], f[1]], [f[1], f[2]], [f[2], f[0]]]:
				var k := "%d_%d" % [mini(e[0], e[1]), maxi(e[0], e[1])]
				if not meio.has(k):
					pos.append(((pos[e[0]] as Vector3) + (pos[e[1]] as Vector3)).normalized())
					meio[k] = pos.size() - 1
				m.append(meio[k])
			f2.append_array([[f[0], m[0], m[2]], [f[1], m[1], m[0]], [f[2], m[2], m[1]], [m[0], m[1], m[2]]])
		faces = f2
	var final: Array = []
	for p: Vector3 in pos:
		final.append(centro + p * raio * rng.randf_range(1.0 - jitter, 1.0 + jitter))
	for f: Array in faces:
		var luz := ((final[f[0]] as Vector3).y - centro.y) / maxf(raio.y, 0.01)
		tri(st, final[f[0]], final[f[1]], final[f[2]], cor.lightened(clampf(luz * 0.08, -0.1, 0.1) + rng.randf_range(-0.05, 0.06)), centro)


static func _pinheiro(st: SurfaceTool, rng: RandomNumberGenerator, tronco: Color, fc: Array[Color]) -> void:
	var h := 6.0
	cone(st, rng, Vector3.ZERO, 0.24, h * 0.4, 6, tronco, 0.0, false)
	var camadas := 3 + rng.randi() % 2
	for k in camadas:
		var y := h * (0.2 + k * 0.62 / camadas)
		var r := (1.75 - k * 1.15 / camadas) * rng.randf_range(0.9, 1.1)
		cone(st, rng, Vector3(0, y, 0), r, h * 0.42, 7, fc[k % fc.size()], 0.12)


static func _copa(st: SurfaceTool, rng: RandomNumberGenerator, tronco: Color, fc: Array[Color]) -> void:
	var h := 3.0
	cone(st, rng, Vector3.ZERO, 0.27, h + 0.6, 6, tronco, 0.0, false)
	bola(st, rng, Vector3(0, h + 0.2, 0), Vector3(1.75, 1.35, 1.75), fc[0])
	bola(st, rng, Vector3(rng.randf_range(-0.7, 0.7), h + 0.95, rng.randf_range(-0.7, 0.7)), Vector3(1.2, 1.0, 1.2), fc[1 % fc.size()])
	if rng.randf() < 0.6:
		bola(st, rng, Vector3(rng.randf_range(-1.0, 1.0), h - 0.2, rng.randf_range(-1.0, 1.0)), Vector3(0.95, 0.8, 0.95), fc[2 % fc.size()])


static func _arbusto(st: SurfaceTool, rng: RandomNumberGenerator, fc: Array[Color]) -> void:
	bola(st, rng, Vector3(0, 0.45, 0), Vector3(0.75, 0.55, 0.75), fc[0], 0.22, false)
	bola(st, rng, Vector3(rng.randf_range(-0.4, 0.4), 0.55, rng.randf_range(-0.4, 0.4)), Vector3(0.5, 0.45, 0.5), fc[1 % fc.size()], 0.22, false)


static func _pedra(st: SurfaceTool, rng: RandomNumberGenerator, fc: Array[Color]) -> void:
	bola(st, rng, Vector3(0, 0.3, 0), Vector3(0.9, 0.6, 0.75), fc[0], 0.25)


## Tufo de capim: várias lâminas finas em volta do centro.
static func tufo_capim(laminas := 7) -> ArrayMesh:
	var chave := "capim#%d" % laminas
	if _cache.has(chave):
		return _cache[chave]
	var rng := RandomNumberGenerator.new()
	rng.seed = 99
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in laminas:
		var ang := rng.randf() * TAU
		var lado := Vector3(cos(ang), 0, sin(ang)) * 0.022
		var off := Vector3(rng.randf_range(-0.16, 0.16), 0, rng.randf_range(-0.16, 0.16))
		var alt := rng.randf_range(0.6, 1.0)
		var dobra := Vector3(rng.randf_range(-0.12, 0.12), 0, rng.randf_range(-0.12, 0.12))
		var meio := off + dobra * 0.4 + Vector3(0, alt * 0.5, 0)
		var topo := off + dobra + Vector3(0, alt, 0)
		var base_c := Color(0.55, 0.55, 0.55)
		var meio_c := Color(0.85, 0.85, 0.85)
		var topo_c := Color(1.08, 1.08, 1.0)
		for tri3: Array in [[off - lado, off + lado, meio + lado * 0.7, base_c, base_c, meio_c], [off - lado, meio + lado * 0.7, meio - lado * 0.7, base_c, meio_c, meio_c], [meio - lado * 0.7, meio + lado * 0.7, topo, meio_c, meio_c, topo_c]]:
			for q in 3:
				st.set_color(tri3[3 + q])
				st.set_normal(Vector3.UP)
				st.add_vertex(tri3[q])
	var m := st.commit()
	_cache[chave] = m
	return m
