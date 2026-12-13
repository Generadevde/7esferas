class_name TorreMagia
extends StaticBody3D
## Torre de magia (peça Torre): fica no chão, reforça um atributo de quem
## lançou e dos aliados dele que estão perto. Quanto mais torres da mesma
## pessoa cobrem alguém, maior o reforço (soma por torre). Pode ser destruída:
## golpes, magias e explosões tiram a resistência dela. Pedido do criador
## (13/12): "torre que dá buff, quanto mais torre mais buff, elas podem ser
## destruídas". Jogador e NPC usam igual.

## Todas as torres de pé no mundo.
static var todas: Array = []
## O que já está aplicado: id da pessoa -> {fonte: multiplicador}.
static var _aplicado: Dictionary = {}

var raio_alvo := 0.7
var ficha := {"id": "", "nome": "Torre", "torre": true}
var dono: Node3D
var dono_id := ""
var atributo := "forca"
var bonus := 0.1
var raio := 8.0
var vida := 150.0
var vida_max := 150.0
var duracao := 60.0
var so_si := false
var cor := Color.WHITE
var cor2 := Color.WHITE
var _t := 0.0
var _t_calc := 0.0
var _subindo := 0.0
var _altura := 3.0
var _cristal: MeshInstance3D
var _corpo: Node3D
var _anel: MeshInstance3D
var _caindo := false
var _treme := 0.0


static func criar(quem: Node3D, p: Dictionary, c: Color, c2: Color, preset: String, brilho: float) -> TorreMagia:
	var t := TorreMagia.new()
	t.dono = quem
	t.dono_id = Pessoa._id_de(quem)
	t.atributo = str(p.get("atributo", "forca"))
	t.bonus = float(p.get("bonus", 10.0)) / 100.0
	t.raio = float(p.get("raio_buff", 8.0))
	t.vida_max = float(p.get("vida", 150.0))
	t.vida = t.vida_max
	t.duracao = float(p.get("duracao", 60.0))
	t.so_si = str(p.get("quem", "aliados")) == "si"
	t.cor = c
	t.cor2 = c2
	t._altura = float(p.get("altura", 3.0))
	t.ficha["id"] = "torre_%d" % t.get_instance_id()
	t.ficha["nome"] = "Torre de %s" % str(quem.get("ficha").get("nome", "")) if quem.get("ficha") is Dictionary else "Torre"
	t._montar(preset, brilho)
	return t


func _init() -> void:
	name = "TorreMagia"
	collision_layer = 1
	add_to_group("alvos")
	add_to_group("torres_magia")


func _montar(preset: String, brilho: float) -> void:
	var cs := CollisionShape3D.new()
	var cil := CylinderShape3D.new()
	cil.radius = 0.55
	cil.height = _altura
	cs.shape = cil
	cs.position.y = _altura * 0.5
	add_child(cs)
	_corpo = Node3D.new()
	add_child(_corpo)
	var pedra := StandardMaterial3D.new()
	pedra.albedo_color = Color(0.32, 0.31, 0.34).lerp(cor, 0.12)
	pedra.roughness = 0.95
	var pedra2 := StandardMaterial3D.new()
	pedra2.albedo_color = Color(0.22, 0.21, 0.24).lerp(cor, 0.1)
	pedra2.roughness = 0.95
	var luzm := StandardMaterial3D.new()
	luzm.albedo_color = cor
	luzm.emission_enabled = true
	luzm.emission = cor
	luzm.emission_energy_multiplier = 2.0 * brilho
	# base, corpo afinando, anel de luz, coroa e o cristal que flutua
	_peca(CylinderMesh.new(), 0.75, 0.85, 0.35, 0.175, pedra2, 6)
	_peca(CylinderMesh.new(), 0.42, 0.6, _altura * 0.72, 0.35 + _altura * 0.36, pedra, 6)
	_peca(CylinderMesh.new(), 0.47, 0.47, 0.12, 0.35 + _altura * 0.45, luzm, 6)
	_peca(CylinderMesh.new(), 0.62, 0.45, 0.28, 0.35 + _altura * 0.72 + 0.14, pedra2, 6)
	for k in 3:
		var a := k * TAU / 3.0
		var dente := _peca(BoxMesh.new(), 0.0, 0.0, 0.0, 0.0, pedra2, 0)
		(dente.mesh as BoxMesh).size = Vector3(0.22, 0.32, 0.22)
		dente.position = Vector3(cos(a) * 0.5, 0.35 + _altura * 0.72 + 0.44, sin(a) * 0.5)
	_cristal = MeshInstance3D.new()
	_cristal.mesh = VisualMagia.malha("cristal")
	_cristal.scale = Vector3.ONE * 0.55
	_cristal.material_override = VisualMagia.mat_nucleo(preset, cor, cor2, brilho * 1.2)
	_cristal.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_cristal.position.y = 0.35 + _altura * 0.72 + 1.05
	_corpo.add_child(_cristal)
	if VisualMagia.qualidade() > 0.4:
		var l := VisualMagia.luz(cor, 1.2 * brilho, 5.0)
		l.position.y = _cristal.position.y
		_corpo.add_child(l)
	# o alcance do reforço: uma linha fina e fraca no chão
	_anel = MeshInstance3D.new()
	var tor := TorusMesh.new()
	tor.inner_radius = raio - 0.07
	tor.outer_radius = raio
	tor.rings = 48
	tor.ring_segments = 3
	_anel.mesh = tor
	_anel.scale = Vector3(1, 0.15, 1)
	var am := StandardMaterial3D.new()
	am.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	am.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	am.albedo_color = Color(cor.lerp(cor2, 0.3), 0.45)
	_anel.material_override = am
	_anel.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_anel)
	_anel.position.y = 0.06


