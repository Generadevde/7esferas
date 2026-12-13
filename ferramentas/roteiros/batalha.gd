extends Node
## Foto da batalha de verdade perto do jogador (guerra entre dois reinos) e
## da caravana passando.

func rodar() -> void:
	var F := Fotografo
	Jogo.modo_inicial = "arena"
	get_tree().change_scene_to_file("res://interface/jogo.tscn")
	await F.esperar(5)
	var jogo: Jogo = get_tree().current_scene
	while not jogo.pronto:
		await F.esperar(5)
	Relogio.restaurar({"minutos": 15.0 * 60.0})
	Relogio.escala = 0.0
	var j := jogo.jogador
	j.rotation.y += PI
	jogo.painel_arena.visible = false
	var m := jogo.mundo
	if m.populacao == null:
		m.populacao = Populacao.new()
		m.populacao.mundo = m
		m.populacao.alvo = j
		m.add_child(m.populacao)
	var soc := m.sociedade
	var ids: Array = soc.reinos.keys()
	var a := str(ids[0])
	var b := str(ids[1])
	soc.guerras = [{"a": a, "b": b, "desde": Relogio.dia()}]
	await F.esperar_seg(0.5)
	var frente := j.frente()
	var lado := frente.cross(Vector3.UP).normalized()
	var rng := RandomNumberGenerator.new()
	rng.seed = 21
	var bat := soc.get_node("Batalhas") as Batalhas
	var centro := j.global_position + frente * 26.0
	bat.comecar(a, b, centro, rng)
	jogo.hud.visible = false
	await F.esperar_seg(5.5)
	var cam := Camera3D.new()
	m.add_child(cam)
	cam.look_at_from_position(centro - frente * 11.0 + lado * 4.0 + Vector3(0, 3.5, 0), centro + Vector3(0, 0.8, 0), Vector3.UP)
	cam.current = true
	await F.esperar_seg(0.3)
	await F.foto("95_batalha")
	await F.esperar_seg(3.0)
	await F.foto("95b_batalha_depois")
