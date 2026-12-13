class_name DadosTerreno
extends RefCounted
## Dados do chão de um mundo: altura e pintura, em pedaços de 64 m.
##
## A altura de base sai da semente (sempre igual para a mesma semente). O que o
## criador mexe no editor fica guardado por pedaço como diferença ("delta"), e só
## os pedaços mexidos vão para o disco. A pintura (terra, pedra, areia, neve)
## também é uma diferença sobre o que o gerador escolheu.
##
## Coordenadas: o mundo vai de 0 até `tamanho` em x e em z, em metros.

const PEDACO := 64
const RES := PEDACO + 1      # vértices por lado no passo de 1 m
const CANAIS := 4            # terra, pedra, areia, neve
## Segunda camada de pintura (PLANO_100, parte 15: mais materiais de chão):
## lama, cascalho, musgo, cinzas — canais 4 a 7 (vão para CUSTOM0 na malha).
const CANAIS2 := 4
const NOMES_CANAIS := ["terra", "pedra", "areia", "neve", "lama", "cascalho", "musgo", "cinzas"]
const GRADE_BIOMA := 4       # metros por célula do mapa de biomas pintados
const RB := PEDACO / GRADE_BIOMA + 1

var tamanho := 4096
var semente := 7
var nivel_mar := 0.0
var pedacos := 64

## Ajustes do gerador (o editor de mundo mexe nisso).
var gerador := {
	"colinas": 18.0,        # altura das colinas
	"base": 10.0,           # altura média da terra
	"montanhas": 110.0,     # altura das montanhas
	"area_montanhas": 0.55, # 0 = montanha em todo lugar, 1 = quase nenhuma
	"costa": 0.82,          # onde começa o mar (0..1 do centro à borda)
	"detalhe": 1.2,
	"temperatura": 0.55,    # 0 gelado, 1 quente (média do mundo)
	"umidade": 0.5,         # 0 seco, 1 encharcado
	"variacao_clima": 0.3,  # quanto o clima muda de um lugar para outro
	"frio_altitude": 0.004, # quanto esfria por metro de altura
	"transicao": 0.05,      # largura das bordas entre biomas
}

## Biomas (Registro "biomas"), na ordem. O mapa pintado guarda o índice+1 em
## `ids_pintados` (0 = o que o clima escolher).
var biomas: Array = []
var ids_pintados: Array = []
var mapa_bioma := {}  # Vector2i -> PackedByteArray (RB*RB)
var _idx_bioma := {}
var _cores_bioma: Array = []
var _n_temp := FastNoiseLite.new()
var _n_umid := FastNoiseLite.new()

var edicoes := {}   # Vector2i -> PackedFloat32Array (RES*RES) diferenças de altura
var pintura := {}   # Vector2i -> PackedByteArray (RES*RES*CANAIS) diferenças de pintura (com sinal)
var pintura2 := {}  # Vector2i -> PackedByteArray (RES*RES*CANAIS2): lama, cascalho, musgo, cinzas
var _cache := {}    # Vector2i -> PackedFloat32Array alturas de base (RES*RES)
var _mutex := Mutex.new()
var _n_colinas := FastNoiseLite.new()
var _n_mont := FastNoiseLite.new()
var _n_regiao := FastNoiseLite.new()
var _n_det := FastNoiseLite.new()
var _n_costa := FastNoiseLite.new()
var _n_mancha := FastNoiseLite.new()
var versao := 0     # sobe a cada mudança (quem desenha refaz o que precisa)
var sujos := {}     # pedaços mexidos desde o último save


func _init(tam := 4096, sem := 7) -> void:
	configurar(tam, sem)


