class_name PreviaMagia
extends SubViewportContainer
## Arena pequena da prévia do editor de magias: chão, céu, quem lança e
## bonecos (e uma pessoa) para acertar. A magia roda no mesmo executor do
## jogo. Arraste para girar a câmera; a roda aproxima.

signal terminou(inst: InstanciaMagia)

var vp: SubViewport
var mundo3d: Node3D
var camera: Camera3D
var lancador: Pessoa
var alvos: Array = []
var distancia_alvos := 10.0:
	set(v):
		distancia_alvos = v
		_posicionar_alvos()
var _giro := 0.6
var _altura := 0.32
var _zoom := 19.0
var _arrastando := false
var atual: InstanciaMagia
var _soltar_em := -1.0
## Ir a um instante (linha do tempo): roda de novo 4 vezes mais rápido, com 4
## vezes mais passos de física (o resultado é o mesmo de rodar normal), e para lá.
var _parar_em := -1.0
var _ticks_antes := 0


func _ready() -> void:
	stretch = true
	mouse_filter = Control.MOUSE_FILTER_STOP
	vp = SubViewport.new()
	vp.own_world_3d = true
	vp.msaa_3d = Viewport.MSAA_2X
	add_child(vp)
	mundo3d = Node3D.new()
	mundo3d.name = "Previa"
	vp.add_child(mundo3d)
	var env := WorldEnvironment.new()
	var e := Environment.new()
	var ceu := Sky.new()
	var cm := ProceduralSkyMaterial.new()
	cm.sky_top_color = Color("6f8fb0")
	cm.sky_horizon_color = Color("c9d2d6")
	cm.ground_horizon_color = Color("9aa39a")
	cm.ground_bottom_color = Color("4d5a45")
	ceu.sky_material = cm
	e.background_mode = Environment.BG_SKY
	e.sky = ceu
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color("b9c3c9")
	e.ambient_light_energy = 0.55
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	e.glow_enabled = true
	e.glow_intensity = 0.6
	e.glow_bloom = 0.05
	e.glow_hdr_threshold = 1.1
	e.fog_enabled = true
	e.fog_light_color = Color("b8c3c8")
	e.fog_density = 0.006
	env.environment = e
	mundo3d.add_child(env)
	var sol := DirectionalLight3D.new()
	sol.light_color = Color("ffe9c9")
	sol.light_energy = 1.1
	sol.shadow_enabled = true
	sol.rotation_degrees = Vector3(-48, 35, 0)
	mundo3d.add_child(sol)
	# chão
	var chao := StaticBody3D.new()
	chao.collision_layer = 1
	var cs := CollisionShape3D.new()
	var bx := BoxShape3D.new()
	bx.size = Vector3(160, 1, 160)
	cs.shape = bx
	cs.position.y = -0.5
	chao.add_child(cs)
	var mi := MeshInstance3D.new()
	var pl := PlaneMesh.new()
	pl.size = Vector2(160, 160)
	mi.mesh = pl
	var m := StandardMaterial3D.new()
	m.albedo_color = Color("5d7a43")
	m.roughness = 1.0
	mi.material_override = m
	chao.add_child(mi)
	mundo3d.add_child(chao)
	var grade := MeshInstance3D.new()
	var anel := VisualMagia.malha("plano")
	grade.mesh = anel
	var mg := ShaderMaterial.new()
	mg.shader = VisualMagia.shader(VisualMagia.SH_CIRCULO)
	mg.set_shader_parameter("cor", Color(1, 1, 1, 1))
	mg.set_shader_parameter("intensidade", 0.12)
	mg.set_shader_parameter("giro", 0.0)
	grade.material_override = mg
	grade.scale = Vector3.ONE * 4.0
	grade.position.y = 0.02
	mundo3d.add_child(grade)
	camera = Camera3D.new()
	camera.fov = 55
	camera.far = 600
	mundo3d.add_child(camera)
	_criar_lancador({})
	for i in 3:
		var b := Boneco.new()
		mundo3d.add_child(b)
		alvos.append(b)
	var f := GeradorPessoas.gerar(4242, {"idade": 28.0, "sexo": "Male"})
	f["id"] = "alvo_previa"
	f["nome"] = "Alvo"
	var p := Pessoa.new(f)
	mundo3d.add_child(p)
	alvos.append(p)
	_posicionar_alvos()
	VisualMagia.raiz_forcada = mundo3d


func _exit_tree() -> void:
	if VisualMagia.raiz_forcada == mundo3d:
		VisualMagia.raiz_forcada = null


func _criar_lancador(f_extra: Dictionary) -> void:
	if lancador and is_instance_valid(lancador):
		lancador.queue_free()
	var f := GeradorPessoas.gerar(77, {"idade": 26.0, "sexo": "Female", "esfera": "energia"})
	f["id"] = "lancador_previa"
	f["nome"] = "Quem lança"
	for k: String in f_extra:
		f[k] = f_extra[k]
	lancador = Pessoa.new(f)
	mundo3d.add_child(lancador)
	lancador.global_position = Vector3(0, 0.05, 0)
	lancador.rotation.y = 0.0


