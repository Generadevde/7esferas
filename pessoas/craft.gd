class_name Craft
extends RefCounted
## Receitas (Registro "receitas"): entradas, saída, estação e tempo. Fazer
## gasta as entradas, passa o tempo do mundo, dá a saída e treina quem faz.


static func pode(f: Dictionary, r: Dictionary) -> bool:
	for e: Dictionary in r.get("entradas", []):
		if Inventario.quantos(f, str(e["id"])) < int(e["qtd"]):
			return false
	return true


static func fazer(p: Pessoa, r: Dictionary) -> String:
	if not pode(p.ficha, r):
		return "Faltam materiais."
	for e: Dictionary in r.get("entradas", []):
		Inventario.tirar(p.ficha, str(e["id"]), int(e["qtd"]))
	var s: Dictionary = r.get("saida", {})
	var sobrou := Inventario.dar(p.ficha, str(s["id"]), int(s.get("qtd", 1)))
	if sobrou > 0 and p.mundo:
		ItemNoChao.criar(p.global_position + p.frente(), {"itens": [{"id": str(s["id"]), "qtd": sobrou}], "ouro": 0}, p.mundo)
	if not Relogio.pausado:
		Relogio.avancar(float(r.get("minutos", 30)))
	Evolucao.treinar(p, "forca", 0.3)
	Evolucao.treinar(p, "percepcao", 0.2)
	Evolucao.ganhar_xp(p, 3.0, "fabricar")
	Barramento.emitir("fabricou", {"alvo": str(p.ficha.get("id", "")), "receita": r.get("id", ""), "item": s.get("id", "")})
	return "Fez %d× %s." % [int(s.get("qtd", 1)), Inventario.item(str(s["id"])).get("nome", "")]
