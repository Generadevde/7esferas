extends Node
## Funções (PLANO_100, parte 14): peças e regras novas que destravam o
## catálogo: ângulo por peça, condição de lugar e de vida do alvo, copiar
## poder, bolsão (inventário à parte), chão andável, voo de pessoa e o
## prisma que devolve para o lado.

var r: Object


func _mundo() -> Mundo:
	var m := Mundo.new()
	(Engine.get_main_loop() as SceneTree).root.add_child(m)
	m.montar(256, 5, {"colinas": 0.0, "montanhas": 0.0, "detalhe": 0.0, "base": 6.0, "costa": 0.95})
	return m


func _pessoa(m: Mundo, id: String, pos: Vector3, extra := {}) -> Pessoa:
	var f := GeradorPessoas.gerar(hash(id), {"idade": 25.0, "esfera": "espaco"})
	f["id"] = id
	for k: String in extra:
		f[k] = extra[k]
	var p := Pessoa.new(f)
	p.mundo = m
	m.entidades.add_child(p)
	p.global_position = Vector3(pos.x, m.altura(pos.x, pos.z) + 0.1, pos.z)
	m.terreno.ancoras.append(p)
	return p


func _inst(dono: Pessoa, mira: Vector3, alvo: Node3D = null) -> InstanciaMagia:
	var i := InstanciaMagia.new()
	i.dono = dono
	i.def = {"id": "t_f", "esfera": "espaco", "pecas": []}
	i.mira = mira
	i.mira_inicial = mira
	i.alvo_mira = alvo
	i.mundo = dono.mundo
	return i


func teste_angulo_e_condicoes() -> void:
	var m := _mundo()
	await m.esperar_chao(Vector3(128, 0, 128))
	var a := _pessoa(m, "t_fa", Vector3(128, 0, 128))
	var b := _pessoa(m, "t_fb", Vector3(128, 0, 118))
	var i := _inst(a, b.global_position + Vector3(0, 1, 0), b)
	var d0: Vector3 = i.origem({"origem": "si"}, {})["dir"]
	var d90: Vector3 = i.origem({"origem": "si", "angulo": 90}, {})["dir"]
	r.checar(absf(rad_to_deg(Vector3(d0.x, 0, d0.z).angle_to(Vector3(d90.x, 0, d90.z))) - 90.0) < 3.0, "ângulo por peça: gira a direção (90°)")
	b.atributos.vida = b.atributos.valor("vida_max") * 0.2
	r.checar(i.condicao_ok({"condicao": "alvo_vida_baixa", "condicao_valor": 30}, {}), "alvo com 20%: condição de vida do alvo vale")
	b.atributos.vida = b.atributos.valor("vida_max")
	r.checar(not i.condicao_ok({"condicao": "alvo_vida_baixa", "condicao_valor": 30}, {}), "alvo inteiro: não vale")
	r.checar(i.condicao_ok({"condicao": "alvo_no_lugar", "condicao_valor": 3}, {}), "o alvo está onde foi mirado")
	b.global_position += Vector3(8, 0, 0)
	r.checar(not i.condicao_ok({"condicao": "alvo_no_lugar", "condicao_valor": 3}, {}), "saiu do lugar: não vale")
	i.free()
	m.free()


func teste_copiar_poder() -> void:
	var m := _mundo()
	await m.esperar_chao(Vector3(128, 0, 128))
	var a := _pessoa(m, "t_fc", Vector3(128, 0, 128))
	var b := _pessoa(m, "t_fd", Vector3(128, 0, 122), {"magias": ["pulso_arcano"], "ultima_magia": "pulso_arcano"})
	await get_tree().process_frame
	a.conjurador.esquecer("pulso_arcano")
	var i := _inst(a, b.global_position, b)
	add_child(i)
	var pc := PecaCopiar.new()
	pc.inst = i
	pc.p = {"duracao": 0.3}
	pc.ctx = {"alvo": b}
	pc.comecar()
	r.checar(a.conjurador.conhece("pulso_arcano"), "copiou a última função do alvo")
	await get_tree().create_timer(0.5).timeout
	r.checar(not a.conjurador.conhece("pulso_arcano"), "passado o tempo, esqueceu")
	i.queue_free()
	m.free()


