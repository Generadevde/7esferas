class_name PernasMontado
extends SkeletonModifier3D
## Montado e batendo (ou mirando o arco): o golpe mexe o tronco e os braços e
## as pernas ficam no assento. Guarda a pose das pernas da animação "montado"
## enquanto não está batendo e a repõe durante o golpe.

const OSSOS := ["pelvis", "spine_01", "thigh_l", "calf_l", "foot_l", "ball_l", "thigh_r", "calf_r", "foot_r", "ball_r"]

var pessoa: Pessoa
var _ossos: Array = []
var _pose: Dictionary = {}     # osso -> Quaternion
var _pelvis := -1
var _pelvis_pos := Vector3.INF


func _ready() -> void:
	var sk := get_skeleton()
	if sk == null:
		return
	for nome: String in OSSOS:
		var b := sk.find_bone(nome)
		if b >= 0:
			_ossos.append(b)
	_pelvis = sk.find_bone("pelvis")


func _process_modification() -> void:
	var sk := get_skeleton()
	if sk == null or pessoa == null or not is_instance_valid(pessoa) or pessoa.montaria == null:
		return
	var batendo := pessoa.luta != null and (pessoa.luta.atacando() or pessoa.luta.mirando_arco)
	if not batendo:
		for b: int in _ossos:
			_pose[b] = sk.get_bone_pose_rotation(b)
		if _pelvis >= 0:
			_pelvis_pos = sk.get_bone_pose_position(_pelvis)
		return
	if _pelvis >= 0 and _pelvis_pos != Vector3.INF:
		sk.set_bone_pose_position(_pelvis, _pelvis_pos)
	for b2: int in _ossos:
		if _pose.has(b2):
			sk.set_bone_pose_rotation(b2, _pose[b2])
