class_name ItemNoChao
extends Node3D
## Coisas caídas no chão (baú quebrado, quem morreu): um saco que se pega com F.
## Some quando pega tudo. Vai para o save do mundo (coletor "itens_no_chao").

var conteudo := {"itens": [], "ouro": 0}
var _t := 0.0


static func criar(onde: Vector3, c: Dictionary, m: Mundo) -> ItemNoChao:
	if (c.get("itens", []) as Array).is_empty() and int(c.get("ouro", 0)) <= 0:
		return null
	var n := ItemNoChao.new()
	n.conteudo = c.duplicate(true)
	(m.entidades if m and m.entidades else null).add_child(n)
	n.global_position = Vector3(onde.x, (m.dados.altura(onde.x, onde.z) if m else onde.y) + 0.05, onde.z)
	return n


func _ready() -> void:
	add_to_group("itens_no_chao")
	var mi := MeshInstance3D.new()
	var itens: Array = conteudo.get("itens", [])
	if itens.size() == 1:
		mi.mesh = FormaItem.malha(Inventario.item(str(itens[0]["id"])))
	else:
		mi.mesh = FormaItem.malha({"id": "saco", "forma": "saco", "cor": "8a6a46"})
	FormaPeca.materiais()
	mi.material_override = FormaPeca.mat_normal
	add_child(mi)
	var luz := OmniLight3D.new()
	luz.light_color = Color(1.0, 0.85, 0.5)
	luz.light_energy = 0.4
	luz.omni_range = 1.5
	luz.position = Vector3(0, 0.5, 0)
	add_child(luz)


func _process(delta: float) -> void:
	_t += delta
	rotation.y += delta * 0.6


func nome() -> String:
	return Loot.texto(conteudo)


func pegar(p: Pessoa) -> String:
	var sobrou := Loot.entregar(p.ficha, conteudo)
	var pegou := conteudo.duplicate(true)
	conteudo = {"itens": sobrou, "ouro": 0}
	if sobrou.is_empty():
		queue_free()
	return "Pegou: %s%s" % [Loot.texto(pegou), " (não coube tudo)" if not sobrou.is_empty() else ""]


func estado() -> Dictionary:
	return {"pos": [global_position.x, global_position.y, global_position.z], "conteudo": conteudo}
