extends Node
## Foto dos chãos novos: lama, cascalho, musgo e cinzas.

func rodar() -> void:
	var F := Fotografo
	Jogo.modo_inicial = "arena"
	get_tree().change_scene_to_file("res://interface/jogo.tscn")
	await F.esperar(5)
	var jogo: Jogo = get_tree().current_scene
	while not jogo.pronto:
		await F.esperar(5)
	Relogio.restaurar({"minutos": 13.0 * 60.0})
	Relogio.escala = 0.0
	jogo.painel_arena.visible = false
	jogo.hud.visible = false
	var m := jogo.mundo
	var j := jogo.jogador
	var frente := -j.frente()
	var lado := frente.cross(Vector3.UP).normalized()
	var c := j.global_position + frente * 14.0
	var reg := {}
	var mex := {}
	var tipos := ["lama", "cascalho", "musgo", "cinzas"]
	for i in 4:
		var p := c + lado * (i - 1.5) * 7.0
		for k in 8:
			for cel: Vector2i in PincelTerreno.aplicar(m.dados, tipos[i], p, 3.2, 3.0, 0.3, 1.0, 0.0, 1.0, reg):
				mex[cel] = true
	for cel2: Vector2i in PincelTerreno.aplicar(m.dados, "tirar_plantas", c, 18.0, 3.0, 0.3, 1.0, 0.0, 1.0, reg) if false else []:
		mex[cel2] = true
	m.terreno.refazer(mex.keys())
	m.capim.refazer()
	await F.esperar_seg(2.0)
	var cam := Camera3D.new()
	m.add_child(cam)
	cam.look_at_from_position(c - frente * 9.0 + Vector3(0, 6.0, 0), c, Vector3.UP)
	cam.current = true
	await F.esperar_seg(0.5)
	await F.foto("97_chaos_novos")
