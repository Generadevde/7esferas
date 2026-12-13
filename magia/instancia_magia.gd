class_name InstanciaMagia
extends Node3D
## O executor de magia: uma magia lançada, rodando as suas peças em ordem.
## É o mesmo para o jogador e para os NPCs (seção 10 e regra do criador).
##
## Cada peça recebe um contexto (de onde sai, para onde vai, o núcleo
## visível, quem foi atingido) e devolve outro para a próxima. "depois" começa
## quando as peças anteriores terminam, "junto" começa ao mesmo tempo que a
## anterior, "ao_acertar" só se a anterior acertou alguém. Peças com vários
## projéteis continuam a corrente em cada impacto (ramos).

signal terminou(inst: InstanciaMagia)

## Todas as magias ativas (para choques entre magias e barreiras).
static var ativas_no_mundo: Array = []
## Projéteis, feixes e barreiras ativos: dicionários com "inst", "pos", "raio", "forca"…
static var projeteis: Array = []
static var feixes: Array = []
static var barreiras: Array = []

var dono: Node3D
var def: Dictionary
var mira := Vector3.ZERO
var mira_inicial := Vector3.ZERO     # onde a magia foi mirada (condição de lugar)
var alvo_mira: Node3D
var carga := 1.0
var segurando := false
var mundo: Mundo
var forca_funcional := 10.0
## Maestria de quem lançou nesta magia (multiplica dano, cura e força das peças).
var maestria := 1.0
## Fase da carga (Condensar com fases): 0 = sem fases; 1, 2, 3… cada uma maior e mais forte.
var fase := 0
var _ganhou_acerto := false
var fluxo := 10.0
var dominio := 6.0
var vida_infinita := false
## Números para o balanceamento (editor e arena).
var dano_total := 0.0
var cura_total := 0.0
var atingidos := {}
var duracao_total := 0.0
## Linha do tempo (editor): índice da peça -> [começou, terminou] em segundos.
var linha_tempo := {}
var _ativas: Array = []
var _grupos: Array = []
var _acabou := false
var _tinha_dono := false
var _rng := RandomNumberGenerator.new()
## Limite de peças por magia (ramos e repetições não podem crescer sem fim).
const LIMITE_PECAS := 300
var _pecas_iniciadas := 0


static func lancar(quem: Node3D, definicao: Dictionary, ponto: Vector3, alvo: Node3D = null) -> InstanciaMagia:
	var inst := InstanciaMagia.new()
	inst.dono = quem
	inst._tinha_dono = quem != null
	inst.def = Magias.normalizar(definicao)
	inst.mira = ponto
	inst.mira_inicial = ponto
	inst.alvo_mira = alvo
	inst.name = "Magia_" + str(inst.def.get("id", ""))
	if quem is Pessoa:
		var p := quem as Pessoa
		inst.mundo = p.mundo
		inst.forca_funcional = p.atributos.valor("forca_funcional")
		inst.maestria = Maestria.mult_forca(p.ficha, str(inst.def.get("id", "")))
		inst.fluxo = p.atributos.valor("fluxo")
		inst.dominio = p.atributos.valor("dominio")
	var raiz := VisualMagia.raiz()
	raiz.add_child(inst)
	inst.global_position = quem.global_position
	return inst


func _ready() -> void:
	_rng.randomize()
	ativas_no_mundo.append(self)
	var origem := dono.global_position + Vector3(0, 1.2, 0)
	var ctx := {"pos": origem, "dir": direcao_para(origem, mira), "nucleo": null, "alvo": alvo_mira, "acertou": false}
	Barramento.emitir("magia_lancada", {"origem": _id(dono), "magia": def.get("id", ""), "esfera": def.get("esfera", ""),
		"escala": def.get("escala", ""), "posicao": dono.global_position})
	if (def["pecas"] as Array).is_empty():
		_fim()
		return
	_comecar_grupo(0, ctx)


func _exit_tree() -> void:
	ativas_no_mundo.erase(self)
	_limpar_registros()


func _limpar_registros() -> void:
	for lista: Array in [projeteis, feixes, barreiras]:
		for i in range(lista.size() - 1, -1, -1):
			if lista[i].get("inst") == self:
				lista.remove_at(i)


