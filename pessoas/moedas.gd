class_name Moedas
extends RefCounted
## Moedas (ITENS 16). Modo simples: uma moeda só, o ouro (o padrão). Cada
## reino pode dar outro nome a ela ("nome_moeda" no reino) sem criar saldo
## separado. Modo avançado (opcional): moedas do Registro "moedas" com saldo
## próprio, usadas nos reinos que as adotam ("moeda" no reino). Saldos são
## inteiros na carteira da ficha (fora do inventário). Quem compra num reino
## com moeda própria paga com ela se tem; se não tem, o ouro é trocado na
## hora (com a taxa da moeda), para ninguém ter de lidar com câmbio.


## A moeda própria do reino (se tem), ou {}.
static func do_reino(reino: String) -> Dictionary:
	var r: Dictionary = {}
	if Sociedade.atual and Sociedade.atual.reinos.has(reino):
		r = Sociedade.atual.reinos[reino]
	elif Registro.existe("reinos", reino):
		r = Registro.obter("reinos", reino)
	var mid := str(r.get("moeda", ""))
	if mid == "" or mid == "ouro" or not Registro.existe("moedas", mid):
		return {}
	var m := Registro.obter("moedas", mid)
	return m if bool(m.get("saldo_proprio", true)) else {}


## Como o ouro se chama neste reino (sem saldo separado).
static func nome_ouro(reino: String) -> String:
	if Sociedade.atual and Sociedade.atual.reinos.has(reino):
		var n := str(Sociedade.atual.reinos[reino].get("nome_moeda", ""))
		if n != "":
			return n
	return "ouro"


static func saldo(f: Dictionary, mid: String) -> int:
	if mid == "" or mid == "ouro":
		return Inventario.ouro(f)
	return int((f.get("carteira", {}) as Dictionary).get(mid, 0))


## Muda o saldo de uma moeda (nunca fica negativo). Devolve se deu.
static func mudar(f: Dictionary, mid: String, quanto: int) -> bool:
	if mid == "" or mid == "ouro":
		return Inventario.mudar_ouro(f, quanto)
	var c: Dictionary = f.get("carteira", {})
	var v := int(c.get(mid, 0)) + quanto
	if v < 0:
		return false
	var limite := int(Registro.obter("moedas", mid).get("limite", 0))
	if limite > 0:
		v = mini(v, limite)
	c[mid] = v
	f["carteira"] = c
	return true


## Quanto custa `valor_ouro` na moeda do reino (arredonda para cima).
static func em_moeda(valor_ouro: int, m: Dictionary) -> int:
	return int(ceil(float(valor_ouro) / maxf(float(m.get("valor", 1)), 0.01)))


## O preço escrito como o jogador vê: "12 ouro", "12 coroas (ou 13 ouro)".
static func texto(valor_ouro: int, reino: String) -> String:
	var m := do_reino(reino)
	if m.is_empty():
		return "%d %s" % [valor_ouro, nome_ouro(reino)]
	return "%d %s" % [em_moeda(valor_ouro, m), str(m.get("nome", m["id"])).to_lower()]


## Paga `valor_ouro` a quem vende, num reino: com a moeda do reino se tem;
## senão, troca o ouro na hora (com a taxa). Quem recebe recebe em ouro.
## Devolve "" ou o motivo de não dar.
static func pagar(pagador: Dictionary, recebedor: Dictionary, valor_ouro: int, reino: String) -> String:
	var m := do_reino(reino)
	if not m.is_empty():
		var em := em_moeda(valor_ouro, m)
		if saldo(pagador, str(m["id"])) >= em:
			mudar(pagador, str(m["id"]), -em)
			Inventario.mudar_ouro(recebedor, valor_ouro)
			return ""
		var com_taxa := int(ceil(valor_ouro * (1.0 + float(m.get("taxa", 0.1)))))
		if Inventario.ouro(pagador) < com_taxa:
			return "Não dá (%s ou %d de ouro)." % [texto(valor_ouro, reino), com_taxa]
		Inventario.mudar_ouro(pagador, -com_taxa)
		Inventario.mudar_ouro(recebedor, valor_ouro)
		return ""
	if Inventario.ouro(pagador) < valor_ouro:
		return "%s não dá (%d)." % [nome_ouro(reino).capitalize(), valor_ouro]
	Inventario.mudar_ouro(pagador, -valor_ouro)
	Inventario.mudar_ouro(recebedor, valor_ouro)
	return ""


## Recebe por uma venda num reino: na moeda do reino, se ele tem uma.
static func receber(recebedor: Dictionary, pagador: Dictionary, valor_ouro: int, reino: String) -> String:
	if Inventario.ouro(pagador) < valor_ouro:
		return "!Sem dinheiro para isso."
	Inventario.mudar_ouro(pagador, -valor_ouro)
	var m := do_reino(reino)
	if m.is_empty():
		Inventario.mudar_ouro(recebedor, valor_ouro)
	else:
		mudar(recebedor, str(m["id"]), int(floor(float(valor_ouro) / maxf(float(m.get("valor", 1)), 0.01))))
	return ""


## Troca: `qtd` da moeda `mid` vira ouro (ou o contrário, com `qtd` negativo
## = comprar a moeda com ouro), com a taxa. Devolve o texto.
static func trocar(f: Dictionary, mid: String, qtd: int) -> String:
	var m := Registro.obter("moedas", mid)
	if m.is_empty() or qtd == 0:
		return "!Nada para trocar."
	var valor := float(m.get("valor", 1))
	var taxa := float(m.get("taxa", 0.1))
	if qtd > 0:
		if saldo(f, mid) < qtd:
			return "!Não tem tanto."
		var ouro := int(floor(qtd * valor * (1.0 - taxa)))
		mudar(f, mid, -qtd)
		Inventario.mudar_ouro(f, ouro)
		return "Trocou %d %s por %d de ouro." % [qtd, str(m.get("nome", mid)).to_lower(), ouro]
	var quer := -qtd
	var custo := int(ceil(quer * valor * (1.0 + taxa)))
	if Inventario.ouro(f) < custo:
		return "!Ouro não dá (%d)." % custo
	Inventario.mudar_ouro(f, -custo)
	mudar(f, mid, quer)
	return "Comprou %d %s por %d de ouro." % [quer, str(m.get("nome", mid)).to_lower(), custo]


## O que a carteira tem, em texto (só as moedas com saldo).
static func resumo(f: Dictionary) -> String:
	var partes: Array = ["%d ouro" % Inventario.ouro(f)]
	for mid: String in (f.get("carteira", {}) as Dictionary):
		var q := int(f["carteira"][mid])
		if q > 0:
			partes.append("%d %s" % [q, str(Registro.obter("moedas", mid).get("nome", mid)).to_lower()])
	return " · ".join(partes)
