class_name Luta
extends Node
## Luta corpo a corpo de uma Pessoa (jogador e NPC iguais).
## Golpes vêm do Registro (tipo "golpes"): animação, janela de acerto, combo,
## dano, alcance, empurrão, estamina e risco. Também cuida de defender e aparar.
## Com arma (ITENS 03), a família da arma escolhe os golpes: apertar = leve
## (encadeia), segurar = forte; acerto múltiplo, área, perfuração, crítico,
## postura, sangrar, puxar, poder incorporado no golpe forte; arco, besta e
## arremesso atiram de verdade (ProjetilFisico).

signal acertou(alvo: Node, info: Dictionary)
signal errou(golpe: String)
signal aparou(atacante: Node)

const JANELA_APARAR := 0.22      # segundos depois de apertar defender
const REDUCAO_DEFESA := 0.25     # quanto do dano passa defendendo

var pessoa: Pessoa
var golpe: Dictionary = {}       # golpe atual
var t := 0.0
var _acertou_neste := false
var _pedido := ""                # próximo golpe pedido (buffer)
var _t_pedido := 0.0
var defendendo := false
var _t_defesa := 99.0            # há quanto tempo começou a defender
var aberto := 0.0                # tempo restante com a guarda aberta (errou chute, foi aparado)
var combo := 0
## Segurando o ataque: vira golpe forte (corpo a corpo) ou puxa a corda (arco).
var segurando_ataque := false
var _t_seg := 0.0
var _forte_feito := false
var mirando_arco := false
var tensao := 0.0
var recarga_besta := 0.0
var _poder_neste := false
## Postura: golpes enchem; cheia, a pessoa cambaleia (abre a guarda).
var postura := 0.0
var _t_postura := 99.0
var _t_sem_luta := 0.0
## Golpe de queda (1.5): pular e chutar desce de uma vez e bate em volta ao cair.
var queda_ativa := false
const QUEDA_ALTURA_MIN := 0.7
const QUEDA_VELOCIDADE := 24.0


func _init(p: Pessoa) -> void:
	pessoa = p
	name = "Luta"


## Apertou o ataque (jogador): golpe leve ou começa a puxar o arco.
func apertar_ataque() -> void:
	segurando_ataque = true
	_t_seg = 0.0
	_forte_feito = false
	if Armas.a_distancia(pessoa):
		comecar_mira()
	else:
		pedir("soco")


## Soltou o ataque: no arco, atira na mira.
func soltar_ataque(mira: Vector3) -> void:
	segurando_ataque = false
	if mirando_arco:
		atirar(mira)


## Pede um golpe: "soco", "chute", "empurrao" ou "forte".
func pedir(acao: String) -> void:
	# o NPC que guardou a arma para uma magia pega a arma de novo para bater
	# (o jogador escolhe na barra)
	if pessoa.arma_recolhida and not pessoa.eh_jogador and acao in ["soco", "forte"] and not (pessoa.conjurador and pessoa.conjurador.conjurando()):
		pessoa.arma_recolhida = false
	_pedido = acao
	_t_pedido = 0.35


## Pular + chute: desce de uma vez. Precisa estar no ar, a um pouco do chão.
func pedir_queda() -> bool:
	if queda_ativa or pessoa.estado != "ar" or pessoa.is_on_floor():
		return false
	if pessoa.mundo:
		var chao := pessoa.mundo.altura(pessoa.global_position.x, pessoa.global_position.z)
		if pessoa.global_position.y - chao < QUEDA_ALTURA_MIN:
			return false
	if pessoa.atributos.estamina < 8.0:
		return false
	pessoa.gastar_estamina(14.0)
	queda_ativa = true
	pessoa.velocity.y = -QUEDA_VELOCIDADE
	pessoa.velocity.x *= 0.4
	pessoa.velocity.z *= 0.4
	pessoa.corpo.tocar("chute_forte", 0.05, 1.6, true)
	Sons.tocar_3d("chute", pessoa.global_position + Vector3(0, 1.2, 0), -4.0, 0.8)
	Barramento.emitir("golpe_comecou", {"origem": pessoa.ficha.get("id", ""), "golpe": "queda", "posicao": pessoa.global_position})
	return true


