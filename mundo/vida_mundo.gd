class_name VidaMundo
extends RefCounted
## Caminhos de vida que acontecem sozinhos (IA_MUNDO_VIVO 5, 10, 11, 14, 15),
## um passo por dia do mundo, para quem não está perto do jogador (perto, a
## Mente cuida). Nada é dado de graça: tudo sai das mesmas regras do jogador
## (treino sobe atributo devagar; descobrir função pede percepção e sorte,
## como a meditação; ser mestre pede funções da esfera e renome).
##
## - procurar trabalho, mudar de ofício, aposentar;
## - treinar (quem é de luta ou ambicioso);
## - meditar e descobrir uma função da própria esfera;
## - virar mestre;
## - largar a vida de fora da lei;
## - mudar de povoado ou de reino (reino infeliz ou lugar destruído);
## - rivalidade (inimizade com orgulho) e vingança (quem mata alguém querido);
## - boatos: o que aconteceu perto chega a quem mora ali, marcado como boato.
## Cada mudança vai para a crônica e para o barramento (o editor de eventos
## pode reagir: mudar_profissao, descobriu_magia, virou_mestre, migrou,
## rivalidade, vinganca).

const LUTA := ["guarda", "soldado", "aventureiro"]


static func dia(soc: Sociedade, regs: Dictionary, rng: RandomNumberGenerator) -> Array:
	var feitos: Array = []
	var m := soc.mundo
	var vivos: Dictionary = m.populacao.vivos if m and m.populacao else {}
	for id: String in regs:
		var f: Dictionary = regs[id]
		if str(f.get("estado", "")) == "morto" or bool(f.get("jogador", false)) or vivos.has(id):
			continue
		var anos := Idade.anos(f)
		if anos < 14.0:
			continue
		var p: Dictionary = f.get("personalidade", {})
		var r := _oficio(f, p, anos, rng)
		if r != "":
			feitos.append(r)
		_treinar(f, p, rng)
		r = _estudar(f, p, rng)
		if r != "":
			feitos.append(r)
		r = _meditar(f, p, rng)
		if r != "":
			feitos.append(r)
		r = _mestre(f)
		if r != "":
			feitos.append(r)
		r = _largar_crime(f, p, rng)
		if r != "":
			feitos.append(r)
		r = _migrar(soc, f, p, rng)
		if r != "":
			feitos.append(r)
	feitos.append_array(_rivalidades(regs, rng))
	feitos.append_array(_amizades(regs, rng))
	_boatos(soc, regs, rng)
	return feitos


static func _evento(nome: String, f: Dictionary, extra := {}) -> void:
	var d := {"alvo": str(f.get("id", "")), "nome": str(f.get("nome", "")), "longe": true}
	for k: String in extra:
		d[k] = extra[k]
	Barramento.emitir(nome, d)


