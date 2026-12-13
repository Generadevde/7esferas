class_name MarcasPessoa
extends Node
## As Marcas que uma pessoa carrega (jogador e NPC iguais). Uma Marca é um
## poder que fica: passiva, condicional, reativa, acumulativa, aura ou
## transformadora. Vai gastando a energia de quem criou; some quando quem
## criou morre, cancela de qualquer distância ou fica sem energia, e quando a
## duração acaba. Fica salva na ficha ("marcas"); os modificadores são por
## fonte ("marca_<uid>"), então carregar o jogo não duplica bônus.

const TIQUE := 0.5
## "todos" numa marca: os atributos de luta e de magia (Marca de elite).
const TODOS := ["vida_max", "energia_max", "estamina_max", "forca", "agilidade", "resistencia", "percepcao", "velocidade",
	"defesa", "precisao", "dominio", "fluxo", "forca_funcional"]
static var _seq := 0

var pessoa: Pessoa
var lista: Array = []          # dicionários salvos na ficha
var _visuais := {}             # uid -> Node3D
var _aura_em := {}             # uid -> {instance_id: Pessoa}
var _t := 0.0
var _escala_original := -1.0


func _init(p: Pessoa) -> void:
	pessoa = p
	name = "Marcas"


func _ready() -> void:
	lista = pessoa.ficha.get("marcas", [])
	pessoa.ficha["marcas"] = lista
	for m: Dictionary in lista:
		_seq = maxi(_seq, int(str(m.get("uid", "mk0")).trim_prefix("mk")))
		_aplicar(m)
	Barramento.ouvir("morte", _ao_morte)
	Barramento.ouvir("dano", _ao_dano)
	Barramento.ouvir("esquivou", _ao_esquivar)
	Barramento.ouvir("derrota", _ao_derrota)
	Barramento.ouvir("cura", _ao_cura)


func _exit_tree() -> void:
	Barramento.parar("morte", _ao_morte)
	Barramento.parar("dano", _ao_dano)
	Barramento.parar("esquivou", _ao_esquivar)
	Barramento.parar("derrota", _ao_derrota)
	Barramento.parar("cura", _ao_cura)


static func novo_uid() -> String:
	_seq += 1
	return "mk%d" % _seq


## Põe uma marca (vinda da peça Marcar). Se a mesma marca do mesmo criador já
## está aqui, só renova.
func adicionar(def_magia: Dictionary, p: Dictionary, criador: Node) -> Dictionary:
	var cid := InstanciaMagia._id(criador)
	for m: Dictionary in lista:
		if str(m["magia"]) == str(def_magia.get("id", "")) and str(m["criador"]) == cid:
			m["restante"] = float(p.get("duracao", 0.0))
			m["natural"] = true
			_efeito_chegada(m)
			return m
	var m2 := {"uid": novo_uid(), "magia": str(def_magia.get("id", "")), "nome": str(def_magia.get("nome", "")),
		"esfera": str(def_magia.get("esfera", "")), "criador": cid, "p": p.duplicate(true),
		"restante": float(p.get("duracao", 0.0)), "cargas": 0, "t_gatilho": 0.0, "renasceu": false, "concedeu": "",
		"natural": true}
	lista.append(m2)
	_aplicar(m2)
	_efeito_chegada(m2)
	return m2


# ---------------------------------------------------------------- fontes (itens, conjuntos)

## Fontes que sustentam uma Marca sem gastar energia (item vestido, conjunto
## completo). Idempotente: a mesma fonte duas vezes não duplica nada; tirar uma
## fonte não tira a Marca se outra fonte, ou a magia que a pôs, ainda sustenta.
func fontes(m: Dictionary) -> Array:
	return m.get("fontes", [])


func tem_fonte(f: String) -> bool:
	return lista.any(func(m: Dictionary) -> bool: return fontes(m).has(f))


