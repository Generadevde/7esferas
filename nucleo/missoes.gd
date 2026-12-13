extends Node
## Missões e objetivos do jogador: a lista, qual está sendo seguida (aparece no
## HUD) e as marcas na bússola. Enquanto não houver nenhuma, o HUD mostra a
## ambição que a pessoa escolheu ao nascer.
##
## Modelos de missão (Registro "missoes", editor de eventos → Missões):
##   titulo, descricao, objetivos [{tipo, texto, ...}] ou resolucoes [{nome,
##   objetivos, recompensa, evento}], recompensa {ouro, itens, xp, reino,
##   reputacao}, evento (consequência ao cumprir), falha {prazo_dias, evento},
##   posicao, repetivel.
## Tipos de objetivo (seguidos sozinhos pelo que acontece no jogo):
##   alcancar (ponto+raio ou região), coletar (item, total), entregar (item,
##   pessoa), derrotar (alvo: pessoa/espécie/profissão/qualquer, total),
##   conversar (pessoa), usar_magia (magia), fabricar (item), proteger
##   (pessoa, horas), sobreviver (horas), investigar (ponto: chegar e mexer em
##   algo perto), condicao (condições de evento).
## Recompensa paga uma vez só; a missão de um modelo não se repete (salvo se
## for repetível) nem duplica ao recarregar.

signal mudou

## Cada missão: {"id", "titulo", "descricao", "estado": "ativa"|"feita"|"falhou",
##  "objetivos": [{"texto", "feito", "atual", "total"}], "posicao": [x, y, z] (opcional),
##  "origem", "dia"}
var lista: Array = []
var rastreada_id := ""
## Quem é o jogador agora (o jogo põe aqui) — para mostrar a ambição.
var jogador: Node
var _seq := 0


const TIPOS_OBJETIVO := {"alcancar": "Chegar a um lugar", "coletar": "Juntar itens", "entregar": "Entregar item a alguém", "derrotar": "Derrotar",
	"conversar": "Conversar com alguém", "usar_magia": "Usar uma magia", "fabricar": "Fabricar", "proteger": "Proteger alguém",
	"sobreviver": "Sobreviver", "investigar": "Investigar um lugar", "condicao": "Cumprir condições", "reparar": "Consertar construções"}

var _t := 0.0
var ameaca := {}               # ameaça grande em andamento: {id, capitulo}
var ameaca_vencidas: Array = []


func _ready() -> void:
	Projeto.aberto.connect(_ao_abrir)
	for nome: String in ["item_ganho", "morte", "derrota", "conversa", "magia_lancada", "fabricou", "interagiu", "reparou"]:
		Barramento.ouvir(nome, _ao_evento.bind(nome))


func _ao_abrir(_info: Dictionary) -> void:
	var d: Dictionary = Projeto.estado.get("missoes", {})
	lista = (d.get("lista", []) as Array).duplicate(true)
	rastreada_id = str(d.get("rastreada", ""))
	_seq = int(d.get("seq", lista.size()))
	ameaca = (d.get("ameaca", {}) as Dictionary).duplicate(true)
	ameaca_vencidas = (d.get("ameaca_vencidas", []) as Array).duplicate()
	Projeto.coletor("missoes", estado)
	mudou.emit()


func estado() -> Dictionary:
	return {"lista": lista.duplicate(true), "rastreada": rastreada_id, "seq": _seq, "ameaca": ameaca.duplicate(true), "ameaca_vencidas": ameaca_vencidas.duplicate()}


func limpar() -> void:
	lista.clear()
	rastreada_id = ""
	_seq = 0
	ameaca = {}
	ameaca_vencidas.clear()
	mudou.emit()


## Põe uma missão nova. Devolve o id.
func adicionar(m: Dictionary) -> String:
	_seq += 1
	var nova := m.duplicate(true)
	if not nova.has("id"):
		nova["id"] = "m%d" % _seq
	nova["estado"] = str(nova.get("estado", "ativa"))
	nova["dia"] = int(nova.get("dia", Relogio.dia()))
	if not nova.has("objetivos"):
		nova["objetivos"] = []
	lista.append(nova)
	if rastreada_id == "" or achar(rastreada_id).get("estado", "") != "ativa":
		rastreada_id = str(nova["id"])
	Barramento.emitir("missao_nova", {"id": nova["id"], "titulo": nova.get("titulo", "")})
	mudou.emit()
	return str(nova["id"])


