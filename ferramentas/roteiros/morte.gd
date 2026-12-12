extends Node
## Fotos: tela de criar pessoa, morte do jogador, escolher entre 5.

func rodar() -> void:
	var F := Fotografo
	var c := CriarPessoa.new()
	get_tree().root.add_child(c)
	await F.esperar_seg(1.0)
	await F.foto("01_criar_pessoa")
	c._idade.value = 9
	c._escolher_esfera("tempo")
	c._sexo.select(1)
	c._atualizar_corpo()
	await F.esperar_seg(0.6)
	await F.foto("02_criar_crianca")
	c.queue_free()
	Jogo.modo_inicial = "arena"
	get_tree().change_scene_to_file("res://interface/jogo.tscn")
	await F.esperar(5)
	var jogo: Jogo = get_tree().current_scene
	while not jogo.pronto:
		await F.esperar(5)
	Relogio.restaurar({"minutos": 17.0 * 60.0})
	Relogio.escala = 0.0
	var j := jogo.jogador
	var f := GeradorPessoas.gerar(77, {"nivel": 8, "hostis": ["jogador"], "idade": 35.0})
	f["personalidade"] = {"coragem": 1.0, "crueldade": 1.0, "agressividade": 1.0}
	var ini := jogo.criar_npc(f, j.global_position + Vector3(0, 0, -3))
	jogo.camera.guinada = 0.6
	await F.esperar_seg(1.0)
	j.receber_golpe({"dano": 9999.0, "de": ini, "dir": Vector3(0, 0, 1), "empurrao": 3.0, "tipo": "chute", "forte": true, "efeito": "poeira_forte"})
	await F.esperar_seg(1.2)
	await F.foto("03_jogador_derrotado")
	var t := 0.0
	while j.estado != "morto" and t < 12.0:
		await F.esperar_seg(0.25)
		t += 0.25
	print("morto em t=", t, " time_scale ", Engine.time_scale, " pausado ", get_tree().paused)
	for k in 10:
		await F.esperar_seg(1.0)
		print("  +", k, " ", Time.get_ticks_msec(), " filhos ", jogo.interface.get_child_count())
	print("filhos interface: ", jogo.interface.get_children().map(func(n: Node) -> String: return n.name))
	await F.foto("04_tela_morte")
	var tela: TelaMorte = jogo.interface.get_node_or_null("TelaMorte")
	if tela:
		tela._escolher()
		await F.esperar_seg(0.5)
		await F.foto("05_escolher_5")
	print("estado jogador: ", j.estado, " cronica: ", Cronica.entradas.size(), " vidas: ", Cronica.vidas.size())
