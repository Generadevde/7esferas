extends RefCounted
## Etapa 8 (economia): preço com fatores, lojas por modelo, horário,
## serviços (cobram só quando dá), escolta e compra de bicho.

var r: Object


func _mundo() -> Mundo:
	var m := Mundo.new()
	(Engine.get_main_loop() as SceneTree).root.add_child(m)
	m.montar(256, 5, {"colinas": 0.0, "montanhas": 0.0, "detalhe": 0.0, "base": 6.0, "costa": 0.95})
	Registro.registrar("regioes", {"id": "t_reino_e", "nome": "T", "reino": "SOL", "area": [[0, 0], [256, 0], [256, 256], [0, 256]]}, false)
	return m


func _fim(m: Mundo) -> void:
	Registro.remover("regioes", "t_reino_e")
	m.free()


func _pessoa(m: Mundo, f: Dictionary, pos: Vector3, jog := false) -> Pessoa:
	var p := Pessoa.new(f)
	p.mundo = m
	p.eh_jogador = jog
	m.entidades.add_child(p)
	pos.y = m.altura(pos.x, pos.z) + 0.1
	p.global_position = pos
	return p


func teste_preco_com_fatores() -> void:
	var m := _mundo()
	var v := _pessoa(m, GeradorPessoas.gerar(1, {"idade": 40.0, "profissao": "taverneiro"}), Vector3(100, 0, 100))
	var onde := v.global_position
	r.igual(Economia.preco("pao_rustico", v.ficha, "jogador", {}, false, onde), 4, "com tudo em 1, o preço é o de base")
	var reino: Dictionary = m.sociedade.reinos["SOL"]
	reino["preco_regional"] = 1.5
	r.igual(Economia.preco("pao_rustico", v.ficha, "jogador", {}, false, onde), 6, "fator regional")
	reino["preco_regional"] = 1.0
	reino["oferta_demanda"] = true
	reino["comida"] = 100.0
	var caro := Economia.preco("pao_rustico", v.ficha, "jogador", {}, false, onde)
	r.checar(caro > 4, "com oferta e demanda ligada, falta comida e o pão sobe (%d)" % caro)
	reino["oferta_demanda"] = false
	Relacoes.mudar_afinidade_f(v.ficha, "jogador", 80.0)
	var amigo := Economia.preco("espada_ferro", v.ficha, "jogador", {}, false, onde)
	r.checar(amigo < 40, "amizade baixa o preço (%d de 40)" % amigo)
	r.checar(Economia.preco("espada_ferro", v.ficha, "jogador", {}, true, onde) < amigo, "a loja paga menos do que vende")
	_fim(m)


func teste_loja_pelo_modelo_horario_e_compra() -> void:
	var m := _mundo()
	var t := _pessoa(m, GeradorPessoas.gerar(2, {"idade": 40.0, "profissao": "taverneiro"}), Vector3(100, 0, 100))
	r.igual(str(Loja.modelo(t.ficha).get("id", "")), "taverna", "taverneiro tem a taverna")
	Loja.preparar(t)
	r.checar(Inventario.quantos(t.ficha, "pao_rustico") >= 10, "estoque do modelo")
	r.checar(Loja.compra(t.ficha, "pao_rustico") and not Loja.compra(t.ficha, "espada_ferro"), "taverna compra comida e não compra espada")
	Relogio.minutos = floorf(Relogio.minutos / Relogio.mpd()) * Relogio.mpd() + 3.0 * 60.0
	r.checar(not Loja.aberta(t.ficha), "de madrugada está fechada")
	Relogio.minutos += 9.0 * 60.0
	r.checar(Loja.aberta(t.ficha), "ao meio-dia, aberta")
	var outro := _pessoa(m, GeradorPessoas.gerar(3, {"idade": 40.0, "profissao": "sem_oficio"}), Vector3(104, 0, 100))
	outro.ficha["loja"] = "joalheiro"
	r.igual(str(Loja.modelo(outro.ficha).get("id", "")), "joalheiro", "a ficha escolhe a loja")
	# item raro vendido não volta no outro dia
	var mercador := _pessoa(m, GeradorPessoas.gerar(4, {"idade": 40.0}), Vector3(106, 0, 100))
	mercador.ficha["loja"] = "joalheiro"
	Loja.preparar(mercador)
	Inventario.tirar(mercador.ficha, "anel_cronologico", 1)
	mercador.ficha["estoque_dia"] = Relogio.dia() - 1
	Loja.preparar(mercador)
	r.igual(Inventario.quantos(mercador.ficha, "anel_cronologico"), 0, "o anel (raro) não reaparece")
	r.checar(Inventario.quantos(mercador.ficha, "ouro_pepita") >= 3, "o comum repõe")
	_fim(m)


