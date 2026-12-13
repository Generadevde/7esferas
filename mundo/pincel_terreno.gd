class_name PincelTerreno
extends RefCounted
## Pincéis do editor de mundo. Cada pincelada mexe nos vértices dentro do raio
## (com queda suave na borda) e guarda o quanto mexeu, para desfazer.
## Esculpir: elevar, abaixar, suavizar, nivelar, terracear, ruído, erodir.
## Pintar: grama, terra, pedra, areia, neve, lama, cascalho, musgo, cinzas.

const ESCULPIR := ["elevar", "abaixar", "suavizar", "nivelar", "terracear", "ruido", "erodir"]
const PINTAR := {"grama": -1, "terra": 0, "pedra": 1, "areia": 2, "neve": 3, "lama": 4, "cascalho": 5, "musgo": 6, "cinzas": 7}
const NOMES := {"elevar": "Elevar", "abaixar": "Abaixar", "suavizar": "Suavizar", "nivelar": "Nivelar", "terracear": "Terracear",
	"ruido": "Ruído", "erodir": "Erodir", "grama": "Grama", "terra": "Terra", "pedra": "Pedra", "areia": "Areia", "neve": "Neve",
	"lama": "Lama", "cascalho": "Cascalho", "musgo": "Musgo", "cinzas": "Cinzas"}

static var _ruido: FastNoiseLite


## Uma passada do pincel. `desfazer` acumula {"h": {Vector2i: dh}, "p": {Vector3i(vx, vz, canal): v}}.
## Devolve os pedaços mexidos.
static func aplicar(d: DadosTerreno, tipo: String, centro: Vector3, raio: float, forca: float, queda: float,
		dt: float, alvo_h: float, degrau: float, desfazer: Dictionary, protegido := Callable()) -> Array:
	if _ruido == null:
		_ruido = FastNoiseLite.new()
		_ruido.frequency = 0.08
	var mexidos := {}
	var x0 := int(floor(centro.x - raio))
	var x1 := int(ceil(centro.x + raio))
	var z0 := int(floor(centro.z - raio))
	var z1 := int(ceil(centro.z + raio))
	if not desfazer.has("h"):
		desfazer["h"] = {}
		desfazer["p"] = {}
	var hs: Dictionary = desfazer["h"]
	var ps: Dictionary = desfazer["p"]
	# alturas antes (para suavizar e erodir não lerem o que acabaram de mudar)
	var antes := {}
	if tipo in ["suavizar", "erodir"]:
		for vz in range(z0 - 1, z1 + 2):
			for vx in range(x0 - 1, x1 + 2):
				if d.dentro(vx, vz):
					antes[Vector2i(vx, vz)] = d.altura_vertice(vx, vz)
	for vz in range(z0, z1 + 1):
		for vx in range(x0, x1 + 1):
			if not d.dentro(vx, vz):
				continue
			var dist := Vector2(vx - centro.x, vz - centro.z).length() / maxf(raio, 0.01)
			if dist > 1.0:
				continue
			if protegido.is_valid() and protegido.call(vx, vz):
				continue
			var w := 1.0 - smoothstep(1.0 - clampf(queda, 0.01, 1.0), 1.0, dist)
			if w <= 0.0:
				continue
			var k := Vector2i(vx, vz)
			if PINTAR.has(tipo):
				var canal: int = PINTAR[tipo]
				var v := forca * w * dt * 0.6
				if canal < 0:
					for ch in DadosTerreno.CANAIS + DadosTerreno.CANAIS2:
						var atual := d.pintura_vertice(vx, vz, d.altura_vertice(vx, vz), 0.0)[ch]
						var tira := -minf(v, atual)
						if tira < 0.0:
							d.somar_pintura(vx, vz, ch, tira)
							var kk := Vector3i(vx, vz, ch)
							ps[kk] = float(ps.get(kk, 0.0)) + tira
				else:
					d.somar_pintura(vx, vz, canal, v)
					var kp := Vector3i(vx, vz, canal)
					ps[kp] = float(ps.get(kp, 0.0)) + v
				mexidos[d.pedaco_de(vx, vz)] = true
				continue
			var h := d.altura_vertice(vx, vz)
			var dh := 0.0
			match tipo:
				"elevar":
					dh = forca * w * dt
				"abaixar":
					dh = -forca * w * dt
				"suavizar":
					var soma := 0.0
					var n := 0
					for oz in range(-1, 2):
						for ox in range(-1, 2):
							var kv := Vector2i(vx + ox, vz + oz)
							if antes.has(kv):
								soma += float(antes[kv])
								n += 1
					dh = (soma / maxf(1.0, n) - h) * clampf(w * forca * dt * 0.6, 0.0, 1.0)
				"nivelar":
					dh = (alvo_h - h) * clampf(w * forca * dt * 0.5, 0.0, 1.0)
				"terracear":
					var deg := maxf(0.25, degrau)
					var alvo := roundf(h / deg) * deg
					dh = (alvo - h) * clampf(w * forca * dt * 0.5, 0.0, 1.0)
				"ruido":
					dh = _ruido.get_noise_2d(vx, vz) * forca * w * dt
				"erodir":
					# a terra escorre para o vizinho mais baixo quando a encosta é forte
					var menor := h
					for oz2 in range(-1, 2):
						for ox2 in range(-1, 2):
							var kv2 := Vector2i(vx + ox2, vz + oz2)
							if antes.has(kv2):
								menor = minf(menor, float(antes[kv2]))
					var desnivel := h - menor
					if desnivel > 0.6:
						dh = -(desnivel - 0.6) * clampf(w * forca * dt * 0.25, 0.0, 0.5)
			if absf(dh) < 0.00001:
				continue
			d.somar_altura(vx, vz, dh)
			hs[k] = float(hs.get(k, 0.0)) + dh
			mexidos[d.pedaco_de(vx, vz)] = true
	# vértice na borda entre pedaços mexe os dois
	var r: Array = []
	for c: Vector2i in mexidos:
		for oz3 in range(-1, 2):
			for ox3 in range(-1, 2):
				var c2 := c + Vector2i(ox3, oz3)
				if c2.x >= 0 and c2.y >= 0 and c2.x < d.pedacos and c2.y < d.pedacos and not r.has(c2):
					r.append(c2)
	return r


