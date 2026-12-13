extends RefCounted
## Mapa (PLANO_100, parte 15): caminho que desvia das casas e das paredes de
## magia, e se atualiza quando uma casa é erguida ou cai.

var r: Object


func _mundo() -> Mundo:
	var m := Mundo.new()
	(Engine.get_main_loop() as SceneTree).root.add_child(m)
	m.montar(256, 5, {"colinas": 0.0, "montanhas": 0.0, "detalhe": 0.0, "base": 6.0, "costa": 0.95})
	return m


func _casa(m: Mundo, pos: Vector3, id: String) -> Construcao:
	var d := Construcao.de_prefab(Registro.obter("prefabs", "casa"), id, Vector3(pos.x, m.dados.altura(pos.x, pos.z), pos.z), 0.0, "")
	Registro.registrar("construcoes", d, false)
	return m.construcao(id)


func teste_caminho_desvia_da_casa() -> void:
	var m := _mundo()
	Navegacao.esquecer()
	var a := Vector3(110, m.altura(110, 128), 128)
	var b := Vector3(146, m.altura(146, 128), 128)
	r.checar(Navegacao.caminho(m, a, b).is_empty(), "sem nada no meio, vai reto")
	var c := _casa(m, Vector3(128, 0, 128), "t_nav_casa")
	r.checar(c != null, "a casa foi erguida no meio do caminho")
	Navegacao.esquecer()
	r.checar(not Navegacao.linha_livre(m, a, b), "a linha reta passa pela casa")
	var pts := Navegacao.caminho(m, a, b)
	r.checar(not pts.is_empty(), "agora o caminho tem desvio (%d pontos)" % pts.size())
	var ant := a
	var livre := true
	for p: Vector3 in pts + [b]:
		if not Navegacao.linha_livre(m, ant, p):
			livre = false
		ant = p
	r.checar(livre, "cada trecho do desvio passa por fora da casa")
	# a casa some: volta a ir reto
	Registro.remover("construcoes", "t_nav_casa")
	c.queue_free()
	await (Engine.get_main_loop() as SceneTree).process_frame
	Navegacao.esquecer()
	r.checar(Navegacao.caminho(m, a, b).is_empty(), "sem a casa, vai reto de novo")
	m.free()


func teste_parede_de_magia_bloqueia() -> void:
	var m := _mundo()
	Navegacao.esquecer()
	var a := Vector3(60, m.altura(60, 60), 60)
	var b := Vector3(60, m.altura(60, 76), 76)
	var parede := {"tipo": "parede", "centro": Vector3(60, m.altura(60, 68) + 1.6, 68), "normal": Vector3(0, 0, 1), "largura": 8.0, "vida": 50.0}
	InstanciaMagia.barreiras.append(parede)
	var pts := Navegacao.caminho(m, a, b)
	InstanciaMagia.barreiras.erase(parede)
	r.checar(not pts.is_empty(), "a parede de magia faz o caminho dar a volta")
	var maior := 0.0
	for p: Vector3 in pts:
		maior = maxf(maior, absf(p.x - 60.0))
	r.checar(maior >= 4.0, "o desvio passa pela ponta da parede (%.1f m de lado)" % maior)
	r.checar(Navegacao.caminho(m, a, b).is_empty(), "a parede sumiu: vai reto")
	m.free()


func teste_npc_planeja_por_fora() -> void:
	var m := _mundo()
	Navegacao.esquecer()
	var c := _casa(m, Vector3(128, 0, 128), "t_nav_casa2")
	Navegacao.esquecer()
	var f := GeradorPessoas.gerar(hash("t_nav_p"), {"idade": 25.0})
	f["id"] = "t_nav_p"
	var p := Pessoa.new(f)
	p.mundo = m
	m.entidades.add_child(p)
	p.global_position = Vector3(110, m.altura(110, 128) + 0.1, 128)
	var mente := Mente.new(p)
	p.add_child(mente)
	var rota: Array = mente._planejar(Vector3(146, m.altura(146, 128), 128))
	r.checar(rota.size() >= 2, "a rota tem desvio antes do destino (%d pontos)" % rota.size())
	Registro.remover("construcoes", "t_nav_casa2")
	c.queue_free()
	p.queue_free()
	await (Engine.get_main_loop() as SceneTree).process_frame
	m.free()


func teste_nomes_de_lugar_pela_cultura() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	r.igual(NomesLugar.silabas("Doran"), ["do", "ran"], "sílabas de Doran")
	var usados := {}
	var bons := 0
	for i in 12:
		var n := NomesLugar.gerar("SOL", rng, usados)
		usados[n] = true
		if n.length() >= 4 and n[0] == n[0].to_upper():
			bons += 1
	r.igual(usados.size(), 12, "12 nomes diferentes")
	r.igual(bons, 12, "todos com maiúscula e tamanho bom")
	var ferro := NomesLugar.gerar("FER", rng, {})
	r.checar(ferro != "", "Ferramar também tem nomes (%s)" % ferro)


