extends RefCounted
## Fator replay (PLANO_100, parte 17): começos diferentes por esfera, ofício
## e ambição (lugar e kit).

var r: Object


func teste_kit_por_oficio_e_ambicao() -> void:
	var f := GeradorPessoas.gerar(11, {"idade": 20.0, "esfera": "energia"})
	f["profissao"] = "aventureiro"
	f["ambicao_id"] = "vinganca"
	var pl := Comeco.aplicar_kit(f)
	r.igual(str(pl["lugar"]), "estrada", "o aventureiro começa na estrada")
	r.igual(str((f["equip"] as Dictionary).get("arma", "")), "arco_caca", "com o arco na mão")
	var ids: Array = (f["inventario"] as Array).map(func(i: Dictionary) -> String: return str(i["id"]))
	r.checar(ids.has("flecha") and ids.has("faca_arremesso"), "flechas do ofício e facas da vingança")
	var g := GeradorPessoas.gerar(12, {"idade": 20.0, "esfera": "materia"})
	g["profissao"] = "comerciante"
	g["ambicao_id"] = "ordem"
	Comeco.aplicar_kit(g)
	r.igual(int(g["ouro"]), 120, "comerciante que quer fundar uma ordem começa com 80 + 40 de ouro")
	var h := GeradorPessoas.gerar(13, {"idade": 20.0})
	h["profissao"] = "lavrador"
	h["ambicao_id"] = "trono"
	r.igual(str(Comeco.aplicar_kit(h)["lugar"]), "capital", "quem quer o trono começa na capital, qualquer que seja o ofício")
	var todos_ok := true
	for oid: String in (Comeco.regras()["oficios"] as Dictionary):
		var pl2 := Comeco.plano(oid, "")
		for id: String in pl2["equip"]:
			if not Registro.existe("itens", id):
				todos_ok = false
		for par: Array in pl2["itens"]:
			if not Registro.existe("itens", str(par[0])):
				todos_ok = false
	r.checar(todos_ok, "todo item dos kits existe")
	r.checar(Comeco.resumo("ferreiro", "mais_forte").begins_with("Começa numa vila"), "o resumo diz onde começa")


func teste_lugar_pelo_reino_da_esfera() -> void:
	var pov := [
		{"nome": "Aurélia", "reino": "SOL", "tamanho": "capital", "pos": [1000, 1000], "capital": true},
		{"nome": "Liara", "reino": "SOL", "tamanho": "vila", "pos": [1300, 1000]},
		{"nome": "Sorel", "reino": "SOL", "tamanho": "aldeia", "pos": [1200, 1100]},
		{"nome": "Aura", "reino": "SOL", "tamanho": "aldeia", "pos": [1700, 1600]},
		{"nome": "Bastilha de Basalto", "reino": "FER", "tamanho": "capital", "pos": [3000, 1000], "capital": true},
		{"nome": "Dorek", "reino": "FER", "tamanho": "aldeia", "pos": [3200, 1100]},
	]
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	r.igual(str(Comeco.povoado(pov, "SOL", "capital", rng)["nome"]), "Aurélia", "capital de Solária")
	r.igual(str(Comeco.povoado(pov, "SOL", "vila", rng)["nome"]), "Liara", "a vila do reino")
	r.igual(str(Comeco.povoado(pov, "SOL", "longe", rng)["nome"]), "Aura", "a aldeia mais longe da capital")
	r.igual(str(Comeco.povoado(pov, "FER", "aldeia", rng)["reino"]), "FER", "Ferramar começa em Ferramar")
	r.igual(str(Comeco.povoado(pov, "FER", "vila", rng)["reino"]), "FER", "sem vila no reino, fica num povoado do próprio reino")


func teste_comeco_no_mundo_povoado() -> void:
	var m := Mundo.new()
	(Engine.get_main_loop() as SceneTree).root.add_child(m)
	m.montar(1024, 11, {"colinas": 0.1, "montanhas": 0.0, "detalhe": 0.05, "base": 8.0, "costa": 0.98})
	var plano := PovoamentoInicial.planejar(m, {"vilas": 1, "aldeias": 1, "semente": 3})
	var pov: Array = plano.map(func(p: Dictionary) -> Dictionary:
		return {"nome": p["nome"], "reino": p["reino"], "tamanho": p["tamanho"], "capital": bool(p["capital"]), "pos": [(p["centro"] as Vector2).x, (p["centro"] as Vector2).y]})
	var rng := RandomNumberGenerator.new()
	rng.seed = 9
	var f := {"reino": str(plano[0]["reino"]), "comeco": "capital"}
	var pos := Comeco.posicao(m, f, rng, pov)
	var c: Vector2 = plano[0]["centro"]
	r.checar(Vector2(pos.x, pos.z).distance_to(c) < 40.0, "nasce na praça da capital do reino (%.0f m)" % Vector2(pos.x, pos.z).distance_to(c))
	r.checar(m.nivel_agua(pos.x, pos.z) < pos.y, "em terra firme")
	f["comeco"] = "estrada"
	var p2 := Comeco.posicao(m, f, rng, pov)
	r.checar(Vector2(p2.x, p2.z).distance_to(c) > 40.0, "na estrada, fora do povoado")
	m.free()


