class_name Destruicao
extends RefCounted
## Destruição no mundo: dano em área em construções e árvores (as árvores
## tombam; com fogo, queimam), e o que um projétil acerta pelo caminho.


## Dano em área (explosão, onda, meteoro). `tipo`: impacto, corte, fogo ou magia.
## Devolve quantas peças e árvores foram atingidas.
static func dano_area(m: Mundo, centro: Vector3, raio: float, dano: float, tipo := "impacto", de: Node = null) -> int:
	if m == null or raio <= 0.0 or dano <= 0.0:
		return 0
	var n := 0
	var esfera := AABB(centro - Vector3.ONE * raio, Vector3.ONE * raio * 2.0)
	for c: Node in m.get_tree().get_nodes_in_group("construcoes"):
		var cons := c as Construcao
		if cons == null or not is_instance_valid(cons):
			continue
		for pc: Variant in cons.pecas.duplicate():
			if pc == null or not is_instance_valid(pc):
				continue
			var p := pc as PecaConstrucao
			var cx := p.caixa_mundo()
			if not cx.intersects(esfera):
				continue
			var perto := Vector3(clampf(centro.x, cx.position.x, cx.end.x), clampf(centro.y, cx.position.y, cx.end.y), clampf(centro.z, cx.position.z, cx.end.z))
			var d := perto.distance_to(centro)
			if d > raio:
				continue
			p.receber_dano(dano * clampf(1.0 - 0.6 * d / raio, 0.3, 1.0), tipo, de)
			n += 1
	n += derrubar_arvores(m, centro, raio, dano, tipo == "fogo")
	return n


## Árvores no raio tombam (e queimam com fogo). Ficam tiradas no save.
static func derrubar_arvores(m: Mundo, centro: Vector3, raio: float, dano: float, fogo: bool) -> int:
	if m.natureza == null:
		return 0
	var nat := m.natureza
	var n := 0
	var c0 := m.dados.pedaco_de(centro.x - raio, centro.z - raio)
	var c1 := m.dados.pedaco_de(centro.x + raio, centro.z + raio)
	var defs := {}
	for d: Dictionary in Registro.todos("plantas"):
		defs[str(d["id"])] = d
	for cz in range(c0.y, c1.y + 1):
		for cx in range(c0.x, c1.x + 1):
			var c := Vector2i(cx, cz)
			var lugares := nat.posicoes(c)
			for id: String in lugares:
				var def: Dictionary = defs.get(id, {})
				if not str(def.get("forma", "")) in ["pinheiro", "copa", "arbusto"]:
					continue
				for it: Dictionary in lugares[id]:
					var t: Transform3D = it["t"]
					var d := Vector2(t.origin.x - centro.x, t.origin.z - centro.z).length()
					if d > raio:
						continue
					var forca := dano * clampf(1.0 - d / raio, 0.2, 1.0)
					if forca < 20.0 * float(it.get("esc", 1.0)) and not fogo:
						continue
					nat.remover(c, str(it["i"]))
					if n < 25:
						Destroco.de_arvore(Formas.planta(def, c.x * 7 + c.y), t, m, centro, fogo, nat._material)
					n += 1
	return n


## A primeira peça de construção no caminho de a até b (raio de colisão), ou {}.
static func peca_no_caminho(mundo_3d: World3D, a: Vector3, b: Vector3) -> Dictionary:
	if mundo_3d == null or a.distance_to(b) < 0.001:
		return {}
	var q := PhysicsRayQueryParameters3D.create(a, b, PecaConstrucao.CAMADA)
	q.collide_with_areas = false
	var r := mundo_3d.direct_space_state.intersect_ray(q)
	if r.is_empty() or not r["collider"] is PecaConstrucao:
		return {}
	return {"peca": r["collider"], "ponto": r["position"]}


## Tipo de dano de uma peça de magia pelo visual.
static func tipo_da_magia(p: Dictionary) -> String:
	var v := str(p.get("visual", ""))
	if v in ["fogo", "lava", "brasa", "inferno", "sol"] or str(p.get("estado", "")) == "queimadura":
		return "fogo"
	return "magia"
