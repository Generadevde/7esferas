class_name PecaLancar
extends PecaMagia
## Lançar: atira o núcleo (ou projéteis novos) para a mira. Movimentos: reto,
## arco, perseguir, espiral, rasteiro. Bate no chão, em pessoas, em barreiras
## e em outros projéteis (choque: o mais forte segue com a diferença). Cada
## projétil continua a corrente de peças no lugar onde bateu.

var _proj: Array = []


func comecar() -> void:
	grupo["ramificou"] = true
	var o := inst.origem(p, ctx)
	var qtd := int(p.get("quantidade", 1))
	var abertura := deg_to_rad(float(p.get("dispersao", 0.0)))
	var vel := float(p.get("velocidade", 28.0))
	var tam := float(p.get("tamanho", 0.4)) * inst.escala_fase()
	var reaproveitar := nucleo_do_contexto()
	var pe := pessoa()
	if pe:
		pe.entrar_acao()
		pe.corpo.tocar("magia_lancar", 0.06, 1.2, true)
	inst.som("magia_lancar", o["pos"], 0.0, 1.0 + randf() * 0.1)
	var base_dir: Vector3 = o["dir"]
	var lado := base_dir.cross(Vector3.UP).normalized()
	if lado.length() < 0.1:
		lado = Vector3.RIGHT
	var do_ceu := str(p.get("origem", "")) == "ceu"
	for i in qtd:
		var dir := base_dir
		var inicio: Vector3 = o["pos"]
		if absf(base_dir.y) > 0.85 and abertura > 0.0:
			# de cima para baixo (ou de baixo para cima): cone em volta do eixo
			var giro := randf() * TAU
			var eixo := Vector3(cos(giro), 0, sin(giro))
			dir = dir.rotated(eixo, randf_range(0.0, abertura * 0.5))
			if do_ceu:
				var r_ceu := tan(abertura * 0.5) * 24.0
				var off := Vector3(cos(giro), 0, sin(giro)) * randf_range(0.0, r_ceu)
				inicio += off + Vector3(0, randf_range(0.0, 8.0), 0)
				dir = (inst.mira + off * 0.6 - inicio).normalized()
		elif qtd > 1 and abertura > 0.0:
			var a := lerpf(-abertura * 0.5, abertura * 0.5, float(i) / (qtd - 1))
			dir = dir.rotated(Vector3.UP, a)
		elif abertura > 0.0:
			dir = dir.rotated(Vector3.UP, randf_range(-abertura, abertura) * 0.5).rotated(lado, randf_range(-abertura, abertura) * 0.25)
		var mov := str(p.get("movimento", "reto"))
		if mov == "arco":
			dir = (dir + Vector3(0, 0.45, 0)).normalized()
		var n: NucleoMagia
		if i == 0 and reaproveitar and qtd == 1:
			n = reaproveitar
			n.tamanho = maxf(n.tamanho, tam)
		else:
			n = NucleoMagia.criar(preset(), "esfera" if mov != "rasteiro" else "cristal", inst.cor(p), inst.cor2(p), brilho(), tam)
			VisualMagia.raiz().add_child(n)
			n.global_position = inicio
		n.girar = Vector3(2.0, 3.0, 0.0)
		if bool(p.get("rastro", true)):
			var r := RastroMagia.criar(n, inst.cor2(p), maxf(0.06, n.tamanho * 0.55), 0.28)
			VisualMagia.raiz().add_child(r)
		var pr := {"inst": inst, "no": n, "pos": n.global_position, "base": n.global_position, "vel": dir * vel, "dist": 0.0,
			"raio": maxf(0.15, n.tamanho * 0.5), "forca": inst.forca(p), "vivo": true, "atingidos": {}, "t": 0.0,
			"alvo": _escolher_alvo(n.global_position, dir), "fase": randf() * TAU, "dano": float(p.get("dano", 12.0))}
		_proj.append(pr)
		InstanciaMagia.projeteis.append(pr)
	VisualMagia.clarao(o["pos"], inst.cor2(p), 0.35 + tam * 0.4, 0.1)


func _escolher_alvo(de: Vector3, dir: Vector3) -> Node3D:
	if str(p.get("movimento", "")) != "perseguir":
		return null
	if inst.alvo_mira and is_instance_valid(inst.alvo_mira):
		return inst.alvo_mira
	var melhor: Node3D = null
	var melhor_v := -1.0
	for a: Node3D in inst.alvos_em_raio(de, float(p.get("alcance", 60.0))):
		var d := (a.global_position + Vector3(0, 1, 0) - de)
		var v := d.normalized().dot(dir) / maxf(1.0, d.length() * 0.05)
		if v > melhor_v and d.normalized().dot(dir) > 0.3:
			melhor_v = v
			melhor = a
	return melhor


func processar(dt: float) -> void:
	t += dt
	var pe := pessoa()
	if pe and t > 0.35 and pe.estado == "acao" and pe.corpo.atual() == "magia_lancar":
		pe.sair_acao()
	var vivos := 0
	for pr: Dictionary in _proj:
		if not pr["vivo"]:
			continue
		vivos += 1
		_mover(pr, dt)
	if vivos == 0:
		acabar()


