extends Node
## Roteiros de fotos e de testes visuais.
## Com FOTO_ROTEIRO=<nome> no ambiente, roda ferramentas/roteiros/<nome>.gd
## (um Node com `func rodar() -> void`, que pode usar await) e salva as fotos em
## FOTO_SAIDA (pasta). Sem a variável, não faz nada.

var saida := "/tmp/fotos"
var ativo := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var nome := OS.get_environment("FOTO_ROTEIRO")
	if nome == "":
		return
	ativo = true
	if OS.get_environment("FOTO_SAIDA") != "":
		saida = OS.get_environment("FOTO_SAIDA")
	DirAccess.make_dir_recursive_absolute(saida)
	var arq := "res://ferramentas/roteiros/%s.gd" % nome
	if not ResourceLoader.exists(arq):
		push_error("Roteiro não encontrado: " + arq)
		get_tree().quit(1)
		return
	await get_tree().process_frame
	var r: Node = (load(arq) as GDScript).new()
	r.name = "Roteiro"
	add_child(r)
	await r.call("rodar")
	get_tree().quit()


func esperar(quadros: int) -> void:
	for i in quadros:
		await get_tree().process_frame


func esperar_seg(seg: float) -> void:
	await get_tree().create_timer(seg, true, false, false).timeout


func foto(nome: String) -> String:
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	var arq := saida.path_join(nome + ".png")
	img.save_png(arq)
	print("FOTO ", arq)
	return arq


## Aperta e solta uma ação (para roteiros que simulam o jogador).
func apertar(acao: String, seg := 0.1) -> void:
	Input.action_press(acao)
	await esperar_seg(seg)
	Input.action_release(acao)
