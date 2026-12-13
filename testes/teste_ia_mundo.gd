extends RefCounted
## Os 15 testes obrigatórios da IA do mundo vivo (IA_MUNDO_VIVO 19). Cada um
## roda as regras de verdade (dia da sociedade, vida do mundo, facções,
## recompensa, população), sem atalho que só mexe em campo.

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
	_reg("regioes", {"id": "t_ia_sol", "nome": "Vale do Sol", "reino": "SOL", "tipo": "povoado", "area": [[0, 0], [128, 0], [128, 256], [0, 256]]})
	_reg("regioes", {"id": "t_ia_fer", "nome": "Porto de Ferro", "reino": "FER", "tipo": "povoado", "area": [[128, 0], [256, 0], [256, 256], [128, 256]]})
	_populacao(m)
	return m


func _populacao(m: Mundo) -> void:
	var pop := Populacao.new()
	pop.mundo = m
	var alvo := Node3D.new()
	m.add_child(alvo)
	alvo.global_position = Vector3(5000, 0, 5000)
	pop.alvo = alvo
	m.populacao = pop
	m.add_child(pop)


func _fim(m: Mundo) -> void:
	for par: Array in _ids:
		Registro.remover(str(par[0]), str(par[1]))
	_ids.clear()
	for o: Array in _ouvintes:
		Barramento.parar(str(o[0]), o[1])
	_ouvintes.clear()
	Sincronia.pares.clear()
	m.free()


func _reg(tipo: String, d: Dictionary) -> void:
	Registro.registrar(tipo, d, false)
	_ids.append([tipo, str(d["id"])])


func _ficha(m: Mundo, id: String, extra: Dictionary, pos := Vector3(60, 6, 60)) -> Dictionary:
	var f := GeradorPessoas.gerar(hash(id), {"idade": 30.0})
	f["id"] = id
	f["nome"] = id.trim_prefix("t_ia_").capitalize()
	f["posicao"] = [pos.x, pos.y, pos.z]
	for k: String in extra:
		f[k] = extra[k]
	m.populacao.registros[id] = f
	return f


func _rng(semente: int) -> RandomNumberGenerator:
	var g := RandomNumberGenerator.new()
	g.seed = semente
	return g


func _cronica_tem(texto: String) -> bool:
	return Cronica.entradas.any(func(e: Dictionary) -> bool: return str(e.get("texto", "")).contains(texto))


func _ouvir(nome: String) -> Array:
	var lista: Array = []
	var c := func(d: Dictionary) -> void: lista.append(d)
	Barramento.ouvir(nome, c)
	_ouvintes.append([nome, c])
	return lista


# 1 ------------------------------------------------------------------------
func teste_01_cidadao_vira_criminoso() -> void:
	var m := _mundo()
	var f := _ficha(m, "t_ia_desesperado", {"ouro": 0, "fome": 10.0, "profissao": "lavrador",
		"personalidade": {"honestidade": 0.05, "ganancia": 0.95, "crueldade": 0.7, "lealdade": 0.1}})
	var honesto := _ficha(m, "t_ia_honesto", {"ouro": 200, "personalidade": {"honestidade": 0.95, "ganancia": 0.05, "crueldade": 0.0, "lealdade": 0.9}})
	for i in 300:
		m.sociedade._bandidos_do_dia()
		if bool(f.get("fora_da_lei", false)):
			break
	r.checar(bool(f.get("fora_da_lei", false)), "quem passa fome e é desonesto virou fora da lei pelo dia da sociedade")
	r.igual(str(f.get("profissao_antes", "")), "lavrador", "e largou a vida de antes")
	r.checar(not bool(honesto.get("fora_da_lei", false)), "o honesto com ouro continua cidadão")
	r.checar(_cronica_tem("virou fora da lei"), "ficou na crônica")
	_fim(m)


