class_name VFX
extends RefCounted
## Efeitos visuais curtos e reaproveitáveis (impactos, faíscas, poeira, clarões,
## anéis). As magias usam o estúdio de efeitos (etapa 3), que monta camadas
## com estas mesmas peças. Tudo se apaga sozinho no fim.

static var _tex_ponto: GradientTexture2D
static var _tex_anel: GradientTexture2D
static var _tex_fumaca: GradientTexture2D
static var _mats := {}


static func tex_ponto() -> GradientTexture2D:
	if _tex_ponto == null:
		var g := Gradient.new()
		g.set_color(0, Color(1, 1, 1, 1))
		g.set_color(1, Color(1, 1, 1, 0))
		g.add_point(0.25, Color(1, 1, 1, 0.85))
		_tex_ponto = GradientTexture2D.new()
		_tex_ponto.gradient = g
		_tex_ponto.fill = GradientTexture2D.FILL_RADIAL
		_tex_ponto.fill_from = Vector2(0.5, 0.5)
		_tex_ponto.fill_to = Vector2(0.5, 0.0)
		_tex_ponto.width = 64
		_tex_ponto.height = 64
	return _tex_ponto


static func tex_anel() -> GradientTexture2D:
	if _tex_anel == null:
		var g := Gradient.new()
		g.offsets = PackedFloat32Array([0.0, 0.62, 0.8, 0.9, 1.0])
		g.colors = PackedColorArray([Color(1, 1, 1, 0), Color(1, 1, 1, 0), Color(1, 1, 1, 1), Color(1, 1, 1, 0.4), Color(1, 1, 1, 0)])
		_tex_anel = GradientTexture2D.new()
		_tex_anel.gradient = g
		_tex_anel.fill = GradientTexture2D.FILL_RADIAL
		_tex_anel.fill_from = Vector2(0.5, 0.5)
		_tex_anel.fill_to = Vector2(0.5, 0.0)
		_tex_anel.width = 128
		_tex_anel.height = 128
	return _tex_anel


static func tex_fumaca() -> GradientTexture2D:
	if _tex_fumaca == null:
		var g := Gradient.new()
		g.offsets = PackedFloat32Array([0.0, 0.5, 1.0])
		g.colors = PackedColorArray([Color(1, 1, 1, 0.7), Color(1, 1, 1, 0.35), Color(1, 1, 1, 0)])
		_tex_fumaca = GradientTexture2D.new()
		_tex_fumaca.gradient = g
		_tex_fumaca.fill = GradientTexture2D.FILL_RADIAL
		_tex_fumaca.fill_from = Vector2(0.5, 0.5)
		_tex_fumaca.fill_to = Vector2(0.5, 0.0)
		_tex_fumaca.width = 64
		_tex_fumaca.height = 64
	return _tex_fumaca


## Material de partícula: "aditivo" (brilha) ou "misto" (fumaça, poeira).
static func material(tipo: String, tex: Texture2D) -> StandardMaterial3D:
	var chave := tipo + str(tex.get_instance_id())
	if _mats.has(chave):
		return _mats[chave]
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	if tipo == "aditivo":
		m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.vertex_color_use_as_albedo = true
	m.albedo_texture = tex
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.no_depth_test = false
	m.disable_receive_shadows = true
	_mats[chave] = m
	return m


static func _raiz() -> Node:
	var t := Engine.get_main_loop() as SceneTree
	return t.current_scene if t.current_scene else t.root


static func _quad(tam: float) -> QuadMesh:
	var q := QuadMesh.new()
	q.size = Vector2(tam, tam)
	return q


static func _particulas(pos: Vector3, qtd: int, vida: float, mat: StandardMaterial3D, tam: float) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.one_shot = true
	p.explosiveness = 0.95
	p.amount = maxi(1, qtd)
	p.lifetime = vida
	p.mesh = _quad(tam)
	p.material_override = mat
	p.local_coords = false
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_raiz().add_child(p)
	p.global_position = pos
	p.emitting = true
	p.finished.connect(p.queue_free)
	return p


static func _rampa(cor: Color, fim := Color(1, 1, 1, 0)) -> Gradient:
	var g := Gradient.new()
	g.set_color(0, cor)
	g.set_color(1, Color(cor.r, cor.g, cor.b, 0) if fim.a == 0 else fim)
	return g