func teste_mundo_novo_nasce_povoado() -> void:
	var m := Mundo.new()
	(Engine.get_main_loop() as SceneTree).root.add_child(m)
	m.montar(1024, 11, {"colinas": 0.1, "montanhas": 0.0, "detalhe": 0.05, "base": 8.0, "costa": 0.98})
	var antes_reg := Registro.todos("regioes").size()
	var res := PovoamentoInicial.povoar(m, {"vilas": 1, "aldeias": 1, "semente": 3})
	var plano: Array = res["plano"]
	var caps := plano.filter(func(p: Dictionary) -> bool: return bool(p["capital"]))
	r.checar(caps.size() >= 3, "vários reinos cabem num mundo de 1 km (%d capitais)" % caps.size())
	r.igual(str(caps[0]["tamanho"]), "vila", "em 1 km a capital é do tamanho de uma vila")
	r.checar(plano.size() > caps.size(), "e há vilas e aldeias além das capitais (%d povoados)" % plano.size())
	var nomes := {}
	for p: Dictionary in plano:
		nomes[p["nome"]] = true
	r.igual(nomes.size(), plano.size(), "nomes sem repetir")
	var aurelia := caps.filter(func(p: Dictionary) -> bool: return p["reino"] == "SOL")
	if not aurelia.is_empty():
		r.igual(str(aurelia[0]["nome"]), "Aurélia", "a capital de Solária tem o nome da cultura dele")
	# cada povoado tem prédios e moradores e está no reino certo
	var vazio := 0
	var reino_errado := 0
	for i in plano.size():
		var feito: Dictionary = res["povoados"][i]
		if (feito["construcoes"] as Array).is_empty() or (feito["habitantes"] as Array).is_empty():
			vazio += 1
		var c: Vector2 = plano[i]["centro"]
		if str(m.regiao_em(Vector3(c.x, 0, c.y)).get("reino", "")) != str(plano[i]["reino"]):
			reino_errado += 1
	r.igual(vazio, 0, "todo povoado tem prédios e moradores")
	r.igual(reino_errado, 0, "todo povoado fica no reino dele")
	r.igual((res["territorios"] as Array).size(), caps.size(), "um território por reino")
	r.checar(not (res["estradas"] as Array).is_empty(), "estradas ligando os povoados (%d)" % (res["estradas"] as Array).size())
	# fora dos povoados, o território diz o reino
	var t0 := Registro.obter("regioes", str(res["territorios"][0]))
	r.igual(str(t0.get("tipo", "")), "territorio", "o território é uma região grande")
	r.checar(Registro.todos("regioes").size() >= antes_reg + plano.size() + caps.size(), "regiões dos povoados e territórios")
	# limpa
	for f: Dictionary in res["povoados"]:
		GeradorVila.apagar(m, f)
	for tid: String in res["territorios"]:
		Registro.remover("regioes", tid)
	for eid: String in res["estradas"]:
		Registro.remover("estradas", eid)
	m.free()


func teste_construcoes_longe_ficam_nos_dados() -> void:
	var m := Mundo.new()
	(Engine.get_main_loop() as SceneTree).root.add_child(m)
	m.montar(512, 5, {"colinas": 0.0, "montanhas": 0.0, "detalhe": 0.0, "base": 6.0, "costa": 0.95})
	var alvo := Node3D.new()
	m.add_child(alvo)
	alvo.global_position = Vector3(40, 6, 40)
	m.alvo = alvo
	await (Engine.get_main_loop() as SceneTree).process_frame
	var d := Construcao.de_prefab(Registro.obter("prefabs", "casa"), "t_longe", Vector3(480, m.dados.altura(480, 480), 480), 0.0, "")
	Registro.registrar("construcoes", d, false)
	r.checar(m.construcao("t_longe") == null, "casa a 600 m não é montada")
	alvo.global_position = Vector3(470, 6, 470)
	m._atualizar_construcoes(true)
	r.checar(m.construcao("t_longe") != null, "chegou perto: a casa aparece")
	var c := m.construcao("t_longe")
	var i0 := -1
	for i in c.pecas.size():
		if c.peca(i) != null and c.peca(i).modulo["id"] == "parede":
			i0 = i
			break
	c.peca(i0).vida = 1.0
	c.estado["vida"][str(i0)] = 1.0
	alvo.global_position = Vector3(40, 6, 40)
	m._atualizar_construcoes()
	r.checar(m.construcao("t_longe") == null, "foi para longe: a casa sai da cena")
	r.checar(m.estado_construcoes().has("t_longe"), "e o estado dela fica guardado")
	alvo.global_position = Vector3(470, 6, 470)
	m._atualizar_construcoes(true)
	r.perto(float(m.construcao("t_longe").estado["vida"].get(str(i0), -1.0)), 1.0, 0.01, "voltou com a parede ainda quebrada")
	Registro.remover("construcoes", "t_longe")
	m.free()


