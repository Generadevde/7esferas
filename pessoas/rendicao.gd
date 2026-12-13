class_name Rendicao
extends RefCounted
## Rendição e reforço (IA_MUNDO_VIVO, partes 9 e 12): pedir que o outro se
## renda, render-se, aceitar ou não, e chamar ajuda. Vale igual para o jogador
## e para os NPCs. Os números ficam no Registro "combate" (padrao) e mudam no
## editor de pessoas → Regras da luta.

const PADRAO := {
	"render_vida": 0.25,            # abaixo disto (parte da vida) a pessoa pensa em se render ou fugir
	"rendido_seg": 90.0,            # quanto tempo fica rendida se ninguém decide
	"derrotado_seg": 180.0,         # derrotado fica no chão (1.5: era 25 s); se ninguém terminar, levanta fraco
	"raio_rendido": 15.0,           # o vencedor se afasta disto: a pessoa fica livre
	"pedir_alcance": 12.0,          # até onde dá para pedir rendição
	"pedir_espera": 20.0,           # depois de recusar, quanto tempo até aceitar ouvir de novo
	"segurar_render": 0.8,          # segundos segurando a tecla para o jogador se render
	"bandido_leva": 0.5,            # parte do ouro que o bandido leva de quem se rende
	"reforco_raio": 35.0,           # até onde o chamado de ajuda é ouvido
	"reforco_espera": 30.0,         # segundos entre um chamado e outro da mesma pessoa
	"aparo_perfeito": 0.08,         # janela do aparo perfeito (segundos depois de apertar defender)
	"aparo_perfeito_atordoa": 1.5,  # quanto tempo quem foi aparado fica aberto
	"aparo_perfeito_estamina": 20.0,
	"contra_ataque": 1.5,           # dano em quem está de guarda aberta
	"montado_alcance": 0.6,         # alcance a mais de quem bate montado
	"montado_carga": 0.06,          # dano a mais por m/s da montaria
	"montado_carga_max": 1.6,
	"montado_divide": 0.25,         # parte do dano do cavaleiro que a montaria leva
	"montado_queda": 7.0,           # empurrão que derruba da montaria
}

static var _cache: Dictionary = {}
static var _cache_em := -1


static func regras() -> Dictionary:
	# o Registro muda pouco: guarda por um segundo (a luta pergunta muito)
	var agora := Time.get_ticks_msec()
	if _cache.is_empty() or agora - _cache_em > 1000:
		_cache = PADRAO.duplicate()
		if Registro.existe("combate", "padrao"):
			_cache.merge(Registro.obter("combate", "padrao"), true)
		_cache_em = agora
	return _cache


static func n(chave: String) -> float:
	return float(regras().get(chave, PADRAO.get(chave, 0.0)))


static func esquecer_cache() -> void:
	_cache = {}


static func _id(p: Pessoa) -> String:
	return Relacoes._id_de(p)


# ---------------------------------------------------------------- decidir

## Chance (0 a 1) de `p` se render para `pedinte` agora: vida, coragem,
## orgulho, força de cada um e quantos estão de cada lado.
static func chance(p: Pessoa, pedinte: Pessoa) -> float:
	if p == null or pedinte == null or p.eh_bicho() or pedinte.eh_bicho() or not p.de_pe() or p.estado == "rendido":
		return 0.0
	var pers: Dictionary = p.ficha.get("personalidade", {})
	var vida_rel := p.atributos.vida / maxf(p.atributos.valor("vida_max"), 1.0)
	var rel := Mente.pontos_combate(pedinte) / maxf(Mente.pontos_combate(p), 1.0)
	var lados := _lados(p, pedinte)
	var c := (1.0 - vida_rel) * 0.65 + clampf(rel - 1.0, -1.0, 2.0) * 0.2 + float(lados[1] - lados[0]) * 0.08
	c -= float(pers.get("coragem", 0.5)) * 0.35 + float(pers.get("orgulho", 0.5)) * 0.25
	if Idade.anos(p.ficha) < 13.0:
		c += 0.3
	# guarda e soldado não se rendem para fora da lei
	if str(p.ficha.get("profissao", "")) in ["guarda", "soldado"] and (bool(pedinte.ficha.get("fora_da_lei", false)) or (Sociedade.atual and not Sociedade.atual.procurado(pedinte).is_empty())):
		c -= 0.4
	return clampf(c, 0.0, 0.95)