func configurar(tam: int, sem: int) -> void:
	tamanho = maxi(PEDACO * 2, tam - tam % PEDACO)
	semente = sem
	pedacos = tamanho / PEDACO
	_n_colinas.seed = sem
	_n_colinas.frequency = 1.0 / 650.0
	_n_colinas.fractal_type = FastNoiseLite.FRACTAL_FBM
	_n_colinas.fractal_octaves = 5
	_n_mont.seed = sem + 11
	_n_mont.frequency = 1.0 / 900.0
	_n_mont.fractal_type = FastNoiseLite.FRACTAL_RIDGED
	_n_mont.fractal_octaves = 5
	_n_regiao.seed = sem + 23
	_n_regiao.frequency = 1.0 / 1600.0
	_n_regiao.fractal_octaves = 2
	_n_det.seed = sem + 37
	_n_det.frequency = 1.0 / 35.0
	_n_det.fractal_octaves = 2
	_n_costa.seed = sem + 41
	_n_costa.frequency = 1.0 / 400.0
	_n_costa.fractal_octaves = 3
	_n_mancha.seed = sem + 53
	_n_mancha.frequency = 1.0 / 28.0
	_n_mancha.fractal_octaves = 3
	_n_temp.seed = sem + 61
	_n_temp.frequency = 1.0 / 1300.0
	_n_temp.fractal_octaves = 3
	_n_umid.seed = sem + 67
	_n_umid.frequency = 1.0 / 1100.0
	_n_umid.fractal_octaves = 3
	_mutex.lock()
	_cache.clear()
	_mutex.unlock()
	versao += 1


# ---------------------------------------------------------------- altura

## Altura do gerador num ponto (sem as edições).
func altura_base(x: float, z: float) -> float:
	var meio := tamanho * 0.5
	var dx := (x - meio) / meio
	var dz := (z - meio) / meio
	var borda := maxf(absf(dx), absf(dz)) * 0.55 + sqrt(dx * dx + dz * dz) * 0.45
	borda += _n_costa.get_noise_2d(x, z) * 0.09
	var costa: float = gerador["costa"]
	var terra := 1.0 - smoothstep(costa, costa + 0.16, borda)
	var h: float = gerador["base"] + _n_colinas.get_noise_2d(x, z) * float(gerador["colinas"])
	var reg := _n_regiao.get_noise_2d(x, z) * 0.5 + 0.5
	var a_m: float = gerador["area_montanhas"]
	var m := _n_mont.get_noise_2d(x, z) * 0.5 + 0.5
	h += m * m * m * float(gerador["montanhas"]) * smoothstep(a_m, a_m + 0.25, reg)
	h += _n_det.get_noise_2d(x, z) * float(gerador["detalhe"])
	return lerpf(-22.0, h, terra)


## Alturas de base de um pedaço inteiro (com cache).
func _base(c: Vector2i) -> PackedFloat32Array:
	_mutex.lock()
	var tem := _cache.has(c)
	var r: PackedFloat32Array
	if tem:
		r = _cache[c]
	_mutex.unlock()
	if tem:
		return r
	r = PackedFloat32Array()
	r.resize(RES * RES)
	var x0 := c.x * PEDACO
	var z0 := c.y * PEDACO
	for j in RES:
		for i in RES:
			r[j * RES + i] = altura_base(x0 + i, z0 + j)
	_mutex.lock()
	if _cache.size() > 1500:
		_cache.clear()
	_cache[c] = r
	_mutex.unlock()
	return r


## Altura de um vértice da grade de 1 m (com as edições).
func altura_vertice(vx: int, vz: int) -> float:
	var c := Vector2i(clampi(vx / PEDACO, 0, pedacos - 1), clampi(vz / PEDACO, 0, pedacos - 1))
	if vx < 0 or vz < 0 or vx > tamanho or vz > tamanho:
		return altura_base(vx, vz)
	var i := vx - c.x * PEDACO
	var j := vz - c.y * PEDACO
	var b := _base(c)
	var h := b[j * RES + i]
	_mutex.lock()
	var e: Variant = edicoes.get(c)
	_mutex.unlock()
	if e != null:
		h += (e as PackedFloat32Array)[j * RES + i]
	return h


## Altura em qualquer ponto (interpolada na grade, igual ao chão desenhado).
func altura(x: float, z: float) -> float:
	var fx := floorf(x)
	var fz := floorf(z)
	var tx := x - fx
	var tz := z - fz
	var ix := int(fx)
	var iz := int(fz)
	var h00 := altura_vertice(ix, iz)
	var h10 := altura_vertice(ix + 1, iz)
	var h01 := altura_vertice(ix, iz + 1)
	var h11 := altura_vertice(ix + 1, iz + 1)
	# mesma diagonal dos triângulos da malha
	if tx + tz <= 1.0:
		return h00 + (h10 - h00) * tx + (h01 - h00) * tz
	return h11 + (h01 - h11) * (1.0 - tx) + (h10 - h11) * (1.0 - tz)


func normal(x: float, z: float) -> Vector3:
	var e := 1.0
	var hl := altura(x - e, z)
	var hr := altura(x + e, z)
	var hd := altura(x, z - e)
	var hu := altura(x, z + e)
	return Vector3(hl - hr, 2.0 * e, hd - hu).normalized()


