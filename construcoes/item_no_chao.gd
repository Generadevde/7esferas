class_name ItemNoChao
extends Node3D
## Coisas caídas no chão (baú quebrado, quem morreu): um saco que se pega com F.
## Some quando pega tudo. Vai para o save do mundo (coletor "itens_no_chao").
## Mostra o nome e a raridade (cor, brilho e, do raro para cima, um feixe de luz).
## Tem dono (quem largou ou quem morreu): pegar o que é de outro, à vista de
## alguém, é furto ou saque. Some com o tempo (comum depressa, a bolsa de quem
## morreu demora mais, raro fica). Caindo perto de outra bolsa, junta. Cai
## com um pulinho até o chão. NPCs pegam (bandidos, gananciosos, quem precisa).

const DURA_HORAS := {"comum": 24.0, "incomum": 48.0}
const DURA_MORTE := 72.0
const JUNTAR := 1.2

var conteudo := {"itens": [], "ouro": 0}
var dono := ""            # id de quem largou / quem morreu ("" = de ninguém)
var tipo := "loot"        # loot, morte, largado
var criado := 0.0         # Relogio.minutos
var _t := 0.0
var _visual: Node3D
var _vel := Vector3.ZERO
var _caindo := false


static func criar(onde: Vector3, c: Dictionary, m: Mundo, quem := "", como := "loot") -> ItemNoChao:
	if (c.get("itens", []) as Array).is_empty() and int(c.get("ouro", 0)) <= 0:
		return null
	# perto de outra bolsa do mesmo dono e do mesmo tipo: junta
	if m and m.is_inside_tree():
		for o: Node in m.get_tree().get_nodes_in_group("itens_no_chao"):
			var b := o as ItemNoChao
			if b and is_instance_valid(b) and not b.is_queued_for_deletion() and b.dono == quem and b.tipo == como and b.global_position.distance_to(onde) < JUNTAR:
				b.conteudo["ouro"] = int(b.conteudo.get("ouro", 0)) + int(c.get("ouro", 0))
				var l: Array = b.conteudo.get("itens", [])
				l.append_array((c.get("itens", []) as Array).duplicate(true))
				b.conteudo["itens"] = Loot.juntar(l)
				b.criado = Relogio.minutos
				if b._visual:
					b.montar_visual()
				return b
	var n := ItemNoChao.new()
	n.conteudo = c.duplicate(true)
	n.conteudo["itens"] = Loot.juntar(n.conteudo.get("itens", []))
	n.dono = quem
	n.tipo = como
	n.criado = Relogio.minutos
	var pai: Node = m.entidades if m and m.entidades else (Engine.get_main_loop() as SceneTree).root
	pai.add_child(n)
	var chao := m.dados.altura(onde.x, onde.z) if m else onde.y
	# cai de um pouco acima, com um empurrãozinho
	n.global_position = Vector3(onde.x, maxf(onde.y, chao) + 0.6, onde.z)
	n._vel = Vector3(randf_range(-1.0, 1.0), 2.0, randf_range(-1.0, 1.0))
	n._caindo = true
	return n


## Quanto dura no chão (horas do mundo; -1 = fica).
func dura() -> float:
	var r := Raridade.melhor(conteudo.get("itens", []))
	if int(r.get("ordem", 0)) >= 2:
		return -1.0
	if tipo == "morte":
		return DURA_MORTE
	return float(DURA_HORAS.get(str(r["id"]), 24.0))


## Já passou do tempo? (o mundo limpa de hora em hora)
func vencido() -> bool:
	var d := dura()
	return d > 0.0 and (Relogio.minutos - criado) / 60.0 > d


## Pegar isto é crime? (de quem não é você nem inimigo seu)
func de_outro(p: Pessoa) -> bool:
	if dono == "" or dono == str(p.ficha.get("id", "")):
		return false
	var o := MarcasPessoa.achar_pessoa(dono)
	if o and (Relacoes.hostil(p, o) or Relacoes.hostil(o, p)):
		return false
	if o and Relacoes.lider(o) == p:
		return false
	# de um bandido ou inimigo morto, não é crime
	if tipo == "morte" and o == null:
		return false
	return true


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
	if _caindo:
		_cair(delta)
	if _visual:
		_visual.get_child(0).rotation.y += delta * 0.6


## Física simples ao cair: gravidade, um quique e para no chão.
func _cair(dt: float) -> void:
	_vel.y -= 9.8 * dt
	var p := global_position + _vel * dt
	var m := get_parent().get_parent() as Mundo if get_parent() else null
	var chao := m.dados.altura(p.x, p.z) + 0.05 if m and m.dados else p.y - 1.0
	if m == null:
		chao = global_position.y - 0.6 if _t < 0.01 else chao
	if p.y <= chao:
		p.y = chao
		if absf(_vel.y) > 1.5:
			_vel = Vector3(_vel.x * 0.4, -_vel.y * 0.3, _vel.z * 0.4)
			Sons.tocar_3d("passo", p, -12.0, 1.4)
		else:
			_caindo = false
			_vel = Vector3.ZERO
	global_position = p
	if _t > 3.0:
		_caindo = false


func nome() -> String:
	return Loot.texto(conteudo)


func pegar(p: Pessoa) -> String:
	_crime(p)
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
	_crime(p)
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


## Pegou o que é de outro: furto (de quem largou) ou saque (de quem morreu).
func _crime(p: Pessoa) -> void:
	if not de_outro(p) or bool(get_meta("crime_feito", false)):
		return
	set_meta("crime_feito", true)
	Barramento.emitir("pegou_de_outro", {"quem": str(p.ficha.get("id", "")), "dono": dono, "tipo": tipo, "posicao": global_position})
	if Sociedade.atual:
		Sociedade.atual.crime(p, "saque" if tipo == "morte" else "furto", global_position, MarcasPessoa.achar_pessoa(dono))


func pegar_ouro(p: Pessoa) -> void:
	_crime(p)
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
	return {"pos": [global_position.x, global_position.y, global_position.z], "conteudo": conteudo, "dono": dono, "tipo": tipo, "criado": criado}
