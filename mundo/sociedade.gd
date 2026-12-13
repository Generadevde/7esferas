class_name Sociedade
extends Node
## A sociedade, leve (regra do criador: só o bastante para as coisas
## acontecerem). Cada reino simula tesouro, comida, exército, população,
## ânimo e relações, uma vez por dia do mundo; tudo editável (dados/reinos).
## Crimes surgem das ações (de NPC e do jogador, iguais), com testemunhas: sem
## testemunha ninguém sabe quem foi. Quem é visto vira procurado no reino do
## lugar, com recompensa (paga uma vez só), última posição conhecida (não a
## real), perdão pela multa. Guardas caçam procurados. Bandidos saem da
## própria população; grupos montam acampamento.

const RAIO_TESTEMUNHA := 25.0

static var atual: Sociedade

var mundo: Mundo
var reinos := {}            # id -> números do reino (estado do jogo)
var procurados := {}        # pessoa_id -> {nome, reino, crimes [...], recompensa, perigo, ultima_posicao, situacao, pago}
var acampamentos: Array = []  # {id, pos, grupo}
var faccoes := {}           # id -> facção (pessoas/faccoes.gd)
var guerras: Array = []        # {a, b, desde}
var tratados: Array = []       # {tipo, a, b, desde, ate} (mundo/diplomacia.gd)
var regioes_reino := {}        # região conquistada -> reino novo
var regioes_destruidas := {}   # região -> dia em que foi destruída
var _desabou := {}             # região -> desabamentos hoje
var _dia := -1
var _crimes_recentes := {}  # "autor|crime|vitima" -> tempo


func _init() -> void:
	name = "Sociedade"


func _ready() -> void:
	atual = self
	for r: Dictionary in Registro.todos("reinos"):
		reinos[str(r["id"])] = r.duplicate(true)
	var e: Dictionary = Projeto.estado.get("sociedade", {})
	for id: String in (e.get("reinos", {}) as Dictionary):
		if reinos.has(id):
			for k: String in e["reinos"][id]:
				reinos[id][k] = e["reinos"][id][k]
	procurados = (e.get("procurados", {}) as Dictionary).duplicate(true)
	acampamentos = (e.get("acampamentos", []) as Array).duplicate(true)
	faccoes = (e.get("faccoes", {}) as Dictionary).duplicate(true)
	guerras = (e.get("guerras", []) as Array).duplicate(true)
	tratados = (e.get("tratados", []) as Array).duplicate(true)
	regioes_reino = (e.get("regioes_reino", {}) as Dictionary).duplicate(true)
	regioes_destruidas = (e.get("regioes_destruidas", {}) as Dictionary).duplicate(true)
	for a: Dictionary in acampamentos:
		_montar_acampamento(a)
	_dia = int(e.get("dia", Relogio.dia()))
	Projeto.coletor("sociedade", estado)
	Barramento.ouvir("morte", _ao_morrer)
	Barramento.ouvir("derrota", _ao_derrota)
	# a personalidade muda com o que cada um vive
	if get_node_or_null("Vivencia") == null:
		add_child(Vivencia.new())
	# batalhas de verdade perto do jogador (guerra) e caravanas entre povoados
	if get_node_or_null("Batalhas") == null:
		add_child(Batalhas.new(self))
	if get_node_or_null("Caravanas") == null:
		add_child(Caravanas.new(self))
	Barramento.ouvir("construcao_desabou", _ao_desabar)
	Relogio.dia_mudou.connect(_novo_dia)


func _exit_tree() -> void:
	Barramento.parar("morte", _ao_morrer)
	Barramento.parar("derrota", _ao_derrota)
	Barramento.parar("construcao_desabou", _ao_desabar)
	if atual == self:
		atual = null


func estado() -> Dictionary:
	var rs := {}
	for id: String in reinos:
		var r: Dictionary = reinos[id]
		rs[id] = {}
		for k: String in ["tesouro", "comida", "exercito", "populacao", "animo", "relacoes", "governante", "campeao", "campeoes"]:
			if r.has(k):
				rs[id][k] = r[k]
	return {"reinos": rs, "procurados": procurados, "acampamentos": acampamentos, "faccoes": faccoes, "dia": _dia,
		"guerras": guerras, "tratados": tratados, "regioes_reino": regioes_reino, "regioes_destruidas": regioes_destruidas}


# ---------------------------------------------------------------- reinos

## Reino de um lugar: o da região (campo "reino" no editor de mundo) ou nenhum.
func reino_em(p: Vector3) -> String:
	if mundo == null:
		return ""
	var reg := mundo.regiao_em(p)
	var rid := str(reg.get("id", ""))
	if regioes_reino.has(rid):
		return str(regioes_reino[rid])
	return str(reg.get("reino", ""))


func _novo_dia(_d: int) -> void:
	var hoje := Relogio.dia()
	var dias := clampi(hoje - _dia, 0, 30)
	_dia = hoje
	for k in dias:
		for id: String in reinos:
			simular_dia(reinos[id])
	_bandidos_do_dia()
	juntar_soltos()
	consertos_do_dia()
	conflitos_distantes()
	cacadas_distantes()
	_tensoes_e_guerras()
	var rng_d := RandomNumberGenerator.new()
	rng_d.randomize()
	Diplomacia.dia(self, rng_d)
	_desabou.clear()
	if mundo and mundo.populacao:
		var rng := RandomNumberGenerator.new()
		rng.randomize()
		VidaMundo.dia(self, mundo.populacao.registros, rng)
		# gerações (casais, filhos, velhice), mestres e discípulos, desafios
		Geracoes.dia(self, mundo.populacao.registros, rng)
		var fichas_d := fichas_todas()
		Discipulos.dia(fichas_d, mundo.populacao.vivos, rng)
		Desafio.dia(self, fichas_d, mundo.populacao.vivos, rng)
		Traicao.dia(self, fichas_d, mundo.populacao.vivos, rng)
	if is_inside_tree():
		Economia.fim_dos_contratos(get_tree())
	var fichas := fichas_todas()
	for fid: String in faccoes:
		Faccoes.dia(faccoes[fid], fichas)
	_faccoes_dos_npcs(fichas)
	recrutamento(fichas)
	Diplomacia.faccoes_dia(self, fichas, rng_d)


## Fichas de todo mundo que existe (registros longe, pessoas perto, jogador).
func fichas_todas() -> Dictionary:
	var r := {}
	if mundo and mundo.populacao:
		for id: String in mundo.populacao.registros:
			r[id] = mundo.populacao.registros[id]
	# fora da árvore (troca de cena no meio do dia): só os registros
	var arvore := get_tree() if is_inside_tree() else null
	for n: Node in (arvore.get_nodes_in_group("pessoas") if arvore else []):
		var p := n as Pessoa
		if p.eh_bicho():
			continue
		r[str(p.ficha.get("id", ""))] = p.ficha
	return r


