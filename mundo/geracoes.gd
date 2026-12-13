class_name Geracoes
extends RefCounted
## Gerações (PLANO_100, parte 9): casais, filhos que nascem, gente que morre
## de velhice e a herança de quem morre. Um passo por dia do mundo, para
## todos os registrados (perto e longe do jogador). Os números ficam no
## Registro "vida" (padrao) e mudam no editor de pessoas → Vida e gerações.

const PADRAO := {
	"idade_casar": 18.0,          # a partir de quando forma casal
	"casal_afinidade": 70.0,      # afinidade dos dois para virar casal
	"casal_chance_dia": 0.01,
	"idade_fertil": [18.0, 45.0], # de quem gera o filho
	"filho_chance_dia": 0.0012,   # por casal, por dia (uns 2,3 anos entre filhos)
	"filho_intervalo_dias": 300,  # mínimo entre dois filhos do mesmo casal
	"max_filhos": 4,
	"velhice_inicio": 65.0,       # a partir daqui o risco de morrer de velhice cresce
	"velhice_risco": 0.02,        # risco por ano na idade de início
	"velhice_passo": 8.0,         # a cada tantos anos o risco multiplica por e (~2,7)
	"velhice_max": 110.0,         # ninguém passa disto
}


static func regras() -> Dictionary:
	var r := PADRAO.duplicate(true)
	if Registro.existe("vida", "padrao"):
		r.merge(Registro.obter("vida", "padrao"), true)
	return r


## O dia de todo mundo: casais, nascimentos e velhice. Devolve o que aconteceu.
static func dia(soc: Sociedade, regs: Dictionary, rng: RandomNumberGenerator) -> Array:
	var feitos: Array = []
	var rg := regras()
	var vivos: Dictionary = soc.mundo.populacao.vivos if soc.mundo and soc.mundo.populacao else {}
	for id: String in regs.keys():
		var f: Dictionary = regs[id]
		if str(f.get("estado", "")) == "morto" or bool(f.get("jogador", false)) or bool(f.get("preso", false)):
			continue
		var anos := Idade.anos(f)
		# velhice
		if anos >= float(rg["velhice_inicio"]) and morre_de_velhice(anos, rg, rng):
			morrer_de_velhice(soc, f, vivos.get(id))
			feitos.append("velhice")
			continue
		# casal
		if anos >= float(rg["idade_casar"]) and str(f.get("conjuge", "")) == "":
			var c := _casar(f, regs, rg, rng)
			if c != "":
				feitos.append("casal")
	# filhos (de casais vivos, uma vez por casal)
	var vistos := {}
	for id2: String in regs.keys():
		var f2: Dictionary = regs[id2]
		var cid := str(f2.get("conjuge", ""))
		if cid == "" or vistos.has(id2) or not regs.has(cid):
			continue
		vistos[id2] = true
		vistos[cid] = true
		var outro: Dictionary = regs[cid]
		if str(f2.get("estado", "")) == "morto" or str(outro.get("estado", "")) == "morto":
			continue
		var n := _talvez_filho(soc, f2, outro, regs, rg, rng)
		if n != "":
			feitos.append("nasceu")
	return feitos


## Risco de morrer de velhice hoje (cresce com a idade; certo no máximo).
static func morre_de_velhice(anos: float, rg: Dictionary, rng: RandomNumberGenerator) -> bool:
	if anos >= float(rg["velhice_max"]):
		return true
	var por_ano := float(rg["velhice_risco"]) * exp((anos - float(rg["velhice_inicio"])) / maxf(float(rg["velhice_passo"]), 0.1))
	return rng.randf() < minf(por_ano, 1.0) / float(Idade.dias_por_ano())


