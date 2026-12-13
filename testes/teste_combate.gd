extends Node
## Combate (PLANO_100, parte 8): pedir rendição e render-se (jogador e NPC),
## o que acontece depois (prender, bandido leva o ouro, poupar), reforço,
## aparo perfeito e contra-ataque, luta montada e os gatilhos de evento.

var r: Object


func _mundo() -> Mundo:
	var m := Mundo.new()
	(Engine.get_main_loop() as SceneTree).root.add_child(m)
	m.montar(256, 5, {"colinas": 0.0, "montanhas": 0.0, "detalhe": 0.0, "base": 6.0, "costa": 0.95})
	Registro.registrar("regioes", {"id": "t_reino_luta", "nome": "Terra de teste", "reino": "SOL", "area": [[0, 0], [256, 0], [256, 256], [0, 256]]}, false)
	return m


func _fim(m: Mundo) -> void:
	Registro.remover("regioes", "t_reino_luta")
	Eventos.ligado = false
	Eventos.limpar()
	m.free()


func _pessoa(m: Mundo, id: String, pos: Vector3, extra := {}, ia := true, jogador := false) -> Pessoa:
	var f := GeradorPessoas.gerar(hash(id), {"idade": 30.0})
	f["id"] = "jogador" if jogador else id
	for k: String in extra:
		f[k] = extra[k]
	var p := Pessoa.new(f)
	p.mundo = m
	p.eh_jogador = jogador
	m.entidades.add_child(p)
	pos.y = m.altura(pos.x, pos.z) + 0.1
	p.global_position = pos
	if ia and not jogador:
		var c := ControleIA.new(p)
		p.add_child(c)
		var mt := Mente.new(p)
		p.add_child(mt)
		c.mente = mt
	m.terreno.ancoras.append(p)
	return p


func _esperar(seg: float) -> void:
	var t := 0.0
	while t < seg:
		await get_tree().physics_frame
		t += 1.0 / 60.0


func _pers(cor: float, org: float, cru := 0.0) -> Dictionary:
	return {"coragem": cor, "orgulho": org, "crueldade": cru, "agressividade": 0.5, "prudencia": 0.5}


func teste_pedir_rendicao_e_levar_a_justica() -> void:
	var m := _mundo()
	await m.esperar_chao(Vector3(128, 0, 128))
	var j := _pessoa(m, "t_j_luta", Vector3(128, 0, 128), {}, false, true)
	var b := _pessoa(m, "t_band", Vector3(128, 0, 126), {"personalidade": _pers(0.0, 0.0), "fora_da_lei": true, "hostis": ["jogador"]})
	await _esperar(0.1)
	r.checar(Relacoes.hostil(b, j), "antes, o bandido é inimigo")
	b.atributos.vida = b.atributos.valor("vida_max") * 0.05
	var c := Rendicao.chance(b, j)
	r.checar(c > 0.5, "quase sem vida e sem coragem: chance alta (%.2f)" % c)
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	var res := ""
	for i in 20:
		if b.has_meta("recusou_em"):
			b.remove_meta("recusou_em")
		res = Rendicao.pedir(j, b, rng)
		if res == "aceitou":
			break
	r.igual(res, "aceitou", "pediu e ele se rendeu")
	r.igual(b.estado, "rendido", "ajoelhado, rendido")
	r.checar(not Relacoes.hostil(b, j) and not Relacoes.hostil(j, b), "rendido não é inimigo de ninguém")
	# ele vira procurado; o jogador leva à justiça e recebe a recompensa
	m.sociedade._crimes_recentes.clear()
	m.sociedade.crime_registro(b.ficha, "roubo", b.global_position)
	var ouro := Inventario.ouro(j.ficha)
	var t := Rendicao.aceitar(j, b)
	r.igual(t, "capturou", "aceitou: capturou")
	r.checar(Inventario.ouro(j.ficha) > ouro, "a recompensa veio (%d → %d)" % [ouro, Inventario.ouro(j.ficha)])
	r.checar(m.sociedade.procurado(b).is_empty() and not bool(b.ficha.get("fora_da_lei", true)), "não é mais procurado nem fora da lei")
	_fim(m)


