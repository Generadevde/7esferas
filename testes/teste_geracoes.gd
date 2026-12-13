extends Node
## Evolução de NPC (PLANO_100, parte 9): casais, filhos, velhice, herança,
## mestre e discípulos (NPC e jogador) e desafio por posição (longe e perto).

var r: Object
var _regras_antes: Dictionary = {}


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
	if not _regras_antes.is_empty():
		Registro.registrar("vida", _regras_antes, false)
		_regras_antes = {}
	m.free()


## Muda regras de vida só durante o teste.
func _regras(mudar: Dictionary) -> void:
	_regras_antes = Registro.obter("vida", "padrao").duplicate(true)
	var d := _regras_antes.duplicate(true)
	for k: String in mudar:
		d[k] = mudar[k]
	Registro.registrar("vida", d, false)


func _ficha(m: Mundo, id: String, idade: float, extra := {}) -> Dictionary:
	var f := GeradorPessoas.gerar(hash(id), {"idade": idade})
	f["id"] = id
	f["posicao"] = [100.0, 6.0, 100.0]
	for k: String in extra:
		f[k] = extra[k]
	m.populacao.registros[id] = f
	return f


func teste_casal_e_filho() -> void:
	var m := _mundo()
	_regras({"casal_chance_dia": 1.0, "filho_chance_dia": 0.0})
	var a := _ficha(m, "t_ana", 25.0, {"sexo": "Female", "esfera": "materia", "casa": {"c": "casa_t", "i": 1}})
	var b := _ficha(m, "t_bento", 27.0, {"sexo": "Male", "esfera": "energia"})
	Relacoes.mudar_afinidade_f(a, "t_bento", 80.0)
	Relacoes.mudar_afinidade_f(b, "t_ana", 80.0)
	var rng := RandomNumberGenerator.new()
	rng.seed = 4
	Geracoes.dia(m.sociedade, m.populacao.registros, rng)
	r.igual(str(a.get("conjuge", "")), "t_bento", "afinidade alta dos dois: viraram casal")
	r.igual(str(b.get("conjuge", "")), "t_ana", "dos dois lados")
	r.checar((b.get("casa", {}) as Dictionary).get("c", "") == "casa_t", "foi morar na casa dela")
	var antes := m.populacao.registros.size()
	var d := Registro.obter("vida", "padrao").duplicate(true)
	d["filho_chance_dia"] = 1.0
	Registro.registrar("vida", d, false)
	Geracoes.dia(m.sociedade, m.populacao.registros, rng)
	r.igual(m.populacao.registros.size(), antes + 1, "nasceu um filho")
	var fid := str((a.get("filhos", []) as Array)[0]) if not (a.get("filhos", []) as Array).is_empty() else ""
	var f: Dictionary = m.populacao.registros.get(fid, {})
	r.checar(not f.is_empty() and Idade.anos(f) < 0.01, "o filho tem idade zero")
	r.checar(str(f.get("esfera", "")) in ["materia", "energia"], "esfera de um dos pais (%s)" % f.get("esfera", ""))
	r.igual((f.get("pais", []) as Array), ["t_ana", "t_bento"], "sabe quem são os pais")
	r.igual(str(f.get("reino", "")), str(a.get("reino", "")), "do reino da mãe")
	r.checar((b.get("filhos", []) as Array).has(fid), "o pai também tem o filho na lista")
	r.checar(str(((f.get("relacoes", {}) as Dictionary).get("t_ana", {}) as Dictionary).get("tipo", "")) == "familia", "e é da família")
	Geracoes.dia(m.sociedade, m.populacao.registros, rng)
	r.igual(m.populacao.registros.size(), antes + 1, "logo depois não nasce outro (intervalo)")
	# irmãos não casam
	var g := Geracoes.nascer(m.sociedade, a, b, m.populacao.registros, rng)
	r.checar(Geracoes._irmaos(f, g), "dois filhos dos mesmos pais são irmãos")
	_fim(m)