## NPCs ambiciosos e conhecidos fundam a própria organização; bandos de 3+ viram facção.
func _faccoes_dos_npcs(fichas: Dictionary) -> void:
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	for id: String in fichas:
		var f: Dictionary = fichas[id]
		if str(f.get("faccao", "")) != "" or str(f.get("estado", "")) == "morto" or bool(f.get("eh_jogador", false)):
			continue
		var p: Dictionary = f.get("personalidade", {})
		if float(p.get("ambicao", 0.0)) > 0.85 and float(f.get("renome", 0.0)) >= 200.0 and rng.randf() < 0.1:
			var tipo := "Bando" if bool(f.get("fora_da_lei", false)) else ("Ordem" if float(p.get("curiosidade", 0.5)) > 0.5 else "Companhia")
			var fa := Faccoes.fundar(f, "%s de %s" % [tipo, f.get("nome", "")], tipo)
			fa["tesouro"] = Inventario.ouro(f)
			f["ouro"] = 0
			# chama os amigos
			for oid: String in (f.get("relacoes", {}) as Dictionary):
				if fichas.has(oid) and Relacoes.afinidade_f(f, oid) >= 40.0:
					Faccoes.recrutar(fichas[oid], fa, f)
	# bandos de 3 ou mais viram facção
	var bandos := {}
	for id2: String in fichas:
		var g := str((fichas[id2] as Dictionary).get("grupo", ""))
		if g.begins_with("bando") and str((fichas[id2] as Dictionary).get("faccao", "")) == "":
			if not bandos.has(g):
				bandos[g] = []
			(bandos[g] as Array).append(id2)
	for g2: String in bandos:
		if (bandos[g2] as Array).size() >= 3:
			var chefe: Dictionary = fichas[bandos[g2][0]]
			var fb := Faccoes.fundar(chefe, "Bando de %s" % chefe.get("nome", ""), "Bando")
			for oid2: String in (bandos[g2] as Array).slice(1):
				var m: Dictionary = fichas[oid2]
				fb["membros"][oid2] = "Membro"
				fb["lealdade"][oid2] = 0.7
				m["faccao"] = fb["id"]


## Facções com líder NPC chamam gente: uma tentativa por dia, entre quem mora
## perto do líder ou gosta dele (a vontade de cada um decide).
func recrutamento(fichas: Dictionary, rng: RandomNumberGenerator = null) -> Array:
	var r: Array = []
	if rng == null:
		rng = RandomNumberGenerator.new()
		rng.randomize()
	for fid: String in faccoes:
		var fa: Dictionary = faccoes[fid]
		var lider: Dictionary = fichas.get(str(fa.get("lider", "")), {})
		if lider.is_empty() or bool(lider.get("eh_jogador", false)) or str(fa.get("lider", "")) == "jogador" or str(lider.get("estado", "")) == "morto":
			continue
		if int(fa.get("dia_recrutou", -1)) >= Relogio.dia() or (fa["membros"] as Dictionary).size() >= 30:
			continue
		fa["dia_recrutou"] = Relogio.dia()
		var lp: Array = lider.get("posicao", [0, 0, 0])
		var candidatos: Array = []
		for id: String in fichas:
			var f: Dictionary = fichas[id]
			if str(f.get("faccao", "")) != "" or str(f.get("estado", "")) == "morto" or bool(f.get("eh_jogador", false)) or Idade.anos(f) < 16.0:
				continue
			if bool(f.get("fora_da_lei", false)) != (str(fa.get("tipo", "")) == "Bando"):
				continue
			var fp: Array = f.get("posicao", [0, 0, 0])
			if Vector2(float(fp[0]) - float(lp[0]), float(fp[2]) - float(lp[2])).length() < 300.0 or Relacoes.afinidade_f(f, str(fa["lider"])) >= 30.0:
				candidatos.append(f)
		if candidatos.is_empty() or rng.randf() > 0.6:
			continue
		candidatos.sort_custom(func(x: Dictionary, y: Dictionary) -> bool: return float(Faccoes.vontade(x, fa, lider)[0]) > float(Faccoes.vontade(y, fa, lider)[0]))
		var alvo: Dictionary = candidatos[0]
		if Faccoes.recrutar(alvo, fa, lider) == "":
			Cronica.registrar("faccao", "%s entrou para %s." % [alvo.get("nome", ""), fa.get("nome", "")], [str(alvo.get("id", "")), str(fa["lider"])], "", "local")
			r.append(str(alvo.get("id", "")))
	return r


## Quem era importante (líder de facção, mestre, famoso, comandante) morreu:
## sucessão na facção, o reino sente, quem gostava jura vingança e, se o
## assassino é de outro reino, a tensão entre os dois sobe muito.
func figura_morreu(alvo_id: String, autor_id: String) -> Dictionary:
	var fichas := fichas_todas()
	var f: Dictionary = fichas.get(alvo_id, {})
	if f.is_empty():
		var vp := MarcasPessoa.achar_pessoa(alvo_id)
		if vp:
			f = vp.ficha
	if f.is_empty():
		return {}
	var lidera := ""
	for fid: String in faccoes:
		if str(faccoes[fid].get("lider", "")) == alvo_id:
			lidera = fid
	var importante := lidera != "" or bool(f.get("mestre", false)) or float(f.get("renome", 0.0)) >= 300.0 or str(f.get("cargo", "")) != ""
	if not importante:
		return {}
	var res := {"sucessor": "", "faccao": lidera, "reino": str(f.get("reino", ""))}
	var nome := str(f.get("nome", ""))
	if lidera != "":
		var fa: Dictionary = faccoes[lidera]
		(fa["membros"] as Dictionary).erase(alvo_id)
		var melhor := ""
		var nota := -1.0
		for mid: String in (fa["membros"] as Dictionary):
			var m: Dictionary = fichas.get(mid, {})
			if m.is_empty() or str(m.get("estado", "")) == "morto":
				continue
			var n := float(fa["lealdade"].get(mid, 0.5)) + float(m.get("renome", 0.0)) / 500.0 + float((m.get("personalidade", {}) as Dictionary).get("ambicao", 0.5)) * 0.5
			if n > nota:
				nota = n
				melhor = mid
		if melhor == "":
			Cronica.registrar("faccao", "%s acabou com a morte de %s." % [fa.get("nome", ""), nome], [alvo_id], "", "regiao")
			faccoes.erase(lidera)
		else:
			fa["lider"] = melhor
			fa["membros"][melhor] = "Líder"
			for mid2: String in (fa["lealdade"] as Dictionary).keys():
				fa["lealdade"][mid2] = float(fa["lealdade"][mid2]) - 0.15     # crise na troca
			res["sucessor"] = melhor
			Cronica.registrar("faccao", "%s assumiu %s depois da morte de %s." % [fichas[melhor].get("nome", ""), fa.get("nome", ""), nome], [melhor, alvo_id], "", "regiao")
	var reino := str(f.get("reino", ""))
	if reinos.has(reino):
		reinos[reino]["animo"] = clampf(float(reinos[reino]["animo"]) - 0.06, 0.0, 1.0)
	var autor: Dictionary = fichas.get(autor_id, {})
	if not autor.is_empty() and reino != "":
		var reino_autor := str(autor.get("reino", autor.get("cultura", "")))
		if reino_autor != reino:
			incidente(reino, reino_autor, 12.0)
	if mundo and mundo.populacao and autor_id != "":
		VidaMundo.vinganca(mundo.populacao.registros, alvo_id, autor_id)
	Cronica.registrar("morte_importante", "A morte de %s abalou %s." % [nome, str(reinos.get(reino, {}).get("nome", "o reino")) if reinos.has(reino) else "quem o conhecia"],
		[alvo_id], "", "reino")
	Barramento.emitir("morte_importante", {"alvo": alvo_id, "origem": autor_id, "nome": nome, "faccao": lidera, "sucessor": res["sucessor"], "reino": reino})
	return res


