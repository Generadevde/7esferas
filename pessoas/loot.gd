class_name Loot
extends RefCounted
## Tabelas de loot (Registro "loot", ITENS 06). Uma tabela tem:
##   rolagens   quantas vezes sorteia (número ou [mín, máx])
##   ouro       [mín, máx] e chance_ouro
##   garantidos entradas que sempre vêm (uma vez cada)
##   itens      entradas sorteadas
##   sorte      puxa o sorteio para as raridades maiores (chefe)
##   max_itens  teto de entradas no resultado
## Cada entrada é uma destas:
##   {"id": item}            um item
##   {"de": {filtro}}        um item qualquer que passe no filtro (raridade,
##                           tipo, material, slot, etiqueta)
##   {"tabela": outra}       sorteia outra tabela
##   {"nada": true}          não vem nada (só com peso)
## e pode ter: peso (sorteio por peso; sem peso vale "chance" sozinha, a cada
## rolagem), qtd [mín, máx] ou qtd_pesos {qtd: peso} (chance de quantidade
## separada), condicao {bioma, noite, dia, nivel_min, nivel_max, reino,
## esfera, inimigo…}, grupo (só um do grupo vem), limite (no máximo n vezes
## nesta vez), unico (uma vez no mundo inteiro). Item com "unico" na
## definição também é uma vez só no mundo (relíquia).

const MAX_PROFUNDIDADE := 4

## Itens únicos que já saíram neste mundo (vai para o save).
static var unicos: Dictionary = {}


static func rolar(tabela: String, rng: RandomNumberGenerator, ctx := {}) -> Dictionary:
	var r := {"itens": [], "ouro": 0}
	var estado := {"grupos": {}, "limites": {}, "unicos": ctx.get("_unicos", unicos), "simular": bool(ctx.get("_simular", false))}
	_rolar_em(tabela, rng, ctx, r, estado, 0)
	r["itens"] = juntar(r["itens"])
	return r


static func _rolar_em(tabela: String, rng: RandomNumberGenerator, ctx: Dictionary, r: Dictionary, estado: Dictionary, prof: int) -> void:
	if prof > MAX_PROFUNDIDADE or not Registro.existe("loot", tabela):
		return
	var t := Registro.obter("loot", tabela)
	var o: Array = t.get("ouro", [0, 0])
	if rng.randf() < float(t.get("chance_ouro", 1.0)):
		r["ouro"] = int(r["ouro"]) + rng.randi_range(int(o[0]), int(o[1]))
	var sorte := float(t.get("sorte", 0.0)) + float(ctx.get("sorte", 0.0))
	for g: Dictionary in t.get("garantidos", []):
		_dar(g, rng, ctx, r, estado, prof, tabela)
	var rol: Variant = t.get("rolagens", 1)
	var n := rng.randi_range(int(rol[0]), int(rol[1])) if rol is Array else int(rol)
	var entradas: Array = t.get("itens", [])
	var max_itens := int(t.get("max_itens", 0))
	for k in n:
		# as de chance: cada uma tenta sozinha
		for e: Dictionary in entradas:
			if e.has("peso") or not e.has("chance"):
				continue
			if not _pode(e, ctx, estado, tabela):
				continue
			if rng.randf() < float(e.get("chance", 0.0)):
				_dar(e, rng, ctx, r, estado, prof, tabela)
		# as de peso: sorteia uma
		var validas: Array = []
		var total := 0.0
		for e2: Dictionary in entradas:
			if not e2.has("peso") or not _pode(e2, ctx, estado, tabela):
				continue
			var p := float(e2["peso"]) * _fator_sorte(e2, sorte)
			if p <= 0.0:
				continue
			validas.append([e2, p])
			total += p
		if total > 0.0:
			var x := rng.randf() * total
			for par: Array in validas:
				x -= float(par[1])
				if x <= 0.0:
					_dar(par[0], rng, ctx, r, estado, prof, tabela)
					break
		if max_itens > 0 and (r["itens"] as Array).size() >= max_itens:
			break


## Raridade maior pesa mais quando há sorte (chefe, bênção).
static func _fator_sorte(e: Dictionary, sorte: float) -> float:
	if sorte <= 0.0:
		return 1.0
	var ordem := 0
	if e.has("id"):
		ordem = Raridade.ordem(str(e["id"]))
	elif e.has("de"):
		ordem = int(Raridade.de_id(str((e["de"] as Dictionary).get("raridade", "comum"))).get("ordem", 0))
	return 1.0 + sorte * 0.5 * ordem


static func _chave(e: Dictionary, tabela: String) -> String:
	return "%s|%s" % [tabela, str(e.get("id", e.get("tabela", e.get("de", "nada"))))]


## A entrada pode sair agora? (condição, grupo, limite, única)
static func _pode(e: Dictionary, ctx: Dictionary, estado: Dictionary, tabela: String) -> bool:
	if not condicao_ok(e.get("condicao", {}), ctx):
		return false
	var g := str(e.get("grupo", ""))
	if g != "" and (estado["grupos"] as Dictionary).has(tabela + "|" + g):
		return false
	var lim := int(e.get("limite", 0))
	if lim > 0 and int((estado["limites"] as Dictionary).get(_chave(e, tabela), 0)) >= lim:
		return false
	if e.has("id") and _e_unico(str(e["id"]), e) and (estado["unicos"] as Dictionary).has(str(e["id"])):
		return false
	return true


