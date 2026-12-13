extends RefCounted
## Etapa 8 (sociedade): reino simulado, crime com e sem testemunha, procurado,
## guarda, recompensa uma vez, multa, bandido da população, facção.

var r: Object


func _mundo() -> Mundo:
	var m := Mundo.new()
	(Engine.get_main_loop() as SceneTree).root.add_child(m)
	m.montar(256, 5, {"colinas": 0.0, "montanhas": 0.0, "detalhe": 0.0, "base": 6.0, "costa": 0.95})
	Registro.registrar("regioes", {"id": "t_reino", "nome": "Terra de teste", "reino": "SOL", "area": [[0, 0], [256, 0], [256, 256], [0, 256]]}, false)
	return m


func _fim(m: Mundo) -> void:
	Registro.remover("regioes", "t_reino")
	m.free()


func _pessoa(m: Mundo, f: Dictionary, pos: Vector3, jogador := false) -> Pessoa:
	var p := Pessoa.new(f)
	p.mundo = m
	p.eh_jogador = jogador
	m.entidades.add_child(p)
	p.global_position = pos
	return p


func teste_reino_simula_um_dia() -> void:
	var rr := (Registro.obter("reinos", "FER") as Dictionary).duplicate(true)
	r.igual(str(rr.get("nome", "")), "Ferramar", "o reino vem da cultura")
	var antes := float(rr["comida"])
	rr["populacao"] = 50000.0
	Sociedade.simular_dia(rr)
	r.checar(float(rr["comida"]) != antes, "a comida muda")
	rr["comida"] = 0.0
	rr["exercito"] = 40000.0
	var animo := float(rr["animo"])
	for i in 40:
		rr["comida"] = 0.0
		Sociedade.simular_dia(rr)
	r.checar(float(rr["animo"]) < animo, "sem comida o ânimo cai")


func teste_crime_com_e_sem_testemunha() -> void:
	var m := _mundo()
	var ladrao := _pessoa(m, GeradorPessoas.gerar(1, {"idade": 30.0}), Vector3(100, 6.2, 100))
	var res := m.sociedade.crime(ladrao, "furto", ladrao.global_position)
	r.checar(not bool(res.get("conhecido", true)), "sem testemunha ninguém sabe quem foi")
	r.checar(m.sociedade.procurado(ladrao).is_empty(), "não vira procurado")
	var guarda := _pessoa(m, GeradorPessoas.gerar(2, {"idade": 30.0, "profissao": "guarda"}), Vector3(110, 6.2, 100))
	m.sociedade._crimes_recentes.clear()
	res = m.sociedade.crime(ladrao, "furto", ladrao.global_position)
	r.checar(bool(res.get("conhecido", false)), "com testemunha, fica conhecido")
	var pr := m.sociedade.procurado(ladrao)
	r.igual(str(pr.get("reino", "")), "SOL", "procurado no reino do lugar")
	r.checar(int(pr.get("recompensa", 0)) > 0, "com recompensa")
	r.checar(Relacoes.hostil(guarda, ladrao), "o guarda vai atrás")
	r.checar(float((ladrao.ficha.get("reputacao", {}) as Dictionary).get("SOL", 0.0)) < 0.0, "a reputação no reino cai")
	_fim(m)


