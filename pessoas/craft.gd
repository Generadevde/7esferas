class_name Craft
extends RefCounted
## Fabricação (ITENS 06): receitas com entradas exatas ou por filtro
## ({"de": {material, tipo…}}), alternativas, ferramentas (não gastam),
## requisitos (nível, perícia, ofício), tempo, qualidade (pela perícia de quem
## faz), subprodutos, falha opcional (dificuldade). Tipos: fabricar, refinar,
## cozinhar, desmontar (gerada da receita do item), encantar. Receitas podem
## ser aprendidas: por livro, por NPC, por evento ou experimentando.
## Atômico: as entradas vão para uma reserva ao começar; cancelar, sair de
## perto ou a estação quebrar devolve tudo; a saída só entra se couber.

const QUALIDADES := [[0.85, "Ruim"], [1.05, "Comum"], [1.2, "Boa"], [1.35, "Ótima"], [99.0, "Obra-prima"]]
const COMBUSTIVEL_TORA := 40.0          # quanto uma tora dá de fogo
const ESTACOES_FOGO := ["fabricar", "cozinhar"]


# ---------------------------------------------------------------- conhecer

static func conhece(f: Dictionary, r: Dictionary) -> bool:
	if str(r.get("aprender", "")) == "":
		return true
	return (f.get("receitas", []) as Array).has(str(r.get("id", "")))


static func aprender(p: Pessoa, id: String, como := "") -> bool:
	if not Registro.existe("receitas", id):
		return false
	var l: Array = p.ficha.get("receitas", [])
	if l.has(id):
		return false
	l.append(id)
	p.ficha["receitas"] = l
	Barramento.emitir("receita_aprendida", {"alvo": str(p.ficha.get("id", "")), "receita": id, "como": como, "jogador": p.eh_jogador})
	return true


## Receitas desta estação que a pessoa conhece (mais as de desmontar o que ela tem).
static func da_estacao(f: Dictionary, estacao: String) -> Array:
	var r: Array = []
	for rc: Dictionary in Registro.todos("receitas"):
		if str(rc.get("estacao", "")) == estacao and conhece(f, rc):
			r.append(rc)
	return r


# ---------------------------------------------------------------- entradas

## A lista de entradas que dá para usar (a principal ou uma alternativa). [] = nenhuma.
static func entradas_usaveis(f: Dictionary, r: Dictionary) -> Array:
	var opcoes: Array = [r.get("entradas", [])]
	opcoes.append_array(r.get("alternativas", []))
	for ent: Array in opcoes:
		if _tem_todas(f, ent):
			return _resolver(f, ent)
	return []


static func _tem_todas(f: Dictionary, ent: Array) -> bool:
	for e: Dictionary in ent:
		if _quantos(f, e) < int(e.get("qtd", 1)):
			return false
	return true


static func _quantos(f: Dictionary, e: Dictionary) -> int:
	if e.has("id"):
		return Inventario.quantos(f, str(e["id"]))
	var n := 0
	for id: String in Loot.itens_do_filtro(e.get("de", {})):
		n += Inventario.quantos(f, id)
	return n


## Entradas por filtro viram itens de verdade (os que a pessoa tem).
static func _resolver(f: Dictionary, ent: Array) -> Array:
	var r: Array = []
	for e: Dictionary in ent:
		if e.has("id"):
			r.append({"id": str(e["id"]), "qtd": int(e.get("qtd", 1))})
			continue
		var falta := int(e.get("qtd", 1))
		for id: String in Loot.itens_do_filtro(e.get("de", {})):
			var tem := mini(Inventario.quantos(f, id), falta)
			if tem > 0:
				r.append({"id": id, "qtd": tem})
				falta -= tem
			if falta <= 0:
				break
	return r


static func ferramentas_ok(f: Dictionary, r: Dictionary) -> bool:
	for fid: Variant in r.get("ferramentas", []):
		var id := str(fid)
		if Inventario.quantos(f, id) <= 0 and not (f.get("equip", {}) as Dictionary).values().has(id):
			return false
	return true


