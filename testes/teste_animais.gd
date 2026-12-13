extends Node
## Animais (PLANO_100, parte 11): serpente e peixe sem pernas, asas e pernas
## no voo, bicho com sede vai beber, peixe fica na água (fora dela perde a
## vida), montaria que voa controlada por quem monta e treino com o dono.

var r: Object


func _mundo() -> Mundo:
	var m := Mundo.new()
	(Engine.get_main_loop() as SceneTree).root.add_child(m)
	m.montar(256, 5, {"colinas": 0.0, "montanhas": 0.0, "detalhe": 0.0, "base": 6.0, "costa": 0.95})
	return m


func _bicho(m: Mundo, esp: String, pos: Vector3, mente := false) -> Bicho:
	var rng := RandomNumberGenerator.new()
	rng.seed = 2
	var f := Bicho.nova_ficha(esp, rng, {})
	f["idade"] = 10.0
	var b := Bicho.new(f)
	b.mundo = m
	m.entidades.add_child(b)
	b.global_position = Vector3(pos.x, m.altura(pos.x, pos.z) + 0.1, pos.z)
	m.terreno.ancoras.append(b)
	if mente:
		var ia := ControleIA.new(b)
		b.add_child(ia)
		var mb := MenteBicho.new(b)
		b.add_child(mb)
		ia.mente_bicho = mb
		mb.lar = b.global_position
	return b


func _esperar(seg: float) -> void:
	var t := 0.0
	while t < seg:
		await get_tree().physics_frame
		t += 1.0 / 60.0


## Um ponto com água funda e a terra mais perto dele.
func _agua(m: Mundo) -> Array:
	for r2 in range(4, 128, 4):
		for i in 32:
			var q := Vector3(128, 0, 128) + Vector3(cos(TAU * i / 32.0), 0, sin(TAU * i / 32.0)) * float(r2)
			if m.nivel_agua(q.x, q.z) - m.altura(q.x, q.z) > 1.5:
				var terra := q
				var passo := (Vector3(128, 0, 128) - q).normalized()
				while m.nivel_agua(terra.x, terra.z) - m.altura(terra.x, terra.z) > 0.0:
					terra += passo
				return [q, terra + passo * 6.0]
	return []


func teste_serpente_e_peixe_sem_pernas() -> void:
	var m := _mundo()
	var s := _bicho(m, "serpente_das_brumas", Vector3(120, 0, 120))
	var p := _bicho(m, "peixe_dimensional", Vector3(124, 0, 120))
	var cs := s.corpo as CorpoBicho
	var cp := p.corpo as CorpoBicho
	r.checar(not cs.pivos.has("PernaFE") and cs.pivos.has("Seg3") and cs.pivos.has("CaudaP"), "serpente: corpo em segmentos, sem pernas")
	r.checar(not cp.pivos.has("PernaFE") and cp.pivos.has("BarbatanaE") and cp.pivos.has("Cauda"), "peixe: cauda e barbatanas, sem pernas")
	for nome: String in ["andar", "morder", "morrer", "nadar", "deitado", "defender"]:
		r.checar(cs.anim.has_animation(nome) and cp.anim.has_animation(nome), "as duas têm '%s'" % nome)
	# a onda: os segmentos giram de lado andando
	cs.tocar("andar", 0.0)
	cs.anim.seek(0.25, true)
	var giro := absf((cs.pivos["Seg3"] as Node3D).rotation.y)
	r.checar(giro > 0.05, "a serpente ondula (%.2f)" % giro)
	r.checar(p.aquatico() and not s.aquatico(), "o peixe vive na água")
	m.free()


func teste_asas_e_pernas_no_voo() -> void:
	var m := _mundo()
	var g := _bicho(m, "grifo", Vector3(128, 0, 128))
	var cg := g.corpo as CorpoBicho
	cg.tocar("planar", 0.0)
	cg.anim.seek(0.1, true)
	var asa := cg.pivos["AsaE"] as Node3D
	r.checar(absf(asa.rotation.y) < 0.3 and absf(asa.rotation.z) < 0.4, "planando, a asa fica aberta e quase reta (%.2f, %.2f)" % [asa.rotation.y, asa.rotation.z])
	r.checar((cg.pivos["PernaTE"] as Node3D).rotation.x > 0.6, "as pernas de trás vão para trás no voo")
	cg.tocar("parado", 0.0)
	cg.anim.seek(0.1, true)
	r.checar(absf(asa.rotation.y) > 1.0, "pousado, a asa fica fechada")
	m.free()


