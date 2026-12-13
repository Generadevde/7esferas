class_name Consumo
extends RefCounted
## Consumíveis e substâncias (ITENS 05). Usar leva um tempo (comer, beber,
## aplicar) e um golpe interrompe (o item não se perde). Os efeitos podem ser
## imediatos, graduais, atrasados, periódicos e com condição; mexem em vida,
## energia, estamina, fome, sede, temperatura, atributos, estados, dão por um
## tempo uma função de outra esfera, transformam o corpo, dão luz ou imunidade.
## Substâncias (fictícias, valores de jogo): saturação, tolerância,
## dependência e abstinência; legalidade por reino. Comida perecível estraga
## (frescor pelo dia em que foi feita; sal conserva). Jogador e NPC iguais.
##
## Item: "consumivel": {fome, sede, vida, energia, estamina, temperatura,
## estado, tirar_estado, efeitos: [...], tempo_uso, uso, substancia: {...},
## devolve: item do recipiente vazio, arremessavel, raio}
## Efeito: {tipo, valor, modo: imediato|gradual|atrasado|periodico, duracao,
## atraso, cada, atributo, op, id, escala, se: {noite, dia, vida_abaixo…}}

const TEMPO_PADRAO := {"comer": 1.4, "beber": 0.8, "aplicar": 2.0, "arremessar": 0.6}
const SIMPLES := ["fome", "sede", "vida", "energia", "estamina", "temperatura"]


# ---------------------------------------------------------------- usar com tempo

## Começa a usar (tempo de uso; golpe interrompe). alvo = quem recebe (null = si).
static func comecar(p: Pessoa, id: String, alvo: Pessoa = null) -> String:
	var d := Inventario.item(id)
	if d.is_empty() or not d.has("consumivel") or Inventario.quantos(p.ficha, id) <= 0:
		return ""
	if p.uso_atual.size() > 0:
		return "Já está usando algo."
	var c: Dictionary = d["consumivel"]
	var uso := str(c.get("uso", "beber" if str(d.get("forma", "")) == "frasco" else "comer"))
	if uso == "arremessar":
		return arremessar(p, id, p.luta.ponto_mira() if p.luta else p.global_position + p.frente() * 8.0)
	var dur := float(c.get("tempo_uso", TEMPO_PADRAO.get(uso, 1.2)))
	p.uso_atual = {"id": id, "t": 0.0, "dur": dur, "alvo": alvo, "vida": p.atributos.vida}
	p.corpo.tocar("comer" if uso in ["comer", "beber"] else "interagir", 0.2)
	return "Usando %s…" % d.get("nome", id)


## Chamado a cada quadro pela Pessoa: termina o uso ou interrompe.
static func processar_uso(p: Pessoa, dt: float) -> void:
	var u := p.uso_atual
	if u.is_empty():
		return
	# golpe ou derrubada interrompe (perdeu vida desde que começou)
	if p.atributos.vida < float(u["vida"]) - 0.5 or p.estado in ["caido", "morto", "atordoado"]:
		p.uso_atual = {}
		Barramento.emitir("uso_interrompido", {"alvo": str(p.ficha.get("id", "")), "item": u["id"], "jogador": p.eh_jogador})
		return
	u["t"] = float(u["t"]) + dt
	if float(u["t"]) >= float(u["dur"]):
		p.uso_atual = {}
		var alvo: Variant = u.get("alvo")
		usar(p, str(u["id"]), alvo if alvo is Pessoa and is_instance_valid(alvo) else null)


