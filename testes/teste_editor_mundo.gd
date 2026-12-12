extends RefCounted
## Editor de mundo: pincéis, desfazer, estrada, regiões com nome, lagos,
## gerador que mantém o que foi feito à mão.

var r: Object


func _dados() -> DadosTerreno:
	var d := DadosTerreno.new(256, 5)
	d.gerador["colinas"] = 0.0
	d.gerador["montanhas"] = 0.0
	d.gerador["detalhe"] = 0.0
	d.gerador["base"] = 6.0
	d.gerador["costa"] = 1.2
	d.configurar(256, 5)
	return d


func teste_elevar_e_desfazer() -> void:
	var d := _dados()
	var antes := d.altura(128, 128)
	var reg := {}
	var mexidos := PincelTerreno.aplicar(d, "elevar", Vector3(128, antes, 128), 6.0, 5.0, 0.5, 1.0, 0.0, 1.0, reg)
	r.checar(not mexidos.is_empty(), "mexeu em pedaços")
	r.checar(d.altura(128, 128) > antes + 2.0, "o centro subiu")
	r.perto(d.altura(140, 140), antes, 0.01, "fora do raio não mexe")
	PincelTerreno.reverter(d, reg, -1.0)
	r.perto(d.altura(128, 128), antes, 0.001, "desfazer volta exatamente")
	PincelTerreno.reverter(d, reg, 1.0)
	r.checar(d.altura(128, 128) > antes + 2.0, "refazer sobe de novo")


func teste_suavizar_e_terracear() -> void:
	var d := _dados()
	var reg := {}
	PincelTerreno.aplicar(d, "elevar", Vector3(128, 6, 128), 2.0, 20.0, 0.0, 0.5, 0.0, 1.0, reg)
	var pico := d.altura(128, 128)
	for i in 20:
		PincelTerreno.aplicar(d, "suavizar", Vector3(128, 6, 128), 6.0, 10.0, 0.3, 0.1, 0.0, 1.0, reg)
	r.checar(d.altura(128, 128) < pico, "suavizar baixa o pico")
	var reg2 := {}
	for i in 40:
		PincelTerreno.aplicar(d, "terracear", Vector3(100, 6, 100), 5.0, 10.0, 0.0, 0.2, 0.0, 4.0, reg2)
	var h := d.altura(100, 100)
	r.perto(fposmod(h + 2.0, 4.0) - 2.0, 0.0, 0.3, "terracear leva para um degrau de 4 m (%.2f)" % h)


func teste_pintar_e_estrada() -> void:
	var d := _dados()
	var reg := {}
	PincelTerreno.aplicar(d, "pedra", Vector3(60, 6, 60), 3.0, 10.0, 0.0, 1.0, 0.0, 1.0, reg)
	var p := d.pintura_vertice(60, 60, d.altura(60, 60), 0.0)
	r.checar(p[1] > 0.9, "pintou pedra")
	var reg2 := {}
	PincelTerreno.estrada(d, Vector3(20, 6, 20), Vector3(60, 6, 20), 3.0, reg2)
	var pe := d.pintura_vertice(40, 20, d.altura(40, 20), 0.0)
	r.checar(pe[0] > 0.5, "a estrada pinta terra no caminho")


func teste_protegido() -> void:
	var d := _dados()
	var antes := d.altura(128, 128)
	PincelTerreno.aplicar(d, "elevar", Vector3(128, 6, 128), 6.0, 5.0, 0.5, 1.0, 0.0, 1.0, {},
		func(vx: int, vz: int) -> bool: return vx > 100)
	r.perto(d.altura(128, 128), antes, 0.001, "zona intocável não muda")


func teste_gerador_mantem_o_manual() -> void:
	var d := _dados()
	var reg := {}
	var base := d.altura(128, 128)
	PincelTerreno.aplicar(d, "elevar", Vector3(128, 6, 128), 4.0, 5.0, 0.0, 1.0, 0.0, 1.0, reg)
	var subiu := d.altura(128, 128) - base
	d.gerador["base"] = 10.0
	d.configurar(256, 5)
	r.perto(d.altura(128, 128), d.altura_base(128, 128) + subiu, 0.01, "a base mudou e o que foi feito à mão continua por cima")