static func _id(n: Node) -> String:
	if n == null or not is_instance_valid(n):
		return ""
	var f: Variant = n.get("ficha")
	return str((f as Dictionary).get("id", "")) if f is Dictionary else ""


# ---------------------------------------------------------------- corrente de peças

func quando(i: int) -> String:
	var pecas: Array = def["pecas"]
	if i < 0 or i >= pecas.size():
		return ""
	return str(pecas[i].get("quando", "depois"))


## Começa a peça `i` e as seguintes marcadas "junto", como um grupo.
func _comecar_grupo(i: int, ctx: Dictionary) -> void:
	var pecas: Array = def["pecas"]
	if i >= pecas.size() or _acabou:
		return
	var grupo := {"inicio": i, "fim": i, "restantes": 0, "acertou": false, "ctx": ctx, "ramificou": false}
	var j := i
	while j < pecas.size():
		if j > i and quando(j) != "junto":
			break
		grupo["fim"] = j
		j += 1
	_grupos.append(grupo)
	for k in range(i, int(grupo["fim"]) + 1):
		grupo["restantes"] = int(grupo["restantes"]) + 1
		_pecas_iniciadas += 1
		var ok := _pecas_iniciadas <= LIMITE_PECAS and condicao_ok(pecas[k], ctx)
		var peca := PecaMagia.criar(str(pecas[k]["tipo"])) if ok else PecaMagia.new()
		peca.inst = self
		peca.p = pecas[k]
		peca.indice = k
		peca.grupo = grupo
		peca.ctx = ctx.duplicate()
		_ativas.append(peca)
		if not linha_tempo.has(k):
			linha_tempo[k] = [duracao_total, -1.0]
		# som ao começar (escolhido no editor, por peça)
		var sp := str(pecas[k].get("som", ""))
		if ok and sp != "":
			som(sp, dono.global_position if dono and is_instance_valid(dono) else global_position, float(pecas[k].get("som_volume", 0.0)))
		peca.comecar()


## Uma peça com vários projéteis (ou que acerta em vários lugares) continua a
## corrente a partir de cada acerto.
func ramificar(peca: PecaMagia, ctx: Dictionary, acertou: bool) -> void:
	var g: Dictionary = peca.grupo
	g["ramificou"] = true
	var prox := int(g["fim"]) + 1
	if prox >= (def["pecas"] as Array).size():
		return
	if quando(prox) == "ao_acertar" and not acertou:
		return
	_comecar_grupo(prox, ctx)


func _process(delta: float) -> void:
	if _acabou:
		return
	# quem lançou saiu do mundo (virou registro longe, ou foi apagado): acaba
	if _tinha_dono and not is_instance_valid(dono):
		_tinha_dono = false
		dono = null
		cancelar()
		return
	var dt := delta * Relogio.fator(get_instance_id())
	duracao_total += dt
	for peca: PecaMagia in _ativas.duplicate():
		if not peca.terminou:
			peca.processar(dt)
		if peca.terminou:
			_ativas.erase(peca)
			_peca_terminou(peca)
	if _ativas.is_empty():
		_fim()


func _peca_terminou(peca: PecaMagia) -> void:
	if linha_tempo.has(peca.indice):
		linha_tempo[peca.indice][1] = maxf(float(linha_tempo[peca.indice][1]), duracao_total)
	var g: Dictionary = peca.grupo
	g["restantes"] = int(g["restantes"]) - 1
	if peca.acertou:
		g["acertou"] = true
	if peca.indice == int(g["inicio"]) or not peca.ctx_saida.is_empty():
		if not peca.ctx_saida.is_empty():
			g["ctx"] = peca.ctx_saida
	if int(g["restantes"]) > 0 or bool(g["ramificou"]):
		return
	var prox := int(g["fim"]) + 1
	if prox >= (def["pecas"] as Array).size():
		var c: Dictionary = g["ctx"]
		if c.get("nucleo") and is_instance_valid(c["nucleo"]):
			(c["nucleo"] as NucleoMagia).desfazer()
		return
	if quando(prox) == "ao_acertar" and not bool(g["acertou"]):
		var c2: Dictionary = g["ctx"]
		if c2.get("nucleo") and is_instance_valid(c2["nucleo"]):
			(c2["nucleo"] as NucleoMagia).desfazer()
		return
	var ctx: Dictionary = (g["ctx"] as Dictionary).duplicate()
	ctx["acertou"] = bool(g["acertou"])
	_comecar_grupo(prox, ctx)


