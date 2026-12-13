extends Node
## Consumíveis (ITENS 05): tempo de uso e interrupção; efeito imediato,
## gradual, periódico, atrasado e com condição; sede e temperatura;
## substância (tolerância, intoxicação, abstinência); transformação; função
## emprestada; imunidade; frescor e sal; frasco arremessado; arma untada;
## atalhos; recipiente vazio volta.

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


func _pessoa(id: String, pos := Vector3(0, 0.1, 0), extra := {}) -> Pessoa:
	var f := GeradorPessoas.gerar(hash(id), {"idade": 25.0, "sem_equipamento": true})
	f["id"] = id
	f["inventario"] = []
	for k: String in extra:
		f[k] = extra[k]
	var p := Pessoa.new(f)
	add_child(p)
	p.global_position = pos
	return p


func _esperar(seg: float) -> void:
	var t := 0.0
	while t < seg:
		await get_tree().physics_frame
		t += get_physics_process_delta_time()


func _limpar() -> void:
	for c in get_children():
		if c != chao:
			c.free()


func teste_tempo_de_uso_e_interrupcao() -> void:
	var p := _pessoa("come")
	await _esperar(0.1)
	p.ficha["fome"] = 20.0
	Inventario.dar(p.ficha, "pao_rustico", 2)
	Consumo.comecar(p, "pao_rustico")
	r.igual(Inventario.quantos(p.ficha, "pao_rustico"), 2, "comer leva um tempo (ainda não gastou)")
	await _esperar(1.6)
	r.igual(Inventario.quantos(p.ficha, "pao_rustico"), 1, "acabou de comer")
	r.checar(float(p.ficha["fome"]) > 55.0, "a fome subiu")
	Consumo.comecar(p, "pao_rustico")
	await _esperar(0.3)
	p.receber_golpe({"dano": 5.0, "dir": Vector3.FORWARD})
	await _esperar(1.5)
	r.igual(Inventario.quantos(p.ficha, "pao_rustico"), 1, "um golpe interrompe: o pão não se perde")
	_limpar()


func teste_gradual_periodico_atrasado_condicao() -> void:
	var p := _pessoa("efeitos")
	await _esperar(0.1)
	p.atributos.energia = 0.0
	p.atributos.base["regen_energia"] = 0.0
	p.atributos._mudou()
	Inventario.dar(p.ficha, "elixir_lua", 1)
	Consumo.usar(p, "elixir_lua")
	await _esperar(10.0)
	r.perto(p.atributos.energia, 25.0, 3.0, "Elixir da Lua: a energia entra aos poucos (metade em 10 s)")
	r.igual(Inventario.quantos(p.ficha, "frasco_vazio"), 1, "o frasco vazio volta")
	p.atributos.base["regen_vida"] = 0.0
	p.atributos._mudou()
	p.atributos.vida = 20.0
	Inventario.dar(p.ficha, "pocao_regeneracao", 1)
	Consumo.usar(p, "pocao_regeneracao")
	await _esperar(17.0)
	r.perto(p.atributos.vida, 68.0, 3.0, "poção de regeneração: 8 vezes 6 de vida, a cada 2 s")
	Consumo.aplicar_efeito(p, {"tipo": "estamina", "valor": -30, "modo": "atrasado", "atraso": 1.0})
	var e0 := p.atributos.estamina
	await _esperar(1.3)
	r.checar(p.atributos.estamina < e0 - 20.0, "efeito atrasado")
	var f0 := float(p.ficha.get("fome", 100.0))
	Relogio.restaurar({"minutos": Relogio.minutos - fmod(Relogio.minutos, 1440.0) + 12.0 * 60.0})
	Consumo.aplicar_efeito(p, {"tipo": "fome", "valor": -50, "se": {"noite": true}})
	r.perto(float(p.ficha.get("fome", 100.0)), f0, 0.5, "com condição (só de noite): de dia não faz")
	_limpar()


func teste_sede_e_temperatura() -> void:
	var p := _pessoa("sede")
	await _esperar(0.1)
	p.ficha["sede"] = 10.0
	Inventario.dar(p.ficha, "agua_purificada", 1)
	Consumo.usar(p, "agua_purificada")
	r.perto(float(p.ficha["sede"]), 60.0, 0.1, "beber mata a sede")
	r.checar(float(p.ficha.get("temperatura", 50.0)) < 45.0, "água refresca")
	Inventario.dar(p.ficha, "sopa", 1)
	Consumo.usar(p, "sopa")
	r.checar(float(p.ficha.get("temperatura", 50.0)) > 55.0, "sopa esquenta")
	p.ficha["sede"] = 0.0
	await _esperar(0.2)
	r.checar(p.atributos.tem_fonte("sede"), "com sede zerada, a estamina volta devagar")
	_limpar()


func teste_substancia_tolerancia_intoxicacao_abstinencia() -> void:
	var p := _pessoa("nectar")
	await _esperar(0.1)
	Inventario.dar(p.ficha, "nectar_eco", 6)
	var base := p.atributos.valor("percepcao")
	Consumo.usar(p, "nectar_eco")
	await _esperar(0.1)
	var primeiro := p.atributos.valor("percepcao") - base
	r.perto(primeiro, 6.0, 0.01, "Néctar do Eco: +6 de percepção")
	for i in 2:
		Consumo.usar(p, "nectar_eco")
	await _esperar(0.1)
	var m: Dictionary = p.ficha["substancias"]["nectar_eco"]
	r.checar(float(m["tol"]) > 0.25, "tolerância sobe com o uso")
	r.checar(p.estados.tem("confuso"), "passou do limite: intoxicado")
	m["dep"] = 0.5
	m["ult"] = Relogio.minutos - 40.0 * 60.0
	Consumo.hora(p)
	r.checar(p.atributos.tem_fonte("abstinencia:nectar_eco"), "dependente e sem usar há 40 h: abstinência")
	Consumo.usar(p, "nectar_eco")
	r.checar(not p.atributos.tem_fonte("abstinencia:nectar_eco"), "usar de novo tira a abstinência")
	_limpar()


