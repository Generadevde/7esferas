class_name VisualEquipamento
extends RefCounted
## O que a pessoa veste aparece no corpo (jogador e NPC iguais, ITENS 04:
## "equipamentos devem alterar aparência").
##
## Jeitos (campo "visual" do item, ou pelo lugar e pelo material):
##   tingir   a roupa daquela região (peças Quaternius) ganha a cor do item
##   capuz    o capuz Quaternius, tingido
##   elmo, peitoral, ombreira, mantelete, manopla, cinto, grevas, botas,
##   capa, mochila, escudo, amuleto, anel, pendurado: peças low poly presas
##   nos ossos, medidas no próprio corpo (homem, mulher, criança servem)
##   nada     não aparece
## A camada de aparência (roupa cosmética) fica por cima; "esconder" tira só
## o visual. Peça quebrada aparece escurecida.

const Q := "res://assets/quaternius/"
const SHADER_TINGIR := "res://pessoas/tingir_roupa.gdshader"
const REGIAO_TINGIR := {"corpo": "corpo", "pernas": "pernas", "pes": "pes", "maos": "bracos"}
const ESTILOS := ["", "tingir", "capuz", "elmo", "peitoral", "ombreira", "mantelete", "manopla", "cinto", "grevas", "botas",
	"capa", "mochila", "escudo", "amuleto", "anel", "pendurado", "nada"]
const NOMES_ESTILO := {"": "Automático (pelo lugar e material)", "tingir": "Tingir a roupa", "capuz": "Capuz", "elmo": "Elmo",
	"peitoral": "Peitoral de placas", "ombreira": "Ombreiras", "mantelete": "Mantelete", "manopla": "Manoplas / braçadeiras",
	"cinto": "Cinto", "grevas": "Grevas", "botas": "Botas de placa", "capa": "Capa", "mochila": "Mochila", "escudo": "Escudo",
	"amuleto": "Amuleto", "anel": "Anel", "pendurado": "Pendurado no cinto", "nada": "Não aparece"}
const DETALHES := ["", "chifres", "crista"]

static var _verts := {}      # sexo|traje|regiao -> PackedVector3Array
static var _pecas := {}      # chave -> Array de {osso, malha, mat}
static var _mats := {}


# ---------------------------------------------------------------- refazer

static func refazer(p: Pessoa) -> void:
	if p.corpo is Corpo:
		refazer_corpo(p.corpo as Corpo, p.ficha)


## O mesmo, para um corpo solto (prévia do editor, criar pessoa).
static func refazer_corpo(c: Corpo, f: Dictionary) -> void:
	if c.esqueleto == null:
		return
	_limpar(c)
	var eq: Dictionary = (f.get("equip", {}) as Dictionary).duplicate()
	var ap: Dictionary = f.get("aparencia_equip", {})
	for s: String in ap:
		eq[s] = ap[s]
	for s2: Variant in f.get("esconder", []):
		eq.erase(str(s2))
	var est: Dictionary = f.get("equip_estado", {})
	var cobre_cabeca := false
	for slot: String in eq:
		var d := Inventario.item(str(eq[slot]))
		if d.is_empty() or slot == "sela":
			continue
		var gasto := not ap.has(slot) and Equipamento.quebrado_def(d, est.get(slot, {}))
		var estilo := estilo_de(slot, d)
		if estilo in ["capuz", "elmo"]:
			cobre_cabeca = true
		_vestir(c, slot, d, estilo, gasto)
	for mi: MeshInstance3D in c.malhas_da_regiao("cabelo"):
		mi.visible = not cobre_cabeca
	for mi2: MeshInstance3D in c.malhas_da_regiao("capuz"):
		mi2.visible = not eq.has("cabeca")
	for mi3: MeshInstance3D in c.malhas_da_regiao("ombreira"):
		mi3.visible = not eq.has("ombros")


static func _limpar(c: Corpo) -> void:
	for n: Variant in c.get_meta("equip_nos", []):
		if is_instance_valid(n):
			var no := n as Node
			if no.get_parent():
				no.get_parent().remove_child(no)
			no.queue_free()
	c.set_meta("equip_nos", [])
	for mi: Variant in c.get_meta("equip_tingidos", []):
		if is_instance_valid(mi):
			var m := mi as MeshInstance3D
			for i in m.mesh.get_surface_count():
				m.set_surface_override_material(i, null)
	c.set_meta("equip_tingidos", [])


static func _guardar(c: Corpo, n: Node) -> void:
	var l: Array = c.get_meta("equip_nos", [])
	l.append(n)
	c.set_meta("equip_nos", l)


