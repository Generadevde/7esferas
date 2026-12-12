class_name PecaPortal
extends PecaMagia
## Portal: dois portais ligados (perto de quem lança e na mira). Quem entra
## num sai no outro, com um tempinho antes de poder voltar (não fica preso em
## laço). Projéteis também passam, se a peça deixar.

var a: Vector3
var b: Vector3
var _nos: Array = []
var _espera := {}   # instance_id -> segundos


func comecar() -> void:
	var frente := -inst.dono.global_transform.basis.z
	frente.y = 0
	frente = frente.normalized() if frente.length() > 0.01 else Vector3.FORWARD
	a = inst.no_chao(inst.dono.global_position + frente * float(p.get("distancia_frente", 3.0))) + Vector3(0, float(p.get("raio", 1.3)), 0)
	b = inst.no_chao(inst.mira) + Vector3(0, float(p.get("raio", 1.3)), 0)
	for pos: Vector3 in [a, b]:
		var mi := MeshInstance3D.new()
		mi.mesh = VisualMagia.malha("anel")
		mi.material_override = VisualMagia.mat_nucleo(preset(), inst.cor(p), inst.cor2(p), brilho())
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		VisualMagia.raiz().add_child(mi)
		mi.global_position = pos
		var olhar := (b - a) if pos == a else (a - b)
		olhar.y = 0
		if olhar.length() > 0.01:
			mi.look_at(pos + olhar, Vector3.UP)
		mi.rotate_object_local(Vector3.RIGHT, PI * 0.5)
		mi.scale = Vector3.ONE * 0.1
		mi.create_tween().tween_property(mi, "scale", Vector3.ONE * float(p.get("raio", 1.3)) * 1.6, 0.3).set_trans(Tween.TRANS_BACK)
		var disco := MeshInstance3D.new()
		disco.mesh = VisualMagia.malha("esfera")
		var md := VisualMagia.mat_aura(inst.cor(p), 1.2, 0.5)
		md.set_shader_parameter("dentro", 0.6)
		disco.material_override = md
		disco.scale = Vector3(1.0, 0.08, 1.0) * 0.75
		mi.add_child(disco)
		_nos.append(mi)
		VisualMagia.clarao(pos, inst.cor2(p), 1.0, 0.15)
	inst.som("magia_carga", a, -2.0, 1.4)


func processar(dt: float) -> void:
	t += dt
	for id: int in _espera.keys():
		_espera[id] = float(_espera[id]) - dt
		if float(_espera[id]) <= 0.0:
			_espera.erase(id)
	var r := float(p.get("raio", 1.3))
	for n: Node in inst.get_tree().get_nodes_in_group("pessoas"):
		var pe := n as Pessoa
		if not pe.viva() or _espera.has(pe.get_instance_id()):
			continue
		var c := pe.global_position + Vector3(0, 1.0, 0)
		var destino := Vector3.INF
		if c.distance_to(a) < r:
			destino = b
		elif c.distance_to(b) < r:
			destino = a
		if destino != Vector3.INF:
			_espera[pe.get_instance_id()] = 1.2
			VisualMagia.coluna(pe.global_position, inst.cor2(p), 2.2, 0.3)
			pe.global_position = inst.no_chao(destino) + Vector3(0, 0.1, 0)
			VisualMagia.coluna(pe.global_position, inst.cor2(p), 2.2, 0.3)
			inst.som("esquiva", destino, 0.0, 0.7)
			acertou = true
	if bool(p.get("leva_projeteis", true)):
		for q: Dictionary in InstanciaMagia.projeteis:
			if not q["vivo"] or q.has("portal_%d" % inst.get_instance_id()):
				continue
			var qp: Vector3 = q["pos"]
			var dest := Vector3.INF
			if qp.distance_to(a) < r:
				dest = b
			elif qp.distance_to(b) < r:
				dest = a
			if dest != Vector3.INF:
				q["portal_%d" % inst.get_instance_id()] = true
				q["pos"] = dest
				q["base"] = dest
				if is_instance_valid(q["no"]):
					(q["no"] as Node3D).global_position = dest
	if t >= float(p.get("duracao", 8.0)):
		_fechar()
		acabar({"pos": b, "dir": ctx.get("dir", Vector3.FORWARD), "nucleo": null, "alvo": null, "acertou": acertou})


func _fechar() -> void:
	for mi: MeshInstance3D in _nos:
		if is_instance_valid(mi):
			var tw := mi.create_tween()
			tw.tween_property(mi, "scale", Vector3.ONE * 0.05, 0.25)
			tw.tween_callback(mi.queue_free)
	_nos.clear()


func cancelar() -> void:
	_fechar()
	terminou = true
