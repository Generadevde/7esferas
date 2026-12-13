extends Node
## Gente perto do jogador por peso, sem teto (REGRAS, "Gente e desempenho"):
## a capacidade sobe enquanto os quadros aguentam e desce quando caem; a
## população respeita o orçamento (os mais perto primeiro, os mais longe saem
## primeiro); níveis de detalhe pela distância; vizinhança por grade.

var r: Object


func _mundo() -> Mundo:
	Mundo.dimensao = ""
	var m := Mundo.new()
	add_child(m)
	m.montar(512, 9, {"colinas": 0.0, "montanhas": 0.0, "detalhe": 0.0, "base": 6.0, "costa": 0.95})
	var pop := Populacao.new()
	pop.mundo = m
	var alvo := Node3D.new()
	m.add_child(alvo)
	alvo.global_position = Vector3(256, 6, 256)
	pop.alvo = alvo
	m.populacao = pop
	m.add_child(pop)
	return m


func _encher(m: Mundo, n: int, espaco: float) -> void:
	var lado := int(ceil(sqrt(n)))
	for i in n:
		var f := GeradorPessoas.gerar(3000 + i, {"idade": 30.0, "sem_equipamento": true})
		f["id"] = "orc_%d" % i
		f["posicao"] = [256.0 + ((i % lado) - lado * 0.5) * espaco, 6.0, 256.0 + (int(i / lado) - lado * 0.5) * espaco]
		m.populacao.registros[f["id"]] = f


func _peso_vivos(m: Mundo) -> float:
	var s := 0.0
	for p: Pessoa in m.populacao.vivos.values():
		s += Orcamento.peso(p)
	return s


func teste_capacidade_sem_teto() -> void:
	Orcamento.fixar(-1.0)
	Orcamento.capacidade = 40.0
	Orcamento.demanda = true
	for i in 40:
		Orcamento.ajustar(Orcamento.fps_alvo())
	r.checar(Orcamento.capacidade > 200.0, "com folga e gente esperando, a capacidade passa do antigo teto (%.0f)" % Orcamento.capacidade)
	Orcamento.uso_atual = 300.0
	var antes := Orcamento.capacidade
	Orcamento.ajustar(Orcamento.fps_alvo() * 0.3)
	r.checar(Orcamento.capacidade < antes * 0.6, "quadros muito baixos: corta logo (%.0f → %.0f)" % [antes, Orcamento.capacidade])
	for i2 in 30:
		Orcamento.ajustar(5.0)
	r.perto(Orcamento.capacidade, Orcamento.MINIMO, 0.01, "nunca abaixo do mínimo")
	Orcamento.demanda = false
	var c0 := Orcamento.capacidade
	Orcamento.ajustar(Orcamento.fps_alvo())
	r.perto(Orcamento.capacidade, c0, 0.01, "sem ninguém esperando, não cresce à toa")
	Orcamento.modo_teste()


func teste_populacao_respeita_o_orcamento() -> void:
	var m := _mundo()
	_encher(m, 120, 8.0)
	Orcamento.fixar(30.0)
	m.populacao.encher_agora()
	await get_tree().process_frame
	var w := _peso_vivos(m)
	r.checar(w <= 30.0 * 1.05 and m.populacao.vivos.size() >= 20, "cabe no orçamento de 30 (%d corpos, peso %.1f)" % [m.populacao.vivos.size(), w])
	# os que ganharam corpo são os mais perto
	var mais_longe_vivo := 0.0
	for p: Pessoa in m.populacao.vivos.values():
		mais_longe_vivo = maxf(mais_longe_vivo, p.global_position.distance_to(Vector3(256, p.global_position.y, 256)))
	var algum_mais_perto_sem_corpo := false
	for id: String in m.populacao.registros:
		if not m.populacao.vivos.has(id):
			var pp: Array = m.populacao.registros[id]["posicao"]
			if Vector2(float(pp[0]) - 256.0, float(pp[2]) - 256.0).length() < mais_longe_vivo - 6.0:
				algum_mais_perto_sem_corpo = true
	r.checar(not algum_mais_perto_sem_corpo, "os mais perto primeiro")
	# mais orçamento: todos (mais que o antigo teto de 64)
	Orcamento.fixar(400.0)
	m.populacao.encher_agora()
	r.igual(m.populacao.vivos.size(), 120, "sem teto: os 120 ganham corpo")
	# orçamento cai: os mais longe voltam ao registro, ninguém some
	Orcamento.fixar(40.0)
	m.populacao._t = 0.0
	m.populacao._process(0.6)
	w = _peso_vivos(m)
	r.checar(w <= 40.0 * 1.05 + 1.0, "passou do orçamento: tira os mais longe (peso %.1f)" % w)
	r.igual(m.populacao.registros.size(), 120, "ninguém se perde")
	Orcamento.modo_teste()
	m.free()


func teste_detalhe_pela_distancia() -> void:
	var m := _mundo()
	Orcamento.lod = true
	var perto := Pessoa.new(GeradorPessoas.gerar(3500, {"idade": 30.0, "sem_equipamento": true}))
	var longe := Pessoa.new(GeradorPessoas.gerar(3501, {"idade": 30.0, "sem_equipamento": true}))
	for p: Pessoa in [perto, longe]:
		p.mundo = m
		m.entidades.add_child(p)
	perto.global_position = Vector3(260, 6.2, 256)
	longe.global_position = Vector3(256 + 85, m.altura(256 + 85, 256) + 0.05, 256)
	await get_tree().process_frame
	perto.definir_detalhe(Orcamento.detalhe_para(4.0))
	longe.definir_detalhe(Orcamento.detalhe_para(85.0))
	r.igual(perto.detalhe, 0, "perto: tudo")
	r.igual(longe.detalhe, 2, "longe: espaçado")
	r.igual(longe.collision_mask, 1, "longe não esbarra em gente")
	r.checar(Orcamento.peso(longe) < Orcamento.peso(perto), "longe pesa menos")
	# longe anda sem física, seguindo o chão
	var x0 := longe.global_position.x
	longe.querer_dir = Vector3(1, 0, 0)
	for i in 40:
		await get_tree().physics_frame
	r.checar(longe.global_position.x > x0 + 0.5, "anda longe (%.1f → %.1f)" % [x0, longe.global_position.x])
	r.perto(longe.global_position.y, m.altura(longe.global_position.x, longe.global_position.z), 0.2, "no chão")
	# em luta volta a tudo
	longe.em_combate = 5.0
	await get_tree().physics_frame
	await get_tree().physics_frame
	r.igual(longe.detalhe, 0, "em luta: detalhe total")
	r.igual(longe.collision_mask, 1 | 2, "e volta a esbarrar")
	Orcamento.modo_teste()
	m.free()


func teste_vizinhanca_por_grade() -> void:
	var m := _mundo()
	var ps: Array = []
	for i in 6:
		var p := Pessoa.new(GeradorPessoas.gerar(3600 + i, {"idade": 30.0, "sem_equipamento": true}))
		p.mundo = m
		m.entidades.add_child(p)
		p.global_position = Vector3(256 + i * 10.0, 6.2, 256)
		ps.append(p)
	await get_tree().physics_frame
	var achou := Vizinhanca.perto(m, Vector3(256, 6, 256), 15.0)
	r.checar(achou.has(ps[0]) and achou.has(ps[1]), "acha quem está perto")
	r.checar(not achou.has(ps[2]) and not achou.has(ps[5]), "não traz quem está longe")
	m.free()
	Vizinhanca.limpar()
