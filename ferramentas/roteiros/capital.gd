extends Node
## Foto de uma capital gerada (uns 500 moradores): de cima, da rua com a gente
## na rua, e o painel F3 com o orçamento de gente (fixado alto para a foto,
## porque aqui a placa de vídeo é por software e o jogo roda a ~1 quadro por segundo).

func rodar() -> void:
	var F := Fotografo
	await F.esperar(5)
	if Projeto.existe("fotos_capital"):
		Projeto.remover("fotos_capital")
	Projeto.criar("Capital", 4096, 7, "fotos_capital")
	Projeto.abrir("fotos_capital")
	var m := Mundo.new()
	add_child(m)
	m.montar()
	var c0 := m.dados.ponto_inicial()
	PincelTerreno.aplicar(m.dados, "suavizar", c0, 170.0, 8.0, 0.6, 2.0, c0.y, 1.0, {})
	var res := GeradorVila.gerar(m, c0, {"tamanho": "capital", "cultura": "SOL", "semente": 21, "bichos": false, "defesa": true})
	print("CAPITAL ", (res["construcoes"] as Array).size(), " prédios, ", (res["habitantes"] as Array).size(), " moradores, ", (res["estradas"] as Array).size(), " ruas")
	m.salvar()
	Projeto.salvar_info()
	m.queue_free()
	await F.esperar(2)
	Orcamento.fixar(260.0)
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
	await F.esperar_seg(4.0)
	var cima := Camera3D.new()
	cima.fov = 55
	cima.far = 1200
	mundo_j.add_child(cima)
	cima.look_at_from_position(c0 + Vector3(0, 210, 190), c0 + Vector3(0, 0, -10))
	cima.current = true
	jogo.get("hud").visible = false
	await F.esperar_seg(2.0)
	await F.foto("39_capital_de_cima")
	cima.current = false
	cam.camera.current = true
	jogo.get("hud").visible = true
	# a gente da capital ganhando corpo
	mundo_j.populacao.encher_agora()
	await F.esperar_seg(8.0)
	var it: Interacao = null
	for n: Node in jogo.find_children("*", "Interacao", true, false):
		it = n
	if it:
		it.inspecao = true
	cam.guinada = 0.6
	cam.arfagem = -0.2
	cam.distancia = 7.0
	await F.esperar_seg(3.0)
	await F.foto("40_capital_rua_com_gente")
