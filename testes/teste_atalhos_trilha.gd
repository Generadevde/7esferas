extends RefCounted
## A barra de armas e magias (1.5), as mãos e a trilha por momento.

var r: Object


func _montar() -> Array:
	var m := Mundo.new()
	(Engine.get_main_loop() as SceneTree).root.add_child(m)
	m.montar(256, 5, {"colinas": 0.0, "montanhas": 0.0, "detalhe": 0.0, "base": 6.0, "costa": 1.2})
	var f := GeradorPessoas.gerar(21, {"idade": 25.0, "sem_equipamento": true})
	f["id"] = "t_barra"
	f["magias"] = []
	var p := Pessoa.new(f)
	p.mundo = m
	m.entidades.add_child(p)
	p.global_position = Vector3(128, m.altura(128, 128) + 0.1, 128)
	await (Engine.get_main_loop() as SceneTree).process_frame
	p.conjurador.livre = true
	return [m, p]


func teste_barra_mistura_armas_e_magias() -> void:
	# jogo salvo antes da 1.5: 7 magias na barra e 3 armas em Q, E e R
	var velha := {"magias": ["lanca_solar"], "barra": ["lanca_solar", "", "", "", "", "", ""], "armas_atalho": ["espada_ferro", "", "arco_caca"]}
	BarraRapida.garantir(velha)
	r.igual((velha["atalhos"] as Array).size(), 10, "a barra tem 10 espaços")
	r.igual(BarraRapida.entrada(velha, 0), {"tipo": "magia", "id": "lanca_solar"}, "a magia da barra velha veio junto")
	r.igual(BarraRapida.entrada(velha, 1), {"tipo": "arma", "id": "espada_ferro"}, "a arma do Q veio junto")
	r.igual(BarraRapida.entrada(velha, 2), {"tipo": "arma", "id": "arco_caca"}, "a do R também")
	r.checar(not velha.has("barra") and not velha.has("armas_atalho"), "os campos velhos saíram")
	var mp: Array = await _montar()
	var m: Mundo = mp[0]
	var p: Pessoa = mp[1]
	p.conjurador.aprender("lanca_solar")
	r.igual(BarraRapida.entrada(p.ficha, 0), {"tipo": "magia", "id": "lanca_solar"}, "aprender põe a magia no primeiro espaço vazio")
	Inventario.dar(p.ficha, "espada_ferro", 1)
	Inventario.dar(p.ficha, "arco_caca", 1)
	BarraRapida.por(p.ficha, 3, "arma", "espada_ferro")
	BarraRapida.por(p.ficha, 6, "arma", "arco_caca")
	BarraRapida.escolher(p, 3)
	r.igual(str(p.ficha["equip"].get("arma", "")), "espada_ferro", "escolher a espada põe na mão")
	r.igual(BarraRapida.selecionado(p.ficha), 3, "o espaço 4 fica escolhido")
	BarraRapida.girar(p, 1)
	r.igual(BarraRapida.selecionado(p.ficha), 6, "a rodinha pula os vazios")
	r.igual(str(p.ficha["equip"].get("arma", "")), "arco_caca", "e troca a arma")
	r.igual(Inventario.quantos(p.ficha, "espada_ferro"), 1, "a espada voltou para a bolsa")
	BarraRapida.girar(p, 1)
	r.igual(BarraRapida.selecionado(p.ficha), 0, "dá a volta na barra")
	r.igual(BarraRapida.magia_na_mao(p), "lanca_solar", "a magia está na mão")
	BarraRapida.por(p.ficha, 6, "arma", "espada_ferro")
	r.igual(BarraRapida.entrada(p.ficha, 3)["tipo"], "arma", "pôr no lugar de outro troca os dois")
	r.igual(BarraRapida.entrada(p.ficha, 3)["id"], "arco_caca", "o arco foi para onde estava a espada")
	r.igual(Config.TECLAS_PADRAO["lancar_magia"], ["mouse:2"], "o botão direito lança")
	r.igual(Config.TECLAS_PADRAO["chute"], ["tecla:Q"], "o chute foi para o Q")
	r.igual(Config.TECLAS_PADRAO["barra_10"], ["tecla:0"], "a barra vai até o 0")
	p.queue_free()
	m.free()


