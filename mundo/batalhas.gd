class_name Batalhas
extends Node
## Batalhas de verdade (pedido de 13/12): quando dois reinos estão em guerra
## e o jogador está nas terras de um deles, de vez em quando os exércitos se
## encontram perto dele (a uns 70 m) e lutam com corpo: soldados dos dois
## reinos, em número proporcional ao exército de cada um. Quem ficar sem
## ninguém de pé perde; o resultado pesa na guerra (exército, ânimo) e vai
## para a crônica. O jogador pode assistir, ajudar um lado ou fugir. Longe
## do jogador a guerra continua por conta (Sociedade._tensoes_e_guerras).

const PADRAO := {
	"chance_hora": 0.12,        # por hora de jogo, em terra de reino em guerra
	"distancia": 70.0,          # do jogador até o meio da batalha
	"soldados": [6, 14],        # quantos ao todo (pelo tamanho dos exércitos)
	"perda_perdedor": 0.04,     # parte do exército que o perdedor perde
	"perda_vencedor": 0.01,
	"fim_seg": 300.0,           # depois disto, quem tiver mais gente de pé vence
}

var soc: Sociedade
var ativas := {}                # id -> {a, b, centro, lados {reino: [ids]}, inicio}
var _seq := 0
var _t := 0.0


func _init(s: Sociedade = null) -> void:
	soc = s
	name = "Batalhas"


func _ready() -> void:
	Relogio.hora_mudou.connect(_hora)


func _exit_tree() -> void:
	if Relogio.hora_mudou.is_connected(_hora):
		Relogio.hora_mudou.disconnect(_hora)


static func regras() -> Dictionary:
	var r := PADRAO.duplicate(true)
	if Registro.existe("diplomacia", "padrao"):
		var v := Registro.obter("diplomacia", "padrao")
		for k: String in ["chance_hora", "distancia", "soldados", "perda_perdedor", "perda_vencedor", "fim_seg"]:
			if v.has("batalha_" + k):
				r[k] = v["batalha_" + k]
	return r


func _jogador() -> Pessoa:
	if soc == null or soc.mundo == null or soc.mundo.populacao == null:
		return null
	var a: Variant = soc.mundo.populacao.alvo
	if a is Pessoa:
		return a
	for n: Node in get_tree().get_nodes_in_group("pessoas"):
		if (n as Pessoa).eh_jogador:
			return n
	return null


func _hora(_h: int) -> void:
	if not ativas.is_empty():
		return
	var j := _jogador()
	if j == null or soc == null:
		return
	var aqui := soc.reino_em(j.global_position)
	if aqui == "":
		return
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	for g: Dictionary in soc.guerras:
		if str(g["a"]) == aqui or str(g["b"]) == aqui:
			if rng.randf() < float(regras()["chance_hora"]):
				comecar(str(g["a"]), str(g["b"]), _lugar(j, rng), rng)
			return


## Um lugar aberto a uns 70 m do jogador (sem água).
func _lugar(j: Pessoa, rng: RandomNumberGenerator) -> Vector3:
	var m := soc.mundo
	var dist := float(regras()["distancia"])
	for i in 12:
		var ang := rng.randf() * TAU
		var p := j.global_position + Vector3(cos(ang), 0, sin(ang)) * dist
		if m.nivel_agua(p.x, p.z) - m.altura(p.x, p.z) < 0.0:
			p.y = m.altura(p.x, p.z)
			return p
	return j.global_position + Vector3(dist, 0, 0)


## Os dois exércitos aparecem frente a frente e partem para a luta.
func comecar(a: String, b: String, centro: Vector3, rng: RandomNumberGenerator) -> String:
	if soc == null or soc.mundo == null or soc.mundo.populacao == null:
		return ""
	_seq += 1
	var bid := "bat%d_%d" % [Relogio.dia(), _seq]
	var rg := regras()
	var faixa: Array = rg["soldados"]
	var ea := maxf(1.0, float(soc.reinos.get(a, {}).get("exercito", 100.0)))
	var eb := maxf(1.0, float(soc.reinos.get(b, {}).get("exercito", 100.0)))
	var total := clampi(int(lerpf(float(faixa[0]), float(faixa[1]), clampf((ea + eb) / 4000.0, 0.0, 1.0))), int(faixa[0]), int(faixa[1]))
	var na := clampi(int(round(total * ea / (ea + eb))), 2, total - 2)
	var lados := {a: [], b: []}
	var ang := rng.randf() * TAU
	var dir := Vector3(cos(ang), 0, sin(ang))
	for lado: int in 2:
		var reino := a if lado == 0 else b
		var n := na if lado == 0 else total - na
		var base := centro + dir * (12.0 if lado == 0 else -12.0)
		var cult := Registro.obter("culturas", reino) if Registro.existe("culturas", reino) else {}
		for i in n:
			var uid := "%s_%s_%d" % [bid, reino, i]
			var f := GeradorPessoas.gerar(hash(uid), {"idade": rng.randf_range(20.0, 40.0), "profissao": "soldado", "esfera": str(cult.get("esfera_id", "")),
				"nivel": clampi(int(1 + float(soc.reinos.get(reino, {}).get("exercito", 100.0)) / 800.0), 1, 12)})
			f["id"] = uid
			f["reino"] = reino
			f["cultura"] = reino
			f["batalha"] = bid
			f["temporario"] = true
			f["grupo"] = "%s_%s" % [bid, reino]
			f["casa"] = {}
			var p := base + Vector3(rng.randf_range(-4, 4), 0, rng.randf_range(-4, 4))
			p.y = soc.mundo.altura(p.x, p.z) + 0.1
			f["posicao"] = [p.x, p.y, p.z]
			f["acampamento"] = [centro.x, centro.y, centro.z]
			soc.mundo.populacao.registros[uid] = f
			(lados[reino] as Array).append(uid)
	soc.mundo.populacao._t = 0.0
	ativas[bid] = {"a": a, "b": b, "centro": [centro.x, centro.y, centro.z], "lados": lados, "inicio": Time.get_ticks_msec() / 1000.0}
	var onde := soc.mundo.nome_lugar(centro)
	Cronica.registrar("batalha", "Os exércitos de %s e %s se encontraram perto de %s." % [soc.reinos[a].get("nome", a), soc.reinos[b].get("nome", b), onde if onde != "" else "você"],
		[], onde, "regiao", {"posicao": centro})
	Barramento.emitir("batalha_comecou", {"id": bid, "a": a, "b": b, "posicao": centro, "soldados": total})
	return bid