## O jeito de mostrar a peça.
static func estilo_de(slot: String, d: Dictionary) -> String:
	var v := str(d.get("visual", ""))
	if v != "":
		return v
	var mat := material_de(d)
	var forma := str(d.get("forma", ""))
	match slot:
		"arma":
			return "arma"
		"cabeca":
			return "capuz" if mat in ["tecido", "couro"] or forma == "capuz" else "elmo"
		"ombros":
			return "mantelete" if mat == "tecido" else "ombreira"
		"corpo":
			return "tingir" if mat in ["tecido", "couro"] else "peitoral"
		"maos":
			return "manopla"
		"cinto":
			return "cinto"
		"pernas":
			return "tingir" if mat in ["tecido", "couro"] else "grevas"
		"pes":
			return "tingir" if mat in ["tecido", "couro"] else "botas"
		"capa":
			return "capa"
		"costas":
			return "capa" if forma == "manto" else "mochila"
		"mao_esquerda":
			return "arma_esquerda" if str(d.get("tipo", "")) == "arma" else "escudo"
		"amuleto":
			return "amuleto"
		"anel_1", "anel_2":
			return "anel"
		"acessorio":
			return "pendurado"
	# slot do criador: pelo tipo de peça
	return estilo_de(str(d.get("slot", "")), d) if str(d.get("slot", "")) != slot and str(d.get("slot", "")) != "" else "pendurado"


static func material_de(d: Dictionary) -> String:
	var m := str(d.get("material", ""))
	if m != "":
		return m
	match str(d.get("forma", "")):
		"capuz", "manto":
			return "tecido"
	return "couro" if str(d.get("tipo", "")) == "armadura" else "ferro"


static func tipo_mat(d: Dictionary) -> String:
	match material_de(d):
		"tecido", "la":
			return "tecido"
		"couro", "osso", "madeira":
			return "couro"
	return "metal"


# ---------------------------------------------------------------- vestir

## Como cada família fica na mão direita (posição e giro em graus, no osso da
## mão; o +Y da malha é o comprimento da arma). Revisão de 13/12: as garras
## saem dos nós dos dedos, o arco é seguro pelo meio e a besta aponta para a
## frente, deitada.
const PEGADAS := {
	"padrao": [Vector3(0, 0.06, 0.02), Vector3(90, 0, 0)],
	"garras": [Vector3(0, 0.07, 0.02), Vector3(0, 0, 0)],
	"arco": [Vector3(0, 0.06, -0.28), Vector3(90, 0, 0)],
	"besta": [Vector3(0, 0.05, 0.03), Vector3(0, 0, 0)],
}


static func pegada(fam: String) -> Transform3D:
	var pg: Array = PEGADAS.get(fam, PEGADAS["padrao"])
	var r: Vector3 = pg[1]
	return Transform3D(Basis.from_euler(Vector3(deg_to_rad(r.x), deg_to_rad(r.y), deg_to_rad(r.z))), pg[0])


static func _vestir(c: Corpo, slot: String, d: Dictionary, estilo: String, gasto: bool) -> void:
	var cor := Color.html(str(d.get("cor", "888888")))
	match estilo:
		"nada":
			return
		"arma":
			var mi := MeshInstance3D.new()
			mi.mesh = FormaItem.malha(d)
			FormaPeca.materiais()
			mi.material_override = FormaPeca.mat_normal
			mi.transform = pegada(Armas.familia_do_item(d))
			c.anexar("hand_r", mi)
			c.set_meta("arma_no", mi)
			c.set_meta("arma_familia", Armas.familia_do_item(d))
			c.set_meta("arma_guardada", false)
			c.set_meta("arma_guardar", str(Registro.obter("familias_arma", Armas.familia_do_item(d)).get("guardar", "cintura")))
			_guardar(c, mi)
			return
		"arma_esquerda":
			var me := MeshInstance3D.new()
			me.mesh = FormaItem.malha(d)
			FormaPeca.materiais()
			me.material_override = FormaPeca.mat_normal
			me.rotation_degrees = Vector3(90, 0, 0)
			me.position = Vector3(0, 0.06, 0.02)
			c.anexar("hand_l", me)
			c.set_meta("arma_esq_no", me)
			_guardar(c, me)
			return
		"tingir":
			_tingir(c, str(REGIAO_TINGIR.get(slot, slot)), cor, tipo_mat(d), gasto)
			return
		"capuz":
			var sexo := str(c.aparencia.get("sexo", "Male"))
			var postas := c._por_peca(Q + "trajes/%s_Ranger_Head_Hood.gltf" % sexo, true, Color(-1, 0, 0), "equip")
			for m: MeshInstance3D in postas:
				_tingir_malha(c, m, cor, tipo_mat(d), gasto, true)
				_guardar(c, m)
			return
		"pendurado":
			var mp := MeshInstance3D.new()
			mp.mesh = FormaItem.malha(d)
			FormaPeca.materiais()
			mp.material_override = FormaPeca.mat_normal
			var ua := absf(c.repouso("upperarm_l").origin.x)
			var pos := Vector3(ua * 0.95, c.repouso("pelvis").origin.y - 0.02, c.repouso("pelvis").origin.z)
			mp.transform = c.repouso("pelvis").affine_inverse() * Transform3D(Basis().scaled(Vector3.ONE * 0.55), pos)
			c.anexar("pelvis", mp)
			_guardar(c, mp)
			return
	for pc: Dictionary in pecas(c, slot, d, estilo):
		var mi2 := MeshInstance3D.new()
		mi2.mesh = pc["malha"]
		mi2.material_override = _mat_da_peca(str(pc["mat"]), d, gasto)
		mi2.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		if estilo == "elmo":
			mi2.layers = Corpo.CAMADA_CABECA
		if pc.has("pivo"):
			# capa: presa pelo ponto dos ombros, pendurada de pé
			var piv: Vector3 = pc["pivo"]
			var seg := CapaPendurada.new()
			seg.corpo = c
			seg.transform = c.repouso(str(pc["osso"])).affine_inverse() * Transform3D(Basis(), piv)
			mi2.transform = Transform3D(Basis(), -piv)
			seg.add_child(mi2)
			c.anexar(str(pc["osso"]), seg)
			_guardar(c, seg)
			continue
		mi2.transform = c.repouso(str(pc["osso"])).affine_inverse()
		c.anexar(str(pc["osso"]), mi2)
		_guardar(c, mi2)