func teste_regiao_e_lago() -> void:
	var m := Mundo.new()
	(Engine.get_main_loop() as SceneTree).root.add_child(m)
	m.montar(256, 5, {"colinas": 0.0, "montanhas": 0.0, "detalhe": 0.0, "base": 6.0, "costa": 1.2})
	Registro.registrar("regioes", {"id": "teste_vale", "nome": "Vale de Teste", "area": [[10, 10], [60, 10], [60, 60], [10, 60]]}, false)
	r.igual(m.nome_lugar(Vector3(30, 0, 30)), "Vale de Teste")
	r.igual(m.nome_lugar(Vector3(100, 0, 100)), "Lugar sem nome")
	Registro.registrar("lagos", {"id": "teste_lago", "nome": "Lago", "centro": [128, 128], "raio": 10, "nivel": 7.5}, false)
	r.perto(m.nivel_agua(130, 128), 7.5, 0.001, "no lago, o nível é o do lago")
	r.perto(m.nivel_agua(200, 200), m.dados.nivel_mar, 0.001, "fora, o do mar")
	r.igual(m.lagos.get_child_count() >= 1, true, "o lago aparece")
	Registro.remover("regioes", "teste_vale")
	Registro.remover("lagos", "teste_lago")
	m.free()


func _dados_clima(temp: float, umid: float) -> DadosTerreno:
	var d := _dados()
	d.gerador["temperatura"] = temp
	d.gerador["umidade"] = umid
	d.gerador["variacao_clima"] = 0.0
	d.definir_biomas(Registro.todos("biomas"))
	return d


func teste_biomas_pelo_clima() -> void:
	r.checar(Registro.todos("biomas").size() >= 16, "os biomas da lista dele estão no registro")
	r.igual(str(_dados_clima(0.9, 0.08).bioma_em(128, 128).get("id")), "deserto")
	r.igual(str(_dados_clima(0.02, 0.5).bioma_em(128, 128).get("id")), "neve")
	r.igual(str(_dados_clima(0.9, 0.9).bioma_em(128, 128).get("id")), "floresta_tropical")
	r.igual(str(_dados_clima(0.55, 0.45).bioma_em(128, 128).get("id")), "campos")
	var d := _dados_clima(0.55, 0.45)
	var c0 := d.clima_em(128, 128, 10.0)
	var c1 := d.clima_em(128, 128, 110.0)
	r.checar(c1.x < c0.x - 0.3, "no alto faz mais frio")
	var des := _dados_clima(0.9, 0.08)
	var p := des.pintura_vertice(128, 128, des.altura(128, 128), 0.0)
	r.checar(p[2] > 0.8, "o deserto tem areia no chão")
	var w := d.pesos_naturais(128, 128, 10.0)
	var soma := 0.0
	for v in w:
		soma += v
	r.perto(soma, 1.0, 0.001, "os pesos somam 1")


func teste_pincel_de_bioma_e_desfazer() -> void:
	var d := _dados_clima(0.55, 0.45)
	var reg := {}
	var mex := PincelTerreno.pintar_bioma(d, "vulcao", Vector3(100, 6, 100), 10.0, reg)
	r.checar(not mex.is_empty(), "mexeu em pedaços")
	r.igual(str(d.bioma_em(100, 100).get("id")), "vulcao")
	r.igual(str(d.bioma_em(160, 160).get("id")), "campos", "longe continua o do clima")
	var mis := d.mistura_bioma(101, 99)
	r.checar(mis[4] > 0.5, "o vulcão põe pedra")
	PincelTerreno.reverter(d, reg, -1.0)
	r.igual(str(d.bioma_em(100, 100).get("id")), "campos", "desfazer volta ao do clima")
	PincelTerreno.reverter(d, reg, 1.0)
	r.igual(str(d.bioma_em(100, 100).get("id")), "vulcao", "refazer pinta de novo")
	# salvar e abrir de novo
	var pasta := "user://teste_biomas"
	d.salvar(pasta)
	var d2 := _dados_clima(0.55, 0.45)
	d2.carregar(pasta)
	d2.definir_biomas(Registro.todos("biomas"))
	r.igual(str(d2.bioma_em(100, 100).get("id")), "vulcao", "o bioma pintado volta depois de salvar")
	for arq in DirAccess.get_files_at(pasta):
		DirAccess.remove_absolute(pasta.path_join(arq))


