class_name Conferencia
extends RefCounted
## Confere o projeto inteiro: cada definição que aponta para outra (item de
## loot, magia de um bicho, missão de um capítulo, evento de uma fase…) tem de
## existir. Usado pelo editor Sistema e pelos testes. Devolve uma lista de
## problemas [tipo, id, texto]; lista vazia é tudo certo.


static func tudo() -> Array:
	var p: Array = []
	for d: Dictionary in Registro.todos("magias"):
		for e: String in Magias.validar(Magias.normalizar(d)):
			p.append(["magias", str(d["id"]), e])
		for pc: Dictionary in d.get("pecas", []):
			var g := str(pc.get("magia_gatilho", ""))
			if g != "" and not Registro.existe("magias", g):
				p.append(["magias", str(d["id"]), "A marca dispara a magia \"%s\", que não existe." % g])
			var c := str(pc.get("magia_concedida", ""))
			if c != "" and not Registro.existe("magias", c):
				p.append(["magias", str(d["id"]), "A marca concede a magia \"%s\", que não existe." % c])
	for ev: Dictionary in Registro.todos("eventos"):
		var v: Dictionary = Eventos.validar(ev)
		for e2: String in v.get("erros", []):
			p.append(["eventos", str(ev["id"]), e2])
	for m: Dictionary in Registro.todos("missoes"):
		for o: Dictionary in m.get("objetivos", []):
			_ref(p, "missoes", str(m["id"]), "itens", str(o.get("item", "")), "O objetivo pede o item")
			_ref(p, "missoes", str(m["id"]), "regioes", str(o.get("regiao", "")), "O objetivo leva à região")
			_ref(p, "missoes", str(m["id"]), "magias", str(o.get("magia", "")), "O objetivo pede a magia")
	for t: Dictionary in Registro.todos("loot"):
		for it: Variant in t.get("itens", []):
			var iid := str((it as Dictionary).get("item", (it as Dictionary).get("id", ""))) if it is Dictionary else (str(it[0]) if it is Array and not (it as Array).is_empty() else "")
			_ref(p, "loot", str(t["id"]), "itens", iid, "A tabela sorteia o item")
	for r: Dictionary in Registro.todos("receitas"):
		var sai: Variant = r.get("saida", {})
		_ref(p, "receitas", str(r["id"]), "itens", str((sai as Dictionary).get("id", "")) if sai is Dictionary else str(sai), "A receita faz o item")
		for ing: Variant in r.get("entradas", []):
			var iid2 := str((ing as Dictionary).get("id", (ing as Dictionary).get("item", ""))) if ing is Dictionary else (str(ing[0]) if ing is Array and not (ing as Array).is_empty() else "")
			_ref(p, "receitas", str(r["id"]), "itens", iid2, "A receita gasta o item")
	for e3: Dictionary in Registro.todos("especies"):
		for mg: String in e3.get("magias", []):
			_ref(p, "especies", str(e3["id"]), "magias", mg, "O bicho usa a magia")
		for l: Array in e3.get("loot", []):
			_ref(p, "especies", str(e3["id"]), "itens", str(l[0]), "O bicho deixa o item")
		for fz: Dictionary in (e3.get("chefe", {}) as Dictionary).get("fases", []):
			_ref(p, "especies", str(e3["id"]), "magias", str(fz.get("magia", "")), "A fase do chefe usa a magia")
			_ref(p, "especies", str(e3["id"]), "eventos", str(fz.get("evento", "")), "A fase do chefe dispara o evento")
		for pr: String in (e3.get("comportamento", {}) as Dictionary).get("presas", []):
			if not pr in ["pessoa", "pessoas", "jogador"]:    # palavras especiais: gente
				_ref(p, "especies", str(e3["id"]), "especies", pr, "O bicho caça")
	for a: Dictionary in Registro.todos("ameacas"):
		for cap: Dictionary in a.get("capitulos", []):
			_ref(p, "ameacas", str(a["id"]), "missoes", str(cap.get("missao", "")), "O capítulo dá a missão")
			_ref(p, "ameacas", str(a["id"]), "eventos", str(cap.get("evento", "")), "O capítulo dispara o evento")
	for po: Dictionary in Registro.todos("portais"):
		var para := str(po.get("para", ""))
		if para != "" and not Registro.existe("dimensoes", para):
			p.append(["portais", str(po["id"]), "O portal leva para a dimensão \"%s\", que não existe." % para])
	for lo: Dictionary in Registro.todos("lojas"):
		for it2: Variant in lo.get("estoque", []):
			var iid3 := str(it2[0]) if it2 is Array and not (it2 as Array).is_empty() else (str((it2 as Dictionary).get("id", "")) if it2 is Dictionary else str(it2))
			_ref(p, "lojas", str(lo["id"]), "itens", iid3, "A loja vende o item")
	return p


static func _ref(p: Array, tipo: String, id: String, tipo_ref: String, ref: String, texto: String) -> void:
	if ref == "" or Registro.existe(tipo_ref, ref):
		return
	p.append([tipo, id, "%s \"%s\", que não existe." % [texto, ref]])


## Quantas definições de cada tipo o projeto tem.
static func resumo() -> Dictionary:
	var r := {}
	for t: String in Registro.tipos():
		r[t] = Registro.todos(t).size()
	return r


## A situação dos 200 do catálogo (os novos guardam; os antigos são aprovados).
static func catalogo() -> Dictionary:
	var c := {"aprovado": 0, "parcial": 0, "bloqueado": 0}
	for d: Dictionary in Registro.todos("magias"):
		if d.has("catalogo"):
			var s := str((d["catalogo"] as Dictionary).get("situacao", "aprovado"))
			c[s] = int(c.get(s, 0)) + 1
		elif str(d.get("fonte", "")).contains("Catálogo"):
			c["aprovado"] = int(c["aprovado"]) + 1
	return c
