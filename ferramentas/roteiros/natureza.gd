extends Node
## Foto do criador de plantas (editor Natureza): um cristal novo e uma árvore
## inclinada, num mundo de teste que é apagado no fim.

func rodar() -> void:
	var F := Fotografo
	await F.esperar(5)
	var pid := Projeto.criar("fotos natureza", 512, 3, "fotos_natureza")
	Projeto.abrir(pid)
	get_tree().change_scene_to_file("res://editores/editor.tscn")
	await F.esperar(8)
	var te: TelaEditores = get_tree().current_scene
	te._abrir("natureza")
	await F.esperar(4)
	var ed: EditorNatureza = null
	for c: Node in te.find_children("*", "EditorNatureza", true, false):
		ed = c
	ed._forma_nova = "cristal"
	ed._nova()
	await F.esperar(4)
	await F.foto("98_criador_cristal")
	ed._forma_nova = "copa"
	ed._nova()
	ed.mudar("t", func(x: Dictionary) -> void: x["params"] = {"inclinar": 22.0, "bolas": 5, "achatar": 0.7, "copa": 1.2})
	ed.montar()
	await F.esperar(4)
	await F.foto("98b_criador_arvore")
	Projeto.fechar()
	Projeto.remover(pid)