static func _e_unico(id: String, e := {}) -> bool:
	return bool(e.get("unico", false)) or bool(Inventario.item(id).get("unico", false))


## Condições de uma entrada contra o contexto (onde, quando, quem).
static func condicao_ok(c: Dictionary, ctx: Dictionary) -> bool:
	for k: String in c:
		var v: Variant = c[k]
		match k:
			"nivel_min":
				if int(ctx.get("nivel", 1)) < int(v):
					return false
			"nivel_max":
				if int(ctx.get("nivel", 1)) > int(v):
					return false
			"noite":
				if bool(ctx.get("noite", false)) != bool(v):
					return false
			"dia":
				if bool(ctx.get("noite", false)) == bool(v):
					return false
			"chance":
				if randf() >= float(v):
					return false
			_:
				if not ctx.has(k):
					return false
				if v is Array:
					if not (v as Array).has(ctx[k]):
						return false
				elif str(ctx[k]) != str(v):
					return false
	return true


static func _dar(e: Dictionary, rng: RandomNumberGenerator, ctx: Dictionary, r: Dictionary, estado: Dictionary, prof: int, tabela: String) -> void:
	if bool(e.get("nada", false)):
		return
	var g := str(e.get("grupo", ""))
	if g != "":
		estado["grupos"][tabela + "|" + g] = true
	var ch := _chave(e, tabela)
	estado["limites"][ch] = int((estado["limites"] as Dictionary).get(ch, 0)) + 1
	if e.has("tabela"):
		_rolar_em(str(e["tabela"]), rng, ctx, r, estado, prof + 1)
		return
	var id := ""
	if e.has("id"):
		id = str(e["id"])
	elif e.has("de"):
		id = sortear_item(e["de"], rng, estado["unicos"])
	if id == "" or Inventario.item(id).is_empty():
		return
	var qtd := quantidade(e, rng)
	if _e_unico(id, e):
		if (estado["unicos"] as Dictionary).has(id):
			return
		estado["unicos"][id] = true
		qtd = 1
	var entrada := {"id": id, "qtd": qtd}
	if ctx.has("variar") and ctx["variar"] is Callable:
		entrada = (ctx["variar"] as Callable).call(entrada, rng)
	elif not bool(ctx.get("sem_variar", false)) and Inventario.item(id).has("slot"):
		# equipamento que cai é cada um de um jeito (Aleatoriedade)
		for k in qtd:
			(r["itens"] as Array).append(Sorte.variar({"id": id, "qtd": 1}, rng))
		return
	(r["itens"] as Array).append(entrada)


## Quantidade: [mín, máx] por igual, ou qtd_pesos {"1": 60, "3": 10} (separada da chance).
static func quantidade(e: Dictionary, rng: RandomNumberGenerator) -> int:
	if e.has("qtd_pesos"):
		var qp: Dictionary = e["qtd_pesos"]
		var total := 0.0
		for k: String in qp:
			total += float(qp[k])
		var x := rng.randf() * total
		for k2: String in qp:
			x -= float(qp[k2])
			if x <= 0.0:
				return maxi(1, int(k2))
		return 1
	var q: Variant = e.get("qtd", [1, 1])
	if q is Array:
		return rng.randi_range(int(q[0]), int(q[1]))
	return maxi(1, int(q))


## Um item qualquer que passe no filtro (raridade, tipo, material, slot, etiqueta, conjunto).
static func sortear_item(filtro: Dictionary, rng: RandomNumberGenerator, ja_unicos := {}) -> String:
	var lista := itens_do_filtro(filtro).filter(func(id: String) -> bool:
		return not (_e_unico(id) and ja_unicos.has(id)))
	if lista.is_empty():
		return ""
	return str(lista[rng.randi() % lista.size()])


static func itens_do_filtro(filtro: Dictionary) -> Array:
	var r: Array = []
	var ids: Array = Registro.todos("itens").map(func(d: Dictionary) -> String: return str(d["id"]))
	ids.sort()
	for id: String in ids:
		var d := Inventario.item(id)
		var ok := true
		for k: String in filtro:
			var v: Variant = filtro[k]
			var dv: Variant = str(d.get("raridade", "comum")) if k == "raridade" else d.get(k, null)
			if k == "etiqueta":
				ok = (d.get("etiquetas", []) as Array).has(v)
			elif v is Array:
				ok = (v as Array).has(dv)
			else:
				ok = dv != null and str(dv) == str(v)
			if not ok:
				break
		if ok:
			r.append(id)
	return r


## Junta entradas iguais (mesmo item, sem estado próprio) numa pilha só.
static func juntar(itens: Array) -> Array:
	var r: Array = []
	for e: Dictionary in itens:
		var juntou := false
		if e.size() == 2:
			for x: Dictionary in r:
				if x.size() == 2 and str(x["id"]) == str(e["id"]):
					x["qtd"] = int(x["qtd"]) + int(e["qtd"])
					juntou = true
					break
		if not juntou:
			r.append(e.duplicate(true))
	return r


