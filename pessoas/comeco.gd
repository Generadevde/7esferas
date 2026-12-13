class_name Comeco
extends RefCounted
## Começos diferentes (PLANO_100, parte 17: fator replay). O reino vem da
## esfera; o ofício decide o kit (roupa, ferramenta ou arma, comida, ouro) e
## o tamanho do lugar (aldeia, vila, capital ou na estrada); a ambição soma
## ao kit e pode mudar o lugar (o trono começa na capital; as funções
## lendárias, na aldeia mais longe). Dados em dados/comecos (editáveis).

const NOMES_LUGAR := {"aldeia": "numa aldeia", "vila": "numa vila", "capital": "na capital", "estrada": "na estrada, perto de um povoado", "longe": "na aldeia mais longe da capital"}


static func regras() -> Dictionary:
	return Registro.obter("comecos", "padrao")


## Onde e com o quê: {"lugar", "equip": [ids], "itens": [[id, qtd]], "ouro"}.
static func plano(oficio: String, ambicao_id: String) -> Dictionary:
	var rg := regras()
	var of: Dictionary = (rg.get("oficios", {}) as Dictionary).get(oficio, (rg.get("oficios", {}) as Dictionary).get("sem_oficio", {}))
	var am: Dictionary = (rg.get("ambicoes", {}) as Dictionary).get(ambicao_id, {})
	var itens: Array = (of.get("itens", []) as Array).duplicate(true)
	itens.append_array(am.get("itens", []))
	return {"lugar": str(am.get("lugar", of.get("lugar", "aldeia"))), "equip": (of.get("equip", []) as Array).duplicate(),
		"itens": itens, "ouro": int(of.get("ouro", 0)) + int(am.get("ouro", 0))}


## Põe o kit na ficha nova (troca o que o gerador deu).
static func aplicar_kit(f: Dictionary) -> Dictionary:
	var pl := plano(str(f.get("profissao", "sem_oficio")), str(f.get("ambicao_id", "")))
	var eq := {}
	for id: String in pl["equip"]:
		if not Registro.existe("itens", id):
			continue
		var slot := Equipamento.slot_para({"equip": eq}, Registro.obter("itens", id))
		if slot != "" and not eq.has(slot):
			eq[slot] = id
	f["equip"] = eq
	var inv: Array = []
	for par: Array in pl["itens"]:
		if Registro.existe("itens", str(par[0])):
			inv.append({"id": str(par[0]), "qtd": int(par[1])})
	f["inventario"] = inv
	f["ouro"] = int(pl["ouro"])
	f["comeco"] = pl["lugar"]
	return pl


## O povoado do começo (dos povoados que o mundo guardou ao nascer):
## {"nome", "reino", "tamanho", "pos": [x, z], "capital"} ou vazio.
static func povoado(povoados: Array, reino: String, lugar: String, rng: RandomNumberGenerator) -> Dictionary:
	var do_reino := povoados.filter(func(p: Dictionary) -> bool: return str(p.get("reino", "")) == reino)
	if do_reino.is_empty():
		do_reino = povoados.duplicate()
	if do_reino.is_empty():
		return {}
	var capital := {}
	for p0: Dictionary in do_reino:
		if bool(p0.get("capital", false)):
			capital = p0
	var quer: Array = []
	match lugar:
		"capital":
			if not capital.is_empty():
				return capital
		"vila":
			quer = do_reino.filter(func(p: Dictionary) -> bool: return str(p["tamanho"]) == "vila" and not bool(p.get("capital", false)))
		"aldeia", "estrada":
			quer = do_reino.filter(func(p: Dictionary) -> bool: return str(p["tamanho"]) == "aldeia")
		"longe":
			if not capital.is_empty():
				var cp := Vector2(float(capital["pos"][0]), float(capital["pos"][1]))
				var aldeias := do_reino.filter(func(p: Dictionary) -> bool: return not bool(p.get("capital", false)))
				aldeias.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
					return Vector2(float(a["pos"][0]), float(a["pos"][1])).distance_to(cp) > Vector2(float(b["pos"][0]), float(b["pos"][1])).distance_to(cp))
				if not aldeias.is_empty():
					return aldeias[0]
	if quer.is_empty():
		quer = do_reino.filter(func(p: Dictionary) -> bool: return not bool(p.get("capital", false)))
	if quer.is_empty():
		quer = do_reino
	return quer[rng.randi() % quer.size()]


## O ponto do começo: na praça do povoado (ou na estrada, fora dele).
static func posicao(m: Mundo, f: Dictionary, rng: RandomNumberGenerator, povoados: Array = []) -> Vector3:
	if povoados.is_empty() and Projeto.aberto_algum():
		povoados = Projeto.info.get("povoados", [])
	var lugar := str(f.get("comeco", "aldeia"))
	var pv := povoado(povoados, str(f.get("reino", "")), lugar, rng)
	if pv.is_empty():
		return m.dados.ponto_inicial()
	var c := Vector2(float(pv["pos"][0]), float(pv["pos"][1]))
	var alvo := c
	if lugar == "estrada":
		# fora do povoado, no lado da capital do reino (onde passa a estrada)
		var cap := c
		for p: Dictionary in povoados:
			if str(p.get("reino", "")) == str(pv.get("reino", "")) and bool(p.get("capital", false)):
				cap = Vector2(float(p["pos"][0]), float(p["pos"][1]))
		var dir := (cap - c).normalized() if cap.distance_to(c) > 1.0 else Vector2.RIGHT
		alvo = c + dir * 85.0
	for tentativa in 24:
		var q := alvo + Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(3.0, 6.0 + tentativa)
		var h := m.altura(q.x, q.y)
		if m.nivel_agua(q.x, q.y) < h - 0.2 and m.dados.inclinacao(q.x, q.y) < 0.35:
			return Vector3(q.x, h, q.y)
	return Vector3(alvo.x, m.altura(alvo.x, alvo.y), alvo.y)


## Texto curto para a tela de criar a pessoa.
static func resumo(oficio: String, ambicao_id: String) -> String:
	var pl := plano(oficio, ambicao_id)
	var nomes: Array = []
	for id: String in pl["equip"]:
		if Registro.existe("itens", id):
			nomes.append(str(Registro.obter("itens", id).get("nome", id)))
	for par: Array in pl["itens"]:
		if Registro.existe("itens", str(par[0])):
			var n := str(Registro.obter("itens", str(par[0])).get("nome", par[0]))
			nomes.append(n if int(par[1]) == 1 else "%d %s" % [int(par[1]), n])
	return "Começa %s. Leva: %s; %d de ouro." % [NOMES_LUGAR.get(pl["lugar"], pl["lugar"]), ", ".join(nomes), int(pl["ouro"])]
