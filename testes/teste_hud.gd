extends RefCounted
## Fome, missões, exploração do mapa e a imagem do mundo (o que o HUD novo usa).

var r: Object


func teste_fome_desce_e_trava_vida() -> void:
	var p := Pessoa.new({"id": "fome1", "nome": "Teste", "fome": 100.0})
	p.estado = "normal"
	var escala := Relogio.escala
	Relogio.escala = 1.0
	# um dia inteiro de jogo
	p._fome(Relogio.mpd())
	r.perto(float(p.ficha["fome"]), 100.0 - 100.0 / Pessoa.DIAS_FOME, 0.5, "um dia gasta 1/5 da fome")
	p.ficha["fome"] = 0.0
	p.atributos.vida = 50.0
	p._fome(1.0)
	r.checar(p.atributos.tem_fonte("fome"), "faminto põe o modificador")
	r.perto(p.atributos.valor("regen_vida"), 0.0, 0.001, "faminto: vida não regenera")
	p._fome(100000.0)
	r.perto(p.atributos.vida, p.atributos.valor("vida_max") * 0.1, 0.01, "a fome sozinha não mata (para em 10%)")
	p.comer(40.0)
	r.checar(not p.atributos.tem_fonte("fome"), "comer tira o modificador")
	r.perto(float(p.ficha["fome"]), 40.0, 0.01)
	Relogio.escala = escala
	p.free()


func teste_missoes_rastreio_e_conclusao() -> void:
	Missoes.limpar()
	var id := Missoes.adicionar({"titulo": "A", "objetivos": [{"texto": "um"}, {"texto": "dois", "total": 2}]})
	r.igual(Missoes.rastreada_id, id, "a primeira missão passa a ser seguida")
	r.igual(str(Missoes.rastreada()["titulo"]), "A")
	Missoes.avancar(id, 0)
	Missoes.avancar(id, 1)
	r.igual(str(Missoes.achar(id)["estado"]), "ativa", "ainda falta 1 de 2")
	Missoes.avancar(id, 1)
	r.igual(str(Missoes.achar(id)["estado"]), "feita", "todos os objetivos feitos fecham a missão")
	r.igual(Missoes.rastreada_id, "", "nada mais para seguir")
	var est := Missoes.estado()
	Missoes.limpar()
	r.igual(Missoes.lista.size(), 0)
	r.igual((est["lista"] as Array).size(), 1, "o estado salvo guarda a lista")


func teste_missao_mostra_ambicao_sem_missoes() -> void:
	Missoes.limpar()
	var p := Pessoa.new({"id": "amb1", "ambicao": "Fundar uma ordem"})
	Missoes.jogador = p
	r.igual(str(Missoes.rastreada().get("descricao", "")), "Fundar uma ordem")
	Missoes.jogador = null
	p.free()


func teste_exploracao_revela_e_salva() -> void:
	var e := Exploracao.new(1024)
	r.perto(e.fracao(), 0.0, 0.0001)
	e.revelar(Vector3(512, 0, 512), 100.0)
	r.checar(e.visto(512, 512), "o centro foi visto")
	r.checar(not e.visto(50, 50), "longe não foi visto")
	r.checar(e.fracao() > 0.0 and e.fracao() < 0.1)
	var arq := "user://teste_explorado.bin"
	e.salvar(arq)
	var e2 := Exploracao.new(1024)
	e2.carregar(arq)
	r.perto(e2.fracao(), e.fracao(), 0.0001, "carregou igual")
	r.checar(e2.visto(512, 512))
	DirAccess.remove_absolute(arq)
	e.free()
	e2.free()


func teste_imagem_do_mundo() -> void:
	var d := DadosTerreno.new(512, 3)
	var img := ImagemMundo.desenhar(d, 64)
	r.igual(img.get_width(), 64)
	var c := img.get_pixel(32, 32)
	r.checar(c.g > 0.2, "o meio do mundo é terra (verde)")
	var borda := img.get_pixel(0, 0)
	r.checar(borda.b > borda.r, "a borda do mundo é mar (azul)")


func teste_dicas_do_tutorial() -> void:
	for id: String in ["comeco", "luta", "magia", "meditar", "item", "pessoa", "diario", "mapa", "procurado", "dimensao", "chefe", "titulo", "duelo", "reparo", "salvar"]:
		var t := Dicas.texto(id)
		r.checar(t != "" and not t.contains("—"), "a dica %s tem texto com as teclas de verdade (%s)" % [id, t])
