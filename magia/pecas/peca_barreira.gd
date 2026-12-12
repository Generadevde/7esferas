class_name PecaBarreira
extends PecaMagia
## Barreira: cúpula em volta de quem lançou (ou parede na frente) que segura
## projéteis, feixes e explosões de outras magias até a resistência acabar.

var b: Dictionary
var no: MeshInstance3D
var mat: ShaderMaterial


func comecar() -> void:
	var forma := str(p.get("forma", "cupula"))
	var raio := inst.raio_efetivo(float(p.get("raio", 2.5)))
	var vida := float(p.get("vida", 80.0)) * pow(inst.forca_funcional / 10.0, 0.6)
	no = MeshInstance3D.new()
	mat = VisualMagia.mat_aura(inst.cor2(p), 0.9)
	mat.set_shader_parameter("hexagonos", 1.4)
	mat.set_shader_parameter("dentro", 0.06)
	mat.set_shader_parameter("fresnel_pot", 2.2)
	no.material_override = mat
	no.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	VisualMagia.raiz().add_child(no)
	var centro: Vector3
	var normal := Vector3.ZERO
	var o := inst.origem(p, ctx)
	if forma == "parede":
		var box := BoxMesh.new()
		box.size = Vector3(raio * 2.0, 3.2, 0.25)
		no.mesh = box
		var dir: Vector3 = o["dir"]
		dir.y = 0
		dir = dir.normalized() if dir.length() > 0.01 else Vector3.FORWARD
		normal = dir
		centro = inst.no_chao(inst.dono.global_position + dir * 2.2) + Vector3(0, 1.6, 0)
		no.global_position = centro
		no.look_at(centro + dir, Vector3.UP)
	else:
		no.mesh = VisualMagia.malha("esfera")
		centro = inst.dono.global_position + Vector3(0, 0.9, 0) if str(p.get("origem", "")) in ["anterior", "si", "mao", "peito", "olhos"] else o["pos"]
		no.global_position = centro
		no.scale = Vector3.ONE * 0.1
		no.create_tween().tween_property(no, "scale", Vector3.ONE * raio * 2.0, 0.25).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
	b = {"inst": inst, "tipo": forma, "centro": centro, "raio": raio, "normal": normal, "largura": raio * 2.0, "altura": 3.2,
		"vida": vida, "vida_max": vida, "no": no, "mat": mat, "reflete": bool(p.get("reflete", false)), "absorve": float(p.get("absorve", 0.0))}
	InstanciaMagia.barreiras.append(b)
	VisualMagia.anel_chao(inst.no_chao(centro), raio * 1.2, inst.cor2(p), 0.5, 0.1, 2.0)
	inst.som("defesa", centro, 0.0, 0.7)
	var pe := pessoa()
	if pe:
		pe.corpo.tocar("magia_lancar", 0.08, 1.4, true)


func processar(dt: float) -> void:
	t += dt
	if not is_instance_valid(no):
		acabar()
		return
	if bool(p.get("segue", true)) and str(b["tipo"]) == "cupula" and is_instance_valid(inst.dono):
		var c := inst.dono.global_position + Vector3(0, 0.9, 0)
		b["centro"] = c
		no.global_position = c
	var f := float(b["vida"]) / maxf(1.0, float(b["vida_max"]))
	mat.set_shader_parameter("intensidade", lerpf(mat.get_shader_parameter("intensidade"), 0.5 + 0.5 * f, minf(1.0, dt * 6.0)))
	if float(b["vida"]) <= 0.0:
		PecaBarreira.quebrar(b)
		acabar()
	elif t >= float(p.get("duracao", 6.0)):
		_sumir()
		acabar()


func _sumir() -> void:
	InstanciaMagia.barreiras.erase(b)
	b["vida"] = 0.0
	if is_instance_valid(no):
		var tw := no.create_tween()
		tw.tween_method(func(v: float) -> void: mat.set_shader_parameter("intensidade", v), 0.8, 0.0, 0.35)
		tw.tween_callback(no.queue_free)


func cancelar() -> void:
	_sumir()
	terminou = true


static func dentro(bb: Dictionary, pos: Vector3, folga := 0.0) -> bool:
	var c: Vector3 = bb["centro"]
	if str(bb["tipo"]) == "cupula":
		return c.distance_to(pos) < float(bb["raio"]) + folga
	var n: Vector3 = bb["normal"]
	var d := pos - c
	var lado := n.cross(Vector3.UP).normalized()
	return absf(d.dot(n)) < 0.2 + folga and absf(d.dot(lado)) < float(bb["largura"]) * 0.5 and absf(d.y) < float(bb["altura"]) * 0.5


