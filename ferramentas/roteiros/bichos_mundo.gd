extends Node
## Bichos no mundo: a fauna gerada perto, montar a cavalo e a tela do bicho.

func rodar() -> void:
	var F := Fotografo
	await F.esperar(5)
	Projeto.abrir("fotos_vila")
	Projeto.estado.erase("fauna")
	Relogio.restaurar({"minutos": 4 * 1440.0 + 9.5 * 60.0})
	get_tree().change_scene_to_file("res://interface/jogo.tscn")
	await F.esperar(3)
	var jogo := get_tree().current_scene
	while not jogo.get("pronto"):
		await F.esperar(5)
	Relogio.escala = 1.0
	var mundo_j: Mundo = jogo.get("mundo")
	mundo_j.clima.previa = "limpo"
	mundo_j.clima.forcar("limpo")
	mundo_j.clima.intensidade = 0.0
	var jog: Pessoa = jogo.get("jogador")
	var cam: CameraOmbro = jogo.get("camera")
	await F.esperar_seg(4.0)
	var fauna := mundo_j.fauna
	var conta := {}
	for id: String in fauna.registros:
		var e := str(fauna.registros[id]["especie"])
		conta[e] = int(conta.get(e, 0)) + 1
	print("FAUNA registros=", fauna.registros.size(), " vivos=", fauna.vivos.size(), " ", conta, " bioma=", mundo_j.dados.bioma_em(jog.global_position.x, jog.global_position.z).get("id"))
	# um rebanho de teste perto, para a foto
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	var base := jog.global_position + jog.frente() * 9.0
	for i in 4:
		var esp: String = ["ovelha", "ovelha", "vaca", "galinha"][i]
		var p := base + Vector3(rng.randf_range(-3, 3), 0, rng.randf_range(-3, 3))
		p.y = mundo_j.altura(p.x, p.z) + 0.1
		fauna.soltar(Bicho.nova_ficha(esp, rng, {"grupo": "foto_%s" % esp}), p)
	await F.esperar_seg(5.0)
	cam.guinada = jog.rotation.y
	cam.arfagem = -0.25
	cam.distancia = 4.0
	await F.esperar_seg(2.0)
	await F.foto("31_bichos_no_campo")
	# cavalo domesticado com sela
	var pc := jog.global_position + jog.global_transform.basis.x * 2.5
	pc.y = mundo_j.altura(pc.x, pc.z) + 0.1
	var cav := fauna.soltar(Bicho.nova_ficha("cavalo", rng, {"dom": {"estado": "domesticado", "confianca": 4, "dono": str(jog.ficha["id"]), "conhecidos": [str(jog.ficha["id"])]}, "ordem": "esperar", "equip": {"sela": "sela"}}), pc)
	await F.esperar_seg(1.0)
	jogo.abrir_bicho(cav)
	await F.esperar_seg(1.5)
	await F.foto("33_tela_bicho")
	for t: Node in jogo.find_children("*", "TelaBicho", true, false):
		(t as TelaBicho).fechar()
	await F.esperar_seg(0.5)
	jog.montar(cav)
	var ctl := jog.get_node_or_null("ControleJogador")
	if ctl:
		ctl.process_mode = Node.PROCESS_MODE_DISABLED
	jog.querer_dir = -cav.global_transform.basis.z
	jog.querer_correr = false
	await F.esperar_seg(2.5)
	jog.querer_dir = Vector3.ZERO
	await F.esperar_seg(0.6)
	cam.guinada = cav.rotation.y + PI * 0.6
	cam.arfagem = -0.12
	cam.distancia = 4.5
	await F.esperar_seg(1.5)
	await F.foto("32_montado")
	print("MONTADO estado=", jog.estado, " dist=", jog.global_position.distance_to(cav.global_position))
	for it: Node in jogo.find_children("*", "Interacao", true, false):
		print("INTERACAO ", (it as Control).get_global_rect(), " texto ", (it as Interacao)._texto.get_global_rect(), " ", (it as Interacao)._texto.text)
