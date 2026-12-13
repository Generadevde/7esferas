class_name PecaCampo
extends PecaMagia
## Campo: uma área que fica um tempo. A cada intervalo dá dano ou cura em
## quem está dentro e pode puxar (para o centro) ou empurrar para fora.

var centro: Vector3
var raio := 5.0
var _cupula: MeshInstance3D
var _mat: ShaderMaterial
var _chao: MeshInstance3D
var _mat_chao: ShaderMaterial
var _giro: CPUParticles3D
var _t_tique := 0.0
var _n: NucleoMagia
var _disco: MeshInstance3D
var _mat_disco: ShaderMaterial


func comecar() -> void:
	var o := inst.origem(p, ctx)
	centro = o["pos"]
	if centro.y - inst.altura_chao(centro) < 1.5:
		centro = inst.no_chao(centro)
	raio = inst.raio_efetivo(float(p.get("raio", 5.0)))
	_n = nucleo_do_contexto()
	if bool(p.get("cupula", true)):
		_cupula = MeshInstance3D.new()
		_cupula.mesh = VisualMagia.malha("esfera")
		_mat = VisualMagia.mat_aura(inst.cor(p), 0.0)
		_mat.set_shader_parameter("dentro", 0.05)
		_mat.set_shader_parameter("pulso", 0.15)
		_cupula.material_override = _mat
		_cupula.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		VisualMagia.raiz().add_child(_cupula)
		_cupula.global_position = centro
		_cupula.scale = Vector3.ONE * raio * 2.0
	_chao = MeshInstance3D.new()
	_chao.mesh = VisualMagia.malha("plano")
	_mat_chao = ShaderMaterial.new()
	_mat_chao.shader = VisualMagia.shader(VisualMagia.SH_ANEL)
	_mat_chao.set_shader_parameter("cor", inst.cor2(p))
	_mat_chao.set_shader_parameter("raio", 0.92)
	_mat_chao.set_shader_parameter("espessura", 0.06)
	_mat_chao.set_shader_parameter("preenchido", 1.0)
	_mat_chao.set_shader_parameter("intensidade", 0.0)
	_chao.material_override = _mat_chao
	_chao.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	VisualMagia.raiz().add_child(_chao)
	_chao.global_position = inst.no_chao(centro) + Vector3(0, 0.07, 0)
	_chao.scale = Vector3.ONE * raio
	var puxa := float(p.get("puxar", 0.0))
	_giro = VisualMagia.particulas(int(30 + raio * 6), 1.4, 0.12, inst.cor2(p).lerp(Color.WHITE, 0.4), Color(inst.cor(p), 0))
	_giro.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	_giro.emission_sphere_radius = raio
	_giro.gravity = Vector3(0, 0.5, 0)
	_giro.orbit_velocity_min = 0.3
	_giro.orbit_velocity_max = 0.6
	_giro.radial_accel_min = -puxa * 0.5 if puxa > 0.0 else 0.5
	_giro.radial_accel_max = -puxa * 0.3 if puxa > 0.0 else 1.5
	_giro.local_coords = true
	VisualMagia.raiz().add_child(_giro)
	_giro.global_position = centro + Vector3(0, 0.5, 0)
	if puxa > 0.0:
		# disco que gira em volta do núcleo (a matéria sendo puxada)
		_disco = MeshInstance3D.new()
		_disco.mesh = VisualMagia.malha("anel")
		_mat_disco = VisualMagia.mat_aura(inst.cor2(p), 1.6, 0.8)
		_mat_disco.set_shader_parameter("dentro", 0.5)
		_mat_disco.set_shader_parameter("ruido_vel", 4.0)
		_disco.material_override = _mat_disco
		_disco.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		VisualMagia.raiz().add_child(_disco)
		_mat_chao.set_shader_parameter("cor", inst.cor(p).darkened(0.2))
	inst.som("magia_carga", centro, -2.0, 0.6)


func processar(dt: float) -> void:
	t += dt
	var dur := float(p.get("duracao", 4.0))
	var entra := clampf(t / 0.3, 0.0, 1.0)
	var sai := clampf((dur - t) / 0.4, 0.0, 1.0)
	var vis := minf(entra, sai)
	if _mat:
		_mat.set_shader_parameter("intensidade", 0.9 * brilho() * vis)
	_mat_chao.set_shader_parameter("intensidade", 1.6 * vis)
	if is_instance_valid(_n):
		_n.global_position = centro + Vector3(0, 0.2 + _n.tamanho, 0)
	if is_instance_valid(_disco):
		var nc := _n.global_position if is_instance_valid(_n) else centro + Vector3(0, 1.2, 0)
		var tam := (_n.tamanho if is_instance_valid(_n) else 1.0) * 3.2
		_disco.global_transform = Transform3D(Basis(Vector3.UP, t * 2.5).rotated(Vector3.RIGHT, 0.35).scaled(Vector3(tam, tam * 0.15, tam)), nc)
		_mat_disco.set_shader_parameter("intensidade", 1.6 * vis)
	var puxa := float(p.get("puxar", 0.0))
	var quem := str(p.get("alvos", "inimigos"))
	if absf(puxa) > 0.0:
		for al: Node3D in inst.alvos_em_raio(centro, raio, quem):
			if al is Pessoa:
				var d := centro - al.global_position
				d.y = 0
				if d.length() > 0.4:
					(al as Pessoa).empurrar_se(d.normalized() * puxa * dt * (0.4 + 0.6 * (1.0 - d.length() / raio)))
	_t_tique -= dt
	if _t_tique <= 0.0:
		_t_tique = float(p.get("intervalo", 0.5))
		var dano := float(p.get("dano", 5.0))
		var cura := float(p.get("cura", 0.0))
		for al2: Node3D in inst.alvos_em_raio(centro, raio, quem, quem != "inimigos"):
			if (dano > 0.0 or str(p.get("estado", "")) != "") and al2 != inst.dono:
				var dir := (al2.global_position - centro).normalized()
				if inst.acertar(al2, dano, dir, 0.0, p, al2.global_position + Vector3(0, 0.9, 0), 0.0, true):
					acertou = true
			if cura > 0.0:
				inst.curar(al2, cura)
				VFX.faiscas(al2.global_position + Vector3(0, 1.0, 0), Vector3.UP, inst.cor2(p), 6, 0.6)
	if t >= dur:
		_limpar()
		acabar({"pos": centro, "dir": ctx.get("dir", Vector3.FORWARD), "nucleo": _n, "alvo": null, "acertou": acertou})


func _limpar() -> void:
	for n: Node in [_cupula, _chao, _giro, _disco]:
		if is_instance_valid(n):
			n.queue_free()


func cancelar() -> void:
	_limpar()
	terminou = true