func teste_recompensa_uma_vez_e_multa() -> void:
	var m := _mundo()
	var a := _pessoa(m, GeradorPessoas.gerar(3, {"idade": 30.0}), Vector3(100, 6.2, 100))
	var c := _pessoa(m, GeradorPessoas.gerar(4, {"idade": 30.0}), Vector3(104, 6.2, 100))
	m.sociedade.crime(a, "roubo", a.global_position)
	var rec := int(m.sociedade.procurado(a)["recompensa"])
	m.sociedade._recompensar(str(a.ficha["id"]), str(c.ficha["id"]), "derrota")
	m.sociedade._recompensar(str(a.ficha["id"]), str(c.ficha["id"]), "morte")
	r.igual(Inventario.ouro(c.ficha), rec, "a recompensa é paga uma vez só")
	var b := _pessoa(m, GeradorPessoas.gerar(5, {"idade": 30.0}), Vector3(140, 6.2, 100))
	var d := _pessoa(m, GeradorPessoas.gerar(6, {"idade": 30.0}), Vector3(142, 6.2, 100))
	m.sociedade.crime(b, "agressao", b.global_position, d)
	b.ficha["ouro"] = 500
	var t := m.sociedade.pagar_multa(b)
	r.checar(m.sociedade.procurado(b).is_empty(), "pagou a multa, perdoado (%s)" % t)
	r.checar(Inventario.ouro(b.ficha) < 500, "e o ouro saiu")
	_fim(m)


func teste_golpe_em_inocente_e_crime() -> void:
	var m := _mundo()
	var a := _pessoa(m, GeradorPessoas.gerar(7, {"idade": 30.0}), Vector3(100, 6.2, 100))
	var b := _pessoa(m, GeradorPessoas.gerar(8, {"idade": 30.0, "profissao": "comerciante"}), Vector3(101, 6.2, 100))
	b.receber_golpe({"dano": 5.0, "de": a, "dir": Vector3.FORWARD})
	var pr := m.sociedade.procurado(a)
	r.checar(not pr.is_empty() and str(pr["crimes"][0]["crime"]) == "ataque_comerciante", "bater num comerciante é crime (a vítima viu)")
	_fim(m)


func teste_bandido_sai_da_populacao() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	var honesto := GeradorPessoas.gerar(9, {"idade": 30.0, "personalidade": {"honestidade": 0.95, "ganancia": 0.05, "crueldade": 0.0, "lealdade": 0.9}})
	honesto["ouro"] = 100
	var desesperado := GeradorPessoas.gerar(10, {"idade": 30.0, "personalidade": {"honestidade": 0.05, "ganancia": 0.95, "crueldade": 0.8, "lealdade": 0.1}})
	desesperado["ouro"] = 0
	desesperado["fome"] = 10.0
	var n1 := 0
	var n2 := 0
	for i in 400:
		if Sociedade.vira_bandido(honesto, rng):
			n1 += 1
		if Sociedade.vira_bandido(desesperado, rng):
			n2 += 1
	r.checar(n2 > n1 * 5, "quem passa necessidade e é desonesto vira bandido bem mais (%d × %d)" % [n2, n1])
	Sociedade.virar_bandido(desesperado)
	r.checar(bool(desesperado["fora_da_lei"]), "virou fora da lei")


func teste_faccao_salario_e_desercao() -> void:
	var m := _mundo()
	var lider := GeradorPessoas.gerar(11, {"idade": 30.0})
	lider["renome"] = 600.0
	var fa := Faccoes.fundar(lider, "Companhia de teste", "Companhia")
	var npc := GeradorPessoas.gerar(12, {"idade": 25.0, "personalidade": {"ambicao": 0.8, "lealdade": 0.7, "prudencia": 0.2}})
	Relacoes.mudar_afinidade_f(npc, str(lider["id"]), 60.0)
	fa["salario"] = 10
	r.igual(Faccoes.recrutar(npc, fa, lider), "", "com afinidade e renome, aceita")
	fa["tesouro"] = 15
	var fichas := {str(npc["id"]): npc}
	fa["dia_pago"] = Relogio.dia() - 1
	Faccoes.dia(fa, fichas)
	Faccoes.dia(fa, fichas)
	r.igual(Inventario.ouro(npc), 10, "salário pago uma vez por dia")
	r.igual(int(fa["tesouro"]), 5)
	for i in 6:
		fa["dia_pago"] = Relogio.dia() - 1
		Faccoes.dia(fa, fichas)
	r.checar(not (fa["membros"] as Dictionary).has(str(npc["id"])), "sem salário a lealdade acaba e ele deserta")
	m.sociedade.faccoes.erase(str(fa["id"]))
	_fim(m)
