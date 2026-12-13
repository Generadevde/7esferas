extends Node
## Fotos do menu inicial: o menu, a janela de atualizar e os créditos.

func rodar() -> void:
	var F := Fotografo
	await F.esperar(5)
	get_tree().change_scene_to_file("res://interface/menu_principal.tscn")
	await F.esperar(30)
	await F.foto("105_menu")
	var menu := get_tree().current_scene
	menu.call("_atualizar")
	for k in 40:
		await F.esperar_seg(0.5)
		var t := menu.find_children("*", "RichTextLabel", true, false)
		if not t.is_empty() and not (t[0] as RichTextLabel).text.begins_with("Procurando"):
			break
	await F.esperar(5)
	await F.foto("106_atualizar")
	menu.call("_creditos")
	await F.esperar(10)
	await F.foto("107_creditos")