static func _mat_da_peca(qual: String, d: Dictionary, gasto: bool) -> Material:
	var cor := Color.html(str(d.get("cor", "888888")))
	var cor2 := Color.html(str(d.get("cor2", ""))) if str(d.get("cor2", "")) != "" else Color("c9a24a")
	match qual:
		"detalhe":
			return _mat("metal", cor2, gasto)
		"gema":
			return _mat("gema", cor, false)
		"cordao":
			return _mat("couro", Color("3a2a1c"), false)
		"forro":
			return _mat("couro", cor.darkened(0.35), gasto)
	return _mat(tipo_mat(d), cor, gasto)


static func _mat(tipo: String, cor: Color, gasto: bool) -> Material:
	var chave := "%s|%s|%s" % [tipo, cor.to_html(false), gasto]
	if _mats.has(chave):
		return _mats[chave]
	var m := StandardMaterial3D.new()
	m.albedo_color = cor.darkened(0.45) if gasto else cor
	match tipo:
		"metal":
			m.metallic = 0.25 if gasto else 0.55
			m.roughness = 0.75 if gasto else 0.4
			m.metallic_specular = 0.7
		"couro":
			m.roughness = 0.8
		"tecido":
			m.roughness = 0.95
		"gema":
			m.roughness = 0.15
			m.metallic = 0.15
			m.emission_enabled = true
			m.emission = cor
			m.emission_energy_multiplier = 0.45
	_mats[chave] = m
	return m


static func _tingir(c: Corpo, regiao: String, cor: Color, tipo: String, gasto: bool) -> void:
	for mi: MeshInstance3D in c.malhas_da_regiao(regiao):
		_tingir_malha(c, mi, cor, tipo, gasto, false)


static func _tingir_malha(c: Corpo, mi: MeshInstance3D, cor: Color, tipo: String, gasto: bool, tudo: bool) -> void:
	var mudou := false
	for i in mi.mesh.get_surface_count():
		var orig := mi.mesh.surface_get_material(i)
		var nome := orig.resource_name if orig else ""
		if not tudo and not (nome.contains("Peasant") or nome.contains("Ranger")):
			continue    # pele fica como está
		var tex: Texture2D = (orig as BaseMaterial3D).albedo_texture if orig is BaseMaterial3D else null
		var chave := "t|%s|%s|%s|%s" % [tex.resource_path if tex else "", cor.to_html(false), tipo, gasto]
		if not _mats.has(chave):
			var sm := ShaderMaterial.new()
			sm.shader = load(SHADER_TINGIR) as Shader
			sm.set_shader_parameter("textura", tex)
			sm.set_shader_parameter("cor", cor)
			sm.set_shader_parameter("rugosidade", 0.95 if tipo == "tecido" else 0.75)
			sm.set_shader_parameter("metalico", 0.0)
			sm.set_shader_parameter("gasto", 0.6 if gasto else 0.0)
			_mats[chave] = sm
		mi.set_surface_override_material(i, _mats[chave])
		mudou = true
	if mudou:
		var l: Array = c.get_meta("equip_tingidos", [])
		l.append(mi)
		c.set_meta("equip_tingidos", l)


# ---------------------------------------------------------------- medidas do corpo

static func _chave_corpo(c: Corpo) -> String:
	return "%s|%s" % [c.aparencia.get("sexo", "Male"), c.aparencia.get("traje", "Peasant")]


static func verts(c: Corpo, regioes: Array) -> PackedVector3Array:
	var chave := _chave_corpo(c) + "|" + ",".join(regioes)
	if _verts.has(chave):
		return _verts[chave]
	var r := PackedVector3Array()
	for reg: String in regioes:
		for mi: MeshInstance3D in c.malhas_da_regiao(reg):
			for s in mi.mesh.get_surface_count():
				r.append_array(mi.mesh.surface_get_arrays(s)[Mesh.ARRAY_VERTEX])
	_verts[chave] = r
	return r