static func requisitos_ok(f: Dictionary, r: Dictionary) -> String:
	var q: Dictionary = r.get("requisitos", {})
	if int(f.get("nivel", 1)) < int(q.get("nivel", 0)):
		return "Precisa do nível %d." % int(q["nivel"])
	if pericia(f, str(r.get("estacao", ""))) < float(q.get("pericia", 0.0)):
		return "Precisa de mais prática nesta estação."
	if q.has("profissao") and str(f.get("profissao", "")) != str(q["profissao"]):
		return "Só quem é %s sabe fazer." % Registro.obter("profissoes", str(q["profissao"])).get("nome", q["profissao"])
	return ""


## Dá para fazer agora? (o texto do que falta; "" = dá)
static func falta(f: Dictionary, r: Dictionary) -> String:
	if not conhece(f, r):
		return "Você ainda não sabe essa receita."
	var rq := requisitos_ok(f, r)
	if rq != "":
		return rq
	if not ferramentas_ok(f, r):
		return "Falta ferramenta: %s." % ", ".join((r.get("ferramentas", []) as Array).map(func(x: Variant) -> String: return str(Inventario.item(str(x)).get("nome", x))))
	if entradas_usaveis(f, r).is_empty():
		return "Faltam materiais."
	return ""


static func pode(f: Dictionary, r: Dictionary) -> bool:
	return falta(f, r) == ""


static func saidas(r: Dictionary) -> Array:
	var l: Array = (r.get("saidas", []) as Array).duplicate(true)
	if r.has("saida"):
		l.push_front(r["saida"])
	return l


## Cabe o que sai depois de tirar o que entra? (simula numa cópia)
static func cabe(f: Dictionary, ent: Array, r: Dictionary) -> bool:
	var copia := {"inventario": Inventario.lista(f).duplicate(true), "capacidade": Inventario.capacidade(f), "equip": f.get("equip", {})}
	for c: String in ["bolsa", "capacidade_extra"]:
		if f.has(c):
			copia[c] = f[c]
	for e: Dictionary in ent:
		Inventario.tirar(copia, str(e["id"]), int(e["qtd"]))
	for s: Dictionary in saidas(r):
		if Inventario.dar(copia, str(s["id"]), int(s.get("qtd", 1))) > 0:
			return false
	return true


# ---------------------------------------------------------------- fazer

## Começa a fazer: as entradas vão para a reserva. "" = começou.
static func comecar(p: Pessoa, r: Dictionary, estacao: Node3D = null) -> String:
	if p.ficha.has("craft_atual"):
		return "Já está fazendo algo."
	var motivo := falta(p.ficha, r)
	if motivo != "":
		return motivo
	if estacao != null and precisa_fogo(r) and combustivel(estacao) <= 0.0:
		return "Sem fogo: ponha lenha."
	var ent := entradas_usaveis(p.ficha, r)
	if not cabe(p.ficha, ent, r):
		return "Não cabe na bolsa."
	var reserva: Array = []
	for e: Dictionary in ent:
		for k in int(e["qtd"]):
			reserva.append(Inventario._tirar_unidade(p.ficha, str(e["id"])).merged({"id": str(e["id"]), "qtd": 1}))
	p.ficha["craft_atual"] = {"receita": str(r.get("id", "")), "reserva": Loot.juntar(reserva), "t": 0.0,
		"dur": clampf(0.8 + float(r.get("minutos", 30)) / 60.0, 0.8, 4.0)}
	if estacao:
		p.set_meta("craft_estacao", estacao)
	if p.corpo:
		p.corpo.tocar("consertar" if str(r.get("estacao", "")) in ["fabricar", "trabalhar"] else "interagir", 0.2)
	return ""


## Passa o tempo do que está fazendo. Sair de perto ou a estação quebrar cancela.
static func processar(p: Pessoa, dt: float) -> String:
	var c: Dictionary = p.ficha.get("craft_atual", {})
	if c.is_empty():
		return ""
	var est: Variant = p.get_meta("craft_estacao", null)
	if est != null:
		if not is_instance_valid(est) or ((est as Node).has_method("destruida") and (est as Node).call("destruida")) or (est as Node3D).global_position.distance_to(p.global_position) > 4.0:
			cancelar(p)
			return "A estação ficou longe ou quebrou: parou e devolveu os materiais."
	c["t"] = float(c["t"]) + dt
	if float(c["t"]) >= float(c["dur"]):
		return concluir(p)
	return ""