func teste_npc_se_rende_e_quem_venceu_poupa() -> void:
	var m := _mundo()
	await m.esperar_chao(Vector3(128, 0, 128))
	var a := _pessoa(m, "t_venc", Vector3(128, 0, 128), {"personalidade": _pers(0.8, 0.5, 0.0), "profissao": "guarda"})
	var b := _pessoa(m, "t_perd", Vector3(129.5, 0, 128), {"personalidade": _pers(0.0, 0.0)})
	Relacoes.tornar_hostis(a, b)
	await _esperar(0.2)
	b.atributos.vida = b.atributos.valor("vida_max") * 0.1
	var ia_b := b.get_node("ControleIA") as ControleIA
	ia_b._rng.seed = 11
	# muito ferido, sem coragem e sem orgulho: decide se render (ou fugir)
	var decisoes := {}
	for i in 30:
		ia_b.alvo = a
		decisoes[ia_b._decidir_fim()] = true
	r.checar(decisoes.has("render"), "às vezes decide se render (%s)" % str(decisoes.keys()))
	Rendicao.render(b, a)
	r.igual(b.estado, "rendido", "rendido")
	var ia_a := a.get_node("ControleIA") as ControleIA
	ia_a.alvo = b
	await _esperar(0.3)
	r.checar(b.has_meta("rendicao_aceita"), "quem venceu (sem crueldade) aceitou")
	r.checar(ia_a.alvo == null, "e parou de lutar")
	var vida := b.atributos.vida
	await _esperar(0.5)
	r.checar(b.atributos.vida >= vida and b.estado == "rendido", "ninguém bate em quem se rendeu (%s)" % b.estado)
	r.checar(Rendicao.poupou(a, b), "os dois se poupam pelo resto do dia")
	r.checar(not Relacoes.hostil(a, b), "e não brigam de novo")
	# quem venceu vai embora: fica livre
	a.global_position = Vector3(170, a.global_position.y, 128)
	await _esperar(0.3)
	r.igual(b.estado, "normal", "o vencedor foi embora: levantou")
	_fim(m)


func teste_cruel_continua_e_quebra_a_rendicao() -> void:
	var m := _mundo()
	await m.esperar_chao(Vector3(128, 0, 128))
	var a := _pessoa(m, "t_cruel", Vector3(128, 0, 128), {"personalidade": _pers(0.8, 0.5, 1.0)})
	var b := _pessoa(m, "t_vit", Vector3(129.0, 0, 128))
	Relacoes.tornar_hostis(a, b)
	await _esperar(0.2)
	var decisoes: Array = []
	var ouvinte := func(d: Dictionary) -> void: decisoes.append(d)
	Barramento.ouvir("decidiu_rendido", ouvinte)
	Rendicao.render(b, a)
	var ia_a := a.get_node("ControleIA") as ControleIA
	ia_a._rng.seed = 2
	ia_a.alvo = b
	await _esperar(2.5)
	Barramento.parar("decidiu_rendido", ouvinte)
	r.igual(decisoes.size(), 1, "decidiu sobre o rendido uma vez")
	var cruel := not decisoes.is_empty() and bool(decisoes[0].get("cruel", false))
	if cruel:
		r.checar(b.estado != "rendido", "cruel: bateu no rendido e a rendição acabou (%s)" % b.estado)
	else:
		r.checar(b.has_meta("rendicao_aceita"), "não foi cruel desta vez: aceitou")
	_fim(m)


func teste_bandido_leva_o_ouro() -> void:
	var m := _mundo()
	await m.esperar_chao(Vector3(128, 0, 128))
	var band := _pessoa(m, "t_band2", Vector3(128, 0, 128), {"fora_da_lei": true, "grupo": "bando_t", "hostis": ["viajantes"]}, false)
	var v := _pessoa(m, "t_viaj", Vector3(129, 0, 128), {}, false)
	Inventario.mudar_ouro(v.ficha, 100 - Inventario.ouro(v.ficha))
	var ob := Inventario.ouro(band.ficha)
	Rendicao.render(v, band)
	var t := Rendicao.aceitar(band, v)
	r.igual(t, "levou 50", "o bandido levou metade")
	r.igual(Inventario.ouro(v.ficha), 50, "ficou com 50")
	r.igual(Inventario.ouro(band.ficha), ob + 50, "o bando ganhou 50")
	r.checar(not Relacoes.hostil(band, v), "e deixou ele ir (até amanhã)")
	_fim(m)


