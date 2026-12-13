extends RefCounted
## Etapa 9 (escala de poder e cataclismos): alcance por escala, frente
## idempotente que continua depois de salvar, perto e longe, proteção,
## relógio parado, retorno ao checkpoint, dimensão e os 14 cataclismos.

var r: Object
var _ids: Array = []


func _arvore() -> SceneTree:
	return Engine.get_main_loop() as SceneTree


func _mundo() -> Mundo:
	Mundo.dimensao = ""
	var m := Mundo.new()
	_arvore().root.add_child(m)
	m.montar(256, 5, {"colinas": 0.0, "montanhas": 0.0, "detalhe": 0.0, "base": 6.0, "costa": 0.95})
	var pop := Populacao.new()
	pop.mundo = m
	var alvo := Node3D.new()
	m.add_child(alvo)
	alvo.global_position = Vector3(5000, 0, 5000)
	pop.alvo = alvo
	m.populacao = pop
	m.add_child(pop)
	return m


func _reg(tipo: String, d: Dictionary) -> void:
	Registro.registrar(tipo, d, false)
	_ids.append([tipo, str(d["id"])])


func _fim(m: Mundo) -> void:
	for par: Array in _ids:
		Registro.remover(str(par[0]), str(par[1]))
	_ids.clear()
	Relogio.pausado = false
	Relogio.locais.clear()
	m.free()


func _rodar(pg: PoderGlobal, segundos: float) -> void:
	var t := 0.0
	while t < segundos:
		pg._process(0.1)
		t += 0.1


func teste_os_14_cataclismos_existem() -> void:
	var ids := ["c01_aurora_do_fim", "c02_sol_de_mil_laminas", "c03_ruptura_continental", "c04_oceano_de_cinzas", "c05_primavera_absoluta", "c06_evolucao_planetaria",
		"c07_chamado_das_eras", "c08_sonho_do_mundo", "c09_marca_do_tita_primordial", "c10_lei_do_inquebravel", "c11_singularidade_soberana",
		"c12_arquipelago_do_vazio", "c13_silencio_do_relogio", "c14_retorno_da_era_perdida"]
	for id: String in ids:
		var d := Registro.obter("magias", id)
		r.checar(not d.is_empty() and not (d.get("cataclismo", {}).get("operacoes", []) as Array).is_empty(), "%s tem operações" % id)
		r.igual(Magias.validar(d), [], "%s passa na validação" % id)


func teste_alcance_por_escala_e_zona_intocavel() -> void:
	var m := _mundo()
	_reg("regioes", {"id": "t_pg_a", "nome": "A", "reino": "SOL", "area": [[0, 0], [100, 0], [100, 100], [0, 100]]})
	_reg("regioes", {"id": "t_pg_b", "nome": "B", "reino": "SOL", "area": [[150, 150], [250, 150], [250, 250], [150, 250]]})
	_reg("regioes", {"id": "t_pg_c", "nome": "C", "reino": "FER", "area": [[150, 0], [250, 0], [250, 100], [150, 100]]})
	_reg("regioes", {"id": "t_pg_d", "nome": "D", "reino": "SOL", "intocavel": true, "area": [[0, 150], [100, 150], [100, 250], [0, 250]]})
	var a := m.poder_global.alcance("reino", Vector3(50, 6, 50))
	r.checar((a["regioes"] as Array).has("t_pg_a") and (a["regioes"] as Array).has("t_pg_b"), "o reino pega as regiões dele")
	r.checar(not (a["regioes"] as Array).has("t_pg_c"), "não pega a do outro reino")
	r.checar(not (a["regioes"] as Array).has("t_pg_d"), "nem a zona intocável")
	var prev := m.poder_global.prever(Registro.obter("magias", "c03_ruptura_continental"), Vector3(128, 6, 128))
	r.checar(int(prev["pedacos"]) > 10 and bool(prev["permanente"]), "a prévia estima pedaços e avisa que é permanente")
	_fim(m)


func teste_primavera_cura_perto_e_longe_e_continua_depois_de_salvar() -> void:
	var m := _mundo()
	var f := GeradorPessoas.gerar(1, {"idade": 30.0})
	f["id"] = "t_pg_longe"
	f["posicao"] = [200, 6, 200]
	f["atributos"] = {"base": {"vida_max": 100.0}, "vida": 10.0}
	m.populacao.registros["t_pg_longe"] = f
	var pg := m.poder_global
	var id := pg.executar(Registro.obter("magias", "c05_primavera_absoluta"), Vector3(128, 6, 128), "")
	pg._process(0.1)
	var feitos_antes := (pg.ativos[id]["feitos"] as Dictionary).size()
	# salvar no meio e continuar num PoderGlobal novo
	var salvo := pg.estado()
	var pg2 := PoderGlobal.new()
	pg2.mundo = m
	pg2.ativos = (salvo["ativos"] as Dictionary).duplicate(true)
	r.igual((pg2.ativos[id]["feitos"] as Dictionary).size(), feitos_antes, "o progresso da frente foi salvo")
	_rodar(pg2, 30.0)
	r.checar(not pg2.ativos.has(id), "a frente chegou ao fim")
	r.perto(float(f["atributos"]["vida"]), 100.0, 0.5, "quem estava longe foi curado na conta")
	pg2.free()
	_fim(m)


