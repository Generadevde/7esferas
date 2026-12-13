class_name Perfil
extends RefCounted
## Medidor de tempo por parte do jogo (1.5, para achar as travadas). Desligado
## por padrão; ligado (ferramentas/roteiros/desempenho15.gd ou o painel F3),
## soma quantos ms cada parte gastou no quadro.
##   var t := Perfil.t0()
##   ...
##   Perfil.soma("populacao", t)

static var ligado := false
static var quadro := {}      # nome -> ms neste quadro


static func t0() -> int:
	return Time.get_ticks_usec() if ligado else 0


static func soma(nome: String, desde: int) -> void:
	if not ligado or desde == 0:
		return
	quadro[nome] = float(quadro.get(nome, 0.0)) + (Time.get_ticks_usec() - desde) / 1000.0


## Pega o que foi medido e zera para o próximo quadro.
static func colher() -> Dictionary:
	var r := quadro
	quadro = {}
	return r
