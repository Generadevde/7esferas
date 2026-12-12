class_name RastroMagia
extends MeshInstance3D
## Fita de luz atrás de um projétil (ou de uma arma, de um orbital). Guarda os
## últimos pontos do alvo e desenha uma fita virada para a câmera, que afina e
## some no fim. Quando o alvo some, o rastro termina de sumir sozinho.

var alvo: Node3D
var cor := Color.WHITE
var largura := 0.25
var duracao := 0.35
var _pontos: Array = []    # [posição, tempo]
var _t := 0.0
var _im := ImmediateMesh.new()


static func criar(seguir: Node3D, c: Color, larg: float, dur := 0.35) -> RastroMagia:
	var r := RastroMagia.new()
	r.alvo = seguir
	r.cor = c
	r.largura = larg
	r.duracao = dur
	r.top_level = true
	r.mesh = r._im
	r.material_override = VisualMagia.mat_rastro(1.5)
	r.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return r


func _process(delta: float) -> void:
	_t += delta
	if alvo and is_instance_valid(alvo) and alvo.is_inside_tree():
		_pontos.append([alvo.global_position, _t])
	elif _pontos.is_empty():
		queue_free()
		return
	while not _pontos.is_empty() and _t - float(_pontos[0][1]) > duracao:
		_pontos.pop_front()
	_desenhar()


func _desenhar() -> void:
	_im.clear_surfaces()
	if _pontos.size() < 2:
		return
	var cam := get_viewport().get_camera_3d()
	_im.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	var n := _pontos.size()
	for i in n:
		var p: Vector3 = _pontos[i][0]
		var idade := clampf((_t - float(_pontos[i][1])) / duracao, 0.0, 1.0)
		var prox: Vector3 = _pontos[mini(i + 1, n - 1)][0]
		var ant: Vector3 = _pontos[maxi(i - 1, 0)][0]
		var tang := (prox - ant)
		if tang.length() < 0.0001:
			tang = Vector3.FORWARD
		var olhar := (cam.global_position - p) if cam else Vector3.UP
		var lado := tang.cross(olhar).normalized() * largura * (1.0 - idade)
		var c := Color(cor.lerp(Color.WHITE, 0.3 * (1.0 - idade)), 1.0 - idade)
		_im.surface_set_color(c)
		_im.surface_set_uv(Vector2(float(i) / n, 0.0))
		_im.surface_add_vertex(p - lado)
		_im.surface_set_color(c)
		_im.surface_set_uv(Vector2(float(i) / n, 1.0))
		_im.surface_add_vertex(p + lado)
	_im.surface_end()