func cancelar() -> void:
	for peca: PecaMagia in _ativas:
		peca.cancelar()
	_ativas.clear()
	_fim()


func _fim() -> void:
	if _acabou:
		return
	_acabou = true
	_limpar_registros()
	if dono is Pessoa and is_instance_valid(dono):
		(dono as Pessoa).sair_acao()
	Barramento.emitir("magia_fim", {"origem": _id(dono), "magia": def.get("id", ""), "dano": dano_total, "alvos": atingidos.size()})
	terminou.emit(self)
	# deixa os efeitos soltos terminarem antes de sumir
	var t := get_tree().create_timer(4.0, false)
	t.timeout.connect(queue_free)


func acabou() -> bool:
	return _acabou


## Ainda está presa a quem lançou (carregando, feixe saindo, investida)?
## Se a pessoa leva um golpe forte agora, a magia se perde.
func presa_ao_dono() -> bool:
	for pc: PecaMagia in _ativas:
		if (pc is PecaCondensar and (pc as PecaCondensar).no_corpo()) or pc is PecaFeixe or pc is PecaAvancar:
			return true
	return false


# ---------------------------------------------------------------- ajuda para as peças

## As condições da peça (E/OU/NÃO). Sem condição, sempre vale.
func condicao_ok(p: Dictionary, ctx: Dictionary) -> bool:
	var c1 := str(p.get("condicao", ""))
	if c1 == "":
		return true
	var r := _condicao(c1, float(p.get("condicao_valor", 0.0)), str(p.get("condicao_estado", "")), ctx)
	var c2 := str(p.get("condicao2", ""))
	if c2 != "":
		var r2 := _condicao(c2, float(p.get("condicao2_valor", 0.0)), str(p.get("condicao_estado", "")), ctx)
		r = (r and r2) if str(p.get("combinar", "e")) == "e" else (r or r2)
	return not r if bool(p.get("negar", false)) else r


func _condicao(tipo: String, valor: float, estado: String, ctx: Dictionary) -> bool:
	var pe := dono as Pessoa
	var alvo: Node3D = ctx.get("alvo") if ctx.get("alvo") != null and is_instance_valid(ctx.get("alvo")) else alvo_mira
	match tipo:
		"vida_baixa":
			return pe != null and pe.atributos.vida / maxf(1.0, pe.atributos.valor("vida_max")) * 100.0 < valor
		"energia_baixa":
			return pe != null and pe.atributos.energia / maxf(1.0, pe.atributos.valor("energia_max")) * 100.0 < valor
		"noite":
			return Relogio.claridade() < 0.3
		"dia":
			return Relogio.claridade() >= 0.3
		"em_combate":
			return pe != null and pe.em_combate > 0.0
		"chance":
			return _rng.randf() * 100.0 < valor
		"alvo_com_estado":
			return alvo is Pessoa and (alvo as Pessoa).estados.tem(estado)
		"alvo_perto":
			return alvo != null and is_instance_valid(alvo) and alvo.global_position.distance_to(dono.global_position) <= valor
		"alvo_longe":
			return alvo != null and is_instance_valid(alvo) and alvo.global_position.distance_to(dono.global_position) > valor
		"alvo_vida_baixa":
			# limiar de vida do alvo (golpe final)
			return alvo is Pessoa and (alvo as Pessoa).atributos.vida / maxf(1.0, (alvo as Pessoa).atributos.valor("vida_max")) * 100.0 < valor
		"alvo_no_lugar":
			# condição de lugar: o alvo ainda está a até X m de onde a magia começou
			return alvo != null and is_instance_valid(alvo) and alvo.global_position.distance_to(mira_inicial) <= valor
		"lugar_agua":
			return mundo != null and mundo.nivel_agua(mira.x, mira.z) - mundo.altura(mira.x, mira.z) > 0.2
		"lugar_alto":
			return mundo != null and mundo.altura(mira.x, mira.z) >= valor
	return true


func cor(p: Dictionary) -> Color:
	return Magias.cor(def, p, "cor")


func cor2(p: Dictionary) -> Color:
	return Magias.cor(def, p, "cor2")