func teste_transformar_funcao_e_imunidade() -> void:
	var p := _pessoa("transforma", Vector3(0, 0.1, 0), {"esfera": "vida"})
	await _esperar(0.1)
	var esc := p.escala()
	var forca := p.atributos.valor("forca")
	Inventario.dar(p.ficha, "elixir_metamorfose", 1)
	Consumo.usar(p, "elixir_metamorfose")
	await _esperar(0.1)
	r.perto(p.escala(), esc * 1.35, 0.01, "o corpo cresce")
	r.perto(p.atributos.valor("forca"), forca * 1.3, 0.05, "e fica mais forte")
	var a: Array = p.ficha["efeitos_ativos"]
	a[0]["t"] = 59.95
	await _esperar(0.2)
	r.perto(p.escala(), esc, 0.01, "acabou: volta ao tamanho")
	r.checar(p.estados.tem("fraqueza"), "e vem a fraqueza")
	Consumo.aplicar_efeito(p, {"tipo": "funcao", "id": "esfera_cinergica", "duracao": 1.0})
	await _esperar(0.1)
	r.checar(p.conjurador.conhece("esfera_cinergica"), "uma função de outra esfera, por um tempo")
	await _esperar(1.1)
	r.checar(not p.conjurador.conhece("esfera_cinergica"), "o tempo acabou: esqueceu")
	Inventario.dar(p.ficha, "antidoto_verdelume", 1)
	p.estados.por("veneno")
	Consumo.usar(p, "antidoto_verdelume")
	await _esperar(0.1)
	r.checar(not p.estados.tem("veneno"), "o antídoto tira o veneno")
	p.estados.por("veneno")
	r.checar(not p.estados.tem("veneno"), "e protege dele por um tempo")
	_limpar()


func teste_frescor_e_sal() -> void:
	var p := _pessoa("fresco")
	await _esperar(0.1)
	Inventario.dar(p.ficha, "carne_crua", 2)
	var e: Dictionary = Inventario.lista(p.ficha)[0]
	r.checar(e.has("dia"), "comida perecível guarda o dia")
	r.igual(Consumo.texto_frescor(e), "Fresco")
	e["dia"] = int(e["dia"]) - 2
	r.igual(Consumo.texto_frescor(e), "Estragado", "dois dias depois, carne crua estragou")
	Consumo.usar(p, "carne_crua")
	await _esperar(0.1)
	r.checar(p.estados.tem("veneno"), "comida estragada faz mal")
	Inventario.dar(p.ficha, "sal_conservacao", 1)
	Inventario.dar(p.ficha, "pao_rustico", 1)
	var idx := -1
	for i in Inventario.lista(p.ficha).size():
		if str(Inventario.lista(p.ficha)[i]["id"]) == "pao_rustico":
			idx = i
	Consumo.conservar(p, idx)
	var pao: Dictionary = {}
	for e2: Dictionary in Inventario.lista(p.ficha):
		if str(e2["id"]) == "pao_rustico":
			pao = e2
	pao["dia"] = int(pao["dia"]) - 4
	r.checar(Consumo.frescor(pao) > 0.0, "com sal o pão dura mais (4 dias e ainda bom)")
	_limpar()


func teste_frasco_untar_e_atalhos() -> void:
	var a := _pessoa("joga")
	var b := _pessoa("ferido1", Vector3(0.6, 0.1, -6))
	var c := _pessoa("ferido2", Vector3(-0.6, 0.1, -6.3))
	await _esperar(0.1)
	b.atributos.vida = 30.0
	c.atributos.vida = 30.0
	a.rotation.y = 0.0
	Inventario.dar(a.ficha, "frasco_cura", 1)
	Consumo.arremessar(a, "frasco_cura", Vector3(0, 0.0, -6.1))
	await _esperar(1.5)
	r.checar(b.atributos.vida >= 55.0 and c.atributos.vida >= 55.0, "o frasco quebrou e curou os dois (%.0f, %.0f)" % [b.atributos.vida, c.atributos.vida])
	Inventario.dar(a.ficha, "espada_ferro", 1)
	Inventario.equipar(a, "espada_ferro")
	Inventario.dar(a.ficha, "veneno_lamina", 1)
	r.igual(Consumo.untar_arma(a, "veneno_lamina"), "Untou a arma com Veneno de lâmina.")
	var d := _pessoa("alvo_veneno", Vector3(0, 0.1, -1.1))
	await _esperar(0.2)
	a.luta.pedir("soco")
	await _esperar(0.7)
	r.checar(d.estados.tem("veneno"), "a arma untada envenena")
	Inventario.dar(a.ficha, "pocao_regeneracao", 2)
	Inventario.dar(a.ficha, "elixir_lua", 1)
	r.igual(Consumo.rapido(a, 0), "pocao_regeneracao", "atalho Z: a melhor de vida")
	r.igual(Consumo.rapido(a, 1), "elixir_lua", "atalho X: a melhor de energia")
	Consumo.definir_rapido(a, 0, "elixir_lua")
	r.igual(Consumo.rapido(a, 0), "elixir_lua", "o jogador escolhe o atalho")
	_limpar()
