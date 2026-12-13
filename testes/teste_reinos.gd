extends Node
## Reinos (PLANO_100, parte 12): diplomacia (estados, tratados, aliados que
## entram na guerra, tributo para sair perdendo, paz que segura a guerra),
## facções aliadas e inimigas, batalha de verdade perto do jogador,
## caravanas e moedas próprias (opcionais).

var r: Object
var _apagar: Array = []


func _mundo() -> Mundo:
	var m := Mundo.new()
	(Engine.get_main_loop() as SceneTree).root.add_child(m)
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


func _fim(m: Mundo) -> void:
	for par: Array in _apagar:
		Registro.remover(str(par[0]), str(par[1]))
	_apagar.clear()
	m.free()


func _reg(tipo: String, d: Dictionary) -> void:
	Registro.registrar(tipo, d, false)
	_apagar.append([tipo, str(d["id"])])


func _rel(soc: Sociedade, a: String, b: String, v: float) -> void:
	for par: Array in [[a, b], [b, a]]:
		var rl: Dictionary = soc.reinos[par[0]].get("relacoes", {})
		rl[par[1]] = v
		soc.reinos[par[0]]["relacoes"] = rl


func _dois(soc: Sociedade) -> Array:
	var ids: Array = soc.reinos.keys()
	return [str(ids[0]), str(ids[1]), str(ids[2]) if ids.size() > 2 else ""]


func teste_estados_e_tratados() -> void:
	var m := _mundo()
	var soc := m.sociedade
	var rs := _dois(soc)
	var a: String = rs[0]
	var b: String = rs[1]
	soc.guerras.clear()
	soc.tratados.clear()
	_rel(soc, a, b, 60.0)
	r.igual(Diplomacia.estado(soc, a, b), "aliado", "relação alta: aliado")
	_rel(soc, a, b, -30.0)
	r.igual(Diplomacia.estado(soc, a, b), "rival", "relação ruim: rival")
	_rel(soc, a, b, -50.0)
	r.igual(Diplomacia.estado(soc, a, b), "hostil", "pior: hostil")
	# embaixada sobe a relação, comércio rende
	_rel(soc, a, b, 0.0)
	Diplomacia.firmar(soc, "embaixada", a, b, 10)
	Diplomacia.firmar(soc, "comercio", a, b)
	var tes := float(soc.reinos[a].get("tesouro", 0.0))
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	Diplomacia.dia(soc, rng)
	r.checar(soc.relacao(a, b) > 0.0, "a embaixada aproximou os reinos (%.1f)" % soc.relacao(a, b))
	r.checar(float(soc.reinos[a].get("tesouro", 0.0)) > tes, "o comércio rendeu")
	# a paz segura a guerra
	soc.tratados.clear()
	Diplomacia.firmar(soc, "paz", a, b, 30)
	_rel(soc, a, b, -80.0)
	soc._tensoes_e_guerras()
	r.checar(not soc.em_guerra(a, b), "com tratado de paz, não entram em guerra")
	soc.tratados.clear()
	soc._tensoes_e_guerras()
	r.checar(soc.em_guerra(a, b), "sem a paz, a relação ruim vira guerra")
	_fim(m)


func teste_aliado_entra_e_tributo() -> void:
	var m := _mundo()
	var soc := m.sociedade
	var rs := _dois(soc)
	if str(rs[2]) == "":
		r.checar(true, "(precisa de 3 reinos)")
		_fim(m)
		return
	var a: String = rs[0]
	var b: String = rs[1]
	var c: String = rs[2]
	soc.guerras.clear()
	soc.tratados.clear()
	Diplomacia.firmar(soc, "alianca", a, c)
	soc.reinos[c]["animo"] = 1.0
	var entrou := false
	var rng := RandomNumberGenerator.new()
	for s in 10:
		rng.seed = s
		soc.guerras = [{"a": a, "b": b, "desde": Relogio.dia()}]
		if not Diplomacia.guerra_comecou(soc, a, b, rng).is_empty():
			entrou = true
			break
	r.checar(entrou and soc.em_guerra(c, b), "o aliado entrou na guerra do lado dele")
	# perdendo feio há dias: tributo em troca da paz
	soc.guerras = [{"a": a, "b": b, "desde": Relogio.dia() - 10}]
	soc.reinos[a]["exercito"] = 100.0
	soc.reinos[b]["exercito"] = 1000.0
	soc.reinos[a]["tesouro"] = 1000.0
	var tribs := false
	for s2 in 40:
		rng.seed = 100 + s2
		Diplomacia.dia(soc, rng)
		if Diplomacia.tem(soc, a, b, "tributo"):
			tribs = true
			break
	r.checar(tribs and not soc.em_guerra(a, b), "o fraco pediu a paz e paga tributo")
	var tb := float(soc.reinos[b].get("tesouro", 0.0))
	Diplomacia.dia(soc, rng)
	r.checar(float(soc.reinos[b].get("tesouro", 0.0)) > tb, "o tributo chega todo dia")
	_fim(m)