func achar(id: String) -> Dictionary:
	for m: Dictionary in lista:
		if str(m.get("id", "")) == id:
			return m
	return {}


func rastrear(id: String) -> void:
	rastreada_id = id
	mudou.emit()


## Avança um objetivo (quantidade) ou marca como feito. Fecha a missão quando todos ficam feitos.
func avancar(id: String, indice: int, qtd := 1) -> void:
	var m := achar(id)
	if m.is_empty() or m.get("estado") != "ativa":
		return
	var objs: Array = m["objetivos"]
	if indice < 0 or indice >= objs.size():
		return
	var o: Dictionary = objs[indice]
	if int(o.get("total", 0)) > 0:
		o["atual"] = mini(int(o.get("atual", 0)) + qtd, int(o["total"]))
		o["feito"] = int(o["atual"]) >= int(o["total"])
	else:
		o["feito"] = true
	if objs.all(func(x: Dictionary) -> bool: return bool(x.get("feito", false))):
		concluir(id)
	mudou.emit()


func concluir(id: String, falhou := false) -> void:
	var m := achar(id)
	if m.is_empty():
		return
	m["estado"] = "falhou" if falhou else "feita"
	m["dia_fim"] = Relogio.dia()
	Barramento.emitir("missao_fim", {"id": id, "titulo": m.get("titulo", ""), "falhou": falhou})
	Cronica.registrar("missao", "%s: %s." % ["Falhou" if falhou else "Cumpriu", m.get("titulo", "")],
		[str(jogador.ficha.get("id", ""))] if jogador else [], "", "local")
	if rastreada_id == id:
		rastreada_id = ""
		for o: Dictionary in lista:
			if o.get("estado") == "ativa":
				rastreada_id = str(o["id"])
				break
	mudou.emit()


func ativas() -> Array:
	return lista.filter(func(m: Dictionary) -> bool: return m.get("estado") == "ativa")


## O que o HUD mostra no canto: a missão seguida ou, sem missões, a ambição.
func rastreada() -> Dictionary:
	var m := achar(rastreada_id)
	if not m.is_empty() and m.get("estado") == "ativa":
		return m
	if jogador and is_instance_valid(jogador):
		# a ambição com os passos (Objetivos); sem o jogo aberto, só o nome
		if Objetivos.atual:
			var om := Objetivos.atual.como_missao()
			if not om.is_empty():
				return om
		var amb := str(jogador.ficha.get("ambicao", ""))
		if amb != "":
			return {"id": "", "titulo": "Ambição", "descricao": amb, "objetivos": []}
	return {}


## Pontos para a bússola: missões ativas com lugar.
func marcas_bussola() -> Array:
	var r: Array = []
	for m: Dictionary in ativas():
		if m.get("posicao") is Array and (m["posicao"] as Array).size() >= 3:
			var p: Array = m["posicao"]
			r.append({"id": m["id"], "posicao": Vector3(float(p[0]), float(p[1]), float(p[2])), "seguida": m["id"] == rastreada_id})
	return r



# ---------------------------------------------------------------- modelos

## Estado da missão deste modelo: ativa, feita, falhou ou nenhuma.
func estado_de_modelo(modelo: String) -> String:
	var r := "nenhuma"
	for m: Dictionary in lista:
		if str(m.get("modelo", "")) == modelo:
			r = str(m.get("estado", ""))
			if r == "ativa":
				return r
	return r


func _do_modelo(modelo: String) -> Dictionary:
	for m: Dictionary in lista:
		if str(m.get("modelo", "")) == modelo and m.get("estado") == "ativa":
			return m
	return {}


## Dá a missão de um modelo (não duplica; só repete se o modelo deixar).
func dar_modelo(modelo: String, origem := "") -> String:
	var d := Registro.obter("missoes", modelo)
	if d.is_empty():
		return ""
	var est := estado_de_modelo(modelo)
	if est == "ativa" or (est != "nenhuma" and not bool(d.get("repetivel", false))):
		return ""
	var m := {"modelo": modelo, "titulo": str(d.get("titulo", modelo)), "descricao": str(d.get("descricao", "")), "origem": origem,
		"inicio": Relogio.minutos, "objetivos": _copiar_objetivos(d.get("objetivos", []))}
	if not (d.get("resolucoes", []) as Array).is_empty():
		var rs: Array = []
		for r: Dictionary in d["resolucoes"]:
			rs.append({"nome": str(r.get("nome", "")), "objetivos": _copiar_objetivos(r.get("objetivos", []))})
		m["resolucoes"] = rs
		# no diário aparecem os objetivos de todas as saídas
		var todos: Array = []
		for r2: Dictionary in rs:
			for o: Dictionary in r2["objetivos"]:
				var c: Dictionary = o.duplicate()
				c["texto"] = "%s (%s)" % [o.get("texto", ""), r2["nome"]]
				c["ramo"] = r2["nome"]
				todos.append(c)
		m["objetivos"] = todos
	if d.get("posicao") is Array and (d["posicao"] as Array).size() >= 3 and not (d["posicao"] as Array).all(func(x: Variant) -> bool: return float(x) == 0.0):
		m["posicao"] = d["posicao"]
	return adicionar(m)