## Usa na hora (sem tempo). Devolve o texto do aviso.
static func usar(p: Pessoa, id: String, alvo: Pessoa = null) -> String:
	var d := Inventario.item(id)
	if d.is_empty() or not d.has("consumivel"):
		return ""
	var entrada := _entrada_mais_velha(p.ficha, id)
	if entrada.is_empty():
		return ""
	var quem := alvo if alvo != null else p
	var c: Dictionary = d["consumivel"]
	Inventario.tirar(p.ficha, id, 1)
	if str(c.get("devolve", "")) != "":
		Inventario.dar(p.ficha, str(c["devolve"]), 1)
	var estragado := frescor(entrada, d) <= 0.0
	var forca := 1.0
	if c.has("substancia"):
		forca = substancia(quem, c["substancia"], id)
	if estragado:
		forca *= 0.5
	for e: Dictionary in efeitos_de(d):
		aplicar_efeito(quem, e, forca, "item:%s" % id)
	if estragado:
		for e2: Dictionary in (d.get("estragado", [{"tipo": "estado", "id": "veneno", "duracao": 8.0}]) as Array):
			aplicar_efeito(quem, e2, 1.0, "estragado:%s" % id)
	Barramento.emitir("consumiu", {"alvo": str(quem.ficha.get("id", "")), "item": id, "de": str(p.ficha.get("id", "")), "estragado": estragado})
	if estragado:
		return "%s estava estragado." % d.get("nome", id)
	return "Usou %s%s." % [d.get("nome", id), (" em %s" % quem.ficha.get("nome", "")) if alvo != null else ""]


## Os efeitos de um item: os campos simples viram efeitos imediatos.
static func efeitos_de(d: Dictionary) -> Array:
	var c: Dictionary = d.get("consumivel", {})
	var r: Array = []
	for k: String in SIMPLES:
		if c.has(k):
			r.append({"tipo": k, "valor": float(c[k])})
	if c.has("estado"):
		r.append({"tipo": "estado", "id": str(c["estado"]), "duracao": float(c.get("duracao_estado", 20.0))})
	if c.has("tirar_estado"):
		r.append({"tipo": "tirar_estado", "id": str(c["tirar_estado"])})
	r.append_array(c.get("efeitos", []))
	return r


# ---------------------------------------------------------------- efeitos

## Aplica um efeito (ou o agenda, se não é imediato).
static func aplicar_efeito(p: Pessoa, e: Dictionary, forca := 1.0, fonte := "item") -> void:
	if e.has("se") and not condicao(p, e["se"]):
		return
	if e.has("chance") and randf() >= float(e["chance"]):
		return
	var modo := str(e.get("modo", "imediato"))
	# imediatos (o estado já tem a duração dele)
	if modo == "imediato" and (not e.has("duracao") or str(e.get("tipo", "")) in SIMPLES + ["estado", "tirar_estado"]):
		_efeito_agora(p, e, forca, fonte, 1.0)
		return
	var ativos: Array = p.ficha.get("efeitos_ativos", [])
	var a := e.duplicate(true)
	a["t"] = 0.0
	a["forca"] = forca
	a["fonte"] = "%s:%d" % [fonte, randi() % 100000]
	a["feito"] = 0.0
	a["comecou"] = false
	ativos.append(a)
	p.ficha["efeitos_ativos"] = ativos