func teste_ruptura_abre_fissuras_e_derruba_sem_repetir() -> void:
	var m := _mundo()
	var d := Construcao.de_prefab(Registro.obter("prefabs", "cabana"), "t_pg_cab", Vector3(128, 6, 128), 0.0)
	_reg("construcoes", d)
	var c := m.construcao("t_pg_cab")
	var vida0 := 0.0
	for pc: Variant in c.pecas:
		if pc:
			vida0 += (pc as PecaConstrucao).vida
	var h0 := 0.0
	for i in 20:
		h0 += m.altura(100 + i * 3, 128)
	var pg := m.poder_global
	pg.executar(Registro.obter("magias", "c03_ruptura_continental"), Vector3(128, 6, 128), "")
	_rodar(pg, 25.0)
	var vida1 := 0.0
	for pc2: Variant in c.pecas:
		if pc2 and is_instance_valid(pc2):
			vida1 += (pc2 as PecaConstrucao).vida
	r.checar(vida1 < vida0, "a cabana levou dano (%.0f → %.0f)" % [vida0, vida1])
	var mudou := false
	for gz in range(10, 250, 16):
		for gx in range(10, 250, 16):
			if m.altura(gx, gz) < 5.0:
				mudou = true
	r.checar(mudou, "o chão abriu fissuras")
	_fim(m)


func teste_lei_do_inquebravel_protege_e_acaba() -> void:
	var m := _mundo()
	_reg("regioes", {"id": "t_pg_prot", "nome": "Prot", "area": [[0, 0], [256, 0], [256, 256], [0, 256]]})
	var d := Construcao.de_prefab(Registro.obter("prefabs", "cabana"), "t_pg_cab2", Vector3(128, 6, 128), 0.0)
	_reg("construcoes", d)
	var c := m.construcao("t_pg_cab2")
	var pg := m.poder_global
	var id := pg.executar(Registro.obter("magias", "c10_lei_do_inquebravel"), Vector3(128, 6, 128), "")
	var pc: PecaConstrucao = null
	for p: Variant in c.pecas:
		if p:
			pc = p
			break
	var v0 := pc.vida
	pc.receber_dano(50.0, "impacto")
	r.perto(pc.vida, v0, 0.01, "protegida contra impacto")
	pg.terminar(id)
	pc.receber_dano(5.0, "impacto")
	r.checar(pc.vida < v0, "acabou a lei, volta a sofrer")
	_fim(m)


func teste_silencio_do_relogio_para_o_mundo_e_volta() -> void:
	var m := _mundo()
	var dono := Pessoa.new(GeradorPessoas.gerar(5, {"idade": 30.0}))
	dono.mundo = m
	m.entidades.add_child(dono)
	var outro := Pessoa.new(GeradorPessoas.gerar(6, {"idade": 30.0}))
	outro.mundo = m
	m.entidades.add_child(outro)
	var pg := m.poder_global
	pg.executar(Registro.obter("magias", "c13_silencio_do_relogio"), Vector3(128, 6, 128), str(dono.ficha["id"]))
	r.checar(Relogio.pausado, "o relógio do mundo parou")
	r.perto(Relogio.fator(outro.get_instance_id()), 0.0, 0.01, "os outros param")
	r.perto(Relogio.fator(dono.get_instance_id()), 1.0, 0.01, "quem lançou não")
	_rodar(pg, 21.0)
	r.checar(not Relogio.pausado and Relogio.fator(outro.get_instance_id()) == 1.0, "depois de 20 s tudo volta")
	_fim(m)


