class_name Vizinhanca
extends RefCounted
## Quem está perto de um ponto, sem olhar o mundo inteiro (IA_MUNDO_VIVO 18:
## "consultas espaciais eficientes"). Uma grade de 16 m com as pessoas e os
## bichos que têm corpo, refeita no máximo uma vez por quadro de física, na
## primeira pergunta do quadro.

const CELULA := 16.0

static var _grade := {}        # Vector2i -> Array de Pessoa
static var _quadro := -1
static var _todos: Array = []


static func _refazer(arvore: SceneTree) -> void:
	var q := Engine.get_physics_frames()
	if q == _quadro:
		return
	_quadro = q
	_grade.clear()
	_todos = arvore.get_nodes_in_group("pessoas")
	for n: Node in _todos:
		var p := n as Pessoa
		if p == null or not p.is_inside_tree():
			continue
		var c := Vector2i(floori(p.global_position.x / CELULA), floori(p.global_position.z / CELULA))
		if not _grade.has(c):
			_grade[c] = []
		(_grade[c] as Array).append(p)


## As pessoas (e bichos) a até `raio` de `pos` (no plano), sem uma ordem certa.
static func perto(no: Node, pos: Vector3, raio: float) -> Array:
	if no == null or not no.is_inside_tree():
		return []
	_refazer(no.get_tree())
	var r: Array = []
	var c0 := Vector2i(floori((pos.x - raio) / CELULA), floori((pos.z - raio) / CELULA))
	var c1 := Vector2i(floori((pos.x + raio) / CELULA), floori((pos.z + raio) / CELULA))
	var r2 := raio * raio
	for x in range(c0.x, c1.x + 1):
		for z in range(c0.y, c1.y + 1):
			var l: Variant = _grade.get(Vector2i(x, z))
			if l == null:
				continue
			for pv: Variant in l:
				if is_instance_valid(pv) and (pv as Node).is_inside_tree():
					var d := (pv as Node3D).global_position - pos
					if d.x * d.x + d.z * d.z <= r2:
						r.append(pv)
	return r


## Todo mundo com corpo (a mesma lista do grupo, guardada no quadro).
static func todos(no: Node) -> Array:
	if no == null or not no.is_inside_tree():
		return []
	_refazer(no.get_tree())
	return _todos.filter(func(x: Variant) -> bool: return is_instance_valid(x))


## Esquece a grade (testes que trocam de mundo no mesmo quadro).
static func limpar() -> void:
	_quadro = -1
	_grade.clear()
	_todos = []
