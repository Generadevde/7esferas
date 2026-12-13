extends Node
## Fotos da Armadura Gigante: as três fases segurando (de frente), o soco
## gigante num inimigo e andando (atrás, como no jogo).

var F: Node
var jogo: Jogo
var j: Pessoa
var cam: CameraOmbro


func rodar() -> void:
	F = Fotografo
	Jogo.modo_inicial = "arena"
	get_tree().change_scene_to_file("res://interface/jogo.tscn")
	await F.esperar(5)
	jogo = get_tree().current_scene
	while not jogo.pronto:
		await F.esperar(5)
	Relogio.restaurar({"minutos": 16.0 * 60.0})
	Relogio.escala = 0.0
	j = jogo.jogador
	cam = jogo.camera
	jogo.painel_arena.visible = false
	j.conjurador.livre = true
	j.conjurador.aprender("armadura_gigante")
	var lugar := j.global_position + Vector3(-14, 0, 12)
	lugar.y = jogo.mundo.altura(lugar.x, lugar.z) + 0.1
	j.global_position = lugar
	cam.arfagem = -0.12
	await F.esperar_seg(0.8)
	var frente := j.frente()
	var livre := Camera3D.new()
	jogo.add_child(livre)
	livre.fov = 50
	var lado := frente.cross(Vector3.UP).normalized()
	livre.look_at_from_position(j.global_position + frente * 13.0 + lado * 5.0 + Vector3(0, 3.0, 0), j.global_position + Vector3(0, 3.2, 0))
	livre.current = true
	j.conjurador.usar("armadura_gigante", j.global_position + frente * 5.0 + Vector3(0, 1, 0))
	await F.esperar_seg(0.45)
	await F.foto("60_gigante_fase1_esqueleto")
	await F.esperar_seg(0.9)
	await F.foto("61_gigante_fase2_tronco")
	await F.esperar_seg(0.9)
	await F.foto("62_gigante_fase3_inteiro")
	j.conjurador.soltar()
	await F.esperar_seg(0.6)
	# um inimigo na frente e o soco gigante (vista de lado)
	frente = j.frente()
	lado = frente.cross(Vector3.UP).normalized()
	var f := GeradorPessoas.gerar(91, {"idade": 30.0})
	f["id"] = "alvo_gigante"
	var ini := Pessoa.new(f)
	jogo.mundo.entidades.add_child(ini)
	var pi := j.global_position + frente * 4.2
	pi.y = jogo.mundo.altura(pi.x, pi.z)
	ini.global_position = pi
	ini.look_at(j.global_position, Vector3.UP)
	livre.look_at_from_position(j.global_position + frente * 2.0 + lado * 14.0 + Vector3(0, 2.5, 0), j.global_position + frente * 2.0 + Vector3(0, 3.0, 0))
	await F.esperar_seg(0.5)
	j.luta.pedir("soco")
	await F.esperar_seg(0.2)
	await F.foto("63_gigante_soco")
	await F.esperar_seg(0.45)
	await F.foto("64_gigante_depois_do_soco")
	# andando, com a câmera do jogo
	livre.current = false
	cam.camera.current = true
	for i in 45:
		j.querer_dir = j.frente().rotated(Vector3.UP, 0.6)
		await get_tree().physics_frame
	await F.foto("65_gigante_andando")
	j.querer_dir = Vector3.ZERO