## Chegou ao chão no golpe de queda: pancada em volta (mais forte quanto mais alto caiu).
func impacto_queda(vel_queda: float) -> void:
	if not queda_ativa:
		return
	queda_ativa = false
	var forca := clampf(vel_queda / QUEDA_VELOCIDADE, 0.6, 1.6)
	var antes := golpe
	golpe = {"id": "queda", "nome": "Golpe de queda", "tipo": "chute", "dano": 16.0 * forca, "area": 2.2 + forca * 0.6,
		"empurrao": 6.0 * forca, "alcance": 0.1, "angulo": 360, "efeito": "poeira_forte", "som": "chute", "forte": true, "atordoar": 0.25 * forca, "estrutural": 0.2}
	_acertar_varios(0.0)
	golpe = antes
	VFX.poeira(pessoa.global_position, 2.0 + forca)
	Sons.tocar_3d("queda", pessoa.global_position, -1.0, 0.7)
	if pessoa.eh_jogador:
		Barramento.emitir("tremor", {"posicao": pessoa.global_position, "forca": 0.45 * forca})
	pessoa.corpo.tocar("aterrissar", 0.05, 1.4, true)


func comecar_defesa() -> void:
	if not defendendo:
		defendendo = true
		_t_defesa = 0.0


func parar_defesa() -> void:
	defendendo = false


func atacando() -> bool:
	return not golpe.is_empty()


## Fase do golpe atual: "preparo", "ativo", "recuperando" ou "".
func fase() -> String:
	if golpe.is_empty():
		return ""
	var j: Array = golpe.get("janela", [0.1, 0.2])
	if t < float(j[0]):
		return "preparo"
	if t <= float(j[1]):
		return "ativo"
	return "recuperando"


func processar(dt: float) -> void:
	_t_defesa += dt
	aberto = maxf(0.0, aberto - dt)
	recarga_besta = maxf(0.0, recarga_besta - dt)
	_t_postura += dt
	if _t_postura > 1.5:
		postura = maxf(0.0, postura - 14.0 * dt)
	if mirando_arco:
		var fam := Armas.familia(pessoa)
		var tt := float(fam.get("tensao", 1.0))
		tensao = 1.0 if tt <= 0.0 else minf(1.0, tensao + dt / tt)
		if pessoa.estado not in ["acao", "montado"]:
			mirando_arco = false
	# fora da luta a arma vai para as costas ou a cintura
	if golpe.is_empty() and not defendendo and not mirando_arco and pessoa.em_combate <= 0.0 and pessoa.estado == "normal":
		_t_sem_luta += dt
	else:
		_t_sem_luta = 0.0
	if pessoa.corpo is Corpo and pessoa.corpo.has_meta("arma_no"):
		var quer := _t_sem_luta > 2.5 or pessoa.arma_recolhida
		if quer != bool(pessoa.corpo.get_meta("arma_guardada", false)):
			VisualEquipamento.guardar_arma(pessoa.corpo as Corpo, quer)
	# segurando o ataque: o golpe forte da família
	if segurando_ataque:
		_t_seg += dt
		if _t_seg > 0.42 and not _forte_feito and not mirando_arco:
			_forte_feito = true
			pedir("forte")
	if _t_pedido > 0.0:
		_t_pedido -= dt
		if _t_pedido <= 0.0:
			_pedido = ""
	if golpe.is_empty():
		if _pedido != "" and (pessoa.estado == "normal" and pessoa.is_on_floor() or pessoa.estado == "montado") and aberto <= 0.0:
			var id := _primeiro(_pedido)
			_pedido = ""
			_comecar(id)
		return
	t += dt
	var dur := float(golpe.get("duracao", 0.6))
	# janela de acerto
	var j: Array = golpe.get("janela", [0.1, 0.2])
	if not _acertou_neste and t >= float(j[0]) and t <= float(j[1]):
		_tentar_acertar()
	# avanço do corpo durante o golpe
	if t < float(j[1]):
		var av := float(golpe.get("avanco", 0.5)) / maxf(float(j[1]), 0.05)
		pessoa.empurrar_se(pessoa.frente() * av * dt)
	# combo: o próximo golpe pode começar dentro da janela de combo
	var c: Array = golpe.get("combo", [9, 9])
	if _pedido != "" and t >= float(c[0]) and t <= float(c[1]):
		var prox := str(golpe.get("proximo", ""))
		var mesmo_tipo := _primeiro(_pedido)
		var id2 := ""
		if prox != "" and Registro.existe("golpes", prox) and str(Registro.obter("golpes", prox).get("tipo")) == _tipo_de(_pedido):
			id2 = prox
		else:
			id2 = mesmo_tipo
		if id2 != "" and pessoa.atributos.estamina > 1.0:
			_pedido = ""
			_terminar(false)
			_comecar(id2)
			return
	if t >= dur:
		_terminar(true)