## Quantos lutam de cada lado perto (sem contar os dois): [do lado de p, do lado do pedinte].
static func _lados(p: Pessoa, pedinte: Pessoa) -> Array:
	var meus := 0
	var deles := 0
	for nd: Node in Vizinhanca.perto(p, p.global_position, 20.0):
		var o := nd as Pessoa
		if o == null or o == p or o == pedinte or not o.de_pe() or o.estado == "rendido":
			continue
		if Relacoes.hostil(o, pedinte) and not Relacoes.hostil(o, p):
			meus += 1
		elif Relacoes.hostil(o, p) and not Relacoes.hostil(o, pedinte):
			deles += 1
	return [meus, deles]


## Pede que `alvo` se renda. Devolve "aceitou", "recusou", "espera" ou "".
static func pedir(pedinte: Pessoa, alvo: Pessoa, rng: RandomNumberGenerator = null) -> String:
	if alvo == null or pedinte == null or not alvo.de_pe() or alvo.estado == "rendido" or alvo.eh_bicho():
		return ""
	if alvo.global_position.distance_to(pedinte.global_position) > n("pedir_alcance"):
		return ""
	var agora := Time.get_ticks_msec()
	if alvo.has_meta("recusou_em") and agora - int(alvo.get_meta("recusou_em")) < int(n("pedir_espera") * 1000.0):
		return "espera"
	Barramento.emitir("pediu_rendicao", {"origem": _id(pedinte), "alvo": _id(alvo), "posicao": alvo.global_position})
	# o jogador decide sozinho (segurando a tecla); o pedido só aparece na tela
	if alvo.eh_jogador:
		return "espera"
	if rng == null:
		rng = RandomNumberGenerator.new()
		rng.randomize()
	if rng.randf() < chance(alvo, pedinte):
		render(alvo, pedinte, true)
		return "aceitou"
	alvo.set_meta("recusou_em", agora)
	Barramento.emitir("recusou_rendicao", {"origem": _id(alvo), "alvo": _id(pedinte), "posicao": alvo.global_position})
	return "recusou"


# ---------------------------------------------------------------- render-se

## `p` se rende para `para`: ajoelha, larga a luta e espera a decisão.
static func render(p: Pessoa, para: Pessoa, pedido := false) -> bool:
	if p == null or para == null or p.estado in ["morto", "caido", "rendido"] or p.eh_bicho():
		return false
	# quem começou a briga (para saber se tomar o ouro depois é roubo)
	var agressor := Relacoes._hostil_base(p, para) and not (para.eh_jogador and p.ultimo_agressor == para and not Relacoes._hostil_base(p, para))
	p.ficha["rendicao"] = {"para": _id(para), "agressor": agressor or bool(p.ficha.get("fora_da_lei", false)), "dia": Relogio.dia()}
	p.render_se(para)
	_esquecer_briga(p, para)
	# o golpe que já vinha de quem recebe a rendição para no ar
	if para.luta and para.luta.atacando():
		para.luta.cancelar()
		para.sair_acao()
	var ia := p.get_node_or_null("ControleIA") as ControleIA
	if ia:
		ia.alvo = null
	Barramento.emitir("rendeu", {"alvo": _id(p), "origem": _id(para), "posicao": p.global_position, "jogador": p.eh_jogador, "pedido": "sim" if pedido else ""})
	Cronica.registrar("rendicao", "%s se rendeu a %s." % [str(p.ficha.get("nome", "")), str(para.ficha.get("nome", ""))], [_id(p), _id(para)], "", "local", {"posicao": p.global_position})
	return true


## A briga pessoal entre os dois acaba (o crime e a procura continuam).
static func _esquecer_briga(a: Pessoa, b: Pessoa) -> void:
	for par: Array in [[a, b], [b, a]]:
		var x: Pessoa = par[0]
		var y: Pessoa = par[1]
		var hs: Array = x.ficha.get("hostis", [])
		hs.erase(_id(y))
		if y.eh_jogador:
			hs.erase("jogador")
		if x.ultimo_agressor == y:
			x.ultimo_agressor = null
		x.em_combate = 0.0


