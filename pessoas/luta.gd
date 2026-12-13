class_name Luta
extends Node
## Luta corpo a corpo de uma Pessoa (jogador e NPC iguais).
## Golpes vêm do Registro (tipo "golpes"): animação, janela de acerto, combo,
## dano, alcance, empurrão, estamina e risco. Também cuida de defender e aparar.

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


func _init(p: Pessoa) -> void:
	pessoa = p
	name = "Luta"


## Pede um golpe: "soco", "chute" ou "empurrao".
func pedir(acao: String) -> void:
	_pedido = acao
	_t_pedido = 0.35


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
	if _t_pedido > 0.0:
		_t_pedido -= dt
		if _t_pedido <= 0.0:
			_pedido = ""
	if golpe.is_empty():
		if _pedido != "" and pessoa.estado in ["normal"] and pessoa.is_on_floor() and aberto <= 0.0:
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
	return {"soco": "soco", "chute": "chute", "empurrao": "empurrao"}.get(acao, acao)


func _primeiro(acao: String) -> String:
	var proprios: Dictionary = pessoa.ficha.get("golpes", {})
	if proprios.has(acao):
		return str(proprios[acao])
	match acao:
		"soco": return "soco_1"
		"chute": return "chute_1"
		"empurrao": return "empurrao"
	return acao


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
	defendendo = false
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
		if n == pessoa or not n is Node3D:
			continue
		if n is Pessoa and not (n as Pessoa).viva():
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
	var alcance := float(golpe.get("alcance", 1.3)) * pessoa.escala()
	var arma := Inventario.arma(pessoa)
	if not arma.is_empty() and str(golpe.get("tipo", "")) == "soco":
		alcance = maxf(alcance, float((arma.get("ataque", {}) as Dictionary).get("alcance", 1.3)) * pessoa.escala())
	var angulo := deg_to_rad(float(golpe.get("angulo", 70)))
	var frente := pessoa.frente()
	var melhor: Node3D = null
	var melhor_d := 999.0
	for n: Node in pessoa.get_tree().get_nodes_in_group("alvos"):
		if n == pessoa or not n is Node3D or not n.has_method("receber_golpe"):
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
	var info := calcular(melhor)
	var resultado: Dictionary = melhor.call("receber_golpe", info)
	acertou.emit(melhor, resultado)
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
		aberto = 0.9
		_terminar(false)
		pessoa.atordoar(0.9, "aparado")


## Monta o golpe (dano já com força, nível e variação).
func calcular(alvo: Node3D) -> Dictionary:
	var a := pessoa.atributos
	var base := float(golpe.get("dano", 6))
	# com arma na mão, o soco vira golpe da arma (o chute continua chute)
	var arma := Inventario.arma(pessoa)
	if not arma.is_empty() and str(golpe.get("tipo", "")) == "soco":
		var at: Dictionary = arma.get("ataque", {})
		base = float(at.get("dano", base))
	var forca := a.valor("forca")
	var dano := base * (0.55 + forca / 22.0) * randf_range(0.92, 1.08)
	var dir := alvo.global_position - pessoa.global_position
	dir.y = 0
	dir = dir.normalized() if dir.length() > 0.01 else pessoa.frente()
	return {
		"dano": dano, "de": pessoa, "dir": dir, "empurrao": float(golpe.get("empurrao", 1.0)) * (0.7 + forca / 33.0),
		"tipo": str(golpe.get("tipo", "soco")), "golpe": str(golpe.get("id", "")), "forte": bool(golpe.get("forte", false)),
		"quebra_guarda": bool(golpe.get("quebra_guarda", false)), "efeito": str(golpe.get("efeito", "faisca")),
		"ponto": pessoa.global_position + Vector3(0, 1.25 * pessoa.escala(), 0) + dir * 0.6,
	}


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
		return {"dano": 0.0, "resultado": "aparado"}
	if info.get("quebra_guarda", false):
		defendendo = false
		return {"dano": float(info["dano"]) * 0.6, "resultado": "guarda_quebrada"}
	var custo := float(info["dano"]) * 1.6
	if pessoa.atributos.estamina < custo:
		defendendo = false
		pessoa.gastar_estamina(pessoa.atributos.estamina)
		return {"dano": float(info["dano"]) * 0.6, "resultado": "guarda_quebrada"}
	pessoa.gastar_estamina(custo)
	return {"dano": float(info["dano"]) * REDUCAO_DEFESA, "resultado": "defendido"}
