class_name ControleIA
extends Node
## Cérebro de luta de um NPC. Usa exatamente as mesmas ações do jogador
## (luta.pedir, pedir_esquiva, defender). Reage pelo que vê: percepção decide
## o tempo de reação e a chance de aparar; agilidade, a de esquivar.
## A personalidade (ficha.personalidade) decide coragem e crueldade.

var pessoa: Pessoa
var alvo: Pessoa
## Torre de magia de um inimigo que esta pessoa está derrubando (quando não tem gente para lutar).
var torre_alvo: TorreMagia
var _t_torre := 0.0
var ativo := true
var _t_busca := 0.0
var _t_reacao := 0.0
var _reagindo := false
var _t_defesa := 0.0
var _t_ataque := 0.0
var _t_rodear := 0.0
var _lado := 1.0
var _decidiu_sobre: Dictionary = {}   # derrotados já decididos
var _t_magia := 1.0
var _rng := RandomNumberGenerator.new()
var _fim := ""                        # o que decidiu quando está muito ferido: lutar, fugir ou render
var _t_fim := 0.0
var _t_reforco := 2.0
var _pediu_a: Dictionary = {}         # a quem já pediu rendição nesta luta
var mente: Mente
var mente_bicho: Node                 # MenteBicho, quando é um bicho


func _init(p: Pessoa) -> void:
	pessoa = p
	name = "ControleIA"
	_rng.randomize()


func personalidade(chave: String, padrao: float) -> float:
	var p: Dictionary = pessoa.ficha.get("personalidade", {})
	return float(p.get(chave, padrao))


var _lod_acc := 0.0
var _lod_k := 0


func _physics_process(delta: float) -> void:
	var _perfil_t := Perfil.t0()
	_physics_process_medido(delta)
	Perfil.soma("ia_fisica", _perfil_t)


