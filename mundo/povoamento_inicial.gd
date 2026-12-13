class_name PovoamentoInicial
extends RefCounted
## Mundo novo já nasce povoado (PLANO_100, parte 15). Cada reino ganha uma
## capital (o nome é o da capital nas culturas dele), vilas e aldeias com
## moradores da cultura do reino, estradas ligando cada povoado à capital,
## estradas entre capitais vizinhas e o território do reino (a região grande
## em volta, dividida ao meio entre reinos vizinhos). Roda uma vez, na
## primeira vez que um mundo criado com "povoar" abre.
##
## Quantos por reino (decisão do Claude, editável na criação do mundo):
## 1 capital, 2 vilas e 3 aldeias. Em mundo menor a capital encolhe (cidade
## em 2 km, vila em 1 km) e entram só os reinos que cabem.

const PADRAO := {"vilas": 2, "aldeias": 3}
const RAIO := {"aldeia": 46.0, "vila": 62.0, "cidade": 98.0, "capital": 162.0}


static func pendente() -> bool:
	return Projeto.aberto_algum() and bool(Projeto.info.get("povoar", false)) and not bool(Projeto.info.get("povoado", false))


static func tamanho_capital(tam_mundo: int) -> String:
	if tam_mundo >= 4096:
		return "capital"
	if tam_mundo >= 2048:
		return "cidade"
	return "vila"


# ---------------------------------------------------------------- plano

