class_name Construcao
extends Node3D
## Uma construção do mundo: um grupo de peças (Registro "construcoes"), feito
## no editor (peça por peça, prefab ou linha de muro). Cuida do suporte (o que
## fica sem apoio cai), do estado salvo no jogo (vida, destruídas, portas,
## baús abertos, luzes, alavancas) e das conexões (alavanca → portão…).
##
## Definição: {id, nome, pos [x,y,z], r (graus), pecas [{m, p [x,y,z], r, mat}],
## conexoes [[de, para]…], trancadas {i: chave}, loot {i: tabela}}.

signal mudou

var def: Dictionary
var mundo: Mundo
var pecas: Array = []          # PecaConstrucao ou null (destruída)
var estado := {}               # vida, destruidas, abertas, saqueadas, ligadas
var _viz: Array = []           # vizinhos de cada peça (índices)
var _no_chao := {}             # índice -> true
var simulacao := false         # editor: testar destruição sem gravar
## Malha juntada: as peças paradas e inteiras viram uma malha só (uma chamada
## de desenho por casa); porta, peça danificada ou pegando fogo aparece sozinha.
var _juntada: MeshInstance3D
var _na_juntada := {}
var _sujo := false
## Grade de andar por dentro (caminho entre móveis e pela escada), feita na hora
## da primeira pergunta e refeita quando a construção muda.
var _nav := {}
const NAV_CELULA := 0.25
const NAV_RAIO := 0.3


## Definição de construção a partir de um prefab (com a paleta: troca de materiais).
static func de_prefab(pref: Dictionary, id: String, pos: Vector3, giro_graus: float, paleta := "") -> Dictionary:
	var troca: Dictionary = (pref.get("paletas", {}) as Dictionary).get(paleta, {})
	var pecas: Array = []
	for pd: Dictionary in pref.get("pecas", []):
		var n := pd.duplicate(true)
		var mod := Registro.obter("modulos", str(n["m"])) if Registro.existe("modulos", str(n["m"])) else {}
		var mat := str(n.get("mat", mod.get("material", "madeira")))
		n["mat"] = str(troca.get(mat, mat))
		pecas.append(n)
	return {"id": id, "nome": str(pref.get("nome", "")), "prefab": str(pref.get("id", "")), "pos": [pos.x, pos.y, pos.z], "r": giro_graus,
		"pecas": pecas, "conexoes": (pref.get("conexoes", []) as Array).duplicate(true), "loot": (pref.get("loot", {}) as Dictionary).duplicate()}


static func criar(d: Dictionary, m: Mundo, est := {}) -> Construcao:
	var c := Construcao.new()
	c.def = d
	c.mundo = m
	c.name = "C_" + str(d.get("id", ""))
	c.estado = est.duplicate(true)
	return c


func _ready() -> void:
	add_to_group("construcoes")
	montar()


func transform_base() -> Transform3D:
	return transform_base_de(def)


static func transform_base_de(d: Dictionary) -> Transform3D:
	var pos: Array = d.get("pos", [0, 0, 0])
	return Transform3D(Basis(Vector3.UP, deg_to_rad(float(d.get("r", 0.0)))), Vector3(float(pos[0]), float(pos[1]), float(pos[2])))


static func transform_peca(pd: Dictionary) -> Transform3D:
	var p: Array = pd.get("p", [0, 0, 0])
	return Transform3D(Basis(Vector3.UP, deg_to_rad(float(pd.get("r", 0.0)))), Vector3(float(p[0]), float(p[1]), float(p[2])))


func montar() -> void:
	for c: Node in get_children():
		c.queue_free()
	pecas.clear()
	transform = transform_base()
	for k: String in ["vida", "destruidas", "abertas", "saqueadas", "ligadas", "combustivel"]:
		if not estado.has(k):
			estado[k] = {}
	var lista: Array = def.get("pecas", [])
	# obra (construir jogando): só as fases prontas aparecem
	var fase_obra := int((def.get("obra", {}) as Dictionary).get("fase", 99))
	for i in lista.size():
		var pd: Dictionary = lista[i]
		if (estado["destruidas"] as Dictionary).has(str(i)) or not Registro.existe("modulos", str(pd.get("m", ""))) or (fase_obra < 99 and Obra.fase_da_peca(pd) >= fase_obra):
			pecas.append(null)
			continue
		var mod := Registro.obter("modulos", str(pd["m"]))
		var pc := PecaConstrucao.new()
		pc.construcao = self
		pc.indice = i
		pc.name = "P%d_%s" % [i, pd["m"]]
		add_child(pc)
		pc.montar(mod, str(pd.get("mat", mod.get("material", "madeira"))), transform_peca(pd))
		var vs: Dictionary = estado["vida"]
		if vs.has(str(i)):
			pc.vida = float(vs[str(i)])
			pc._visual()
		if (estado["abertas"] as Dictionary).has(str(i)):
			pc.aberta = true
		if (estado["ligadas"] as Dictionary).has(str(i)):
			pc.ligada = bool(estado["ligadas"][str(i)])
			if pc.luz:
				pc.luz.visible = pc.ligada
		pecas.append(pc)
		pc.atualizar_processo()
	_calcular_vizinhos()
	_juntar()
	_nav = {}
	_placa_obra()