# 2 ------------------------------------------------------------------------
func teste_02_criminoso_vira_procurado() -> void:
	var m := _mundo()
	var b1 := _ficha(m, "t_ia_bandido1", {"atributos_base": {"forca": 30.0, "vida_max": 200.0}}, Vector3(40, 6, 40))
	var b2 := _ficha(m, "t_ia_bandido2", {"atributos_base": {"forca": 30.0, "vida_max": 200.0}}, Vector3(42, 6, 40))
	Sociedade.virar_bandido(b1)
	Sociedade.virar_bandido(b2)
	m.sociedade.criar_acampamento(Vector3(40, 6, 40), ["t_ia_bandido1", "t_ia_bandido2"])
	for i in 6:
		_ficha(m, "t_ia_morador%d" % i, {"ouro": 20}, Vector3(70 + i * 3, 6, 60))
	var res := m.sociedade.conflitos_distantes(_rng(4), true)
	r.igual(res.size(), 1, "o bando atacou o povoado longe do jogador")
	var pr: Dictionary = m.sociedade.procurados.get("t_ia_bandido1", m.sociedade.procurados.get("t_ia_bandido2", {}))
	r.checar(not pr.is_empty() and str(pr["situacao"]) == "procurado", "quem sobreviveu viu: os bandidos viraram procurados")
	r.igual(str(pr.get("reino", "")), "SOL", "procurados no reino de onde atacaram")
	r.checar(int(pr.get("recompensa", 0)) > 0, "com recompensa")
	_fim(m)


# 3 ------------------------------------------------------------------------
func teste_03_npc_aceita_recompensa() -> void:
	var m := _mundo()
	var bandido := _ficha(m, "t_ia_procurado", {"atributos_base": {"forca": 4.0, "vida_max": 60.0}}, Vector3(50, 6, 50))
	Sociedade.virar_bandido(bandido)
	m.sociedade.crime_registro(bandido, "roubo", Vector3(50, 6, 50))
	var cac := _ficha(m, "t_ia_cacador", {"profissao": "aventureiro", "cacador": true, "ouro": 0, "nivel": 5,
		"atributos_base": {"forca": 40.0, "vida_max": 300.0, "agilidade": 30.0}, "personalidade": {"coragem": 0.9, "ganancia": 0.8, "crueldade": 0.0}}, Vector3(90, 6, 60))
	var pagas := _ouvir("recompensa_paga")
	var ganhou := false
	for i in 20:
		var res := m.sociedade.cacadas_distantes(_rng(10 + i), true)
		if not res.is_empty() and bool(res[0]["venceu"]):
			ganhou = true
			break
	r.checar(ganhou, "o caçador foi atrás e venceu")
	var pr: Dictionary = m.sociedade.procurados["t_ia_procurado"]
	r.checar(bool(pr["pago"]) and str(pr["situacao"]) == "capturado", "capturou (sem crueldade, não matou)")
	r.igual(Inventario.ouro(cac), int(pr["recompensa"]), "recebeu a recompensa")
	r.igual(pagas.size(), 1, "uma vez só")
	r.igual(m.sociedade.cacadas_distantes(_rng(99), true).size(), 0, "ninguém caça de novo quem já foi pago")
	# perto do jogador: o caçador com corpo vai atrás do procurado que vale a pena
	var p1 := Pessoa.new(GeradorPessoas.gerar(31, {"idade": 30.0}))
	p1.mundo = m
	m.entidades.add_child(p1)
	p1.global_position = Vector3(60, 6.2, 60)
	m.sociedade.crime(p1, "roubo", p1.global_position, null)
	var testemunha := Pessoa.new(GeradorPessoas.gerar(32, {"idade": 30.0}))
	testemunha.mundo = m
	m.entidades.add_child(testemunha)
	testemunha.global_position = Vector3(64, 6.2, 60)
	m.sociedade._crimes_recentes.clear()
	m.sociedade.crime(p1, "roubo", p1.global_position, null)
	var p2 := Pessoa.new(cac.duplicate(true))
	p2.ficha["id"] = "t_ia_cacador_perto"
	p2.mundo = m
	m.entidades.add_child(p2)
	p2.global_position = Vector3(70, 6.2, 60)
	r.checar(Relacoes.hostil(p2, p1), "perto, o caçador parte para cima do procurado")
	_fim(m)