func direcao_para(de: Vector3, para: Vector3) -> Vector3:
	var d := para - de
	if d.length() < 0.01:
		return (-dono.global_transform.basis.z) if dono else Vector3.FORWARD
	return d.normalized()


func pos_osso(osso: String) -> Vector3:
	if dono is Pessoa and (dono as Pessoa).corpo:
		return (dono as Pessoa).corpo.posicao_osso(osso)
	return dono.global_position + Vector3(0, 1.3, 0)


## De onde a peça sai e para onde aponta.
func origem(p: Dictionary, ctx: Dictionary) -> Dictionary:
	var o := str(p.get("origem", "anterior"))
	var pos: Vector3 = ctx.get("pos", dono.global_position + Vector3(0, 1.2, 0))
	match o:
		"mao":
			var frente := -dono.global_transform.basis.z
			pos = pos_osso("hand_r") + frente * 0.25
		"olhos":
			var frente2 := -dono.global_transform.basis.z
			pos = pos_osso("Head") + Vector3(0, 0.07, 0) + frente2 * 0.18
		"peito":
			pos = pos_osso("spine_03") + (-dono.global_transform.basis.z) * 0.3
		"chao":
			pos = no_chao(dono.global_position)
		"si":
			pos = dono.global_position + Vector3(0, 1.0, 0)
		"mira":
			pos = mira
		"ceu":
			pos = mira + Vector3(0, 24, 0)
	var alvo_dir := mira
	if alvo_mira and is_instance_valid(alvo_mira):
		alvo_dir = alvo_mira.global_position + Vector3(0, 1.1, 0)
	var dir := direcao_para(pos, alvo_dir)
	if o == "chao":
		dir = Vector3(dir.x, 0, dir.z).normalized() if Vector3(dir.x, 0, dir.z).length() > 0.01 else -dono.global_transform.basis.z
	# ângulo por peça: gira para o lado e para cima (leque de feixes, prisma)
	var ang := float(p.get("angulo", 0.0))
	if absf(ang) > 0.01:
		dir = dir.rotated(Vector3.UP, deg_to_rad(ang))
	var ang_v := float(p.get("angulo_v", 0.0))
	if absf(ang_v) > 0.01:
		var eixo := dir.cross(Vector3.UP)
		if eixo.length() > 0.01:
			dir = dir.rotated(eixo.normalized(), deg_to_rad(ang_v))
	return {"pos": pos, "dir": dir}


func no_chao(p: Vector3) -> Vector3:
	if mundo:
		return Vector3(p.x, mundo.altura(p.x, p.z), p.z)
	return Vector3(p.x, 0.0, p.z)


## Sem mundo (prévia do editor, testes) o chão é plano na altura 0.
func altura_chao(p: Vector3) -> float:
	return mundo.altura(p.x, p.z) if mundo else 0.0


## O raio que a pessoa consegue: o que a magia pede, limitado pelo domínio na
## escala da magia (o domínio é a área; o alcance de projéteis e feixes não).
func raio_efetivo(pedido: float) -> float:
	var fator := float(Magias.FATOR_ESCALA.get(str(def.get("escala", "area")), 2.5))
	return minf(pedido, maxf(1.0, dominio * fator))


## Quanto as fases da carga aumentam o tamanho (feixe mais largo, projétil e explosão maiores).
func escala_fase() -> float:
	return 1.0 + 0.25 * maxf(0.0, float(fase - 1))


## Quanto o fluxo e a carga multiplicam o dano.
func mult_dano() -> float:
	return pow(maxf(fluxo, 0.5) / 10.0, 0.7) * carga * maestria


func forca(p: Dictionary) -> float:
	return forca_funcional * float(p.get("potencia", 1.0)) * carga * maestria


## Quem pode ser atingido (dono fora, a não ser que a peça peça).
func alvos_em_raio(centro: Vector3, raio: float, quem := "inimigos", incluir_dono := false) -> Array:
	var r: Array = []
	for n: Node in get_tree().get_nodes_in_group("alvos"):
		var a := n as Node3D
		if a == null or not is_instance_valid(a):
			continue
		if a == dono and not incluir_dono and quem != "aliados":
			continue
		if a is Pessoa and dono is Pessoa and a != dono and Relacoes.lider(a as Pessoa) == dono and quem == "inimigos":
			continue
		if a is Pessoa and not (a as Pessoa).viva():
			continue
		if quem == "aliados" and a != dono:
			continue
		var c := a.global_position + Vector3(0, 0.9, 0)
		var ra := float(a.get("raio_alvo")) if a.get("raio_alvo") != null else 0.3
		if c.distance_squared_to(centro) <= (raio + ra) * (raio + ra):
			r.append(a)
	return r