func _posicionar_alvos() -> void:
	for i in alvos.size():
		var a: Node3D = alvos[i]
		if not is_instance_valid(a):
			continue
		var x: float = [0.0, -3.0, 3.0, 1.6][i]
		var z: float = -distancia_alvos - float([0.0, 1.5, 1.5, 4.0][i])
		a.global_position = Vector3(x, 0.05, z)
		if a is Pessoa:
			(a as Pessoa).rotation.y = PI


## Recomeça: quem lança e o alvo voltam inteiros e para o lugar.
func recomecar() -> void:
	if atual and is_instance_valid(atual):
		atual.cancelar()
	for n: Node in mundo3d.get_children():
		if n is InstanciaMagia or n is NucleoMagia or n is RastroMagia or n is CPUParticles3D:
			n.queue_free()
	InstanciaMagia.projeteis.clear()
	InstanciaMagia.feixes.clear()
	InstanciaMagia.barreiras.clear()
	for a: Node3D in alvos:
		if a is Pessoa:
			var p := a as Pessoa
			p.estados.limpar()
			p.estado = "normal"
			p.atributos.encher()
			p.corpo.tocar("parado", 0.1)
		elif a is Boneco:
			(a as Boneco).total = 0.0
	lancador.estados.limpar()
	lancador.estado = "normal"
	lancador.atributos.encher()
	lancador.global_position = Vector3(0, 0.05, 0)
	lancador.rotation.y = 0.0
	lancador.corpo.tocar("parado", 0.1)
	_posicionar_alvos()


## Lança a magia na prévia. `segurar` = segundos segurando a carga.
func testar(def: Dictionary, segurar := 0.0) -> InstanciaMagia:
	recomecar()
	var alvo: Node3D = alvos[0]
	var mira := alvo.global_position + Vector3(0, 1.0, 0)
	atual = InstanciaMagia.lancar(lancador, def, mira, alvo)
	atual.segurando = segurar > 0.0
	_soltar_em = segurar
	atual.terminou.connect(func(i: InstanciaMagia) -> void: terminou.emit(i))
	return atual


func ir_para(def: Dictionary, segurar: float, t: float) -> void:
	parar_corrida()
	testar(def, segurar)
	_parar_em = t
	_ticks_antes = Engine.physics_ticks_per_second
	Engine.physics_ticks_per_second = _ticks_antes * 4
	Engine.max_physics_steps_per_frame = 16
	Engine.time_scale = 1.0
	if t <= 0.001:
		_parar_em = 0.0


## Chegou no instante pedido? (uma vez: depois volta a física normal)
func chegou_no_ponto() -> bool:
	if _parar_em < 0.0 or atual == null or not is_instance_valid(atual):
		return false
	if atual.duracao_total >= _parar_em - 0.02 or atual.acabou():
		parar_corrida()
		return true
	return false


func parar_corrida() -> void:
	if _ticks_antes > 0:
		Engine.physics_ticks_per_second = _ticks_antes
		Engine.max_physics_steps_per_frame = 8
		_ticks_antes = 0
	_parar_em = -1.0


func _process(delta: float) -> void:
	# indo a um instante: acelera, mas sem passar dele (quadro lento = passo menor)
	if _parar_em >= 0.0 and atual and is_instance_valid(atual):
		var real := delta / maxf(Engine.time_scale, 0.0001)
		var falta := _parar_em - atual.duracao_total
		Engine.time_scale = clampf(falta / maxf(real, 1.0 / 240.0), 0.05, 4.0)
	if _soltar_em > 0.0:
		_soltar_em -= delta
		if _soltar_em <= 0.0 and atual and is_instance_valid(atual):
			atual.segurando = false
	var alvo := Vector3(0, 1.2, -distancia_alvos * 0.45)
	var pos := alvo + Vector3(sin(_giro) * cos(_altura), sin(_altura), cos(_giro) * cos(_altura)) * _zoom
	camera.look_at_from_position(pos, alvo, Vector3.UP)


func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseButton:
		var b := e as InputEventMouseButton
		if b.button_index == MOUSE_BUTTON_LEFT:
			_arrastando = b.pressed
		elif b.pressed and b.button_index == MOUSE_BUTTON_WHEEL_UP:
			_zoom = maxf(3.0, _zoom * 0.9)
		elif b.pressed and b.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_zoom = minf(80.0, _zoom * 1.1)
	elif e is InputEventMouseMotion and _arrastando:
		var m := e as InputEventMouseMotion
		_giro -= m.relative.x * 0.01
		_altura = clampf(_altura + m.relative.y * 0.006, 0.05, 1.4)
