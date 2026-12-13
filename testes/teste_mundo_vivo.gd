extends RefCounted
## Etapa 9 (mundo vivo): caminhos de vida, descoberta, mestre, migração,
## vingança, boatos, guerra e conquista, invasão em ondas e diretor.

var r: Object
var _ids: Array = []


func _arvore() -> SceneTree:
	return Engine.get_main_loop() as SceneTree


func _mundo() -> Mundo:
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
	Eventos.limpar()
	Eventos.ligado = true
	return m


func _fim(m: Mundo) -> void:
	for par: Array in _ids:
		Registro.remover(str(par[0]), str(par[1]))
	_ids.clear()
	Eventos.ligado = false
	Eventos.limpar()
	Missoes.jogador = null
	m.free()


func _reg(tipo: String, d: Dictionary) -> void:
	Registro.registrar(tipo, d, false)
	_ids.append([tipo, str(d["id"])])


func _ficha(m: Mundo, id: String, extra: Dictionary, pos := Vector3(100, 6, 100)) -> Dictionary:
	var f := GeradorPessoas.gerar(hash(id), {"idade": 30.0})
	f["id"] = id
	f["posicao"] = [pos.x, pos.y, pos.z]
	for k: String in extra:
		f[k] = extra[k]
	m.populacao.registros[id] = f
	return f


func teste_procura_trabalho_e_vira_soldado() -> void:
	var m := _mundo()
	var f := _ficha(m, "t_desemp", {"profissao": "sem_oficio", "personalidade": {"coragem": 0.9, "agressividade": 0.8, "ganancia": 0.1}})
	var rng := RandomNumberGenerator.new()
	rng.seed = 1
	for i in 200:
		VidaMundo.dia(m.sociedade, m.populacao.registros, rng)
		if str(f["profissao"]) != "sem_oficio":
			break
	r.igual(str(f["profissao"]), "soldado", "o corajoso e agressivo arrumou trabalho de soldado")
	r.checar(Cronica.entradas.any(func(e: Dictionary) -> bool: return str(e.get("texto", "")).contains("virou soldado")), "ficou na crônica")
	_fim(m)


func teste_meditando_descobre_da_propria_esfera_e_vira_mestre() -> void:
	var m := _mundo()
	var f := _ficha(m, "t_monge", {"profissao": "sacerdote", "esfera": "energia", "magias": [], "atributos_base": {"percepcao": 40.0},
		"personalidade": {"curiosidade": 1.0}, "pecas_conhecidas": Conhecimento.pecas_da_esfera("energia")})
	var rng := RandomNumberGenerator.new()
	rng.seed = 2
	for i in 400:
		VidaMundo._meditar(f, f["personalidade"], rng)
	var magias: Array = f["magias"]
	r.checar(magias.size() >= 3, "descobriu funções com o tempo (%d)" % magias.size())
	# sem as peças, não junta nada (1.5)
	var g := {"id": "t_monge_2", "esfera": "energia", "magias": [], "pecas_conhecidas": [], "profissao": "sacerdote", "atributos_base": {"percepcao": 40.0}}
	for i2 in 400:
		VidaMundo._meditar(g, {"curiosidade": 1.0}, rng)
	r.igual((g["magias"] as Array).size(), 0, "sem saber as peças, não descobre")
	r.checar(magias.all(func(id: String) -> bool: return str(Registro.obter("magias", id).get("esfera", "")) == "energia"), "só da própria esfera")
	f["renome"] = 400.0
	while (f["magias"] as Array).size() < 5:
		(f["magias"] as Array).append(str(Registro.todos("magias").filter(func(d: Dictionary) -> bool: return str(d.get("esfera", "")) == "energia" and not (f["magias"] as Array).has(str(d["id"])))[0]["id"]))
	r.igual(VidaMundo._mestre(f), "mestre", "com cinco funções e renome, virou mestre")
	r.igual(VidaMundo._mestre(f), "", "uma vez só")
	_fim(m)