func _process(delta: float) -> void:
	if ativas.is_empty():
		return
	_t -= delta
	if _t > 0.0:
		return
	_t = 1.0
	for bid: String in ativas.keys():
		_conferir(bid)


## De pé: com corpo, vivo, não caído nem rendido, perto da batalha (quem
## ainda não nasceu por estar longe conta como de pé).
func _de_pe(id: String, centro: Vector3) -> bool:
	var pop := soc.mundo.populacao
	var f: Dictionary = pop.registros.get(id, {})
	if f.is_empty() or str(f.get("estado", "")) in ["morto", "caido"]:
		return false
	var p: Variant = pop.vivos.get(id)
	if p is Pessoa and is_instance_valid(p):
		var q := p as Pessoa
		return q.de_pe() and q.estado != "rendido" and q.global_position.distance_to(centro) < 90.0
	return true


func _conferir(bid: String) -> void:
	var bt: Dictionary = ativas[bid]
	var c: Array = bt["centro"]
	var centro := Vector3(float(c[0]), float(c[1]), float(c[2]))
	var contagem := {}
	for reino: String in bt["lados"]:
		contagem[reino] = (bt["lados"][reino] as Array).filter(func(id: Variant) -> bool: return _de_pe(str(id), centro)).size()
	var a := str(bt["a"])
	var b := str(bt["b"])
	var tempo := Time.get_ticks_msec() / 1000.0 - float(bt["inicio"])
	var acabou := int(contagem[a]) == 0 or int(contagem[b]) == 0 or tempo > float(regras()["fim_seg"])
	if acabou:
		var venc := a if int(contagem[a]) >= int(contagem[b]) else b
		terminar(bid, venc)


## Fim: o vencedor e o perdedor, as perdas no exército, a crônica; quem
## sobrou volta para casa e some quando o jogador se afasta.
func terminar(bid: String, vencedor: String) -> void:
	var bt: Dictionary = ativas.get(bid, {})
	if bt.is_empty():
		return
	ativas.erase(bid)
	var rg := regras()
	var perdedor := str(bt["b"]) if vencedor == str(bt["a"]) else str(bt["a"])
	for par: Array in [[vencedor, float(rg["perda_vencedor"])], [perdedor, float(rg["perda_perdedor"])]]:
		var r: Dictionary = soc.reinos.get(par[0], {})
		if not r.is_empty():
			r["exercito"] = maxf(0.0, float(r.get("exercito", 0.0)) * (1.0 - float(par[1])))
	if soc.reinos.has(perdedor):
		soc.reinos[perdedor]["animo"] = maxf(0.0, float(soc.reinos[perdedor].get("animo", 0.5)) - 0.03)
	if soc.reinos.has(vencedor):
		soc.reinos[vencedor]["animo"] = minf(1.0, float(soc.reinos[vencedor].get("animo", 0.5)) + 0.02)
	var c: Array = bt["centro"]
	var centro := Vector3(float(c[0]), float(c[1]), float(c[2]))
	Cronica.registrar("batalha", "%s venceu a batalha contra %s." % [soc.reinos.get(vencedor, {}).get("nome", vencedor), soc.reinos.get(perdedor, {}).get("nome", perdedor)],
		[], soc.mundo.nome_lugar(centro), "regiao", {"posicao": centro})
	Barramento.emitir("batalha", {"id": bid, "vencedor": vencedor, "perdedor": perdedor, "posicao": centro})
	# quem sobrou deixa de lutar e vai embora
	var pop := soc.mundo.populacao
	for reino: String in bt["lados"]:
		for id: Variant in bt["lados"][reino]:
			var f: Dictionary = pop.registros.get(str(id), {})
			if f.is_empty():
				continue
			f.erase("batalha")
			var p: Variant = pop.vivos.get(str(id))
			if p is Pessoa and is_instance_valid(p):
				var q := p as Pessoa
				var ctl := q.get_node_or_null("ControleIA") as ControleIA
				if ctl:
					ctl.alvo = null
				q.ficha["hostis"] = []
				var longe := centro + (q.global_position - centro).normalized() * 200.0
				q.ficha["viagem"] = {"para": [longe.x, longe.y, longe.z]}
			else:
				pop.registros.erase(str(id))