func teste_bicho_com_sede_vai_beber() -> void:
	var m := _mundo()
	await m.esperar_chao(Vector3(128, 0, 128))
	var ag := _agua(m)
	if ag.is_empty():
		r.checar(false, "o mundo de teste não tem água")
		m.free()
		return
	var v := _bicho(m, "vaca", ag[1], true)
	v.ficha["sede"] = 10.0
	var mb := v.get_node("MenteBicho") as MenteBicho
	await _esperar(1.0)
	r.igual(mb.acao, "beber", "com sede, vai beber")
	var antes := v.global_position.distance_to(mb.destino)
	await _esperar(8.0)
	r.checar(v.global_position.distance_to(mb.destino) < antes, "andou até a beira")
	await _esperar(12.0)
	r.checar(float(v.ficha.get("sede", 0.0)) > 50.0, "e bebeu (%.0f)" % float(v.ficha.get("sede", 0.0)))
	m.free()


func teste_peixe_fora_dagua_perde_a_vida() -> void:
	var m := _mundo()
	await m.esperar_chao(Vector3(128, 0, 128))
	var p := _bicho(m, "peixe_dimensional", Vector3(128, 0, 128))
	p.global_position.y = m.altura(128, 128) + 0.1
	var vida := p.atributos.vida
	await _esperar(10.0)
	if p.estado != "nadando":
		r.checar(p.atributos.vida < vida, "fora d'água, o peixe perde a vida (%.0f → %.0f)" % [vida, p.atributos.vida])
	else:
		r.checar(true, "(caiu na água)")
	m.free()


func teste_montaria_que_voa() -> void:
	var m := _mundo()
	await m.esperar_chao(Vector3(128, 0, 128))
	var j := Pessoa.new(GeradorPessoas.gerar(5, {"idade": 30.0}))
	j.mundo = m
	j.eh_jogador = true
	m.entidades.add_child(j)
	j.global_position = Vector3(128, m.altura(128, 128) + 0.1, 128)
	var g := _bicho(m, "grifo", Vector3(130, 0, 128))
	g.dom()["dono"] = str(j.ficha["id"])
	g.ficha["equip"] = {"sela": "sela"}
	j.montar(g)
	await _esperar(0.3)
	var y0 := g.global_position.y
	j.querer_subir = true
	await _esperar(2.0)
	j.querer_subir = false
	r.checar(g.voando and g.global_position.y > y0 + 4.0, "segurando pular: o grifo sobe (%.1f m)" % (g.global_position.y - y0))
	r.checar(j.global_position.distance_to(g.global_position) < 3.0, "e quem monta vai junto")
	var est := g.atributos.estamina
	await _esperar(0.5)
	r.checar(g.atributos.estamina < est, "voar cansa a montaria")
	j.querer_descer = true
	await _esperar(4.0)
	j.querer_descer = false
	await _esperar(1.0)
	r.checar(not g.voando, "segurando esquivar: desceu e pousou")
	j.desmontar()
	m.free()


