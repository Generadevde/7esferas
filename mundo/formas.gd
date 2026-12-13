class_name Formas
extends RefCounted
## Malhas low poly feitas por código (árvores, arbustos, pedras, cristais), com cor no vértice.
## A base da malha fica em y = 0, no centro. Com "params" na definição (o
## criador de plantas do editor), cada forma muda de jeito; sem "params", é a
## forma de sempre.

## Ajustes de cada forma no criador: [id, nome, mínimo, máximo, passo, padrão].
const AJUSTES := {
	"pinheiro": [["camadas", "Camadas de folhas", 2, 7, 1, 4], ["largura", "Largura", 0.4, 2.0, 0.05, 1.0],
		["tronco", "Altura do tronco", 0.4, 2.5, 0.05, 1.0], ["grossura", "Grossura do tronco", 0.4, 2.5, 0.05, 1.0],
		["lados", "Lados (mais = mais redondo)", 4, 10, 1, 7], ["torto", "Torto", 0.0, 1.0, 0.05, 0.12]],
	"copa": [["bolas", "Bolas de folhas", 1, 7, 1, 3], ["copa", "Tamanho da copa", 0.4, 2.2, 0.05, 1.0],
		["achatar", "Achatar a copa", 0.4, 1.8, 0.05, 1.0], ["tronco", "Altura do tronco", 0.4, 2.5, 0.05, 1.0],
		["grossura", "Grossura do tronco", 0.4, 2.5, 0.05, 1.0], ["inclinar", "Inclinação (graus)", 0.0, 35.0, 1.0, 0.0]],
	"arbusto": [["bolas", "Bolas de folhas", 1, 6, 1, 2], ["largura", "Largura", 0.4, 2.5, 0.05, 1.0],
		["altura", "Altura", 0.4, 2.5, 0.05, 1.0], ["aspereza", "Aspereza", 0.0, 0.5, 0.02, 0.22]],
	"pedra": [["pedacos", "Pedaços", 1, 5, 1, 1], ["achatar", "Achatar", 0.3, 2.0, 0.05, 1.0],
		["largura", "Largura", 0.4, 2.5, 0.05, 1.0], ["aspereza", "Aspereza", 0.0, 0.5, 0.02, 0.25]],
	"cristal": [["pontas", "Pontas", 1, 12, 1, 5], ["altura", "Altura", 0.4, 3.0, 0.05, 1.0],
		["grossura", "Grossura", 0.4, 2.5, 0.05, 1.0], ["abertura", "Abertura (graus)", 0.0, 60.0, 1.0, 25.0],
		["base", "Pedra na base (0 ou 1)", 0, 1, 1, 1]],
}
const NOMES_FORMAS := {"copa": "Árvore de copa", "pinheiro": "Pinheiro", "arbusto": "Arbusto", "pedra": "Pedra", "cristal": "Cristal"}

static var _cache := {}


static func planta(def: Dictionary, variante := 0) -> ArrayMesh:
	var chave := "%s#%d#%s#%s#%s" % [def.get("id", "?"), variante, str(def.get("cores", {})).hash(), def.get("forma", ""), str(def.get("params", {})).hash()]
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
	var pr: Dictionary = def.get("params", {})
	var forma := str(def.get("forma", "copa"))
	if forma == "cristal":
		_cristal(st, rng, tronco, fc, pr)
	elif not pr.is_empty():
		match forma:
			"pinheiro": _pinheiro_p(st, rng, tronco, fc, pr)
			"arbusto": _arbusto_p(st, rng, fc, pr)
			"pedra": _pedra_p(st, rng, fc, pr)
			_: _copa_p(st, rng, tronco, fc, pr)
	else:
		match forma:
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
	if not (def.get("params", {}) as Dictionary).is_empty() or str(def.get("forma", "")) == "cristal":
		return maxf(0.2, planta(def, 0).get_aabb().end.y)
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


static func _n(pr: Dictionary, forma: String, id: String) -> float:
	for a: Array in AJUSTES.get(forma, []):
		if a[0] == id:
			return float(pr.get(id, a[5]))
	return float(pr.get(id, 1.0))


