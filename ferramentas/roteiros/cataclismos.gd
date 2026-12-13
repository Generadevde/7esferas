extends Node
## Fotos de cataclismos lançados pelo jogador (mesmo executor de magia).

func rodar() -> void:
	var F := Fotografo
	await F.esperar(5)
	Projeto.abrir("fotos_vila_gerada")
	Relogio.restaurar({"minutos": 2 * 1440.0 + 12.0 * 60.0})
	get_tree().change_scene_to_file("res://interface/jogo.tscn")
	await F.esperar(3)
	var jogo := get_tree().current_scene
	while not jogo.get("pronto"):
		await F.esperar(5)
	var mundo_j: Mundo = jogo.get("mundo")
	mundo_j.clima.previa = "limpo"
	mundo_j.clima.forcar("limpo")
	var jog: Pessoa = jogo.get("jogador")
	var cam: CameraOmbro = jogo.get("camera")
	jog.atributos.base["energia_max"] = 999.0
	jog.atributos._mudou()
	jog.atributos.energia = 999.0
	await F.esperar_seg(2.0)
	var ids := (OS.get_environment("QUAIS") if OS.get_environment("QUAIS") != "" else "c04_oceano_de_cinzas,c01_aurora_do_fim").split(",")
	if OS.get_environment("DEPURAR") != "":
		Barramento.evento.connect(func(nome: String, d: Dictionary) -> void:
			if nome in ["crime", "agressao", "morte", "derrota", "dano"]:
				print("EV ", nome, " ", d))
	var n := 47
	for id: String in ids:
		jog.conjurador.aprender(id)
		jog.conjurador.recargas.clear()
		var alvo := jog.global_position + jog.frente() * 12.0
		jog.conjurador.usar(id, alvo)
		await F.esperar_seg(1.0)
		cam.guinada = jog.rotation.y + PI
		cam.arfagem = -0.35
		cam.distancia = 10.0
		await F.esperar_seg(8.0)
		await F.foto("%d_%s" % [n, id])
		print("BIOMA ", mundo_j.dados.bioma_em(jog.global_position.x, jog.global_position.z).get("id", "?"), " ", mundo_j.poder_global.ativos.keys())
		n += 1
	print("ATIVOS ", mundo_j.poder_global.ativos.keys())
