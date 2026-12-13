class_name Equipamento
extends RefCounted
## Regras do que se veste (jogador e NPC iguais, ITENS 04): defesa por tipo
## de dano, absorção, impacto, clima, peso e mobilidade, ruído, durabilidade,
## conjuntos (bônus por quantidade de peças, material, etiqueta ou esfera),
## encaixes de gemas e runas com regra de acúmulo, compatibilidade com o corpo
## e a comparação de trocas.
##
## Tudo sai de `resumo(ficha)`, que só lê dados: a mesma conta serve para
## aplicar no corpo (Inventario.aplicar) e para comparar antes de trocar.
##
## Campos de item que este módulo lê (todos opcionais):
##   material, defesas {tipo: %}, absorcao, impacto (% menos empurrão),
##   clima {frio, calor} (0..1 cada), peso, ruido, durabilidade, conjunto,
##   etiquetas [], encaixes (quantos), compativel [espécies], cosmetico,
##   atributos {somar}, atributos_mult {multiplicar}, marca, esfera.
## Gema/runa: encaixe {atributos, atributos_mult, defesas, absorcao, impacto,
##   regra, limite, grupo, em [tipos de item onde cabe]}.
## Estado de cada peça vestida: ficha.equip_estado[slot] = {dur, encaixes[]}.

const TIPOS_DANO := ["corte", "impacto", "perfura", "fogo", "gelo", "raio",
	"energia", "materia", "vida", "ancestralidade", "peculiaridade", "espaco", "tempo"]
const NOMES_DANO := {"corte": "Corte", "impacto": "Impacto", "perfura": "Perfuração", "fogo": "Fogo", "gelo": "Gelo",
	"raio": "Raio", "energia": "Energia", "materia": "Matéria", "vida": "Vida", "ancestralidade": "Ancestralidade",
	"peculiaridade": "Peculiaridade", "espaco": "Espaço", "tempo": "Tempo"}
const REGRAS := ["somar", "multiplicar", "maior", "substituir", "limitar", "nao_acumular"]
const NOMES_REGRA := {"somar": "Soma com as outras", "multiplicar": "Multiplica", "maior": "Só a maior vale",
	"substituir": "A última substitui", "limitar": "Soma até o limite", "nao_acumular": "Não acumula (só uma vale)"}
const CRITERIOS := ["conjunto", "material", "etiqueta", "esfera"]
## Efeitos especiais que uma peça pode ter (campo "especiais").
const ESPECIAIS := {"imagem_residual": "Deixa uma imagem residual ao esquivar (ela leva o próximo golpe)"}
## Defesa por tipo vira porcentagem; nunca passa disso.
const DEF_MAX := 80.0
const DEF_MIN := -60.0
## Material de conserto e quanto custa a peça inteira (por material).
const CONSERTO := {"tecido": ["tecido", 2], "couro": ["couro", 2], "ferro": ["lingote_ferro", 2], "aco": ["lingote_ferro", 3],
	"madeira": ["tora", 1], "osso": ["couro", 1], "escama": ["couro", 3], "cristal": ["ouro_pepita", 1]}
## Onde se conserta cada material (função da estação, como nas receitas).
const ESTACAO_CONSERTO := {"ferro": "fabricar", "aco": "fabricar", "escama": "fabricar", "cristal": "fabricar"}


# ---------------------------------------------------------------- resumo

