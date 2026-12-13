class_name AnimacoesExtras
extends RefCounted
## Animações que não existem na biblioteca UAL e são feitas por código.
## O chute é montado a partir da pose "parado": cada quadro diz como alguns
## ossos giram no espaço do personagem (x = lado, y = cima, z = frente) e o
## resto do corpo acompanha.

const TRAJE := "res://assets/quaternius/trajes/Male_Peasant_Body.gltf"


static func todas(lib: AnimationLibrary) -> Array[Animation]:
	var r: Array[Animation] = []
	if not lib.has_animation("parado"):
		return r
	var cena: Node = (load(TRAJE) as PackedScene).instantiate()
	var sk := cena.find_child("Skeleton3D", true, false) as Skeleton3D
	if sk == null:
		cena.free()
		return r
	var caminho := str(cena.get_path_to(sk))
	# do esqueleto para o espaço do personagem
	var m := Basis.IDENTITY
	var no: Node = sk
	while no != cena and no is Node3D:
		m = (no as Node3D).transform.basis * m
		no = no.get_parent()
	var idle := lib.get_animation("parado")
	var base_local := {}
	for b in sk.get_bone_count():
		base_local[b] = sk.get_bone_rest(b).basis.get_rotation_quaternion()
	for t in idle.get_track_count():
		if idle.track_get_type(t) == Animation.TYPE_ROTATION_3D:
			var osso := str(idle.track_get_path(t)).get_slice(":", 1)
			var i := sk.find_bone(osso)
			if i >= 0:
				base_local[i] = idle.rotation_track_interpolate(t, 0.0)
	var pos_pelvis := Vector3.ZERO
	for t in idle.get_track_count():
		if idle.track_get_type(t) == Animation.TYPE_POSITION_3D and str(idle.track_get_path(t)).ends_with(":pelvis"):
			pos_pelvis = idle.position_track_interpolate(t, 0.0)
	var ctx := {"sk": sk, "m": m, "base": base_local, "caminho": caminho, "idle": idle, "pos_pelvis": pos_pelvis}
	r.append(_chute(ctx, "chute", 0.78, false))
	r.append(_chute(ctx, "chute_forte", 0.95, true))
	r.append(_meditar(ctx))
	r.append(_guarda(ctx))
	r.append(_montado(ctx))
	cena.free()
	return r


static func _rx(g: float) -> Basis:
	return Basis(Vector3.RIGHT, deg_to_rad(g))


static func _ry(g: float) -> Basis:
	return Basis(Vector3.UP, deg_to_rad(g))


static func _rz(g: float) -> Basis:
	return Basis(Vector3.BACK, deg_to_rad(g))


## Quadros: lista de [tempo, {osso: Basis no espaço do personagem}]
## O mixer é determinístico: osso sem trilha volta à pose de descanso. Por isso
## toda animação daqui tem trilha para todos os ossos (os não mexidos ficam na
## pose "parado") e para a posição da bacia. `altura_bacia` multiplica a altura
## da bacia (sentar).
static func _montar(ctx: Dictionary, nome: String, dur: float, quadros: Array, loop := false, altura_bacia := 1.0) -> Animation:
	var sk: Skeleton3D = ctx["sk"]
	var m: Basis = ctx["m"]
	var base: Dictionary = ctx["base"]
	var a := Animation.new()
	a.resource_name = nome
	a.length = dur
	a.loop_mode = Animation.LOOP_LINEAR if loop else Animation.LOOP_NONE
	var trilhas := {}
	for i in sk.get_bone_count():
		var t := a.add_track(Animation.TYPE_ROTATION_3D)
		a.track_set_path(t, NodePath(ctx["caminho"] + ":" + sk.get_bone_name(i)))
		a.track_set_interpolation_type(t, Animation.INTERPOLATION_CUBIC)
		trilhas[i] = t
	var tp := a.add_track(Animation.TYPE_POSITION_3D)
	a.track_set_path(tp, NodePath(ctx["caminho"] + ":pelvis"))
	var pb: Vector3 = ctx["pos_pelvis"]
	var pb2 := pb
	# no esqueleto da UAL a altura da bacia é o eixo z do pai (root)
	pb2.z *= altura_bacia
	a.position_track_insert_key(tp, 0.0, pb2)
	a.position_track_insert_key(tp, dur, pb2)
	for q: Array in quadros:
		var tempo: float = q[0]
		var giros: Dictionary = q[1]
		# rotação global (espaço do esqueleto) de cada osso nesta pose
		var g_base := {}
		var g_novo := {}
		for b in sk.get_bone_count():
			var pai := sk.get_bone_parent(b)
			var local: Quaternion = base[b]
			var gp_base: Quaternion = g_base[pai] if pai >= 0 else Quaternion.IDENTITY
			g_base[b] = gp_base * local
			var gp_novo: Quaternion = g_novo[pai] if pai >= 0 else Quaternion.IDENTITY
			var nome_osso := sk.get_bone_name(b)
			if giros.has(nome_osso):
				var e: Basis = giros[nome_osso]
				var e_sk := (m.inverse() * e * m).get_rotation_quaternion()
				g_novo[b] = e_sk * (g_base[b] as Quaternion)
			else:
				g_novo[b] = gp_novo * local
			if trilhas.has(b):
				var novo_local: Quaternion = (gp_novo.inverse() * (g_novo[b] as Quaternion)).normalized()
				a.rotation_track_insert_key(trilhas[b], tempo, novo_local)
	return a