## Deixa as Marcas de fontes com o prefixo dado exatamente como `quer`
## ([{magia, fonte}]): põe as que faltam, tira as fontes que saíram.
func sincronizar_fontes(prefixos: Array, quer: Array) -> void:
	var quer_f := {}
	for q: Dictionary in quer:
		quer_f[str(q["fonte"])] = str(q["magia"])
	# tira as fontes que não valem mais
	for m: Dictionary in lista.duplicate():
		var fl: Array = fontes(m)
		if fl.is_empty():
			continue
		for f: Variant in fl.duplicate():
			var fs := str(f)
			if prefixos.any(func(px: String) -> bool: return fs.begins_with(px)) and str(quer_f.get(fs, "")) != str(m["magia"]):
				fl.erase(fs)
		m["fontes"] = fl
		if fl.is_empty():
			m.erase("fontes")
			if not bool(m.get("natural", false)) or float(m.get("restante", 0.0)) <= 0.0 and float((m["p"] as Dictionary).get("duracao", 0.0)) > 0.0:
				remover(str(m["uid"]), "item")
	# põe as que faltam
	for fonte: String in quer_f:
		if tem_fonte(fonte):
			continue
		var mid := str(quer_f[fonte])
		if not Registro.existe("magias", mid):
			continue
		var md := Registro.obter("magias", mid)
		var pc0: Dictionary = {}
		for pc: Dictionary in md.get("pecas", []):
			if str(pc.get("tipo", "")) == "marcar":
				pc0 = pc
				break
		if pc0.is_empty():
			continue
		var achou: Dictionary = {}
		var cid := InstanciaMagia._id(pessoa)
		for m3: Dictionary in lista:
			if str(m3["magia"]) == mid and str(m3["criador"]) == cid:
				achou = m3
				break
		if achou.is_empty():
			var pc2 := pc0.duplicate(true)
			pc2["duracao"] = 0.0
			achou = {"uid": novo_uid(), "magia": mid, "nome": str(md.get("nome", "")), "esfera": str(md.get("esfera", "")),
				"criador": cid, "p": pc2, "restante": 0.0, "cargas": 0, "t_gatilho": 0.0, "renasceu": false, "concedeu": "",
				"natural": false}
			lista.append(achou)
			_aplicar(achou)
			_efeito_chegada(achou)
		var fl2: Array = fontes(achou)
		if not fl2.has(fonte):
			fl2.append(fonte)
		achou["fontes"] = fl2


func remover(uid: String, motivo := "") -> void:
	for i in lista.size():
		var m: Dictionary = lista[i]
		if str(m["uid"]) != uid:
			continue
		pessoa.atributos.tirar_mod("marca_" + uid)
		_tirar_aura(m)
		if is_instance_valid(_visuais.get(uid)):
			(_visuais[uid] as Node).queue_free()
		_visuais.erase(uid)
		if str(m.get("concedeu", "")) != "" and pessoa.conjurador:
			pessoa.conjurador.esquecer(str(m["concedeu"]))
		if float((m["p"] as Dictionary).get("escala_corpo", 1.0)) != 1.0 and _escala_original > 0.0:
			pessoa.definir_escala(_escala_original)
			_escala_original = -1.0
		lista.remove_at(i)
		Barramento.emitir("marca_saiu", {"alvo": str(pessoa.ficha.get("id", "")), "marca": m["magia"], "uid": uid, "motivo": motivo})
		return


func tem(id_magia: String) -> bool:
	for m: Dictionary in lista:
		if str(m["magia"]) == id_magia:
			return true
	return false


func especial(nome: String) -> Dictionary:
	for m: Dictionary in lista:
		if str((m["p"] as Dictionary).get("especial", "")) == nome:
			return m
	return {}


# ---------------------------------------------------------------- aplicar

func _aplicar(m: Dictionary) -> void:
	var p: Dictionary = m["p"]
	var comp := str(p.get("comportamento", "passiva"))
	if comp in ["passiva", "transformadora"]:
		_por_mods(m, 1.0)
	if comp == "transformadora" and float(p.get("escala_corpo", 1.0)) != 1.0:
		if _escala_original < 0.0:
			_escala_original = pessoa.escala()
		pessoa.definir_escala(_escala_original * float(p.get("escala_corpo", 1.0)))
	var concedida := str(p.get("magia_concedida", ""))
	if concedida != "" and pessoa.conjurador and not pessoa.conjurador.conhece(concedida):
		if pessoa.conjurador.aprender(concedida):
			m["concedeu"] = concedida
	_visual(m)