func _copiar_objetivos(objs: Array) -> Array:
	var r: Array = []
	for o: Dictionary in objs:
		var c: Dictionary = o.duplicate(true)
		if not c.has("texto") or str(c["texto"]) == "":
			c["texto"] = texto_objetivo(c)
		c["feito"] = false
		c["atual"] = 0
		if not c.has("total"):
			c["total"] = int(o.get("qtd", 0)) if str(o.get("tipo", "")) in ["coletar", "derrotar", "fabricar", "reparar"] else 0
		r.append(c)
	return r


func texto_objetivo(o: Dictionary) -> String:
	var nome := func(tipo: String, id: String) -> String:
		var d := Registro.obter(tipo, id)
		return str(d.get("nome", id)) if not d.is_empty() else id
	match str(o.get("tipo", "")):
		"alcancar": return "Chegar a %s" % (nome.call("regioes", str(o.get("regiao", ""))) if str(o.get("regiao", "")) != "" else "o lugar marcado")
		"coletar": return "Juntar %d %s" % [int(o.get("qtd", 1)), nome.call("itens", str(o.get("item", "")))]
		"entregar": return "Levar %s a %s" % [nome.call("itens", str(o.get("item", ""))), Eventos._nome_pessoa(str(o.get("pessoa", "")))]
		"derrotar": return "Derrotar %d %s" % [int(o.get("qtd", 1)), str(o.get("alvo", "inimigos"))]
		"conversar": return "Falar com %s" % Eventos._nome_pessoa(str(o.get("pessoa", "")))
		"usar_magia": return "Usar %s" % (nome.call("magias", str(o.get("magia", ""))) if str(o.get("magia", "")) != "" else "uma magia")
		"fabricar": return "Fabricar %s" % nome.call("itens", str(o.get("item", "")))
		"proteger": return "Proteger %s por %d h" % [Eventos._nome_pessoa(str(o.get("pessoa", ""))), int(o.get("horas", 1))]
		"sobreviver": return "Sobreviver por %d h" % int(o.get("horas", 1))
		"investigar": return "Investigar o lugar marcado"
		"reparar": return "Consertar %d peças" % int(o.get("qtd", 1))
		"condicao": return str(o.get("texto", "Cumprir as condições"))
	return str(o.get("tipo", ""))


func avancar_modelo(modelo: String, indice: int, qtd := 1) -> void:
	var m := _do_modelo(modelo)
	if not m.is_empty():
		_avancar_obj(m, indice, qtd)


func terminar_modelo(modelo: String, falhou := false) -> void:
	var m := _do_modelo(modelo)
	if not m.is_empty():
		_fechar(m, falhou, "")


func _avancar_obj(m: Dictionary, indice: int, qtd := 1) -> void:
	var objs: Array = m["objetivos"]
	if indice < 0 or indice >= objs.size():
		return
	var o: Dictionary = objs[indice]
	if bool(o.get("feito", false)):
		return
	if int(o.get("total", 0)) > 0:
		o["atual"] = mini(int(o.get("atual", 0)) + qtd, int(o["total"]))
		o["feito"] = int(o["atual"]) >= int(o["total"])
	else:
		o["feito"] = true
	_checar_fim(m)
	mudou.emit()


## Missão de modelo termina quando os objetivos obrigatórios (ou os de uma das
## saídas) ficam feitos.
func _checar_fim(m: Dictionary) -> void:
	if m.get("estado") != "ativa":
		return
	var objs: Array = m["objetivos"]
	if m.has("resolucoes"):
		for r: Dictionary in m["resolucoes"]:
			var deste := objs.filter(func(o: Dictionary) -> bool: return str(o.get("ramo", "")) == str(r["nome"]) and not bool(o.get("opcional", false)))
			if not deste.is_empty() and deste.all(func(o: Dictionary) -> bool: return bool(o.get("feito", false))):
				_fechar(m, false, str(r["nome"]))
				return
		return
	var obrig := objs.filter(func(o: Dictionary) -> bool: return not bool(o.get("opcional", false)))
	if not obrig.is_empty() and obrig.all(func(o: Dictionary) -> bool: return bool(o.get("feito", false))):
		_fechar(m, false, "")


