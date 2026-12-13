class_name GeradorVila
extends RefCounted
## Gera uma vila por módulos e regras (ESPEC 07, povoamento): praça no meio,
## ruas saindo dela, lotes dos dois lados das ruas e cada casa com a porta
## virada para a rua. Zonas: perto da praça, comércio, fé e ofício (taverna,
## templo, oficina); no meio, moradia; na borda, celeiros e defesa (torre e
## guarita na entrada das ruas). O chão de cada lote é nivelado e as ruas
## viram estradas de verdade. Depois entram os moradores (uma pessoa por cama,
## da cultura escolhida), uma região com o reino e, se quiser, bichos de
## fazenda mansos. Tudo se desfaz junto. Cada prédio pode ser ajustado depois.
##
## Opções: tamanho ("aldeia" | "vila" | "cidade"), cultura, nome, semente,
## bichos (bool), defesa (bool).

## Moradores de cada tamanho (REGRAS: uns 50 por vila, 500 por capital): as
## casas têm famílias (casal, filhos no beliche, às vezes um avô), uns 3,7 por casa.
const TAMANHOS := {
	"aldeia": {"nome": "Aldeia", "ruas": 3, "comprimento": 34.0, "casas": 6, "aneis": []},
	"vila": {"nome": "Vila", "ruas": 4, "comprimento": 50.0, "casas": 14, "aneis": []},
	"cidade": {"nome": "Cidade", "ruas": 6, "comprimento": 85.0, "casas": 40, "aneis": [0.55]},
	"capital": {"nome": "Capital", "ruas": 10, "comprimento": 150.0, "casas": 135, "aneis": [0.36, 0.62, 0.88]},
}
## Raio ocupado por prefab (pelas medidas das peças) e a zona dele.
const LOTES := {
	"cabana": [2.6, "moradia"], "casa": [3.2, "moradia"], "casa_grande": [4.0, "moradia"], "taverna": [5.4, "centro"],
	"oficina": [3.2, "centro"], "templo": [5.2, "centro"], "celeiro": [4.6, "borda"], "torre_madeira": [2.2, "defesa"], "guarita": [2.0, "defesa"],
}
const LARGURA_RUA := 3.0


