class_name PecaAnular
extends PecaMagia
## Anular: desfaz magias dos outros na área que tenham força menor:
## projéteis, feixes, campos, zonas de tempo, gravidade, barreiras e (se
## pedir) marcas e estados ruins de quem está dentro.


func comecar() -> void:
	var o := inst.origem(p, ctx)
	var centro: Vector3 = o["pos"]
	var raio := inst.raio_efetivo(float(p.get("raio", 6.0)))
	var forca_a := inst.forca(p)
	var desfeitas := 0
	for q: Dictionary in InstanciaMagia.projeteis.duplicate():
		if q["inst"] != inst and q["vivo"] and (q["pos"] as Vector3).distance_to(centro) <= raio and float(q["forca"]) < forca_a:
			PecaLancar.desfazer_projetil(q)
			desfeitas += 1
	for f: Dictionary in InstanciaMagia.feixes.duplicate():
		if f["inst"] != inst and float(f["forca"]) < forca_a:
			var pts := Geometry3D.get_closest_point_to_segment(centro, f["a"], f["b"])
			if pts.distance_to(centro) <= raio:
				(f["peca"] as PecaMagia).cancelar()
				desfeitas += 1
	for b: Dictionary in InstanciaMagia.barreiras.duplicate():
		if b["inst"] != inst and (b["centro"] as Vector3).distance_to(centro) <= raio + float(b["raio"]) and float(b["vida"]) < forca_a * 10.0:
			PecaBarreira.quebrar(b)
			desfeitas += 1
	for outra: InstanciaMagia in InstanciaMagia.ativas_no_mundo.duplicate():
		if outra == inst or outra.acabou() or outra.forca_funcional >= forca_a:
			continue
		for pc: PecaMagia in outra._ativas.duplicate():
			var c: Variant = pc.get("centro")
			if c is Vector3 and (c as Vector3).distance_to(centro) <= raio:
				pc.cancelar()
				desfeitas += 1
	if bool(p.get("tira_marcas", false)):
		for a: Node3D in inst.alvos_em_raio(centro, raio, "todos", true):
			if a is Pessoa:
				var pe := a as Pessoa
				for m: Dictionary in pe.marcas.lista.duplicate():
					if str(m["criador"]) != InstanciaMagia._id(inst.dono):
						pe.marcas.remover(str(m["uid"]), "anulada")
						desfeitas += 1
				for id: String in pe.estados.ativos.keys():
					pe.estados.tirar(id)
	acertou = desfeitas > 0
	VisualMagia.anel_chao(inst.no_chao(centro), raio, inst.cor2(p), 0.5, 0.1, 2.0)
	var casca := MeshInstance3D.new()
	casca.mesh = VisualMagia.malha("esfera")
	var m2 := VisualMagia.mat_aura(inst.cor2(p), 1.2, 2.5)
	casca.material_override = m2
	VisualMagia.raiz().add_child(casca)
	casca.global_position = centro
	casca.scale = Vector3.ONE * 0.3
	var tw := casca.create_tween()
	tw.set_parallel(true)
	tw.tween_property(casca, "scale", Vector3.ONE * raio * 2.0, 0.35).set_ease(Tween.EASE_OUT)
	tw.tween_method(func(v: float) -> void: m2.set_shader_parameter("intensidade", v), 1.2, 0.0, 0.4)
	tw.chain().tween_callback(casca.queue_free)
	inst.som("aparar", centro, 0.0, 0.6)
	Barramento.emitir("anulou", {"origem": InstanciaMagia._id(inst.dono), "posicao": centro, "quantas": desfeitas})
	acabar({"pos": centro, "dir": ctx.get("dir", Vector3.FORWARD), "nucleo": null, "alvo": null, "acertou": acertou})
