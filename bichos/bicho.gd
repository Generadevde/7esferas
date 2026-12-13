class_name Bicho
extends Pessoa
## Um bicho é uma Pessoa com outro corpo: os mesmos atributos, a mesma luta,
## os mesmos estados, marcas e magias, a mesma morte. Muda o corpo (peças da
## espécie), a mente (MenteBicho) e o que ele sabe fazer: pastar, voar, dar
## ovo, leite ou lã, ser domesticado e carregar alguém.
##
## Ficha de bicho: especie, nome, idade, atributos_base, personalidade
## (coragem, agressividade, prudência vindas do medo e da agressividade da
## espécie), golpes, aparencia.cores, dom {estado, confianca, dono, conhecidos},
## ordem (solto | seguir | esperar), equip.sela, prod_ultima, tosquiado_ate.

const ESTADOS_DOM := ["selvagem", "habituado", "confiável", "domesticado"]

var especie: Dictionary = {}
var comp: Dictionary = {}
var cavaleiro: Pessoa = null
var voando := false
var altura_voo := 0.0
var pose := ""                 # pose parada pedida pela mente (comer, deitado)


func _init(f: Dictionary = {}) -> void:
	super(f)
	add_to_group("bichos")


## Ficha nova de um bicho da espécie (sorteia cor, idade e o que ele leva).
static func nova_ficha(esp_id: String, rng: RandomNumberGenerator, extra: Dictionary = {}) -> Dictionary:
	var e := Registro.obter("especies", esp_id)
	var c: Dictionary = e.get("comportamento", {})
	var cores: Dictionary = (e.get("cores", {}) as Dictionary).duplicate()
	var variantes: Array = e.get("variantes", [])
	if not variantes.is_empty() and rng.randf() < 0.45:
		var v: Dictionary = variantes[rng.randi() % variantes.size()]
		for k: String in v:
			cores[k] = v[k]
	var maior := float(e.get("maioridade", 1.0))
	var vida: Array = e.get("vida_anos", [10, 12])
	var medo := float(c.get("medo", 0.5))
	var f := {
		"id": "b_%s_%d" % [esp_id, rng.randi() % 1000000000], "especie": esp_id, "nome": str(e.get("nome", esp_id)), "bicho": true,
		"nivel": 1, "xp": 0, "esfera": "", "idade": rng.randf_range(maior, maxf(maior + 0.1, float(vida[0]) * 0.6)),
		"atributos_base": (e.get("atributos", {}) as Dictionary).duplicate(),
		"personalidade": {"coragem": snappedf(1.0 - medo, 0.01), "agressividade": float(c.get("agressividade", 0.0)), "prudencia": medo, "crueldade": 1.0 if str(c.get("dieta", "")) == "carnivoro" else 0.0},
		"golpes": (e.get("golpes", {}) as Dictionary).duplicate(), "aparencia": {"cores": cores},
		"fome": rng.randf_range(60.0, 100.0), "dom": {"estado": "selvagem", "confianca": 0, "dono": "", "conhecidos": []},
		"ordem": "solto", "inventario": [],
	}
	# criaturas fantásticas: magias da espécie, imunidades e fases de chefe
	if e.has("magias"):
		f["magias"] = (e["magias"] as Array).duplicate()
		f["esfera"] = str(e.get("esfera", ""))
	if e.has("imune"):
		f["imune"] = (e["imune"] as Array).duplicate()
	if e.has("chefe"):
		f["chefe"] = (e["chefe"] as Dictionary).duplicate(true)
		f["nivel"] = int(e.get("nivel", 20))
	for l: Array in e.get("loot", []):
		var q := rng.randi_range(int(l[1]), int(l[2]))
		if q > 0:
			(f["inventario"] as Array).append({"id": str(l[0]), "qtd": q})
	for k2: String in extra:
		f[k2] = extra[k2]
	return f


func _ready() -> void:
	especie = Registro.obter("especies", str(ficha.get("especie", "")))
	comp = especie.get("comportamento", {})
	super._ready()
	var cb := corpo as CorpoBicho
	if cb and float(ficha.get("tosquiado_ate", -1.0)) > Relogio.minutos:
		cb.mostrar_la(false)
	atualizar_sela()
	if ficha.has("especialidade"):
		TreinoBicho.aplicar_grau(self)
	if not ficha.has("nome") or str(ficha["nome"]) == "":
		ficha["nome"] = str(especie.get("nome", "Bicho"))
	if ficha.has("chefe"):
		levou_golpe.connect(_fase_de_chefe)
	# nível da região (sobe com os dias): ao aparecer e a cada dia novo
	NivelRegiao.atualizar.call_deferred(self)
	Relogio.dia_mudou.connect(_dia_novo)


