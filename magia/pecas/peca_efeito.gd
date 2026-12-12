class_name PecaEfeito
extends PecaMagia

const RUINS := ["queimadura", "veneno", "gelo", "atordoar", "fraqueza", "lentidao", "sangramento", "medo", "confuso",
	"controlado", "provocado", "sono", "silencio"]
## Efeito direto: cura, devolve energia ou põe um estado (bom ou ruim) em si
## mesmo, nos aliados perto ou em quem está na mira.


func comecar() -> void:
	var alvos: Array = []
	match str(p.get("alvo", "si")):
		"si":
			alvos = [inst.dono]
		"aliados_perto":
			alvos = inst.alvos_em_raio(inst.dono.global_position, inst.raio_efetivo(float(p.get("raio", 6.0))), "aliados", true)
		"alvo_mira":
			var a: Node3D = inst.alvo_mira
			if a == null or not is_instance_valid(a):
				var perto := inst.alvos_em_raio(inst.mira, 3.0)
				a = perto[0] if not perto.is_empty() else null
			if a:
				alvos = [a]
	var cura := float(p.get("cura", 0.0))
	var energia := float(p.get("energia", 0.0))
	var est := str(p.get("estado", ""))
	for al: Node3D in alvos:
		if not (al is Pessoa):
			continue
		var pa := al as Pessoa
		if cura > 0.0:
			inst.curar(pa, cura)
		if energia > 0.0:
			pa.atributos.energia = minf(pa.atributos.valor("energia_max"), pa.atributos.energia + energia)
		if bool(p.get("limpar", false)) and pa.estados:
			for e: String in pa.estados.ativos.keys():
				if e in PecaEfeito.RUINS:
					pa.estados.tirar(e)
		if est != "" and pa.estados:
			pa.estados.por(est, inst.dono, float(p.get("duracao", 8.0)))
		var atr := str(p.get("atributo", ""))
		if atr != "":
			var fonte := "efeito_%d_%d" % [inst.get_instance_id(), indice]
			pa.atributos.por_mod(fonte, atr, str(p.get("op", "multiplicar")), float(p.get("valor", 1.5)))
			var alvo_ref := pa
			pa.get_tree().create_timer(float(p.get("duracao", 8.0)), false).timeout.connect(func() -> void:
				if is_instance_valid(alvo_ref):
					alvo_ref.atributos.tirar_mod(fonte))
		acertou = true
		VisualMagia.coluna(pa.global_position, inst.cor2(p), 2.2, 0.5)
		var sobe := VisualMagia.particulas(24, 1.0, 0.12, inst.cor2(p).lerp(Color.WHITE, 0.4), Color(inst.cor(p), 0))
		sobe.one_shot = true
		sobe.explosiveness = 0.6
		sobe.direction = Vector3.UP
		sobe.spread = 15.0
		sobe.initial_velocity_min = 1.0
		sobe.initial_velocity_max = 3.0
		sobe.gravity = Vector3.ZERO
		sobe.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
		sobe.emission_sphere_radius = 0.6
		VisualMagia.raiz().add_child(sobe)
		sobe.global_position = pa.global_position + Vector3(0, 0.8, 0)
		sobe.emitting = true
		VisualMagia.sumir(sobe, 1.4)
	inst.som("nivel", inst.dono.global_position, -8.0, 1.2)
	var pe := pessoa()
	if pe:
		pe.corpo.tocar("magia_lancar", 0.06, 1.3, true)
	acabar({"pos": inst.dono.global_position + Vector3(0, 1.0, 0), "dir": ctx.get("dir", Vector3.FORWARD), "nucleo": nucleo_do_contexto(),
		"alvo": alvos[0] if not alvos.is_empty() else null, "acertou": acertou})
