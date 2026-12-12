class_name PecaMarcar
extends PecaMagia
## Marcar: põe a Marca em si, em quem está na mira, nos aliados perto ou no
## lugar. Quem carrega a marca usa as regras de MarcasPessoa (o mesmo para o
## jogador e para os NPCs).


func comecar() -> void:
	var alvos: Array = []
	match str(p.get("alvo", "si")):
		"si":
			alvos = [inst.dono]
		"alvo_mira":
			var a: Node3D = ctx.get("alvo") if ctx.get("alvo") != null and is_instance_valid(ctx.get("alvo")) else inst.alvo_mira
			if a == null or not is_instance_valid(a):
				var perto := inst.alvos_em_raio(inst.mira, 3.0, "todos", false)
				a = perto[0] if not perto.is_empty() else null
			if a:
				alvos = [a]
		"aliados_perto":
			for n: Node in inst.get_tree().get_nodes_in_group("pessoas"):
				var o := n as Pessoa
				if o.viva() and o.global_position.distance_to(inst.dono.global_position) <= float(p.get("raio_aliados", 6.0)):
					if o == inst.dono or not (inst.dono is Pessoa and (Relacoes.hostil(inst.dono as Pessoa, o) or Relacoes.hostil(o, inst.dono as Pessoa))):
						alvos.append(o)
		"lugar":
			var pos := inst.no_chao(inst.mira if str(p.get("origem", "")) in ["mira", "anterior"] else inst.dono.global_position)
			var ml := MarcaLugar.criar(inst.def, p, inst.dono, pos)
			VisualMagia.raiz().add_child(ml)
			acertou = true
	for a2: Node3D in alvos:
		if a2 is Pessoa and (a2 as Pessoa).marcas:
			(a2 as Pessoa).marcas.adicionar(inst.def, p, inst.dono)
			acertou = true
	var pe := pessoa()
	if pe:
		pe.corpo.tocar("magia_lancar", 0.08, 1.2, true)
	inst.som("nivel", inst.dono.global_position, -6.0, 0.8)
	acabar({"pos": inst.dono.global_position + Vector3(0, 1.0, 0), "dir": ctx.get("dir", Vector3.FORWARD), "nucleo": nucleo_do_contexto(),
		"alvo": alvos[0] if not alvos.is_empty() else null, "acertou": acertou})
