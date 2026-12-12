extends Node
## Fotos da luta na arena: boneco, chute, soco, inimigo lutando, derrota.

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
	var cam := jogo.camera
	cam.guinada = 0.0
	cam.arfagem = -0.15
	j.rotation.y = 0.0
	await F.esperar_seg(1.0)
	var painel: PainelArena = jogo.painel_arena
	painel._boneco()
	var b: Boneco = painel._criados[-1]
	b.global_position = j.global_position + Vector3(0, 0, -1.6)
	b.global_position.y = jogo.mundo.altura(b.global_position.x, b.global_position.z)
	cam.guinada = 0.9
	await F.esperar_seg(0.5)
	j.luta.pedir("chute")
	await F.esperar_seg(0.33)
	await F.foto("01_chute_boneco")
	await F.esperar_seg(0.8)
	j.luta.pedir("soco")
	await F.esperar_seg(0.17)
	await F.foto("02_soco_boneco")
	await F.esperar_seg(1.0)
	painel._limpar()
	# inimigo
	var f := GeradorPessoas.gerar(55, {"nivel": 2, "hostis": ["jogador"], "idade": 28.0, "esfera": "materia"})
	var ini := jogo.criar_npc(f, j.global_position + Vector3(0, 0, -5))
	ini.rotation.y = PI
	cam.guinada = 0.7
	painel._vida_inf = true
	await F.esperar_seg(2.5)
	await F.foto("03_inimigo_chega")
	for k in 6:
		j.querer_olhar = (ini.global_position - j.global_position).normalized()
		j.luta.pedir("soco" if k % 3 != 2 else "chute")
		await F.esperar_seg(0.28)
		if k == 2:
			await F.foto("04_troca_de_golpes")
		await F.esperar_seg(0.4)
	await F.esperar_seg(1.0)
	await F.foto("05_luta")
	# derrota
	ini.receber_golpe({"dano": 9999.0, "de": j, "dir": (ini.global_position - j.global_position).normalized(), "empurrao": 4.0, "tipo": "chute", "forte": true, "efeito": "poeira_forte", "ponto": ini.global_position + Vector3(0, 1.1, 0)})
	await F.esperar_seg(1.4)
	await F.foto("06_derrotado")
	print("nivel ", j.ficha.get("nivel"), " xp ", j.ficha.get("xp"), " forca ", j.atributos.valor("forca"), " estado ini ", ini.estado)
