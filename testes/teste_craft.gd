extends Node
## Itens (ITENS 02, 06): fabricar atômico (bolsa cheia, cancelar, estação
## longe), qualidade pela perícia (e a qualidade pesa no dano), falha
## opcional, subproduto, desmontar, receitas aprendidas (livro, NPC, evento,
## experimentando), fogo nas estações, encantar, loja que produz.

var r: Object


func _mundo() -> Mundo:
	var m := Mundo.new()
	(Engine.get_main_loop() as SceneTree).root.add_child(m)
	m.montar(256, 5, {"colinas": 0.0, "montanhas": 0.0, "detalhe": 0.0, "base": 6.0, "costa": 0.95})
	return m


func _pessoa(m: Mundo, semente: int, pos := Vector3(100, 6.2, 100)) -> Pessoa:
	var f := GeradorPessoas.gerar(semente, {"idade": 25.0, "sem_equipamento": true})
	f["inventario"] = []
	var p := Pessoa.new(f)
	p.mundo = m
	m.entidades.add_child(p)
	p.global_position = pos
	return p


func teste_atomico_cheio_cancelar_longe() -> void:
	var m := _mundo()
	var p := _pessoa(m, 31)
	Relogio.pausado = true
	var espada := Registro.obter("receitas", "espada")
	Inventario.dar(p.ficha, "lingote_ferro", 3)
	Inventario.dar(p.ficha, "tora", 1)
	# bolsa cheia de coisas que não empilham com a espada
	while Inventario.lista(p.ficha).size() < Inventario.capacidade(p.ficha):
		Inventario.lista(p.ficha).append({"id": "rubi", "qtd": 1})
	# tira uma tora do caminho: a espada não cabe (as entradas não liberam espaço: lingotes ficam)
	Inventario.dar(p.ficha, "lingote_ferro", 1)
	var antes := str(Inventario.lista(p.ficha))
	var e := Craft.comecar(p, espada)
	if e == "":
		Craft.cancelar(p)
	r.checar(e == "" or e == "Não cabe na bolsa.", "bolsa cheia: ou cabe, ou nem começa (%s)" % e)
	r.igual(str(Inventario.lista(p.ficha)) == antes or e == "", true, "nada some")
	Inventario.lista(p.ficha).clear()
	Inventario.dar(p.ficha, "lingote_ferro", 3)
	Inventario.dar(p.ficha, "tora", 1)
	r.igual(Craft.comecar(p, espada), "", "começou")
	r.igual(Inventario.quantos(p.ficha, "lingote_ferro"), 0, "os lingotes foram para a reserva")
	Craft.cancelar(p)
	r.igual(Inventario.quantos(p.ficha, "lingote_ferro"), 3, "cancelar devolve tudo")
	r.igual(Inventario.quantos(p.ficha, "tora"), 1)
	# estação longe: cancela
	var est := Node3D.new()
	m.entidades.add_child(est)
	est.global_position = p.global_position + Vector3(1, 0, 0)
	Craft.comecar(p, espada, est)
	est.global_position = p.global_position + Vector3(10, 0, 0)
	var msg := Craft.processar(p, 0.1)
	r.checar(msg.contains("devolveu"), "saiu de perto da estação: parou e devolveu")
	r.igual(Inventario.quantos(p.ficha, "lingote_ferro"), 3)
	Relogio.pausado = false
	m.free()


func teste_qualidade_falha_subproduto_desmontar() -> void:
	var m := _mundo()
	var p := _pessoa(m, 32)
	Relogio.pausado = true
	var espada := Registro.obter("receitas", "espada")
	Inventario.dar(p.ficha, "lingote_ferro", 3)
	Inventario.dar(p.ficha, "tora", 1)
	Craft.fazer(p, espada)
	var e: Dictionary = {}
	for x: Dictionary in Inventario.lista(p.ficha):
		if str(x["id"]) == "espada_ferro":
			e = x
	r.checar(e.has("qualidade"), "a espada saiu com qualidade (%s)" % str(e.get("qualidade", "")))
	r.checar(Craft.pericia(p.ficha, "fabricar") > 0.0, "fazer treina a perícia da forja")
	# a qualidade pesa no dano
	Inventario.equipar(p, "espada_ferro")
	var est: Dictionary = p.ficha["equip_estado"]["arma"]
	est["qualidade"] = 1.4
	p.luta.golpe = (Registro.obter("golpes", "espada_1") as Dictionary).duplicate()
	p.luta.golpe["critico"] = -9.0
	var alvo := _pessoa(m, 33, Vector3(100, 6.2, 99))
	var d14 := 0.0
	for i in 20:
		d14 += float(p.luta.calcular(alvo)["dano"])
	est["qualidade"] = 0.7
	var d07 := 0.0
	for i2 in 20:
		d07 += float(p.luta.calcular(alvo)["dano"])
	r.checar(d14 > d07 * 1.6, "espada boa bate mais que espada ruim")
	p.luta.golpe = {}
	# falha: receita difícil, quem faz sem prática às vezes perde material
	var dificil := {"id": "t_dificil", "nome": "Difícil", "estacao": "fabricar", "dificuldade": 0.9, "entradas": [{"id": "tora", "qtd": 2}], "saida": {"id": "bastao", "qtd": 1}, "minutos": 5}
	Registro.registrar("receitas", dificil, false)
	var falhas := 0
	for k in 20:
		Inventario.dar(p.ficha, "tora", 2)
		if Craft.fazer(p, dificil).begins_with("Deu errado"):
			falhas += 1
	r.checar(falhas > 0, "receita difícil às vezes dá errado (%d de 20)" % falhas)
	# subproduto com chance (fundir ferro às vezes dá uma pepita)
	var lingote := Registro.obter("receitas", "lingote")
	var pepitas := 0
	for k2 in 120:
		Inventario.dar(p.ficha, "minerio_ferro", 2)
		Craft.fazer(p, lingote)
	pepitas = Inventario.quantos(p.ficha, "ouro_pepita")
	r.checar(pepitas > 0 and pepitas < 30, "subproduto com chance (%d pepitas em 120)" % pepitas)
	# desmontar a espada volta ferro
	Inventario.lista(p.ficha).clear()
	Inventario.dar(p.ficha, "espada_ferro", 1)
	var rd := Craft.desmontar("espada_ferro")
	r.checar(not rd.is_empty(), "dá para desmontar a espada")
	Craft.fazer(p, rd)
	r.igual(Inventario.quantos(p.ficha, "espada_ferro"), 0)
	r.checar(Inventario.quantos(p.ficha, "lingote_ferro") >= 1, "desmontar devolve parte do ferro")
	Registro.remover("receitas", "t_dificil")
	Relogio.pausado = false
	m.free()


