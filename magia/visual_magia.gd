class_name VisualMagia
extends RefCounted
## Estúdio de efeitos em código: monta as camadas de cada magia (núcleo,
## aura, luz, partículas sugadas, rastro, faíscas, fumaça, ondas, círculos,
## fragmentos) a partir de um preset de material e das cores da magia.
## Os presets são só conjuntos de valores dos shaders (magia/shaders).

const SH_NUCLEO := "res://magia/shaders/nucleo.gdshader"
const SH_AURA := "res://magia/shaders/aura.gdshader"
const SH_FEIXE := "res://magia/shaders/feixe.gdshader"
const SH_ANEL := "res://magia/shaders/anel_chao.gdshader"
const SH_CIRCULO := "res://magia/shaders/circulo.gdshader"
const SH_RASTRO := "res://magia/shaders/rastro.gdshader"

## Presets de material (seção 13): valores do shader do núcleo.
const PRESETS := {
	"plasma": {"ruido_escala": 3.0, "ruido_vel": 1.4, "fresnel_pot": 2.0, "brilho": 1.35},
	"fogo": {"ruido_escala": 4.0, "ruido_vel": 2.6, "fresnel_pot": 1.6, "brilho": 1.5},
	"gelo": {"ruido_escala": 2.0, "ruido_vel": 0.3, "fresnel_pot": 2.6, "brilho": 1.1, "facetas": 1.0},
	"lava": {"ruido_escala": 2.5, "ruido_vel": 0.5, "fresnel_pot": 1.4, "brilho": 1.3, "escuro": 0.45},
	"cristal": {"ruido_escala": 1.5, "ruido_vel": 0.2, "fresnel_pot": 3.0, "brilho": 1.2, "facetas": 1.0},
	"sombra": {"ruido_escala": 3.5, "ruido_vel": 1.0, "fresnel_pot": 1.4, "brilho": 1.2, "escuro": 0.9},
	"vazio": {"ruido_escala": 2.0, "ruido_vel": 0.6, "fresnel_pot": 4.0, "brilho": 1.6, "escuro": 1.0},
	"cosmica": {"ruido_escala": 2.2, "ruido_vel": 0.4, "fresnel_pot": 2.2, "brilho": 1.2, "estrelas": 1.0, "escuro": 0.5},
	"espiritual": {"ruido_escala": 2.0, "ruido_vel": 0.8, "fresnel_pot": 1.2, "brilho": 1.1},
	"temporal": {"ruido_escala": 1.6, "ruido_vel": 0.5, "fresnel_pot": 2.2, "brilho": 1.2, "bandas": 1.0},
	"metal": {"ruido_escala": 6.0, "ruido_vel": 0.1, "fresnel_pot": 3.5, "brilho": 0.9, "facetas": 1.0},
	"eletricidade": {"ruido_escala": 7.0, "ruido_vel": 5.0, "fresnel_pot": 1.8, "brilho": 1.6, "tremor": 0.6},
	"natureza": {"ruido_escala": 3.0, "ruido_vel": 0.6, "fresnel_pot": 2.0, "brilho": 1.0},
	"agua": {"ruido_escala": 2.4, "ruido_vel": 1.1, "fresnel_pot": 2.4, "brilho": 1.0},
}

static var _shaders := {}
static var _malhas := {}
## O editor de magias põe aqui o mundo da prévia (as magias nascem nele).
static var raiz_forcada: Node


static func shader(caminho: String) -> Shader:
	if not _shaders.has(caminho):
		_shaders[caminho] = load(caminho)
	return _shaders[caminho]


static func qualidade() -> float:
	match str(Config.graficos.get("qualidade", "media")):
		"baixa":
			return 0.45
		"alta":
			return 1.4
	return 1.0


static func raiz() -> Node:
	if raiz_forcada and is_instance_valid(raiz_forcada) and raiz_forcada.is_inside_tree():
		return raiz_forcada
	var t := Engine.get_main_loop() as SceneTree
	var cena := t.current_scene
	if cena and cena.get("mundo") and (cena.get("mundo") as Node).get("entidades"):
		return (cena.get("mundo") as Node).get("entidades")
	return cena if cena else t.root


