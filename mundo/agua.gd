class_name Agua
extends MeshInstance3D
## Superfície do mar: um plano grande que acompanha a câmera, no nível do mar.

var alvo: Node3D
var nivel := 0.0
var _mat: ShaderMaterial


func _init() -> void:
	name = "Agua"
	var pm := PlaneMesh.new()
	pm.size = Vector2(2400, 2400)
	pm.subdivide_width = 120
	pm.subdivide_depth = 120
	mesh = pm
	_mat = ShaderMaterial.new()
	_mat.shader = load("res://mundo/agua.gdshader")
	material_override = _mat
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _process(_d: float) -> void:
	if alvo:
		var p := alvo.global_position
		position = Vector3(snappedf(p.x, 20.0), nivel, snappedf(p.z, 20.0))
	_mat.set_shader_parameter("claridade", Relogio.claridade())
