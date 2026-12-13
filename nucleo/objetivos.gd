class_name Objetivos
extends Node
## Os objetivos do jogo (REGRAS, "Objetivos"): a ambição escolhida ao nascer,
## o legado que fica depois da morte, os mestres das esferas (um campeão por
## reino), unir ou dominar os reinos, as missões de cada reino e a ameaça
## grande em capítulos (o criador escreve no editor de eventos → Ameaça).
## O jogo cria um destes; as contas são estáticas para os testes.

const AMBICOES := {"mais_forte": "Ser o mais forte", "lendarias": "Descobrir as funções lendárias", "ordem": "Fundar uma ordem",
	"trono": "Chegar ao trono", "vinganca": "Vingança"}
const MEMBROS_ORDEM := 5
const REPUTACAO_TRONO := 80.0
const RENOME_TRONO := 1000.0
const REPUTACAO_UNIR := 60.0
## O motivo da vingança (texto editável; não é história do livro).
const MOTIVO_VINGANCA := "%s acabou com a sua família. Ninguém pagou por isso."

static var atual: Objetivos

var jogador: Pessoa
var mundo: Mundo
var _t := 0.0
var _n := 0


func _init() -> void:
	name = "Objetivos"


func _ready() -> void:
	atual = self
	Barramento.ouvir("derrota", _ao_vencer)
	Barramento.ouvir("morte", _ao_vencer)
	Relogio.dia_mudou.connect(_novo_dia)
	if Sociedade.atual:
		garantir_campeoes(Sociedade.atual)


func _exit_tree() -> void:
	Barramento.parar("derrota", _ao_vencer)
	Barramento.parar("morte", _ao_vencer)
	if atual == self:
		atual = null


func _novo_dia(_d: int) -> void:
	if Sociedade.atual:
		garantir_campeoes(Sociedade.atual)


func _process(delta: float) -> void:
	var _perfil_t := Perfil.t0()
	_process_medido(delta)
	Perfil.soma("objetivos", _perfil_t)


func _process_medido(delta: float) -> void:
	_t -= delta
	if _t > 0.0 or jogador == null or not is_instance_valid(jogador) or Sociedade.atual == null:
		return
	_t = 2.0
	_n += 1
	conferir(jogador, Sociedade.atual, _n % 8 == 0)


## Confere o que pode ter mudado (coroação, vingança vista, reinos unidos,
## capítulo da ameaça). O ranking do mais forte é mais caro: só às vezes.
static func conferir(p: Pessoa, soc: Sociedade, ranking := true) -> void:
	var f: Dictionary = p.ficha
	var amb := ambicao(f, soc, p.atributos.pontos_combate() if ranking else -1.0, p)
	if str(amb.get("id", "")) == "trono":
		var rt := str(amb.get("reino", ""))
		if rt != "" and bool(amb.get("pode_coroar", false)) and str(soc.reinos.get(rt, {}).get("governante", "")) != str(f.get("id", "")):
			coroar(f, rt, soc)
			amb = ambicao(f, soc, -1.0, p)
	if bool(amb.get("feito", false)) and not bool(f.get("ambicao_cumprida", false)) and (ranking or str(amb["id"]) != "mais_forte"):
		f["ambicao_cumprida"] = true
		Renome.ganhar(f, 200.0, "ambicao")
		Cronica.registrar("ambicao", "%s cumpriu a ambição: %s." % [f.get("nome", ""), amb["nome"]], [str(f.get("id", ""))], "", "reino")
		Barramento.emitir("ambicao_cumprida", {"alvo": str(f.get("id", "")), "ambicao": amb["id"]})
	if str(amb.get("id", "")) == "vinganca" and not bool(f.get("vinganca_visto", false)) and soc.mundo and soc.mundo.populacao:
		var alvo := soc.mundo.populacao.pessoa(str(f.get("vinganca_alvo", "")))
		if alvo and alvo.global_position.distance_to(p.global_position) < 40.0:
			f["vinganca_visto"] = true
			Barramento.emitir("vinganca_encontrou", {"alvo": str(f.get("id", "")), "outro": str(f["vinganca_alvo"])})
	var u := reinos(f, soc)
	if int(u["total"]) > 0 and (u["unidos"] as Array).size() + (u["dominados"] as Array).size() >= int(u["total"]) and not bool(f.get("reinos_unidos", false)):
		f["reinos_unidos"] = true
		Renome.ganhar(f, 1000.0, "reinos")
		Cronica.registrar("reinos", "%s uniu os reinos." % f.get("nome", ""), [str(f.get("id", ""))], "", "mundo")
		Barramento.emitir("reinos_unidos", {"alvo": str(f.get("id", ""))})
	ameaca_conferir()


