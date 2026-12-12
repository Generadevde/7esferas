class_name Exploracao
extends Node
## O que o jogador já viu do mundo, em quadradinhos de 32 m. O mapa do mundo
## só mostra o que foi explorado; o resto fica coberto. Fica salvo junto do
## mundo (mundo/explorado.bin) e é o mesmo para todas as vidas do jogador.

const CELULA := 32.0
const RAIO := 110.0      # quanto a pessoa enxerga em volta para o mapa

signal revelou

var lado := 0
var celulas := PackedByteArray()
var alvo: Node3D
var _t := 0.0
var _abertas := 0


func _init(tamanho_mundo: int) -> void:
	name = "Exploracao"
	lado = int(ceil(tamanho_mundo / CELULA))
	celulas.resize(lado * lado)
	celulas.fill(0)


func carregar(arq: String) -> void:
	if not FileAccess.file_exists(arq):
		return
	var b := FileAccess.get_file_as_bytes(arq)
	if b.is_empty():
		return
	var d := b.decompress_dynamic(-1, FileAccess.COMPRESSION_GZIP)
	if d.size() == celulas.size():
		celulas = d
		_abertas = 0
		for v in celulas:
			if v > 0:
				_abertas += 1


func salvar(arq: String) -> void:
	Projeto.salvar_bytes_atomico(arq, celulas.compress(FileAccess.COMPRESSION_GZIP))


func _process(delta: float) -> void:
	_t -= delta
	if _t > 0.0 or alvo == null or not is_instance_valid(alvo):
		return
	_t = 0.4
	revelar(alvo.global_position, RAIO)


## Marca como visto tudo num raio em volta de um ponto.
func revelar(p: Vector3, raio: float) -> void:
	var cx := int(p.x / CELULA)
	var cz := int(p.z / CELULA)
	var r := int(ceil(raio / CELULA))
	var mudou := false
	for dz in range(-r, r + 1):
		for dx in range(-r, r + 1):
			var x := cx + dx
			var z := cz + dz
			if x < 0 or z < 0 or x >= lado or z >= lado:
				continue
			var centro := Vector2((x + 0.5) * CELULA, (z + 0.5) * CELULA)
			if centro.distance_to(Vector2(p.x, p.z)) > raio + CELULA * 0.5:
				continue
			var i := z * lado + x
			if celulas[i] == 0:
				celulas[i] = 255
				_abertas += 1
				mudou = true
	if mudou:
		revelou.emit()


func visto(x: float, z: float) -> bool:
	var cx := int(x / CELULA)
	var cz := int(z / CELULA)
	if cx < 0 or cz < 0 or cx >= lado or cz >= lado:
		return false
	return celulas[cz * lado + cx] > 0


## Fração do mundo já explorada (0..1).
func fracao() -> float:
	return float(_abertas) / maxf(1.0, float(celulas.size()))


## Imagem da névoa (branco = visto) para o mapa.
func imagem() -> Image:
	return Image.create_from_data(lado, lado, false, Image.FORMAT_L8, celulas)
