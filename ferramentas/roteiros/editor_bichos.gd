extends Node
## Fotos do editor de bichos: corpo e comportamento.

func rodar() -> void:
	var F := Fotografo
	Projeto.abrir("fotos_editor")
	get_tree().change_scene_to_file("res://editores/editor.tscn")
	await F.esperar(8)
	var tela: TelaEditores = get_tree().current_scene
	tela._abrir("pessoas")
	await F.esperar(8)
	var ed: EditorPessoas = null
	for c: Node in tela.find_children("*", "EditorPessoas", true, false):
		ed = c
	ed.secao = "bichos"
	ed._montar()
	await F.esperar(4)
	var eb: EditorBichos = null
	for c2: Node in tela.find_children("*", "EditorBichos", true, false):
		eb = c2
	eb.atual = "cavalo"
	eb.grupo = "Corpo"
	eb._montar_lista()
	eb._montar_dir()
	eb._previa()
	await F.esperar_seg(2.0)
	await F.foto("34_editor_bichos_corpo")
	eb.atual = "lobo"
	eb.grupo = "Comportamento"
	eb.anim = "correr"
	eb._montar_lista()
	eb._montar_dir()
	eb._previa()
	await F.esperar_seg(2.0)
	await F.foto("35_editor_bichos_comportamento")
	# mudar a forma na hora: chifres maiores na cabra
	eb.atual = "cabra"
	eb.grupo = "Corpo"
	eb._montar_dir()
	eb.mudar("forma/chifres", ["curvo_tras", 0.45])
	await F.esperar_seg(1.0)
	await F.foto("36_editor_bichos_mudou")
	Comandos.desfazer()
	await F.esperar_seg(0.5)
	print("DESFEZ chifres=", Registro.obter("especies", "cabra")["forma"]["chifres"])
