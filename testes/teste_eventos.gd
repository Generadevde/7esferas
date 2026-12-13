extends RefCounted
## Etapa 9 (eventos): os cinco eventos simples do assistente, escopo e
## idempotência, esperar e salvar no meio, regras disputando a mesma porta,
## modo de teste, validação e missão com duas saídas, recompensa única e falha.

var r: Object
var _ids: Array = []


func _arvore() -> SceneTree:
	return Engine.get_main_loop() as SceneTree


func _mundo() -> Mundo:
	var m := Mundo.new()
	_arvore().root.add_child(m)
	m.montar(256, 5, {"colinas": 0.0, "montanhas": 0.0, "detalhe": 0.0, "base": 6.0, "costa": 0.95})
	Eventos.limpar()
	Eventos.ligado = true
	Missoes.limpar()
	return m


func _jogador(m: Mundo, pos: Vector3) -> Pessoa:
	var f := GeradorPessoas.gerar(99, {"idade": 25.0})
	f["jogador"] = true
	var p := Pessoa.new(f)
	p.mundo = m
	p.eh_jogador = true
	m.entidades.add_child(p)
	pos.y = m.altura(pos.x, pos.z) + 0.1
	p.global_position = pos
	Missoes.jogador = p
	return p


func _ev(d: Dictionary) -> Dictionary:
	if not d.has("ativo"):
		d["ativo"] = true
	Registro.registrar("eventos", d, false)
	_ids.append(["eventos", str(d["id"])])
	return d


func _fim(m: Mundo) -> void:
	for par: Array in _ids:
		Registro.remover(str(par[0]), str(par[1]))
	_ids.clear()
	Eventos.ligado = false
	Eventos.limpar()
	Missoes.limpar()
	Missoes.jogador = null
	m.free()


func _regiao(id: String, x0: float, z0: float, x1: float, z1: float) -> void:
	Registro.registrar("regioes", {"id": id, "nome": "Região de teste", "area": [[x0, z0], [x1, z0], [x1, z1], [x0, z1]]}, false)
	_ids.append(["regioes", id])


func teste_entrar_na_regiao_uma_vez_e_por_visita() -> void:
	var m := _mundo()
	_regiao("t_reg", 120, 120, 140, 140)
	_ev({"id": "t_entrar", "nome": "Chegou", "quando": {"gatilho": "entrar_area"}, "onde": {"tipo": "regiao", "regiao": "t_reg"}, "quem": {"tipo": "jogador"},
		"acoes": [{"tipo": "variavel", "nome": "chegou", "op": "+", "valor": 1}], "depois": {"escopo": "uma_vez"}})
	_ev({"id": "t_visita", "nome": "Visita", "quando": {"gatilho": "entrar_area"}, "onde": {"tipo": "regiao", "regiao": "t_reg"}, "quem": {"tipo": "jogador"},
		"acoes": [{"tipo": "variavel", "nome": "visitas", "op": "+", "valor": 1}], "depois": {"escopo": "por_visita"}})
	var j := _jogador(m, Vector3(100, 0, 100))
	for i in 2:
		j.global_position = Vector3(130, 6.5, 130)
		Eventos._verificar()
		Eventos.processar_tudo()
		j.global_position = Vector3(100, 6.5, 100)
		Eventos._verificar()
		Eventos.processar_tudo()
	r.igual(float(Eventos.variaveis.get("chegou", 0)), 1.0, "uma vez só no jogo")
	r.igual(float(Eventos.variaveis.get("visitas", 0)), 2.0, "uma vez por visita")
	_fim(m)


func teste_hora_muda_o_tempo_e_volta() -> void:
	var m := _mundo()
	_jogador(m, Vector3(100, 0, 100))
	_ev({"id": "t_hora", "nome": "Chuva da tarde", "quando": {"gatilho": "hora", "hora": 18}, "quem": {"tipo": "qualquer"},
		"acoes": [{"tipo": "clima", "clima": "chuva", "horas": 2}], "depois": {"escopo": "sempre"}})
	Relogio.minutos = floorf(Relogio.minutos / Relogio.mpd()) * Relogio.mpd() + 17.5 * 60.0
	Eventos._verificar()
	Relogio.minutos += 60.0
	Eventos._verificar()
	Eventos.processar_tudo()
	r.igual(m.clima.previa, "chuva", "às 18h, chuva")
	Relogio.minutos += 130.0
	Eventos._rodar_agenda()
	r.igual(m.clima.previa, "", "duas horas depois o tempo volta ao normal")
	_fim(m)


func teste_pegar_item_da_ouro_com_condicao() -> void:
	var m := _mundo()
	var j := _jogador(m, Vector3(100, 0, 100))
	_ev({"id": "t_coletar", "nome": "Achou pepita", "quando": {"gatilho": "coletar", "item": "ouro_pepita"}, "quem": {"tipo": "jogador"},
		"condicoes": {"op": "E", "itens": [{"tipo": "tem_item", "item": "ouro_pepita", "qtd": 2}]},
		"acoes": [{"tipo": "dar_ouro", "qtd": 50}], "depois": {"escopo": "sempre"}})
	Inventario.dar(j.ficha, "ouro_pepita", 1)
	Eventos.processar_tudo()
	r.igual(Inventario.ouro(j.ficha), 0, "com uma pepita, a condição é falsa")
	Inventario.dar(j.ficha, "ouro_pepita", 1)
	Eventos.processar_tudo()
	r.igual(Inventario.ouro(j.ficha), 50, "com duas, ganhou o ouro")
	_fim(m)