func teste_lugar_destruido_faz_gente_mudar() -> void:
	var m := _mundo()
	_reg("regioes", {"id": "t_vila_a", "nome": "Vila A", "tipo": "povoado", "area": [[50, 50], [150, 50], [150, 150], [50, 150]]})
	_reg("regioes", {"id": "t_vila_b", "nome": "Vila B", "tipo": "povoado", "area": [[160, 160], [250, 160], [250, 250], [160, 250]]})
	var f := _ficha(m, "t_morador", {"profissao": "lavrador"})
	m.sociedade.regioes_destruidas["t_vila_a"] = Relogio.dia()
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	for i in 60:
		VidaMundo._migrar(m.sociedade, f, f.get("personalidade", {}), rng)
		if Vector2(float(f["posicao"][0]), float(f["posicao"][2])).distance_to(Vector2(205, 205)) < 30.0:
			break
	var p: Array = f["posicao"]
	r.checar(Vector2(float(p[0]), float(p[2])).distance_to(Vector2(205, 205)) < 30.0, "foi morar na Vila B")
	r.checar(Cronica.entradas.any(func(e: Dictionary) -> bool: return str(e.get("texto", "")).contains("deixou Vila A")), "a crônica conta")
	_fim(m)


func teste_vinganca_de_quem_era_querido() -> void:
	var m := _mundo()
	var vitima := _ficha(m, "t_vitima", {})
	var irmao := _ficha(m, "t_irmao", {})
	Relacoes.ligar(irmao, "t_vitima", "familia")
	_ficha(m, "t_assassino", {})
	Barramento.emitir("morte", {"alvo": "t_vitima", "origem": "t_assassino", "nome": vitima["nome"], "posicao": Vector3(100, 6, 100)})
	r.checar((irmao.get("hostis", []) as Array).has("t_assassino"), "o irmão jurou vingança")
	r.checar(Memoria.sabe(irmao, "vinganca").size() == 1, "e lembra disso")
	_fim(m)


func teste_boato_chega_e_vira_conversa() -> void:
	var m := _mundo()
	var f := _ficha(m, "t_ouvinte", {})
	Cronica.registrar("descoberta", "Alguém de longe descobriu uma função.", ["t_outro"], "Lugar X", "regiao", {"posicao": Vector3(120, 6, 120)})
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	for i in 20:
		VidaMundo._boatos(m.sociedade, m.populacao.registros, rng)
	var sabe := (f.get("memoria", []) as Array).filter(func(x: Dictionary) -> bool: return str(x.get("texto", "")).contains("descobriu"))
	r.checar(not sabe.is_empty() and not bool(sabe[0].get("viu", true)), "ouviu como boato")
	var fala := Falas.noticia(f, rng)
	r.checar(fala.contains("boato") or fala.contains("Ouvi dizer"), "e conta como boato: %s" % fala)
	_fim(m)


func teste_guerra_conquista_e_paz() -> void:
	var m := _mundo()
	_reg("regioes", {"id": "t_terra_fer", "nome": "Terra de Ferramar", "tipo": "povoado", "reino": "FER", "area": [[0, 0], [100, 0], [100, 100], [0, 100]]})
	var s := m.sociedade
	s.incidente("SOL", "FER", 70.0)
	s.incidente("FER", "SOL", 70.0)
	s._tensoes_e_guerras()
	r.checar(s.em_guerra("SOL", "FER"), "relação ruim virou guerra")
	s.reinos["FER"]["exercito"] = 20.0
	s.reinos["SOL"]["exercito"] = 300.0
	s._tensoes_e_guerras()
	r.igual(s.reino_em(Vector3(50, 6, 50)), "SOL", "o mais forte conquistou a região")
	r.checar(not s.em_guerra("SOL", "FER"), "e veio a paz")
	r.checar(Cronica.entradas.any(func(e: Dictionary) -> bool: return str(e.get("tipo", "")) == "conquista"), "conquista na crônica")
	var est := s.estado()
	r.checar((est["regioes_reino"] as Dictionary).has("t_terra_fer"), "a conquista vai para o save")
	_fim(m)