# ---------------------------------------------------------------- prévia e simulação

## Simula a tabela n vezes com uma semente fixa, sem mexer no mundo (os únicos
## da simulação ficam à parte). Devolve, por item: chance de vir ao menos um e
## média de quantidade; e ouro médio e chance de vir vazio.
static func simular(tabela: String, n := 2000, semente := 12345, ctx := {}) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = semente
	var vezes := {}
	var soma := {}
	var ouro := 0.0
	var vazios := 0
	for i in n:
		var c := ctx.duplicate()
		c["_unicos"] = {}
		c["_simular"] = true
		var l := rolar(tabela, rng, c)
		ouro += float(l["ouro"])
		if (l["itens"] as Array).is_empty():
			vazios += 1
		var visto := {}
		for e: Dictionary in l["itens"]:
			var id := str(e["id"])
			soma[id] = float(soma.get(id, 0.0)) + float(e["qtd"])
			visto[id] = true
		for id2: String in visto:
			vezes[id2] = int(vezes.get(id2, 0)) + 1
	var itens := {}
	for id3: String in vezes:
		itens[id3] = {"chance": float(vezes[id3]) / n, "media": float(soma[id3]) / n}
	return {"itens": itens, "ouro_medio": ouro / n, "vazio": float(vazios) / n, "n": n, "semente": semente}


## Chance de cada item aparecer ao menos uma vez (para o editor). Tabela só de
## chances: conta exata; com pesos, grupos ou condições: simulação.
static func previa(tabela: String, ctx := {}) -> Dictionary:
	var t := Registro.obter("loot", tabela) if Registro.existe("loot", tabela) else {}
	var simples := not t.has("garantidos") and not (t.get("rolagens", 1) is Array)
	for it: Dictionary in t.get("itens", []):
		if not it.has("id") or it.has("peso") or it.has("condicao") or it.has("grupo") or it.has("limite") or _e_unico(str(it.get("id", "")), it):
			simples = false
	var r := {}
	if simples:
		var n := int(t.get("rolagens", 1))
		for it2: Dictionary in t.get("itens", []):
			r[str(it2["id"])] = 1.0 - pow(1.0 - float(it2.get("chance", 0.0)), n)
		return r
	var s := simular(tabela, 3000, 12345, ctx)
	for id: String in s["itens"]:
		r[id] = float(s["itens"][id]["chance"])
	return r


# ---------------------------------------------------------------- quem cai

## Tabela de quem morreu: a dele (ficha "loot"), chefe, bandido, soldado,
## guarda, comerciante, viajante ou a comum.
static func tabela_de(f: Dictionary) -> String:
	var propria := str(f.get("loot", ""))
	if propria != "" and Registro.existe("loot", propria):
		return propria
	if bool(f.get("chefe", false)):
		return "chefe"
	if bool(f.get("fora_da_lei", false)) or str(f.get("acampamento", "")) != "":
		return "bandido"
	var prof := str(f.get("profissao", ""))
	if prof in ["soldado", "guarda", "comerciante"] and Registro.existe("loot", prof):
		return prof
	if str(f.get("casa", "")) == "" and prof in ["aventureiro", "sem_oficio", ""]:
		return "viajante"
	return "pessoa_comum"


## Contexto do lugar e da hora para as condições.
static func contexto(m: Node, onde: Vector3, extra := {}) -> Dictionary:
	var h := Relogio.hora()
	var c := {"noite": h < 6.0 or h >= 19.0}
	if m is Mundo and (m as Mundo).dados:
		c["bioma"] = str((m as Mundo).dados.bioma_em(onde.x, onde.z).get("id", ""))
	c.merge(extra, true)
	return c


# ---------------------------------------------------------------- entregar

static func entregar(f: Dictionary, l: Dictionary) -> Array:
	var sobrou: Array = []
	Inventario.mudar_ouro(f, int(l.get("ouro", 0)))
	for it: Dictionary in l.get("itens", []):
		var s := Inventario.dar_entrada(f, it)
		if s > 0:
			var resto: Dictionary = it.duplicate(true)
			resto["qtd"] = s
			sobrou.append(resto)
	return sobrou


static func texto(l: Dictionary) -> String:
	var partes: Array = []
	if int(l.get("ouro", 0)) > 0:
		partes.append("%d de ouro" % int(l["ouro"]))
	for it: Dictionary in l.get("itens", []):
		partes.append("%d× %s" % [int(it["qtd"]), Inventario.item(str(it["id"])).get("nome", it["id"])])
	return ", ".join(partes) if not partes.is_empty() else "nada"


## Só coisas comuns (sem equipamento): pega direto, sem abrir a tela de saque.
static func so_comum(l: Dictionary) -> bool:
	for it: Dictionary in l.get("itens", []):
		var d := Inventario.item(str(it["id"]))
		if Raridade.ordem(d) > 0 or d.has("slot"):
			return false
	return true
