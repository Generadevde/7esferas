extends RefCounted
## Etapa 8 (itens): inventário, equipar, arma no golpe, Marca de armadura,
## usar, loot, craft, loja e o que cai de quem morre.

var r: Object


func _mundo() -> Mundo:
	var m := Mundo.new()
	(Engine.get_main_loop() as SceneTree).root.add_child(m)
	m.montar(256, 5, {"colinas": 0.0, "montanhas": 0.0, "detalhe": 0.0, "base": 6.0, "costa": 0.95})
	return m


func _pessoa(m: Mundo, f: Dictionary, pos := Vector3(100, 6.2, 100)) -> Pessoa:
	var p := Pessoa.new(f)
	p.mundo = m
	m.entidades.add_child(p)
	p.global_position = pos
	return p


func teste_catalogo() -> void:
	r.checar(Registro.todos("itens").size() >= 37, "itens base")
	for id: String in ["espada_orbital", "machado_ferramar", "arco_eco", "cajado_vital", "escudo_horizonte", "martelo_tectonico", "adaga_ocular", "lanca_estelar",
		"manto_ancestral", "botas_gravitacionais", "armadura_dragao", "anel_cronologico", "pao_rustico", "elixir_lua", "nectar_eco", "antidoto_verde", "ovo_cristalino",
		"tomo_vortice", "chave_mutavel", "bolsa_dimensional"]:
		r.checar(Registro.existe("itens", id), "exemplo do documento: " + id)


func teste_pilha_e_capacidade() -> void:
	var f := {}
	r.igual(Inventario.dar(f, "tora", 120), 0)
	r.igual(Inventario.quantos(f, "tora"), 120)
	r.igual(Inventario.lista(f).size(), 3, "pilhas de 50")
	r.checar(Inventario.tirar(f, "tora", 70), "tira 70")
	r.igual(Inventario.quantos(f, "tora"), 50)
	r.checar(not Inventario.tirar(f, "tora", 51), "não tira o que não tem")


func teste_equipar_e_arma() -> void:
	var m := _mundo()
	var p := _pessoa(m, GeradorPessoas.gerar(1, {"idade": 25.0, "sem_equipamento": true}))
	var defesa := p.atributos.valor("defesa")
	Inventario.dar(p.ficha, "roupa_couro", 1)
	r.igual(Inventario.equipar(p, "roupa_couro"), "")
	r.perto(p.atributos.valor("defesa"), defesa + 2.5, 0.01, "a roupa soma defesa")
	Inventario.desequipar(p, "corpo")
	r.perto(p.atributos.valor("defesa"), defesa, 0.01, "tirar volta ao normal")
	r.igual(Inventario.quantos(p.ficha, "roupa_couro"), 1, "e volta para a bolsa")
	p.luta.golpe = {"tipo": "soco", "dano": 6}
	var sem := p.luta.calcular(p)
	Inventario.dar(p.ficha, "espada_ferro", 1)
	Inventario.equipar(p, "espada_ferro")
	var com := p.luta.calcular(p)
	r.checar(float(com["dano"]) > float(sem["dano"]) * 1.8, "com espada o golpe dói mais (%.1f × %.1f)" % [com["dano"], sem["dano"]])
	m.free()


func teste_armadura_da_marca() -> void:
	var m := _mundo()
	var p := _pessoa(m, GeradorPessoas.gerar(2, {"idade": 25.0, "sem_equipamento": true}))
	await (Engine.get_main_loop() as SceneTree).process_frame
	for id: String in ["armadura_dragao", "elmo_dragao", "manoplas_dragao", "grevas_dragao", "botas_dragao"]:
		Inventario.dar(p.ficha, id, 1)
		Inventario.equipar(p, id)
	r.checar(p.marcas.tem("marca_do_dragao"), "a Armadura do Dragão completa dá a Marca")
	Inventario.desequipar(p, "corpo")
	r.checar(not p.marcas.tem("marca_do_dragao"), "tirar uma peça do conjunto tira a Marca")
	m.free()