## Um dia de um reino: produz e come, cobra imposto, paga o exército,
## a população cresce (ou míngua) e o ânimo segue a comida e o dinheiro.
static func simular_dia(r: Dictionary) -> void:
	var pop := float(r.get("populacao", 1000))
	var exe := float(r.get("exercito", 100))
	var producao := pop * 0.011 * (0.6 + float(r.get("animo", 0.5)) * 0.6)
	var consumo := (pop + exe) * 0.01
	r["comida"] = maxf(0.0, float(r.get("comida", 0)) + producao - consumo)
	r["tesouro"] = float(r.get("tesouro", 0)) + pop * float(r.get("imposto", 0.08)) * 0.05 - exe * 0.5
	var fome := float(r["comida"]) <= 0.0
	var quebrado := float(r["tesouro"]) < 0.0
	if quebrado:
		r["exercito"] = maxf(0.0, exe * 0.995)
		r["tesouro"] = 0.0
	var alvo_animo := 0.7 - (0.35 if fome else 0.0) - (0.15 if quebrado else 0.0) - float(r.get("imposto", 0.08)) * 0.8
	r["animo"] = snappedf(lerpf(float(r.get("animo", 0.5)), clampf(alvo_animo, 0.0, 1.0), 0.05), 0.001)
	r["populacao"] = snappedf(maxf(0.0, pop * (1.0 + (0.0003 if not fome else -0.002))), 1.0)
	for o: String in (r.get("relacoes", {}) as Dictionary):
		r["relacoes"][o] = snappedf(move_toward(float(r["relacoes"][o]), 0.0, 0.05), 0.01)


# ---------------------------------------------------------------- crimes

## Alguém fez algo que pode ser crime. Testemunhas decidem se o autor fica conhecido.
func crime(autor: Pessoa, tipo: String, onde: Vector3, vitima: Pessoa = null) -> Dictionary:
	if autor == null or not Registro.existe("crimes", tipo):
		return {}
	var reino := reino_em(onde)
	if reino == "" or not reinos.has(reino) or not bool((reinos[reino].get("leis", {}) as Dictionary).get(tipo, true)):
		return {}
	# quem governa o reino está acima das leis dele
	if str(reinos[reino].get("governante", "-")) == str(autor.ficha.get("id", "")):
		return {}
	var chave := "%s|%s|%s" % [autor.get_instance_id(), tipo, vitima.get_instance_id() if vitima else 0]
	var agora := Time.get_ticks_msec()
	if agora - int(_crimes_recentes.get(chave, -999999)) < 30000:
		return {}
	_crimes_recentes[chave] = agora
	var c := Registro.obter("crimes", tipo)
	var aid := Relacoes._id_de(autor)
	var nome := str(autor.ficha.get("nome", ""))
	# testemunhas: quem está perto e não é cúmplice; a vítima viva também conta
	var viram: Array = []
	for n: Node in get_tree().get_nodes_in_group("pessoas"):
		var t := n as Pessoa
		if t == autor or not t.viva() or t.eh_bicho() or t.global_position.distance_to(onde) > RAIO_TESTEMUNHA:
			continue
		if Relacoes.lider(t) == autor or (str(t.ficha.get("grupo", "")) != "" and t.ficha.get("grupo") == autor.ficha.get("grupo")):
			continue
		viram.append(t)
	var texto := "%s: %s%s." % [str(c.get("nome", tipo)), nome if not viram.is_empty() else "alguém", (" contra " + str(vitima.ficha.get("nome", ""))) if vitima else ""]
	var e := Cronica.registrar("crime", texto, [aid] if not viram.is_empty() else [], mundo.nome_lugar(onde) if mundo else "", "regiao",
		{"crime": tipo, "reino": reino, "conhecido": not viram.is_empty(), "posicao": onde})
	GeradorPessoas.marcar_traco(autor.ficha, "honestidade", -0.02)
	if viram.is_empty():
		return {"conhecido": false}
	for t2: Pessoa in viram:
		Relacoes.mudar_afinidade(t2, autor, -10.0 * float(c.get("gravidade", 1)))
	Renome.mudar_reputacao(autor.ficha, reino, -20.0 * float(c.get("gravidade", 1)))
	incidente(reino, str(autor.ficha.get("reino", autor.ficha.get("cultura", ""))), 1.5 * float(c.get("gravidade", 1)))
	Renome.ganhar(autor.ficha, 15.0 * float(c.get("gravidade", 1)), "crime")
	var pr: Dictionary = procurados.get(aid, {"nome": nome, "esfera": str(autor.ficha.get("esfera", "")), "reino": reino, "crimes": [], "recompensa": 0,
		"perigo": int(autor.ficha.get("nivel", 1)), "situacao": "procurado", "pago": false, "faccao": str(autor.ficha.get("faccao", ""))})
	(pr["crimes"] as Array).append({"crime": tipo, "dia": Relogio.dia(), "evento": e.get("id", "")})
	pr["recompensa"] = int(pr["recompensa"]) + int(c.get("recompensa", 20))
	pr["multa"] = int(pr.get("multa", 0)) + int(c.get("multa", 20))
	pr["ultima_posicao"] = [onde.x, onde.y, onde.z]
	pr["situacao"] = "procurado"
	pr["pago"] = false
	pr["nivel_procura"] = clampi((pr["crimes"] as Array).reduce(func(acc: int, x: Dictionary) -> int: return acc + int(Registro.obter("crimes", str(x["crime"])).get("gravidade", 1)), 0), 1, 5)
	procurados[aid] = pr
	Barramento.emitir("procurado", {"alvo": aid, "reino": reino, "crime": tipo, "recompensa": pr["recompensa"]})
	# guardas por perto vão atrás
	for t3: Pessoa in viram:
		if str(t3.ficha.get("profissao", "")) == "guarda":
			Relacoes.tornar_hostis(t3, autor)
	return {"conhecido": true, "testemunhas": viram.size()}