## Soma tudo o que está vestido. `troca` simula uma troca antes de fazer:
## {"slot", "id", "estado"} veste; {"slot"} sem id tira. `forca` decide quanto
## peso a pessoa aguenta sem perder mobilidade.
static func resumo(f: Dictionary, troca := {}, forca := 10.0) -> Dictionary:
	var eq: Dictionary = (f.get("equip", {}) as Dictionary).duplicate()
	var est: Dictionary = (f.get("equip_estado", {}) as Dictionary).duplicate(true)
	if not troca.is_empty():
		var s := str(troca.get("slot", ""))
		if troca.has("id"):
			eq[s] = str(troca["id"])
			est[s] = (troca.get("estado", {}) as Dictionary).duplicate(true)
		else:
			eq.erase(s)
			est.erase(s)
	var r := {"atributos": {}, "mult": {}, "defesas": {}, "absorcao": 0.0, "impacto": 0.0, "clima": {"frio": 0.0, "calor": 0.0},
		"peso": 0.0, "ruido": 0.0, "marcas": [], "conjuntos": [], "quebrados": [], "pecas": 0, "especiais": []}
	var ativos: Array = []    # [slot, def] das peças que valem
	for slot: String in eq:
		var d := Inventario.item(str(eq[slot]))
		if d.is_empty():
			continue
		r["peso"] = float(r["peso"]) + float(d.get("peso", 0.0))
		if quebrado_def(d, est.get(slot, {})):
			(r["quebrados"] as Array).append(slot)
			continue
		ativos.append([slot, d])
		# qualidade de quem fez (ITENS 06) e encanto da peça
		var q := float((est.get(slot, {}) as Dictionary).get("qualidade", 1.0))
		_somar(r, d, q)
		r["ruido"] = float(r["ruido"]) - float(d.get("ruido", 0.0)) * (q - 1.0)
		var enc := str((est.get(slot, {}) as Dictionary).get("encanto", ""))
		if enc != "" and Registro.existe("encantos", enc):
			_somar(r, Registro.obter("encantos", enc))
		var bon: Dictionary = (est.get(slot, {}) as Dictionary).get("bonus", {})
		if not bon.is_empty():
			_somar(r, {"atributos": bon})
		for es: Variant in d.get("especiais", []):
			if not (r["especiais"] as Array).has(str(es)):
				(r["especiais"] as Array).append(str(es))
		var m := str(d.get("marca", ""))
		if m != "":
			(r["marcas"] as Array).append({"magia": m, "fonte": "item:" + str(d["id"])})
	r["pecas"] = ativos.size()
	_encaixes(r, ativos, est)
	_conjuntos(r, ativos)
	var limite := 6.0 + forca * 0.6
	var excesso := maxf(0.0, float(r["peso"]) - limite)
	r["limite_peso"] = limite
	r["mobilidade"] = clampf(1.0 - excesso * 0.03, 0.6, 1.0)
	r["custo_esquiva"] = 1.0 + excesso * 0.05
	r["notado"] = clampf(1.0 + float(r["ruido"]) * 0.025, 0.7, 1.6)
	for k: String in (r["defesas"] as Dictionary):
		r["defesas"][k] = clampf(float(r["defesas"][k]), DEF_MIN, DEF_MAX)
	r["impacto"] = clampf(float(r["impacto"]), 0.0, 80.0)
	return r


## Põe os números de uma peça (ou de um nível de conjunto, ou de uma gema).
static func _somar(r: Dictionary, d: Dictionary, fator := 1.0) -> void:
	for k: String in (d.get("atributos", {}) as Dictionary):
		r["atributos"][k] = float(r["atributos"].get(k, 0.0)) + float(d["atributos"][k]) * fator
	for k2: String in (d.get("atributos_mult", {}) as Dictionary):
		r["mult"][k2] = float(r["mult"].get(k2, 1.0)) * float(d["atributos_mult"][k2])
	for t: String in (d.get("defesas", {}) as Dictionary):
		r["defesas"][t] = float(r["defesas"].get(t, 0.0)) + float(d["defesas"][t]) * fator
	r["absorcao"] = float(r["absorcao"]) + float(d.get("absorcao", 0.0)) * fator
	r["impacto"] = float(r["impacto"]) + float(d.get("impacto", 0.0)) * fator
	r["ruido"] = float(r["ruido"]) + float(d.get("ruido", 0.0)) * fator
	for c: String in (d.get("clima", {}) as Dictionary):
		r["clima"][c] = float(r["clima"].get(c, 0.0)) + float(d["clima"][c]) * fator