func teste_usar() -> void:
	var m := _mundo()
	var p := _pessoa(m, GeradorPessoas.gerar(3, {"idade": 25.0, "esfera": "espaco"}))
	p.ficha["fome"] = 30.0
	Inventario.dar(p.ficha, "pao_rustico", 2)
	Inventario.usar(p, "pao_rustico")
	r.perto(float(p.ficha["fome"]), 70.0, 0.1, "o pão mata a fome")
	r.igual(Inventario.quantos(p.ficha, "pao_rustico"), 1)
	Inventario.dar(p.ficha, "tomo_vortice", 1)
	Inventario.usar(p, "tomo_vortice")
	r.checar(p.conjurador.conhece("buraco_negro"), "o tomo ensina a magia")
	m.free()


func teste_loot_e_craft() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var a := Loot.rolar("bau_comum", rng)
	rng.seed = 5
	var b := Loot.rolar("bau_comum", rng)
	r.igual(Loot.texto(a), Loot.texto(b), "mesma semente, mesmo loot")
	var pv := Loot.previa("bau_comum")
	r.perto(float(pv["pao_rustico"]), 1.0 - pow(0.4, 3), 0.001, "prévia: chance de aparecer em 3 rolagens")
	var m := _mundo()
	var p := _pessoa(m, GeradorPessoas.gerar(4, {"idade": 25.0}))
	Relogio.pausado = true
	Inventario.dar(p.ficha, "lingote_ferro", 3)
	Inventario.dar(p.ficha, "tora", 1)
	var rec := Registro.obter("receitas", "espada")
	r.checar(Craft.pode(p.ficha, rec), "tem material")
	Craft.fazer(p, rec)
	r.igual(Inventario.quantos(p.ficha, "espada_ferro"), 1, "fez a espada")
	r.igual(Inventario.quantos(p.ficha, "lingote_ferro"), 0, "gastou o ferro")
	Relogio.pausado = false
	m.free()


func teste_loja_e_preco() -> void:
	var m := _mundo()
	var ferreiro := _pessoa(m, GeradorPessoas.gerar(5, {"idade": 40.0, "profissao": "ferreiro"}))
	Loja.preparar(ferreiro)
	r.checar(Inventario.quantos(ferreiro.ficha, "espada_ferro") >= 1, "o ferreiro tem espada para vender")
	r.checar(Inventario.ouro(ferreiro.ficha) >= 200, "e caixa")
	var caro := Inventario.preco("espada_ferro", ferreiro.ficha, "jogador", false)
	Relacoes.mudar_afinidade_f(ferreiro.ficha, "jogador", 80.0)
	var barato := Inventario.preco("espada_ferro", ferreiro.ficha, "jogador", false)
	r.checar(barato < caro, "com amizade sai mais barato (%d × %d)" % [barato, caro])
	m.free()


func teste_quem_morre_deixa_tudo_uma_vez() -> void:
	var m := _mundo()
	var p := _pessoa(m, GeradorPessoas.gerar(6, {"idade": 30.0}))
	p.ficha["ouro"] = 33
	Inventario.dar(p.ficha, "pao_rustico", 2)
	p.morrer(null)
	var sacos := (Engine.get_main_loop() as SceneTree).get_nodes_in_group("itens_no_chao")
	r.igual(sacos.size(), 1, "caiu um saco")
	var s := sacos[0] as ItemNoChao
	# o que ele tinha e mais o que a tabela dele sorteia (Loot)
	var ouro_saco := int(s.conteudo["ouro"])
	r.checar(ouro_saco >= 33, "o ouro dele está no saco (%d)" % ouro_saco)
	r.igual(Inventario.ouro(p.ficha), 0, "saiu da ficha (não duplica)")
	var j := _pessoa(m, GeradorPessoas.gerar(7, {"idade": 25.0}))
	var ouro_antes := Inventario.ouro(j.ficha)
	s.pegar(j)
	r.igual(Inventario.ouro(j.ficha) - ouro_antes, ouro_saco, "quem pega leva o ouro")
	r.checar(Inventario.quantos(j.ficha, "pao_rustico") >= 2, "e o pão dele")
	m.free()
