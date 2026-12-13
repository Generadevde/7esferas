class_name PecaCondensar
extends PecaMagia
## Condensar: a energia se junta num núcleo que cresce na mão (ou nos olhos,
## no peito, no chão, no céu). Segurando a tecla, carrega mais forte até a
## carga máxima: de forma contínua ou por fases (cada fase acende, faz
## barulho e deixa a magia maior e mais forte; pedido do criador em 13/12).

var nucleo: NucleoMagia
var circulo: MeshInstance3D
var _seguir := ""
var _t_som := 0.0
var _carregando := false
var _t_carga := 0.0


func comecar() -> void:
	var o := inst.origem(p, ctx)
	var orig := str(p.get("origem", "anterior"))
	_seguir = orig if orig in ["mao", "olhos", "peito"] else ""
	nucleo = nucleo_do_contexto()
	if nucleo == null:
		nucleo = NucleoMagia.criar(preset(), str(p.get("forma", "esfera")), inst.cor(p), inst.cor2(p), brilho(), 0.04)
		VisualMagia.raiz().add_child(nucleo)
		nucleo.global_position = o["pos"]
	if bool(p.get("particulas", true)):
		nucleo.sugar_energia(1.2 + float(p.get("tamanho", 0.5)) * 2.0, true)
	var pe := pessoa()
	if pe and no_corpo():
		pe.entrar_acao()
		pe.corpo.tocar("magia_preparar", 0.12, 1.0, true)
	elif pe:
		pe.corpo.tocar("magia_lancar", 0.08, 1.2, true)
	if bool(p.get("circulo", false)):
		circulo = VisualMagia.circulo(inst.cor(p).lerp(inst.cor2(p), 0.35), 1.4 + float(p.get("tamanho", 0.5)) * 1.5)
		VisualMagia.raiz().add_child(circulo)
		circulo.global_position = _lugar_circulo()
	inst.som("magia_carga", o["pos"], -3.0, 0.9)


func processar(dt: float) -> void:
	t += dt
	if no_corpo():
		virar_para_mira()
	var dur := maxf(0.05, float(p.get("duracao", 1.0)))
	var alvo_tam := float(p.get("tamanho", 0.5))
	var f := clampf(t / dur, 0.0, 1.0)
	var pe := pessoa()
	if pe and no_corpo() and pe.corpo.atual() == "magia_preparar" and pe.corpo.terminou():
		pe.corpo.tocar("magia_segurar", 0.1)
	if _seguir != "" and is_instance_valid(nucleo):
		var o := inst.origem(p, ctx)
		var alvo_pos: Vector3 = o["pos"]
		if _seguir == "mao":
			alvo_pos += (o["dir"] as Vector3) * nucleo.tamanho * 0.55
		nucleo.global_position = nucleo.global_position.lerp(alvo_pos, minf(1.0, dt * 18.0))
	# carga extra segurando a tecla
	var fases := int(p.get("fases", 0)) if bool(p.get("carregavel", false)) else 0
	if f >= 1.0 and fases >= 2 and inst.fase == 0:
		inst.fase = 1
	if f >= 1.0 and bool(p.get("carregavel", false)) and inst.segurando:
		_carregando = true
		var cmax := float(p.get("carga_max", 2.0))
		if fases >= 2:
			_t_carga += dt
			var nova := mini(fases, 1 + int(_t_carga / maxf(0.1, float(p.get("tempo_fase", 0.8)))))
			if nova > inst.fase:
				_subir_fase(nova, fases, cmax)
		else:
			inst.carga = minf(cmax, inst.carga + dt * (cmax - 1.0) / (dur * 1.5))
		_t_som -= dt
		if _t_som <= 0.0:
			_t_som = 0.8
			inst.som("magia_carga", nucleo.global_position, -6.0, 0.9 + inst.carga * 0.2)
		if t < dur + 8.0:
			_atualizar_tamanho(alvo_tam, 1.0)
			return
	_atualizar_tamanho(alvo_tam, ease(f, 0.6))
	if f >= 1.0:
		_terminar()


func _atualizar_tamanho(alvo_tam: float, f: float) -> void:
	if not is_instance_valid(nucleo):
		return
	nucleo.tamanho = lerpf(0.04, alvo_tam, f) * (1.0 + (inst.carga - 1.0) * 0.45)
	if circulo and is_instance_valid(circulo):
		circulo.global_position = _lugar_circulo()
		circulo.rotate_y(0.01)


## Passa para a fase seguinte: carga em degraus, luz, som mais agudo, tremor.
func _subir_fase(nova: int, fases: int, cmax: float) -> void:
	inst.fase = nova
	inst.carga = 1.0 + (cmax - 1.0) * float(nova - 1) / float(fases - 1)
	var pos: Vector3 = nucleo.global_position if is_instance_valid(nucleo) else inst.dono.global_position + Vector3(0, 1.2, 0)
	var fr := float(nova - 1) / float(fases - 1)
	if is_instance_valid(nucleo):
		nucleo.reforcar(fr)
	VisualMagia.clarao(pos, inst.cor2(p), 0.8 + 0.5 * nova, 0.14)
	VisualMagia.anel_chao(inst.no_chao(inst.dono.global_position) + Vector3(0, 0.06, 0), 1.6 + 0.8 * nova, inst.cor(p).lerp(inst.cor2(p), fr), 0.45)
	inst.som("magia_carga", pos, -2.0 + 1.5 * nova, 0.8 + 0.22 * nova)
	inst.tremer(pos, 0.12 * nova, 18.0)
	if circulo and is_instance_valid(circulo):
		circulo.scale *= 1.15
	Barramento.emitir("magia_fase", {"origem": InstanciaMagia._id(inst.dono), "magia": inst.def.get("id", ""), "fase": nova, "de": fases})


## Condensa no corpo (mão, olhos, peito): a pessoa fica parada conjurando.
func no_corpo() -> bool:
	return _seguir != ""


func _lugar_circulo() -> Vector3:
	if no_corpo() or not is_instance_valid(nucleo):
		return inst.no_chao(inst.dono.global_position) + Vector3(0, 0.06, 0)
	return inst.no_chao(nucleo.global_position) + Vector3(0, 0.06, 0)


func _terminar() -> void:
	if is_instance_valid(nucleo):
		nucleo.sugar_energia(0.0, false)
	if circulo:
		var c := circulo
		inst.get_tree().create_timer(0.5, false).timeout.connect(func() -> void: VisualMagia.apagar_circulo(c))
	var pos: Vector3 = nucleo.global_position if is_instance_valid(nucleo) else inst.origem(p, ctx)["pos"]
	acabar({"pos": pos, "dir": inst.direcao_para(pos, inst.mira), "nucleo": nucleo, "alvo": ctx.get("alvo"), "acertou": false})


func cancelar() -> void:
	if is_instance_valid(nucleo):
		nucleo.desfazer()
	if circulo:
		VisualMagia.apagar_circulo(circulo)
	terminou = true