## Onde fica cada povoado: [{reino, cultura, tamanho, centro, nome}], na ordem
## de construir (capitais primeiro). Não mexe em nada.
static func planejar(m: Mundo, op := {}) -> Array:
	var d := m.dados
	var rng := RandomNumberGenerator.new()
	rng.seed = int(op.get("semente", d.semente)) * 7919 + 13
	var reinos: Array = Registro.todos("reinos").duplicate()
	reinos.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return str(a["id"]) < str(b["id"]))
	var cap_tam := tamanho_capital(d.tamanho)
	var n_vilas := int(op.get("vilas", PADRAO["vilas"]))
	var n_aldeias := int(op.get("aldeias", PADRAO["aldeias"]))
	# candidatos: chão firme, pouco inclinado, longe da borda
	var passo := maxf(32.0, d.tamanho / 64.0)
	var cands: Array = []
	var borda := 120.0
	var x := borda
	while x < d.tamanho - borda:
		var z := borda
		while z < d.tamanho - borda:
			var px := x + rng.randf_range(-passo * 0.3, passo * 0.3)
			var pz := z + rng.randf_range(-passo * 0.3, passo * 0.3)
			if _bom(m, px, pz, 30.0, false):
				cands.append(Vector2(px, pz))
			z += passo
		x += passo
	var feitos: Array = []   # [Vector2 centro, raio]
	var plano: Array = []
	# capitais: espalhadas (o ponto mais longe das já escolhidas)
	var dist_cap := d.tamanho / (sqrt(float(maxi(1, reinos.size()))) + 1.0)
	var caps: Array = []
	var serve := {}   # índice do candidato -> cabe uma capital ali (calculado uma vez)
	for reino: Dictionary in reinos:
		var melhor := Vector2(-1, -1)
		var md := -1.0
		# do mais longe para o mais perto: o primeiro que serve é o escolhido
		var ordem: Array = []
		for ci in cands.size():
			var c: Vector2 = cands[ci]
			var perto := INF
			for q: Vector2 in caps:
				perto = minf(perto, c.distance_to(q))
			if caps.is_empty():
				perto = -c.distance_to(Vector2(d.tamanho, d.tamanho) * 0.5) + rng.randf() * passo
			ordem.append([perto, ci])
		ordem.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
		for o: Array in ordem:
			var ci2: int = o[1]
			var c2: Vector2 = cands[ci2]
			if not _livre(c2, RAIO[cap_tam], feitos):
				continue
			if not serve.has(ci2):
				serve[ci2] = _bom(m, c2.x, c2.y, RAIO[cap_tam] * 0.75)
			if serve[ci2]:
				md = o[0]
				melhor = c2
				break
		if melhor.x < 0 or (not caps.is_empty() and md < dist_cap * 0.45):
			continue
		caps.append(melhor)
		feitos.append([melhor, RAIO[cap_tam]])
		plano.append({"reino": str(reino["id"]), "cultura": str(reino.get("cultura", reino["id"])), "tamanho": cap_tam,
			"centro": melhor, "nome": str(reino.get("capital", reino.get("nome", ""))), "capital": true})
	# vilas e aldeias perto da sua capital
	var por_reino := {}
	for pc: Dictionary in plano:
		por_reino[pc["reino"]] = pc
	for pc2: Dictionary in plano.duplicate():
		var centro_cap: Vector2 = pc2["centro"]
		var lim_cap: float = dist_cap * 0.5
		for tipo_n: Array in [["vila", n_vilas, 0.22, 0.42], ["aldeia", n_aldeias, 0.28, 0.5]]:
			var tam: String = tipo_n[0]
			for k in int(tipo_n[1]):
				var escolhido := Vector2(-1, -1)
				for tentativa in 160:
					var ang := rng.randf() * TAU
					var raio_cap: float = RAIO[pc2["tamanho"]]
					var r: float = rng.randf_range(float(tipo_n[2]), float(tipo_n[3])) * dist_cap + raio_cap
					r = minf(r, lim_cap + raio_cap + 300.0)
					var c2: Vector2 = centro_cap + Vector2(cos(ang), sin(ang)) * r
					if c2.x < borda or c2.y < borda or c2.x > d.tamanho - borda or c2.y > d.tamanho - borda:
						continue
					if not _livre(c2, RAIO[tam], feitos) or not _bom(m, c2.x, c2.y, RAIO[tam] * 0.7):
						continue
					# do lado do próprio reino (mais perto da sua capital que de outra)
					var minha: float = c2.distance_to(centro_cap)
					var outra := false
					for q2: Vector2 in caps:
						if q2 != centro_cap and c2.distance_to(q2) < minha:
							outra = true
					if outra:
						continue
					escolhido = c2
					break
				if escolhido.x < 0:
					continue
				feitos.append([escolhido, RAIO[tam]])
				plano.append({"reino": pc2["reino"], "cultura": pc2["cultura"], "tamanho": tam, "centro": escolhido,
					"nome": "", "capital": false, "de": pc2["nome"]})
	# nomes pelo gerador da cultura (os da cultura dele não se repetem)
	var usados := {}
	for pc3: Dictionary in plano:
		usados[str(pc3["nome"])] = true
	for pc4: Dictionary in plano:
		if str(pc4["nome"]) == "":
			pc4["nome"] = NomesLugar.gerar(str(pc4["cultura"]), rng, usados)
			usados[pc4["nome"]] = true
	return plano


## Ponto bom para povoado: em terra firme, fora da água e sem desnível grande num raio.
## (Usa a altura do gerador, sem montar os pedaços do chão: o mundo todo é
## olhado e montar cada pedaço levaria muito tempo.)
static func _bom(m: Mundo, x: float, z: float, raio: float, ver_agua := true) -> bool:
	var d := m.dados
	var h0 := d.altura_base(x, z)
	if h0 < d.nivel_mar + 3.0 or h0 > 70.0:
		return false
	var inc := absf(d.altura_base(x + 2.0, z) - d.altura_base(x - 2.0, z)) / 4.0 + absf(d.altura_base(x, z + 2.0) - d.altura_base(x, z - 2.0)) / 4.0
	if inc > 0.2:
		return false
	if ver_agua and m.nivel_agua(x, z) > h0 - 0.3:
		return false
	var hmin := h0
	var hmax := h0
	for i in 8:
		var a := TAU * i / 8.0
		var px := x + cos(a) * raio
		var pz := z + sin(a) * raio
		if not d.dentro(px, pz):
			return false
		var h := d.altura_base(px, pz)
		if h < d.nivel_mar + 1.5 or (ver_agua and m.nivel_agua(px, pz) > h - 0.3):
			return false
		hmin = minf(hmin, h)
		hmax = maxf(hmax, h)
	return hmax - hmin < clampf(raio * 0.22, 6.0, 26.0)


