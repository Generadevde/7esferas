class_name ImagemMundo
extends RefCounted
## Desenha o mundo inteiro visto de cima, como um mapa pintado (relevo com
## sombra, água, areia, grama, pedra e neve). Roda numa thread quando o jogo
## começa; o mapa do mundo usa a imagem pronta.

const RES := 512

var imagem: Image
var _tarefa := -1
var _dados: DadosTerreno


func comecar(d: DadosTerreno) -> void:
	_dados = d
	_tarefa = WorkerThreadPool.add_task(_gerar, false, "mapa do mundo")


func pronta() -> bool:
	if imagem != null:
		return true
	if _tarefa >= 0 and WorkerThreadPool.is_task_completed(_tarefa):
		WorkerThreadPool.wait_for_task_completion(_tarefa)
		_tarefa = -1
	return imagem != null


## Espera terminar (quando a thread ainda está no meio).
func esperar() -> void:
	if _tarefa >= 0:
		WorkerThreadPool.wait_for_task_completion(_tarefa)
		_tarefa = -1


func _gerar() -> void:
	imagem = ImagemMundo.desenhar(_dados, RES)


static func desenhar(d: DadosTerreno, res: int) -> Image:
	var passo := float(d.tamanho) / res
	var alt := PackedFloat32Array()
	alt.resize(res * res)
	for j in res:
		for i in res:
			var x := (i + 0.5) * passo
			var z := (j + 0.5) * passo
			var c := d.pedaco_de(x, z)
			alt[j * res + i] = d.altura(x, z) if d.edicoes.has(c) else d.altura_base(x, z)
	var img := Image.create(res, res, false, Image.FORMAT_RGB8)
	var luz := Vector3(-0.6, 0.75, -0.45).normalized()
	var mar := d.nivel_mar
	var grama1 := Color("5f8f45")
	var grama2 := Color("86a356")
	var mato := Color("4c7a3a")
	var pedra := Color("8d8478")
	var neve := Color("eef0ec")
	var areia := Color("d8c693")
	var raso := Color("6fb0bd")
	var fundo := Color("21507a")
	for j in res:
		for i in res:
			var h := alt[j * res + i]
			var hl := alt[j * res + maxi(i - 1, 0)]
			var hr := alt[j * res + mini(i + 1, res - 1)]
			var hu := alt[maxi(j - 1, 0) * res + i]
			var hd := alt[mini(j + 1, res - 1) * res + i]
			var n := Vector3(hl - hr, 2.0 * passo, hu - hd).normalized()
			var inc := 1.0 - n.y
			var cor: Color
			if h < mar:
				var prof := clampf((mar - h) / 18.0, 0.0, 1.0)
				cor = raso.lerp(fundo, sqrt(prof))
				# borda da costa um pouco mais clara
				if maxf(maxf(hl, hr), maxf(hu, hd)) >= mar:
					cor = cor.lerp(Color("cfe6e0"), 0.35)
			else:
				var sobe := h - mar
				var t := clampf(sobe / 60.0, 0.0, 1.0)
				cor = mato.lerp(grama1, clampf(sobe / 8.0, 0.0, 1.0)).lerp(grama2, t * 0.7)
				cor = cor.lerp(areia, clampf(1.0 - sobe / 1.6, 0.0, 1.0))
				cor = cor.lerp(pedra, clampf((inc - 0.12) * 6.0, 0.0, 1.0) * 0.85)
				cor = cor.lerp(pedra, clampf((h - 70.0) / 25.0, 0.0, 1.0) * 0.6)
				cor = cor.lerp(neve, clampf((h - 95.0) / 14.0, 0.0, 1.0))
				var sombra := clampf(n.dot(luz), 0.0, 1.0)
				cor = cor * (0.62 + 0.55 * sombra)
				# curvas de nível bem leves (a cada 20 m)
				var nivel := fposmod(h, 20.0)
				if nivel < 0.9 and sobe > 3.0:
					cor = cor.darkened(0.12)
			cor.a = 1.0
			img.set_pixel(i, j, cor)
	return img