static var _mat_planta: ShaderMaterial


## Placa da obra: a fase e o quanto falta (some quando fica pronta), e a
## planta da fase em andamento (as peças dela, transparentes).
func _placa_obra() -> void:
	for nome_v: String in ["PlacaObra", "PlantaObra"]:
		var velha := get_node_or_null(nome_v)
		if velha:
			velha.name = nome_v + "_velha"
			velha.queue_free()
	if not def.has("obra"):
		return
	if _mat_planta == null:
		_mat_planta = ShaderMaterial.new()
		_mat_planta.shader = load("res://construcoes/fantasma.gdshader")
	var planta := Node3D.new()
	planta.name = "PlantaObra"
	add_child(planta)
	var fase_p := int(def["obra"].get("fase", 0))
	for pd: Dictionary in def.get("pecas", []):
		if not Registro.existe("modulos", str(pd.get("m", ""))) or Obra.fase_da_peca(pd) != fase_p:
			continue
		var mod := Registro.obter("modulos", str(pd["m"]))
		var mi := MeshInstance3D.new()
		mi.mesh = FormaPeca.malha(mod, str(pd.get("mat", mod.get("material", "madeira"))))
		mi.material_override = _mat_planta
		mi.transform = transform_peca(pd)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		planta.add_child(mi)
	var l := Label3D.new()
	l.name = "PlacaObra"
	var f := int(def["obra"].get("fase", 0))
	l.text = "Obra — %s %d%%" % [Obra.FASES[mini(f, Obra.FASES.size() - 1)], int(Obra.progresso(def) * 100.0)]
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.font_size = 40
	l.pixel_size = 0.006
	l.outline_size = 8
	l.modulate = Color("f0dfb0")
	l.position = Vector3(0, 2.2, 0)
	add_child(l)


func _juntar() -> void:
	_sujo = false
	if is_instance_valid(_juntada):
		_juntada.queue_free()
	_juntada = null
	_na_juntada.clear()
	var st := SurfaceTool.new()
	var n := 0
	for pc0: Variant in pecas:
		if pc0 == null or not is_instance_valid(pc0):
			continue
		var pc := pc0 as PecaConstrucao
		if pc.malha == null:
			continue
		if pc.estatica():
			st.append_from(pc.malha.mesh, 0, pc.transform)
			pc.malha.visible = false
			_na_juntada[pc.indice] = true
			n += 1
		else:
			pc.malha.visible = true
	if n == 0:
		return
	FormaPeca.materiais()
	_juntada = MeshInstance3D.new()
	_juntada.name = "Juntada"
	_juntada.mesh = st.commit()
	_juntada.material_override = FormaPeca.mat_normal
	_juntada.visibility_range_end = 450.0
	_juntada.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	add_child(_juntada)


## Uma peça mudou de jeito (porta, dano, fogo, conserto): refaz a malha
## juntada no próximo quadro (uma vez só, mesmo que mudem várias).
func peca_mudou(i: int) -> void:
	var pc := peca(i)
	var esta := _na_juntada.has(i)
	var deve := pc != null and pc.estatica()
	if esta != deve or (pc == null and esta):
		_sujo = true
		set_process(true)


func _process(_dt: float) -> void:
	var _perfil_t := Perfil.t0()
	_process_medido(_dt)
	Perfil.soma("construcoes", _perfil_t)


func _process_medido(_dt: float) -> void:
	if _sujo:
		_juntar()
		_nav = {}
	set_process(false)


# ---------------------------------------------------------------- caminho por dentro

const SEM_OBSTACULO := ["fundacao", "piso", "telhado", "telhado_plano", "empena", "empena_reta", "porta", "escada", "tapete"]


