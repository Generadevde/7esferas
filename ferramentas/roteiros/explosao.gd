extends Node
## Teste rápido: uma explosão parada na frente da câmera, fotos a cada 0,15 s.

func rodar() -> void:
	var F := Fotografo
	Jogo.modo_inicial = "arena"
	get_tree().change_scene_to_file("res://interface/jogo.tscn")
	await F.esperar(5)
	var jogo: Jogo = get_tree().current_scene
	while not jogo.pronto:
		await F.esperar(5)
	Relogio.restaurar({"minutos": 10.5 * 60.0})
	Relogio.escala = 0.0
	var j := jogo.jogador
	jogo.painel_arena.visible = false
	j.rotation.y = 0.0
	jogo.camera.guinada = 0.0
	jogo.camera.arfagem = -0.1
	await F.esperar_seg(0.5)
	Barramento.ouvir("magia_acertou", func(d: Dictionary) -> void: print("ACERTOU ", d))
	Barramento.ouvir("magia_fim", func(d: Dictionary) -> void: print("FIM ", d))
	var def := Registro.obter("magias", OS.get_environment("MAGIA_ID") if OS.get_environment("MAGIA_ID") != "" else "esfera_cinergica")
	var b := Boneco.new()
	jogo.mundo.entidades.add_child(b)
	var pb := j.global_position + Vector3(0, 0, -12)
	pb.y = jogo.mundo.altura(pb.x, pb.z)
	b.global_position = pb
	var mira := pb + Vector3(0, 1.0, 0)
	j.conjurador.livre = true
	print("ALTURA ANTES ", jogo.mundo.altura(pb.x, pb.z))
	var inst := j.conjurador.usar(str(def["id"]), mira, b, func() -> Vector3: return mira)
	j.conjurador.soltar()
	for i in 10:
		await F.esperar_seg(0.15)
		print("t=", i, " ativas=", inst._ativas.map(func(pc: PecaMagia) -> String: return pc.get_script().get_global_name()), " proj=", InstanciaMagia.projeteis.size())
		await F.foto("e%02d" % i)
	print("ALTURA DEPOIS ", jogo.mundo.altura(pb.x, pb.z))
	b.queue_free()
	jogo.camera.arfagem = -0.75
	j.global_position = pb + Vector3(0, 0, 7)
	j.global_position.y = jogo.mundo.altura(j.global_position.x, j.global_position.z) + 0.2
	await F.esperar_seg(1.5)
	await F.foto("cratera_de_cima")
