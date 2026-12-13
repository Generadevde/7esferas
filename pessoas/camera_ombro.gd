class_name CameraOmbro
extends Node3D
## Câmera de ombro com mira (3ª pessoa) e 1ª pessoa (tecla V).
## Segue uma Pessoa. Gira com o mouse. Tem tremor (respeita a acessibilidade).

var alvo: Pessoa
var camera: Camera3D
var braco: SpringArm3D
var guinada := 0.0          # yaw
var arfagem := -0.25        # pitch
var primeira_pessoa := false
var mira := false
var distancia := 2.9
var ombro := 0.62
var _tremor := 0.0
var _t := 0.0
var _dist_atual := 2.9
var _fov_base := 70.0


func _init() -> void:
	name = "Camera"
	top_level = true
	add_to_group("camera_jogador")
	braco = SpringArm3D.new()
	braco.collision_mask = 1
	braco.margin = 0.15
	add_child(braco)
	var forma := SphereShape3D.new()
	forma.radius = 0.2
	braco.shape = forma
	camera = Camera3D.new()
	camera.near = 0.05
	camera.far = 2500.0
	braco.add_child(camera)


func _ready() -> void:
	_fov_base = float(Config.graficos.get("fov", 70.0))
	camera.fov = _fov_base
	camera.current = true
	if alvo:
		braco.add_excluded_object(alvo.get_rid())
		guinada = alvo.rotation.y


func girar(dx: float, dy: float) -> void:
	var s := float(Config.controle.get("sensibilidade", 0.25)) * 0.01
	guinada -= dx * s
	var inv := -1.0 if Config.controle.get("inverter_y", false) else 1.0
	arfagem = clampf(arfagem - dy * s * inv, deg_to_rad(-75), deg_to_rad(70))


func trocar_pessoa() -> void:
	primeira_pessoa = not primeira_pessoa
	camera.cull_mask = 0xFFFFF & ~Corpo.CAMADA_CABECA if primeira_pessoa else 0xFFFFF


func tremer(forca: float) -> void:
	_tremor = maxf(_tremor, forca * float(Config.acessibilidade.get("tremor", 1.0)))


func _process(delta: float) -> void:
	if alvo == null or not is_instance_valid(alvo):
		return
	_t += delta
	var esc := alvo.corpo.scale.y if alvo.corpo else 1.0
	if primeira_pessoa:
		global_position = alvo.cabeca() + Vector3(0, 0.08, 0)
		braco.spring_length = 0.0
		braco.position = Vector3.ZERO
		basis = Basis.from_euler(Vector3(arfagem, guinada, 0))
		camera.position = Vector3(0, 0, -0.12)
	else:
		var foco := alvo.posicao_visual() + Vector3(0, 1.5 * esc, 0)
		var quer_dist := (1.55 if mira else distancia) * maxf(esc, 0.7)
		# dentro da armadura gigante a câmera sobe e se afasta para ver o gigante
		var gig := ColossoMagia.de(alvo)
		if gig and gig.fase >= 1:
			foco.y += gig.altura * 0.3
			quer_dist = maxf(quer_dist, gig.altura * (0.9 if mira else 1.25))
		global_position = global_position.lerp(foco, clampf(18.0 * delta, 0.0, 1.0)) if global_position.distance_to(foco) < 4.0 else foco
		basis = Basis.from_euler(Vector3(arfagem, guinada, 0))
		_dist_atual = lerpf(_dist_atual, quer_dist, clampf(10.0 * delta, 0.0, 1.0))
		braco.spring_length = _dist_atual
		braco.position = Vector3(ombro * (1.0 if not mira else 0.85) * maxf(esc, 0.7), 0.05, 0)
	var quer_fov := _fov_base - (12.0 if mira else 0.0) + (6.0 if alvo.estado == "normal" and alvo.querer_correr and alvo.velocity.length() > 5.0 else 0.0)
	camera.fov = lerpf(camera.fov, quer_fov, clampf(8.0 * delta, 0.0, 1.0))
	if _tremor > 0.001:
		var a := _tremor * _tremor
		camera.h_offset = (sin(_t * 47.0) + sin(_t * 31.0) * 0.5) * a * 0.15
		camera.v_offset = (sin(_t * 53.0) + sin(_t * 23.0) * 0.5) * a * 0.15
		_tremor = maxf(0.0, _tremor - delta * 1.8)
	else:
		camera.h_offset = 0.0
		camera.v_offset = 0.0


## Para onde a câmera olha, no chão (sem subir/descer).
func frente_plana() -> Vector3:
	return Vector3(-sin(guinada), 0, -cos(guinada))


func direita_plana() -> Vector3:
	return Vector3(cos(guinada), 0, -sin(guinada))


## Quem está no meio da tela (pessoa ou boneco), ou null.
func alvo_na_mira(alcance := 250.0) -> Node3D:
	var origem := camera.global_position
	var dir := -camera.global_transform.basis.z
	var q := PhysicsRayQueryParameters3D.create(origem, origem + dir * alcance, 1 | 2 | 4)
	if alvo:
		q.exclude = [alvo.get_rid()]
	var r := get_world_3d().direct_space_state.intersect_ray(q)
	if r.is_empty():
		return null
	var c: Object = r["collider"]
	if c is Node3D and (c as Node3D).is_in_group("alvos"):
		return c as Node3D
	return null


## O ponto do mundo que está no meio da tela (a mira).
func ponto_mira(alcance := 250.0) -> Vector3:
	var origem := camera.global_position
	var dir := -camera.global_transform.basis.z
	var q := PhysicsRayQueryParameters3D.create(origem, origem + dir * alcance, 1 | 2 | 4)
	if alvo:
		q.exclude = [alvo.get_rid()]
	var r := get_world_3d().direct_space_state.intersect_ray(q)
	if r.is_empty():
		return origem + dir * alcance
	return r["position"]