# 4 ------------------------------------------------------------------------
func teste_04_criminoso_forma_grupo() -> void:
	var m := _mundo()
	var ids := ["t_ia_solto1", "t_ia_solto2", "t_ia_solto3"]
	for i in ids.size():
		var f := _ficha(m, ids[i], {"personalidade": {"crueldade": 0.9 - i * 0.2, "ambicao": 0.9, "honestidade": 0.1}}, Vector3(30 + i * 20, 6, 80))
		Sociedade.virar_bandido(f)
	var antes := m.sociedade.acampamentos.size()
	m.sociedade.juntar_soltos()
	r.igual(m.sociedade.acampamentos.size(), antes + 1, "os fora da lei soltos montaram um acampamento")
	var g := str(m.populacao.registros["t_ia_solto1"].get("grupo", ""))
	r.checar(g != "" and ids.all(func(id: String) -> bool: return str(m.populacao.registros[id].get("grupo", "")) == g), "os três no mesmo bando")
	m.sociedade._faccoes_dos_npcs(m.sociedade.fichas_todas())
	var fac := str(m.populacao.registros["t_ia_solto1"].get("faccao", ""))
	r.checar(fac != "" and m.sociedade.faccoes.has(fac), "bando de três vira facção")
	r.igual(str(m.sociedade.faccoes.get(fac, {}).get("lider", "")), "t_ia_solto1", "o mais cruel e ambicioso lidera")
	_fim(m)


# 5 ------------------------------------------------------------------------
func teste_05_npc_descobre_funcao() -> void:
	var m := _mundo()
	# 1.5: quem medita junta as peças que sabe (o monge estudou as da Vida)
	var f := _ficha(m, "t_ia_monge", {"profissao": "sacerdote", "esfera": "vida", "magias": [], "atributos_base": {"percepcao": 40.0},
		"personalidade": {"curiosidade": 1.0}, "pecas_conhecidas": Conhecimento.pecas_da_esfera("vida")})
	var desc := _ouvir("descobriu_magia")
	var rng := _rng(5)
	for i in 120:
		VidaMundo.dia(m.sociedade, m.populacao.registros, rng)
		if not (f["magias"] as Array).is_empty():
			break
	r.checar(not (f["magias"] as Array).is_empty(), "meditando, descobriu uma função")
	r.igual(str(Registro.obter("magias", str(f["magias"][0])).get("esfera", "")), "vida", "da própria esfera")
	r.checar(not desc.is_empty(), "o mundo ficou sabendo (evento)")
	_fim(m)


# 6 ------------------------------------------------------------------------
func teste_06_dois_npcs_afinidade_e_sincronia() -> void:
	var m := _mundo()
	var soc := {"sociabilidade": 0.9, "crueldade": 0.1}
	var a := _ficha(m, "t_ia_amigo_a", {"esfera": "energia", "personalidade": soc.duplicate()}, Vector3(60, 6, 60))
	var b := _ficha(m, "t_ia_amigo_b", {"esfera": "energia", "personalidade": soc.duplicate()}, Vector3(62, 6, 61))
	var rng := _rng(6)
	for i in 120:
		VidaMundo.dia(m.sociedade, m.populacao.registros, rng)
		if Relacoes.afinidade_f(a, "t_ia_amigo_b") >= 60.0 and Relacoes.afinidade_f(b, "t_ia_amigo_a") >= 60.0:
			break
	r.checar(Relacoes.afinidade_f(a, "t_ia_amigo_b") >= 60.0 and Relacoes.afinidade_f(b, "t_ia_amigo_a") >= 60.0, "vizinhos criaram afinidade com o tempo")
	r.igual(str(a["relacoes"]["t_ia_amigo_b"].get("tipo", "")), "amigo", "viraram amigos")
	r.checar(_cronica_tem("podem sincronizar"), "a crônica conta")
	# o jogador chega: ganham corpo e sincronizam na luta
	m.populacao.alvo.global_position = Vector3(60, 6, 60)
	m.populacao.encher_agora()
	var pa := m.populacao.pessoa("t_ia_amigo_a")
	var pb := m.populacao.pessoa("t_ia_amigo_b")
	r.checar(pa != null and pb != null, "os dois ganharam corpo")
	if pa and pb:
		pa.global_position = Vector3(60, m.altura(60, 60) + 0.1, 60)
		pb.global_position = Vector3(62, m.altura(62, 61) + 0.1, 61)
		r.igual(Sincronia.pode(pa, pb), "", "podem sincronizar (mesma esfera e afinidade)")
		var forca0 := pa.atributos.valor("forca")
		var s := Sincronia.iniciar(pa, pb)
		r.checar(s != null and pa.atributos.valor("forca") > forca0 * 1.2, "sincronizaram e ficaram mais fortes")
		if s:
			s.encerrar()
	_fim(m)


