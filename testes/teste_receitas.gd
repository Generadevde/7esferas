extends Node
## Etapa 10: as receitas de referência da seção 22 (sem script exclusivo):
## Espadas do Sentinela, Teleporte Ocular, Buraco Negro, Ecos de Batalha e a
## vila viva de ponta a ponta (vila por módulos, NPCs e facção, invasão,
## magia derrubando parede, caminho livre, missão de reparo, salvar e voltar).

var r: Object
var _ids: Array = []


func _pessoa(id: String, pos: Vector3, extra := {}, pai: Node = null) -> Pessoa:
	var f := GeradorPessoas.gerar(hash(id), {"idade": 25.0})
	f["id"] = id
	for k: String in extra:
		f[k] = extra[k]
	var p := Pessoa.new(f)
	(pai if pai else self).add_child(p)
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
	for c2: Node in get_tree().root.get_children():
		if c2 is InstanciaMagia or c2 is NucleoMagia or c2 is RastroMagia:
			c2.free()
	InstanciaMagia.projeteis.clear()
	InstanciaMagia.feixes.clear()
	InstanciaMagia.barreiras.clear()
	PecaTempo.zonas.clear()


func teste_espadas_do_sentinela() -> void:
	var a := _pessoa("sentinela", Vector3(0, 0, 0))
	var b := _pessoa("alvo_s", Vector3(0, 0, -9), {"hostis": ["sentinela"]})
	a.ficha["hostis"] = ["alvo_s"]
	var vida := b.atributos.vida
	var inst := InstanciaMagia.lancar(a, Registro.obter("magias", "espadas_do_sentinela"), b.global_position, b)
	await _esperar(0.4)
	var espadas := 0
	for pc: Variant in inst._ativas:
		if pc is PecaOrbitais:
			espadas = (pc as PecaOrbitais)._formas.size()
	r.igual(espadas, 6, "seis espadas em órbita")
	await _esperar(3.0)
	r.checar(b.atributos.vida < vida, "procuram o inimigo e acertam")
	inst.cancelar()
	await _esperar(0.2)
	r.igual(InstanciaMagia.projeteis.filter(func(q: Dictionary) -> bool: return q["inst"] == inst).size(), 0, "cancelar some com todas")
	_limpar()


func teste_teleporte_ocular_valida_o_destino() -> void:
	var a := _pessoa("teleportador", Vector3(0, 0, 0))
	var def := Registro.obter("magias", "teleporte_ocular")
	InstanciaMagia.lancar(a, def, Vector3(0, 0, -10), null)
	await _esperar(1.5)
	r.checar(a.global_position.distance_to(Vector3(0, 0, 0)) > 3.0, "foi para onde olhou (%s)" % a.global_position)
	_limpar()


func teste_buraco_negro_puxa_fere_e_colapsa() -> void:
	var a := _pessoa("singular", Vector3(0, 0, 0))
	var b := _pessoa("puxado", Vector3(3, 0, -10), {"hostis": ["singular"]})
	a.ficha["hostis"] = ["puxado"]
	b.set_physics_process(true)
	var vida := b.atributos.vida
	var inst := InstanciaMagia.lancar(a, Registro.obter("magias", "buraco_negro"), Vector3(0, 0, -10), b)
	await _esperar(4.0)
	r.checar(b.atributos.vida < vida, "o campo fere quem está perto")
	r.checar(inst.dano_total > 0.0, "o executor contou")
	await _esperar(8.0)
	r.checar(not is_instance_valid(inst) or inst._acabou, "colapsou e terminou")
	_limpar()