## Volta (ou refaz) uma pincelada guardada. `sinal` -1 desfaz, +1 refaz.
static func reverter(d: DadosTerreno, registro: Dictionary, sinal: float) -> Array:
	var mexidos := {}
	for k: Vector2i in registro.get("h", {}):
		d.somar_altura(k.x, k.y, float(registro["h"][k]) * sinal)
		mexidos[d.pedaco_de(k.x, k.y)] = true
	for kp: Vector3i in registro.get("p", {}):
		d.somar_pintura(kp.x, kp.y, kp.z, float(registro["p"][kp]) * sinal)
		mexidos[d.pedaco_de(kp.x, kp.y)] = true
	var g := DadosTerreno.GRADE_BIOMA
	for kb: Vector2i in registro.get("b", {}):
		var par: Array = registro["b"][kb]
		d.por_celula_bioma(kb.x, kb.y, int(par[1]) if sinal > 0.0 else int(par[0]))
		for c: Vector2i in _pedacos_em_volta(d, kb.x * g, kb.y * g):
			mexidos[c] = true
	return mexidos.keys()


## Pinta um bioma (ou "" para voltar ao do clima) nas células de 4 m dentro do raio.
## `desfazer["b"]` guarda {Vector2i(gx, gz): [antes, depois]}.
static func pintar_bioma(d: DadosTerreno, id: String, centro: Vector3, raio: float, desfazer: Dictionary, protegido := Callable()) -> Array:
	var g := DadosTerreno.GRADE_BIOMA
	if not desfazer.has("b"):
		desfazer["b"] = {}
	var bs: Dictionary = desfazer["b"]
	var mexidos := {}
	var r := int(ceil(raio / g))
	var cg := Vector2i(roundi(centro.x / g), roundi(centro.z / g))
	for dz in range(-r, r + 1):
		for dx in range(-r, r + 1):
			var k := cg + Vector2i(dx, dz)
			if Vector2(k.x * g - centro.x, k.y * g - centro.z).length() > raio:
				continue
			if not d.dentro(k.x * g, k.y * g):
				continue
			if protegido.is_valid() and protegido.call(k.x * g, k.y * g):
				continue
			var antes := d.pintar_bioma(k.x, k.y, id)
			if bs.has(k):
				bs[k][1] = _valor_celula(d, k)
			else:
				bs[k] = [antes, _valor_celula(d, k)]
			for c: Vector2i in _pedacos_em_volta(d, k.x * g, k.y * g):
				mexidos[c] = true
	return mexidos.keys()


static func _valor_celula(d: DadosTerreno, k: Vector2i) -> int:
	return d._celula_bioma(k.x, k.y)


