extends RefCounted
## Etapa 9 (objetivos): campeões dos reinos e duelo, as cinco ambições,
## unir ou dominar, missões dos reinos, ameaça em capítulos e legado.

var r: Object
var _ids: Array = []
var _ouvintes: Array = []


func _arvore() -> SceneTree:
	return Engine.get_main_loop() as SceneTree


func _mundo() -> Mundo:
	Mundo.dimensao = ""
	var m := Mundo.new()
	_arvore().root.add_child(m)
	m.montar(256, 5, {"colinas": 0.0, "montanhas": 0.0, "detalhe": 0.0, "base": 6.0, "costa": 0.95})
	_reg("regioes", {"id": "t_ob_sol", "nome": "Aurélia", "reino": "SOL", "tipo": "povoado", "area": [[0, 0], [128, 0], [128, 256], [0, 256]]})
	_reg("regioes", {"id": "t_ob_fer", "nome": "Ferro", "reino": "FER", "tipo": "povoado", "area": [[128, 0], [256, 0], [256, 128], [128, 128]]})
	_reg("regioes", {"id": "t_ob_livre", "nome": "Ermo", "reino": "", "tipo": "selvagem", "area": [[128, 128], [256, 128], [256, 256], [128, 256]]})
	var pop := Populacao.new()
	pop.mundo = m
	var alvo := Node3D.new()
	m.add_child(alvo)
	alvo.global_position = Vector3(5000, 0, 5000)
	pop.alvo = alvo
	m.populacao = pop
	m.add_child(pop)
	Missoes.limpar()
	return m


func _fim(m: Mundo) -> void:
	for par: Array in _ids:
		Registro.remover(str(par[0]), str(par[1]))
	_ids.clear()
	for o: Array in _ouvintes:
		Barramento.parar(str(o[0]), o[1])
	_ouvintes.clear()
	Missoes.limpar()
	Missoes.jogador = null
	for a: Dictionary in m.sociedade.acampamentos:
		Registro.remover("construcoes", str(a["id"]))
	m.free()


func _reg(tipo: String, d: Dictionary) -> void:
	Registro.registrar(tipo, d, false)
	_ids.append([tipo, str(d["id"])])


func _ouvir(nome: String) -> Array:
	var lista: Array = []
	var c := func(d: Dictionary) -> void: lista.append(d)
	Barramento.ouvir(nome, c)
	_ouvintes.append([nome, c])
	return lista


func _jogador(m: Mundo, extra := {}) -> Pessoa:
	var f := GeradorPessoas.gerar(900, {"idade": 25.0, "esfera": "energia"})
	f["id"] = "jogador_teste"
	f["jogador"] = true
	for k: String in extra:
		f[k] = extra[k]
	var p := Pessoa.new(f)
	p.eh_jogador = true
	p.mundo = m
	m.entidades.add_child(p)
	p.global_position = Vector3(60, m.altura(60, 60) + 0.1, 60)
	Missoes.jogador = p
	return p


func teste_campeao_por_reino_e_duelo() -> void:
	var m := _mundo()
	var novos := Objetivos.garantir_campeoes(m.sociedade)
	r.igual(novos.size(), 2, "um campeão para cada reino que tem terra no mapa")
	var c: Dictionary = m.populacao.registros[str(m.sociedade.reinos["SOL"]["campeao"])]
	r.checar(bool(c["mestre"]) and str(c["cargo"]) == "campeao" and int(c["nivel"]) >= 18, "mestre da esfera, forte")
	r.igual(str(c["esfera"]), str(m.sociedade.reinos["SOL"]["esfera"]), "da esfera do reino")
	r.igual(str(m.regiao_em(Eventos._vec(c["posicao"])).get("id", "")), "t_ob_sol", "mora na capital")
	r.igual(Objetivos.garantir_campeoes(m.sociedade).size(), 0, "não duplica")
	# duelo
	var jog := _jogador(m)
	m.populacao.alvo.global_position = Eventos._vec(c["posicao"])
	m.populacao.encher_agora()
	var cp := m.populacao.pessoa(str(c["id"]))
	r.checar(cp != null, "o campeão ganhou corpo")
	r.checar(Objetivos.desafiar(jog, cp).contains("aceitou"), "aceitou o duelo")
	r.checar(Relacoes.hostil(cp, jog), "e vem lutar")
	var vencidos := _ouvir("campeao_vencido")
	Objetivos.registrar_vitoria(jog, cp, m.sociedade)
	r.checar((jog.ficha.get("campeoes_vencidos", []) as Array).has("SOL"), "vencer o campeão fica registrado")
	r.checar(not Relacoes.hostil(cp, jog), "o duelo acaba, ninguém fica inimigo")
	r.checar(float((jog.ficha.get("reputacao", {}) as Dictionary).get("SOL", 0.0)) > 0.0, "o reino respeita quem venceu em duelo")
	r.igual(vencidos.size(), 1, "vira evento")
	# morreu: outro campeão aparece
	c["estado"] = "morto"
	var n2 := Objetivos.garantir_campeoes(m.sociedade)
	r.checar(n2.size() == 1 and str(n2[0]) != str(c["id"]), "quando o campeão morre, outro aparece")
	_fim(m)