func teste_retorno_da_era_perdida() -> void:
	var m := _mundo()
	var d := Construcao.de_prefab(Registro.obter("prefabs", "cabana"), "t_pg_cab3", Vector3(128, 6, 128), 0.0)
	_reg("construcoes", d)
	var f := GeradorPessoas.gerar(7, {"idade": 30.0})
	f["id"] = "t_pg_morto"
	f["posicao"] = [130, 6, 130]
	m.populacao.registros["t_pg_morto"] = f
	m.poder_global.checkpoint()
	var c := m.construcao("t_pg_cab3")
	Destruicao.dano_area(m, Vector3(128, 7, 128), 5.0, 5000.0, "impacto")
	f["estado"] = "morto"
	var n := m.poder_global.restaurar([], Vector3(128, 6, 128), 50.0, true)
	r.checar(n >= 2, "voltou a construção e a pessoa (%d)" % n)
	r.igual(str(f["estado"]), "normal", "quem tinha morrido voltou")
	var c2 := m.construcao("t_pg_cab3")
	var pecas := 0
	for p: Variant in c2.pecas:
		if p:
			pecas += 1
	r.checar(pecas > 10, "a cabana está inteira de novo (%d peças)" % pecas)
	_fim(m)


func teste_arquipelago_leva_para_outra_dimensao() -> void:
	var m := _mundo()
	_reg("regioes", {"id": "t_pg_ilha", "nome": "Ilha", "tipo": "povoado", "area": [[100, 100], [160, 100], [160, 160], [100, 160]]})
	var d := Construcao.de_prefab(Registro.obter("prefabs", "cabana"), "t_pg_cab4", Vector3(130, 6, 130), 0.0)
	_reg("construcoes", d)
	_ids.append(["dimensoes", "arquipelago_do_vazio"])
	_ids.append(["portais", "portal_arquipelago_do_vazio_t_pg_ilha"])
	_ids.append(["portais", "portal_arquipelago_do_vazio_t_pg_ilha_volta"])
	var n := m.poder_global.mover_para_dimensao(["t_pg_ilha"], "arquipelago_do_vazio", {"nome_dimensao": "Arquipélago do Vazio"})
	r.igual(n, 1, "uma construção foi levada")
	r.checar(m.construcao("t_pg_cab4") == null, "e sumiu do mundo principal")
	r.igual(str(Registro.obter("construcoes", "t_pg_cab4").get("dimensao", "")), "arquipelago_do_vazio", "está na outra dimensão")
	r.checar(Registro.existe("portais", "portal_arquipelago_do_vazio_t_pg_ilha") and Registro.existe("portais", "portal_arquipelago_do_vazio_t_pg_ilha_volta"), "portais de ida e volta")
	r.checar(m.get_tree().get_nodes_in_group("portais_dimensao").size() >= 1, "o portal aparece no mundo")
	Mundo.dimensao = "arquipelago_do_vazio"
	r.checar(Mundo.desta_dimensao(Registro.obter("construcoes", "t_pg_cab4")), "lá ela existe")
	r.igual(Mundo.chave("habitantes"), "habitantes@arquipelago_do_vazio", "cada dimensão salva o seu")
	Mundo.dimensao = ""
	_fim(m)


func teste_chamado_das_eras_e_marca_do_tita() -> void:
	var m := _mundo()
	var morto := GeradorPessoas.gerar(9, {"idade": 60.0})
	morto["id"] = "t_pg_ancestral"
	morto["estado"] = "morto"
	morto["posicao"] = [120, 6, 120]
	m.populacao.registros["t_pg_ancestral"] = morto
	var dono := Pessoa.new(GeradorPessoas.gerar(11, {"idade": 30.0}))
	dono.mundo = m
	m.entidades.add_child(dono)
	dono.global_position = Vector3(128, m.altura(128, 128), 128)
	var pg := m.poder_global
	var id := pg.executar(Registro.obter("magias", "c07_chamado_das_eras"), Vector3(128, 6, 128), str(dono.ficha["id"]))
	_rodar(pg, 3.0)
	var espiritos := m.populacao.registros.values().filter(func(f: Dictionary) -> bool: return f.has("espirito_de"))
	r.checar(espiritos.size() >= 1, "um espírito voltou (%d)" % espiritos.size())
	r.igual(str(espiritos[0].get("aliado_de", "")) if not espiritos.is_empty() else "", str(dono.ficha["id"]), "aliado de quem chamou")
	pg.terminar(id)
	r.igual(m.populacao.registros.values().filter(func(f: Dictionary) -> bool: return f.has("espirito_de")).size(), 0, "acabou o chamado, os espíritos vão embora")
	var id2 := pg.executar(Registro.obter("magias", "c09_marca_do_tita_primordial"), dono.global_position, str(dono.ficha["id"]))
	_rodar(pg, 0.5)
	r.checar(bool(dono.ficha.get("tita", false)), "a marca do titã fica em quem lançou")
	pg.terminar(id2)
	r.checar(not dono.ficha.has("tita"), "e sai quando acaba")
	_fim(m)
