extends Node
## Fotos do editor de pessoas: pessoa (aparência e comportamento), culturas e falas.

func rodar() -> void:
	var F := Fotografo
	Projeto.abrir("fotos_vila")
	get_tree().change_scene_to_file("res://editores/editor.tscn")
	await F.esperar(8)
	var tela: TelaEditores = get_tree().current_scene
	tela._abrir("pessoas")
	await F.esperar(8)
	var ed: EditorPessoas = null
	for c: Node in tela.find_children("*", "EditorPessoas", true, false):
		ed = c
	await F.esperar_seg(2.0)
	await F.foto("22_editor_pessoa")
	var abas: TabContainer = ed._dir.get_child(0) if ed._dir.get_child_count() > 0 else null
	if abas:
		abas.current_tab = 2
	await F.esperar_seg(1.0)
	await F.foto("23_editor_comportamento")
	ed.secao = "culturas"
	ed._cultura_sel = "FER"
	ed._montar()
	await F.esperar_seg(1.5)
	await F.foto("24_editor_culturas")
	ed.secao = "falas"
	ed._filtro_falas = {"reino": "ANC", "perfil": "Idoso", "contexto": ""}
	ed._montar()
	await F.esperar_seg(1.5)
	await F.foto("25_editor_falas")
