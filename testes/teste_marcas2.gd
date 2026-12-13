extends Node
## Marcas (PLANO_100, parte 13): duas condições numa Marca, acúmulo por tipo
## de dano, refletir o dano exato, gatilho de cura (curar e ser curado) e
## gatilho de aliado em perigo.

var r: Object


func _pessoa(id: String, pos: Vector3, extra := {}) -> Pessoa:
	var f := GeradorPessoas.gerar(hash(id), {"idade": 25.0, "esfera": "vida"})
	f["id"] = id
	for k: String in extra:
		f[k] = extra[k]
	var p := Pessoa.new(f)
	add_child(p)
	p.global_position = pos
	p.set_physics_process(false)
	return p


func _limpar() -> void:
	for c in get_children():
		c.free()


func _marca(p: Pessoa, params: Dictionary) -> Dictionary:
	var base := {"comportamento": "reativa", "atributo1": "", "duracao": 0, "dreno": 0, "chance": 100, "recarga_interna": 0, "simbolo": "nenhum"}
	base.merge(params, true)
	return p.marcas.adicionar({"id": "t_marca_%d" % randi(), "nome": "Teste", "esfera": "vida"}, base, p)


func teste_duas_condicoes() -> void:
	var a := _pessoa("t_mc_a", Vector3(0, 0, 0))
	await get_tree().process_frame
	var m := _marca(a, {"comportamento": "condicional", "atributo1": "forca", "op1": "multiplicar", "valor1": 2.0,
		"quando_vale": "vida_baixa", "quando_valor": 50, "quando_vale2": "em_combate", "quando_juntar": "e"})
	var f0 := a.atributos.valor("forca")
	a.atributos.vida = a.atributos.valor("vida_max") * 0.3
	a.em_combate = 0.0
	a.marcas._tique(m, 0.5)
	r.checar(a.atributos.valor("forca") <= f0 + 0.01, "vida baixa mas fora da luta: com 'e', não vale")
	a.em_combate = 5.0
	a.marcas._tique(m, 0.5)
	r.checar(a.atributos.valor("forca") > f0 * 1.5, "vida baixa e em luta: vale")
	m["p"]["quando_juntar"] = "ou"
	a.atributos.vida = a.atributos.valor("vida_max")
	a.marcas._tique(m, 0.5)
	r.checar(a.atributos.valor("forca") > f0 * 1.5, "com 'ou', basta estar em luta")
	a.em_combate = 0.0
	a.marcas._tique(m, 0.5)
	r.checar(a.atributos.valor("forca") <= f0 + 0.01, "nenhuma das duas: não vale")
	_limpar()


func teste_acumula_so_com_o_tipo_de_dano() -> void:
	var a := _pessoa("t_mc_b", Vector3(0, 0, 0))
	var b := _pessoa("t_mc_c", Vector3(1, 0, 0))
	await get_tree().process_frame
	var m := _marca(a, {"comportamento": "acumulativa", "gatilho": "ao_receber_dano", "tipo_dano": "fogo", "atributo1": "defesa", "op1": "somar", "valor1": 1.0, "cargas_max": 5, "perde_carga": 0})
	Barramento.emitir("dano", {"alvo": "t_mc_b", "origem": "t_mc_c", "valor": 10.0, "tipo_dano": "corte"})
	r.igual(int(m["cargas"]), 0, "golpe de corte não acumula")
	Barramento.emitir("dano", {"alvo": "t_mc_b", "origem": "t_mc_c", "valor": 10.0, "tipo_dano": "fogo"})
	Barramento.emitir("dano", {"alvo": "t_mc_b", "origem": "t_mc_c", "valor": 10.0, "tipo_dano": "fogo"})
	r.igual(int(m["cargas"]), 2, "dois de fogo: duas cargas")
	_limpar()


func teste_reflete_o_dano_exato() -> void:
	var a := _pessoa("t_mc_d", Vector3(0, 0, 0))
	var b := _pessoa("t_mc_e", Vector3(1, 0, 0))
	await get_tree().process_frame
	_marca(a, {"comportamento": "reativa", "gatilho": "ao_receber_dano", "refletir": 0.5})
	var vb := b.atributos.vida
	a.receber_dano(20.0, b, "golpe")
	r.checar(absf((vb - b.atributos.vida) - 10.0) < 0.01, "devolveu metade exata (%.2f)" % (vb - b.atributos.vida))
	# o reflexo não volta (sem laço)
	var m2 := _marca(b, {"comportamento": "reativa", "gatilho": "ao_receber_dano", "refletir": 1.0})
	var va := a.atributos.vida
	var vb2 := b.atributos.vida
	a.receber_dano(10.0, b, "golpe")
	r.checar(absf((vb2 - b.atributos.vida) - 5.0) < 0.01 and absf((va - a.atributos.vida) - 10.0) < 0.01, "reflexo não reflete de volta")
	b.marcas.remover(str(m2["uid"]))
	_limpar()


func teste_gatilho_de_cura() -> void:
	var a := _pessoa("t_mc_f", Vector3(0, 0, 0))
	var b := _pessoa("t_mc_g", Vector3(1, 0, 0))
	await get_tree().process_frame
	var ma := _marca(a, {"comportamento": "acumulativa", "gatilho": "ao_ser_curado", "atributo1": "forca", "op1": "somar", "valor1": 1.0, "perde_carga": 0})
	var mb := _marca(b, {"comportamento": "acumulativa", "gatilho": "ao_curar", "atributo1": "forca", "op1": "somar", "valor1": 1.0, "perde_carga": 0})
	# uma magia de cura de verdade (peça Efeito com cura)
	var inst := InstanciaMagia.new()
	inst.dono = b
	inst.def = {"id": "t_cura", "esfera": "vida", "pecas": []}
	a.atributos.vida = a.atributos.valor("vida_max") * 0.5
	inst.curar(a, 20.0)
	r.igual(int(ma["cargas"]), 1, "quem foi curado disparou (ao ser curado)")
	r.igual(int(mb["cargas"]), 1, "quem curou disparou (ao curar)")
	inst.free()
	_limpar()


func teste_aliado_em_perigo() -> void:
	var a := _pessoa("t_mc_h", Vector3(0, 0, 0))
	var b := _pessoa("t_mc_i", Vector3(3, 0, 0))
	await get_tree().process_frame
	var disparos: Array = []
	var ouvinte := func(d: Dictionary) -> void:
		if str(d.get("gatilho", "")) == "aliado_em_perigo":
			disparos.append(d)
	Barramento.ouvir("marca_disparou", ouvinte)
	var m := _marca(a, {"comportamento": "reativa", "gatilho": "aliado_em_perigo", "perigo_valor": 30, "aura_raio": 10, "recarga_interna": 5})
	a.marcas._tique(m, 0.5)
	r.igual(disparos.size(), 0, "aliado inteiro: nada")
	b.atributos.vida = b.atributos.valor("vida_max") * 0.2
	await get_tree().physics_frame
	a.marcas._tique(m, 0.5)
	r.igual(disparos.size(), 1, "aliado com 20%: a marca disparou")
	a.marcas._tique(m, 0.5)
	r.igual(disparos.size(), 1, "respeita a recarga")
	Barramento.parar("marca_disparou", ouvinte)
	_limpar()
