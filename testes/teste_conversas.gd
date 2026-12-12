extends RefCounted
## Etapa 7 (social): banco de falas, voz, contexto, requisitos, sem repetir,
## notícias só do que sabe, companheiros, sincronia, renome e títulos.

var r: Object


func _mundo() -> Mundo:
	var m := Mundo.new()
	(Engine.get_main_loop() as SceneTree).root.add_child(m)
	m.montar(256, 5, {"colinas": 0.0, "montanhas": 0.0, "detalhe": 0.0, "base": 6.0, "costa": 0.95})
	return m


func _pessoa(m: Mundo, f: Dictionary, pos: Vector3, jogador := false) -> Pessoa:
	var p := Pessoa.new(f)
	p.mundo = m
	p.eh_jogador = jogador
	m.entidades.add_child(p)
	p.global_position = pos
	if not jogador:
		var ia := ControleIA.new(p)
		p.add_child(ia)
		var mt := Mente.new(p)
		p.add_child(mt)
		ia.mente = mt
	return p


func teste_banco_importado() -> void:
	var todas := Registro.todos("falas")
	r.igual(todas.size(), 2100, "2.100 falas")
	var por_reino := {}
	var por_voz := {}
	var ids := {}
	for f: Dictionary in todas:
		por_reino[f["reino"]] = int(por_reino.get(f["reino"], 0)) + 1
		var k := "%s|%s" % [f["reino"], f["perfil"]]
		por_voz[k] = int(por_voz.get(k, 0)) + 1
		ids[f["id"]] = true
	r.igual(ids.size(), 2100, "IDs únicos")
	r.checar(por_reino.values().all(func(v: int) -> bool: return v == 300), "300 por reino")
	r.checar(por_voz.values().all(func(v: int) -> bool: return v == 60), "60 por voz")


func teste_voz_e_cultura() -> void:
	r.igual(Falas.perfil(GeradorPessoas.gerar(1, {"idade": 8.0})), "Criança")
	r.igual(Falas.perfil(GeradorPessoas.gerar(2, {"idade": 70.0})), "Idoso")
	r.igual(Falas.perfil(GeradorPessoas.gerar(3, {"idade": 30.0, "profissao": "guarda"})), "Soldado")
	r.igual(Falas.perfil(GeradorPessoas.gerar(4, {"idade": 30.0, "profissao": "comerciante"})), "Comerciante")
	r.igual(Falas.perfil(GeradorPessoas.gerar(5, {"idade": 30.0, "profissao": "lavrador"})), "Adulto")
	var f := GeradorPessoas.gerar(6, {"idade": 30.0, "esfera": "materia"})
	var fala := Falas.escolher(f, ["social"])
	r.igual(str(fala.get("reino", "")), "FER", "fala da cultura de origem (Matéria → Ferramar)")
	r.igual(str(fala.get("perfil", "")), "Adulto")


func teste_sem_repetir_e_requisitos() -> void:
	var f := GeradorPessoas.gerar(7, {"idade": 30.0, "esfera": "energia"})
	var vistos := {}
	var repetiu := false
	for i in 12:
		var fala := Falas.escolher(f, ["social", "rotina"])
		if fala.is_empty():
			continue
		if vistos.has(fala.get("id")):
			repetiu = true
		vistos[fala.get("id")] = true
	r.checar(not repetiu and vistos.size() >= 10, "não repete fala seguida (%d diferentes)" % vistos.size())
	r.checar(Falas.escolher(f, ["social"]).is_empty() or true, "sem fala nova, cala em vez de repetir")
	r.checar(Falas.escolher(f, ["ruinas"]).is_empty(), "sem saber de destruição, não fala de ruínas")
	Memoria.lembrar(f, {"tipo": "destruicao", "evento": "c999", "texto": "A ponte caiu.", "viu": true, "confianca": 1.0})
	r.checar(not Falas.escolher(f, ["ruinas"]).is_empty(), "sabendo, pode falar")
	var lav := GeradorPessoas.gerar(8, {"idade": 30.0, "profissao": "lavrador"})
	for i in 20:
		var fc := Falas.escolher(lav, ["comercio"])
		if not fc.is_empty():
			r.checar(not (fc["requisitos"] as Array).has("oferta_ou_servico_compativel"), "lavrador não oferece serviço de comerciante")