## Os dois se poupam pelo resto do dia (o bando não volta a atacar logo).
static func poupar(a: Pessoa, b: Pessoa) -> void:
	for par: Array in [[a, b], [b, a]]:
		var x: Pessoa = par[0]
		var ps: Dictionary = x.ficha.get("poupados", {})
		ps[_id(par[1])] = Relogio.dia()
		x.ficha["poupados"] = ps


static func poupou(a: Pessoa, b: Pessoa) -> bool:
	var ps: Dictionary = a.ficha.get("poupados", {})
	var id := _id(b)
	return ps.has(id) and int(ps[id]) >= Relogio.dia()


## O vencedor aceita a rendição: prende quem é procurado, o bandido leva o
## ouro, e a luta acaba. `soltar`: só deixa ir. Devolve o que aconteceu
## (texto curto) ou "".
static func aceitar(v: Pessoa, p: Pessoa, soltar := false) -> String:
	if v == null or p == null or p.estado != "rendido" or p.has_meta("rendicao_aceita"):
		return ""
	p.set_meta("rendicao_aceita", true)
	poupar(v, p)
	var txt := "poupou"
	var soc := Sociedade.atual
	var pr := soc.procurado(p) if soc else {}
	var justica := str(v.ficha.get("profissao", "")) in ["guarda", "soldado"] or v.eh_jogador or bool(v.ficha.get("cacador", false))
	if soltar:
		pass
	elif not pr.is_empty() and soc.procurado(v).is_empty() and justica:
		if p.eh_jogador:
			txt = _justica_jogador(soc, p, pr)
		else:
			soc._recompensar(_id(p), _id(v), "derrota")
			p.ficha["fora_da_lei"] = false
			p.ficha.erase("grupo")
			p.ficha["hostis"] = []
			p.ficha["preso"] = true
			txt = "capturou"
	elif bool(v.ficha.get("fora_da_lei", false)):
		var leva := int(floor(Inventario.ouro(p.ficha) * n("bandido_leva")))
		if leva > 0:
			Inventario.mudar_ouro(p.ficha, -leva)
			Inventario.mudar_ouro(v.ficha, leva)
		txt = "levou %d" % leva
	Evolucao.ganhar_xp(v, Evolucao.xp_derrota(v, p) * 0.7, "vitoria")
	var fs: Dictionary = p.ficha.get("feitos", {})
	fs["duelos_sem_derrota"] = 0
	p.ficha["feitos"] = fs
	Barramento.emitir("rendicao_aceita", {"origem": _id(v), "alvo": _id(p), "resultado": txt, "posicao": p.global_position})
	return txt


## O jogador se rendeu a quem faz justiça: paga a multa; sem ouro que chegue,
## os guardas levam tudo o que ele tem e a procura acaba.
static func _justica_jogador(soc: Sociedade, p: Pessoa, pr: Dictionary) -> String:
	var multa := int(pr.get("multa", 0))
	var ouro := Inventario.ouro(p.ficha)
	if ouro >= multa:
		soc.pagar_multa(p)
		return "pagou %d" % multa
	Inventario.mudar_ouro(p.ficha, -ouro)
	pr["situacao"] = "perdoado"
	var reino := str(pr.get("reino", ""))
	if soc.reinos.has(reino):
		soc.reinos[reino]["tesouro"] = float(soc.reinos[reino].get("tesouro", 0.0)) + ouro
	Renome.mudar_reputacao(p.ficha, reino, 5.0)
	for nd: Node in p.get_tree().get_nodes_in_group("pessoas"):
		var g := nd as Pessoa
		if str(g.ficha.get("profissao", "")) in ["guarda", "soldado"]:
			(g.ficha.get("hostis", []) as Array).erase("jogador")
	return "levaram %d" % ouro