func _physics_process_medido(delta: float) -> void:
	if not ativo or pessoa == null or not pessoa.de_pe():
		return
	if pessoa.estado == "rendido":
		alvo = null
		return
	# sem alvo e longe do jogador: olha em volta menos vezes
	if pessoa.detalhe > 0 and (alvo == null or not is_instance_valid(alvo)):
		_lod_acc += delta
		_lod_k += 1
		if _lod_k % (pessoa.detalhe * 2) != 0:
			return
		delta = _lod_acc
		_lod_acc = 0.0
	_t_busca -= delta
	if _t_busca <= 0.0:
		_t_busca = 0.4
		_procurar_alvo()
	# mente: medo faz fugir de quem assustou; provocação muda o alvo
	if pessoa.estados.tem("medo"):
		var de: Variant = pessoa.estados.ativos["medo"].get("de")
		if de is Node3D and is_instance_valid(de):
			var fuga := pessoa.global_position - (de as Node3D).global_position
			fuga.y = 0
			pessoa.querer_dir = fuga.normalized() if fuga.length() > 0.1 else Vector3.FORWARD
			pessoa.querer_correr = true
			pessoa.querer_olhar = Vector3.ZERO
			pessoa.luta.parar_defesa()
			return
	if pessoa.estados.tem("provocado"):
		var quem: Variant = pessoa.estados.ativos["provocado"].get("de")
		if quem is Pessoa and is_instance_valid(quem) and (quem as Pessoa).viva():
			alvo = quem
	if pessoa.estados.tem("confuso") and _rng.randf() < delta * 0.8:
		var outros := pessoa.get_tree().get_nodes_in_group("pessoas").filter(func(n: Node) -> bool: return n != pessoa and (n as Pessoa).viva())
		if not outros.is_empty():
			alvo = outros[_rng.randi() % outros.size()]
	if (alvo == null or not is_instance_valid(alvo)) and mente_bicho == null and _derrubar_torre(delta):
		return
	if alvo == null or not is_instance_valid(alvo):
		if mente == null and mente_bicho == null:
			_parado()
		else:
			pessoa.mirando = false
			pessoa.luta.parar_defesa()
		return
	var d := alvo.global_position - pessoa.global_position
	d.y = 0
	var dist := d.length()
	var dir := d / maxf(dist, 0.01)
	pessoa.querer_olhar = dir
	pessoa.direcao_mira = dir
	pessoa.mirando = true
	# alvo derrotado: terminar ou poupar
	if alvo.estado == "caido":
		_decidir_derrotado(dist, dir)
		return
	# alvo se rendeu: aceitar (prender, levar o ouro, poupar) ou, se é cruel, continuar
	if alvo.estado == "rendido":
		_decidir_rendido(dist, dir)
		return
	_decidiu_sobre.erase("r:" + str(alvo.get_instance_id()))
	if alvo.estado == "morto":
		alvo = null
		_parado()
		return
	# fugir quando está muito ferido e não tem coragem
	var vida_rel := pessoa.atributos.vida / maxf(pessoa.atributos.valor("vida_max"), 1.0)
	# ferido e com poção na bolsa: bebe (o mesmo tempo de uso do jogador)
	if vida_rel < 0.35 and pessoa.uso_atual.is_empty() and not pessoa.luta.atacando():
		var cura := Consumo.rapido(pessoa, 0)
		if cura != "" and _rng.randf() < 0.05:
			Consumo.comecar(pessoa, cura)
	# muito ferido: decide (de tempos em tempos) se continua, foge ou se rende
	_t_fim -= delta
	if vida_rel < Rendicao.n("render_vida") and _t_fim <= 0.0:
		_t_fim = 5.0
		_fim = _decidir_fim()
		if _fim == "render" and Rendicao.render(pessoa, alvo):
			return
	elif vida_rel >= Rendicao.n("render_vida") + 0.1:
		_fim = ""
	if _fim == "fugir":
		pessoa.querer_dir = -dir
		pessoa.querer_correr = true
		pessoa.luta.parar_defesa()
		return
	# chamar reforço quando a coisa aperta (guarda chama sempre)
	_t_reforco -= delta
	if _t_reforco <= 0.0:
		_t_reforco = 2.0
		_talvez_reforco(vida_rel)
		# companheiro cruel e sem lealdade vê quem segue quase caindo
		if Traicao.oportunidade(pessoa, _rng):
			return
	pessoa.querer_correr = dist > 7.0
	# magia: enquanto conjura, fica virado para o alvo e espera
	if pessoa.conjurador.conjurando():
		pessoa.querer_dir = Vector3.ZERO
		return
	_t_magia -= delta
	if _t_magia <= 0.0:
		_t_magia = _rng.randf_range(0.7, 1.8)
		if _usar_magia(dist, vida_rel):
			return
	# reação ao golpe que vem
	_t_defesa -= delta
	if alvo.luta and alvo.luta.atacando() and alvo.luta.fase() == "preparo" and dist < 2.4:
		if not _reagindo:
			_reagindo = true
			_t_reacao = clampf(0.42 - pessoa.atributos.valor("percepcao") / 80.0, 0.08, 0.42)
	if _reagindo:
		_t_reacao -= delta
		if _t_reacao <= 0.0:
			_reagindo = false
			_reagir(dir)
	if _t_defesa > 0.0:
		pessoa.luta.comecar_defesa()
		pessoa.querer_dir = Vector3.ZERO
		return
	pessoa.luta.parar_defesa()
	# distância e ataque
	_t_ataque -= delta
	var ideal := pessoa.distancia_luta()
	var longe := ideal > 5.0
	# de longe (arco, besta): uma faixa larga onde atira; perto demais, recua
	var min_d := 5.0 if longe else ideal - 0.45
	var max_d := ideal + 6.0 if longe else ideal + 0.35
	if dist > max_d:
		pessoa.querer_dir = dir
	elif dist < min_d:
		pessoa.querer_dir = -dir * 0.6
	else:
		pessoa.querer_dir = Vector3.ZERO
		if _t_ataque <= 0.0 and pessoa.pode_agir() and not pessoa.luta.atacando():
			_atacar(dist)
	# rodear quando está esperando
	_t_rodear -= delta
	if _t_rodear <= 0.0:
		_t_rodear = _rng.randf_range(1.0, 2.5)
		_lado = -_lado
	if pessoa.querer_dir == Vector3.ZERO and _t_ataque > 0.25 and not pessoa.luta.atacando():
		pessoa.querer_dir = Vector3(-dir.z, 0, dir.x) * _lado * 0.5
	# continuar o combo
	if pessoa.luta.atacando() and pessoa.luta.fase() == "recuperando" and dist < 1.6:
		var agress := personalidade("agressividade", 0.5)
		if _rng.randf() < 0.035 + agress * 0.05:
			pessoa.luta.pedir("soco" if str(pessoa.luta.golpe.get("tipo")) == "soco" else "chute")


