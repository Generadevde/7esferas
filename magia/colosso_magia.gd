class_name ColossoMagia
extends Node3D
## Armadura gigante projetada (peça Colosso): um gigante de energia da cor da
## esfera em volta de quem lançou. Pedido do criador (13/12): "armadura
## enorme, tipo um projetado", que nasce em fases segurando (esqueleto →
## tronco e braços → corpo inteiro com arma), copia os golpes (o soco vira
## soco gigante), segura o dano antes de quem está dentro, gasta energia sem
## parar e anda junto (mais lento e pesado). Jogador e NPC iguais.

const FASES_PADRAO := 3

var dono: Pessoa
var fase := 0                 # 0 = ainda formando
var fases := FASES_PADRAO
var altura := 7.0
var vida := 0.0
var vida_max := 400.0
var gasto := 3.0              # energia por segundo (na última fase)
var lentidao := 0.7
var dano_mult := 3.0
var alcance := 4.5
var duracao := 40.0
var cor := Color.WHITE
var cor2 := Color.WHITE
var maestria := 1.0
var acabou := false
var _t := 0.0
var _passo := 0.0
var _ultima_pos := Vector3.ZERO
var _grupos: Array = [[], [], []] # o que aparece em cada fase
var _mats: Array = []          # StandardMaterial3D (osso e casca)
var _mat_osso: StandardMaterial3D
var _mat_casca: StandardMaterial3D
var _mat_brilho: ShaderMaterial
var _ombro_d: Node3D
var _ombro_e: Node3D
var _perna_d: Node3D
var _perna_e: Node3D
var _raiz: Node3D
var _flash := 0.0
var _raio_antes := 0.32


static func de(p: Node) -> ColossoMagia:
	if p is Pessoa and (p as Pessoa).colosso != null and is_instance_valid((p as Pessoa).colosso) and not (p as Pessoa).colosso.acabou:
		return (p as Pessoa).colosso
	return null


static func criar(quem: Pessoa, p: Dictionary, c: Color, c2: Color, mult_maestria: float) -> ColossoMagia:
	var g := ColossoMagia.new()
	g.dono = quem
	g.fases = clampi(int(p.get("fases", FASES_PADRAO)), 1, 3)
	g.altura = float(p.get("altura", 7.0))
	g.vida_max = float(p.get("vida", 400.0)) * mult_maestria
	g.gasto = float(p.get("gasto", 3.0))
	g.lentidao = float(p.get("lentidao", 0.7))
	g.dano_mult = float(p.get("dano_golpe", 3.0)) * mult_maestria
	g.alcance = float(p.get("alcance_golpe", 4.5))
	g.duracao = float(p.get("duracao", 40.0))
	g.cor = c
	g.cor2 = c2
	g.maestria = mult_maestria
	g.name = "Colosso"
	g._montar()
	return g


func ativo() -> bool:
	return not acabou and fase >= 1


# ---------------------------------------------------------------- corpo

