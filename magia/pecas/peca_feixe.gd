class_name PecaFeixe
extends PecaMagia
## Feixe: raio contínuo da origem (mão, olhos, núcleo) até a mira. Para no
## chão, em barreiras e (se não atravessa) na primeira pessoa. Dois feixes
## que se encontram empurram o ponto de encontro: o de mais força funcional
## avança e, quando chega no outro, vence e segue com a diferença.

## Pontos de encontro entre feixes: chave "idA_idB" -> fração (0 = no A, 1 = no B).
static var encontros := {}

var reg: Dictionary
var no: Node3D
var _fora: MeshInstance3D
var _miolo: MeshInstance3D
var _mat_fora: ShaderMaterial
var _ponta: NucleoMagia
var _inicio: NucleoMagia
var _faiscas: CPUParticles3D
var _luz_fim: OmniLight3D
var _t_dano := 0.0
var _t_som := 0.0
var _t_marca := 0.0
var _vencido := false
var _fim_dur := 0.0
var _choque_no: NucleoMagia


func comecar() -> void:
	var pe := pessoa()
	if pe:
		pe.entrar_acao()
		pe.corpo.tocar("magia_lancar", 0.06, 1.0, true)
	var c := inst.cor(p)
	var c2 := inst.cor2(p)
	no = Node3D.new()
	no.name = "Feixe"
	VisualMagia.raiz().add_child(no)
	_fora = MeshInstance3D.new()
	_fora.mesh = VisualMagia.malha("cilindro")
	_mat_fora = ShaderMaterial.new()
	_mat_fora.shader = VisualMagia.shader(VisualMagia.SH_FEIXE)
	_mat_fora.set_shader_parameter("cor", c)
	_mat_fora.set_shader_parameter("cor2", c2)
	_mat_fora.set_shader_parameter("intensidade", 1.5 * brilho())
	_fora.material_override = _mat_fora
	_fora.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	no.add_child(_fora)
	_miolo = MeshInstance3D.new()
	_miolo.mesh = VisualMagia.malha("cilindro")
	var mm := ShaderMaterial.new()
	mm.shader = VisualMagia.shader(VisualMagia.SH_FEIXE)
	mm.set_shader_parameter("cor", c2)
	mm.set_shader_parameter("cor2", Color.WHITE)
	mm.set_shader_parameter("intensidade", 2.0 * brilho())
	mm.set_shader_parameter("vel", 11.0)
	_miolo.material_override = mm
	_miolo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	no.add_child(_miolo)
	var larg := float(p.get("largura", 0.5)) * inst.escala_fase()
	_inicio = nucleo_do_contexto()
	if _inicio == null:
		_inicio = NucleoMagia.criar(preset(), "esfera", c, c2, brilho(), larg * 0.6)
		VisualMagia.raiz().add_child(_inicio)
	_ponta = NucleoMagia.criar(preset(), "esfera", c, c2, brilho(), larg * 1.3)
	VisualMagia.raiz().add_child(_ponta)
	_faiscas = VisualMagia.particulas(40, 0.5, 0.14, c2.lerp(Color.WHITE, 0.5), Color(c, 0))
	_faiscas.direction = Vector3.UP
	_faiscas.spread = 80.0
	_faiscas.initial_velocity_min = 2.0
	_faiscas.initial_velocity_max = 6.0
	_faiscas.gravity = Vector3(0, -6, 0)
	_ponta.add_child(_faiscas)
	_luz_fim = VisualMagia.luz(c, 4.0 * brilho(), 6.0 + larg * 6.0)
	_ponta.add_child(_luz_fim)
	reg = {"inst": inst, "peca": self, "a": Vector3.ZERO, "b": Vector3.ZERO, "dir": Vector3.FORWARD, "largura": larg, "forca": inst.forca(p)}
	InstanciaMagia.feixes.append(reg)
	inst.som("magia_feixe", inst.dono.global_position, 2.0, 0.9)
	VisualMagia.clarao(inst.origem(p, ctx)["pos"], c2, 0.8 + larg, 0.12)