# ---------------------------------------------------------------- ambição

static func id_ambicao(f: Dictionary) -> String:
	var a := str(f.get("ambicao_id", ""))
	if AMBICOES.has(a):
		return a
	var texto := str(f.get("ambicao", ""))
	for k: String in AMBICOES:
		if AMBICOES[k] == texto:
			return k
	return ""


## Passos da ambição com o andamento. pontos < 0: não refaz o ranking.
static func ambicao(f: Dictionary, soc: Sociedade, pontos := -1.0, p: Pessoa = null) -> Dictionary:
	var id := id_ambicao(f)
	var r := {"id": id, "nome": AMBICOES.get(id, ""), "passos": [], "feito": false}
	if id == "":
		return r
	var passos: Array = r["passos"]
	var fid := str(f.get("id", ""))
	match id:
		"mais_forte":
			if pontos < 0.0:
				r["passos"] = f.get("_passos_forte", [])
				r["feito"] = bool(f.get("_forte_feito", false))
				return r
			var acima := 0
			var camp := 0
			var camp_vencidos := 0
			var todas := soc.fichas_todas()
			for oid2: String in todas:
				var o2: Dictionary = todas[oid2]
				if oid2 == fid or str(o2.get("estado", "")) == "morto" or bool(o2.get("eh_bicho", false)):
					continue
				var po := Sociedade.pontos_ficha(o2)
				if str(o2.get("cargo", "")) == "campeao":
					camp += 1
					if po < pontos:
						camp_vencidos += 1
				if po > pontos:
					acima += 1
			passos.append({"texto": "Ser mais forte que os campeões dos reinos", "atual": camp_vencidos, "total": camp, "feito": camp > 0 and camp_vencidos >= camp})
			passos.append({"texto": "Ser o primeiro de todos (hoje: %dº)" % (acima + 1), "feito": acima == 0})
			r["feito"] = acima == 0 and camp_vencidos >= camp
			f["_passos_forte"] = passos.duplicate(true)
			f["_forte_feito"] = r["feito"]
		"lendarias":
			var esf := str(f.get("esfera", ""))
			var lend: Array = Registro.todos("magias").filter(func(d: Dictionary) -> bool:
				return str(d.get("raridade", "")) == "lendaria" and str(d.get("esfera", "")) == esf and not d.has("cataclismo"))
			var sabe: Array = f.get("magias", [])
			var n := lend.filter(func(d2: Dictionary) -> bool: return sabe.has(str(d2["id"]))).size()
			var nome_esf := str(Registro.obter("esferas", esf).get("nome", esf))
			passos.append({"texto": "Descobrir as funções lendárias da esfera %s" % nome_esf, "atual": n, "total": lend.size(), "feito": not lend.is_empty() and n >= lend.size()})
			r["feito"] = not lend.is_empty() and n >= lend.size()
		"ordem":
			var minha := {}
			for fa: Dictionary in soc.faccoes.values():
				if str(fa.get("lider", "")) == fid:
					minha = fa
			var membros := maxi(0, (minha.get("membros", {}) as Dictionary).size() - 1)
			passos.append({"texto": "Fundar uma ordem (precisa de renome 200)" if minha.is_empty() else "Fundar uma ordem: %s" % minha.get("nome", ""), "feito": not minha.is_empty()})
			passos.append({"texto": "Ter %d membros" % MEMBROS_ORDEM, "atual": membros, "total": MEMBROS_ORDEM, "feito": membros >= MEMBROS_ORDEM})
			r["feito"] = not minha.is_empty() and membros >= MEMBROS_ORDEM
		"trono":
			var rep: Dictionary = f.get("reputacao", {})
			var melhor := ""
			var mr := -999.0
			for rid: String in soc.reinos:
				var v := float(rep.get(rid, 0.0))
				if v > mr:
					mr = v
					melhor = rid
			if str(f.get("governa", "")) != "":
				melhor = str(f["governa"])
			var nome_r := str(soc.reinos.get(melhor, {}).get("nome", melhor))
			var venceu := (f.get("campeoes_vencidos", []) as Array).has(melhor)
			var renome := float(f.get("renome", 0.0))
			var coroado := str(soc.reinos.get(melhor, {}).get("governante", "")) == fid
			passos.append({"texto": "Reputação %d em um reino (melhor: %s)" % [int(REPUTACAO_TRONO), nome_r], "atual": int(maxf(mr, 0.0)), "total": int(REPUTACAO_TRONO), "feito": mr >= REPUTACAO_TRONO or coroado})
			passos.append({"texto": "Renome %d" % int(RENOME_TRONO), "atual": int(renome), "total": int(RENOME_TRONO), "feito": renome >= RENOME_TRONO or coroado})
			passos.append({"texto": "Vencer o campeão de %s" % nome_r, "feito": venceu or coroado})
			passos.append({"texto": "Ser coroado em %s" % nome_r, "feito": coroado})
			r["reino"] = melhor
			r["pode_coroar"] = mr >= REPUTACAO_TRONO and renome >= RENOME_TRONO and venceu
			r["feito"] = coroado
		"vinganca":
			var aid := str(f.get("vinganca_alvo", ""))
			var regs: Dictionary = soc.mundo.populacao.registros if soc.mundo and soc.mundo.populacao else {}
			var alvo: Dictionary = regs.get(aid, {})
			var nome := str(alvo.get("nome", f.get("vinganca_nome", "quem você procura")))
			var pr := soc.procurado_id(aid)
			var onde := ""
			if not pr.is_empty() and soc.mundo:
				onde = soc.mundo.nome_lugar(Eventos._vec(pr.get("ultima_posicao", [0, 0, 0])))
			var acabou := alvo.is_empty() and aid != "" or str(alvo.get("estado", "")) == "morto" or bool(alvo.get("preso", false))
			passos.append({"texto": "Encontrar %s%s" % [nome, (" (visto por último em %s)" % onde) if onde != "" else ""], "feito": bool(f.get("vinganca_visto", false)) or acabou})
			passos.append({"texto": "Acabar com %s" % nome, "feito": acabou and aid != ""})
			r["feito"] = acabou and aid != ""
	return r


