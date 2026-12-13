class_name Memoria
extends RefCounted
## Memória de cada pessoa (ficha.memoria): o que viu, o que ouviu dizer e o
## que fizeram com ela. Lista curta (as mais fracas vão sumindo). Quem viu
## sabe de verdade; quem ouviu de alguém sabe como boato (confiança menor).
## É daqui que as falas tiram "o que essa pessoa sabe" — nunca inventam.

const MAX := 30
const RAIO_TESTEMUNHA := 30.0


static func lembrar(f: Dictionary, m: Dictionary) -> void:
	var lista: Array = f.get("memoria", [])
	# não repete a mesma lembrança
	for x: Dictionary in lista:
		if str(x.get("evento", "")) != "" and x.get("evento") == m.get("evento"):
			if float(m.get("confianca", 1.0)) > float(x.get("confianca", 1.0)):
				x["confianca"] = m["confianca"]
			return
	m["dia"] = Relogio.dia()
	lista.append(m)
	if lista.size() > MAX:
		lista.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return _forca(a) > _forca(b))
		lista.resize(MAX)
	f["memoria"] = lista


static func _forca(m: Dictionary) -> float:
	return float(m.get("peso", 1.0)) * float(m.get("confianca", 1.0)) - (Relogio.dia() - int(m.get("dia", 0))) * 0.02


## Quem estava perto viu: todos guardam a lembrança (com o id da crônica).
static func testemunhas(arvore: SceneTree, pos: Vector3, m: Dictionary, exceto: Array = []) -> int:
	var n := 0
	for o: Node in arvore.get_nodes_in_group("pessoas"):
		var p := o as Pessoa
		if p == null or not p.viva() or p.eh_bicho() or exceto.has(str(p.ficha.get("id", ""))):
			continue
		if p.global_position.distance_to(pos) <= RAIO_TESTEMUNHA:
			var c := m.duplicate(true)
			c["viu"] = true
			c["confianca"] = 1.0
			lembrar(p.ficha, c)
			n += 1
	return n


## Conversa: passa uma lembrança como boato (o que se ouviu vale menos).
static func contar(de: Dictionary, para: Dictionary, rng: RandomNumberGenerator) -> Dictionary:
	var lista: Array = (de.get("memoria", []) as Array).filter(func(x: Dictionary) -> bool: return str(x.get("evento", "")) != "" and float(x.get("confianca", 1.0)) >= 0.3)
	if lista.is_empty():
		return {}
	var m: Dictionary = (lista[rng.randi() % lista.size()] as Dictionary).duplicate(true)
	m["viu"] = false
	m["confianca"] = snappedf(float(m.get("confianca", 1.0)) * 0.7, 0.01)
	m["contou"] = str(de.get("id", ""))
	lembrar(para, m)
	return m


static func sabe(f: Dictionary, tipo: String) -> Array:
	return (f.get("memoria", []) as Array).filter(func(x: Dictionary) -> bool: return str(x.get("tipo", "")) == tipo)