# 7 ------------------------------------------------------------------------
func teste_07_pessoa_abandona_profissao() -> void:
	var m := _mundo()
	var f := _ficha(m, "t_ia_medroso", {"profissao": "soldado", "personalidade": {"coragem": 0.1, "agressividade": 0.1, "sociabilidade": 0.8, "ganancia": 0.2}})
	var rng := _rng(7)
	var largou := false
	for i in 400:
		VidaMundo.dia(m.sociedade, m.populacao.registros, rng)
		if str(f["profissao"]) == "sem_oficio":
			largou = true
			break
	r.checar(largou, "o soldado medroso largou o ofício")
	r.checar(_cronica_tem("largou o ofício de soldado"), "ficou na crônica")
	Relogio.minutos += 1440.0 * 9.0
	for i2 in 200:
		VidaMundo.dia(m.sociedade, m.populacao.registros, rng)
		if str(f["profissao"]) != "sem_oficio":
			break
	r.checar(str(f["profissao"]) != "sem_oficio" and str(f["profissao"]) != "soldado", "depois arrumou outro trabalho (%s)" % f["profissao"])
	Relogio.minutos -= 1440.0 * 9.0
	_fim(m)


# 8 ------------------------------------------------------------------------
func teste_08_faccao_recruta() -> void:
	var m := _mundo()
	var lider := _ficha(m, "t_ia_lider", {"renome": 700.0}, Vector3(60, 6, 60))
	var fa := Faccoes.fundar(lider, "Companhia de teste", "Companhia")
	m.sociedade.faccoes[fa["id"]] = fa
	fa["salario"] = 15
	fa["tesouro"] = 500
	for i in 4:
		var c := _ficha(m, "t_ia_recruta%d" % i, {"personalidade": {"ambicao": 0.8, "lealdade": 0.7, "prudencia": 0.2}}, Vector3(70 + i * 4, 6, 60))
		Relacoes.mudar_afinidade_f(c, "t_ia_lider", 40.0)
	var entrou := _ouvir("entrou_faccao")
	var novos: Array = []
	for d in 6:
		Relogio.minutos += 1440.0
		novos.append_array(m.sociedade.recrutamento(m.sociedade.fichas_todas(), _rng(80 + d)))
	Relogio.minutos -= 1440.0 * 6.0
	r.checar(novos.size() >= 2, "a facção chamou gente nova em dias diferentes (%d)" % novos.size())
	r.checar((fa["membros"] as Dictionary).size() >= 3, "tem membros além do líder")
	r.igual(entrou.size(), novos.size(), "cada entrada vira evento")
	r.checar(novos.all(func(id: String) -> bool: return str(m.populacao.registros[id].get("faccao", "")) == str(fa["id"])), "a ficha de cada um mostra a facção")
	_fim(m)


# 9 ------------------------------------------------------------------------
func teste_09_guerreiro_conquista_titulo() -> void:
	var m := _mundo()
	var g := Pessoa.new(GeradorPessoas.gerar(41, {"idade": 30.0}))
	g.ficha["id"] = "t_ia_guerreiro"
	g.ficha["nivel"] = 5
	g.mundo = m
	m.entidades.add_child(g)
	var titulos := _ouvir("titulo")
	for i in 10:
		var v := Pessoa.new(GeradorPessoas.gerar(50 + i, {"idade": 30.0}))
		v.ficha["id"] = "t_ia_rival%d" % i
		v.ficha["nivel"] = 5
		v.ficha["hostis"] = ["t_ia_guerreiro"]
		v.mundo = m
		m.entidades.add_child(v)
		Barramento.emitir("morte", {"alvo": "t_ia_rival%d" % i, "origem": "t_ia_guerreiro", "nivel": 5})
	r.checar((g.ficha.get("titulos", []) as Array).has("inviolavel"), "dez duelos sem derrota: virou Inviolável")
	r.checar(titulos.any(func(d: Dictionary) -> bool: return str(d.get("alvo", "")) == "t_ia_guerreiro"), "o título vira evento")
	r.checar(float(g.ficha.get("renome", 0.0)) > 100.0, "e ganhou renome")
	# longe do jogador também conta: um guarda que vence bandidos
	var guarda := _ficha(m, "t_ia_guarda_longe", {"profissao": "guarda", "nivel": 3})
	for i2 in 10:
		Sociedade._vitoria_longe(guarda, {"nivel": 3})
	r.checar((guarda.get("titulos", []) as Array).has("inviolavel"), "longe, as vitórias também dão título")
	_fim(m)