# ---------------------------------------------------------------- materiais

static func mat_nucleo(preset: String, cor: Color, cor2: Color, brilho := 1.0) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = shader(SH_NUCLEO)
	var p: Dictionary = PRESETS.get(preset, PRESETS["plasma"])
	for k: String in p:
		m.set_shader_parameter(k, p[k])
	m.set_shader_parameter("cor", cor)
	m.set_shader_parameter("cor2", cor2)
	m.set_shader_parameter("brilho", float(p.get("brilho", 2.0)) * brilho)
	return m


static func mat_aura(cor: Color, intensidade := 1.0, fresnel := 1.6) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = shader(SH_AURA)
	m.set_shader_parameter("cor", cor)
	m.set_shader_parameter("intensidade", intensidade)
	m.set_shader_parameter("fresnel_pot", fresnel)
	return m


static func mat_rastro(brilho := 2.0) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = shader(SH_RASTRO)
	m.set_shader_parameter("brilho", brilho)
	return m


# ---------------------------------------------------------------- malhas

static func malha(forma: String) -> Mesh:
	if _malhas.has(forma):
		return _malhas[forma]
	var m: Mesh
	match forma:
		"cristal":
			# octaedro alongado feito de dois cones
			var st := SurfaceTool.new()
			st.begin(Mesh.PRIMITIVE_TRIANGLES)
			var topo := Vector3(0, 0.75, 0)
			var baixo := Vector3(0, -0.75, 0)
			var lados := 6
			for i in lados:
				var a1 := i * TAU / lados
				var a2 := (i + 1) * TAU / lados
				var p1 := Vector3(cos(a1), 0, sin(a1)) * 0.42
				var p2 := Vector3(cos(a2), 0, sin(a2)) * 0.42
				for tri: Array in [[topo, p2, p1], [baixo, p1, p2]]:
					var nrm := ((tri[1] as Vector3) - (tri[0] as Vector3)).cross((tri[2] as Vector3) - (tri[0] as Vector3)).normalized()
					for v: Vector3 in tri:
						st.set_normal(nrm)
						st.add_vertex(v)
			m = st.commit()
		"anel":
			var t := TorusMesh.new()
			t.inner_radius = 0.35
			t.outer_radius = 0.5
			t.rings = 32
			t.ring_segments = 12
			m = t
		"cubo":
			var b := BoxMesh.new()
			b.size = Vector3.ONE * 0.75
			m = b
		"espada":
			m = _lamina(1.4, 0.16, 0.05, 0.35)
		"lanca":
			m = _lamina(1.9, 0.1, 0.05, 0.5)
		"cilindro":
			var cl := CylinderMesh.new()
			cl.top_radius = 0.5
			cl.bottom_radius = 0.5
			cl.height = 1.0
			cl.radial_segments = 16
			cl.rings = 1
			cl.cap_top = false
			cl.cap_bottom = false
			m = cl
		"plano":
			var pl := PlaneMesh.new()
			pl.size = Vector2(2, 2)
			m = pl
		_:
			var s := SphereMesh.new()
			s.radius = 0.5
			s.height = 1.0
			s.radial_segments = 24
			s.rings = 12
			m = s
	_malhas[forma] = m
	return m


