class_name Navegacao
extends RefCounted
## Caminho por fora das construções (PLANO_100, parte 15: navegação que se
## atualiza com o que é construído). Uma grade leve de obstáculos (as casas,
## as paredes de magia, a água funda) feita na hora, só quando a linha reta
## está bloqueada; A* numa janela em volta do trecho. Casas novas, casas que
## caem e paredes de magia entram sozinhas: os obstáculos são lidos do mundo
## a cada pedido (com cache curto para as construções).

const CELULA := 1.0
const MARGEM := 18.0
const MAX_CELULAS := 140

static var _cache: Array = []      # [Rect2 de cada construção (mundo, já com folga)]
static var _cache_em := -1
static var _cache_n := -1
static var _cache_v := -1


## As pegadas (retângulos no chão) das construções, com folga de 0,6 m.
static func pegadas(m: Mundo) -> Array:
	var agora := Time.get_ticks_msec()
	var cons := m.get_tree().get_nodes_in_group("construcoes") if m.is_inside_tree() else []
	if agora - _cache_em < 2000 and cons.size() == _cache_n and _cache_v == Registro.versao and _cache_em >= 0:
		return _cache
	_cache = []
	for n: Node in cons:
		var c := n as Construcao
		if c == null:
			continue
		var a := c.area_interna()
		if a.size == Vector3.ZERO:
			continue
		var cantos: Array = []
		for i in 4:
			var l := Vector3(a.position.x if i % 2 == 0 else a.end.x, 0, a.position.z if i < 2 else a.end.z)
			var w := c.global_transform * l
			cantos.append(Vector2(w.x, w.z))
		var r := Rect2(cantos[0], Vector2.ZERO)
		for q: Vector2 in cantos:
			r = r.expand(q)
		_cache.append(r.grow(0.6))
	_cache_em = agora
	_cache_n = cons.size()
	_cache_v = Registro.versao
	return _cache


static func esquecer() -> void:
	_cache = []
	_cache_em = -1
	_pontes_v = -1


static var _pontes: Array = []    # [[Vector2 a, Vector2 b]]
static var _pontes_v := -1


## As pontes (pela linha guardada nelas): por cima delas a água não bloqueia.
static func pontes() -> Array:
	if _pontes_v == Registro.versao:
		return _pontes
	_pontes = []
	for d: Dictionary in Registro.todos("construcoes"):
		if str(d.get("tipo", "")) == "ponte" and (d.get("linha", []) as Array).size() == 2:
			var l: Array = d["linha"]
			_pontes.append([Vector2(float(l[0][0]), float(l[0][1])), Vector2(float(l[1][0]), float(l[1][1]))])
	_pontes_v = Registro.versao
	return _pontes


static func na_ponte(p: Vector2) -> bool:
	for pt: Array in pontes():
		var q := Geometry2D.get_closest_point_to_segment(p, pt[0], pt[1])
		if q.distance_to(p) < 1.3:
			return true
	return false


## Um ponto (no chão) está bloqueado? Construção (menos as de `livres`), parede
## de magia ou água funda.
static func bloqueado(m: Mundo, p: Vector2, livres: Array = []) -> bool:
	for r: Rect2 in pegadas(m):
		if r.has_point(p) and not livres.any(func(x: Rect2) -> bool: return x.has_point(p)):
			return true
	for b: Dictionary in InstanciaMagia.barreiras:
		if str(b.get("tipo", "")) != "parede" or float(b.get("vida", 0.0)) <= 0.0:
			continue
		var c: Vector3 = b["centro"]
		var nrm: Vector3 = b.get("normal", Vector3.FORWARD)
		var lado := Vector2(-nrm.z, nrm.x)
		var rel := p - Vector2(c.x, c.z)
		if absf(rel.dot(lado)) <= float(b.get("largura", 4.0)) * 0.5 + 0.4 and absf(rel.dot(Vector2(nrm.x, nrm.z))) <= 0.7:
			return true
	if m.nivel_agua(p.x, p.y) - m.altura(p.x, p.y) > 1.1 and not na_ponte(p):
		return true
	return false


## A linha reta de `a` a `b` passa por algum obstáculo?
static func linha_livre(m: Mundo, a: Vector3, b: Vector3, livres: Array = []) -> bool:
	var d := Vector2(b.x - a.x, b.z - a.z)
	var n := int(ceil(d.length() / 0.75))
	for i in range(1, n):
		var q := Vector2(a.x, a.z) + d * (float(i) / n)
		if bloqueado(m, q, livres):
			return false
	return true


