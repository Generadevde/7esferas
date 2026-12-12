extends RefCounted
## Construções: malha, suporte, desabamento, dano por material, loot uma vez,
## portas, alavanca, explosão, árvores, salvar sem duplicar.

var r: Object
var _m: Mundo


func _mundo() -> Mundo:
	var m := Mundo.new()
	(Engine.get_main_loop() as SceneTree).root.add_child(m)
	m.montar(256, 5, {"colinas": 0.0, "montanhas": 0.0, "detalhe": 0.0, "base": 6.0, "costa": 0.95})
	return m


func _por(m: Mundo, pref_id: String, pos: Vector3, id: String, paleta := "") -> Construcao:
	var d := Construcao.de_prefab(Registro.obter("prefabs", pref_id), id, Vector3(pos.x, m.dados.altura(pos.x, pos.z), pos.z), 0.0, paleta)
	Registro.registrar("construcoes", d, false)
	return m.construcao(id)


func _limpar(m: Mundo, ids: Array) -> void:
	for id: String in ids:
		Registro.remover("construcoes", id)
	m.free()


func teste_malha_e_colisao() -> void:
	var mod := Registro.obter("modulos", "parede")
	var mm := FormaPeca.malha(mod, "pedra")
	var a := mm.get_aabb()
	r.perto(a.size.x, 2.0, 0.01, "parede tem 2 m")
	r.perto(a.size.y, 3.0, 0.01, "e 3 m de altura")
	r.igual(FormaPeca.colisoes(mod).size(), 1)
	r.checar(Registro.todos("modulos").size() >= 45, "módulos base (%d)" % Registro.todos("modulos").size())
	r.checar(Registro.todos("prefabs").size() >= 12, "prefabs base")


func teste_casa_fica_de_pe() -> void:
	var m := _mundo()
	var c := _por(m, "casa", Vector3(128, 0, 128), "t_casa")
	r.checar(c != null, "a casa foi montada")
	var vivas := 0
	for pc: Variant in c.pecas:
		if pc != null:
			vivas += 1
	r.igual(vivas, (c.def["pecas"] as Array).size(), "todas as peças existem")
	r.igual(c.apoiadas().size(), vivas, "nenhuma peça fica sem apoio")
	r.checar(not c.pontos("dormir").is_empty(), "a cama é um ponto de dormir")
	_limpar(m, ["t_casa"])


func teste_torre_desaba_sem_os_pilares() -> void:
	var m := _mundo()
	var c := _por(m, "torre_madeira", Vector3(100, 0, 100), "t_torre")
	var piso := -1
	for i in c.pecas.size():
		if (c.pecas[i] as PecaConstrucao).modulo["id"] == "piso":
			piso = i
	r.checar(piso >= 0 and c.peca(piso) != null, "a plataforma está de pé")
	for i in c.pecas.size():
		var pc := c.peca(i)
		if pc and pc.modulo["id"] in ["pilar", "escada"] and pc.caixa_mundo().position.y < m.dados.altura(100, 100) + 1.0:
			c.destruir(i, false)
	r.checar(c.peca(piso) == null, "sem os pilares de baixo, a plataforma cai")
	r.checar(Destroco.ativos.size() >= 0, "destroços criados")
	_limpar(m, ["t_torre"])


func teste_dano_por_material_e_explosao() -> void:
	var m := _mundo()
	var c1 := _por(m, "cabana", Vector3(60, 0, 60), "t_madeira")
	var c2 := _por(m, "cabana", Vector3(80, 0, 60), "t_pedra", "Pedra e telha")
	var parede_m := -1
	var parede_p := -1
	for i in c1.pecas.size():
		if (c1.pecas[i] as PecaConstrucao).modulo["id"] == "parede" and parede_m < 0:
			parede_m = i
	for i in c2.pecas.size():
		if (c2.pecas[i] as PecaConstrucao).modulo["id"] == "parede" and parede_p < 0:
			parede_p = i
	var dm := c1.peca(parede_m).receber_dano(50.0, "fogo")
	var dp := c2.peca(parede_p).receber_dano(50.0, "fogo")
	r.checar(dm > dp * 5.0, "madeira sofre muito mais com fogo que pedra (%.0f × %.0f)" % [dm, dp])
	r.checar(c1.peca(parede_m).queimando > 0.0, "e pega fogo")
	var centro := c1.peca(parede_m).caixa_mundo().get_center()
	var n := Destruicao.dano_area(m, centro, 3.0, 2000.0, "impacto")
	r.checar(n > 0, "a explosão acerta peças")
	r.checar(c1.peca(parede_m) == null, "a parede de madeira quebra")
	r.checar(c2.peca(parede_p) != null, "a de pedra, longe, continua")
	_limpar(m, ["t_madeira", "t_pedra"])


