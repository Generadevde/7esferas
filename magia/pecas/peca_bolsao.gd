class_name PecaBolsao
extends PecaMagia
## Bolsão: um inventário à parte (outra dimensão, um bolso de espaço). Quem
## lança abre o bolsão (o jogador vê a tela de guardar e tirar); o que está
## lá não pesa, não cai quando morre e não é roubado. Os espaços vêm da peça.


func comecar() -> void:
	var pe := pessoa()
	if pe:
		var espacos := int(p.get("espacos", 8))
		pe.ficha["bolsao_espacos"] = maxi(int(pe.ficha.get("bolsao_espacos", 0)), espacos)
		if not pe.ficha.has("bolsao"):
			pe.ficha["bolsao"] = []
		acertou = true
		pe.corpo.tocar("magia_lancar", 0.08, 1.0, true)
		VisualMagia.clarao(pe.global_position + Vector3(0, 1.1, 0) + pe.frente() * 0.6, inst.cor(p), 1.2, 0.3)
		Barramento.emitir("bolsao_aberto", {"alvo": str(pe.ficha.get("id", "")), "jogador": pe.eh_jogador, "espacos": espacos})
	acabar({"pos": inst.dono.global_position + Vector3(0, 1.0, 0), "dir": ctx.get("dir", Vector3.FORWARD), "acertou": acertou})


## Guarda `qtd` de um item da bolsa no bolsão. Devolve "" ou o motivo.
static func guardar(f: Dictionary, id: String, qtd := 1) -> String:
	var b: Array = f.get("bolsao", [])
	var cabe := int(f.get("bolsao_espacos", 0))
	var tem := b.any(func(e: Dictionary) -> bool: return str(e["id"]) == id)
	if not tem and b.size() >= cabe:
		return "O bolsão está cheio (%d espaços)." % cabe
	if Inventario.quantos(f, id) < qtd:
		return "Não tem tanto."
	Inventario.tirar(f, id, qtd)
	for e: Dictionary in b:
		if str(e["id"]) == id:
			e["qtd"] = int(e.get("qtd", 1)) + qtd
			f["bolsao"] = b
			return ""
	b.append({"id": id, "qtd": qtd})
	f["bolsao"] = b
	return ""


## Tira do bolsão para a bolsa.
static func tirar(f: Dictionary, id: String, qtd := 1) -> String:
	var b: Array = f.get("bolsao", [])
	for e: Dictionary in b:
		if str(e["id"]) == id:
			var q := mini(qtd, int(e.get("qtd", 1)))
			if Inventario.dar(f, id, q) > 0:
				return "Não cabe na bolsa."
			e["qtd"] = int(e.get("qtd", 1)) - q
			if int(e["qtd"]) <= 0:
				b.erase(e)
			f["bolsao"] = b
			return ""
	return "Não tem isso no bolsão."