func teste_ambicao_trono_coroa_e_guardas_obedecem() -> void:
	var m := _mundo()
	Objetivos.garantir_campeoes(m.sociedade)
	var jog := _jogador(m, {"ambicao": "Chegar ao trono", "renome": 1200.0, "reputacao": {"SOL": 85.0}})
	var a := Objetivos.ambicao(jog.ficha, m.sociedade)
	r.igual(str(a["id"]), "trono", "a ambição do texto antigo também vale")
	r.checar(not bool(a["pode_coroar"]), "falta vencer o campeão")
	jog.ficha["campeoes_vencidos"] = ["SOL"]
	var coroado := _ouvir("coroado")
	Objetivos.conferir(jog, m.sociedade)
	r.igual(str(m.sociedade.reinos["SOL"].get("governante", "")), "jogador_teste", "coroado em Solária")
	r.igual(coroado.size(), 1, "vira evento")
	r.checar(bool(jog.ficha.get("ambicao_cumprida", false)), "ambição cumprida")
	var g := Pessoa.new(GeradorPessoas.gerar(77, {"idade": 30.0, "profissao": "guarda"}))
	g.ficha["reino"] = "SOL"
	g.mundo = m
	m.entidades.add_child(g)
	g.global_position = jog.global_position + Vector3(3, 0, 0)
	m.sociedade.crime(jog, "roubo", jog.global_position, null)
	r.checar(not Relacoes.hostil(g, jog), "o guarda do reino não ataca quem governa")
	_fim(m)


func teste_ambicao_ordem_lendarias_e_mais_forte() -> void:
	var m := _mundo()
	var jog := _jogador(m, {"ambicao_id": "ordem", "renome": 300.0})
	var fa := Faccoes.fundar(jog.ficha, "Ordem do teste", "Ordem")
	m.sociedade.faccoes[fa["id"]] = fa
	r.checar(not bool(Objetivos.ambicao(jog.ficha, m.sociedade)["feito"]), "fundou, mas ainda sem membros")
	for i in 5:
		fa["membros"]["t_ob_membro%d" % i] = "Membro"
	r.checar(bool(Objetivos.ambicao(jog.ficha, m.sociedade)["feito"]), "com cinco membros a ordem está feita")
	# lendárias
	jog.ficha["ambicao_id"] = "lendarias"
	var esf := str(jog.ficha["esfera"])
	_reg("magias", {"id": "t_ob_lenda", "nome": "Lenda de teste", "esfera": esf, "raridade": "lendaria", "tipo": "funcao", "pecas": []})
	var lend: Array = Registro.todos("magias").filter(func(d: Dictionary) -> bool: return str(d.get("raridade", "")) == "lendaria" and str(d.get("esfera", "")) == esf and not d.has("cataclismo"))
	var a := Objetivos.ambicao(jog.ficha, m.sociedade)
	r.igual(int(a["passos"][0]["total"]), lend.size(), "conta as lendárias da esfera (sem os cataclismos)")
	jog.ficha["magias"] = lend.map(func(d2: Dictionary) -> String: return str(d2["id"]))
	r.checar(bool(Objetivos.ambicao(jog.ficha, m.sociedade)["feito"]), "sabendo todas, cumpriu")
	# mais forte
	jog.ficha["ambicao_id"] = "mais_forte"
	var forte := GeradorPessoas.gerar(5, {"idade": 30.0, "nivel": 20})
	forte["id"] = "t_ob_forte"
	m.populacao.registros["t_ob_forte"] = forte
	var b := Objetivos.ambicao(jog.ficha, m.sociedade, 10.0)
	r.checar(not bool(b["feito"]) and str(b["passos"][1]["texto"]).contains("2º"), "com alguém mais forte, é o segundo")
	var c := Objetivos.ambicao(jog.ficha, m.sociedade, 999999.0)
	r.checar(bool(c["feito"]), "mais forte que todos")
	_fim(m)


