extends Node
## Fotos dos animais (parte 11): serpente e peixe (corpos sem pernas), grifo
## e dragão voando (as asas), o jogador voando no grifo e um bicho bebendo.

func _bicho(jogo: Jogo, esp: String, pos: Vector3, semente := 3) -> Bicho:
	var rng := RandomNumberGenerator.new()
	rng.seed = semente
	var f := Bicho.nova_ficha(esp, rng, {})
	f["idade"] = 20.0
	var b := Bicho.new(f)
	b.mundo = jogo.mundo
	jogo.mundo.entidades.add_child(b)
	b.global_position = Vector3(pos.x, jogo.mundo.altura(pos.x, pos.z) + 0.1, pos.z)
	return b


func _camera(jogo: Jogo, de: Vector3, para: Vector3) -> Camera3D:
	var c := Camera3D.new()
	jogo.mundo.add_child(c)
	c.look_at_from_position(de, para, Vector3.UP)
	c.current = true
	return c


func _agua_perto(jogo: Jogo, p: Vector3) -> Vector3:
	var m := jogo.mundo
	for r in range(10, 400, 6):
		for i in 24:
			var q := p + Vector3(cos(TAU * i / 24.0), 0, sin(TAU * i / 24.0)) * float(r)
			if m.nivel_agua(q.x, q.z) - m.altura(q.x, q.z) > 1.2:
				return q
	return Vector3.INF


func rodar() -> void:
	var F := Fotografo
	Jogo.modo_inicial = "arena"
	get_tree().change_scene_to_file("res://interface/jogo.tscn")
	await F.esperar(5)
	var jogo: Jogo = get_tree().current_scene
	while not jogo.pronto:
		await F.esperar(5)
	Relogio.restaurar({"minutos": 14.0 * 60.0})
	Relogio.escala = 0.0
	var j := jogo.jogador
	jogo.painel_arena.visible = false
	jogo.hud.visible = false
	# de costas para a árvore da arena: campo aberto
	j.rotation.y += PI
	await F.esperar_seg(0.5)
	var frente := j.frente()
	var lado := frente.cross(Vector3.UP).normalized()
	# serpente andando (ondulação)
	var s := _bicho(jogo, "serpente_das_brumas", j.global_position + frente * 5.0)
	s.rotation.y = j.rotation.y + PI * 0.5
	await F.esperar_seg(0.5)
	s.set_physics_process(false)
	s.corpo.tocar("andar", 0.0)
	await F.esperar_seg(0.35)
	var c1 := _camera(jogo, s.global_position + lado * 0.5 + frente * -3.2 + Vector3(0, 2.2, 0), s.global_position + Vector3(0, 0.2, 0))
	await F.esperar_seg(0.2)
	await F.foto("90_serpente")
	s.corpo.tocar("defender", 0.0)
	await F.esperar_seg(0.8)
	await F.foto("90b_serpente_bote")
	s.queue_free()
	c1.queue_free()
	# grifo e dragão voando: as asas abertas batendo
	var g := _bicho(jogo, "grifo", j.global_position + frente * 12.0)
	g.voando = true
	g.altura_voo = 6.0
	g.global_position.y += 6.0
	var dr := _bicho(jogo, "dragao_de_tempestade", j.global_position + frente * 26.0 + lado * 8.0)
	dr.voando = true
	dr.altura_voo = 9.0
	dr.global_position.y += 9.0
	for b: Bicho in [g, dr]:
		b.set_physics_process(false)
		b.rotation.y = j.rotation.y + PI * 0.5
	await F.esperar_seg(0.5)
	g.corpo.tocar("voar", 0.0)
	dr.corpo.tocar("voar", 0.0)
	await F.esperar_seg(0.18)
	var fg := g.frente()
	var lg := fg.cross(Vector3.UP).normalized()
	var c2 := _camera(jogo, g.global_position + fg * 4.5 + lg * 3.5 + Vector3(0, 2.2, 0), g.global_position + Vector3(0, 0.8, 0))
	await F.esperar_seg(0.15)
	await F.foto("91_voando")
	g.corpo.tocar("planar", 0.0)
	await F.esperar_seg(0.6)
	await F.foto("91b_planando")
	c2.queue_free()
	dr.queue_free()
	# o jogador montado no grifo, no ar
	g.set_physics_process(true)
	g.voando = false
	g.global_position = j.global_position + lado * 2.0
	g.dom()["dono"] = str(j.ficha["id"])
	g.ficha["equip"] = {"sela": "sela"}
	g.atualizar_sela()
	j.montar(g)
	var ctl := j.get_node_or_null("ControleJogador")
	if ctl:
		ctl.set("ativo", false)
	j.querer_subir = true
	await F.esperar_seg(2.0)
	j.querer_subir = false
	await F.esperar_seg(0.3)
	var c3 := _camera(jogo, g.global_position + lado * 5.0 + Vector3(0, 1.5, 0) - frente * 3.0, g.global_position + Vector3(0, 0.8, 0))
	await F.esperar_seg(0.2)
	await F.foto("92_voando_no_grifo")
	c3.queue_free()
	j.querer_descer = true
	await F.esperar_seg(2.5)
	j.querer_descer = false
	j.desmontar()
	if ctl:
		ctl.set("ativo", true)
	g.queue_free()
	# peixe na água e um bicho bebendo na beira
	var ag := _agua_perto(jogo, j.global_position)
	if ag != Vector3.INF:
		j.global_position = Vector3(ag.x, jogo.mundo.altura(ag.x, ag.z) + 0.2, ag.z) - frente * 0.0
		var peixe := _bicho(jogo, "peixe_dimensional", ag)
		peixe.global_position.y = jogo.mundo.nivel_agua(ag.x, ag.z) - 0.6
		peixe.set_physics_process(false)
		peixe.corpo.tocar("nadar", 0.0)
		var p2 := _bicho(jogo, "peixe_dimensional", ag + lado * 1.2 + frente * 0.6, 9)
		p2.global_position.y = jogo.mundo.nivel_agua(ag.x, ag.z) - 0.5
		p2.set_physics_process(false)
		p2.corpo.tocar("nadar", 0.0)
		await F.esperar_seg(0.4)
		var c4 := _camera(jogo, peixe.global_position + Vector3(0, 2.6, 0) - frente * 2.2 + lado * 0.6, peixe.global_position)
		await F.esperar_seg(0.3)
		await F.foto("93_peixes")
		c4.queue_free()
		peixe.queue_free()
		p2.queue_free()
		# cervo com sede vai beber
		var mb_pos := ag
		var tentativa := 0
		while jogo.mundo.nivel_agua(mb_pos.x, mb_pos.z) - jogo.mundo.altura(mb_pos.x, mb_pos.z) > 0.0 and tentativa < 60:
			mb_pos -= frente * 1.0
			tentativa += 1
		var v := _bicho(jogo, "vaca", mb_pos - frente * 10.0, 4)
		var mb := MenteBicho.new(v)
		v.add_child(mb)
		mb.lar = v.global_position
		v.ficha["sede"] = 10.0
		await F.esperar_seg(14.0)
		var c5 := _camera(jogo, v.global_position + lado * 4.0 + Vector3(0, 2.0, 0) - frente * 2.0, v.global_position + Vector3(0, 0.6, 0))
		await F.esperar_seg(0.3)
		await F.foto("94_bebendo")
		print("vaca: acao=", mb.acao, " sede=", v.ficha.get("sede"))
		c5.queue_free()