## Inclinação 0 (plano) .. 1 (parede).
func inclinacao(x: float, z: float) -> float:
	return 1.0 - normal(x, z).y


## Grade de alturas de um pedaço num passo (1, 2, 4, 8…), com uma borda extra
## de 1 passo em volta (para as normais). Tamanho (n+2)², n = 64/passo + 1.
func grade(c: Vector2i, passo: int) -> PackedFloat32Array:
	var n := PEDACO / passo + 1
	var r := PackedFloat32Array()
	r.resize((n + 2) * (n + 2))
	var x0 := c.x * PEDACO
	var z0 := c.y * PEDACO
	for j in n + 2:
		for i in n + 2:
			var vx := x0 + (i - 1) * passo
			var vz := z0 + (j - 1) * passo
			r[j * (n + 2) + i] = altura_vertice(vx, vz)
	return r


func dentro(x: float, z: float) -> bool:
	return x >= 0.0 and z >= 0.0 and x <= tamanho and z <= tamanho


func pedaco_de(x: float, z: float) -> Vector2i:
	return Vector2i(clampi(int(floorf(x / PEDACO)), 0, pedacos - 1), clampi(int(floorf(z / PEDACO)), 0, pedacos - 1))


# ---------------------------------------------------------------- biomas

func definir_biomas(lista: Array) -> void:
	var ordem := lista.duplicate()
	ordem.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a.get("ordem", 99)) < int(b.get("ordem", 99)))
	var idx := {}
	var cores: Array = []
	for i in ordem.size():
		var b: Dictionary = ordem[i]
		idx[str(b["id"])] = i
		cores.append(Color.html(str(b.get("grama", "5c8a45"))).srgb_to_linear())
	_mutex.lock()
	biomas = ordem
	_idx_bioma = idx
	_cores_bioma = cores
	_mutex.unlock()
	versao += 1


## Temperatura e umidade (0 a 1) num ponto.
func clima_em(x: float, z: float, h := INF) -> Vector2:
	if h == INF:
		h = altura(x, z)
	var v := float(gerador.get("variacao_clima", 0.3)) * 1.6
	var t := float(gerador.get("temperatura", 0.55)) + _n_temp.get_noise_2d(x, z) * v
	t -= maxf(0.0, h - nivel_mar - 8.0) * float(gerador.get("frio_altitude", 0.004))
	var u := float(gerador.get("umidade", 0.5)) + _n_umid.get_noise_2d(x, z) * v
	return Vector2(clampf(t, 0.0, 1.0), clampf(u, 0.0, 1.0))


static func _fora(v: float, faixa: Variant) -> float:
	if not faixa is Array or (faixa as Array).size() < 2:
		return 0.0
	var a := float(faixa[0])
	var b := float(faixa[1])
	return maxf(0.0, a - v) + maxf(0.0, v - b)


## Quanto de cada bioma o clima escolhe num ponto (soma 1, mistura nas bordas).
func pesos_naturais(x: float, z: float, h: float) -> PackedFloat32Array:
	var bs := biomas
	var w := PackedFloat32Array()
	w.resize(bs.size())
	if bs.is_empty():
		return w
	var c := clima_em(x, z, h)
	var l := maxf(0.005, float(gerador.get("transicao", 0.05)))
	var soma := 0.0
	var melhor := -1
	var melhor_d := INF
	for i in bs.size():
		var b: Dictionary = bs[i]
		if bool(b.get("so_pintado", false)):
			continue
		var d := _fora(c.x, b.get("temperatura", [0, 1])) + _fora(c.y, b.get("umidade", [0, 1]))
		if b.has("altitude"):
			d += _fora(h - nivel_mar, b["altitude"]) / 40.0
		var p := exp(-(d / l) * (d / l)) * float(b.get("prioridade", 1.0))
		w[i] = p
		soma += p
		if d < melhor_d:
			melhor_d = d
			melhor = i
	if soma < 0.000001:
		if melhor >= 0:
			w[melhor] = 1.0
		return w
	for i in w.size():
		w[i] /= soma
	return w