func _montar_nav() -> void:
	_nav = {"andares": [], "escadas": []}
	var tiles := {}       # topo arredondado -> [AABB]
	var obst: Array = []  # AABB
	for pc0: Variant in pecas:
		if pc0 == null or not is_instance_valid(pc0):
			continue
		var pc := pc0 as PecaConstrucao
		if pc.malha == null:
			continue
		var mid := str(pc.modulo.get("id", ""))
		var cx := pc.base * pc.malha.mesh.get_aabb()
		if mid in ["fundacao", "piso"]:
			var topo := snappedf(cx.end.y, 0.1)
			if not tiles.has(topo):
				tiles[topo] = []
			(tiles[topo] as Array).append(cx)
			continue
		if mid == "escada":
			var fwd := pc.base.basis.z.normalized()
			var o := pc.base.origin
			_nav["escadas"].append({"base": snappedf(o.y, 0.1), "entra": o - fwd * 1.35, "sai": o + fwd * 1.35 + Vector3(0, 3.0, 0), "caixa": cx})
			obst.append(cx)
			continue
		if mid in SEM_OBSTACULO or mid.begins_with("telhado"):
			continue
		obst.append(cx)
	var topos := tiles.keys()
	topos.sort()
	for topo2: float in topos:
		var lst: Array = tiles[topo2]
		var mn := Vector2(INF, INF)
		var mx := Vector2(-INF, -INF)
		for a: AABB in lst:
			mn = mn.min(Vector2(a.position.x, a.position.z))
			mx = mx.max(Vector2(a.end.x, a.end.z))
		var w := int(ceil((mx.x - mn.x) / NAV_CELULA))
		var h := int(ceil((mx.y - mn.y) / NAV_CELULA))
		var livre := PackedByteArray()
		livre.resize(w * h)
		for cz in h:
			for cxx in w:
				var pc2 := Vector2(mn.x + (cxx + 0.5) * NAV_CELULA, mn.y + (cz + 0.5) * NAV_CELULA)
				var ok := false
				for a2: AABB in lst:
					if pc2.x >= a2.position.x and pc2.x <= a2.end.x and pc2.y >= a2.position.z and pc2.y <= a2.end.z:
						ok = true
						break
				if ok:
					for b: AABB in obst:
						if b.end.y < topo2 + 0.15 or b.position.y > topo2 + 1.6:
							continue
						if pc2.x > b.position.x - NAV_RAIO and pc2.x < b.end.x + NAV_RAIO and pc2.y > b.position.z - NAV_RAIO and pc2.y < b.end.z + NAV_RAIO:
							ok = false
							break
				livre[cz * w + cxx] = 1 if ok else 0
		_nav["andares"].append({"topo": topo2, "min": mn, "w": w, "h": h, "livre": livre})


func _andar_de(y: float) -> int:
	var andares: Array = _nav["andares"]
	var melhor := -1
	for i in andares.size():
		if float(andares[i]["topo"]) <= y + 0.6:
			melhor = i
	return maxi(melhor, 0) if not andares.is_empty() else -1


func _celula(a: int, p: Vector3, perto_livre := true) -> Vector2i:
	var an: Dictionary = _nav["andares"][a]
	var mn: Vector2 = an["min"]
	var w := int(an["w"])
	var h := int(an["h"])
	var c := Vector2i(clampi(int((p.x - mn.x) / NAV_CELULA), 0, w - 1), clampi(int((p.z - mn.y) / NAV_CELULA), 0, h - 1))
	var livre: PackedByteArray = an["livre"]
	if not perto_livre or livre[c.y * w + c.x] == 1:
		return c
	# a célula livre mais perto (até 1,25 m)
	for r in range(1, 6):
		var melhor := Vector2i(-1, -1)
		var md := INF
		for dz in range(-r, r + 1):
			for dx in range(-r, r + 1):
				var q := c + Vector2i(dx, dz)
				if q.x < 0 or q.y < 0 or q.x >= w or q.y >= h or livre[q.y * w + q.x] == 0:
					continue
				var d := Vector2(dx, dz).length()
				if d < md:
					md = d
					melhor = q
		if melhor.x >= 0:
			return melhor
	return c


func _centro(a: int, c: Vector2i) -> Vector3:
	var an: Dictionary = _nav["andares"][a]
	var mn: Vector2 = an["min"]
	return Vector3(mn.x + (c.x + 0.5) * NAV_CELULA, float(an["topo"]), mn.y + (c.y + 0.5) * NAV_CELULA)


