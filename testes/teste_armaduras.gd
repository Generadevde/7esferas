extends RefCounted
## ITENS 04 (armaduras e acessórios): aparece no corpo (jogador e NPC), slots
## novos e do criador, defesa por tipo, absorção, peso e mobilidade,
## durabilidade e conserto, conjuntos com Marca idempotente, encaixes com as
## regras de acúmulo, comparação de troca, aparência por cima, clima, barulho,
## Manto do Vazio, Botas de Cronávia e o equipamento dos NPCs.

var r: Object


func _mundo() -> Mundo:
	var m := Mundo.new()
	(Engine.get_main_loop() as SceneTree).root.add_child(m)
	m.montar(256, 5, {"colinas": 0.0, "montanhas": 0.0, "detalhe": 0.0, "base": 6.0, "costa": 0.95})
	return m


func _pessoa(m: Mundo, semente: int, extra := {}, pos := Vector3(100, 6.2, 100)) -> Pessoa:
	var op := {"idade": 25.0, "sem_equipamento": true}
	op.merge(extra, true)
	var p := Pessoa.new(GeradorPessoas.gerar(semente, op))
	p.mundo = m
	m.entidades.add_child(p)
	p.global_position = pos
	return p


func _vestir(p: Pessoa, ids: Array) -> void:
	for id: String in ids:
		Inventario.dar(p.ficha, id, 1)
		r.igual(Inventario.equipar(p, id), "", "veste " + id)


func _nos(p: Pessoa) -> Array:
	return (p.corpo.get_meta("equip_nos", []) as Array).filter(func(n: Variant) -> bool: return is_instance_valid(n))


const FERRO := ["elmo_ferro", "ombreiras_ferro", "peitoral_ferro", "manoplas_ferro", "cinturao_ferro", "grevas_ferro", "botas_ferro", "escudo_ferro"]
const DRAGAO := ["armadura_dragao", "elmo_dragao", "manoplas_dragao", "grevas_dragao", "botas_dragao"]


func teste_aparece_no_corpo_jogador_e_npc() -> void:
	var m := _mundo()
	var j := _pessoa(m, 11, {"sexo": "Male"})
	j.eh_jogador = true
	var npc := _pessoa(m, 12, {"sexo": "Female"}, Vector3(104, 6.2, 100))
	await (Engine.get_main_loop() as SceneTree).process_frame
	for p: Pessoa in [j, npc]:
		_vestir(p, FERRO)
		var ossos := {}
		for n: Node3D in _nos(p):
			var pai := n.get_parent()
			if pai is BoneAttachment3D:
				ossos[(pai as BoneAttachment3D).bone_name] = true
		for o: String in ["Head", "spine_03", "upperarm_l", "upperarm_r", "lowerarm_l", "thigh_l", "calf_r", "foot_l", "pelvis"]:
			r.checar(ossos.has(o), "%s: peça presa no osso %s" % [p.ficha["sexo"], o])
		var cabelo: Array = (p.corpo as Corpo).malhas_da_regiao("cabelo")
		r.checar(cabelo.all(func(mi: MeshInstance3D) -> bool: return not mi.visible), "o elmo esconde o cabelo")
		Inventario.desequipar(p, "cabeca")
		r.checar(cabelo.all(func(mi: MeshInstance3D) -> bool: return mi.visible), "tirar o elmo mostra o cabelo")
		for s: String in Inventario.ids_slots():
			Inventario.desequipar(p, s)
		r.igual(_nos(p).size(), 0, "tirar tudo tira as peças do corpo")
	# couro tinge a roupa do tronco
	_vestir(j, ["roupa_couro"])
	var tingiu := false
	for mi2: MeshInstance3D in (j.corpo as Corpo).malhas_da_regiao("corpo"):
		for i in mi2.mesh.get_surface_count():
			if mi2.get_surface_override_material(i) is ShaderMaterial:
				tingiu = true
	r.checar(tingiu, "a roupa de couro tinge o tronco")
	Inventario.desequipar(j, "corpo")
	var limpo := true
	for mi3: MeshInstance3D in (j.corpo as Corpo).malhas_da_regiao("corpo"):
		for i2 in mi3.mesh.get_surface_count():
			if mi3.get_surface_override_material(i2) != null:
				limpo = false
	r.checar(limpo, "tirar a roupa volta a cor original")
	m.free()


