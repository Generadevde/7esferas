extends SceneTree
## Gera docs/BALANCO.md com as tabelas do Balanco (rodar headless):
## godot --headless --path . -s ferramentas/balanco.gd


func _init() -> void:
	await process_frame
	var texto: String = (load("res://nucleo/balanco.gd") as GDScript).call("gerar_doc")
	var f := FileAccess.open("res://docs/BALANCO.md", FileAccess.WRITE)
	f.store_string(texto)
	f.close()
	print("BALANCO ok")
	quit()
