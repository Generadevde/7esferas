class_name PecaOnda
extends PecaMagia
## Onda: um anel que se espalha pelo chão a partir do ponto, empurrando quem
## pega. Pode desfazer projéteis mais fracos que ela.

var centro: Vector3
var raio_final := 8.0
var _r := 0.0
var _atingidos := {}
var _parede: MeshInstance3D
var _mat: ShaderMaterial
var _chao: MeshInstance3D
var _mat_chao: ShaderMaterial
var _t_poeira := 0.0


func comecar() -> void:
	var o := inst.origem(p, ctx)
	centro = inst.no_chao(o["pos"]) if (o["pos"] as Vector3).y - inst.altura_chao(o["pos"]) < 3.0 else o["pos"]
	raio_final = inst.raio_efetivo(float(p.get("raio", 8.0)))
	var n := nucleo_do_contexto()
	if n:
		n.desfazer(0.15)
	_parede = MeshInstance3D.new()
	_parede.mesh = VisualMagia.malha("cilindro")
	_mat = VisualMagia.mat_aura(inst.cor2(p), 1.6 * brilho())
	_mat.set_shader_parameter("dentro", 0.35)
	_parede.material_override = _mat
	_parede.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	VisualMagia.raiz().add_child(_parede)
	_chao = MeshInstance3D.new()
	_chao.mesh = VisualMagia.malha("plano")
	_mat_chao = ShaderMaterial.new()
	_mat_chao.shader = VisualMagia.shader(VisualMagia.SH_ANEL)
	_mat_chao.set_shader_parameter("cor", inst.cor(p))
	_mat_chao.set_shader_parameter("espessura", 0.18)
	_mat_chao.set_shader_parameter("raio", 0.9)
	_chao.material_override = _mat_chao
	_chao.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	VisualMagia.raiz().add_child(_chao)
	VisualMagia.clarao(centro + Vector3(0, 0.6, 0), inst.cor2(p), 1.2, 0.15)
	inst.som("magia_explosao", centro, -3.0, 0.7)
	inst.tremer(centro, 0.4, raio_final * 3.0)
	var pe := pessoa()
	if pe and str(p.get("origem", "")) in ["chao", "si", "peito", "mao"]:
		pe.corpo.tocar("magia_lancar", 0.06, 1.3, true)


func processar(dt: float) -> void:
	t += dt
	var vel := float(p.get("velocidade", 18.0))
	var r_antes := _r
	_r = minf(raio_final, _r + vel * dt)
	var f := _r / maxf(raio_final, 0.01)
	var altura := float(p.get("altura", 1.2))
	var some := 1.0 - smoothstep(0.75, 1.0, f)
	if is_instance_valid(_parede):
		_parede.global_transform = Transform3D(Basis.from_scale(Vector3(_r * 2.0, altura * (1.0 - f * 0.4), _r * 2.0)), centro + Vector3(0, altura * 0.5 * (1.0 - f * 0.4), 0))
		_mat.set_shader_parameter("intensidade", 1.6 * brilho() * some)
	if is_instance_valid(_chao):
		_chao.global_transform = Transform3D(Basis.from_scale(Vector3.ONE * (_r + 0.5)), centro + Vector3(0, 0.07, 0))
		_mat_chao.set_shader_parameter("intensidade", 2.0 * some)
	_t_poeira -= dt
	if _t_poeira <= 0.0 and _r > 0.5:
		_t_poeira = 0.06
		var a := randf() * TAU
		VFX.poeira(centro + Vector3(cos(a), 0.2, sin(a)) * _r, 0.6)
	var dano := float(p.get("dano", 10.0))
	var emp := float(p.get("empurrao", 10.0))
	for al: Node3D in inst.alvos_em_raio(centro, _r + 1.0):
		if _atingidos.has(al.get_instance_id()):
			continue
		var d := Vector2(al.global_position.x - centro.x, al.global_position.z - centro.z)
		if d.length() < r_antes - 1.0 or absf(al.global_position.y - centro.y) > altura + 1.5:
			continue
		_atingidos[al.get_instance_id()] = true
		var dir := Vector3(d.x, 0, d.y).normalized() if d.length() > 0.05 else Vector3.FORWARD
		if inst.acertar(al, dano, dir, emp, p, al.global_position + Vector3(0, 0.9, 0), emp * 0.35):
			acertou = true
	if bool(p.get("apaga_projeteis", false)):
		for q: Dictionary in InstanciaMagia.projeteis.duplicate():
			if q["inst"] != inst and q["vivo"] and (q["pos"] as Vector3).distance_to(centro) < _r + 0.8 and float(q["forca"]) < inst.forca(p):
				PecaLancar.desfazer_projetil(q)
	if _r >= raio_final:
		_limpar()
		acabar({"pos": centro, "dir": ctx.get("dir", Vector3.FORWARD), "nucleo": null, "alvo": null, "acertou": acertou})


func _limpar() -> void:
	if is_instance_valid(_parede):
		_parede.queue_free()
	if is_instance_valid(_chao):
		_chao.queue_free()


func cancelar() -> void:
	_limpar()
	terminou = true