func _por_mods(m: Dictionary, intensidade: float, alvo: Pessoa = null, fonte := "") -> void:
	var a := alvo if alvo else pessoa
	var f := fonte if fonte != "" else "marca_" + str(m["uid"])
	var p: Dictionary = m["p"]
	for k in [1, 2, 3]:
		var atr := str(p.get("atributo%d" % k, ""))
		if atr == "":
			continue
		var op := str(p.get("op%d" % k, "multiplicar"))
		var v := float(p.get("valor%d" % k, 1.0))
		if op == "multiplicar":
			v = 1.0 + (v - 1.0) * intensidade
		else:
			v *= intensidade
		if atr == "todos":
			for k2: String in TODOS:
				a.atributos.por_mod(f, k2, op, v)
		else:
			a.atributos.por_mod(f, atr, op, v)


func _tirar_aura(m: Dictionary) -> void:
	var em: Dictionary = _aura_em.get(m["uid"], {})
	for id: int in em:
		var o: Pessoa = em[id]
		if is_instance_valid(o):
			o.atributos.tirar_mod("aura_" + str(m["uid"]))
	_aura_em.erase(m["uid"])


func _visual(m: Dictionary) -> void:
	var p: Dictionary = m["p"]
	var onde := str(p.get("simbolo", "peito"))
	if onde == "nenhum" or _visuais.has(m["uid"]):
		return
	var cor := Config.cor_esfera(str(m.get("esfera", "")))
	if str(p.get("cor", "esfera")) not in ["esfera", "clara", "escura", ""]:
		cor = Color.from_string(str(p["cor"]), cor)
	var raiz := Node3D.new()
	raiz.name = "Marca_" + str(m["uid"])
	pessoa.add_child(raiz)
	var esc := pessoa.escala()
	match onde:
		"pes", "aura":
			var c := VisualMagia.circulo(cor.lerp(Color.WHITE, 0.25), 0.85 if onde == "pes" else 1.2)
			(c.material_override as ShaderMaterial).set_shader_parameter("intensidade", 0.8)
			raiz.add_child(c)
			c.position = Vector3(0, 0.05, 0)
		_:
			var c2 := VisualMagia.circulo(cor.lerp(Color.WHITE, 0.3), 0.22)
			(c2.material_override as ShaderMaterial).set_shader_parameter("intensidade", 1.4)
			(c2.material_override as ShaderMaterial).set_shader_parameter("giro", 1.2)
			raiz.add_child(c2)
			c2.rotation.x = PI * 0.5
			c2.position = Vector3(0, 1.25 * esc, -0.2 * esc) if onde == "peito" else Vector3(-0.35 * esc, 0.95 * esc, -0.25 * esc)
	if onde == "aura" or str(p.get("comportamento", "")) == "aura":
		var part := VisualMagia.particulas(18, 1.6, 0.09, cor.lerp(Color.WHITE, 0.4), Color(cor, 0))
		part.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
		part.emission_ring_axis = Vector3.UP
		part.emission_ring_radius = 0.7
		part.emission_ring_inner_radius = 0.5
		part.emission_ring_height = 0.1
		part.direction = Vector3.UP
		part.spread = 10.0
		part.initial_velocity_min = 0.3
		part.initial_velocity_max = 0.8
		part.gravity = Vector3.ZERO
		raiz.add_child(part)
	_visuais[m["uid"]] = raiz


func _efeito_chegada(m: Dictionary) -> void:
	var cor := Config.cor_esfera(str(m.get("esfera", "")))
	VisualMagia.coluna(pessoa.global_position, cor.lerp(Color.WHITE, 0.3), 2.4 * pessoa.escala(), 0.5)


# ---------------------------------------------------------------- tempo

func _process(delta: float) -> void:
	if lista.is_empty():
		return
	_t -= delta
	if _t > 0.0:
		return
	_t = TIQUE
	for m: Dictionary in lista.duplicate():
		_tique(m, TIQUE)