## O modelo da missão: o do registro ou o que veio junto (missões geradas).
func _def(m: Dictionary) -> Dictionary:
	var d := Registro.obter("missoes", str(m.get("modelo", "")))
	return d if not d.is_empty() else (m.get("dados", {}) as Dictionary)


func _fechar(m: Dictionary, falhou: bool, ramo: String) -> void:
	if m.get("estado") != "ativa":
		return
	m["ramo"] = ramo
	var d := _def(m)
	if not falhou and not bool(m.get("recompensa_paga", false)):
		m["recompensa_paga"] = true
		var rec: Dictionary = d.get("recompensa", {})
		var ev_cons := str(d.get("evento", ""))
		if ramo != "":
			for r: Dictionary in d.get("resolucoes", []):
				if str(r.get("nome", "")) == ramo:
					rec = r.get("recompensa", rec)
					ev_cons = str(r.get("evento", ev_cons))
		_pagar(rec)
		if ev_cons != "" and Registro.existe("eventos", ev_cons):
			Eventos.enfileirar(Registro.obter("eventos", ev_cons), {"sujeito": str(jogador.ficha.get("id", "")) if jogador else "", "forcar": true})
	elif falhou:
		var fe := str((d.get("falha", {}) as Dictionary).get("evento", ""))
		if fe != "" and Registro.existe("eventos", fe):
			Eventos.enfileirar(Registro.obter("eventos", fe), {"sujeito": str(jogador.ficha.get("id", "")) if jogador else "", "forcar": true})
	concluir(str(m["id"]), falhou)


func _pagar(rec: Dictionary) -> void:
	if rec.is_empty() or jogador == null or not is_instance_valid(jogador):
		return
	var f: Dictionary = jogador.ficha
	if int(rec.get("ouro", 0)) != 0:
		Inventario.mudar_ouro(f, int(rec["ouro"]))
	for it: Variant in rec.get("itens", []):
		if it is Array:
			Inventario.dar(f, str(it[0]), int(it[1]))
	if float(rec.get("xp", 0)) > 0 and jogador is Pessoa:
		Evolucao.ganhar_xp(jogador, float(rec["xp"]), "missao")
	if str(rec.get("reino", "")) != "" and float(rec.get("reputacao", 0)) != 0.0:
		Renome.mudar_reputacao(f, str(rec["reino"]), float(rec["reputacao"]))
	if float(rec.get("renome", 0)) > 0:
		Renome.ganhar(f, float(rec["renome"]), "missao")


# ---------------------------------------------------------------- seguir os objetivos

func _id_jog() -> String:
	return str(jogador.ficha.get("id", "")) if jogador and is_instance_valid(jogador) else ""


func _ao_evento(d: Dictionary, nome: String) -> void:
	if jogador == null or not is_instance_valid(jogador):
		return
	var jid := _id_jog()
	for m: Dictionary in ativas():
		if not m.has("modelo"):
			continue
		var objs: Array = m["objetivos"]
		for i in objs.size():
			var o: Dictionary = objs[i]
			if bool(o.get("feito", false)):
				continue
			match [str(o.get("tipo", "")), nome]:
				["coletar", "item_ganho"]:
					if str(d.get("item", "")) == str(o.get("item", "")):
						var tem := Inventario.quantos(jogador.ficha, str(o["item"]))
						_avancar_obj(m, i, maxi(0, tem - int(o.get("atual", 0))))
				["derrotar", "morte"], ["derrotar", "derrota"]:
					if str(d.get("origem", "")) in [jid, "jogador"] and _alvo_bate(o, str(d.get("alvo", ""))):
						if nome == "derrota" or not o.has("contou_" + str(d.get("alvo", ""))):
							o["contou_" + str(d.get("alvo", ""))] = true
							_avancar_obj(m, i, 1)
				["conversar", "conversa"]:
					if str(d.get("alvo", "")) == str(o.get("pessoa", "")):
						_avancar_obj(m, i, 1)
				["entregar", "conversa"]:
					if str(d.get("alvo", "")) == str(o.get("pessoa", "")) and Inventario.quantos(jogador.ficha, str(o.get("item", ""))) >= int(o.get("qtd", 1)):
						Inventario.tirar(jogador.ficha, str(o["item"]), int(o.get("qtd", 1)))
						_avancar_obj(m, i, 1)
				["usar_magia", "magia_lancada"]:
					if str(d.get("origem", "")) in [jid, "jogador"] and (str(o.get("magia", "")) == "" or str(o.get("magia", "")) == str(d.get("magia", ""))):
						_avancar_obj(m, i, 1)
				["fabricar", "fabricou"]:
					if str(d.get("alvo", "")) != jid:
						continue
					if str(o.get("item", "")) == "" or str(o.get("item", "")) == str(d.get("item", d.get("saida", ""))):
						_avancar_obj(m, i, int(d.get("qtd", 1)))
				["reparar", "reparou"]:
					if str(d.get("origem", "")) == jid and (str(o.get("construcao", "")) == "" or str(o.get("construcao", "")) == str(d.get("construcao", ""))):
						_avancar_obj(m, i, 1)
				["investigar", "interagiu"]:
					if bool(o.get("chegou", false)):
						_avancar_obj(m, i, 1)


