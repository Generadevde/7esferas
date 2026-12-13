extends Node
## Loot (ITENS 06): raridade, pesos, quantidade separada, condições, grupos,
## garantidos, limites, únicos, tabelas dentro de tabelas, simulação com
## semente sem mexer no mundo, quem cai deixa o da tabela dele, saque em grupo.

var r: Object


func _mundo() -> Mundo:
	var m := Mundo.new()
	(Engine.get_main_loop() as SceneTree).root.add_child(m)
	m.montar(256, 5, {"colinas": 0.0, "montanhas": 0.0, "detalhe": 0.0, "base": 6.0, "costa": 0.95})
	return m


func _pessoa(m: Mundo, f: Dictionary, pos := Vector3(100, 6.2, 100)) -> Pessoa:
	var p := Pessoa.new(f)
	p.mundo = m
	m.entidades.add_child(p)
	p.global_position = pos
	return p


func _tabela(id: String, t: Dictionary) -> void:
	t["id"] = id
	Registro.registrar("loot", t, false)


func teste_todo_item_tem_raridade() -> void:
	var sem := 0
	for d: Dictionary in Registro.todos("itens"):
		if not Registro.existe("raridades", str(d.get("raridade", ""))):
			sem += 1
	r.igual(sem, 0, "todo item tem uma raridade que existe")
	r.checar(Raridade.ordem("armadura_dragao") > Raridade.ordem("pao_rustico"), "lendária acima de comum")
	r.checar(bool(Raridade.de("armadura_dragao")["feixe"]), "do raro para cima tem feixe no chão")
	r.checar(Raridade.cor("espada_orbital") != Raridade.cor("pao_rustico"), "cores diferentes")


func teste_pesos_e_quantidade_separada() -> void:
	_tabela("t_pesos", {"rolagens": 1, "itens": [{"id": "pao_rustico", "peso": 3}, {"id": "tora", "peso": 1, "qtd_pesos": {"1": 50, "4": 50}}]})
	var s := Loot.simular("t_pesos", 8000, 7)
	r.perto(float(s["itens"]["pao_rustico"]["chance"]), 0.75, 0.025, "peso 3 contra 1: ~75%")
	r.perto(float(s["itens"]["tora"]["chance"]), 0.25, 0.025, "~25%")
	# média da tora = 25% × (1 e 4 meio a meio = 2,5) ≈ 0,625
	r.perto(float(s["itens"]["tora"]["media"]), 0.625, 0.06, "a quantidade tem a chance dela, separada")
	var s2 := Loot.simular("t_pesos", 2000, 7)
	var s3 := Loot.simular("t_pesos", 2000, 7)
	r.igual(str(s2), str(s3), "mesma semente, mesmo resultado")


func teste_condicao_grupo_garantido_limite() -> void:
	var deserto := Loot.simular("regiao", 3000, 1, {"bioma": "deserto"})
	var floresta := Loot.simular("regiao", 3000, 1, {"bioma": "floresta_temperada"})
	r.checar((deserto["itens"] as Dictionary).has("topazio"), "no deserto sai topázio")
	r.checar(not (deserto["itens"] as Dictionary).has("tora"), "no deserto não sai tora")
	r.checar((floresta["itens"] as Dictionary).has("tora"), "na floresta sai tora")
	r.checar(not (floresta["itens"] as Dictionary).has("topazio"), "na floresta não sai topázio")
	_tabela("t_grupo", {"rolagens": 3, "garantidos": [{"id": "pena", "qtd": [2, 2]}], "itens": [
		{"id": "rubi", "chance": 1.0, "grupo": "gema"}, {"id": "safira", "chance": 1.0, "grupo": "gema"},
		{"id": "tora", "chance": 1.0, "limite": 1}]})
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	var l := Loot.rolar("t_grupo", rng)
	var ids: Array = (l["itens"] as Array).map(func(e: Dictionary) -> String: return str(e["id"]))
	r.checar(ids.has("pena"), "o garantido sempre vem")
	r.igual(int(ids.has("rubi")) + int(ids.has("safira")), 1, "grupo: só uma das duas gemas")
	var tora := 0
	for e: Dictionary in l["itens"]:
		if str(e["id"]) == "tora":
			tora += int(e["qtd"])
	r.igual(tora, 1, "limite 1 em 3 rolagens")


func teste_unica_no_mundo_e_simulacao_nao_mexe() -> void:
	Loot.unicos = {}
	_tabela("t_unica", {"rolagens": 1, "itens": [{"id": "armadura_dragao", "chance": 1.0}, {"id": "pao_rustico", "chance": 1.0}]})
	var rng := RandomNumberGenerator.new()
	rng.seed = 1
	var a := Loot.rolar("t_unica", rng)
	var b := Loot.rolar("t_unica", rng)
	r.checar(Loot.texto(a).contains("Armadura do Dragão"), "a primeira vez vem")
	r.checar(not Loot.texto(b).contains("Armadura do Dragão"), "a relíquia não se repete")
	Loot.unicos = {}
	var s := Loot.simular("t_unica", 500, 2)
	r.perto(float(s["itens"]["armadura_dragao"]["chance"]), 1.0, 0.001, "na simulação cada vez é um mundo à parte")
	r.igual(Loot.unicos.size(), 0, "simular não mexe no mundo")


