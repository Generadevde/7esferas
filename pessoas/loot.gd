class_name Loot
extends RefCounted
## Tabelas de loot (Registro "loot"): rolagens, chance e quantidade de cada
## item, ouro. A prévia mostra a probabilidade de cada item aparecer.


static func rolar(tabela: String, rng: RandomNumberGenerator) -> Dictionary:
	var t := Registro.obter("loot", tabela) if Registro.existe("loot", tabela) else {}
	var r := {"itens": [], "ouro": 0}
	if t.is_empty():
		return r
	var o: Array = t.get("ouro", [0, 0])
	r["ouro"] = rng.randi_range(int(o[0]), int(o[1]))
	for k in int(t.get("rolagens", 1)):
		for it: Dictionary in t.get("itens", []):
			if rng.randf() < float(it.get("chance", 0.0)):
				var q: Array = it.get("qtd", [1, 1])
				(r["itens"] as Array).append({"id": str(it["id"]), "qtd": rng.randi_range(int(q[0]), int(q[1]))})
	return r


## Chance de cada item aparecer ao menos uma vez (para o editor).
static func previa(tabela: String) -> Dictionary:
	var t := Registro.obter("loot", tabela) if Registro.existe("loot", tabela) else {}
	var r := {}
	var n := int(t.get("rolagens", 1))
	for it: Dictionary in t.get("itens", []):
		r[str(it["id"])] = 1.0 - pow(1.0 - float(it.get("chance", 0.0)), n)
	return r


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