## Passa o tempo dos efeitos ativos (chamado pela Pessoa).
static func processar(p: Pessoa, dt: float) -> void:
	processar_uso(p, dt)
	var ativos: Array = p.ficha.get("efeitos_ativos", [])
	if ativos.is_empty():
		return
	var resto: Array = []
	for a: Dictionary in ativos:
		a["t"] = float(a["t"]) + dt
		var modo := str(a.get("modo", "imediato"))
		var t := float(a["t"])
		var dur := float(a.get("duracao", 0.0))
		var fim := false
		match modo:
			"gradual":
				# o valor vai entrando aos poucos ao longo da duração
				var parte := clampf(t / maxf(dur, 0.01), 0.0, 1.0)
				var falta := parte - float(a["feito"])
				if falta > 0.0:
					_efeito_agora(p, a, float(a["forca"]), str(a["fonte"]), falta)
					a["feito"] = parte
				fim = t >= dur
			"atrasado":
				if t >= float(a.get("atraso", 5.0)):
					var b := a.duplicate()
					b.erase("atraso")
					b["modo"] = "imediato"
					if str(b.get("tipo", "")) in SIMPLES:
						b.erase("duracao")
						_efeito_agora(p, b, float(a["forca"]), str(a["fonte"]), 1.0)
					else:
						aplicar_efeito(p, b, float(a["forca"]), str(a["fonte"]))
					fim = true
			"periodico":
				var cada := maxf(0.1, float(a.get("cada", 2.0)))
				var vezes := int(a.get("vezes", int(dur / cada) if dur > 0.0 else 3))
				var feitas := int(a["feito"])
				if feitas < vezes and t >= cada * (feitas + 1):
					_efeito_agora(p, a, float(a["forca"]), str(a["fonte"]), 1.0)
					a["feito"] = feitas + 1
				fim = int(a["feito"]) >= vezes
			_:
				# com duração: liga no começo e desliga no fim (atributo, luz, função…)
				if not bool(a["comecou"]):
					a["comecou"] = true
					_ligar(p, a, float(a["forca"]))
				if t >= dur:
					_desligar(p, a)
					fim = true
		if not fim:
			resto.append(a)
	p.ficha["efeitos_ativos"] = resto


## Faz o efeito agora (fração: para o gradual).
static func _efeito_agora(p: Pessoa, e: Dictionary, forca: float, fonte: String, fracao: float) -> void:
	var v := float(e.get("valor", 0.0)) * fracao * (forca if float(e.get("valor", 0.0)) > 0.0 else 1.0)
	var at := p.atributos
	match str(e.get("tipo", "")):
		"vida":
			at.vida = clampf(at.vida + v, 0.0, at.valor("vida_max"))
		"energia":
			at.energia = clampf(at.energia + v, 0.0, at.valor("energia_max"))
		"estamina":
			at.estamina = clampf(at.estamina + v, 0.0, at.valor("estamina_max"))
		"fome":
			p.ficha["fome"] = clampf(float(p.ficha.get("fome", 100.0)) + v, 0.0, 100.0)
		"sede":
			p.ficha["sede"] = clampf(float(p.ficha.get("sede", 100.0)) + v, 0.0, 100.0)
		"temperatura":
			p.ficha["temperatura"] = clampf(float(p.ficha.get("temperatura", 50.0)) + v, 0.0, 100.0)
		"estado":
			if p.estados and fracao >= 0.999:
				p.estados.por(str(e.get("id", "")), p, float(e.get("duracao", -1.0)) if e.has("duracao") else -1.0)
		"tirar_estado":
			if p.estados:
				p.estados.tirar(str(e.get("id", "")))
		_:
			_ligar(p, e, forca)


## Efeitos que valem por um tempo: ligar e desligar.
static func _ligar(p: Pessoa, a: Dictionary, forca: float) -> void:
	var fonte := str(a.get("fonte", "item"))
	match str(a.get("tipo", "")):
		"atributo":
			var v := float(a.get("valor", 0.0))
			var op := str(a.get("op", "somar"))
			if op == "multiplicar":
				v = 1.0 + (v - 1.0) * (forca if v > 1.0 else 1.0)
			elif v > 0.0:
				v *= forca
			p.atributos.por_mod(fonte, str(a.get("atributo", "forca")), op, v)
		"funcao":
			# uma função de outra esfera por um tempo
			var mid := str(a.get("id", ""))
			if Registro.existe("magias", mid) and not p.conjurador.conhece(mid):
				p.conjurador.aprender(mid)
				a["aprendeu"] = true
				Barramento.emitir("funcao_emprestada", {"alvo": str(p.ficha.get("id", "")), "magia": mid})
		"transformar":
			a["escala_antes"] = p.escala()
			p.definir_escala(p.escala() * float(a.get("escala", 1.3)))
			for k: String in (a.get("atributos", {}) as Dictionary):
				p.atributos.por_mod(fonte, k, "multiplicar", float(a["atributos"][k]))
			VFX.faiscas(p.global_position + Vector3(0, 1.2, 0), Vector3.UP, Color(0.7, 0.9, 1.0), 20, 1.2)
		"luz":
			var l := OmniLight3D.new()
			l.name = "LuzConsumo"
			l.light_color = Color.html(str(a.get("cor", "aef0ff")))
			l.light_energy = float(a.get("valor", 1.2))
			l.omni_range = float(a.get("alcance", 7.0))
			l.position.y = 1.5
			p.add_child(l)
		"imune":
			var im: Array = p.ficha.get("imune", [])
			if not im.has(str(a.get("id", ""))):
				im.append(str(a.get("id", "")))
				a["pos_imune"] = true
			p.ficha["imune"] = im


