extends Node
## Foto da ponte por linha sobre um rio, e de uma vila com a estrada.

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
	jogo.painel_arena.visible = false
	jogo.hud.visible = false
	var m := jogo.mundo
	var j := jogo.jogador
	var frente := j.frente()
	frente = -frente
	var lado := frente.cross(Vector3.UP).normalized()
	var c := j.global_position + frente * 30.0
	var reg := {}
	var mex: Array = []
	for k in 13:
		for cel: Vector2i in PincelTerreno.aplicar(m.dados, "nivelar", c + lado * (k - 6) * 4.0, 7.0, 6.0, 0.25, 1.0, c.y - 5.0, 1.0, reg):
			mex.append(cel)
	m.terreno.refazer(mex)
	m.natureza.refazer(mex)
	Registro.registrar("lagos", {"id": "foto_rio", "nome": "Rio", "centro": [c.x, c.z], "raio": 10, "nivel": c.y - 2.5}, false)
	var a := c - frente * 18.0
	var b := c + frente * 18.0
	var d := FerramentasConstrucao.def_ponte(m, a, b, "", "foto_ponte", "Ponte")
	Registro.registrar("construcoes", d, false)
	await F.esperar_seg(1.5)
	var cam := Camera3D.new()
	m.add_child(cam)
	cam.look_at_from_position(c + lado * 20.0 - frente * 6.0 + Vector3(0, 4.0, 0), c + Vector3(0, -1.0, 0), Vector3.UP)
	cam.current = true
	await F.esperar_seg(0.5)
	await F.foto("96_ponte")
	# vila com a estrada saindo
	var cv := j.global_position - frente * 120.0
	var res := GeradorVila.gerar(m, cv, {"tamanho": "vila", "cultura": "VER", "nome": NomesLugar.gerar("VER", RandomNumberGenerator.new()), "semente": 4})
	await F.esperar_seg(2.0)
	cam.look_at_from_position(cv + Vector3(60, 55, 60), cv, Vector3.UP)
	await F.esperar_seg(1.0)
	await F.foto("96b_vila")
