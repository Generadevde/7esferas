extends Node
## Fotos: Canhão de Aurora nas três fases (segurando) e a Torre de Reforço
## (três torres, um inimigo derrubando uma).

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
	Relogio.restaurar({"minutos": 17.5 * 60.0})
	Relogio.escala = 0.0
	j = jogo.jogador
	cam = jogo.camera
	jogo.painel_arena.visible = false
	j.conjurador.livre = true
	j.conjurador.aprender("canhao_de_aurora")
	j.conjurador.aprender("torre_de_reforco")
	j.rotation.y = 0.0
	cam.guinada = 0.55
	cam.arfagem = -0.1
	await F.esperar_seg(0.8)
	var mira := j.global_position + Vector3(0, 1.2, -30)
	j.conjurador.usar("canhao_de_aurora", mira, null, func() -> Vector3: return mira)
	await F.esperar_seg(1.75)
	await F.foto("50_canhao_fase1")
	await F.esperar_seg(0.85)
	await F.foto("51_canhao_fase2")
	await F.esperar_seg(0.85)
	await F.foto("52_canhao_fase3")
	j.conjurador.soltar()
	await F.esperar_seg(0.45)
	await F.foto("53_canhao_feixe_fase3")
	await F.esperar_seg(2.5)
	# torres
	cam.guinada = 0.9
	cam.arfagem = -0.32
	cam.distancia = 8.0
	var base := j.global_position
	for d: Vector3 in [Vector3(-3, 0, -4), Vector3(3, 0, -4), Vector3(0, 0, -7)]:
		j.conjurador.recargas.clear()
		j.conjurador.usar("torre_de_reforco", base + d)
		await F.esperar_seg(0.3)
	await F.esperar_seg(1.0)
	await F.foto("54_tres_torres")
	var f := GeradorPessoas.gerar(77, {"idade": 30.0})
	f["id"] = "derrubador"
	f["hostis"] = [str(j.ficha.get("id", "jogador"))]
	var ini := Pessoa.new(f)
	jogo.mundo.entidades.add_child(ini)
	var pi := base + Vector3(0, 0, -11)
	pi.y = jogo.mundo.altura(pi.x, pi.z)
	ini.global_position = pi
	var t: TorreMagia = TorreMagia.de(j)[2]
	t.receber_golpe({"dano": 80.0, "de": ini, "tipo": "soco", "ponto": t.global_position + Vector3(0, 1.5, 0)})
	await F.esperar_seg(0.1)
	await F.foto("55_torre_apanhando")
	t.receber_golpe({"dano": 999.0, "de": ini, "tipo": "soco"})
	await F.esperar_seg(0.15)
	await F.foto("56_torre_caindo")
