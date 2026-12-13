extends Node
## Magia: definições, executor (o mesmo para jogador e NPC), choques,
## barreiras, custo e recarga, estados e crateras.

var r: Object


func _pessoa(id: String, pos: Vector3, extra := {}) -> Pessoa:
	var f := GeradorPessoas.gerar(hash(id), {"idade": 25.0})
	f["id"] = id
	for k: String in extra:
		f[k] = extra[k]
	var p := Pessoa.new(f)
	add_child(p)
	p.global_position = pos
	p.set_physics_process(false)
	return p


func _boneco(pos: Vector3) -> Boneco:
	var b := Boneco.new()
	add_child(b)
	b.global_position = pos
	return b


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _esperar(seg: float) -> void:
	var t := 0.0
	while t < seg:
		await get_tree().process_frame
		t += get_process_delta_time()


func _limpar() -> void:
	for c in get_children():
		c.free()
	for raiz: Node in [get_tree().root, get_tree().current_scene]:
		if raiz == null:
			continue
		for c2 in raiz.get_children():
			if c2 is InstanciaMagia or c2 is NucleoMagia or c2 is RastroMagia:
				c2.free()
	InstanciaMagia.projeteis.clear()
	InstanciaMagia.feixes.clear()
	InstanciaMagia.barreiras.clear()


func teste_normalizar_e_senha() -> void:
	var def := Magias.normalizar(Registro.obter("magias", "esfera_cinergica"))
	var s := Magias.senha(def)
	r.igual(s.slice(0, 3), ["condensar", "lancar", "explodir"], "a senha começa pela ordem das peças")
	r.checar(s.size() >= 4 and Magias.eh_selo(str(s[3])), "e completa com selos")
	r.checar(Magias.validar(def).is_empty(), "Esfera Cinérgica é válida: %s" % str(Magias.validar(def)))
	r.checar((def["pecas"][1] as Dictionary).has("velocidade"), "o padrão da peça completa o que falta")
	r.igual(str(def["pecas"][0]["origem"]), "mao")
	var ruim := Magias.validar(Magias.normalizar({"nome": "", "esfera": "x", "pecas": []}))
	r.checar(ruim.size() >= 3, "nome, esfera e peças faltando")
	for d: Dictionary in Registro.todos("magias"):
		r.checar(Magias.validar(Magias.normalizar(d)).is_empty(), "magia %s válida" % d.get("id"))


func teste_lancar_acerta_boneco() -> void:
	var a := _pessoa("mago1", Vector3(0, 0, 0))
	var b := _boneco(Vector3(0, 0, -8))
	var def := {"id": "t1", "nome": "Teste", "esfera": "energia", "custo": 0, "recarga": 0,
		"pecas": [{"tipo": "lancar", "origem": "si", "velocidade": 40, "alcance": 30, "dano": 10}]}
	var inst := InstanciaMagia.lancar(a, def, Vector3(0, 1.0, -8), b)
	await _esperar(0.8)
	r.checar(b.total > 0.0, "o projétil acertou o boneco (total %.1f)" % b.total)
	r.checar(inst.dano_total > 0.0, "o executor contou o dano")
	_limpar()


func teste_explosao_cai_com_a_distancia() -> void:
	var a := _pessoa("mago2", Vector3(0, 0, 10))
	var perto := _pessoa("perto", Vector3(0, 0, 0.5))
	var longe := _pessoa("longe", Vector3(3.6, 0, 0))
	var vp := perto.atributos.vida
	var vl := longe.atributos.vida
	var def := {"id": "t2", "nome": "Teste", "esfera": "energia",
		"pecas": [{"tipo": "explodir", "origem": "mira", "raio": 4.5, "dano": 40, "empurrao": 0, "levantar": false}]}
	InstanciaMagia.lancar(a, def, Vector3(0, 0.9, 0))
	await _esperar(0.3)
	var dp := vp - perto.atributos.vida
	var dl := vl - longe.atributos.vida
	r.checar(dp > 0.0 and dl > 0.0, "os dois foram atingidos (%.1f, %.1f)" % [dp, dl])
	r.checar(dp > dl, "quem está perto leva mais")
	r.checar(a.atributos.vida >= a.atributos.valor("vida_max") - 0.01, "quem lançou não se acerta")
	_limpar()


func teste_choque_de_projeteis_sobra_a_diferenca() -> void:
	var a := _pessoa("forte", Vector3(0, 0, 0))
	var b := _pessoa("fraco", Vector3(0, 0, -20))
	await _frames(1)
	a.atributos.base["forca_funcional"] = 30.0
	a.atributos._mudou()
	b.atributos.base["forca_funcional"] = 10.0
	b.atributos._mudou()
	var def := {"id": "t3", "nome": "Teste", "esfera": "energia",
		"pecas": [{"tipo": "lancar", "origem": "si", "velocidade": 25, "alcance": 30, "dano": 10, "tamanho": 0.6}]}
	InstanciaMagia.lancar(a, def, Vector3(0, 1.0, -20))
	InstanciaMagia.lancar(b, def, Vector3(0, 1.0, 0))
	var choque := [false]
	var ouvir := func(d: Dictionary) -> void: choque[0] = true
	Barramento.ouvir("magia_choque", ouvir)
	await _esperar(0.6)
	Barramento.parar("magia_choque", ouvir)
	r.checar(choque[0], "os projéteis se chocaram")
	var vivos := InstanciaMagia.projeteis.filter(func(q: Dictionary) -> bool: return q["vivo"])
	r.igual(vivos.size(), 1, "só o mais forte segue")
	if vivos.size() == 1:
		r.igual((vivos[0]["inst"] as InstanciaMagia).dono, a, "quem segue é o de mais força funcional")
		r.perto(float(vivos[0]["forca"]), 20.0, 0.01, "segue com a diferença (30 - 10)")
	_limpar()