func _tique(m: Dictionary, dt: float) -> void:
	var p: Dictionary = m["p"]
	m["t_gatilho"] = maxf(0.0, float(m.get("t_gatilho", 0.0)) - dt)
	var sustentada := not fontes(m).is_empty()
	# duração (enquanto um item ou conjunto sustenta, o tempo não corre)
	if float(p.get("duracao", 0.0)) > 0.0 and not sustentada:
		m["restante"] = float(m["restante"]) - dt
		if float(m["restante"]) <= 0.0:
			remover(str(m["uid"]), "acabou")
			return
	# energia de quem criou (Marca dada por item não gasta: o item é que sustenta)
	var dreno := 0.0 if sustentada else float(p.get("dreno", 0.0)) / 60.0 * dt
	if dreno > 0.0:
		var c := MarcasPessoa.achar_pessoa(str(m["criador"]))
		if c:
			if c.atributos.energia <= 0.01:
				remover(str(m["uid"]), "sem_energia")
				return
			c.atributos.energia = maxf(0.0, c.atributos.energia - dreno)
	var comp := str(p.get("comportamento", "passiva"))
	match comp:
		"condicional":
			if _condicoes(p):
				_por_mods(m, 1.0)
			else:
				pessoa.atributos.tirar_mod("marca_" + str(m["uid"]))
		"acumulativa":
			var perde := float(p.get("perde_carga", 6.0))
			if perde > 0.0 and int(m["cargas"]) > 0:
				m["t_perde"] = float(m.get("t_perde", perde)) - dt
				if float(m["t_perde"]) <= 0.0:
					m["t_perde"] = perde
					m["cargas"] = int(m["cargas"]) - 1
			if int(m["cargas"]) > 0:
				_por_mods(m, float(m["cargas"]))
			else:
				pessoa.atributos.tirar_mod("marca_" + str(m["uid"]))
		"aura":
			_tique_aura(m)
	# aliado em perigo (reativa): alguém do lado dele, perto, com pouca vida
	if comp in ["reativa", "acumulativa"] and str(p.get("gatilho", "")) == "aliado_em_perigo" and float(m.get("t_gatilho", 0.0)) <= 0.0:
		var ap := aliado_em_perigo(float(p.get("aura_raio", 12.0)), float(p.get("perigo_valor", 35.0)))
		if ap:
			_gatilho("aliado_em_perigo", ap, {}, m)


## A condição da Marca condicional: uma ou duas, juntas por "e" ou "ou".
func _condicoes(p: Dictionary) -> bool:
	var c1 := _condicao_marca(str(p.get("quando_vale", "vida_baixa")), float(p.get("quando_valor", 35.0)))
	var segunda := str(p.get("quando_vale2", ""))
	if segunda == "":
		return c1
	var c2 := _condicao_marca(segunda, float(p.get("quando_valor2", 35.0)))
	return (c1 or c2) if str(p.get("quando_juntar", "e")) == "ou" else (c1 and c2)


func _condicao_marca(qual: String, v: float) -> bool:
	match qual:
		"vida_baixa":
			return pessoa.atributos.vida / maxf(1.0, pessoa.atributos.valor("vida_max")) * 100.0 < v
		"vida_alta":
			return pessoa.atributos.vida / maxf(1.0, pessoa.atributos.valor("vida_max")) * 100.0 >= v
		"energia_baixa":
			return pessoa.atributos.energia / maxf(1.0, pessoa.atributos.valor("energia_max")) * 100.0 < v
		"noite":
			return Relogio.claridade() < 0.3
		"dia":
			return Relogio.claridade() >= 0.3
		"em_combate":
			return pessoa.em_combate > 0.0
		"parado":
			return Vector2(pessoa.velocity.x, pessoa.velocity.z).length() < 0.3
		"aliados_perto":
			return _aliados_perto(maxf(v, 1.0)) > 0
		"sozinho":
			return _aliados_perto(maxf(v, 1.0)) == 0
		"na_agua":
			return pessoa.estado == "nadando"
		"chovendo":
			return pessoa.mundo != null and pessoa.mundo.clima != null and str(pessoa.mundo.clima.tipo) in ["chuva", "tempestade", "neve"]
	return false


func _aliados_perto(raio: float) -> int:
	var n := 0
	for nd: Node in Vizinhanca.perto(pessoa, pessoa.global_position, raio):
		var o := nd as Pessoa
		if o and o != pessoa and o.viva() and not Relacoes.hostil(pessoa, o) and not Relacoes.hostil(o, pessoa) and not o.eh_bicho():
			n += 1
	return n


## Um aliado (não a própria pessoa) perto, abaixo de `vida_pct` da vida.
func aliado_em_perigo(raio: float, vida_pct: float) -> Pessoa:
	var pior: Pessoa = null
	var menor := vida_pct
	for nd: Node in Vizinhanca.perto(pessoa, pessoa.global_position, raio):
		var o := nd as Pessoa
		if o == null or o == pessoa or not o.de_pe() or Relacoes.hostil(pessoa, o) or Relacoes.hostil(o, pessoa):
			continue
		var pct := o.atributos.vida / maxf(1.0, o.atributos.valor("vida_max")) * 100.0
		if pct < menor:
			menor = pct
			pior = o
	return pior