func teste_filtro_tabela_dentro_e_sorte() -> void:
	var raros := Loot.itens_do_filtro({"raridade": "rara"})
	r.checar(raros.size() >= 8, "o filtro acha os itens raros")
	var s := Loot.simular("bandido", 3000, 5, {"bioma": "montanha"})
	r.checar((s["itens"] as Dictionary).has("minerio_ferro"), "o bandido sorteia a tabela da região (minério na montanha)")
	_tabela("t_sorte0", {"rolagens": 1, "itens": [{"id": "pao_rustico", "peso": 1}, {"id": "armadura_dragao", "peso": 1}]})
	_tabela("t_sorte2", {"rolagens": 1, "sorte": 2.0, "itens": [{"id": "pao_rustico", "peso": 1}, {"id": "armadura_dragao", "peso": 1}]})
	var s0 := Loot.simular("t_sorte0", 3000, 9)
	var s2 := Loot.simular("t_sorte2", 3000, 9)
	r.checar(float(s2["itens"]["armadura_dragao"]["chance"]) > float(s0["itens"]["armadura_dragao"]["chance"]) + 0.2, "sorte puxa para o raro")


func teste_tabela_de_quem_cai() -> void:
	r.igual(Loot.tabela_de({"fora_da_lei": true}), "bandido")
	r.igual(Loot.tabela_de({"profissao": "soldado", "casa": "c1"}), "soldado")
	r.igual(Loot.tabela_de({"profissao": "comerciante", "casa": "c1"}), "comerciante")
	r.igual(Loot.tabela_de({"chefe": true}), "chefe")
	r.igual(Loot.tabela_de({"profissao": "aventureiro"}), "viajante")
	r.igual(Loot.tabela_de({"profissao": "lavrador", "casa": "c1"}), "pessoa_comum")
	r.igual(Loot.tabela_de({"loot": "bau_raro"}), "bau_raro", "a ficha pode dizer a tabela")
	var m := _mundo()
	var f := GeradorPessoas.gerar(11, {"idade": 30.0, "sem_equipamento": true})
	f["id"] = "bandido_t"
	f["fora_da_lei"] = true
	f["inventario"] = []
	f["ouro"] = 0
	var p := _pessoa(m, f)
	await get_tree().process_frame
	Barramento.emitir("morte", {"alvo": "bandido_t"})
	await get_tree().process_frame
	var bolsas := get_tree().get_nodes_in_group("itens_no_chao")
	var achou := false
	for b: Node in bolsas:
		if (b as Node3D).global_position.distance_to(p.global_position) < 1.5:
			achou = true
	r.checar(achou, "o bandido caiu e deixou o que a tabela dele sorteou (%d bolsas)" % bolsas.size())
	m.free()


func teste_saque_em_grupo() -> void:
	var m := _mundo()
	var j := _pessoa(m, GeradorPessoas.gerar(21, {"idade": 30.0, "sem_equipamento": true}))
	j.ficha["id"] = "lider_saque"
	j.ficha["inventario"] = []
	j.ficha["ouro"] = 0
	var c := _pessoa(m, GeradorPessoas.gerar(22, {"idade": 30.0, "sem_equipamento": true}), Vector3(102, 6.2, 100))
	c.ficha["inventario"] = []
	c.ficha["ouro"] = 0
	c.ficha["companheiro_de"] = "lider_saque"
	c.ficha["aliado_de"] = "lider_saque"
	await get_tree().process_frame
	Vizinhanca.limpar()
	r.igual(Saque.grupo(j).size(), 1, "o companheiro está no grupo")
	var bolsa := ItemNoChao.criar(Vector3(101, 6.2, 100), {"ouro": 100, "itens": [{"id": "espada_ferro", "qtd": 1}, {"id": "pao_rustico", "qtd": 4}, {"id": "rubi", "qtd": 1}]}, m)
	var res := Saque.dividir(j, bolsa)
	r.igual(Inventario.ouro(c.ficha), 50, "o ouro foi dividido por igual")
	r.igual(Inventario.ouro(j.ficha), 50)
	r.checar(not (res["itens"][str(c.ficha.get("id", ""))] as Array).is_empty(), "o companheiro levou a parte dele")
	r.igual(str((c.ficha.get("equip", {}) as Dictionary).get("arma", "")), "espada_ferro", "e vestiu a espada (era melhor que nada)")
	r.checar(is_instance_valid(bolsa) and not bolsa.vazio(), "o resto ficou para o jogador")
	if is_instance_valid(bolsa):
		var antes := Inventario.lista(j.ficha).size()
		bolsa.pegar_um(j, 0)
		r.igual(Inventario.lista(j.ficha).size(), antes + 1, "pegar uma coisa só")
	m.free()