func _dia_novo(_d: int) -> void:
	if is_inside_tree():
		NivelRegiao.atualizar(self)


func _exit_tree() -> void:
	if Relogio.dia_mudou.is_connected(_dia_novo):
		Relogio.dia_mudou.disconnect(_dia_novo)


## Chefe: ao passar de cada limite de vida, uma fase nova (magia, evento,
## aviso). Cada fase acontece uma vez; o que já passou fica salvo na ficha.
func _fase_de_chefe(_p: Pessoa, _dano: float, de: Node) -> void:
	var ch: Dictionary = ficha.get("chefe", {})
	var fases: Array = ch.get("fases", [])
	var feitas := int(ficha.get("chefe_fase", 0))
	var rel := atributos.vida / maxf(1.0, atributos.valor("vida_max"))
	while feitas < fases.size() and rel <= float((fases[feitas] as Dictionary).get("vida", 0.0)):
		var fz: Dictionary = fases[feitas]
		feitas += 1
		ficha["chefe_fase"] = feitas
		var alvo := de as Node3D if de is Node3D else null
		var mira := alvo.global_position + Vector3(0, 1, 0) if alvo else global_position + frente() * 8.0
		var mid := str(fz.get("magia", ""))
		if mid != "" and Registro.existe("magias", mid):
			conjurador.aprender(mid)
			conjurador.recargas.erase(mid)
			atributos.energia = atributos.valor("energia_max")
			conjurador.usar(mid, mira, alvo)
		var ev := str(fz.get("evento", ""))
		if ev != "" and Registro.existe("eventos", ev):
			Eventos.enfileirar(Registro.obter("eventos", ev), {"sujeito": str(ficha.get("id", "")), "forcar": true, "posicao": global_position})
		Barramento.emitir("chefe_fase", {"alvo": str(ficha.get("id", "")), "nome": str(ficha.get("nome", "")), "fase": feitas,
			"aviso": str(fz.get("aviso", "")), "titulo": str(ch.get("titulo", "")), "posicao": global_position})


func _criar_corpo() -> Corpo:
	return CorpoBicho.criar_bicho(especie, ficha)


func eh_bicho() -> bool:
	return true


func fundo_nado() -> float:
	# peixe nada mais fundo (em água rasa, se debate)
	if str(especie.get("tipo", "")) == "peixe":
		return 0.7
	var cb := corpo as CorpoBicho
	return clampf(cb.altura_total * escala() * 0.6, 0.12, 1.4) if cb else 0.6


func definir_escala(esc: float) -> void:
	_esc = esc
	var cb := corpo as CorpoBicho
	if corpo:
		corpo.scale = Vector3.ONE * esc
	var forma := get_node_or_null("Forma") as CollisionShape3D
	if forma and cb:
		var cap := forma.shape as CapsuleShape3D
		cap.radius = maxf(cb.raio * esc, 0.06)
		cap.height = maxf(cb.altura_total * esc * 0.92, cap.radius * 2.0 + 0.02)
		forma.position.y = cap.height * 0.5
	raio_alvo = cb.raio * esc if cb else 0.3


## A que distância o bicho gosta de ficar para atacar (pelo tamanho dele).
func distancia_luta() -> float:
	var cb := corpo as CorpoBicho
	return clampf(cb.comprimento * 0.5 + 0.3, 0.45, 1.5) * escala() if cb else 1.0


func animacao_parado() -> String:
	if em_combate > 0.0:
		return "defender"
	return pose if pose != "" else "parado"


func _animar_locomocao(no_chao: bool, vel: float, correndo: bool) -> void:
	if not no_chao:
		if corpo.atual() == "pular_inicio" and not corpo.terminou():
			return
		corpo.tocar("no_ar", 0.2)
		return
	if corpo.atual() == "aterrissar" and not corpo.terminou():
		return
	var cb := corpo as CorpoBicho
	var pl := maxf(cb.perna_total * escala(), 0.06)
	if vel < 0.2:
		corpo.tocar(animacao_parado(), 0.25)
	elif vel < VEL_ANDAR * velocidade_mult() * 1.25:
		corpo.tocar("andar", 0.2, clampf(vel / (pl * 1.7), 0.3, 6.0))
	elif correndo:
		corpo.tocar("correr", 0.18, clampf(vel / (pl * 3.6), 0.3, 6.0))
	else:
		corpo.tocar("trotar", 0.18, clampf(vel / (pl * 2.4), 0.3, 6.0))


func _passos(dt: float, no_chao: bool, vel: float, correndo: bool) -> void:
	# bicho pequeno não faz barulho de bota
	if (corpo as CorpoBicho).perna_total * escala() < 0.3:
		return
	super._passos(dt, no_chao, vel, correndo)