func _tique_aura(m: Dictionary) -> void:
	var p: Dictionary = m["p"]
	var raio := float(p.get("aura_raio", 6.0))
	var inimigos := str(p.get("aura_em", "aliados")) == "inimigos"
	var uid := str(m["uid"])
	var em: Dictionary = _aura_em.get(uid, {})
	var agora := {}
	for n: Node in pessoa.get_tree().get_nodes_in_group("pessoas"):
		var o := n as Pessoa
		if not o.viva() or o.global_position.distance_to(pessoa.global_position) > raio:
			continue
		var hostil := Relacoes.hostil(pessoa, o) or Relacoes.hostil(o, pessoa)
		if o == pessoa:
			hostil = false
		if hostil != inimigos:
			continue
		agora[o.get_instance_id()] = o
		_por_mods(m, 1.0, o, "aura_" + uid)
	for id: int in em:
		if not agora.has(id) and is_instance_valid(em[id]):
			(em[id] as Pessoa).atributos.tirar_mod("aura_" + uid)
	_aura_em[uid] = agora


# ---------------------------------------------------------------- gatilhos

## `info`: do golpe (valor, tipo_dano). `so`: só esta marca (aliado em perigo).
func _gatilho(nome: String, outro: Node3D, info := {}, so: Dictionary = {}) -> void:
	for m: Dictionary in lista.duplicate():
		if not so.is_empty() and m != so:
			continue
		var p: Dictionary = m["p"]
		var comp := str(p.get("comportamento", ""))
		if not comp in ["reativa", "acumulativa"] or str(p.get("gatilho", "")) != nome:
			continue
		# acumula só com um tipo de dano (fogo, corte, esfera…), se escolhido
		var filtro := str(p.get("tipo_dano", ""))
		if filtro != "" and nome in ["ao_receber_dano", "ao_causar_dano"] and str(info.get("tipo_dano", info.get("tipo", ""))) != filtro:
			continue
		if float(m.get("t_gatilho", 0.0)) > 0.0 or randf() * 100.0 >= float(p.get("chance", 100.0)):
			continue
		m["t_gatilho"] = float(p.get("recarga_interna", 3.0))
		# devolve parte do dano recebido, exata, em quem bateu
		var refl := float(p.get("refletir", 0.0))
		if refl > 0.0 and nome == "ao_receber_dano" and outro is Pessoa and is_instance_valid(outro) and outro != pessoa:
			var volta := float(info.get("valor", 0.0)) * refl
			if volta > 0.0:
				(outro as Pessoa).receber_dano(volta, pessoa, "reflexo")
				VFX.faiscas((outro as Pessoa).global_position + Vector3(0, 1.1, 0), Vector3.UP, Config.cor_esfera(str(m.get("esfera", ""))), 10, 0.8)
				Barramento.emitir("marca_refletiu", {"alvo": str((outro as Pessoa).ficha.get("id", "")), "origem": str(pessoa.ficha.get("id", "")), "valor": volta})
		if comp == "acumulativa":
			m["cargas"] = mini(int(m["cargas"]) + 1, int(p.get("cargas_max", 5)))
			m["t_perde"] = float(p.get("perde_carga", 6.0))
			_por_mods(m, float(m["cargas"]))
		# vai até quem disparou (o aliado em perigo, quem bateu): aparece do lado
		if bool(p.get("ir_ate", false)) and outro and is_instance_valid(outro) and outro != pessoa:
			var lado := (pessoa.global_position - outro.global_position)
			lado.y = 0
			var destino := outro.global_position + (lado.normalized() if lado.length() > 0.1 else Vector3.RIGHT) * 1.3
			VFX.faiscas(pessoa.global_position + Vector3(0, 1.0, 0), Vector3.UP, Config.cor_esfera(str(m.get("esfera", ""))), 14, 1.0)
			pessoa.global_position = destino
			VFX.faiscas(destino + Vector3(0, 1.0, 0), Vector3.UP, Config.cor_esfera(str(m.get("esfera", ""))), 14, 1.0)
		var id_magia := str(p.get("magia_gatilho", ""))
		if id_magia != "" and not Registro.obter("magias", id_magia).is_empty():
			var mira := outro.global_position + Vector3(0, 1.0, 0) if outro and is_instance_valid(outro) else pessoa.global_position + pessoa.frente() * 5.0
			InstanciaMagia.lancar(pessoa, Registro.obter("magias", id_magia), mira, outro if outro and is_instance_valid(outro) else null)
		Barramento.emitir("marca_disparou", {"alvo": str(pessoa.ficha.get("id", "")), "marca": m["magia"], "gatilho": nome})


