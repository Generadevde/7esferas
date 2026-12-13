extends Node
## Armas (ITENS 03): famílias com golpes próprios, segurar = forte, varredura,
## perfuração, área, crítico, postura, duas mãos e mão esquerda, escudo,
## arco/besta/arremesso de verdade, desgaste, guardar a arma, poder no forte.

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


func _pessoa(id: String, pos: Vector3, extra := {}) -> Pessoa:
	var f := GeradorPessoas.gerar(hash(id), {"idade": 25.0, "sem_equipamento": true})
	f["id"] = id
	f["inventario"] = []
	for k: String in extra:
		f[k] = extra[k]
	var p := Pessoa.new(f)
	add_child(p)
	p.global_position = pos
	return p


func _armar(p: Pessoa, id: String, qtd := 1, slot := "") -> void:
	Inventario.dar(p.ficha, id, qtd)
	var erro := Inventario.equipar(p, id, slot)
	if erro != "":
		push_warning("equipar %s: %s" % [id, erro])


func _frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _limpar() -> void:
	for c in get_children():
		if c != chao:
			c.free()
	for c2 in get_tree().root.get_children():
		if c2 is ProjetilFisico or c2 is InstanciaMagia:
			c2.free()


func teste_familias_e_maos() -> void:
	var a := _pessoa("fam", Vector3(0, 0.1, 0))
	await _frames(3)
	r.igual(Armas.familia_id(a), "punhos", "sem arma: punhos")
	_armar(a, "espada_ferro")
	r.igual(Armas.golpe_para(a, "soco"), "espada_1", "espada: corte")
	r.igual(Armas.golpe_para(a, "forte"), "espada_forte", "segurando: golpe pesado")
	_armar(a, "adaga_ferro", 1, "mao_esquerda")
	r.igual(Armas.familia_id(a), "duplas", "uma arma em cada mão: duas armas")
	Inventario.desequipar(a, "mao_esquerda")
	_armar(a, "escudo_madeira")
	r.igual(Armas.golpe_para(a, "empurrao"), "escudo_golpe", "com escudo o empurrão vira escudada")
	_armar(a, "lanca_ferro")
	r.checar(not (a.ficha["equip"] as Dictionary).has("mao_esquerda"), "lança (duas mãos) tira o escudo")
	Inventario.dar(a.ficha, "escudo_madeira", 1)
	r.checar(Inventario.equipar(a, "escudo_madeira") != "", "e não deixa pôr escudo com a lança")
	_armar(a, "arco_caca")
	r.checar(Armas.a_distancia(a), "arco: de longe")
	r.checar(not Armas.tem_municao(a), "sem flechas")
	Inventario.dar(a.ficha, "flecha", 5)
	r.checar(Armas.tem_municao(a), "com flechas")
	_limpar()


func teste_segurar_vira_golpe_forte_com_poder() -> void:
	var a := _pessoa("forte", Vector3(0, 0.1, 0))
	await _frames(5)
	_armar(a, "espada_orbital")
	a.rotation.y = 0.0
	a.mira_ponto = Vector3(0, 1.2, -10)
	var antes := get_tree().root.get_children().filter(func(n: Node) -> bool: return n is InstanciaMagia).size()
	a.luta.apertar_ataque()
	r.igual(str(a.luta.golpe.get("id", "")), "", "o leve começa no próximo quadro")
	await _frames(40)
	r.igual(str(a.luta.golpe.get("id", "")), "espada_forte", "segurou: golpe pesado")
	await _frames(40)
	a.luta.soltar_ataque(Vector3(0, 1, -10))
	var depois := 0
	for n: Node in get_tree().get_nodes_in_group("magias_ativas") + get_tree().root.get_children():
		if n is InstanciaMagia:
			depois += 1
	r.checar(depois > antes or a.ficha.has("recarga_poder_arma"), "o golpe forte soltou o poder da espada (corte espacial)")
	_limpar()


func teste_varredura_perfuracao_e_area() -> void:
	var a := _pessoa("varre", Vector3(0, 0.1, 0))
	var alvos: Array = []
	for i in 3:
		var ang := (i - 1) * 0.7
		alvos.append(_pessoa("v%d" % i, Vector3(sin(ang) * 1.6, 0.1, -cos(ang) * 1.6)))
	await _frames(5)
	_armar(a, "foice")
	a.rotation.y = 0.0
	var vidas := alvos.map(func(p: Pessoa) -> float: return p.atributos.vida)
	a.luta.pedir("soco")
	await _frames(50)
	var feridos := 0
	for i in 3:
		if (alvos[i] as Pessoa).atributos.vida < float(vidas[i]):
			feridos += 1
	r.igual(feridos, 3, "a foice varre os três da frente")
	_limpar()
	# lança estelar: atravessa a fila
	var l := _pessoa("lanceiro", Vector3(0, 0.1, 0))
	var fila: Array = []
	for i2 in 3:
		fila.append(_pessoa("f%d" % i2, Vector3(0, 0.1, -1.2 - i2 * 0.7)))
	await _frames(5)
	_armar(l, "lanca_estelar")
	l.rotation.y = 0.0
	var v2 := fila.map(func(p: Pessoa) -> float: return p.atributos.vida)
	l.luta.pedir("soco")
	await _frames(50)
	var furados := 0
	for i3 in 3:
		if (fila[i3] as Pessoa).atributos.vida < float(v2[i3]):
			furados += 1
	r.checar(furados >= 2, "a lança estelar atravessa a fila (%d de 3)" % furados)
	_limpar()
	# martelo: pancada no chão pega em volta
	var m := _pessoa("martelo", Vector3(0, 0.1, 0))
	var roda: Array = [_pessoa("r1", Vector3(1.6, 0.1, -1.0)), _pessoa("r2", Vector3(-1.4, 0.1, -1.2))]
	await _frames(5)
	_armar(m, "martelo_guerra")
	m.rotation.y = 0.0
	var v3 := roda.map(func(p: Pessoa) -> float: return p.atributos.vida)
	m.luta.pedir("forte")
	await _frames(90)
	r.checar((roda[0] as Pessoa).atributos.vida < float(v3[0]) and (roda[1] as Pessoa).atributos.vida < float(v3[1]), "a pancada do martelo pega dos dois lados")
	_limpar()


