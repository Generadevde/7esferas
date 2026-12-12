class_name Lago
extends MeshInstance3D
## Lago: um disco de água num nível próprio (o mar é o Agua). Vem do Registro
## ("lagos": centro, raio, nível), feito no editor de mundo.

var def: Dictionary


static func criar(d: Dictionary) -> Lago:
	var l := Lago.new()
	l.def = d
	l.name = "Lago_" + str(d.get("id", ""))
	var cil := CylinderMesh.new()
	cil.top_radius = float(d.get("raio", 10.0))
	cil.bottom_radius = float(d.get("raio", 10.0))
	cil.height = 0.02
	cil.radial_segments = 48
	cil.rings = 1
	cil.cap_bottom = false
	l.mesh = cil
	var m := ShaderMaterial.new()
	m.shader = load("res://mundo/agua.gdshader")
	Rio.aplicar_fluido(m, str(d.get("fluido", "agua")))
	l.material_override = m
	l.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var c: Array = d.get("centro", [0, 0])
	l.position = Vector3(float(c[0]), float(d.get("nivel", 0.0)), float(c[1]))
	return l


func _process(_d: float) -> void:
	(material_override as ShaderMaterial).set_shader_parameter("claridade", Relogio.claridade())
