extends Node
## Personalidades (PLANO_100, parte 10): o jeito muda com o que a pessoa vive
## (vivências, com limite por dia; o jogador não muda) e a traição
## (companheiro, membro de facção, na luta) e o abandono por desconfiança.

var r: Object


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


func _ficha(m: Mundo, id: String, pers := {}, extra := {}) -> Dictionary:
	var f := GeradorPessoas.gerar(hash(id), {"idade": 30.0})
	f["id"] = id
	f["posicao"] = [100.0, 6.0, 100.0]
	var p: Dictionary = f["personalidade"]
	for k: String in pers:
		p[k] = pers[k]
	for k2: String in extra:
		f[k2] = extra[k2]
	m.populacao.registros[id] = f
	return f


func _t(f: Dictionary, traco: String) -> float:
	return float((f.get("personalidade", {}) as Dictionary).get(traco, 0.5))


func teste_vivencias_mudam_o_jeito() -> void:
	var m := _mundo()
	await get_tree().process_frame
	r.checar(m.sociedade.get_node_or_null("Vivencia") != null, "a sociedade escuta as vivências")
	var a := _ficha(m, "t_venc", {"coragem": 0.5, "orgulho": 0.5, "compaixao": 0.5, "crueldade": 0.3})
	var b := _ficha(m, "t_perd", {"orgulho": 0.5, "prudencia": 0.5})
	Barramento.emitir("derrota", {"alvo": "t_perd", "origem": "t_venc"})
	r.checar(_t(a, "coragem") > 0.5 and _t(a, "orgulho") > 0.5, "quem venceu ficou mais corajoso e orgulhoso")
	r.checar(_t(b, "orgulho") < 0.5 and _t(b, "prudencia") > 0.5, "quem perdeu ficou menos orgulhoso e mais prudente")
	# condição: poupar ou acabar com quem caiu
	var c0 := _t(a, "compaixao")
	Barramento.emitir("decidiu_derrotado", {"origem": "t_venc", "alvo": "t_perd", "cruel": false})
	r.checar(_t(a, "compaixao") > c0, "poupou: mais compaixão")
	var cr := _t(a, "crueldade")
	Barramento.emitir("decidiu_derrotado", {"origem": "t_venc", "alvo": "t_perd", "cruel": true})
	r.checar(_t(a, "crueldade") > cr, "acabou com quem caiu: mais crueldade")
	# limite do dia: muitas vitórias não mudam tudo de uma vez
	var cor0 := _t(a, "coragem")
	for i in 30:
		Barramento.emitir("derrota", {"alvo": "t_perd", "origem": "t_venc"})
	r.checar(_t(a, "coragem") - 0.5 <= Vivencia.MAX_DIA + 0.001, "um traço anda no máximo %.2f por dia (%.2f → %.2f)" % [Vivencia.MAX_DIA, cor0, _t(a, "coragem")])
	# luto: a família de quem morreu
	var pai := _ficha(m, "t_pai", {"sociabilidade": 0.6})
	var filho := _ficha(m, "t_filho")
	Relacoes.ligar(filho, "t_pai", "familia")
	Barramento.emitir("morte", {"alvo": "t_filho", "origem": ""})
	r.checar(_t(pai, "sociabilidade") < 0.6, "o pai, de luto, ficou mais fechado")
	# o jogador não muda sozinho
	var j := _ficha(m, "jogador", {"coragem": 0.5})
	Barramento.emitir("derrota", {"alvo": "t_perd", "origem": "jogador"})
	r.igual(_t(j, "coragem"), 0.5, "o jeito do jogador é dele")
	m.free()


