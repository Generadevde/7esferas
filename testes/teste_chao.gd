extends Node
## Itens no chão: juntar bolsas perto, cair até o chão, limpeza com o tempo
## (comum some, raro fica, bolsa de quem morreu demora mais), dono e furto,
## NPC que pega (bandido, ganancioso; o honesto não pega o que é de outro).

var r: Object


func _mundo() -> Mundo:
	var m := Mundo.new()
	(Engine.get_main_loop() as SceneTree).root.add_child(m)
	m.montar(256, 5, {"colinas": 0.0, "montanhas": 0.0, "detalhe": 0.0, "base": 6.0, "costa": 0.95})
	return m


func _pessoa(m: Mundo, f: Dictionary, pos: Vector3, com_mente := true) -> Pessoa:
	var p := Pessoa.new(f)
	p.mundo = m
	m.entidades.add_child(p)
	pos.y = m.altura(pos.x, pos.z) + 0.1
	p.global_position = pos
	var ia := ControleIA.new(p)
	p.add_child(ia)
	if com_mente:
		var mt := Mente.new(p)
		p.add_child(mt)
		ia.mente = mt
	m.terreno.ancoras.append(p)
	return p


func _esperar(seg: float) -> void:
	var t := 0.0
	while t < seg:
		await get_tree().physics_frame
		t += get_physics_process_delta_time()


func teste_juntar_cair_e_limpar() -> void:
	var m := _mundo()
	await m.esperar_chao(Vector3(128, 0, 128))
	var a := ItemNoChao.criar(Vector3(128, 6, 128), {"itens": [{"id": "pao_rustico", "qtd": 1}], "ouro": 0}, m, "fulano", "largado")
	var b := ItemNoChao.criar(Vector3(128.5, 6, 128.3), {"itens": [{"id": "pao_rustico", "qtd": 2}], "ouro": 5}, m, "fulano", "largado")
	r.checar(a == b, "caiu perto de outra bolsa do mesmo dono: juntou")
	r.igual(int(a.conteudo["itens"][0]["qtd"]), 3, "as pilhas juntaram")
	r.igual(int(a.conteudo["ouro"]), 5)
	var y0 := a.global_position.y
	await _esperar(1.5)
	r.checar(a.global_position.y < y0 - 0.3, "caiu até o chão")
	r.perto(a.global_position.y, m.dados.altura(128, 128) + 0.05, 0.3, "e parou nele")
	# limpeza
	r.checar(not a.vencido(), "novo: não some")
	a.criado = Relogio.minutos - 25.0 * 60.0
	r.checar(a.vencido(), "comum: some em um dia")
	var raro := ItemNoChao.criar(Vector3(100, 6, 100), {"itens": [{"id": "armadura_dragao", "qtd": 1}], "ouro": 0}, m)
	raro.criado = Relogio.minutos - 999.0 * 60.0
	r.checar(not raro.vencido(), "raro não some")
	var morte := ItemNoChao.criar(Vector3(90, 6, 90), {"itens": [{"id": "pao_rustico", "qtd": 1}], "ouro": 0}, m, "morto1", "morte")
	morte.criado = Relogio.minutos - 40.0 * 60.0
	r.checar(not morte.vencido(), "bolsa de quem morreu demora mais")
	morte.criado = Relogio.minutos - 80.0 * 60.0
	r.checar(morte.vencido())
	m._limpar_chao(0)
	await get_tree().process_frame
	r.checar(not is_instance_valid(morte), "o mundo limpa de hora em hora")
	r.checar(is_instance_valid(raro), "e deixa o raro")
	m.free()


func teste_dono_furto_e_npc_que_pega() -> void:
	var m := _mundo()
	await m.esperar_chao(Vector3(128, 0, 128))
	var dono := _pessoa(m, GeradorPessoas.gerar(51, {"idade": 30.0}), Vector3(140, 0, 140), false)
	dono.ficha["id"] = "dono_bolsa"
	var outro := _pessoa(m, GeradorPessoas.gerar(52, {"idade": 30.0}), Vector3(141, 0, 140), false)
	var b := ItemNoChao.criar(Vector3(140, 6, 141), {"itens": [{"id": "rubi", "qtd": 1}], "ouro": 0}, m, "dono_bolsa", "largado")
	r.checar(b.de_outro(outro), "a bolsa é de outro")
	r.checar(not b.de_outro(dono), "para o dono não é")
	outro.ficha["hostis"] = ["dono_bolsa"]
	r.checar(not b.de_outro(outro), "de inimigo não é furto")
	outro.ficha["hostis"] = []
	var visto := []
	var ouvir := func(d: Dictionary) -> void: visto.append(d)
	Barramento.ouvir("pegou_de_outro", ouvir)
	b.pegar(outro)
	Barramento.parar("pegou_de_outro", ouvir)
	r.igual(visto.size(), 1, "pegar o que é de outro avisa (vira furto onde há lei)")
	# bandido pega a bolsa do chão
	var band := _pessoa(m, GeradorPessoas.gerar(53, {"idade": 30.0, "sem_equipamento": true}), Vector3(120, 0, 120))
	band.ficha["fora_da_lei"] = true
	band.ficha["inventario"] = []
	var c := ItemNoChao.criar(Vector3(124, 6, 121), {"itens": [{"id": "ouro_pepita", "qtd": 2}], "ouro": 10}, m, "ninguem_aqui", "largado")
	await _esperar(12.0)
	r.checar(not is_instance_valid(c) or c.vazio(), "o bandido foi lá e pegou")
	r.checar(Inventario.quantos(band.ficha, "ouro_pepita") >= 2, "está na bolsa dele")
	m.free()