static func cancelar(p: Pessoa) -> void:
	var c: Dictionary = p.ficha.get("craft_atual", {})
	if c.is_empty():
		return
	for e: Dictionary in c.get("reserva", []):
		var s := Inventario.dar_entrada(p.ficha, e)
		if s > 0 and p.mundo:
			var resto := e.duplicate(true)
			resto["qtd"] = s
			ItemNoChao.criar(p.global_position + p.frente(), {"itens": [resto], "ouro": 0}, p.mundo)
	p.ficha.erase("craft_atual")
	if p.has_meta("craft_estacao"):
		p.remove_meta("craft_estacao")
	Barramento.emitir("craft_cancelado", {"alvo": str(p.ficha.get("id", ""))})


## Termina: falha (se a receita pode falhar) ou dá a saída, com qualidade.
static func concluir(p: Pessoa) -> String:
	var c: Dictionary = p.ficha.get("craft_atual", {})
	if c.is_empty():
		return ""
	var r := receita(str(c["receita"]))
	var est: Variant = p.get_meta("craft_estacao", null)
	p.ficha.erase("craft_atual")
	if p.has_meta("craft_estacao"):
		p.remove_meta("craft_estacao")
	var estacao := str(r.get("estacao", ""))
	var per := pericia(p.ficha, estacao)
	if est != null and is_instance_valid(est) and precisa_fogo(r):
		gastar_fogo(est as Node3D, float(r.get("minutos", 30)) / 6.0)
	if not Relogio.pausado:
		Relogio.avancar(float(r.get("minutos", 30)))
	_treinar(p, estacao)
	# falha opcional: dificuldade contra perícia e percepção
	var dif := float(r.get("dificuldade", 0.0))
	var chance_falha := clampf(dif - per * 0.04 - p.atributos.valor("percepcao") / 200.0, 0.0, 0.9)
	if dif > 0.0 and randf() < chance_falha:
		# perde metade do material (arredondando a favor de quem faz)
		var reserva: Array = c.get("reserva", [])
		for e: Dictionary in reserva:
			var volta := int(ceil(int(e["qtd"]) * 0.5))
			if volta > 0:
				var e2 := e.duplicate(true)
				e2["qtd"] = volta
				Inventario.dar_entrada(p.ficha, e2)
		Barramento.emitir("craft_falhou", {"alvo": str(p.ficha.get("id", "")), "receita": r.get("id", "")})
		return "Deu errado: perdeu parte do material."
	var feitos: Array = []
	for s: Dictionary in saidas(r):
		if s.has("chance") and randf() >= float(s["chance"]):
			continue
		var id := str(s["id"])
		var q := int(s.get("qtd", 1))
		var d := Inventario.item(id)
		if d.has("slot") and not bool(r.get("sem_qualidade", false)):
			# equipamento sai com qualidade (perícia, percepção, sorte)
			for k in q:
				var qual := qualidade_feita(p, per, r)
				var ent := {"id": id, "qtd": 1, "qualidade": qual}
				if Equipamento.dur_max(d) > 0.0:
					ent["dur"] = Equipamento.dur_max(d) * qual
				if Inventario.dar_entrada(p.ficha, ent) > 0 and p.mundo:
					ItemNoChao.criar(p.global_position + p.frente(), {"itens": [ent], "ouro": 0}, p.mundo)
			feitos.append("%d× %s (%s)" % [q, d.get("nome", id), nome_qualidade(qualidade_feita(p, per, r))])
		else:
			var sobrou := Inventario.dar(p.ficha, id, q)
			if sobrou > 0 and p.mundo:
				ItemNoChao.criar(p.global_position + p.frente(), {"itens": [{"id": id, "qtd": sobrou}], "ouro": 0}, p.mundo)
			feitos.append("%d× %s" % [q, d.get("nome", id)])
	Evolucao.ganhar_xp(p, 3.0, "fabricar")
	Barramento.emitir("fabricou", {"alvo": str(p.ficha.get("id", "")), "receita": r.get("id", ""), "item": saidas(r)[0].get("id", "") if not saidas(r).is_empty() else ""})
	return "Fez %s." % ", ".join(feitos)