func _celula_bioma(gx: int, gz: int) -> int:
	var por := PEDACO / GRADE_BIOMA
	var c := Vector2i(clampi(gx / por, 0, pedacos - 1), clampi(gz / por, 0, pedacos - 1))
	_mutex.lock()
	var arr: Variant = mapa_bioma.get(c)
	_mutex.unlock()
	if arr == null:
		return 0
	var i := gx - c.x * por
	var j := gz - c.y * por
	if i < 0 or j < 0 or i >= RB or j >= RB:
		return 0
	return (arr as PackedByteArray)[j * RB + i]


## Índice do bioma pintado numa célula (ou -1 se ali vale o clima).
func _indice_pintado(v: int) -> int:
	if v <= 0 or v > ids_pintados.size():
		return -1
	return int(_idx_bioma.get(ids_pintados[v - 1], -1))


## Pesos de cada bioma num ponto, com o que foi pintado (mistura de 4 m).
func pesos_bioma(x: float, z: float, h := INF) -> PackedFloat32Array:
	if h == INF:
		h = altura(x, z)
	if mapa_bioma.is_empty():
		return pesos_naturais(x, z, h)
	var gx0 := floori(x / GRADE_BIOMA)
	var gz0 := floori(z / GRADE_BIOMA)
	var fx := x / GRADE_BIOMA - gx0
	var fz := z / GRADE_BIOMA - gz0
	var w := PackedFloat32Array()
	w.resize(biomas.size())
	var natural := 0.0
	var cantos := [[0, 0, (1.0 - fx) * (1.0 - fz)], [1, 0, fx * (1.0 - fz)], [0, 1, (1.0 - fx) * fz], [1, 1, fx * fz]]
	for k: Array in cantos:
		var idx := _indice_pintado(_celula_bioma(gx0 + int(k[0]), gz0 + int(k[1])))
		if idx < 0 or idx >= w.size():
			natural += float(k[2])
		else:
			w[idx] += float(k[2])
	if natural > 0.0001:
		var wn := pesos_naturais(x, z, h)
		for i in w.size():
			w[i] += wn[i] * natural
	return w


## [r, g, b da grama (linear), terra, pedra, areia, neve, densidade] misturados.
func mistura_de_pesos(w: PackedFloat32Array) -> PackedFloat32Array:
	var r := PackedFloat32Array([0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0])
	var bs := biomas
	var cores := _cores_bioma
	if bs.is_empty() or w.size() != bs.size():
		var g := Color("5c8a45").srgb_to_linear()
		return PackedFloat32Array([g.r, g.g, g.b, 0.0, 0.0, 0.0, 0.0, 1.0])
	for i in bs.size():
		var p := w[i]
		if p < 0.001:
			continue
		var b: Dictionary = bs[i]
		var cor: Color = cores[i]
		r[0] += cor.r * p
		r[1] += cor.g * p
		r[2] += cor.b * p
		var solo: Dictionary = b.get("solo", {})
		r[3] += float(solo.get("terra", 0.0)) * p
		r[4] += float(solo.get("pedra", 0.0)) * p
		r[5] += float(solo.get("areia", 0.0)) * p
		r[6] += float(solo.get("neve", 0.0)) * p
		r[7] += float(b.get("densidade", 1.0)) * p
	return r


func mistura_bioma(x: float, z: float, h := INF) -> PackedFloat32Array:
	return mistura_de_pesos(pesos_bioma(x, z, h))


## O bioma que mais pesa num ponto (definição), ou {} se não houver biomas.
func bioma_em(x: float, z: float) -> Dictionary:
	var w := pesos_bioma(x, z)
	var melhor := -1
	var mp := -1.0
	for i in w.size():
		if w[i] > mp:
			mp = w[i]
			melhor = i
	return biomas[melhor] if melhor >= 0 else {}


## Escolhe um bioma pelos pesos (sorte de 0 a 1): bordas viram mistura salpicada.
func sortear_bioma(w: PackedFloat32Array, sorte: float) -> Dictionary:
	var acc := 0.0
	for i in w.size():
		acc += w[i]
		if sorte <= acc:
			return biomas[i]
	return biomas[biomas.size() - 1] if not biomas.is_empty() else {}


## Pinta o bioma de uma célula de 4 m (id vazio = volta ao do clima).
## Devolve o valor que estava (para desfazer).
func pintar_bioma(gx: int, gz: int, id: String) -> int:
	var v := 0
	if id != "":
		var k := ids_pintados.find(id)
		if k < 0:
			ids_pintados.append(id)
			k = ids_pintados.size() - 1
		v = k + 1
	return por_celula_bioma(gx, gz, v)