## Dano (golpe, magia, estado): quem recebeu e quem causou disparam as marcas.
## O reflexo não dispara reflexo de volta.
func _ao_dano(d: Dictionary) -> void:
	var eu := str(pessoa.ficha.get("id", ""))
	if str(d.get("tipo", "")) == "reflexo":
		return
	if str(d.get("alvo", "")) == eu and float(d.get("valor", 0.0)) > 0.0:
		_gatilho("ao_receber_dano", MarcasPessoa.achar_pessoa(str(d.get("origem", ""))), d)
	elif str(d.get("origem", "")) == eu and str(d.get("alvo", "")) != eu:
		_gatilho("ao_causar_dano", MarcasPessoa.achar_pessoa(str(d.get("alvo", ""))), d)


## Cura: quem foi curado ("ao_ser_curado") e quem curou ("ao_curar").
func _ao_cura(d: Dictionary) -> void:
	var eu := str(pessoa.ficha.get("id", ""))
	if str(d.get("alvo", "")) == eu:
		_gatilho("ao_ser_curado", MarcasPessoa.achar_pessoa(str(d.get("origem", ""))), d)
	if str(d.get("origem", "")) == eu and str(d.get("alvo", "")) != eu:
		_gatilho("ao_curar", MarcasPessoa.achar_pessoa(str(d.get("alvo", ""))), d)


func _ao_esquivar(d: Dictionary) -> void:
	if str(d.get("alvo", "")) == str(pessoa.ficha.get("id", "")):
		_gatilho("ao_esquivar", null)


func _ao_derrota(d: Dictionary) -> void:
	if str(d.get("origem", "")) == str(pessoa.ficha.get("id", "")):
		_gatilho("ao_derrotar", MarcasPessoa.achar_pessoa(str(d.get("alvo", ""))))


## Quem criou morreu: as marcas dele somem (regra do criador).
func _ao_morte(d: Dictionary) -> void:
	var morto := str(d.get("alvo", ""))
	for m: Dictionary in lista.duplicate():
		if str(m["criador"]) == morto and morto != str(pessoa.ficha.get("id", "")):
			remover(str(m["uid"]), "criador_morreu")


## Pessoa.morrer pergunta antes: a Fênix renasce uma vez.
func impedir_morte() -> bool:
	var m := especial("renascer")
	if m.is_empty() or bool(m.get("renasceu", false)):
		return false
	m["renasceu"] = true
	_gatilho("ao_morrer", null)
	var cor := Config.cor_esfera(str(m.get("esfera", "")))
	VisualMagia.explosao(pessoa.global_position + Vector3(0, 1.0, 0), 4.0, "fogo", cor, cor.lerp(Color.WHITE, 0.4), 1.2, true)
	Barramento.emitir("renasceu", {"alvo": str(pessoa.ficha.get("id", "")), "marca": m["magia"]})
	return true


## Quando a pessoa morre de verdade, as marcas que ela criou em outros somem (pelo evento) e as dela também.
func limpar_tudo() -> void:
	for m: Dictionary in lista.duplicate():
		remover(str(m["uid"]), "portador_morreu")


static func achar_pessoa(id: String) -> Pessoa:
	if id == "":
		return null
	var t := Engine.get_main_loop() as SceneTree
	for n: Node in t.get_nodes_in_group("pessoas"):
		if str((n as Pessoa).ficha.get("id", "")) == id:
			return n as Pessoa
	return null


## Todas as marcas criadas por alguém (para cancelar de qualquer distância).
static func criadas_por(id: String) -> Array:
	var r: Array = []
	var t := Engine.get_main_loop() as SceneTree
	for n: Node in t.get_nodes_in_group("pessoas"):
		var o := n as Pessoa
		if o.marcas == null:
			continue
		for m: Dictionary in o.marcas.lista:
			if str(m["criador"]) == id:
				r.append({"portador": o, "marca": m})
	for l: Node in t.get_nodes_in_group("marcas_lugar"):
		var ml := l as MarcaLugar
		if str(ml.dados.get("criador", "")) == id:
			r.append({"lugar": ml, "marca": ml.dados})
	return r