func _livre(a: int, c: Vector2i) -> bool:
	var an: Dictionary = _nav["andares"][a]
	return c.x >= 0 and c.y >= 0 and c.x < int(an["w"]) and c.y < int(an["h"]) and (an["livre"] as PackedByteArray)[c.y * int(an["w"]) + c.x] == 1


## Caminho por dentro da construção, de um ponto a outro (globais): desvia dos
## móveis e usa a escada para mudar de andar. [] se não achar.
func caminho(de: Vector3, para: Vector3) -> Array:
	if _nav.is_empty():
		_montar_nav()
	if (_nav["andares"] as Array).is_empty():
		return [para]
	var inv := global_transform.affine_inverse()
	var a0 := inv * de
	var b0 := inv * para
	var la := _andar_de(a0.y)
	var lb := _andar_de(b0.y)
	var ca := _celula(la, a0)
	var cb := _celula(lb, b0)
	# ligações da escada entre andares
	var ligs := {}   # Vector3i -> [Vector3i]
	for e: Dictionary in _nav["escadas"]:
		var ab := -1
		var ac := -1
		for i in (_nav["andares"] as Array).size():
			var tp := float(_nav["andares"][i]["topo"])
			if absf(tp - float(e["base"])) < 0.35:
				ab = i
			if absf(tp - (float(e["base"]) + 3.0)) < 0.45:
				ac = i
		if ab < 0 or ac < 0:
			continue
		var ce := _celula(ab, e["entra"])
		var cs := _celula(ac, e["sai"])
		var ke := Vector3i(ab, ce.x, ce.y)
		var ks := Vector3i(ac, cs.x, cs.y)
		if not ligs.has(ke):
			ligs[ke] = []
		if not ligs.has(ks):
			ligs[ks] = []
		(ligs[ke] as Array).append(ks)
		(ligs[ks] as Array).append(ke)
	# A*
	var ini := Vector3i(la, ca.x, ca.y)
	var fim := Vector3i(lb, cb.x, cb.y)
	var aberto := {ini: true}
	var veio := {}
	var g := {ini: 0.0}
	var f := {ini: _h(ini, fim)}
	var passos := 0
	var achou := false
	while not aberto.is_empty() and passos < 6000:
		passos += 1
		var atual: Vector3i = aberto.keys()[0]
		for k: Vector3i in aberto:
			if float(f.get(k, INF)) < float(f.get(atual, INF)):
				atual = k
		if atual == fim:
			achou = true
			break
		aberto.erase(atual)
		var viz: Array = []
		for dz in [-1, 0, 1]:
			for dx in [-1, 0, 1]:
				if dx == 0 and dz == 0:
					continue
				var q := Vector2i(atual.y + dx, atual.z + dz)
				if not _livre(atual.x, q):
					continue
				if dx != 0 and dz != 0 and (not _livre(atual.x, Vector2i(atual.y + dx, atual.z)) or not _livre(atual.x, Vector2i(atual.y, atual.z + dz))):
					continue
				viz.append([Vector3i(atual.x, q.x, q.y), 1.414 if dx != 0 and dz != 0 else 1.0])
		for l: Vector3i in ligs.get(atual, []):
			viz.append([l, 6.0])
		for vz: Array in viz:
			var n: Vector3i = vz[0]
			var custo := float(g[atual]) + float(vz[1])
			if custo < float(g.get(n, INF)):
				g[n] = custo
				veio[n] = atual
				f[n] = custo + _h(n, fim)
				aberto[n] = true
	if not achou:
		return []
	var celulas: Array = [fim]
	while celulas[0] != ini:
		celulas.push_front(veio[celulas[0]])
	# só os pontos de virar (e os dois lados da escada)
	var pts: Array = []
	for i2 in celulas.size():
		var c3: Vector3i = celulas[i2]
		var troca := i2 + 1 < celulas.size() and (celulas[i2 + 1] as Vector3i).x != c3.x
		var veio_de_troca := i2 > 0 and (celulas[i2 - 1] as Vector3i).x != c3.x
		if i2 == 0 or i2 == celulas.size() - 1 or troca or veio_de_troca or not _reto(celulas, i2):
			pts.append(global_transform * _centro(c3.x, Vector2i(c3.y, c3.z)))
	pts[pts.size() - 1] = para
	return pts


## Dá para ficar de pé aqui (no andar dessa altura, fora dos móveis)?
func andavel(p: Vector3) -> bool:
	if _nav.is_empty():
		_montar_nav()
	if (_nav["andares"] as Array).is_empty():
		return true
	var l := global_transform.affine_inverse() * p
	var a := _andar_de(l.y)
	if absf(float(_nav["andares"][a]["topo"]) - l.y) > 0.6:
		return false
	return _livre(a, _celula(a, l, false))


