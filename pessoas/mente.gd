class_name Mente
extends Node
## A vida de um NPC fora da luta. A cada 1,5 a 3 segundos (não a cada quadro)
## pontua as ações possíveis pelas necessidades, a personalidade, a profissão,
## a hora, o perigo e as relações, e escolhe uma. A ação atual ganha um bônus
## (não fica trocando à toa). Cada ação tem destino, duração, resultado e
## pode ser interrompida; se falha (não chega lá), cai para "ocioso".
## Na luta quem manda é o ControleIA (o mesmo do modo arena).

const HISTERESE := 15.0
const RAIO_PERIGO := 22.0
const ANIM := {"dormir": "deitado_levantar", "comer": "comer", "trabalhar": "consertar", "treinar": "soco", "meditar": "meditar",
	"conversar": "conversar", "descansar": "sentar", "rezar": "sim", "beber": "interagir", "armazenar": "pegar"}

var pessoa: Pessoa
var acao := "ocioso"
var motivo := ""
var pontuacoes := {}
var destino := {}            # {pos, olhar, c, i}
var lider: Pessoa            # companheiro: quem ele segue
var perigo: Pessoa
var par: Pessoa              # com quem conversa
var falha := ""              # por que a última ação falhou (para o diagnóstico)

var _rota: Array = []
var _t_decidir := 0.0
var _t_acao := 0.0
var _dur := 0.0
var _chegou := false
var _reserva := {}
var _t_preso := 0.0
var _pos_antes := Vector3.ZERO
var _desvio := 0.0
var _lado := 1.0
var _tentativas := 0
var _min_antes := -1.0
var _lutar_cache := {}
var _t_anim := 0.0
var _deitado := false
var _rng := RandomNumberGenerator.new()


func _init(p: Pessoa) -> void:
	pessoa = p
	name = "Mente"
	_rng.seed = hash(str(p.ficha.get("id", ""))) ^ Time.get_ticks_usec()
	_t_decidir = _rng.randf_range(0.2, 1.5)


func traco(t: String, padrao := 0.5) -> float:
	return float((pessoa.ficha.get("personalidade", {}) as Dictionary).get(t, padrao))


func necessidade(n: String) -> float:
	if n in ["fome", "sede"]:
		return float(pessoa.ficha.get(n, 100.0))
	return float((pessoa.ficha.get("necessidades", {}) as Dictionary).get(n, 100.0))


func _mudar_necessidade(n: String, quanto: float) -> void:
	if n in ["fome", "sede"]:
		pessoa.ficha[n] = clampf(float(pessoa.ficha.get(n, 100.0)) + quanto, 0.0, 100.0)
		return
	if not pessoa.ficha.has("necessidades"):
		pessoa.ficha["necessidades"] = {}
	pessoa.ficha["necessidades"][n] = clampf(necessidade(n) + quanto, 0.0, 100.0)


func profissao() -> Dictionary:
	var id := str(pessoa.ficha.get("profissao", "sem_oficio"))
	return Registro.obter("profissoes", id) if Registro.existe("profissoes", id) else {}


## Pontos de combate: a soma dos atributos de luta (para comparar forças).
static func pontos_combate(p: Pessoa) -> float:
	return p.atributos.pontos_combate()


## A pessoa topa lutar contra `o` ou foge? (decisão guardada uns segundos)
func vai_lutar(o: Pessoa) -> bool:
	var id := o.get_instance_id()
	if _lutar_cache.has(id) and Time.get_ticks_msec() < int(_lutar_cache[id][1]):
		return bool(_lutar_cache[id][0])
	var meu := pontos_combate(pessoa)
	var dele := pontos_combate(o)
	var rel := dele / maxf(meu, 1.0)
	var lutador := bool(profissao().get("luta", false))
	var vontade := traco("coragem") * 0.6 + traco("agressividade") * 0.3 + traco("orgulho") * 0.2 - traco("prudencia") * 0.35 * rel
	if lutador:
		vontade += 0.45
	if Idade.anos(pessoa.ficha) < 13.0:
		vontade -= 0.6
	if rel > 3.0:
		vontade -= 0.5
	if lider != null:
		vontade += 0.3
	var sim := vontade > 0.35
	_lutar_cache[id] = [sim, Time.get_ticks_msec() + 20000]
	return sim


var _lod_acc := 0.0
var _lod_k := 0


func _process(delta: float) -> void:
	var _perfil_t := Perfil.t0()
	_process_medido(delta)
	Perfil.soma("mentes", _perfil_t)