static func morrer_de_velhice(soc: Sociedade, f: Dictionary, corpo: Variant = null) -> void:
	var id := str(f.get("id", ""))
	f["motivo_morte"] = "velhice"
	Cronica.registrar("morte", "%s morreu de velhice, aos %d anos." % [f.get("nome", ""), int(Idade.anos(f))], [id], "", "local")
	if corpo is Pessoa and is_instance_valid(corpo):
		(corpo as Pessoa).morrer(null)
		return
	f["estado"] = "morto"
	var pos: Array = f.get("posicao", [0, 0, 0])
	Barramento.emitir("morte", {"alvo": id, "origem": "", "nome": str(f.get("nome", "")), "posicao": Vector3(float(pos[0]), float(pos[1]), float(pos[2])),
		"longe": true, "motivo": "velhice"})


# ---------------------------------------------------------------- casais

static func _casar(f: Dictionary, regs: Dictionary, rg: Dictionary, rng: RandomNumberGenerator) -> String:
	var meu := str(f.get("id", ""))
	for oid: String in (f.get("relacoes", {}) as Dictionary):
		if not regs.has(oid):
			continue
		var o: Dictionary = regs[oid]
		if str(o.get("estado", "")) == "morto" or str(o.get("conjuge", "")) != "" or Idade.anos(o) < float(rg["idade_casar"]):
			continue
		# família de sangue não casa
		if (f.get("pais", []) as Array).has(oid) or (o.get("pais", []) as Array).has(meu) or _irmaos(f, o):
			continue
		if Relacoes.afinidade_f(f, oid) < float(rg["casal_afinidade"]) or Relacoes.afinidade_f(o, meu) < float(rg["casal_afinidade"]):
			continue
		if rng.randf() > float(rg["casal_chance_dia"]):
			continue
		casar(f, o)
		return oid
	return ""


static func _irmaos(a: Dictionary, b: Dictionary) -> bool:
	var pa: Array = a.get("pais", [])
	var pb: Array = b.get("pais", [])
	for x: Variant in pa:
		if pb.has(x):
			return true
	return false


## Os dois viram casal (a casa de quem tem casa; se os dois têm, a de `a`).
static func casar(a: Dictionary, b: Dictionary) -> void:
	var ia := str(a.get("id", ""))
	var ib := str(b.get("id", ""))
	a["conjuge"] = ib
	b["conjuge"] = ia
	# cônjuge é família (o campo "conjuge" diz quem é)
	Relacoes.ligar(a, ib, "familia")
	Relacoes.ligar(b, ia, "familia")
	if a.has("casa") and not b.has("casa"):
		b["casa"] = (a["casa"] as Dictionary).duplicate()
	elif b.has("casa") and not a.has("casa"):
		a["casa"] = (b["casa"] as Dictionary).duplicate()
	Cronica.registrar("casal", "%s e %s se casaram." % [a.get("nome", ""), b.get("nome", "")], [ia, ib], "", "local")
	Barramento.emitir("casou", {"origem": ia, "alvo": ib, "longe": true})


# ---------------------------------------------------------------- filhos

static func _talvez_filho(soc: Sociedade, a: Dictionary, b: Dictionary, regs: Dictionary, rg: Dictionary, rng: RandomNumberGenerator) -> String:
	var mae: Dictionary = a if str(a.get("sexo", "")) == "Female" else b
	var pai: Dictionary = b if mae == a else a
	if str(mae.get("sexo", "")) != "Female" or str(pai.get("sexo", "")) != "Male":
		return ""
	var faixa: Array = rg["idade_fertil"]
	var am := Idade.anos(mae)
	if am < float(faixa[0]) or am > float(faixa[1]) or Idade.anos(pai) < float(faixa[0]):
		return ""
	var filhos: Array = mae.get("filhos", [])
	if filhos.size() >= int(rg["max_filhos"]):
		return ""
	if Relogio.dia() - int(mae.get("ultimo_filho", -99999)) < int(rg["filho_intervalo_dias"]):
		return ""
	if rng.randf() > float(rg["filho_chance_dia"]):
		return ""
	return str(nascer(soc, mae, pai, regs, rng).get("id", ""))