## Corte do corpo numa faixa do eixo (0 x, 1 y, 2 z): centro e meia medida
## nos outros dois eixos. lado: +1 só x > 0, −1 só x < 0. lim_x: |x| máximo.
static func secao(vs: PackedVector3Array, eixo: int, pos: float, meia := 0.025, lado := 0, lim_x := 99.0) -> Dictionary:
	var mn := Vector3.INF
	var mx := -Vector3.INF
	var n := 0
	for v: Vector3 in vs:
		if absf(v[eixo] - pos) > meia:
			continue
		if lado != 0 and v.x * float(lado) <= 0.0:
			continue
		if absf(v.x) > lim_x:
			continue
		mn = mn.min(v)
		mx = mx.max(v)
		n += 1
	if n == 0:
		return {"ok": false, "c": Vector3.ZERO, "r": Vector3(0.05, 0.05, 0.05)}
	var cc := (mn + mx) * 0.5
	cc[eixo] = pos
	return {"ok": true, "c": cc, "r": (mx - mn) * 0.5, "min": mn, "max": mx}


static func _anel_y(s: Dictionary, y: float, m: float, a: float, rx_min := 0.0) -> Dictionary:
	var cc: Vector3 = s["c"]
	return {"c": Vector3(cc.x, y, cc.z), "ru": maxf(rx_min, float(s["r"].x) * m + a), "rv": float(s["r"].z) * m + a}


static func _anel_x(s: Dictionary, x: float, m: float, a: float) -> Dictionary:
	var cc: Vector3 = s["c"]
	return {"c": Vector3(x, cc.y, cc.z), "ru": float(s["r"].y) * m + a, "rv": float(s["r"].z) * m + a}


# ---------------------------------------------------------------- peças low poly