func teste_vinganca_tem_alvo_no_mundo() -> void:
	var m := _mundo()
	var jog := _jogador(m, {"ambicao_id": "vinganca", "posicao": [20, 6, 20]})
	var id := Objetivos.criar_algoz(m.sociedade, jog.ficha, null)
	var a: Dictionary = m.populacao.registros.get(id, {})
	r.checar(not a.is_empty() and bool(a.get("fora_da_lei", false)), "o algoz existe e é fora da lei")
	r.checar(Eventos._vec(a["posicao"]).distance_to(Vector3(20, 0, 20)) > 100.0, "longe de onde a pessoa começou")
	r.checar(not m.sociedade.procurado_id(id).is_empty(), "procurado")
	r.checar(str(a.get("grupo", "")) != "", "com um bando")
	r.checar((jog.ficha.get("memoria", []) as Array).any(func(e: Dictionary) -> bool: return str(e.get("tipo", "")) == "vinganca"), "a pessoa lembra")
	var p := Objetivos.ambicao(jog.ficha, m.sociedade)
	r.checar(str(p["passos"][0]["texto"]).contains(str(a["nome"])), "o diário diz quem procurar")
	a["estado"] = "morto"
	r.checar(bool(Objetivos.ambicao(jog.ficha, m.sociedade)["feito"]), "acabou com ele: vingança cumprida")
	_fim(m)


func teste_unir_ou_dominar() -> void:
	var m := _mundo()
	Objetivos.garantir_campeoes(m.sociedade)
	var jog := _jogador(m)
	var rep := {}
	for rid: String in m.sociedade.reinos:
		rep[rid] = 70.0
	jog.ficha["reputacao"] = rep
	jog.ficha["campeoes_vencidos"] = m.sociedade.reinos.keys().filter(func(x: String) -> bool: return x != "FER")
	m.sociedade.reinos["FER"]["governante"] = "jogador_teste"
	var u := Objetivos.reinos(jog.ficha, m.sociedade)
	r.igual((u["dominados"] as Array), ["FER"], "Ferramar é governado por você")
	r.igual((u["unidos"] as Array).size(), m.sociedade.reinos.size() - 1, "os outros são aliados")
	var ev := _ouvir("reinos_unidos")
	Objetivos.conferir(jog, m.sociedade, false)
	Objetivos.conferir(jog, m.sociedade, false)
	r.igual(ev.size(), 1, "os reinos unidos viram evento uma vez")
	_fim(m)


func teste_missoes_do_reino() -> void:
	var m := _mundo()
	var jog := _jogador(m)
	m.sociedade.reinos["SOL"]["comida"] = 1.0
	var b1 := GeradorPessoas.gerar(61, {"idade": 30.0})
	b1["id"] = "t_ob_bandido"
	m.populacao.registros["t_ob_bandido"] = b1
	Sociedade.virar_bandido(b1)
	m.sociedade.criar_acampamento(Vector3(40, 6, 40), ["t_ob_bandido"])
	var ms := Objetivos.missoes_do_reino(m.sociedade, "SOL", "t_ob_guarda")
	var tipos: Array = ms.map(func(x: Dictionary) -> String: return str(x["modelo"]).split("_")[2])
	r.checar(tipos.has("comida") and tipos.has("bando"), "pouca comida e bando viram trabalho (%s)" % [tipos])
	var bando: Dictionary = ms.filter(func(x: Dictionary) -> bool: return str(x["modelo"]).contains("_bando_"))[0]
	var mid := Missoes.adicionar(bando)
	r.igual(Objetivos.missoes_do_reino(m.sociedade, "SOL", "t_ob_guarda").filter(func(x: Dictionary) -> bool: return str(x["modelo"]).contains("_bando_")).size(), 0, "não oferece de novo a que já está aceita")
	var bp := Pessoa.new(b1)
	bp.mundo = m
	m.entidades.add_child(bp)
	var rep0 := float((jog.ficha.get("reputacao", {}) as Dictionary).get("SOL", 0.0))
	var ouro0 := Inventario.ouro(jog.ficha)
	Barramento.emitir("derrota", {"alvo": "t_ob_bandido", "origem": "jogador_teste"})
	r.igual(str(Missoes.achar(mid).get("estado", "")), "feita", "derrotou o bando: missão cumprida")
	r.checar(float((jog.ficha.get("reputacao", {}) as Dictionary).get("SOL", 0.0)) > rep0, "o reino pagou em reputação")
	r.checar(Inventario.ouro(jog.ficha) > ouro0, "e em ouro (a recompensa veio junto da missão)")
	_fim(m)