func _h(a: Vector3i, b: Vector3i) -> float:
	return Vector2(a.y - b.y, a.z - b.z).length() + absf(a.x - b.x) * 8.0


## A célula i está numa linha reta com a de antes e a de depois?
func _reto(cs: Array, i: int) -> bool:
	if i == 0 or i >= cs.size() - 1:
		return false
	var a: Vector3i = cs[i - 1]
	var b: Vector3i = cs[i]
	var c: Vector3i = cs[i + 1]
	return Vector2i(b.y - a.y, b.z - a.z) == Vector2i(c.y - b.y, c.z - b.z)


## Duas peças se apoiam quando as caixas se tocam. No chão: peças "de chão"
## com a base perto do terreno.
func _calcular_vizinhos() -> void:
	_viz.clear()
	_no_chao.clear()
	var caixas: Array = []
	for pc: Variant in pecas:
		caixas.append((pc as PecaConstrucao).caixa_mundo().grow(0.08) if pc != null else AABB())
	for i in pecas.size():
		_viz.append(PackedInt32Array())
	for i in pecas.size():
		if pecas[i] == null:
			continue
		var ci: AABB = caixas[i]
		for j in range(i + 1, pecas.size()):
			if pecas[j] != null and ci.intersects(caixas[j]):
				_viz[i].append(j)
				_viz[j].append(i)
		var pc := pecas[i] as PecaConstrucao
		var cx: AABB = (caixas[i] as AABB).grow(-0.08)
		var chao := _altura_chao(cx.get_center())
		if bool(pc.modulo.get("chao", false)) and cx.position.y <= chao + 0.45:
			_no_chao[i] = true
		elif cx.position.y <= chao - 0.2:
			_no_chao[i] = true


func _altura_chao(p: Vector3) -> float:
	if mundo and mundo.dados:
		return mundo.dados.altura(p.x, p.z)
	return 0.0


## Quais peças ainda estão ligadas ao chão (por outras peças).
func apoiadas() -> Dictionary:
	var vistos := {}
	var fila: Array = []
	for i: int in _no_chao:
		if pecas[i] != null:
			vistos[i] = true
			fila.append(i)
	while not fila.is_empty():
		var i: int = fila.pop_back()
		for j in _viz[i]:
			if pecas[j] != null and not vistos.has(j):
				vistos[j] = true
				fila.append(j)
	return vistos


func peca(i: int) -> PecaConstrucao:
	return pecas[i] if i >= 0 and i < pecas.size() else null


func ao_danificar(i: int, de: Node) -> void:
	var pc := peca(i)
	if pc:
		estado["vida"][str(i)] = pc.vida
	if de is Pessoa and Sociedade.atual and not simulacao and str(def.get("id", "")).begins_with("acampamento") == false:
		Sociedade.atual.crime(de as Pessoa, "destruicao", global_position)
	mudou.emit()


## Tira uma peça (quebrou): vira destroço, solta o que tinha dentro (uma vez
## só) e derruba o que ficou sem apoio.
func destruir(i: int, cair := true) -> void:
	var pc := peca(i)
	if pc == null:
		return
	pecas[i] = null
	estado["destruidas"][str(i)] = true
	(estado["vida"] as Dictionary).erase(str(i))
	_soltar_conteudo(i, pc)
	if cair and is_inside_tree():
		Destroco.de_peca(pc, mundo, Vector3.ZERO)
	pc.queue_free()
	peca_mudou(i)
	Barramento.emitir("peca_destruida", {"construcao": def.get("id", ""), "peca": i, "modulo": pc.modulo.get("id", ""), "posicao": pc.global_position})
	_derrubar_soltas()
	mudou.emit()


func _derrubar_soltas() -> void:
	var ok := apoiadas()
	var caiu := false
	for j in pecas.size():
		if pecas[j] != null and not ok.has(j):
			var pj := pecas[j] as PecaConstrucao
			pecas[j] = null
			estado["destruidas"][str(j)] = true
			_soltar_conteudo(j, pj)
			if is_inside_tree():
				Destroco.de_peca(pj, mundo, Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)))
			pj.queue_free()
			caiu = true
			_sujo = true
			set_process(true)
	if caiu:
		Barramento.emitir("construcao_desabou", {"construcao": def.get("id", ""), "nome": def.get("nome", ""), "posicao": global_transform * area_interna().get_center() if area_interna().size != Vector3.ZERO else global_position,
			"local": mundo.nome_lugar(global_position) if mundo else ""})