func _tipo_de(acao: String) -> String:
	return {"soco": "soco", "chute": "chute", "empurrao": "empurrao", "forte": "forte"}.get(acao, acao)


func _primeiro(acao: String) -> String:
	var proprios: Dictionary = pessoa.ficha.get("golpes", {})
	if proprios.has(acao):
		return str(proprios[acao])
	# a família da arma escolhe (sem arma: os punhos)
	return Armas.golpe_para(pessoa, acao)


func _comecar(id: String) -> void:
	var g := Registro.obter("golpes", id)
	if g.is_empty():
		return
	var custo := float(g.get("estamina", 5))
	if pessoa.atributos.estamina < custo * 0.5:
		return
	pessoa.gastar_estamina(custo)
	golpe = g
	t = 0.0
	_acertou_neste = false
	_poder_neste = false
	defendendo = false
	_t_sem_luta = 0.0
	if pessoa.corpo is Corpo:
		VisualEquipamento.guardar_arma(pessoa.corpo as Corpo, false)
	combo += 1
	pessoa.entrar_acao()
	_virar_para_alvo()
	var vel := float(g.get("velocidade", 1.0)) * pessoa.velocidade_golpe()
	var anim := str(g.get("anim", "soco_1"))
	var dur_anim := pessoa.corpo.duracao(anim)
	if dur_anim > 0.0 and float(g.get("duracao", 0.6)) > 0.0:
		vel = dur_anim / float(g.get("duracao", 0.6)) * pessoa.velocidade_golpe()
	golpe = g.duplicate()
	golpe["duracao"] = float(g.get("duracao", 0.6)) / pessoa.velocidade_golpe()
	var jj: Array = g.get("janela", [0.1, 0.2])
	golpe["janela"] = [float(jj[0]) / pessoa.velocidade_golpe(), float(jj[1]) / pessoa.velocidade_golpe()]
	var cc: Array = g.get("combo", [9, 9])
	golpe["combo"] = [float(cc[0]) / pessoa.velocidade_golpe(), float(cc[1]) / pessoa.velocidade_golpe()]
	pessoa.corpo.tocar(anim, 0.06, vel, true)
	Sons.tocar_3d(str(g.get("som", "soco")), pessoa.global_position + Vector3(0, 1.2, 0), -4.0, 1.0 + randf_range(-0.05, 0.05))
	_trilha()
	pessoa.acao_comecou.emit(pessoa, id)
	Barramento.emitir("golpe_comecou", {"origem": pessoa.ficha.get("id", ""), "golpe": id, "posicao": pessoa.global_position})


func _terminar(natural: bool) -> void:
	if natural and not _acertou_neste and float(golpe.get("risco", 0.0)) > 0.0:
		aberto = float(golpe["risco"])
		errou.emit(str(golpe.get("id", "")))
	if natural:
		combo = 0
	golpe = {}
	t = 0.0
	pessoa.sair_acao()


func cancelar() -> void:
	queda_ativa = false
	if not golpe.is_empty():
		golpe = {}
		t = 0.0
		combo = 0


## Gira para o alvo mais provável na frente (ajuda de mira suave).
func _virar_para_alvo() -> void:
	var melhor: Node3D = null
	var melhor_d := 3.2
	var frente := pessoa.direcao_mira if pessoa.direcao_mira.length() > 0.1 else pessoa.frente()
	for n: Node in pessoa.get_tree().get_nodes_in_group("alvos"):
		if n == pessoa or n == pessoa.montaria or not n is Node3D:
			continue
		if n is Pessoa and (not (n as Pessoa).viva() or (n as Pessoa).estado == "rendido"):
			continue
		var d := (n as Node3D).global_position - pessoa.global_position
		d.y = 0
		var dist := d.length()
		if dist < melhor_d and dist > 0.01 and frente.angle_to(d) < deg_to_rad(65):
			melhor_d = dist
			melhor = n
	if melhor:
		var d2 := melhor.global_position - pessoa.global_position
		pessoa.rotation.y = atan2(-d2.x, -d2.z)
	elif pessoa.direcao_mira.length() > 0.1:
		pessoa.rotation.y = atan2(-pessoa.direcao_mira.x, -pessoa.direcao_mira.z)


