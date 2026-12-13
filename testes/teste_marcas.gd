extends Node
## Etapa 4: Marcas, meditação, tempo, invocação, mente, anular, condições e
## reflexão — tudo pelo mesmo executor.

var r: Object


func _pessoa(id: String, pos: Vector3, extra := {}) -> Pessoa:
	var f := GeradorPessoas.gerar(hash(id), {"idade": 25.0, "esfera": "energia"})
	f["id"] = id
	for k: String in extra:
		f[k] = extra[k]
	var p := Pessoa.new(f)
	add_child(p)
	p.global_position = pos
	p.set_physics_process(false)
	return p


func _esperar(seg: float) -> void:
	var t := 0.0
	while t < seg:
		await get_tree().process_frame
		t += get_process_delta_time()


func _limpar() -> void:
	for c in get_children():
		c.free()
	for raiz: Node in [get_tree().root, get_tree().current_scene]:
		if raiz == null:
			continue
		for c2 in raiz.get_children():
			if c2 is InstanciaMagia or c2 is NucleoMagia or c2 is RastroMagia or c2 is MarcaLugar or (c2 is Pessoa and c2.ficha.get("invocado", false)):
				c2.free()
	InstanciaMagia.projeteis.clear()
	InstanciaMagia.feixes.clear()
	InstanciaMagia.barreiras.clear()
	PecaTempo.zonas.clear()


func _lancar(quem: Pessoa, id: String, mira: Vector3, alvo: Node3D = null) -> InstanciaMagia:
	return InstanciaMagia.lancar(quem, Registro.obter("magias", id), mira, alvo)


func teste_marca_de_elite_dobra_e_some_quando_o_criador_morre() -> void:
	var criador := _pessoa("criador", Vector3.ZERO)
	var alvo := _pessoa("portador", Vector3(0, 0, -4))
	await get_tree().process_frame
	var forca := alvo.atributos.valor("forca")
	_lancar(criador, "marca_de_elite", alvo.global_position + Vector3(0, 1, 0), alvo)
	await _esperar(1.3)
	r.checar(alvo.marcas.tem("marca_de_elite"), "a marca foi posta")
	r.perto(alvo.atributos.valor("forca"), forca * 2.0, 0.01, "dobrou a força")
	var e := criador.atributos.energia
	await _esperar(1.2)
	r.checar(criador.atributos.energia < e, "a marca gasta a energia de quem criou")
	Barramento.emitir("morte", {"alvo": "criador"})
	r.checar(not alvo.marcas.tem("marca_de_elite"), "quem criou morreu: a marca some")
	r.perto(alvo.atributos.valor("forca"), forca, 0.01, "os atributos voltam")
	_limpar()


func teste_marca_salva_sem_duplicar() -> void:
	var p := _pessoa("drag", Vector3.ZERO, {"esfera": "peculiaridade"})
	await get_tree().process_frame
	var forca := p.atributos.valor("forca")
	_lancar(p, "marca_do_dragao", Vector3(0, 1, -5))
	await _esperar(0.3)
	var com_marca := p.atributos.valor("forca")
	r.perto(com_marca, forca * 3.0, 0.01, "superforça")
	var salvo := p.estado_salvo()
	salvo["id"] = "drag2"
	var q := Pessoa.new(salvo)
	add_child(q)
	await get_tree().process_frame
	r.perto(q.atributos.valor("forca"), com_marca, 0.01, "carregar não soma a marca de novo")
	q.marcas.remover(str(q.marcas.lista[0]["uid"]), "teste")
	r.perto(q.atributos.valor("forca"), forca, 0.01, "tirar a marca volta ao normal")
	_limpar()


