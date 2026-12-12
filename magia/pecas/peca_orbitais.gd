class_name PecaOrbitais
extends PecaMagia
## Orbitais: formas (espadas, lanças, cristais, esferas) giram em volta de quem
## lançou. A cada intervalo uma delas procura o inimigo mais perto que ainda
## não está reservado, vai até ele, acerta e volta para a órbita
## (receita "Espadas do Sentinela" da especificação).

var _formas: Array = []      # {"no", "estado": orbita|ataque|volta, "alvo", "ang", "pos"}
var _t_ataque := 0.0
var _reservados := {}


func comecar() -> void:
	var qtd := int(p.get("quantidade", 6))
	var forma := str(p.get("forma", "espada"))
	var c := inst.cor(p)
	var c2 := inst.cor2(p)
	var base := inst.dono.global_position + Vector3(0, 1.6, 0)
	for i in qtd:
		var mi := MeshInstance3D.new()
		mi.mesh = VisualMagia.malha(forma)
		mi.material_override = VisualMagia.mat_nucleo(preset(), c, c2, brilho())
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.set_meta("esc", 0.45 if forma in ["cristal", "esfera"] else 0.72)
		VisualMagia.raiz().add_child(mi)
		mi.global_position = base
		var r := RastroMagia.criar(mi, c2, 0.12, 0.2)
		VisualMagia.raiz().add_child(r)
		var l := VisualMagia.luz(c, 0.8, 2.5)
		mi.add_child(l)
		_formas.append({"no": mi, "estado": "orbita", "alvo": null, "ang": i * TAU / qtd, "pos": base, "batido": false})
		VisualMagia.clarao(base, c2, 0.3, 0.1)
	inst.som("magia_lancar", base, -2.0, 1.4)
	var pe := pessoa()
	if pe:
		pe.corpo.tocar("magia_lancar", 0.06, 1.2, true)


func processar(dt: float) -> void:
	t += dt
	if not is_instance_valid(inst.dono):
		cancelar()
		return
	var centro := inst.dono.global_position + Vector3(0, 1.5, 0)
	var raio_o := float(p.get("raio_orbita", 1.6))
	var vel := float(p.get("velocidade", 22.0))
	var giro := t * 1.6
	_t_ataque -= dt
	if _t_ataque <= 0.0:
		_t_ataque = float(p.get("intervalo", 0.8))
		_mandar_atacar(centro)
	for f: Dictionary in _formas:
		var mi: MeshInstance3D = f["no"]
		if not is_instance_valid(mi):
			continue
		var pos: Vector3 = f["pos"]
		var quer: Vector3
		match str(f["estado"]):
			"orbita":
				var a := float(f["ang"]) + giro
				quer = centro + Vector3(cos(a), sin(a * 2.0) * 0.15, sin(a)) * raio_o
				pos = pos.lerp(quer, minf(1.0, dt * 8.0))
				var frente := -inst.dono.global_transform.basis.z
				mi.look_at_from_position(pos, pos + frente + Vector3(0, -0.25, 0), Vector3.UP)
				mi.global_position = pos
			"ataque":
				var alvo: Node3D = f["alvo"]
				if alvo == null or not is_instance_valid(alvo) or (alvo is Pessoa and not (alvo as Pessoa).viva()):
					f["estado"] = "volta"
					_reservados.erase(f.get("alvo_id", 0))
					continue
				quer = alvo.global_position + Vector3(0, 1.0, 0)
				var d := quer - pos
				var passo := vel * dt
				if d.length() <= passo + 0.4:
					var dir := d.normalized()
					if inst.acertar(alvo, float(p.get("dano", 8.0)), dir, 2.5, p, quer):
						acertou = true
					VFX.faiscas(quer, -dir + Vector3.UP * 0.3, inst.cor2(p), 10, 0.9)
					f["estado"] = "volta"
					_reservados.erase(f.get("alvo_id", 0))
				else:
					var dir2 := d.normalized()
					pos += dir2 * passo
					mi.look_at_from_position(pos, pos + dir2, Vector3.UP if absf(dir2.y) < 0.95 else Vector3.RIGHT)
					mi.global_position = pos
			"volta":
				var a2 := float(f["ang"]) + giro
				quer = centro + Vector3(cos(a2), 0, sin(a2)) * raio_o
				var d2 := quer - pos
				if d2.length() < 0.5:
					f["estado"] = "orbita"
				else:
					var dir3 := d2.normalized()
					pos += dir3 * minf(d2.length(), vel * dt)
					mi.look_at_from_position(pos, pos + dir3, Vector3.UP if absf(dir3.y) < 0.95 else Vector3.RIGHT)
					mi.global_position = pos
		f["pos"] = pos
		mi.scale = Vector3.ONE * float(mi.get_meta("esc", 1.0))
	if t >= float(p.get("duracao", 10.0)):
		_sumir()
		acabar({"pos": centro, "dir": ctx.get("dir", Vector3.FORWARD), "nucleo": null, "alvo": null, "acertou": acertou})


func _mandar_atacar(centro: Vector3) -> void:
	var livre: Dictionary = {}
	for f: Dictionary in _formas:
		if str(f["estado"]) == "orbita" and is_instance_valid(f["no"]):
			livre = f
			break
	if livre.is_empty():
		return
	var melhor: Node3D = null
	var melhor_d := INF
	for al: Node3D in inst.alvos_em_raio(centro, float(p.get("alcance_busca", 14.0))):
		if _reservados.has(al.get_instance_id()):
			continue
		var d := al.global_position.distance_to(centro)
		if d < melhor_d:
			melhor_d = d
			melhor = al
	if melhor == null:
		# todos reservados: pode repetir o mais perto
		for al2: Node3D in inst.alvos_em_raio(centro, float(p.get("alcance_busca", 14.0))):
			var d2 := al2.global_position.distance_to(centro)
			if d2 < melhor_d:
				melhor_d = d2
				melhor = al2
	if melhor == null:
		return
	livre["estado"] = "ataque"
	livre["alvo"] = melhor
	livre["alvo_id"] = melhor.get_instance_id()
	_reservados[melhor.get_instance_id()] = true
	inst.som("chute", livre["pos"], -4.0, 1.6)


func _sumir() -> void:
	for f: Dictionary in _formas:
		var mi: MeshInstance3D = f["no"]
		if is_instance_valid(mi):
			VFX.faiscas(mi.global_position, Vector3.UP, inst.cor2(p), 6, 0.6)
			var m := mi.material_override as ShaderMaterial
			var tw := mi.create_tween()
			tw.tween_method(func(v: float) -> void: m.set_shader_parameter("dissolve", v), 0.0, 1.0, 0.3)
			tw.tween_callback(mi.queue_free)
	_formas.clear()


func cancelar() -> void:
	_sumir()
	terminou = true
