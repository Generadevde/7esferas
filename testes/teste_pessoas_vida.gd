extends RefCounted
## Etapa 7 (vida): personalidade, moradores, decisões da Mente, caminho com
## porta até a cama, lutar ou fugir, população perto/longe, memória e afinidade.

var r: Object


func _arvore() -> SceneTree:
	return Engine.get_main_loop() as SceneTree


func _mundo() -> Mundo:
	var m := Mundo.new()
	_arvore().root.add_child(m)
	m.montar(256, 5, {"colinas": 0.0, "montanhas": 0.0, "detalhe": 0.0, "base": 6.0, "costa": 0.95})
	return m


func _pessoa(m: Mundo, f: Dictionary, pos: Vector3, com_mente := true) -> Pessoa:
	var p := Pessoa.new(f)
	p.mundo = m
	m.entidades.add_child(p)
	pos.y = m.altura(pos.x, pos.z) + 0.1
	p.global_position = pos
	var ia := ControleIA.new(p)
	p.add_child(ia)
	if com_mente:
		var mt := Mente.new(p)
		p.add_child(mt)
		ia.mente = mt
	m.terreno.ancoras.append(p)
	return p


func _esperar(seg: float) -> void:
	var t := 0.0
	while t < seg:
		await _arvore().physics_frame
		t += 1.0 / 60.0


func teste_personalidade_12_tracos() -> void:
	var f := GeradorPessoas.gerar(42, {})
	var p: Dictionary = f["personalidade"]
	r.igual(p.size(), 12, "12 traços")
	for k: String in ["ambicao", "honestidade", "lealdade", "ganancia", "curiosidade", "orgulho", "sociabilidade", "compaixao", "prudencia", "coragem", "crueldade", "agressividade"]:
		r.checar(p.has(k), "tem " + k)
	var soma := 0.0
	for i in 200:
		soma += float(GeradorPessoas.gerar(i, {})["personalidade"]["crueldade"])
	r.perto(soma / 200.0, 0.25, 0.06, "a média segue a distribuição (crueldade ~0,25)")
	GeradorPessoas.marcar_traco(f, "honestidade", -0.2)
	r.checar(float(f["personalidade"]["honestidade"]) < float(p.get("honestidade", 1.0)) + 0.001, "o traço muda com a vida")


func teste_moradores_por_cama() -> void:
	var m := _mundo()
	var d := Construcao.de_prefab(Registro.obter("prefabs", "casa_grande"), "t_mor", Vector3(128, 6, 128), 0.0)
	Registro.registrar("construcoes", d, false)
	var c := m.construcao("t_mor")
	var lista := Moradores.gerar_para(c, "SOL", 7)
	var lugares := 0
	for pt: Dictionary in c.pontos("dormir"):
		lugares += int(pt.get("capacidade", 1))
	r.igual(lista.size(), lugares, "cada cama dorme quantos cabe")
	r.checar(lista.any(func(x: Dictionary) -> bool: return Idade.anos(x["ficha"]) < 16.0), "a casa grande tem filhos")
	var a: Dictionary = lista[0]["ficha"]
	r.checar(str((a.get("relacoes", {}) as Dictionary).get(str(lista[1]["id"]), {}).get("tipo", "")) == "familia", "quem mora junto é família")
	r.igual(str(a["esfera"]), "energia", "a cultura dá a esfera")
	Registro.remover("construcoes", "t_mor")
	m.free()


func teste_decisoes_por_necessidade_e_hora() -> void:
	var m := _mundo()
	var antes := Relogio.minutos
	var p := _pessoa(m, GeradorPessoas.gerar(5, {"idade": 30.0, "profissao": "ferreiro"}), Vector3(100, 0, 100))
	var mt := p.get_node("Mente") as Mente
	Relogio.minutos = floorf(Relogio.minutos / Relogio.mpd()) * Relogio.mpd() + 23.5 * 60.0
	p.ficha["necessidades"]["sono"] = 20.0
	var s := mt._pontuar()
	r.checar(float(s["dormir"]) > float(s.get("trabalhar", 0.0)) and float(s["dormir"]) >= float(s["conversar"]), "de noite com sono, dormir ganha")
	Relogio.minutos = floorf(Relogio.minutos / Relogio.mpd()) * Relogio.mpd() + 10.0 * 60.0
	p.ficha["necessidades"]["sono"] = 90.0
	p.ficha["fome"] = 90.0
	s = mt._pontuar()
	var melhor := ""
	var mv := -INF
	for k: String in s:
		if float(s[k]) > mv:
			mv = float(s[k])
			melhor = k
	r.igual(melhor, "trabalhar", "no turno, o ferreiro trabalha")
	p.ficha["fome"] = 5.0
	s = mt._pontuar()
	r.checar(float(s["comer"]) > float(s["trabalhar"]), "com muita fome, comer passa na frente")
	Relogio.minutos = antes
	m.free()


func teste_lutar_ou_fugir() -> void:
	var m := _mundo()
	var forte := _pessoa(m, GeradorPessoas.gerar(1, {"idade": 35.0, "nivel": 30}), Vector3(60, 0, 60), false)
	var crianca := _pessoa(m, GeradorPessoas.gerar(2, {"idade": 8.0}), Vector3(64, 0, 60))
	var guarda := _pessoa(m, GeradorPessoas.gerar(3, {"idade": 30.0, "profissao": "guarda", "personalidade": {"coragem": 0.8, "prudencia": 0.2}}), Vector3(66, 0, 60))
	r.checar(not (crianca.get_node("Mente") as Mente).vai_lutar(forte), "a criança foge de alguém muito forte")
	r.checar((guarda.get_node("Mente") as Mente).vai_lutar(crianca), "o guarda corajoso encara")
	m.free()