func teste_invasao_em_ondas_sem_duplicar() -> void:
	var m := _mundo()
	var f := GeradorPessoas.gerar(77, {"idade": 25.0})
	f["jogador"] = true
	var j := Pessoa.new(f)
	j.mundo = m
	j.eh_jogador = true
	m.entidades.add_child(j)
	j.global_position = Vector3(128, 6.5, 128)
	Missoes.jogador = j
	_reg("eventos", {"id": "t_vitoria", "nome": "Vitória", "ativo": true, "quando": {"gatilho": "manual"}, "quem": {"tipo": "qualquer"},
		"acoes": [{"tipo": "variavel", "nome": "defendeu", "op": "=", "valor": 1}]})
	_reg("eventos", {"id": "t_invasao", "nome": "Invasão", "ativo": true, "quando": {"gatilho": "manual"}, "quem": {"tipo": "qualquer"},
		"acoes": [{"tipo": "ondas", "ondas": 2, "por_onda": 2, "quem_vem": "pessoas", "profissao": "soldado", "centro": [128, 6, 128], "raio": 15, "intervalo": 1,
			"evento_vitoria": "t_vitoria"}]})
	Eventos.disparar("t_invasao", {"sujeito": "x"})
	r.igual(Eventos.invasoes.size(), 1, "a invasão começou")
	Eventos._invasoes()
	var inv: Dictionary = Eventos.invasoes.values()[0]
	r.igual((inv["nascidos"] as Array).size(), 2, "primeira onda com 2")
	r.checar((m.populacao.registros[inv["nascidos"][0]]["hostis"] as Array).has("jogador"), "contra o jogador e quem defende")
	var salvo := Eventos.estado()
	# recarregar no meio não duplica
	Eventos.invasoes = (salvo["invasoes"] as Dictionary).duplicate(true)
	Eventos._invasoes()
	r.igual((Eventos.invasoes.values()[0]["nascidos"] as Array).size(), 2, "recarregar no meio não cria de novo")
	for id: String in Eventos.invasoes.values()[0]["nascidos"]:
		m.populacao.registros[id]["estado"] = "morto"
	Relogio.minutos += 2.0
	Eventos._invasoes()
	r.igual(int(Eventos.invasoes.values()[0]["onda"]), 2, "veio a segunda onda")
	for id2: String in Eventos.invasoes.values()[0]["nascidos"]:
		m.populacao.registros[id2]["estado"] = "morto"
	Eventos._invasoes()
	Eventos.processar_tudo()
	r.igual(Eventos.invasoes.size(), 0, "acabou")
	r.igual(float(Eventos.variaveis.get("defendeu", 0)), 1.0, "vitória dispara o evento dela")
	_fim(m)


func teste_diretor_escolhe_encontro_com_intervalo() -> void:
	var m := _mundo()
	var f := GeradorPessoas.gerar(78, {"idade": 25.0})
	f["jogador"] = true
	var j := Pessoa.new(f)
	j.mundo = m
	j.eh_jogador = true
	m.entidades.add_child(j)
	j.global_position = Vector3(128, 6.5, 128)
	Missoes.jogador = j
	_reg("eventos", {"id": "t_encontro_ev", "nome": "Viajante", "ativo": true, "quando": {"gatilho": "manual"}, "quem": {"tipo": "qualquer"},
		"acoes": [{"tipo": "variavel", "nome": "encontros", "op": "+", "valor": 1}], "depois": {"escopo": "sempre"}})
	_reg("encontros", {"id": "t_enc", "nome": "Viajante", "ativo": true, "evento": "t_encontro_ev", "onde": {"tipo": "qualquer"}, "hora": [0, 24], "estacao": -1,
		"clima": "", "peso": 1.0, "chance": 1.0, "intervalo_h": 6.0, "max_por_dia": 3})
	# os encontros de base ficam de fora neste teste
	var base: Array = []
	for e: Dictionary in Registro.todos("encontros"):
		if str(e["id"]) != "t_enc" and bool(e.get("ativo", true)):
			e["ativo"] = false
			base.append(e)
	r.igual(Eventos.diretor(), "t_enc", "o diretor escolheu o encontro")
	Eventos.processar_tudo()
	r.igual(float(Eventos.variaveis.get("encontros", 0)), 1.0, "e o evento rodou")
	r.igual(Eventos.diretor(), "", "logo depois, o intervalo segura")
	Relogio.minutos += 7.0 * 60.0
	r.igual(Eventos.diretor(), "t_enc", "passado o intervalo, pode de novo")
	for e2: Dictionary in base:
		e2["ativo"] = true
	_fim(m)
