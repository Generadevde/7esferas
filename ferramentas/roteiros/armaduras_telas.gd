extends Node
## Fotos das telas das armaduras: o jogador vestido no jogo, o inventário com a
## comparação de troca, e o editor de itens (peça no corpo, conjuntos).

func rodar() -> void:
	var F := Fotografo
	await F.esperar(5)
	Projeto.abrir("fotos_vila")
	Relogio.restaurar({"minutos": 4 * 1440.0 + 11.0 * 60.0})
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
	for id: String in ["elmo_dragao", "armadura_dragao", "manoplas_dragao", "grevas_dragao", "manto_vazio", "escudo_ferro", "espada_ferro",
		"peitoral_ferro", "botas_dragao", "rubi", "ametista", "tunica_tecido"]:
		Inventario.dar(jog.ficha, id, 1)
	for id2: String in ["elmo_dragao", "armadura_dragao", "manoplas_dragao", "grevas_dragao", "manto_vazio", "escudo_ferro", "espada_ferro"]:
		Inventario.equipar(jog, id2)
	Equipamento.desgastar(jog, 900.0)
	cam.guinada = jog.rotation.y + PI * 0.85
	cam.arfagem = -0.12
	cam.distancia = 3.0
	await F.esperar_seg(3.0)
	await F.foto("30_armadura_no_jogo")
	jogo.abrir_tela("inventario")
	await F.esperar_seg(1.5)
	var tela: TelaInventario = null
	for t: Node in jogo.find_children("*", "TelaInventario", true, false):
		tela = t
	var l := Inventario.lista(jog.ficha)
	for i in l.size():
		if str(l[i]["id"]) == "botas_dragao":
			tela._sel = i
	tela._atualizar()
	await F.esperar_seg(1.0)
	await F.foto("31_inventario_comparacao")
	for i2 in l.size():
		if str(l[i2]["id"]) == "peitoral_ferro":
			tela._sel = i2
	tela._atualizar()
	await F.esperar_seg(1.0)
	await F.foto("32_inventario_troca_ruim")
	tela.fechar()
	await F.esperar_seg(0.5)
	get_tree().change_scene_to_file("res://editores/editor.tscn")
	await F.esperar(8)
	var te: TelaEditores = get_tree().current_scene
	te._abrir("itens")
	await F.esperar(6)
	var ed: EditorItens = null
	for c: Node in te.find_children("*", "EditorItens", true, false):
		ed = c
	ed.atual = "elmo_dragao"
	ed._montar()
	await F.esperar_seg(2.0)
	await F.foto("33_editor_peca_no_corpo")
	ed.secao = "conjuntos"
	ed._montar()
	await F.esperar_seg(1.5)
	await F.foto("34_editor_conjuntos")