static func _pinheiro_p(st: SurfaceTool, rng: RandomNumberGenerator, tronco: Color, fc: Array[Color], pr: Dictionary) -> void:
	var h := 6.0
	var ht := h * 0.4 * _n(pr, "pinheiro", "tronco")
	cone(st, rng, Vector3.ZERO, 0.24 * _n(pr, "pinheiro", "grossura"), ht, 6, tronco, 0.0, false)
	var camadas := int(_n(pr, "pinheiro", "camadas"))
	var larg := _n(pr, "pinheiro", "largura")
	var lados := int(_n(pr, "pinheiro", "lados"))
	var y0 := ht * 0.5
	for k in camadas:
		var y := y0 + (h * 0.82 - y0) * k / maxf(1.0, camadas)
		var r := (1.75 - k * 1.15 / camadas) * larg * rng.randf_range(0.9, 1.1)
		cone(st, rng, Vector3(0, y, 0), r, h * 0.42, lados, fc[k % fc.size()], _n(pr, "pinheiro", "torto"))


static func _copa_p(st: SurfaceTool, rng: RandomNumberGenerator, tronco: Color, fc: Array[Color], pr: Dictionary) -> void:
	var h := 3.0 * _n(pr, "copa", "tronco")
	var inc := deg_to_rad(_n(pr, "copa", "inclinar"))
	var dir := Vector3(sin(inc), cos(inc), 0)
	var topo := dir * (h + 0.6)
	if inc > 0.01:
		# tronco inclinado: uma coluna ligando a base ao topo
		_coluna(st, Vector3.ZERO, topo, 0.27 * _n(pr, "copa", "grossura"), tronco)
	else:
		cone(st, rng, Vector3.ZERO, 0.27 * _n(pr, "copa", "grossura"), h + 0.6, 6, tronco, 0.0, false)
	var tam := _n(pr, "copa", "copa")
	var ach := _n(pr, "copa", "achatar")
	var n := int(_n(pr, "copa", "bolas"))
	var c0 := dir * (h + 0.2)
	bola(st, rng, c0, Vector3(1.75, 1.35 * ach, 1.75) * tam, fc[0])
	for k in range(1, n):
		var ang := TAU * k / maxf(1.0, n - 1) + rng.randf_range(-0.4, 0.4)
		var off := Vector3(cos(ang) * 0.9, rng.randf_range(-0.3, 0.75) * ach, sin(ang) * 0.9) * tam
		var r := rng.randf_range(0.85, 1.2) * tam
		bola(st, rng, c0 + off, Vector3(r, r * 0.82 * ach, r), fc[k % fc.size()])


static func _coluna(st: SurfaceTool, a: Vector3, b: Vector3, r: float, cor: Color) -> void:
	var eixo := (b - a).normalized()
	var u := eixo.cross(Vector3.FORWARD).normalized() if absf(eixo.dot(Vector3.FORWARD)) < 0.9 else eixo.cross(Vector3.RIGHT).normalized()
	var v := eixo.cross(u)
	var lados := 6
	var centro := (a + b) * 0.5
	for k in lados:
		var a0 := TAU * k / lados
		var a1 := TAU * (k + 1) / lados
		var d0 := (u * cos(a0) + v * sin(a0)) * r
		var d1 := (u * cos(a1) + v * sin(a1)) * r
		tri(st, a + d0, a + d1, b + d0 * 0.7, cor, centro)
		tri(st, a + d1, b + d1 * 0.7, b + d0 * 0.7, cor, centro)