static func _oficio(f: Dictionary, p: Dictionary, anos: float, rng: RandomNumberGenerator) -> String:
	var prof := str(f.get("profissao", "sem_oficio"))
	if bool(f.get("fora_da_lei", false)):
		return ""
	if anos >= 62.0 and prof != "sem_oficio" and rng.randf() < 0.02:
		f["profissao_antes"] = prof
		f["profissao"] = "sem_oficio"
		f["aposentado"] = true
		Cronica.registrar("profissao", "%s se aposentou." % f.get("nome", ""), [str(f.get("id", ""))], "", "local")
		_evento("mudou_profissao", f, {"de": prof, "para": "sem_oficio"})
		return "aposentou"
	# larga o ofício: medo num ofício perigoso, ou pobreza num ofício que não dá
	if prof != "sem_oficio" and not bool(f.get("aposentado", false)) and str(f.get("faccao", "")) == "":
		var medo := prof in ["soldado", "guarda", "aventureiro"] and float(p.get("coragem", 0.5)) < 0.35
		var pobre := prof in ["lavrador", "artesao", "comerciante", "taverneiro"] and Inventario.ouro(f) < 3 and float(p.get("ambicao", 0.5)) > 0.55
		if (medo or pobre) and rng.randf() < 0.03:
			f["profissao_antes"] = prof
			f["profissao"] = "sem_oficio"
			f["largou_dia"] = Relogio.dia()
			Cronica.registrar("profissao", "%s largou o ofício de %s." % [f.get("nome", ""), str(Registro.obter("profissoes", prof).get("nome", prof)).to_lower()], [str(f.get("id", ""))], "", "local")
			_evento("mudou_profissao", f, {"de": prof, "para": "sem_oficio", "motivo": "medo" if medo else "pobreza"})
			return "largou_oficio"
	if prof == "sem_oficio" and not bool(f.get("aposentado", false)) and anos < 55.0 and Relogio.dia() - int(f.get("largou_dia", -99)) > 7 and rng.randf() < 0.06:
		var nova := "lavrador"
		var cor := float(p.get("coragem", 0.5))
		if cor > 0.65 and float(p.get("agressividade", 0.3)) > 0.4:
			nova = "soldado"
		elif float(p.get("ganancia", 0.4)) > 0.6:
			nova = "comerciante"
		elif float(p.get("curiosidade", 0.5)) > 0.65 and cor > 0.5:
			nova = "aventureiro"
		elif float(p.get("sociabilidade", 0.5)) > 0.65:
			nova = "taverneiro"
		elif rng.randf() < 0.4:
			nova = "artesao"
		if not Registro.existe("profissoes", nova):
			return ""
		f["profissao"] = nova
		Cronica.registrar("profissao", "%s virou %s." % [f.get("nome", ""), str(Registro.obter("profissoes", nova).get("nome", nova)).to_lower()], [str(f.get("id", ""))], "", "local")
		_evento("mudou_profissao", f, {"de": prof, "para": nova})
		return "trabalho"
	# aventureiro corajoso e ganancioso vira caçador de recompensas
	if prof == "aventureiro" and not bool(f.get("cacador", false)) and float(p.get("ganancia", 0.4)) > 0.5 and float(p.get("coragem", 0.5)) > 0.6 and rng.randf() < 0.05:
		f["cacador"] = true
		Cronica.registrar("profissao", "%s passou a caçar recompensas." % f.get("nome", ""), [str(f.get("id", ""))], "", "local")
		_evento("mudou_profissao", f, {"de": prof, "para": "cacador"})
		return "cacador"
	return ""


static func _base(f: Dictionary) -> Dictionary:
	if f.has("atributos"):
		var a: Dictionary = f["atributos"]
		if not a.has("base"):
			a["base"] = {}
		return a["base"]
	if not f.has("atributos_base"):
		f["atributos_base"] = {}
	return f["atributos_base"]


static func _treinar(f: Dictionary, p: Dictionary, rng: RandomNumberGenerator) -> void:
	var luta := LUTA.has(str(f.get("profissao", ""))) or bool(f.get("fora_da_lei", false))
	var ambicao := float(p.get("ambicao", 0.5))
	if not luta and ambicao < 0.7:
		return
	if rng.randf() > (0.5 if luta else 0.25):
		return
	var b := _base(f)
	var at: String = ["forca", "agilidade", "resistencia"][rng.randi() % 3]
	var atual := float(b.get(at, 10.0))
	# o mesmo passo do treino do jogador, sem passar do teto de gente comum
	if atual < 40.0:
		b[at] = snappedf(atual + 0.2 * (0.5 + ambicao), 0.01)


## 1.5: quem está longe lê os livros que tem e, às vezes, estuda uma peça da
## própria esfera (mais quem é curioso, sacerdote ou mestre).
static func _estudar(f: Dictionary, p: Dictionary, rng: RandomNumberGenerator) -> String:
	if not Conhecimento.ler_livros(f).is_empty():
		return "leu"
	var esfera := str(f.get("esfera", ""))
	if esfera == "":
		return ""
	var chance := 0.006 * (0.5 + float(p.get("curiosidade", 0.5))) * (2.0 if str(f.get("profissao", "")) == "sacerdote" or bool(f.get("mestre", false)) else 1.0)
	if rng.randf() > chance:
		return ""
	var falta: Array = Conhecimento.pecas_da_esfera(esfera).filter(func(t: String) -> bool: return not Conhecimento.pecas(f).has(t))
	if falta.is_empty():
		return ""
	Conhecimento.aprender_peca(f, str(falta[rng.randi() % falta.size()]), "estudo")
	return "estudou"


