extends Node
## Foto da linha do tempo do editor de magias: teste e depois ir a 0,8 s.

func rodar() -> void:
	var F := Fotografo
	await F.esperar(5)
	get_tree().change_scene_to_file("res://editores/editor.tscn")
	await F.esperar(8)
	var te: TelaEditores = get_tree().current_scene
	te._abrir("magias")
	await F.esperar(4)
	var ed: EditorMagias = null
	for c: Node in te.find_children("*", "EditorMagias", true, false):
		ed = c
	ed._abrir("fusao_de_nucleos")
	await F.esperar(3)
	ed._props_peca(1)
	ed._peca_sel = 1
	ed._testar()
	await F.esperar_seg(4.0)
	ed._linha.ir_para.emit(0.8)
	await F.esperar(150)
	await F.foto("99_linha_do_tempo")
	Engine.time_scale = 1.0