## Crime de quem está longe (só registro): mesma ficha de procurado, sem corpo.
func crime_registro(f: Dictionary, tipo: String, onde: Vector3, e := {}) -> void:
	var reino := reino_em(onde)
	if reino == "" or not reinos.has(reino) or not Registro.existe("crimes", tipo):
		return
	var c := Registro.obter("crimes", tipo)
	var aid := str(f.get("id", ""))
	var pr: Dictionary = procurados.get(aid, {"nome": str(f.get("nome", "")), "esfera": str(f.get("esfera", "")), "reino": reino, "crimes": [], "recompensa": 0,
		"perigo": int(f.get("nivel", 1)), "situacao": "procurado", "pago": false, "faccao": str(f.get("faccao", ""))})
	(pr["crimes"] as Array).append({"crime": tipo, "dia": Relogio.dia(), "evento": e.get("id", "")})
	pr["recompensa"] = int(pr["recompensa"]) + int(c.get("recompensa", 20))
	pr["multa"] = int(pr.get("multa", 0)) + int(c.get("multa", 20))
	pr["ultima_posicao"] = [onde.x, onde.y, onde.z]
	pr["situacao"] = "procurado"
	pr["pago"] = false
	pr["nivel_procura"] = clampi((pr["crimes"] as Array).reduce(func(acc: int, x: Dictionary) -> int: return acc + int(Registro.obter("crimes", str(x["crime"])).get("gravidade", 1)), 0), 1, 5)
	procurados[aid] = pr
	Renome.mudar_reputacao(f, reino, -20.0 * float(c.get("gravidade", 1)))
	Barramento.emitir("procurado", {"alvo": aid, "reino": reino, "crime": tipo, "recompensa": pr["recompensa"], "longe": true})


## Vale a pena ir atrás? Coragem e ganância contra o perigo do procurado.
static func vale_cacar(cacador: Dictionary, alvo: Dictionary) -> bool:
	var p: Dictionary = cacador.get("personalidade", {})
	var eu := pontos_ficha(cacador) * (0.6 + float(p.get("coragem", 0.5)) * 0.8)
	return eu >= pontos_ficha(alvo) * 0.7


## Caçadores de recompensa longe do jogador: procuram quem está sendo
## procurado perto de onde foi visto e a luta é por cálculo. Uma vez só por
## procurado (a recompensa é paga uma vez).
func cacadas_distantes(rng: RandomNumberGenerator = null, forcar := false) -> Array:
	var r: Array = []
	if mundo == null or mundo.populacao == null:
		return r
	if rng == null:
		rng = RandomNumberGenerator.new()
		rng.randomize()
	var regs: Dictionary = mundo.populacao.registros
	for aid: String in procurados.keys():
		var pr: Dictionary = procurados[aid]
		if str(pr.get("situacao", "")) != "procurado" or bool(pr.get("pago", false)) or not regs.has(aid) or mundo.populacao.vivos.has(aid):
			continue
		var alvo: Dictionary = regs[aid]
		if str(alvo.get("estado", "")) == "morto":
			continue
		var up: Array = pr.get("ultima_posicao", alvo.get("posicao", [0, 0, 0]))
		var onde := Vector3(float(up[0]), float(up[1]), float(up[2]))
		var melhor: Dictionary = {}
		var melhor_d := 1e9
		for cid: String in regs:
			var c: Dictionary = regs[cid]
			if not bool(c.get("cacador", false)) or cid == aid or str(c.get("estado", "")) == "morto" or bool(c.get("fora_da_lei", false)) or mundo.populacao.vivos.has(cid):
				continue
			if str(c.get("grupo", "")) != "" and c.get("grupo") == alvo.get("grupo"):
				continue
			var q: Array = c.get("posicao", [0, 0, 0])
			var d := Vector2(float(q[0]) - onde.x, float(q[2]) - onde.z).length()
			if d < 1500.0 and d < melhor_d and int(pr.get("recompensa", 0)) >= 20 and vale_cacar(c, alvo):
				melhor = c
				melhor_d = d
		if melhor.is_empty():
			continue
		if not forcar and rng.randf() > 0.3:
			continue
		r.append(_resolver_cacada(melhor, alvo, pr, onde, rng))
	return r


func _resolver_cacada(c: Dictionary, alvo: Dictionary, pr: Dictionary, onde: Vector3, rng: RandomNumberGenerator) -> Dictionary:
	var pc := pontos_ficha(c)
	var pa := pontos_ficha(alvo)
	var venceu := rng.randf() < pc / maxf(pc + pa, 1.0)
	var cid := str(c.get("id", ""))
	var aid := str(alvo.get("id", ""))
	c["posicao"] = [onde.x, onde.y, onde.z]
	var texto := ""
	if venceu:
		var matou := rng.randf() < float((c.get("personalidade", {}) as Dictionary).get("crueldade", 0.25))
		pr["pago"] = true
		pr["situacao"] = "morto" if matou else "capturado"
		if matou:
			alvo["estado"] = "morto"
			Barramento.emitir("morte", {"alvo": aid, "origem": cid, "nome": str(alvo.get("nome", "")), "posicao": onde, "longe": true})
		else:
			alvo["preso"] = true
			alvo["fora_da_lei"] = false
			alvo.erase("grupo")
		Inventario.mudar_ouro(c, int(pr.get("recompensa", 0)))
		Renome.ganhar(c, 20.0 + float(pr.get("perigo", 1)) * 5.0, "recompensa")
		_vitoria_longe(c, alvo)
		texto = "%s %s %s e recebeu a recompensa." % [c.get("nome", ""), "acabou com" if matou else "capturou", alvo.get("nome", "")]
		Barramento.emitir("recompensa_paga", {"alvo": aid, "quem": cid, "ouro": pr.get("recompensa", 0), "longe": true})
	else:
		var morreu := rng.randf() < 0.35
		if morreu:
			c["estado"] = "morto"
			Barramento.emitir("morte", {"alvo": cid, "origem": aid, "nome": str(c.get("nome", "")), "posicao": onde, "longe": true})
		texto = "%s foi atrás de %s e %s." % [c.get("nome", ""), alvo.get("nome", ""), "morreu" if morreu else "voltou ferido"]
		_vitoria_longe(alvo, c)
	Cronica.registrar("recompensa", texto, [cid, aid], mundo.nome_lugar(onde) if mundo else "", "regiao", {"longe": true})
	return {"venceu": venceu, "texto": texto}


