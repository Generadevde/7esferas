class_name PecaCorrente
extends PecaMagia
## Corrente: salta de alvo em alvo (os que ainda não foram atingidos), com o
## dano caindo a cada salto. Começa no alvo que a peça anterior acertou, ou
## no inimigo mais perto do ponto.

var _atual: Vector3
var _ultimo: Node3D
var _saltos := 0
var _t_salto := 0.0
var _atingidos := {}
var _dano := 0.0


func comecar() -> void:
	var o := inst.origem(p, ctx)
	_atual = o["pos"]
	_dano = float(p.get("dano", 14.0))
	var a: Variant = ctx.get("alvo")
	if a != null and is_instance_valid(a):
		_ultimo = a
		_atingidos[(a as Node).get_instance_id()] = true
		_atual = (a as Node3D).global_position + Vector3(0, 1.0, 0)
	var pe := pessoa()
	if pe and str(p.get("origem", "")) in ["mao", "olhos", "peito"]:
		pe.corpo.tocar("magia_lancar", 0.06, 1.4, true)


func processar(dt: float) -> void:
	t += dt
	_t_salto -= dt
	if _t_salto > 0.0:
		return
	_t_salto = 0.09
	if _saltos >= int(p.get("saltos", 4)):
		acabar({"pos": _atual, "dir": ctx.get("dir", Vector3.FORWARD), "nucleo": null, "alvo": _ultimo, "acertou": acertou})
		return
	var alcance := float(p.get("alcance_salto", 8.0)) * (2.0 if _saltos == 0 and _ultimo == null else 1.0)
	var proximo: Node3D = null
	var melhor := INF
	for al: Node3D in inst.alvos_em_raio(_atual, alcance):
		if _atingidos.has(al.get_instance_id()):
			continue
		var d := al.global_position.distance_to(_atual)
		if d < melhor:
			melhor = d
			proximo = al
	if proximo == null:
		acabar({"pos": _atual, "dir": ctx.get("dir", Vector3.FORWARD), "nucleo": nucleo_do_contexto(), "alvo": _ultimo, "acertou": acertou})
		return
	var destino := proximo.global_position + Vector3(0, 1.0, 0)
	VisualMagia.raio_eletrico(_atual, destino, inst.cor2(p), 0.3, 0.09 + 0.02 * brilho())
	VisualMagia.raio_eletrico(_atual, destino, inst.cor(p), 0.22, 0.05)
	inst.som("acerto", destino, -3.0, 1.8)
	var dir := (destino - _atual).normalized()
	if inst.acertar(proximo, _dano, dir, 1.5, p, destino):
		acertou = true
	_atingidos[proximo.get_instance_id()] = true
	_dano *= 1.0 - float(p.get("queda", 20.0)) / 100.0
	_atual = destino
	_ultimo = proximo
	_saltos += 1