func _tentar_acertar() -> void:
	# dentro da armadura gigante, o golpe vira golpe do gigante
	if pessoa.colosso != null and is_instance_valid(pessoa.colosso) and pessoa.colosso.ativo():
		if not _acertou_neste:
			_acertou_neste = true
			pessoa.colosso.golpear(self)
		return
	# arremesso: a arma sai voando
	if str(golpe.get("familia", "")) == "arremesso":
		if not _acertou_neste:
			_acertou_neste = true
			arremessar(ponto_mira())
		return
	# golpe forte com poder incorporado (a espada solta a lâmina, o martelo a onda…)
	if bool(golpe.get("poder", false)) and not _poder_neste:
		_poder_neste = true
		_soltar_poder()
	var alcance := float(golpe.get("alcance", 1.3)) * pessoa.escala()
	var arma := Inventario.arma(pessoa)
	if str(golpe.get("familia", "")) != "" and not arma.is_empty():
		# golpe de família: o alcance é o da arma vezes o do golpe
		alcance = float((arma.get("ataque", {}) as Dictionary).get("alcance", 1.3)) * float(golpe.get("alcance", 1.0)) * pessoa.escala()
	elif not arma.is_empty() and str(golpe.get("tipo", "")) == "soco":
		alcance = maxf(alcance, float((arma.get("ataque", {}) as Dictionary).get("alcance", 1.3)) * pessoa.escala())
	# de cima da montaria alcança mais longe
	if pessoa.montaria != null:
		alcance += Rendicao.n("montado_alcance")
	# a arma pode atravessar mais gente (Lança estelar)
	if int(arma.get("perfura_alvos", 0)) > int(golpe.get("perfura", 0)) and str(golpe.get("familia", "")) == "lanca":
		golpe["perfura"] = int(arma["perfura_alvos"])
	if golpe.has("area") or bool(golpe.get("multiplo", false)) or int(golpe.get("perfura", 0)) > 1:
		_acertar_varios(alcance)
		return
	var angulo := deg_to_rad(float(golpe.get("angulo", 70)))
	var frente := pessoa.frente()
	var melhor: Node3D = null
	var melhor_d := 999.0
	for n: Node in pessoa.get_tree().get_nodes_in_group("alvos"):
		if n == pessoa or n == pessoa.montaria or not n is Node3D or not n.has_method("receber_golpe"):
			continue
		if n is Pessoa and (n as Pessoa).estado == "morto":
			continue
		var d := (n as Node3D).global_position - pessoa.global_position
		var dy := d.y
		d.y = 0
		var raio := float(n.get("raio_alvo")) if n.get("raio_alvo") != null else 0.35
		var dist := d.length() - raio
		if dist > alcance or absf(dy) > 1.6:
			continue
		if d.length() > 0.05 and frente.angle_to(d) > angulo:
			continue
		if dist < melhor_d:
			melhor_d = dist
			melhor = n
	if melhor == null:
		return
	_acertou_neste = true
	var resultado := _aplicar(melhor)
	# Marca do Titã: o golpe vira força estrutural e onda de choque
	if bool(pessoa.ficha.get("tita", false)) and pessoa.mundo:
		var ponto := (melhor as Node3D).global_position + Vector3(0, 1, 0)
		Destruicao.dano_area(pessoa.mundo, ponto, 3.5, 260.0 * (0.55 + pessoa.atributos.valor("forca") / 22.0), "impacto", pessoa)
		VFX.anel(ponto, Vector3.UP, Color(0.85, 0.65, 0.25), 4.0, 0.4)
		VFX.poeira(ponto, 2.0)
		for n2: Node in pessoa.get_tree().get_nodes_in_group("pessoas"):
			var o := n2 as Pessoa
			if o != pessoa and o.viva() and o.global_position.distance_to(ponto) < 5.0:
				var dd := o.global_position - pessoa.global_position
				dd.y = 0
				o.impulso(dd.normalized() * 9.0 + Vector3(0, 3, 0))
	if str(resultado.get("resultado", "")) == "aparado":
		# aparo perfeito: fica aberto mais tempo
		var abre := Rendicao.n("aparo_perfeito_atordoa") if bool(resultado.get("perfeito", false)) else 0.9
		aberto = abre
		_terminar(false)
		pessoa.atordoar(abre, "aparado")


