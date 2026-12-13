class_name Raridade
extends RefCounted
## Raridades (Registro "raridades"): nome, cor, brilho e feixe no chão, som ao
## pegar e se avisa. Todo item tem uma; quem não diz é "comum". Raridade,
## poder e valor não são a mesma coisa (ITENS 02).

const PADRAO := {"id": "comum", "nome": "Comum", "ordem": 0, "cor": "c8c4bc", "brilho": 0.0, "feixe": false, "som": "clique", "tom": 1.0, "aviso": false}


static func de_id(id: String) -> Dictionary:
	if Registro.existe("raridades", id):
		var r := PADRAO.duplicate()
		r.merge(Registro.obter("raridades", id), true)
		return r
	return PADRAO.duplicate()


## A raridade de um item (definição ou id).
static func de(item: Variant) -> Dictionary:
	var d: Dictionary = item if item is Dictionary else Inventario.item(str(item))
	return de_id(str(d.get("raridade", "comum")))


static func ordem(item: Variant) -> int:
	return int(de(item).get("ordem", 0))


static func cor(item: Variant) -> Color:
	return Color.html(str(de(item).get("cor", "c8c4bc")))


static func nome(item: Variant) -> String:
	return str(de(item).get("nome", "Comum"))


## Todas, da mais comum para a mais rara.
static func todas() -> Array:
	var l := Registro.todos("raridades").duplicate()
	if l.is_empty():
		l = [PADRAO]
	l.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a.get("ordem", 0)) < int(b.get("ordem", 0)))
	return l


## A mais rara de uma lista de entradas {id, qtd}.
static func melhor(entradas: Array) -> Dictionary:
	var m := de_id("comum")
	for e: Dictionary in entradas:
		var r := de(str(e.get("id", "")))
		if int(r["ordem"]) > int(m["ordem"]):
			m = r
	return m


## Som de pegar, pela raridade (o comum é um clique baixinho).
static func tocar(item: Variant, onde := Vector3.INF) -> void:
	var r := de(item)
	if onde == Vector3.INF:
		Sons.tocar(str(r["som"]), -6.0 if int(r["ordem"]) == 0 else -2.0, float(r["tom"]))
	else:
		Sons.tocar_3d(str(r["som"]), onde, -6.0 if int(r["ordem"]) == 0 else -2.0, float(r["tom"]))