## Gemas e runas: agrupa por grupo e aplica a regra de acúmulo de cada grupo.
static func _encaixes(r: Dictionary, ativos: Array, est: Dictionary) -> void:
	var grupos := {}     # grupo -> [def do encaixe, …] na ordem dos slots
	var regra_de := {}
	for par: Array in ativos:
		for gid: Variant in (est.get(str(par[0]), {}) as Dictionary).get("encaixes", []):
			var g := Inventario.item(str(gid))
			var en: Dictionary = g.get("encaixe", {})
			if en.is_empty():
				continue
			var grupo := str(en.get("grupo", g["id"]))
			if not grupos.has(grupo):
				grupos[grupo] = []
			(grupos[grupo] as Array).append(en)
			regra_de[grupo] = en
	for grupo: String in grupos:
		var l: Array = grupos[grupo]
		var en0: Dictionary = regra_de[grupo]
		match str(en0.get("regra", "somar")):
			"maior":
				var melhor: Dictionary = l[0]
				for e: Dictionary in l:
					if _peso_encaixe(e) > _peso_encaixe(melhor):
						melhor = e
				_somar(r, melhor)
			"substituir":
				_somar(r, l[l.size() - 1])
			"nao_acumular":
				_somar(r, l[0])
			"limitar":
				var tmp := {"atributos": {}, "mult": {}, "defesas": {}, "absorcao": 0.0, "impacto": 0.0, "clima": {}, "ruido": 0.0}
				for e2: Dictionary in l:
					_somar(tmp, e2)
				var lim := float(en0.get("limite", 999.0))
				for k: String in (tmp["atributos"] as Dictionary):
					tmp["atributos"][k] = minf(float(tmp["atributos"][k]), lim)
				for t: String in (tmp["defesas"] as Dictionary):
					tmp["defesas"][t] = minf(float(tmp["defesas"][t]), lim)
				tmp["absorcao"] = minf(float(tmp["absorcao"]), lim)
				tmp["impacto"] = minf(float(tmp["impacto"]), lim)
				_somar(r, {"atributos": tmp["atributos"], "atributos_mult": tmp["mult"], "defesas": tmp["defesas"],
					"absorcao": tmp["absorcao"], "impacto": tmp["impacto"]})
			_:   # somar e multiplicar: cada uma conta (multiplicar usa atributos_mult)
				for e3: Dictionary in l:
					_somar(r, e3)


static func _peso_encaixe(e: Dictionary) -> float:
	var s := 0.0
	for k: String in (e.get("atributos", {}) as Dictionary):
		s += absf(float(e["atributos"][k]))
	for t: String in (e.get("defesas", {}) as Dictionary):
		s += absf(float(e["defesas"][t])) * 0.3
	for k2: String in (e.get("atributos_mult", {}) as Dictionary):
		s += absf(float(e["atributos_mult"][k2]) - 1.0) * 20.0
	return s + float(e.get("absorcao", 0.0)) + float(e.get("impacto", 0.0)) * 0.2


## Conjuntos (Registro "conjuntos"): conta as peças que batem com o critério e
## liga os níveis alcançados.
static func _conjuntos(r: Dictionary, ativos: Array) -> void:
	for c: Dictionary in Registro.todos("conjuntos"):
		var n := 0
		for par: Array in ativos:
			var d: Dictionary = par[1]
			if not bool(d.get("cosmetico", false)) and bate(d, c):
				n += 1
		var niveis: Array = (c.get("niveis", []) as Array).duplicate()
		niveis.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a.get("pecas", 0)) < int(b.get("pecas", 0)))
		var total := int(c.get("total", 0))
		if total <= 0 and not niveis.is_empty():
			total = int(niveis[niveis.size() - 1].get("pecas", 0))
		var ligados: Array = []
		for nv: Dictionary in niveis:
			if n >= int(nv.get("pecas", 99)):
				ligados.append(int(nv["pecas"]))
				_somar(r, nv)
				var m := str(nv.get("marca", ""))
				if m != "":
					(r["marcas"] as Array).append({"magia": m, "fonte": "conjunto:" + str(c["id"])})
		if n > 0:
			(r["conjuntos"] as Array).append({"id": str(c["id"]), "nome": str(c.get("nome", c["id"])), "tem": n, "total": total, "ligados": ligados})


static func bate(d: Dictionary, c: Dictionary) -> bool:
	var cr: Dictionary = c.get("criterio", {"campo": "conjunto", "valor": c.get("id", "")})
	var v := str(cr.get("valor", ""))
	match str(cr.get("campo", "conjunto")):
		"material":
			return str(d.get("material", "")) == v
		"etiqueta":
			return (d.get("etiquetas", []) as Array).has(v)
		"esfera":
			return str(d.get("esfera", "")) == v
		_:
			return str(d.get("conjunto", "")) == v


# ---------------------------------------------------------------- em combate

