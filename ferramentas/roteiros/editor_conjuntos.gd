extends Node
## Foto do editor de conjuntos (Itens → Conjuntos).

func rodar() -> void:
	var F := Fotografo
	await F.esperar(5)
	Projeto.abrir("fotos_vila")
	get_tree().change_scene_to_file("res://editores/editor.tscn")
	await F.esperar(8)
	var te: TelaEditores = get_tree().current_scene
	te._abrir("itens")
	await F.esperar(6)
	var ed: EditorItens = null
	for c: Node in te.find_children("*", "EditorItens", true, false):
		ed = c
	ed.secao = "conjuntos"
	ed._montar()
	await F.esperar_seg(1.5)
	await F.foto("35_editor_conjuntos")
	ed.secao = "slots"
	ed._montar()
	await F.esperar_seg(1.5)
	await F.foto("36_editor_lugares_do_corpo")
