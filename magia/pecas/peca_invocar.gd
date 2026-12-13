class_name PecaInvocar
extends PecaMagia
## Invocar: chama aliados que lutam do lado de quem lança (espírito, cópia,
## guerreiro) ou uma ilusão que só distrai (some no primeiro golpe). Usam o
## mesmo corpo e a mesma IA das pessoas. Somem no fim, sem deixar itens.
## Ecos (replay de ações): se a peça de antes gravou (tempo com "gravar") ou
## se "passado" pede os últimos segundos, as cópias e ilusões refazem o
## caminho e os golpes gravados, em laço (várias em fila, uma depois da outra).

var _invocados: Array = []


func comecar() -> void:
	var qtd := int(p.get("quantidade", 1))
	var forma := str(p.get("forma", "espirito"))
	var pe := pessoa()
	var base_nivel := int(pe.ficha.get("nivel", 1)) if pe else 1
	var nivel := int(p.get("nivel", 0))
	if nivel <= 0:
		nivel = base_nivel
	var frente := -inst.dono.global_transform.basis.z
	frente.y = 0
	frente = frente.normalized() if frente.length() > 0.01 else Vector3.FORWARD
	# o que os ecos repetem
	var gravacao: Array = ctx.get("gravacao", [])
	if float(p.get("passado", 0.0)) > 0.0 and pe:
		gravacao = pe.trecho_rastro(float(p["passado"]))
	var repetir := forma in ["copia", "ilusao"] and gravacao.size() >= 2
	# ilusão por observador: uma ilusão para cada inimigo perto, que só ele vê
	# (com a cara de outra pessoa, diferente para cada um)
	var observadores: Array = []
	if forma == "ilusao" and bool(p.get("por_observador", false)):
		var centro_o: Vector3 = inst.origem(p, ctx)["pos"]
		for a: Node3D in inst.alvos_em_raio(centro_o, inst.raio_efetivo(float(p.get("raio", 10.0)))):
			if a is Pessoa:
				observadores.append(a)
		qtd = observadores.size()
	for i in qtd:
		var ang := (float(i) - (qtd - 1) * 0.5) * 0.7
		var pos := inst.no_chao(inst.dono.global_position + frente.rotated(Vector3.UP, ang) * float(p.get("distancia", 2.5)))
		if not observadores.is_empty():
			# aparece perto de quem a vê, entre ele e quem lançou
			var ob := observadores[i] as Pessoa
			pos = inst.no_chao(ob.global_position + (inst.dono.global_position - ob.global_position).normalized() * 2.5)
		var f: Dictionary
		if not observadores.is_empty():
			# o observador vê alguém que não existe (cada um vê um)
			f = GeradorPessoas.gerar(hash([inst.get_instance_id(), i, "ilusao"]), {"idade": 30.0})
			f["nome"] = "Ilusão"
			f["observadores"] = [str((observadores[i] as Pessoa).ficha.get("id", ""))]
			f["hostis"] = [str((observadores[i] as Pessoa).ficha.get("id", ""))]
		elif forma in ["copia", "ilusao"] and pe:
			f = pe.ficha.duplicate(true)
			f.erase("marcas")
			f.erase("magias")
			f.erase("barra")
			f.erase("atalhos")
			f.erase("magia_mao")
			f.erase("atributos")
			f["nome"] = ("Ilusão de " if forma == "ilusao" else "Cópia de ") + str(pe.ficha.get("nome", ""))
		else:
			f = GeradorPessoas.gerar(hash([inst.get_instance_id(), i]), {"nivel": nivel, "idade": 30.0})
			f["nome"] = "Espírito" if forma == "espirito" else "Guerreiro invocado"
		f["id"] = "invocado_%d_%d" % [inst.get_instance_id(), i]
		f["nivel"] = nivel
		f["aliado_de"] = InstanciaMagia._id(inst.dono)
		f["invocado"] = true
		f["ilusao"] = forma == "ilusao"
		if not f.has("observadores"):
			f["hostis"] = []
		var n := Pessoa.new(f)
		n.mundo = inst.mundo
		VisualMagia.raiz().add_child(n)
		n.global_position = pos + Vector3(0, 0.1, 0)
		n.rotation.y = inst.dono.rotation.y
		var fr := float(p.get("forca_relativa", 0.6))
		for k: String in ["vida_max", "forca", "agilidade", "resistencia", "defesa", "fluxo", "forca_funcional"]:
			n.atributos.por_mod("invocacao", k, "multiplicar", fr if forma != "ilusao" else 0.01)
		n.atributos.encher()
		if repetir:
			# eco: refaz o que foi gravado; um atrás do outro, em fila
			var passo := float(gravacao[gravacao.size() - 1]["t"]) / maxf(1.0, qtd)
			n.add_child(Repeticao.new(n, gravacao, passo * i, Vector3.ZERO))
			n.global_position = (gravacao[0]["pos"] as Vector3) + Vector3(0, 0.1, 0)
		else:
			var ia := ControleIA.new(n)
			n.add_child(ia)
		if forma == "espirito":
			_fantasma(n, inst.cor(p))
		elif forma == "ilusao":
			# quem não está entre os observadores (o jogador, de fora) quase não vê
			var de_fora: bool = not observadores.is_empty() and not (observadores[i] as Pessoa).eh_jogador
			_fantasma(n, inst.cor2(p), 0.85 if de_fora else 0.35)
			n.levou_golpe.connect(func(_q: Pessoa, _d: float, _de: Node) -> void: _sumir(n))
		VisualMagia.coluna(pos, inst.cor2(p), 2.4, 0.5)
		_invocados.append(n)
		acertou = true
	inst.som("nivel", inst.dono.global_position, -4.0, 0.7)
	if pe:
		pe.corpo.tocar("magia_lancar", 0.08, 1.1, true)


## Deixa o corpo translúcido e brilhando (espíritos e ilusões).
static func _fantasma(n: Pessoa, cor: Color, transparencia := 0.45) -> void:
	var m := VisualMagia.mat_aura(cor, 0.9, 1.4)
	m.set_shader_parameter("dentro", 0.25)
	for mi: Node in n.corpo.find_children("*", "MeshInstance3D", true, false):
		var g := mi as MeshInstance3D
		g.transparency = transparencia
		g.material_overlay = m
		g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func processar(dt: float) -> void:
	t += dt
	# quem já foi tirado do mundo por outra coisa sai da lista
	_invocados = _invocados.filter(func(x: Variant) -> bool: return is_instance_valid(x))
	if t >= float(p.get("duracao", 20.0)) or not is_instance_valid(inst.dono):
		for n: Pessoa in _invocados:
			_sumir(n)
		acabar({"pos": inst.dono.global_position + Vector3(0, 1, 0) if is_instance_valid(inst.dono) else Vector3.ZERO, "dir": ctx.get("dir", Vector3.FORWARD),
			"nucleo": null, "alvo": null, "acertou": acertou})
	else:
		# quem caiu derrotado some (invocação não fica caída no mundo)
		for n: Pessoa in _invocados:
			if is_instance_valid(n) and n.estado in ["caido", "morto"]:
				_sumir(n)


func _sumir(n: Variant) -> void:
	if not is_instance_valid(n) or n.is_queued_for_deletion():
		return
	VisualMagia.coluna(n.global_position, inst.cor2(p), 2.0, 0.4)
	VFX.faiscas(n.global_position + Vector3(0, 1, 0), Vector3.UP, inst.cor2(p), 16, 1.0)
	n.queue_free()


func cancelar() -> void:
	for n: Variant in _invocados:
		if is_instance_valid(n):
			_sumir(n)
	terminou = true