## Vingança: quem fez mal ao personagem existe no mundo — um fora da lei forte,
## longe, procurado, com um bando. Nome e aparência saem do gerador.
static func criar_algoz(soc: Sociedade, f: Dictionary, rng: RandomNumberGenerator = null) -> String:
	if soc.mundo == null or soc.mundo.populacao == null:
		return ""
	if rng == null:
		rng = RandomNumberGenerator.new()
		rng.randomize()
	var pf: Array = f.get("posicao", [0, 0, 0])
	var perto := Vector3(float(pf[0]), 0, float(pf[2]))
	# a região mais longe de quem começa (ou um ponto longe no mapa)
	var onde := Vector3.ZERO
	var mais := -1.0
	for reg: Dictionary in Registro.todos("regioes"):
		var c := Economia._centro(reg)
		var d := c.distance_to(perto)
		if d > mais:
			mais = d
			onde = c
	if mais < 0.0:
		var t := float(soc.mundo.dados.tamanho)
		onde = Vector3(t - perto.x, 0, t - perto.z)
	var nivel := int(f.get("nivel", 1)) + 4
	var id := "algoz_%s" % str(f.get("id", "x"))
	var a := GeradorPessoas.gerar(hash([id, rng.randi()]), {"idade": rng.randf_range(32.0, 48.0), "nivel": nivel, "id": id,
		"personalidade": {"crueldade": 0.85, "honestidade": 0.05, "coragem": 0.8, "ambicao": 0.8}})
	onde.y = soc.mundo.altura(onde.x, onde.z)
	a["posicao"] = [onde.x, onde.y, onde.z]
	soc.mundo.populacao.registros[id] = a
	Sociedade.virar_bandido(a)
	var bando: Array = [id]
	for i in 2:
		var cid := "%s_bando%d" % [id, i]
		var c2 := GeradorPessoas.gerar(hash([cid, rng.randi()]), {"idade": rng.randf_range(20.0, 40.0), "nivel": maxi(1, nivel - 3), "id": cid})
		c2["posicao"] = [onde.x + rng.randf_range(-6, 6), onde.y, onde.z + rng.randf_range(-6, 6)]
		soc.mundo.populacao.registros[cid] = c2
		Sociedade.virar_bandido(c2)
		bando.append(cid)
	soc.criar_acampamento(onde + Vector3(20, 0, 20), bando)
	# o crime foi onde a pessoa começou (se lá não tem reino, onde ele vive)
	soc.crime_registro(a, "assassinato", perto if soc.reino_em(perto) != "" else onde)
	f["vinganca_alvo"] = id
	f["vinganca_nome"] = str(a.get("nome", ""))
	Memoria.lembrar(f, {"tipo": "vinganca", "quem": id, "texto": MOTIVO_VINGANCA % a.get("nome", ""), "viu": true, "peso": 5.0})
	return id


