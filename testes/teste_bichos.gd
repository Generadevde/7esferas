extends RefCounted
## Etapa 8 (bichos): corpo por peças, os 12 comuns, fuga, caça, morte sem
## crime e com loot, domesticação, produção, montaria e a fauna do mundo.

var r: Object


func _arvore() -> SceneTree:
	return Engine.get_main_loop() as SceneTree


func _mundo() -> Mundo:
	var m := Mundo.new()
	_arvore().root.add_child(m)
	m.montar(256, 5, {"colinas": 0.0, "montanhas": 0.0, "detalhe": 0.0, "base": 6.0, "costa": 0.95})
	return m


func _bicho(m: Mundo, esp: String, pos: Vector3, extra := {}, seed_ := 1) -> Bicho:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_
	var f := Bicho.nova_ficha(esp, rng, extra)
	f["idade"] = 5.0
	var b := Bicho.new(f)
	b.mundo = m
	m.entidades.add_child(b)
	pos.y = m.altura(pos.x, pos.z) + 0.1
	b.global_position = pos
	var ia := ControleIA.new(b)
	b.add_child(ia)
	var mb := MenteBicho.new(b)
	b.add_child(mb)
	ia.mente_bicho = mb
	m.terreno.ancoras.append(b)
	return b


func _pessoa(m: Mundo, pos: Vector3, jog := false) -> Pessoa:
	var p := Pessoa.new(GeradorPessoas.gerar(77, {"idade": 30.0}))
	p.mundo = m
	p.eh_jogador = jog
	m.entidades.add_child(p)
	pos.y = m.altura(pos.x, pos.z) + 0.1
	p.global_position = pos
	m.terreno.ancoras.append(p)
	return p


func _esperar(seg: float) -> void:
	var t := 0.0
	while t < seg:
		await _arvore().physics_frame
		t += 1.0 / 60.0


func teste_doze_especies_montam() -> void:
	var ids := ["galinha", "vaca", "ovelha", "cabra", "porco", "cavalo", "burro", "cao", "gato", "lobo", "urso", "aguia"]
	var rng := RandomNumberGenerator.new()
	for id: String in ids:
		var e := Registro.obter("especies", id)
		r.checar(not e.is_empty() and bool(e.get("bicho", false)), "espécie %s existe" % id)
		var c := CorpoBicho.criar_bicho(e, Bicho.nova_ficha(id, rng))
		for a: String in ["parado", "andar", "trotar", "correr", "comer", "deitado", "morrer", "morder", "nadar"]:
			if not c.anim.has_animation(a):
				r.checar(false, "%s tem %s" % [id, a])
		r.checar(c.perna_total > 0.05 and c.altura_total > c.perna_total, "%s tem pernas e corpo" % id)
		c.free()
	var ag := CorpoBicho.criar_bicho(Registro.obter("especies", "aguia"), Bicho.nova_ficha("aguia", rng))
	r.checar(ag.anim.has_animation("voar") and ag.anim.has_animation("planar"), "águia voa")
	ag.free()


func teste_tamanho_e_golpe_da_especie() -> void:
	var m := _mundo()
	var g := _bicho(m, "galinha", Vector3(100, 0, 100))
	var v := _bicho(m, "vaca", Vector3(110, 0, 100))
	await _esperar(0.1)
	var fg := (g.get_node("Forma") as CollisionShape3D).shape as CapsuleShape3D
	var fv := (v.get_node("Forma") as CollisionShape3D).shape as CapsuleShape3D
	r.checar(fg.height < 0.6 and fv.height > 1.1, "galinha pequena (%.2f), vaca grande (%.2f)" % [fg.height, fv.height])
	r.igual(g.luta._primeiro("soco"), "bicada", "galinha bica")
	r.igual(v.luta._primeiro("soco"), "investida", "vaca investe")
	r.checar(v.atributos.valor("vida_max") > g.atributos.valor("vida_max") * 5.0, "atributos da espécie")
	m.free()