func teste_slots_novos_e_do_criador() -> void:
	var m := _mundo()
	var p := _pessoa(m, 13)
	await (Engine.get_main_loop() as SceneTree).process_frame
	for s: String in ["ombros", "capa", "cinto", "amuleto", "anel_1", "anel_2", "pernas", "costas"]:
		r.checar(Inventario.ids_slots().has(s), "slot " + s)
	_vestir(p, ["anel_cronologico", "anel_cronologico", "amuleto_ametista", "ombreiras_couro", "capa_couro"])
	var eq: Dictionary = p.ficha["equip"]
	r.checar(eq.get("anel_1") == "anel_cronologico" and eq.get("anel_2") == "anel_cronologico", "dois anéis, um em cada slot")
	r.igual(eq.get("amuleto"), "amuleto_ametista")
	# slot do criador
	Registro.registrar("slots", {"id": "brinco", "nome": "Brinco", "aceita": ["brinco"], "ordem": 30}, false)
	for s0: Dictionary in Inventario.SLOTS_PADRAO:
		if not Registro.existe("slots", str(s0["id"])):
			Registro.registrar("slots", s0.duplicate(true), false)
	Registro.registrar("itens", {"id": "brinco_teste", "nome": "Brinco", "tipo": "acessorio", "forma": "anel", "cor": "e0c070", "slot": "brinco",
		"atributos": {"percepcao": 2}}, false)
	Inventario.dar(p.ficha, "brinco_teste", 1)
	r.igual(Inventario.equipar(p, "brinco_teste"), "", "slot personalizado aceita a peça")
	r.igual((p.ficha["equip"] as Dictionary).get("brinco"), "brinco_teste")
	Registro.remover("itens", "brinco_teste")
	for s1: Dictionary in Registro.todos("slots").duplicate():
		Registro.remover("slots", str(s1["id"]))
	m.free()


func teste_defesa_por_tipo_e_absorcao() -> void:
	var m := _mundo()
	var p := _pessoa(m, 14)
	await (Engine.get_main_loop() as SceneTree).process_frame
	var sem_corte := Equipamento.reduzir(p, 20.0, "corte")
	_vestir(p, ["peitoral_ferro"])
	var corte := Equipamento.reduzir(p, 20.0, "corte")
	var raio := Equipamento.reduzir(p, 20.0, "raio")
	r.checar(corte < sem_corte * 0.85, "ferro segura corte (%.1f < %.1f)" % [corte, sem_corte])
	r.checar(raio > 20.0, "ferro conduz raio: dói mais (%.1f)" % raio)
	Inventario.desequipar(p, "corpo")
	_vestir(p, ["armadura_dragao"])
	r.perto(Equipamento.reduzir(p, 10.0, "espaco"), 9.0, 0.01, "absorve 1 por golpe")
	# o golpe de verdade passa pela defesa por tipo
	var antes := p.atributos.vida
	p.receber_golpe({"dano": 20.0, "tipo": "magia", "magia": true, "tipo_dano": "fogo", "dir": Vector3.FORWARD})
	var com_fogo := antes - p.atributos.vida
	p.atributos.vida = antes
	p.receber_golpe({"dano": 20.0, "tipo": "magia", "magia": true, "tipo_dano": "tempo", "dir": Vector3.FORWARD})
	var com_tempo := antes - p.atributos.vida
	r.checar(com_fogo < com_tempo, "escama do dragão segura fogo (%.1f < %.1f)" % [com_fogo, com_tempo])
	m.free()