## Coroação: reputação, renome e o campeão vencido. O reino passa a ter o
## jogador como governante (guardas e soldados ficam do lado dele).
static func coroar(f: Dictionary, r: String, soc: Sociedade) -> void:
	if not soc.reinos.has(r):
		return
	soc.reinos[r]["governante"] = str(f.get("id", ""))
	f["governa"] = r
	Renome.ganhar(f, 300.0, "trono")
	Renome.mudar_reputacao(f, r, 20.0)
	Cronica.registrar("trono", "%s foi coroado em %s." % [f.get("nome", ""), soc.reinos[r].get("nome", r)], [str(f.get("id", ""))], "", "mundo")
	Barramento.emitir("coroado", {"alvo": str(f.get("id", "")), "reino": r})


# ---------------------------------------------------------------- mestres das esferas

## Cada reino tem um campeão: mestre da esfera do reino, forte, com nome e
## história que a crônica vai contando. Quando morre, outro aparece.
static func garantir_campeoes(soc: Sociedade) -> Array:
	var novos: Array = []
	if soc.mundo == null or soc.mundo.populacao == null:
		return novos
	var regs: Dictionary = soc.mundo.populacao.registros
	for r: String in soc.reinos:
		var rr: Dictionary = soc.reinos[r]
		var cid := str(rr.get("campeao", ""))
		if cid != "" and regs.has(cid) and str(regs[cid].get("estado", "")) != "morto":
			continue
		var lugar := _lugar_do_reino(soc, r)
		if lugar.is_empty():
			continue
		var n := int(rr.get("campeoes", 0)) + 1
		var id := "campeao_%s_%d" % [r, n]
		var esf := str(rr.get("esfera", ""))
		var f := GeradorPessoas.gerar(hash(["campeao", r, n, Projeto.info.get("semente", 0)]), {"idade": 34.0, "esfera": esf, "nivel": 18, "id": id,
			"personalidade": {"coragem": 0.95, "lealdade": 0.95, "crueldade": 0.15, "orgulho": 0.9, "honestidade": 0.8}})
		f["reino"] = r
		f["cultura"] = str(rr.get("cultura", f.get("cultura", "")))
		f["mestre"] = true
		f["cargo"] = "campeao"
		f["campeao_de"] = r
		f["profissao"] = "guarda"
		f["renome"] = 900.0
		var magias: Array = Registro.todos("magias").filter(func(d: Dictionary) -> bool:
			return str(d.get("esfera", "")) == esf and not d.has("cataclismo") and str(d.get("raridade", "")) != "lendaria")
		magias.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a.get("custo", 0)) > int(b.get("custo", 0)))
		f["magias"] = magias.slice(0, 6).map(func(d2: Dictionary) -> String: return str(d2["id"]))
		var c := Economia._centro(lugar)
		c.y = soc.mundo.altura(c.x, c.z)
		f["posicao"] = [c.x + 3.0, c.y, c.z + 3.0]
		regs[id] = f
		rr["campeao"] = id
		rr["campeoes"] = n
		Cronica.registrar("campeao", "%s é o campeão de %s." % [f.get("nome", ""), rr.get("nome", r)], [id], str(lugar.get("nome", "")), "reino")
		novos.append(id)
	return novos


static func _lugar_do_reino(soc: Sociedade, r: String) -> Dictionary:
	var achou := {}
	for reg: Dictionary in Registro.todos("regioes"):
		var dono := str(soc.regioes_reino.get(str(reg["id"]), str(reg.get("reino", ""))))
		if dono != r or soc.regioes_destruidas.has(str(reg["id"])):
			continue
		if str(reg.get("nome", "")) == str(soc.reinos[r].get("capital", "")):
			return reg
		if achou.is_empty() or str(reg.get("tipo", "")) == "povoado":
			achou = reg
	return achou