# 10 -----------------------------------------------------------------------
func teste_10_habitantes_fogem_de_regiao_destruida() -> void:
	var m := _mundo()
	var moradores: Array = []
	for i in 6:
		moradores.append(_ficha(m, "t_ia_fugitivo%d" % i, {"personalidade": {"lealdade": 0.5}}, Vector3(40 + i * 4, 6, 40)))
	for k in 3:
		Barramento.emitir("construcao_desabou", {"posicao": Vector3(40 + k * 5, 6, 40)})
	r.checar(m.sociedade.regioes_destruidas.has("t_ia_sol"), "três desabamentos: a região foi destruída")
	var rng := _rng(10)
	for d in 20:
		VidaMundo.dia(m.sociedade, m.populacao.registros, rng)
	var foram := moradores.filter(func(f: Dictionary) -> bool: return str(m.regiao_em(Eventos._vec(f["posicao"])).get("id", "")) == "t_ia_fer")
	r.checar(foram.size() >= 5, "quase todos fugiram para outro povoado (%d de 6)" % foram.size())
	r.checar(_cronica_tem("deixou Vale do Sol"), "a crônica conta a fuga")
	_fim(m)


# 11 -----------------------------------------------------------------------
func teste_11_npc_vira_mestre() -> void:
	var m := _mundo()
	var f := _ficha(m, "t_ia_sabio", {"esfera": "energia", "magias": [], "renome": 320.0, "atributos_base": {"percepcao": 45.0},
		"personalidade": {"curiosidade": 1.0}})
	var rng := _rng(11)
	var mestres := _ouvir("virou_mestre")
	for i in 1500:
		VidaMundo.dia(m.sociedade, m.populacao.registros, rng)
		if bool(f.get("mestre", false)):
			break
	r.checar(bool(f.get("mestre", false)), "com cinco funções da esfera e renome, virou mestre (%d funções)" % (f["magias"] as Array).size())
	r.igual(mestres.size(), 1, "uma vez só")
	r.checar(_cronica_tem("tornou-se mestre da esfera"), "a crônica conta")
	_fim(m)


# 12 -----------------------------------------------------------------------
func teste_12_pessoa_muda_de_reino() -> void:
	var m := _mundo()
	m.sociedade.reinos["SOL"]["animo"] = 0.05
	var f := _ficha(m, "t_ia_emigrante", {"reino": "SOL", "personalidade": {"lealdade": 0.0}}, Vector3(60, 6, 60))
	var rng := _rng(12)
	for i in 600:
		VidaMundo.dia(m.sociedade, m.populacao.registros, rng)
		if str(f.get("reino", "")) != "SOL":
			break
	r.igual(str(f.get("reino", "")), "FER", "o reino infeliz perdeu a pessoa para outro reino")
	r.igual(str(f.get("reino_antes", "")), "SOL", "lembra de onde veio")
	r.igual(str(m.regiao_em(Eventos._vec(f["posicao"])).get("id", "")), "t_ia_fer", "e mora lá agora")
	_fim(m)