func teste_ecos_de_batalha() -> void:
	var a := _pessoa("ecoador", Vector3(0, 0, 0))
	var antes := get_tree().get_nodes_in_group("pessoas").size()
	InstanciaMagia.lancar(a, Registro.obter("magias", "ecos_de_batalha"), Vector3(0, 0, -5), null)
	await _esperar(7.0)
	r.checar(get_tree().get_nodes_in_group("pessoas").size() > antes, "os ecos aparecem (registro e invocação, sem loot)")
	for n: Node in get_tree().get_nodes_in_group("pessoas"):
		if str((n as Pessoa).ficha.get("aliado_de", "")) == "ecoador":
			r.checar(not (n as Pessoa).ficha.has("inventario") or ((n as Pessoa).ficha["inventario"] as Array).is_empty(), "eco não carrega loot")
			break
	for n2: Node in get_tree().get_nodes_in_group("pessoas"):
		if str((n2 as Pessoa).ficha.get("aliado_de", "")) == "ecoador":
			n2.free()
	_limpar()


func teste_vila_viva_de_ponta_a_ponta() -> void:
	var guardado := Projeto.estado.duplicate(true)
	Mundo.dimensao = ""
	var m := Mundo.new()
	add_child(m)
	m.montar(256, 5, {"colinas": 0.0, "montanhas": 0.0, "detalhe": 0.0, "base": 6.0, "costa": 0.95})
	# 1. vila por módulos e regras (região, casas, ruas, moradores)
	var res := GeradorVila.gerar(m, Vector3(128, 0, 128), {"tamanho": "aldeia", "cultura": "SOL", "semente": 4})
	r.checar((res["construcoes"] as Array).size() >= 3, "a vila tem construções (%d)" % (res["construcoes"] as Array).size())
	var reg := Registro.obter("regioes", str(res["regiao"])).duplicate(true)
	reg["reino"] = "SOL"
	Registro.registrar("regioes", reg, false)
	var pop := Populacao.new()
	pop.mundo = m
	var alvo := Node3D.new()
	m.add_child(alvo)
	alvo.global_position = Vector3(5000, 0, 5000)
	pop.alvo = alvo
	m.populacao = pop
	m.add_child(pop)
	r.checar(pop.registros.size() >= 2, "com moradores (%d)" % pop.registros.size())
	# 2. facção de moradores
	var chefe: Dictionary = pop.registros.values()[0]
	var fa := Faccoes.fundar(chefe, "Guarda da aldeia", "Companhia")
	m.sociedade.faccoes[fa["id"]] = fa
	# 3. invasão ligada a evento
	Registro.registrar("eventos", {"id": "t_vv_invasao", "nome": "Invasão da aldeia", "ativo": true, "quando": {"gatilho": "manual"}, "quem": {"tipo": "qualquer"},
		"acoes": [{"tipo": "ondas", "ondas": 1, "por_onda": 2, "quem_vem": "pessoas", "profissao": "soldado", "centro": [128, 6, 128], "raio": 12, "intervalo": 1}]}, false)
	_ids.append(["eventos", "t_vv_invasao"])
	Eventos.limpar()
	Eventos.ligado = true
	Eventos.disparar("t_vv_invasao", {"sujeito": "x"})
	Eventos._invasoes()
	var inv: Dictionary = Eventos.invasoes.values()[0] if not Eventos.invasoes.is_empty() else {}
	r.checar(not inv.is_empty() and (inv["nascidos"] as Array).size() == 2, "a invasão chegou")
	# 4. o invasor usa magia na casa (o mesmo executor do jogador)
	var cons: Construcao = null
	for cid: String in res["construcoes"]:
		var c := m.construcao(cid)
		if c and c.pecas.size() > 6:
			cons = c
			break
	r.checar(cons != null, "uma casa para atacar")
	var inv_p := _pessoa("invasor_vv", cons.global_position + Vector3(0, 0, 14), {"hostis": ["jogador"]}, m.entidades)
	inv_p.mundo = m
	var vida0 := 0.0
	for pc: Variant in cons.pecas:
		if pc:
			vida0 += (pc as PecaConstrucao).vida
	var tiro := InstanciaMagia.lancar(inv_p, Registro.obter("magias", "bola_de_fogo"), cons.global_position + Vector3(0, 1.5, 0), null)
	await _esperar(2.0)
	Destruicao.dano_area(m, cons.global_position + Vector3(0, 1.2, 0), 3.0, 900.0, "impacto")
	await _esperar(0.3)
	var vida1 := 0.0
	for pc2: Variant in cons.pecas:
		if pc2 and is_instance_valid(pc2):
			vida1 += (pc2 as PecaConstrucao).vida
	r.checar(vida1 < vida0, "as estruturas receberam dano da magia e do impacto")
	r.checar(not cons.danificadas().is_empty(), "ficaram peças quebradas (%d)" % cons.danificadas().size())
	# 5. o caminho fica livre onde a parede caiu (a física não acha a peça)
	var caidas: Array = cons.danificadas().filter(func(i: int) -> bool: return cons.pecas[i] == null)
	r.checar(not caidas.is_empty(), "alguma peça caiu de vez")
	# 6. missão de reparo do reino, com material
	var jog := _pessoa("jogador_vv", cons.global_position + Vector3(0, 0, 4), {"jogador": true}, m.entidades)
	jog.eh_jogador = true
	jog.mundo = m
	Missoes.limpar()
	Missoes.jogador = jog
	var ms := Objetivos.missoes_do_reino(m.sociedade, "SOL", "guarda_vv")
	var reparo: Array = ms.filter(func(x: Dictionary) -> bool: return str(x["modelo"]).contains("_reparo_"))
	r.checar(not reparo.is_empty(), "o reino pede para reconstruir")
	var mid := Missoes.adicionar(reparo[0])
	var total := int(reparo[0]["objetivos"][0]["total"])
	r.checar(cons.reparar_por(jog).begins_with("Precisa"), "sem material não conserta")
	for it: String in ["tora", "pedra_bruta", "palha", "lingote_ferro", "tecido"]:
		Inventario.dar(jog.ficha, it, 30)
	var rep0 := float((jog.ficha.get("reputacao", {}) as Dictionary).get("SOL", 0.0))
	for k in total:
		cons.reparar_por(jog)
	r.igual(str(Missoes.achar(mid).get("estado", "")), "feita", "consertou: missão cumprida")
	r.checar(float((jog.ficha.get("reputacao", {}) as Dictionary).get("SOL", 0.0)) > rep0, "e o reino pagou")
	# 7. o que falta os moradores consertam longe do jogador
	var faltam := cons.danificadas().size()
	if faltam > 0:
		jog.global_position = Vector3(5000, 0, 5000)
		m.sociedade.consertos_do_dia()
		r.checar(cons.danificadas().size() < faltam, "os moradores consertaram o resto aos poucos")
	# 8. salvar e voltar: o estado da casa fica
	Destruicao.dano_area(m, cons.global_position + Vector3(0, 1.2, 0), 2.0, 900.0, "impacto")
	var quebradas := cons.danificadas().size()
	var salvo: Dictionary = JSON.parse_string(JSON.stringify(m.estado_construcoes()))
	var cid2 := str(cons.def.get("id", ""))
	Projeto.estado["construcoes"] = salvo
	var m2 := Mundo.new()
	add_child(m2)
	m2.montar(256, 5, {"colinas": 0.0, "montanhas": 0.0, "detalhe": 0.0, "base": 6.0, "costa": 0.95})
	var c2 := m2.construcao(cid2)
	r.checar(c2 != null and c2.danificadas().size() == quebradas, "depois de carregar, as mesmas peças quebradas (%d)" % quebradas)
	# limpeza
	Eventos.ligado = false
	Eventos.limpar()
	Missoes.limpar()
	Missoes.jogador = null
	GeradorVila.apagar(m, res)
	for par: Array in _ids:
		Registro.remover(str(par[0]), str(par[1]))
	_ids.clear()
	Projeto.estado = guardado
	m2.free()
	m.free()
	_limpar()