## Uma vitória longe do jogador: renome e o feito de duelos (pode dar título);
## quem perde zera a sequência.
static func _vitoria_longe(vencedor: Dictionary, perdedor: Dictionary) -> void:
	var nv := float(perdedor.get("nivel", 1))
	var meu := float(vencedor.get("nivel", 1))
	Renome.ganhar(vencedor, nv * 8.0 * (0.2 if nv < meu - 3.0 else 1.0), "vitoria")
	if nv >= meu - 1.0:
		Renome.feito(vencedor, "duelos_sem_derrota")
	var fs: Dictionary = perdedor.get("feitos", {})
	fs["duelos_sem_derrota"] = 0
	perdedor["feitos"] = fs


func procurado_id(id: String) -> Dictionary:
	var pr: Dictionary = procurados.get(id, {})
	return pr if str(pr.get("situacao", "")) == "procurado" else {}


func procurado(p: Pessoa) -> Dictionary:
	var pr: Dictionary = procurados.get(Relacoes._id_de(p), {})
	return pr if str(pr.get("situacao", "")) == "procurado" else {}


## O procurado é visto: atualiza a última posição conhecida.
func visto(p: Pessoa) -> void:
	var pr := procurado(p)
	if not pr.is_empty():
		pr["ultima_posicao"] = [p.global_position.x, p.global_position.y, p.global_position.z]


## Pagar a multa a um guarda do reino: perdoado.
func pagar_multa(p: Pessoa) -> String:
	var pr := procurado(p)
	if pr.is_empty():
		return "Você não está sendo procurado."
	var m := int(pr.get("multa", 0))
	if not Inventario.mudar_ouro(p.ficha, -m):
		return "A multa é de %d de ouro e você não tem." % m
	pr["situacao"] = "perdoado"
	Renome.mudar_reputacao(p.ficha, str(pr.get("reino", "")), 10.0)
	if reinos.has(str(pr.get("reino", ""))):
		reinos[str(pr["reino"])]["tesouro"] = float(reinos[str(pr["reino"])]["tesouro"]) + m
	for n: Node in get_tree().get_nodes_in_group("pessoas"):
		var g := n as Pessoa
		if str(g.ficha.get("profissao", "")) == "guarda":
			(g.ficha.get("hostis", []) as Array).erase(Relacoes._id_de(p))
	return "Multa paga (%d de ouro). Você não é mais procurado." % m


## Recompensa: quem derrota ou mata um procurado recebe, uma vez só.
func _recompensar(alvo_id: String, quem_id: String, como: String) -> void:
	var pr: Dictionary = procurados.get(alvo_id, {})
	if pr.is_empty() or str(pr.get("situacao", "")) != "procurado" or bool(pr.get("pago", false)):
		return
	var quem := MarcasPessoa.achar_pessoa(quem_id)
	if quem == null or not procurado(quem).is_empty():
		return
	pr["pago"] = true
	pr["situacao"] = "capturado" if como == "derrota" else "morto"
	Inventario.mudar_ouro(quem.ficha, int(pr.get("recompensa", 0)))
	Renome.ganhar(quem.ficha, 20.0 + float(pr.get("perigo", 1)) * 5.0, "recompensa")
	Barramento.emitir("recompensa_paga", {"alvo": alvo_id, "quem": quem_id, "ouro": pr.get("recompensa", 0)})
	Cronica.registrar("recompensa", "%s %s %s e recebeu a recompensa." % [quem.ficha.get("nome", ""), "capturou" if como == "derrota" else "acabou com", pr.get("nome", "")],
		[quem_id, alvo_id], "", "regiao")


func _ao_morrer(d: Dictionary) -> void:
	_recompensar(str(d.get("alvo", "")), str(d.get("origem", "")), "morte")
	# herança de quem está nos registros (gente, não bicho nem invocado)
	if not bool(d.get("bicho", false)) and mundo and mundo.populacao:
		var aid := str(d.get("alvo", ""))
		var fm: Dictionary = mundo.populacao.registros.get(aid, {})
		var corpo := MarcasPessoa.achar_pessoa(aid)
		if corpo and not corpo.eh_jogador:
			fm = corpo.ficha
		if not fm.is_empty() and not bool(fm.get("invocado", false)) and aid != "jogador" and not bool(fm.get("herdado", false)):
			fm["herdado"] = true
			Geracoes.heranca(self, fm, corpo != null)
	if not bool(d.get("bicho", false)):
		figura_morreu(str(d.get("alvo", "")), str(d.get("origem", "")))
	if not bool(d.get("bicho", false)) and mundo and mundo.populacao and str(d.get("origem", "")) != "":
		VidaMundo.vinganca(mundo.populacao.registros, str(d.get("alvo", "")), str(d.get("origem", "")))
	# matar quem não era inimigo é assassinato
	var vitima := MarcasPessoa.achar_pessoa(str(d.get("alvo", "")))
	var autor := MarcasPessoa.achar_pessoa(str(d.get("origem", "")))
	if vitima and autor and (vitima.eh_bicho() or autor.eh_bicho()):
		return
	if vitima and autor and autor != vitima and procurado(vitima).is_empty() and not bool(vitima.ficha.get("fora_da_lei", false)) and not Relacoes._hostil_base(vitima, autor):
		crime(autor, "assassinato", vitima.global_position, vitima)


func _ao_derrota(d: Dictionary) -> void:
	_recompensar(str(d.get("alvo", "")), str(d.get("origem", d.get("por", ""))), "derrota")
	Desafio.ao_derrota(self, d)


## Um golpe em quem não era inimigo: agressão (ou ataque a guarda/comerciante).
func golpe(autor: Pessoa, vitima: Pessoa) -> void:
	if autor.eh_bicho() or vitima.eh_bicho():
		return
	if autor == vitima or not procurado(vitima).is_empty() or bool(vitima.ficha.get("fora_da_lei", false)):
		return
	if Relacoes._hostil_base(vitima, autor) and vitima.ultimo_agressor != autor:
		return
	if vitima.em_combate > 0.0 and vitima.ultimo_agressor == autor and Relacoes._hostil_base(autor, vitima):
		return
	var prof := str(vitima.ficha.get("profissao", ""))
	var tipo := "ataque_autoridade" if prof == "guarda" else ("ataque_comerciante" if prof in ["comerciante", "taverneiro", "ferreiro"] else "agressao")
	crime(autor, tipo, vitima.global_position, vitima)


# ---------------------------------------------------------------- bandidos

## Quem passa necessidade e tem pouca honestidade pode virar fora da lei.
static func vira_bandido(f: Dictionary, rng: RandomNumberGenerator) -> bool:
	var p: Dictionary = f.get("personalidade", {})
	var pobre := Inventario.ouro(f) <= 2
	var fome := float(f.get("fome", 100.0)) < 30.0
	var chance := (1.0 - float(p.get("honestidade", 0.6))) * 0.5 + float(p.get("ganancia", 0.4)) * 0.3 + float(p.get("crueldade", 0.25)) * 0.2
	chance *= (1.5 if pobre else 0.4) * (1.5 if fome else 1.0)
	chance -= float(p.get("lealdade", 0.5)) * 0.2
	return rng.randf() < chance * 0.08