func _mover(pr: Dictionary, dt: float) -> void:
	# zonas de tempo de outras magias desaceleram (ou param) o projétil
	dt *= PecaTempo.fator_em(pr["pos"], inst)
	if dt <= 0.0001:
		return
	pr["t"] = float(pr["t"]) + dt
	var mov := str(p.get("movimento", "reto"))
	var vel: Vector3 = pr["vel"]
	var antes: Vector3 = pr["pos"]
	match mov:
		"arco":
			vel.y -= 14.0 * dt
		"perseguir":
			var alvo: Node3D = pr["alvo"]
			if alvo and is_instance_valid(alvo):
				var quer := ((alvo.global_position + Vector3(0, 1.0, 0)) - antes).normalized() * vel.length()
				vel = vel.lerp(quer, minf(1.0, dt * 3.5))
	pr["vel"] = vel
	var novo: Vector3
	if mov == "espiral":
		pr["base"] = (pr["base"] as Vector3) + vel * dt
		var d := vel.normalized()
		var lado := d.cross(Vector3.UP).normalized()
		if lado.length() < 0.1:
			lado = Vector3.RIGHT
		var cima := lado.cross(d)
		var a := float(pr["t"]) * 10.0 + float(pr["fase"])
		novo = (pr["base"] as Vector3) + (lado * cos(a) + cima * sin(a)) * 0.6
	else:
		novo = antes + vel * dt
	if mov == "rasteiro":
		novo.y = inst.altura_chao(novo) + maxf(0.3, float(pr["raio"]))
	pr["dist"] = float(pr["dist"]) + antes.distance_to(novo)
	pr["pos"] = novo
	var n: NucleoMagia = pr["no"]
	if is_instance_valid(n):
		n.global_position = novo
	# chão (olhando alguns pontos do caminho, para não atravessar morros). O
	# caminho do quadro para no chão, mas quem está antes dele ainda é acertado
	# primeiro (com o jogo lento, um quadro anda muitos metros).
	var bateu_chao := false
	if mov != "rasteiro":
		var passos := clampi(int(antes.distance_to(novo) / 0.8), 1, 12)
		for k in range(1, passos + 1):
			var q := antes.lerp(novo, float(k) / passos)
			var chao := inst.altura_chao(q)
			if q.y <= chao + 0.05:
				q.y = chao + 0.1
				novo = q
				pr["pos"] = q
				if is_instance_valid(n):
					n.global_position = q
				bateu_chao = true
				break
	# barreiras de outros
	for b: Dictionary in InstanciaMagia.barreiras:
		if b["inst"] == inst or float(b["vida"]) <= 0.0:
			continue
		if PecaBarreira.dentro(b, novo, float(pr["raio"])) != PecaBarreira.dentro(b, antes, float(pr["raio"])) or PecaBarreira.cruza(b, antes, novo):
			var dano_b := float(pr["dano"]) * inst.mult_dano()
			if float(b.get("absorve", 0.0)) > 0.0 and (b["inst"] as InstanciaMagia).dono is Pessoa:
				var dono_b := (b["inst"] as InstanciaMagia).dono as Pessoa
				dono_b.atributos.energia = minf(dono_b.atributos.valor("energia_max"), dono_b.atributos.energia + dano_b * float(b["absorve"]) / 100.0)
			if bool(b.get("reflete", false)):
				_refletir(pr, antes, (b["inst"] as InstanciaMagia).dono, float(b.get("angulo_reflexo", 0.0)))
				return
			PecaBarreira.levar(b, dano_b, novo)
			_impacto(pr, novo, null, false)
			return
	# construções (paredes, portas…) no caminho
	if inst.mundo and inst.is_inside_tree():
		var bate := Destruicao.peca_no_caminho(inst.get_world_3d(), antes, novo)
		if not bate.is_empty():
			var ponto_c: Vector3 = bate["ponto"]
			(bate["peca"] as PecaConstrucao).receber_dano(float(pr["dano"]) * inst.mult_dano(), Destruicao.tipo_da_magia(p), inst.dono)
			pr["pos"] = ponto_c
			if is_instance_valid(n):
				n.global_position = ponto_c
			_impacto(pr, ponto_c, null, false)
			return
	# choque com projéteis de outras magias (pelo caminho do quadro)
	for q: Dictionary in InstanciaMagia.projeteis.duplicate():
		if q["inst"] == inst or not q["vivo"] or not pr["vivo"]:
			continue
		var perto := Geometry3D.get_closest_point_to_segment(q["pos"], antes, novo)
		if perto.distance_to(q["pos"]) < float(pr["raio"]) + float(q["raio"]) + float((q["vel"] as Vector3).length()) * dt * 0.5:
			_choque(pr, q)
			if not pr["vivo"]:
				return
	# pessoas (pelo caminho todo do quadro)
	var atingidos: Dictionary = pr["atingidos"]
	for par: Array in inst.alvos_no_segmento(antes, novo, float(pr["raio"]), pr.has("refletido_por")):
		var a: Node3D = par[1]
		if atingidos.has(a.get_instance_id()):
			continue
		atingidos[a.get_instance_id()] = true
		var ponto: Vector3 = par[2]
		if a is Pessoa and (a as Pessoa).marcas and not (a as Pessoa).marcas.especial("refletir_projeteis").is_empty():
			_refletir(pr, antes, a)
			return
		if pr.has("refletido_por") and a == pr["refletido_por"]:
			continue
		var ok := inst.acertar(a, float(pr["dano"]), vel.normalized(), float(p.get("empurrao", 2.0)), p, ponto)
		if ok:
			acertou = true
		if not bool(p.get("perfura", false)):
			pr["pos"] = ponto
			if is_instance_valid(n):
				n.global_position = ponto
			_impacto(pr, ponto, a, ok)
			return
	if bateu_chao and pr["vivo"]:
		_impacto(pr, novo, null)
		return
	if float(pr["dist"]) >= float(p.get("alcance", 60.0)):
		_impacto(pr, novo, null, false, true)