## Pontos para ir de `a` a `b` desviando (vazio = vai reto). As construções
## onde `a` ou `b` estão não contam (quem sai ou entra por uma porta).
static func caminho(m: Mundo, a: Vector3, b: Vector3) -> Array:
	if m == null or not m.is_inside_tree():
		return []
	var livres: Array = pegadas(m).filter(func(r: Rect2) -> bool: return r.has_point(Vector2(a.x, a.z)) or r.has_point(Vector2(b.x, b.z)))
	if linha_livre(m, a, b, livres):
		return []
	var mn := Vector2(minf(a.x, b.x), minf(a.z, b.z)) - Vector2(MARGEM, MARGEM)
	var mx := Vector2(maxf(a.x, b.x), maxf(a.z, b.z)) + Vector2(MARGEM, MARGEM)
	var w := mini(int(ceil((mx.x - mn.x) / CELULA)), MAX_CELULAS)
	var h := mini(int(ceil((mx.y - mn.y) / CELULA)), MAX_CELULAS)
	# 1.5: só as construções que tocam a área da busca (numa capital são centenas)
	var area := Rect2(mn, Vector2(w, h) * CELULA)
	var perto: Array = pegadas(m).filter(func(r: Rect2) -> bool: return r.intersects(area))
	var cel := func(p: Vector3) -> Vector2i: return Vector2i(clampi(int((p.x - mn.x) / CELULA), 0, w - 1), clampi(int((p.z - mn.y) / CELULA), 0, h - 1))
	var centro := func(c: Vector2i) -> Vector2: return mn + (Vector2(c) + Vector2(0.5, 0.5)) * CELULA
	var ini: Vector2i = cel.call(a)
	var fim: Vector2i = cel.call(b)
	var livre := {}
	var eh_livre := func(c: Vector2i) -> bool:
		if not livre.has(c):
			livre[c] = c == ini or c == fim or not _bloqueado_em(m, centro.call(c), perto, livres)
		return livre[c]
	# A* com 8 vizinhos (fila de prioridade: a busca grande não trava o quadro)
	var fila: Array = []
	_empilhar(fila, Vector2(ini - fim).length(), ini)
	var g := {ini: 0.0}
	var veio := {}
	var fechado := {}
	var visto := 0
	while not fila.is_empty() and visto < w * h:
		var atual: Vector2i = _tirar(fila)
		if fechado.has(atual):
			continue
		fechado[atual] = true
		visto += 1
		if atual == fim:
			break
		for dx in [-1, 0, 1]:
			for dy in [-1, 0, 1]:
				if dx == 0 and dy == 0:
					continue
				var v := atual + Vector2i(dx, dy)
				if v.x < 0 or v.y < 0 or v.x >= w or v.y >= h or fechado.has(v) or not eh_livre.call(v):
					continue
				# diagonal só se as duas laterais estão livres (não corta quina)
				if dx != 0 and dy != 0 and (not eh_livre.call(atual + Vector2i(dx, 0)) or not eh_livre.call(atual + Vector2i(0, dy))):
					continue
				var ng := float(g[atual]) + (1.414 if dx != 0 and dy != 0 else 1.0)
				if not g.has(v) or ng < float(g[v]):
					g[v] = ng
					veio[v] = atual
					_empilhar(fila, ng + Vector2(v - fim).length(), v)
	if not veio.has(fim):
		return []
	var cels: Array = [fim]
	while cels[0] != ini:
		cels.push_front(veio[cels[0]])
	# simplifica: só os pontos onde a linha reta deixa de valer
	var pts: Array = []
	var ancora := a
	var ultimo := a
	for c2: Vector2i in cels:
		var q: Vector2 = centro.call(c2)
		var p3 := Vector3(q.x, m.altura(q.x, q.y), q.y)
		if not linha_livre(m, ancora, p3, livres):
			pts.append(ultimo)
			ancora = ultimo
		ultimo = p3
	return pts.filter(func(p: Vector3) -> bool: return p.distance_to(a) > 0.5)


## O mesmo que `bloqueado`, mas olhando só as pegadas já separadas.
static func _bloqueado_em(m: Mundo, p: Vector2, rects: Array, livres: Array) -> bool:
	for r: Rect2 in rects:
		if r.has_point(p) and not livres.any(func(x: Rect2) -> bool: return x.has_point(p)):
			return true
	for b: Dictionary in InstanciaMagia.barreiras:
		if str(b.get("tipo", "")) != "parede" or float(b.get("vida", 0.0)) <= 0.0:
			continue
		var c: Vector3 = b["centro"]
		var nrm: Vector3 = b.get("normal", Vector3.FORWARD)
		var lado := Vector2(-nrm.z, nrm.x)
		var rel := p - Vector2(c.x, c.z)
		if absf(rel.dot(lado)) <= float(b.get("largura", 4.0)) * 0.5 + 0.4 and absf(rel.dot(Vector2(nrm.x, nrm.z))) <= 0.7:
			return true
	if m.nivel_agua(p.x, p.y) - m.altura(p.x, p.y) > 1.1 and not na_ponte(p):
		return true
	return false


# fila de prioridade (heap binário de [custo, célula])
static func _empilhar(fila: Array, f: float, c: Vector2i) -> void:
	fila.append([f, c])
	var i := fila.size() - 1
	while i > 0:
		var pai := (i - 1) >> 1
		if float(fila[pai][0]) <= f:
			break
		fila[i] = fila[pai]
		i = pai
	fila[i] = [f, c]


static func _tirar(fila: Array) -> Vector2i:
	var topo: Vector2i = fila[0][1]
	var ultimo: Array = fila.pop_back()
	if fila.is_empty():
		return topo
	var i := 0
	var n := fila.size()
	while true:
		var e := i * 2 + 1
		if e >= n:
			break
		var d := e + 1
		var menor := d if d < n and float(fila[d][0]) < float(fila[e][0]) else e
		if float(fila[menor][0]) >= float(ultimo[0]):
			break
		fila[i] = fila[menor]
		i = menor
	fila[i] = ultimo
	return topo