func teste_faccoes_aliadas_e_inimigas() -> void:
	var m := _mundo()
	var soc := m.sociedade
	var la := GeradorPessoas.gerar(11, {"idade": 30.0})
	la["id"] = "t_lider_ordem"
	var lb := GeradorPessoas.gerar(12, {"idade": 30.0, "fora_da_lei": true})
	lb["id"] = "t_lider_bando"
	m.populacao.registros["t_lider_ordem"] = la
	m.populacao.registros["t_lider_bando"] = lb
	var fo := Faccoes.fundar(la, "Ordem de Teste", "Ordem")
	var fb := Faccoes.fundar(lb, "Bando de Teste", "Bando")
	var rng := RandomNumberGenerator.new()
	for s in 30:
		rng.seed = s
		Diplomacia.faccoes_dia(soc, soc.fichas_todas(), rng)
		if Diplomacia.faccao_estado(soc, fo["id"], fb["id"]) == "inimigo":
			break
	r.igual(Diplomacia.faccao_estado(soc, fo["id"], fb["id"]), "inimigo", "ordem e bando viram inimigos")
	var pa := Pessoa.new(la)
	var pb := Pessoa.new(lb)
	m.entidades.add_child(pa)
	m.entidades.add_child(pb)
	pa.ficha["faccao"] = fo["id"]
	pb.ficha["faccao"] = fb["id"]
	r.checar(Relacoes._hostil_base(pa, pb), "membros de facções inimigas brigam")
	# a facção do jogador propõe aliança: o líder aceita se confia
	var jf := {"id": "jogador", "nome": "Você"}
	var fj := Faccoes.fundar(jf, "Companhia do Jogador", "Companhia")
	r.checar(Diplomacia.propor_faccao(soc, fj["id"], fo["id"], "aliado", jf).contains("não confia"), "sem confiança, não aceita")
	Relacoes.mudar_afinidade_f(la, "jogador", 40.0)
	Diplomacia.propor_faccao(soc, fj["id"], fo["id"], "aliado", jf)
	r.igual(Diplomacia.faccao_estado(soc, fj["id"], fo["id"]), "aliado", "com confiança, aliados")
	r.checar(Diplomacia.faccoes_aliadas({"faccao": fj["id"]}, {"faccao": fo["id"]}), "aliados se ajudam (reforço)")
	_fim(m)


func teste_batalha_perto_do_jogador() -> void:
	var m := _mundo()
	await m.esperar_chao(Vector3(128, 0, 128))
	var soc := m.sociedade
	var rs := _dois(soc)
	var a: String = rs[0]
	var b: String = rs[1]
	soc.guerras = [{"a": a, "b": b, "desde": Relogio.dia()}]
	var j := Node3D.new()
	m.add_child(j)
	j.global_position = Vector3(128, m.altura(128, 128), 128)
	m.populacao.alvo = j
	var bat := soc.get_node("Batalhas") as Batalhas
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	var ea := float(soc.reinos[a].get("exercito", 100.0))
	var bid := bat.comecar(a, b, Vector3(128, 0, 160), rng)
	r.checar(bid != "" and bat.ativas.has(bid), "a batalha começou")
	var lados: Dictionary = bat.ativas[bid]["lados"]
	r.checar((lados[a] as Array).size() >= 2 and (lados[b] as Array).size() >= 2, "dois lados com soldados (%d × %d)" % [(lados[a] as Array).size(), (lados[b] as Array).size()])
	for i in 30:
		await get_tree().physics_frame
	var pa: Pessoa = m.populacao.vivos.get(str(lados[a][0]))
	var pb: Pessoa = m.populacao.vivos.get(str(lados[b][0]))
	r.checar(pa != null and pb != null, "os soldados apareceram com corpo")
	if pa and pb:
		r.checar(Relacoes.hostil(pa, pb), "e os dois lados são inimigos")
	# o lado b cai inteiro: a vence, b perde exército
	for id: Variant in lados[b]:
		var p: Variant = m.populacao.vivos.get(str(id))
		if p is Pessoa:
			(p as Pessoa).morrer(null)
		else:
			(m.populacao.registros[str(id)] as Dictionary)["estado"] = "morto"
	var eb := float(soc.reinos[b].get("exercito", 100.0))
	bat._conferir(bid)
	r.checar(not bat.ativas.has(bid), "acabou quando um lado caiu")
	r.checar(float(soc.reinos[b]["exercito"]) < eb and float(soc.reinos[a]["exercito"]) <= ea, "o perdedor perdeu exército")
	if pa and is_instance_valid(pa) and pa.viva():
		r.checar(pa.ficha.has("viagem") and not pa.ficha.has("batalha"), "quem sobrou vai embora")
	_fim(m)