## Nasce um filho de `mae` e `pai`: a esfera de um dos dois, o reino, a casa e
## o jeito parecidos com os dos pais. Vai para os registros da população.
static func nascer(soc: Sociedade, mae: Dictionary, pai: Dictionary, regs: Dictionary, rng: RandomNumberGenerator) -> Dictionary:
	var esfera := str(mae.get("esfera", "")) if rng.randf() < 0.5 else str(pai.get("esfera", ""))
	if esfera == "":
		esfera = str(mae.get("esfera", pai.get("esfera", "")))
	# o jeito: a média dos pais com um pouco de cada um
	var pers := {}
	var pm: Dictionary = mae.get("personalidade", {})
	var pp: Dictionary = pai.get("personalidade", {})
	for k: String in pm:
		pers[k] = snappedf(clampf((float(pm[k]) + float(pp.get(k, pm[k]))) * 0.5 + rng.randfn(0.0, 0.12), 0.0, 1.0), 0.01)
	var f := GeradorPessoas.gerar(rng.randi(), {"esfera": esfera, "idade": 0.0, "profissao": "sem_oficio", "personalidade": pers, "sem_equipamento": true})
	f["nascimento"] = Relogio.dia()
	f["idade"] = 0
	for k2: String in ["reino", "cultura"]:
		if mae.has(k2):
			f[k2] = mae[k2]
	# cabelo de um dos pais
	var ap: Dictionary = f["aparencia"]
	var de: Dictionary = (mae if rng.randf() < 0.5 else pai).get("aparencia", {})
	if de.has("cor_cabelo") and str(de["cor_cabelo"]) != "c9c4bc":
		ap["cor_cabelo"] = de["cor_cabelo"]
	var base := Registro.slug(str(f["nome"]))
	var id := base
	var n := 2
	while regs.has(id) or Registro.existe("habitantes", id):
		id = "%s_%d" % [base, n]
		n += 1
	f["id"] = id
	f["pais"] = [str(mae.get("id", "")), str(pai.get("id", ""))]
	if mae.has("posicao"):
		f["posicao"] = (mae["posicao"] as Array).duplicate()
	if mae.has("casa"):
		f["casa"] = (mae["casa"] as Dictionary).duplicate()
	# família: pais, irmãos
	for pf: Dictionary in [mae, pai]:
		var pid := str(pf.get("id", ""))
		Relacoes.ligar(f, pid, "familia")
		Relacoes.mudar_afinidade_f(f, pid, 60.0)
		Relacoes.ligar(pf, id, "familia")
		Relacoes.mudar_afinidade_f(pf, id, 70.0)
		var fs: Array = pf.get("filhos", [])
		for irmao: String in fs:
			if regs.has(irmao):
				Relacoes.ligar(f, irmao, "familia")
				Relacoes.ligar(regs[irmao], id, "familia")
				Relacoes.mudar_afinidade_f(regs[irmao], id, 40.0)
		if not fs.has(id):
			fs.append(id)
		pf["filhos"] = fs
	mae["ultimo_filho"] = Relogio.dia()
	regs[id] = f
	var onde := ""
	if soc and soc.mundo:
		var p: Array = f.get("posicao", [0, 0, 0])
		onde = soc.mundo.nome_lugar(Vector3(float(p[0]), float(p[1]), float(p[2])))
	Cronica.registrar("nascimento", "Nasceu %s, filho de %s e %s." % [f["nome"], mae.get("nome", ""), pai.get("nome", "")], [id, str(mae.get("id", "")), str(pai.get("id", ""))], onde, "local")
	Barramento.emitir("nasceu_pessoa", {"alvo": id, "mae": str(mae.get("id", "")), "pai": str(pai.get("id", "")), "nome": str(f["nome"]), "longe": true})
	return f


# ---------------------------------------------------------------- herança