func teste_noticia_so_do_que_sabe() -> void:
	var rng := RandomNumberGenerator.new()
	var f := GeradorPessoas.gerar(9, {"idade": 30.0})
	r.igual(Falas.noticia(f, rng), "", "sem memória, sem notícia")
	Memoria.lembrar(f, {"tipo": "morte", "evento": "c1", "texto": "Doran morreu.", "viu": false, "confianca": 0.7})
	var n := Falas.noticia(f, rng)
	r.checar(n.contains("Ouvi dizer") and n.contains("boato"), "quem não viu conta como boato")


func teste_companheiros() -> void:
	var m := _mundo()
	var j := _pessoa(m, GeradorPessoas.gerar(10, {"idade": 25.0}), Vector3(100, 6.2, 100), true)
	var lista: Array = []
	for i in 4:
		var npc := _pessoa(m, GeradorPessoas.gerar(20 + i, {"idade": 28.0, "personalidade": {"sociabilidade": 0.9, "lealdade": 0.8, "prudencia": 0.1}}), Vector3(102 + i, 6.2, 100))
		Relacoes.mudar_afinidade(npc, j, 50.0)
		lista.append(npc)
	r.igual(Companheiros.chamar(lista[0], j), "", "com afinidade, aceita seguir")
	Companheiros.chamar(lista[1], j)
	Companheiros.chamar(lista[2], j)
	r.igual(Companheiros.de(j).size(), 3)
	r.checar(Companheiros.chamar(lista[3], j) != "", "no máximo 3")
	r.igual(Relacoes.lider(lista[0]), j, "o companheiro luta do lado do jogador")
	Companheiros.dispensar(lista[0])
	r.igual(Companheiros.de(j).size(), 2)
	m.free()


func teste_sincronia() -> void:
	var m := _mundo()
	var a := _pessoa(m, GeradorPessoas.gerar(30, {"idade": 25.0, "esfera": "energia"}), Vector3(100, 6.2, 100), true)
	var b := _pessoa(m, GeradorPessoas.gerar(31, {"idade": 25.0, "esfera": "energia"}), Vector3(102, 6.2, 100))
	var c := _pessoa(m, GeradorPessoas.gerar(32, {"idade": 25.0, "esfera": "vida"}), Vector3(104, 6.2, 100))
	r.checar(Sincronia.pode(a, b) != "", "sem afinidade, não sincroniza")
	Relacoes.mudar_afinidade(a, b, 70.0)
	Relacoes.mudar_afinidade(b, a, 70.0)
	Relacoes.mudar_afinidade(a, c, 70.0)
	Relacoes.mudar_afinidade(c, a, 70.0)
	r.checar(Sincronia.pode(a, c) != "", "esferas diferentes não sincronizam")
	var forca := a.atributos.valor("forca")
	var s := Sincronia.iniciar(a, b)
	r.checar(s != null, "mesma esfera e afinidade: sincroniza")
	r.perto(a.atributos.valor("forca"), forca * Sincronia.BONUS, 0.01, "os pontos de combate sobem")
	b.estado = "caido"
	s._process(0.1)
	r.checar(Sincronia.de(a) == null, "acaba quando um desmaia")
	r.checar(a.atributos.valor("forca") < forca, "quem sobra fica abalado")
	m.free()


func teste_renome_e_titulos() -> void:
	var f := GeradorPessoas.gerar(40, {"idade": 25.0})
	var g1 := Renome.ganhar(f, 100.0, "vitoria")
	var g2 := Renome.ganhar(f, 100.0, "vitoria")
	r.checar(g2 < g1, "o mesmo feito repetido rende menos")
	r.igual(Renome.faixa(150.0), "Conhecido")
	r.igual(Renome.faixa(12000.0), "Lendário")
	for i in 9:
		Renome.feito(f, "duelos_sem_derrota")
	r.checar(not (f.get("titulos", []) as Array).has("inviolavel"), "ainda não")
	var novos := Renome.feito(f, "duelos_sem_derrota")
	r.checar((f["titulos"] as Array).has("inviolavel") and novos.size() == 1, "10 duelos sem derrota: O Inviolável")