## Monta o golpe (dano já com força, nível e variação).
func calcular(alvo: Node3D) -> Dictionary:
	var a := pessoa.atributos
	var base := float(golpe.get("dano", 6))
	# com arma na mão, o soco vira golpe da arma (o chute continua chute);
	# golpe de família: o dano da arma vezes o do golpe
	var arma := Inventario.arma(pessoa)
	var at: Dictionary = arma.get("ataque", {}) if not arma.is_empty() else {}
	var de_familia := str(golpe.get("familia", "")) != "" and str(golpe.get("familia", "")) != "escudo"
	if not arma.is_empty() and de_familia:
		base = float(at.get("dano", base)) * float(golpe.get("mult", 1.0)) * Armas.qualidade(pessoa)
	elif not arma.is_empty() and str(golpe.get("tipo", "")) == "soco":
		base = float(at.get("dano", base)) * Armas.qualidade(pessoa)
	elif str(golpe.get("familia", "")) == "escudo":
		var esc := Armas.arma_esquerda(pessoa)
		base = float((esc.get("atributos", {}) as Dictionary).get("defesa", 4)) * 2.0 * float(golpe.get("mult", 1.0))
	var forca := a.valor("forca")
	var dano := base * (0.55 + forca / 22.0) * randf_range(0.92, 1.08)
	var dir := alvo.global_position - pessoa.global_position
	dir.y = 0
	dir = dir.normalized() if dir.length() > 0.01 else pessoa.frente()
	# crítico: do golpe, da arma e da percepção
	var chance_crit := float(golpe.get("critico", 0.0)) + float(arma.get("critico", 0.0)) + a.valor("percepcao") / 400.0
	var critico := randf() < chance_crit
	if critico:
		dano *= float(arma.get("critico_mult", 1.6))
	# multiplicadores por condição (pelas costas, contra bicho, caído, defendendo)
	var contra: Dictionary = (golpe.get("contra", {}) as Dictionary).duplicate()
	contra.merge(arma.get("contra", {}), true)
	for k: String in contra:
		if _condicao_contra(k, alvo, dir):
			dano *= float(contra[k])
	# contra-ataque: quem está de guarda aberta (foi aparado, errou) apanha mais
	var contra_ataque := alvo is Pessoa and (alvo as Pessoa).luta != null and (alvo as Pessoa).luta.aberto > 0.0
	if contra_ataque:
		dano *= Rendicao.n("contra_ataque")
	# carga montada: a velocidade da montaria entra no golpe
	if pessoa.montaria != null and is_instance_valid(pessoa.montaria):
		var vm := Vector2(pessoa.montaria.velocity.x, pessoa.montaria.velocity.z).length()
		dano *= clampf(1.0 + vm * Rendicao.n("montado_carga"), 1.0, Rendicao.n("montado_carga_max"))
	var info := {
		"dano": dano, "de": pessoa, "dir": dir, "empurrao": float(golpe.get("empurrao", 1.0)) * (0.7 + forca / 33.0),
		"tipo": str(golpe.get("tipo", "soco")), "golpe": str(golpe.get("id", "")), "forte": bool(golpe.get("forte", false)) or critico,
		"quebra_guarda": bool(golpe.get("quebra_guarda", false)) or bool(at.get("quebra_guarda", false)), "efeito": ("faisca_forte" if critico else str(golpe.get("efeito", "faisca"))),
		"ponto": pessoa.global_position + Vector3(0, 1.25 * pessoa.escala(), 0) + dir * 0.6,
		"critico": critico, "contra_ataque": contra_ataque, "postura": float(golpe.get("postura", 6.0)) * (0.6 + forca / 25.0),
		"perfura_armadura": float(golpe.get("perfura_armadura", 0.0)) + float(arma.get("perfura_armadura", 0.0)),
	}
	if de_familia and not at.is_empty():
		info["tipo_dano"] = str(at.get("tipo", "impacto"))
	elif str(golpe.get("familia", "")) == "escudo":
		info["tipo_dano"] = "impacto"
	return info


func _condicao_contra(k: String, alvo: Node3D, dir: Vector3) -> bool:
	match k:
		"costas":
			return alvo is Pessoa and (alvo as Pessoa).frente().dot(dir) > 0.5
		"bicho":
			return alvo is Pessoa and (alvo as Pessoa).eh_bicho()
		"pessoa":
			return alvo is Pessoa and not (alvo as Pessoa).eh_bicho()
		"caido":
			return alvo is Pessoa and (alvo as Pessoa).estado == "caido"
		"defendendo":
			return alvo is Pessoa and (alvo as Pessoa).luta != null and (alvo as Pessoa).luta.defendendo
		"construcao":
			return not alvo is Pessoa
	return false


