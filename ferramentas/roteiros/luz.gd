extends Node
func rodar() -> void:
	var F := Fotografo
	Projeto.garantir_principal()
	Projeto.abrir(Projeto.ID_PRINCIPAL)
	Relogio.restaurar({"minutos": 10.0 * 60.0})
	get_tree().change_scene_to_file("res://interface/jogo.tscn")
	await F.esperar(5)
	var jogo := get_tree().current_scene
	while not jogo.get("pronto"):
		await F.esperar(5)
	Relogio.escala = 0.0
	var cam: CameraOmbro = jogo.get("camera")
	var jog: Pessoa = jogo.get("jogador")
	var np := jog.global_position + Vector3(0, 0, -25)
	np.y = (jogo.get("mundo") as Mundo).altura(np.x, np.z) + 0.1
	jog.global_position = np
	cam.guinada = 0.4
	cam.arfagem = -0.12
	await F.esperar_seg(4.0)
	await F.foto("luz_" + OS.get_environment("TONEMAP") + "_" + OS.get_environment("AMB"))
