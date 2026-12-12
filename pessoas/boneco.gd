class_name Boneco
extends StaticBody3D
## Boneco de treino de madeira. Apanha, balança e mostra o dano; nunca quebra.
## Bater nele treina (a experiência é pequena, como manda a regra do treino).

var raio_alvo := 0.35
var ficha := {"id": "boneco", "nome": "Boneco de treino", "boneco": true, "nivel": 1}
var total := 0.0
var _giro := 0.0
var _vel := 0.0
var _topo: Node3D


func _init() -> void:
	name = "Boneco"
	collision_layer = 1
	add_to_group("alvos")
	var cs := CollisionShape3D.new()
	var cil := CylinderShape3D.new()
	cil.radius = 0.3
	cil.height = 1.8
	cs.shape = cil
	cs.position.y = 0.9
	add_child(cs)
	var madeira := StandardMaterial3D.new()
	madeira.albedo_color = Color("8a6240")
	madeira.roughness = 0.9
	var escura := StandardMaterial3D.new()
	escura.albedo_color = Color("5a3e28")
	var palha := StandardMaterial3D.new()
	palha.albedo_color = Color("c9a75a")
	var base := MeshInstance3D.new()
	var bm := CylinderMesh.new()
	bm.top_radius = 0.35
	bm.bottom_radius = 0.42
	bm.height = 0.12
	bm.radial_segments = 8
	base.mesh = bm
	base.position.y = 0.06
	base.material_override = escura
	add_child(base)
	var poste := MeshInstance3D.new()
	var pm := CylinderMesh.new()
	pm.top_radius = 0.06
	pm.bottom_radius = 0.07
	pm.height = 0.9
	pm.radial_segments = 6
	poste.mesh = pm
	poste.position.y = 0.55
	poste.material_override = escura
	add_child(poste)
	_topo = Node3D.new()
	_topo.position.y = 0.95
	add_child(_topo)
	var tronco := MeshInstance3D.new()
	var tm := CylinderMesh.new()
	tm.top_radius = 0.22
	tm.bottom_radius = 0.26
	tm.height = 0.62
	tm.radial_segments = 8
	tronco.mesh = tm
	tronco.position.y = 0.31
	tronco.material_override = palha
	_topo.add_child(tronco)
	for lado: float in [-1.0, 1.0]:
		var braco := MeshInstance3D.new()
		var brm := CylinderMesh.new()
		brm.top_radius = 0.05
		brm.bottom_radius = 0.05
		brm.height = 0.5
		brm.radial_segments = 6
		braco.mesh = brm
		braco.rotation.z = PI * 0.5
		braco.position = Vector3(lado * 0.42, 0.45, 0)
		braco.material_override = madeira
		_topo.add_child(braco)
	var cab := MeshInstance3D.new()
	var cm := SphereMesh.new()
	cm.radius = 0.17
	cm.height = 0.34
	cm.radial_segments = 8
	cm.rings = 5
	cab.mesh = cm
	cab.position.y = 0.78
	cab.material_override = palha
	_topo.add_child(cab)


func receber_golpe(info: Dictionary) -> Dictionary:
	var dano := float(info.get("dano", 1.0))
	total += dano
	_vel += float(info.get("empurrao", 1.0)) * 1.2
	var dir: Vector3 = info.get("dir", Vector3.FORWARD)
	var ponto: Vector3 = info.get("ponto", global_position + Vector3(0, 1.2, 0))
	Sons.tocar_3d("acerto_forte" if info.get("forte", false) else "acerto", ponto)
	VFX.impacto(str(info.get("efeito", "faisca")), ponto, dir)
	_topo.set_meta("dir", dir)
	var de: Node = info.get("de")
	if de is Pessoa:
		var p := de as Pessoa
		if str(info.get("tipo", "")) == "magia":
			Evolucao.treinar(p, "fluxo", 0.15)
		else:
			Evolucao.treinar(p, "forca", 0.25)
			p.congelar(0.05)
		Evolucao.ganhar_xp(p, dano * 0.12, "treino")
	Barramento.emitir("dano", {"alvo": "boneco", "origem": Pessoa._id_de(de), "valor": dano, "posicao": ponto, "tipo": str(info.get("tipo", ""))})
	return {"resultado": "acerto", "dano": dano}


func receber_dano(dano: float, _de: Node, _tipo := "") -> void:
	total += dano


func _physics_process(delta: float) -> void:
	# mola: balança e volta
	_vel += -_giro * 60.0 * delta
	_vel *= 1.0 - 4.0 * delta
	_giro += _vel * delta
	var dir: Vector3 = _topo.get_meta("dir", Vector3.FORWARD)
	var eixo := Vector3(dir.z, 0, -dir.x).normalized() if dir.length() > 0.01 else Vector3.RIGHT
	_topo.basis = Basis(eixo, clampf(_giro, -0.6, 0.6))
