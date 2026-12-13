class_name Ceu
extends Node3D
## Céu, sol, lua, névoa e luz ambiente, seguindo o Relógio do mundo.

var ambiente: WorldEnvironment
var env: Environment
var sol: DirectionalLight3D
var lua: DirectionalLight3D
var ceu_mat: ShaderMaterial
var nevoa_base := 0.0024
var fator_nevoa := 1.0  ## o editor de mundo tira a névoa na vista de cima
var nublado := 0.0           # clima: 0 céu limpo, 1 fechado
var tinta := Color.WHITE     # magias e eventos globais tingem o céu
var forca_tinta := 0.0
var escuridao := 0.0          # magias de ambiente escurecem o mundo
var fator_clima := 1.0        # o Clima engrossa a névoa (neblina, chuva)
var clarao := 0.0             # relâmpago


func _init() -> void:
	name = "Ceu"
	env = Environment.new()
	var sky := Sky.new()
	ceu_mat = ShaderMaterial.new()
	ceu_mat.shader = load("res://mundo/ceu.gdshader")
	sky.sky_material = ceu_mat
	sky.radiance_size = Sky.RADIANCE_SIZE_64
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_sky_contribution = 0.85
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_white = 6.0
	var tm := OS.get_environment("TONEMAP")
	if tm == "aces":
		env.tonemap_mode = Environment.TONE_MAPPER_ACES
		env.tonemap_white = 1.0
		env.tonemap_exposure = 1.0
	elif tm == "agx":
		env.tonemap_mode = Environment.TONE_MAPPER_AGX
		env.tonemap_exposure = 1.1
	elif tm == "linear":
		env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	env.glow_enabled = true
	env.glow_intensity = 0.55
	env.glow_bloom = 0.04
	env.glow_hdr_threshold = 1.1
	env.fog_enabled = true
	env.fog_density = nevoa_base
	env.fog_sky_affect = 0.8
	env.fog_aerial_perspective = 0.25
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.08
	ambiente = WorldEnvironment.new()
	ambiente.environment = env
	add_child(ambiente)
	sol = DirectionalLight3D.new()
	sol.name = "Sol"
	sol.shadow_enabled = true
	sol.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sol.directional_shadow_max_distance = 90.0
	sol.shadow_bias = 0.04
	sol.shadow_normal_bias = 1.2
	add_child(sol)
	lua = DirectionalLight3D.new()
	lua.name = "Lua"
	lua.light_color = Color("8aa0d8")
	lua.shadow_enabled = false
	add_child(lua)


func _ready() -> void:
	sol.shadow_enabled = bool(Config.graficos.get("sombras", true))
	atualizar()


func _process(_d: float) -> void:
	atualizar()


func atualizar() -> void:
	var dia := Relogio.claridade()
	var ang := Relogio.angulo_sol()
	# o sol nasce no leste (x+) e passa um pouco ao sul
	var dir_sol := Vector3(cos(ang), sin(ang), 0.35).normalized()
	if ang < 0.0:
		dir_sol = Vector3(cos(ang), sin(ang), 0.35).normalized()
	var dir_lua := -dir_sol
	dir_lua.y = absf(dir_lua.y) * 0.8 + 0.2
	dir_lua = dir_lua.normalized()
	_apontar(sol, dir_sol)
	_apontar(lua, dir_lua)
	var altura_sol := maxf(dir_sol.y, 0.0)
	var crep := clampf(1.0 - altura_sol * 3.0, 0.0, 1.0) * clampf(dir_sol.y * 6.0 + 1.0, 0.0, 1.0)
	sol.light_energy = lerpf(0.0, 1.2, smoothstep(-0.05, 0.25, dir_sol.y)) * (1.0 - nublado * 0.6) * (1.0 - escuridao * 0.85)
	sol.light_color = Color("ffd9a6").lerp(Color("ff9a5a"), crep * 0.8)
	if forca_tinta > 0.0:
		# poderes globais tingem a luz e a névoa também (o céu fica escondido pela névoa)
		sol.light_color = sol.light_color.lerp(tinta.lightened(0.35), forca_tinta * 0.6)
		sol.light_energy *= 1.0 - forca_tinta * clampf(1.0 - tinta.v, 0.0, 1.0) * 0.75
	sol.visible = sol.light_energy > 0.01
	lua.light_energy = (1.0 - dia) * 0.28
	lua.visible = lua.light_energy > 0.01
	ceu_mat.set_shader_parameter("dia", dia * (1.0 - nublado * 0.35) * (1.0 - escuridao * 0.8))
	ceu_mat.set_shader_parameter("crepusculo", crep)
	ceu_mat.set_shader_parameter("dir_sol", dir_sol)
	ceu_mat.set_shader_parameter("dir_lua", dir_lua)
	ceu_mat.set_shader_parameter("nuvens", lerpf(0.3, 0.95, nublado))
	ceu_mat.set_shader_parameter("tinta_magica", tinta)
	ceu_mat.set_shader_parameter("forca_tinta", forca_tinta)
	env.ambient_light_energy = lerpf(0.15, 0.5, dia) * (1.0 - escuridao * 0.7) * (1.0 - nublado * 0.3) + clarao * 2.5
	env.fog_light_color = Color("eccfa0").lerp(Color("8a9096"), clampf(nublado * 1.1, 0.0, 1.0)).lerp(Color("1a2236"), 1.0 - dia).lerp(Color("ffb07a"), crep * 0.4 * (1.0 - nublado)).lerp(tinta, forca_tinta * 0.85)
	env.fog_density = nevoa_base * (1.0 + nublado * 2.0) * lerpf(1.6, 1.0, dia) * fator_nevoa * fator_clima
	env.glow_intensity = lerpf(0.8, 0.55, dia)


func _apontar(luz: DirectionalLight3D, dir: Vector3) -> void:
	var alvo := -dir
	var up := Vector3.UP if absf(alvo.y) < 0.99 else Vector3.FORWARD
	luz.basis = Basis.looking_at(alvo, up)
