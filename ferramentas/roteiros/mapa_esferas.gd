extends Node
## Foto do mapa com as terras das esferas: um mundo novo de teste (fora do
## mundo principal) já com os povoados dos sete reinos.

func rodar() -> void:
	var F := Fotografo
	await F.esperar(5)
	if Projeto.existe("fotos_esferas"):
		Projeto.remover("fotos_esferas")
	Projeto.criar("Esferas", 4096, 11, "fotos_esferas")
	Projeto.abrir("fotos_esferas")
	var m := Mundo.new()
	add_child(m)
	m.montar()
	var res := PovoamentoInicial.povoar(m, {"semente": 11, "vilas": 0, "aldeias": 0})
	print("POVOADOS ", res.keys())
	m.salvar()
	Projeto.salvar_info()
	m.queue_free()
	await F.esperar(2)
	Relogio.restaurar({"minutos": 2 * 1440.0 + 11.0 * 60.0})
	get_tree().change_scene_to_file("res://interface/jogo.tscn")
	await F.esperar(3)
	var jogo := get_tree().current_scene
	while not jogo.get("pronto"):
		await F.esperar(5)
	Relogio.escala = 0.0
	var ex: Exploracao = jogo.get("exploracao")
	var jog: Pessoa = jogo.get("jogador")
	var p := jog.global_position
	for i in 40:
		var a := i * 0.5
		ex.revelar(p + Vector3(cos(a), 0, sin(a)) * (60.0 + i * 30.0), 220.0)
	jogo.abrir_tela("mapa")
	await F.esperar(4)
	var im: ImagemMundo = jogo.get("imagem_mundo")
	while not im.pronta():
		await F.esperar(5)
	await F.esperar(8)
	var t: TelaMapa = jogo.get("tela_aberta")
	t._zoom = 1.0
	t._centralizar()
	await F.esperar(4)
	await F.foto("01_mapa_esferas")