static func gerar(m: Mundo, centro: Vector3, op: Dictionary) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = int(op.get("semente", 1))
	var tam: Dictionary = TAMANHOS.get(str(op.get("tamanho", "vila")), TAMANHOS["vila"])
	var cultura := str(op.get("cultura", "SOL"))
	var d := m.dados
	var reg := {}
	var mexidos: Array = []
	var res := {"construcoes": [], "habitantes": [], "estradas": [], "regiao": "", "bichos": [], "terreno": reg}
	centro.y = d.altura(centro.x, centro.z)
	# praça
	for c0: Vector2i in PincelTerreno.aplicar(d, "nivelar", centro, 7.0, 4.0, 0.5, 1.0, centro.y, 1.0, reg):
		_juntar(mexidos, c0)
	for c1: Vector2i in PincelTerreno.aplicar(d, "terra", centro, 5.5, 4.0, 0.4, 1.0, 0.0, 1.0, reg):
		_juntar(mexidos, c1)
	# ruas
	var ruas: Array = []
	var n_ruas := int(tam["ruas"])
	var giro0 := rng.randf() * TAU
	var comp := float(tam["comprimento"])
	for i in n_ruas:
		var ang := giro0 + TAU * i / n_ruas + rng.randf_range(-0.25, 0.25)
		var pts: Array = [centro]
		var dir := Vector3(cos(ang), 0, sin(ang))
		var p := centro
		var passos := 3
		for k in passos:
			dir = dir.rotated(Vector3.UP, rng.randf_range(-0.22, 0.22))
			p = p + dir * (comp / passos)
			if not d.dentro(p.x, p.z) or m.nivel_agua(p.x, p.z) > d.altura(p.x, p.z) - 0.3:
				break
			p.y = d.altura(p.x, p.z)
			pts.append(p)
		if pts.size() < 2:
			continue
		ruas.append(pts)
		for k2 in pts.size() - 1:
			for c2: Vector2i in PincelTerreno.estrada(d, pts[k2], pts[k2 + 1], LARGURA_RUA, reg):
				_juntar(mexidos, c2)
		var eid := Registro.novo_id("estradas", "rua")
		Registro.registrar("estradas", {"id": eid, "nome": "Rua", "largura": LARGURA_RUA, "pontos": pts.map(func(q: Vector3) -> Array: return [q.x, q.z])}, true)
		(res["estradas"] as Array).append(eid)
	# ruas em anel ligando as ruas que saem da praça (cidade e capital)
	var radiais: Array = ruas.duplicate()
	radiais.sort_custom(func(a: Array, b: Array) -> bool:
		var va: Vector3 = (a[a.size() - 1] as Vector3) - centro
		var vb: Vector3 = (b[b.size() - 1] as Vector3) - centro
		return atan2(va.z, va.x) < atan2(vb.z, vb.x))
	for fr: Variant in tam.get("aneis", []):
		if radiais.size() < 3:
			break
		var anel_pts: Array = []
		for rr: Array in radiais:
			anel_pts.append(_ponto_na_rua(rr, float(fr))[0])
		for ia in anel_pts.size():
			var a0: Vector3 = anel_pts[ia]
			var b0: Vector3 = anel_pts[(ia + 1) % anel_pts.size()]
			# no meio do arco, um ponto puxado para fora (a rua faz a curva)
			var meio := (a0 + b0) * 0.5
			var fora := Vector3(meio.x - centro.x, 0, meio.z - centro.z)
			var r_alvo := ((a0 - centro).length() + (b0 - centro).length()) * 0.5
			var pm := centro + fora.normalized() * r_alvo if fora.length() > 0.01 else meio
			var seg: Array = [a0]
			var ok_seg := true
			for q: Vector3 in [pm, b0]:
				if not d.dentro(q.x, q.z) or m.nivel_agua(q.x, q.z) > d.altura(q.x, q.z) - 0.3:
					ok_seg = false
					break
				seg.append(Vector3(q.x, d.altura(q.x, q.z), q.z))
			if not ok_seg or a0.distance_to(b0) > 140.0:
				continue
			ruas.append(seg)
			for k4 in seg.size() - 1:
				for c4: Vector2i in PincelTerreno.estrada(d, seg[k4], seg[k4 + 1], LARGURA_RUA, reg):
					_juntar(mexidos, c4)
			var eid2 := Registro.novo_id("estradas", "rua")
			Registro.registrar("estradas", {"id": eid2, "nome": "Rua", "largura": LARGURA_RUA, "pontos": seg.map(func(q2: Vector3) -> Array: return [q2.x, q2.z])}, true)
			(res["estradas"] as Array).append(eid2)
	# lotes ao longo das ruas
	var lotes: Array = []      # [pos, raio, giro, prefab]
	var quer := _programa(int(tam["casas"]), bool(op.get("defesa", true)), str(op.get("tamanho", "vila")), rng)
	for prefab: String in quer:
		var info: Array = LOTES[prefab]
		var raio: float = info[0]
		var zona: String = info[1]
		var achou := false
		for tentativa in (40 if ruas.size() < 8 else 90):
			if ruas.is_empty():
				break
			var rua: Array = ruas[rng.randi() % ruas.size()]
			var t := 0.0
			match zona:
				"centro": t = rng.randf_range(0.12, 0.38)
				"moradia": t = rng.randf_range(0.25, 0.85) if ruas.size() < 8 else rng.randf_range(0.1, 0.95)
				"borda": t = rng.randf_range(0.75, 1.0)
				"defesa": t = 1.0
			var pr := _ponto_na_rua(rua, t)
			var pos: Vector3 = pr[0]
			var tang: Vector3 = pr[1]
			var lado := tang.cross(Vector3.UP).normalized() * (1.0 if rng.randf() < 0.5 else -1.0)
			var afasta := LARGURA_RUA * 0.5 + raio + 0.8
			if zona == "defesa":
				afasta = LARGURA_RUA * 0.5 + raio + 0.5
				pos += tang * 2.0
			var lote := pos + lado * afasta
			lote.y = d.altura(lote.x, lote.z)
			if not _lote_ok(m, lote, raio, lotes, ruas, centro):
				continue
			var para_rua := (pos - lote)
			para_rua.y = 0
			var giro := rad_to_deg(atan2(para_rua.x, para_rua.z))
			if zona == "defesa":
				giro = rad_to_deg(atan2(-tang.x, -tang.z))
			lotes.append([lote, raio, giro, prefab])
			achou = true
			break
		if not achou and zona == "centro":
			continue
	# chão dos lotes e os prédios
	var cons_ids: Array = []
	var ids_usados := {}
	for l: Array in lotes:
		var lp: Vector3 = l[0]
		var h := _altura_lote(d, lp, float(l[1]))
		lp.y = h
		for c3: Vector2i in PincelTerreno.aplicar(d, "nivelar", lp, float(l[1]) + 1.2, 6.0, 0.35, 1.0, h, 1.0, reg):
			_juntar(mexidos, c3)
		var pref := Registro.obter("prefabs", str(l[3]))
		var pal := ""
		var pals: Dictionary = pref.get("paletas", {})
		if not pals.is_empty() and rng.randf() < 0.35:
			pal = str(pals.keys()[rng.randi() % pals.size()])
		var cid0 := Registro.novo_id("construcoes", str(pref.get("nome", l[3])))
		while ids_usados.has(cid0):
			cid0 = Registro.novo_id("construcoes", "%s %d" % [str(pref.get("nome", l[3])), ids_usados.size() + rng.randi() % 1000])
		ids_usados[cid0] = true
		var cd := Construcao.de_prefab(pref, cid0, lp, float(l[2]), pal)
		cons_ids.append(cd)
	m.terreno.refazer(mexidos)
	m.natureza.refazer(mexidos)
	# tirar as plantas de cima dos lotes e das ruas
	var areas: Array = [[centro, 6.5]]
	for l2: Array in lotes:
		areas.append([l2[0], float(l2[1]) + 1.2])
	for rua2: Array in ruas:
		for k3 in rua2.size() - 1:
			var a3: Vector3 = rua2[k3]
			var b3: Vector3 = rua2[k3 + 1]
			var n3 := int(a3.distance_to(b3) / 2.0) + 1
			for j3 in n3 + 1:
				areas.append([a3.lerp(b3, float(j3) / n3), LARGURA_RUA * 0.9])
	_tirar_plantas(m, areas)
	for cd2: Dictionary in cons_ids:
		Registro.registrar("construcoes", cd2, true)
		(res["construcoes"] as Array).append(str(cd2["id"]))
	# moradores
	var semente := int(op.get("semente", 1))
	for cid: String in res["construcoes"]:
		var c := m.garantir_construcao(cid)
		if c == null:
			continue
		semente += 17
		for hd: Dictionary in Moradores.gerar_para(c, cultura, semente):
			Moradores.achar_trabalho(m, hd)
			Registro.registrar("habitantes", hd, true)
			(res["habitantes"] as Array).append(str(hd["id"]))
	# região com o reino
	var raio_r := comp + 10.0
	var area: Array = []
	for i2 in 16:
		var a2 := TAU * i2 / 16.0
		area.append([centro.x + cos(a2) * raio_r, centro.z + sin(a2) * raio_r])
	var nome := str(op.get("nome", "")).strip_edges()
	if nome == "":
		nome = "%s sem nome" % str(tam["nome"])
	var rid := Registro.novo_id("regioes", nome)
	var reino := cultura if Registro.existe("reinos", cultura) else ""
	Registro.registrar("regioes", {"id": rid, "nome": nome, "area": area, "reino": reino, "tipo": "povoado", "tamanho": str(op.get("tamanho", "vila"))}, true)
	res["regiao"] = rid
	# bichos de fazenda mansos perto dos celeiros e das casas
	if bool(op.get("bichos", true)):
		for l3: Array in lotes:
			var esp := ""
			var n := 0
			if str(l3[3]) == "celeiro":
				esp = ["vaca", "ovelha", "cabra", "porco"][rng.randi() % 4]
				n = rng.randi_range(3, 5)
			elif str(l3[3]) in ["casa", "cabana"] and rng.randf() < 0.35:
				esp = "galinha"
				n = rng.randi_range(2, 4)
			if esp == "" or not Registro.existe("especies", esp):
				continue
			var lp2: Vector3 = l3[0]
			var fora := (lp2 - centro)
			fora.y = 0
			var pb := lp2 + fora.normalized() * (float(l3[1]) + 3.0)
			pb.y = d.altura(pb.x, pb.z)
			var bid := Registro.novo_id("bichos_postos", esp)
			Registro.registrar("bichos_postos", {"id": bid, "especie": esp, "n": n, "manso": true, "pos": [pb.x, pb.y, pb.z]}, true)
			(res["bichos"] as Array).append(bid)
	return res