## O tipo de dano de um golpe: o que veio marcado, o da arma, ou impacto.
static func tipo_do_golpe(info: Dictionary) -> String:
	var t := str(info.get("tipo_dano", ""))
	if t != "":
		return t
	if bool(info.get("magia", false)):
		return "energia"
	var de: Variant = info.get("de")
	if de is Pessoa and is_instance_valid(de) and str(info.get("tipo", "")) == "soco":
		var a := Inventario.arma(de as Pessoa)
		if not a.is_empty():
			return str((a.get("ataque", {}) as Dictionary).get("tipo", "impacto"))
	return "impacto"


## Tipo de dano de uma peça de magia: o que o autor marcou, o elemento do
## visual, ou a esfera da magia.
static func tipo_da_magia(p: Dictionary, esfera: String) -> String:
	var t := str(p.get("tipo_dano", ""))
	if t != "":
		return t
	match str(p.get("visual", "")):
		"fogo", "lava", "brasa":
			return "fogo"
		"gelo", "neve":
			return "gelo"
		"raio", "eletrico", "tempestade":
			return "raio"
	return esfera if esfera != "" else "energia"


## Reduz o dano pelo que está vestido (cache do último aplicar).
static func reduzir(p: Pessoa, dano: float, tipo: String) -> float:
	var r := calc(p)
	var dt := float((r.get("defesas", {}) as Dictionary).get(tipo, 0.0))
	dano *= 1.0 - dt / 100.0
	dano -= float(r.get("absorcao", 0.0))
	return maxf(0.5, dano)


static func calc(p: Pessoa) -> Dictionary:
	return p.get_meta("equip_calc", {}) if p.has_meta("equip_calc") else {}


## Efeitos especiais das peças vestidas (imagem_residual, …).
static func tem_especial(p: Pessoa, nome: String) -> bool:
	return (calc(p).get("especiais", []) as Array).has(nome)


## Quanto mais barulho a roupa faz, de mais longe a pessoa é notada.
static func fator_notado(p: Pessoa) -> float:
	return float(calc(p).get("notado", 1.0))


## Proteção contra frio ou calor (0 = nada, 1 = total; abaixo de 0 piora).
static func protecao_clima(p: Pessoa, qual: String) -> float:
	return clampf(float((calc(p).get("clima", {}) as Dictionary).get(qual, 0.0)), -0.5, 1.0)


# ---------------------------------------------------------------- durabilidade

static func dur_max(d: Dictionary) -> float:
	return float(d.get("durabilidade", 0.0))


static func dur(f: Dictionary, slot: String) -> float:
	var d := Inventario.item(str((f.get("equip", {}) as Dictionary).get(slot, "")))
	var e: Dictionary = (f.get("equip_estado", {}) as Dictionary).get(slot, {})
	return float(e.get("dur", dur_max(d)))


static func quebrado_def(d: Dictionary, estado: Dictionary) -> bool:
	return dur_max(d) > 0.0 and float(estado.get("dur", dur_max(d))) <= 0.0


static func quebrado(f: Dictionary, slot: String) -> bool:
	var d := Inventario.item(str((f.get("equip", {}) as Dictionary).get(slot, "")))
	return quebrado_def(d, (f.get("equip_estado", {}) as Dictionary).get(slot, {}))


## Cada golpe recebido gasta um pouco das peças de proteção que ainda servem.
## Devolve os slots que quebraram agora.
static func desgastar(p: Pessoa, dano: float) -> Array:
	var f := p.ficha
	var eq: Dictionary = f.get("equip", {})
	var est: Dictionary = f.get("equip_estado", {})
	var quebraram: Array = []
	for slot: String in eq:
		if slot == "arma":
			continue
		var d := Inventario.item(str(eq[slot]))
		var mx := dur_max(d)
		if mx <= 0.0 or bool(d.get("cosmetico", false)):
			continue
		var e: Dictionary = est.get(slot, {})
		var antes := float(e.get("dur", mx))
		if antes <= 0.0:
			continue
		e["dur"] = maxf(0.0, antes - dano * 0.08 * float(d.get("desgaste", 1.0)))
		est[slot] = e
		if float(e["dur"]) <= 0.0:
			quebraram.append(slot)
	f["equip_estado"] = est
	if not quebraram.is_empty():
		Inventario.aplicar(p)
		for s: String in quebraram:
			Barramento.emitir("equip_quebrou", {"alvo": str(f.get("id", "")), "slot": s, "item": str(eq[s])})
	return quebraram