func teste_presa_foge_de_quem_chega() -> void:
	var m := _mundo()
	var g := _bicho(m, "galinha", Vector3(100, 0, 100))
	var p := _pessoa(m, Vector3(104, 0, 100))
	await _esperar(0.2)
	var mb := g.get_node("MenteBicho") as MenteBicho
	mb._decidir()
	r.checar(mb.acao != "fugir", "parado a 4 m, ela não liga")
	p.global_position.x = 102.0
	mb._decidir()
	r.igual(mb.acao, "fugir", "a galinha foge de quem chega perto")
	var d0 := g.global_position.distance_to(p.global_position)
	await _esperar(1.5)
	r.checar(g.global_position.distance_to(p.global_position) > d0 + 0.5, "e se afasta")
	m.free()


func teste_lobo_caca_ovelha_e_come() -> void:
	var m := _mundo()
	var o := _bicho(m, "ovelha", Vector3(100, 0, 100))
	var l := _bicho(m, "lobo", Vector3(108, 0, 100))
	l.ficha["fome"] = 20.0
	l.atributos.base["forca"] = 60.0
	l.atributos._mudou()
	o.atributos.vida = 8.0
	var ml := l.get_node("MenteBicho") as MenteBicho
	ml._decidir()
	r.igual(ml.acao, "cacar", "com fome, o lobo caça")
	r.checar(ml.presa == o, "a presa é a ovelha")
	var t := 0.0
	while o.viva() and t < 20.0:
		await _esperar(0.25)
		t += 0.25
	r.checar(not o.viva(), "pegou a ovelha (%.1f s)" % t)
	ml._decidir()
	r.igual(ml.acao, "comer_presa", "depois come")
	m.free()


func teste_matar_bicho_nao_e_crime_e_deixa_carne() -> void:
	var m := _mundo()
	Registro.registrar("regioes", {"id": "t_reino_b", "nome": "T", "reino": "SOL", "area": [[0, 0], [256, 0], [256, 256], [0, 256]]}, false)
	var p := _pessoa(m, Vector3(100, 0, 100))
	var testemunha := _pessoa(m, Vector3(104, 0, 100))
	var v := _bicho(m, "porco", Vector3(101, 0, 100))
	v.receber_golpe({"dano": 5.0, "de": p, "dir": Vector3.FORWARD})
	v.receber_dano(9999.0, p)
	await _esperar(0.1)
	r.checar(not v.viva(), "o porco morreu")
	r.checar(m.sociedade.procurado(p).is_empty(), "caçar não é crime")
	var achou := false
	for n: Node in _arvore().get_nodes_in_group("itens_no_chao"):
		var ic := n as ItemNoChao
		if ic.global_position.distance_to(v.global_position) < 2.0 and str(ic.estado()).contains("carne_crua"):
			achou = true
	r.checar(achou, "deixou carne no chão")
	r.checar(testemunha.viva(), "(a testemunha só olhou)")
	Registro.remover("regioes", "t_reino_b")
	m.free()


func teste_domesticar_dando_comida() -> void:
	var m := _mundo()
	var p := _pessoa(m, Vector3(100, 0, 100), true)
	var c := _bicho(m, "cavalo", Vector3(101.5, 0, 100))
	Inventario.dar(p.ficha, "trigo", 10)
	r.checar(c.alimentar(p, "tora").contains("não come"), "só come o que a espécie come")
	var vezes := int((c.especie["domesticacao"] as Dictionary)["vezes"])
	for i in vezes:
		c.dom()["ultima"] = -99999.0
		c.alimentar(p, "trigo")
		if i == 0:
			r.igual(str(c.dom()["estado"]), "habituado", "primeira vez: se acostuma")
			var mb := c.get_node("MenteBicho") as MenteBicho
			r.checar(not mb._assusta(p), "já não tem medo de quem deu comida")
	r.igual(c.dono_id(), str(p.ficha["id"]), "virou seu")
	r.igual(str(c.ficha["ordem"]), "seguir", "e segue você")
	r.checar(Inventario.quantos(p.ficha, "trigo") == 10 - vezes, "a comida saiu da bolsa")
	var lobo := _bicho(m, "lobo", Vector3(130, 0, 130))
	Inventario.dar(p.ficha, "carne_crua", 1)
	r.checar(lobo.alimentar(p, "carne_crua").contains("não come") or lobo.dono_id() == "", "lobo não vira de ninguém")
	m.free()