func _plantas_no_pedaco(d: DadosTerreno) -> int:
	var n := Natureza.new(d)
	n._defs = Registro.todos("plantas")
	var total := 0
	for cz in range(1, 3):
		for cx in range(1, 3):
			var p := n.posicoes(Vector2i(cx, cz))
			for id: String in p:
				if id != "pedra":
					total += (p[id] as Array).size()
	n.free()
	return total


func teste_bioma_muda_as_plantas() -> void:
	var tropical := _plantas_no_pedaco(_dados_clima(0.9, 0.9))
	var deserto := _plantas_no_pedaco(_dados_clima(0.9, 0.08))
	r.checar(tropical > deserto * 4, "floresta tropical tem muito mais plantas que o deserto (%d × %d)" % [tropical, deserto])


func teste_rio_curva_leito_e_corrente() -> void:
	var s := Rio.suavizar([[20, 128], [80, 140], [140, 128]])
	r.checar(s.size() > 50, "a curva tem uma amostra a cada 2 m (%d)" % s.size())
	var m := Mundo.new()
	(Engine.get_main_loop() as SceneTree).root.add_child(m)
	m.montar(256, 5, {"colinas": 0.0, "montanhas": 0.0, "detalhe": 0.0, "base": 6.0, "costa": 0.95})
	var d := m.dados
	# um morro no meio do caminho: a água não sobe, o leito corta o morro
	PincelTerreno.aplicar(d, "elevar", Vector3(80, 6, 130), 12.0, 6.0, 0.3, 1.0, 0.0, 1.0, {})
	var curva := Rio.calcular_curva(d, [[30, 128], [80, 130], [130, 128]])
	var sobe := false
	for i in range(1, curva.size()):
		if float(curva[i][1]) > float(curva[i - 1][1]) + 0.0001:
			sobe = true
	r.checar(not sobe, "o nível do rio nunca sobe")
	var reg := {}
	PincelTerreno.leito(d, curva, 6.0, 1.5, reg)
	var meio: Array = curva[curva.size() / 2]
	r.checar(d.altura(float(meio[0]), float(meio[2])) < float(meio[1]) - 1.0, "o leito fica abaixo da água no meio do morro")
	Registro.registrar("rios", {"id": "teste_rio", "nome": "Rio", "pontos": [[30, 128], [130, 128]], "curva": curva,
		"largura": 6.0, "velocidade": 2.0, "fluido": "agua"}, false)
	var ag := m.agua_em(60, 128.5)
	r.checar(float(ag["nivel"]) > d.nivel_mar, "dentro do rio o nível é o do rio")
	r.checar((ag["corrente"] as Vector3).x > 1.5, "a corrente vai para a foz")
	r.perto(float(m.agua_em(60, 160)["nivel"]), d.nivel_mar, 0.001, "fora do rio é o mar")
	r.checar(m.lagos.get_child_count() >= 1, "a faixa de água aparece")
	PincelTerreno.reverter(d, reg, -1.0)
	Registro.remover("rios", "teste_rio")
	m.free()


func teste_lava_queima() -> void:
	var m := Mundo.new()
	var raiz := (Engine.get_main_loop() as SceneTree).root
	raiz.add_child(m)
	m.montar(256, 5, {"colinas": 0.0, "montanhas": 0.0, "detalhe": 0.0, "base": 6.0, "costa": 0.95})
	Registro.registrar("lagos", {"id": "teste_lava", "nome": "Lava", "centro": [128, 128], "raio": 8, "nivel": 6.5, "fluido": "lava"}, false)
	var f := GeradorPessoas.gerar(hash("lava"), {"idade": 25.0, "esfera": "energia"})
	f["id"] = "teste_lava_p"
	var p := Pessoa.new(f)
	p.mundo = m
	m.entidades.add_child(p)
	p.global_position = Vector3(128, 6.0, 128)
	p._checar_fluido(1.0)
	r.checar(p.estados.tem("queimadura"), "quem pisa na lava pega queimadura")
	Registro.remover("lagos", "teste_lava")
	m.free()