static func campeoes(soc: Sociedade) -> Array:
	var r: Array = []
	var regs: Dictionary = soc.mundo.populacao.registros if soc.mundo and soc.mundo.populacao else {}
	for rid: String in soc.reinos:
		var cid := str(soc.reinos[rid].get("campeao", ""))
		if cid != "" and regs.has(cid):
			r.append(regs[cid])
	return r


## Duelo: o campeão aceita o desafio; quem cair primeiro perde, ninguém morre.
static func desafiar(jog: Pessoa, campeao: Pessoa) -> String:
	if str(campeao.ficha.get("cargo", "")) != "campeao":
		return "Só um campeão aceita duelo."
	if not campeao.de_pe() or not jog.de_pe():
		return "Agora não dá."
	campeao.ficha["duelo_com"] = str(jog.ficha.get("id", ""))
	jog.ficha["duelo_com"] = str(campeao.ficha.get("id", ""))
	Relacoes.tornar_hostis(campeao, jog)
	Barramento.emitir("duelo", {"origem": str(jog.ficha.get("id", "")), "alvo": str(campeao.ficha.get("id", ""))})
	return "%s aceitou o duelo." % campeao.ficha.get("nome", "")


func _ao_vencer(d: Dictionary) -> void:
	var soc := Sociedade.atual
	if soc == null:
		return
	var alvo := MarcasPessoa.achar_pessoa(str(d.get("alvo", "")))
	var quem := MarcasPessoa.achar_pessoa(str(d.get("origem", "")))
	if alvo == null or quem == null:
		return
	registrar_vitoria(quem, alvo, soc)


## Quem venceu um campeão (em duelo ou não) fica registrado; o duelo termina.
static func registrar_vitoria(quem: Pessoa, alvo: Pessoa, soc: Sociedade) -> void:
	var duelo := str(alvo.ficha.get("duelo_com", "")) == str(quem.ficha.get("id", ""))
	if duelo:
		for par: Array in [[alvo, quem], [quem, alvo]]:
			var x: Pessoa = par[0]
			var y: Pessoa = par[1]
			x.ficha.erase("duelo_com")
			var hs: Array = x.ficha.get("hostis", [])
			hs.erase(str(y.ficha.get("id", "")))
			hs.erase("jogador")
	if str(alvo.ficha.get("cargo", "")) != "campeao":
		return
	var r := str(alvo.ficha.get("campeao_de", ""))
	var vs: Array = quem.ficha.get("campeoes_vencidos", [])
	if vs.has(r):
		return
	vs.append(r)
	quem.ficha["campeoes_vencidos"] = vs
	Renome.ganhar(quem.ficha, 300.0, "campeao")
	Renome.mudar_reputacao(quem.ficha, r, 20.0 if duelo else -10.0)
	Relacoes.mudar_afinidade(alvo, quem, 25.0 if duelo else -40.0)
	Cronica.registrar("campeao", "%s venceu %s, o campeão de %s%s." % [quem.ficha.get("nome", ""), alvo.ficha.get("nome", ""), soc.reinos.get(r, {}).get("nome", r), " em duelo" if duelo else ""],
		[str(quem.ficha.get("id", "")), str(alvo.ficha.get("id", ""))], "", "reino")
	Barramento.emitir("campeao_vencido", {"alvo": str(quem.ficha.get("id", "")), "campeao": str(alvo.ficha.get("id", "")), "reino": r, "duelo": duelo})


# ---------------------------------------------------------------- unir ou dominar