static func _meditar(f: Dictionary, p: Dictionary, rng: RandomNumberGenerator) -> String:
	var esfera := str(f.get("esfera", ""))
	if esfera == "":
		return ""
	var perc := float(_base(f).get("percepcao", 10.0))
	var chance := 0.004 * (perc / 10.0) * (0.5 + float(p.get("curiosidade", 0.5))) * (1.5 if str(f.get("profissao", "")) == "sacerdote" else 1.0)
	if rng.randf() > chance:
		return ""
	var sabe: Array = f.get("magias", [])
	# 1.5: só junta magia cujas peças já sabe (igual ao jogador na meditação)
	var novas: Array = Registro.todos("magias").filter(func(d: Dictionary) -> bool: return str(d.get("esfera", "")) == esfera and not sabe.has(str(d["id"])) and not bool(d.get("global", false)) and Conhecimento.sabe_as_pecas(f, d))
	if novas.is_empty():
		return ""
	var d: Dictionary = novas[rng.randi() % novas.size()]
	sabe.append(str(d["id"]))
	f["magias"] = sabe
	Renome.ganhar(f, 100.0 if str(d.get("raridade", "")) != "lendaria" else 500.0, "descoberta")
	Cronica.registrar("descoberta", "%s descobriu a função %s meditando." % [f.get("nome", ""), d.get("nome", d["id"])], [str(f.get("id", ""))], "", "regiao")
	_evento("descobriu_magia", f, {"magia": str(d["id"])})
	return "descobriu"


static func _mestre(f: Dictionary) -> String:
	if bool(f.get("mestre", false)):
		return ""
	var esfera := str(f.get("esfera", ""))
	var da_esfera := (f.get("magias", []) as Array).filter(func(id: String) -> bool: return str(Registro.obter("magias", id).get("esfera", "")) == esfera).size()
	if da_esfera < 5 or float(f.get("renome", 0.0)) < 300.0:
		return ""
	f["mestre"] = true
	var nome_esfera := str(Registro.obter("esferas", esfera).get("nome", esfera))
	Cronica.registrar("mestre", "%s tornou-se mestre da esfera %s." % [f.get("nome", ""), nome_esfera], [str(f.get("id", ""))], "", "reino")
	_evento("virou_mestre", f, {"esfera": esfera})
	return "mestre"


static func _largar_crime(f: Dictionary, p: Dictionary, rng: RandomNumberGenerator) -> String:
	if not bool(f.get("fora_da_lei", false)):
		return ""
	if Inventario.ouro(f) < 30 or float(p.get("honestidade", 0.5)) < 0.35 or rng.randf() > 0.03:
		return ""
	f["fora_da_lei"] = false
	(f.get("hostis", []) as Array).erase("viajantes")
	f["profissao"] = str(f.get("profissao_antes", "sem_oficio"))
	f.erase("grupo")
	Cronica.registrar("profissao", "%s largou a vida de fora da lei." % f.get("nome", ""), [str(f.get("id", ""))], "", "local")
	_evento("mudou_profissao", f, {"de": "fora_da_lei", "para": f["profissao"]})
	return "largou"


