extends Node
## Fotos do combate (parte 8): quem se rendeu (ajoelhado, com o aviso), a
## escolha do jogador sobre ele e o jogador montado batendo de cima do cavalo.

func rodar() -> void:
	var F := Fotografo
	Jogo.modo_inicial = "arena"
	get_tree().change_scene_to_file("res://interface/jogo.tscn")
	await F.esperar(5)
	var jogo: Jogo = get_tree().current_scene
	while not jogo.pronto:
		await F.esperar(5)
	Relogio.restaurar({"minutos": 15.5 * 60.0})
	Relogio.escala = 0.0
	var j := jogo.jogador
	jogo.painel_arena.visible = false
	var cam := jogo.camera
	cam.arfagem = -0.2
	await F.esperar_seg(0.5)
	var frente := j.frente()
	var lado := frente.cross(Vector3.UP).normalized()
	# um bandido que se rendeu e outro de pé, ainda bravo
	var fb := GeradorPessoas.gerar(4401, {"idade": 32.0})
	fb["id"] = "foto_bandido"
	fb["fora_da_lei"] = true
	var b := jogo.criar_npc(fb, j.global_position - lado * 3.0 + frente * 0.6)
	var fb2 := GeradorPessoas.gerar(4402, {"idade": 28.0})
	fb2["id"] = "foto_bandido2"
	var b2 := jogo.criar_npc(fb2, j.global_position - lado * 4.6 + frente * 2.4)
	(b2.get_node("ControleIA") as ControleIA).ativo = false
	await F.esperar_seg(0.8)
	b.look_at(j.global_position, Vector3.UP)
	b.rotation.x = 0.0
	b2.look_at(j.global_position, Vector3.UP)
	b2.rotation.x = 0.0
	Rendicao.render(b, j)
	j.look_at(b.global_position, Vector3.UP)
	j.rotation.x = 0.0
	var livre := Camera3D.new()
	jogo.mundo.add_child(livre)
	var alvo_cam := (j.global_position + b.global_position) * 0.5 + Vector3(0, 0.9, 0)
	livre.look_at_from_position(alvo_cam + frente * 4.2 + Vector3(0, 1.4, 0) - lado * 0.4, alvo_cam, Vector3.UP)
	livre.current = true
	await F.esperar_seg(1.2)
	await F.foto("80_rendido")
	livre.current = false
	cam.camera.current = true
	jogo.decidir_rendido(b)
	await F.esperar_seg(0.8)
	await F.foto("81_decidir_rendido")
	if jogo.tela_aberta:
		jogo.tela_aberta.fechar()
	await F.esperar_seg(0.4)
	b.queue_free()
	b2.queue_free()
	# montado: o cavalo com sela e o jogador batendo de cima
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var fc := Bicho.nova_ficha("cavalo", rng, {})
	fc["idade"] = 5.0
	var c := Bicho.new(fc)
	c.mundo = jogo.mundo
	jogo.mundo.entidades.add_child(c)
	var pc := j.global_position + lado * 2.0
	c.global_position = Vector3(pc.x, jogo.mundo.altura(pc.x, pc.z) + 0.1, pc.z)
	c.dom()["dono"] = str(j.ficha["id"])
	c.ficha["equip"] = {"sela": "sela"}
	c.atualizar_sela()
	Inventario.dar(j.ficha, "espada_ferro", 1)
	Inventario.equipar(j, "espada_ferro")
	await F.esperar_seg(0.5)
	j.montar(c)
	c.rotation.y = j.rotation.y
	var fi := GeradorPessoas.gerar(4403, {"idade": 30.0})
	fi["id"] = "foto_infante"
	var inf := jogo.criar_npc(fi, c.global_position + c.frente() * 2.3)
	(inf.get_node("ControleIA") as ControleIA).ativo = false
	await F.esperar_seg(0.6)
	inf.look_at(c.global_position, Vector3.UP)
	inf.rotation.x = 0.0
	j.direcao_mira = c.frente()
	var livre2 := Camera3D.new()
	jogo.mundo.add_child(livre2)
	var meio := (c.global_position + inf.global_position) * 0.5 + Vector3(0, 1.1, 0)
	livre2.look_at_from_position(meio + c.frente().cross(Vector3.UP).normalized() * 3.6 + Vector3(0, 0.6, 0) + c.frente() * 0.8, meio + Vector3(0, 0.2, 0), Vector3.UP)
	livre2.current = true
	await F.esperar_seg(0.3)
	await F.foto("82a_montado_parado")
	j.luta.pedir("soco")
	await F.esperar_seg(0.25)
	await F.foto("82_montado_batendo")