## Quem herda de `f`: cônjuge vivo; senão os filhos vivos; senão os pais;
## senão a família da casa. Vazio: vai para o tesouro do reino.
static func herdeiros(f: Dictionary, fichas: Dictionary) -> Array:
	var vivo := func(id: String) -> bool:
		return fichas.has(id) and str((fichas[id] as Dictionary).get("estado", "")) != "morto" and id != str(f.get("id", ""))
	var c := str(f.get("conjuge", ""))
	if vivo.call(c):
		return [c]
	var r: Array = (f.get("filhos", []) as Array).filter(func(x: Variant) -> bool: return vivo.call(str(x)))
	if not r.is_empty():
		return r
	r = (f.get("pais", []) as Array).filter(func(x: Variant) -> bool: return vivo.call(str(x)))
	if not r.is_empty():
		return r
	for oid: String in (f.get("relacoes", {}) as Dictionary):
		if str(((f["relacoes"] as Dictionary)[oid] as Dictionary).get("tipo", "")) == "familia" and vivo.call(oid):
			r.append(oid)
	return r


## Reparte o que `f` deixou. Longe: o ouro e as coisas vão direto para os
## herdeiros. Perto: o corpo deixou a bolsa no chão, que passa a ser deles.
## Também solta o cônjuge e os discípulos. Devolve os herdeiros.
static func heranca(soc: Sociedade, f: Dictionary, perto: bool) -> Array:
	var fichas := soc.fichas_todas() if soc else {}
	var id := str(f.get("id", ""))
	var hs := herdeiros(f, fichas)
	# laços que a morte desfaz
	var c := str(f.get("conjuge", ""))
	if fichas.has(c):
		(fichas[c] as Dictionary).erase("conjuge")
		(fichas[c] as Dictionary)["viuvo_de"] = id
	for d: String in (f.get("discipulos", []) as Array):
		if fichas.has(d):
			(fichas[d] as Dictionary).erase("mestre_id")
	if perto:
		if not hs.is_empty():
			# a bolsa do corpo nasce no mesmo aviso de morte: passa no próximo quadro
			var h0 := str(hs[0])
			(Engine.get_main_loop() as SceneTree).process_frame.connect(func() -> void: _bolsa_para(id, h0), CONNECT_ONE_SHOT)
		return hs
	var ouro := Inventario.ouro(f)
	var itens: Array = (f.get("inventario", []) as Array).duplicate(true)
	for slot: String in (f.get("equip", {}) as Dictionary):
		itens.append(Inventario.entrada_equipada(f, slot))
	f["ouro"] = 0
	f["inventario"] = []
	f["equip"] = {}
	if hs.is_empty():
		var reino := str(f.get("reino", ""))
		if soc and soc.reinos.has(reino) and ouro > 0:
			soc.reinos[reino]["tesouro"] = float(soc.reinos[reino].get("tesouro", 0.0)) + ouro
		return hs
	var parte := ouro / hs.size()
	for i in hs.size():
		Inventario.mudar_ouro(fichas[hs[i]], parte + (ouro - parte * hs.size() if i == 0 else 0))
	for e: Dictionary in itens:
		Inventario.dar_entrada(fichas[hs[0]], e)
	if ouro > 0 or not itens.is_empty():
		Cronica.registrar("heranca", "%s herdou o que %s deixou." % [", ".join(hs.map(func(x: String) -> String: return str((fichas[x] as Dictionary).get("nome", "")))), f.get("nome", "")],
			hs + [id], "", "local")
	Barramento.emitir("heranca", {"alvo": id, "herdeiros": hs, "ouro": ouro, "itens": itens.size(), "longe": true})
	return hs


## A bolsa que o corpo deixou passa a ser do herdeiro (pegar vira furto de quem herdou).
static func _bolsa_para(morto: String, herdeiro: String) -> void:
	var t := Engine.get_main_loop() as SceneTree
	for n: Node in t.get_nodes_in_group("itens_no_chao"):
		var b := n as ItemNoChao
		if b and b.dono == morto and b.tipo == "morte":
			b.dono = herdeiro
			Barramento.emitir("heranca", {"alvo": morto, "herdeiros": [herdeiro], "bolsa": true})
