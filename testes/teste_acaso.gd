extends Node
## Aleatoriedade: equipamento que cai varia (qualidade pela raridade, bônus
## do raro para cima), sorteio repetível com semente, encontros e
## acontecimentos do mundo (viajantes, mercador, tempestade, achados, lobos,
## bandidos) por bioma e hora.

var r: Object


func teste_variacao_dos_itens() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 4
	var qs: Array = []
	var bonus := 0
	for i in 200:
		var e := Sorte.variar({"id": "espada_orbital", "qtd": 1}, rng)
		qs.append(float(e["qualidade"]))
		if e.has("bonus"):
			bonus += 1
	qs.sort()
	r.checar(float(qs[0]) >= 1.0 and float(qs[-1]) <= 1.25, "rara: qualidade entre 1,00 e 1,25")
	r.checar(float(qs[-1]) - float(qs[0]) > 0.15, "e varia de uma para outra")
	r.checar(bonus > 60 and bonus < 200, "do raro para cima, às vezes um bônus (%d de 200)" % bonus)
	var comum := Sorte.variar({"id": "espada_ferro", "qtd": 1}, rng)
	r.checar(float(comum["qualidade"]) >= 0.8 and float(comum["qualidade"]) <= 1.15, "incomum: faixa menor")
	r.checar(not Sorte.variar({"id": "pao_rustico", "qtd": 1}, rng).has("qualidade"), "comida não varia")
	# o loot já vem variado e o resumo do equipamento usa o bônus
	var f := {"equip": {"arma": "espada_ferro"}, "equip_estado": {"arma": {"qualidade": 1.2, "bonus": {"forca": 3.0}}}}
	var res := Equipamento.resumo(f)
	r.perto(float(res["atributos"].get("forca", 0.0)), 3.0, 0.01, "o bônus entra nos atributos")


func teste_sorte_repetivel() -> void:
	var antes := [Sorte.repetir, Sorte.semente]
	Sorte.repetir = true
	Sorte.semente = 777
	var a := Loot.rolar("bandido", Sorte.rng("loot:fulano"), {"bioma": "campos", "_unicos": {}})
	var b := Loot.rolar("bandido", Sorte.rng("loot:fulano"), {"bioma": "campos", "_unicos": {}})
	r.igual(str(a), str(b), "mesma semente e mesma chave: mesmo loot")
	var c := Loot.rolar("bandido", Sorte.rng("loot:ciclano"), {"bioma": "campos"})
	var diferentes := str(a) != str(c)
	for k in 5:
		if not diferentes:
			diferentes = str(a) != str(Loot.rolar("bandido", Sorte.rng("loot:outro%d" % k), {"bioma": "campos"}))
	r.checar(diferentes, "outra pessoa, outro sorteio")
	Sorte.semente = 778
	var dif2 := false
	for k2 in 6:
		# (relíquia única mudaria a segunda vez: cada uma num mundo à parte)
		dif2 = dif2 or str(Loot.rolar("chefe", Sorte.rng("loot:x%d" % k2), {"_unicos": {}})) != str(Loot.rolar("chefe", Sorte.rng("loot:x%d" % k2), {"_unicos": {}}))
	r.checar(not dif2, "repetível dentro da mesma semente")
	Sorte.repetir = antes[0]
	Sorte.semente = antes[1]


func teste_encontros_e_acontecimentos_existem() -> void:
	r.checar(Registro.todos("encontros").size() >= 8, "há encontros de base")
	var por_bioma := Registro.todos("encontros").filter(func(e: Dictionary) -> bool: return str((e.get("onde", {}) as Dictionary).get("tipo", "")) == "bioma")
	r.checar(por_bioma.size() >= 4, "por bioma")
	for e: Dictionary in Registro.todos("encontros"):
		r.checar(Registro.existe("eventos", str(e["evento"])), "o encontro %s aponta para um acontecimento que existe" % e["id"])
	var ids := Registro.todos("eventos").map(func(e: Dictionary) -> String: return str(e["id"]))
	for id: String in ["acaso_viajantes", "acaso_mercador", "acaso_tempestade", "acaso_achado"]:
		r.checar(ids.has(id), "acontecimento: " + id)


func teste_acontecimento_roda_no_mundo() -> void:
	var m := Mundo.new()
	(Engine.get_main_loop() as SceneTree).root.add_child(m)
	m.montar(256, 5, {"colinas": 0.0, "montanhas": 0.0, "detalhe": 0.0, "base": 6.0, "costa": 0.95})
	Eventos.limpar()
	Eventos.ligado = true
	var f := GeradorPessoas.gerar(98, {"idade": 25.0})
	f["jogador"] = true
	var j := Pessoa.new(f)
	j.mundo = m
	j.eh_jogador = true
	m.entidades.add_child(j)
	j.global_position = Vector3(128, m.altura(128, 128) + 0.1, 128)
	Missoes.jogador = j
	m.populacao = Populacao.new()
	m.populacao.mundo = m
	m.populacao.alvo = j
	m.add_child(m.populacao)
	var antes := (Engine.get_main_loop() as SceneTree).get_nodes_in_group("itens_no_chao").size()
	Eventos.disparar("acaso_achado", {"sujeito": "jogador", "posicao": Vector3(134, m.altura(134, 128), 128), "forcar": true})
	await get_tree().process_frame
	r.checar((Engine.get_main_loop() as SceneTree).get_nodes_in_group("itens_no_chao").size() > antes, "o achado apareceu no chão")
	Eventos.disparar("acaso_viajantes", {"sujeito": "jogador", "posicao": Vector3(140, m.altura(140, 140), 140), "forcar": true, "correlacao": 77})
	var novos := m.populacao.registros.keys().filter(func(k: String) -> bool: return k.begins_with("ev_acaso_viajantes_77"))
	r.igual(novos.size(), 3, "os viajantes entraram no mundo")
	Eventos.ligado = false
	Eventos.limpar()
	Missoes.jogador = null
	m.free()