func teste_barreira_segura_projetil() -> void:
	var a := _pessoa("atirador", Vector3(0, 0, 0))
	var d := _pessoa("defensor", Vector3(0, 0, -10))
	var barreira := {"id": "t4", "nome": "B", "esfera": "energia",
		"pecas": [{"tipo": "barreira", "origem": "si", "forma": "cupula", "raio": 2.0, "duracao": 5, "vida": 100}]}
	InstanciaMagia.lancar(d, barreira, Vector3(0, 1, 0))
	await _esperar(0.1)
	var vida := d.atributos.vida
	var tiro := {"id": "t5", "nome": "T", "esfera": "energia",
		"pecas": [{"tipo": "lancar", "origem": "si", "velocidade": 40, "alcance": 30, "dano": 20}]}
	InstanciaMagia.lancar(a, tiro, Vector3(0, 1.0, -10), d)
	await _esperar(0.6)
	r.perto(d.atributos.vida, vida, 0.01, "a cúpula segurou o projétil")
	r.checar(not InstanciaMagia.barreiras.is_empty() and float(InstanciaMagia.barreiras[0]["vida"]) < 100.0, "a barreira gastou resistência")
	_limpar()


func teste_custo_recarga_e_vida() -> void:
	var p := _pessoa("conj", Vector3.ZERO, {"magias": ["lanca_solar"]})
	await _frames(2)
	var c := p.conjurador
	r.checar(c.conhece("lanca_solar"))
	var e := p.atributos.energia
	var inst := c.usar("lanca_solar", Vector3(0, 1, -10))
	r.checar(inst != null, "lançou")
	r.perto(p.atributos.energia, e - 18.0, 0.01, "gastou o custo")
	r.igual(c.motivo("lanca_solar"), "recarregando")
	inst.cancelar()
	c.recargas.clear()
	p.sair_acao()
	p.atributos.energia = 5.0
	var v := p.atributos.vida
	c.usar("lanca_solar", Vector3(0, 1, -10))
	r.perto(p.atributos.energia, 0.0, 0.01)
	r.perto(p.atributos.vida, v - 13.0, 0.5, "sem energia, a magia gasta a vida")
	_limpar()


func teste_estados() -> void:
	var p := _pessoa("est", Vector3.ZERO)
	await _frames(2)
	var vel := p.atributos.valor("velocidade")
	p.estados.por("gelo")
	r.checar(p.atributos.valor("velocidade") < vel, "gelo deixa lento")
	var v := p.atributos.vida
	p.estados.por("queimadura")
	await _esperar(1.2)
	r.checar(p.atributos.vida < v, "queimadura tira vida")
	p.estados.limpar()
	r.perto(p.atributos.valor("velocidade"), vel, 0.01, "tirar o estado volta ao normal")
	_limpar()


func teste_npc_usa_o_mesmo_executor() -> void:
	var npc := _pessoa("npc_mago", Vector3.ZERO, {"magias": ["bola_de_fogo"], "hostis": ["todos"]})
	var alvo := _pessoa("alvo_npc", Vector3(0, 0, -9))
	await _frames(2)
	var ia := ControleIA.new(npc)
	npc.add_child(ia)
	ia.alvo = alvo
	var usou := [false]
	var ouvir := func(d: Dictionary) -> void:
		if str(d.get("origem", "")) == "npc_mago":
			usou[0] = true
	Barramento.ouvir("magia_lancada", ouvir)
	for i in 30:
		ia._t_magia = 0.0
		ia._usar_magia(9.0, 1.0)
		if usou[0]:
			break
	Barramento.parar("magia_lancada", ouvir)
	r.checar(usou[0], "o NPC escolheu e lançou a magia pelo mesmo Conjurador")
	_limpar()


func teste_cratera_muda_o_chao() -> void:
	var m := Mundo.new()
	add_child(m)
	m.montar(256, 5, {"colinas": 0.0, "montanhas": 0.0, "detalhe": 0.0, "base": 6.0, "costa": 0.95})
	var a := _pessoa("crat", Vector3(128, 6, 140))
	a.mundo = m
	var inst := InstanciaMagia.new()
	inst.dono = a
	inst.def = Magias.normalizar({"nome": "c", "esfera": "materia", "pecas": []})
	inst.mundo = m
	var antes := m.altura(128, 128)
	inst.cratera(Vector3(128, antes, 128), 4.0, 1.5)
	var depois := m.altura(128, 128)
	r.checar(depois < antes - 1.0, "o centro afundou (%.2f -> %.2f)" % [antes, depois])
	r.checar(not m.dados.sujos.is_empty(), "o pedaço mudado fica para salvar")
	inst.free()
	m.free()
	_limpar()
