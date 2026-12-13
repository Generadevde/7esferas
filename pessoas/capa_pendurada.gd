class_name CapaPendurada
extends Node3D
## Segura a capa pelos ombros e deixa ela pendurada de pé (não deita junto
## com o tronco). Quando a pessoa anda, a capa vai para trás um pouco, com
## mola; parada, volta a cair reta.

var corpo: Node3D
var _ult := Vector3.INF
var _ang := 0.0
var _vel_ang := 0.0


func _process(dt: float) -> void:
	if corpo == null or not is_instance_valid(corpo) or dt <= 0.0:
		return
	var gb := corpo.global_transform.basis
	var frente := gb.z
	frente.y = 0.0
	if frente.length() < 0.001:
		return
	frente = frente.normalized()
	var esc := gb.get_scale()
	# quanto anda para a frente (a capa vai para trás)
	var pos := global_position
	var alvo := 0.0
	if _ult != Vector3.INF:
		var v := (pos - _ult) / dt
		alvo = clampf(maxf(0.0, v.dot(frente)) * 0.09, 0.0, 0.75) + clampf(absf(v.y) * 0.03, 0.0, 0.15)
	_ult = pos
	_vel_ang += ((alvo - _ang) * 40.0 - _vel_ang * 7.0) * dt
	_ang = clampf(_ang + _vel_ang * dt, -0.2, 0.9)
	var yaw := atan2(frente.x, frente.z)
	global_basis = (Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, _ang)).scaled(esc)