func _soltar_conteudo(i: int, pc: PecaConstrucao) -> void:
	if pc.funcao() == "armazenar" and not saqueada(i):
		estado["saqueadas"][str(i)] = true
		var tabela := str((def.get("loot", {}) as Dictionary).get(str(i), pc.modulo.get("loot", "")))
		Barramento.emitir("loot", {"construcao": def.get("id", ""), "peca": i, "tabela": tabela, "posicao": pc.global_position, "motivo": "quebrou"})


func saqueada(i: int) -> bool:
	return (estado.get("saqueadas", {}) as Dictionary).has(str(i))


## Fogo pula para um vizinho que queima.
func espalhar_fogo(i: int) -> void:
	if i < 0 or i >= _viz.size():
		return
	for j in _viz[i]:
		var pj := peca(j)
		if pj and pj.queimando <= 0.0:
			pj.pegar_fogo(randf_range(6.0, 14.0))
			return


func interagir(i: int, quem: Node) -> void:
	var pc := peca(i)
	if pc == null:
		return
	var id_c := str(def.get("id", ""))
	Barramento.emitir("interagiu", {"origem": Relacoes._id_de(quem as Pessoa) if quem is Pessoa else "", "construcao": id_c, "peca": i,
		"funcao": pc.funcao(), "posicao": pc.global_position})
	match pc.funcao():
		"porta":
			var chave := str((def.get("trancadas", {}) as Dictionary).get(str(i), ""))
			if chave != "" and not pc.aberta and not _tem_chave(quem, chave):
				Barramento.emitir("porta_trancada", {"construcao": id_c, "peca": i, "chave": chave})
				return
			_alternar_porta(i)
		"armazenar":
			if not saqueada(i) and quem is Pessoa and Sociedade.atual and _de_outro(quem as Pessoa):
				Sociedade.atual.crime(quem as Pessoa, "furto", pc.global_position)
			if not saqueada(i):
				estado["saqueadas"][str(i)] = true
				var tabela := str((def.get("loot", {}) as Dictionary).get(str(i), pc.modulo.get("loot", "")))
				Barramento.emitir("loot", {"construcao": id_c, "peca": i, "tabela": tabela, "posicao": pc.global_position, "motivo": "abriu", "quem": quem})
		"dormir":
			Barramento.emitir("dormir", {"construcao": id_c, "peca": i, "quem": quem})
		"sentar":
			Barramento.emitir("sentar", {"construcao": id_c, "peca": i, "quem": quem})
		"cozinhar", "fabricar", "trabalhar":
			if not pc.ligada and pc.luz:
				_ligar(i, true)
			Barramento.emitir("usar_estacao", {"construcao": id_c, "peca": i, "funcao": pc.funcao(), "quem": quem})
		"luz", "rezar", "cristal":
			_ligar(i, not pc.ligada)
		"alavanca", "sino":
			acionar(i, quem)
	mudou.emit()


## A construção é casa de alguém que não é quem mexe (para saber se é furto).
func _de_outro(p: Pessoa) -> bool:
	var meu := str(def.get("id", ""))
	if str((p.ficha.get("casa", {}) as Dictionary).get("c", "")) == meu:
		return false
	for h: Dictionary in Registro.todos("habitantes"):
		if str((h.get("casa", {}) as Dictionary).get("c", "")) == meu:
			return true
	return false


func _tem_chave(quem: Node, chave: String) -> bool:
	if quem is Pessoa:
		return ((quem as Pessoa).ficha.get("chaves", []) as Array).has(chave)
	return false


## Abre ou fecha uma porta (eventos usam isto).
func definir_porta(i: int, aberta: bool) -> bool:
	var pc := peca(i)
	if pc == null or pc.funcao() != "porta":
		return false
	if pc.aberta != aberta:
		_alternar_porta(i)
	return true


func _alternar_porta(i: int) -> void:
	var pc := peca(i)
	if pc == null:
		return
	pc.aberta = not pc.aberta
	pc.atualizar_processo()
	if pc.aberta:
		estado["abertas"][str(i)] = true
	else:
		(estado["abertas"] as Dictionary).erase(str(i))
	Sons.tocar_3d("abrir" if pc.aberta else "fechar", pc.global_position, -4.0)


func _ligar(i: int, v: bool) -> void:
	var pc := peca(i)
	if pc == null:
		return
	pc.ligada = v
	pc.atualizar_processo()
	estado["ligadas"][str(i)] = v
	if pc.luz:
		pc.luz.visible = v