func teste_jogador_se_rende_ao_guarda() -> void:
	var m := _mundo()
	await m.esperar_chao(Vector3(128, 0, 128))
	var j := _pessoa(m, "t_j2", Vector3(128, 0, 128), {}, false, true)
	var g := _pessoa(m, "t_guarda", Vector3(130, 0, 128), {"profissao": "guarda", "personalidade": _pers(0.8, 0.5, 0.0)})
	m.sociedade.crime_registro(j.ficha, "agressao", j.global_position)
	var multa := int(m.sociedade.procurado(j).get("multa", 0))
	r.checar(multa > 0, "o jogador é procurado (multa %d)" % multa)
	Inventario.mudar_ouro(j.ficha, multa + 10 - Inventario.ouro(j.ficha))
	await _esperar(0.2)
	r.checar(Relacoes.hostil(g, j), "o guarda vai atrás")
	Rendicao.render(j, g)
	(g.get_node("ControleIA") as ControleIA).alvo = j
	await _esperar(0.3)
	r.checar(m.sociedade.procurado(j).is_empty(), "rendido ao guarda: pagou e não é mais procurado")
	r.igual(Inventario.ouro(j.ficha), 10, "pagou a multa")
	# sem ouro: os guardas levam tudo e a procura acaba
	j.sair_rendicao("levantou")
	m.sociedade._crimes_recentes.clear()
	m.sociedade.crime_registro(j.ficha, "agressao", j.global_position)
	j.ficha.erase("poupados")
	g.ficha.erase("poupados")
	Rendicao.render(j, g)
	var tt := Rendicao.aceitar(g, j)
	r.igual(tt, "levaram 10", "sem ouro que chegue: levaram o que tinha")
	r.checar(m.sociedade.procurado(j).is_empty() and Inventario.ouro(j.ficha) == 0, "e a procura acabou")
	_fim(m)


func teste_reforco_vem_ajudar() -> void:
	var m := _mundo()
	await m.esperar_chao(Vector3(128, 0, 128))
	var vit := _pessoa(m, "t_cham", Vector3(128, 0, 128), {"grupo": "bando_r"})
	var amigo := _pessoa(m, "t_amigo", Vector3(140, 0, 128), {"grupo": "bando_r", "personalidade": _pers(0.9, 0.5)})
	var longe := _pessoa(m, "t_longe", Vector3(220, 0, 220), {"grupo": "bando_r", "personalidade": _pers(0.9, 0.5)})
	var inim := _pessoa(m, "t_inim", Vector3(126, 0, 128))
	await _esperar(0.2)
	var n := Rendicao.chamar_reforco(vit, inim)
	r.igual(n, 1, "um do bando estava perto e veio")
	r.checar((amigo.get_node("ControleIA") as ControleIA).alvo == inim, "o amigo foi para cima do inimigo")
	r.checar((longe.get_node("ControleIA") as ControleIA).alvo == null, "quem está longe não ouviu")
	r.igual(Rendicao.chamar_reforco(vit, inim), 0, "logo depois não chama de novo")
	r.checar(Rendicao.vem_ajudar(_pessoa(m, "t_guarda2", Vector3(130, 0, 130), {"profissao": "guarda"}), _pessoa(m, "t_cid", Vector3(131, 0, 130)), _pessoa(m, "t_ladrao", Vector3(132, 0, 130), {"fora_da_lei": true})),
		"guarda ajuda o cidadão contra fora da lei")
	_fim(m)


