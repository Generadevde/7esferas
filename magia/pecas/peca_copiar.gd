class_name PecaCopiar
extends PecaMagia
## Copiar: pega o poder de quem está na mira (a última função que ele usou;
## se não usou nenhuma, uma que ele sabe) e quem lançou pode usar por um
## tempo. Passado o tempo, esquece. Serve para jogador e NPC.


func comecar() -> void:
	var a: Node3D = ctx.get("alvo") if ctx.get("alvo") != null and is_instance_valid(ctx.get("alvo")) else inst.alvo_mira
	if a == null or not is_instance_valid(a):
		var perto := inst.alvos_em_raio(inst.mira, 3.0, "inimigos", false)
		a = perto[0] if not perto.is_empty() else null
	var pe := pessoa()
	var copiou := ""
	if a is Pessoa and pe and a != pe:
		var outro := a as Pessoa
		var mid := str(outro.ficha.get("ultima_magia", ""))
		var sabe: Array = outro.ficha.get("magias", [])
		if mid == "" and not sabe.is_empty():
			mid = str(sabe[randi() % sabe.size()])
		if mid != "" and Registro.existe("magias", mid) and not pe.conjurador.conhece(mid) and not bool(Registro.obter("magias", mid).get("global", false)):
			pe.conjurador.aprender(mid)
			var cs: Dictionary = pe.ficha.get("copias", {})
			cs[mid] = true
			pe.ficha["copias"] = cs
			copiou = mid
			acertou = true
			var dur := float(p.get("duracao", 30.0))
			pe.get_tree().create_timer(dur, false).timeout.connect(func() -> void:
				if is_instance_valid(pe) and (pe.ficha.get("copias", {}) as Dictionary).has(mid):
					pe.conjurador.esquecer(mid)
					(pe.ficha["copias"] as Dictionary).erase(mid)
					Barramento.emitir("copia_acabou", {"alvo": str(pe.ficha.get("id", "")), "magia": mid}))
			Barramento.emitir("copiou_poder", {"origem": str(pe.ficha.get("id", "")), "alvo": str(outro.ficha.get("id", "")), "magia": mid, "jogador": pe.eh_jogador})
			VisualMagia.coluna(pe.global_position, inst.cor2(p), 2.4, 0.6)
			VFX.faiscas(outro.global_position + Vector3(0, 1.2, 0), (pe.global_position - outro.global_position).normalized(), inst.cor(p), 20, 1.2)
	if pe:
		pe.corpo.tocar("magia_lancar", 0.08, 1.2, true)
	acabar({"pos": inst.dono.global_position + Vector3(0, 1.0, 0), "dir": ctx.get("dir", Vector3.FORWARD), "alvo": a, "acertou": acertou, "copiou": copiou})