func _bandidos_do_dia() -> void:
	if mundo == null or mundo.populacao == null:
		return
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	var novos: Array = []
	for id: String in mundo.populacao.registros:
		var f: Dictionary = mundo.populacao.registros[id]
		if bool(f.get("fora_da_lei", false)) or str(f.get("estado", "")) == "morto" or Idade.anos(f) < 16.0:
			continue
		if vira_bandido(f, rng):
			virar_bandido(f)
			novos.append(id)
	if novos.size() >= 2:
		var p: Array = (mundo.populacao.registros[novos[0]] as Dictionary).get("posicao", [0, 0, 0])
		criar_acampamento(Vector3(float(p[0]) + rng.randf_range(-80, 80), 0, float(p[2]) + rng.randf_range(-80, 80)), novos)


## Quem mora perto conserta o que quebrou: até 3 peças por construção por
## dia, longe dos olhos do jogador (perto, é ele quem conserta ou vê consertar).
func consertos_do_dia(forcar := false) -> int:
	if mundo == null or mundo.populacao == null:
		return 0
	var n := 0
	var jog := mundo.populacao.alvo
	for nc: Node in mundo.construcoes.get_children():
		var cons := nc as Construcao
		if cons == null:
			continue
		var ds := cons.danificadas()
		if ds.is_empty():
			continue
		if not forcar and jog and is_instance_valid(jog) and jog.global_position.distance_to(cons.global_position) < 40.0:
			continue
		var moradores := 0
		for f: Dictionary in mundo.populacao.registros.values():
			if str(f.get("estado", "")) == "morto" or bool(f.get("fora_da_lei", false)):
				continue
			var p: Array = f.get("posicao", [0, 0, 0])
			if Vector2(float(p[0]) - cons.global_position.x, float(p[2]) - cons.global_position.z).length() < 80.0:
				moradores += 1
		if moradores == 0:
			continue
		for i: int in ds.slice(0, mini(3, moradores)):
			cons.reparar(i)
			n += 1
		if cons.danificadas().is_empty():
			Cronica.registrar("reparo", "Os moradores consertaram %s." % cons.def.get("nome", "uma construção"), [], mundo.nome_lugar(cons.global_position), "local")
		Barramento.emitir("reparou", {"origem": "", "construcao": str(cons.def.get("id", "")), "longe": true, "posicao": cons.global_position})
	return n


## Fora da lei que andam sozinhos e moram perto se juntam num bando (o mais
## cruel e ambicioso puxa os outros). Com 3 ou mais o bando vira facção.
func juntar_soltos() -> Array:
	if mundo == null or mundo.populacao == null:
		return []
	var soltos: Array = []
	for id: String in mundo.populacao.registros:
		var f: Dictionary = mundo.populacao.registros[id]
		if bool(f.get("fora_da_lei", false)) and str(f.get("grupo", "")) == "" and str(f.get("estado", "")) != "morto" and not bool(f.get("preso", false)):
			soltos.append(f)
	if soltos.size() < 2:
		return []
	soltos.sort_custom(func(x: Dictionary, y: Dictionary) -> bool:
		var px: Dictionary = x.get("personalidade", {})
		var py: Dictionary = y.get("personalidade", {})
		return float(px.get("crueldade", 0.2)) + float(px.get("ambicao", 0.5)) > float(py.get("crueldade", 0.2)) + float(py.get("ambicao", 0.5)))
	var feitos: Array = []
	var usados := {}
	for chefe: Dictionary in soltos:
		if usados.has(str(chefe["id"])):
			continue
		var cp: Array = chefe.get("posicao", [0, 0, 0])
		var membros: Array = [str(chefe["id"])]
		for o: Dictionary in soltos:
			if o == chefe or usados.has(str(o["id"])):
				continue
			var op: Array = o.get("posicao", [0, 0, 0])
			if Vector2(float(op[0]) - float(cp[0]), float(op[2]) - float(cp[2])).length() < 400.0:
				membros.append(str(o["id"]))
		if membros.size() < 2:
			continue
		for mid: String in membros:
			usados[mid] = true
		var a := criar_acampamento(Vector3(float(cp[0]) + 30.0, 0, float(cp[2]) + 30.0), membros)
		feitos.append(a)
	return feitos


static func virar_bandido(f: Dictionary) -> void:
	f["fora_da_lei"] = true
	f["profissao_antes"] = f.get("profissao", "")
	f["profissao"] = "sem_oficio"
	var hs: Array = f.get("hostis", [])
	if not hs.has("viajantes"):
		hs.append("viajantes")
	f["hostis"] = hs
	Cronica.registrar("fora_da_lei", "%s largou a vida de antes e virou fora da lei." % f.get("nome", ""), [str(f.get("id", ""))], "", "local")


func criar_acampamento(pos: Vector3, membros: Array) -> Dictionary:
	var n := acampamentos.size() + 1
	var grupo := "bando_%d_%d" % [Relogio.dia(), n]
	if mundo:
		pos.y = mundo.altura(pos.x, pos.z)
	var a := {"id": "acampamento_%s" % grupo, "pos": [pos.x, pos.y, pos.z], "grupo": grupo, "membros": membros}
	acampamentos.append(a)
	for id: String in membros:
		if mundo and mundo.populacao and mundo.populacao.registros.has(id):
			var f: Dictionary = mundo.populacao.registros[id]
			f["grupo"] = grupo
			f["casa"] = {}
			f["acampamento"] = a["pos"]
	_montar_acampamento(a)
	Cronica.registrar("bando", "Um bando de fora da lei montou acampamento.", membros, mundo.nome_lugar(pos) if mundo else "", "regiao", {"posicao": pos})
	return a


func _montar_acampamento(a: Dictionary) -> void:
	if mundo == null or not Registro.existe("prefabs", "acampamento"):
		return
	var p: Array = a["pos"]
	var d := Construcao.de_prefab(Registro.obter("prefabs", "acampamento"), str(a["id"]), Vector3(float(p[0]), float(p[1]), float(p[2])), 0.0)
	d["nome"] = "Acampamento de fora da lei"
	Registro.registrar("construcoes", d, false)


# ---------------------------------------------------------------- longe do jogador

const RAIO_ALVO_BANDO := 260.0     # até onde um bando vai atacar
const PERTO_DO_JOGADOR := 220.0     # perto do jogador a luta é de verdade, não por cálculo