## Uma barreira-espelho ou a Marca do Espelho devolve o projétil: ele volta e
## passa a não acertar quem refletiu (mas acerta quem lançou).
## Devolve o projétil (com ângulo, manda para outro lado: prisma de direções).
func _refletir(pr: Dictionary, onde: Vector3, quem: Node3D, angulo := 0.0) -> void:
	pr["vel"] = -(pr["vel"] as Vector3)
	if absf(angulo) > 0.01:
		pr["vel"] = (pr["vel"] as Vector3).rotated(Vector3.UP, deg_to_rad(angulo))
	pr["pos"] = onde
	pr["base"] = onde
	pr["refletido_por"] = quem
	pr["atingidos"] = {quem.get_instance_id(): true}
	pr["dist"] = 0.0
	pr["alvo"] = inst.dono if absf(angulo) < 0.01 else null
	VisualMagia.clarao(onde, Color(0.85, 0.95, 1.0), 0.8, 0.12)
	inst.som("aparar", onde, 0.0, 1.2)
	Barramento.emitir("refletiu", {"origem": InstanciaMagia._id(quem), "posicao": onde})


## Dois projéteis se encontram: o de mais força segue com a diferença.
func _choque(pr: Dictionary, q: Dictionary) -> void:
	var fa := float(pr["forca"])
	var fb := float(q["forca"])
	var ponto := ((pr["pos"] as Vector3) + (q["pos"] as Vector3)) * 0.5
	VisualMagia.clarao(ponto, Color.WHITE, 1.0, 0.15)
	VFX.faiscas(ponto, Vector3.UP, inst.cor2(p), 24, 1.4)
	inst.som("magia_explosao", ponto, -6.0, 1.5)
	Barramento.emitir("magia_choque", {"posicao": ponto, "forca_a": fa, "forca_b": fb})
	if fa > fb:
		pr["forca"] = fa - fb
		pr["dano"] = float(pr["dano"]) * (fa - fb) / fa
		PecaLancar.desfazer_projetil(q)
	elif fb > fa:
		q["forca"] = fb - fa
		q["dano"] = float(q["dano"]) * (fb - fa) / fb
		PecaLancar.desfazer_projetil(pr)
	else:
		PecaLancar.desfazer_projetil(q)
		PecaLancar.desfazer_projetil(pr)


## Some com um projétil (perdeu um choque, foi apagado por uma onda).
static func desfazer_projetil(pr: Dictionary) -> void:
	if not pr["vivo"]:
		return
	pr["vivo"] = false
	InstanciaMagia.projeteis.erase(pr)
	var n: NucleoMagia = pr["no"]
	if is_instance_valid(n):
		VFX.faiscas(n.global_position, Vector3.UP, n.cor2, 10, 0.8)
		n.desfazer(0.2)


func _impacto(pr: Dictionary, pos: Vector3, alvo: Node3D, ok := false, sumiu := false) -> void:
	pr["vivo"] = false
	InstanciaMagia.projeteis.erase(pr)
	var n: NucleoMagia = pr["no"]
	var vel: Vector3 = pr["vel"]
	var tem_proxima := int(grupo["fim"]) + 1 < (inst.def["pecas"] as Array).size()
	if not sumiu:
		VisualMagia.clarao(pos, inst.cor2(p), 0.5 + float(pr["raio"]), 0.1)
		VFX.faiscas(pos, -vel.normalized() + Vector3.UP * 0.4, inst.cor2(p), 14, 1.0)
		if not tem_proxima:
			inst.som("acerto_forte" if ok else "acerto", pos, -2.0, 1.3)
	var segue := tem_proxima and (inst.quando(int(grupo["fim"]) + 1) != "ao_acertar" or ok)
	if segue:
		inst.ramificar(self, {"pos": pos, "dir": vel.normalized(), "nucleo": n, "alvo": alvo, "acertou": ok}, ok)
	elif is_instance_valid(n):
		n.desfazer(0.25)


func cancelar() -> void:
	for pr: Dictionary in _proj:
		PecaLancar.desfazer_projetil(pr)
	terminou = true
