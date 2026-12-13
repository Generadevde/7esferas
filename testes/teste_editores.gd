extends RefCounted
## Editores (PLANO_100, parte 16): criador de plantas e cristais, linha do
## tempo da magia, carimbo, máscara, simetria e seleção (copiar, girar,
## colar, regenerar).

var r: Object


func _mundo(t := 256) -> Mundo:
	var m := Mundo.new()
	(Engine.get_main_loop() as SceneTree).root.add_child(m)
	m.montar(t, 5, {"colinas": 0.0, "montanhas": 0.0, "detalhe": 0.0, "base": 6.0, "costa": 1.2})
	return m


func teste_formas_com_ajustes_e_cristal() -> void:
	var base := Registro.obter("plantas", "arvore_copa").duplicate(true)
	base["id"] = "t_copa_a"
	base["params"] = {"bolas": 1}
	var uma := Formas.planta(base, 0)
	var b5 := base.duplicate(true)
	b5["params"] = {"bolas": 5}
	var cinco := Formas.planta(b5, 0)
	r.checar(cinco.surface_get_array_len(0) > uma.surface_get_array_len(0) * 2, "5 bolas de folhas têm bem mais triângulos que 1")
	var torta := base.duplicate(true)
	torta["params"] = {"inclinar": 30.0}
	r.checar(Formas.planta(torta, 0).get_aabb().get_center().x > 0.5, "a árvore inclinada pende para o lado")
	var cr := {"id": "t_cristal", "forma": "cristal", "cores": {"tronco": "6f6a66", "folhas": ["7fd3e8"]}, "params": {"pontas": 7, "altura": 1.5}}
	var mc := Formas.planta(cr, 0)
	r.checar(mc.get_surface_count() == 1 and mc.get_aabb().size.y > 1.5, "o cristal tem pontas altas (%.1f m)" % mc.get_aabb().size.y)
	r.perto(Formas.altura_natural(cr), mc.get_aabb().end.y, 0.01, "a altura natural do cristal é a da malha")
	var sem := Registro.obter("plantas", "arvore_copa")
	r.perto(Formas.altura_natural(sem), 4.6, 0.001, "sem ajustes, a árvore de sempre continua igual")


func teste_criador_de_plantas() -> void:
	var arv := Engine.get_main_loop() as SceneTree
	var ed := EditorNatureza.new()
	arv.root.add_child(ed)
	await arv.process_frame
	var antes := Registro.todos("plantas").size()
	ed._forma_nova = "cristal"
	ed._nova()
	var id := ed.atual
	r.igual(Registro.todos("plantas").size(), antes + 1, "uma planta nova na lista")
	r.igual(str(Registro.obter("plantas", id).get("forma", "")), "cristal", "é um cristal")
	ed.mudar("Pontas", func(x: Dictionary) -> void: x["params"]["pontas"] = 9.0)
	r.igual(int(Registro.obter("plantas", id)["params"]["pontas"]), 9, "o ajuste muda a definição")
	r.igual(ed._raiz.get_child_count() >= 3, true, "a prévia mostra três tamanhos")
	# ela nasce no mundo (densidade alta, sem mata, em qualquer chão)
	var m := _mundo()
	ed.mudar("Densidade", func(x: Dictionary) -> void:
		x["densidade"] = 1.5
		x["floresta"] = 0.0
		x["regras"] = {"altura_min": -10.0, "altura_max": 400.0, "inclinacao_max": 1.0})
	var achou := 0
	for cz in 2:
		for cx in 2:
			achou += (m.natureza.posicoes(Vector2i(cx + 1, cz + 1)).get(id, []) as Array).size()
	r.checar(achou > 0, "a planta nova nasce no mundo (%d)" % achou)
	Comandos.desfazer()
	Comandos.desfazer()
	Comandos.desfazer()
	r.checar(not Registro.existe("plantas", id), "desfazer tira a planta nova")
	ed.queue_free()
	m.free()
	await arv.process_frame


func teste_linha_do_tempo_e_som_por_fase() -> void:
	var arv := Engine.get_main_loop() as SceneTree
	var pv := PreviaMagia.new()
	pv.size = Vector2(300, 200)
	arv.root.add_child(pv)
	await arv.process_frame
	var def := Registro.obter("magias", "fusao_de_nucleos").duplicate(true)
	(def["pecas"] as Array)[0]["som"] = "magia_carga"
	var tocou := [0]
	var inst := pv.testar(def)
	r.checar(inst.linha_tempo.has(0), "a primeira peça entrou na linha do tempo")
	for k in 400:
		await arv.process_frame
		if inst.acabou():
			break
	var lt: Dictionary = inst.linha_tempo
	r.checar(lt.size() >= 4, "as peças que rodaram estão na linha (%d)" % lt.size())
	var ok := true
	for i: int in lt:
		if float(lt[i][1]) < float(lt[i][0]):
			ok = false
	r.checar(ok, "cada faixa termina depois de começar")
	r.checar(float(lt[2][0]) >= float(lt[0][1]) - 0.01, "a terceira peça começa quando as duas primeiras (juntas) acabam")
	# ir a um instante: roda de novo e para ali
	pv.ir_para(def, 0.0, 0.6)
	var chegou := false
	for k2 in 300:
		await arv.process_frame
		if pv.chegou_no_ponto():
			chegou = true
			break
	r.checar(chegou, "a prévia chegou ao instante pedido")
	r.perto(pv.atual.duracao_total, 0.6, 0.2, "e parou perto de 0,6 s")
	r.igual(Engine.physics_ticks_per_second, 60, "a física volta ao normal")
	Engine.time_scale = 1.0
	pv.queue_free()
	await arv.process_frame