## Unido: reputação alta e o campeão vencido (ou amigo). Dominado: governado
## pelo jogador, ou todas as regiões dele nas mãos de um reino que ele governa.
static func reinos(f: Dictionary, soc: Sociedade) -> Dictionary:
	var fid := str(f.get("id", ""))
	var rep: Dictionary = f.get("reputacao", {})
	var vencidos: Array = f.get("campeoes_vencidos", [])
	var meus: Array = soc.reinos.keys().filter(func(r: String) -> bool: return str(soc.reinos[r].get("governante", "")) == fid)
	var unidos: Array = []
	var dominados: Array = []
	var detalhe := {}
	for r: String in soc.reinos:
		if meus.has(r):
			dominados.append(r)
			detalhe[r] = "governado por você"
			continue
		var regs: Array = Registro.todos("regioes").filter(func(g: Dictionary) -> bool: return str(g.get("reino", "")) == r)
		if not regs.is_empty() and regs.all(func(g2: Dictionary) -> bool: return meus.has(str(soc.regioes_reino.get(str(g2["id"]), r)))):
			dominados.append(r)
			detalhe[r] = "conquistado"
			continue
		var cid := str(soc.reinos[r].get("campeao", ""))
		var amigo := cid != "" and Relacoes.afinidade_f(f, cid) >= 60.0
		if float(rep.get(r, 0.0)) >= REPUTACAO_UNIR and (vencidos.has(r) or amigo):
			unidos.append(r)
			detalhe[r] = "aliado"
		else:
			detalhe[r] = "reputação %d%s" % [int(rep.get(r, 0.0)), ", campeão vencido" if vencidos.has(r) else ""]
	return {"total": soc.reinos.size(), "unidos": unidos, "dominados": dominados, "detalhe": detalhe}


# ---------------------------------------------------------------- missões dos reinos

## O que o reino precisa agora vira trabalho: comida (economia), bando perto
## (segurança), procurado (justiça), guerra (domínio) e terra sem dono (expansão).
static func missoes_do_reino(soc: Sociedade, r: String, origem := "") -> Array:
	var out: Array = []
	if not soc.reinos.has(r):
		return out
	var rr: Dictionary = soc.reinos[r]
	var nome_r := str(rr.get("nome", r))
	var dia := Relogio.dia()
	var mk := func(tipo: String, titulo: String, desc: String, objs: Array, rec: Dictionary, pos: Variant = null) -> void:
		var base := "reino_%s_%s" % [r, tipo]
		if Missoes.lista.any(func(m: Dictionary) -> bool: return str(m.get("modelo", "")).begins_with(base) and m.get("estado") == "ativa"):
			return
		rec["reino"] = r
		var m := {"modelo": "%s_d%d" % [base, dia], "titulo": titulo, "descricao": desc, "origem": origem, "reino": r, "inicio": Relogio.minutos,
			"objetivos": Missoes._copiar_objetivos(objs), "dados": {"recompensa": rec, "reino": r}}
		if pos is Vector3:
			m["posicao"] = [pos.x, pos.y, pos.z]
		out.append(m)
	# economia: pouca comida
	if float(rr.get("comida", 0.0)) < float(rr.get("populacao", 1000.0)) * 0.6:
		var comida := "pao_rustico" if Registro.existe("itens", "pao_rustico") else ""
		if comida != "" and origem != "":
			mk.call("comida", "Comida para %s" % nome_r, "O reino está com pouca comida. Traga pão para quem pediu.",
				[{"tipo": "entregar", "item": comida, "qtd": 5, "pessoa": origem}], {"ouro": 45, "reputacao": 15.0})
	# segurança: bando no reino
	for a: Dictionary in soc.acampamentos:
		var ap := Eventos._vec(a["pos"])
		if soc.reino_em(ap) == r:
			mk.call("bando", "Bando em %s" % nome_r, "Um bando de fora da lei acampou nas terras do reino. Acabe com ele.",
				[{"tipo": "derrotar", "alvo": "grupo:" + str(a["grupo"]), "qtd": maxi(1, (a.get("membros", []) as Array).size()), "texto": "Derrotar o bando (%d)" % maxi(1, (a.get("membros", []) as Array).size())}], {"ouro": 60, "reputacao": 20.0, "renome": 20.0}, ap)
			break
	# reconstrução: o que quebrou nas terras do reino
	if soc.mundo:
		for nc: Node in soc.mundo.construcoes.get_children():
			var cons := nc as Construcao
			if cons and not cons.danificadas().is_empty() and soc.reino_em(cons.global_position) == r:
				var qtd := mini(cons.danificadas().size(), 6)
				mk.call("reparo", "Reconstruir %s" % cons.def.get("nome", "a construção"), "Algo foi destruído nas terras de %s. Conserte (precisa de material)." % nome_r,
					[{"tipo": "reparar", "construcao": str(cons.def.get("id", "")), "qtd": qtd, "texto": "Consertar %d peças de %s" % [qtd, cons.def.get("nome", "")]}],
					{"ouro": 15 * qtd, "reputacao": 10.0 + qtd}, cons.global_position)
				break
	# justiça: o procurado de maior recompensa
	var pior := ""
	var mais := 0
	for pid: String in soc.procurados:
		var pr: Dictionary = soc.procurados[pid]
		if str(pr.get("situacao", "")) == "procurado" and str(pr.get("reino", "")) == r and int(pr.get("recompensa", 0)) > mais:
			mais = int(pr["recompensa"])
			pior = pid
	if pior != "":
		var prp: Dictionary = soc.procurados[pior]
		mk.call("procurado", "Procura-se: %s" % prp.get("nome", ""), "%s fez mal ao reino. A recompensa é de %d de ouro." % [prp.get("nome", ""), mais],
			[{"tipo": "derrotar", "alvo": pior, "qtd": 1, "texto": "Derrotar %s" % prp.get("nome", "")}], {"reputacao": 15.0}, Eventos._vec(prp.get("ultima_posicao", [0, 0, 0])))
	# domínio: guerra
	for g: Dictionary in soc.guerras:
		if str(g.get("a", "")) == r or str(g.get("b", "")) == r:
			var outro := str(g["b"] if str(g.get("a", "")) == r else g["a"])
			mk.call("guerra", "Frente contra %s" % soc.reinos.get(outro, {}).get("nome", outro), "%s está em guerra. Derrote soldados do inimigo." % nome_r,
				[{"tipo": "derrotar", "alvo": "reino:" + outro, "qtd": 3, "texto": "Derrotar 3 soldados de %s" % soc.reinos.get(outro, {}).get("nome", outro)}], {"ouro": 80, "reputacao": 25.0, "renome": 30.0})
			break
	# expansão: terra sem reino perto
	for reg: Dictionary in Registro.todos("regioes"):
		if str(soc.regioes_reino.get(str(reg["id"]), str(reg.get("reino", "")))) == "" and not soc.regioes_destruidas.has(str(reg["id"])):
			mk.call("expansao", "Terras de %s" % reg.get("nome", "ninguém"), "%s quer saber como são as terras sem dono. Vá até lá e volte com notícias." % nome_r,
				[{"tipo": "alcancar", "regiao": str(reg["id"])}], {"ouro": 25, "reputacao": 10.0}, Economia._centro(reg))
			break
	return out.slice(0, 3)


