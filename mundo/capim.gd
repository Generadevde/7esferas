class_name Capim
extends MultiMeshInstance3D
## Capim de verdade (lâminas finas com vento) em volta da câmera.
## Refeito numa thread quando a câmera anda alguns metros.

var dados: DadosTerreno
var alvo: Node3D
var raio := 30.0
var espaco := 0.42      # distância média entre tufos
var densidade := 1.0    # Config "capim"

var _ultimo := Vector3(1e9, 0, 1e9)
var _tarefa := -1
var _resultado: Variant = null
var _mutex := Mutex.new()
var _versao := -1


func _init(d: DadosTerreno) -> void:
	dados = d
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.mesh = Formas.tufo_capim(7)
	var m := ShaderMaterial.new()
	m.shader = load("res://mundo/vegetacao.gdshader")
	m.set_shader_parameter("capim", true)
	m.set_shader_parameter("balanco", 0.22)
	m.set_shader_parameter("rigidez", 1.0)
	m.set_shader_parameter("some_longe", true)
	m.set_shader_parameter("raio", raio)
	material_override = m
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	name = "Capim"


func _ready() -> void:
	densidade = float(Config.graficos.get("capim", 1.0))


func _exit_tree() -> void:
	if _tarefa >= 0:
		WorkerThreadPool.wait_for_task_completion(_tarefa)


func _process(_d: float) -> void:
	var _perfil_t := Perfil.t0()
	_process_medido(_d)
	Perfil.soma("capim", _perfil_t)


func _process_medido(_d: float) -> void:
	if _tarefa >= 0 and WorkerThreadPool.is_task_completed(_tarefa):
		WorkerThreadPool.wait_for_task_completion(_tarefa)
		_tarefa = -1
		_mutex.lock()
		var r: Variant = _resultado
		_resultado = null
		_mutex.unlock()
		if r != null:
			_aplicar(r)
	if alvo == null or densidade <= 0.0:
		visible = densidade > 0.0
		return
	var p := alvo.global_position
	if _tarefa < 0 and (Vector2(p.x - _ultimo.x, p.z - _ultimo.z).length() > raio * 0.25 or dados.versao != _versao):
		_ultimo = p
		_versao = dados.versao
		_tarefa = WorkerThreadPool.add_task(_calcular.bind(p), false, "capim")


func refazer() -> void:
	_versao = -1


func _calcular(centro: Vector3) -> void:
	var passo := espaco / sqrt(maxf(densidade, 0.05))
	var xs := PackedFloat32Array()
	var x0 := floorf((centro.x - raio) / passo) * passo
	var z0 := floorf((centro.z - raio) / passo) * passo
	var n := int(raio * 2.0 / passo)
	var rng := RandomNumberGenerator.new()
	for j in n:
		for i in n:
			var gx := x0 + i * passo
			var gz := z0 + j * passo
			rng.seed = hash(Vector2i(int(gx * 10.0), int(gz * 10.0)))
			var x := gx + rng.randf_range(-0.45, 0.45) * passo
			var z := gz + rng.randf_range(-0.45, 0.45) * passo
			if Vector2(x - centro.x, z - centro.z).length() > raio or not dados.dentro(x, z):
				continue
			var h := dados.altura(x, z)
			if h < dados.nivel_mar + 0.4:
				continue
			var inc := dados.inclinacao(x, z)
			if inc > 0.3:
				continue
			var mis := dados.mistura_bioma(x, z, h)
			if rng.randf() > mis[7] * 1.2:
				continue
			var pint := dados.pintura_vertice(int(roundf(x)), int(roundf(z)), h, inc, mis)
			var bloqueio := maxf(maxf(pint[0] * 1.3, pint[1] * 1.6), maxf(pint[2] * 1.6, pint[3] * 2.0))
			# lama, cascalho e cinzas não têm capim; musgo tem pouco
			bloqueio = maxf(bloqueio, maxf(maxf(pint[4] * 1.6, pint[5] * 1.6), maxf(pint[6] * 0.8, pint[7] * 1.8)))
			if rng.randf() < bloqueio:
				continue
			var esc := rng.randf_range(0.18, 0.42) * (1.0 - bloqueio * 0.5)
			var b := Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(rng.randf_range(0.8, 1.3), esc, rng.randf_range(0.8, 1.3)))
			var t := Transform3D(b, Vector3(x, h - 0.02, z))
			xs.append_array([t.basis.x.x, t.basis.y.x, t.basis.z.x, t.origin.x, t.basis.x.y, t.basis.y.y, t.basis.z.y, t.origin.y, t.basis.x.z, t.basis.y.z, t.basis.z.z, t.origin.z])
	var mc := dados.mistura_bioma(centro.x, centro.z)
	_mutex.lock()
	_resultado = {"xs": xs, "cor": Color(mc[0], mc[1], mc[2])}
	_mutex.unlock()


func _aplicar(r: Dictionary) -> void:
	var xs: PackedFloat32Array = r["xs"]
	var n := xs.size() / 12
	multimesh.instance_count = 0
	multimesh.instance_count = n
	multimesh.buffer = xs
	custom_aabb = AABB(_ultimo - Vector3(raio + 2, 60, raio + 2), Vector3(raio * 2 + 4, 120, raio * 2 + 4))
	(material_override as ShaderMaterial).set_shader_parameter("raio", raio)
	# o capim toma a cor da grama do bioma onde a câmera está
	var cor: Color = (r["cor"] as Color).linear_to_srgb()
	(material_override as ShaderMaterial).set_shader_parameter("cor1", cor.darkened(0.12))
	(material_override as ShaderMaterial).set_shader_parameter("cor2", cor.lightened(0.06))


func quantos() -> int:
	return multimesh.instance_count