func teste_ameaca_em_capitulos() -> void:
	var m := _mundo()
	_jogador(m)
	_reg("missoes", {"id": "t_ob_cap1", "titulo": "Cap 1", "objetivos": [{"tipo": "condicao", "texto": "x"}], "recompensa": {}})
	_reg("missoes", {"id": "t_ob_cap2", "titulo": "Cap 2", "objetivos": [{"tipo": "condicao", "texto": "y"}], "recompensa": {}})
	_reg("ameacas", {"id": "t_ob_ameaca", "nome": "Ameaça de teste", "ativa": true, "capitulos": [
		{"titulo": "Começo", "texto": "a", "missao": "t_ob_cap1", "evento": ""}, {"titulo": "Fim", "texto": "b", "missao": "t_ob_cap2", "evento": ""}]})
	var caps := _ouvir("ameaca_capitulo")
	Objetivos.ameaca_conferir()
	r.igual(int(Missoes.ameaca.get("capitulo", -1)), 0, "ligada: começa o capítulo 1")
	r.igual(Missoes.estado_de_modelo("t_ob_cap1"), "ativa", "com a missão dele")
	r.igual(str(Objetivos.ameaca_texto().get("titulo", "")), "Começo", "o diário mostra")
	Missoes.terminar_modelo("t_ob_cap1")
	Objetivos.ameaca_conferir()
	r.igual(int(Missoes.ameaca.get("capitulo", -1)), 1, "terminou a missão: capítulo 2")
	var salvo: Dictionary = JSON.parse_string(JSON.stringify(Missoes.estado()))
	r.igual(int(salvo["ameaca"]["capitulo"]), 1, "o capítulo fica no save")
	Missoes.terminar_modelo("t_ob_cap2")
	var vencida := _ouvir("ameaca_vencida")
	Objetivos.ameaca_conferir()
	r.checar(Missoes.ameaca.is_empty() and vencida.size() == 1, "último capítulo: a ameaça foi vencida")
	Objetivos.ameaca_conferir()
	r.igual(caps.size(), 2, "não recomeça")
	_fim(m)


func teste_legado_depois_da_morte() -> void:
	var m := _mundo()
	var jog := _jogador(m, {"renome": 400.0, "titulos": ["fundador"]})
	var fa := Faccoes.fundar(jog.ficha, "Casa do teste", "Ordem")
	m.sociedade.faccoes[fa["id"]] = fa
	var herdeiro := GeradorPessoas.gerar(71, {"idade": 30.0})
	herdeiro["id"] = "t_ob_herdeiro"
	m.populacao.registros["t_ob_herdeiro"] = herdeiro
	fa["membros"]["t_ob_herdeiro"] = "Membro"
	fa["lealdade"]["t_ob_herdeiro"] = 0.9
	m.sociedade.reinos["SOL"]["governante"] = "jogador_teste"
	_reg("construcoes", Construcao.de_prefab(Registro.obter("prefabs", "cabana"), "t_ob_casa", Vector3(60, 6, 60), 0.0).merged({"dono": "jogador_teste"}, true))
	var leg := Objetivos.ao_morrer_jogador(jog.ficha, m.sociedade)
	r.checar(leg.any(func(x: String) -> bool: return x.contains("Casa do teste")), "a ordem fica no legado")
	r.checar(leg.any(func(x: String) -> bool: return x.contains("construções")), "as construções também")
	r.checar(leg.any(func(x: String) -> bool: return x.contains("Solária")), "e o trono")
	r.igual(str(m.sociedade.reinos["SOL"].get("governante", "")), "", "o trono ficou vago")
	Barramento.emitir("morte", {"alvo": "jogador_teste", "origem": ""})
	r.igual(str(fa["lider"]), "t_ob_herdeiro", "a ordem passou adiante")
	r.checar(Objetivos.legado(jog.ficha, m.sociedade).any(func(x: String) -> bool: return x.contains("Casa do teste")), "e continua contando como legado de quem fundou")
	_fim(m)
