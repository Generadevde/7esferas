class_name ProjetilFisico
extends Node3D
## Flecha, virote ou arma arremessada (ITENS 03): voa com gravidade e
## arrasto, cai com a distância, atravessa até "perfura" alvos (perdendo
## força), para em parede de magia (a barreira leva o dano), em construção ou
## no chão. Parou no chão: finca e pode ser recolhida (a arma arremessada
## sempre; a flecha às vezes). Com "retorna" (Arco do Eco) volta para quem
## atirou e a munição volta para a bolsa.

const ARRASTO := 0.02
const VIDA_MAX := 8.0
const CHANCE_RECOLHER := 0.5

var dono: Node3D
var vel := Vector3.ZERO
var info := {}
var _t := 0.0
var _atingidos := {}
var _perfura := 1
var _parado := false
var _voltando := false
var _visual: Node3D
## Chamado onde parou (frasco que quebra).
var ao_parar: Callable


static func criar(quem: Node3D, de: Vector3, velocidade: Vector3, dados: Dictionary) -> ProjetilFisico:
	var p := ProjetilFisico.new()
	p.dono = quem
	p.vel = velocidade
	p.info = dados
	p._perfura = maxi(1, int(dados.get("perfura", 1)))
	var raiz: Node = quem.get_parent() if quem and quem.get_parent() else (Engine.get_main_loop() as SceneTree).root
	if quem is Pessoa and (quem as Pessoa).mundo and (quem as Pessoa).mundo.entidades:
		raiz = (quem as Pessoa).mundo.entidades
	raiz.add_child(p)
	p.global_position = de
	p._montar()
	Barramento.emitir("disparo", {"origem": Pessoa._id_de(quem), "posicao": de})
	return p


func _montar() -> void:
	_visual = Node3D.new()
	add_child(_visual)
	var item := str(info.get("item", info.get("frasco", "")))
	if item != "":
		var mi := MeshInstance3D.new()
		mi.mesh = FormaItem.malha(Inventario.item(item))
		FormaPeca.materiais()
		mi.material_override = FormaPeca.mat_normal
		mi.rotation_degrees = Vector3(90, 0, 0)
		_visual.add_child(mi)
	else:
		# flecha: haste, ponta e penas
		var madeira := StandardMaterial3D.new()
		madeira.albedo_color = Color("8a6a46") if str(info.get("forma", "flecha")) == "flecha" else Color("5a4632")
		var ferro := StandardMaterial3D.new()
		ferro.albedo_color = Color("b8bcc4")
		ferro.metallic = 0.6
		var pena := StandardMaterial3D.new()
		pena.albedo_color = Color("e8e2d4")
		var comp := 0.75 if str(info.get("forma", "flecha")) == "flecha" else 0.45
		var haste := MeshInstance3D.new()
		var c := CylinderMesh.new()
		c.top_radius = 0.012
		c.bottom_radius = 0.012
		c.height = comp
		c.radial_segments = 5
		haste.mesh = c
		haste.material_override = madeira
		haste.rotation_degrees = Vector3(-90, 0, 0)
		_visual.add_child(haste)
		var ponta := MeshInstance3D.new()
		var cp := CylinderMesh.new()
		cp.top_radius = 0.0
		cp.bottom_radius = 0.03
		cp.height = 0.08
		cp.radial_segments = 4
		ponta.mesh = cp
		ponta.material_override = ferro
		ponta.rotation_degrees = Vector3(-90, 0, 0)
		ponta.position = Vector3(0, 0, -comp * 0.5 - 0.04)
		_visual.add_child(ponta)
		for k in 2:
			var pm := MeshInstance3D.new()
			var b := BoxMesh.new()
			b.size = Vector3(0.002, 0.05, 0.1)
			pm.mesh = b
			pm.material_override = pena
			pm.position = Vector3(0, 0, comp * 0.5 - 0.06)
			pm.rotation_degrees = Vector3(0, 0, 90.0 * k)
			_visual.add_child(pm)
	_virar()
	if VisualMagia.qualidade() > 0.3:
		RastroMagia.criar(self, Color(1, 1, 1, 0.35), 0.02, 0.15)