func _process_medido(delta: float) -> void:
	if pessoa == null or not pessoa.viva():
		return
	if pessoa.detalhe > 0:
		_lod_acc += delta
		_lod_k += 1
		if _lod_k % (pessoa.detalhe * 2) != 0:
			return
		delta = _lod_acc
		_lod_acc = 0.0
	_necessidades()
	if pessoa.estado in ["caido", "rendido"]:
		return
	var ia := pessoa.get_node_or_null("ControleIA") as ControleIA
	var lutando := ia != null and ((ia.alvo != null and is_instance_valid(ia.alvo)) or (ia.torre_alvo != null and is_instance_valid(ia.torre_alvo)))
	if lutando:
		_sair_da_pose()
		_t_decidir -= delta
		if _t_decidir <= 0.0:
			_t_decidir = 3.0
			_sincronizar_na_luta()
		return
	_t_decidir -= delta
	if _t_decidir <= 0.0:
		_t_decidir = _rng.randf_range(1.5, 3.0)
		_decidir()
	_executar(delta)


## As necessidades caem com o tempo do mundo (a fome é da Pessoa).
func _necessidades() -> void:
	if _min_antes < 0.0:
		_min_antes = Relogio.minutos
		return
	var dm := clampf(Relogio.minutos - _min_antes, 0.0, 600.0)
	_min_antes = Relogio.minutos
	if dm <= 0.0:
		return
	for n: Dictionary in Registro.todos("necessidades"):
		var id := str(n["id"])
		if id in ["fome", "sede"]:
			continue
		var horas := float(n.get("horas_para_esvaziar", 24.0))
		var taxa := 100.0 / maxf(horas * 60.0, 1.0)
		if id == "sono" and acao == "dormir" and _chegou:
			_mudar_necessidade("sono", dm * 100.0 / (7.0 * 60.0))
		elif id == "social" and acao == "conversar" and _chegou:
			_mudar_necessidade("social", dm * 100.0 / 60.0)
		elif id == "lazer" and acao in ["passear", "brincar", "descansar", "conversar"] and _chegou:
			_mudar_necessidade("lazer", dm * 100.0 / 90.0)
		else:
			_mudar_necessidade(id, -dm * taxa)


# ---------------------------------------------------------------- decidir

func _pontuar() -> Dictionary:
	var h := Relogio.hora()
	var noite: bool = h >= 21.5 or h < 5.5
	var anos := Idade.anos(pessoa.ficha)
	var crianca := anos < 13.0
	var idoso := anos >= 60.0
	var prof := profissao()
	var rot: Dictionary = pessoa.ficha.get("rotina", {})
	var hor: Array = rot.get("trabalho", prof.get("horario", [0, 0]))
	if rot.has("dormir"):
		noite = h >= float(rot["dormir"]) or h < float(rot.get("acordar", 5.5))
	var s := {"ocioso": 8.0}
	s["dormir"] = (100.0 - necessidade("sono")) * 0.9 + (45.0 if noite else -25.0)
	s["comer"] = (100.0 - minf(necessidade("fome"), necessidade("sede") + 10.0)) * 1.0 - 25.0 + (25.0 if necessidade("fome") < 25.0 else 0.0) + (15.0 if h in [7, 12, 19] or absf(h - 12.5) < 0.6 or absf(h - 19.0) < 0.6 else 0.0)
	var no_turno := float(hor[0]) != float(hor[1]) and h >= float(hor[0]) and h < float(hor[1])
	var acao_prof := str(prof.get("acao", ""))
	if no_turno and acao_prof != "" and not crianca:
		s[acao_prof] = 50.0 + traco("ambicao") * 15.0 + traco("lealdade") * 8.0 - (100.0 - necessidade("sono")) * 0.15
	if not s.has("treinar") and not crianca and not noite:
		s["treinar"] = 10.0 + traco("ambicao") * 22.0 + traco("agressividade") * 8.0 - (5.0 if no_turno else 0.0)
	if not crianca and not noite and anos >= 15.0:
		s["meditar"] = traco("curiosidade") * 30.0 + traco("ambicao") * 8.0 - 8.0
	s["conversar"] = (100.0 - necessidade("social")) * 0.55 + traco("sociabilidade") * 22.0 - (20.0 if noite else 0.0)
	s["passear"] = (100.0 - necessidade("lazer")) * 0.45 + traco("curiosidade") * 10.0 - (25.0 if noite else 0.0)
	if crianca and not noite:
		s["brincar"] = 40.0 + (100.0 - necessidade("lazer")) * 0.3
	if idoso and not noite:
		s["descansar"] = 30.0 + (100.0 - necessidade("lazer")) * 0.2
	if h >= 20.0 or h < 6.0:
		s["voltar_casa"] = 30.0 + traco("prudencia") * 10.0
	if perigo != null and is_instance_valid(perigo) and perigo.viva():
		s["fugir"] = 120.0
	# coisa no chão perto: bandido pega sempre; ganancioso e quem precisa também;
	# o honesto não pega o que é de outro
	_bolsa_alvo = null
	if not crianca:
		var mais := 0.0
		for nb: Node in pessoa.get_tree().get_nodes_in_group("itens_no_chao"):
			var b := nb as ItemNoChao
			if b == null or b.is_queued_for_deletion() or b.global_position.distance_to(pessoa.global_position) > 15.0:
				continue
			var meu := b.dono == _id()
			var de_outro := b.de_outro(pessoa)
			if de_outro and traco("honestidade") > 0.7 and not bool(pessoa.ficha.get("fora_da_lei", false)):
				continue
			var valor := float(b.conteudo.get("ouro", 0))
			for e: Dictionary in b.conteudo.get("itens", []):
				valor += float(Inventario.item(str(e["id"])).get("valor", 0)) * int(e.get("qtd", 1))
			var nota := 10.0 + traco("ganancia") * 45.0 - (traco("honestidade") * 35.0 if de_outro else 0.0) + minf(valor / 8.0, 25.0)
			if Inventario.ouro(pessoa.ficha) < 20:
				nota += 20.0
			if bool(pessoa.ficha.get("fora_da_lei", false)):
				nota += 45.0
			if meu:
				nota += 60.0
			if nota > mais:
				mais = nota
				_bolsa_alvo = b
		if _bolsa_alvo:
			s["pegar_item"] = mais
	# ordens da facção
	var fa := Faccoes.de(pessoa.ficha)
	if not fa.is_empty() and str(fa.get("lider", "")) != _id():
		match str(fa.get("ordem", "livre")):
			"seguir":
				var l := MarcasPessoa.achar_pessoa(str(fa["lider"]))
				if l == null and str(fa["lider"]).begins_with("jogador"):
					for n2: Node in pessoa.get_tree().get_nodes_in_group("pessoas"):
						if (n2 as Pessoa).eh_jogador:
							l = n2
				if l:
					lider = l
			"treinar":
				s["treinar"] = 70.0
			"patrulhar":
				s["patrulhar"] = 70.0
			"voltar":
				s["voltar_casa"] = 75.0
			"defender":
				s["defender"] = 80.0
	if lider != null and is_instance_valid(lider) and lider.viva():
		s["seguir"] = 95.0
	# viagem (caravana, soldado voltando da batalha): segue até chegar
	if pessoa.ficha.has("viagem") and not (lider != null and is_instance_valid(lider)):
		s["viajar"] = 92.0
	if s.has(acao):
		s[acao] = float(s[acao]) + HISTERESE
	return s