## Defesa de quem recebe. Devolve o dano que passa e o resultado.
func defender_golpe(info: Dictionary) -> Dictionary:
	if not defendendo or pessoa.estado != "normal":
		return {"dano": info["dano"], "resultado": "acerto"}
	var de: Node3D = info.get("de")
	if de:
		var d := de.global_position - pessoa.global_position
		d.y = 0
		if d.length() > 0.05 and pessoa.frente().angle_to(d) > deg_to_rad(100):
			return {"dano": info["dano"], "resultado": "acerto"}   # pelas costas
	if _t_defesa <= JANELA_APARAR and not info.get("quebra_guarda", false) and not info.get("magia", false):
		aparou.emit(de)
		return {"dano": 0.0, "resultado": "aparado", "perfeito": _t_defesa <= Rendicao.n("aparo_perfeito")}
	if info.get("quebra_guarda", false):
		defendendo = false
		return {"dano": float(info["dano"]) * 0.6, "resultado": "guarda_quebrada"}
	# com escudo: segura mais e cansa menos
	var escudo := Armas.tem_escudo(pessoa)
	var custo := float(info["dano"]) * (1.0 if escudo else 1.6)
	if pessoa.atributos.estamina < custo:
		defendendo = false
		pessoa.gastar_estamina(pessoa.atributos.estamina)
		return {"dano": float(info["dano"]) * 0.6, "resultado": "guarda_quebrada"}
	pessoa.gastar_estamina(custo)
	return {"dano": float(info["dano"]) * (0.1 if escudo else REDUCAO_DEFESA), "resultado": "defendido"}


# ---------------------------------------------------------------- armas (ITENS 03)

## Onde a pessoa mira (jogador: a câmera; NPC: o alvo).
func ponto_mira() -> Vector3:
	if pessoa.mira_ponto != Vector3.INF:
		return pessoa.mira_ponto
	return pessoa.global_position + pessoa.frente() * 20.0 + Vector3(0, 1.3, 0)


## Dá o golpe num alvo: acertos (duas armas), sangrar, atordoar, puxar,
## desgaste da arma. Devolve o resultado do último acerto.
func _aplicar(alvo: Node3D) -> Dictionary:
	var resultado := {}
	var n := maxi(1, int(golpe.get("acertos", 1)))
	for k in n:
		if not is_instance_valid(alvo):
			break
		var info := calcular(alvo)
		if n > 1 and k > 0:
			info["ponto"] = (info["ponto"] as Vector3) + Vector3(randf_range(-0.2, 0.2), randf_range(-0.2, 0.2), 0)
		resultado = alvo.call("receber_golpe", info)
		acertou.emit(alvo, resultado)
		if bool(info.get("critico", false)):
			Barramento.emitir("critico", {"origem": str(pessoa.ficha.get("id", "")), "alvo": Pessoa._id_de(alvo), "posicao": info["ponto"]})
	var res := str(resultado.get("resultado", ""))
	if alvo is Pessoa and res in ["acerto", "guarda_quebrada"] and (alvo as Pessoa).viva():
		var pa := alvo as Pessoa
		if randf() < float(golpe.get("sangrar", 0.0)) and pa.estados:
			pa.estados.por("sangramento", pessoa)
		if float(golpe.get("atordoar", 0.0)) > 0.0:
			pa.atordoar(float(golpe["atordoar"]), "golpe")
		# encanto da arma (fogo, gelo, trovão)
		var enc := Armas.encanto(pessoa)
		if not enc.is_empty() and pa.estados and randf() < float(enc.get("chance", 0.2)):
			pa.estados.por(str(enc.get("estado", "")), pessoa)
		# arma untada (veneno de lâmina): os próximos golpes põem o estado
		var un: Dictionary = pessoa.ficha.get("arma_untada", {})
		if not un.is_empty() and pa.estados:
			if randf() < float(un.get("chance", 1.0)):
				pa.estados.por(str(un.get("estado", "veneno")), pessoa)
			un["golpes"] = int(un.get("golpes", 1)) - 1
			if int(un["golpes"]) <= 0:
				pessoa.ficha.erase("arma_untada")
	if not Inventario.arma(pessoa).is_empty() and str(golpe.get("tipo", "")) in ["soco", "forte"]:
		Equipamento.gastar_arma(pessoa, 1.0 if not bool(golpe.get("forte", false)) else 2.0)
	return resultado