func teste_treino_com_o_dono() -> void:
	var m := _mundo()
	await m.esperar_chao(Vector3(128, 0, 128))
	var j := Pessoa.new(GeradorPessoas.gerar(6, {"idade": 30.0}))
	j.mundo = m
	m.entidades.add_child(j)
	j.global_position = Vector3(128, m.altura(128, 128) + 0.1, 128)
	var c := _bicho(m, "cao", Vector3(129, 0, 128))
	c.dom()["dono"] = str(j.ficha["id"])
	r.checar(TreinoBicho.treinar(j, c).begins_with("!"), "sem especialidade, não treina")
	TreinoBicho.escolher(c, "corrida")
	var vel := c.atributos.valor("velocidade")
	var txt := ""
	for i in 5:
		j.atributos.estamina = j.atributos.valor("estamina_max")
		c.atributos.estamina = c.atributos.valor("estamina_max")
		txt = TreinoBicho.treinar(j, c)
	r.igual(TreinoBicho.grau(c), 1, "5 treinos: grau 1 (%s)" % txt)
	r.checar(c.atributos.valor("velocidade") > vel, "mais rápido (%.1f → %.1f)" % [vel, c.atributos.valor("velocidade")])
	r.checar(int(c.dom().get("confianca", 0)) >= 5, "e confia mais no dono")
	# guarda: avisa de quem é hostil perto do dono
	TreinoBicho.escolher(c, "guarda")
	var inim := Pessoa.new(GeradorPessoas.gerar(7, {"idade": 30.0, "hostis": ["todos"]}))
	inim.mundo = m
	m.entidades.add_child(inim)
	inim.global_position = j.global_position + Vector3(8, 0, 0)
	await get_tree().physics_frame
	r.checar(TreinoBicho.vigiar(c, j) == inim, "cão de guarda vê o inimigo chegando")
	m.free()


func teste_nivel_da_regiao_sobe_com_os_dias() -> void:
	var m := Mundo.new()
	(Engine.get_main_loop() as SceneTree).root.add_child(m)
	m.montar(256, 5, {"colinas": 0.0, "montanhas": 0.0, "detalhe": 0.0, "base": 6.0, "costa": 1.2})
	var antes := Relogio.minutos
	Relogio.minutos = 0.0
	r.igual(NivelRegiao.nivel(m, Vector3(100, 6, 100)), 1, "no começo do mundo, nível 1")
	Relogio.minutos = 1440.0 * 2.0 + 10.0
	r.igual(NivelRegiao.nivel(m, Vector3(100, 6, 100)), 2, "2 dias depois, nível 2")
	Relogio.minutos = 1440.0 * 9.0
	r.igual(NivelRegiao.nivel(m, Vector3(100, 6, 100)), 5, "9 dias: nível 5")
	Registro.registrar("regioes", {"id": "t_reg_nivel", "nome": "Mata Funda", "area": [[80, 80], [120, 80], [120, 120], [80, 120]], "nivel_extra": 3}, false)
	r.igual(NivelRegiao.nivel(m, Vector3(100, 6, 100)), 8, "a região pode somar níveis")
	# o bicho entra no nível da região e fica mais forte
	var rng := RandomNumberGenerator.new()
	rng.seed = 4
	var f := Bicho.nova_ficha("lobo", rng)
	var b := Bicho.new(f)
	b.mundo = m
	m.entidades.add_child(b)
	b.global_position = Vector3(100, m.altura(100, 100) + 0.1, 100)
	await (Engine.get_main_loop() as SceneTree).process_frame
	await (Engine.get_main_loop() as SceneTree).process_frame
	r.igual(int(b.ficha["nivel"]), 8, "o lobo nasce no nível da região")
	var vida_esp := float(Registro.obter("especies", "lobo")["atributos"]["vida_max"])
	r.perto(b.atributos.valor("vida_max"), vida_esp * (1.0 + 0.12 * 7), 0.5, "com mais vida (+12% por nível)")
	r.checar(Evolucao.xp_derrota_niveis(1, 8) > Evolucao.xp_derrota_niveis(1, 1) * 5, "e dá mais experiência a quem derrota")
	# o dia passa: sobe junto (nunca desce)
	Relogio.minutos = 1440.0 * 11.0
	b._dia_novo(12)
	r.igual(int(b.ficha["nivel"]), 9, "um dia novo com a região mais alta: o lobo sobe")
	Registro.remover("regioes", "t_reg_nivel")
	Relogio.minutos = 0.0
	b._dia_novo(1)
	r.igual(int(b.ficha["nivel"]), 9, "não desce")
	Relogio.minutos = antes
	b.queue_free()
	await (Engine.get_main_loop() as SceneTree).process_frame
	m.free()