## Faíscas de soco (pequenas, rápidas).
static func faiscas(pos: Vector3, dir: Vector3, cor := Color(1.0, 0.85, 0.55), qtd := 14, forca := 1.0) -> void:
	var p := _particulas(pos, qtd, 0.32, material("aditivo", tex_ponto()), 0.09 * forca)
	p.direction = dir.normalized() if dir.length() > 0.01 else Vector3.UP
	p.spread = 55.0
	p.initial_velocity_min = 2.5 * forca
	p.initial_velocity_max = 6.5 * forca
	p.gravity = Vector3(0, -6, 0)
	p.damping_min = 2.0
	p.damping_max = 5.0
	p.scale_amount_min = 0.5
	p.scale_amount_max = 1.3
	p.color_ramp = _rampa(Color(cor.r * 2.2, cor.g * 2.2, cor.b * 2.2, 1.0))
	var curva := Curve.new()
	curva.add_point(Vector2(0, 1))
	curva.add_point(Vector2(1, 0.1))
	p.scale_amount_curve = curva


## Poeira de chute, queda ou impacto no chão.
static func poeira(pos: Vector3, forca := 1.0, cor := Color(0.62, 0.55, 0.44, 0.7)) -> void:
	var p := _particulas(pos, int(10 * forca), 0.9, material("misto", tex_fumaca()), 0.45 * forca)
	p.direction = Vector3.UP
	p.spread = 80.0
	p.initial_velocity_min = 0.6
	p.initial_velocity_max = 2.2 * forca
	p.gravity = Vector3(0, -0.6, 0)
	p.damping_min = 1.5
	p.damping_max = 3.0
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 0.25 * forca
	p.scale_amount_min = 0.6
	p.scale_amount_max = 1.4
	var curva := Curve.new()
	curva.add_point(Vector2(0, 0.5))
	curva.add_point(Vector2(1, 1.8))
	p.scale_amount_curve = curva
	p.color_ramp = _rampa(cor)


## Clarão curto (respeita a configuração de clarões da acessibilidade).
static func clarao(pos: Vector3, cor: Color, tam := 1.0, dur := 0.14) -> void:
	var f := float(Config.acessibilidade.get("flashes", 1.0))
	if f <= 0.01:
		return
	var mi := MeshInstance3D.new()
	mi.mesh = _quad(tam)
	var m := material("aditivo", tex_ponto()).duplicate() as StandardMaterial3D
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.albedo_color = Color(cor.r * 3.0, cor.g * 3.0, cor.b * 3.0, 0.9 * f)
	m.vertex_color_use_as_albedo = false
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_raiz().add_child(mi)
	mi.global_position = pos
	var tw := mi.create_tween()
	tw.set_parallel(true)
	tw.tween_property(mi, "scale", Vector3.ONE * 1.8, dur)
	tw.tween_property(m, "albedo_color:a", 0.0, dur)
	tw.chain().tween_callback(mi.queue_free)


## Anel que se abre (aparar, onda de choque).
static func anel(pos: Vector3, normal: Vector3, cor: Color, raio := 1.0, dur := 0.35) -> void:
	var mi := MeshInstance3D.new()
	var q := _quad(1.0)
	mi.mesh = q
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.albedo_texture = tex_anel()
	m.albedo_color = Color(cor.r * 2.5, cor.g * 2.5, cor.b * 2.5, 1.0)
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_raiz().add_child(mi)
	mi.global_position = pos
	var n := normal.normalized() if normal.length() > 0.01 else Vector3.UP
	var up := Vector3.UP if absf(n.dot(Vector3.UP)) < 0.95 else Vector3.RIGHT
	mi.global_basis = Basis.looking_at(n, up)
	mi.scale = Vector3.ONE * 0.2
	var tw := mi.create_tween()
	tw.set_parallel(true)
	tw.tween_property(mi, "scale", Vector3.ONE * raio * 2.0, dur).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(m, "albedo_color:a", 0.0, dur)
	tw.chain().tween_callback(mi.queue_free)


