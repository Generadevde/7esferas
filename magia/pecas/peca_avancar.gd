class_name PecaAvancar
extends PecaMagia
## Avançar: leva quem lançou para a frente. Investida (corre muito rápido,
## acerta quem estiver no caminho) ou teleporte até a mira (com clarão na
## saída e na chegada).

var _dir := Vector3.FORWARD
var _falta := 0.0
var _atingidos := {}
var _rastro: RastroMagia


func comecar() -> void:
	var o := inst.origem(p, ctx)
	_dir = o["dir"]
	_dir.y = 0
	_dir = _dir.normalized() if _dir.length() > 0.01 else -inst.dono.global_transform.basis.z
	var dist := float(p.get("distancia", 8.0))
	var pe := pessoa()
	if str(p.get("modo", "investida")) == "teleporte":
		var de := inst.dono.global_position
		var alvo := inst.mira
		var plano := Vector3(alvo.x - de.x, 0, alvo.z - de.z)
		if plano.length() > dist:
			plano = plano.normalized() * dist
		var para := inst.no_chao(de + plano)
		VisualMagia.coluna(de, inst.cor(p), 2.6, 0.45)
		inst.dono.global_position = para + Vector3(0, 0.1, 0)
		VisualMagia.coluna(para, inst.cor2(p), 2.6, 0.45)
		VisualMagia.anel_chao(para, 2.5, inst.cor2(p), 0.4)
		inst.som("esquiva", para, 0.0, 0.7)
		if pe:
			pe.velocity = Vector3.ZERO
		_acertar_perto(para, 1.6)
		acabar({"pos": para + Vector3(0, 1.0, 0), "dir": _dir, "nucleo": null, "alvo": null, "acertou": acertou})
		return
	_falta = dist
	if pe:
		pe.invencivel = true
		pe.corpo.tocar("rolar", 0.05, 1.6, true)
		pe.entrar_acao()
	_rastro = RastroMagia.criar(inst.dono, inst.cor2(p), 0.5, 0.25)
	VisualMagia.raiz().add_child(_rastro)
	inst.som("esquiva", inst.dono.global_position, 2.0, 0.8)
	VisualMagia.anel_chao(inst.dono.global_position, 2.0, inst.cor(p), 0.3)


func processar(dt: float) -> void:
	t += dt
	var passo := minf(_falta, 34.0 * dt)
	var pe := pessoa()
	if pe:
		pe.empurrar_se(_dir * passo)
	else:
		inst.dono.global_position += _dir * passo
	_falta -= passo
	_acertar_perto(inst.dono.global_position + Vector3(0, 0.9, 0), 1.3)
	if _falta <= 0.01 or t > 1.0:
		if pe:
			pe.invencivel = false
			pe.sair_acao()
		var fim := inst.dono.global_position
		VFX.poeira(fim, 0.7)
		acabar({"pos": fim + Vector3(0, 1.0, 0), "dir": _dir, "nucleo": null, "alvo": null, "acertou": acertou})


func _acertar_perto(pos: Vector3, r: float) -> void:
	var dano := float(p.get("dano", 0.0))
	if dano <= 0.0:
		return
	for al: Node3D in inst.alvos_em_raio(pos, r):
		if _atingidos.has(al.get_instance_id()):
			continue
		_atingidos[al.get_instance_id()] = true
		if inst.acertar(al, dano, _dir, float(p.get("empurrao", 4.0)), p, al.global_position + Vector3(0, 0.9, 0)):
			acertou = true


func cancelar() -> void:
	var pe := pessoa()
	if pe:
		pe.invencivel = false
	terminou = true
