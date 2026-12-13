extends Node
## Foto de uma vila gerada pelo GeradorVila (de cima e da rua).

func rodar() -> void:
	var F := Fotografo
	await F.esperar(5)
	if Projeto.existe("fotos_vila_gerada"):
		Projeto.remover("fotos_vila_gerada")
	Projeto.criar("Vila gerada", 4096, 7, "fotos_vila_gerada")
	Projeto.abrir("fotos_vila_gerada")
	var m := Mundo.new()
	add_child(m)
	m.montar()
	var c0 := m.dados.ponto_inicial()
	PincelTerreno.aplicar(m.dados, "suavizar", c0, 60.0, 8.0, 0.6, 2.0, c0.y, 1.0, {})
	var res := GeradorVila.gerar(m, c0, {"tamanho": OS.get_environment("TAMANHO") if OS.get_environment("TAMANHO") != "" else "vila", "cultura": "SOL", "semente": 21, "bichos": true, "defesa": true})
	print("VILA ", (res["construcoes"] as Array).size(), " prédios, ", (res["habitantes"] as Array).size(), " moradores, ", (res["estradas"] as Array).size(), " ruas")
	m.salvar()
	Projeto.salvar_info()
	m.queue_free()
	await F.esperar(2)
	Relogio.restaurar({"minutos": 2 * 1440.0 + 10.0 * 60.0})
	get_tree().change_scene_to_file("res://interface/jogo.tscn")
	await F.esperar(3)
	var jogo := get_tree().current_scene
	while not jogo.get("pronto"):
		await F.esperar(5)
	var mundo_j: Mundo = jogo.get("mundo")
	mundo_j.clima.previa = "limpo"
	mundo_j.clima.forcar("limpo")
	mundo_j.clima.intensidade = 0.0
	var jog: Pessoa = jogo.get("jogador")
	var cam: CameraOmbro = jogo.get("camera")
	jog.global_position = c0 + Vector3(0, 1.0, 0)
	await F.esperar_seg(6.0)
	var cima := Camera3D.new()
	cima.fov = 55
	cima.far = 900
	mundo_j.add_child(cima)
	cima.look_at_from_position(c0 + Vector3(0, 70, 62), c0 + Vector3(0, 0, -4))
	cima.current = true
	jogo.get("hud").visible = false
	await F.esperar_seg(2.0)
	await F.foto("37_vila_gerada_de_cima")
	cima.current = false
	cam.camera.current = true
	jogo.get("hud").visible = true
	cam.guinada = 0.6
	cam.arfagem = -0.15
	cam.distancia = 5.0
	await F.esperar_seg(2.0)
	await F.foto("38_vila_gerada_rua")