## As peças de um item no corpo: [{osso, malha, mat}]. Guardadas por corpo e item.
static func pecas(c: Corpo, slot: String, d: Dictionary, estilo: String) -> Array:
	var chave := "%s|%s|%s|%s|%s|%s|%s" % [_chave_corpo(c), slot, estilo, d.get("id", ""), material_de(d), d.get("detalhe", ""), d.get("forma", "")]
	if _pecas.has(chave):
		return _pecas[chave]
	var r: Array = []
	var o := func(osso: String) -> Vector3: return c.repouso(osso).origin
	var ua := absf((o.call("upperarm_l") as Vector3).x)
	var k := ua / 0.192
	var tronco := verts(c, ["corpo"])
	var tm := tipo_mat(d)
	var grosso := 1.0 if tm == "metal" else (0.55 if tm == "couro" else 0.35)
	var inf_m := 1.04 + 0.08 * grosso
	var inf_a := 0.006 + 0.012 * grosso
	match estilo:
		"elmo":
			var pele := verts(c, ["pele"])
			var hy := (o.call("Head") as Vector3).y
			var sc := secao(pele, 1, hy + 0.1, 0.02)
			var topo := hy + 0.21
			for v: Vector3 in pele:
				if v.y > topo:
					topo = v.y
			var cz := float((sc["c"] as Vector3).z)
			var ru := float(sc["r"].x) * 1.18 + 0.035
			var rv := float(sc["r"].z) * 1.12 + 0.035
			var cy := hy + 0.13
			var m := MalhaEquip.new()
			m.domo(Vector3(0, cy, cz), Vector3.RIGHT, Vector3.BACK, Vector3.UP, ru, rv, topo - cy + 0.045, 12, 5, -0.06)
			# aba de trás e dos lados (o rosto fica livre)
			m.faixa(Vector3(0, cy - 0.01, cz), Vector3(0, hy - 0.035, cz - 0.01), Vector3.RIGHT, Vector3.BACK, ru, rv, ru * 1.05, rv * 1.04, 150.0, 390.0, 10)
			# protetor do nariz
			m.caixa(Vector3(0, cy - 0.045, cz + rv - 0.004), Vector3.RIGHT, Vector3.UP, Vector3.BACK, 0.012, 0.045, 0.009)
			r.append({"osso": "Head", "malha": m.malha(), "mat": "principal"})
			var det := MalhaEquip.new()
			det.toro(Vector3(0, cy - 0.005, cz), Vector3.RIGHT, Vector3.BACK, Vector3.UP, (ru + rv) * 0.5 + 0.004, 0.009, 14, 3)
			match str(d.get("detalhe", "")):
				"chifres":
					for sx: float in [-1.0, 1.0]:
						det.chifre(Vector3(sx * ru * 0.8, cy + 0.06, cz - 0.01), Vector3(sx * 0.85, 0.45, 0.15).normalized(), Vector3(0, 1, 0.3).normalized(), 0.026, 0.17)
				"crista":
					det.caixa(Vector3(0, topo + 0.035, cz - 0.01), Vector3.RIGHT, Vector3.UP, Vector3.BACK, 0.012, 0.025, rv * 0.9, 0.7)
			r.append({"osso": "Head", "malha": det.malha(), "mat": "detalhe"})
		"peitoral":
			var y0 := (o.call("spine_01") as Vector3).y - 0.04
			var y1 := (o.call("spine_02") as Vector3).y
			var y2 := (o.call("spine_03") as Vector3).y + 0.03
			var y3 := (o.call("spine_03") as Vector3).y + 0.12
			var nk: Vector3 = o.call("neck_01")
			var lim := ua * 0.92
			var a0 := _anel_y(secao(tronco, 1, y0, 0.025, 0, lim), y0, 1.12, 0.02)
			var a1 := _anel_y(secao(tronco, 1, y1, 0.025, 0, lim), y1, 1.12, 0.02)
			var a2 := _anel_y(secao(tronco, 1, y2, 0.025, 0, lim), y2, 1.12, 0.022)
			var a3 := _anel_y(secao(tronco, 1, y3, 0.025, 0, lim), y3, 1.08, 0.022)
			var a4 := {"c": Vector3(0, nk.y - 0.025, nk.z + 0.01), "ru": 0.085 * k + 0.012, "rv": 0.075}
			var baixo := MalhaEquip.new()
			var a1b: Dictionary = a1.duplicate()
			a1b["c"] = (a1["c"] as Vector3) + Vector3(0, 0.035, 0)
			baixo.tubo([a0, a1b], Vector3.RIGHT, Vector3.BACK, 12)
			r.append({"osso": "spine_01", "malha": baixo.malha(), "mat": "principal"})
			var cima := MalhaEquip.new()
			cima.tubo([a1, a2, a3, a4], Vector3.RIGHT, Vector3.BACK, 12)
			r.append({"osso": "spine_03", "malha": cima.malha(), "mat": "principal"})
			# faixa de enfeite e a saia de lâminas
			var det2 := MalhaEquip.new()
			var yd := (y1 + y2) * 0.5
			var ad := _anel_y(secao(tronco, 1, yd, 0.025, 0, lim), yd, 1.12, 0.028)
			det2.tubo([ad, {"c": (ad["c"] as Vector3) + Vector3(0, 0.022, 0), "ru": ad["ru"], "rv": ad["rv"]}], Vector3.RIGHT, Vector3.BACK, 12)
			r.append({"osso": "spine_03", "malha": det2.malha(), "mat": "detalhe"})
			var pv: Vector3 = o.call("pelvis")
			var saia := MalhaEquip.new()
			var s0 := {"c": Vector3(0, pv.y + 0.06, (a0["c"] as Vector3).z), "ru": float(a0["ru"]) * 1.04, "rv": float(a0["rv"]) * 1.04}
			var s1 := {"c": Vector3(0, pv.y - 0.12, (a0["c"] as Vector3).z - 0.01), "ru": float(a0["ru"]) * 1.25, "rv": float(a0["rv"]) * 1.22}
			saia.tubo([s0, s1], Vector3.RIGHT, Vector3.BACK, 10)
			r.append({"osso": "pelvis", "malha": saia.malha(), "mat": "forro"})
		"ombreira":
			for lado: int in [1, -1]:
				var osso := "upperarm_l" if lado > 0 else "upperarm_r"
				var u0: Vector3 = o.call(osso)
				var ang := deg_to_rad(28.0)
				var w := Vector3(float(lado) * sin(ang), cos(ang), 0)
				var uu := Vector3(cos(ang), -float(lado) * sin(ang), 0)
				var cc := Vector3(u0.x + float(lado) * 0.025, u0.y + 0.045, u0.z)
				var m2 := MalhaEquip.new()
				var rr := 0.095 * (0.85 + 0.15 * k) + 0.01 * grosso
				m2.domo(cc, uu, Vector3.BACK, w, rr * 1.1, rr, 0.06 + 0.015 * grosso, 10, 4, -0.25)
				if tm == "metal":
					m2.domo(cc - w * 0.045 + Vector3(float(lado) * 0.012, 0, 0), uu, Vector3.BACK, w, rr * 1.18, rr * 1.06, 0.05, 10, 3, -0.15)
				r.append({"osso": osso, "malha": m2.malha(), "mat": "principal"})
				var d3 := MalhaEquip.new()
				d3.toro(cc - w * 0.012, uu, Vector3.BACK, w, rr * 1.04, 0.007, 12, 3)
				r.append({"osso": osso, "malha": d3.malha(), "mat": "detalhe"})
		"mantelete":
			var nk2: Vector3 = o.call("neck_01")
			var u1: Vector3 = o.call("upperarm_l")
			var y4 := (o.call("spine_03") as Vector3).y + 0.12
			var s4 := secao(tronco, 1, y4, 0.025, 0, ua * 0.92)
			var top := {"c": Vector3(0, nk2.y - 0.015, nk2.z + 0.005), "ru": 0.09 * k + 0.012, "rv": 0.08}
			var mid := {"c": Vector3(0, u1.y + 0.02, float(s4["c"].z)), "ru": ua + 0.05, "rv": float(s4["r"].z) * 1.15 + 0.03}
			var bot := {"c": Vector3(0, u1.y - 0.09, float(s4["c"].z)), "ru": ua + 0.1, "rv": float(s4["r"].z) * 1.3 + 0.04}
			var m3 := MalhaEquip.new()
			m3.tubo([top, mid, bot], Vector3.RIGHT, Vector3.BACK, 14)
			r.append({"osso": "spine_03", "malha": m3.malha(), "mat": "principal"})
		"manopla":
			var bracos := verts(c, ["bracos"])
			for lado2: int in [1, -1]:
				var la := "lowerarm_l" if lado2 > 0 else "lowerarm_r"
				var ha := "hand_l" if lado2 > 0 else "hand_r"
				var lx := (o.call(la) as Vector3).x
				var hx := (o.call(ha) as Vector3).x
				var xs := [lx + float(lado2) * 0.06, (lx + hx) * 0.5, hx - float(lado2) * 0.025]
				if tm == "tecido":
					xs = [(lx + hx) * 0.5, hx - float(lado2) * 0.025]
				var aneis: Array = []
				for xv: float in xs:
					aneis.append(_anel_x(secao(bracos, 0, xv, 0.015, lado2), xv, inf_m + 0.04, inf_a))
				if tm == "metal":
					var ult: Dictionary = (aneis[aneis.size() - 1] as Dictionary).duplicate()
					ult["c"] = (ult["c"] as Vector3) + Vector3(float(lado2) * 0.018, 0, 0)
					ult["ru"] = float(ult["ru"]) * 1.4
					ult["rv"] = float(ult["rv"]) * 1.4
					aneis.append(ult)
				var m4 := MalhaEquip.new()
				m4.tubo(aneis, Vector3.UP, Vector3.BACK, 9)
				r.append({"osso": la, "malha": m4.malha(), "mat": "principal"})
				if tm == "metal":
					var hxx := hx + float(lado2) * 0.045
					var sh := secao(bracos, 0, hxx, 0.025, lado2)
					var m5 := MalhaEquip.new()
					m5.caixa(Vector3(hxx, float(sh["c"].y) + 0.004, float(sh["c"].z)), Vector3.RIGHT, Vector3.UP, Vector3.BACK, 0.04,
						float(sh["r"].y) * 0.95 + 0.008, float(sh["r"].z) * 0.95 + 0.006, 0.85)
					r.append({"osso": ha, "malha": m5.malha(), "mat": "principal"})
		"cinto":
			var pv2: Vector3 = o.call("pelvis")
			var yc := pv2.y + 0.1
			var sc2 := secao(tronco, 1, yc, 0.025, 0, ua * 0.92)
			var ac := _anel_y(sc2, yc - 0.022, 1.08, 0.012 + 0.006 * grosso)
			var ac2: Dictionary = ac.duplicate()
			ac2["c"] = Vector3(0, yc + 0.022, (ac["c"] as Vector3).z)
			var m6 := MalhaEquip.new()
			m6.tubo([ac, ac2], Vector3.RIGHT, Vector3.BACK, 14)
			if str(d.get("forma", "")) == "bolsa":
				m6.caixa(Vector3(float(ac["ru"]) * 0.72, yc - 0.075, (ac["c"] as Vector3).z + float(ac["rv"]) * 0.55), Vector3.RIGHT, Vector3.UP, Vector3.BACK, 0.05, 0.06, 0.035, 0.85)
			r.append({"osso": "pelvis", "malha": m6.malha(), "mat": "principal"})
			var m7 := MalhaEquip.new()
			m7.caixa(Vector3(0, yc, (ac["c"] as Vector3).z + float(ac["rv"]) + 0.006), Vector3.RIGHT, Vector3.UP, Vector3.BACK, 0.03, 0.026, 0.008)
			r.append({"osso": "pelvis", "malha": m7.malha(), "mat": "detalhe"})
		"grevas":
			var pernas := verts(c, ["pernas", "pes"])
			for lado3: int in [1, -1]:
				var ts := "thigh_l" if lado3 > 0 else "thigh_r"
				var cs := "calf_l" if lado3 > 0 else "calf_r"
				var fs := "foot_l" if lado3 > 0 else "foot_r"
				var ty := (o.call(ts) as Vector3).y
				var ky := (o.call(cs) as Vector3).y
				var fy := (o.call(fs) as Vector3).y
				var coxa: Array = []
				for yv: float in [ty - 0.12, (ty + ky) * 0.5, ky + 0.06]:
					coxa.append(_anel_y(secao(pernas, 1, yv, 0.02, lado3), yv, 1.12, 0.014))
				var m8 := MalhaEquip.new()
				m8.tubo(coxa, Vector3.RIGHT, Vector3.BACK, 10)
				r.append({"osso": ts, "malha": m8.malha(), "mat": "principal"})
				var canela: Array = []
				for yv2: float in [ky - 0.03, (ky + fy) * 0.5 + 0.03, fy + 0.1]:
					canela.append(_anel_y(secao(pernas, 1, yv2, 0.02, lado3), yv2, 1.12, 0.014))
				var m9 := MalhaEquip.new()
				m9.tubo(canela, Vector3.RIGHT, Vector3.BACK, 10)
				var sk := secao(pernas, 1, ky, 0.025, lado3)
				m9.domo(Vector3(float(sk["c"].x), ky, float(sk["c"].z) + float(sk["r"].z) + 0.01), Vector3.RIGHT, Vector3.UP, Vector3.BACK, 0.055, 0.06, 0.035, 8, 3, -0.1)
				r.append({"osso": cs, "malha": m9.malha(), "mat": "principal"})
		"botas":
			var pes := verts(c, ["pes"])
			var pern := verts(c, ["pernas", "pes"])
			for lado4: int in [1, -1]:
				var fs2 := "foot_l" if lado4 > 0 else "foot_r"
				var cs2 := "calf_l" if lado4 > 0 else "calf_r"
				var fy2 := (o.call(fs2) as Vector3).y
				var mn := Vector3.INF
				var mx := -Vector3.INF
				for v2: Vector3 in pes:
					if v2.x * float(lado4) > 0.0 and v2.y < fy2 + 0.05:
						mn = mn.min(v2)
						mx = mx.max(v2)
				if mn.x == INF:
					continue
				var cb := (mn + mx) * 0.5
				var hb := (mx - mn) * 0.5
				var m10 := MalhaEquip.new()
				# calcanhar e peito do pé (até o tornozelo) e a ponta, mais baixa
				var zc := cb.z + hb.z * 0.2
				var alto := fy2 + 0.06 - mn.y
				m10.caixa(Vector3(cb.x, mn.y + alto * 0.5, (mn.z - 0.012 + zc) * 0.5), Vector3.RIGHT, Vector3.BACK, Vector3.UP,
					hb.x * 1.1 + 0.012, (zc - mn.z + 0.012) * 0.5, alto * 0.5 + 0.004, 0.86)
				var ponta_alt := minf(0.075, alto * 0.6)
				m10.caixa(Vector3(cb.x, mn.y + ponta_alt * 0.5, (zc - 0.02 + mx.z + 0.014) * 0.5), Vector3.RIGHT, Vector3.BACK, Vector3.UP,
					hb.x * 1.06 + 0.01, (mx.z + 0.014 - zc + 0.02) * 0.5, ponta_alt * 0.5 + 0.004, 0.72)
				r.append({"osso": fs2, "malha": m10.malha(), "mat": "principal"})
				var m11 := MalhaEquip.new()
				var punho: Array = []
				for yv3: float in [fy2 + 0.04, fy2 + 0.2]:
					punho.append(_anel_y(secao(pern, 1, yv3, 0.02, lado4), yv3, 1.16, 0.016))
				m11.tubo(punho, Vector3.RIGHT, Vector3.BACK, 10)
				r.append({"osso": cs2, "malha": m11.malha(), "mat": "principal"})
		"capa":
			var s3y := (o.call("spine_03") as Vector3).y
			var st3 := secao(tronco, 1, s3y + 0.08, 0.03, 0, ua * 0.92)
			var costas_z := float(st3["c"].z) - float(st3["r"].z)
			var fim_y := (o.call("calf_l") as Vector3).y + 0.06
			var g: Array = []
			for i in 7:
				var t := float(i) / 6.0
				var yy := lerpf(s3y + 0.15, fim_y, t)
				var meia := lerpf(0.15 * k + 0.03, 0.3 * k + 0.05, t)
				var zb := lerpf(costas_z - 0.025, costas_z - 0.2, pow(t, 1.3))
				var linha: Array = []
				for j in 5:
					var xs2 := lerpf(-meia, meia, float(j) / 4.0)
					linha.append(Vector3(xs2, yy, zb - (1.0 - pow(xs2 / meia, 2.0)) * 0.04 + (0.05 if i == 0 and (j == 0 or j == 4) else 0.0)))
				g.append(linha)
			var pivo := Vector3(0, s3y + 0.15, costas_z)
			var m12 := MalhaEquip.new()
			m12.folha(g, Vector3.FORWARD)
			r.append({"osso": "spine_03", "malha": m12.malha(), "mat": "principal", "pivo": pivo})
			var m13 := MalhaEquip.new()
			for sx2: float in [-1.0, 1.0]:
				m13.gema(Vector3(sx2 * (0.12 * k + 0.02), s3y + 0.15, costas_z + 0.03), Vector3.RIGHT, Vector3.UP, Vector3.BACK, 0.015)
			r.append({"osso": "spine_03", "malha": m13.malha(), "mat": "detalhe", "pivo": pivo})
		"mochila":
			var s2y := (o.call("spine_02") as Vector3).y
			var st2 := secao(tronco, 1, s2y, 0.03, 0, ua * 0.92)
			var bz := float(st2["c"].z) - float(st2["r"].z)
			var m14 := MalhaEquip.new()
			m14.caixa(Vector3(0, s2y + 0.05, bz - 0.075), Vector3.RIGHT, Vector3.UP, Vector3.BACK, 0.13 * k + 0.02, 0.16, 0.065, 0.9)
			r.append({"osso": "spine_03", "malha": m14.malha(), "mat": "principal"})
		"escudo":
			var bracos2 := verts(c, ["bracos"])
			var lx2 := (o.call("lowerarm_l") as Vector3).x
			var hx2 := (o.call("hand_l") as Vector3).x
			var xm := (lx2 + hx2) * 0.5
			var sb := secao(bracos2, 0, xm, 0.02, 1)
			var raio := float(d.get("raio_escudo", 0.28))
			var ce := Vector3(xm, float(sb["c"].y) + float(sb["r"].y) + 0.035, float(sb["c"].z))
			var m15 := MalhaEquip.new()
			m15.disco(ce, Vector3.RIGHT, Vector3.BACK, Vector3.UP, raio, 0.035, 14)
			r.append({"osso": "lowerarm_l", "malha": m15.malha(), "mat": "principal"})
			var m16 := MalhaEquip.new()
			m16.domo(ce + Vector3(0, 0.017, 0), Vector3.RIGHT, Vector3.BACK, Vector3.UP, 0.065, 0.065, 0.045, 10, 3)
			m16.toro(ce + Vector3(0, 0.004, 0), Vector3.RIGHT, Vector3.BACK, Vector3.UP, raio, 0.016, 18, 4)
			r.append({"osso": "lowerarm_l", "malha": m16.malha(), "mat": "detalhe"})
		"amuleto":
			var nk3: Vector3 = o.call("neck_01")
			var s3: Vector3 = o.call("spine_03")
			var sa := secao(tronco, 1, s3.y + 0.06, 0.03, 0, ua * 0.6)
			var frente := float(sa["c"].z) + float(sa["r"].z)
			var cord := MalhaEquip.new()
			var inc := deg_to_rad(28.0)
			var ww := Vector3(0, cos(inc), sin(inc))
			var vv := Vector3(0, -sin(inc), cos(inc))
			cord.toro(Vector3(0, nk3.y - 0.045, nk3.z + 0.025), Vector3.RIGHT, vv, ww, 0.078 * k + 0.012, 0.005, 14, 3)
			r.append({"osso": "spine_03", "malha": cord.malha(), "mat": "cordao"})
			var pg := MalhaEquip.new()
			pg.gema(Vector3(0, s3.y + 0.06, frente + 0.02), Vector3.RIGHT, Vector3.BACK, Vector3.UP, 0.02)
			r.append({"osso": "spine_03", "malha": pg.malha(), "mat": "gema"})
		"anel":
			var lado5 := 1 if slot != "anel_2" else -1
			var hs := "hand_l" if lado5 > 0 else "hand_r"
			var h0: Vector3 = o.call(hs)
			var bracos3 := verts(c, ["bracos"])
			var xr := h0.x + float(lado5) * 0.075
			var sr := secao(bracos3, 0, xr, 0.012, lado5)
			var m17 := MalhaEquip.new()
			m17.toro(Vector3(xr, float(sr["c"].y), float(sr["c"].z) + float(sr["r"].z) * 0.5), Vector3.UP, Vector3.BACK, Vector3.RIGHT, 0.014, 0.005, 8, 3)
			r.append({"osso": hs, "malha": m17.malha(), "mat": "principal"})
			var m18 := MalhaEquip.new()
			m18.gema(Vector3(xr, float(sr["c"].y) + 0.018, float(sr["c"].z) + float(sr["r"].z) * 0.5), Vector3.RIGHT, Vector3.BACK, Vector3.UP, 0.008)
			r.append({"osso": hs, "malha": m18.malha(), "mat": "gema"})
	_pecas[chave] = r
	return r