## A mistura de bioma vai 4 m para cada lado: refaz os pedaços que a célula toca.
static func _pedacos_em_volta(d: DadosTerreno, x: int, z: int) -> Array:
	var r := {}
	for oz in [-DadosTerreno.GRADE_BIOMA, 0, DadosTerreno.GRADE_BIOMA]:
		for ox in [-DadosTerreno.GRADE_BIOMA, 0, DadosTerreno.GRADE_BIOMA]:
			if d.dentro(x + ox, z + oz):
				r[d.pedaco_de(x + ox, z + oz)] = true
	return r.keys()


## Estrada: pinta terra numa faixa entre dois pontos e aplaina um pouco.
static func estrada(d: DadosTerreno, a: Vector3, b: Vector3, largura: float, desfazer: Dictionary) -> Array:
	var mexidos: Array = []
	var comp := Vector2(b.x - a.x, b.z - a.z).length()
	var passos := maxi(1, int(comp / maxf(0.5, largura * 0.4)))
	for i in passos + 1:
		var t := float(i) / passos
		var p := a.lerp(b, t)
		var h := d.altura(p.x, p.z)
		for c: Vector2i in aplicar(d, "nivelar", p, largura * 0.8, 3.0, 0.6, 0.4, h, 1.0, desfazer):
			if not mexidos.has(c):
				mexidos.append(c)
		for c2: Vector2i in aplicar(d, "terra", p, largura * 0.6, 3.0, 0.5, 0.6, 0.0, 1.0, desfazer):
			if not mexidos.has(c2):
				mexidos.append(c2)
	return mexidos


## Leito de rio: cava o canal abaixo do nível da água ao longo da curva
## ([[x, nivel, z]…]) e faz um barranco suave dos lados. Só abaixa o chão.
static func leito(d: DadosTerreno, curva: Array, largura: float, profundidade: float, desfazer: Dictionary) -> Array:
	if not desfazer.has("h"):
		desfazer["h"] = {}
		desfazer["p"] = {}
	var hs: Dictionary = desfazer["h"]
	var meia := largura * 0.5
	var margem := 3.0 + largura * 0.2
	var r := meia + margem + 14.0
	var melhor := {}
	var ultimo := curva.size() - 2
	for i in curva.size() - 1:
		var a := Vector2(float(curva[i][0]), float(curva[i][2]))
		var b := Vector2(float(curva[i + 1][0]), float(curva[i + 1][2]))
		var na := float(curva[i][1])
		var nb := float(curva[i + 1][1])
		var ab := b - a
		var l2 := maxf(ab.length_squared(), 0.0001)
		for vz in range(int(floor(minf(a.y, b.y) - r)), int(ceil(maxf(a.y, b.y) + r)) + 1):
			for vx in range(int(floor(minf(a.x, b.x) - r)), int(ceil(maxf(a.x, b.x) + r)) + 1):
				if not d.dentro(vx, vz):
					continue
				var p := Vector2(vx, vz)
				var t_bruto := (p - a).dot(ab) / l2
				# não cava além da nascente e da foz (sem buraco seco nas pontas)
				if (i == 0 and t_bruto < -0.05) or (i == ultimo and t_bruto > 1.05):
					continue
				var t := clampf(t_bruto, 0.0, 1.0)
				var dist := p.distance_to(a + ab * t)
				if dist > r:
					continue
				var k := Vector2i(vx, vz)
				if not melhor.has(k) or dist < float(melhor[k][0]):
					melhor[k] = [dist, lerpf(na, nb, t)]
	var mexidos := {}
	for k: Vector2i in melhor:
		var dist: float = melhor[k][0]
		var nivel: float = melhor[k][1]
		var h := d.altura_vertice(k.x, k.y)
		var alvo: float
		if dist <= meia:
			var f := dist / maxf(meia, 0.01)
			alvo = nivel - 0.3 - profundidade * (1.0 - f * f)
		else:
			# barranco: quanto mais fundo o corte, mais largo (uns 40 graus)
			var corte := maxf(0.0, h - nivel)
			var m_local := maxf(margem, corte * 1.25)
			if dist > meia + m_local:
				continue
			var f2 := (dist - meia) / m_local
			alvo = nivel + 0.3 + f2 * maxf(corte, 1.0)
		if h <= alvo:
			continue
		var dh := alvo - h
		d.somar_altura(k.x, k.y, dh)
		hs[k] = float(hs.get(k, 0.0)) + dh
		for c: Vector2i in d._pedacos_do_vertice(k.x, k.y):
			mexidos[c] = true
	return mexidos.keys()