func _decidir() -> void:
	_olhar_perigo()
	pontuacoes = _pontuar()
	var melhor := "ocioso"
	var mv := -INF
	for k: String in pontuacoes:
		if float(pontuacoes[k]) > mv:
			mv = float(pontuacoes[k])
			melhor = k
	# ação que acabou ou falhou não continua só pelo bônus
	if melhor == acao and (_t_acao > _dur and _dur > 0.0 and _chegou) and acao not in ["dormir", "seguir", "fugir", "patrulhar", "trabalhar"]:
		pontuacoes[acao] = float(pontuacoes[acao]) - HISTERESE * 3.0
		melhor = "ocioso"
		mv = -INF
		for k2: String in pontuacoes:
			if float(pontuacoes[k2]) > mv:
				mv = float(pontuacoes[k2])
				melhor = k2
	if melhor != acao:
		comecar(melhor, "%s (%.0f)" % [_explicar(melhor), mv])


func _explicar(a: String) -> String:
	match a:
		"dormir": return "sono %.0f, %s" % [necessidade("sono"), Relogio.texto_hora()]
		"comer": return "fome %.0f" % necessidade("fome")
		"trabalhar", "patrulhar": return "turno de %s" % str(profissao().get("nome", ""))
		"treinar": return "ambição %.2f" % traco("ambicao")
		"meditar": return "curiosidade %.2f" % traco("curiosidade")
		"conversar": return "companhia %.0f, sociabilidade %.2f" % [necessidade("social"), traco("sociabilidade")]
		"passear": return "lazer %.0f" % necessidade("lazer")
		"fugir": return "perigo: %s" % (perigo.ficha.get("nome", "?") if perigo else "?")
		"pegar_item": return "coisa no chão"
		"seguir": return "segue %s" % (lider.ficha.get("nome", "?") if lider else "?")
		"voltar_casa": return "fim do dia"
	return "nada melhor para fazer"


func _olhar_perigo() -> void:
	perigo = null
	var melhor := RAIO_PERIGO * 1.6
	for n: Node in Vizinhanca.perto(pessoa, pessoa.global_position, RAIO_PERIGO * 1.6):
		var o := n as Pessoa
		if o == pessoa or not o.viva() or o.estado == "caido":
			continue
		var d := o.global_position.distance_to(pessoa.global_position)
		if d > RAIO_PERIGO * Equipamento.fator_notado(o):
			continue
		if d < melhor and Relacoes.hostil(pessoa, o) and not vai_lutar(o):
			melhor = d
			perigo = o


var _bolsa_alvo: ItemNoChao