## Um segmento atravessa a parede?
static func cruza(bb: Dictionary, a: Vector3, c2: Vector3) -> bool:
	if str(bb["tipo"]) != "parede":
		return false
	var c: Vector3 = bb["centro"]
	var n: Vector3 = bb["normal"]
	var da := (a - c).dot(n)
	var db := (c2 - c).dot(n)
	if signf(da) == signf(db):
		return false
	var t := da / (da - db)
	var ponto := a.lerp(c2, t)
	var lado := n.cross(Vector3.UP).normalized()
	var d := ponto - c
	return absf(d.dot(lado)) < float(bb["largura"]) * 0.5 and absf(d.y) < float(bb["altura"]) * 0.5


## Onde uma linha bate na barreira (para os feixes). Devolve a distância ou -1.
static func raio_bate(bb: Dictionary, origem: Vector3, dir: Vector3, comp: float) -> float:
	var c: Vector3 = bb["centro"]
	if str(bb["tipo"]) == "cupula":
		var r := float(bb["raio"])
		if origem.distance_to(c) < r:
			return -1.0
		var oc := origem - c
		var bq := oc.dot(dir)
		var cq := oc.dot(oc) - r * r
		var disc := bq * bq - cq
		if disc < 0.0:
			return -1.0
		var tt := -bq - sqrt(disc)
		return tt if tt > 0.0 and tt < comp else -1.0
	var n: Vector3 = bb["normal"]
	var den := dir.dot(n)
	if absf(den) < 0.0001:
		return -1.0
	var tt2 := (c - origem).dot(n) / den
	if tt2 <= 0.0 or tt2 > comp:
		return -1.0
	var ponto := origem + dir * tt2
	var lado := n.cross(Vector3.UP).normalized()
	var d := ponto - c
	if absf(d.dot(lado)) < float(bb["largura"]) * 0.5 and absf(d.y) < float(bb["altura"]) * 0.5:
		return tt2
	return -1.0


## Se alguém está protegido por uma cúpula que não é de quem ataca.
static func protegendo(pos: Vector3, atacante: InstanciaMagia) -> Dictionary:
	for bb: Dictionary in InstanciaMagia.barreiras:
		if bb["inst"] != atacante and str(bb["tipo"]) == "cupula" and float(bb["vida"]) > 0.0 and dentro(bb, pos):
			return bb
	return {}


static func levar(bb: Dictionary, dano: float, ponto: Vector3) -> void:
	bb["vida"] = float(bb["vida"]) - dano
	var m: ShaderMaterial = bb["mat"]
	if m:
		m.set_shader_parameter("intensidade", 2.6)
	VFX.faiscas(ponto, Vector3.UP, (m.get_shader_parameter("cor") as Color) if m else Color.WHITE, 12, 1.0)
	Sons.tocar_3d("defesa", ponto, -4.0, 1.3)
	if float(bb["vida"]) <= 0.0:
		quebrar(bb)


static func quebrar(bb: Dictionary) -> void:
	if not InstanciaMagia.barreiras.has(bb):
		return
	InstanciaMagia.barreiras.erase(bb)
	bb["vida"] = 0.0
	var no: MeshInstance3D = bb["no"]
	if is_instance_valid(no):
		var cor: Color = (bb["mat"] as ShaderMaterial).get_shader_parameter("cor")
		var p := VisualMagia.particulas(60, 1.0, 0.16, cor.lerp(Color.WHITE, 0.5), Color(cor, 0))
		p.one_shot = true
		p.explosiveness = 1.0
		p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE_SURFACE
		p.emission_sphere_radius = float(bb["raio"])
		p.direction = Vector3.UP
		p.spread = 180.0
		p.initial_velocity_min = 2.0
		p.initial_velocity_max = 5.0
		p.gravity = Vector3(0, -8, 0)
		VisualMagia.raiz().add_child(p)
		p.global_position = bb["centro"]
		p.emitting = true
		VisualMagia.sumir(p, 1.5)
		Sons.tocar_3d("aparar", bb["centro"], 2.0, 0.7)
		no.queue_free()
		Barramento.emitir("barreira_quebrou", {"posicao": bb["centro"]})