func teste_construir_jogando() -> void:
	var m := Mundo.new()
	(Engine.get_main_loop() as SceneTree).root.add_child(m)
	m.montar(256, 5, {"colinas": 0.0, "montanhas": 0.0, "detalhe": 0.0, "base": 6.0, "costa": 1.2})
	var pref := Registro.obter("prefabs", "cabana")
	var fases := Obra.custo_fases(pref["pecas"])
	r.checar(not fases[0].is_empty() and not fases[1].is_empty(), "a cabana tem custo no alicerce e nas paredes (%s / %s / %s)" % [Obra.texto_custo(fases[0]), Obra.texto_custo(fases[1]), Obra.texto_custo(fases[2])])
	var pos := Vector3(128, m.altura(128, 128), 128)
	r.igual(Obra.lugar_ok(m, pref, pos, 0.0), "", "chão plano serve")
	var f := GeradorPessoas.gerar(31, {"idade": 25.0})
	f["id"] = "t_construtor"
	var p := Pessoa.new(f)
	p.mundo = m
	m.entidades.add_child(p)
	p.global_position = pos + Vector3(6, 0.1, 0)
	await (Engine.get_main_loop() as SceneTree).process_frame
	var cid := Obra.comecar(m, pref, pos, 0.0, p.ficha)
	var c := m.construcao(cid)
	r.checar(c != null, "a obra aparece no mundo")
	var vivas := func() -> int: return (m.construcao(cid).pecas as Array).filter(func(x: Variant) -> bool: return x != null).size()
	r.igual(vivas.call(), 0, "no começo nada está construído (só a planta)")
	r.checar(c.get_node_or_null("PlantaObra") != null and c.get_node("PlantaObra").get_child_count() > 0, "a planta da fase aparece transparente")
	var msg := Obra.trabalhar(p, cid)
	r.checar(msg.begins_with("Para alicerce faltam"), "sem material, diz o que falta (%s)" % msg)
	for it: String in fases[0]:
		Inventario.dar(p.ficha, it, int(fases[0][it]))
	var tentativas := 0
	while int(Registro.obter("construcoes", cid)["obra"]["fase"]) == 0 and tentativas < 50:
		Obra.trabalhar(p, cid)
		tentativas += 1
	r.igual(int(Registro.obter("construcoes", cid)["obra"]["fase"]), 1, "o alicerce ficou pronto trabalhando (%d vezes)" % tentativas)
	await (Engine.get_main_loop() as SceneTree).process_frame
	r.checar(vivas.call() > 0, "as peças do alicerce aparecem (%d)" % vivas.call())
	r.checar(Obra.lugar_ok(m, pref, pos + Vector3(1, 0, 0), 0.0) != "", "agora o lugar está ocupado")
	for k in 2:
		for it2: String in fases[1 + k]:
			Inventario.dar(p.ficha, it2, int(fases[1 + k][it2]))
	tentativas = 0
	while Registro.obter("construcoes", cid).has("obra") and tentativas < 200:
		Obra.trabalhar(p, cid)
		tentativas += 1
	r.checar(not Registro.obter("construcoes", cid).has("obra"), "a cabana ficou pronta")
	await (Engine.get_main_loop() as SceneTree).process_frame
	r.igual(vivas.call(), (Registro.obter("construcoes", cid)["pecas"] as Array).size(), "todas as peças de pé")
	r.igual(str(Registro.obter("construcoes", cid).get("dono", "")), "t_construtor", "a cabana é de quem construiu")
	# lugar inclinado não serve
	var reg := {}
	PincelTerreno.aplicar(m.dados, "elevar", Vector3(60, 0, 60), 4.0, 30.0, 0.2, 1.0, 0.0, 1.0, reg)
	r.checar(Obra.lugar_ok(m, pref, Vector3(62, m.altura(62, 62), 62), 0.0).contains("inclinado"), "morro não serve")
	Registro.remover("construcoes", cid)
	p.queue_free()
	m.free()