## Faz na hora (NPC, testes): começa e termina.
static func fazer(p: Pessoa, r: Dictionary) -> String:
	var e := comecar(p, r)
	if e != "":
		return e
	return concluir(p)


static func receita(id: String) -> Dictionary:
	if Registro.existe("receitas", id):
		return Registro.obter("receitas", id)
	if id.begins_with("desmontar:"):
		return desmontar(id.trim_prefix("desmontar:"))
	return {}


# ---------------------------------------------------------------- perícia e qualidade

static func pericia(f: Dictionary, estacao: String) -> float:
	return float((f.get("pericias", {}) as Dictionary).get(estacao, 0.0))


static func _treinar(p: Pessoa, estacao: String) -> void:
	var pe: Dictionary = p.ficha.get("pericias", {})
	var v := float(pe.get(estacao, 0.0))
	pe[estacao] = snappedf(v + 0.3 / (1.0 + v * 0.15), 0.01)
	p.ficha["pericias"] = pe
	Evolucao.treinar(p, "forca", 0.3)
	Evolucao.treinar(p, "percepcao", 0.2)


static func qualidade_feita(p: Pessoa, per: float, r: Dictionary) -> float:
	var base := 0.75 + per * 0.04 + p.atributos.valor("percepcao") / 150.0 + float(r.get("bonus_qualidade", 0.0))
	return snappedf(clampf(base + randf_range(-0.12, 0.12), 0.6, 1.5), 0.01)


static func nome_qualidade(q: float) -> String:
	for par: Array in QUALIDADES:
		if q < float(par[0]):
			return str(par[1])
	return "Obra-prima"


# ---------------------------------------------------------------- desmontar

## Receita de desmontar um item: volta metade do que gastou para fazer (pelo
## menos 1 do principal). O item pode dizer "desmonta": [{id, qtd}].
static func desmontar(item_id: String) -> Dictionary:
	var d := Inventario.item(item_id)
	var volta: Array = []
	var estacao := "fabricar"
	if d.has("desmonta"):
		volta = (d["desmonta"] as Array).duplicate(true)
	else:
		for rc: Dictionary in Registro.todos("receitas"):
			var s: Dictionary = rc.get("saida", {})
			if str(s.get("id", "")) != item_id or str(rc.get("tipo", "")) == "desmontar":
				continue
			estacao = str(rc.get("estacao", "fabricar"))
			var n := maxi(1, int(s.get("qtd", 1)))
			for e: Dictionary in rc.get("entradas", []):
				if not e.has("id"):
					continue
				var q := int(floor(int(e.get("qtd", 1)) * 0.5 / n))
				if q > 0:
					volta.append({"id": str(e["id"]), "qtd": q})
			if volta.is_empty() and not (rc.get("entradas", []) as Array).is_empty() and (rc["entradas"][0] as Dictionary).has("id"):
				volta.append({"id": str(rc["entradas"][0]["id"]), "qtd": 1})
			break
	if volta.is_empty():
		return {}
	var r := {"id": "desmontar:" + item_id, "nome": "Desmontar %s" % d.get("nome", item_id), "tipo": "desmontar", "estacao": estacao,
		"entradas": [{"id": item_id, "qtd": 1}], "minutos": 15, "saida": volta[0], "sem_qualidade": true}
	if volta.size() > 1:
		r["saidas"] = volta.slice(1)
	return r


## O que dá para desmontar nesta estação (o que a pessoa carrega).
static func desmontaveis(f: Dictionary, estacao: String) -> Array:
	var r: Array = []
	var vistos := {}
	for e: Dictionary in Inventario.lista(f):
		var id := str(e["id"])
		if vistos.has(id):
			continue
		vistos[id] = true
		var rd := desmontar(id)
		if not rd.is_empty() and str(rd["estacao"]) == estacao:
			r.append(rd)
	return r


# ---------------------------------------------------------------- experimentar

