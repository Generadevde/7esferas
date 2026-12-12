extends Node
## Fotos da parte 2 do editor de mundo: biomas, rio com cachoeira, lava,
## chuva/neve e o mapa topográfico. PARTE=a|b|c para rodar em pedaços.

func rodar() -> void:
	var F := Fotografo
	var parte := OS.get_environment("PARTE")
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
	Relogio.restaurar({"minutos": 10.0 * 60.0})
	Relogio.escala = 0.0
	var pivo := ed.cam.get_parent() as Node3D
	var centro := ed.mundo.dados.ponto_inicial()
	if parte == "" or parte == "a":
		# biomas vistos de cima
		ed._escolher("biomas")
		var w := ed.abrir_mapa("biomas")
		await F.esperar_seg(2.0)
		await F.foto("04_mapa_biomas")
		w.queue_free()
		ed._alternar_cima()
		pivo.global_position = centro + Vector3(0, 520, 0)
		ed.mundo.terreno.material.set_shader_parameter("ver", 1)
		await F.esperar_seg(20.0)
		await F.foto("05_temperatura_de_cima")
		ed.mundo.terreno.material.set_shader_parameter("ver", 0)
		ed._alternar_cima()
	if parte == "" or parte == "b":
		# rio descendo um morro (cachoeira) e um lago de lava
		var d := ed.mundo.dados
		var morro := centro + Vector3(-20, 0, -40)
		ed._escolher("elevar")
		ed.raio = 26.0
		ed.forca = 6.0
		ed.queda = 0.9
		ed._mira = morro
		ed._pintando = true
		ed._registro = {}
		for i in 25:
			ed._pincelar(0.1)
		ed._pintando = false
		ed.mundo.clima.previa = "limpo"
		ed.mundo.clima.forcar("limpo")
		ed.mundo.clima.intensidade = 0.0
		ed._escolher("rio")
		ed.largura_rio = 7.0
		ed.profundidade_rio = 1.6
		ed.velocidade_rio = 2.5
		var pts: Array = []
		for p: Vector3 in [morro + Vector3(-6, 0, -8), morro + Vector3(4, 0, 6), morro + Vector3(10, 0, 26), centro + Vector3(-4, 0, 6), centro + Vector3(30, 0, 20)]:
			pts.append(Vector3(p.x, d.altura(p.x, p.z), p.z))
		ed.criar_rio(pts)
		var pl := centro + Vector3(38, 0, -16)
		ed._escolher("abaixar")
		ed.raio = 10.0
		ed.forca = 5.0
		ed._mira = Vector3(pl.x, d.altura(pl.x, pl.z), pl.z)
		ed._pintando = true
		for i in 12:
			ed._pincelar(0.1)
		ed._pintando = false
		ed._escolher("bioma")
		ed._bioma_pincel = "vulcao"
		ed.raio = 16.0
		ed._mira = Vector3(pl.x, d.altura(pl.x, pl.z), pl.z)
		ed._pintando = true
		ed._registro = {}
		ed._pincelar(0.1)
		ed._pintando = false
		ed._escolher("lago")
		ed.fluido = "lava"
		ed.raio = 8.0
		ed._mira = Vector3(pl.x, d.altura(pl.x, pl.z) + 2.4, pl.z)
		ed._clique()
		pivo.global_position = centro + Vector3(52, 30, 38)
		ed._guinada = 0.75
		ed._arfagem = -0.45
		Relogio.restaurar({"minutos": 16.8 * 60.0})
		await F.esperar_seg(10.0)
		await F.foto("06_rio_cachoeira_lava")
	if parte == "" or parte == "c":
		for l: Node in ed.mundo.lagos.get_children():
			print("AGUA ", l.name, " ", l.global_position, " chao ", ed.mundo.dados.altura(l.global_position.x, l.global_position.z))
		var pl2 := centro + Vector3(38, 0, -16)
		for l: Node in ed.mundo.lagos.get_children():
			if l is Lago:
				var dl: Dictionary = (l as Lago).def.duplicate()
				dl["nivel"] = ed.mundo.dados.altura(pl2.x, pl2.z) + 3.0
				Registro.registrar("lagos", dl, true)
		pivo.global_position = pl2 + Vector3(-11, 8, 11)
		ed._guinada = -0.78
		ed._arfagem = -0.55
		Relogio.restaurar({"minutos": 18.9 * 60.0})
		ed.mundo.clima.previa = "limpo"
		ed.mundo.clima.forcar("limpo")
		ed.mundo.clima.intensidade = 0.0
		await F.esperar_seg(6.0)
		await F.foto("06b_lava_de_perto")
		pivo.global_position = centro + Vector3(0, 6, 22)
		ed._guinada = 0.0
		ed._arfagem = -0.12
		Relogio.restaurar({"minutos": 13.0 * 60.0})
		ed.mundo.clima.previa = "tempestade"
		ed.mundo.clima.forcar("tempestade")
		ed.mundo.clima.intensidade = 1.0
		ed.mundo.clima.molhado = 1.0
		await F.esperar_seg(6.0)
		await F.foto("07_tempestade")
		ed.mundo.clima.previa = "neve"
		ed.mundo.clima.forcar("neve")
		ed.mundo.clima.intensidade = 1.0
		ed.mundo.clima.molhado = 0.0
		ed.mundo.clima.neve_chao = 1.0
		ed.mundo.clima._t_olhar = 0.0
		await F.esperar_seg(6.0)
		await F.foto("08_neve")
		ed.mundo.clima.previa = "limpo"
		ed.mundo.clima.forcar("limpo")
		ed.mundo.clima.intensidade = 0.0
		ed.mundo.clima.neve_chao = 0.0
		ed.abrir_mapa()
		await F.esperar_seg(2.0)
		await F.foto("09_mapa_topografico")
