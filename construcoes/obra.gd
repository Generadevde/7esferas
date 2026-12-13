class_name Obra
extends RefCounted
## Construir jogando (PLANO_100, parte 18). O jogador escolhe uma construção
## (os prefabs: cabana, casa, oficina…), põe no chão e ela vira uma obra em
## 3 fases: alicerce (fundação, piso, pilares), paredes (paredes, portas,
## janelas, vigas, escadas, andares de cima) e telhado e móveis. Cada fase
## se paga ao começar (o material das peças dela) e anda com trabalho: cada
## F na obra é um bloco de trabalho. Só as fases prontas aparecem; a
## construção fica do jogador. O chão não é mexido (moldar terreno é só no
## editor), então o lugar tem que ser plano o bastante.

const FASES := ["Alicerce", "Paredes", "Telhado e móveis"]
const ALICERCE := ["fundacao", "piso", "pilar", "tapete"]
const TELHADO := ["telhado", "telhado_plano", "empena", "empena_reta"]
## Material da peça -> [item, quanto por peça].
const CUSTO := {"madeira": ["tora", 0.5], "madeira_escura": ["tora", 0.5], "palha": ["palha", 1.0], "pedra": ["pedra_bruta", 1.0],
	"rocha": ["pedra_bruta", 1.0], "tijolo": ["pedra_bruta", 1.0], "ferro": ["lingote_ferro", 0.25], "tecido": ["tecido", 0.5],
	"tecido_claro": ["tecido", 0.5]}
## Segundos de trabalho por peça; cada F dá um bloco.
const SEG_POR_PECA := 2.0
const BLOCO := 4.0
## Prefabs que não se constroem jogando.
const FORA := ["ruina", "acampamento", "caverna"]


static func fase_da_peca(pd: Dictionary) -> int:
	var m := str(pd.get("m", ""))
	var y := float((pd.get("p", [0, 0, 0]) as Array)[1])
	if m in TELHADO:
		return 2
	if m in ALICERCE and y < 1.2:
		return 0
	var mod := Registro.obter("modulos", m) if Registro.existe("modulos", m) else {}
	if str(mod.get("categoria", "")) in ["movel", "trabalho", "decoracao", "mecanismo"]:
		return 2
	return 1


static func _material(pd: Dictionary) -> String:
	var mod := Registro.obter("modulos", str(pd.get("m", ""))) if Registro.existe("modulos", str(pd.get("m", ""))) else {}
	return str(pd.get("mat", mod.get("material", "madeira")))


## O custo de cada fase: [{item: qtd}, {…}, {…}] (arredondado para cima).
static func custo_fases(pecas: Array) -> Array:
	var r: Array = [{}, {}, {}]
	var soma: Array = [{}, {}, {}]
	for pd: Dictionary in pecas:
		if str(pd.get("m", "")) == "":
			continue
		var c: Array = CUSTO.get(_material(pd), [])
		if c.is_empty():
			continue
		var f := fase_da_peca(pd)
		soma[f][c[0]] = float(soma[f].get(c[0], 0.0)) + float(c[1])
	for f2 in 3:
		for it: String in soma[f2]:
			r[f2][it] = int(ceil(float(soma[f2][it])))
	return r


static func custo_total(pecas: Array) -> Dictionary:
	var t := {}
	for fc: Dictionary in custo_fases(pecas):
		for it: String in fc:
			t[it] = int(t.get(it, 0)) + int(fc[it])
	return t


static func texto_custo(c: Dictionary) -> String:
	var l: Array = []
	for it: String in c:
		l.append("%d %s" % [int(c[it]), str(Registro.obter("itens", it).get("nome", it)).to_lower()])
	return ", ".join(l) if not l.is_empty() else "nada"


## Prefabs que dá para construir jogando.
static func prefabs() -> Array:
	return Registro.todos("prefabs").filter(func(p: Dictionary) -> bool:
		return not str(p["id"]) in FORA and (p.get("pecas", []) as Array).size() >= 2)


## O lugar serve? (dentro do mundo, fora da água, plano o bastante e sem
## outra construção em cima). Devolve "" ou o motivo.
static func lugar_ok(m: Mundo, pref: Dictionary, pos: Vector3, giro: float) -> String:
	var t := Construcao.transform_base_de({"pos": [pos.x, pos.y, pos.z], "r": giro})
	var hs: Array = []
	for pd: Dictionary in pref.get("pecas", []):
		if not str(pd.get("m", "")) in ["fundacao", "piso"]:
			continue
		var p: Array = pd.get("p", [0, 0, 0])
		if float(p[1]) > 1.2:
			continue
		var w := t * Vector3(float(p[0]), 0, float(p[2]))
		if not m.dados.dentro(w.x, w.z):
			return "Fora do mundo."
		var h := m.altura(w.x, w.z)
		if m.nivel_agua(w.x, w.z) > h - 0.2:
			return "Tem água aí."
		# cada peça de chão ocupa uns 2 × 2 m
		var quadrado := Rect2(Vector2(w.x, w.z) - Vector2(1, 1), Vector2(2, 2))
		for r: Rect2 in Navegacao.pegadas(m):
			if r.grow(-0.5).intersects(quadrado):
				return "Já tem uma construção aí."
		hs.append(h)
	if hs.is_empty():
		return ""
	var mn: float = hs.min()
	var mx: float = hs.max()
	if mx - mn > 1.2:
		return "O chão é inclinado demais (%.1f m de diferença). Procure um lugar mais plano." % (mx - mn)
	return ""