# ---------------------------------------------------------------- ameaça grande

## A ameaça grande (Registro "ameacas"): capítulos com missão e evento. Começa
## quando o criador liga uma; cada capítulo começa quando a missão do anterior
## termina. Sem ameaça escrita, nada acontece.
static func ameaca_conferir() -> void:
	var a: Dictionary = Missoes.ameaca
	if str(a.get("id", "")) == "":
		for d: Dictionary in Registro.todos("ameacas"):
			if bool(d.get("ativa", false)) and not (Missoes.ameaca_vencidas as Array).has(str(d["id"])) and not (d.get("capitulos", []) as Array).is_empty():
				Missoes.ameaca = {"id": str(d["id"]), "capitulo": -1}
				_proximo_capitulo()
				return
		return
	var d2 := Registro.obter("ameacas", str(a["id"]))
	var caps: Array = d2.get("capitulos", [])
	var i := int(a.get("capitulo", -1))
	if i < 0 or i >= caps.size():
		return
	var mis := str(caps[i].get("missao", ""))
	if mis == "" or Missoes.estado_de_modelo(mis) in ["feita", "falhou"]:
		_proximo_capitulo()


static func _proximo_capitulo() -> void:
	var a: Dictionary = Missoes.ameaca
	var d := Registro.obter("ameacas", str(a.get("id", "")))
	var caps: Array = d.get("capitulos", [])
	var i := int(a.get("capitulo", -1)) + 1
	if i >= caps.size():
		Cronica.registrar("ameaca", "A ameaça acabou: %s." % d.get("nome", ""), [], "", "mundo")
		Barramento.emitir("ameaca_vencida", {"ameaca": str(a.get("id", ""))})
		(Missoes.ameaca_vencidas as Array).append(str(a.get("id", "")))
		Missoes.ameaca = {}
		return
	a["capitulo"] = i
	var cap: Dictionary = caps[i]
	Cronica.registrar("ameaca", "%s — %s" % [d.get("nome", ""), cap.get("titulo", "Capítulo %d" % (i + 1))], [], "", "mundo")
	Barramento.emitir("ameaca_capitulo", {"ameaca": str(d.get("id", "")), "capitulo": i, "titulo": str(cap.get("titulo", ""))})
	if str(cap.get("missao", "")) != "":
		var mid := Missoes.dar_modelo(str(cap["missao"]), "ameaca")
		if mid != "":
			Missoes.rastrear(mid)
	if str(cap.get("evento", "")) != "" and Registro.existe("eventos", str(cap["evento"])):
		Eventos.enfileirar(Registro.obter("eventos", str(cap["evento"])), {"forcar": true})