func teste_marca_condicional_e_fenix() -> void:
	var p := _pessoa("fenix", Vector3.ZERO)
	await get_tree().process_frame
	var forca := p.atributos.valor("forca")
	_lancar(p, "ultima_chama", Vector3(0, 1, -5))
	await _esperar(0.7)
	r.perto(p.atributos.valor("forca"), forca, 0.01, "com vida cheia não vale")
	p.atributos.vida = p.atributos.valor("vida_max") * 0.2
	await _esperar(0.7)
	r.checar(p.atributos.valor("forca") > forca * 1.5, "com vida baixa vale")
	_lancar(p, "marca_da_fenix", Vector3(0, 1, -5))
	await _esperar(0.3)
	p.morrer(null)
	r.igual(p.estado, "normal", "a Fênix impediu a morte")
	r.checar(p.atributos.vida > 0.0)
	p.morrer(null)
	r.igual(p.estado, "morto", "só uma vez")
	_limpar()


func teste_meditacao_descobre_e_da_pista() -> void:
	# 1.5: só se liga o que a pessoa conhece (as peças da Esfera Cinérgica e outras)
	var p := _pessoa("med", Vector3.ZERO, {"magias": [], "pecas_conhecidas": ["condensar", "lancar", "explodir", "feixe", "onda"]})
	await get_tree().process_frame
	p.atributos.base["percepcao"] = 20.0
	p.atributos._mudou()
	var senha := Magias.senha(Magias.normalizar(Registro.obter("magias", "esfera_cinergica")))
	r.checar(senha.size() >= Magias.SENHA_MIN, "a senha tem pelo menos 4 passos")
	var r1 := Meditacao.tentar(p, [senha[0], senha[1], "selo:vida", "selo:vida"])
	r.checar(bool(r1["vibra"]), "duas peças certas no lugar: vibra")
	r.checar(int(r1["certas"]) >= 2, "com percepção alta mostra quantas")
	var curta := Meditacao.tentar(p, senha.slice(0, 3))
	r.igual(str(curta["descobriu"]), "", "só as peças (sem os selos) não descobre")
	var r2 := Meditacao.tentar(p, senha)
	r.igual(str(r2["descobriu"]), "esfera_cinergica", "acertou a combinação")
	r.checar(p.conjurador.conhece("esfera_cinergica"))
	p.atributos.base["percepcao"] = 5.0
	p.atributos._mudou()
	var r3 := Meditacao.tentar(p, ["condensar", "feixe", "onda"])
	r.igual(int(r3["certas"]), -1, "com pouca percepção não mostra quantas")
	_limpar()


func teste_tempo_congela_projeteis_e_pessoas() -> void:
	var a := _pessoa("tempo_a", Vector3.ZERO)
	var b := _pessoa("tempo_b", Vector3(0, 0, -8), {"hostis": ["tempo_a"]})
	await get_tree().process_frame
	_lancar(a, "prisao_temporal", b.global_position + Vector3(0, 1, 0), b)
	await _esperar(0.2)
	r.perto(PecaTempo.fator_em(b.global_position + Vector3(0, 1, 0), null), 0.0, 0.001, "projétil de outro dentro fica parado")
	r.checar(Relogio.locais.has(b.get_instance_id()), "o relógio local do alvo mudou")
	r.checar(not Relogio.locais.has(a.get_instance_id()), "quem lança fica de fora")
	_limpar()
	Relogio.locais.clear()


func teste_invocacao_luta_do_lado_de_quem_chamou() -> void:
	var a := _pessoa("chama", Vector3.ZERO, {"esfera": "ancestralidade"})
	var ini := _pessoa("inimigo_chama", Vector3(0, 0, -10), {"hostis": ["chama"]})
	await get_tree().process_frame
	_lancar(a, "guardiao_ancestral", Vector3(0, 1, -5))
	await _esperar(1.0)
	var invocados := get_tree().get_nodes_in_group("pessoas").filter(func(n: Node) -> bool: return (n as Pessoa).ficha.get("invocado", false))
	r.igual(invocados.size(), 1, "um espírito")
	if invocados.size() == 1:
		var s: Pessoa = invocados[0]
		r.checar(not Relacoes.hostil(s, a), "não ataca quem chamou")
		r.checar(Relacoes.hostil(s, ini), "ataca o inimigo de quem chamou")
		r.checar(Relacoes.hostil(ini, s), "o inimigo ataca o espírito")
	_limpar()


