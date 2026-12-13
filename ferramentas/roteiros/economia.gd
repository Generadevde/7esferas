extends Node
## Fotos da economia: comércio com serviços, editor de lojas e de leis.

func rodar() -> void:
	var F := Fotografo
	await F.esperar(5)
	Projeto.abrir("fotos_vila_gerada")
	Relogio.restaurar({"minutos": 2 * 1440.0 + 13.0 * 60.0})
	get_tree().change_scene_to_file("res://interface/jogo.tscn")
	await F.esperar(3)
	var jogo := get_tree().current_scene
	while not jogo.get("pronto"):
		await F.esperar(5)
	var mundo_j: Mundo = jogo.get("mundo")
	var jog: Pessoa = jogo.get("jogador")
	await F.esperar_seg(3.0)
	jog.ficha["ouro"] = 180
	Inventario.dar(jog.ficha, "carne_crua", 3)
	Inventario.dar(jog.ficha, "espada_ferro", 1)
	var vendedor: Pessoa = null
	for p: Pessoa in mundo_j.populacao.vivos.values():
		if str(p.ficha.get("profissao", "")) == "taverneiro":
			vendedor = p
	if vendedor == null:
		for p2: Pessoa in mundo_j.populacao.vivos.values():
			if Loja.vende(p2.ficha):
				vendedor = p2
	print("VENDEDOR ", vendedor.ficha.get("nome") if vendedor else "nenhum")
	if vendedor:
		vendedor.ficha["loja"] = "taverna"
		vendedor.ficha.erase("estoque_dia")
		vendedor.ficha["inventario"] = []
		jogo.abrir_comercio(vendedor)
		await F.esperar_seg(1.5)
		await F.foto("39_comercio_servicos")
	get_tree().change_scene_to_file("res://editores/editor.tscn")
	await F.esperar(8)
	var te: TelaEditores = get_tree().current_scene
	te._abrir("itens")
	await F.esperar(6)
	var ed: EditorItens = null
	for c: Node in te.find_children("*", "EditorItens", true, false):
		ed = c
	ed.secao = "lojas"
	ed._montar()
	await F.esperar(3)
	for c2: Node in te.find_children("*", "EditorLojas", true, false):
		(c2 as EditorLojas).atual = "ferreiro"
		(c2 as EditorLojas)._montar()
	await F.esperar_seg(1.0)
	await F.foto("40_editor_lojas")
	te._abrir("pessoas")
	await F.esperar(6)
	for c3: Node in te.find_children("*", "EditorPessoas", true, false):
		(c3 as EditorPessoas).secao = "leis"
		(c3 as EditorPessoas)._montar()
	await F.esperar_seg(1.5)
	await F.foto("41_editor_leis")