## Golpe que pega vários: varredura (todos no arco), área (em volta do ponto
## da pancada) ou perfuração (os primeiros n na linha).
func _acertar_varios(alcance: float) -> void:
	var frente := pessoa.frente()
	var angulo := deg_to_rad(float(golpe.get("angulo", 70)))
	var area := float(golpe.get("area", 0.0))
	var centro := pessoa.global_position + frente * alcance * 0.6
	var lista: Array = []
	for n: Node in pessoa.get_tree().get_nodes_in_group("alvos"):
		if n == pessoa or n == pessoa.montaria or not n is Node3D or not n.has_method("receber_golpe"):
			continue
		if n is Pessoa and ((n as Pessoa).estado == "morto" or (n as Pessoa).ficha.get("aliado_de", "") == str(pessoa.ficha.get("id", "x"))):
			continue
		var a := n as Node3D
		var raio := float(a.get("raio_alvo")) if a.get("raio_alvo") != null else 0.35
		if area > 0.0:
			var dc := a.global_position - centro
			if Vector2(dc.x, dc.z).length() - raio <= area and absf(dc.y) < 2.0:
				lista.append([Vector2(dc.x, dc.z).length(), a])
			continue
		var d := a.global_position - pessoa.global_position
		var dy := d.y
		d.y = 0
		if d.length() - raio > alcance or absf(dy) > 1.6:
			continue
		if d.length() > 0.05 and frente.angle_to(d) > (angulo if angulo < PI else PI + 0.1):
			continue
		lista.append([d.length(), a])
	lista.sort_custom(func(x: Array, y: Array) -> bool: return float(x[0]) < float(y[0]))
	var maximo := int(golpe.get("perfura", 0)) if int(golpe.get("perfura", 0)) > 1 and area <= 0.0 and not bool(golpe.get("multiplo", false)) else 999
	if area > 0.0:
		VFX.anel(centro + Vector3(0, 0.1, 0), Vector3.UP, Color(0.9, 0.8, 0.6), area, 0.35)
		VFX.poeira(centro, 1.5)
		if pessoa.mundo and float(golpe.get("estrutural", 0.0)) > 0.0:
			Destruicao.dano_area(pessoa.mundo, centro, area, 60.0 * float(golpe["estrutural"]), "impacto", pessoa)
		for q: Node in pessoa.get_tree().get_nodes_in_group("pessoas"):
			if q is Pessoa and (q as Pessoa).eh_jogador and (q as Pessoa).global_position.distance_to(centro) < 15.0:
				Barramento.emitir("tremor", {"posicao": centro, "forca": 0.5})
	var feitos := 0
	for par: Array in lista:
		if feitos >= maximo:
			break
		_aplicar(par[1])
		feitos += 1
		_acertou_neste = true
	if feitos == 0 and area > 0.0:
		_acertou_neste = true


## O poder incorporado na arma sai no golpe forte ("poder_carregado": id da
## magia). Sem gastar energia; a recarga é a da arma.
func _soltar_poder() -> void:
	var a := Inventario.arma(pessoa)
	var mid := str(a.get("poder_carregado", ""))
	if mid == "" or not Registro.existe("magias", mid):
		return
	var rec: Dictionary = pessoa.ficha.get("recarga_poder_arma", {})
	var agora := Time.get_ticks_msec() / 1000.0
	if float(rec.get(mid, 0.0)) > agora:
		return
	rec[mid] = agora + float(a.get("recarga_poder", 4.0))
	pessoa.ficha["recarga_poder_arma"] = rec
	InstanciaMagia.lancar(pessoa, Registro.obter("magias", mid), ponto_mira())


## Trilha da arma no golpe (cor do material; a intensidade não depende do dano).
func _trilha() -> void:
	var c := pessoa.corpo as Corpo
	if c == null or not c.has_meta("arma_no") or pessoa.detalhe > 0:
		return
	var no: Variant = c.get_meta("arma_no")
	if not (no is Node3D) or not is_instance_valid(no):
		return
	var ponta: Node3D = (no as Node3D).get_node_or_null("Ponta")
	if ponta == null:
		ponta = Node3D.new()
		ponta.name = "Ponta"
		ponta.position = Vector3(0, 0.75, 0)
		(no as Node3D).add_child(ponta)
	var a := Inventario.arma(pessoa)
	var cor := Color.html(str(a.get("cor_trilha", a.get("cor", "dddddd")))).lightened(0.4)
	cor.a = 0.6
	RastroMagia.criar(ponta, cor, 0.08, maxf(0.2, float(golpe.get("duracao", 0.5)) * 0.6))


## Postura: golpe enche, defendendo enche mais; cheia, cambaleia.
func receber_postura(v: float) -> void:
	if v <= 0.0:
		return
	postura += v * (1.5 if defendendo else 1.0)
	_t_postura = 0.0
	var mx := 60.0 + pessoa.atributos.valor("resistencia") * 2.0
	if postura >= mx:
		postura = 0.0
		defendendo = false
		cancelar()
		pessoa.atordoar(1.1, "postura")
		Barramento.emitir("postura_quebrada", {"alvo": str(pessoa.ficha.get("id", "")), "posicao": pessoa.global_position})