## Gasto de uso da arma (cada golpe dado).
static func gastar_arma(p: Pessoa, quanto := 1.0) -> void:
	var f := p.ficha
	var eq: Dictionary = f.get("equip", {})
	if not eq.has("arma"):
		return
	var d := Inventario.item(str(eq["arma"]))
	var mx := dur_max(d)
	if mx <= 0.0:
		return
	var est: Dictionary = f.get("equip_estado", {})
	var e: Dictionary = est.get("arma", {})
	var antes := float(e.get("dur", mx))
	if antes <= 0.0:
		return
	e["dur"] = maxf(0.0, antes - quanto * float(d.get("desgaste", 1.0)))
	est["arma"] = e
	f["equip_estado"] = est
	if float(e["dur"]) <= 0.0:
		Inventario.aplicar(p)
		Barramento.emitir("equip_quebrou", {"alvo": str(f.get("id", "")), "slot": "arma", "item": str(eq["arma"])})


## Material, quantidade e estação para deixar a peça nova. {} = não precisa.
static func custo_conserto(d: Dictionary, estado: Dictionary) -> Dictionary:
	var mx := dur_max(d)
	if mx <= 0.0:
		return {}
	var falta := 1.0 - float(estado.get("dur", mx)) / mx
	if falta <= 0.001:
		return {}
	var mat := str(d.get("material", ""))
	var c: Array = CONSERTO.get(mat, ["lingote_ferro" if str(d.get("tipo", "")) == "arma" else "couro", 1])
	var qtd := maxi(1, int(ceil(float(c[1]) * falta * clampf(float(d.get("peso", 1.0)) / 3.0, 0.5, 2.0))))
	var est_c := str(d.get("estacao_conserto", ESTACAO_CONSERTO.get(mat, "fabricar" if str(d.get("tipo", "")) == "arma" else "trabalhar")))
	return {"item": str(c[0]), "qtd": qtd, "estacao": est_c, "falta": falta,
		"ouro": maxi(1, int(roundf(float(d.get("valor", 10)) * 0.35 * falta)))}


## Peças gastas (vestidas e no inventário): [{onde: "equip"|"inv", slot|indice, id, custo}].
static func gastos(f: Dictionary) -> Array:
	var r: Array = []
	var eq: Dictionary = f.get("equip", {})
	for slot: String in eq:
		var d := Inventario.item(str(eq[slot]))
		var c := custo_conserto(d, (f.get("equip_estado", {}) as Dictionary).get(slot, {}))
		if not c.is_empty():
			r.append({"onde": "equip", "slot": slot, "id": str(eq[slot]), "custo": c})
	var l := Inventario.lista(f)
	for i in l.size():
		var e: Dictionary = l[i]
		if not e.has("dur"):
			continue
		var d2 := Inventario.item(str(e["id"]))
		var c2 := custo_conserto(d2, e)
		if not c2.is_empty():
			r.append({"onde": "inv", "indice": i, "id": str(e["id"]), "custo": c2})
	return r


## Conserta uma peça gasta. com_ouro: o ferreiro faz (paga fora daqui).
static func consertar(p: Pessoa, g: Dictionary, com_material := true) -> String:
	var c: Dictionary = g["custo"]
	var nome := str(Inventario.item(str(g["id"])).get("nome", g["id"]))
	if com_material:
		if Inventario.quantos(p.ficha, str(c["item"])) < int(c["qtd"]):
			return "Falta %d× %s." % [int(c["qtd"]), Inventario.item(str(c["item"])).get("nome", c["item"])]
		Inventario.tirar(p.ficha, str(c["item"]), int(c["qtd"]))
	var mx := dur_max(Inventario.item(str(g["id"])))
	if str(g["onde"]) == "equip":
		var est: Dictionary = p.ficha.get("equip_estado", {})
		var e: Dictionary = est.get(str(g["slot"]), {})
		e["dur"] = mx
		est[str(g["slot"])] = e
		p.ficha["equip_estado"] = est
		Inventario.aplicar(p)
	else:
		var l := Inventario.lista(p.ficha)
		var i := int(g["indice"])
		if i < l.size() and str(l[i]["id"]) == str(g["id"]):
			l[i]["dur"] = mx
	if com_material:
		Evolucao.treinar(p, "forca", 0.2)
	Barramento.emitir("equip_consertado", {"alvo": str(p.ficha.get("id", "")), "item": str(g["id"])})
	return "%s está como novo." % nome