func teste_mente_vontade_resiste() -> void:
	var fraco := _pessoa("mente_a", Vector3.ZERO)
	var forte := _pessoa("mente_b", Vector3(0, 0, -3))
	await get_tree().process_frame
	fraco.atributos.base["forca_funcional"] = 5.0
	fraco.atributos._mudou()
	forte.atributos.base["forca_funcional"] = 60.0
	forte.atributos.base["percepcao"] = 60.0
	forte.atributos._mudou()
	forte.estados.por("medo", fraco)
	r.checar(not forte.estados.tem("medo"), "vontade muito maior resiste")
	fraco.estados.por("medo", forte)
	r.checar(fraco.estados.tem("medo"), "quem tem pouca vontade fica com medo")
	_limpar()


func teste_anular_desfaz_o_mais_fraco() -> void:
	var a := _pessoa("anula_a", Vector3.ZERO)
	var b := _pessoa("anula_b", Vector3(0, 0, -12))
	await get_tree().process_frame
	a.atributos.base["forca_funcional"] = 40.0
	a.atributos._mudou()
	var tiro := {"id": "tiro_lento", "nome": "T", "esfera": "energia",
		"pecas": [{"tipo": "lancar", "origem": "si", "velocidade": 4, "alcance": 30, "dano": 10}]}
	InstanciaMagia.lancar(b, tiro, Vector3(0, 1.0, 0))
	await _esperar(0.2)
	r.igual(InstanciaMagia.projeteis.size(), 1)
	var anular := {"id": "anu", "nome": "A", "esfera": "tempo", "pecas": [{"tipo": "anular", "origem": "si", "raio": 40, "potencia": 1}]}
	InstanciaMagia.lancar(a, anular, Vector3(0, 1, -5))
	await _esperar(0.2)
	r.igual(InstanciaMagia.projeteis.filter(func(q: Dictionary) -> bool: return q["vivo"]).size(), 0, "o projétil mais fraco sumiu")
	_limpar()


func teste_condicao_e_nao() -> void:
	var a := _pessoa("cond", Vector3.ZERO)
	await get_tree().process_frame
	Relogio.restaurar({"minutos": 12.0 * 60.0})
	var inst := InstanciaMagia.new()
	inst.dono = a
	inst.def = Magias.normalizar({"nome": "c", "esfera": "energia", "pecas": []})
	r.checar(inst.condicao_ok({"condicao": "dia"}, {}), "de dia")
	r.checar(not inst.condicao_ok({"condicao": "noite"}, {}), "não é noite")
	r.checar(inst.condicao_ok({"condicao": "noite", "negar": true}, {}), "NÃO noite")
	r.checar(inst.condicao_ok({"condicao": "noite", "condicao2": "dia", "combinar": "ou"}, {}), "noite OU dia")
	r.checar(not inst.condicao_ok({"condicao": "noite", "condicao2": "dia", "combinar": "e"}, {}), "noite E dia")
	inst.free()
	_limpar()


func teste_espelho_devolve_o_projetil() -> void:
	var a := _pessoa("atira_esp", Vector3.ZERO)
	var b := _pessoa("espelho", Vector3(0, 0, -8), {"esfera": "peculiaridade"})
	await get_tree().process_frame
	_lancar(b, "pele_de_espelho", Vector3(0, 1, 5))
	await _esperar(0.2)
	var vb := b.atributos.vida
	var va := a.atributos.vida
	var tiro := {"id": "tiro_esp", "nome": "T", "esfera": "energia",
		"pecas": [{"tipo": "lancar", "origem": "si", "velocidade": 30, "alcance": 40, "dano": 15}]}
	InstanciaMagia.lancar(a, tiro, b.global_position + Vector3(0, 1, 0), b)
	await _esperar(1.0)
	r.perto(b.atributos.vida, vb, 0.01, "o espelho não levou dano")
	r.checar(a.atributos.vida < va, "o projétil voltou e acertou quem lançou")
	_limpar()
