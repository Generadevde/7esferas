class_name ItemNoChao
extends Node3D
## Coisas caídas no chão (baú quebrado, quem morreu): um saco que se pega com F.
## Some quando pega tudo. Vai para o save do mundo (coletor "itens_no_chao").
## Mostra o nome e a raridade (cor, brilho e, do raro para cima, um feixe de luz).

var conteudo := {"itens": [], "ouro": 0}
var _t := 0.0
var _visual: Node3D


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
	montar_visual()


## Refaz o saco, a luz, o feixe e o nome (quando o conteúdo muda).
func montar_visual() -> void:
	if _visual and is_instance_valid(_visual):
		_visual.queue_free()
	_visual = Node3D.new()
	add_child(_visual)
	var mi := MeshInstance3D.new()
	var itens: Array = conteudo.get("itens", [])
	if itens.size() == 1:
		mi.mesh = FormaItem.malha(Inventario.item(str(itens[0]["id"])))
	else:
		mi.mesh = FormaItem.malha({"id": "saco", "forma": "saco", "cor": "8a6a46"})
	FormaPeca.materiais()
	mi.material_override = FormaPeca.mat_normal
	_visual.add_child(mi)
	var rar := Raridade.melhor(itens)
	var cor := Color.html(str(rar.get("cor", "c8c4bc")))
	var luz := OmniLight3D.new()
	luz.light_color = cor.lerp(Color(1.0, 0.85, 0.5), 0.3 if int(rar["ordem"]) > 0 else 1.0)
	luz.light_energy = 0.4 + float(rar.get("brilho", 0.0))
	luz.omni_range = 1.5 + float(rar.get("brilho", 0.0))
	luz.position = Vector3(0, 0.5, 0)
	_visual.add_child(luz)
	if bool(rar.get("feixe", false)):
		var feixe := MeshInstance3D.new()
		var c := CylinderMesh.new()
		c.top_radius = 0.06
		c.bottom_radius = 0.16
		c.height = 3.5
		c.radial_segments = 8
		c.rings = 1
		feixe.mesh = c
		var m := VisualMagia.mat_aura(cor, 0.9, 0.6)
		m.set_shader_parameter("dentro", 0.35)
		feixe.material_override = m
		feixe.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		feixe.position.y = 1.75
		_visual.add_child(feixe)
	var nome_l := Label3D.new()
	nome_l.text = titulo()
	nome_l.modulate = cor.lightened(0.15)
	nome_l.outline_modulate = Color(0, 0, 0, 0.8)
	nome_l.outline_size = 6
	nome_l.font_size = 20
	nome_l.pixel_size = 0.004
	nome_l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	nome_l.position.y = 0.75
	nome_l.visibility_range_end = 10.0
	nome_l.name = "Nome"
	_visual.add_child(nome_l)


## Nome curto que flutua em cima: o item (×qtd) ou "Bolsa (n coisas)".
func titulo() -> String:
	var itens: Array = conteudo.get("itens", [])
	if itens.size() == 1 and int(conteudo.get("ouro", 0)) <= 0:
		var q := int(itens[0].get("qtd", 1))
		return "%s%s" % [Inventario.item(str(itens[0]["id"])).get("nome", itens[0]["id"]), (" ×%d" % q) if q > 1 else ""]
	if itens.is_empty():
		return "%d de ouro" % int(conteudo.get("ouro", 0))
	return "Bolsa (%d)" % (itens.size() + (1 if int(conteudo.get("ouro", 0)) > 0 else 0))


func _process(delta: float) -> void:
	_t += delta
	if _visual:
		_visual.get_child(0).rotation.y += delta * 0.6


func nome() -> String:
	return Loot.texto(conteudo)


func pegar(p: Pessoa) -> String:
	var sobrou := Loot.entregar(p.ficha, conteudo)
	var pegou := conteudo.duplicate(true)
	conteudo = {"itens": sobrou, "ouro": 0}
	Raridade.tocar(_melhor_id(pegou), global_position)
	_avisar_pegou(p, pegou)
	if sobrou.is_empty():
		queue_free()
	else:
		montar_visual()
	return "Pegou: %s%s" % [Loot.texto(pegou), " (não coube tudo)" if not sobrou.is_empty() else ""]


## Pega uma entrada só (tela de saque). Devolve "" ou o motivo de não caber.
func pegar_um(p: Pessoa, i: int) -> String:
	var itens: Array = conteudo.get("itens", [])
	if i < 0 or i >= itens.size():
		return ""
	var e: Dictionary = itens[i]
	var s := Inventario.dar_entrada(p.ficha, e)
	var pegou := e.duplicate(true)
	pegou["qtd"] = int(e["qtd"]) - s
	if s > 0:
		e["qtd"] = s
	else:
		itens.remove_at(i)
	if int(pegou["qtd"]) > 0:
		Raridade.tocar(str(e["id"]), global_position)
		_avisar_pegou(p, {"itens": [pegou], "ouro": 0})
	_depois_de_mudar()
	return "Não coube tudo." if s > 0 else ""


func pegar_ouro(p: Pessoa) -> void:
	Inventario.mudar_ouro(p.ficha, int(conteudo.get("ouro", 0)))
	conteudo["ouro"] = 0
	_depois_de_mudar()


func vazio() -> bool:
	return (conteudo.get("itens", []) as Array).is_empty() and int(conteudo.get("ouro", 0)) <= 0


func _depois_de_mudar() -> void:
	if vazio():
		queue_free()
	else:
		montar_visual()


static func _melhor_id(l: Dictionary) -> String:
	var melhor := ""
	var o := -1
	for e: Dictionary in l.get("itens", []):
		var k := Raridade.ordem(str(e["id"]))
		if k > o:
			o = k
			melhor = str(e["id"])
	return melhor


## Coisa rara pega: avisa (Barramento "item_raro") para o HUD e a crônica.
func _avisar_pegou(p: Pessoa, l: Dictionary) -> void:
	for e: Dictionary in l.get("itens", []):
		var r := Raridade.de(str(e["id"]))
		if bool(r.get("aviso", false)):
			Barramento.emitir("item_raro", {"alvo": str(p.ficha.get("id", "")), "item": str(e["id"]), "raridade": str(r["id"]), "jogador": p.eh_jogador, "posicao": global_position})


func estado() -> Dictionary:
	return {"pos": [global_position.x, global_position.y, global_position.z], "conteudo": conteudo}