func _montar() -> void:
	_raiz = Node3D.new()
	add_child(_raiz)
	# energia translúcida: ossos claros e casca na cor da esfera, com borda acesa
	_mat_osso = _mat_energia(cor.lerp(cor2, 0.55), 0.7, 2.2)
	_mat_casca = _mat_energia(cor, 0.55, 1.1)
	_mat_brilho = VisualMagia.mat_aura(cor.lerp(cor2, 0.3), 0.7, 2.2)
	_mat_brilho.set_shader_parameter("dentro", 0.0)
	_mats = [_mat_osso, _mat_casca]
	var h := altura / 7.0
	var quadril := 1.25 * h
	# ---- fase 1: esqueleto (coluna, bacia, costelas, clavícula, crânio, ossos dos braços)
	_caixa("coluna", Vector3(0, quadril + 1.75 * h, 0.35 * h), Vector3(0.3, 3.5, 0.3) * h, _mat_osso, 0)
	_caixa("bacia", Vector3(0, quadril + 0.1 * h, 0.1 * h), Vector3(1.6, 0.4, 0.7) * h, _mat_osso, 0)
	_caixa("esterno", Vector3(0, quadril + 2.6 * h, -0.6 * h), Vector3(0.25, 1.4, 0.15) * h, _mat_osso, 0)
	_caixa("clavicula", Vector3(0, quadril + 3.3 * h, -0.05 * h), Vector3(2.7, 0.22, 0.22) * h, _mat_osso, 0)
	for k in 4:
		var y := quadril + (2.0 + k * 0.38) * h
		var largura := (0.95 + 0.25 * sin(PI * (k + 0.5) / 4.0)) * h
		for lado: float in [-1.0, 1.0]:
			var cost := _caixa("costela_%d" % k, Vector3(lado * largura * 0.5, y, -0.12 * h), Vector3(0.14 * h, 0.14 * h, 0.95 * h), _mat_osso, 0)
			cost.rotation.y = lado * 0.5
			cost.rotation.z = lado * 0.25
	_esfera("cranio", Vector3(0, quadril + 4.0 * h, 0), 0.5 * h, _mat_osso, 0, 6)
	_esfera("olhos", Vector3(0, quadril + 4.05 * h, -0.42 * h), 0.18 * h, _mat_brilho, 0, 6).scale = Vector3(2.2, 0.6, 0.5)
	_ombro_d = _membro("ombro_d", Vector3(1.35 * h, quadril + 3.35 * h, 0), 0)
	_ombro_e = _membro("ombro_e", Vector3(-1.35 * h, quadril + 3.35 * h, 0), 0)
	for o: Node3D in [_ombro_d, _ombro_e]:
		_caixa_em(o, "osso_braco", Vector3(0, -0.85 * h, 0), Vector3(0.18, 1.7, 0.18) * h, _mat_osso, 0)
		_caixa_em(o, "osso_ante", Vector3(0, -1.75 * h, -0.55 * h), Vector3(0.16, 0.16, 1.2) * h, _mat_osso, 0)
	# ---- fase 2: tronco, braços e cabeça armados
	_caixa("peito", Vector3(0, quadril + 2.55 * h, 0), Vector3(2.4, 1.7, 1.45) * h, _mat_casca, 1)
	_prisma("barriga", Vector3(0, quadril + 1.15 * h, 0), Vector3(1.9, 1.2, 1.25) * h, _mat_casca, 1, true)
	_caixa("elmo", Vector3(0, quadril + 4.05 * h, 0), Vector3(0.95, 0.95, 1.0) * h, _mat_casca, 1)
	_caixa("viseira", Vector3(0, quadril + 4.05 * h, -0.5 * h), Vector3(0.75, 0.16, 0.06) * h, _mat_brilho, 1)
	for o2: Node3D in [_ombro_d, _ombro_e]:
		var lado := 1.0 if o2 == _ombro_d else -1.0
		_caixa_em(o2, "ombreira", Vector3(lado * 0.2 * h, 0.15 * h, 0), Vector3(1.05, 0.55, 1.1) * h, _mat_casca, 1)
		_caixa_em(o2, "braco", Vector3(0, -0.85 * h, 0), Vector3(0.62, 1.5, 0.62) * h, _mat_casca, 1)
		_caixa_em(o2, "ante", Vector3(0, -1.75 * h, -0.6 * h), Vector3(0.58, 0.58, 1.25) * h, _mat_casca, 1)
		_caixa_em(o2, "punho", Vector3(0, -1.75 * h, -1.4 * h), Vector3(0.75, 0.75, 0.6) * h, _mat_casca, 1)
	# ---- fase 3: pernas, saia de placas, chifres e a espada
	_perna_d = _membro("perna_d", Vector3(0.6 * h, quadril, 0), 2)
	_perna_e = _membro("perna_e", Vector3(-0.6 * h, quadril, 0), 2)
	for pe: Node3D in [_perna_d, _perna_e]:
		_caixa_em(pe, "coxa", Vector3(0, -0.35 * h, 0), Vector3(0.7, 0.75, 0.75) * h, _mat_casca, 2)
		_caixa_em(pe, "canela", Vector3(0, -0.85 * h, 0.05 * h), Vector3(0.6, 0.6, 0.7) * h, _mat_casca, 2)
		_caixa_em(pe, "pe", Vector3(0, -1.15 * h, -0.2 * h), Vector3(0.7, 0.22, 1.1) * h, _mat_casca, 2)
	for k2 in 4:
		var a := (k2 - 1.5) * 0.55 * h
		var placa := _caixa("saia_%d" % k2, Vector3(a, quadril + 0.25 * h, -0.55 * h), Vector3(0.5, 0.8, 0.08) * h, _mat_casca, 2)
		placa.rotation.x = -0.2
	for lado2: float in [-1.0, 1.0]:
		var chifre := _caixa("chifre_%d" % int(lado2), Vector3(lado2 * 0.45 * h, quadril + 4.7 * h, 0.1 * h), Vector3(0.14, 0.9, 0.14) * h, _mat_osso, 2)
		chifre.rotation.z = -lado2 * 0.45
	var espada := _caixa_em(_ombro_d, "espada", Vector3(0, -1.75 * h, -3.1 * h), Vector3(0.18, 0.45, 3.4) * h, _mat_osso, 2)
	espada.rotation.x = 0.0
	_caixa_em(_ombro_d, "guarda", Vector3(0, -1.75 * h, -1.75 * h), Vector3(1.0, 0.16, 0.16) * h, _mat_osso, 2)
	for g: Array in _grupos:
		for n: Node3D in g:
			n.visible = false