## Alavanca, placa ou sino: faz o efeito em tudo o que está ligado a ela.
func acionar(i: int, quem: Node) -> void:
	var pc := peca(i)
	if pc == null:
		return
	if pc.funcao() in ["alavanca"]:
		_ligar(i, not pc.ligada)
	if pc.funcao() == "sino":
		Sons.tocar_3d("aparar", pc.global_position, 2.0, 0.6)
		Barramento.emitir("alerta", {"construcao": def.get("id", ""), "posicao": pc.global_position, "quem": quem})
	for par: Array in def.get("conexoes", []):
		if int(par[0]) != i:
			continue
		var alvo := peca(int(par[1]))
		if alvo == null:
			continue
		match alvo.funcao():
			"porta":
				_alternar_porta(int(par[1]))
			"armadilha":
				_ligar(int(par[1]), not alvo.ligada)
			"luz", "cristal", "cozinhar", "fabricar", "rezar":
				_ligar(int(par[1]), not alvo.ligada)
			"sino":
				acionar(int(par[1]), quem)
	Barramento.emitir("mecanismo", {"construcao": def.get("id", ""), "peca": i, "quem": quem})


## Pontos de uso para NPCs: [{peca, funcao, posicao, capacidade}]
func pontos(funcao := "") -> Array:
	var r: Array = []
	for pc: Variant in pecas:
		if pc == null:
			continue
		var p := pc as PecaConstrucao
		if p.funcao() != "" and (funcao == "" or p.funcao() == funcao):
			r.append({"peca": p.indice, "funcao": p.funcao(), "posicao": p.global_position, "capacidade": int(p.modulo.get("capacidade", 1)), "construcao": def.get("id", "")})
	return r


## Área de dentro (no espaço da construção): as fundações e pisos do térreo.
func area_interna() -> AABB:
	var a := AABB()
	var tem := false
	for pc: Variant in pecas:
		if pc == null:
			continue
		var p := pc as PecaConstrucao
		if str(p.modulo.get("id", "")) in ["fundacao", "piso"] and p.base.origin.y < 1.2:
			var cx := p.base * p.malha.mesh.get_aabb()
			a = cx if not tem else a.merge(cx)
			tem = true
	return a if tem else AABB()


## Um ponto do mundo está dentro (embaixo do teto, entre as paredes)?
func dentro(pos: Vector3, margem := 0.08) -> bool:
	var a := area_interna()
	if a.size == Vector3.ZERO:
		return false
	var l := transform.affine_inverse() * pos
	return l.x > a.position.x + margem and l.x < a.end.x - margem and l.z > a.position.z + margem and l.z < a.end.z - margem and l.y > a.position.y - 1.5 and l.y < a.end.y + 9.0


## Portas e portões: [{peca, fora, dentro}] (pontos 1,1 m de cada lado, no mundo).
func portas() -> Array:
	var r: Array = []
	var a := area_interna()
	var meio := transform * a.get_center() if a.size != Vector3.ZERO else global_position
	for pc: Variant in pecas:
		if pc == null or (pc as PecaConstrucao).funcao() != "porta" or str((pc as PecaConstrucao).modulo.get("id", "")) == "janela":
			continue
		var p := pc as PecaConstrucao
		var t := global_transform * p.base
		var n := t.basis.z.normalized()
		var c := t.origin + Vector3(0, 0.1, 0)
		var x := c + n * 1.1
		var y := c - n * 1.1
		var fora := x if x.distance_to(meio) > y.distance_to(meio) else y
		var dentro_p := y if fora == x else x
		r.append({"peca": p.indice, "fora": fora, "dentro": dentro_p})
	return r


## Onde ficar para usar uma peça (cama, bancada…) e para onde olhar.
func ponto_uso(i: int) -> Dictionary:
	var pc := peca(i)
	if pc == null:
		return {}
	var t := global_transform * pc.base
	var caixa := pc.malha.mesh.get_aabb()
	var frente := t.basis.z.normalized()
	match pc.funcao():
		"sentar":
			return {"pos": t.origin, "olhar": frente}
		"dormir":
			# do lado da cama onde cabe gente (numa cabana estreita, nos pés)
			var lado := t.basis.x.normalized()
			var opcoes := [[t.origin + lado * (caixa.size.x * 0.5 + 0.45), -lado], [t.origin - lado * (caixa.size.x * 0.5 + 0.45), lado],
				[t.origin + frente * (caixa.end.z + 0.45), -frente]]
			var tem_dentro := area_interna().size != Vector3.ZERO
			for o: Array in opcoes:
				if (not tem_dentro or dentro(o[0], 0.55)) and andavel(o[0]):
					return {"pos": o[0], "olhar": o[1], "cama": t}
			return {"pos": opcoes[2][0], "olhar": opcoes[2][1], "cama": t}
	var pos := t.origin + frente * (caixa.end.z + 0.55)
	return {"pos": pos, "olhar": -frente}