static func _livre(c: Vector2, raio: float, feitos: Array) -> bool:
	for f: Array in feitos:
		if c.distance_to(f[0]) < raio + float(f[1]) + 70.0:
			return false
	return true


# ---------------------------------------------------------------- construir

## Constrói um povoado do plano (com moradores, bichos e região). Devolve o
## resultado do GeradorVila mais "territorio" vazio.
static func construir_um(m: Mundo, item: Dictionary, semente: int) -> Dictionary:
	var c: Vector2 = item["centro"]
	var res := GeradorVila.gerar(m, Vector3(c.x, 0, c.y), {"tamanho": item["tamanho"], "cultura": item["cultura"],
		"nome": item["nome"], "semente": semente, "bichos": true, "defesa": true})
	if res.get("regiao", "") != "":
		var reg := Registro.obter("regioes", str(res["regiao"])).duplicate(true)
		reg["reino"] = item["reino"]
		reg["capital"] = bool(item.get("capital", false))
		reg["gerado"] = "povoamento"
		Registro.registrar("regioes", reg, true)
	return res


## Estradas: cada povoado à sua capital e cada capital às duas mais perto.
## Só pinta o chão (terra batida) seguindo o relevo; para na água.
static func estradas(m: Mundo, plano: Array) -> Array:
	var ligacoes: Array = []
	var caps: Array = plano.filter(func(p: Dictionary) -> bool: return bool(p.get("capital", false)))
	for p: Dictionary in plano:
		if bool(p.get("capital", false)):
			continue
		for cp: Dictionary in caps:
			if cp["reino"] == p["reino"]:
				ligacoes.append([p, cp])
	for i in caps.size():
		var outras: Array = caps.duplicate()
		outras.erase(caps[i])
		outras.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return (a["centro"] as Vector2).distance_to(caps[i]["centro"]) < (b["centro"] as Vector2).distance_to(caps[i]["centro"]))
		for o: Dictionary in outras.slice(0, 2):
			var ja := false
			for l: Array in ligacoes:
				if (l[0] == o and l[1] == caps[i]) or (l[0] == caps[i] and l[1] == o):
					ja = true
			if not ja:
				ligacoes.append([caps[i], o])
	var ids: Array = []
	var mexidos := {}
	var reg := {}
	for l2: Array in ligacoes:
		var a: Vector2 = l2[0]["centro"]
		var b: Vector2 = l2[1]["centro"]
		var ra: float = RAIO[l2[0]["tamanho"]] * 0.9
		var rb: float = RAIO[l2[1]["tamanho"]] * 0.9
		var dir := (b - a).normalized()
		var ini := a + dir * ra
		var fim := b - dir * rb
		var comp := ini.distance_to(fim)
		if comp < 20.0:
			continue
		var pts: Array = []
		var n := int(comp / 3.0) + 1
		var lado := Vector2(-dir.y, dir.x)
		var curva := (randf_det(a, b) - 0.5) * comp * 0.12
		var ok := true
		for k in n + 1:
			var t := float(k) / n
			var q := ini.lerp(fim, t) + lado * sin(t * PI) * curva
			var h := m.dados.altura(q.x, q.y)
			if m.nivel_agua(q.x, q.y) > h - 0.2:
				ok = false
				break
			pts.append(Vector3(q.x, h, q.y))
		if not ok or pts.size() < 2:
			continue
		for k2 in range(0, pts.size(), 1):
			for cel: Vector2i in PincelTerreno.aplicar(m.dados, "terra", pts[k2], 1.6, 3.0, 0.5, 0.7, 0.0, 1.0, reg):
				mexidos[cel] = true
		var simples: Array = []
		for k3 in range(0, pts.size(), 8):
			simples.append(pts[k3])
		if simples[simples.size() - 1] != pts[pts.size() - 1]:
			simples.append(pts[pts.size() - 1])
		var eid := Registro.novo_id("estradas", "estrada")
		Registro.registrar("estradas", {"id": eid, "nome": "Estrada de %s a %s" % [l2[0]["nome"], l2[1]["nome"]], "largura": 3.0,
			"pontos": simples.map(func(q2: Vector3) -> Array: return [q2.x, q2.z]), "gerado": "povoamento"}, true)
		ids.append(eid)
	m.terreno.refazer(mexidos.keys())
	return ids