# ---------------------------------------------------------------- vestir

## Pode vestir isso? "" = pode; senão o motivo.
static func compativel(p: Pessoa, d: Dictionary) -> String:
	var slot := str(d.get("slot", ""))
	if slot == "sela":
		return "" if p.eh_bicho() else "A sela vai num bicho de montaria."
	if p.eh_bicho():
		return "Bicho não veste isso."
	var comp: Array = d.get("compativel", [])
	if not comp.is_empty() and not comp.has(str(p.ficha.get("especie", "humano"))):
		return "Não serve no corpo de %s." % str(p.ficha.get("especie", "humano"))
	return ""


## Onde a peça vai: os slots que aceitam o tipo dela; o primeiro livre, senão o primeiro.
static func slot_para(f: Dictionary, d: Dictionary, preferido := "") -> String:
	var tipo := str(d.get("slot", ""))
	if tipo == "sela":
		return "sela"
	var cabe: Array = []
	for s: Dictionary in Inventario.slots():
		if (s.get("aceita", [s["id"]]) as Array).has(tipo):
			cabe.append(str(s["id"]))
	if cabe.is_empty():
		return ""
	if preferido != "" and cabe.has(preferido):
		return preferido
	var eq: Dictionary = f.get("equip", {})
	for s2: String in cabe:
		if not eq.has(s2):
			return s2
	return str(cabe[0])


## Encaixa uma gema/runa numa peça vestida. "" = deu certo.
static func encaixar(p: Pessoa, slot: String, gema: String) -> String:
	var f := p.ficha
	var d := Inventario.item(str((f.get("equip", {}) as Dictionary).get(slot, "")))
	var g := Inventario.item(gema)
	if d.is_empty():
		return "Nada vestido aí."
	if not g.has("encaixe"):
		return "Isso não se encaixa."
	var onde: Array = (g["encaixe"] as Dictionary).get("em", [])
	if not onde.is_empty() and not onde.has(str(d.get("tipo", ""))):
		return "Não cabe em %s." % str(d.get("tipo", ""))
	var est: Dictionary = f.get("equip_estado", {})
	var e: Dictionary = est.get(slot, {})
	var l: Array = e.get("encaixes", [])
	if l.size() >= int(d.get("encaixes", 0)):
		return "Não tem encaixe livre."
	if not Inventario.tirar(f, gema, 1):
		return "Não tem essa gema."
	l.append(gema)
	e["encaixes"] = l
	est[slot] = e
	f["equip_estado"] = est
	Inventario.aplicar(p)
	return ""


## Tira as gemas de uma peça vestida (voltam para o inventário).
static func desencaixar(p: Pessoa, slot: String) -> void:
	var est: Dictionary = p.ficha.get("equip_estado", {})
	var e: Dictionary = est.get(slot, {})
	for gid: Variant in e.get("encaixes", []):
		Inventario.dar(p.ficha, str(gid), 1)
	e["encaixes"] = []
	est[slot] = e
	p.ficha["equip_estado"] = est
	Inventario.aplicar(p)


# ---------------------------------------------------------------- comparar

## Resultado líquido de vestir `id` (com `estado`) no lugar do que está lá.
## Linhas {texto, bom} — penalidades aparecem, nunca escondidas.
static func comparar(p: Pessoa, id: String, estado := {}, slot := "") -> Array:
	var d := Inventario.item(id)
	var s := slot if slot != "" else slot_para(p.ficha, d)
	var forca := float(p.atributos.base.get("forca", 10.0))
	var antes := resumo(p.ficha, {}, forca)
	var depois := resumo(p.ficha, {"slot": s, "id": id, "estado": estado if not estado.is_empty() else {"dur": dur_max(d)}}, forca)
	return diferenca(antes, depois)


## Resultado líquido de tirar o que está num slot.
static func comparar_tirar(p: Pessoa, slot: String) -> Array:
	var forca := float(p.atributos.base.get("forca", 10.0))
	return diferenca(resumo(p.ficha, {}, forca), resumo(p.ficha, {"slot": slot}, forca))