## Sem gente para lutar e com uma torre de inimigo perto: vai lá e derruba.
func _derrubar_torre(delta: float) -> bool:
	_t_torre -= delta
	if _t_torre <= 0.0:
		_t_torre = 0.6
		torre_alvo = TorreMagia.inimiga_perto(pessoa, 16.0) if not TorreMagia.todas.is_empty() else null
	if torre_alvo == null or not is_instance_valid(torre_alvo) or torre_alvo.vida <= 0.0:
		torre_alvo = null
		return false
	var d := torre_alvo.global_position - pessoa.global_position
	d.y = 0
	var dist := d.length()
	var dir := d / maxf(dist, 0.01)
	pessoa.querer_olhar = dir
	pessoa.direcao_mira = dir
	pessoa.mirando = true
	pessoa.querer_correr = dist > 7.0
	if dist > pessoa.distancia_luta() + torre_alvo.raio_alvo * 0.6:
		pessoa.querer_dir = dir
	else:
		pessoa.querer_dir = Vector3.ZERO
		_t_ataque -= delta
		if _t_ataque <= 0.0 and pessoa.pode_agir() and not pessoa.luta.atacando() and pessoa.atributos.estamina > 10.0:
			_t_ataque = _rng.randf_range(0.4, 1.0)
			pessoa.luta.pedir("soco" if _rng.randf() < 0.6 else "chute")
	return true