static func _chute(ctx: Dictionary, nome: String, dur: float, forte: bool) -> Animation:
	var lado := -1.0 if not forte else 1.0
	var quadros: Array = []
	var guarda_e := _rx(-55) * _rz(-25)
	var guarda_d := _rx(-55) * _rz(25)
	quadros.append([0.0, {"spine_01": Basis.IDENTITY, "thigh_r": Basis.IDENTITY, "calf_r": Basis.IDENTITY, "thigh_l": Basis.IDENTITY,
		"upperarm_l": Basis.IDENTITY, "upperarm_r": Basis.IDENTITY, "pelvis": Basis.IDENTITY}])
	if not forte:
		# chute frontal: prepara (joelho sobe), estende, volta
		quadros.append([dur * 0.24, {"pelvis": _ry(-8), "spine_01": _rx(-8), "thigh_r": _rx(-78), "calf_r": _rx(25), "thigh_l": _rx(-6),
			"upperarm_l": guarda_e, "upperarm_r": guarda_d}])
		quadros.append([dur * 0.42, {"pelvis": _ry(-14), "spine_01": _rx(-16), "thigh_r": _rx(-92), "calf_r": _rx(-88), "thigh_l": _rx(-8),
			"upperarm_l": guarda_e * _rx(10), "upperarm_r": _rx(-20) * _rz(40)}])
		quadros.append([dur * 0.62, {"pelvis": _ry(-6), "spine_01": _rx(-6), "thigh_r": _rx(-55), "calf_r": _rx(20), "thigh_l": _rx(-4),
			"upperarm_l": guarda_e, "upperarm_r": guarda_d}])
	else:
		# chute forte, girando o quadril (circular)
		quadros.append([dur * 0.22, {"pelvis": _ry(30 * lado), "spine_01": _rx(-6) * _rz(8), "thigh_r": _ry(20) * _rx(-60) * _rz(30), "calf_r": _rx(30) * _rz(30),
			"thigh_l": _rx(-10), "upperarm_l": guarda_e, "upperarm_r": guarda_d}])
		quadros.append([dur * 0.45, {"pelvis": _ry(-55), "spine_01": _rz(18) * _rx(-10), "thigh_r": _ry(-25) * _rz(80) * _rx(-30), "calf_r": _ry(-25) * _rz(85) * _rx(-30),
			"thigh_l": _rx(-12), "upperarm_l": _rz(-60), "upperarm_r": _rz(50)}])
		quadros.append([dur * 0.66, {"pelvis": _ry(-25), "spine_01": _rz(6), "thigh_r": _rz(35) * _rx(-30), "calf_r": _rx(15), "thigh_l": _rx(-6),
			"upperarm_l": guarda_e, "upperarm_r": guarda_d}])
	quadros.append([dur, {"spine_01": Basis.IDENTITY, "thigh_r": Basis.IDENTITY, "calf_r": Basis.IDENTITY, "thigh_l": Basis.IDENTITY,
		"upperarm_l": Basis.IDENTITY, "upperarm_r": Basis.IDENTITY, "pelvis": Basis.IDENTITY}])
	return _montar(ctx, nome, dur, quadros)


## Sentado de pernas cruzadas, mãos nos joelhos (meditação).
static func _meditar(ctx: Dictionary) -> Animation:
	var pose := {"thigh_r": _ry(-40) * _rx(-82), "calf_r": _rz(80) * _rx(-15), "thigh_l": _ry(40) * _rx(-82), "calf_l": _rz(-80) * _rx(-15),
		"upperarm_l": _rx(-25) * _rz(-35), "lowerarm_l": _rx(-60), "upperarm_r": _rx(-25) * _rz(35), "lowerarm_r": _rx(-60), "spine_01": _rx(3)}
	var respira := pose.duplicate()
	respira["spine_01"] = _rx(-2)
	return _montar(ctx, "meditar", 4.0, [[0.0, pose], [2.0, respira], [4.0, pose]], true, 0.32)


## Guarda de luta (mãos na frente do rosto).
static func _guarda(ctx: Dictionary) -> Animation:
	var pose := {"upperarm_l": _rx(-60) * _rz(-30), "lowerarm_l": _rx(-95), "upperarm_r": _rx(-60) * _rz(30), "lowerarm_r": _rx(-95),
		"spine_01": _rx(6), "thigh_l": _rx(-8), "thigh_r": _rx(6)}
	var p2 := pose.duplicate()
	p2["spine_01"] = _rx(8)
	return _montar(ctx, "guarda", 1.6, [[0.0, pose], [0.8, p2], [1.6, pose]], true)


## Montado: pernas abertas dos lados do bicho, mãos na frente (rédea).
static func _montado(ctx: Dictionary) -> Animation:
	var pose := {"thigh_r": _rz(28) * _rx(-48), "calf_r": _rz(8) * _rx(12), "thigh_l": _rz(-28) * _rx(-48), "calf_l": _rz(-8) * _rx(12),
		"upperarm_l": _rx(-38) * _rz(-12), "lowerarm_l": _rx(-70), "upperarm_r": _rx(-38) * _rz(12), "lowerarm_r": _rx(-70), "spine_01": _rx(6)}
	var p2 := pose.duplicate()
	p2["spine_01"] = _rx(9)
	return _montar(ctx, "montado", 1.2, [[0.0, pose], [0.6, p2], [1.2, pose]], true)