static func ameaca_texto() -> Dictionary:
	var a: Dictionary = Missoes.ameaca
	if str(a.get("id", "")) == "":
		return {}
	var d := Registro.obter("ameacas", str(a["id"]))
	var caps: Array = d.get("capitulos", [])
	var i := int(a.get("capitulo", 0))
	if i < 0 or i >= caps.size():
		return {}
	return {"nome": str(d.get("nome", "")), "capitulo": i + 1, "de": caps.size(), "titulo": str(caps[i].get("titulo", "")), "texto": str(caps[i].get("texto", ""))}


# ---------------------------------------------------------------- legado

## O que fica depois da morte: a ordem (com quem assumiu), as construções de
## pé, os títulos, o trono, quem seguia o personagem.
static func legado(f: Dictionary, soc: Sociedade) -> Array:
	var r: Array = []
	var fid := str(f.get("id", ""))
	if soc:
		for fa: Dictionary in soc.faccoes.values():
			if str(fa.get("fundador", fa.get("lider", ""))) == fid or str(fa.get("lider", "")) == fid:
				r.append("%s, com %d membros" % [fa.get("nome", ""), (fa.get("membros", {}) as Dictionary).size()])
		for rid: String in soc.reinos:
			if str(soc.reinos[rid].get("governante", "")) == fid:
				r.append("O trono de %s" % soc.reinos[rid].get("nome", rid))
	var cons := Registro.todos("construcoes").filter(func(d: Dictionary) -> bool: return str(d.get("dono", "")) == fid)
	if not cons.is_empty():
		r.append("%d construções de pé" % cons.size())
	for t: String in f.get("titulos", []):
		r.append("O título de %s" % Registro.obter("titulos", t).get("nome", t))
	if soc and soc.mundo and soc.mundo.populacao:
		var seguiam := soc.mundo.populacao.registros.values().filter(func(o: Dictionary) -> bool: return str(o.get("companheiro_de", "")) == fid and str(o.get("estado", "")) != "morto")
		for o2: Dictionary in seguiam:
			r.append("%s, que seguia você" % o2.get("nome", ""))
	if (f.get("campeoes_vencidos", []) as Array).size() > 0:
		r.append("%d campeões vencidos" % (f["campeoes_vencidos"] as Array).size())
	return r


## Quando morre: a ordem passa adiante e o trono fica vago (a crônica conta).
static func ao_morrer_jogador(f: Dictionary, soc: Sociedade) -> Array:
	var leg := legado(f, soc)
	var fid := str(f.get("id", ""))
	for rid: String in soc.reinos:
		if str(soc.reinos[rid].get("governante", "")) == fid:
			soc.reinos[rid]["governante"] = ""
			Cronica.registrar("trono", "O trono de %s ficou vago." % soc.reinos[rid].get("nome", rid), [fid], "", "reino")
	# a ordem passa adiante pela morte (Sociedade.figura_morreu, no evento "morte")
	return leg


## Para o HUD quando nenhuma missão está sendo seguida: a ambição e o próximo passo.
func como_missao() -> Dictionary:
	if jogador == null or Sociedade.atual == null:
		return {}
	var amb := ambicao(jogador.ficha, Sociedade.atual, -1.0)
	if str(amb.get("id", "")) == "" or bool(amb.get("feito", false)):
		return {}
	var objs: Array = []
	for p: Dictionary in amb["passos"]:
		var t := str(p["texto"])
		if p.has("total") and int(p["total"]) > 0:
			t += " (%d/%d)" % [int(p.get("atual", 0)), int(p["total"])]
		objs.append({"texto": t, "feito": bool(p.get("feito", false))})
	return {"id": "", "titulo": str(amb["nome"]), "objetivos": objs}