# ---------------------------------------------------------------- à distância

## Começa a puxar a corda (arco), mirar a besta ou preparar o arremesso.
func comecar_mira() -> bool:
	var fam := Armas.familia(pessoa)
	if bool(fam.get("arremesso", false)):
		pedir("soco")
		return true
	if recarga_besta > 0.0 or not pessoa.estado in ["normal", "montado"]:
		return false
	if not Armas.tem_municao(pessoa):
		Barramento.emitir("sem_municao", {"alvo": str(pessoa.ficha.get("id", "")), "municao": Armas.municao(pessoa)})
		return false
	mirando_arco = true
	tensao = 0.0
	pessoa.entrar_acao()
	pessoa.corpo.tocar("arco_mirar", 0.12, 1.0, true)
	return true


## Solta a flecha/virote na mira. A tensão (arco) dá velocidade e dano.
func atirar(mira: Vector3) -> ProjetilFisico:
	if not mirando_arco:
		return null
	mirando_arco = false
	pessoa.sair_acao()
	var fam := Armas.familia(pessoa)
	var a := Inventario.arma(pessoa)
	var mun := Armas.municao(pessoa)
	if mun != "" and not Inventario.tirar(pessoa.ficha, mun, 1):
		return null
	var at: Dictionary = a.get("ataque", {})
	var vel: Array = fam.get("velocidade", [30, 60])
	var ten := tensao if float(fam.get("tensao", 1.0)) > 0.0 else 1.0
	var v := lerpf(float(vel[0]), float(vel[1]), ten)
	var de := pessoa.global_position + Vector3(0, 1.45 * pessoa.escala(), 0) + pessoa.frente() * 0.4
	var dir := (mira - de).normalized()
	var dano := float(at.get("dano", 8)) * (0.35 + 0.65 * ten) * (0.6 + pessoa.atributos.valor("precisao") / 25.0) * Armas.qualidade(pessoa)
	var crit := randf() < float(a.get("critico", 0.05)) + pessoa.atributos.valor("percepcao") / 400.0
	if crit:
		dano *= float(a.get("critico_mult", 1.8))
	var perf := int(a.get("perfura_alvos", 2 if bool(at.get("perfura", false)) else 1))
	var pj := ProjetilFisico.criar(pessoa, de, dir * v, {"dano": dano, "tipo_dano": str(at.get("tipo", "perfura")), "perfura": perf,
		"critico": crit, "municao": mun, "retorna": bool(a.get("retorna", false)), "postura": 6.0 + 10.0 * ten,
		"forma": "flecha" if mun != "virote" else "virote", "gravidade": float(a.get("gravidade", 1.0))})
	Sons.tocar_3d("esquiva", de, -2.0, 1.4 + ten * 0.3)
	Evolucao.treinar(pessoa, "precisao", 0.3)
	if float(fam.get("recarregar", 0.0)) > 0.0:
		recarga_besta = float(fam["recarregar"])
		pessoa.corpo.tocar("arco_recarregar", 0.1, 1.0, true)
	else:
		pessoa.corpo.tocar("parado", 0.15)
	Equipamento.gastar_arma(pessoa, 0.5)
	return pj


## A arma sai voando (adaga, machadinha, faca). Cai no chão onde parar.
func arremessar(mira: Vector3) -> ProjetilFisico:
	var a := Inventario.arma(pessoa)
	if a.is_empty():
		return null
	var id := str(a["id"])
	# tem mais na bolsa? vai uma de lá; senão, a da mão
	if Inventario.quantos(pessoa.ficha, id) > 0:
		Inventario.tirar(pessoa.ficha, id, 1)
	else:
		(pessoa.ficha["equip"] as Dictionary).erase("arma")
		Inventario.aplicar(pessoa)
	var fam := Armas.familia_do_item(a)
	var vel: Array = (Registro.obter("familias_arma", "arremesso").get("velocidade", [18, 26]) as Array)
	var de := pessoa.global_position + Vector3(0, 1.6 * pessoa.escala(), 0) + pessoa.frente() * 0.4
	var dir := (mira - de).normalized()
	var at: Dictionary = a.get("ataque", {})
	var dano := float(at.get("dano", 8)) * 1.3 * (0.55 + pessoa.atributos.valor("forca") / 22.0)
	return ProjetilFisico.criar(pessoa, de, dir * float(vel[1]), {"dano": dano, "tipo_dano": str(at.get("tipo", "corte")), "perfura": 1,
		"item": id, "girar": true, "forma": fam, "gravidade": 1.0, "postura": 12.0})