func teste_aparo_perfeito_e_contra_ataque() -> void:
	var m := _mundo()
	await m.esperar_chao(Vector3(128, 0, 128))
	var a := _pessoa(m, "t_atac", Vector3(128, 0, 128), {}, false)
	var b := _pessoa(m, "t_def", Vector3(128, 0, 126.9), {}, false)
	b.rotation.y = PI
	await _esperar(0.2)
	var eventos: Array = []
	var ouvinte := func(d: Dictionary) -> void: eventos.append(d)
	Barramento.ouvir("aparo_perfeito", ouvinte)
	a.luta.pedir("soco")
	await _esperar(0.05)
	b.atributos.estamina = 30.0
	b.luta.comecar_defesa()
	b.luta._t_defesa = 0.02
	var info := {"dano": 20.0, "de": a, "dir": Vector3(0, 0, -1), "empurrao": 1.0, "tipo": "soco"}
	var r1 := b.receber_golpe(info)
	r.checar(str(r1["resultado"]) == "aparado" and bool(r1.get("perfeito", false)), "na hora certinha: aparo perfeito")
	r.checar(b.atributos.estamina > 45.0, "o fôlego voltou (%.0f)" % b.atributos.estamina)
	r.igual(eventos.size(), 1, "o evento do aparo perfeito saiu")
	b.luta._t_defesa = 0.15
	b._mudar("normal")
	var r2 := b.receber_golpe(info)
	r.checar(str(r2["resultado"]) == "aparado" and not bool(r2.get("perfeito", true)), "um pouco depois: aparo comum")
	Barramento.parar("aparo_perfeito", ouvinte)
	# contra-ataque: quem está de guarda aberta apanha mais
	b.luta.parar_defesa()
	b._mudar("normal")
	a.luta.golpe = Registro.obter("golpes", "soco_1").duplicate()
	if a.luta.golpe.is_empty():
		a.luta.golpe = {"id": "t", "dano": 6, "tipo": "soco"}
	b.luta.aberto = 0.0
	var soma0 := 0.0
	var soma1 := 0.0
	for i in 40:
		var i0 := a.luta.calcular(b)
		if not bool(i0["critico"]):
			soma0 += float(i0["dano"])
	b.luta.aberto = 1.0
	for i in 40:
		var i1 := a.luta.calcular(b)
		if not bool(i1["critico"]):
			soma1 += float(i1["dano"])
		if i == 0:
			r.checar(bool(i1["contra_ataque"]), "marcado como contra-ataque")
	r.checar(soma1 > soma0 * 1.3, "de guarda aberta apanha mais (%.0f × %.0f)" % [soma1, soma0])
	a.luta.golpe = {}
	_fim(m)


func teste_luta_montada() -> void:
	var m := _mundo()
	await m.esperar_chao(Vector3(128, 0, 128))
	var p := _pessoa(m, "t_cav", Vector3(128, 0, 128), {}, false, true)
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var fc := Bicho.nova_ficha("cavalo", rng, {})
	fc["idade"] = 5.0
	var c := Bicho.new(fc)
	c.mundo = m
	m.entidades.add_child(c)
	c.global_position = Vector3(128, m.altura(128, 128) + 0.1, 128)
	c.dom()["dono"] = str(p.ficha["id"])
	c.ficha["equip"] = {"sela": "sela"}
	p.montar(c)
	r.igual(p.estado, "montado", "montou")
	var inim := _pessoa(m, "t_infante", Vector3(128, 0, 126.2), {}, false)
	await _esperar(0.3)
	r.checar(p.pode_agir(), "montado pode agir")
	p.direcao_mira = Vector3(0, 0, -1)
	c.rotation.y = 0.0
	var vida := inim.atributos.vida
	var vida_cav := c.atributos.vida
	p.luta.pedir("soco")
	await _esperar(1.0)
	r.checar(inim.atributos.vida < vida, "bateu de cima do cavalo (%.0f → %.0f)" % [vida, inim.atributos.vida])
	r.checar(c.atributos.vida >= vida_cav, "e não acertou o próprio cavalo")
	r.igual(p.estado, "montado", "continua montado depois do golpe")
	# a montaria leva parte do golpe no cavaleiro
	var vp := p.atributos.vida
	vida_cav = c.atributos.vida
	p.receber_golpe({"dano": 20.0, "de": inim, "dir": Vector3(0, 0, 1), "empurrao": 1.0, "tipo": "soco"})
	r.checar(c.atributos.vida < vida_cav, "o cavalo levou parte (%.1f)" % (vida_cav - c.atributos.vida))
	r.checar(vp - p.atributos.vida > 0.0, "o cavaleiro levou o resto")
	r.igual(p.estado, "montado", "golpe fraco não derruba")
	# empurrão forte derruba
	p.receber_golpe({"dano": 5.0, "de": inim, "dir": Vector3(0, 0, 1), "empurrao": 40.0, "tipo": "chute"})
	r.checar(p.montaria == null and p.estado == "atordoado", "empurrão forte: caiu da montaria (%s)" % p.estado)
	r.checar(c.cavaleiro == null, "o cavalo ficou sem ninguém")
	_fim(m)