## Força de luta de uma ficha (mesma conta de Atributos.pontos_combate).
static func pontos_ficha(f: Dictionary) -> float:
	var a := Atributos.new()
	if f.has("atributos"):
		a.restaurar(f["atributos"])
	else:
		for k: String in (f.get("atributos_base", {}) as Dictionary):
			a.base[k] = float(f["atributos_base"][k])
		a._mudou()
	return a.pontos_combate()


## Bandos longe do jogador atacam quem mora perto e a luta é resolvida por
## cálculo (força dos dois lados), com mortes, ouro levado, crônica e o que
## os moradores lembram. Perto do jogador nada disso: lá a luta é de verdade.
func conflitos_distantes(rng: RandomNumberGenerator = null, forcar := false) -> Array:
	var r: Array = []
	if mundo == null or mundo.populacao == null:
		return r
	if rng == null:
		rng = RandomNumberGenerator.new()
		rng.randomize()
	var regs: Dictionary = mundo.populacao.registros
	var jog := mundo.populacao.alvo
	for a: Dictionary in acampamentos:
		var p: Array = a["pos"]
		var pos := Vector3(float(p[0]), float(p[1]), float(p[2]))
		var bandidos: Array = []
		for id: String in regs:
			var f: Dictionary = regs[id]
			if str(f.get("grupo", "")) == str(a["grupo"]) and str(f.get("estado", "")) != "morto" and not mundo.populacao.vivos.has(id):
				bandidos.append(f)
		if bandidos.is_empty():
			continue
		var vitimas: Array = []
		for id2: String in regs:
			var f2: Dictionary = regs[id2]
			if bool(f2.get("fora_da_lei", false)) or str(f2.get("estado", "")) == "morto" or mundo.populacao.vivos.has(id2):
				continue
			var q: Array = f2.get("posicao", [0, 0, 0])
			if Vector2(float(q[0]) - pos.x, float(q[2]) - pos.z).length() < RAIO_ALVO_BANDO:
				vitimas.append(f2)
		if vitimas.is_empty():
			continue
		var alvo_pos: Array = vitimas[0].get("posicao", p)
		var onde := Vector3(float(alvo_pos[0]), float(alvo_pos[1]), float(alvo_pos[2]))
		if jog and is_instance_valid(jog) and (jog.global_position.distance_to(onde) < PERTO_DO_JOGADOR or jog.global_position.distance_to(pos) < PERTO_DO_JOGADOR):
			continue
		if not forcar and rng.randf() > 0.15 * bandidos.size():
			continue
		r.append(_resolver_ataque(a, bandidos, vitimas, onde, rng))
	return r


func _resolver_ataque(a: Dictionary, bandidos: Array, vitimas: Array, onde: Vector3, rng: RandomNumberGenerator) -> Dictionary:
	var forca_b := 0.0
	for b: Dictionary in bandidos:
		forca_b += pontos_ficha(b)
	var forca_v := 0.0
	for v: Dictionary in vitimas:
		var peso := 1.0 if str(v.get("profissao", "")) in ["guarda", "soldado"] else (0.0 if Idade.anos(v) < 13.0 else 0.35)
		forca_v += pontos_ficha(v) * peso
	var chance_b := forca_b / maxf(forca_b + forca_v, 1.0)
	var venceram := rng.randf() < chance_b
	var perdedores: Array = vitimas.filter(func(v: Dictionary) -> bool: return Idade.anos(v) >= 13.0) if venceram else bandidos.duplicate()
	if perdedores.is_empty():
		perdedores = vitimas.duplicate()
	var mortes := 1 + (1 if absf(chance_b - 0.5) > 0.3 else 0)
	var mortos: Array = []
	for i in mini(mortes, perdedores.size()):
		var f: Dictionary = perdedores[rng.randi() % perdedores.size()]
		perdedores.erase(f)
		f["estado"] = "morto"
		mortos.append(f)
		Barramento.emitir("morte", {"alvo": str(f.get("id", "")), "origem": "", "nome": str(f.get("nome", "")), "posicao": onde, "longe": true})
	# quem ganhou a luta conta a vitória (renome e feitos, como perto)
	var vencedores: Array = bandidos if venceram else vitimas.filter(func(v5: Dictionary) -> bool: return str(v5.get("profissao", "")) in ["guarda", "soldado"])
	var lado_perdedor: Array = vitimas if venceram else bandidos
	if not lado_perdedor.is_empty():
		for w: Dictionary in vencedores:
			if str(w.get("estado", "")) != "morto":
				_vitoria_longe(w, lado_perdedor[0])
	var levado := 0
	if venceram:
		for v2: Dictionary in vitimas:
			var o := Inventario.ouro(v2)
			if o > 0 and str(v2.get("estado", "")) != "morto":
				var tira := int(ceil(o * 0.5))
				Inventario.mudar_ouro(v2, -tira)
				levado += tira
		var vivos_b: Array = bandidos.filter(func(b2: Dictionary) -> bool: return str(b2.get("estado", "")) != "morto")
		for i2 in vivos_b.size():
			Inventario.mudar_ouro(vivos_b[i2], int(levado / vivos_b.size()))
	var lugar := mundo.nome_lugar(onde) if mundo else ""
	var nomes_mortos: Array = mortos.map(func(m: Dictionary) -> String: return str(m.get("nome", "")))
	var texto := "Fora da lei atacaram %s e %s. Morreram: %s." % [lugar if lugar != "" else "um povoado", "levaram %d de ouro" % levado if venceram else "foram expulsos", ", ".join(nomes_mortos)]
	var e := Cronica.registrar("ataque", texto, mortos.map(func(m2: Dictionary) -> String: return str(m2.get("id", ""))), lugar, "regiao", {"longe": true})
	# quem mora lá lembra (viu), e o reino sente
	for v3: Dictionary in vitimas:
		if str(v3.get("estado", "")) != "morto":
			Memoria.lembrar(v3, {"tipo": "ataque", "evento": e.get("id", ""), "texto": texto, "local": lugar, "viu": true, "confianca": 1.0, "peso": 3.0})
	var reino := reino_em(onde)
	if reinos.has(reino):
		reinos[reino]["animo"] = clampf(float(reinos[reino]["animo"]) - 0.02 * mortos.size(), 0.0, 1.0)
	# quem sobreviveu viu: os bandidos viram procurados do reino
	if vitimas.any(func(v4: Dictionary) -> bool: return str(v4.get("estado", "")) != "morto"):
		for b3: Dictionary in bandidos:
			if str(b3.get("estado", "")) != "morto":
				crime_registro(b3, "assassinato" if not mortos.is_empty() and venceram else "roubo", onde, e)
	Barramento.emitir("ataque_bandidos", {"acampamento": a.get("id", ""), "venceram": venceram, "mortos": nomes_mortos, "ouro": levado, "posicao": onde})
	return {"venceram": venceram, "mortos": mortos.size(), "ouro": levado, "texto": texto}


# ---------------------------------------------------------------- reinos: tensão, guerra e conquista