## Bicho não fica "derrotado no chão" esperando decisão: a vida acabou, morreu.
func _derrotar(por: Node) -> void:
	if estado in ["caido", "morto"]:
		return
	if por is Pessoa and por != self:
		Evolucao.ganhar_xp(por as Pessoa, Evolucao.xp_derrota(por as Pessoa, self), "vitoria")
	morrer(por)


func morrer(de: Node = null) -> void:
	if cavaleiro and is_instance_valid(cavaleiro):
		cavaleiro.desmontar()
	voando = false
	super.morrer(de)


# ------------------------------------------------------------ movimento (voo e montaria)

var _t_fora_agua := 0.0


func _physics_process(delta: float) -> void:
	if cavaleiro and is_instance_valid(cavaleiro) and viva():
		querer_dir = cavaleiro.querer_dir
		querer_correr = cavaleiro.querer_correr
		querer_andar = cavaleiro.querer_andar
		querer_olhar = Vector3.ZERO
		mirando = false
		_voo_montado(delta)
	super._physics_process(delta)
	# bicho de água fora dela: perde o fôlego e depois a vida
	if aquatico() and viva():
		if estado == "nadando":
			_t_fora_agua = 0.0
		else:
			_t_fora_agua += delta
			if _t_fora_agua > 8.0:
				receber_dano(3.0 * delta, null, "sufoco")


## Peixe e quem tem "nada" no comportamento: vive na água.
func aquatico() -> bool:
	return str(especie.get("tipo", "")) == "peixe" or bool((especie.get("comportamento", {}) as Dictionary).get("nada", false))


## Montaria que voa: quem monta sobe (pular) e desce (esquivar); voar cansa a
## montaria e, sem fôlego, ela vai descendo.
func _voo_montado(delta: float) -> void:
	var mt := especie.get("montaria", {}) as Dictionary
	if not bool(mt.get("voa", false)) or not bool(comp.get("voa", false)):
		return
	var teto := float(mt.get("altura_max", 60.0))
	if cavaleiro.querer_subir and atributos.estamina > 1.0:
		if not voando:
			decolar(1.5)
		altura_voo = minf(altura_voo + 7.0 * delta, teto)
	elif cavaleiro.querer_descer and voando:
		altura_voo = maxf(0.0, altura_voo - 9.0 * delta)
	if voando:
		gastar_estamina(float(mt.get("cansa_voando", 1.5)) * delta)
		if atributos.estamina <= 1.0:
			altura_voo = maxf(0.0, altura_voo - 4.0 * delta)


func _mover_simples(dt: float) -> void:
	if voando or cavaleiro != null:
		_mover_normal(dt)
	else:
		super._mover_simples(dt)


func _mover_normal(dt: float) -> void:
	if not voando:
		super._mover_normal(dt)
		return
	var chao_y := mundo.altura(global_position.x, global_position.z) if mundo else 0.0
	if mundo:
		chao_y = maxf(chao_y, mundo.nivel_agua(global_position.x, global_position.z))
	var alvo_y := chao_y + altura_voo
	velocity.y = clampf((alvo_y - global_position.y) * 1.4, -7.0, 5.0)
	var rapido := querer_correr or altura_voo > 3.0
	var vel_alvo := VEL_CORRER * velocidade_mult() * (0.9 if rapido else 0.45)
	var vh := Vector3(velocity.x, 0, velocity.z).move_toward(querer_dir * vel_alvo, 7.0 * dt)
	velocity.x = vh.x
	velocity.z = vh.z
	move_and_slide()
	if vh.length() > 0.3:
		_virar_para(vh, dt, 3.5)
	if altura_voo <= 0.05 and (is_on_floor() or global_position.y < chao_y + 0.08):
		voando = false
		corpo.tocar("aterrissar", 0.1, 1.0, true)
		return
	var subindo := velocity.y > 0.6 or vh.length() < 2.5
	corpo.tocar("voar" if subindo else "planar", 0.45, 1.0 if subindo else 1.0)


func decolar(altura: float) -> void:
	if not bool(comp.get("voa", false)) or estado != "normal":
		return
	voando = true
	altura_voo = altura


# ------------------------------------------------------------ domesticação e produção

func dom() -> Dictionary:
	if not ficha.has("dom"):
		ficha["dom"] = {"estado": "selvagem", "confianca": 0, "dono": "", "conhecidos": []}
	return ficha["dom"]


func dono_id() -> String:
	return str(dom().get("dono", ""))


func conhece(p: Pessoa) -> bool:
	var id := str(p.ficha.get("id", ""))
	return id != "" and ((dom().get("conhecidos", []) as Array).has(id) or dono_id() == id)


func comidas() -> Array:
	return (especie.get("domesticacao", {}) as Dictionary).get("comida", [])


