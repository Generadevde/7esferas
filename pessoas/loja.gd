class_name Loja
extends RefCounted
## Loja de um NPC pelo modelo (dados/lojas, editável): o da ficha ("loja")
## ou o da profissão. Estoque e ouro são de verdade, na ficha de quem vende.
## Repõe uma vez por dia do mundo, sem criar ouro do nada (o caixa só volta
## ao mínimo do modelo) e sem trazer de volta item raro ou lendário que já
## foi vendido. Abre e fecha pelo horário do modelo.


static func modelo(f: Dictionary) -> Dictionary:
	var proprio := str(f.get("loja", ""))
	if proprio != "" and Registro.existe("lojas", proprio):
		return Registro.obter("lojas", proprio)
	var prof := str(f.get("profissao", ""))
	if prof == "":
		return {}
	for l: Dictionary in Registro.todos("lojas"):
		if (l.get("profissoes", []) as Array).has(prof):
			return l
	return {}


static func vende(f: Dictionary) -> bool:
	return not (modelo(f).get("estoque", []) as Array).is_empty()


static func aberta(f: Dictionary) -> bool:
	var h: Array = modelo(f).get("horario", [0, 24])
	var agora := Relogio.hora()
	var a := float(h[0])
	var b := float(h[1])
	if a <= b:
		return agora >= a and agora < b
	return agora >= a or agora < b


static func texto_horario(f: Dictionary) -> String:
	var h: Array = modelo(f).get("horario", [0, 24])
	return "das %dh às %dh" % [int(h[0]), int(h[1])]


## Aceita comprar este item do jogador?
static func compra(f: Dictionary, item_id: String) -> bool:
	var cats: Array = modelo(f).get("compra", [])
	return cats.is_empty() or cats.has(str(Inventario.item(item_id).get("tipo", "")))


static func preparar(p: Pessoa) -> void:
	preparar_f(p.ficha)


static func preparar_f(f: Dictionary) -> void:
	var m := modelo(f)
	if m.is_empty() or int(f.get("estoque_dia", -1)) == Relogio.dia():
		return
	var primeira := not f.has("estoque_dia")
	f["estoque_dia"] = Relogio.dia()
	# o que se fabrica é feito no dia (ITENS 06: produção abastece a loja):
	# um dia de trabalho (8 h) e o material comprado com o caixa da loja
	var minutos := 480.0
	for par: Array in m.get("estoque", []):
		var id := str(par[0])
		var unico := str(Inventario.item(id).get("raridade", "")) in ["rara", "lendaria", "unica"] or bool(Inventario.item(id).get("unico", false))
		if unico and not primeira:
			continue
		var falta := int(par[1]) - Inventario.quantos(f, id)
		if falta <= 0:
			continue
		var rec := receita_de(id)
		if primeira or rec.is_empty():
			Inventario.dar(f, id, falta)
			continue
		var por_vez := maxi(1, int((rec.get("saida", {}) as Dictionary).get("qtd", 1)))
		while falta > 0 and minutos >= float(rec.get("minutos", 30)):
			var custo := 0
			for e: Dictionary in rec.get("entradas", []):
				if e.has("id"):
					var tem := Inventario.quantos(f, str(e["id"]))
					custo += maxi(0, int(e.get("qtd", 1)) - tem) * int(Inventario.item(str(e["id"])).get("valor", 1))
			if Inventario.ouro(f) < custo:
				break
			Inventario.mudar_ouro(f, -custo)
			for e2: Dictionary in rec.get("entradas", []):
				if e2.has("id"):
					Inventario.tirar(f, str(e2["id"]), mini(int(e2.get("qtd", 1)), Inventario.quantos(f, str(e2["id"]))))
			Inventario.dar(f, id, mini(por_vez, falta))
			f["produziu"] = int(f.get("produziu", 0)) + mini(por_vez, falta)
			falta -= por_vez
			minutos -= float(rec.get("minutos", 30))
	_por_livros(f, m)
	if Inventario.ouro(f) < int(m.get("caixa", 50)):
		f["ouro"] = int(m.get("caixa", 50))


## Livros à venda (1.5): o livreiro e o mercador arcano têm "livros" no modelo;
## a cada dia completam com livros de peça e tomos, mais da esfera do reino
## da loja (às vezes de outra: dá para comprar e revender).
static func _por_livros(f: Dictionary, m: Dictionary) -> void:
	var n := int(m.get("livros", 0))
	if n <= 0:
		return
	var tem := 0
	for e: Dictionary in Inventario.lista(f):
		if str(Inventario.item(str(e["id"])).get("gerado", "")) == "livros":
			tem += int(e.get("qtd", 1))
	if tem >= n:
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([str(f.get("id", "")), Relogio.dia()])
	var esf := str(Registro.obter("reinos", str(f.get("reino", ""))).get("esfera", f.get("esfera", "")))
	var pecas: Array = Loot.itens_do_filtro({"etiqueta": "livro_" + esf}) if esf != "" else []
	var tomos: Array = Loot.itens_do_filtro({"etiqueta": "tomo_" + esf}) if esf != "" else []
	var outros: Array = Loot.itens_do_filtro({"etiqueta": "livro_peca"})
	for k in n - tem:
		var de: Array = tomos if rng.randf() < 0.3 and not tomos.is_empty() else (pecas if rng.randf() < 0.8 and not pecas.is_empty() else outros)
		if de.is_empty():
			continue
		Inventario.dar(f, str(de[rng.randi() % de.size()]), 1)


## A receita que faz este item (a primeira; desmontar não conta).
static func receita_de(id: String) -> Dictionary:
	for r: Dictionary in Registro.todos("receitas"):
		if str((r.get("saida", {}) as Dictionary).get("id", "")) == id and str(r.get("tipo", "")) != "desmontar":
			return r
	return {}
