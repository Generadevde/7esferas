extends Node
## 1.5: os quadros mais lentos andando até um povoado, com o que aconteceu em
## cada um (corpos criados, construções montadas e o tempo de cada parte do
## jogo, pelo Perfil). Roda sem tela:
##   FOTO_ROTEIRO=desempenho15 godot --headless --path .

var F = Fotografo


func rodar() -> void:
	await F.esperar(5)
	if not Projeto.existe("fotos_esferas"):
		Projeto.criar("Esferas", 4096, 11, "fotos_esferas")
		Projeto.abrir("fotos_esferas")
		var m0 := Mundo.new()
		add_child(m0)
		m0.montar()
		PovoamentoInicial.povoar(m0, {"semente": 11, "vilas": 1, "aldeias": 1})
		m0.salvar()
		Projeto.salvar_info()
		m0.queue_free()
		await F.esperar(2)
	Projeto.abrir("fotos_esferas")
	Relogio.restaurar({"minutos": 2 * 1440.0 + 11.0 * 60.0})
	get_tree().change_scene_to_file("res://interface/jogo.tscn")
	await F.esperar(3)
	var jogo := get_tree().current_scene
	while not jogo.get("pronto"):
		await F.esperar(5)
	var jog: Pessoa = jogo.get("jogador")
	var m: Mundo = jogo.get("mundo")
	var ctrl: Node = jogo.get("controle")
	ctrl.set("ativo", false)
	# um notebook a ~45 quadros por segundo (a física fica a 60): o caso dos trancos
	Engine.max_fps = 45
	jog.querer_dir = Vector3.ZERO
	# (2) andando até a construção mais longe de 300 m, para pegar uma vila
	var alvo := jog.global_position
	var melhor := 1.0e9
	for dc: Dictionary in Registro.todos("construcoes"):
		var pp: Array = dc.get("pos", [0, 0, 0])
		var pc := Vector3(float(pp[0]), float(pp[1]), float(pp[2]))
		var d := pc.distance_to(jog.global_position)
		if d > 300.0 and d < melhor:
			melhor = d
			alvo = pc
	print("ALVO a %.0f m" % melhor)
	Engine.max_fps = 0
	var quadros: Array = []
	Perfil.ligado = true
	Perfil.colher()
	var t_ant := Time.get_ticks_usec()
	var viv_ant: int = m.populacao.vivos.size()
	var con_ant: int = m.construcoes.get_child_count()
	for k2 in 900:
		var dir := alvo - jog.global_position
		dir.y = 0
		if dir.length() < 15.0:
			break
		jog.querer_dir = dir.normalized()
		jog.querer_olhar = dir.normalized()
		jog.querer_correr = true
		await get_tree().process_frame
		var t2 := Time.get_ticks_usec()
		var viv: int = m.populacao.vivos.size()
		var con: int = m.construcoes.get_child_count()
		quadros.append({"ms": (t2 - t_ant) / 1000.0, "corpos": viv - viv_ant, "constr": con - con_ant, "k": k2, "partes": Perfil.colher()})
		viv_ant = viv
		con_ant = con
		t_ant = t2
	quadros.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a["ms"]) > float(b["ms"]))
	var soma := 0.0
	for q: Dictionary in quadros:
		soma += float(q["ms"])
	print("ANDOU %d quadros, média %.1f ms" % [quadros.size(), soma / maxf(1.0, quadros.size())])
	for i in mini(15, quadros.size()):
		var q2: Dictionary = quadros[i]
		var partes: Dictionary = q2["partes"]
		var nomes: Array = partes.keys()
		nomes.sort_custom(func(a: String, b: String) -> bool: return float(partes[a]) > float(partes[b]))
		var txt := ", ".join(nomes.slice(0, 4).map(func(n: String) -> String: return "%s %.0f" % [n, float(partes[n])]))
		print("LENTO %.1f ms (quadro %d): +%d corpos, %+d construções | %s" % [float(q2["ms"]), int(q2["k"]), int(q2["corpos"]), int(q2["constr"]), txt])
	# a média de cada parte
	var tot := {}
	for q3: Dictionary in quadros:
		for n2: String in (q3["partes"] as Dictionary):
			tot[n2] = float(tot.get(n2, 0.0)) + float(q3["partes"][n2])
	var ns: Array = tot.keys()
	ns.sort_custom(func(a: String, b: String) -> bool: return float(tot[a]) > float(tot[b]))
	print("MEDIA " + ", ".join(ns.map(func(n3: String) -> String: return "%s %.1f" % [n3, float(tot[n3]) / maxf(1.0, quadros.size())])))