func teste_peso_mobilidade_e_barulho() -> void:
	var m := _mundo()
	var p := _pessoa(m, 15)
	await (Engine.get_main_loop() as SceneTree).process_frame
	var vel := p.atributos.valor("velocidade")
	_vestir(p, FERRO)
	var c := Equipamento.calc(p)
	r.checar(float(c["mobilidade"]) < 1.0, "ferro pesado tira mobilidade (%.2f)" % float(c["mobilidade"]))
	r.checar(p.atributos.valor("velocidade") < vel, "e a velocidade cai")
	r.checar(float(c["custo_esquiva"]) > 1.0, "esquivar gasta mais estamina")
	r.checar(Equipamento.fator_notado(p) > 1.15, "ferro faz barulho: notado de mais longe")
	# quem é forte aguenta o peso
	p.atributos.base["forca"] = 40.0
	Inventario.aplicar(p)
	r.perto(float(Equipamento.calc(p)["mobilidade"]), 1.0, 0.001, "com força 40 não perde mobilidade")
	for s: String in Inventario.ids_slots():
		Inventario.desequipar(p, s)
	_vestir(p, ["tunica_tecido", "calcas_tecido", "sapatos_tecido", "capa_tecido"])
	r.checar(Equipamento.fator_notado(p) < 1.0, "tecido é silencioso")
	m.free()


func teste_durabilidade_quebra_e_conserto() -> void:
	var m := _mundo()
	var p := _pessoa(m, 16)
	await (Engine.get_main_loop() as SceneTree).process_frame
	_vestir(p, ["peitoral_ferro"])
	var defesa := p.atributos.valor("defesa")
	var mx := Equipamento.dur_max(Inventario.item("peitoral_ferro"))
	Equipamento.desgastar(p, 100.0)
	r.checar(Equipamento.dur(p.ficha, "corpo") < mx, "apanhar gasta a peça")
	var quebrou := Equipamento.desgastar(p, 100000.0)
	r.checar(quebrou.has("corpo"), "gasta até quebrar")
	r.checar(Equipamento.quebrado(p.ficha, "corpo"), "quebrada")
	r.checar(p.atributos.valor("defesa") < defesa, "quebrada não protege")
	# tirar e pôr de novo: o estado vai junto
	Inventario.desequipar(p, "corpo")
	var e: Dictionary = Inventario.lista(p.ficha)[0]
	r.perto(float(e.get("dur", -1.0)), 0.0, 0.001, "a peça guardada lembra que está quebrada")
	Inventario.equipar(p, "peitoral_ferro")
	r.checar(Equipamento.quebrado(p.ficha, "corpo"), "e continua quebrada vestida de novo")
	# conserto na forja com material
	var gs := Equipamento.gastos(p.ficha)
	r.igual(gs.size(), 1, "uma peça gasta")
	var cst: Dictionary = gs[0]["custo"]
	r.igual(str(cst["estacao"]), "fabricar", "metal conserta na forja")
	r.checar(Equipamento.consertar(p, gs[0]).begins_with("Falta"), "sem material não conserta")
	Inventario.dar(p.ficha, str(cst["item"]), int(cst["qtd"]))
	Equipamento.consertar(p, gs[0])
	r.perto(Equipamento.dur(p.ficha, "corpo"), mx, 0.001, "consertada como nova")
	r.perto(p.atributos.valor("defesa"), defesa, 0.001, "e volta a proteger")
	r.igual(Inventario.quantos(p.ficha, str(cst["item"])), 0, "gastou o material")
	# ferreiro conserta por ouro
	Equipamento.desgastar(p, 400.0)
	var ferreiro := _pessoa(m, 17, {"profissao": "ferreiro"}, Vector3(102, 6.2, 100))
	p.ficha["ouro"] = 500
	var av := Economia.avaliar("consertar", ferreiro, p)
	r.checar(bool(av["pode"]), "o ferreiro conserta")
	var txt := Economia.contratar_servico("consertar", ferreiro, p)
	r.checar(txt.contains("consertou"), txt)
	r.checar(int(p.ficha["ouro"]) < 500, "e cobra")
	r.perto(Equipamento.dur(p.ficha, "corpo"), mx, 0.001, "nova de novo")
	m.free()


