extends RefCounted
## Atalhos de arma (Q e E) e a trilha por momento.

var r: Object


func teste_atalho_de_arma_troca_a_mao() -> void:
	var m := Mundo.new()
	(Engine.get_main_loop() as SceneTree).root.add_child(m)
	m.montar(256, 5, {"colinas": 0.0, "montanhas": 0.0, "detalhe": 0.0, "base": 6.0, "costa": 1.2})
	var f := GeradorPessoas.gerar(21, {"idade": 25.0, "sem_equipamento": true})
	f["id"] = "t_atalho"
	var p := Pessoa.new(f)
	p.mundo = m
	m.entidades.add_child(p)
	p.global_position = Vector3(128, m.altura(128, 128) + 0.1, 128)
	await (Engine.get_main_loop() as SceneTree).process_frame
	Inventario.dar(p.ficha, "espada_ferro", 1)
	Inventario.dar(p.ficha, "arco_caca", 1)
	r.checar(Inventario.usar_atalho_arma(p, 0).begins_with("Nada"), "atalho vazio avisa")
	Inventario.definir_atalho_arma(p.ficha, 0, "espada_ferro")
	Inventario.definir_atalho_arma(p.ficha, 1, "arco_caca")
	Inventario.usar_atalho_arma(p, 0)
	r.igual(str(p.ficha["equip"].get("arma", "")), "espada_ferro", "Q põe a espada na mão")
	Inventario.usar_atalho_arma(p, 1)
	r.igual(str(p.ficha["equip"].get("arma", "")), "arco_caca", "E troca pelo arco")
	r.igual(Inventario.quantos(p.ficha, "espada_ferro"), 1, "a espada voltou para a bolsa")
	r.checar(Inventario.usar_atalho_arma(p, 1).ends_with("já está na mão."), "apertar de novo só avisa")
	Inventario.definir_atalho_arma(p.ficha, 0, "arco_caca")
	r.igual(Inventario.atalho_arma(p.ficha, 1), "", "a mesma arma não fica nos dois atalhos")
	r.igual(Config.TECLAS_PADRAO["arma_1"], ["tecla:Q"], "Q é o atalho de arma")
	r.igual(Config.TECLAS_PADRAO["magia_q"], ["tecla:5"], "a magia que era do Q foi para o 5")
	r.igual(Config.TECLAS_PADRAO["arma_3"], ["tecla:R"], "R também é atalho de arma")
	r.igual(Config.TECLAS_PADRAO["magia_r"], ["tecla:7"], "e as magias vão de 1 a 7")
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