func teste_producao_leite_la_e_ovo() -> void:
	var m := _mundo()
	var p := _pessoa(m, Vector3(100, 0, 100), true)
	var o := _bicho(m, "ovelha", Vector3(102, 0, 100))
	r.igual(o.colheita(), "tosquiar", "ovelha com lã")
	r.checar(o.colher(p).contains("não confia"), "selvagem não deixa")
	o.dom()["conhecidos"] = [str(p.ficha["id"])]
	o.colher(p)
	r.igual(Inventario.quantos(p.ficha, "la"), 2, "tosquiou 2 lãs")
	r.igual(o.colheita(), "", "e só daqui a 3 dias")
	r.checar(not ((o.corpo as CorpoBicho).pivos["La"] as Node3D).visible, "a lã some do corpo")
	var g := _bicho(m, "galinha", Vector3(110, 0, 110))
	g.ficha["fome"] = 90.0
	g.produzir_sozinho()
	await _esperar(0.05)
	var ovos := 0
	for n: Node in _arvore().get_nodes_in_group("itens_no_chao"):
		if str((n as ItemNoChao).estado()).contains("\"ovo\""):
			ovos += 1
	r.igual(ovos, 1, "a galinha botou um ovo")
	g.produzir_sozinho()
	await _esperar(0.05)
	var ovos2 := 0
	for n2: Node in _arvore().get_nodes_in_group("itens_no_chao"):
		if str((n2 as ItemNoChao).estado()).contains("\"ovo\""):
			ovos2 += 1
	r.igual(ovos2, 1, "um por dia")
	m.free()


func teste_montar_com_sela() -> void:
	var m := _mundo()
	var p := _pessoa(m, Vector3(100, 0, 100), true)
	var c := _bicho(m, "cavalo", Vector3(102, 0, 100))
	c.dom()["dono"] = str(p.ficha["id"])
	r.checar(c.pode_montar(p).contains("sela"), "sem sela não monta")
	r.checar(Inventario.equipar(p, "sela") != "" or Inventario.quantos(p.ficha, "sela") == 0, "a sela não vai na pessoa")
	c.ficha["equip"] = {"sela": "sela"}
	r.igual(c.pode_montar(p), "", "com sela, o dono monta")
	p.montar(c)
	r.igual(p.estado, "montado", "montado")
	var x0 := c.global_position
	p.querer_dir = Vector3(0, 0, -1)
	p.querer_correr = true
	await _esperar(2.0)
	r.checar(c.global_position.distance_to(x0) > 6.0, "o cavalo leva (%.1f m)" % c.global_position.distance_to(x0))
	r.checar(p.global_position.distance_to(c.global_position) < 2.0, "e a pessoa vai junto")
	p.desmontar()
	r.igual(p.estado, "normal", "desmontou")
	r.checar(c.cavaleiro == null, "o cavalo ficou livre")
	m.free()