static func _desligar(p: Pessoa, a: Dictionary) -> void:
	var fonte := str(a.get("fonte", "item"))
	match str(a.get("tipo", "")):
		"atributo":
			p.atributos.tirar_mod(fonte)
		"funcao":
			if bool(a.get("aprendeu", false)):
				p.conjurador.esquecer(str(a.get("id", "")))
		"transformar":
			p.definir_escala(float(a.get("escala_antes", 1.0)))
			p.atributos.tirar_mod(fonte)
			# o depois: cansaço do corpo que voltou
			for e: Dictionary in (a.get("depois", []) as Array):
				aplicar_efeito(p, e, 1.0, fonte + ":depois")
		"luz":
			var l := p.get_node_or_null("LuzConsumo")
			if l:
				l.queue_free()
		"imune":
			if bool(a.get("pos_imune", false)):
				(p.ficha.get("imune", []) as Array).erase(str(a.get("id", "")))
	# efeito adverso depois (Néctar do Eco: percepção, depois menos concentração)
	if str(a.get("tipo", "")) != "transformar":
		for e2: Dictionary in (a.get("depois", []) as Array):
			aplicar_efeito(p, e2, 1.0, fonte + ":depois")


static func condicao(p: Pessoa, c: Dictionary) -> bool:
	for k: String in c:
		var v: Variant = c[k]
		match k:
			"noite":
				var h := Relogio.hora()
				if (h < 6.0 or h >= 19.0) != bool(v):
					return false
			"dia":
				var h2 := Relogio.hora()
				if (h2 >= 6.0 and h2 < 19.0) != bool(v):
					return false
			"vida_abaixo":
				if p.atributos.vida / maxf(1.0, p.atributos.valor("vida_max")) * 100.0 >= float(v):
					return false
			"esfera":
				if str(p.ficha.get("esfera", "")) != str(v):
					return false
			"especie":
				if str(p.ficha.get("especie", "humano")) != str(v):
					return false
			"em_combate":
				if (p.em_combate > 0.0) != bool(v):
					return false
	return true


# ---------------------------------------------------------------- substâncias

## Saturação, tolerância, dependência. Devolve a força do efeito bom (cai com
## a tolerância). Passou do limite: intoxicado. Proibida no reino: crime.
static func substancia(p: Pessoa, s: Dictionary, item_id: String) -> float:
	var id := str(s.get("id", item_id))
	var todas: Dictionary = p.ficha.get("substancias", {})
	var m: Dictionary = todas.get(id, {"sat": 0.0, "tol": 0.0, "dep": 0.0, "ult": Relogio.minutos})
	var resist := float(Registro.obter("especies", str(p.ficha.get("especie", "humano"))).get("resiste_substancias", 0.0)) if Registro.existe("especies", str(p.ficha.get("especie", "humano"))) else 0.0
	var forca := clampf(1.0 - float(m["tol"]), 0.2, 1.0)
	m["sat"] = float(m["sat"]) + float(s.get("saturacao", 0.0)) * (1.0 - resist)
	m["tol"] = minf(0.8, float(m["tol"]) + float(s.get("tolerancia", 0.0)))
	m["dep"] = minf(1.0, float(m["dep"]) + float(s.get("dependencia", 0.0)) * (1.0 - resist))
	m["ult"] = Relogio.minutos
	todas[id] = m
	p.ficha["substancias"] = todas
	p.atributos.tirar_mod("abstinencia:" + id)
	if float(m["sat"]) >= float(s.get("intoxica", 100.0)):
		m["sat"] = float(s.get("intoxica", 100.0)) * 0.7
		if p.estados:
			p.estados.por("confuso", null, 20.0)
			p.estados.por("lentidao", null, 20.0)
		Barramento.emitir("intoxicado", {"alvo": str(p.ficha.get("id", "")), "substancia": id, "posicao": p.global_position, "jogador": p.eh_jogador})
	_legalidade(p, id)
	return forca


