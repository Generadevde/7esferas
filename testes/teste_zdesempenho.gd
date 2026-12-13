extends Node
## Etapa 10 (desempenho): mede o custo das partes que mais pesam e guarda em
## user://desempenho.json (o relatório docs/DESEMPENHO.md usa estes números).
## Os limites são folgados, para pegar regressões grandes, não para medir a
## placa de vídeo (aqui roda sem tela).

var r: Object
var _med := {}


func _mundo() -> Mundo:
	Mundo.dimensao = ""
	var m := Mundo.new()
	add_child(m)
	m.montar(512, 9, {"colinas": 0.2, "montanhas": 0.0, "detalhe": 0.2, "base": 6.0, "costa": 0.95})
	var pop := Populacao.new()
	pop.mundo = m
	var alvo := Node3D.new()
	m.add_child(alvo)
	alvo.global_position = Vector3(256, 0, 256)
	pop.alvo = alvo
	m.populacao = pop
	m.add_child(pop)
	return m


func _registros(m: Mundo, n: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	for i in n:
		var f := GeradorPessoas.gerar(1000 + i, {"idade": rng.randf_range(16, 70)})
		f["id"] = "d_%d" % i
		var p := Vector3(rng.randf_range(10, 500), 6, rng.randf_range(10, 500))
		f["posicao"] = [p.x, p.y, p.z]
		m.populacao.registros[f["id"]] = f


func _ms(c: Callable, vezes := 1) -> float:
	var t0 := Time.get_ticks_usec()
	for i in vezes:
		c.call()
	return (Time.get_ticks_usec() - t0) / 1000.0 / vezes


func teste_custos_da_simulacao() -> void:
	var m := _mundo()
	_registros(m, 1000)
	var rng := RandomNumberGenerator.new()
	rng.seed = 1
	_med["vida_mundo_dia_1000"] = _ms(func() -> void: VidaMundo.dia(m.sociedade, m.populacao.registros, rng), 3)
	_med["sociedade_dia_1000"] = _ms(func() -> void:
		Relogio.minutos += 1440.0
		m.sociedade._novo_dia(Relogio.dia()), 2)
	Relogio.minutos -= 2880.0
	_med["regional_1000"] = _ms(func() -> void:
		m.populacao._min_antes = Relogio.minutos - 60.0
		m.populacao._regional(), 5)
	_med["checkpoint_mundo"] = _ms(func() -> void: m.poder_global.checkpoint(), 3)
	var pg := m.poder_global
	var t0 := Time.get_ticks_usec()
	var id := pg.executar(Registro.obter("magias", "c05_primavera_absoluta"), Vector3(256, 6, 256), "")
	var quadros := 0
	var pior := 0.0
	while pg.ativos.has(id) and quadros < 2000:
		var q0 := Time.get_ticks_usec()
		pg._process(1.0 / 60.0)
		pior = maxf(pior, (Time.get_ticks_usec() - q0) / 1000.0)
		quadros += 1
	_med["cataclismo_planeta_total_ms"] = (Time.get_ticks_usec() - t0) / 1000.0
	_med["cataclismo_pior_quadro_ms"] = pior
	_med["cataclismo_quadros"] = quadros
	r.checar(float(_med["vida_mundo_dia_1000"]) < 1500.0, "um dia da vida de 1000 pessoas longe: %.1f ms" % _med["vida_mundo_dia_1000"])
	r.checar(float(_med["regional_1000"]) < 300.0, "simulação regional de 1000: %.1f ms" % _med["regional_1000"])
	r.checar(pior < 120.0, "o cataclismo não trava um quadro (pior %.1f ms)" % pior)
	m.free()


func teste_custo_por_npc_com_corpo() -> void:
	var m := _mundo()
	var ps: Array = []
	for i in 40:
		var f := GeradorPessoas.gerar(500 + i, {"idade": 30.0})
		f["id"] = "dn_%d" % i
		f["posicao"] = [200.0 + (i % 8) * 4.0, 6.0, 200.0 + int(i / 8) * 4.0]
		m.populacao.registros[f["id"]] = f
		ps.append(f["id"])
	m.populacao.alvo.global_position = Vector3(214, 6, 208)
	m.populacao.encher_agora()
	var vivos := m.populacao.vivos.size()
	var t0 := Time.get_ticks_usec()
	var n := 0
	while n < 120:
		await get_tree().process_frame
		n += 1
	var por_quadro := (Time.get_ticks_usec() - t0) / 1000.0 / n
	_med["npcs_com_corpo"] = vivos
	_med["quadro_com_npcs_ms"] = por_quadro
	r.checar(vivos >= 30, "ganharam corpo (%d)" % vivos)
	r.checar(por_quadro < 250.0, "quadro com %d NPCs (sem tela): %.1f ms" % [vivos, por_quadro])
	m.free()
	var arq := FileAccess.open("user://desempenho.json", FileAccess.WRITE)
	if arq:
		arq.store_string(JSON.stringify(_med, "\t"))