func teste_velhice_e_heranca() -> void:
	var m := _mundo()
	var rg := Geracoes.regras()
	var rng := RandomNumberGenerator.new()
	rng.seed = 9
	r.checar(Geracoes.morre_de_velhice(float(rg["velhice_max"]), rg, rng), "no máximo, morre")
	var mortes := 0
	for i in 20000:
		if Geracoes.morre_de_velhice(85.0, rg, rng):
			mortes += 1
	# 85 anos: ~24% por ano → ~0,068% por dia → ~13,5 em 20000
	r.checar(mortes >= 4 and mortes <= 30, "aos 85, o risco por dia é pequeno (%d em 20000)" % mortes)
	var v := _ficha(m, "t_velho", 90.0, {"sexo": "Male"})
	var esp := _ficha(m, "t_esposa", 80.0, {"sexo": "Female"})
	Geracoes.casar(v, esp)
	Inventario.mudar_ouro(v, 120 - Inventario.ouro(v))
	Inventario.mudar_ouro(esp, -Inventario.ouro(esp))
	v["inventario"] = [{"id": "pao_rustico", "qtd": 2}]
	Geracoes.morrer_de_velhice(m.sociedade, v)
	r.igual(str(v.get("estado", "")), "morto", "morreu de velhice")
	r.igual(Inventario.ouro(esp), 120, "a esposa herdou o ouro")
	r.checar(Inventario.quantos(esp, "pao_rustico") == 2, "e as coisas")
	r.checar(not esp.has("conjuge") and str(esp.get("viuvo_de", "")) == "t_velho", "ficou viúva")
	# sem cônjuge: os filhos repartem
	var mae := _ficha(m, "t_mae", 70.0, {"sexo": "Female", "filhos": ["t_f1", "t_f2"]})
	var f1 := _ficha(m, "t_f1", 40.0)
	var f2 := _ficha(m, "t_f2", 38.0)
	Inventario.mudar_ouro(f1, -Inventario.ouro(f1))
	Inventario.mudar_ouro(f2, -Inventario.ouro(f2))
	Inventario.mudar_ouro(mae, 101 - Inventario.ouro(mae))
	Geracoes.morrer_de_velhice(m.sociedade, mae)
	r.checar(Inventario.ouro(f1) + Inventario.ouro(f2) == 101 and absi(Inventario.ouro(f1) - Inventario.ouro(f2)) <= 1, "os filhos repartiram (%d e %d)" % [Inventario.ouro(f1), Inventario.ouro(f2)])
	# ninguém: vai para o reino
	var so := _ficha(m, "t_so", 75.0, {"reino": "SOL"})
	so["relacoes"] = {}
	Inventario.mudar_ouro(so, 50 - Inventario.ouro(so))
	var tes := float(m.sociedade.reinos.get("SOL", {}).get("tesouro", 0.0))
	Geracoes.morrer_de_velhice(m.sociedade, so)
	r.checar(float(m.sociedade.reinos.get("SOL", {}).get("tesouro", 0.0)) >= tes + 50.0, "sem herdeiro, o ouro vai para o reino")
	_fim(m)


func teste_mestre_e_discipulo() -> void:
	var m := _mundo()
	_regras({"discipulo_chance_dia": 1.0, "aprender_chance_dia": 1.0})
	var magias_esfera: Array = Registro.todos("magias").filter(func(d: Dictionary) -> bool: return str(d.get("esfera", "")) == "energia" and not bool(d.get("global", false))).map(func(d: Dictionary) -> String: return str(d["id"]))
	var me := _ficha(m, "t_mestre", 50.0, {"esfera": "energia", "mestre": true, "magias": magias_esfera.slice(0, 5)})
	var jovem := _ficha(m, "t_jovem", 18.0, {"esfera": "energia", "magias": [], "personalidade": {"ambicao": 0.8, "curiosidade": 0.7}})
	var outro := _ficha(m, "t_outra_esf", 18.0, {"esfera": "materia", "magias": [], "personalidade": {"ambicao": 0.9, "curiosidade": 0.9}})
	var rng := RandomNumberGenerator.new()
	rng.seed = 2
	Discipulos.dia(m.populacao.registros, {}, rng)
	r.igual(Discipulos.mestre_de(jovem), "t_mestre", "o mestre aceitou o jovem da esfera dele")
	r.igual(Discipulos.mestre_de(outro), "", "o de outra esfera não")
	r.checar(str(((jovem["relacoes"] as Dictionary)["t_mestre"] as Dictionary).get("tipo", "")) == "mestre", "laço de mestre")
	var formou := false
	for i in 20:
		var res := Discipulos.ensinar_um_dia(me, jovem, null, rng)
		if res == "formou":
			formou = true
			break
	r.checar((jovem.get("magias", []) as Array).size() >= 3, "aprendeu funções com o mestre (%d)" % (jovem.get("magias", []) as Array).size())
	r.checar(formou and Discipulos.mestre_de(jovem) == "" and str(jovem.get("formado_por", "")) == "t_mestre", "e se formou")
	# o jogador: discípulo paga metade da aula
	var j := _ficha(m, "jogador", 20.0, {"esfera": "energia"})
	var cheio := Economia.preco_servico("aprender_magia", me, "jogador", j, 30.0)
	r.igual(Discipulos.tomar(me, j), "", "o jogador virou discípulo")
	var meio := Economia.preco_servico("aprender_magia", me, "jogador", j, 30.0)
	r.checar(meio < cheio and meio > 0, "e paga menos pela aula (%d × %d)" % [meio, cheio])
	r.checar(Economia.servicos_de(me).has("aprender_magia"), "mestre ensina as funções")
	_fim(m)