## Proibida no reino onde está: quem vê, denuncia (crime "substancia_proibida").
static func _legalidade(p: Pessoa, id: String) -> void:
	if Sociedade.atual == null or not p.is_inside_tree():
		return
	var reino := Sociedade.atual.reino_em(p.global_position)
	if reino == "" or not Sociedade.atual.reinos.has(reino):
		return
	var proibidas: Array = (Sociedade.atual.reinos[reino] as Dictionary).get("substancias_proibidas", Registro.obter("reinos", reino).get("substancias_proibidas", []))
	if proibidas.has(id):
		Sociedade.atual.crime(p, "substancia_proibida", p.global_position)


## A cada hora do mundo: saturação, tolerância e dependência baixam; quem
## depende e ficou sem, sente a abstinência.
static func hora(p: Pessoa) -> void:
	var todas: Dictionary = p.ficha.get("substancias", {})
	for id: String in todas.keys():
		var m: Dictionary = todas[id]
		m["sat"] = maxf(0.0, float(m["sat"]) - 10.0)
		m["tol"] = maxf(0.0, float(m["tol"]) - 0.01)
		m["dep"] = maxf(0.0, float(m["dep"]) - 0.004)
		var def := _def_substancia(id)
		var horas_sem := (Relogio.minutos - float(m.get("ult", 0.0))) / 60.0
		var abs: Dictionary = def.get("abstinencia", {})
		if float(m["dep"]) >= 0.3 and horas_sem >= float(abs.get("horas", 24.0)):
			for k: String in (abs.get("atributos", {"forca_funcional": 0.85, "percepcao": 0.85}) as Dictionary):
				p.atributos.por_mod("abstinencia:" + id, k, "multiplicar", float((abs.get("atributos", {"forca_funcional": 0.85, "percepcao": 0.85}) as Dictionary)[k]))
			if not bool(m.get("avisou", false)):
				m["avisou"] = true
				Barramento.emitir("abstinencia", {"alvo": str(p.ficha.get("id", "")), "substancia": id, "jogador": p.eh_jogador})
		elif float(m["dep"]) < 0.2:
			p.atributos.tirar_mod("abstinencia:" + id)
			m["avisou"] = false
		if float(m["sat"]) <= 0.0 and float(m["tol"]) <= 0.0 and float(m["dep"]) <= 0.0:
			todas.erase(id)
	p.ficha["substancias"] = todas


static func _def_substancia(id: String) -> Dictionary:
	for d: Dictionary in Registro.todos("itens"):
		var s: Dictionary = (d.get("consumivel", {}) as Dictionary).get("substancia", {})
		if not s.is_empty() and str(s.get("id", d["id"])) == id:
			return s
	return {}


# ---------------------------------------------------------------- frescor

## Frescor de 1 (fresco) a 0 (estragado). Sal ("conserva") faz durar mais.
static func frescor(entrada: Dictionary, d := {}) -> float:
	if d.is_empty():
		d = Inventario.item(str(entrada.get("id", "")))
	var h := float((d.get("consumivel", {}) as Dictionary).get("estraga_em", d.get("estraga_em", 0.0)))
	if h <= 0.0 or not entrada.has("dia"):
		return 1.0
	var idade_h := float(Relogio.dia() - int(entrada["dia"])) * 24.0 + Relogio.hora() - float(entrada.get("hora", 0.0))
	return clampf(1.0 - idade_h / (h * float(entrada.get("conserva", 1.0))), 0.0, 1.0)