func teste_conjunto_e_marca_idempotente() -> void:
	var m := _mundo()
	var p := _pessoa(m, 18)
	await (Engine.get_main_loop() as SceneTree).process_frame
	_vestir(p, DRAGAO.slice(0, 2))
	var c := Equipamento.calc(p)
	var conj: Dictionary = (c["conjuntos"] as Array).filter(func(x: Dictionary) -> bool: return x["id"] == "dragao")[0]
	r.igual(int(conj["tem"]), 2, "2 de 5")
	r.checar((conj["ligados"] as Array).has(2), "bônus de 2 peças ligado")
	r.checar(not p.marcas.tem("marca_do_dragao"), "sem o conjunto completo, sem Marca")
	_vestir(p, DRAGAO.slice(2))
	r.checar(p.marcas.tem("marca_do_dragao"), "completo: Marca do Dragão")
	Inventario.aplicar(p)
	Inventario.aplicar(p)
	r.igual(p.marcas.lista.filter(func(x: Dictionary) -> bool: return x["magia"] == "marca_do_dragao").size(), 1, "aplicar de novo não duplica")
	# a mesma Marca vinda de magia continua quando o conjunto sai
	var md := Registro.obter("magias", "marca_do_dragao")
	var pc: Dictionary = (md["pecas"] as Array)[0].duplicate(true)
	pc["duracao"] = 30.0
	p.marcas.adicionar(md, pc, p)
	Inventario.desequipar(p, "pes")
	r.checar(p.marcas.tem("marca_do_dragao"), "outra fonte (a magia) segura a Marca")
	var m0: Dictionary = p.marcas.lista.filter(func(x: Dictionary) -> bool: return x["magia"] == "marca_do_dragao")[0]
	r.checar(p.marcas.fontes(m0).is_empty(), "a fonte do conjunto saiu")
	# conjunto por material
	for s: String in Inventario.ids_slots():
		Inventario.desequipar(p, s)
	_vestir(p, ["capuz", "roupa_couro", "calcas_couro", "botas_couro"])
	var cc: Array = (Equipamento.calc(p)["conjuntos"] as Array).filter(func(x: Dictionary) -> bool: return x["id"] == "conjunto_couro")
	r.checar(not cc.is_empty() and int(cc[0]["tem"]) == 4 and (cc[0]["ligados"] as Array).has(4), "4 peças de couro ligam o bônus do material")
	m.free()