func comecar(a: String, por: String) -> void:
	_liberar()
	_sair_da_pose()
	if par and is_instance_valid(par) and par.has_node("Mente") and (par.get_node("Mente") as Mente).par == pessoa:
		(par.get_node("Mente") as Mente).par = null
	par = null
	acao = a
	motivo = por
	falha = ""
	_t_acao = 0.0
	_chegou = false
	_tentativas = 0
	_dur = 0.0
	destino = _escolher_destino(a)
	_rota = _planejar(destino.get("pos", pessoa.global_position)) if destino.has("pos") else []
	Barramento.emitir("npc_decidiu", {"alvo": str(pessoa.ficha.get("id", "")), "acao": a, "motivo": por})


# ---------------------------------------------------------------- destinos

func _casa() -> Dictionary:
	return pessoa.ficha.get("casa", {})


func _cons(id: String) -> Construcao:
	return pessoa.mundo.construcao(id) if pessoa.mundo and id != "" else null


## Um ponto livre de uma função (bancada, cama…) perto, com reserva.
func _ponto_funcao(funcoes: Array, raio := 90.0, preferido := {}) -> Dictionary:
	if not preferido.is_empty():
		var c0 := _cons(str(preferido.get("c", "")))
		if c0 and c0.peca(int(preferido.get("i", -1))) != null:
			var pu := c0.ponto_uso(int(preferido["i"]))
			if Construcao.reservar(str(preferido["c"]), int(preferido["i"]), _id(), 99):
				_reserva = {"c": str(preferido["c"]), "i": int(preferido["i"])}
			pu["c"] = str(preferido["c"])
			pu["i"] = int(preferido["i"])
			return pu
	var melhor := {}
	var md := raio
	for n: Node in pessoa.get_tree().get_nodes_in_group("construcoes"):
		var c := n as Construcao
		if c.global_position.distance_to(pessoa.global_position) > raio + 40.0:
			continue
		for f: String in funcoes:
			for pt: Dictionary in c.pontos(f):
				var d := (pt["posicao"] as Vector3).distance_to(pessoa.global_position)
				var k := "%s|%d" % [pt["construcao"], pt["peca"]]
				var cheio := (Construcao.reservas.get(k, []) as Array).size() >= int(pt.get("capacidade", 1)) and not (Construcao.reservas.get(k, []) as Array).has(_id())
				if d < md and not cheio:
					md = d
					melhor = pt
	if melhor.is_empty():
		return {}
	var cid := str(melhor["construcao"])
	var i := int(melhor["peca"])
	Construcao.reservar(cid, i, _id(), int(melhor.get("capacidade", 1)))
	_reserva = {"c": cid, "i": i}
	var pu2 := _cons(cid).ponto_uso(i)
	pu2["c"] = cid
	pu2["i"] = i
	return pu2


func _id() -> String:
	return str(pessoa.ficha.get("id", ""))


func _liberar() -> void:
	if not _reserva.is_empty():
		Construcao.liberar(str(_reserva["c"]), int(_reserva["i"]), _id())
		_reserva = {}


func _perto_de_casa(raio: float) -> Vector3:
	var base := pessoa.global_position
	var casa := _casa()
	var c := _cons(str(casa.get("c", "")))
	if c:
		base = c.global_position
	elif pessoa.ficha.has("acampamento"):
		var a: Array = pessoa.ficha["acampamento"]
		base = Vector3(float(a[0]), float(a[1]), float(a[2]))
	var ang := _rng.randf() * TAU
	var r := _rng.randf_range(raio * 0.3, raio)
	var p := base + Vector3(cos(ang) * r, 0, sin(ang) * r)
	if pessoa.mundo:
		p.y = pessoa.mundo.altura(p.x, p.z)
	return p