static func diferenca(a: Dictionary, b: Dictionary) -> Array:
	var l: Array = []
	var chaves := {}
	for k: String in (a["atributos"] as Dictionary):
		chaves[k] = true
	for k: String in (b["atributos"] as Dictionary):
		chaves[k] = true
	for k: String in chaves:
		var dv := float(b["atributos"].get(k, 0.0)) - float(a["atributos"].get(k, 0.0))
		if absf(dv) > 0.001:
			l.append({"texto": "%s %s" % [_sinal(dv), Atributos.NOMES.get(k, k)], "bom": dv > 0.0})
	var cm := {}
	for k: String in (a["mult"] as Dictionary):
		cm[k] = true
	for k: String in (b["mult"] as Dictionary):
		cm[k] = true
	for k: String in cm:
		var ma := float(a["mult"].get(k, 1.0))
		var mb := float(b["mult"].get(k, 1.0))
		if absf(mb - ma) > 0.001:
			l.append({"texto": "%s ×%.2f → ×%.2f" % [Atributos.NOMES.get(k, k), ma, mb], "bom": mb > ma})
	for t: String in TIPOS_DANO:
		var dd := float(b["defesas"].get(t, 0.0)) - float(a["defesas"].get(t, 0.0))
		if absf(dd) > 0.05:
			l.append({"texto": "%s%% defesa contra %s" % [_sinal(dd), NOMES_DANO[t]], "bom": dd > 0.0})
	var dab := float(b["absorcao"]) - float(a["absorcao"])
	if absf(dab) > 0.01:
		l.append({"texto": "%s de dano absorvido por golpe" % _sinal(dab), "bom": dab > 0.0})
	var dim := float(b["impacto"]) - float(a["impacto"])
	if absf(dim) > 0.05:
		l.append({"texto": "%s%% menos empurrão" % _sinal(dim), "bom": dim > 0.0})
	for c: String in ["frio", "calor"]:
		var dc := float(b["clima"].get(c, 0.0)) - float(a["clima"].get(c, 0.0))
		if absf(dc) > 0.005:
			l.append({"texto": "%s%% proteção contra o %s" % [_sinal(dc * 100.0), c], "bom": dc > 0.0})
	var dp := float(b["peso"]) - float(a["peso"])
	if absf(dp) > 0.01:
		l.append({"texto": "Peso %.1f → %.1f (aguenta %.0f)" % [float(a["peso"]), float(b["peso"]), float(b["limite_peso"])], "bom": dp < 0.0})
	var dm := float(b["mobilidade"]) - float(a["mobilidade"])
	if absf(dm) > 0.001:
		l.append({"texto": "Mobilidade %d%% → %d%%" % [int(roundf(float(a["mobilidade"]) * 100.0)), int(roundf(float(b["mobilidade"]) * 100.0))], "bom": dm > 0.0})
	var dn := float(b["notado"]) - float(a["notado"])
	if absf(dn) > 0.001:
		l.append({"texto": "Barulho: notado de %d%% da distância → %d%%" % [int(roundf(float(a["notado"]) * 100.0)), int(roundf(float(b["notado"]) * 100.0))], "bom": dn < 0.0})
	# conjuntos e Marcas
	var ca := {}
	for c2: Dictionary in a["conjuntos"]:
		ca[str(c2["id"])] = c2
	var cb := {}
	for c3: Dictionary in b["conjuntos"]:
		cb[str(c3["id"])] = c3
	for cid: String in _uniao(ca.keys(), cb.keys()):
		var na := int((ca.get(cid, {}) as Dictionary).get("tem", 0))
		var nb := int((cb.get(cid, {}) as Dictionary).get("tem", 0))
		if na != nb:
			var cc: Dictionary = cb.get(cid, ca.get(cid, {}))
			var la: Array = (ca.get(cid, {}) as Dictionary).get("ligados", [])
			var lb: Array = (cb.get(cid, {}) as Dictionary).get("ligados", [])
			var nota := ""
			if lb.size() > la.size():
				nota = " (liga o bônus de %d)" % int(lb[lb.size() - 1])
			elif lb.size() < la.size():
				nota = " (perde o bônus de %d)" % int(la[la.size() - 1])
			l.append({"texto": "%s: %d/%d → %d/%d%s" % [cc.get("nome", cid), na, int(cc.get("total", 0)), nb, int(cc.get("total", 0)), nota], "bom": nb > na})
	var ma2: Array = (a["marcas"] as Array).map(func(m: Dictionary) -> String: return str(m["magia"]))
	var mb2: Array = (b["marcas"] as Array).map(func(m: Dictionary) -> String: return str(m["magia"]))
	for m2: String in _uniao(ma2, mb2):
		var nm := str(Registro.obter("magias", m2).get("nome", m2)) if Registro.existe("magias", m2) else m2
		if mb2.has(m2) and not ma2.has(m2):
			l.append({"texto": "Ganha a %s" % nm, "bom": true})
		elif ma2.has(m2) and not mb2.has(m2):
			l.append({"texto": "Perde a %s" % nm, "bom": false})
	if l.is_empty():
		l.append({"texto": "Nada muda nos números.", "bom": true})
	return l