## Atinge alguém (soco de magia): dano, empurrão, estado. Devolve true se acertou.
func acertar(a: Node3D, dano: float, dir: Vector3, empurrao: float, p: Dictionary, ponto: Vector3, levantar := 0.0, leve := false) -> bool:
	if a == null or not is_instance_valid(a) or not a.has_method("receber_golpe"):
		return false
	var d := dano * mult_dano()
	# peça sem dano: empurra e põe o estado; só é agressão se o estado é ruim
	if d <= 0.0:
		var est0 := str(p.get("estado", ""))
		if a is Pessoa and (a as Pessoa).viva():
			var pa0 := a as Pessoa
			if absf(empurrao) > 0.0:
				pa0.impulso(dir.normalized() * empurrao * 0.5)
			if est0 != "" and pa0.estados:
				pa0.estados.por(est0, dono)
				if not est0 in ["fortalecer", "regenerar", "pressa"] and dono is Pessoa and Sociedade.atual and is_instance_valid(dono):
					Sociedade.atual.golpe(dono as Pessoa, pa0)
				return true
		return false
	var info := {"de": dono if is_instance_valid(dono) else null, "dano": d, "dir": dir, "empurrao": empurrao, "tipo": "magia", "efeito": "nenhum",
		"forte": d > 18.0, "magia": true, "ponto": ponto, "leve": leve, "tipo_dano": Equipamento.tipo_da_magia(p, str(def.get("esfera", "")))}
	var r: Dictionary = a.call("receber_golpe", info)
	if a is Pessoa and (a as Pessoa).marcas:
		var absorve := (a as Pessoa).marcas.especial("absorver_energia")
		if not absorve.is_empty():
			var pa0 := a as Pessoa
			pa0.atributos.energia = minf(pa0.atributos.valor("energia_max"), pa0.atributos.energia + float(r.get("dano", d)) * 0.4)
	var res := str(r.get("resultado", ""))
	if res in ["esquivou", "nada"]:
		return false
	dano_total += float(r.get("dano", d))
	atingidos[a.get_instance_id()] = true
	if a is Pessoa and res != "absorvido":
		var pa := a as Pessoa
		if levantar > 0.0 and pa.viva():
			pa.impulso(Vector3(0, levantar, 0))
		var est := str(p.get("estado", ""))
		if est != "" and pa.estados:
			pa.estados.por(est, dono)
	Barramento.emitir("magia_acertou", {"origem": _id(dono), "alvo": _id(a), "magia": def.get("id", ""), "dano": float(r.get("dano", d)), "posicao": ponto})
	# maestria: o primeiro acerto de cada lançamento conta mais
	if not _ganhou_acerto and dono is Pessoa and is_instance_valid(dono) and a != dono:
		_ganhou_acerto = true
		Maestria.ganhar(dono as Pessoa, str(def.get("id", "")), float(Maestria.regras()["xp_acerto"]))
	return true


## Quem o segmento de a até b atravessa (projéteis rápidos não passam por dentro
## sem acertar). Devolve [[distância desde a, alvo, ponto], …] em ordem.
func alvos_no_segmento(a: Vector3, b: Vector3, raio: float, incluir_dono := false) -> Array:
	var r: Array = []
	for n: Node in get_tree().get_nodes_in_group("alvos"):
		var al := n as Node3D
		if al == null or (al == dono and not incluir_dono) or (al is Pessoa and not (al as Pessoa).viva()):
			continue
		var ra := float(al.get("raio_alvo")) if al.get("raio_alvo") != null else 0.3
		var esc := (al as Pessoa).escala() if al is Pessoa else 1.0
		# o corpo como um segmento do pé à cabeça
		var pe := al.global_position + Vector3(0, 0.3 * esc, 0)
		var topo := al.global_position + Vector3(0, 1.6 * esc, 0)
		var pts := Geometry3D.get_closest_points_between_segments(a, b, pe, topo)
		var d := (pts[0] as Vector3).distance_to(pts[1])
		if d <= raio + ra:
			r.append([a.distance_to(pts[0]), al, pts[0]])
	r.sort_custom(func(x: Array, y: Array) -> bool: return float(x[0]) < float(y[0]))
	return r