func teste_vai_para_a_cama_pela_porta() -> void:
	for pref: String in ["cabana", "casa", "casa_grande"]:
		await _cama_pela_porta(pref)


func _cama_pela_porta(pref: String) -> void:
	var m := _mundo()
	var antes := Relogio.minutos
	var escala := Relogio.escala
	var d := Construcao.de_prefab(Registro.obter("prefabs", pref), "t_cab", Vector3(128, 6, 128), 0.0)
	Registro.registrar("construcoes", d, false)
	var c := m.construcao("t_cab")
	var cama := int(c.pontos("dormir")[0]["peca"])
	var f := GeradorPessoas.gerar(9, {"idade": 30.0})
	f["casa"] = {"c": "t_cab", "i": cama}
	f["necessidades"]["sono"] = 5.0
	Relogio.minutos = floorf(Relogio.minutos / Relogio.mpd()) * Relogio.mpd() + 23.0 * 60.0
	Relogio.escala = 0.0
	var porta := c.portas()[0] as Dictionary
	var fora: Vector3 = (porta["fora"] as Vector3) + ((porta["fora"] as Vector3) - (porta["dentro"] as Vector3)).normalized() * 6.0
	var p := _pessoa(m, f, fora)
	await _esperar(1.0)
	var mt := p.get_node("Mente") as Mente
	mt._decidir()
	r.igual(mt.acao, "dormir", "decidiu dormir")
	r.checar(mt._rota.size() >= 2, "a rota passa pela porta (%d pontos)" % mt._rota.size())
	# toda cama da casa tem caminho desde a porta (andar de cima pela escada)
	for pt: Dictionary in c.pontos("dormir"):
		var pu := c.ponto_uso(int(pt["peca"]))
		r.checar(not c.caminho(c.portas()[0]["dentro"], pu["pos"]).is_empty(), "%s: dá para chegar na cama %d" % [pref, int(pt["peca"])])
	await _esperar(16.0)
	r.checar(c.dentro(p.global_position), "%s: entrou na casa" % pref)
	r.checar(c.peca(int(porta["peca"])).aberta, "%s: abriu a porta" % pref)
	r.checar(mt._chegou, "%s: chegou na cama" % pref)
	Relogio.minutos = antes
	Relogio.escala = escala
	Registro.remover("construcoes", "t_cab")
	m.free()


func teste_memoria_testemunha_e_boato() -> void:
	var m := _mundo()
	var a := _pessoa(m, GeradorPessoas.gerar(11, {"idade": 30.0}), Vector3(100, 0, 100), false)
	var b := _pessoa(m, GeradorPessoas.gerar(12, {"idade": 30.0}), Vector3(200, 0, 200), false)
	var e := Cronica.registrar("destruicao", "A torre de teste desabou.", [], "Lugar de teste", "regiao", {"posicao": Vector3(105, 6, 100)})
	r.igual(Memoria.sabe(a.ficha, "destruicao").size(), 1, "quem estava perto viu")
	r.igual(Memoria.sabe(b.ficha, "destruicao").size(), 0, "quem estava longe não sabe")
	var rng := RandomNumberGenerator.new()
	var boato := Memoria.contar(a.ficha, b.ficha, rng)
	r.igual(str(boato.get("evento", "")), str(e["id"]), "contou numa conversa")
	r.checar(float(Memoria.sabe(b.ficha, "destruicao")[0]["confianca"]) < 1.0, "quem ouviu sabe como boato")
	Cronica.entradas.erase(e)
	m.free()


func teste_afinidade() -> void:
	var m := _mundo()
	var a := _pessoa(m, GeradorPessoas.gerar(21, {"idade": 30.0}), Vector3(100, 0, 100), false)
	var b := _pessoa(m, GeradorPessoas.gerar(22, {"idade": 30.0}), Vector3(102, 0, 100), false)
	for i in 30:
		Relacoes.mudar_afinidade(a, b, 2.5)
	r.checar(Relacoes.afinidade(a, b) >= 60.0, "conversando muito, a afinidade sobe")
	r.igual(str(a.ficha["relacoes"][str(b.ficha["id"])]["tipo"]), "amigo")
	b.receber_golpe({"dano": 20.0, "de": a, "dir": Vector3.FORWARD})
	r.checar(Relacoes.afinidade(b, a) < 0.0, "levar um golpe derruba a afinidade de quem apanhou")
	r.igual(Memoria.sabe(b.ficha, "atacado").size(), 1, "e fica na memória")
	m.free()


func teste_populacao_perto_e_longe() -> void:
	var m := _mundo()
	var d := {"id": "t_hab", "ficha": GeradorPessoas.gerar(31, {"idade": 30.0}), "pos": [100, 6, 100]}
	Registro.registrar("habitantes", d, false)
	var pop := Populacao.new()
	pop.mundo = m
	var alvo := Node3D.new()
	m.add_child(alvo)
	alvo.global_position = Vector3(110, 6, 100)
	pop.alvo = alvo
	m.add_child(pop)
	pop._t = 0.0
	pop._process(0.6)
	r.checar(pop.vivos.has("t_hab"), "perto do jogador a pessoa ganha corpo")
	var p := pop.pessoa("t_hab")
	p.ficha["fome"] = 42.0
	alvo.global_position = Vector3(250, 6, 250)
	pop._t = 0.0
	pop._process(0.6)
	r.checar(not pop.vivos.has("t_hab"), "longe vira registro")
	r.perto(float(pop.registros["t_hab"]["fome"]), 42.0, 0.5, "e guarda o que mudou")
	var est := pop.estado()
	r.checar(est.has("t_hab"), "vai para o save")
	Registro.remover("habitantes", "t_hab")
	m.free()