## Lâmina low poly (espada, lança) apontando para -Z.
static func _lamina(comp: float, larg: float, esp: float, cabo: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var ponta := Vector3(0, 0, -comp)
	var base_e := Vector3(-larg, 0, -cabo)
	var base_d := Vector3(larg, 0, -cabo)
	var cima := Vector3(0, esp, -cabo)
	var baixo := Vector3(0, -esp, -cabo)
	var guarda_e := Vector3(-larg * 2.2, 0, -cabo + 0.02)
	var guarda_d := Vector3(larg * 2.2, 0, -cabo + 0.02)
	var fim := Vector3(0, 0, 0)
	var tris := [[ponta, base_e, cima], [ponta, cima, base_d], [ponta, baixo, base_e], [ponta, base_d, baixo],
		[guarda_e, cima, guarda_d], [guarda_e, guarda_d, baixo], [fim, cima, base_e], [fim, base_d, cima], [fim, base_e, baixo], [fim, baixo, base_d]]
	for tri: Array in tris:
		var nrm := ((tri[1] as Vector3) - (tri[0] as Vector3)).cross((tri[2] as Vector3) - (tri[0] as Vector3)).normalized()
		for v: Vector3 in tri:
			st.set_normal(nrm)
			st.add_vertex(v)
	return st.commit()


# ---------------------------------------------------------------- peças visuais

## Partículas que brilham (aditivas) num ponto.
static func particulas(qtd: int, vida: float, tam: float, cor_ini: Color, cor_fim := Color(1, 1, 1, 0), fumaca := false) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.amount = maxi(2, int(qtd * qualidade()))
	p.lifetime = vida
	p.local_coords = false
	var quad := QuadMesh.new()
	quad.size = Vector2(tam, tam)
	quad.material = VFX.material("misto" if fumaca else "aditivo", VFX.tex_fumaca() if fumaca else VFX.tex_ponto())
	p.mesh = quad
	var g := Gradient.new()
	g.set_color(0, cor_ini)
	g.set_color(1, cor_fim)
	p.color_ramp = g
	return p


static func luz(cor: Color, energia: float, alcance: float) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.light_color = cor
	l.light_energy = energia
	l.omni_range = alcance
	l.shadow_enabled = false
	return l


## Some com o tempo e se apaga (para nós soltos no mundo).
static func sumir(n: Node, seg: float) -> void:
	var t := n.get_tree().create_timer(seg, false)
	t.timeout.connect(func() -> void:
		if is_instance_valid(n):
			n.queue_free())


## Clarão forte com luz (respeita "flashes" da acessibilidade).
static func clarao(pos: Vector3, cor: Color, tam: float, dur := 0.18) -> void:
	var f := float(Config.acessibilidade.get("flashes", 1.0))
	if f <= 0.01:
		return
	VFX.clarao(pos, cor.lerp(Color.WHITE, 0.4), tam * f, dur)
	VFX.luz(pos, cor, 8.0 * f, tam * 5.0, dur * 1.6)


## Anel no chão que se abre e some.
static func anel_chao(pos: Vector3, raio_final: float, cor: Color, dur := 0.6, espessura := 0.14, intensidade := 2.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = malha("plano")
	var m := ShaderMaterial.new()
	m.shader = shader(SH_ANEL)
	m.set_shader_parameter("cor", cor)
	m.set_shader_parameter("espessura", espessura)
	m.set_shader_parameter("intensidade", intensidade)
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	raiz().add_child(mi)
	mi.global_position = pos + Vector3(0, 0.08, 0)
	mi.scale = Vector3.ONE * 0.1
	var tw := mi.create_tween()
	tw.set_parallel(true)
	tw.tween_property(mi, "scale", Vector3.ONE * raio_final, dur).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tw.tween_method(func(v: float) -> void: m.set_shader_parameter("intensidade", v), intensidade, 0.0, dur).set_ease(Tween.EASE_IN)
	tw.chain().tween_callback(mi.queue_free)
	return mi


## Círculo mágico (no chão ou atrás da mão).
static func circulo(cor: Color, raio: float) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = malha("plano")
	var m := ShaderMaterial.new()
	m.shader = shader(SH_CIRCULO)
	m.set_shader_parameter("cor", cor)
	m.set_shader_parameter("intensidade", 1.1)
	m.set_shader_parameter("aparecer", 0.0)
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.scale = Vector3.ONE * raio
	mi.tree_entered.connect(func() -> void:
		mi.create_tween().tween_method(func(v: float) -> void: m.set_shader_parameter("aparecer", v), 0.0, 1.0, 0.45), CONNECT_ONE_SHOT)
	return mi


static func apagar_circulo(mi: MeshInstance3D, dur := 0.4) -> void:
	if not is_instance_valid(mi):
		return
	var m := mi.material_override as ShaderMaterial
	var tw := mi.create_tween()
	tw.tween_method(func(v: float) -> void: m.set_shader_parameter("intensidade", v), 1.1, 0.0, dur)
	tw.tween_callback(mi.queue_free)


## Raio elétrico em zigue-zague entre dois pontos.
static func raio_eletrico(a: Vector3, b: Vector3, cor: Color, dur := 0.25, largura := 0.12) -> void:
	var mi := MeshInstance3D.new()
	var im := ImmediateMesh.new()
	mi.mesh = im
	mi.material_override = mat_rastro(3.0)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	raiz().add_child(mi)
	var pontos: Array = [a]
	var segs := maxi(4, int(a.distance_to(b) / 0.7))
	var dir := (b - a)
	var lado := dir.cross(Vector3.UP).normalized()
	if lado.length() < 0.1:
		lado = Vector3.RIGHT
	var cima := lado.cross(dir).normalized()
	for i in range(1, segs):
		var t := float(i) / segs
		var desvio := (lado * randf_range(-1, 1) + cima * randf_range(-1, 1)) * 0.35 * sin(t * PI) * minf(2.0, dir.length() * 0.12)
		pontos.append(a + dir * t + desvio)
	pontos.append(b)
	var cam := mi.get_viewport().get_camera_3d()
	im.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in pontos.size() - 1:
		var p1: Vector3 = pontos[i]
		var p2: Vector3 = pontos[i + 1]
		var olhar := (cam.global_position - p1).normalized() if cam else Vector3.UP
		var l := (p2 - p1).cross(olhar).normalized() * largura
		for v: Array in [[p1 - l, 0.0], [p1 + l, 1.0], [p2 + l, 1.0], [p1 - l, 0.0], [p2 + l, 1.0], [p2 - l, 0.0]]:
			im.surface_set_color(cor.lerp(Color.WHITE, 0.35))
			im.surface_set_uv(Vector2(0, v[1]))
			im.surface_add_vertex(v[0])
	im.surface_end()
	VFX.luz((a + b) * 0.5, cor, 3.0, 6.0, dur)
	var m := mi.material_override as ShaderMaterial
	var tw := mi.create_tween()
	tw.tween_method(func(v: float) -> void: m.set_shader_parameter("brilho", v), 3.5, 0.0, dur)
	tw.tween_callback(mi.queue_free)


## A explosão completa: clarão, bola que cresce e se desfaz, casca, onda no
## chão, faíscas, brasas, fumaça e pedaços do chão.
static func explosao(pos: Vector3, raio: float, preset: String, cor: Color, cor2: Color, brilho := 1.0, no_chao := true) -> void:
	var r := raiz()
	var q := qualidade()
	clarao(pos, cor.lerp(cor2, 0.5), raio * 0.45, 0.16)
	var dur := clampf(0.45 + raio * 0.04, 0.45, 1.6)
	# bola de energia (aditiva: brilha e deixa ver através)
	var bola := MeshInstance3D.new()
	bola.mesh = malha("esfera")
	var mb := mat_aura(cor, 2.4 * brilho, 0.9)
	mb.set_shader_parameter("dentro", 0.55)
	mb.set_shader_parameter("ruido_escala", 3.5)
	mb.set_shader_parameter("ruido_vel", 3.0)
	bola.material_override = mb
	bola.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	r.add_child(bola)
	bola.global_position = pos
	bola.scale = Vector3.ONE * raio * 0.3
	var tw := bola.create_tween()
	tw.set_parallel(true)
	tw.tween_property(bola, "scale", Vector3.ONE * raio * 1.35, dur * 0.55).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_EXPO)
	tw.tween_method(func(v: float) -> void: mb.set_shader_parameter("intensidade", v), 2.4 * brilho, 0.0, dur).set_ease(Tween.EASE_IN)
	tw.chain().tween_callback(bola.queue_free)
	# miolo branco-quente que some rápido
	var quente := MeshInstance3D.new()
	quente.mesh = malha("esfera")
	var mq := mat_aura(cor2.lerp(Color.WHITE, 0.5), 3.0 * brilho, 0.6)
	mq.set_shader_parameter("dentro", 1.0)
	quente.material_override = mq
	quente.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	r.add_child(quente)
	quente.global_position = pos
	quente.scale = Vector3.ONE * raio * 0.7
	var tq := quente.create_tween()
	tq.set_parallel(true)
	tq.tween_property(quente, "scale", Vector3.ONE * raio * 0.2, 0.25).set_ease(Tween.EASE_IN)
	tq.tween_method(func(v: float) -> void: mq.set_shader_parameter("intensidade", v), 3.0 * brilho, 0.0, 0.25)
	tq.chain().tween_callback(quente.queue_free)
	# chamas (línguas de energia que se abrem e somem)
	var ch := particulas(int(26 + raio * 4), dur * 1.1, raio * 0.6, cor2.lerp(Color.WHITE, 0.2), Color(cor.darkened(0.3), 0.0))
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.25, 0.7, 1.0])
	g.colors = PackedColorArray([cor2.lerp(Color.WHITE, 0.3), cor2, cor, Color(cor.darkened(0.5), 0.0)])
	ch.color_ramp = g
	ch.one_shot = true
	ch.explosiveness = 0.9
	ch.direction = Vector3.UP
	ch.spread = 180.0
	ch.initial_velocity_min = raio * 1.2
	ch.initial_velocity_max = raio * 2.6
	ch.damping_min = raio * 2.0
	ch.damping_max = raio * 3.0
	ch.gravity = Vector3(0, raio * 0.6, 0)
	ch.scale_amount_min = 0.6
	ch.scale_amount_max = 1.3
	var curva := Curve.new()
	curva.add_point(Vector2(0, 0.4))
	curva.add_point(Vector2(0.3, 1.0))
	curva.add_point(Vector2(1, 0.6))
	ch.scale_amount_curve = curva
	ch.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	ch.emission_sphere_radius = raio * 0.35
	r.add_child(ch)
	ch.global_position = pos
	ch.emitting = true
	sumir(ch, dur * 1.3 + 0.2)
	# casca (onda de choque no ar)
	var casca := MeshInstance3D.new()
	casca.mesh = malha("esfera")
	var ma := mat_aura(cor.lerp(cor2, 0.2), 0.8, 3.5)
	ma.set_shader_parameter("dentro", 0.0)
	casca.material_override = ma
	casca.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	r.add_child(casca)
	casca.global_position = pos
	casca.scale = Vector3.ONE * raio * 0.4
	var tw2 := casca.create_tween()
	tw2.set_parallel(true)
	tw2.tween_property(casca, "scale", Vector3.ONE * raio * 1.9, dur * 0.6).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tw2.tween_method(func(v: float) -> void: ma.set_shader_parameter("intensidade", v), 1.1, 0.0, dur * 0.6)
	tw2.chain().tween_callback(casca.queue_free)
	# luz que dura um pouco mais
	var l := luz(cor, 6.0 * brilho, raio * 3.5)
	r.add_child(l)
	l.global_position = pos + Vector3(0, raio * 0.3, 0)
	l.create_tween().tween_property(l, "light_energy", 0.0, dur * 1.6)
	sumir(l, dur * 1.7)
	# anéis no chão
	if no_chao:
		anel_chao(pos, raio * 1.8, cor.lerp(cor2, 0.4), dur * 1.1, 0.1, 1.8)
		anel_chao(pos, raio * 1.1, cor, dur * 1.5, 0.3, 1.0)
	# faíscas
	var f := particulas(int(46 + raio * 6), 0.9, 0.18 + raio * 0.01, cor2.lerp(Color.WHITE, 0.2), Color(cor, 0))
	f.one_shot = true
	f.explosiveness = 0.95
	f.direction = Vector3.UP
	f.spread = 90.0
	f.initial_velocity_min = raio * 2.0
	f.initial_velocity_max = raio * 5.0
	f.gravity = Vector3(0, -9, 0)
	f.damping_min = 1.0
	f.damping_max = 3.0
	f.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	f.emission_sphere_radius = raio * 0.3
	r.add_child(f)
	f.global_position = pos
	f.emitting = true
	sumir(f, 1.6)
	# brasas que sobem devagar
	var b := particulas(int(18 + raio * 3), 2.2, 0.1, cor.lerp(Color.WHITE, 0.2), Color(cor, 0))
	b.one_shot = true
	b.explosiveness = 0.7
	b.direction = Vector3.UP
	b.spread = 60.0
	b.initial_velocity_min = 1.0
	b.initial_velocity_max = 3.0
	b.gravity = Vector3(0, 1.2, 0)
	b.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	b.emission_sphere_radius = raio * 0.8
	r.add_child(b)
	b.global_position = pos
	b.emitting = true
	sumir(b, 2.8)
	# fumaça
	var fm := particulas(int(10 + raio * 2), 2.4, 1.2 + raio * 0.35, Color(0.22, 0.2, 0.2, 0.55), Color(0.3, 0.28, 0.27, 0.0), true)
	fm.one_shot = true
	fm.explosiveness = 0.85
	fm.direction = Vector3.UP
	fm.spread = 70.0
	fm.initial_velocity_min = raio * 0.5
	fm.initial_velocity_max = raio * 1.4
	fm.gravity = Vector3(0, 0.6, 0)
	fm.damping_min = 1.5
	fm.damping_max = 2.5
	fm.scale_amount_min = 0.7
	fm.scale_amount_max = 1.4
	fm.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	fm.emission_sphere_radius = raio * 0.4
	r.add_child(fm)
	fm.global_position = pos
	fm.emitting = true
	sumir(fm, 3.0)
	# pedaços do chão
	if no_chao and q > 0.5:
		var pd := CPUParticles3D.new()
		pd.amount = int((10 + raio * 2) * q)
		pd.lifetime = 1.4
		pd.one_shot = true
		pd.explosiveness = 1.0
		var cubo := BoxMesh.new()
		cubo.size = Vector3.ONE * (0.12 + raio * 0.02)
		var mp := StandardMaterial3D.new()
		mp.albedo_color = Color(0.36, 0.3, 0.22)
		mp.roughness = 1.0
		cubo.material = mp
		pd.mesh = cubo
		pd.direction = Vector3.UP
		pd.spread = 50.0
		pd.initial_velocity_min = raio * 1.5
		pd.initial_velocity_max = raio * 3.5
		pd.gravity = Vector3(0, -16, 0)
		pd.angular_velocity_min = -400
		pd.angular_velocity_max = 400
		pd.scale_amount_min = 0.5
		pd.scale_amount_max = 1.3
		pd.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
		pd.emission_sphere_radius = raio * 0.3
		r.add_child(pd)
		pd.global_position = pos
		pd.emitting = true
		sumir(pd, 2.0)