## Começa a obra: registra a construção com a fase 0 por fazer.
static func comecar(m: Mundo, pref: Dictionary, pos: Vector3, giro: float, dono: Dictionary) -> String:
	var id := Registro.novo_id("construcoes", "%s de %s" % [str(pref.get("nome", "obra")), str(dono.get("nome", ""))])
	var hs: Array = []
	var t := Construcao.transform_base_de({"pos": [pos.x, 0, pos.z], "r": giro})
	for pd: Dictionary in pref.get("pecas", []):
		if str(pd.get("m", "")) in ["fundacao", "piso"] and float((pd.get("p", [0, 0, 0]) as Array)[1]) < 1.2:
			var w := t * Vector3(float(pd["p"][0]), 0, float(pd["p"][2]))
			hs.append(m.altura(w.x, w.z))
	# a fundação fica na altura do ponto mais alto (o resto se enterra)
	var y: float = hs.max() if not hs.is_empty() else m.altura(pos.x, pos.z)
	var d := Construcao.de_prefab(pref, id, Vector3(pos.x, y, pos.z), giro)
	d["dono"] = str(dono.get("id", ""))
	d["nome"] = str(pref.get("nome", ""))
	d["obra"] = {"fase": 0, "trabalho": 0.0, "pago": -1}
	Registro.registrar("construcoes", d, true)
	Barramento.emitir("obra_comecou", {"construcao": id, "origem": str(dono.get("id", "")), "posicao": Vector3(pos.x, y, pos.z)})
	return id


static func em_obra(d: Dictionary) -> bool:
	return d.has("obra")


## Quanto falta da fase (0..1) e o tempo dela.
static func progresso(d: Dictionary) -> float:
	var o: Dictionary = d.get("obra", {})
	if o.is_empty():
		return 1.0
	return clampf(float(o.get("trabalho", 0.0)) / maxf(1.0, tempo_fase(d, int(o["fase"]))), 0.0, 1.0)


static func tempo_fase(d: Dictionary, f: int) -> float:
	var n := 0
	for pd: Dictionary in d.get("pecas", []):
		if str(pd.get("m", "")) != "" and fase_da_peca(pd) == f:
			n += 1
	return maxf(BLOCO, n * SEG_POR_PECA)


## Um bloco de trabalho de quem está na obra. Paga a fase se ainda não pagou.
## Devolve o texto do aviso.
static func trabalhar(quem: Pessoa, cid: String, bloco := BLOCO) -> String:
	if not Registro.existe("construcoes", cid):
		return "Essa obra não existe mais."
	var d := Registro.obter("construcoes", cid).duplicate(true)
	if not em_obra(d):
		return "Já está pronta."
	var o: Dictionary = d["obra"]
	var f := int(o["fase"])
	if int(o.get("pago", -1)) < f:
		var custo: Dictionary = custo_fases(d["pecas"])[f]
		var falta := {}
		for it: String in custo:
			var tem := Inventario.quantos(quem.ficha, it)
			if tem < int(custo[it]):
				falta[it] = int(custo[it]) - tem
		if not falta.is_empty():
			return "Para %s faltam: %s." % [FASES[f].to_lower(), texto_custo(falta)]
		for it2: String in custo:
			Inventario.tirar(quem.ficha, it2, int(custo[it2]))
		o["pago"] = f
	# força ajuda um pouco
	var forca := float(quem.atributos.valor("forca")) if quem.atributos else 10.0
	o["trabalho"] = float(o.get("trabalho", 0.0)) + bloco * clampf(forca / 10.0, 0.6, 2.0)
	var msg := ""
	if float(o["trabalho"]) >= tempo_fase(d, f):
		o["fase"] = f + 1
		o["trabalho"] = 0.0
		if int(o["fase"]) >= FASES.size():
			d.erase("obra")
			msg = "%s pronta!" % str(d.get("nome", "A construção"))
			Barramento.emitir("obra_pronta", {"construcao": cid, "origem": str(quem.ficha.get("id", "")), "posicao": quem.global_position})
		else:
			msg = "%s feito. Agora: %s." % [FASES[f], FASES[int(o["fase"])].to_lower()]
	else:
		msg = "%s: %d%%" % [FASES[f], int(progresso(d) * 100.0)]
	Evolucao.treinar(quem, "forca", 0.15)
	Registro.registrar("construcoes", d, true)
	return msg