func teste_encaixes_e_regras() -> void:
	var m := _mundo()
	var p := _pessoa(m, 19)
	await (Engine.get_main_loop() as SceneTree).process_frame
	_vestir(p, ["armadura_dragao", "elmo_dragao", "amuleto_ametista"])
	var base_fogo := float((Equipamento.calc(p)["defesas"] as Dictionary).get("fogo", 0.0))
	Inventario.dar(p.ficha, "rubi", 2)
	r.igual(Equipamento.encaixar(p, "corpo", "rubi"), "")
	r.igual(Equipamento.encaixar(p, "corpo", "rubi"), "")
	r.perto(float(Equipamento.calc(p)["defesas"]["fogo"]), base_fogo + 20.0, 0.01, "somar: dois rubis, +20 fogo")
	r.checar(Equipamento.encaixar(p, "corpo", "rubi") != "", "sem encaixe livre não cabe")
	Equipamento.desencaixar(p, "corpo")
	r.igual(Inventario.quantos(p.ficha, "rubi"), 2, "tirar devolve as gemas")
	# maior: só a maior vale
	var en := p.atributos.valor("energia_max")
	Inventario.dar(p.ficha, "ametista", 2)
	Equipamento.encaixar(p, "corpo", "ametista")
	Equipamento.encaixar(p, "amuleto", "ametista")
	r.perto(p.atributos.valor("energia_max"), en + 15.0, 0.01, "maior: duas ametistas valem uma")
	Equipamento.desencaixar(p, "corpo")
	Equipamento.desencaixar(p, "amuleto")
	# limitar: soma até o limite
	var df := p.atributos.valor("defesa")
	Inventario.dar(p.ficha, "runa_protecao", 3)
	Equipamento.encaixar(p, "corpo", "runa_protecao")
	Equipamento.encaixar(p, "corpo", "runa_protecao")
	Equipamento.encaixar(p, "cabeca", "runa_protecao")
	r.perto(p.atributos.valor("defesa"), df + 6.0, 0.01, "limitar: três runas de 3 param em 6")
	Equipamento.desencaixar(p, "corpo")
	Equipamento.desencaixar(p, "cabeca")
	# não acumular
	Inventario.dar(p.ficha, "runa_firmeza", 2)
	Equipamento.encaixar(p, "corpo", "runa_firmeza")
	Equipamento.encaixar(p, "cabeca", "runa_firmeza")
	var imp_base := float(Inventario.item("armadura_dragao").get("impacto", 0))
	r.perto(float(Equipamento.calc(p)["impacto"]), imp_base + 25.0, 0.01, "não acumular: só uma firmeza vale")
	Equipamento.desencaixar(p, "corpo")
	Equipamento.desencaixar(p, "cabeca")
	# multiplicar
	var rv := p.atributos.valor("regen_vida")
	Inventario.dar(p.ficha, "esmeralda", 2)
	Equipamento.encaixar(p, "corpo", "esmeralda")
	Equipamento.encaixar(p, "corpo", "esmeralda")
	r.perto(p.atributos.valor("regen_vida"), rv * 1.15 * 1.15, 0.0001, "multiplicar: duas esmeraldas multiplicam")
	Equipamento.desencaixar(p, "corpo")
	# substituir: a última vale
	var resumo := Equipamento.resumo({"equip": {"corpo": "armadura_dragao", "cabeca": "elmo_dragao"},
		"equip_estado": {"corpo": {"encaixes": ["runa_vento", "runa_vento"]}, "cabeca": {"encaixes": ["runa_vento"]}}})
	r.perto(float(resumo["atributos"].get("velocidade", 0.0)), 2.0, 0.01, "substituir: três runas do vento valem uma")
	m.free()


func teste_comparar_mostra_penalidade() -> void:
	var m := _mundo()
	var p := _pessoa(m, 20)
	await (Engine.get_main_loop() as SceneTree).process_frame
	_vestir(p, ["roupa_couro"])
	var l := Equipamento.comparar(p, "peitoral_ferro")
	var textos: Array = l.map(func(x: Dictionary) -> String: return str(x["texto"]))
	var ruins: Array = l.filter(func(x: Dictionary) -> bool: return not bool(x["bom"]))
	r.checar(textos.any(func(t: String) -> bool: return t.contains("Corte")), "mostra a defesa contra corte")
	r.checar(ruins.any(func(x: Dictionary) -> bool: return str(x["texto"]).contains("Raio")), "mostra a penalidade contra raio")
	r.checar(ruins.any(func(x: Dictionary) -> bool: return str(x["texto"]).contains("Barulho") or str(x["texto"]).contains("Peso")), "mostra peso/barulho")
	var t2 := Equipamento.comparar_tirar(p, "corpo")
	r.checar(t2.any(func(x: Dictionary) -> bool: return not bool(x["bom"])), "tirar mostra o que perde")
	# conjunto: perde o bônus
	for id: String in DRAGAO:
		Inventario.dar(p.ficha, id, 1)
		Inventario.equipar(p, id)
	var l2 := Equipamento.comparar(p, "peitoral_ferro")
	r.checar(l2.any(func(x: Dictionary) -> bool: return str(x["texto"]).contains("Perde a Marca do Dragão")), "trocar avisa que perde a Marca do conjunto")
	m.free()


