extends Node
## Peça Torre (reforço que soma por torre, destrutível) e carga por fases.

var r: Object
var chao: StaticBody3D


func _ready() -> void:
	chao = StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = Vector3(200, 1, 200)
	cs.shape = b
	cs.position.y = -0.5
	chao.add_child(cs)
	add_child(chao)


func _pessoa(id: String, pos: Vector3, extra := {}, fisica := false) -> Pessoa:
	var f := GeradorPessoas.gerar(hash(id), {"idade": 25.0, "esfera": "materia"})
	f["id"] = id
	for k: String in extra:
		f[k] = extra[k]
	var p := Pessoa.new(f)
	add_child(p)
	p.global_position = pos
	p.set_physics_process(fisica)
	return p


func _esperar(seg: float) -> void:
	var t := 0.0
	while t < seg:
		await get_tree().process_frame
		t += get_process_delta_time()


func _limpar() -> void:
	TorreMagia.limpar()
	for c in get_children():
		if c != chao:
			c.free()
	for c2 in get_tree().root.get_children():
		if c2 is InstanciaMagia or c2 is NucleoMagia or c2 is RastroMagia:
			c2.free()
	InstanciaMagia.projeteis.clear()
	InstanciaMagia.feixes.clear()


func _torre(quem: Pessoa, onde: Vector3) -> void:
	InstanciaMagia.lancar(quem, Registro.obter("magias", "torre_de_reforco"), onde)


func teste_torres_somam_reforco_e_podem_cair() -> void:
	var a := _pessoa("dono_t", Vector3.ZERO)
	var b := _pessoa("aliado_t", Vector3(2, 0, 0), {"aliado_de": "dono_t"})
	var c := _pessoa("inimigo_t", Vector3(-3, 0, 0), {"hostis": ["dono_t"]})
	await get_tree().process_frame
	var fa := a.atributos.valor("forca")
	var fb := b.atributos.valor("forca")
	var fc := c.atributos.valor("forca")
	_torre(a, Vector3(0, 0, -3))
	await _esperar(0.3)
	r.perto(a.atributos.valor("forca"), fa * 1.1, 0.01, "uma torre: +10%")
	_torre(a, Vector3(3, 0, 0))
	_torre(a, Vector3(0, 0, 3))
	await _esperar(0.3)
	r.igual(TorreMagia.de(a).size(), 3, "três torres de pé")
	r.perto(a.atributos.valor("forca"), fa * 1.3, 0.01, "três torres: +30% (soma por torre)")
	r.perto(b.atributos.valor("forca"), fb * 1.3, 0.01, "o aliado também ganha")
	r.perto(c.atributos.valor("forca"), fc, 0.01, "o inimigo não ganha")
	var t0: TorreMagia = TorreMagia.de(a)[0]
	var res := t0.receber_golpe({"dano": 999.0, "de": a})
	r.igual(str(res["resultado"]), "nada", "quem lançou não derruba a própria torre")
	t0.receber_golpe({"dano": 999.0, "de": c, "tipo": "soco"})
	await _esperar(0.2)
	r.igual(TorreMagia.de(a).size(), 2, "o inimigo derrubou uma")
	r.perto(a.atributos.valor("forca"), fa * 1.2, 0.01, "caiu uma: volta para +20%")
	a.global_position = Vector3(40, 0, 0)
	await _esperar(0.7)
	r.perto(a.atributos.valor("forca"), fa, 0.01, "longe das torres: sem reforço")
	a.global_position = Vector3.ZERO
	for i in 4:
		_torre(a, Vector3(i - 2.0, 0, -2))
	await _esperar(0.3)
	r.igual(TorreMagia.de(a).size(), 5, "no máximo 5 torres por pessoa (a mais velha cai)")
	TorreMagia.limpar()
	await get_tree().process_frame
	r.perto(a.atributos.valor("forca"), fa, 0.01, "sem torres: atributo volta")
	r.perto(b.atributos.valor("forca"), fb, 0.01)
	_limpar()


func teste_npc_inimigo_vai_derrubar_a_torre() -> void:
	var dono := _pessoa("dono_longe", Vector3(80, 0.1, 0))
	var npc := _pessoa("derruba", Vector3(0, 0.1, 0), {"hostis": ["dono_longe"]}, true)
	await get_tree().process_frame
	_torre(dono, Vector3(80, 0, 0))
	await _esperar(0.2)
	var t: TorreMagia = TorreMagia.de(dono)[0]
	t.duracao = 0.0
	t.global_position = Vector3(0, 0, -4)
	var ia := ControleIA.new(npc)
	npc.add_child(ia)
	await _esperar(6.0)
	r.checar(not is_instance_valid(t) or t.vida < t.vida_max, "o NPC foi até a torre e bateu nela")
	_limpar()