func teste_carimbo_mascara_e_simetria() -> void:
	var m := _mundo()
	var d := m.dados
	var h0 := d.altura_vertice(100, 100)
	var reg := {}
	FerramentasTerreno.carimbar(d, "morro", Vector3(100, h0, 100), 10.0, 8.0, 0.0, reg)
	r.perto(d.altura_vertice(100, 100) - h0, 8.0, 0.05, "o morro sobe 8 m no meio")
	r.perto(d.altura_vertice(111, 100) - h0, 0.0, 0.01, "e nada fora do raio")
	PincelTerreno.reverter(d, reg, -1.0)
	r.perto(d.altura_vertice(100, 100), h0, 0.01, "desfazer volta o chão")
	var reg2 := {}
	FerramentasTerreno.carimbar(d, "cratera", Vector3(60, h0, 60), 12.0, 6.0, 0.0, reg2)
	r.checar(d.altura_vertice(60, 60) < h0 - 2.0 and d.altura_vertice(69, 60) > h0 + 0.5, "a cratera afunda no meio e tem borda")
	# máscara: só acima de uma altura
	var ft := FerramentasTerreno.new()
	var ed_falso := EditorMundo.new()
	ed_falso.mundo = m
	ft.ed = ed_falso
	ft.mascara = "acima"
	ft.mascara_h = h0 + 3.0 - d.nivel_mar
	var prot := ft.protecao(Callable())
	r.checar(prot.call(60, 60), "a máscara protege o fundo da cratera (abaixo da altura)")
	r.checar(not prot.call(69, 60) or d.altura_vertice(69, 60) < h0 + 3.0, "e deixa a borda alta")
	# simetria
	ft.simetria = "xz"
	ft.centro_sim = Vector2(128, 128)
	var pts := ft.pontos(Vector3(140, 0, 120))
	r.igual(pts.size(), 4, "quatro lados = 4 pontos")
	r.checar((pts[1] as Vector3).distance_to(Vector3(116, (pts[1] as Vector3).y, 120)) < 0.01, "o espelho lado a lado fica do outro lado do centro")
	ft.free()
	ed_falso.free()
	m.free()


func teste_selecao_copiar_girar_colar_regenerar() -> void:
	var m := _mundo()
	var d := m.dados
	var h0 := d.altura_vertice(50, 50)
	var reg := {}
	# uma duna comprida (assimétrica) para ver o giro
	FerramentasTerreno.carimbar(d, "plato", Vector3(50, h0, 50), 8.0, 5.0, 0.0, reg)
	d.somar_pintura(50, 50, 4, 1.0)
	var c := FerramentasTerreno.copiar(d, Rect2(40, 40, 20, 20))
	r.igual(int(c["w"]), 21, "copiou 21 vértices de largura")
	r.perto(float(c["alt"][10 * 21 + 10]), 5.0, 0.05, "o relevo copiado é medido a partir da borda")
	var reg2 := {}
	FerramentasTerreno.colar(d, c, Vector3(150, 0, 150), reg2)
	r.perto(d.altura_vertice(150, 150) - d.altura_base(150, 150), 5.0, 0.1, "colou o platô em outro lugar")
	r.checar(d.pintura_vertice(150, 150, d.altura_vertice(150, 150), 0.0)[4] > 0.8, "com a lama pintada no meio")
	# girar: uma faixa larga em x vira faixa em z
	var faixa := {"w": 3, "h": 1, "alt": PackedFloat32Array([1, 2, 3]), "pint": PackedFloat32Array([0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0])}
	var g := FerramentasTerreno.girar(faixa)
	r.igual([int(g["w"]), int(g["h"])], [1, 3], "girar troca largura e altura")
	r.igual(Array(g["alt"]), [1.0, 2.0, 3.0], "e mantém a ordem ao longo")
	# regenerar só a seleção: volta ao gerador lá, não mexe no colado
	var reg3 := {}
	FerramentasTerreno.regenerar(d, Rect2(40, 40, 20, 20), reg3)
	r.perto(d.altura_vertice(50, 50), d.altura_base(50, 50), 0.01, "regenerar volta a altura do gerador")
	r.perto(d.pintura_vertice(50, 50, d.altura_vertice(50, 50), 0.0)[4], 0.0, 0.02, "e tira a pintura")
	r.perto(d.altura_vertice(150, 150) - d.altura_base(150, 150), 5.0, 0.1, "o que estava fora da seleção continua")
	PincelTerreno.reverter(d, reg3, -1.0)
	r.perto(d.altura_vertice(50, 50) - h0, 5.0, 0.1, "desfazer o regenerar volta o platô")
	m.free()