func _mundo_teste(temp: float) -> Mundo:
	var m := Mundo.new()
	(Engine.get_main_loop() as SceneTree).root.add_child(m)
	m.montar(256, 5, {"colinas": 0.0, "montanhas": 0.0, "detalhe": 0.0, "base": 6.0, "costa": 0.95, "temperatura": temp, "umidade": 0.5, "variacao_clima": 0.0})
	m.dados.definir_biomas(Registro.todos("biomas"))
	return m


func teste_clima_molha_e_neva() -> void:
	var antes := Relogio.minutos
	var m := _mundo_teste(0.55)
	m.clima.forcar("chuva")
	m.clima.intensidade = 1.0
	m.clima._t_olhar = 0.0
	for i in 20:
		Relogio.minutos += 10.0
		m.clima._process(0.1)
	r.checar(m.clima.molhado > 0.5, "a chuva molha o chão (%.2f)" % m.clima.molhado)
	r.checar(m.ceu.nublado > 0.6, "o céu fecha")
	r.checar(m.ceu.fator_clima > 1.5, "a névoa engrossa")
	m.free()
	var f := _mundo_teste(0.03)
	f.clima.forcar("chuva")
	f.clima.intensidade = 1.0
	f.clima._t_olhar = 0.0
	for i in 40:
		Relogio.minutos += 10.0
		f.clima._process(0.1)
	r.checar(f.clima.neve_chao > 0.5, "no frio a chuva vira neve que acumula (%.2f)" % f.clima.neve_chao)
	r.checar(f.clima.molhado < 0.1, "e não molha")
	f.free()
	Relogio.minutos = antes


func teste_regiao_fixa_o_tempo_e_perigos() -> void:
	var antes := Relogio.minutos
	var m := _mundo_teste(0.12)
	Registro.registrar("regioes", {"id": "teste_neblina", "nome": "Vale", "area": [[0, 0], [256, 0], [256, 256], [0, 256]], "clima_fixo": "neblina", "som": "pantano"}, false)
	m.clima._t_olhar = 0.0
	m.clima._process(0.1)
	r.igual(m.clima.tipo, "neblina", "a região fixa o tempo")
	r.igual(str(m.dados.bioma_em(128, 128).get("id")), "tundra")
	Relogio.minutos = floorf(Relogio.minutos / Relogio.mpd()) * Relogio.mpd() + 2.0 * 60.0
	r.checar(m.perigos_em(Vector3(128, 6, 128)).has("frio"), "de noite a tundra é fria")
	Relogio.minutos = floorf(Relogio.minutos / Relogio.mpd()) * Relogio.mpd() + 13.0 * 60.0
	r.checar(not m.perigos_em(Vector3(128, 6, 128)).has("frio") or Relogio.estacao() == 3, "de dia não (fora do inverno)")
	Registro.remover("regioes", "teste_neblina")
	m.free()
	Relogio.minutos = antes


func teste_mapa_topografico() -> void:
	var m := _mundo_teste(0.55)
	PincelTerreno.aplicar(m.dados, "elevar", Vector3(128, 6, 128), 30.0, 40.0, 0.2, 1.0, 0.0, 1.0, {})
	var img := ImagemMundo.topografico(m.dados, 128)
	var escuros := 0
	for j in 128:
		for i in 128:
			var c := img.get_pixel(i, j)
			if c.r < 0.6 and c.g < 0.5 and c.b < 0.4:
				escuros += 1
	r.checar(escuros > 30, "o morro tem curvas de nível (%d pixels)" % escuros)
	m.free()


func teste_material_do_chao() -> void:
	var m := _mundo_teste(0.55)
	PincelTerreno.aplicar(m.dados, "areia", Vector3(60, 6, 60), 4.0, 10.0, 0.0, 1.0, 0.0, 1.0, {})
	r.igual(m.dados.material_em(60, 60), "areia")
	r.igual(m.dados.material_em(150, 150), "grama")
	r.perto(float(m.chao_em(Vector3(60, 6, 60)).get("velocidade", 1.0)), 0.88, 0.001, "na areia se anda mais devagar")
	m.free()
