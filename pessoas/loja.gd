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
	for par: Array in m.get("estoque", []):
		var id := str(par[0])
		var unico := str(Inventario.item(id).get("raridade", "")) in ["rara", "lendaria", "unica"]
		if unico and not primeira:
			continue
		var falta := int(par[1]) - Inventario.quantos(f, id)
		if falta > 0:
			Inventario.dar(f, id, falta)
	if Inventario.ouro(f) < int(m.get("caixa", 50)):
		f["ouro"] = int(m.get("caixa", 50))