func por_celula_bioma(gx: int, gz: int, v: int) -> int:
	var por := PEDACO / GRADE_BIOMA
	var antes := _celula_bioma(gx, gz)
	if gx < 0 or gz < 0 or gx > pedacos * por or gz > pedacos * por:
		return antes
	var cxs := [gx / por]
	if gx % por == 0 and gx > 0:
		cxs.append(gx / por - 1)
	var czs := [gz / por]
	if gz % por == 0 and gz > 0:
		czs.append(gz / por - 1)
	_mutex.lock()
	for cx: int in cxs:
		for cz: int in czs:
			if cx >= pedacos or cz >= pedacos:
				continue
			var c := Vector2i(cx, cz)
			if not mapa_bioma.has(c):
				if v == 0:
					continue
				var novo := PackedByteArray()
				novo.resize(RB * RB)
				mapa_bioma[c] = novo
			var arr: PackedByteArray = mapa_bioma[c]
			arr[(gz - cz * por) * RB + (gx - cx * por)] = v
			mapa_bioma[c] = arr
	_mutex.unlock()
	versao += 1
	return antes


# ---------------------------------------------------------------- pintura

## Pintura automática do gerador num vértice: [terra, pedra, areia, neve] de 0 a 1.
func pintura_base(x: float, z: float, h: float, inc: float, mistura := PackedFloat32Array()) -> PackedFloat32Array:
	if mistura.is_empty():
		mistura = mistura_bioma(x, z, h)
	var p := PackedFloat32Array([0.0, 0.0, 0.0, 0.0])
	p[2] = clampf(1.0 - (h - nivel_mar - 0.6) / 1.6, 0.0, 1.0)
	p[3] = clampf((h - 95.0) / 18.0, 0.0, 1.0) * clampf(1.0 - inc * 2.5, 0.0, 1.0)
	var mancha := _n_mancha.get_noise_2d(x, z)
	p[0] = clampf((mancha - 0.32) * 3.0, 0.0, 0.85) * (1.0 - p[2])
	p[1] = clampf((inc - 0.28) * 4.0, 0.0, 1.0)
	for ch in CANAIS:
		p[ch] = clampf(p[ch] + mistura[3 + ch], 0.0, 1.0)
	return p


## Pintura final de um vértice (gerador + o que o criador pintou): 8 valores,
## os 4 da primeira camada e os 4 da segunda (lama, cascalho, musgo, cinzas).
func pintura_vertice(vx: int, vz: int, h: float, inc: float, mistura := PackedFloat32Array()) -> PackedFloat32Array:
	var p := pintura_base(vx, vz, h, inc, mistura)
	p.resize(CANAIS + CANAIS2)
	var c := Vector2i(clampi(vx / PEDACO, 0, pedacos - 1), clampi(vz / PEDACO, 0, pedacos - 1))
	_mutex.lock()
	var pp: Variant = pintura.get(c)
	var pp2: Variant = pintura2.get(c)
	_mutex.unlock()
	var i := vx - c.x * PEDACO
	var j := vz - c.y * PEDACO
	if i < 0 or j < 0 or i >= RES or j >= RES:
		return p
	if pp != null:
		var arr: PackedByteArray = pp
		var k := (j * RES + i) * CANAIS
		for ch in CANAIS:
			p[ch] = clampf(p[ch] + arr.decode_s8(k + ch) / 127.0, 0.0, 1.0)
	if pp2 != null:
		var arr2: PackedByteArray = pp2
		var k2 := (j * RES + i) * CANAIS2
		for ch2 in CANAIS2:
			p[CANAIS + ch2] = clampf(arr2.decode_s8(k2 + ch2) / 127.0, 0.0, 1.0)
	return p


## O material do chão que mais aparece num ponto: "grama", "terra", "pedra", "areia" ou "neve".
func material_em(x: float, z: float) -> String:
	var h := altura(x, z)
	var p := pintura_vertice(int(roundf(x)), int(roundf(z)), h, inclinacao(x, z))
	var melhor := "grama"
	var mv := 0.5
	for ch in CANAIS + CANAIS2:
		if p[ch] > mv:
			mv = p[ch]
			melhor = NOMES_CANAIS[ch]
	return melhor


# ---------------------------------------------------------------- edição