func teste_gatilhos_da_luta() -> void:
	var m := _mundo()
	Eventos.limpar()
	Eventos.ligado = true
	Registro.registrar("eventos", {"id": "t_ev_aparo", "nome": "Aparo perfeito", "ativo": true, "quando": {"gatilho": "aparar", "perfeito": 1.0}, "quem": {"tipo": "qualquer"},
		"acoes": [{"tipo": "variavel", "nome": "aparos", "op": "+", "valor": 1}], "depois": {"escopo": "sempre"}}, false)
	Registro.registrar("eventos", {"id": "t_ev_rend", "nome": "Rendeu", "ativo": true, "quando": {"gatilho": "render"}, "quem": {"tipo": "qualquer"},
		"acoes": [{"tipo": "variavel", "nome": "rendeu", "op": "+", "valor": 1}], "depois": {"escopo": "sempre"}}, false)
	Barramento.emitir("aparou", {"alvo": "x", "origem": "y", "perfeito": false})
	Barramento.emitir("aparou", {"alvo": "x", "origem": "y", "perfeito": true})
	Barramento.emitir("rendeu", {"alvo": "x", "origem": "y"})
	Eventos.processar_tudo()
	r.igual(float(Eventos.variaveis.get("aparos", 0)), 1.0, "só o aparo perfeito contou")
	r.igual(float(Eventos.variaveis.get("rendeu", 0)), 1.0, "o gatilho de rendição rodou")
	Registro.remover("eventos", "t_ev_aparo")
	Registro.remover("eventos", "t_ev_rend")
	_fim(m)


func teste_pernas_ficam_no_assento() -> void:
	var m := _mundo()
	await m.esperar_chao(Vector3(128, 0, 128))
	var p := _pessoa(m, "t_cav2", Vector3(128, 0, 128), {}, false, true)
	var rng := RandomNumberGenerator.new()
	rng.seed = 6
	var fc := Bicho.nova_ficha("cavalo", rng, {})
	fc["idade"] = 5.0
	var c := Bicho.new(fc)
	c.mundo = m
	m.entidades.add_child(c)
	c.global_position = Vector3(128, m.altura(128, 128) + 0.1, 128)
	c.dom()["dono"] = str(p.ficha["id"])
	c.ficha["equip"] = {"sela": "sela"}
	Inventario.dar(p.ficha, "espada_ferro", 1)
	Inventario.equipar(p, "espada_ferro")
	p.montar(c)
	await _esperar(0.8)
	var sk := (p.corpo as Corpo).esqueleto
	var pm := sk.get_node("PernasMontado") as PernasMontado
	var b := sk.find_bone("thigh_r")
	# a pose que vale é a depois do modificador (a que aparece na tela)
	var medidas: Array = []
	var medir := func() -> void:
		medidas.append([p.luta.atacando(), sk.get_bone_global_pose(b).basis.get_rotation_quaternion()])
	pm.modification_processed.connect(medir)
	await _esperar(0.2)
	p.luta.pedir("soco")
	for i in 40:
		await get_tree().process_frame
	pm.modification_processed.disconnect(medir)
	var antes: Quaternion = Quaternion.IDENTITY
	var maior := 0.0
	var tem_antes := false
	for md: Array in medidas:
		if not bool(md[0]):
			antes = md[1]
			tem_antes = true
		elif tem_antes:
			maior = maxf(maior, rad_to_deg(antes.angle_to(md[1])))
	r.checar(tem_antes and medidas.any(func(x: Array) -> bool: return bool(x[0])), "mediu parado e batendo")
	r.checar(maior < 25.0, "batendo montado, a coxa fica no assento (girou %.0f°)" % maior)
	_fim(m)