## Escolhe uma magia pelo que ela faz (alcance, custo, recarga, dano), sem
## código por magia: usa as mesmas regras e o mesmo executor do jogador.
func _usar_magia(dist: float, vida_rel: float) -> bool:
	var c := pessoa.conjurador
	var melhor := ""
	var melhor_v := 0.0
	var prudencia := personalidade("prudencia", 0.5)
	for id: String in c.conhecidas():
		if c.motivo(id) != "":
			continue
		var def := Magias.normalizar(Registro.obter("magias", id))
		if pessoa.atributos.energia < float(def["custo"]) * (0.6 + prudencia * 0.6):
			continue
		var tipos := Magias.pecas_da_senha(def)
		var v := 0.0
		if "colosso" in tipos:
			# armadura gigante: na luta, com energia sobrando, e se ainda não está dentro de uma
			if ColossoMagia.de(pessoa) == null and dist < 20.0 and pessoa.atributos.energia > pessoa.atributos.valor("energia_max") * 0.5:
				v = 45.0 * _rng.randf_range(0.8, 1.2)
			else:
				continue
		elif "torre" in tipos:
			# torre de reforço: no começo da luta, até o máximo dela
			var pt: Dictionary = def["pecas"][tipos.find("torre")]
			if dist < 25.0 and TorreMagia.de(pessoa).size() < int(pt.get("max_torres", 5)):
				v = 32.0 * _rng.randf_range(0.8, 1.2)
		elif "efeito" in tipos or "barreira" in tipos:
			if vida_rel < 0.55:
				v = 40.0 * (1.0 - vida_rel)
		elif "campo" in tipos and def["pecas"][0].get("alvos", "") == "aliados":
			if vida_rel < 0.5:
				v = 30.0
		else:
			var alc := Magias.alcance(def)
			if dist > alc * 0.95:
				continue
			var dano := Magias.dano_estimado(def)
			if dano <= 0.0:
				continue
			v = dano * _rng.randf_range(0.7, 1.3)
			if dist < 2.2 and not ("onda" in tipos or "campo" in tipos or "explodir" in tipos and alc < 6.0):
				v *= 0.25
			elif dist > 3.0:
				v *= 1.6
		if v > melhor_v:
			melhor_v = v
			melhor = id
	if melhor == "" or _rng.randf() > 0.35 + personalidade("agressividade", 0.5) * 0.4:
		return false
	var a := alvo
	var inst: InstanciaMagia
	if "torre" in Magias.pecas_da_senha(Registro.obter("magias", melhor)):
		# a torre fica perto de quem lança, um pouco para o lado do inimigo
		var lado := a.global_position - pessoa.global_position
		lado.y = 0
		var onde := pessoa.global_position + (lado.normalized() if lado.length() > 0.1 else pessoa.frente()) * 2.5
		inst = c.usar(melhor, onde, null)
	else:
		inst = c.usar(melhor, a.global_position + Vector3(0, 1.0, 0), a, func() -> Vector3:
			return a.global_position + Vector3(0, 1.0, 0) if is_instance_valid(a) else pessoa.global_position + pessoa.frente() * 5.0)
	if inst == null:
		return false
	# solta a carga depois de um tempo (quem é mais agressivo carrega menos)
	var espera := _rng.randf_range(0.0, 1.2) * (1.0 - personalidade("agressividade", 0.5) * 0.5)
	var dm := Registro.obter("magias", melhor)
	if "colosso" in Magias.pecas_da_senha(dm):
		# a armadura gigante: segura até a última fase
		var pc: Dictionary = dm["pecas"][Magias.pecas_da_senha(dm).find("colosso")]
		espera = float(pc.get("fases", 3)) * float(pc.get("tempo_fase", 0.9)) + 0.2
	get_tree().create_timer(espera, false).timeout.connect(c.soltar)
	return true


func _reagir(dir: Vector3) -> void:
	var a := pessoa.atributos
	var p_aparar := clampf(a.valor("percepcao") / 60.0, 0.05, 0.6)
	var p_esquivar := clampf(a.valor("agilidade") / 50.0, 0.05, 0.6)
	var sorte := _rng.randf()
	if sorte < p_aparar:
		_t_defesa = _rng.randf_range(0.35, 0.6)
		pessoa.luta.comecar_defesa()
	elif sorte < p_aparar + p_esquivar and a.estamina > Pessoa.CUSTO_ESQUIVA:
		pessoa.querer_dir = Vector3(-dir.z, 0, dir.x) * (1.0 if _rng.randf() < 0.5 else -1.0)
		pessoa.pedir_esquiva()
	elif sorte < p_aparar + p_esquivar + 0.25:
		_t_defesa = _rng.randf_range(0.4, 0.8)


