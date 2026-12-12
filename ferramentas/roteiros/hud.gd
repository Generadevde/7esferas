extends Node
## Fotos do HUD novo: tela de carregar, HUD com missão de teste, mapa, diário e ficha.

func rodar() -> void:
	var F := Fotografo
	await F.esperar(10)
	Projeto.garantir_principal()
	Projeto.abrir(Projeto.ID_PRINCIPAL)
	Relogio.restaurar({"minutos": 17 * 1440.0 + 10.6 * 60.0})
	get_tree().change_scene_to_file("res://interface/jogo.tscn")
	await F.esperar(3)
	await F.foto("01_carregando")
	var jogo := get_tree().current_scene
	while not jogo.get("pronto"):
		await F.esperar(5)
	Relogio.escala = 0.0
	var cam: CameraOmbro = jogo.get("camera")
	var jog: Pessoa = jogo.get("jogador")
	# dados só de teste para a foto (não ficam no jogo: o projeto não é salvo)
	Missoes.adicionar({"titulo": "Missão de teste", "descricao": "Só para a foto do HUD.",
		"objetivos": [{"texto": "Primeiro objetivo", "feito": true}, {"texto": "Segundo objetivo", "total": 3, "atual": 1}, {"texto": "Terceiro objetivo"}],
		"posicao": [jog.global_position.x + 200, 0, jog.global_position.z - 120]})
	jog.ficha["fome"] = 63.0
	jog.atributos.vida *= 0.78
	jog.atributos.energia *= 0.55
	jog.atributos.estamina *= 0.8
	cam.guinada = jog.rotation.y + 0.5
	cam.arfagem = -0.15
	await F.esperar_seg(3.0)
	await F.foto("02_hud")
	var ex: Exploracao = jogo.get("exploracao")
	var p := jog.global_position
	for i in 26:
		var a := i * 0.6
		ex.revelar(p + Vector3(cos(a), 0, sin(a)) * (40.0 + i * 22.0), 140.0)
	jogo.abrir_tela("mapa")
	await F.esperar(4)
	var im: ImagemMundo = jogo.get("imagem_mundo")
	while not im.pronta():
		await F.esperar(5)
	await F.esperar(6)
	await F.foto("03_mapa")
	(jogo.get("tela_aberta") as TelaJogo).fechar()
	await F.esperar(3)
	jogo.abrir_tela("diario")
	await F.esperar(6)
	await F.foto("04_diario")
	(jogo.get("tela_aberta") as TelaJogo).fechar()
	await F.esperar(3)
	jogo.abrir_tela("personagem")
	await F.esperar(8)
	await F.foto("05_personagem")
	(jogo.get("tela_aberta") as TelaJogo).fechar()
	Relogio.restaurar({"minutos": 17 * 1440.0 + 22.0 * 60.0})
	Relogio.escala = 0.0
	await F.esperar_seg(1.5)
	await F.foto("06_hud_noite")