func _escolher_destino(a: String) -> Dictionary:
	match a:
		"dormir":
			var d := _ponto_funcao(["dormir"], 120.0, _casa())
			_dur = 99999.0
			return d if not d.is_empty() else {"pos": pessoa.global_position}
		"comer":
			_dur = 40.0
			var d2 := _ponto_funcao(["comer", "cozinhar"], 90.0)
			return d2 if not d2.is_empty() else {"pos": pessoa.global_position}
		"trabalhar":
			_dur = 240.0
			var est: Array = profissao().get("estacoes", [])
			var d3 := _ponto_funcao(est, 120.0, pessoa.ficha.get("trabalho", {}))
			if d3.is_empty():
				falha = "não achou %s por perto" % ", ".join(est)
				return {"pos": _perto_de_casa(12.0)}
			return d3
		"patrulhar":
			_dur = 25.0
			return {"pos": _ponto_patrulha()}
		"treinar":
			_dur = 60.0
			var d4 := _ponto_funcao(["treinar"], 90.0)
			return d4 if not d4.is_empty() else {"pos": _perto_de_casa(10.0)}
		"meditar":
			_dur = 90.0
			return {"pos": _perto_de_casa(8.0)}
		"conversar":
			_dur = 30.0
			par = _alguem_para_conversar()
			if par == null:
				falha = "ninguém por perto para conversar"
				return {}
			return {"pos": par.global_position, "pessoa": par}
		"pegar_item":
			_dur = 4.0
			if _bolsa_alvo and is_instance_valid(_bolsa_alvo):
				set_meta("bolsa", _bolsa_alvo)
				return {"pos": _bolsa_alvo.global_position}
			return {"pos": pessoa.global_position}
		"passear":
			_dur = 40.0
			if Relogio.hora() >= 17.0 and traco("sociabilidade") > 0.5:
				var d5 := _ponto_funcao(["comer"], 120.0)
				if not d5.is_empty():
					return d5
			return {"pos": _perto_de_casa(35.0)}
		"brincar":
			_dur = 12.0
			return {"pos": _perto_de_casa(14.0)}
		"descansar":
			_dur = 120.0
			var d6 := _ponto_funcao(["sentar"], 50.0)
			return d6 if not d6.is_empty() else {"pos": _perto_de_casa(6.0)}
		"voltar_casa":
			_dur = 60.0
			var c := _cons(str(_casa().get("c", "")))
			if c:
				var pt := c.ponto_uso(int(_casa().get("i", -1)))
				if not pt.is_empty():
					return pt
			return {"pos": _perto_de_casa(3.0)}
		"fugir":
			_dur = 6.0
			var longe := pessoa.global_position - perigo.global_position
			longe.y = 0
			return {"pos": pessoa.global_position + longe.normalized() * 25.0}
		"seguir":
			_dur = 99999.0
			return {"pos": lider.global_position}
		"viajar":
			_dur = 99999.0
			var vp: Array = (pessoa.ficha.get("viagem", {}) as Dictionary).get("para", [0, 0, 0])
			var fim := Vector3(float(vp[0]), float(vp[1]), float(vp[2]))
			var passo := fim - pessoa.global_position
			passo.y = 0
			# a viagem vai em trechos de até 50 m
			var alvo_v := fim if passo.length() < 50.0 else pessoa.global_position + passo.normalized() * 50.0
			if pessoa.mundo:
				alvo_v.y = pessoa.mundo.altura(alvo_v.x, alvo_v.z)
			return {"pos": alvo_v}
		"defender":
			_dur = 99999.0
			var fa2 := Faccoes.de(pessoa.ficha)
			var dp: Array = fa2.get("ordem_pos", [pessoa.global_position.x, pessoa.global_position.y, pessoa.global_position.z])
			var alvo_d := Vector3(float(dp[0]), float(dp[1]), float(dp[2])) + Vector3(_rng.randf_range(-3, 3), 0, _rng.randf_range(-3, 3))
			return {"pos": alvo_d}
	_dur = _rng.randf_range(4.0, 10.0)
	return {}


func _ponto_patrulha() -> Vector3:
	var pontos: Array = []
	for n: Node in pessoa.get_tree().get_nodes_in_group("construcoes"):
		var c := n as Construcao
		if c.global_position.distance_to(pessoa.global_position) > 90.0:
			continue
		for pt: Dictionary in c.portas():
			pontos.append(pt["fora"])
		for pt2: Dictionary in c.pontos("sino"):
			pontos.append(pt2["posicao"])
	if pontos.is_empty():
		return _perto_de_casa(30.0)
	return pontos[_rng.randi() % pontos.size()]


func _alguem_para_conversar() -> Pessoa:
	var melhor: Pessoa = null
	var md := 22.0
	for n: Node in Vizinhanca.perto(pessoa, pessoa.global_position, 22.0):
		var o := n as Pessoa
		if o == pessoa or not o.de_pe() or o.eh_jogador or Relacoes.hostil(pessoa, o):
			continue
		var m := o.get_node_or_null("Mente") as Mente
		if m == null or m.acao in ["dormir", "fugir", "trabalhar", "patrulhar"] or (m.par != null and m.par != pessoa):
			continue
		var d := o.global_position.distance_to(pessoa.global_position)
		if d < md:
			md = d
			melhor = o
	if melhor:
		var m2 := melhor.get_node("Mente") as Mente
		if not m2.convite(pessoa):
			return null
	return melhor


## Outra pessoa chamou para conversar: aceita se não está fazendo algo mais importante.
func convite(de: Pessoa) -> bool:
	if acao in ["dormir", "fugir", "trabalhar", "patrulhar", "seguir"] or (par != null and par != de):
		return false
	_liberar()
	_sair_da_pose()
	acao = "conversar"
	motivo = "chamado por %s" % de.ficha.get("nome", "?")
	falha = ""
	par = de
	destino = {"pos": de.global_position, "pessoa": de}
	_rota = [{"pos": de.global_position}]
	_dur = 30.0
	_t_acao = 0.0
	_chegou = false
	_tentativas = 0
	return true


# ---------------------------------------------------------------- caminho

func _construcao_em(p: Vector3) -> Construcao:
	for n: Node in pessoa.get_tree().get_nodes_in_group("construcoes"):
		var c := n as Construcao
		if c.global_position.distance_to(p) < 40.0 and c.dentro(p):
			return c
	return null