static func texto_frescor(entrada: Dictionary) -> String:
	var f := frescor(entrada)
	if f >= 0.999 and not entrada.has("dia"):
		return ""
	if f <= 0.0:
		return "Estragado"
	if f < 0.35:
		return "Passando"
	return "Fresco"


## A pilha mais velha daquele item (é a que se usa primeiro).
static func _entrada_mais_velha(f: Dictionary, id: String) -> Dictionary:
	for e: Dictionary in Inventario.lista(f):
		if str(e["id"]) == id:
			return e
	return {}


## Sal de conservação na comida: a pilha dura três vezes mais.
static func conservar(p: Pessoa, indice: int, com := "sal_conservacao") -> String:
	var l := Inventario.lista(p.ficha)
	if indice < 0 or indice >= l.size():
		return ""
	var e: Dictionary = l[indice]
	var d := Inventario.item(str(e["id"]))
	if float((d.get("consumivel", {}) as Dictionary).get("estraga_em", 0.0)) <= 0.0:
		return "Isso não estraga."
	if float(e.get("conserva", 1.0)) > 1.0:
		return "Já está conservado."
	if not Inventario.tirar(p.ficha, com, 1):
		return "Precisa de sal de conservação."
	e["conserva"] = 3.0
	return "Conservou %s." % d.get("nome", "")


# ---------------------------------------------------------------- arremessar e aplicar

## Frasco que se joga: quebra onde cair e o efeito pega em quem estiver perto.
static func arremessar(p: Pessoa, id: String, mira: Vector3) -> String:
	var d := Inventario.item(id)
	if not Inventario.tirar(p.ficha, id, 1):
		return ""
	var de := p.global_position + Vector3(0, 1.6 * p.escala(), 0) + p.frente() * 0.4
	var pj := ProjetilFisico.criar(p, de, (mira - de).normalized() * 16.0, {"dano": 0.0, "perfura": 1, "item": "", "frasco": id, "forma": "frasco", "gravidade": 1.0})
	pj.ao_parar = func(onde: Vector3) -> void: quebrar_frasco(p, id, onde)
	p.corpo.tocar("arremessar", 0.1, 1.2, true)
	return "Jogou %s." % d.get("nome", id)


static func quebrar_frasco(p: Pessoa, id: String, onde: Vector3) -> void:
	var d := Inventario.item(id)
	var raio := float((d.get("consumivel", {}) as Dictionary).get("raio", 2.5))
	VFX.anel(onde + Vector3(0, 0.1, 0), Vector3.UP, Color.html(str(d.get("cor", "aaccff"))), raio, 0.4)
	VFX.faiscas(onde + Vector3(0, 0.3, 0), Vector3.UP, Color.html(str(d.get("cor", "aaccff"))), 16, 1.0)
	Sons.tocar_3d("acerto", onde, -2.0, 1.8)
	if p == null or not p.is_inside_tree():
		return
	for n: Node in p.get_tree().get_nodes_in_group("pessoas"):
		var o := n as Pessoa
		if o and o.viva() and o.global_position.distance_to(onde) <= raio:
			for e: Dictionary in efeitos_de(d):
				aplicar_efeito(o, e, 1.0, "frasco:%s" % id)


## Arma untada (veneno de lâmina): os próximos golpes põem o estado.
static func untar_arma(p: Pessoa, id: String) -> String:
	var d := Inventario.item(id)
	var u: Dictionary = (d.get("consumivel", {}) as Dictionary).get("untar", {})
	if u.is_empty() or Inventario.arma(p).is_empty():
		return "Precisa de uma arma na mão."
	if not Inventario.tirar(p.ficha, id, 1):
		return ""
	p.ficha["arma_untada"] = {"estado": str(u.get("estado", "veneno")), "golpes": int(u.get("golpes", 5)), "chance": float(u.get("chance", 1.0))}
	return "Untou a arma com %s." % d.get("nome", id)