## Luz que pisca (impactos fortes).
static func luz(pos: Vector3, cor: Color, energia := 3.0, alcance := 5.0, dur := 0.2) -> void:
	var l := OmniLight3D.new()
	l.light_color = cor
	l.light_energy = energia * float(Config.acessibilidade.get("flashes", 1.0))
	l.omni_range = alcance
	l.shadow_enabled = false
	_raiz().add_child(l)
	l.global_position = pos
	var tw := l.create_tween()
	tw.tween_property(l, "light_energy", 0.0, dur)
	tw.tween_callback(l.queue_free)


## Atalho: efeito de impacto pelo nome usado nos golpes.
static func impacto(nome: String, pos: Vector3, dir: Vector3) -> void:
	match nome:
		"faisca":
			faiscas(pos, -dir + Vector3.UP * 0.3, Color(1.0, 0.85, 0.6), 10, 0.8)
			clarao(pos, Color(1, 0.9, 0.7), 0.5, 0.08)
		"faisca_forte":
			faiscas(pos, -dir + Vector3.UP * 0.3, Color(1.0, 0.8, 0.5), 22, 1.2)
			clarao(pos, Color(1, 0.85, 0.6), 0.9, 0.12)
			anel(pos, dir, Color(1, 0.85, 0.6), 0.6, 0.22)
		"poeira":
			faiscas(pos, -dir + Vector3.UP * 0.4, Color(1.0, 0.9, 0.7), 8, 0.9)
			poeira(pos - Vector3(0, 0.6, 0), 0.7)
			clarao(pos, Color(1, 0.9, 0.75), 0.6, 0.1)
		"poeira_forte":
			faiscas(pos, -dir + Vector3.UP * 0.4, Color(1.0, 0.85, 0.6), 18, 1.3)
			poeira(pos - Vector3(0, 0.6, 0), 1.2)
			clarao(pos, Color(1, 0.85, 0.6), 1.0, 0.13)
			anel(pos, dir, Color(1, 0.9, 0.7), 0.8, 0.25)
		"aparar":
			faiscas(pos, Vector3.UP, Color(0.7, 0.85, 1.0), 26, 1.4)
			anel(pos, dir, Color(0.65, 0.8, 1.0), 0.9, 0.3)
			clarao(pos, Color(0.7, 0.85, 1.0), 1.1, 0.16)
			luz(pos, Color(0.6, 0.75, 1.0), 2.5, 4.0, 0.2)
		"defesa":
			faiscas(pos, -dir + Vector3.UP * 0.5, Color(0.85, 0.85, 0.9), 8, 0.7)
		"nenhum":
			pass
		_:
			faiscas(pos, -dir, Color(1, 1, 1), 8, 0.7)


## Imagem residual: uma cópia translúcida da pose de agora, que fica onde a
## pessoa estava e some devagar (Botas de Cronávia).
static func imagem_residual(p: Node3D, cor := Color(0.55, 0.75, 1.0, 0.5), dur := 1.4) -> Node3D:
	if not (p is Pessoa) or not ((p as Pessoa).corpo is Corpo):
		return null
	var c := (p as Pessoa).corpo as Corpo
	if c.esqueleto == null:
		return null
	var copia := c.esqueleto.duplicate() as Skeleton3D
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = cor
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.disable_receive_shadows = true
	for n: Node in copia.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		mi.material_override = m
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.layers = 1
	var raiz := Node3D.new()
	raiz.name = "ImagemResidual"
	_raiz().add_child(raiz)
	raiz.global_transform = c.esqueleto.global_transform
	raiz.add_child(copia)
	copia.transform = Transform3D.IDENTITY
	p.set_meta("imagem_residual_no", raiz)
	var tw := raiz.create_tween()
	tw.tween_property(m, "albedo_color:a", 0.0, dur).set_ease(Tween.EASE_IN)
	tw.tween_callback(raiz.queue_free)
	return raiz


## A imagem residual leva o golpe e se desfaz em faíscas.
static func quebrar_imagem(p: Node3D) -> void:
	var n: Variant = p.get_meta("imagem_residual_no") if p.has_meta("imagem_residual_no") else null
	var pos := p.global_position + Vector3(0, 1.0, 0)
	if n is Node3D and is_instance_valid(n):
		pos = (n as Node3D).global_position + Vector3(0, 1.0, 0)
		(n as Node3D).queue_free()
	faiscas(pos, Vector3.UP, Color(0.6, 0.8, 1.0), 22, 0.8)
