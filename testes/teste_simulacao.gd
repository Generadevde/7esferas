extends RefCounted
## Etapa 8 (simulação por distância): perto, região e longe; sair e voltar
## sem duplicar nem perder; conflito longe resolvido por cálculo.

var r: Object


func _mundo() -> Mundo:
	var m := Mundo.new()
	(Engine.get_main_loop() as SceneTree).root.add_child(m)
	m.montar(256, 5, {"colinas": 0.0, "montanhas": 0.0, "detalhe": 0.0, "base": 6.0, "costa": 0.95})
	return m


func _pop(m: Mundo, alvo_pos: Vector3) -> Populacao:
	var pop := Populacao.new()
	pop.mundo = m
	var alvo := Node3D.new()
	m.add_child(alvo)
	alvo.global_position = alvo_pos
	pop.alvo = alvo
	m.populacao = pop
	m.add_child(pop)
	return pop


func teste_tres_niveis() -> void:
	var m := _mundo()
	Registro.registrar("habitantes", {"id": "t_perto", "ficha": GeradorPessoas.gerar(1, {"idade": 30.0}), "pos": [100, 6, 100]}, false)
	Registro.registrar("habitantes", {"id": "t_regiao", "ficha": GeradorPessoas.gerar(2, {"idade": 30.0}), "pos": [250, 6, 100]}, false)
	var pop := _pop(m, Vector3(105, 6, 100))
	pop.registros["t_longe"] = GeradorPessoas.gerar(3, {"idade": 30.0})
	pop.registros["t_longe"]["id"] = "t_longe"
	pop.registros["t_longe"]["posicao"] = [1900, 6, 1900]
	pop._t = 0.0
	pop._process(0.6)
	pop._regional()
	r.checar(pop.vivos.has("t_perto") and not pop.vivos.has("t_regiao"), "perto tem corpo, região não")
	Relogio.minutos += 10.0
	pop._regional()
	r.igual(pop.contagem, {"perto": 1, "regiao": 1, "longe": 1}, "um em cada nível")
	var fome_r := float(pop.registros["t_regiao"].get("fome", 100.0))
	var fome_l := float(pop.registros["t_longe"].get("fome", 100.0))
	Relogio.minutos += 10.0
	pop._regional()
	r.checar(float(pop.registros["t_regiao"]["fome"]) < fome_r or fome_r <= 0.0 or float(pop.registros["t_regiao"]["fome"]) >= 85.0, "a região anda a cada passo")
	r.perto(float(pop.registros["t_longe"].get("fome", 100.0)), fome_l, 0.001, "longe espera a hora")
	Relogio.minutos += 61.0
	pop._regional()
	r.checar(absf(float(pop.registros["t_longe"]["fome"]) - fome_l) > 0.01 or float(pop.registros["t_longe"]["fome"]) >= 85.0, "e anda de hora em hora")
	Registro.remover("habitantes", "t_perto")
	Registro.remover("habitantes", "t_regiao")
	m.free()


func teste_sair_e_voltar_sem_duplicar_nem_perder() -> void:
	var m := _mundo()
	var f := GeradorPessoas.gerar(8, {"idade": 30.0})
	Registro.registrar("habitantes", {"id": "t_volta", "ficha": f, "pos": [100, 6, 100]}, false)
	var pop := _pop(m, Vector3(105, 6, 100))
	pop._t = 0.0
	pop._process(0.6)
	var p := pop.pessoa("t_volta")
	Inventario.dar(p.ficha, "espada_ferro", 1)
	Inventario.equipar(p, "espada_ferro")
	p.ficha["ouro"] = 77
	p.atributos.vida = 33.0
	var alvo: Node3D = pop.alvo
	for i in 3:
		alvo.global_position = Vector3(250, 6, 250)
		pop._t = 0.0
		pop._process(0.6)
		alvo.global_position = Vector3(105, 6, 100)
		pop._t = 0.0
		pop._process(0.6)
		await (Engine.get_main_loop() as SceneTree).process_frame
	var corpos := 0
	for n: Node in (Engine.get_main_loop() as SceneTree).get_nodes_in_group("pessoas"):
		if str((n as Pessoa).ficha.get("id", "")) == "t_volta" and not n.is_queued_for_deletion():
			corpos += 1
	r.igual(corpos, 1, "um corpo só depois de ir e voltar 3 vezes")
	var p2 := pop.pessoa("t_volta")
	r.igual(str((p2.ficha.get("equip", {}) as Dictionary).get("arma", "")), "espada_ferro", "com a mesma espada")
	r.igual(Inventario.ouro(p2.ficha), 77, "com o mesmo ouro")
	r.perto(p2.atributos.vida, 33.0, 0.5, "com a mesma vida")
	# o save guarda equipamento e ouro
	var est := pop.estado()
	r.checar((est["t_volta"] as Dictionary).has("equip") and int(est["t_volta"].get("ouro", 0)) == 77, "o save leva equipamento e ouro")
	# morto continua morto
	p2.morrer()
	alvo.global_position = Vector3(250, 6, 250)
	pop._t = 0.0
	pop._process(0.6)
	alvo.global_position = Vector3(105, 6, 100)
	pop._t = 0.0
	pop._process(0.6)
	r.checar(not pop.vivos.has("t_volta"), "quem morreu não volta")
	Registro.remover("habitantes", "t_volta")
	m.free()


func teste_ataque_longe_por_calculo() -> void:
	var m := _mundo()
	var pop := _pop(m, Vector3(5000, 6, 5000))
	for i in 3:
		var b := GeradorPessoas.gerar(40 + i, {"idade": 30.0})
		b["id"] = "t_band%d" % i
		b["atributos_base"] = {"forca": 40.0, "vida_max": 200.0, "resistencia": 30.0}
		b["posicao"] = [60, 6, 60]
		pop.registros[b["id"]] = b
	var morador_ids: Array = []
	for j in 4:
		var v := GeradorPessoas.gerar(60 + j, {"idade": 30.0})
		v["id"] = "t_mor%d" % j
		v["ouro"] = 20
		v["posicao"] = [150, 6, 150]
		pop.registros[v["id"]] = v
		morador_ids.append(v["id"])
	var a := m.sociedade.criar_acampamento(Vector3(60, 0, 60), ["t_band0", "t_band1", "t_band2"])
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	var res := m.sociedade.conflitos_distantes(rng, true)
	r.igual(res.size(), 1, "o bando atacou longe do jogador")
	var mortos := 0
	for id: String in pop.registros:
		if str(pop.registros[id].get("estado", "")) == "morto":
			mortos += 1
	r.checar(mortos >= 1, "teve morte (%d)" % mortos)
	r.checar(Cronica.entradas.any(func(e: Dictionary) -> bool: return str(e.get("tipo", "")) == "ataque"), "ficou na crônica")
	var lembra := false
	for id2: String in morador_ids:
		var fm: Dictionary = pop.registros[id2]
		if str(fm.get("estado", "")) != "morto" and Memoria.sabe(fm, "ataque").size() > 0:
			lembra = true
	r.checar(lembra, "quem mora lá lembra")
	# perto do jogador não tem conta: a luta seria de verdade
	(pop.alvo as Node3D).global_position = Vector3(150, 6, 150)
	r.igual(m.sociedade.conflitos_distantes(rng, true).size(), 0, "perto do jogador, nada por cálculo")
	m.sociedade.acampamentos.erase(a)
	m.free()