## Rota com as portas: sair pela porta de onde está e entrar pela porta de onde vai.
func _planejar(dest: Vector3) -> Array:
	var rota: Array = []
	var aqui := _construcao_em(pessoa.global_position)
	var la := _construcao_em(dest)
	if aqui != null and aqui == la:
		# dentro da mesma casa: entre os móveis e pela escada
		for q: Vector3 in aqui.caminho(pessoa.global_position, dest):
			rota.append({"pos": q})
		if rota.is_empty():
			rota.append({"pos": dest})
		return rota
	if aqui:
		var p := _porta_perto(aqui, pessoa.global_position)
		if not p.is_empty():
			var ate_porta := aqui.caminho(pessoa.global_position, p["dentro"])
			for q2: Vector3 in ate_porta.slice(0, maxi(0, ate_porta.size() - 1)):
				rota.append({"pos": q2})
			rota.append({"pos": p["dentro"], "porta": [aqui, int(p["peca"])]})
			rota.append({"pos": p["fora"]})
	var saida: Vector3 = (rota[rota.size() - 1]["pos"] as Vector3) if not rota.is_empty() else pessoa.global_position
	if la:
		var p2 := _porta_perto(la, dest)
		if not p2.is_empty():
			# por fora: desvia das casas e das paredes no caminho
			for q4: Vector3 in Navegacao.caminho(pessoa.mundo, saida, p2["fora"]) if pessoa.mundo else []:
				rota.append({"pos": q4})
			rota.append({"pos": p2["fora"], "porta": [la, int(p2["peca"])]})
			rota.append({"pos": p2["dentro"]})
			var dentro := la.caminho(p2["dentro"], dest)
			for q3: Vector3 in dentro.slice(1):
				rota.append({"pos": q3})
			if not dentro.is_empty():
				return rota
	for q5: Vector3 in Navegacao.caminho(pessoa.mundo, saida, dest) if pessoa.mundo else []:
		rota.append({"pos": q5})
	rota.append({"pos": dest})
	return rota


func _porta_perto(c: Construcao, p: Vector3) -> Dictionary:
	var melhor := {}
	var md := INF
	for pt: Dictionary in c.portas():
		var d := (pt["fora"] as Vector3).distance_to(p)
		if d < md:
			md = d
			melhor = pt
	return melhor


# ---------------------------------------------------------------- executar

func _executar(delta: float) -> void:
	_t_acao += delta
	if acao == "seguir" and lider:
		_seguir(delta)
		return
	if acao == "conversar" and par and is_instance_valid(par):
		destino["pos"] = par.global_position
		if not _rota.is_empty():
			_rota[_rota.size() - 1]["pos"] = par.global_position
	if not _chegou:
		if _rota.is_empty():
			_chegou = true
			_ao_chegar()
		else:
			_andar(delta)
		return
	_fazer(delta)


func _andar(delta: float) -> void:
	var wp: Dictionary = _rota[0]
	var alvo: Vector3 = wp["pos"]
	pessoa.alvo_altura = alvo.y
	var dif := alvo - pessoa.global_position
	dif.y = 0
	var perto := 0.6 if _rota.size() > 1 else (1.4 if acao == "conversar" else 0.55)
	# porta no caminho: abre quando chega perto
	if wp.has("porta"):
		var c: Construcao = wp["porta"][0]
		var i: int = wp["porta"][1]
		if is_instance_valid(c) and c.peca(i) and not c.peca(i).aberta and dif.length() < 2.2:
			c.interagir(i, pessoa)
	if dif.length() < perto and absf(alvo.y - pessoa.global_position.y) < 1.4:
		_rota.pop_front()
		_t_preso = 0.0
		if _rota.is_empty():
			pessoa.querer_dir = Vector3.ZERO
		return
	var dir := dif.normalized()
	# preso: desvia de lado por um tempo
	_t_preso += delta
	if _t_preso > 1.6:
		if pessoa.global_position.distance_to(_pos_antes) < 0.4:
			_desvio = 1.1
			_lado = -_lado
			_tentativas += 1
			if _tentativas > 6:
				falha = "preso no caminho"
				_rota.clear()
				_chegou = true
				acao = "ocioso"
				_dur = 3.0
				pessoa.querer_dir = Vector3.ZERO
				return
		_pos_antes = pessoa.global_position
		_t_preso = 0.0
	if _desvio > 0.0:
		_desvio -= delta
		dir = (dir + Vector3(-dir.z, 0, dir.x) * _lado * 1.4).normalized()
	pessoa.querer_dir = dir
	pessoa.querer_olhar = Vector3.ZERO
	pessoa.mirando = false
	var correr := acao in ["fugir", "brincar"] or (acao == "seguir" and dif.length() > 8.0) or dif.length() > 45.0
	pessoa.querer_correr = correr
	pessoa.querer_andar = not correr and acao in ["passear", "descansar", "voltar_casa", "patrulhar"] and Idade.anos(pessoa.ficha) >= 13.0