## Crime de gente de um reino dentro de outro azeda a relação entre os dois.
func incidente(reino_local: String, reino_autor: String, peso: float) -> void:
	if reino_local == "" or reino_autor == "" or reino_local == reino_autor or not reinos.has(reino_local) or not reinos.has(reino_autor):
		return
	var rl: Dictionary = reinos[reino_local].get("relacoes", {})
	rl[reino_autor] = clampf(float(rl.get(reino_autor, 0.0)) - peso, -100.0, 100.0)
	reinos[reino_local]["relacoes"] = rl
	var ra: Dictionary = reinos[reino_autor].get("relacoes", {})
	ra[reino_local] = clampf(float(ra.get(reino_local, 0.0)) - peso * 0.3, -100.0, 100.0)
	reinos[reino_autor]["relacoes"] = ra


func relacao(a: String, b: String) -> float:
	return float((reinos.get(a, {}).get("relacoes", {}) as Dictionary).get(b, 0.0))


func em_guerra(a: String, b: String) -> bool:
	return guerras.any(func(g: Dictionary) -> bool: return (g["a"] == a and g["b"] == b) or (g["a"] == b and g["b"] == a))


## Um dia de reinos: reino com fome cobiça o mais rico; relação muito ruim vira
## guerra; na guerra os exércitos se gastam e quem fica muito mais fraco perde
## uma região; relação que melhora (ou a conquista) traz a paz.
func _tensoes_e_guerras() -> void:
	var ids := reinos.keys()
	for a: String in ids:
		var ra: Dictionary = reinos[a]
		if float(ra.get("comida", 1.0)) <= 0.0:
			var rico := ""
			var mais := -1.0
			for b: String in ids:
				if b != a and float(reinos[b].get("comida", 0.0)) > mais:
					mais = float(reinos[b].get("comida", 0.0))
					rico = b
			if rico != "":
				incidente(a, rico, 0.6)
	for i in ids.size():
		for j in range(i + 1, ids.size()):
			var a2: String = ids[i]
			var b2: String = ids[j]
			var rel := minf(relacao(a2, b2), relacao(b2, a2))
			if not em_guerra(a2, b2) and rel <= -60.0 and not Diplomacia.tem(self, a2, b2, "paz"):
				guerras.append({"a": a2, "b": b2, "desde": Relogio.dia()})
				Cronica.registrar("guerra", "%s e %s entraram em guerra." % [reinos[a2].get("nome", a2), reinos[b2].get("nome", b2)], [], "", "mundo")
				Barramento.emitir("guerra", {"a": a2, "b": b2})
				var rng_g := RandomNumberGenerator.new()
				rng_g.randomize()
				Diplomacia.guerra_comecou(self, a2, b2, rng_g)
	for g: Dictionary in guerras.duplicate():
		var a3 := str(g["a"])
		var b3 := str(g["b"])
		if not reinos.has(a3) or not reinos.has(b3):
			guerras.erase(g)
			continue
		var ea := maxf(1.0, float(reinos[a3]["exercito"]))
		var eb := maxf(1.0, float(reinos[b3]["exercito"]))
		reinos[a3]["exercito"] = maxf(0.0, ea - eb * 0.02)
		reinos[b3]["exercito"] = maxf(0.0, eb - ea * 0.02)
		reinos[a3]["animo"] = maxf(0.0, float(reinos[a3]["animo"]) - 0.005)
		reinos[b3]["animo"] = maxf(0.0, float(reinos[b3]["animo"]) - 0.005)
		var fraco := ""
		var forte := ""
		if float(reinos[a3]["exercito"]) < float(reinos[b3]["exercito"]) * 0.25:
			fraco = a3
			forte = b3
		elif float(reinos[b3]["exercito"]) < float(reinos[a3]["exercito"]) * 0.25:
			fraco = b3
			forte = a3
		if fraco != "":
			conquistar(forte, fraco)
			_paz(g, "%s se rendeu a %s." % [reinos[fraco].get("nome", fraco), reinos[forte].get("nome", forte)])
		elif minf(relacao(a3, b3), relacao(b3, a3)) > -20.0:
			_paz(g, "%s e %s fizeram as pazes." % [reinos[a3].get("nome", a3), reinos[b3].get("nome", b3)])


## O vencedor fica com uma região do perdedor (de preferência um povoado).
func conquistar(vencedor: String, perdedor: String) -> String:
	var opcoes: Array = Registro.todos("regioes").filter(func(r: Dictionary) -> bool:
		var dono := str(regioes_reino.get(str(r["id"]), r.get("reino", "")))
		return dono == perdedor)
	if opcoes.is_empty():
		return ""
	opcoes.sort_custom(func(x: Dictionary, y: Dictionary) -> bool: return str(x.get("tipo", "")) == "povoado" and str(y.get("tipo", "")) != "povoado")
	var reg: Dictionary = opcoes[0]
	regioes_reino[str(reg["id"])] = vencedor
	Cronica.registrar("conquista", "%s conquistou %s, que era de %s." % [reinos[vencedor].get("nome", vencedor), reg.get("nome", reg["id"]), reinos[perdedor].get("nome", perdedor)],
		[], str(reg.get("nome", "")), "mundo")
	Barramento.emitir("conquista", {"vencedor": vencedor, "perdedor": perdedor, "regiao": str(reg["id"])})
	return str(reg["id"])


func _paz(g: Dictionary, texto: String) -> void:
	guerras.erase(g)
	for par: Array in [[str(g["a"]), str(g["b"])], [str(g["b"]), str(g["a"])]]:
		if reinos.has(par[0]):
			var rl: Dictionary = reinos[par[0]].get("relacoes", {})
			rl[par[1]] = maxf(float(rl.get(par[1], 0.0)), -30.0)
			reinos[par[0]]["relacoes"] = rl
	Cronica.registrar("paz", texto, [], "", "mundo")
	Barramento.emitir("paz", {"a": g["a"], "b": g["b"]})


## Muitas construções caindo no mesmo lugar num dia: a região foi destruída
## (quem mora lá pode ir embora; o editor de eventos pode reagir).
func _ao_desabar(d: Dictionary) -> void:
	if mundo == null or not d.get("posicao") is Vector3:
		return
	var reg := mundo.regiao_em(d["posicao"])
	var rid := str(reg.get("id", ""))
	if rid == "" or regioes_destruidas.has(rid):
		return
	_desabou[rid] = int(_desabou.get(rid, 0)) + 1
	if int(_desabou[rid]) >= 3:
		regioes_destruidas[rid] = Relogio.dia()
		Cronica.registrar("destruicao", "%s foi destruída." % reg.get("nome", "Uma região"), [], str(reg.get("nome", "")), "reino", {"posicao": d["posicao"]})
		Barramento.emitir("destruicao_regiao", {"regiao": rid, "posicao": d["posicao"]})
