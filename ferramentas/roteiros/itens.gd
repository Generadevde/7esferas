extends Node
## Fotos dos itens: espada na mão, inventário, comércio e o editor de itens.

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
	for par: Array in [["espada_orbital", 1], ["roupa_couro", 1], ["capuz", 1], ["pao_rustico", 4], ["elixir_lua", 2], ["tomo_vortice", 1], ["tora", 12], ["lingote_ferro", 3], ["machado", 1], ["anel_cronologico", 1]]:
		Inventario.dar(jog.ficha, str(par[0]), int(par[1]))
	jog.ficha["ouro"] = 140
	Inventario.equipar(jog, "espada_orbital")
	Inventario.equipar(jog, "roupa_couro")
	cam.guinada = jog.rotation.y + PI * 0.75
	cam.arfagem = -0.1
	cam.distancia = 2.6
	await F.esperar_seg(3.0)
	await F.foto("26_espada_na_mao")
	jogo.abrir_tela("inventario")
	await F.esperar_seg(1.5)
	var tela: TelaInventario = null
	for t: Node in jogo.find_children("*", "TelaInventario", true, false):
		tela = t
	tela._sel = 0
	tela._atualizar()
	await F.esperar_seg(1.0)
	await F.foto("27_inventario")
	tela.fechar()
	await F.esperar_seg(1.0)
	var pop := mundo_j.populacao
	var vendedor: Pessoa = null
	for p: Pessoa in pop.vivos.values():
		if Loja.vende(p.ficha):
			vendedor = p
	if vendedor:
		jogo.abrir_comercio(vendedor)
		await F.esperar_seg(1.5)
		await F.foto("28_comercio")
	get_tree().change_scene_to_file("res://editores/editor.tscn")
	await F.esperar(8)
	var te: TelaEditores = get_tree().current_scene
	te._abrir("itens")
	await F.esperar(6)
	var ed: EditorItens = null
	for c: Node in te.find_children("*", "EditorItens", true, false):
		ed = c
	ed.atual = "martelo_tectonico"
	ed._montar()
	await F.esperar_seg(1.5)
	await F.foto("29_editor_itens")
