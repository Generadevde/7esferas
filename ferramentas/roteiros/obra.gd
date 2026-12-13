extends Node
## Fotos do construir jogando: a obra com a planta do alicerce, depois das
## paredes, e a casa pronta.

func rodar() -> void:
	var F := Fotografo
	Jogo.modo_inicial = "arena"
	get_tree().change_scene_to_file("res://interface/jogo.tscn")
	await F.esperar(5)
	var jogo: Jogo = get_tree().current_scene
	while not jogo.pronto:
		await F.esperar(5)
	Relogio.restaurar({"minutos": 14.0 * 60.0})
	Relogio.escala = 0.0
	jogo.painel_arena.visible = false
	var m := jogo.mundo
	var j := jogo.jogador
	var frente := -j.frente()
	var lado := frente.cross(Vector3.UP).normalized()
	var c := j.global_position + frente * 10.0
	c.y = m.altura(c.x, c.z)
	var pref := Registro.obter("prefabs", "casa")
	var cid := Obra.comecar(m, pref, c, rad_to_deg(atan2(frente.x, frente.z)), j.ficha)
	await F.esperar_seg(1.0)
	var cam := Camera3D.new()
	m.add_child(cam)
	cam.look_at_from_position(c - frente * 9.0 + lado * 7.0 + Vector3(0, 5.0, 0), c + Vector3(0, 1.2, 0), Vector3.UP)
	cam.current = true
	await F.esperar_seg(0.5)
	await F.foto("101_obra_planta")
	var fases := Obra.custo_fases(pref["pecas"])
	for f in 3:
		for it: String in fases[f]:
			Inventario.dar(j.ficha, it, int(fases[f][it]))
	while int(Registro.obter("construcoes", cid)["obra"]["fase"]) < 2:
		Obra.trabalhar(j, cid)
	await F.esperar_seg(1.0)
	await F.foto("102_obra_paredes")
	while Registro.obter("construcoes", cid).has("obra"):
		Obra.trabalhar(j, cid)
	await F.esperar_seg(1.0)
	await F.foto("103_obra_pronta")