func teste_servicos_cobram_so_quando_da() -> void:
	var m := _mundo()
	var j := _pessoa(m, GeradorPessoas.gerar(5, {"idade": 30.0, "esfera": "energia"}), Vector3(100, 0, 100), true)
	var s := _pessoa(m, GeradorPessoas.gerar(6, {"idade": 50.0, "profissao": "sacerdote", "esfera": "energia"}), Vector3(102, 0, 100))
	r.checar(Economia.servicos_de(s.ficha).has("curar") and Economia.servicos_de(s.ficha).has("aprender_magia"), "sacerdote cura e ensina")
	j.ficha["ouro"] = 500
	r.checar(Economia.contratar_servico("curar", s, j).contains("não precisa"), "sem ferida, não cura nem cobra")
	r.igual(Inventario.ouro(j.ficha), 500, "(nada cobrado)")
	j.atributos.vida = 10.0
	Economia.contratar_servico("curar", s, j)
	r.perto(j.atributos.vida, j.atributos.valor("vida_max"), 0.1, "curou")
	r.checar(Inventario.ouro(j.ficha) < 500, "e cobrou")
	# ensinar: só o que o mestre sabe, da esfera do aluno, uma vez
	s.ficha["magias"] = ["esfera_cinergica"]
	j.ficha["magias"] = []
	j.ficha["ouro"] = 1000
	var t1 := Economia.contratar_servico("aprender_magia", s, j)
	r.checar(j.conjurador.conhece("esfera_cinergica"), "aprendeu (%s)" % t1)
	var ouro1 := Inventario.ouro(j.ficha)
	r.checar(Economia.contratar_servico("aprender_magia", s, j).contains("Não sabe"), "a segunda vez não dá")
	r.igual(Inventario.ouro(j.ficha), ouro1, "e não cobra de novo")
	# sem ouro
	j.ficha["ouro"] = 0
	j.atributos.vida = 5.0
	r.checar(Economia.contratar_servico("curar", s, j).begins_with("Custa"), "sem ouro, avisa o preço")
	_fim(m)


func teste_escolta_e_bicho_comprado() -> void:
	var m := _mundo()
	var j := _pessoa(m, GeradorPessoas.gerar(7, {"idade": 30.0}), Vector3(100, 0, 100), true)
	var g := _pessoa(m, GeradorPessoas.gerar(8, {"idade": 30.0, "profissao": "guarda"}), Vector3(102, 0, 100))
	j.ficha["ouro"] = 400
	Economia.contratar_servico("contratar_guarda", g, j)
	r.igual(str(g.ficha.get("companheiro_de", "")), str(j.ficha["id"]), "o guarda vai junto")
	Relogio.minutos += Relogio.mpd() * 1.1
	Economia.fim_dos_contratos(Engine.get_main_loop() as SceneTree)
	r.checar(not g.ficha.has("companheiro_de"), "no outro dia, o contrato acaba")
	var f := Fauna.new()
	f.mundo = m
	f.ligada = false
	m.fauna = f
	m.add_child(f)
	var vend := _pessoa(m, GeradorPessoas.gerar(9, {"idade": 30.0}), Vector3(104, 0, 104))
	vend.ficha["loja"] = "vendedor_animais"
	var antes := Inventario.ouro(j.ficha)
	Economia.contratar_servico("comprar_galinha", vend, j)
	var minha := false
	for n: Node in (Engine.get_main_loop() as SceneTree).get_nodes_in_group("bichos"):
		if (n as Bicho).dono_id() == str(j.ficha["id"]):
			minha = true
	r.checar(minha and Inventario.ouro(j.ficha) < antes, "comprou uma galinha que já é sua")
	_fim(m)