func _peca(m: PrimitiveMesh, r_cima: float, r_baixo: float, alt: float, y: float, mat: Material, lados: int) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	if m is CylinderMesh:
		var c := m as CylinderMesh
		c.top_radius = r_cima
		c.bottom_radius = r_baixo
		c.height = alt
		c.radial_segments = lados
		c.rings = 1
	mi.mesh = m
	mi.material_override = mat
	mi.position.y = y
	_corpo.add_child(mi)
	return mi


func _ready() -> void:
	todas.append(self)
	_corpo.scale = Vector3(1, 0.05, 1)
	VisualMagia.coluna(global_position, cor2, _altura + 1.5, 0.6)
	VisualMagia.anel_chao(global_position + Vector3(0, 0.05, 0), 2.5, cor, 0.5)
	Sons.tocar_3d("queda", global_position, -2.0, 0.7)
	recalcular()


func _exit_tree() -> void:
	todas.erase(self)
	recalcular()


func _physics_process(dt: float) -> void:
	_t += dt
	if _subindo < 1.0:
		_subindo = minf(1.0, _subindo + dt / 0.6)
		_corpo.scale = Vector3(1, ease(_subindo, 0.4), 1)
	if is_instance_valid(_cristal):
		_cristal.rotate_y(dt * 1.4)
		_cristal.position.y = 0.35 + _altura * 0.72 + 1.05 + sin(_t * 2.0) * 0.12
	if _treme > 0.0:
		_treme -= dt
		_corpo.position = Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)) * 0.05 * _treme * 4.0
	elif _corpo.position != Vector3.ZERO:
		_corpo.position = Vector3.ZERO
	if _caindo:
		return
	if duracao > 0.0 and _t >= duracao:
		desmoronar(false)
		return
	# quem lançou morreu ou sumiu: a torre fica de pé até acabar o tempo, sem reforçar
	if todas.size() > 0 and todas[0] == self:
		_t_calc -= dt
		if _t_calc <= 0.0:
			_t_calc = 0.5
			recalcular()


## Quem conta como aliado desta torre (quem lançou e os aliados dele).
func aliado(p: Pessoa) -> bool:
	if not is_instance_valid(dono) or not dono is Pessoa:
		return false
	var d := dono as Pessoa
	if p == d:
		return true
	if so_si or not p.viva():
		return false
	if Relacoes.hostil(p, d) or Relacoes.hostil(d, p):
		return false
	if Relacoes.lider(p) == d or str(p.ficha.get("aliado_de", "")) == dono_id:
		return true
	for k: String in ["grupo", "faccao"]:
		var a := str(p.ficha.get(k, ""))
		if a != "" and a == str(d.ficha.get(k, "")):
			return true
	return str(p.ficha.get("companheiro_de", "")) == dono_id and dono_id != ""


func cobre(p: Node3D) -> bool:
	var a := p.global_position - global_position
	a.y = 0
	return a.length() <= raio and not _caindo