## Desfaz uma vila gerada (usado pelo desfazer do editor).
static func apagar(m: Mundo, res: Dictionary) -> void:
	for id: String in res.get("habitantes", []):
		Registro.remover("habitantes", id)
	for id2: String in res.get("construcoes", []):
		Registro.remover("construcoes", id2)
	for id3: String in res.get("estradas", []):
		Registro.remover("estradas", id3)
	for id4: String in res.get("bichos", []):
		Registro.remover("bichos_postos", id4)
	if str(res.get("regiao", "")) != "":
		Registro.remover("regioes", str(res["regiao"]))
	m.terreno.refazer(PincelTerreno.reverter(m.dados, res.get("terreno", {}), -1.0))


## Que prédios a vila quer, na ordem de importância.
static func _programa(casas: int, defesa: bool, tamanho: String, rng: RandomNumberGenerator) -> Array:
	var r: Array = ["taverna", "oficina"]
	if tamanho != "aldeia":
		r.append("templo")
	var celeiros := {"aldeia": 1, "vila": 2, "cidade": 3, "capital": 6}.get(tamanho, 2) as int
	var grande := 0.25 if tamanho == "vila" else (0.35 if tamanho in ["cidade", "capital"] else 0.0)
	for i in casas:
		var s := rng.randf()
		r.append("casa_grande" if s < grande else ("cabana" if s < grande + 0.2 else "casa"))
	for j in celeiros:
		r.append("celeiro")
	# cidade e capital: mais lugares de trabalho, de comer e de rezar
	var extras := {"cidade": 2, "capital": 7}.get(tamanho, 0) as int
	for e in extras:
		r.append("oficina")
		r.append("taverna")
		if e % 2 == 0:
			r.append("templo")
	if defesa:
		for k in {"aldeia": 2, "vila": 3, "cidade": 4, "capital": 8}.get(tamanho, 3) as int:
			r.append("torre_madeira" if k % 2 == 0 else "guarita")
	return r