func teste_desafio_longe_e_perto() -> void:
	var m := _mundo()
	await m.esperar_chao(Vector3(128, 0, 128))
	_regras({"desafio_chance_dia": 1.0})
	var lider := _ficha(m, "t_lider", 40.0, {"personalidade": {"ambicao": 0.5, "orgulho": 0.5}})
	var forte := _ficha(m, "t_forte", 30.0, {"personalidade": {"ambicao": 0.9, "orgulho": 0.8}, "atributos_base": {"forca": 40.0, "agilidade": 30.0, "resistencia": 30.0}})
	var fa := Faccoes.fundar(lider, "Companhia de Teste", "Companhia")
	Faccoes.recrutar(forte, fa, lider)
	fa["membros"]["t_forte"] = "Membro"
	forte["faccao"] = fa["id"]
	var cands := Desafio.candidatos(m.sociedade, m.sociedade.fichas_todas())
	r.checar(cands.any(func(c: Dictionary) -> bool: return str(c["quem"]) == "t_forte" and str(c["posicao"]) == "lider:" + str(fa["id"])), "o ambicioso e forte quer a liderança")
	var rng := RandomNumberGenerator.new()
	rng.seed = 1
	var res := Desafio.dia(m.sociedade, m.sociedade.fichas_todas(), {}, rng)
	r.igual(res.size(), 1, "desafiou (longe, por cálculo)")
	if res[0] == "venceu":
		r.igual(str(fa["lider"]), "t_forte", "venceu: virou o líder")
	else:
		r.igual(str(fa["lider"]), "t_lider", "perdeu: o líder fica")
	# perto: luta de verdade, a derrota decide
	var fa2 := Faccoes.fundar(_ficha(m, "t_lider2", 40.0), "Ordem de Teste", "Ordem")
	var pl := Pessoa.new(m.populacao.registros["t_lider2"])
	pl.mundo = m
	m.entidades.add_child(pl)
	pl.global_position = Vector3(128, m.altura(128, 128) + 0.1, 128)
	var fd := _ficha(m, "t_desaf", 30.0)
	Faccoes.recrutar(fd, fa2, m.populacao.registros["t_lider2"])
	fa2["membros"]["t_desaf"] = "Membro"
	fd["faccao"] = fa2["id"]
	var pd := Pessoa.new(fd)
	pd.mundo = m
	m.entidades.add_child(pd)
	pd.global_position = Vector3(130, m.altura(130, 128) + 0.1, 128)
	await get_tree().physics_frame
	Desafio.comecar(pd, pl, "lider:" + str(fa2["id"]))
	r.checar(Relacoes.hostil(pd, pl) and str(pd.ficha.get("duelo_com", "")) == "t_lider2", "duelo começou")
	pl._derrotar(pd)
	r.igual(str(fa2["lider"]), "t_desaf", "o líder caiu: o desafiante assumiu")
	r.checar(not pd.ficha.has("desafio") and not pd.ficha.has("duelo_com") and not Relacoes.hostil(pd, pl), "o duelo acabou e ninguém ficou inimigo")
	_fim(m)


func teste_vila_gerada_tem_casais_e_filhos() -> void:
	var m := _mundo()
	var res := GeradorVila.gerar(m, Vector3(128, 0, 128), {"tamanho": "aldeia", "cultura": "SOL", "semente": 9, "bichos": false})
	var casais := 0
	var filhos := 0
	var ok_pais := true
	for id: String in res["habitantes"]:
		var f: Dictionary = Registro.obter("habitantes", id).get("ficha", {})
		if str(f.get("conjuge", "")) != "":
			casais += 1
			var o: Dictionary = Registro.obter("habitantes", str(f["conjuge"])).get("ficha", {})
			ok_pais = ok_pais and str(o.get("conjuge", "")) == id
		if not (f.get("pais", []) as Array).is_empty():
			filhos += 1
	r.checar(casais >= 2 and casais % 2 == 0, "as casas de família têm casal (%d pessoas casadas)" % casais)
	r.checar(ok_pais, "cada um aponta para o outro")
	r.checar(filhos >= 1, "e filhos que sabem quem são os pais (%d)" % filhos)
	GeradorVila.apagar(m, res)
	_fim(m)