func teste_caravana() -> void:
	var m := _mundo()
	await m.esperar_chao(Vector3(128, 0, 128))
	var soc := m.sociedade
	var rs := _dois(soc)
	var reino: String = rs[0]
	_reg("regioes", {"id": "t_pov_a", "nome": "Povo A", "reino": reino, "tipo": "povoado", "area": [[20, 20], [50, 20], [50, 50], [20, 50]]})
	_reg("regioes", {"id": "t_pov_b", "nome": "Povo B", "reino": reino, "tipo": "povoado", "area": [[200, 200], [230, 200], [230, 230], [200, 230]]})
	var car := soc.get_node("Caravanas") as Caravanas
	car.lista.clear()
	var rng := RandomNumberGenerator.new()
	rng.seed = 2
	var c := car.sair(rng, "t_pov_a", "t_pov_b")
	r.checar(not c.is_empty(), "saiu uma caravana de A para B")
	var p0 := car.posicao(c)
	Relogio.minutos += 30.0
	var p1 := car.posicao(c)
	r.checar(p1.distance_to(p0) > 20.0, "ela anda com o tempo (%.0f m)" % p1.distance_to(p0))
	# perto do jogador: vira gente
	var j := Node3D.new()
	m.add_child(j)
	j.global_position = p1
	m.populacao.alvo = j
	car.atualizar(rng)
	var corpos: Array = c.get("corpos", [])
	r.checar(corpos.size() >= 2, "apareceu o mercador com guardas (%d)" % corpos.size())
	var merc: Dictionary = m.populacao.registros.get(str(corpos[0]), {})
	r.checar(merc.has("viagem") and str(merc.get("profissao", "")) == "comerciante", "o mercador segue viagem")
	if corpos.size() >= 2:
		r.igual(str((m.populacao.registros.get(str(corpos[1]), {}) as Dictionary).get("companheiro_de", "")), str(corpos[0]), "o guarda acompanha o mercador")
	# chegando: o reino ganha
	var tes := float(soc.reinos[reino].get("tesouro", 0.0))
	car.chegar(c)
	r.checar(float(soc.reinos[reino].get("tesouro", 0.0)) > tes and str(c["estado"]) == "chegou", "chegou e rendeu")
	# saque longe, por bandidos no caminho
	var c2 := car.sair(rng, "t_pov_a", "t_pov_b")
	car.saquear(c2, {"grupo": "bando_x", "pos": [30, 6, 30]})
	r.igual(str(c2["estado"]), "saqueada", "bandidos saquearam outra")
	_fim(m)


func teste_moeda_propria() -> void:
	var m := _mundo()
	var soc := m.sociedade
	var rs := _dois(soc)
	var reino: String = rs[0]
	_reg("moedas", {"id": "t_coroa", "nome": "Coroas", "valor": 2, "saldo_proprio": true, "taxa": 0.1, "limite": 0})
	r.igual(Moedas.texto(10, reino), "10 ouro", "sem moeda própria, preço em ouro")
	soc.reinos[reino]["nome_moeda"] = "dobras"
	r.igual(Moedas.texto(10, reino), "10 dobras", "o ouro pode ter outro nome no reino (o mesmo saldo)")
	soc.reinos[reino]["moeda"] = "t_coroa"
	r.igual(Moedas.texto(10, reino), "5 coroas", "com moeda própria: o preço nela")
	var jf := {"id": "jogador", "ouro": 100}
	var nf := {"id": "npc", "ouro": 0}
	Moedas.mudar(jf, "t_coroa", 8)
	r.igual(Moedas.pagar(jf, nf, 10, reino), "", "pagou com as coroas")
	r.checar(Moedas.saldo(jf, "t_coroa") == 3 and Inventario.ouro(jf) == 100 and Inventario.ouro(nf) == 10, "gastou 5 coroas; o vendedor recebeu em ouro")
	r.igual(Moedas.pagar(jf, nf, 10, reino), "", "sem coroas que cheguem, paga em ouro")
	r.igual(Inventario.ouro(jf), 89, "com a taxa (11)")
	Moedas.receber(jf, nf, 10, reino)
	r.igual(Moedas.saldo(jf, "t_coroa"), 8, "vendendo, recebe na moeda do reino")
	r.checar(not Moedas.trocar(jf, "t_coroa", 8).begins_with("!") and Moedas.saldo(jf, "t_coroa") == 0, "trocou as coroas por ouro")
	r.checar(not Moedas.mudar(jf, "t_coroa", -1), "saldo nunca fica negativo")
	soc.reinos[reino].erase("moeda")
	soc.reinos[reino].erase("nome_moeda")
	_fim(m)
