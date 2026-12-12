class_name PecaEsperar
extends PecaMagia
## Esperar: dá um tempo antes da próxima peça, marcando o lugar com runas.
## Serve para ataques do futuro e armadilhas (o lugar fica guardado mesmo que
## quem lançou vá embora).

var _runas: MeshInstance3D
var _pos: Vector3


func comecar() -> void:
	var o := inst.origem(p, ctx)
	_pos = o["pos"]
	if bool(p.get("runas", true)):
		_runas = VisualMagia.circulo(inst.cor(p).lerp(inst.cor2(p), 0.4), float(p.get("raio_runas", 1.5)))
		(_runas.material_override as ShaderMaterial).set_shader_parameter("giro", 0.8)
		VisualMagia.raiz().add_child(_runas)
		_runas.global_position = inst.no_chao(_pos) + Vector3(0, 0.06, 0)


func processar(dt: float) -> void:
	t += dt
	if is_instance_valid(_runas):
		var falta := 1.0 - t / maxf(0.1, float(p.get("segundos", 2.0)))
		(_runas.material_override as ShaderMaterial).set_shader_parameter("intensidade", 1.0 + (1.0 - falta) * 1.5)
	if t >= float(p.get("segundos", 2.0)):
		if is_instance_valid(_runas):
			VisualMagia.apagar_circulo(_runas, 0.3)
		acabar({"pos": _pos, "dir": ctx.get("dir", Vector3.FORWARD), "nucleo": nucleo_do_contexto(), "alvo": ctx.get("alvo"), "acertou": bool(ctx.get("acertou", false))})


func cancelar() -> void:
	if is_instance_valid(_runas):
		_runas.queue_free()
	terminou = true
