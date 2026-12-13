class_name PecaExplodir
extends PecaMagia
## Explodir: dano em área com queda pela distância, empurrão para fora (e
## para cima), tremor, cratera opcional e efeito global nas escalas grandes.
## Desfaz projéteis mais fracos que estejam dentro da explosão.


func comecar() -> void:
	var o := inst.origem(p, ctx)
	var pos: Vector3 = o["pos"]
	var raio := inst.raio_efetivo(float(p.get("raio", 4.0))) * inst.escala_fase()
	var n := nucleo_do_contexto()
	if n:
		n.desfazer(0.08)
	var chao := inst.altura_chao(pos)
	var perto_chao := pos.y - chao < raio * 0.9
	VisualMagia.explosao(pos, raio, preset(), inst.cor(p), inst.cor2(p), brilho(), perto_chao)
	inst.som("magia_explosao", pos, clampf(raio * 0.6 - 2.0, -4.0, 6.0), clampf(1.35 - raio * 0.05, 0.45, 1.3))
	inst.tremer(pos, float(p.get("tremor", 0.5)) * clampf(raio / 4.0, 0.4, 3.0), raio * 8.0 + 10.0)
	var forca_e := inst.forca(p)
	for q: Dictionary in InstanciaMagia.projeteis.duplicate():
		if q["inst"] != inst and q["vivo"] and (q["pos"] as Vector3).distance_to(pos) < raio and float(q["forca"]) < forca_e:
			PecaLancar.desfazer_projetil(q)
	var dano := float(p.get("dano", 25.0))
	var emp := float(p.get("empurrao", 8.0))
	var alvo_acertado: Node3D = null
	for a: Node3D in inst.alvos_em_raio(pos, raio + 0.5, "inimigos", bool(p.get("acerta_dono", false))):
		var c := a.global_position + Vector3(0, 0.9, 0)
		var d := c.distance_to(pos)
		var queda := clampf(1.0 - 0.55 * d / maxf(raio, 0.1), 0.35, 1.0)
		var dir := (c - pos)
		dir.y = 0
		dir = dir.normalized() if dir.length() > 0.05 else Vector3.FORWARD
		var b := PecaBarreira.protegendo(c, inst)
		if not b.is_empty():
			PecaBarreira.levar(b, dano * queda * inst.mult_dano(), c)
			continue
		var levantar := emp * 0.55 * queda if bool(p.get("levantar", true)) else 0.0
		if inst.acertar(a, dano * queda, dir, emp * queda, p, c, levantar):
			acertou = true
			alvo_acertado = a
	for b2: Dictionary in InstanciaMagia.barreiras:
		if b2["inst"] != inst and (b2["centro"] as Vector3).distance_to(pos) < raio + float(b2["raio"]):
			PecaBarreira.levar(b2, dano * 0.5 * inst.mult_dano(), pos)
	Destruicao.dano_area(inst.mundo, pos, raio, dano * inst.mult_dano(), Destruicao.tipo_da_magia(p), inst.dono)
	if perto_chao and float(p.get("cratera", 0.0)) > 0.0:
		inst.cratera(Vector3(pos.x, chao, pos.z), raio * 0.75, float(p.get("cratera", 0.0)))
	inst.efeito_global(pos, raio, inst.cor(p))
	ctx_saida = {"pos": pos, "dir": ctx.get("dir", Vector3.FORWARD), "nucleo": null, "alvo": alvo_acertado, "acertou": acertou}


func processar(dt: float) -> void:
	t += dt
	if t > 0.12:
		acabar(ctx_saida)
