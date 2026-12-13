extends Node
## Foto dos pincéis novos do editor de mundo: carimbo de cratera com
## simetria em 4 e uma área selecionada, num mundo de teste apagado no fim.

func rodar() -> void:
	var F := Fotografo
	await F.esperar(5)
	var pid := Projeto.criar("fotos pinceis", 512, 3, "fotos_pinceis")
	Projeto.abrir(pid)
	get_tree().change_scene_to_file("res://editores/editor.tscn")
	await F.esperar(8)
	var te: TelaEditores = get_tree().current_scene
	te._abrir("mundo")
	await F.esperar(20)
	var ed: EditorMundo = null
	for c: Node in te.find_children("*", "EditorMundo", true, false):
		ed = c
	var pivo := ed.cam.get_parent() as Node3D
	var centro := Vector3(256, 0, 256)
	centro.y = ed.mundo.altura(256, 256)
	pivo.global_position = centro + Vector3(0, 70, 75)
	ed._guinada = 0.0
	ed._arfagem = -0.75
	await F.esperar(30)
	ed._escolher("carimbo")
	var ft := ed._ter
	ft.carimbo = "cratera"
	ft.tamanho = 26.0
	ft.altura = 6.0
	ft.simetria = "giro4"
	ft.centro_sim = Vector2(256, 256)
	ft.clique(Vector3(276, centro.y, 256))
	ft.carimbo = "morro"
	ft.simetria = ""
	ft.tamanho = 30.0
	ft.altura = 9.0
	ft.clique(centro)
	ed._escolher("selecao")
	ft.selecao = Rect2(226, 226, 60, 60)
	ft._desenhar()
	ed._montar_props()
	await F.esperar(60)
	await F.foto("100_pinceis")
	Projeto.fechar()
	Projeto.remover(pid)