func teste_ponte_por_linha() -> void:
	var m := Mundo.new()
	(Engine.get_main_loop() as SceneTree).root.add_child(m)
	m.montar(256, 5, {"colinas": 0.0, "montanhas": 0.0, "detalhe": 0.0, "base": 6.0, "costa": 1.2})
	# um vale fundo com água no meio
	var reg := {}
	for k in 9:
		PincelTerreno.aplicar(m.dados, "nivelar", Vector3(128, 0, 112 + k * 4), 7.0, 6.0, 0.2, 1.0, 1.0, 1.0, reg)
	Registro.registrar("lagos", {"id": "t_lago_ponte", "nome": "Rio", "centro": [128, 128], "raio": 9, "nivel": 3.5}, false)
	var a := Vector3(110, 0, 128)
	var b := Vector3(146, 0, 128)
	Navegacao.esquecer()
	r.checar(not Navegacao.linha_livre(m, Vector3(110, 6, 128), Vector3(146, 6, 128)), "sem ponte, a água funda bloqueia o caminho")
	var d := FerramentasConstrucao.def_ponte(m, a, b, "", "t_ponte", "Ponte")
	var tab := (d["pecas"] as Array).filter(func(pd: Dictionary) -> bool: return pd["m"] == "ponte")
	var pil := (d["pecas"] as Array).filter(func(pd: Dictionary) -> bool: return pd["m"] == "pilar")
	r.igual(tab.size(), 9, "36 m de ponte = 9 peças de 4 m")
	r.checar(pil.size() >= 4, "pilares onde ela fica alta (%d)" % pil.size())
	var meio: Dictionary = tab[4]
	var y_meio := float(d["pos"][1]) + float(meio["p"][1]) + 0.3
	r.checar(y_meio > 3.5 + 0.6, "o meio passa acima da água (%.1f m)" % y_meio)
	Registro.registrar("construcoes", d, false)
	var c := m.construcao("t_ponte")
	r.checar(c != null, "a ponte foi montada")
	if c:
		r.igual(c.apoiadas().size(), (d["pecas"] as Array).size(), "toda peça da ponte tem apoio (pontas e pilares)")
	r.checar(Navegacao.linha_livre(m, Vector3(110, 6, 128), Vector3(146, 6, 128)), "com a ponte, o caminho passa por cima")
	Registro.remover("construcoes", "t_ponte")
	Registro.remover("lagos", "t_lago_ponte")
	m.free()


func teste_materiais_de_chao_novos() -> void:
	var m := Mundo.new()
	(Engine.get_main_loop() as SceneTree).root.add_child(m)
	m.montar(256, 5, {"colinas": 0.0, "montanhas": 0.0, "detalhe": 0.0, "base": 6.0, "costa": 1.2})
	m.aplicar_materiais()
	var reg := {}
	for tipo: String in ["lama", "cascalho", "musgo", "cinzas"]:
		var i := ["lama", "cascalho", "musgo", "cinzas"].find(tipo)
		var c := Vector3(60 + i * 30, 6, 60)
		for k in 6:
			PincelTerreno.aplicar(m.dados, tipo, c, 5.0, 3.0, 0.3, 1.0, 0.0, 1.0, reg)
		r.igual(m.dados.material_em(c.x, c.z), tipo, "pintou %s" % tipo)
	r.perto(float(m.chao_em(Vector3(60, 6, 60)).get("velocidade", 0.0)), 0.75, 0.001, "a lama deixa mais lento")
	r.igual(str(m.chao_em(Vector3(90, 6, 60)).get("som_passo", "")), "passo_pedra", "o cascalho faz som de pedra")
	# a malha leva a segunda camada
	var arr := MalhaTerreno.arrays(m.dados, Vector2i(0, 0), 1)
	var cs2: PackedFloat32Array = arr[Mesh.ARRAY_CUSTOM0]
	var n := DadosTerreno.PEDACO + 1
	r.checar(cs2[(60 * n + 60) * 4] > 0.8, "o vértice pintado de lama vai cheio para a malha")
	var am := ArrayMesh.new()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], {}, MalhaTerreno.FORMATO)
	r.igual(am.get_surface_count(), 1, "a malha com CUSTOM0 é aceita")
	# grama tira a lama (desfazer também)
	PincelTerreno.reverter(m.dados, reg, -1.0)
	r.igual(m.dados.material_em(60, 60), "grama", "desfazer tira a lama")
	# salvar e carregar mantém a segunda camada
	m.dados.somar_pintura(100, 100, 6, 1.0)
	var pasta := "user://teste_chao2"
	m.dados.salvar(pasta)
	var d2 := DadosTerreno.new(256, 5)
	d2.carregar(pasta)
	r.checar(d2.pintura_vertice(100, 100, 6.0, 0.0)[6] > 0.9, "o musgo pintado volta depois de carregar")
	for f in DirAccess.get_files_at(pasta):
		DirAccess.remove_absolute(pasta.path_join(f))
	DirAccess.remove_absolute(pasta)
	m.free()