func teste_carga_por_fases_segurando() -> void:
	var a := _pessoa("fases", Vector3.ZERO, {"esfera": "energia"})
	await get_tree().process_frame
	var fases: Array = []
	var ouvir := func(d: Dictionary) -> void:
		if str(d.get("origem", "")) == "fases":
			fases.append(int(d["fase"]))
	Barramento.ouvir("magia_fase", ouvir)
	var def := Registro.obter("magias", "canhao_de_aurora")
	var inst := InstanciaMagia.lancar(a, def, Vector3(0, 1, -20))
	inst.segurando = true
	await _esperar(1.7)
	r.igual(inst.fase, 1, "condensou: fase 1")
	r.perto(inst.carga, 1.0, 0.01)
	await _esperar(0.9)
	r.igual(inst.fase, 2, "segurando: fase 2")
	await _esperar(0.9)
	r.igual(inst.fase, 3, "fase 3 (a última)")
	r.perto(inst.carga, 2.2, 0.01, "na última fase, a carga máxima")
	r.perto(inst.escala_fase(), 1.5, 0.01, "e o feixe sai 50% mais largo")
	await _esperar(1.0)
	r.igual(inst.fase, 3, "não passa da última")
	r.igual(fases, [2, 3], "avisou cada fase nova")
	inst.segurando = false
	await _esperar(0.3)
	var f2 := InstanciaMagia.lancar(a, def, Vector3(0, 1, -20))
	f2.segurando = false
	await _esperar(1.8)
	r.igual(f2.fase, 1, "sem segurar fica na fase 1")
	Barramento.parar("magia_fase", ouvir)
	_limpar()


func teste_armadura_gigante_fases_dano_golpe_energia() -> void:
	var a := _pessoa("gigante", Vector3(0, 0.1, 0), {"esfera": "vida", "magias": ["armadura_gigante"]}, true)
	var b := _pessoa("contra_gigante", Vector3(0, 0.1, -3.5), {"hostis": ["gigante"]})
	await get_tree().process_frame
	a.conjurador.livre = true
	a.conjurador.usar("armadura_gigante", a.global_position + Vector3(0, 1, -3))
	await _esperar(0.2)
	var g := ColossoMagia.de(a)
	r.checar(g != null, "a armadura nasceu")
	if g == null:
		_limpar()
		return
	r.igual(g.fase, 1, "começa no esqueleto")
	r.checar(g.cor.is_equal_approx(Magias.cor({"esfera": "vida"}, {}, "cor")), "na cor da esfera de quem lança")
	await _esperar(2.0)
	r.igual(g.fase, 3, "segurando: chega à fase 3 (corpo inteiro)")
	a.conjurador.soltar()
	await _esperar(0.5)
	r.checar(a.estado != "acao", "soltou: volta a andar e lutar")
	r.checar(a.velocidade_mult() < 0.8, "dentro dela é mais lento")
	# segura o dano
	var vida := a.atributos.vida
	var res := a.receber_golpe({"dano": 50.0, "de": b, "dir": Vector3.FORWARD})
	r.igual(str(res["resultado"]), "absorvido", "o gigante apanhou no lugar")
	r.perto(a.atributos.vida, vida, 0.01, "quem está dentro não perdeu vida")
	r.perto(g.vida, g.vida_max - 50.0, 0.5, "a armadura perdeu 50")
	# copia o golpe: soco vira soco gigante, de longe
	var vb := b.atributos.vida
	a.rotation.y = 0.0
	a.luta.pedir("soco")
	await _esperar(0.8)
	r.checar(b.atributos.vida < vb - 15.0, "o soco gigante acertou a 3,5 m (%.1f → %.1f)" % [vb, b.atributos.vida])
	# gasta energia sem parar
	var e := a.atributos.energia
	await _esperar(1.0)
	r.checar(a.atributos.energia < e - 2.5, "gasta energia sem parar e não recupera (%.1f → %.1f)" % [e, a.atributos.energia])
	# quebra quando o dano passa da resistência
	a.receber_golpe({"dano": g.vida + 30.0, "de": b, "dir": Vector3.FORWARD})
	await get_tree().process_frame
	r.checar(ColossoMagia.de(a) == null, "quebrou")
	r.checar(a.atributos.vida < vida, "o que sobrou passou para quem estava dentro")
	r.checar(a.velocidade_mult() > 0.9, "sem ela, volta a velocidade")
	# lançar de novo desfaz; energia acabando também
	await _esperar(1.5)
	a.conjurador.usar("armadura_gigante", Vector3(0, 1, -3))
	await _esperar(0.3)
	a.conjurador.soltar()
	await _esperar(0.3)
	r.checar(ColossoMagia.de(a) != null, "de novo")
	a.conjurador.usar("armadura_gigante", Vector3(0, 1, -3))
	await get_tree().process_frame
	r.checar(ColossoMagia.de(a) == null, "lançar de novo desfaz")
	a.conjurador.usar("armadura_gigante", Vector3(0, 1, -3))
	await _esperar(0.5)
	a.atributos.energia = 0.0
	await _esperar(0.2)
	r.checar(ColossoMagia.de(a) == null, "sem energia, some")
	_limpar()