## Alguém dá comida na mão. Devolve o que aconteceu (texto curto).
func alimentar(quem: Pessoa, item_id: String) -> String:
	var d := especie.get("domesticacao", {}) as Dictionary
	if not comidas().has(item_id):
		return "%s não come isso." % ficha.get("nome", "")
	if Inventario.quantos(quem.ficha, item_id) <= 0:
		return "Você não tem isso."
	var dm := dom()
	var agora := Relogio.minutos
	if agora - float(dm.get("ultima", -99999.0)) < 120.0:
		return "Ainda está satisfeito. Volte daqui a pouco."
	Inventario.tirar(quem.ficha, item_id, 1)
	ficha["fome"] = minf(100.0, float(ficha.get("fome", 50.0)) + 35.0)
	dm["ultima"] = agora
	var id := str(quem.ficha.get("id", ""))
	var conh: Array = dm.get("conhecidos", [])
	if not conh.has(id):
		conh.append(id)
	dm["conhecidos"] = conh
	if d.is_empty():
		return "Comeu, mas não se deixa domesticar."
	if dono_id() != "" and dono_id() != id:
		return "Comeu. Ele já tem dono."
	dm["confianca"] = int(dm.get("confianca", 0)) + 1
	var vezes := int(d.get("vezes", 3))
	var c := int(dm["confianca"])
	if c >= vezes:
		if dono_id() != id:
			dm["dono"] = id
			dm["estado"] = "domesticado"
			ficha["ordem"] = "seguir"
			Barramento.emitir("domesticou", {"alvo": ficha.get("id", ""), "origem": id, "especie": ficha.get("especie", ""), "posicao": global_position})
			return "%s agora é seu! Ele vai seguir você." % ficha.get("nome", "")
		return "Comeu feliz."
	dm["estado"] = "confiável" if c * 2 >= vezes else "habituado"
	return "%s comeu da sua mão (%s, %d de %d)." % [ficha.get("nome", ""), dm["estado"], c, vezes]


## O que dá para colher dele agora ("" se nada).
func colheita() -> String:
	var pr := especie.get("producao", {}) as Dictionary
	if pr.is_empty() or str(pr.get("metodo", "")) == "bota":
		return ""
	if Relogio.minutos < float(ficha.get("prod_ultima", -99999.0)) + float(pr.get("horas", 24)) * 60.0:
		return ""
	return str(pr.get("metodo", ""))


func colher(quem: Pessoa) -> String:
	var pr := especie.get("producao", {}) as Dictionary
	var m := colheita()
	if m == "":
		return "Ainda não tem o que tirar."
	if not conhece(quem) and not bool(ficha.get("manso", false)):
		return "Ele não deixa: ainda não confia em você."
	if float(ficha.get("fome", 50.0)) < 25.0:
		return "Está com fome demais para dar alguma coisa."
	ficha["prod_ultima"] = Relogio.minutos
	var item := str(pr.get("item", ""))
	var q := 1 if m != "tosquiar" else 2
	Inventario.dar(quem.ficha, item, q)
	if m == "tosquiar":
		ficha["tosquiado_ate"] = Relogio.minutos + float(pr.get("horas", 72)) * 60.0
		(corpo as CorpoBicho).mostrar_la(false)
	return "+%d %s" % [q, Inventario.item(item).get("nome", item)]


## O bicho bota (ovo) sozinho a cada tanto, se estiver alimentado.
func produzir_sozinho() -> void:
	var pr := especie.get("producao", {}) as Dictionary
	if pr.is_empty() or str(pr.get("metodo", "")) != "bota" or float(ficha.get("fome", 50.0)) < 30.0:
		return
	if Relogio.minutos < float(ficha.get("prod_ultima", -99999.0)) + float(pr.get("horas", 24)) * 60.0:
		return
	ficha["prod_ultima"] = Relogio.minutos
	if mundo:
		ItemNoChao.criar(global_position + Vector3(0, 0.05, 0), {"itens": [{"id": str(pr.get("item", "")), "qtd": 1}], "ouro": 0}, mundo)


func atualizar_sela() -> void:
	var cb := corpo as CorpoBicho
	if cb:
		cb.mostrar_sela(str((ficha.get("equip", {}) as Dictionary).get("sela", "")) != "")


func pode_montar(quem: Pessoa) -> String:
	var mt := especie.get("montaria", {}) as Dictionary
	if mt.is_empty():
		return "Não dá para montar."
	if dono_id() != str(quem.ficha.get("id", "")):
		return "Só o dono monta."
	if bool(mt.get("sela", false)) and str((ficha.get("equip", {}) as Dictionary).get("sela", "")) == "":
		return "Precisa de uma sela."
	if cavaleiro != null:
		return "Já tem alguém em cima."
	return ""
