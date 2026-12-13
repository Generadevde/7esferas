class_name PecaTorre
extends PecaMagia
## Torre: ergue no chão uma torre que reforça um atributo de quem lançou e dos
## aliados perto. Cada torre a mais da mesma pessoa soma o reforço dela; há um
## máximo de torres por pessoa (a mais velha cai quando passa). A torre pode
## ser destruída. Ver TorreMagia.


func comecar() -> void:
	var o := inst.origem(p, ctx)
	var pos: Vector3 = o["pos"]
	# não vai mais longe que o alcance a partir de quem lança
	var de := inst.dono.global_position
	var h := Vector3(pos.x - de.x, 0, pos.z - de.z)
	var alc := float(p.get("alcance", 10.0))
	if h.length() > alc:
		pos = de + h.normalized() * alc
	pos = inst.no_chao(pos)
	# passou do máximo: a torre mais velha desta pessoa cai
	var minhas := TorreMagia.de(inst.dono)
	var mx := int(p.get("max_torres", 5))
	while minhas.size() >= mx and not minhas.is_empty():
		(minhas.pop_front() as TorreMagia).desmoronar(false)
	var t := TorreMagia.criar(inst.dono, p, inst.cor(p), inst.cor2(p), preset(), brilho())
	t.vida_max *= inst.maestria
	t.vida = t.vida_max
	VisualMagia.raiz().add_child(t)
	t.global_position = pos
	var pe := pessoa()
	if pe:
		pe.corpo.tocar("magia_lancar", 0.08, 1.0, true)
	acertou = true
	acabar({"pos": pos + Vector3(0, 1.0, 0), "dir": o["dir"], "alvo": ctx.get("alvo"), "acertou": true, "torre": t})