## Coluna de luz (teleporte, chegada).
static func coluna(pos: Vector3, cor: Color, altura := 3.0, dur := 0.5) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = malha("cilindro")
	var m := mat_aura(cor, 2.0)
	m.set_shader_parameter("dentro", 0.45)
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	raiz().add_child(mi)
	mi.global_position = pos + Vector3(0, altura * 0.5, 0)
	mi.scale = Vector3(0.9, altura, 0.9)
	var tw := mi.create_tween()
	tw.set_parallel(true)
	tw.tween_property(mi, "scale", Vector3(0.05, altura * 1.3, 0.05), dur).set_ease(Tween.EASE_IN)
	tw.tween_method(func(v: float) -> void: m.set_shader_parameter("intensidade", v), 2.0, 0.0, dur)
	tw.chain().tween_callback(mi.queue_free)
	var p := particulas(30, 0.8, 0.12, cor.lerp(Color.WHITE, 0.5), Color(cor, 0))
	p.one_shot = true
	p.explosiveness = 0.8
	p.direction = Vector3.UP
	p.spread = 20.0
	p.initial_velocity_min = 2.0
	p.initial_velocity_max = 6.0
	p.gravity = Vector3.ZERO
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
	p.emission_ring_axis = Vector3.UP
	p.emission_ring_radius = 0.6
	p.emission_ring_inner_radius = 0.4
	p.emission_ring_height = 0.1
	raiz().add_child(p)
	p.global_position = pos
	p.emitting = true
	sumir(p, 1.2)
	clarao(pos + Vector3(0, 1, 0), cor, 1.2, 0.15)