## Muda a altura de um vértice (soma), mantendo os pedaços vizinhos iguais na borda.
func somar_altura(vx: int, vz: int, dh: float) -> void:
	for c: Vector2i in _pedacos_do_vertice(vx, vz):
		var i := vx - c.x * PEDACO
		var j := vz - c.y * PEDACO
		_mutex.lock()
		if not edicoes.has(c):
			var novo := PackedFloat32Array()
			novo.resize(RES * RES)
			edicoes[c] = novo
		var e: PackedFloat32Array = edicoes[c]
		e[j * RES + i] += dh
		edicoes[c] = e
		sujos[c] = true
		_mutex.unlock()
	versao += 1


## O que foi pintado num vértice por cima do gerador (8 canais; os 4
## primeiros são diferenças com sinal, os 4 da segunda camada são o valor).
func pintura_guardada(vx: int, vz: int) -> PackedFloat32Array:
	var r := PackedFloat32Array()
	r.resize(CANAIS + CANAIS2)
	var c := Vector2i(clampi(vx / PEDACO, 0, pedacos - 1), clampi(vz / PEDACO, 0, pedacos - 1))
	var i := vx - c.x * PEDACO
	var j := vz - c.y * PEDACO
	if i < 0 or j < 0 or i >= RES or j >= RES:
		return r
	_mutex.lock()
	var pp: Variant = pintura.get(c)
	var pp2: Variant = pintura2.get(c)
	_mutex.unlock()
	if pp != null:
		for ch in CANAIS:
			r[ch] = (pp as PackedByteArray).decode_s8((j * RES + i) * CANAIS + ch) / 127.0
	if pp2 != null:
		for ch2 in CANAIS2:
			r[CANAIS + ch2] = (pp2 as PackedByteArray).decode_s8((j * RES + i) * CANAIS2 + ch2) / 127.0
	return r


func somar_pintura(vx: int, vz: int, canal: int, valor: float) -> void:
	var camada := pintura if canal < CANAIS else pintura2
	var n := CANAIS if canal < CANAIS else CANAIS2
	var ch := canal if canal < CANAIS else canal - CANAIS
	for c: Vector2i in _pedacos_do_vertice(vx, vz):
		var i := vx - c.x * PEDACO
		var j := vz - c.y * PEDACO
		_mutex.lock()
		if not camada.has(c):
			var novo := PackedByteArray()
			novo.resize(RES * RES * n)
			camada[c] = novo
		var arr: PackedByteArray = camada[c]
		var k := (j * RES + i) * n + ch
		arr.encode_s8(k, clampi(arr.decode_s8(k) + int(valor * 127.0), -127, 127))
		camada[c] = arr
		sujos[c] = true
		_mutex.unlock()
	versao += 1


func _pedacos_do_vertice(vx: int, vz: int) -> Array:
	var r: Array = []
	if vx < 0 or vz < 0 or vx > tamanho or vz > tamanho:
		return r
	var cxs := [vx / PEDACO]
	if vx % PEDACO == 0 and vx > 0:
		cxs.append(vx / PEDACO - 1)
	var czs := [vz / PEDACO]
	if vz % PEDACO == 0 and vz > 0:
		czs.append(vz / PEDACO - 1)
	for cx: int in cxs:
		for cz: int in czs:
			if cx < pedacos and cz < pedacos:
				r.append(Vector2i(cx, cz))
	return r


# ---------------------------------------------------------------- disco