func _atacar(dist: float) -> void:
	var agress := personalidade("agressividade", 0.5)
	_t_ataque = _rng.randf_range(0.35, 1.1) * (1.4 - agress)
	if pessoa.atributos.estamina < 15.0:
		_t_ataque += 0.8
		return
	# arco, besta e arremesso: mira no alvo (com a dianteira de quem corre) e solta
	if Armas.a_distancia(pessoa) and Armas.tem_municao(pessoa):
		var fam := Armas.familia(pessoa)
		if bool(fam.get("arremesso", false)):
			pessoa.mira_ponto = alvo.global_position + Vector3(0, 1.1, 0)
			pessoa.luta.pedir("soco")
			_t_ataque = _rng.randf_range(1.0, 2.0)
			return
		if pessoa.luta.comecar_mira():
			var a := alvo
			var espera := clampf(float(fam.get("tensao", 1.0)) * _rng.randf_range(0.7, 1.1), 0.2, 1.4)
			get_tree().create_timer(espera, false).timeout.connect(func() -> void:
				if is_instance_valid(a) and is_instance_valid(pessoa):
					var voo := pessoa.global_position.distance_to(a.global_position) / 45.0
					pessoa.luta.soltar_ataque(a.global_position + Vector3(0, 1.1 + voo * voo * 4.9, 0) + a.velocity * voo * _rng.randf_range(0.6, 1.0)))
			_t_ataque = espera + _rng.randf_range(0.6, 1.4)
		return
	# golpe forte de vez em quando (com arma), mais quem é agressivo
	if not Inventario.arma(pessoa).is_empty() and _rng.randf() < 0.12 + agress * 0.15 and pessoa.atributos.estamina > 30.0:
		pessoa.luta.pedir("forte")
		return
	if alvo.luta and alvo.luta.defendendo and _rng.randf() < 0.55:
		pessoa.luta.pedir("empurrao")
	elif dist > ideal_ataque() + 0.1 or _rng.randf() < 0.3:
		pessoa.luta.pedir("chute")
	else:
		pessoa.luta.pedir("soco")


func _decidir_derrotado(dist: float, dir: Vector3) -> void:
	var id := str(alvo.ficha.get("id", ""))
	if not _decidiu_sobre.has(id):
		# em duelo ninguém acaba com o outro
		var cruel := _rng.randf() < personalidade("crueldade", 0.3) and str(pessoa.ficha.get("duelo_com", "")) != id
		_decidiu_sobre[id] = cruel
		Barramento.emitir("decidiu_derrotado", {"origem": pessoa.ficha.get("id", ""), "alvo": id, "cruel": cruel, "posicao": pessoa.global_position})
	if _decidiu_sobre[id]:
		if dist > 1.2:
			pessoa.querer_dir = dir
		elif pessoa.pode_agir() and not pessoa.luta.atacando():
			pessoa.querer_dir = Vector3.ZERO
			pessoa.luta.pedir("chute")
	else:
		# poupou: vai embora do lado dele
		alvo = null
		_parado()


## Muito ferido: "lutar", "fugir" ou "render". Bicho não aceita rendição;
## quem tem coragem e orgulho continua.
func _decidir_fim() -> String:
	if mente_bicho != null or pessoa.eh_bicho():
		return "fugir" if _rng.randf() < 1.0 - personalidade("coragem", 0.5) else "lutar"
	if alvo.eh_bicho():
		return "fugir" if _rng.randf() < 1.0 - personalidade("coragem", 0.5) else "lutar"
	var c_render := Rendicao.chance(pessoa, alvo)
	var c_fugir := (1.0 - personalidade("coragem", 0.5)) * 0.8
	# não dá para correr mais que o outro: render faz mais sentido
	if alvo.atributos.valor("velocidade") >= pessoa.atributos.valor("velocidade"):
		c_render *= 1.4
		c_fugir *= 0.7
	var sorte := _rng.randf()
	if sorte < c_render:
		return "render"
	if sorte < c_render + c_fugir:
		return "fugir"
	return "lutar"


func _talvez_reforco(vida_rel: float) -> void:
	if pessoa.eh_bicho() or alvo == null or alvo.estado == "rendido":
		return
	if pessoa.has_meta("reforco_em") and Time.get_ticks_msec() - int(pessoa.get_meta("reforco_em")) < int(Rendicao.n("reforco_espera") * 1000.0):
		return
	var guarda := str(pessoa.ficha.get("profissao", "")) in ["guarda", "soldado"]
	var rel := Mente.pontos_combate(alvo) / maxf(Mente.pontos_combate(pessoa), 1.0)
	var aperto := vida_rel < 0.6 or rel > 1.3
	if not guarda and not aperto:
		return
	# o orgulhoso demora a pedir ajuda; o prudente pede logo
	var c := 0.35 + personalidade("prudencia", 0.5) * 0.4 - personalidade("orgulho", 0.5) * 0.35
	if guarda or _rng.randf() < c:
		Rendicao.chamar_reforco(pessoa, alvo)


