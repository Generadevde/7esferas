extends Node
## Fotos da etapa 7: a vila com moradores vivendo (trabalho, conversa,
## taverna à tarde, dormir à noite) e a inspeção F3.

func rodar() -> void:
	var F := Fotografo
	await F.esperar(5)
	if Projeto.existe("fotos_vila"):
		Projeto.remover("fotos_vila")
	Projeto.criar("Vila viva", 4096, 7, "fotos_vila")
	Projeto.abrir("fotos_vila")
	# monta a vila num mundo provisório e salva
	var m := Mundo.new()
	add_child(m)
	m.montar()
	var c0 := m.dados.ponto_inicial()
	PincelTerreno.aplicar(m.dados, "nivelar", c0, 30.0, 12.0, 0.6, 2.0, c0.y, 1.0, {})
	PincelTerreno.aplicar(m.dados, "nivelar", c0, 30.0, 12.0, 0.6, 2.0, c0.y, 1.0, {})
	m.salvar()
	var lugares := [["casa", Vector3(-12, 0, -8), 0.0], ["casa_grande", Vector3(8, 0, -12), 0.0], ["taverna", Vector3(-6, 0, 12), 180.0],
		["cabana", Vector3(14, 0, 6), 270.0], ["oficina", Vector3(-22, 0, 4), 90.0], ["templo", Vector3(6, 0, 28), 180.0],
		["casa", Vector3(22, 0, -2), 270.0], ["guarita", Vector3(0, 0, -24), 0.0], ["casa", Vector3(-20, 0, -20), 0.0],
		["casa_grande", Vector3(24, 0, 16), 270.0], ["cabana", Vector3(-24, 0, 18), 90.0], ["casa", Vector3(-30, 0, -4), 90.0]]
	var ids: Array = []
	for l: Array in lugares:
		var p: Vector3 = c0 + (l[1] as Vector3)
		p.y = m.dados.altura(p.x, p.z)
		var d := Construcao.de_prefab(Registro.obter("prefabs", str(l[0])), Registro.novo_id("construcoes", str(l[0])), p, float(l[2]))
		Registro.registrar("construcoes", d, true)
		ids.append(str(d["id"]))
	await F.esperar(2)
	var n := 0
	for id: String in ids:
		var c := m.construcao(id)
		for h: Dictionary in Moradores.gerar_para(c, ["SOL", "FER", "VER"][n % 3], 100 + n):
			Moradores.achar_trabalho(m, h)
			Registro.registrar("habitantes", h, true)
		n += 1
	# bonecos de treino na praça
	var pr := {"id": "praca", "nome": "Praça", "pos": [c0.x, m.dados.altura(c0.x, c0.z), c0.z], "r": 0.0,
		"pecas": [{"m": "boneco_treino", "p": [3, 0, -4], "r": 0}, {"m": "boneco_treino", "p": [5, 0, -4], "r": 0}, {"m": "lanterna", "p": [-3, 0, 0], "r": 0},
			{"m": "lanterna", "p": [3, 0, 3], "r": 0}, {"m": "cadeira", "p": [-1, 0, 4], "r": 180}, {"m": "cadeira", "p": [1, 0, 4], "r": 180}]}
	Registro.registrar("construcoes", pr, true)
	Projeto.salvar_info()
	m.queue_free()
	await F.esperar(2)
	Relogio.restaurar({"minutos": 2 * 1440.0 + 10.0 * 60.0})
	get_tree().change_scene_to_file("res://interface/jogo.tscn")
	await F.esperar(3)
	var jogo := get_tree().current_scene
	while not jogo.get("pronto"):
		await F.esperar(5)
	Relogio.escala = 6.0
	var mundo_j: Mundo = jogo.get("mundo")
	mundo_j.clima.previa = "limpo"
	mundo_j.clima.forcar("limpo")
	mundo_j.clima.intensidade = 0.0
	var jog: Pessoa = jogo.get("jogador")
	var cam: CameraOmbro = jogo.get("camera")
	jog.global_position = c0 + Vector3(-2, 0.5, 2)
	await F.esperar_seg(20.0)
	var pop := mundo_j.populacao
	print("VIVOS ", pop.vivos.size(), " REG ", pop.registros.size())
	for id: String in pop.vivos:
		var pv: Pessoa = pop.vivos[id]
		var mt := pv.get_node("Mente") as Mente
		print("  ", pv.ficha.get("nome"), " ", pv.ficha.get("profissao"), " ", mt.acao, " ", mt.motivo, " chegou ", mt._chegou)
	# na praça: gente que mora aqui, decidindo sozinha (só começam perto)
	Relogio.escala = 1.0
	var lista := pop.vivos.values()
	var k := 0
	for pv2: Pessoa in lista:
		if k >= 5:
			break
		pv2.global_position = c0 + Vector3(-3 + k * 1.8, 0.4, -1 + (k % 2) * 2.0)
		(pv2.get_node("Mente") as Mente).comecar(["treinar", "conversar", "conversar", "passear", "treinar"][k], "foto")
		k += 1
	jog.global_position = c0 + Vector3(-1, 0.5, 9)
	cam.guinada = 0.0
	cam.arfagem = -0.32
	cam.distancia = 6.0
	await F.esperar_seg(12.0)
	await F.foto("16_praca")
	var inter: Interacao = null
	for c2: Node in jogo.find_children("*", "Interacao", true, false):
		inter = c2
	inter.inspecao = true
	await F.esperar_seg(2.0)
	await F.foto("17_inspecao_F3")
	inter.inspecao = false
	Relogio.restaurar({"minutos": 2 * 1440.0 + 23.0 * 60.0})
	Relogio.escala = 2.0
	await F.esperar_seg(40.0)
	for id2: String in pop.vivos:
		var pv3: Pessoa = pop.vivos[id2]
		print("  noite ", pv3.ficha.get("nome"), " ", (pv3.get_node("Mente") as Mente).acao, " chegou ", (pv3.get_node("Mente") as Mente)._chegou)