func processar(dt: float) -> void:
	t += dt
	var dur := float(p.get("duracao", 1.5))
	if _fim_dur > 0.0 or _vencido or t >= dur:
		_apagando(dt)
		return
	virar_para_mira()
	var o := inst.origem(p, ctx)
	var a: Vector3 = o["pos"]
	if _inicio and str(p.get("origem", "")) == "anterior" and is_instance_valid(_inicio):
		a = _inicio.global_position
	var dir: Vector3 = o["dir"]
	if not bool(p.get("seguir_mira", true)):
		dir = reg["dir"] if t > dt * 1.5 else dir
	var comp := float(p.get("alcance", 40.0))
	var larg := float(p.get("largura", 0.5)) * inst.escala_fase()
	# chão
	var passo := maxf(0.8, comp / 80.0)
	var d := passo
	while d < comp:
		var q := a + dir * d
		if q.y < inst.altura_chao(q):
			comp = d
			break
		d += passo
	# barreiras
	for bb: Dictionary in InstanciaMagia.barreiras:
		if bb["inst"] == inst or float(bb["vida"]) <= 0.0:
			continue
		var tb := PecaBarreira.raio_bate(bb, a, dir, comp)
		if tb > 0.0:
			comp = tb
			PecaBarreira.levar(bb, float(p.get("dano", 30.0)) * dt * inst.mult_dano(), a + dir * tb)
	# outros feixes
	reg["a"] = a
	reg["dir"] = dir
	comp = _choque_feixes(a, dir, comp, larg, dt)
	if _vencido:
		return
	# projéteis no caminho
	for q2: Dictionary in InstanciaMagia.projeteis.duplicate():
		if q2["inst"] == inst or not q2["vivo"]:
			continue
		var pp: Vector3 = q2["pos"]
		var tt := clampf((pp - a).dot(dir), 0.0, comp)
		if (a + dir * tt).distance_to(pp) < larg * 0.5 + float(q2["raio"]):
			if float(q2["forca"]) <= float(reg["forca"]):
				PecaLancar.desfazer_projetil(q2)
			else:
				comp = tt
	# pessoas
	var primeiro_t := comp
	var no_caminho: Array = []
	for n: Node in inst.get_tree().get_nodes_in_group("alvos"):
		var al := n as Node3D
		if al == inst.dono or (al is Pessoa and not (al as Pessoa).viva()):
			continue
		var cpos := al.global_position + Vector3(0, 0.95, 0)
		var tt2 := (cpos - a).dot(dir)
		if tt2 < 0.0 or tt2 > comp:
			continue
		if (a + dir * tt2).distance_to(cpos) < larg * 0.5 + 0.45:
			no_caminho.append([tt2, al])
	no_caminho.sort_custom(func(x: Array, y: Array) -> bool: return float(x[0]) < float(y[0]))
	if not bool(p.get("perfura", true)) and not no_caminho.is_empty():
		primeiro_t = float(no_caminho[0][0])
		no_caminho = [no_caminho[0]]
	comp = minf(comp, primeiro_t)
	var b := a + dir * comp
	reg["b"] = b
	_t_dano -= dt
	if _t_dano <= 0.0:
		_t_dano = 0.2
		for par: Array in no_caminho:
			var al2: Node3D = par[1]
			var ponto := a + dir * float(par[0])
			var bp := PecaBarreira.protegendo(ponto, inst)
			if not bp.is_empty():
				continue
			if inst.acertar(al2, float(p.get("dano", 30.0)) * 0.2, dir, float(p.get("empurrao", 3.0)) * 0.2, p, ponto, 0.0, true):
				acertou = true
	_desenhar(a, b, larg)
	inst.tremer(a, 0.08, 12.0)
	_t_som -= dt
	if _t_som <= 0.0:
		_t_som = 0.7
		inst.som("magia_feixe", a, 0.0, 0.85 + randf() * 0.1)
	_t_marca -= dt
	if _t_marca <= 0.0 and b.y - inst.altura_chao(b) < 0.6:
		_t_marca = 0.18
		VisualMagia.anel_chao(inst.no_chao(b), 0.8 + larg * 2.0, inst.cor2(p), 0.35, 0.18, 1.6)
		VFX.poeira(b, 0.5)
	ctx_saida = {"pos": b, "dir": dir, "nucleo": null, "alvo": (no_caminho[0][1] if not no_caminho.is_empty() else null), "acertou": acertou}


func _desenhar(a: Vector3, b: Vector3, larg: float) -> void:
	var eixo := b - a
	var comp := maxf(eixo.length(), 0.01)
	var y := eixo / comp
	var x := y.cross(Vector3.UP)
	if x.length() < 0.01:
		x = y.cross(Vector3.RIGHT)
	x = x.normalized()
	var z := x.cross(y).normalized()
	var pulso := 1.0 + sin(t * 30.0) * 0.06
	_fora.global_transform = Transform3D(Basis(x * larg * pulso, y * comp, z * larg * pulso), (a + b) * 0.5)
	_miolo.global_transform = Transform3D(Basis(x * larg * 0.3, y * comp, z * larg * 0.3), (a + b) * 0.5)
	_mat_fora.set_shader_parameter("comprimento", comp)
	(_miolo.material_override as ShaderMaterial).set_shader_parameter("comprimento", comp)
	if is_instance_valid(_inicio):
		_inicio.global_position = a
	if is_instance_valid(_ponta):
		_ponta.global_position = b
		_faiscas.direction = -y + Vector3.UP * 0.3