func teste_fauna_por_bioma_e_salva() -> void:
	var m := _mundo()
	var f := Fauna.new()
	f.mundo = m
	m.add_child(f)
	f.ligada = false
	for cx in 2:
		for cz in 2:
			f.gerar_celula(cx, cz)
	r.checar(f.registros.size() > 0, "gerou bichos (%d)" % f.registros.size())
	var biomas_ok := true
	for id: String in f.registros:
		var fi: Dictionary = f.registros[id]
		var e := Registro.obter("especies", str(fi["especie"]))
		var p: Array = fi["posicao"]
		var bi := str(m.dados.bioma_em(float(p[0]), float(p[2])).get("id", ""))
		if not (e.get("biomas", []) as Array).has(bi) and Vector2(float(p[0]), float(p[2])).distance_to(Vector2(64, 64)) > 400.0:
			biomas_ok = false
	r.checar(biomas_ok, "cada espécie no seu bioma")
	var antes := f.registros.size()
	var f2 := Fauna.new()
	f2.mundo = m
	m.add_child(f2)
	f2.ligada = false
	f2.celulas = f.estado()["celulas"].duplicate(true)
	f2.registros = (f.estado()["bichos"] as Dictionary).duplicate(true)
	f2._gerar_celulas(Vector3(64, 0, 64))
	r.checar(f2.registros.size() >= antes, "salvo não gera de novo por cima")
	# filhote: bando que perdeu bicho ganha um com o tempo
	var gid := ""
	for k: String in f.celulas:
		for g: String in (f.celulas[k]["grupos"] as Dictionary):
			if int(f.celulas[k]["grupos"][g]["n"]) >= 2:
				gid = g
	if gid != "":
		var membros := f.registros.keys().filter(func(i: String) -> bool: return str(f.registros[i].get("grupo", "")) == gid)
		f.registros[membros[0]]["estado"] = "morto"
		var n0 := f.registros.size()
		f._novo_dia(Relogio.dia() + Fauna.DIAS_FILHOTE + 1)
		r.igual(f.registros.size(), n0 + 1, "nasceu um filhote no bando")
	m.free()


func teste_fauna_fantastica_e_chefe() -> void:
	var fant := Registro.todos("especies").filter(func(e: Dictionary) -> bool: return bool(e.get("fantastico", false)))
	r.igual(fant.size(), 12, "os 12 exemplos da fauna fantástica")
	r.checar(fant.all(func(e: Dictionary) -> bool: return not bool(e.get("comum", true))), "não nascem sozinhos no mundo")
	var m := _mundo()
	var dr := _bicho(m, "dracono", Vector3(100, 6, 100))
	dr.estados.por("queimadura")
	r.checar(not dr.estados.tem("queimadura"), "o dracono não queima")
	var cervo := _bicho(m, "cervo_luminoso", Vector3(110, 6, 100))
	r.checar(cervo.conjurador.conhecidas().has("circulo_de_regeneracao"), "o cervo luminoso usa magia de cura (o mesmo conjurador)")
	var dragao := _bicho(m, "dragao_de_tempestade", Vector3(130, 6, 100))
	r.checar(dragao.ficha.has("chefe"), "o dragão de tempestade é chefe")
	var fases: Array = []
	var ouvir := func(d: Dictionary) -> void: fases.append(d)
	Barramento.ouvir("chefe_fase", ouvir)
	var p := _pessoa(m, Vector3(140, 6, 100))
	var vm := dragao.atributos.valor("vida_max")
	dragao.receber_dano(vm * 0.45, p, "magia")
	r.igual(fases.size(), 1, "passou de 60%: primeira fase")
	dragao.receber_dano(vm * 0.05, p, "magia")
	r.igual(fases.size(), 1, "a mesma fase não repete")
	dragao.receber_dano(vm * 0.25, p, "magia")
	r.igual(fases.size(), 2, "passou de 30%: segunda fase")
	r.igual(int(dragao.ficha.get("chefe_fase", 0)), 2, "a fase fica na ficha (vai no save)")
	Barramento.parar("chefe_fase", ouvir)
	for n: Node in m.get_children():
		if n is PoderGlobal:
			for id: String in (n as PoderGlobal).ativos.keys():
				(n as PoderGlobal).terminar(id)
	m.free()
