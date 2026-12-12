extends Node
## Fotos do editor de magias: ficha, peça escolhida e o teste na prévia.

func rodar() -> void:
	var F := Fotografo
	get_tree().change_scene_to_file("res://editores/editor.tscn")
	await F.esperar(10)
	var tela: Node = get_tree().current_scene
	var ed: EditorMagias = null
	while ed == null:
		await F.esperar(2)
		for c: Node in tela.find_children("*", "EditorMagias", true, false):
			ed = c
	ed._abrir("esfera_cinergica")
	await F.esperar_seg(1.0)
	await F.foto("01_editor_ficha")
	ed._peca_sel = 2
	ed._atualizar_tudo()
	await F.esperar_seg(0.5)
	await F.foto("02_editor_peca")
	ed._segurar.value = 0.6
	ed._testar()
	await F.esperar_seg(2.3)
	await F.foto("03_editor_testando")
	await F.esperar_seg(4.5)
	await F.foto("04_editor_balanco")
	ed._abrir("olho_da_marquesa")
	await F.esperar_seg(0.5)
	ed._testar()
	await F.esperar_seg(1.8)
	await F.foto("05_editor_marquesa")
