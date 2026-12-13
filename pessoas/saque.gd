class_name Saque
extends RefCounted
## Saque em grupo (ITENS 06, "loot coletivo"): o ouro é dividido por igual e
## cada companheiro leva a parte justa do valor, escolhendo primeiro o que
## melhora o que ele veste e depois o que vale mais. O resto fica para o
## jogador. Companheiros também vestem o que pegaram, se for melhor.

const PERTO := 25.0


## Companheiros vivos de quem lidera, perto.
static func grupo(lider: Pessoa) -> Array:
	var r: Array = []
	if lider == null or not lider.is_inside_tree():
		return r
	for n: Node in Vizinhanca.perto(lider, lider.global_position, PERTO):
		var o := n as Pessoa
		if o == null or o == lider or not o.viva() or o.eh_bicho():
			continue
		if Relacoes.lider(o) == lider:
			r.append(o)
	return r


## Quanto melhora (+) ou piora (−) vestir este item.
static func ganho(p: Pessoa, id: String) -> int:
	var d := Inventario.item(id)
	if not d.has("slot") or str(d["slot"]) == "sela" or bool(d.get("cosmetico", false)):
		return 0
	if str(d["slot"]) == "arma":
		# arma: compara o dano do golpe (sem arma, o punho)
		var atual := Inventario.arma(p)
		var dano_atual := float((atual.get("ataque", {}) as Dictionary).get("dano", 0.0))
		var dano_novo := float((d.get("ataque", {}) as Dictionary).get("dano", 0.0))
		return 1 if dano_novo > dano_atual else (-1 if dano_novo < dano_atual else 0)
	var n := 0
	for c: Dictionary in Equipamento.comparar(p, id):
		n += 1 if bool(c["bom"]) else -1
	return n


static func dividir(lider: Pessoa, bolsa: ItemNoChao) -> Dictionary:
	var g := grupo(lider)
	var r := {"ouro": {}, "itens": {}}
	if g.is_empty() or bolsa == null or not is_instance_valid(bolsa):
		return r
	# ouro por igual (o jogador fica com o que sobrar da divisão)
	var ouro := int(bolsa.conteudo.get("ouro", 0))
	var parte := ouro / (g.size() + 1)
	for c: Pessoa in g:
		Inventario.mudar_ouro(c.ficha, parte)
		r["ouro"][str(c.ficha.get("id", ""))] = parte
	Inventario.mudar_ouro(lider.ficha, ouro - parte * g.size())
	bolsa.conteudo["ouro"] = 0
	# itens: parte justa do valor para cada companheiro
	var itens: Array = bolsa.conteudo.get("itens", [])
	var total := 0.0
	for e: Dictionary in itens:
		total += float(Inventario.item(str(e["id"])).get("valor", 0)) * int(e.get("qtd", 1))
	var justa := total / float(g.size() + 1)
	for c2: Pessoa in g:
		var levou := 0.0
		var cid := str(c2.ficha.get("id", ""))
		r["itens"][cid] = []
		while levou < justa * 0.999 and not itens.is_empty():
			var melhor := -1
			var mv := -INF
			for i in itens.size():
				var id := str(itens[i]["id"])
				var d := Inventario.item(id)
				var v := float(d.get("valor", 0))
				# o que melhora o que veste vem primeiro
				var nota := v + (10000.0 * ganho(c2, id) if ganho(c2, id) > 0 else 0.0)
				if levou + v > justa * 1.25 and levou > 0.0:
					continue
				if nota > mv:
					mv = nota
					melhor = i
			if melhor < 0:
				break
			var e2: Dictionary = itens[melhor]
			var uma: Dictionary = e2.duplicate(true)
			uma["qtd"] = 1
			if Inventario.dar_entrada(c2.ficha, uma) > 0:
				break
			levou += float(Inventario.item(str(e2["id"])).get("valor", 0))
			(r["itens"][cid] as Array).append(str(e2["id"]))
			if int(e2.get("qtd", 1)) > 1:
				e2["qtd"] = int(e2["qtd"]) - 1
			else:
				itens.remove_at(melhor)
			if ganho(c2, str(uma["id"])) > 0:
				Inventario.equipar(c2, str(uma["id"]))
	bolsa.conteudo["itens"] = itens
	if bolsa.vazio():
		bolsa.queue_free()
	else:
		bolsa.montar_visual()
	Barramento.emitir("saque_dividido", {"alvo": str(lider.ficha.get("id", "")), "grupo": g.size()})
	return r