static func _arbusto_p(st: SurfaceTool, rng: RandomNumberGenerator, fc: Array[Color], pr: Dictionary) -> void:
	var larg := _n(pr, "arbusto", "largura")
	var alt := _n(pr, "arbusto", "altura")
	var asp := _n(pr, "arbusto", "aspereza")
	var n := int(_n(pr, "arbusto", "bolas"))
	bola(st, rng, Vector3(0, 0.45 * alt, 0), Vector3(0.75 * larg, 0.55 * alt, 0.75 * larg), fc[0], asp, false)
	for k in range(1, n):
		var ang := TAU * k / maxf(1.0, n - 1) + rng.randf_range(-0.5, 0.5)
		var p := Vector3(cos(ang) * 0.45 * larg, 0.5 * alt, sin(ang) * 0.45 * larg)
		bola(st, rng, p, Vector3(0.5 * larg, 0.45 * alt, 0.5 * larg) * rng.randf_range(0.8, 1.15), fc[k % fc.size()], asp, false)


static func _pedra_p(st: SurfaceTool, rng: RandomNumberGenerator, fc: Array[Color], pr: Dictionary) -> void:
	var ach := _n(pr, "pedra", "achatar")
	var larg := _n(pr, "pedra", "largura")
	var asp := _n(pr, "pedra", "aspereza")
	var n := int(_n(pr, "pedra", "pedacos"))
	bola(st, rng, Vector3(0, 0.3 * ach, 0), Vector3(0.9 * larg, 0.6 * ach, 0.75 * larg), fc[0], asp)
	for k in range(1, n):
		var ang := rng.randf() * TAU
		var r := rng.randf_range(0.35, 0.6)
		var p := Vector3(cos(ang) * 0.9 * larg, 0.15 * ach, sin(ang) * 0.8 * larg)
		bola(st, rng, p, Vector3(r * larg, r * 0.7 * ach, r * larg), fc[k % fc.size()], asp, false)


## Cristal: pontas de prisma de 6 lados saindo de uma base, abertas em leque.
static func _cristal(st: SurfaceTool, rng: RandomNumberGenerator, base_cor: Color, fc: Array[Color], pr: Dictionary) -> void:
	var n := int(_n(pr, "cristal", "pontas"))
	var alt := _n(pr, "cristal", "altura")
	var gro := _n(pr, "cristal", "grossura")
	var abre := deg_to_rad(_n(pr, "cristal", "abertura"))
	if _n(pr, "cristal", "base") >= 0.5:
		bola(st, rng, Vector3(0, 0.12, 0), Vector3(0.55, 0.3, 0.5) * gro, base_cor, 0.25, false)
	for k in n:
		var central := k == 0
		var ang := rng.randf() * TAU
		var tilt := 0.0 if central else rng.randf_range(abre * 0.4, abre)
		var dir := Vector3(sin(tilt) * cos(ang), cos(tilt), sin(tilt) * sin(ang)).normalized()
		var h := (1.6 if central else rng.randf_range(0.6, 1.2)) * alt
		var r := (0.2 if central else rng.randf_range(0.09, 0.15)) * gro
		var pe := Vector3(cos(ang), 0, sin(ang)) * (0.0 if central else rng.randf_range(0.05, 0.3) * gro)
		_ponta(st, pe, dir, r, h, fc[k % fc.size()])


static func _ponta(st: SurfaceTool, base: Vector3, dir: Vector3, r: float, h: float, cor: Color) -> void:
	var u := dir.cross(Vector3.FORWARD).normalized() if absf(dir.dot(Vector3.FORWARD)) < 0.9 else dir.cross(Vector3.RIGHT).normalized()
	var v := dir.cross(u)
	var corpo := h * 0.75
	var topo := base + dir * h
	var centro := base + dir * (h * 0.5)
	for k in 6:
		var a0 := TAU * k / 6.0
		var a1 := TAU * (k + 1) / 6.0
		var d0 := (u * cos(a0) + v * sin(a0)) * r
		var d1 := (u * cos(a1) + v * sin(a1)) * r
		var c2 := cor.lightened(0.06 * (k % 3))
		tri(st, base + d0, base + d1, base + dir * corpo + d0, c2, centro)
		tri(st, base + d1, base + dir * corpo + d1, base + dir * corpo + d0, c2, centro)
		tri(st, base + dir * corpo + d0, base + dir * corpo + d1, topo, cor.lightened(0.25), centro)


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