func _ao_chegar() -> void:
	pessoa.querer_dir = Vector3.ZERO
	pessoa.querer_correr = false
	pessoa.querer_andar = false
	var olhar: Vector3 = destino.get("olhar", Vector3.ZERO)
	if acao == "conversar" and par and is_instance_valid(par):
		olhar = par.global_position - pessoa.global_position
		olhar.y = 0
		var mp := par.get_node_or_null("Mente") as Mente
		if mp and mp.par == pessoa:
			Barramento.emitir("conversa", {"a": _id(), "b": str(par.ficha.get("id", "")), "posicao": pessoa.global_position})
			# numa conversa as notícias passam adiante (como boato)
			Memoria.contar(par.ficha, pessoa.ficha, _rng)
	if olhar.length() > 0.1:
		pessoa.querer_olhar = olhar.normalized()
	if acao == "viajar":
		var vg: Dictionary = pessoa.ficha.get("viagem", {})
		var vp2: Array = vg.get("para", [0, 0, 0])
		var fim2 := Vector3(float(vp2[0]), pessoa.global_position.y, float(vp2[2]))
		if fim2.distance_to(pessoa.global_position) < 8.0:
			pessoa.ficha.erase("viagem")
			Barramento.emitir("chegou_viagem", {"alvo": _id(), "posicao": pessoa.global_position, "caravana": str(vg.get("caravana", ""))})
		_dur = 0.0
	match acao:
		"dormir":
			_deitar()
		"comer":
			_mudar_necessidade("fome", 70.0)
			_mudar_necessidade("sede", 80.0)
		"meditar":
			pessoa.comecar_meditacao()
		"descansar":
			pessoa.corpo.tocar("sentar", 0.4)
		"pegar_item":
			var b: Variant = get_meta("bolsa", null)
			if is_instance_valid(b) and b is ItemNoChao and (b as ItemNoChao).global_position.distance_to(pessoa.global_position) < 2.5:
				pessoa.corpo.tocar("pegar", 0.15)
				(b as ItemNoChao).pegar(pessoa)
				Barramento.emitir("npc_pegou", {"alvo": _id(), "posicao": pessoa.global_position})
			if has_meta("bolsa"):
				remove_meta("bolsa")
	_t_acao = 0.0


func _fazer(delta: float) -> void:
	pessoa.querer_dir = Vector3.ZERO
	_t_anim -= delta
	if _t_anim <= 0.0:
		_t_anim = 2.5
		match acao:
			"trabalhar":
				var f := ""
				var c := _cons(str(destino.get("c", "")))
				if c and c.peca(int(destino.get("i", -1))):
					f = c.peca(int(destino["i"])).funcao()
				pessoa.corpo.tocar({"rezar": "sim", "beber": "interagir", "armazenar": "pegar", "cozinhar": "interagir", "comer": "interagir"}.get(f, "consertar"), 0.3)
				Evolucao.ganhar_xp(pessoa, 0.4, "trabalho")
			"treinar":
				if pessoa.pode_agir() and not pessoa.luta.atacando():
					pessoa.luta.pedir("soco" if _rng.randf() < 0.7 else "chute")
				Evolucao.treinar(pessoa, "forca", 0.15)
				Evolucao.treinar(pessoa, "agilidade", 0.1)
			"comer":
				pessoa.corpo.tocar("comer", 0.3)
			"conversar":
				pessoa.corpo.tocar("conversar" if _rng.randf() < 0.7 else ("sim" if _rng.randf() < 0.5 else "nao"), 0.3)
				if par and is_instance_valid(par):
					Relacoes.mudar_afinidade(pessoa, par, 0.4)
					if not par.eh_jogador and _rng.randf() < 0.45:
						_falar_alto(["social", "rotina", "oficio", "memoria"])
			"descansar":
				pessoa.corpo.tocar("sentar", 0.3)
			"meditar":
				if pessoa.estado == "meditando" and _rng.randf() < 0.15:
					_tentar_meditar()
			"brincar":
				_chegou = false
				_rota = [{"pos": _perto_de_casa(14.0)}]
			"patrulhar":
				_chegou = false
				_rota = _planejar(_ponto_patrulha())
				pessoa.corpo.tocar("bracos_cruzados", 0.3)
	if _t_acao > _dur and acao in ["comer", "conversar", "meditar", "passear", "treinar", "brincar", "descansar", "ocioso", "fugir", "voltar_casa"]:
		_t_decidir = 0.0


## NPCs sincronizam sozinhos na luta, com um aliado da mesma esfera e afinidade.
func _sincronizar_na_luta() -> void:
	if Sincronia.de(pessoa) or _rng.randf() > 0.35:
		return
	for n: Node in Vizinhanca.perto(pessoa, pessoa.global_position, 30.0):
		var o := n as Pessoa
		if o == pessoa or o.eh_jogador or o.eh_bicho() or o.em_combate <= 0.0:
			continue
		if Sincronia.pode(pessoa, o) == "" and not Relacoes.hostil(pessoa, o):
			Sincronia.iniciar(pessoa, o)
			return