## Reino infeliz ou lugar destruído: a pessoa vai para outro povoado.
static func _migrar(soc: Sociedade, f: Dictionary, p: Dictionary, rng: RandomNumberGenerator) -> String:
	var m := soc.mundo
	if m == null or bool(f.get("fora_da_lei", false)):
		return ""
	var pp: Array = f.get("posicao", [0, 0, 0])
	var aqui := Vector3(float(pp[0]), float(pp[1]), float(pp[2]))
	var reg := m.regiao_em(aqui)
	var reino := str(reg.get("reino", ""))
	var destruido := bool(soc.regioes_destruidas.has(str(reg.get("id", ""))))
	var infeliz := reino != "" and soc.reinos.has(reino) and float(soc.reinos[reino].get("animo", 0.6)) < 0.3
	if not destruido and not infeliz:
		return ""
	if rng.randf() > (0.25 if destruido else 0.01 * (1.0 - float(p.get("lealdade", 0.5)))):
		return ""
	var destinos: Array = Registro.todos("regioes").filter(func(r: Dictionary) -> bool:
		return str(r.get("id", "")) != str(reg.get("id", "")) and str(r.get("tipo", "")) == "povoado" and not soc.regioes_destruidas.has(str(r["id"])))
	if destinos.is_empty():
		return ""
	var dest: Dictionary = destinos[rng.randi() % destinos.size()]
	var c := Economia._centro(dest)
	c.y = m.altura(c.x, c.z)
	f["posicao"] = [c.x + rng.randf_range(-8, 8), c.y, c.z + rng.randf_range(-8, 8)]
	f["casa"] = {}
	f["trabalho"] = {}
	var de_onde := str(reg.get("nome", "um lugar"))
	if str(dest.get("reino", "")) != "" and str(dest.get("reino", "")) != str(f.get("reino", "")):
		f["reino_antes"] = f.get("reino", "")
		f["reino"] = str(dest["reino"])
	Cronica.registrar("migracao", "%s deixou %s e foi morar em %s." % [f.get("nome", ""), de_onde, dest.get("nome", "")], [str(f.get("id", ""))], str(dest.get("nome", "")), "regiao")
	_evento("migrou", f, {"de": str(reg.get("id", "")), "para": str(dest["id"])})
	return "migrou"


static func _rivalidades(regs: Dictionary, rng: RandomNumberGenerator) -> Array:
	var r: Array = []
	for id: String in regs:
		var f: Dictionary = regs[id]
		if str(f.get("estado", "")) == "morto":
			continue
		var orgulho := float((f.get("personalidade", {}) as Dictionary).get("orgulho", 0.5))
		if orgulho < 0.6:
			continue
		for oid: String in (f.get("relacoes", {}) as Dictionary):
			var rel: Dictionary = f["relacoes"][oid]
			if float(rel.get("afinidade", 0.0)) <= -50.0 and str(rel.get("tipo", "")) != "rival" and rng.randf() < 0.2:
				rel["tipo"] = "rival"
				var o: Dictionary = regs.get(oid, {})
				Cronica.registrar("rivalidade", "%s e %s viraram rivais." % [f.get("nome", ""), o.get("nome", "alguém")], [id, oid], "", "local")
				_evento("rivalidade", f, {"outro": oid})
				r.append("rival")
	return r


## Quem mata alguém querido vira alvo de vingança (família e amigos próximos).
static func vinganca(regs: Dictionary, morto: String, assassino: String) -> int:
	if assassino == "" or morto == "":
		return 0
	var n := 0
	for id: String in regs:
		var f: Dictionary = regs[id]
		if id == assassino or str(f.get("estado", "")) == "morto":
			continue
		var rel: Dictionary = (f.get("relacoes", {}) as Dictionary).get(morto, {})
		if rel.is_empty():
			continue
		var querido := str(rel.get("tipo", "")) in ["familia", "amigo", "mestre", "discipulo", "companheiro"] or float(rel.get("afinidade", 0.0)) >= 60.0
		if not querido:
			continue
		var hs: Array = f.get("hostis", [])
		if not hs.has(assassino):
			hs.append(assassino)
		f["hostis"] = hs
		Relacoes.mudar_afinidade_f(f, assassino, -80.0)
		Memoria.lembrar(f, {"tipo": "vinganca", "quem": assassino, "texto": "Quem matou %s vai pagar." % (regs.get(morto, {}) as Dictionary).get("nome", ""), "viu": true, "peso": 4.0})
		_evento("vinganca", f, {"outro": assassino})
		n += 1
	return n