## Quem pegou a rendição exige o ouro. Se quem se rendeu não começou a briga,
## é roubo. Devolve quanto levou.
static func exigir_ouro(v: Pessoa, p: Pessoa) -> int:
	if p == null or v == null or p.estado != "rendido":
		return 0
	var leva := int(floor(Inventario.ouro(p.ficha) * n("bandido_leva")))
	if leva > 0:
		Inventario.mudar_ouro(p.ficha, -leva)
		Inventario.mudar_ouro(v.ficha, leva)
	var r: Dictionary = p.ficha.get("rendicao", {})
	var culpado := bool(r.get("agressor", false)) or bool(p.ficha.get("fora_da_lei", false)) or (Sociedade.atual and not Sociedade.atual.procurado(p).is_empty())
	if not culpado and Sociedade.atual:
		Sociedade.atual.crime(v, "roubo", p.global_position, p)
	Relacoes.mudar_afinidade(p, v, -15.0)
	aceitar(v, p)
	return leva


# ---------------------------------------------------------------- reforço

## `p` chama ajuda contra `inimigo`: quem está perto e é do lado dele vem.
## Devolve quantos vieram.
static func chamar_reforco(p: Pessoa, inimigo: Pessoa) -> int:
	if p == null or inimigo == null or p.eh_bicho() or not p.de_pe():
		return 0
	var agora := Time.get_ticks_msec()
	if p.has_meta("reforco_em") and agora - int(p.get_meta("reforco_em")) < int(n("reforco_espera") * 1000.0):
		return 0
	p.set_meta("reforco_em", agora)
	var vieram := 0
	for nd: Node in Vizinhanca.perto(p, p.global_position, n("reforco_raio")):
		var q := nd as Pessoa
		if q == null or q == p or q == inimigo or q.eh_jogador or q.eh_bicho() or not q.de_pe() or q.estado == "rendido":
			continue
		if Relacoes.hostil(q, p) or not vem_ajudar(q, p, inimigo):
			continue
		var ia := q.get_node_or_null("ControleIA") as ControleIA
		if ia == null or not ia.ativo or (ia.alvo != null and is_instance_valid(ia.alvo) and ia.alvo.viva()):
			continue
		if ia.mente and not ia.mente.vai_lutar(inimigo):
			continue
		var hs: Array = q.ficha.get("hostis", [])
		var iid := _id(inimigo)
		if not hs.has(iid):
			hs.append(iid)
		q.ficha["hostis"] = hs
		ia.alvo = inimigo
		q.em_combate = 6.0
		vieram += 1
	Sons.tocar_3d("chamado", p.global_position + Vector3(0, 1.6, 0), 0.0)
	Barramento.emitir("pediu_reforco", {"origem": _id(p), "alvo": _id(inimigo), "quantos": vieram, "posicao": p.global_position})
	return vieram


## `q` vem ajudar `p`? Mesmo bando, mesma facção, guarda que defende quem é
## da lei, companheiros do mesmo líder, família e amigos.
static func vem_ajudar(q: Pessoa, p: Pessoa, inimigo: Pessoa) -> bool:
	var gq := str(q.ficha.get("grupo", ""))
	if gq != "" and gq == str(p.ficha.get("grupo", "")):
		return true
	var fq := str(q.ficha.get("faccao", ""))
	if fq != "" and fq == str(p.ficha.get("faccao", "")):
		return true
	if Diplomacia.faccoes_aliadas(q.ficha, p.ficha):
		return true
	var lq := Relacoes.lider(q)
	if lq != null and (lq == p or lq == Relacoes.lider(p)):
		return true
	if str(q.ficha.get("profissao", "")) in ["guarda", "soldado"]:
		var p_da_lei := not bool(p.ficha.get("fora_da_lei", false)) and (Sociedade.atual == null or Sociedade.atual.procurado(p).is_empty())
		if p_da_lei and not inimigo.eh_bicho() and str(inimigo.ficha.get("reino", "")) != str(q.ficha.get("reino", "-")) or p_da_lei and bool(inimigo.ficha.get("fora_da_lei", false)):
			return true
		if p_da_lei and (inimigo.eh_bicho() or inimigo.ultimo_agressor == p or p.ultimo_agressor == inimigo):
			return true
	var rel := ((q.ficha.get("relacoes", {}) as Dictionary).get(_id(p), {}) as Dictionary)
	if str(rel.get("tipo", "")) in ["familia", "pai", "mae", "filho", "filha", "irmao", "irma", "conjuge", "amigo", "mestre", "discipulo", "companheiro"]:
		return true
	return float(rel.get("afinidade", 0.0)) >= 40.0
