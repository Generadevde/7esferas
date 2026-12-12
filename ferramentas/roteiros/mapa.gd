extends Node
## Foto só do mapa do mundo (mais rápida que o roteiro do HUD).

func rodar() -> void:
	var F := Fotografo
	await F.esperar(5)
	Projeto.garantir_principal()
	Projeto.abrir(Projeto.ID_PRINCIPAL)
	get_tree().change_scene_to_file("res://interface/jogo.tscn")
	await F.esperar(3)
	var jogo := get_tree().current_scene
	while not jogo.get("pronto"):
		await F.esperar(5)
	var jog: Pessoa = jogo.get("jogador")
	var ex: Exploracao = jogo.get("exploracao")
	var p := jog.global_position
	for i in 40:
		var a := i * 0.55
		ex.revelar(p + Vector3(cos(a), 0, sin(a)) * (30.0 + i * 24.0), 150.0)
	jogo.abrir_tela("mapa")
	await F.esperar(4)
	var im: ImagemMundo = jogo.get("imagem_mundo")
	while not im.pronta():
		await F.esperar(5)
	await F.esperar(6)
	await F.foto("01_mapa")
	var t: TelaMapa = jogo.get("tela_aberta")
	t._zoom_em(t._vista.size * 0.5, 1.0 / 2.4)
	await F.esperar(4)
	await F.foto("02_mapa_longe")
