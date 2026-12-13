class_name Orcamento
extends RefCounted
## Quanta gente (e bicho) com corpo cabe perto do jogador. Sem teto: o limite é
## o que o PC aguenta (REGRAS, "Gente e desempenho", como no New Begins).
##
## Cada corpo tem um peso — o quanto pesa no processador: perto e em luta pesa
## mais, longe (pensa e anima espaçado, anda sem física) pesa menos. O jogo
## olha os quadros por segundo: enquanto sobra e tem gente esperando corpo, a
## capacidade sobe; se os quadros caem abaixo do alvo, ela desce e quem está
## mais longe volta a viver só no registro (sem morrer, sem perder nada).

const MINIMO := 16.0
## Distâncias dos níveis de detalhe (m).
const DET1 := 35.0
const DET2 := 70.0

static var capacidade := 48.0
static var lod := true                # níveis de detalhe pela distância (os testes desligam)
static var travada := false          # testes e fotos fixam a capacidade
static var demanda := false          # tem gente esperando corpo
static var _t := 0.0
static var _abaixo := 0
static var _fps := 60.0
static var _ultimo_us := 0
static var uso_atual := 0.0


static func fps_alvo() -> float:
	return float(Config.graficos.get("fps_alvo", 60))


static func detalhe_para(dist: float) -> int:
	if not lod:
		return 0
	return 0 if dist < DET1 else (1 if dist < DET2 else 2)


static func peso(p: Pessoa) -> float:
	var w := 0.7 if p.eh_bicho() else 1.0
	if p.em_combate > 0.0:
		return w * 1.6
	return w * [1.0, 0.7, 0.45][clampi(p.detalhe, 0, 2)]


static func peso_estimado(dist: float, bicho := false) -> float:
	return (0.7 if bicho else 1.0) * [1.0, 0.7, 0.45][detalhe_para(dist)]


## Soma dos pesos de quem tem corpo agora.
static func uso(arvore: SceneTree) -> float:
	var s := 0.0
	for n: Node in arvore.get_nodes_in_group("pessoas"):
		var p := n as Pessoa
		if p and not p.eh_jogador and p.viva():
			s += peso(p)
	uso_atual = s
	return s


static func cabe(peso_novo: float) -> bool:
	return uso_atual + peso_novo <= capacidade


## Chamado a cada quadro (Populacao): mede os quadros por segundo de verdade e
## ajusta a capacidade uma vez por segundo.
static func quadro() -> void:
	var agora := Time.get_ticks_usec()
	if _ultimo_us == 0:
		_ultimo_us = agora
		return
	var dt := (agora - _ultimo_us) / 1000000.0
	_ultimo_us = agora
	if dt <= 0.0 or dt > 1.0:
		return
	_fps = lerpf(_fps, 1.0 / dt, 0.05)
	_t += dt
	if _t < 1.0 or travada:
		return
	_t = 0.0
	ajustar(_fps)


## Uma vez por segundo: sobe a capacidade se sobra e tem gente esperando;
## desce se os quadros caíram (na proporção, quando caem muito).
static func ajustar(fps_medido: float) -> void:
	_fps = fps_medido
	var alvo := fps_alvo()
	if _fps < alvo * 0.85:
		_abaixo += 1
		# muito abaixo: corta logo e na proporção; um pouco abaixo: 10% a cada 2 s
		if _abaixo >= 2 or _fps < alvo * 0.5:
			capacidade = maxf(MINIMO, minf(capacidade, uso_atual) * clampf(_fps / alvo, 0.5, 0.9))
			_abaixo = 0
	else:
		_abaixo = 0
		if demanda and _fps >= alvo * 0.95:
			capacidade += maxf(2.0, capacidade * 0.08)


static func fps() -> float:
	return _fps


## Os testes: capacidade fixa, sem níveis de detalhe e criando tudo de uma vez.
static func modo_teste() -> void:
	fixar(150.0)
	lod = false
	Populacao.limite_criar_ms = 1.0e9


## Para testes e fotos: capacidade fixa (−1 volta ao automático).
static func fixar(c: float) -> void:
	travada = c >= 0.0
	if travada:
		capacidade = c