func teste_traicao_de_companheiro_e_abandono() -> void:
	var m := _mundo()
	var lider := _ficha(m, "t_lider_c", {})
	Inventario.mudar_ouro(lider, 200 - Inventario.ouro(lider))
	var ruim := _ficha(m, "t_ruim", {"lealdade": 0.0, "honestidade": 0.0, "ganancia": 1.0, "crueldade": 0.9}, {"companheiro_de": "t_lider_c"})
	var bom := _ficha(m, "t_bom", {"lealdade": 0.9, "honestidade": 0.9, "ganancia": 0.1, "crueldade": 0.0}, {"companheiro_de": "t_lider_c"})
	r.checar(Traicao.risco(ruim, "t_lider_c") > 0.8 and Traicao.risco(bom, "t_lider_c") < 0.3, "o risco sai do jeito (%.2f × %.2f)" % [Traicao.risco(ruim, "t_lider_c"), Traicao.risco(bom, "t_lider_c")])
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var dias := 0
	while str(ruim.get("companheiro_de", "")) != "" and dias < 200:
		Traicao.dia(m.sociedade, m.sociedade.fichas_todas(), {}, rng)
		dias += 1
	r.checar(str(ruim.get("companheiro_de", "")) == "", "o desleal e ganancioso traiu (em %d dias)" % dias)
	r.checar(Inventario.ouro(lider) < 200, "e levou ouro (%d sobrou)" % Inventario.ouro(lider))
	r.checar(Relacoes.afinidade_f(lider, "t_ruim") <= -50.0, "o líder não esquece")
	r.igual(str(bom.get("companheiro_de", "")), "t_lider_c", "o leal continua junto")
	# desconfiança: vai embora sem levar nada
	Relacoes.mudar_afinidade_f(bom, "t_lider_c", -100.0)
	var ouro := Inventario.ouro(lider)
	Traicao.dia(m.sociedade, m.sociedade.fichas_todas(), {}, rng)
	r.checar(str(bom.get("companheiro_de", "")) == "" and Inventario.ouro(lider) == ouro, "perdeu a confiança: foi embora sem levar nada")
	m.free()


func teste_traicao_na_faccao() -> void:
	var m := _mundo()
	var l := _ficha(m, "t_lider_f")
	var mau := _ficha(m, "t_mau", {"lealdade": 0.0, "honestidade": 0.0, "ganancia": 1.0, "crueldade": 0.5})
	var fa := Faccoes.fundar(l, "Guilda de Teste", "Guilda")
	fa["membros"]["t_mau"] = "Membro"
	fa["lealdade"]["t_mau"] = 0.1
	mau["faccao"] = fa["id"]
	fa["tesouro"] = 500
	var leva := Traicao.trair_faccao(mau, fa)
	r.checar(leva > 0 and int(fa["tesouro"]) == 500 - leva, "levou parte do tesouro (%d)" % leva)
	r.checar(not (fa["membros"] as Dictionary).has("t_mau") and str(mau.get("faccao", "")) == "", "e saiu da facção")
	m.free()


func teste_trai_na_luta_quando_o_lider_cai() -> void:
	var m := _mundo()
	await m.esperar_chao(Vector3(128, 0, 128))
	var fl := GeradorPessoas.gerar(31, {"idade": 30.0})
	fl["id"] = "t_lider_l"
	var l := Pessoa.new(fl)
	l.mundo = m
	m.entidades.add_child(l)
	l.global_position = Vector3(128, m.altura(128, 128) + 0.1, 128)
	var fc := GeradorPessoas.gerar(32, {"idade": 30.0})
	fc["id"] = "t_comp"
	fc["companheiro_de"] = "t_lider_l"
	var pc: Dictionary = fc["personalidade"]
	pc["lealdade"] = 0.0
	pc["honestidade"] = 0.0
	pc["ganancia"] = 1.0
	pc["crueldade"] = 1.0
	var c := Pessoa.new(fc)
	c.mundo = m
	m.entidades.add_child(c)
	c.global_position = Vector3(130, m.altura(130, 128) + 0.1, 128)
	var ia := ControleIA.new(c)
	c.add_child(ia)
	await get_tree().physics_frame
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	r.checar(not Traicao.oportunidade(c, rng), "com o líder inteiro, não trai")
	l.atributos.vida = l.atributos.valor("vida_max") * 0.2
	var traiu := false
	for i in 60:
		if Traicao.oportunidade(c, rng):
			traiu = true
			break
	r.checar(traiu, "o líder quase caindo: o cruel e desleal mudou de lado")
	r.checar(ia.alvo == l and Relacoes.hostil(c, l), "e foi para cima dele")
	m.free()