func salvar(pasta: String) -> void:
	DirAccess.make_dir_recursive_absolute(pasta)
	var ajustes := {"gerador": gerador, "nivel_mar": nivel_mar, "biomas_pintados": ids_pintados}
	Projeto.salvar_json_atomico(pasta.path_join("terreno.json"), ajustes)
	var bb := PackedByteArray()
	_mutex.lock()
	for c: Vector2i in mapa_bioma:
		var cab := PackedByteArray()
		cab.resize(4)
		cab.encode_u16(0, c.x)
		cab.encode_u16(2, c.y)
		bb.append_array(cab)
		bb.append_array(mapa_bioma[c])
	_mutex.unlock()
	var arq_b := pasta.path_join("biomas.bin")
	if bb.is_empty():
		if FileAccess.file_exists(arq_b):
			DirAccess.remove_absolute(arq_b)
	else:
		Projeto.salvar_bytes_atomico(arq_b, bb.compress(FileAccess.COMPRESSION_GZIP))
	_mutex.lock()
	var lista := sujos.keys()
	sujos.clear()
	_mutex.unlock()
	for c: Vector2i in lista:
		var arq := pasta.path_join("p_%d_%d.bin" % [c.x, c.y])
		var buf := PackedByteArray()
		var e: Variant = edicoes.get(c)
		var p: Variant = pintura.get(c)
		var temp := (e as PackedFloat32Array).to_byte_array() if e != null else PackedByteArray()
		buf.resize(8)
		buf.encode_u32(0, temp.size())
		var pb: PackedByteArray = p if p != null else PackedByteArray()
		buf.encode_u32(4, pb.size())
		buf.append_array(temp)
		buf.append_array(pb)
		Projeto.salvar_bytes_atomico(arq, buf.compress(FileAccess.COMPRESSION_GZIP))
		# segunda camada num arquivo à parte (os saves antigos continuam iguais)
		var arq2 := pasta.path_join("q_%d_%d.bin" % [c.x, c.y])
		var p2: Variant = pintura2.get(c)
		if p2 != null:
			Projeto.salvar_bytes_atomico(arq2, (p2 as PackedByteArray).compress(FileAccess.COMPRESSION_GZIP))
		elif FileAccess.file_exists(arq2):
			DirAccess.remove_absolute(arq2)


func carregar(pasta: String) -> void:
	var aj: Variant = Projeto.ler_json(pasta.path_join("terreno.json"), {})
	if aj is Dictionary:
		var a: Dictionary = aj
		if a.has("gerador"):
			for k: String in a["gerador"]:
				gerador[k] = a["gerador"][k]
		nivel_mar = float(a.get("nivel_mar", nivel_mar))
		ids_pintados = (a.get("biomas_pintados", []) as Array).duplicate()
	_mutex.lock()
	edicoes.clear()
	pintura.clear()
	pintura2.clear()
	mapa_bioma.clear()
	_cache.clear()
	_mutex.unlock()
	var arq_b := pasta.path_join("biomas.bin")
	if FileAccess.file_exists(arq_b):
		var bb := FileAccess.get_file_as_bytes(arq_b).decompress_dynamic(-1, FileAccess.COMPRESSION_GZIP)
		var k := 0
		while k + 4 + RB * RB <= bb.size():
			mapa_bioma[Vector2i(bb.decode_u16(k), bb.decode_u16(k + 2))] = bb.slice(k + 4, k + 4 + RB * RB)
			k += 4 + RB * RB
	var d := DirAccess.open(pasta)
	if d == null:
		return
	for arq in d.get_files():
		if arq.begins_with("q_") and arq.ends_with(".bin"):
			var partes2 := arq.trim_prefix("q_").trim_suffix(".bin").split("_")
			if partes2.size() == 2:
				var b2 := FileAccess.get_file_as_bytes(pasta.path_join(arq)).decompress_dynamic(-1, FileAccess.COMPRESSION_GZIP)
				if b2.size() == RES * RES * CANAIS2:
					pintura2[Vector2i(int(partes2[0]), int(partes2[1]))] = b2
			continue
		if not (arq.begins_with("p_") and arq.ends_with(".bin")):
			continue
		var partes := arq.trim_prefix("p_").trim_suffix(".bin").split("_")
		if partes.size() != 2:
			continue
		var c := Vector2i(int(partes[0]), int(partes[1]))
		var bruto := FileAccess.get_file_as_bytes(pasta.path_join(arq))
		var buf := bruto.decompress_dynamic(-1, FileAccess.COMPRESSION_GZIP)
		if buf.size() < 8:
			continue
		var ne := buf.decode_u32(0)
		var np := buf.decode_u32(4)
		if ne > 0:
			edicoes[c] = buf.slice(8, 8 + ne).to_float32_array()
		if np > 0:
			pintura[c] = buf.slice(8 + ne, 8 + ne + np)
	versao += 1


## Um bom lugar para nascer: perto do centro, em terra firme e plana.
func ponto_inicial() -> Vector3:
	var meio := tamanho * 0.5
	for r in range(0, int(meio * 0.7), 24):
		for k in 16:
			var ang := k * TAU / 16.0
			var x := meio + cos(ang) * r
			var z := meio + sin(ang) * r
			var h := altura(x, z)
			if h > nivel_mar + 3.0 and h < 45.0 and inclinacao(x, z) < 0.12:
				return Vector3(x, h, z)
	return Vector3(meio, altura(meio, meio), meio)