var _balao: Label3D


## Fala no ar (as pessoas conversando na rua): só aparece perto do jogador.
func _falar_alto(contextos: Array) -> void:
	var cam := pessoa.get_viewport().get_camera_3d()
	if cam == null or cam.global_position.distance_to(pessoa.global_position) > 22.0:
		return
	var f := Falas.escolher(pessoa.ficha, contextos, {"com": str(par.ficha.get("id", "")) if par else ""}, _rng)
	if f.is_empty():
		return
	if _balao == null or not is_instance_valid(_balao):
		_balao = Label3D.new()
		_balao.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		_balao.font_size = 26
		_balao.pixel_size = 0.005
		_balao.outline_size = 8
		_balao.width = 420.0
		_balao.autowrap_mode = TextServer.AUTOWRAP_WORD
		_balao.modulate = Color(1.0, 0.95, 0.82)
		_balao.position = Vector3(0, 2.15 * pessoa.escala(), 0)
		pessoa.add_child(_balao)
	_balao.text = str(f["texto"])
	_balao.visible = true
	var t := pessoa.get_tree().create_timer(4.5, false)
	t.timeout.connect(func() -> void:
		if is_instance_valid(_balao):
			_balao.visible = false)


func _tentar_meditar() -> void:
	var poss := Meditacao.possiveis(pessoa)
	if poss.is_empty():
		return
	# o NPC tenta uma ordem de peças; quanto mais curioso, mais perto chega
	var d: Dictionary = poss[_rng.randi() % poss.size()]
	var senha := Magias.senha(Magias.normalizar(d))
	var seq := senha.duplicate()
	if _rng.randf() > 0.04 + traco("curiosidade") * 0.06 + pessoa.atributos.valor("percepcao") / 400.0:
		seq.shuffle()
		if seq == senha and seq.size() > 1:
			seq.reverse()
	var antes := Relogio.pausado
	Relogio.pausado = true    # o NPC não adianta o relógio do mundo
	Meditacao.tentar(pessoa, seq)
	Relogio.pausado = antes


func _seguir(_delta: float) -> void:
	var d := lider.global_position - pessoa.global_position
	d.y = 0
	var lado := lider.global_transform.basis.x * (1.6 * (1.0 if int(pessoa.get_instance_id()) % 2 == 0 else -1.0)) + lider.global_transform.basis.z * 1.8
	var ponto := lider.global_position + lado
	var dp := ponto - pessoa.global_position
	dp.y = 0
	if dp.length() > 1.2:
		pessoa.querer_dir = dp.normalized()
		pessoa.querer_correr = dp.length() > 5.0 or lider.velocity.length() > 5.0
		pessoa.querer_andar = dp.length() < 3.0 and lider.velocity.length() < 2.5
	else:
		pessoa.querer_dir = Vector3.ZERO
		pessoa.querer_olhar = -lider.global_transform.basis.z


func _deitar() -> void:
	var cama: Variant = destino.get("cama")
	if not cama is Transform3D or pessoa.corpo == null:
		pessoa.corpo.tocar("sentar", 0.4)
		return
	var t: Transform3D = cama
	_deitado = true
	# o corpo deita em cima da cama; a cápsula fica do lado
	var local := pessoa.global_transform.affine_inverse() * (t.origin + Vector3(0, 0.55, 0))
	pessoa.corpo.position = local
	pessoa.set_meta("corpo_fixo", true)
	pessoa.corpo.tocar("deitado_levantar", 0.2, 0.0, true)


func _sair_da_pose() -> void:
	if _deitado and pessoa.corpo:
		pessoa.remove_meta("corpo_fixo")
		pessoa.corpo.position = Vector3.ZERO
		pessoa.corpo.anim.speed_scale = 1.0
		_deitado = false
	if pessoa.estado == "meditando":
		pessoa.parar_meditacao()


func estado_salvo() -> Dictionary:
	return {"acao": acao, "motivo": motivo}


## Para o diagnóstico (editor e tecla de inspeção).
func diagnostico() -> String:
	var linhas := ["%s — %s" % [acao, motivo]]
	if falha != "":
		linhas.append("falhou: " + falha)
	var ord := pontuacoes.keys()
	ord.sort_custom(func(a: String, b: String) -> bool: return float(pontuacoes[a]) > float(pontuacoes[b]))
	var p: Array = []
	for k: String in ord.slice(0, 5):
		p.append("%s %.0f" % [k, float(pontuacoes[k])])
	linhas.append(", ".join(p))
	linhas.append("fome %.0f · sono %.0f · companhia %.0f · lazer %.0f" % [necessidade("fome"), necessidade("sono"), necessidade("social"), necessidade("lazer")])
	return "\n".join(linhas)