## Encontro com feixes de outras magias. Devolve o novo comprimento.
func _choque_feixes(a: Vector3, dir: Vector3, comp: float, larg: float, dt: float) -> float:
	var em_choque := false
	for q: Dictionary in InstanciaMagia.feixes:
		if q["inst"] == inst:
			continue
		var qa: Vector3 = q["a"]
		var qb: Vector3 = q["b"]
		if qa == qb:
			continue
		var pts := Geometry3D.get_closest_points_between_segments(a, a + dir * comp, qa, qb)
		var perto := (pts[0] as Vector3).distance_to(pts[1]) < (larg + float(q["largura"])) * 0.5 + 0.6
		var chave := _chave(inst, q["inst"])
		if not perto and not encontros.has(chave):
			continue
		em_choque = true
		var total := a.distance_to(qa)
		if not encontros.has(chave):
			var f0 := clampf(a.distance_to(pts[0]) / maxf(total, 0.01), 0.05, 0.95)
			encontros[chave] = f0 if inst.get_instance_id() < (q["inst"] as Node).get_instance_id() else 1.0 - f0
		var fa := float(reg["forca"])
		var fb := float(q["forca"])
		var sou_a := inst.get_instance_id() < (q["inst"] as Node).get_instance_id()
		var m := float(encontros[chave])
		if sou_a:
			m = clampf(m + (fa - fb) / maxf(fa + fb, 0.01) * dt * 0.45, 0.0, 1.0)
			encontros[chave] = m
		var minha := m if sou_a else 1.0 - m
		var ponto := a.lerp(qa, minha)
		comp = a.distance_to(ponto)
		_mostrar_choque(ponto, larg + float(q["largura"]))
		inst.tremer(ponto, 0.25, 25.0)
		if minha <= 0.02:
			# fui empurrado até a minha origem: perdi
			_vencido = true
			encontros.erase(chave)
			(q["peca"] as PecaFeixe).reg["forca"] = maxf(0.1, fb - fa)
			Barramento.emitir("magia_choque", {"posicao": ponto, "forca_a": fa, "forca_b": fb, "tipo": "feixe"})
			VisualMagia.explosao(a, 1.5 + larg * 2.0, preset(), inst.cor(p), inst.cor2(p), 1.0, false)
			if inst.dono.has_method("receber_dano"):
				inst.dono.call("receber_dano", fb - fa, (q["inst"] as InstanciaMagia).dono, "magia")
			return 0.01
	if not em_choque and is_instance_valid(_choque_no):
		_choque_no.desfazer(0.2)
		_choque_no = null
	return comp


func _mostrar_choque(ponto: Vector3, tam: float) -> void:
	if not is_instance_valid(_choque_no):
		_choque_no = NucleoMagia.criar("plasma", "esfera", Color.WHITE, inst.cor2(p), 1.6, tam * 1.6)
		VisualMagia.raiz().add_child(_choque_no)
		_choque_no.faiscas.amount = 40
	_choque_no.global_position = ponto
	_choque_no.tamanho = tam * (1.4 + sin(t * 25.0) * 0.25)


static func _chave(x: Node, y: Node) -> String:
	var a := x.get_instance_id()
	var b := y.get_instance_id()
	return "%d_%d" % [mini(a, b), maxi(a, b)]


func _apagando(dt: float) -> void:
	if _fim_dur == 0.0:
		_fim_dur = 0.001
		InstanciaMagia.feixes.erase(reg)
		for k: String in encontros.keys():
			if k.contains(str(inst.get_instance_id())):
				encontros.erase(k)
		if is_instance_valid(_choque_no):
			_choque_no.desfazer(0.2)
		var pe := pessoa()
		if pe:
			pe.corpo.tocar("magia_soltar", 0.1, 1.0, true)
	_fim_dur += dt
	var f := clampf(1.0 - _fim_dur / 0.25, 0.0, 1.0)
	if is_instance_valid(_fora):
		_mat_fora.set_shader_parameter("intensidade", 1.5 * brilho() * f)
		(_miolo.material_override as ShaderMaterial).set_shader_parameter("intensidade", 2.0 * brilho() * f)
	if f <= 0.0:
		_limpar()
		var pe2 := pessoa()
		if pe2:
			pe2.sair_acao()
		acabar(ctx_saida if not ctx_saida.is_empty() else ctx)


func _limpar() -> void:
	InstanciaMagia.feixes.erase(reg)
	if is_instance_valid(no):
		no.queue_free()
	if is_instance_valid(_ponta):
		_ponta.desfazer(0.2)
	if is_instance_valid(_inicio):
		_inicio.desfazer(0.2)


func cancelar() -> void:
	_limpar()
	terminou = true
