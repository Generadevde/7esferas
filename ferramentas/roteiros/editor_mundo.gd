extends Node
## Fotos do editor de mundo: esculpir uma colina, pintar, estrada, lago e a
## vista de cima.

func rodar() -> void:
	var F := Fotografo
	# um projeto só para as fotos: o mundo principal não muda
	if Projeto.existe("fotos_editor") and OS.get_environment("PARTE") in ["", "a"]:
		Projeto.remover("fotos_editor")
	if not Projeto.existe("fotos_editor"):
		Projeto.criar("Fotos do editor", 4096, 7, "fotos_editor")
	Projeto.abrir("fotos_editor")
	get_tree().change_scene_to_file("res://editores/editor.tscn")
	await F.esperar(8)
	var tela: TelaEditores = get_tree().current_scene
	tela._abrir("mundo")
	await F.esperar(10)
	var ed: EditorMundo = null
	for c: Node in tela.find_children("*", "EditorMundo", true, false):
		ed = c
	Relogio.restaurar({"minutos": 9.5 * 60.0})
	Relogio.escala = 0.0
	var pivo := ed.cam.get_parent() as Node3D
	var centro := ed.mundo.dados.ponto_inicial()
	pivo.global_position = centro + Vector3(0, 34, 46)
	ed._guinada = 0.0
	ed._arfagem = -0.55
	await F.esperar_seg(4.0)
	# colina
	ed._escolher("elevar")
	ed.raio = 14.0
	ed.forca = 8.0
	ed._mira = centro + Vector3(0, 0, -6)
	ed._alvo_h = centro.y
	ed._pintando = true
	ed._registro = {}
	for i in 30:
		ed._pincelar(0.1)
	ed._pintando = false
	ed._escolher("terracear")
	ed.raio = 10.0
	ed.degrau = 2.5
	ed._mira = centro + Vector3(0, 8, -6)
	for i in 20:
		ed._pincelar(0.1)
	ed._escolher("pedra")
	ed.raio = 7.0
	ed._mira = centro + Vector3(0, 8, -6)
	for i in 10:
		ed._pincelar(0.1)
	# estrada
	ed._escolher("estrada")
	ed._pontos = [centro + Vector3(-30, 0, 18), centro + Vector3(-4, 0, 10), centro + Vector3(22, 0, 16)]
	ed._terminar_linha()
	# lago
	ed._escolher("lago")
	ed.raio = 9.0
	var pl := centro + Vector3(26, 0, -12)
	pl.y = ed.mundo.altura(pl.x, pl.z)
	ed._escolher("abaixar")
	ed.raio = 11.0
	ed.forca = 6.0
	ed._mira = pl
	for i in 15:
		ed._pincelar(0.1)
	ed._escolher("lago")
	ed.raio = 9.0
	ed._mira = Vector3(pl.x, ed.mundo.altura(pl.x, pl.z), pl.z)
	ed._clique()
	ed._escolher("elevar")
	ed.raio = 14.0
	await F.esperar_seg(5.0)
	if OS.get_environment("PARTE") != "3":
		await F.foto("01_editor_mundo")
	ed._escolher("gerador")
	await F.esperar_seg(1.0)
	if OS.get_environment("PARTE") != "3":
		await F.foto("02_editor_mundo_gerador")
	ed._alternar_cima()
	pivo.global_position = centro + Vector3(0, 300, 0)
	await F.esperar_seg(12.0)
	await F.foto("03_editor_mundo_de_cima")