# 13 -----------------------------------------------------------------------
func teste_13_morte_de_figura_importante() -> void:
	var m := _mundo()
	var chefe := _ficha(m, "t_ia_chefe", {"reino": "SOL", "renome": 500.0})
	var fa := Faccoes.fundar(chefe, "Ordem de teste", "Ordem")
	m.sociedade.faccoes[fa["id"]] = fa
	var braco := _ficha(m, "t_ia_braco_direito", {"reino": "SOL", "renome": 200.0, "personalidade": {"ambicao": 0.9}})
	var soldado := _ficha(m, "t_ia_soldado_ordem", {"reino": "SOL", "renome": 10.0, "personalidade": {"ambicao": 0.1}})
	for mm: Dictionary in [braco, soldado]:
		fa["membros"][mm["id"]] = "Membro"
		fa["lealdade"][mm["id"]] = 0.8
		mm["faccao"] = fa["id"]
	Relacoes.mudar_afinidade_f(braco, "t_ia_chefe", 80.0)
	_ficha(m, "t_ia_assassino", {"reino": "FER"}, Vector3(150, 6, 60))
	var animo0 := float(m.sociedade.reinos["SOL"]["animo"])
	var rel0 := m.sociedade.relacao("SOL", "FER")
	var eventos := _ouvir("morte_importante")
	chefe["estado"] = "morto"
	Barramento.emitir("morte", {"alvo": "t_ia_chefe", "origem": "t_ia_assassino", "nome": "Chefe", "longe": true})
	r.igual(str(fa["lider"]), "t_ia_braco_direito", "sucessão: o braço direito assumiu")
	r.checar(float(fa["lealdade"]["t_ia_soldado_ordem"]) < 0.8, "a troca abalou a lealdade")
	r.checar(float(m.sociedade.reinos["SOL"]["animo"]) < animo0, "o reino sentiu")
	r.checar(m.sociedade.relacao("SOL", "FER") < rel0, "o assassino era de outro reino: a tensão subiu")
	r.checar((braco.get("hostis", []) as Array).has("t_ia_assassino"), "quem gostava dele jurou vingança")
	r.igual(eventos.size(), 1, "vira evento para o editor")
	r.checar(_cronica_tem("assumiu Ordem de teste"), "a crônica conta a sucessão")
	_fim(m)


# 14 -----------------------------------------------------------------------
func teste_14_sair_e_voltar_da_regiao() -> void:
	var m := _mundo()
	var f := _ficha(m, "t_ia_vizinho", {"profissao": "sem_oficio", "ouro": 7, "personalidade": {"coragem": 0.9, "agressividade": 0.8, "ganancia": 0.1}}, Vector3(60, 6, 60))
	m.populacao.alvo.global_position = Vector3(60, 6, 60)
	m.populacao.encher_agora()
	var p := m.populacao.pessoa("t_ia_vizinho")
	r.checar(p != null, "perto do jogador ganhou corpo")
	p.ficha["ouro"] = 42
	Relacoes.mudar_afinidade_f(p.ficha, "jogador", 25.0)
	# o jogador vai embora
	m.populacao.alvo.global_position = Vector3(5000, 0, 5000)
	m.populacao._t = 0.0
	m.populacao.encher_agora()
	r.checar(m.populacao.pessoa("t_ia_vizinho") == null, "longe, virou registro")
	var reg: Dictionary = m.populacao.registros["t_ia_vizinho"]
	r.igual(Inventario.ouro(reg), 42, "o registro guardou o que mudou perto")
	# o mundo anda longe dele
	var rng := _rng(14)
	for i in 200:
		VidaMundo.dia(m.sociedade, m.populacao.registros, rng)
		if str(m.populacao.registros["t_ia_vizinho"]["profissao"]) != "sem_oficio":
			break
	var prof := str(m.populacao.registros["t_ia_vizinho"]["profissao"])
	r.checar(prof != "sem_oficio", "longe, a vida continuou (%s)" % prof)
	# volta
	m.populacao.alvo.global_position = Vector3(60, 6, 60)
	m.populacao._t = 0.0
	m.populacao.encher_agora()
	var p2 := m.populacao.pessoa("t_ia_vizinho")
	r.checar(p2 != null, "voltou a ter corpo")
	if p2:
		r.igual(str(p2.ficha["profissao"]), prof, "com o ofício novo")
		r.igual(Inventario.ouro(p2.ficha), 42, "e o mesmo ouro")
		r.perto(Relacoes.afinidade_f(p2.ficha, "jogador"), 25.0, 0.01, "e lembra do jogador")
	r.igual(f.get("id"), "t_ia_vizinho", "a mesma pessoa")
	_fim(m)