func curar(a: Node3D, valor: float) -> void:
	if a is Pessoa and (a as Pessoa).viva():
		var pa := a as Pessoa
		var antes := pa.atributos.vida
		pa.atributos.vida = minf(pa.atributos.valor("vida_max"), pa.atributos.vida + valor * mult_dano())
		cura_total += pa.atributos.vida - antes
		if pa.atributos.vida > antes:
			Barramento.emitir("cura", {"alvo": str(pa.ficha.get("id", "")), "origem": str(dono.ficha.get("id", "")) if dono is Pessoa else "", "valor": pa.atributos.vida - antes, "magia": str(def.get("id", ""))})


func tremer(pos: Vector3, forca_t: float, alcance := 30.0) -> void:
	if forca_t <= 0.0:
		return
	for c: Node in get_tree().get_nodes_in_group("camera_jogador"):
		var cam := c as CameraOmbro
		var d := cam.global_position.distance_to(pos)
		if d < alcance:
			cam.tremer(forca_t * (1.0 - d / alcance))


func som(nome: String, pos: Vector3, vol := 0.0, tom := 1.0) -> void:
	Sons.tocar_3d(nome, pos, vol, tom)


## Abre uma cratera na superfície (seção 23: magia pode; cavar à mão não).
func cratera(centro: Vector3, raio: float, fundo: float) -> void:
	if mundo == null or fundo <= 0.0 or raio < 0.6:
		return
	raio = minf(raio, 60.0)
	var d := mundo.dados
	var x0 := int(floor(centro.x - raio))
	var x1 := int(ceil(centro.x + raio))
	var z0 := int(floor(centro.z - raio))
	var z1 := int(ceil(centro.z + raio))
	var mexidos := {}
	for vz in range(z0, z1 + 1):
		for vx in range(x0, x1 + 1):
			var dist := Vector2(vx - centro.x, vz - centro.z).length() / raio
			if dist > 1.25 or not d.dentro(vx, vz):
				continue
			var dh := 0.0
			if dist <= 1.0:
				dh = -fundo * (1.0 - dist * dist)
				d.somar_pintura(vx, vz, 0, clampf(1.3 - dist, 0.0, 1.0))
				if dist < 0.6:
					d.somar_pintura(vx, vz, 1, 0.8 * (1.0 - dist / 0.6))
			else:
				dh = fundo * 0.18 * (1.0 - (dist - 1.0) / 0.25)
			d.somar_altura(vx, vz, dh)
			mexidos[d.pedaco_de(vx, vz)] = true
	mundo.terreno.refazer(mexidos.keys())
	# plantas no buraco somem
	for c: Vector2i in mexidos:
		var lugares := mundo.natureza.posicoes(c)
		for id_planta: String in lugares:
			for it: Dictionary in lugares[id_planta]:
				var t: Transform3D = it["t"]
				if Vector2(t.origin.x - centro.x, t.origin.z - centro.z).length() < raio:
					mundo.natureza.remover(c, str(it["i"]))
	Barramento.emitir("cratera", {"origem": _id(dono), "posicao": centro, "raio": raio, "fundo": fundo})


## Magias de escala grande (vila para cima) avisam o mundo e tingem o céu.
func efeito_global(centro: Vector3, raio: float, cor_c: Color) -> void:
	var escala := str(def.get("escala", "area"))
	if Magias.ESCALAS.find(escala) < Magias.ESCALAS.find("vila"):
		return
	Barramento.emitir("magia_global", {"origem": _id(dono), "magia": def.get("id", ""), "escala": escala, "posicao": centro, "raio": raio})
	if mundo and mundo.ceu:
		mundo.ceu.tinta = cor_c
		var forte := clampf(float(Magias.ESCALAS.find(escala) - 3) / 6.0, 0.2, 1.0)
		var tw := mundo.ceu.create_tween()
		tw.tween_property(mundo.ceu, "forca_tinta", forte, 0.4)
		tw.tween_interval(1.5)
		tw.tween_property(mundo.ceu, "forca_tinta", 0.0, 3.0)