## Junta itens na estação: se é uma receita desta estação (mesmos itens), a
## pessoa aprende (se não sabia) e faz.
static func experimentar(p: Pessoa, estacao: String, ids: Array) -> String:
	var pedidos := {}
	for id: Variant in ids:
		pedidos[str(id)] = int(pedidos.get(str(id), 0)) + 1
	for r: Dictionary in Registro.todos("receitas"):
		if str(r.get("estacao", "")) != estacao:
			continue
		var ent: Array = r.get("entradas", [])
		var bate := ent.size() == pedidos.size()
		for e: Dictionary in ent:
			if not e.has("id") or not pedidos.has(str(e["id"])):
				bate = false
				break
		if not bate:
			continue
		var novo := aprender(p, str(r["id"]), "experimentar")
		var t := fazer(p, r)
		return ("Descobriu: %s! " % r.get("nome", "")) + t if novo else t
	return "Não deu em nada."


# ---------------------------------------------------------------- fogo

static func precisa_fogo(r: Dictionary) -> bool:
	return str(r.get("estacao", "")) in ESTACOES_FOGO and not bool(r.get("sem_fogo", false))


## Combustível da estação (forja, lareira): fica no estado da construção.
static func combustivel(est: Node3D) -> float:
	if not est is PecaConstrucao:
		return 100.0
	var pc := est as PecaConstrucao
	var e: Dictionary = pc.construcao.estado.get("combustivel", {})
	return float(e.get(str(pc.indice), 0.0))


static func por_lenha(p: Pessoa, est: Node3D) -> String:
	if not est is PecaConstrucao:
		return ""
	if not Inventario.tirar(p.ficha, "tora", 1):
		return "Precisa de uma tora."
	var pc := est as PecaConstrucao
	var e: Dictionary = pc.construcao.estado.get("combustivel", {})
	e[str(pc.indice)] = minf(100.0, float(e.get(str(pc.indice), 0.0)) + COMBUSTIVEL_TORA)
	pc.construcao.estado["combustivel"] = e
	if not pc.ligada:
		pc.construcao._ligar(pc.indice, true)
	return "O fogo pegou (%d%%)." % int(e[str(pc.indice)])


static func gastar_fogo(est: Node3D, quanto: float) -> void:
	if not est is PecaConstrucao:
		return
	var pc := est as PecaConstrucao
	var e: Dictionary = pc.construcao.estado.get("combustivel", {})
	e[str(pc.indice)] = maxf(0.0, float(e.get(str(pc.indice), 0.0)) - quanto)
	pc.construcao.estado["combustivel"] = e
	if float(e[str(pc.indice)]) <= 0.0 and pc.ligada:
		pc.construcao._ligar(pc.indice, false)


# ---------------------------------------------------------------- encantar

## Põe um encanto (Registro "encantos") na peça vestida num lugar. Um por peça.
static func encantar(p: Pessoa, slot: String, encanto: String) -> String:
	var en := Registro.obter("encantos", encanto)
	var eq: Dictionary = p.ficha.get("equip", {})
	if en.is_empty() or not eq.has(slot):
		return ""
	var d := Inventario.item(str(eq[slot]))
	var em := str(en.get("em", "arma"))
	if (em == "arma") != (slot == "arma"):
		return "Esse encanto é para %s." % ("arma" if em == "arma" else "armadura")
	for e: Dictionary in en.get("custo", []):
		if Inventario.quantos(p.ficha, str(e["id"])) < int(e.get("qtd", 1)):
			return "Faltam materiais."
	for e2: Dictionary in en.get("custo", []):
		Inventario.tirar(p.ficha, str(e2["id"]), int(e2.get("qtd", 1)))
	var est: Dictionary = p.ficha.get("equip_estado", {})
	var es: Dictionary = est.get(slot, {})
	es["encanto"] = encanto
	est[slot] = es
	p.ficha["equip_estado"] = est
	Inventario.aplicar(p)
	_treinar(p, "encantar")
	Barramento.emitir("encantou", {"alvo": str(p.ficha.get("id", "")), "slot": slot, "encanto": encanto})
	return "%s agora tem %s." % [d.get("nome", ""), en.get("nome", encanto)]