# 15 -----------------------------------------------------------------------
func teste_15_salvar_e_carregar_tudo() -> void:
	var guardado := Projeto.estado.duplicate(true)
	var m := _mundo()
	_reg("habitantes", {"id": "t_ia_h1", "ficha": {"nome": "Tavo", "esfera": "energia"}, "pos": [60, 6, 60]})
	_reg("habitantes", {"id": "t_ia_h2", "ficha": {"nome": "Lina", "esfera": "energia"}, "pos": [62, 6, 60]})
	m.populacao.free()
	_populacao(m)
	var h1: Dictionary = m.populacao.registros["t_ia_h1"]
	var h2: Dictionary = m.populacao.registros["t_ia_h2"]
	h1["mestre"] = true
	h1["magias"] = ["bola_de_fogo"]
	h1["reino"] = "FER"
	h1["reino_antes"] = "SOL"
	h1["cacador"] = true
	h1["feitos"] = {"duelos_sem_derrota": 4}
	h1["titulos"] = ["fundador"]
	h1["profissao"] = "aventureiro"
	Relacoes.mudar_afinidade_f(h1, "t_ia_h2", 70.0)
	Sociedade.virar_bandido(h2)
	m.sociedade.crime_registro(h2, "roubo", Vector3(60, 6, 60))
	m.sociedade.criar_acampamento(Vector3(80, 6, 80), ["t_ia_h2"])
	var fa := Faccoes.fundar(h1, "Liga salva", "Companhia")
	m.sociedade.faccoes[fa["id"]] = fa
	m.sociedade.regioes_destruidas["t_ia_fer"] = 3
	m.sociedade.reinos["SOL"]["animo"] = 0.33
	_ficha(m, "t_ia_avulso", {"profissao": "lavrador", "espirito_de": "c07_chamado_das_eras"})
	var pg_id := m.poder_global.executar(Registro.obter("magias", "c05_primavera_absoluta"), Vector3(128, 6, 128), "")
	m.poder_global._process(0.1)
	# salva como o jogo salva (JSON)
	var copia := func(v: Variant) -> Variant: return JSON.parse_string(JSON.stringify(v))
	Projeto.estado["sociedade"] = copia.call(m.sociedade.estado())
	Projeto.estado[Mundo.chave("habitantes")] = copia.call(m.populacao.estado())
	Projeto.estado["poder_global"] = copia.call(m.poder_global.estado())
	var feitos_pg := (m.poder_global.ativos[pg_id]["feitos"] as Dictionary).size()
	for a: Dictionary in m.sociedade.acampamentos:
		Registro.remover("construcoes", str(a["id"]))
	m.free()
	# carrega num mundo novo
	var m2 := Mundo.new()
	_arvore().root.add_child(m2)
	m2.montar(256, 5, {"colinas": 0.0, "montanhas": 0.0, "detalhe": 0.0, "base": 6.0, "costa": 0.95})
	_populacao(m2)
	var g1: Dictionary = m2.populacao.registros.get("t_ia_h1", {})
	var g2: Dictionary = m2.populacao.registros.get("t_ia_h2", {})
	r.checar(bool(g1.get("mestre", false)) and bool(g1.get("cacador", false)), "mestre e caçador continuam")
	r.igual(str(g1.get("reino", "")), "FER", "o reino novo ficou")
	r.igual(str(g1.get("reino_antes", "")), "SOL", "e o de antes")
	r.igual(int((g1.get("feitos", {}) as Dictionary).get("duelos_sem_derrota", 0)), 4, "os feitos")
	r.checar((g1.get("titulos", []) as Array).has("fundador"), "os títulos")
	r.perto(Relacoes.afinidade_f(g1, "t_ia_h2"), 70.0, 0.01, "a afinidade")
	r.checar(bool(g2.get("fora_da_lei", false)) and str(g2.get("grupo", "")) != "", "o fora da lei e o bando dele")
	r.checar(not m2.sociedade.procurado_id("t_ia_h2").is_empty(), "o procurado")
	r.checar(m2.sociedade.faccoes.has(fa["id"]) and str(m2.sociedade.faccoes[fa["id"]]["lider"]) == "t_ia_h1", "a facção e o líder")
	r.checar(m2.sociedade.regioes_destruidas.has("t_ia_fer"), "a região destruída")
	r.perto(float(m2.sociedade.reinos["SOL"]["animo"]), 0.33, 0.001, "o ânimo do reino")
	r.checar(m2.sociedade.acampamentos.size() >= 1, "o acampamento")
	r.checar(m2.populacao.registros.has("t_ia_avulso") and str(m2.populacao.registros["t_ia_avulso"].get("espirito_de", "")) != "", "quem nasceu de poder ou evento também volta")
	r.checar(m2.poder_global.ativos.has(pg_id) and (m2.poder_global.ativos[pg_id]["feitos"] as Dictionary).size() == feitos_pg, "o poder global no meio continua de onde parou")
	for a2: Dictionary in m2.sociedade.acampamentos:
		Registro.remover("construcoes", str(a2["id"]))
	Projeto.estado = guardado
	_fim(m2)