func _alvo_bate(o: Dictionary, alvo_id: String) -> bool:
	var a := str(o.get("alvo", "qualquer"))
	if a == "qualquer" or a == "":
		return true
	if a == alvo_id:
		return true
	var p := MarcasPessoa.achar_pessoa(alvo_id)
	if p == null:
		return false
	if a.begins_with("grupo:"):
		return str(p.ficha.get("grupo", "")) == a.trim_prefix("grupo:")
	if a.begins_with("reino:"):
		return str(p.ficha.get("reino", "")) == a.trim_prefix("reino:") and str(p.ficha.get("profissao", "")) in ["soldado", "guarda"]
	return str(p.ficha.get("especie", "")) == a or str(p.ficha.get("profissao", "")) == a or (a == "fora_da_lei" and bool(p.ficha.get("fora_da_lei", false)))


func _process(delta: float) -> void:
	var _perfil_t := Perfil.t0()
	_process_medido(delta)
	Perfil.soma("missoes", _perfil_t)


func _process_medido(delta: float) -> void:
	_t -= delta
	if _t > 0.0 or jogador == null or not is_instance_valid(jogador):
		return
	_t = 0.5
	var pos: Vector3 = jogador.global_position
	for m: Dictionary in ativas():
		if not m.has("modelo"):
			continue
		var d := _def(m)
		var prazo := float((d.get("falha", {}) as Dictionary).get("prazo_dias", 0))
		if prazo > 0.0 and Relogio.minutos - float(m.get("inicio", Relogio.minutos)) > prazo * Relogio.mpd():
			_fechar(m, true, "")
			continue
		var horas := (Relogio.minutos - float(m.get("inicio", Relogio.minutos))) / 60.0
		var objs: Array = m["objetivos"]
		for i in objs.size():
			var o: Dictionary = objs[i]
			if bool(o.get("feito", false)) or m.get("estado") != "ativa":
				continue
			match str(o.get("tipo", "")):
				"alcancar", "investigar":
					var perto := false
					if str(o.get("regiao", "")) != "":
						perto = Eventos.lugar_ok({"tipo": "regiao", "regiao": o["regiao"]}, pos)
					else:
						var c := Eventos._vec(o.get("ponto", m.get("posicao", [])))
						perto = c != Vector3.INF and Vector2(pos.x - c.x, pos.z - c.z).length() <= float(o.get("raio", 6.0))
					if perto:
						if str(o["tipo"]) == "alcancar":
							_avancar_obj(m, i, 1)
						else:
							o["chegou"] = true
				"sobreviver":
					if horas >= float(o.get("horas", 1)):
						_avancar_obj(m, i, 1)
				"proteger":
					var vivo := Eventos._condicao({"tipo": "vivo", "pessoa": str(o.get("pessoa", ""))}, {}, {})
					if not vivo:
						_fechar(m, true, "")
						break
					if horas >= float(o.get("horas", 1)):
						_avancar_obj(m, i, 1)
				"coletar":
					var tem := Inventario.quantos(jogador.ficha, str(o.get("item", "")))
					if tem > int(o.get("atual", 0)):
						_avancar_obj(m, i, tem - int(o.get("atual", 0)))
				"condicao":
					if Eventos.condicoes_ok(o.get("condicoes", {}), {"sujeito": _id_jog()}):
						_avancar_obj(m, i, 1)
