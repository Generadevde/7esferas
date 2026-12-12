class_name FormaPeca
extends RefCounted
## Malhas e colisões dos módulos de construção, a partir das partes da
## definição (caixa, cunha, cilindro). Faces planas (low poly) com a cor do
## material no vértice; UV.x leva o brilho. Guardadas em cache por módulo e
## material.

static var _malhas := {}
static var _colisoes := {}
static var mat_normal: ShaderMaterial
static var mat_danificado: ShaderMaterial
static var mat_queimado: ShaderMaterial


static func materiais() -> void:
	if mat_normal != null:
		return
	var sh := load("res://construcoes/construcao.gdshader") as Shader
	mat_normal = ShaderMaterial.new()
	mat_normal.shader = sh
	mat_danificado = ShaderMaterial.new()
	mat_danificado.shader = sh
	mat_danificado.set_shader_parameter("dano", 0.8)
	mat_queimado = ShaderMaterial.new()
	mat_queimado.shader = sh
	mat_queimado.set_shader_parameter("dano", 0.6)
	mat_queimado.set_shader_parameter("queimado", 1.0)


static func limpar_cache() -> void:
	_malhas.clear()
	_colisoes.clear()


static func cor_material(id: String) -> Array:
	var d := Registro.obter("materiais_construcao", id) if Registro.existe("materiais_construcao", id) else {}
	return [Color.html(str(d.get("cor", "888888"))), Color.html(str(d.get("cor2", d.get("cor", "999999")))), float(d.get("brilho", 0.0))]


static func _transf(parte: Dictionary) -> Transform3D:
	var pos: Array = parte.get("pos", [0, 0, 0])
	var rot: Array = parte.get("rot", [0, 0, 0])
	var b := Basis.from_euler(Vector3(deg_to_rad(float(rot[0])), deg_to_rad(float(rot[1])), deg_to_rad(float(rot[2]))))
	return Transform3D(b, Vector3(float(pos[0]), float(pos[1]), float(pos[2])))


## Pontos (locais à parte) de cada forma: lista de faces, cada face uma lista de vértices em ordem.
static func _faces(parte: Dictionary) -> Array:
	var faces: Array = []
	match str(parte.get("forma", "caixa")):
		"caixa":
			var t: Array = parte.get("tam", [1, 1, 1])
			var x := float(t[0]) * 0.5
			var y := float(t[1]) * 0.5
			var z := float(t[2]) * 0.5
			var v := [Vector3(-x, -y, -z), Vector3(x, -y, -z), Vector3(x, y, -z), Vector3(-x, y, -z),
				Vector3(-x, -y, z), Vector3(x, -y, z), Vector3(x, y, z), Vector3(-x, y, z)]
			faces = [[v[4], v[5], v[6], v[7]], [v[1], v[0], v[3], v[2]], [v[5], v[1], v[2], v[6]], [v[0], v[4], v[7], v[3]],
				[v[7], v[6], v[2], v[3]], [v[0], v[1], v[5], v[4]]]
		"cunha", "prisma":
			var t2: Array = parte.get("tam", [1, 1, 1])
			var x2 := float(t2[0]) * 0.5
			var h := float(t2[1])
			var z2 := float(t2[2]) * 0.5
			var a := Vector3(-x2, 0, z2)
			var b := Vector3(x2, 0, z2)
			var c := Vector3(x2, 0, -z2)
			var d := Vector3(-x2, 0, -z2)
			var e := Vector3(x2, h, -z2)
			var f := Vector3(-x2, h, -z2)
			faces = [[a, b, e, f], [c, d, f, e], [b, c, e], [d, a, f], [d, c, b, a]]
		"cilindro":
			var r := float(parte.get("raio", 0.5))
			var alt := float(parte.get("alt", 1.0))
			var n := int(parte.get("lados", 8))
			var topo: Array = []
			var fundo: Array = []
			for k in n:
				var ang := TAU * k / n
				topo.append(Vector3(cos(ang) * r, alt, sin(ang) * r))
				fundo.append(Vector3(cos(ang) * r, 0, sin(ang) * r))
			for k in n:
				var k2 := (k + 1) % n
				faces.append([fundo[k2], fundo[k], topo[k], topo[k2]])
			var tp := topo.duplicate()
			tp.reverse()
			faces.append(tp)
			faces.append(fundo)
	return faces


static func malha(mod: Dictionary, material: String) -> ArrayMesh:
	var chave := str(mod.get("id", "")) + "|" + material + "|" + str(mod.get("partes", [])).md5_text()
	if _malhas.has(chave):
		return _malhas[chave]
	var vs := PackedVector3Array()
	var ns := PackedVector3Array()
	var cs := PackedColorArray()
	var uvs := PackedVector2Array()
	var face_n := 0
	for parte: Dictionary in mod.get("partes", []):
		var mid := str(parte.get("mat", "base"))
		if mid == "base":
			mid = material
		var cor := cor_material(mid)
		var tr := _transf(parte)
		for face: Array in _faces(parte):
			var pts: Array = []
			for q: Vector3 in face:
				pts.append(tr * q)
			var p0: Vector3 = pts[0]
			var p1: Vector3 = pts[1]
			var p2: Vector3 = pts[2]
			var nrm: Vector3 = (p1 - p0).cross(p2 - p0).normalized()
			if nrm.length() < 0.5 and pts.size() > 3:
				var p3: Vector3 = pts[3]
				nrm = (p2 - p0).cross(p3 - p0).normalized()
			# por cima a cor 2; dos lados alternando um pouco
			var c: Color = cor[1] if nrm.y > 0.7 else (cor[0] as Color).lerp(cor[1], 0.25 * float(face_n % 2))
			face_n += 1
			for k in range(1, pts.size() - 1):
				for q2: Vector3 in [pts[0], pts[k + 1], pts[k]]:
					vs.append(q2)
					ns.append(nrm)
					cs.append(c)
					uvs.append(Vector2(float(cor[2]), 0.0))
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = vs
	arr[Mesh.ARRAY_NORMAL] = ns
	arr[Mesh.ARRAY_COLOR] = cs
	arr[Mesh.ARRAY_TEX_UV] = uvs
	var am := ArrayMesh.new()
	if not vs.is_empty():
		am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	_malhas[chave] = am
	return am


## Formas de colisão: [[Shape3D, Transform3D], …]
static func colisoes(mod: Dictionary) -> Array:
	var chave := str(mod.get("id", "")) + "|" + str(mod.get("partes", [])).md5_text()
	if _colisoes.has(chave):
		return _colisoes[chave]
	var r: Array = []
	for parte: Dictionary in mod.get("partes", []):
		var tr := _transf(parte)
		match str(parte.get("forma", "caixa")):
			"caixa":
				var b := BoxShape3D.new()
				var t: Array = parte.get("tam", [1, 1, 1])
				b.size = Vector3(float(t[0]), float(t[1]), float(t[2]))
				r.append([b, tr])
			"cunha", "prisma":
				var cv := ConvexPolygonShape3D.new()
				var pts := PackedVector3Array()
				for face: Array in _faces(parte):
					for q: Vector3 in face:
						if not pts.has(q):
							pts.append(q)
				cv.points = pts
				r.append([cv, tr])
			"cilindro":
				var cy := CylinderShape3D.new()
				cy.radius = float(parte.get("raio", 0.5))
				cy.height = float(parte.get("alt", 1.0))
				r.append([cy, tr * Transform3D(Basis(), Vector3(0, cy.height * 0.5, 0))])
	_colisoes[chave] = r
	return r
