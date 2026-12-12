extends Node
## Fotos da conversa (4 opções, fala do banco) e de duas pessoas conversando na rua.

func rodar() -> void:
	var F := Fotografo
	await F.esperar(5)
	Projeto.abrir("fotos_vila")
	Relogio.restaurar({"minutos": 3 * 1440.0 + 15.0 * 60.0})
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
	var c0 := mundo_j.dados.ponto_inicial()
	jog.global_position = c0 + Vector3(0, 0.5, 6)
	await F.esperar_seg(8.0)
	var pop := mundo_j.populacao
	var lista := pop.vivos.values()
	# duas pessoas conversando na praça
	var a: Pessoa = lista[0]
	var b: Pessoa = lista[1]
	a.global_position = c0 + Vector3(-1.0, 0.4, 1.0)
	b.global_position = c0 + Vector3(1.0, 0.4, 1.2)
	(a.get_node("Mente") as Mente).comecar("conversar", "foto")
	cam.guinada = 0.0
	cam.arfagem = -0.18
	cam.distancia = 4.5
	for i in 12:
		await F.esperar_seg(1.0)
		var ma := a.get_node("Mente") as Mente
		if ma._chegou and ma.par == b:
			ma._t_anim = 0.0
			ma._falar_alto(["social", "rotina"])
			(b.get_node("Mente") as Mente).call_deferred("_falar_alto", ["oficio", "memoria"])
			break
	await F.esperar_seg(1.5)
	await F.foto("19_conversa_na_rua")
	# conversa com o jogador
	var c: Pessoa = lista[2]
	c.global_position = jog.global_position + Vector3(0, 0, -1.6)
	await F.esperar_seg(1.0)
	jogo.abrir_conversa(c)
	await F.esperar_seg(1.5)
	var tela: TelaConversa = null
	for t: Node in jogo.find_children("*", "TelaConversa", true, false):
		tela = t
	await F.foto("20_conversa_opcoes")
	(tela._opcoes.get_child(0) as Button).pressed.emit()
	await F.esperar_seg(0.5)
	(tela._opcoes.get_child(1) as Button).pressed.emit()
	await F.esperar_seg(1.0)
	await F.foto("21_conversa_sobre_o_lugar")
