extends Node
## Luta: golpes, defesa, aparar, derrota, morte, experiência, idade.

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
	var f := GeradorPessoas.gerar(hash(id), {"idade": 25.0})
	f["id"] = id
	for k: String in extra:
		f[k] = extra[k]
	var p := Pessoa.new(f)
	add_child(p)
	p.global_position = pos
	return p


func _frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _limpar() -> void:
	for c in get_children():
		if c is Pessoa or c is Boneco:
			c.free()


func teste_soco_acerta_e_tira_vida() -> void:
	var a := _pessoa("a", Vector3(0, 0.1, 0))
	var b := _pessoa("b", Vector3(0, 0.1, -1.1))
	await _frames(10)
	a.rotation.y = 0.0   # olha para -Z, onde está b
	var vida := b.atributos.vida
	a.luta.pedir("soco")
	await _frames(40)
	r.checar(b.atributos.vida < vida, "b perdeu vida (%.1f -> %.1f)" % [vida, b.atributos.vida])
	r.checar(float(a.ficha.get("xp", 0)) > 0.0, "a ganhou experiência")
	_limpar()


func teste_defesa_reduz_e_aparar_anula() -> void:
	var a := _pessoa("a2", Vector3(0, 0.1, 0))
	var b := _pessoa("b2", Vector3(0, 0.1, -1.1))
	b.rotation.y = PI   # b olha para a
	await _frames(10)
	var info := {"dano": 20.0, "de": a, "dir": Vector3(0, 0, -1), "empurrao": 1.0, "tipo": "soco"}
	b.luta.comecar_defesa()
	b.luta._t_defesa = 0.0
	var r1 := b.receber_golpe(info.duplicate())
	r.igual(str(r1["resultado"]), "aparado", "apertou defender na hora: apara")
	b.luta._t_defesa = 5.0
	b._mudar("normal")
	var vida := b.atributos.vida
	var r2 := b.receber_golpe(info.duplicate())
	r.igual(str(r2["resultado"]), "defendido")
	r.checar(vida - b.atributos.vida < 8.0, "defendendo passa pouco dano")
	b.luta.parar_defesa()
	b._mudar("normal")
	vida = b.atributos.vida
	b.receber_golpe(info.duplicate())
	r.checar(vida - b.atributos.vida > 10.0, "sem defesa passa muito")
	_limpar()


func teste_derrota_e_morte() -> void:
	var a := _pessoa("a3", Vector3(0, 0.1, 0))
	var b := _pessoa("b3", Vector3(0, 0.1, -1.1))
	await _frames(5)
	var info := {"dano": 999.0, "de": a, "dir": Vector3(0, 0, -1), "empurrao": 1.0, "tipo": "soco"}
	b.receber_golpe(info.duplicate())
	r.igual(b.estado, "caido", "vida acabou: caído, não morto")
	r.checar(b.viva(), "ainda vivo")
	b.receber_golpe(info.duplicate())
	r.igual(b.estado, "morto", "bater no caído termina")
	r.checar(not b.is_in_group("alvos"), "morto sai dos alvos")
	_limpar()


func teste_energia_que_acaba_gasta_vida() -> void:
	var a := _pessoa("a4", Vector3(0, 0.1, 0))
	await _frames(3)
	a.atributos.energia = 10.0
	var vida := a.atributos.vida
	a.gastar_energia(30.0)
	r.perto(a.atributos.energia, 0.0, 0.01)
	r.perto(a.atributos.vida, vida - 20.0, 0.5, "os 20 que faltaram saíram da vida")
	_limpar()


func teste_nivel_sobe_atributos() -> void:
	var a := _pessoa("a5", Vector3(0, 0.1, 0))
	await _frames(3)
	var forca: float = a.atributos.base["forca"]
	Evolucao.ganhar_xp(a, Evolucao.xp_para(1) + 1.0)
	r.igual(int(a.ficha["nivel"]), 2)
	r.checar(float(a.atributos.base["forca"]) > float(forca), "força subiu com o nível")
	for i in 200:
		Evolucao.treinar(a, "agilidade", 1.0)
	r.checar(float(a.atributos.base["agilidade"]) > 10.5, "treino sobe agilidade")
	_limpar()


func teste_crianca_mais_fraca() -> void:
	var c := _pessoa("crianca", Vector3(0, 0.1, 0), {"nascimento": Idade.nascimento_para(9.0)})
	var ad := _pessoa("adulto", Vector3(3, 0.1, 0), {"nascimento": Idade.nascimento_para(30.0)})
	await _frames(3)
	r.checar(c.atributos.valor("forca") < ad.atributos.valor("forca"), "criança tem menos força")
	r.checar(c.escala() < 0.9, "criança é menor")
	r.perto(ad.escala(), 1.0, 0.01)
	_limpar()


func teste_gerador_deterministico() -> void:
	var f1 := GeradorPessoas.gerar(1234, {"nivel": 5})
	var f2 := GeradorPessoas.gerar(1234, {"nivel": 5})
	r.igual(str(f1["nome"]), str(f2["nome"]))
	r.igual(str(f1["esfera"]), str(f2["esfera"]))
	var c := GeradorPessoas.cultura_da_esfera(str(f1["esfera"]))
	r.igual(str(f1["cultura"]), str(c["id"]), "a esfera decide a cultura/reino")
	r.checar((c["nomes"] as Array).has(f1["nome"]), "nome vem da cultura")


func teste_boneco_nao_morre() -> void:
	var a := _pessoa("a6", Vector3(0, 0.1, 0))
	var b := Boneco.new()
	add_child(b)
	b.global_position = Vector3(0, 0, -1.0)
	await _frames(5)
	a.rotation.y = 0.0
	a.luta.pedir("chute")
	await _frames(60)
	r.checar(b.total > 0.0, "chute acertou o boneco")
	_limpar()


func teste_cronica_registra_morte() -> void:
	var antes := Cronica.entradas.size()
	Barramento.emitir("morte", {"alvo": "x", "nome": "Fulano", "origem": "y"})
	r.igual(Cronica.entradas.size(), antes + 1)
	r.checar(str(Cronica.entradas[-1]["texto"]).contains("Fulano"), "texto: " + str(Cronica.entradas[-1]))