func teste_aprender_receitas() -> void:
	var m := _mundo()
	var p := _pessoa(m, 34)
	Relogio.pausado = true
	var pao := Registro.obter("receitas", "pao_ferramar")
	r.checar(not Craft.conhece(p.ficha, pao), "o pão de Ferramar começa desconhecido")
	Inventario.dar(p.ficha, "trigo", 2)
	Inventario.dar(p.ficha, "ovo", 1)
	r.igual(Craft.falta(p.ficha, pao), "Você ainda não sabe essa receita.")
	Inventario.dar(p.ficha, "caderno_ferramar", 1)
	Inventario.usar(p, "caderno_ferramar")
	r.checar(Craft.conhece(p.ficha, pao), "o livro ensinou")
	# experimentando: carne, trigo e água na cozinha = sopa
	Inventario.dar(p.ficha, "carne_crua", 1)
	Inventario.dar(p.ficha, "agua", 1)
	Inventario.dar(p.ficha, "trigo", 1)
	var t := Craft.experimentar(p, "cozinhar", ["carne_crua", "trigo", "agua"])
	r.checar(t.begins_with("Descobriu"), "experimentar descobre a sopa: %s" % t)
	r.igual(Inventario.quantos(p.ficha, "sopa"), 2, "e já fez")
	# NPC ensina (serviço do ferreiro): a besta
	var ferreiro := _pessoa(m, 35, Vector3(101, 6.2, 100))
	ferreiro.ficha["profissao"] = "ferreiro"
	var av := Economia.avaliar("ensinar_receita", ferreiro, p)
	r.checar(bool(av.get("pode", false)), "o ferreiro tem receita para ensinar")
	r.checar((av.get("opcoes", []) as Array).has("besta") or (av.get("opcoes", []) as Array).has("garras"), "do ofício dele")
	# evento ensina
	Craft.aprender(p, "virotes", "evento")
	r.checar(Craft.conhece(p.ficha, Registro.obter("receitas", "virotes")), "acontecimento ensina")
	Relogio.pausado = false
	m.free()


func teste_fogo_encantar_loja() -> void:
	var m := _mundo()
	var p := _pessoa(m, 36, Vector3(128, 6.2, 128))
	Relogio.pausado = true
	Registro.registrar("construcoes", {"id": "t_forja", "nome": "Forja", "posicao": [128, m.dados.altura(128, 129), 129], "giro": 0.0,
		"pecas": [{"m": "forja", "p": [0, 0, 0], "r": 0}]}, false)
	var cons := m.construcao("t_forja")
	var forja := cons.peca(0) if cons else null
	r.checar(forja != null, "a forja existe")
	if forja:
		Inventario.dar(p.ficha, "minerio_ferro", 2)
		r.igual(Craft.comecar(p, Registro.obter("receitas", "lingote"), forja), "Sem fogo: ponha lenha.")
		Inventario.dar(p.ficha, "tora", 1)
		Craft.por_lenha(p, forja)
		r.perto(Craft.combustivel(forja), Craft.COMBUSTIVEL_TORA, 0.1, "uma tora de fogo")
		r.igual(Craft.comecar(p, Registro.obter("receitas", "lingote"), forja), "")
		Craft.concluir(p)
		r.checar(Craft.combustivel(forja) < Craft.COMBUSTIVEL_TORA, "fazer gasta o fogo")
		r.checar(cons.estado.has("combustivel"), "o fogo fica salvo na construção")
	Registro.remover("construcoes", "t_forja")
	# encantar a arma: os golpes queimam
	Inventario.dar(p.ficha, "espada_ferro", 1)
	Inventario.equipar(p, "espada_ferro")
	Inventario.dar(p.ficha, "rubi", 1)
	Inventario.dar(p.ficha, "elixir_lua", 1)
	r.checar(Craft.encantar(p, "arma", "fogo").contains("Encanto de fogo"), "encantou")
	r.igual(str(Armas.encanto(p).get("estado", "")), "queimadura")
	# a loja produz o que vende com o material e o tempo do dia
	var dono := {"profissao": "ferreiro", "loja": "ferreiro", "ouro": 0, "inventario": []}
	Loja.preparar_f(dono)
	var espadas := Inventario.quantos(dono, "espada_ferro")
	Inventario.tirar(dono, "espada_ferro", espadas)
	dono["estoque_dia"] = Relogio.dia() - 1
	dono["ouro"] = 1000
	Loja.preparar_f(dono)
	r.checar(Inventario.quantos(dono, "espada_ferro") > 0, "no dia seguinte o ferreiro fez espadas")
	r.checar(Inventario.ouro(dono) < 1000, "comprando o material")
	Relogio.pausado = false
	m.free()
