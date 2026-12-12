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
}

var edicoes := {}   # Vector2i -> PackedFloat32Array (RES*RES) diferenças de altura
var pintura := {}   # Vector2i -> PackedByteArray (RES*RES*CANAIS) diferenças de pintura (com sinal)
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
	var terra := 1.0 - smoothstep(costa, minf(1.0, costa + 0.16), borda)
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


# ---------------------------------------------------------------- pintura

## Pintura automática do gerador num vértice: [terra, pedra, areia, neve] de 0 a 1.
func pintura_base(x: float, z: float, h: float, inc: float) -> PackedFloat32Array:
	var p := PackedFloat32Array([0.0, 0.0, 0.0, 0.0])
	p[2] = clampf(1.0 - (h - nivel_mar - 0.6) / 1.6, 0.0, 1.0)
	p[3] = clampf((h - 95.0) / 18.0, 0.0, 1.0) * clampf(1.0 - inc * 2.5, 0.0, 1.0)
	var mancha := _n_mancha.get_noise_2d(x, z)
	p[0] = clampf((mancha - 0.32) * 3.0, 0.0, 0.85) * (1.0 - p[2])
	p[1] = clampf((inc - 0.28) * 4.0, 0.0, 1.0)
	return p


## Pintura final de um vértice (gerador + o que o criador pintou).
func pintura_vertice(vx: int, vz: int, h: float, inc: float) -> PackedFloat32Array:
	var p := pintura_base(vx, vz, h, inc)
	var c := Vector2i(clampi(vx / PEDACO, 0, pedacos - 1), clampi(vz / PEDACO, 0, pedacos - 1))
	_mutex.lock()
	var pp: Variant = pintura.get(c)
	_mutex.unlock()
	if pp != null:
		var i := vx - c.x * PEDACO
		var j := vz - c.y * PEDACO
		if i >= 0 and j >= 0 and i < RES and j < RES:
			var arr: PackedByteArray = pp
			var k := (j * RES + i) * CANAIS
			for ch in CANAIS:
				p[ch] = clampf(p[ch] + arr.decode_s8(k + ch) / 127.0, 0.0, 1.0)
	return p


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


func somar_pintura(vx: int, vz: int, canal: int, valor: float) -> void:
	for c: Vector2i in _pedacos_do_vertice(vx, vz):
		var i := vx - c.x * PEDACO
		var j := vz - c.y * PEDACO
		_mutex.lock()
		if not pintura.has(c):
			var novo := PackedByteArray()
			novo.resize(RES * RES * CANAIS)
			pintura[c] = novo
		var arr: PackedByteArray = pintura[c]
		var k := (j * RES + i) * CANAIS + canal
		arr.encode_s8(k, clampi(arr.decode_s8(k) + int(valor * 127.0), -127, 127))
		pintura[c] = arr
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
	var ajustes := {"gerador": gerador, "nivel_mar": nivel_mar}
	Projeto.salvar_json_atomico(pasta.path_join("terreno.json"), ajustes)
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


func carregar(pasta: String) -> void:
	var aj: Variant = Projeto.ler_json(pasta.path_join("terreno.json"), {})
	if aj is Dictionary:
		var a: Dictionary = aj
		if a.has("gerador"):
			for k: String in a["gerador"]:
				gerador[k] = a["gerador"][k]
		nivel_mar = float(a.get("nivel_mar", nivel_mar))
	_mutex.lock()
	edicoes.clear()
	pintura.clear()
	_cache.clear()
	_mutex.unlock()
	var d := DirAccess.open(pasta)
	if d == null:
		return
	for arq in d.get_files():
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