func _mat_energia(c: Color, alfa: float, luz: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = Color(c, alfa)
	m.emission_enabled = true
	m.emission = c
	m.emission_energy_multiplier = luz
	m.rim_enabled = true
	m.rim = 0.8
	m.rim_tint = 0.2
	m.roughness = 0.6
	m.cull_mode = BaseMaterial3D.CULL_BACK
	m.shadow_to_opacity = false
	return m


func _malha(mi: MeshInstance3D, m: Mesh, mat: Material) -> void:
	mi.mesh = m
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _caixa(nome: String, pos: Vector3, tam: Vector3, mat: Material, grupo: int) -> MeshInstance3D:
	return _caixa_em(_raiz, nome, pos, tam, mat, grupo)


func _caixa_em(pai: Node3D, nome: String, pos: Vector3, tam: Vector3, mat: Material, grupo: int) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = tam
	_malha(mi, b, mat)
	mi.position = pos
	mi.name = nome
	pai.add_child(mi)
	(_grupos[grupo] as Array).append(mi)
	return mi


func _prisma(nome: String, pos: Vector3, tam: Vector3, mat: Material, grupo: int, invertido := false) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var c := CylinderMesh.new()
	c.top_radius = tam.x * 0.5
	c.bottom_radius = tam.x * 0.36
	c.height = tam.y
	c.radial_segments = 6
	c.rings = 1
	_malha(mi, c, mat)
	mi.scale.z = tam.z / tam.x
	if invertido:
		mi.rotation.y = PI / 6.0
	mi.position = pos
	mi.name = nome
	_raiz.add_child(mi)
	(_grupos[grupo] as Array).append(mi)
	return mi


func _esfera(nome: String, pos: Vector3, r: float, mat: Material, grupo: int, lados := 6) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var s := SphereMesh.new()
	s.radius = r
	s.height = r * 2.0
	s.radial_segments = lados
	s.rings = maxi(3, lados / 2)
	_malha(mi, s, mat)
	mi.position = pos
	mi.name = nome
	_raiz.add_child(mi)
	(_grupos[grupo] as Array).append(mi)
	return mi


func _anel(nome: String, pos: Vector3, r: float, esp: float, mat: Material, grupo: int) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var t := TorusMesh.new()
	t.inner_radius = r - esp
	t.outer_radius = r
	t.rings = 10
	t.ring_segments = 4
	_malha(mi, t, mat)
	mi.position = pos
	mi.name = nome
	_raiz.add_child(mi)
	(_grupos[grupo] as Array).append(mi)
	return mi


## Um pivô (ombro ou quadril) que gira o membro inteiro.
func _membro(nome: String, pos: Vector3, grupo: int) -> Node3D:
	var n := Node3D.new()
	n.name = nome
	n.position = pos
	_raiz.add_child(n)
	if grupo == 2:
		(_grupos[2] as Array).append(n)
	return n


# ---------------------------------------------------------------- vida do gigante

func _ready() -> void:
	_seguir(1.0)
	_ultima_pos = global_position
	_raio_antes = dono.raio_alvo


## Sobe para a fase n (1 = esqueleto, 2 = tronco e braços, 3 = corpo inteiro).
func subir_fase(n: int) -> void:
	n = clampi(n, 1, fases)
	if n <= fase:
		return
	# o que cada fase mostra: com 3 fases, uma parte por fase; com menos, a
	# última mostra o resto do corpo
	var mapa := {3: [[0], [1], [2]], 2: [[0], [1, 2]], 1: [[0, 1, 2]]}
	for k in range(fase, n):
		for gk: int in mapa[fases][k]:
			for no: Node3D in _grupos[gk]:
				no.visible = true
				if no is MeshInstance3D:
					no.scale = no.scale * 0.01
					var alvo_esc: Vector3 = no.scale * 100.0
					create_tween().tween_property(no, "scale", alvo_esc, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	var antes := fase
	fase = n
	# com a armadura por cima, o esqueleto fica por dentro, mais apagado
	if fase >= 2 and fases >= 2:
		create_tween().tween_property(_mat_osso, "albedo_color:a", 0.22, 0.4)
	var fr := float(fase) / float(fases)
	var cheia := vida_max * (0.35 + 0.65 * fr)
	vida = cheia if antes == 0 else minf(cheia, vida + vida_max * 0.65 / float(fases))
	dono.raio_alvo = maxf(_raio_antes, 0.4 + 0.9 * fr * altura / 7.0)
	VisualMagia.clarao(global_position + Vector3(0, altura * 0.5, 0), cor2, altura * 0.35, 0.2)
	VisualMagia.anel_chao(global_position + Vector3(0, 0.06, 0), altura * 0.6, cor, 0.6)
	Sons.tocar_3d("magia_carga", global_position + Vector3(0, 2, 0), 0.0 + fase * 1.5, 0.55 + 0.12 * fase)
	Barramento.emitir("colosso_fase", {"alvo": str(dono.ficha.get("id", "")), "fase": fase, "de": fases, "posicao": global_position})


func _process(dt: float) -> void:
	if acabou:
		return
	if not is_instance_valid(dono) or not dono.viva() or dono.estado == "caido":
		desfazer(true)
		return
	_t += dt
	_seguir(dt)
	if fase < 1:
		return
	# gasta energia sem parar (mais nas fases maiores)
	var g := gasto * float(fase) / float(fases) * dt
	dono.atributos.energia = maxf(0.0, dono.atributos.energia - g)
	if dono.atributos.energia <= 0.5:
		desfazer(false)
		return
	if duracao > 0.0 and _t >= duracao:
		desfazer(false)
		return
	if _flash > 0.0:
		_flash -= dt
		var k := 1.0 + maxf(0.0, _flash) * 8.0
		_mat_casca.emission_energy_multiplier = 1.3 * k
		_mat_osso.emission_energy_multiplier = 2.2 * k


func _seguir(dt: float) -> void:
	if not is_instance_valid(dono):
		return
	global_position = dono.global_position
	rotation.y = lerp_angle(rotation.y, dono.rotation.y, minf(1.0, dt * 8.0))
	# respiração e passos pesados
	_raiz.position.y = sin(_t * 1.6) * 0.06 * altura / 7.0
	var andou := Vector2(global_position.x - _ultima_pos.x, global_position.z - _ultima_pos.z).length()
	_ultima_pos = global_position
	if fase >= 3 and _perna_d:
		var antes := _passo
		_passo += andou * 0.55 / maxf(0.5, altura / 7.0)
		var bal := sin(_passo * 2.0) * 0.45 * clampf(andou / maxf(dt, 0.001) / 3.0, 0.0, 1.0)
		_perna_d.rotation.x = bal
		_perna_e.rotation.x = -bal
		if floori(antes / PI) != floori(_passo / PI):
			Sons.tocar_3d("passo_pedra", global_position, 2.0, 0.45)
			if dono.mundo and andou > 0.001:
				VFX.poeira(global_position, 1.0)
	# braços soltos balançam devagar
	for o: Node3D in [_ombro_d, _ombro_e]:
		if not o.has_meta("golpe"):
			o.rotation.x = lerpf(o.rotation.x, sin(_t * 1.2 + (0.0 if o == _ombro_d else PI)) * 0.06, minf(1.0, dt * 4.0))


## Segura o dano por quem está dentro. Devolve o que sobrou (passa para a pessoa).
func absorver(dano: float) -> float:
	if not ativo():
		return dano
	vida -= dano
	_flash = 0.15
	if vida <= 0.0:
		var sobra := -vida
		desfazer(true)
		return sobra
	return 0.0


## O golpe de quem está dentro vira golpe do gigante: alcance grande, acerta
## todos na frente, dano multiplicado. Chamado pela Luta.
func golpear(luta: Luta) -> void:
	if not ativo():
		return
	var tipo := str(luta.golpe.get("tipo", "soco"))
	var fr := float(fase) / float(fases)
	var alc := alcance * (0.55 + 0.45 * fr) * (1.3 if fase >= 3 and tipo == "soco" else 1.0)
	var mult := dano_mult * (0.5 + 0.5 * fr)
	var bracos: Array = [_ombro_d] if tipo == "soco" else ([_ombro_e] if tipo == "chute" else [_ombro_d, _ombro_e])
	for b: Node3D in bracos:
		_animar_golpe(b)
	var frente := dono.frente()
	var acertou_algum := false
	for n: Node in dono.get_tree().get_nodes_in_group("alvos"):
		if n == dono or not n is Node3D or not n.has_method("receber_golpe"):
			continue
		var a := n as Node3D
		if a is Pessoa:
			var pa := a as Pessoa
			if pa.estado == "morto" or _aliado(pa):
				continue
		var d := a.global_position - dono.global_position
		var dy := d.y
		d.y = 0
		var ra := float(a.get("raio_alvo")) if a.get("raio_alvo") != null else 0.35
		if d.length() - ra > alc or absf(dy) > altura * 0.6:
			continue
		if d.length() > 0.3 and frente.angle_to(d) > deg_to_rad(75):
			continue
		var info := luta.calcular(a)
		info["dano"] = float(info["dano"]) * mult
		info["empurrao"] = float(info["empurrao"]) * (1.5 + fr)
		info["forte"] = true
		info["quebra_guarda"] = fase >= 2
		info["efeito"] = "poeira_forte"
		info["ponto"] = a.global_position + Vector3(0, 1.0, 0)
		var res: Dictionary = a.call("receber_golpe", info)
		luta.acertou.emit(a, res)
		acertou_algum = true
	var ponto := dono.global_position + frente * alc * 0.8 + Vector3(0, 0.5, 0)
	get_tree().create_timer(0.12, false).timeout.connect(func() -> void:
		if not is_instance_valid(self):
			return
		VFX.anel(ponto, Vector3.UP, cor.lerp(cor2, 0.4), alc * 0.6, 0.3)
		VFX.poeira(ponto - Vector3(0, 0.4, 0), 1.0 + fr)
		if acertou_algum:
			Sons.tocar_3d("acerto_forte", ponto, 3.0, 0.6))


func _aliado(p: Pessoa) -> bool:
	if Relacoes.hostil(p, dono) or Relacoes.hostil(dono, p):
		return false
	return Relacoes.lider(p) == dono or str(p.ficha.get("aliado_de", "")) == str(dono.ficha.get("id", ""))


func _animar_golpe(o: Node3D) -> void:
	o.set_meta("golpe", true)
	var tw := create_tween()
	tw.tween_property(o, "rotation:x", -0.5, 0.1).set_ease(Tween.EASE_OUT)
	tw.tween_property(o, "rotation:x", 1.25, 0.12).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_property(o, "rotation:x", 0.0, 0.35).set_ease(Tween.EASE_IN_OUT)
	tw.tween_callback(func() -> void: o.remove_meta("golpe"))


## Some: quebrada (estilhaços de luz) ou apagando (energia/tempo acabou).
func desfazer(quebrada := false) -> void:
	if acabou:
		return
	acabou = true
	if is_instance_valid(dono):
		dono.atributos.tirar_mod("colosso")
		dono.raio_alvo = _raio_antes
		if dono.colosso == self:
			dono.colosso = null
	var centro := global_position + Vector3(0, altura * 0.5, 0)
	if quebrada:
		VFX.faiscas(centro, Vector3.UP, cor2, 40, 2.5)
		VisualMagia.clarao(centro, cor2, altura * 0.5, 0.25)
		Sons.tocar_3d("magia_explosao", centro, 0.0, 0.7)
	Barramento.emitir("colosso_acabou", {"alvo": str(dono.ficha.get("id", "")) if is_instance_valid(dono) else "", "quebrada": quebrada})
	var tw := create_tween().set_parallel(true)
	for m: StandardMaterial3D in _mats:
		tw.tween_property(m, "albedo_color:a", 0.0, 0.25 if quebrada else 0.7)
		tw.tween_property(m, "emission_energy_multiplier", 0.0, 0.25 if quebrada else 0.7)
	tw.tween_property(_mat_brilho, "shader_parameter/intensidade", 0.0, 0.25 if quebrada else 0.7)
	tw.tween_property(_raiz, "scale", Vector3.ONE * (1.15 if quebrada else 0.9), 0.25 if quebrada else 0.7)
	tw.chain().tween_callback(queue_free)