## Recalcula os reforços de todas as torres: para cada pessoa, cada dono de
## torre dá 1 + bônus × (torres dele que cobrem ela) no atributo da torre.
static func recalcular() -> void:
	var novo: Dictionary = {}     # pessoa id -> {fonte: mult}
	var nos: Dictionary = {}      # pessoa id -> Pessoa
	var vivas: Array = []
	for t0: Variant in todas:
		if is_instance_valid(t0) and not (t0 as TorreMagia)._caindo and (t0 as TorreMagia).is_inside_tree():
			vivas.append(t0)
	for t1: Variant in vivas:
		var t := t1 as TorreMagia
		if not is_instance_valid(t.dono) or not t.dono is Pessoa or not (t.dono as Pessoa).viva():
			continue
		for n: Node in Vizinhanca.perto(t, t.global_position, t.raio + 0.5):
			if not n is Pessoa or not is_instance_valid(n):
				continue
			var p := n as Pessoa
			if not t.cobre(p) or not t.aliado(p):
				continue
			var pid := p.get_instance_id()
			var fonte := "torre:%s:%s" % [t.dono_id, t.atributo]
			if not novo.has(pid):
				novo[pid] = {}
			novo[pid][fonte] = float((novo[pid] as Dictionary).get(fonte, 1.0)) + t.bonus
			nos[pid] = p
	# tira o que saiu e põe o que mudou
	for pid: Variant in _aplicado.keys():
		var p2: Variant = instance_from_id(int(pid))
		var antes: Dictionary = _aplicado[pid]
		var agora: Dictionary = novo.get(pid, {})
		if p2 == null or not is_instance_valid(p2):
			_aplicado.erase(pid)
			continue
		for fonte: String in antes:
			if not agora.has(fonte):
				(p2 as Pessoa).atributos.tirar_mod(fonte)
	for pid: Variant in novo:
		var p3 := nos[pid] as Pessoa
		var antes2: Dictionary = _aplicado.get(pid, {})
		for fonte2: String in novo[pid]:
			var m := float(novo[pid][fonte2])
			if not is_equal_approx(float(antes2.get(fonte2, 0.0)), m):
				var at := fonte2.get_slice(":", 2)
				p3.atributos.por_mod(fonte2, at, "multiplicar", m)
				if not antes2.has(fonte2):
					VisualMagia.clarao(p3.global_position + Vector3(0, 1.0, 0), Color(1, 1, 1), 0.6, 0.15)
	_aplicado = novo


## Quantas torres de pé esta pessoa tem.
static func de(quem: Node) -> Array:
	return todas.filter(func(t: Variant) -> bool: return is_instance_valid(t) and (t as TorreMagia).dono == quem and not (t as TorreMagia)._caindo)


## Torre de alguém hostil a esta pessoa, perto (para os NPCs irem derrubar).
static func inimiga_perto(p: Pessoa, dist: float) -> TorreMagia:
	var melhor: TorreMagia = null
	var md := dist
	for t0: Variant in todas:
		if not is_instance_valid(t0):
			continue
		var t := t0 as TorreMagia
		if t._caindo or not is_instance_valid(t.dono) or not t.dono is Pessoa or t.dono == p:
			continue
		if not Relacoes.hostil(p, t.dono as Pessoa):
			continue
		var d := t.global_position.distance_to(p.global_position)
		if d < md:
			md = d
			melhor = t
	return melhor


func receber_golpe(info: Dictionary) -> Dictionary:
	var de_quem: Node = info.get("de")
	# a torre não apanha de quem lançou nem dos aliados dele
	if de_quem == dono or (de_quem is Pessoa and aliado(de_quem as Pessoa)):
		return {"resultado": "nada", "dano": 0.0}
	var d := float(info.get("dano", 1.0))
	var ponto: Vector3 = info.get("ponto", global_position + Vector3(0, 1.2, 0))
	receber_dano(d, de_quem)
	Sons.tocar_3d("acerto", ponto, -4.0, randf_range(0.7, 0.85))
	VFX.impacto("poeira" if str(info.get("tipo", "")) != "magia" else "faisca", ponto, info.get("dir", Vector3.FORWARD))
	Barramento.emitir("dano", {"alvo": ficha["id"], "origem": Pessoa._id_de(de_quem), "valor": d, "posicao": ponto, "tipo": str(info.get("tipo", ""))})
	return {"resultado": "acerto", "dano": d}


func receber_dano(dano: float, _de: Node = null, _tipo := "") -> void:
	if _caindo:
		return
	vida -= dano
	_treme = 0.25
	if vida <= 0.0:
		desmoronar(true)


## A torre cai: quebrada (pedaços e poeira) ou o tempo acabou (se desfaz em luz).
func desmoronar(quebrada: bool) -> void:
	if _caindo:
		return
	_caindo = true
	remove_from_group("alvos")
	recalcular()
	if quebrada:
		VisualMagia.explosao(global_position + Vector3(0, _altura * 0.5, 0), 2.2, "metal", Color(0.4, 0.38, 0.4), cor, 0.6, true)
		Sons.tocar_3d("magia_explosao", global_position, 0.0, 0.6)
		Barramento.emitir("torre_destruida", {"dono": dono_id, "posicao": global_position})
	else:
		VisualMagia.coluna(global_position, cor2, _altura + 1.0, 0.5)
	var tw := create_tween()
	tw.tween_property(_corpo, "scale", Vector3(1.1, 0.02, 1.1), 0.45 if quebrada else 0.8)
	if is_instance_valid(_anel):
		_anel.visible = false
	tw.tween_callback(queue_free)


## Limpa tudo (testes e troca de mundo).
static func limpar() -> void:
	for t: Variant in todas.duplicate():
		if is_instance_valid(t):
			(t as Node).free()
	todas.clear()
	_aplicado.clear()