# ---------------------------------------------------------------- guardar a arma

## Fora da luta a arma vai para as costas ou para a cintura; na luta, para a
## mão. A posição é medida no esqueleto em descanso (a pessoa olha para +Z).
static func guardar_arma(c: Corpo, guardada: bool) -> void:
	if c == null or not c.has_meta("arma_no"):
		return
	var mi: Variant = c.get_meta("arma_no")
	if not (mi is MeshInstance3D) or not is_instance_valid(mi):
		return
	if bool(c.get_meta("arma_guardada", false)) == guardada:
		return
	c.set_meta("arma_guardada", guardada)
	var m := mi as MeshInstance3D
	if m.get_parent():
		m.get_parent().remove_child(m)
	if not guardada:
		m.transform = pegada(str(c.get_meta("arma_familia", "padrao")))
		c.anexar("hand_r", m)
		return
	var onde := str(c.get_meta("arma_guardar", "cintura"))
	var osso := "spine_03" if onde == "costas" else "pelvis"
	var i := c.esqueleto.find_bone(osso)
	if i < 0:
		c.anexar("hand_r", m)
		return
	var rest := c.esqueleto.get_bone_global_rest(i)
	var pos: Vector3
	var eixo: Vector3
	var plano: Vector3
	if onde == "costas":
		# na diagonal das costas, o cabo por cima do ombro
		pos = rest.origin + Vector3(-0.16, 0.2, -0.17)
		eixo = Vector3(0.45, -0.89, 0).normalized()
		plano = Vector3(0, 0, -1)
	else:
		# pendurada no lado esquerdo do quadril, a ponta para trás
		pos = rest.origin + Vector3(0.19, 0.06, 0.02)
		eixo = Vector3(0.08, -0.88, -0.46).normalized()
		plano = Vector3(1, 0, 0)
	var x := eixo.cross(plano).normalized()
	var z := x.cross(eixo).normalized()
	var alvo := Transform3D(Basis(x, eixo, z), pos)
	m.transform = rest.affine_inverse() * alvo
	c.anexar(osso, m)