static func randf_det(a: Vector2, b: Vector2) -> float:
	return fposmod(sin(a.x * 12.9898 + b.y * 78.233 + a.y * 3.17 + b.x * 0.71) * 43758.5453, 1.0)


## Território de cada reino: a parte do mundo mais perto da sua capital que
## de qualquer outra (região grande, abaixo das regiões dos povoados).
static func territorios(m: Mundo, plano: Array) -> Array:
	var caps: Array = plano.filter(func(p: Dictionary) -> bool: return bool(p.get("capital", false)))
	var t := float(m.dados.tamanho)
	var ids: Array = []
	for cp: Dictionary in caps:
		var poli := PackedVector2Array([Vector2(0, 0), Vector2(t, 0), Vector2(t, t), Vector2(0, t)])
		var c: Vector2 = cp["centro"]
		for o: Dictionary in caps:
			if o == cp:
				continue
			var oc: Vector2 = o["centro"]
			var meio := (c + oc) * 0.5
			var n := (c - oc).normalized()
			var lado := Vector2(-n.y, n.x) * t * 3.0
			var meia := PackedVector2Array([meio - lado, meio + lado, meio + lado + n * t * 3.0, meio - lado + n * t * 3.0])
			var corte := Geometry2D.intersect_polygons(poli, meia)
			if corte.is_empty():
				poli = PackedVector2Array()
				break
			poli = corte[0]
		if poli.size() < 3:
			continue
		var reino := Registro.obter("reinos", str(cp["reino"]))
		var rid := Registro.novo_id("regioes", "territorio_" + str(cp["reino"]).to_lower())
		var area: Array = []
		for v in poli:
			area.append([snappedf(v.x, 0.1), snappedf(v.y, 0.1)])
		Registro.registrar("regioes", {"id": rid, "nome": str(reino.get("nome", cp["reino"])), "area": area,
			"reino": str(cp["reino"]), "tipo": "territorio", "gerado": "povoamento"}, true)
		ids.append(rid)
	return ids


## Tudo de uma vez (testes e quem não precisa de barra de progresso).
## `avisar(texto, fracao)` é chamado entre um povoado e outro.
static func povoar(m: Mundo, op := {}, avisar := Callable()) -> Dictionary:
	var plano := planejar(m, op)
	var semente := int(op.get("semente", 1))
	var feitos: Array = []
	for i in plano.size():
		var item: Dictionary = plano[i]
		if avisar.is_valid():
			avisar.call("Erguendo %s…" % item["nome"], float(i) / maxf(1.0, plano.size()))
		var res := construir_um(m, item, semente + i * 101)
		feitos.append(res)
		# no jogo, as casas montadas só para pôr os moradores voltam para os
		# dados (aparecem de novo quando o jogador chegar perto)
		if m.adiar_construcoes:
			for cid: String in res["construcoes"]:
				m.guardar_construcao(cid)
	var est := estradas(m, plano)
	var ter := territorios(m, plano)
	return {"plano": plano, "povoados": feitos, "estradas": est, "territorios": ter}