static func _sinal(v: float) -> String:
	var t := ("%.1f" % absf(v)).trim_suffix(".0")
	return ("+" if v >= 0.0 else "−") + t


static func _uniao(a: Array, b: Array) -> Array:
	var r := a.duplicate()
	for x: Variant in b:
		if not r.has(x):
			r.append(x)
	return r


## Texto curto dos números de uma peça (inventário, comércio, editor).
static func descrever(d: Dictionary, estado := {}) -> Array:
	var l: Array = []
	# qualidade de quem fez ou do que caiu, bônus e encanto (Itens, Aleatoriedade)
	if estado.has("qualidade"):
		l.append("Qualidade: %s (×%.2f)" % [Craft.nome_qualidade(float(estado["qualidade"])), float(estado["qualidade"])])
	for k: String in (estado.get("bonus", {}) as Dictionary):
		l.append("Bônus: +%d %s" % [int(estado["bonus"][k]), Atributos.NOMES.get(k, k)])
	if str(estado.get("encanto", "")) != "" and Registro.existe("encantos", str(estado["encanto"])):
		l.append("Encanto: %s" % Registro.obter("encantos", str(estado["encanto"])).get("nome", ""))
	if str(d.get("material", "")) != "":
		l.append("Material: %s" % str(d["material"]))
	var defs: Dictionary = d.get("defesas", {})
	if not defs.is_empty():
		var partes: Array = []
		for t: String in TIPOS_DANO:
			if defs.has(t):
				partes.append("%s %s%%" % [NOMES_DANO[t], _sinal(float(defs[t]))])
		l.append("Defesa: " + ", ".join(partes))
	if float(d.get("absorcao", 0.0)) != 0.0:
		l.append("Absorve %.1f por golpe" % float(d["absorcao"]))
	if float(d.get("impacto", 0.0)) != 0.0:
		l.append("%d%% menos empurrão" % int(d["impacto"]))
	var cl: Dictionary = d.get("clima", {})
	for c: String in cl:
		l.append("Clima: %s%% %s" % [_sinal(float(cl[c]) * 100.0), c])
	if float(d.get("ruido", 0.0)) != 0.0:
		l.append("Barulho %s" % _sinal(float(d["ruido"])))
	var mx := dur_max(d)
	if mx > 0.0:
		var atual := float(estado.get("dur", mx))
		l.append("Durabilidade %d/%d%s" % [int(ceil(atual)), int(mx), "  [color=#e08a7a](quebrado: não protege)[/color]" if atual <= 0.0 else ""])
	if int(d.get("encaixes", 0)) > 0:
		var ge: Array = estado.get("encaixes", [])
		var nomes: Array = ge.map(func(x: Variant) -> String: return str(Inventario.item(str(x)).get("nome", x)))
		l.append("Encaixes %d/%d%s" % [ge.size(), int(d["encaixes"]), (": " + ", ".join(nomes)) if not nomes.is_empty() else ""])
	if str(d.get("conjunto", "")) != "" and Registro.existe("conjuntos", str(d["conjunto"])):
		l.append("Conjunto: %s" % Registro.obter("conjuntos", str(d["conjunto"])).get("nome", d["conjunto"]))
	if d.has("encaixe"):
		var en: Dictionary = d["encaixe"]
		l.append("Encaixa em peças com encaixe · %s" % NOMES_REGRA.get(str(en.get("regra", "somar")), ""))
	for es2: Variant in d.get("especiais", []):
		l.append(str(ESPECIAIS.get(str(es2), es2)))
	if bool(d.get("cosmetico", false)):
		l.append("Só aparência (não muda números)")
	return l