func teste_morte_faz_aparecer_sem_duplicar() -> void:
	var m := _mundo()
	_jogador(m, Vector3(100, 0, 100))
	var pop := Populacao.new()
	pop.mundo = m
	pop.alvo = Missoes.jogador
	m.populacao = pop
	m.add_child(pop)
	_ev({"id": "t_vinganca", "nome": "Vingança", "quando": {"gatilho": "morte"}, "quem": {"tipo": "pessoa", "valor": "t_chefe"},
		"acoes": [{"tipo": "spawn_pessoas", "quantas": 3, "profissao": "soldado", "hostis": true}], "depois": {"escopo": "sempre"}})
	var d := {"alvo": "t_chefe", "origem": "x", "nome": "Chefe", "posicao": Vector3(110, 6, 110)}
	var c := Barramento.emitir("morte", d)
	Eventos.processar_tudo()
	var n1 := pop.registros.keys().filter(func(id: String) -> bool: return id.begins_with("ev_t_vinganca")).size()
	r.igual(n1, 3, "três soldados apareceram")
	# o mesmo acontecimento de novo (mesma correlação): não duplica
	d["correlacao"] = c
	Barramento.emitir("morte", d)
	Eventos.processar_tudo()
	var n2 := pop.registros.keys().filter(func(id: String) -> bool: return id.begins_with("ev_t_vinganca")).size()
	r.igual(n2, 3, "repetir o mesmo acontecimento não duplica")
	r.checar((pop.registros.values().filter(func(f: Dictionary) -> bool: return str(f.get("evento", "")) == "t_vinganca")[0]["hostis"] as Array).has("jogador"), "vêm contra o jogador")
	_fim(m)


func teste_variavel_dispara_quando_vira_verdade() -> void:
	var m := _mundo()
	_jogador(m, Vector3(100, 0, 100))
	_ev({"id": "t_var", "nome": "Três lobos", "quando": {"gatilho": "variavel"}, "quem": {"tipo": "jogador"},
		"condicoes": {"op": "E", "itens": [{"tipo": "variavel", "nome": "lobos", "comp": ">=", "valor": 3}]},
		"acoes": [{"tipo": "variavel", "nome": "fama", "op": "=", "valor": 1}], "depois": {"escopo": "uma_vez"}})
	Eventos.variaveis["lobos"] = 2.0
	Eventos._verificar()
	Eventos.processar_tudo()
	r.checar(not Eventos.variaveis.has("fama"), "com 2, nada")
	Eventos.variaveis["lobos"] = 3.0
	Eventos._verificar()
	Eventos.processar_tudo()
	r.igual(float(Eventos.variaveis.get("fama", 0)), 1.0, "com 3, dispara")
	_fim(m)


func teste_esperar_salvar_no_meio_e_continuar() -> void:
	var m := _mundo()
	_jogador(m, Vector3(100, 0, 100))
	_ev({"id": "t_espera", "nome": "Recado", "quando": {"gatilho": "manual"}, "quem": {"tipo": "qualquer"},
		"acoes": [{"tipo": "variavel", "nome": "a", "op": "=", "valor": 1}, {"tipo": "esperar", "horas": 1}, {"tipo": "variavel", "nome": "b", "op": "=", "valor": 1}]})
	Eventos.disparar("t_espera", {"sujeito": "x"})
	r.checar(Eventos.variaveis.has("a") and not Eventos.variaveis.has("b"), "fez a primeira parte e esperou")
	var salvo := Eventos.estado()
	Eventos.limpar()
	Eventos.variaveis = salvo["variaveis"].duplicate(true)
	Eventos.agendados = salvo["agendados"].duplicate(true)
	Relogio.minutos += 30.0
	Eventos._rodar_agenda()
	r.checar(not Eventos.variaveis.has("b"), "meia hora: ainda não")
	Relogio.minutos += 31.0
	Eventos._rodar_agenda()
	r.igual(float(Eventos.variaveis.get("b", 0)), 1.0, "depois de recarregar, continuou de onde parou")
	_fim(m)


