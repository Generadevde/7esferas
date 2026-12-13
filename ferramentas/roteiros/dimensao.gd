extends Node
## Arquipélago do Vazio: a vila vai para outra dimensão, fica o portal, e o
## jogador atravessa. Usa uma cópia descartável (fotos_dimensao).

func _esperar_jogo() -> Node:
	var F := Fotografo
	await F.esperar(3)
	var jogo := get_tree().current_scene
	while jogo == null or not jogo.get("pronto"):
		await F.esperar(5)
		jogo = get_tree().current_scene
	return jogo


func rodar() -> void:
	var F := Fotografo
	await F.esperar(5)
	Projeto.abrir("fotos_dimensao")
	Relogio.restaurar({"minutos": 2 * 1440.0 + 16.0 * 60.0})
	get_tree().change_scene_to_file("res://interface/jogo.tscn")
	var jogo: Node = await _esperar_jogo()
	var mundo_j: Mundo = jogo.get("mundo")
	mundo_j.clima.previa = "limpo"
	mundo_j.clima.forcar("limpo")
	var jog: Pessoa = jogo.get("jogador")
	var cam: CameraOmbro = jogo.get("camera")
	jog.atributos.base["energia_max"] = 999.0
	jog.atributos._mudou()
	jog.atributos.energia = 999.0
	await F.esperar_seg(2.0)
	jog.conjurador.aprender("c12_arquipelago_do_vazio")
	jog.conjurador.usar("c12_arquipelago_do_vazio", jog.global_position + jog.frente() * 8.0)
	await F.esperar_seg(4.0)
	var portais := get_tree().get_nodes_in_group("portais_dimensao")
	print("PORTAIS ", portais.size(), " CONSTRUCOES ", mundo_j.construcoes.get_child_count())
	if portais.is_empty():
		await F.foto("49_sem_portal")
		return
	var portal := portais[0] as Node3D
	var lado := Vector3(0.6, 0, 0.8).normalized()
	jog.global_position = portal.global_position + lado * 9.0 + Vector3(0, 0.5, 0)
	jog.rotation.y = atan2(lado.x, lado.z)    # -z do corpo aponta para o portal
	await F.esperar_seg(1.5)
	cam.guinada = jog.rotation.y
	cam.arfagem = -0.15
	cam.distancia = 6.0
	await F.esperar_seg(1.5)
	await F.foto("49_portal_no_lugar_da_vila")
	var meta: Dictionary = portal.get_meta("portal")
	var pp: Array = meta.get("pos", [0, 0, 0])
	jogo.viajar_dimensao(str(meta.get("para", "")), Vector3(float(pp[0]), float(pp[1]), float(pp[2])))
	jogo = await _esperar_jogo()
	mundo_j = jogo.get("mundo")
	jog = jogo.get("jogador")
	cam = jogo.get("camera")
	print("DIMENSAO ", Mundo.dimensao, " CONSTRUCOES ", mundo_j.construcoes.get_child_count())
	await F.esperar_seg(4.0)
	jog.rotation.y = atan2(-0.6, -0.8)
	cam.guinada = jog.rotation.y
	cam.arfagem = -0.3
	cam.distancia = 9.0
	await F.esperar_seg(1.5)
	await F.foto("50_dentro_do_arquipelago")