## O que aconteceu na região chega como boato a quem mora perto.
static func _boatos(soc: Sociedade, regs: Dictionary, rng: RandomNumberGenerator) -> void:
	var m := soc.mundo
	if m == null:
		return
	var hoje := Relogio.dia()
	var recentes: Array = Cronica.entradas.filter(func(e: Dictionary) -> bool:
		return hoje - int(e.get("dia", -99)) <= 7 and str(e.get("alcance", "local")) in ["regiao", "reino", "mundo"])
	if recentes.is_empty():
		return
	recentes = recentes.slice(maxi(0, recentes.size() - 30))
	for id: String in regs:
		var f: Dictionary = regs[id]
		if str(f.get("estado", "")) == "morto" or rng.randf() > 0.3:
			continue
		var e: Dictionary = recentes[rng.randi() % recentes.size()]
		if (e.get("participantes", []) as Array).has(id):
			continue
		if str(e.get("alcance", "")) == "regiao" and e.get("posicao") is Array:
			var pe: Array = e["posicao"]
			var pf: Array = f.get("posicao", [0, 0, 0])
			if Vector2(float(pe[0]) - float(pf[0]), float(pe[2]) - float(pf[2])).length() > 600.0:
				continue
		Memoria.lembrar(f, {"tipo": str(e.get("tipo", "")), "evento": str(e.get("id", "")), "texto": str(e.get("texto", "")), "local": str(e.get("local", "")),
			"viu": false, "confianca": 0.5, "peso": 1.0})



## Vizinhos convivem: cada um encontra alguém que mora perto e a afinidade
## sobe aos poucos (mais com quem é sociável e parecido). Da mesma esfera e
## com afinidade alta viram parceiros — perto do jogador, sincronizam na luta.
static func _amizades(regs: Dictionary, rng: RandomNumberGenerator) -> Array:
	var r: Array = []
	var celulas := {}
	for id: String in regs:
		var f: Dictionary = regs[id]
		if str(f.get("estado", "")) == "morto" or bool(f.get("preso", false)):
			continue
		var p: Array = f.get("posicao", [0, 0, 0])
		var c := Vector2i(floori(float(p[0]) / 48.0), floori(float(p[2]) / 48.0))
		if not celulas.has(c):
			celulas[c] = []
		(celulas[c] as Array).append(id)
	for c2: Vector2i in celulas:
		var ids: Array = celulas[c2]
		if ids.size() < 2:
			continue
		for id2: String in ids:
			var f: Dictionary = regs[id2]
			var oid: String = ids[rng.randi() % ids.size()]
			if oid == id2:
				continue
			var o: Dictionary = regs[oid]
			var hs: Array = f.get("hostis", [])
			if hs.has(oid) or bool(f.get("fora_da_lei", false)) != bool(o.get("fora_da_lei", false)):
				continue
			var pf: Dictionary = f.get("personalidade", {})
			var po: Dictionary = o.get("personalidade", {})
			var ganho := 1.0 + (float(pf.get("sociabilidade", 0.5)) + float(po.get("sociabilidade", 0.5))) * 1.5
			if str(f.get("esfera", "")) == str(o.get("esfera", "")):
				ganho *= 1.3
			if float(pf.get("crueldade", 0.25)) > 0.7:
				ganho *= 0.3
			var antes := Relacoes.afinidade_f(f, oid)
			if antes <= -20.0:
				continue
			Relacoes.mudar_afinidade_f(f, oid, ganho)
			Relacoes.mudar_afinidade_f(o, id2, ganho * 0.8)
			var ja := ((f.get("relacoes", {}) as Dictionary).get(oid, {}) as Dictionary).has("amigos_desde")
			if not ja and Relacoes.afinidade_f(f, oid) >= 60.0 and Relacoes.afinidade_f(o, id2) >= 60.0:
				for par: Array in [[f, oid], [o, id2]]:
					var rel: Dictionary = (par[0] as Dictionary)["relacoes"][par[1]]
					rel["amigos_desde"] = Relogio.dia()
				var mesma := str(f.get("esfera", "")) == str(o.get("esfera", ""))
				Cronica.registrar("amizade", "%s e %s ficaram amigos%s." % [f.get("nome", ""), o.get("nome", ""), " (a mesma esfera: podem sincronizar)" if mesma else ""], [id2, oid], "", "local")
				_evento("amizade", f, {"outro": oid, "sincronia": mesma})
				r.append("amizade")
	return r