static func _ponto_na_rua(rua: Array, t: float) -> Array:
	var total := 0.0
	for i in rua.size() - 1:
		total += (rua[i + 1] as Vector3).distance_to(rua[i])
	var alvo := total * clampf(t, 0.0, 1.0)
	for i2 in rua.size() - 1:
		var a: Vector3 = rua[i2]
		var b: Vector3 = rua[i2 + 1]
		var seg := a.distance_to(b)
		if alvo <= seg or i2 == rua.size() - 2:
			var tg := (b - a)
			tg.y = 0
			return [a.lerp(b, clampf(alvo / maxf(seg, 0.01), 0.0, 1.0)), tg.normalized()]
		alvo -= seg
	return [rua[0], Vector3.FORWARD]


static func _lote_ok(m: Mundo, p: Vector3, raio: float, lotes: Array, ruas: Array, centro: Vector3) -> bool:
	var d := m.dados
	if not d.dentro(p.x - raio, p.z - raio) or not d.dentro(p.x + raio, p.z + raio):
		return false
	if Vector2(p.x - centro.x, p.z - centro.z).length() < 7.0 + raio:
		return false
	# seco e não muito torto
	var hs: Array = []
	for o: Vector2 in [Vector2.ZERO, Vector2(raio, 0), Vector2(-raio, 0), Vector2(0, raio), Vector2(0, -raio)]:
		var h := d.altura(p.x + o.x, p.z + o.y)
		if m.nivel_agua(p.x + o.x, p.z + o.y) > h - 0.3:
			return false
		hs.append(h)
	if float(hs.max()) - float(hs.min()) > 2.5:
		return false
	for l: Array in lotes:
		if Vector2(p.x - (l[0] as Vector3).x, p.z - (l[0] as Vector3).z).length() < raio + float(l[1]) + 1.0:
			return false
	# não em cima de rua
	for rua: Array in ruas:
		for i in rua.size() - 1:
			var a: Vector3 = rua[i]
			var b: Vector3 = rua[i + 1]
			var q := Geometry2D.get_closest_point_to_segment(Vector2(p.x, p.z), Vector2(a.x, a.z), Vector2(b.x, b.z))
			if q.distance_to(Vector2(p.x, p.z)) < raio + LARGURA_RUA * 0.5 + 0.3:
				return false
	return true


static func _altura_lote(d: DadosTerreno, p: Vector3, raio: float) -> float:
	var s := 0.0
	var n := 0
	for o: Vector2 in [Vector2.ZERO, Vector2(raio, 0), Vector2(-raio, 0), Vector2(0, raio), Vector2(0, -raio)]:
		s += d.altura(p.x + o.x, p.z + o.y)
		n += 1
	return s / n


static func _juntar(lista: Array, c: Vector2i) -> void:
	if not lista.has(c):
		lista.append(c)


static func _tirar_plantas(m: Mundo, areas: Array) -> void:
	var nat := m.natureza
	if nat == null:
		return
	var pedacos := {}
	for ar: Array in areas:
		var p: Vector3 = ar[0]
		var r: float = ar[1]
		var c := m.dados.pedaco_de(p.x, p.z)
		for dx in [-1, 0, 1]:
			for dz in [-1, 0, 1]:
				var cc := Vector2i(c.x + dx, c.y + dz)
				if not pedacos.has(cc):
					pedacos[cc] = []
				(pedacos[cc] as Array).append([p, r])
	var mexidos: Array = []
	for cc2: Vector2i in pedacos:
		var ps: Dictionary = nat.posicoes(cc2)
		var chave := "%d_%d" % [cc2.x, cc2.y]
		for id: String in ps:
			for it: Dictionary in ps[id]:
				var t: Transform3D = it["t"]
				for ar2: Array in pedacos[cc2]:
					var q: Vector3 = ar2[0]
					if Vector2(t.origin.x - q.x, t.origin.z - q.z).length() < float(ar2[1]):
						if not nat.removidas.has(chave):
							nat.removidas[chave] = {}
						nat.removidas[chave][str(it["i"])] = true
						if not mexidos.has(cc2):
							mexidos.append(cc2)
						break
	if not mexidos.is_empty():
		nat.refazer(mexidos)