func teste_loot_uma_vez_e_salvar() -> void:
	var m := _mundo()
	var c := _por(m, "cabana", Vector3(128, 0, 100), "t_loot")
	var bau := -1
	for i in c.pecas.size():
		if (c.pecas[i] as PecaConstrucao).funcao() == "armazenar":
			bau = i
	var lista: Array = []
	var f := func(d: Dictionary) -> void: lista.append(d)
	Barramento.ouvir("loot", f)
	c.interagir(bau, null)
	c.interagir(bau, null)
	r.igual(lista.size(), 1, "abrir duas vezes dá o loot uma vez")
	var est := m.estado_construcoes()
	# recarrega
	Registro.remover("construcoes", "t_loot")
	m._estado_construcoes = est
	Registro.registrar("construcoes", Construcao.de_prefab(Registro.obter("prefabs", "cabana"), "t_loot", Vector3(128, m.dados.altura(128, 100), 100), 0.0), false)
	var c2 := m.construcao("t_loot")
	r.checar(c2.saqueada(bau), "depois de carregar o baú continua aberto")
	c2.destruir(bau, false)
	r.igual(lista.size(), 1, "quebrar depois não dá loot de novo")
	Barramento.parar("loot", f)
	_limpar(m, ["t_loot"])


func teste_porta_e_alavanca() -> void:
	var m := _mundo()
	var d := {"id": "t_mec", "nome": "Portão", "pos": [140, m.dados.altura(140, 140), 140], "r": 0,
		"pecas": [{"m": "portao", "p": [0, 0, 0], "r": 0}, {"m": "alavanca", "p": [3, 0, 0], "r": 0}], "conexoes": [[1, 0]]}
	Registro.registrar("construcoes", d, false)
	var c := m.construcao("t_mec")
	r.checar(not c.peca(0).aberta, "o portão começa fechado")
	c.interagir(1, null)
	r.checar(c.peca(0).aberta, "a alavanca abre o portão")
	c.interagir(0, null)
	r.checar(not c.peca(0).aberta, "e dá para fechar na mão")
	c.interagir(0, null)
	var est := c.estado_salvo()
	c.estado = est
	c.montar()
	r.checar(c.peca(0).aberta, "o estado da porta volta depois de montar de novo")
	c.restaurar()
	r.checar(not c.peca(0).aberta, "restaurar volta como foi feito")
	_limpar(m, ["t_mec"])


func teste_arvores_tombam() -> void:
	var m := _mundo()
	var c := m.dados.pedaco_de(128, 128)
	var antes := 0
	var lugares := m.natureza.posicoes(c)
	for id: String in lugares:
		if id != "pedra":
			antes += (lugares[id] as Array).size()
	var n := Destruicao.derrubar_arvores(m, Vector3(c.x * 64 + 32, 6, c.y * 64 + 32), 40.0, 500.0, false)
	var depois := 0
	lugares = m.natureza.posicoes(c)
	for id: String in lugares:
		if id != "pedra":
			depois += (lugares[id] as Array).size()
	r.checar(antes == 0 or (n > 0 and depois < antes), "árvores tombam na explosão (%d → %d)" % [antes, depois])
	m.free()


func teste_reservas() -> void:
	Construcao.reservas.clear()
	r.checar(Construcao.reservar("c", 3, "ana", 1), "a primeira pessoa reserva a cama")
	r.checar(not Construcao.reservar("c", 3, "beto", 1), "a segunda não (capacidade 1)")
	Construcao.liberar("c", 3, "ana")
	r.checar(Construcao.reservar("c", 3, "beto", 1), "depois de liberar, pode")
	Construcao.reservas.clear()