func teste_duas_regras_na_mesma_porta() -> void:
	var m := _mundo()
	_jogador(m, Vector3(100, 0, 100))
	var d := Construcao.de_prefab(Registro.obter("prefabs", "cabana"), "t_cab_ev", Vector3(120, 6, 120), 0.0)
	Registro.registrar("construcoes", d, false)
	_ids.append(["construcoes", "t_cab_ev"])
	var c := m.construcao("t_cab_ev")
	var porta := -1
	for i in c.pecas.size():
		if c.peca(i) and c.peca(i).funcao() == "porta":
			porta = i
	_ev({"id": "t_abre", "nome": "Abre", "prioridade": 5, "quando": {"gatilho": "evento", "nome": "teste_sino"}, "quem": {"tipo": "qualquer"},
		"acoes": [{"tipo": "porta", "construcao": "t_cab_ev", "peca": porta, "abrir": true}], "depois": {"escopo": "sempre"}})
	_ev({"id": "t_fecha", "nome": "Fecha", "prioridade": 1, "quando": {"gatilho": "evento", "nome": "teste_sino"}, "quem": {"tipo": "qualquer"},
		"acoes": [{"tipo": "porta", "construcao": "t_cab_ev", "peca": porta, "abrir": false}], "depois": {"escopo": "sempre"}})
	Barramento.emitir("teste_sino", {})
	Eventos.processar_tudo()
	r.checar(c.peca(porta).aberta, "a regra de maior prioridade ganha (porta aberta)")
	var bloqueio := Eventos.log.filter(func(l: Dictionary) -> bool: return str(l["regra"]) == "t_fecha" and str(l["motivo"]).begins_with("bloqueado"))
	r.igual(bloqueio.size(), 1, "e o log diz que a outra foi bloqueada")
	_fim(m)


func teste_modo_teste_e_validacao() -> void:
	var m := _mundo()
	_jogador(m, Vector3(100, 0, 100))
	_ev({"id": "t_teste", "nome": "Presente", "quando": {"gatilho": "manual"}, "quem": {"tipo": "qualquer"},
		"acoes": [{"tipo": "variavel", "nome": "presente", "op": "=", "valor": 1}, {"tipo": "dar_item", "item": "pao_rustico", "qtd": 2}]})
	var linhas := Eventos.testar("t_teste")
	r.checar(linhas.any(func(l: Dictionary) -> bool: return str(l["motivo"]).contains("(teste) dar 2 Pão")), "o teste diz o que faria")
	r.checar(not Eventos.variaveis.has("presente"), "e não muda nada de verdade")
	r.checar(Eventos.resumo(Registro.obter("eventos", "t_teste")).contains("dar 2 Pão rústico"), "resumo em português")
	var ruim := {"id": "t_ruim", "quando": {"gatilho": "entrar_area"}, "onde": {"tipo": "qualquer"}, "acoes": [{"tipo": "dar_item", "item": "nao_existe"}]}
	var v := Eventos.validar(ruim)
	r.checar((v["erros"] as Array).size() >= 2, "acha área faltando e item que não existe (%s)" % str(v["erros"]))
	_fim(m)


func teste_missao_duas_saidas_recompensa_unica_e_falha() -> void:
	var m := _mundo()
	var j := _jogador(m, Vector3(100, 0, 100))
	_ev({"id": "t_cons", "nome": "Consequência", "quando": {"gatilho": "manual"}, "quem": {"tipo": "qualquer"},
		"acoes": [{"tipo": "variavel", "nome": "consequencia", "op": "+", "valor": 1}]})
	Registro.registrar("missoes", {"id": "t_miss", "titulo": "Trigo ou pão", "resolucoes": [
		{"nome": "Trigo", "objetivos": [{"tipo": "coletar", "item": "trigo", "qtd": 2}], "recompensa": {"ouro": 30}, "evento": "t_cons"},
		{"nome": "Pão", "objetivos": [{"tipo": "coletar", "item": "pao_rustico", "qtd": 1}], "recompensa": {"ouro": 5}}]}, false)
	_ids.append(["missoes", "t_miss"])
	var id1 := Missoes.dar_modelo("t_miss")
	var id2 := Missoes.dar_modelo("t_miss")
	r.checar(id1 != "" and id2 == "", "não duplica a missão")
	Inventario.dar(j.ficha, "trigo", 2)
	Eventos.processar_tudo()
	r.igual(Missoes.estado_de_modelo("t_miss"), "feita", "cumpriu pela saída do trigo")
	r.igual(Inventario.ouro(j.ficha), 30, "recompensa da saída certa")
	r.igual(float(Eventos.variaveis.get("consequencia", 0)), 1.0, "a consequência aconteceu")
	Inventario.dar(j.ficha, "pao_rustico", 1)
	Missoes._process(1.0)
	r.igual(Inventario.ouro(j.ficha), 30, "a outra saída não paga de novo")
	r.igual(Missoes.dar_modelo("t_miss"), "", "nem a missão volta")
	# falha por prazo
	Registro.registrar("missoes", {"id": "t_prazo", "titulo": "Corrida", "objetivos": [{"tipo": "sobreviver", "horas": 999}], "falha": {"prazo_dias": 1}}, false)
	_ids.append(["missoes", "t_prazo"])
	Missoes.dar_modelo("t_prazo")
	Relogio.minutos += Relogio.mpd() * 1.2
	Missoes._t = 0.0
	Missoes._process(1.0)
	r.igual(Missoes.estado_de_modelo("t_prazo"), "falhou", "passou do prazo, falhou")
	_fim(m)