func _virar() -> void:
	if vel.length() > 0.1:
		look_at(global_position + vel, Vector3.UP if absf(vel.normalized().y) < 0.99 else Vector3.RIGHT)


func _physics_process(dt: float) -> void:
	_t += dt
	if _parado:
		if _t > 20.0:
			queue_free()
		return
	if _voltando:
		_voltar(dt)
		return
	if _t > VIDA_MAX:
		queue_free()
		return
	var antes := global_position
	vel.y -= 9.8 * float(info.get("gravidade", 1.0)) * dt
	vel *= 1.0 - ARRASTO * dt
	var novo := antes + vel * dt
	# barreiras de magia seguram
	for b: Dictionary in InstanciaMagia.barreiras:
		if float(b["vida"]) <= 0.0:
			continue
		var bi: Variant = b["inst"]
		if bi is InstanciaMagia and is_instance_valid(bi) and (bi as InstanciaMagia).dono == dono:
			continue
		if PecaBarreira.dentro(b, novo, 0.05) != PecaBarreira.dentro(b, antes, 0.05) or PecaBarreira.cruza(b, antes, novo):
			PecaBarreira.levar(b, float(info.get("dano", 5.0)), novo)
			_cair(novo, false)
			return
	# gente e bichos no caminho
	for a: Node3D in _alvos_no_caminho(antes, novo):
		_acertar(a, antes)
		if _perfura <= 0:
			return
	# construção
	var pm := (dono as Pessoa).mundo if dono is Pessoa else null
	if pm and is_inside_tree():
		var bate := Destruicao.peca_no_caminho(get_world_3d(), antes, novo)
		if not bate.is_empty():
			(bate["peca"] as PecaConstrucao).receber_dano(float(info.get("dano", 5.0)) * 0.5, str(info.get("tipo_dano", "perfura")), dono)
			_cair(bate["ponto"], true)
			return
	# chão
	if pm:
		var chao := pm.altura(novo.x, novo.z)
		if novo.y <= chao + 0.02:
			novo.y = chao + 0.05
			_cair(novo, true)
			return
	elif is_inside_tree():
		# sem mundo (arena de teste): o que tiver colisão embaixo
		var q := PhysicsRayQueryParameters3D.create(antes, novo, 1)
		if dono is CollisionObject3D:
			q.exclude = [(dono as CollisionObject3D).get_rid()]
		var hit := get_world_3d().direct_space_state.intersect_ray(q)
		if not hit.is_empty() and not (hit["collider"] as Node).is_in_group("alvos"):
			_cair(hit["position"] + Vector3(0, 0.05, 0), true)
			return
	global_position = novo
	if bool(info.get("girar", false)):
		_visual.rotate_x(-dt * 18.0)
	else:
		_virar()


func _alvos_no_caminho(a: Vector3, b: Vector3) -> Array:
	var r: Array = []
	var seg := b - a
	var l2 := maxf(seg.length_squared(), 0.0001)
	for n: Node in get_tree().get_nodes_in_group("alvos"):
		var x := n as Node3D
		if x == null or x == dono or _atingidos.has(x.get_instance_id()) or not x.has_method("receber_golpe"):
			continue
		if x is Pessoa and not (x as Pessoa).viva():
			continue
		var c := x.global_position + Vector3(0, 0.9, 0)
		var tt := clampf((c - a).dot(seg) / l2, 0.0, 1.0)
		var perto := a + seg * tt
		var raio := float(x.get("raio_alvo")) if x.get("raio_alvo") != null else 0.35
		# altura de uma pessoa (cilindro): do pé à cabeça
		var dh := Vector2(perto.x - c.x, perto.z - c.z).length()
		if dh <= raio + 0.08 and perto.y > x.global_position.y - 0.1 and perto.y < x.global_position.y + 1.9:
			r.append([tt, x])
	r.sort_custom(func(p: Array, q: Array) -> bool: return float(p[0]) < float(q[0]))
	return r.map(func(p: Array) -> Node3D: return p[1])