# ---------------------------------------------------------------- atalhos (Z, X)

## O item do atalho i: o escolhido no inventário ou, se não tem, o melhor de
## vida (Z) ou de energia (X) que estiver na bolsa.
static func rapido(p: Pessoa, i: int) -> String:
	var r: Array = p.ficha.get("rapido", ["", ""])
	if i < r.size() and str(r[i]) != "" and Inventario.quantos(p.ficha, str(r[i])) > 0:
		return str(r[i])
	var chave := "vida" if i == 0 else "energia"
	var melhor := ""
	var mv := 0.0
	for e: Dictionary in Inventario.lista(p.ficha):
		var d := Inventario.item(str(e["id"]))
		var v := 0.0
		for ef: Dictionary in efeitos_de(d):
			if str(ef.get("tipo", "")) == chave:
				v += float(ef.get("valor", 0.0))
		if v > mv:
			mv = v
			melhor = str(e["id"])
	return melhor


static func definir_rapido(p: Pessoa, i: int, id: String) -> void:
	var r: Array = p.ficha.get("rapido", ["", ""])
	while r.size() < 2:
		r.append("")
	r[i] = id
	p.ficha["rapido"] = r


static func usar_rapido(p: Pessoa, i: int) -> String:
	var id := rapido(p, i)
	if id == "":
		return "Nada no atalho."
	return comecar(p, id)


## O que o item faz, em uma linha (inventário, saque).
static func descrever(d: Dictionary) -> String:
	var nomes := {"vida": "vida", "energia": "energia", "estamina": "estamina", "fome": "fome", "sede": "sede", "temperatura": "temperatura"}
	var partes: Array = []
	for e: Dictionary in efeitos_de(d):
		var t := str(e.get("tipo", ""))
		var modo := str(e.get("modo", ""))
		var quando: String = {"gradual": " aos poucos (%ds)" % int(e.get("duracao", 0)), "atrasado": " depois de %ds" % int(e.get("atraso", 0)),
			"periodico": " a cada %ds" % int(e.get("cada", 0))}.get(modo, "")
		match t:
			"vida", "energia", "estamina", "fome", "sede", "temperatura":
				partes.append("%s %s%s" % [nomes[t], ("+%d" % int(e["valor"])) if float(e["valor"]) >= 0 else str(int(e["valor"])), quando])
			"estado":
				partes.append("%s%s" % [Registro.obter("estados", str(e.get("id", ""))).get("nome", e.get("id", "")), quando])
			"tirar_estado":
				partes.append("tira %s" % Registro.obter("estados", str(e.get("id", ""))).get("nome", e.get("id", "")))
			"atributo":
				partes.append("%s %s por %ds" % [Atributos.NOMES.get(str(e.get("atributo", "")), e.get("atributo", "")), ("×%.2f" % float(e["valor"])) if str(e.get("op", "")) == "multiplicar" else ("+%d" % int(e["valor"])), int(e.get("duracao", 0))])
			"funcao":
				partes.append("sabe %s por %ds" % [Registro.obter("magias", str(e.get("id", ""))).get("nome", e.get("id", "")), int(e.get("duracao", 0))])
			"transformar":
				partes.append("transforma o corpo por %ds" % int(e.get("duracao", 0)))
			"luz":
				partes.append("brilha por %ds" % int(e.get("duracao", 0)))
			"imune":
				partes.append("protege de %s por %ds" % [Registro.obter("estados", str(e.get("id", ""))).get("nome", e.get("id", "")), int(e.get("duracao", 0))])
	var c: Dictionary = d.get("consumivel", {})
	if c.has("substancia"):
		partes.append("[color=#e0c07a]substância: usar muito acostuma e vicia[/color]")
	if float(c.get("estraga_em", 0.0)) > 0.0:
		partes.append("estraga em %d h" % int(c["estraga_em"]))
	return ", ".join(partes) if not partes.is_empty() else "—"