func teste_aparencia_por_cima_e_esconder() -> void:
	var m := _mundo()
	var p := _pessoa(m, 21)
	await (Engine.get_main_loop() as SceneTree).process_frame
	_vestir(p, ["peitoral_ferro"])
	var defesa := p.atributos.valor("defesa")
	Inventario.dar(p.ficha, "tunica_tecido", 1)
	r.igual(Inventario.vestir_aparencia(p, "tunica_tecido"), "")
	r.perto(p.atributos.valor("defesa"), defesa, 0.001, "a aparência não muda os números")
	var placas := _nos(p).filter(func(n: Node3D) -> bool: return n.get_parent() is BoneAttachment3D and (n.get_parent() as BoneAttachment3D).bone_name == "spine_03")
	r.igual(placas.size(), 0, "por cima aparece a túnica, não o peitoral")
	Inventario.tirar_aparencia(p, "corpo")
	r.igual(Inventario.quantos(p.ficha, "tunica_tecido"), 1, "tirar a aparência devolve a peça")
	r.checar(_nos(p).size() > 0, "volta o peitoral")
	Inventario.alternar_esconder(p, "corpo")
	r.igual(_nos(p).size(), 0, "esconder tira só o visual")
	r.perto(p.atributos.valor("defesa"), defesa, 0.001, "e continua protegendo")
	m.free()


func teste_clima_e_npc_vestido() -> void:
	var m := _mundo()
	var p := _pessoa(m, 22)
	await (Engine.get_main_loop() as SceneTree).process_frame
	r.perto(Equipamento.protecao_clima(p, "frio"), 0.0, 0.001, "sem roupa, sem proteção")
	_vestir(p, ["tunica_tecido", "capa_tecido", "capuz_tecido", "calcas_tecido", "mantelete_tecido", "luvas_tecido", "faixa_tecido", "sapatos_tecido"])
	r.checar(Equipamento.protecao_clima(p, "frio") > 0.6, "o conjunto de tecido protege do frio (%.2f)" % Equipamento.protecao_clima(p, "frio"))
	var g := GeradorPessoas.gerar(77, {"idade": 30.0, "profissao": "guarda"})
	r.checar((g.get("equip", {}) as Dictionary).size() >= 2, "o guarda nasce vestido (%s)" % str(g.get("equip", {})))
	var crianca := GeradorPessoas.gerar(78, {"idade": 9.0, "profissao": "guarda"})
	r.checar(not crianca.has("equip"), "criança não nasce de armadura")
	var npc := _pessoa(m, 79, {"profissao": "guarda", "sem_equipamento": false}, Vector3(106, 6.2, 100))
	await (Engine.get_main_loop() as SceneTree).process_frame
	await (Engine.get_main_loop() as SceneTree).process_frame
	if not (npc.ficha.get("equip", {}) as Dictionary).is_empty():
		r.checar(_nos(npc).size() > 0 or not (npc.corpo as Corpo).get_meta("equip_tingidos", []).is_empty(), "o guarda aparece vestido")
	m.free()