func _acertar(a: Node3D, antes: Vector3) -> void:
	_atingidos[a.get_instance_id()] = true
	if ao_parar.is_valid():
		ao_parar.call(a.global_position + Vector3(0, 0.5, 0))
		_perfura = 0
		queue_free()
		return
	var dir := vel.normalized()
	var golpe := {"dano": float(info.get("dano", 5.0)), "de": dono if is_instance_valid(dono) else null, "dir": Vector3(dir.x, 0, dir.z).normalized(),
		"empurrao": 0.8, "tipo": "distancia", "tipo_dano": str(info.get("tipo_dano", "perfura")), "forte": bool(info.get("critico", false)),
		"efeito": "faisca_forte" if bool(info.get("critico", false)) else "faisca", "ponto": a.global_position + Vector3(0, 1.2, 0),
		"critico": bool(info.get("critico", false)), "postura": float(info.get("postura", 6.0)), "distancia": true}
	var res: Dictionary = a.call("receber_golpe", golpe)
	if bool(info.get("critico", false)):
		Barramento.emitir("critico", {"origem": Pessoa._id_de(dono), "alvo": Pessoa._id_de(a), "posicao": golpe["ponto"]})
	if dono is Pessoa and is_instance_valid(dono) and str(res.get("resultado", "")) in ["acerto", "guarda_quebrada", "absorvido"]:
		Evolucao.ganhar_xp(dono as Pessoa, float(info.get("dano", 5.0)) * 0.1, "luta")
	_perfura -= 1
	info["dano"] = float(info.get("dano", 5.0)) * 0.6
	vel *= 0.85
	if _perfura <= 0:
		if bool(info.get("retorna", false)):
			_voltando = true
		else:
			# fincou no alvo: some junto (a flecha não volta)
			_visual.visible = false
			_parado = true
			_t = 18.0


## Parou (chão, parede, barreira). Finca e pode ser recolhida.
func _cair(onde: Vector3, fincar: bool) -> void:
	global_position = onde
	if ao_parar.is_valid():
		ao_parar.call(onde)
		queue_free()
		return
	if bool(info.get("retorna", false)):
		_voltando = true
		return
	_parado = true
	_t = 0.0
	Sons.tocar_3d("acerto", onde, -10.0, 1.6)
	var item := str(info.get("item", ""))
	var mun := str(info.get("municao", ""))
	var pm := (dono as Pessoa).mundo if dono is Pessoa and is_instance_valid(dono) else null
	if item != "":
		# a arma arremessada fica no chão
		ItemNoChao.criar(onde, {"itens": [{"id": item, "qtd": 1}], "ouro": 0}, pm)
		queue_free()
	elif mun != "" and fincar and randf() < CHANCE_RECOLHER:
		ItemNoChao.criar(onde, {"itens": [{"id": mun, "qtd": 1}], "ouro": 0}, pm)
		queue_free()
	elif not fincar:
		queue_free()


## Arco do Eco: volta voando para quem atirou; a munição volta para a bolsa.
func _voltar(dt: float) -> void:
	if not is_instance_valid(dono):
		queue_free()
		return
	var alvo := dono.global_position + Vector3(0, 1.3, 0)
	var d := alvo - global_position
	if d.length() < 0.6:
		var mun := str(info.get("municao", ""))
		if mun != "" and dono is Pessoa:
			Inventario.dar((dono as Pessoa).ficha, mun, 1)
		queue_free()
		return
	vel = d.normalized() * maxf(18.0, vel.length())
	global_position += vel * dt
	_virar()