func teste_bolsao() -> void:
	var f := {"id": "t_bol", "inventario": [{"id": "pao_rustico", "qtd": 3}, {"id": "couro", "qtd": 1}], "bolsao_espacos": 1}
	r.igual(PecaBolsao.guardar(f, "pao_rustico", 2), "", "guardou dois pães")
	r.checar(Inventario.quantos(f, "pao_rustico") == 1 and int((f["bolsao"] as Array)[0]["qtd"]) == 2, "saíram da bolsa e foram para o bolsão")
	r.checar(PecaBolsao.guardar(f, "couro", 1).contains("cheio"), "um espaço só: o couro não cabe")
	r.igual(PecaBolsao.tirar(f, "pao_rustico", 2), "", "tirou de volta")
	r.igual(Inventario.quantos(f, "pao_rustico"), 3, "tudo na bolsa de novo")


func teste_chao_andavel() -> void:
	var m := _mundo()
	await m.esperar_chao(Vector3(128, 0, 128))
	var a := _pessoa(m, "t_fe", Vector3(128, 0, 128))
	var alvo := a.global_position + Vector3(0, 4.0, -12.0)
	var i := _inst(a, alvo)
	add_child(i)
	var pc := PecaChao.new()
	pc.inst = i
	pc.p = {"forma": "ponte", "alcance": 20, "largura": 2.0, "duracao": 5}
	pc.ctx = {}
	pc.comecar()
	await get_tree().physics_frame
	await get_tree().physics_frame
	var meio := (a.global_position + alvo) * 0.5
	var q := PhysicsRayQueryParameters3D.create(meio + Vector3(0, 6, 0), meio + Vector3(0, -6, 0))
	q.collision_mask = 1
	var hit := a.get_world_3d().direct_space_state.intersect_ray(q)
	r.checar(not hit.is_empty() and float((hit["position"] as Vector3).y) > m.altura(meio.x, meio.z) + 0.8, "a ponte tem chão de verdade no meio do caminho")
	i.queue_free()
	m.free()


func teste_voo_de_pessoa() -> void:
	var m := _mundo()
	await m.esperar_chao(Vector3(128, 0, 128))
	var a := _pessoa(m, "t_ff", Vector3(128, 0, 128))
	await get_tree().physics_frame
	a.comecar_voo()
	r.checar(a.estado != "voando", "sem a Marca, não voa")
	a.marcas.adicionar({"id": "t_asas", "nome": "Asas", "esfera": "vida"}, {"comportamento": "passiva", "especial": "voar", "atributo1": "", "duracao": 0, "dreno": 0, "simbolo": "nenhum"}, a)
	a.comecar_voo()
	r.igual(a.estado, "voando", "com a Marca de voo, voa")
	var y0 := a.global_position.y
	a.querer_subir = true
	for k in 90:
		await get_tree().physics_frame
	a.querer_subir = false
	r.checar(a.global_position.y > y0 + 3.0, "segurando pular, sobe (%.1f m)" % (a.global_position.y - y0))
	a.querer_descer = true
	for k2 in 240:
		await get_tree().physics_frame
	a.querer_descer = false
	r.checar(a.estado == "normal", "segurando esquivar, desce e pousa (%s)" % a.estado)
	m.free()


func teste_prisma_devolve_para_o_lado() -> void:
	var pc := PecaLancar.new()
	var pr := {"vel": Vector3(0, 0, -10), "pos": Vector3.ZERO}
	var inst := InstanciaMagia.new()
	inst.dono = null
	inst.def = {"id": "t", "pecas": []}
	pc.inst = inst
	var quem := Node3D.new()
	add_child(quem)
	pc._refletir(pr, Vector3.ZERO, quem, 90.0)
	var v: Vector3 = pr["vel"]
	r.checar(absf(v.z) < 0.5 and absf(v.x) > 9.0, "o projétil volta girado 90° (%s)" % str(v))
	quem.queue_free()
	inst.free()