func teste_maos_arma_e_magia() -> void:
	var mp: Array = await _montar()
	var m: Mundo = mp[0]
	var p: Pessoa = mp[1]
	r.igual(Magias.maos(Registro.obter("magias", "lanca_solar")), 1, "lançar pede uma mão")
	r.igual(Magias.maos(Registro.obter("magias", "olho_do_sol")), 2, "feixe pede as duas")
	r.igual(Magias.maos(Registro.obter("magias", "toque_restaurador")), 0, "efeito não pede mão")
	for id: String in ["lanca_solar", "olho_do_sol", "toque_restaurador"]:
		p.conjurador.aprender(id)
	Inventario.dar(p.ficha, "espada_ferro", 1)
	Inventario.dar(p.ficha, "arco_caca", 1)
	BarraRapida.por(p.ficha, 5, "arma", "espada_ferro")
	BarraRapida.por(p.ficha, 6, "arma", "arco_caca")
	BarraRapida.escolher(p, 5)
	r.igual(Armas.maos_livres(p), 1, "espada de uma mão deixa uma livre")
	BarraRapida.escolher(p, BarraRapida.espaco_da_magia(p.ficha, "lanca_solar"))
	r.checar(not p.arma_recolhida, "espada + magia de uma mão: as duas juntas")
	r.igual(Armas.familia_id(p), "espada", "o esquerdo continua batendo de espada")
	BarraRapida.escolher(p, BarraRapida.espaco_da_magia(p.ficha, "olho_do_sol"))
	r.checar(p.arma_recolhida, "magia de duas mãos guarda a espada")
	r.igual(Armas.familia_id(p), "punhos", "sem a arma, o golpe sai de mão")
	r.igual(str(p.ficha["equip"].get("arma", "")), "espada_ferro", "a espada continua vestida (só guardada)")
	BarraRapida.escolher(p, 6)
	r.checar(not p.arma_recolhida, "pegar o arco tira a arma da bainha")
	r.igual(BarraRapida.magia_na_mao(p), "", "o feixe não cabe com o arco: sai da mão")
	BarraRapida.escolher(p, BarraRapida.espaco_da_magia(p.ficha, "toque_restaurador"))
	r.checar(not p.arma_recolhida, "magia sem mão vai até com arco")
	# o NPC segue a mesma regra ao lançar, e pega a arma de novo para bater
	var npc_f := GeradorPessoas.gerar(33, {"idade": 25.0, "sem_equipamento": true})
	npc_f["id"] = "t_npc_maos"
	npc_f["magias"] = ["olho_do_sol"]
	var n := Pessoa.new(npc_f)
	n.mundo = m
	m.entidades.add_child(n)
	n.global_position = Vector3(132, m.altura(132, 128) + 0.1, 128)
	await (Engine.get_main_loop() as SceneTree).process_frame
	n.conjurador.livre = true
	Inventario.dar(n.ficha, "espada_ferro", 1)
	Inventario.equipar(n, "espada_ferro", "arma")
	n.conjurador.usar("olho_do_sol", n.global_position + Vector3(0, 1, 8))
	r.checar(n.arma_recolhida, "o NPC guarda a espada para o feixe")
	n.conjurador.cancelar()
	n.estado = "normal"
	n.luta.pedir("soco")
	r.checar(not n.arma_recolhida, "e pega a espada de novo para bater")
	n.queue_free()
	p.queue_free()
	m.free()


func teste_trilha_escolhe_o_momento() -> void:
	r.igual(TrilhaJogo.escolher({}), "explorar", "sem nada: explorar")
	r.igual(TrilhaJogo.escolher({"noite": true}), "perigo", "de noite fora dos povoados: perigo")
	r.igual(TrilhaJogo.escolher({"noite": true, "povoado": true}), "vila", "no povoado: vila")
	r.igual(TrilhaJogo.escolher({"lutando": true, "povoado": true}), "luta", "luta manda mais que o lugar")
	r.igual(TrilhaJogo.escolher({"lutando": true, "chefe": true}), "chefe", "chefe na luta")
	r.igual(TrilhaJogo.escolher({"ganhou": true, "lutou_agora": true}), "vitoria", "derrubou e a luta acabou: vitória")
	r.igual(TrilhaJogo.escolher({"regiao_musica": "perigo", "povoado": true}), "perigo", "a música da região manda no lugar")
	for mo: String in ["menu", "explorar", "vila", "luta", "chefe", "perigo", "vitoria"]:
		r.checar(Sons.faixas(mo).size() >= (2 if mo == "menu" else 3), "músicas de %s (%d)" % [mo, Sons.faixas(mo).size()])
	Sons.momento("luta")
	r.checar(Sons.faixa_atual.contains("/luta/"), "tocando uma de luta")
	var primeira := Sons.faixa_atual
	Sons.momento("explorar")
	Sons.momento("luta")
	r.checar(Sons.faixa_atual != primeira or Sons.faixas("luta").size() == 1, "voltando à luta, não repete a mesma")
	Sons.momento("")


func teste_golpe_de_queda() -> void:
	var arvore := Engine.get_main_loop() as SceneTree
	var m := Mundo.new()
	arvore.root.add_child(m)
	m.montar(256, 5, {"colinas": 0.0, "montanhas": 0.0, "detalhe": 0.0, "base": 6.0, "costa": 1.2})
	await m.esperar_chao(Vector3(128, 0, 128))
	var ps: Array = []
	for k in 2:
		var f := GeradorPessoas.gerar(70 + k, {"idade": 25.0, "sem_equipamento": true})
		f["id"] = "t_queda_%d" % k
		var p := Pessoa.new(f)
		p.mundo = m
		m.entidades.add_child(p)
		p.global_position = Vector3(128 + k * 1.2, m.altura(128, 128) + 0.1, 128)
		m.terreno.ancoras.append(p)
		ps.append(p)
	var a: Pessoa = ps[0]
	var b: Pessoa = ps[1]
	for k2 in 20:
		await arvore.physics_frame
	r.checar(not a.luta.pedir_queda(), "no chão não dá golpe de queda")
	a.eh_jogador = true  # parado no chão, o NPC nem roda a física (o golpe é do jogador)
	a.global_position.y += 5.0
	a.velocity = Vector3.ZERO
	for k3 in 30:
		await arvore.physics_frame
		if a.estado == "ar":
			break
	r.igual(a.estado, "ar", "no ar")
	var vida_a := a.atributos.vida
	var vida_b := b.atributos.vida
	r.checar(a.luta.pedir_queda(), "pular + chute: golpe de queda")
	for k4 in 60:
		await arvore.physics_frame
		if a.is_on_floor():
			break
	await arvore.physics_frame
	r.checar(not a.luta.queda_ativa, "acabou ao bater no chão")
	r.checar(b.atributos.vida < vida_b, "quem estava perto levou a pancada (%.0f → %.0f)" % [vida_b, b.atributos.vida])
	r.checar(a.atributos.vida >= vida_a - 0.01, "quem bateu não leva dano de queda")
	m.free()
