extends Node
## Editor de magias com um poder global aberto (operações e prévia do alcance).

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
	ed._abrir("c03_ruptura_continental")
	await F.esperar_seg(1.0)
	var rol := ed._props.get_parent() as ScrollContainer
	await F.esperar(3)
	rol.scroll_vertical = int(rol.get_v_scroll_bar().max_value)
	await F.esperar_seg(0.6)
	await F.foto("51_editor_poder_global")