## Quem pede rendição antes de lutar: guarda, soldado e caçador de recompensas
## diante de quem é procurado ou fora da lei.
func _pedir_antes(o: Pessoa) -> void:
	if o == null or o.eh_bicho() or _pediu_a.has(o.get_instance_id()):
		return
	var justica := str(pessoa.ficha.get("profissao", "")) in ["guarda", "soldado"] or bool(pessoa.ficha.get("cacador", false))
	if not justica:
		return
	var crim := bool(o.ficha.get("fora_da_lei", false)) or (Sociedade.atual != null and not Sociedade.atual.procurado(o).is_empty())
	if not crim:
		return
	_pediu_a[o.get_instance_id()] = true
	Rendicao.pedir(pessoa, o, _rng)


func _decidir_rendido(dist: float, dir: Vector3) -> void:
	var id := "r:" + str(alvo.get_instance_id())
	if not _decidiu_sobre.has(id):
		var cruel := _rng.randf() < personalidade("crueldade", 0.3) * 0.6 and str(pessoa.ficha.get("duelo_com", "")) != str(alvo.ficha.get("id", ""))
		_decidiu_sobre[id] = cruel
		Barramento.emitir("decidiu_rendido", {"origem": pessoa.ficha.get("id", ""), "alvo": Relacoes._id_de(alvo), "cruel": cruel, "posicao": pessoa.global_position})
		if not cruel:
			Rendicao.aceitar(pessoa, alvo)
	if _decidiu_sobre[id]:
		if dist > 1.2:
			pessoa.querer_dir = dir
		elif pessoa.pode_agir() and not pessoa.luta.atacando():
			pessoa.querer_dir = Vector3.ZERO
			pessoa.luta.pedir("soco")
	else:
		alvo = null
		_parado()


func _parado() -> void:
	pessoa.querer_dir = Vector3.ZERO
	pessoa.querer_correr = false
	pessoa.querer_olhar = Vector3.ZERO
	pessoa.mirando = false
	pessoa.luta.parar_defesa()


func _procurar_alvo() -> void:
	if alvo and is_instance_valid(alvo) and alvo.viva() and alvo.global_position.distance_to(pessoa.global_position) < 30.0:
		if not (alvo.estado == "caido" and _decidiu_sobre.has(str(alvo.ficha.get("id", ""))) and not _decidiu_sobre[str(alvo.ficha.get("id", ""))]):
			return
	alvo = null
	# bicho calmo (sem inimigos, ninguém batendo, sem dono por perto): nem procura
	if pessoa.eh_bicho() and (pessoa.ficha.get("hostis", []) as Array).is_empty() and pessoa.em_combate <= 0.0 and Relacoes.lider(pessoa) == null:
		return
	var melhor := 40.0
	for n: Node in Vizinhanca.perto(pessoa, pessoa.global_position, 40.0):
		var o := n as Pessoa
		if o == pessoa or not o.viva():
			continue
		if o.estado == "caido" and _decidiu_sobre.has(str(o.ficha.get("id", ""))):
			continue
		if not Relacoes.hostil(pessoa, o):
			continue
		if mente and not mente.vai_lutar(o):
			continue
		if mente_bicho and not mente_bicho.vai_lutar(o):
			continue
		var dd := o.global_position.distance_to(pessoa.global_position)
		# roupa barulhenta é notada de mais longe (quem já está brigando não conta)
		if dd > 25.0 * (Equipamento.fator_notado(o) if o.em_combate <= 0.0 else 1.0):
			continue
		if dd < melhor:
			melhor = dd
			alvo = o
	if alvo != null:
		_pedir_antes(alvo)


func ideal_ataque() -> float:
	return pessoa.distancia_luta() + 0.1
