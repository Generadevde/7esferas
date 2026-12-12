class_name Destroco
extends MeshInstance3D
## Pedaço que cai (de uma construção ou árvore). Física simples e barata:
## gravidade, giro, bate no chão (altura do terreno) e assenta; fica como
## escombro um tempo e some. Sem corpos rígidos: aguenta muitos de uma vez.

const MAX := 60
static var ativos: Array = []

var vel := Vector3.ZERO
var giro := Vector3.ZERO
var mundo: Mundo
var meia_altura := 0.5
var _parado := 0.0
var _vida := 90.0


static func de_peca(pc: PecaConstrucao, m: Mundo, empurrao: Vector3) -> Destroco:
	if pc == null or pc.malha == null or not pc.is_inside_tree():
		return null
	var d := Destroco.new()
	d.mesh = pc.malha.mesh
	d.material_override = pc.malha.material_override
	d.mundo = m
	var raiz := m.entidades if m and m.entidades else pc.get_tree().current_scene
	raiz.add_child(d)
	d.global_transform = pc.global_transform
	d.meia_altura = pc.malha.mesh.get_aabb().size.y * 0.5
	d.vel = empurrao * 2.0 + Vector3(randf_range(-0.6, 0.6), randf_range(0.0, 1.0), randf_range(-0.6, 0.6))
	d.giro = Vector3(randf_range(-1.5, 1.5), randf_range(-0.6, 0.6), randf_range(-1.5, 1.5))
	_registrar(d)
	return d


## Árvore derrubada: tomba para longe da explosão.
static func de_arvore(mesh: Mesh, t: Transform3D, m: Mundo, longe_de: Vector3, queimada: bool, mat: Material) -> Destroco:
	var d := Destroco.new()
	d.mesh = mesh
	d.mundo = m
	if queimada:
		FormaPeca.materiais()
		var q := StandardMaterial3D.new()
		q.albedo_color = Color(0.08, 0.06, 0.05)
		q.roughness = 1.0
		d.material_override = q
	else:
		d.material_override = mat
	(m.entidades if m and m.entidades else null).add_child(d)
	d.global_transform = t
	var fora := t.origin - longe_de
	fora.y = 0
	fora = fora.normalized() if fora.length() > 0.1 else Vector3.RIGHT
	d.giro = fora.cross(Vector3.UP) * -1.3
	d.meia_altura = 0.3
	d.vel = Vector3(0, 0.5, 0)
	d.set_meta("arvore", true)
	_registrar(d)
	return d


static func _registrar(d: Destroco) -> void:
	ativos.append(d)
	while ativos.size() > MAX:
		var velho: Variant = ativos.pop_front()
		if is_instance_valid(velho):
			(velho as Node).queue_free()


func _process(delta: float) -> void:
	_vida -= delta
	if _vida <= 0.0:
		ativos.erase(self)
		queue_free()
		return
	if _parado > 2.5:
		return
	var arvore := has_meta("arvore")
	if arvore:
		# tomba girando em volta da base até deitar
		var up := global_transform.basis.y
		if up.dot(Vector3.UP) > 0.05:
			var eixo := giro.normalized()
			global_transform.basis = Basis(eixo, giro.length() * delta * (1.2 + (1.0 - up.dot(Vector3.UP)) * 3.0)) * global_transform.basis
		else:
			_parado += delta
		return
	vel.y -= 14.0 * delta
	global_position += vel * delta
	global_transform.basis = Basis.from_euler(giro * delta) * global_transform.basis
	var chao := mundo.dados.altura(global_position.x, global_position.z) if mundo and mundo.dados else 0.0
	if global_position.y - meia_altura * 0.4 < chao:
		global_position.y = chao + meia_altura * 0.4
		if absf(vel.y) > 2.0:
			vel = Vector3(vel.x * 0.4, -vel.y * 0.25, vel.z * 0.4)
			giro *= 0.5
			Sons.tocar_3d("queda", global_position, -10.0, randf_range(0.8, 1.2))
		else:
			vel = Vector3.ZERO
			giro = giro.move_toward(Vector3.ZERO, delta * 4.0)
			_parado += delta
