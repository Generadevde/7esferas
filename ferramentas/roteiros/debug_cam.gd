extends Node
func rodar() -> void:
	var F := Fotografo
	Projeto.garantir_principal()
	Projeto.abrir(Projeto.ID_PRINCIPAL)
	get_tree().change_scene_to_file("res://interface/jogo.tscn")
	await F.esperar(5)
	var jogo := get_tree().current_scene
	while not jogo.get("pronto"):
		await F.esperar(5)
	await F.esperar_seg(1.0)
	var cam: CameraOmbro = jogo.get("camera")
	var jog: Pessoa = jogo.get("jogador")
	print("jog ", jog.global_position, " cam node ", cam.global_position, " camera ", cam.camera.global_position, " hit ", cam.braco.get_hit_length(), " len ", cam.braco.spring_length)
	print("corpo esc ", jog.corpo.scale, " corpo pos ", jog.corpo.global_position, " cabeca ", jog.cabeca())
	for c in jog.corpo.esqueleto.get_children():
		if c is MeshInstance3D:
			print("  mesh ", c.name, " vis ", c.visible, " layers ", c.layers, " aabb ", c.get_aabb())
