class_name PecaTrocar
extends PecaMagia
## Trocar lugar: quem lança e quem está na mira trocam de posição.


func comecar() -> void:
	var alvo: Node3D = inst.alvo_mira if inst.alvo_mira and is_instance_valid(inst.alvo_mira) else null
	if alvo == null:
		var perto := inst.alvos_em_raio(inst.mira, 3.0, "todos")
		alvo = perto[0] if not perto.is_empty() else null
	if alvo and alvo.global_position.distance_to(inst.dono.global_position) <= float(p.get("alcance", 30.0)):
		var pa := inst.dono.global_position
		var pb := alvo.global_position
		VisualMagia.coluna(pa, inst.cor2(p), 2.4, 0.4)
		VisualMagia.coluna(pb, inst.cor2(p), 2.4, 0.4)
		VisualMagia.raio_eletrico(pa + Vector3(0, 1, 0), pb + Vector3(0, 1, 0), inst.cor(p), 0.3, 0.06)
		inst.dono.global_position = pb
		alvo.global_position = pa
		inst.som("esquiva", pa, 0.0, 0.6)
		acertou = true
	acabar({"pos": inst.dono.global_position + Vector3(0, 1, 0), "dir": ctx.get("dir", Vector3.FORWARD), "nucleo": null, "alvo": alvo, "acertou": acertou})