func teste_critico_postura_e_desgaste() -> void:
	var a := _pessoa("crit", Vector3(0, 0.1, 0))
	var b := _pessoa("alvo_crit", Vector3(0, 0.1, -1.1))
	await _frames(5)
	_armar(a, "espada_ferro")
	a.rotation.y = 0.0
	a.luta.golpe = (Registro.obter("golpes", "espada_1") as Dictionary).duplicate()
	a.luta.golpe["critico"] = 5.0
	var info := a.luta.calcular(b)
	r.checar(bool(info["critico"]), "crítico")
	a.luta.golpe["critico"] = -5.0
	var info2 := a.luta.calcular(b)
	r.checar(float(info["dano"]) > float(info2["dano"]) * 1.3, "o crítico bate mais forte")
	a.luta.golpe = {}
	var d0 := float(((a.ficha.get("equip_estado", {}) as Dictionary).get("arma", {}) as Dictionary).get("dur", 0.0))
	for i in 6:
		b.luta.receber_postura(15.0)
	r.igual(b.estado, "atordoado", "postura cheia: cambaleia")
	await _frames(80)
	a.luta.pedir("soco")
	await _frames(40)
	var d1 := float(((a.ficha.get("equip_estado", {}) as Dictionary).get("arma", {}) as Dictionary).get("dur", 0.0))
	r.checar(d1 < d0, "golpear gasta a arma (%.1f → %.1f)" % [d0, d1])
	var info3 := Luta.new(a)
	info3.golpe = (Registro.obter("golpes", "machado_1") as Dictionary).duplicate()
	_armar(a, "machado_ferramar")
	r.checar(float(info3.calcular(b)["perfura_armadura"]) >= 0.5, "Machado de Ferramar rompe armadura")
	info3.free()
	_limpar()


func teste_arco_atira_de_verdade() -> void:
	var a := _pessoa("arqueiro", Vector3(0, 0.1, 0))
	var b := _pessoa("longe", Vector3(0, 0.1, -14))
	await _frames(5)
	_armar(a, "arco_caca")
	Inventario.dar(a.ficha, "flecha", 3)
	a.rotation.y = 0.0
	var vida := b.atributos.vida
	r.checar(a.luta.comecar_mira(), "puxou a corda")
	await _frames(70)
	r.perto(a.luta.tensao, 1.0, 0.01, "tensão cheia")
	var pj := a.luta.atirar(b.global_position + Vector3(0, 1.3, 0))
	r.checar(pj != null, "atirou")
	r.igual(Inventario.quantos(a.ficha, "flecha"), 2, "gastou uma flecha")
	await _frames(60)
	r.checar(b.atributos.vida < vida, "a flecha acertou a 14 m (%.1f → %.1f)" % [vida, b.atributos.vida])
	_limpar()
	# Arco do Eco: a flecha volta
	var e := _pessoa("eco", Vector3(0, 0.1, 0))
	var c := _pessoa("eco_alvo", Vector3(0, 0.1, -10))
	await _frames(5)
	_armar(e, "arco_eco")
	Inventario.dar(e.ficha, "flecha", 1)
	e.rotation.y = 0.0
	e.luta.comecar_mira()
	await _frames(70)
	e.luta.atirar(c.global_position + Vector3(0, 1.3, 0))
	r.igual(Inventario.quantos(e.ficha, "flecha"), 0)
	await _frames(150)
	r.igual(Inventario.quantos(e.ficha, "flecha"), 1, "a flecha do Arco do Eco voltou para a bolsa")
	_limpar()


func teste_arremesso_e_guardar_a_arma() -> void:
	var a := _pessoa("atira_faca", Vector3(0, 0.1, 0))
	var b := _pessoa("alvo_faca", Vector3(0, 0.1, -7))
	await _frames(5)
	_armar(a, "faca_arremesso", 3)
	a.rotation.y = 0.0
	var vida := b.atributos.vida
	var pj := a.luta.arremessar(b.global_position + Vector3(0, 1.2, 0))
	r.checar(pj != null, "arremessou")
	r.igual(Inventario.quantos(a.ficha, "faca_arremesso"), 1, "foi uma da bolsa; a da mão ficou")
	await _frames(60)
	r.checar(b.atributos.vida < vida, "a faca acertou")
	_limpar()
	var g := _pessoa("guarda_arma", Vector3(0, 0.1, 0))
	await _frames(5)
	_armar(g, "espada_ferro")
	await _frames(5)
	r.checar(g.corpo.has_meta("arma_no"), "a espada aparece")
	await get_tree().create_timer(3.0).timeout
	r.checar(bool(g.corpo.get_meta("arma_guardada", false)), "fora da luta a espada vai para a cintura")
	g.luta.pedir("soco")
	await _frames(3)
	r.checar(not bool(g.corpo.get_meta("arma_guardada", true)), "atacou: volta para a mão")
	_limpar()