func teste_manto_do_vazio_atravessa_barreira() -> void:
	var m := _mundo()
	var dono := _pessoa(m, 23, {}, Vector3(100, 6.2, 100))
	var inimigo := _pessoa(m, 24, {}, Vector3(100, 6.2, 104.5))
	await (Engine.get_main_loop() as SceneTree).process_frame
	Relacoes.mudar_afinidade(dono, inimigo, -100.0)
	Relacoes.mudar_afinidade(inimigo, dono, -100.0)
	dono.ficha["hostis"] = [str(inimigo.ficha["id"])]
	inimigo.ficha["hostis"] = [str(dono.ficha["id"])]
	r.checar(Relacoes.hostil(dono, inimigo), "são inimigos")
	# parede de 3 m à frente do dono, entre os dois
	var inst := InstanciaMagia.lancar(dono, Registro.obter("magias", "muralha_de_pedra"), Vector3(100, 6.2, 106), null)
	var t := 0.0
	while t < 1.0:
		await (Engine.get_main_loop() as SceneTree).process_frame
		t += 1.0 / 60.0
	var bb: Dictionary = {}
	for b0: Dictionary in InstanciaMagia.barreiras:
		if b0["inst"] == inst:
			bb = b0
	r.checar(not bb.is_empty(), "a muralha subiu")
	if bb.is_empty():
		m.free()
		return
	var c: Vector3 = bb["centro"]
	var nrm: Vector3 = bb["normal"]
	# o inimigo do outro lado tenta passar
	inimigo.global_position = Vector3(c.x, 6.2, c.z) + nrm * 1.0
	bb["lados"] = {}    # chegou agora deste lado (o teste o pôs aqui)
	var lado0 := signf((inimigo.global_position - c).dot(nrm))
	for i in 30:
		inimigo.global_position -= nrm * 0.15
		await (Engine.get_main_loop() as SceneTree).process_frame
	var lado1 := signf((inimigo.global_position - c).dot(nrm))
	r.igual(lado1, lado0, "a muralha segura o inimigo")
	# com o Manto do Vazio, atravessa
	Inventario.dar(inimigo.ficha, "manto_vazio", 1)
	Inventario.equipar(inimigo, "manto_vazio")
	r.checar(Inventario.usar_poder(inimigo, Inventario.item("manto_vazio")).contains("Atravessar"), "o manto usa o poder")
	await (Engine.get_main_loop() as SceneTree).process_frame
	await (Engine.get_main_loop() as SceneTree).process_frame
	r.checar(inimigo.estados.tem("atravessar"), "estado atravessar")
	for i2 in 30:
		inimigo.global_position -= nrm * 0.15
		await (Engine.get_main_loop() as SceneTree).process_frame
	var lado2 := signf((inimigo.global_position - c).dot(nrm))
	r.checar(lado2 != lado0, "com o manto passa pela muralha")
	r.perto(Equipamento.reduzir(inimigo, 10.0, "espaco"), 6.0, 0.01, "e o manto reduz dano espacial (40%)")
	if is_instance_valid(inst):
		inst.cancelar()
	m.free()


func teste_botas_de_cronavia_imagem_residual() -> void:
	var m := _mundo()
	var p := _pessoa(m, 25)
	var outro := _pessoa(m, 26, {}, Vector3(101.2, 6.2, 100))
	await (Engine.get_main_loop() as SceneTree).process_frame
	_vestir(p, ["botas_cronavia"])
	r.checar(Equipamento.tem_especial(p, "imagem_residual"), "as botas têm a imagem residual")
	p._comecar_esquiva(Vector3.FORWARD)
	r.checar(p.has_meta("imagem_residual_ate"), "esquivar deixa a imagem")
	r.checar(p.has_meta("imagem_residual_no") and is_instance_valid(p.get_meta("imagem_residual_no")), "a imagem aparece no mundo")
	p.invencivel = false
	var vida := p.atributos.vida
	var res := p.receber_golpe({"de": outro, "dano": 15.0, "tipo": "soco", "dir": Vector3.FORWARD})
	r.igual(str(res["resultado"]), "imagem", "a imagem leva o próximo golpe")
	r.perto(p.atributos.vida, vida, 0.001, "sem dano")
	var res2 := p.receber_golpe({"de": outro, "dano": 15.0, "tipo": "soco", "dir": Vector3.FORWARD})
	r.checar(str(res2["resultado"]) != "imagem", "só o primeiro")
	m.free()
