class_name PecaGravidade
extends PecaMagia
## Gravidade: numa área, puxa para cima (levita) ou para baixo (esmaga e
## prende, deixando mais lento).

var centro: Vector3
var raio := 5.0
var _coluna: MeshInstance3D
var _mat: ShaderMaterial
var _part: CPUParticles3D
var _t_dano := 0.0
var _pegos := {}


func comecar() -> void:
	var o := inst.origem(p, ctx)
	centro = inst.no_chao(o["pos"])
	raio = inst.raio_efetivo(float(p.get("raio", 5.0)))
	var f := float(p.get("forca", 8.0))
	_coluna = MeshInstance3D.new()
	_coluna.mesh = VisualMagia.malha("cilindro")
	_mat = VisualMagia.mat_aura(inst.cor(p), 0.0, 1.4)
	_mat.set_shader_parameter("dentro", 0.1)
	_mat.set_shader_parameter("ruido_vel", 2.0 * signf(f))
	_coluna.material_override = _mat
	_coluna.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	VisualMagia.raiz().add_child(_coluna)
	_coluna.global_position = centro + Vector3(0, 3.0, 0)
	_coluna.scale = Vector3(raio * 2.0, 6.0, raio * 2.0)
	_part = VisualMagia.particulas(40, 1.4, 0.1, inst.cor2(p), Color(inst.cor(p), 0))
	_part.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_part.emission_box_extents = Vector3(raio, 0.2, raio)
	_part.direction = Vector3.UP if f > 0.0 else Vector3.DOWN
	_part.spread = 5.0
	_part.gravity = Vector3.ZERO
	_part.initial_velocity_min = 2.0
	_part.initial_velocity_max = 5.0
	VisualMagia.raiz().add_child(_part)
	_part.global_position = centro + (Vector3(0, 0.2, 0) if f > 0.0 else Vector3(0, 5.5, 0))
	inst.som("magia_carga", centro, -2.0, 0.4 if f < 0.0 else 1.2)


func processar(dt: float) -> void:
	t += dt
	var dur := float(p.get("duracao", 3.0))
	var vis := minf(clampf(t / 0.3, 0.0, 1.0), clampf((dur - t) / 0.3, 0.0, 1.0))
	_mat.set_shader_parameter("intensidade", 0.7 * vis)
	var f := float(p.get("forca", 8.0))
	var quem := str(p.get("quem", "inimigos"))
	var agora := {}
	_t_dano -= dt
	var dar_dano := _t_dano <= 0.0
	if dar_dano:
		_t_dano = 0.5
	for a: Node3D in inst.alvos_em_raio(centro + Vector3(0, 1.0, 0), raio + 1.0, quem):
		if not (a is Pessoa):
			continue
		var pe := a as Pessoa
		if Vector2(pe.global_position.x - centro.x, pe.global_position.z - centro.z).length() > raio:
			continue
		agora[pe.get_instance_id()] = pe
		if f > 0.0:
			pe.velocity.y = maxf(pe.velocity.y, minf(f, 4.0 + (3.0 - (pe.global_position.y - centro.y)) * 2.0))
		else:
			pe.velocity.y = minf(pe.velocity.y, f)
			pe.atributos.por_mod("gravidade_%d" % inst.get_instance_id(), "velocidade", "multiplicar", clampf(1.0 + f / 20.0, 0.2, 1.0))
		if dar_dano and float(p.get("dano", 0.0)) > 0.0:
			if inst.acertar(pe, float(p.get("dano", 0.0)) * 0.5, Vector3.DOWN, 0.0, p, pe.global_position + Vector3(0, 1, 0), 0.0, true):
				acertou = true
	for id: int in _pegos:
		if not agora.has(id) and is_instance_valid(_pegos[id]):
			(_pegos[id] as Pessoa).atributos.tirar_mod("gravidade_%d" % inst.get_instance_id())
	_pegos = agora
	if t >= dur:
		_limpar()
		acabar({"pos": centro, "dir": ctx.get("dir", Vector3.FORWARD), "nucleo": nucleo_do_contexto(), "alvo": ctx.get("alvo"), "acertou": acertou})


func _limpar() -> void:
	for id: int in _pegos:
		if is_instance_valid(_pegos[id]):
			(_pegos[id] as Pessoa).atributos.tirar_mod("gravidade_%d" % inst.get_instance_id())
	_pegos.clear()
	for n: Node in [_coluna, _part]:
		if is_instance_valid(n):
			n.queue_free()


func cancelar() -> void:
	_limpar()
	terminou = true