## Reservas dos pontos de uso (cama, cadeira, bancada…) para NPCs: "cid|i" -> [ids].
static var reservas := {}


static func reservar(cid: String, i: int, quem: String, capacidade := 1) -> bool:
	var k := "%s|%d" % [cid, i]
	var lista: Array = reservas.get(k, [])
	if lista.has(quem):
		return true
	if lista.size() >= capacidade:
		return false
	lista.append(quem)
	reservas[k] = lista
	return true


static func liberar(cid: String, i: int, quem: String) -> void:
	var k := "%s|%d" % [cid, i]
	if reservas.has(k):
		(reservas[k] as Array).erase(quem)


## Volta tudo como foi feito (reconstrução manual, mágica ou do editor).
func restaurar() -> void:
	estado = {}
	montar()
	mudou.emit()


## Conserta uma peça destruída ou danificada (custa quem chama).
func reparar(i: int) -> void:
	(estado["destruidas"] as Dictionary).erase(str(i))
	(estado["vida"] as Dictionary).erase(str(i))
	montar()
	mudou.emit()


## O que custa consertar uma peça de cada material: [item, quantidade].
const CUSTO_REPARO := {"madeira": ["tora", 1], "madeira_escura": ["tora", 1], "palha": ["palha", 2], "pedra": ["pedra_bruta", 1], "rocha": ["pedra_bruta", 2],
	"tijolo": ["pedra_bruta", 1], "ferro": ["lingote_ferro", 1], "cristal": ["pedra_bruta", 2], "tecido": ["tecido", 1], "tecido_claro": ["tecido", 1]}


## Peças quebradas ou caídas, as caídas primeiro (de baixo para cima, para apoiar).
func danificadas() -> Array:
	var r: Array = []
	var lista: Array = def.get("pecas", [])
	for k: String in (estado.get("destruidas", {}) as Dictionary):
		r.append(int(k))
	r.sort_custom(func(a: int, b: int) -> bool:
		return float((lista[a] as Dictionary).get("p", [0, 0, 0])[1]) < float((lista[b] as Dictionary).get("p", [0, 0, 0])[1]) if a < lista.size() and b < lista.size() else a < b)
	for k2: String in (estado.get("vida", {}) as Dictionary):
		var i := int(k2)
		if i < pecas.size() and pecas[i] and float(estado["vida"][k2]) < (pecas[i] as PecaConstrucao).vida_max - 0.5:
			r.append(i)
	return r


func material_de(i: int) -> String:
	var lista: Array = def.get("pecas", [])
	if i < 0 or i >= lista.size():
		return ""
	var pd: Dictionary = lista[i]
	return str(pd.get("mat", Registro.obter("modulos", str(pd.get("m", ""))).get("material", "madeira")))


## Conserta a próxima peça pagando com o inventário de quem conserta. Devolve
## o que aconteceu, para o aviso.
func reparar_por(quem: Pessoa) -> String:
	var ds := danificadas()
	if ds.is_empty():
		return "Não tem nada para consertar."
	var i: int = ds[0]
	var custo: Array = CUSTO_REPARO.get(material_de(i), [])
	if not custo.is_empty() and quem and Inventario.quantos(quem.ficha, str(custo[0])) < int(custo[1]):
		return "Precisa de %d %s para consertar." % [int(custo[1]), str(Registro.obter("itens", str(custo[0])).get("nome", custo[0])).to_lower()]
	if not custo.is_empty() and quem:
		Inventario.tirar(quem.ficha, str(custo[0]), int(custo[1]))
	reparar(i)
	if quem:
		Evolucao.treinar(quem, "forca", 0.2)
	Barramento.emitir("reparou", {"origem": str(quem.ficha.get("id", "")) if quem else "", "construcao": str(def.get("id", "")), "indice": i, "posicao": global_position})
	return "Consertado (%d %s)." % [ds.size() - 1, "falta" if ds.size() - 1 == 1 else "faltam"] if ds.size() > 1 else "Tudo consertado."


func estado_salvo() -> Dictionary:
	return estado.duplicate(true)
