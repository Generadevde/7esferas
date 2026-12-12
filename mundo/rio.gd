class_name Rio
extends MeshInstance3D
## Rio: uma faixa de água que segue uma curva (spline) desenhada no editor, com
## o nível descendo da nascente até a foz e corrente. Onde o nível cai rápido
## a faixa fica em pé e vira cachoeira (com espuma). Também serve para lava,
## ácido ou fluido mágico (o "fluido" da definição).
##
## Definição (Registro "rios"): nome, pontos [[x, z]…] (o que o criador clicou),
## curva [[x, nivel, z]…] (calculada uma vez, ao criar), largura, profundidade,
## velocidade, fluido.

const PASSO := 2.0

var def: Dictionary


## Curva suave (Catmull-Rom) pelos pontos clicados, uma amostra a cada PASSO metros.
static func suavizar(pontos: Array) -> Array:
	var r: Array = []
	if pontos.size() < 2:
		return r
	var ps: Array = []
	for p: Variant in pontos:
		ps.append(Vector2(float(p[0]), float(p[1])))
	for i in ps.size() - 1:
		var p0: Vector2 = ps[maxi(0, i - 1)]
		var p1: Vector2 = ps[i]
		var p2: Vector2 = ps[i + 1]
		var p3: Vector2 = ps[mini(ps.size() - 1, i + 2)]
		var n := maxi(1, int(p1.distance_to(p2) / PASSO))
		for k in n:
			var t := float(k) / n
			var t2 := t * t
			var t3 := t2 * t
			r.append(0.5 * ((2.0 * p1) + (-p0 + p2) * t + (2.0 * p0 - 5.0 * p1 + 4.0 * p2 - p3) * t2 + (-p0 + 3.0 * p1 - 3.0 * p2 + p3) * t3))
	r.append(ps[ps.size() - 1])
	return r


## Nível da água ao longo da curva: nunca sobe (a água desce da nascente).
static func calcular_curva(d: DadosTerreno, pontos: Array, folga := 0.35) -> Array:
	var curva: Array = []
	var nivel := INF
	for p: Vector2 in suavizar(pontos):
		var h := d.altura(p.x, p.y) - folga
		nivel = minf(nivel, h)
		curva.append([p.x, nivel, p.y])
	return curva


static func criar(dd: Dictionary) -> Rio:
	var r := Rio.new()
	r.def = dd
	r.name = "Rio_" + str(dd.get("id", ""))
	r.mesh = malha(dd.get("curva", []), float(dd.get("largura", 6.0)))
	var m := ShaderMaterial.new()
	m.shader = load("res://mundo/agua.gdshader")
	m.set_shader_parameter("rio", true)
	m.set_shader_parameter("velocidade", float(dd.get("velocidade", 1.5)))
	Rio.aplicar_fluido(m, str(dd.get("fluido", "agua")))
	r.material_override = m
	r.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return r


static func aplicar_fluido(m: ShaderMaterial, id: String) -> void:
	var f := Registro.obter("fluidos", id) if Registro.existe("fluidos", id) else {}
	if f.is_empty():
		return
	m.set_shader_parameter("raso", Color.html(str(f.get("raso", "3d8c94"))))
	m.set_shader_parameter("fundo", Color.html(str(f.get("fundo", "12384f"))))
	m.set_shader_parameter("transparencia", float(f.get("transparencia", 0.78)))
	m.set_shader_parameter("brilho", float(f.get("brilho", 0.0)))
	m.set_shader_parameter("lava", float(f.get("lava", 0.0)))


## Faixa de água: dois vértices por amostra (esquerda e direita).
static func malha(curva: Array, largura: float) -> ArrayMesh:
	var am := ArrayMesh.new()
	if curva.size() < 2:
		return am
	var vs := PackedVector3Array()
	var ns := PackedVector3Array()
	var uv := PackedVector2Array()
	var idx := PackedInt32Array()
	var dist := 0.0
	var meia := largura * 0.5 + 0.6
	for i in curva.size():
		var p := Vector3(float(curva[i][0]), float(curva[i][1]), float(curva[i][2]))
		var a := Vector3(float(curva[maxi(0, i - 1)][0]), float(curva[maxi(0, i - 1)][1]), float(curva[maxi(0, i - 1)][2]))
		var b := Vector3(float(curva[mini(curva.size() - 1, i + 1)][0]), float(curva[mini(curva.size() - 1, i + 1)][1]), float(curva[mini(curva.size() - 1, i + 1)][2]))
		var dir := b - a
		var lado := Vector3(-dir.z, 0, dir.x).normalized()
		if i > 0:
			var ant := Vector3(float(curva[i - 1][0]), float(curva[i - 1][1]), float(curva[i - 1][2]))
			dist += ant.distance_to(p)
		var nrm := lado.cross(dir).normalized()
		if nrm.y < 0.0:
			nrm = -nrm
		vs.append(p - lado * meia)
		vs.append(p + lado * meia)
		ns.append(nrm)
		ns.append(nrm)
		uv.append(Vector2(dist, -meia))
		uv.append(Vector2(dist, meia))
		if i > 0:
			var k := i * 2
			idx.append_array([k - 2, k - 1, k, k - 1, k + 1, k])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = vs
	arr[Mesh.ARRAY_NORMAL] = ns
	arr[Mesh.ARRAY_TEX_UV] = uv
	arr[Mesh.ARRAY_INDEX] = idx
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return am


func _process(_d: float) -> void:
	(material_override as ShaderMaterial).set_shader_parameter("claridade", Relogio.claridade())
