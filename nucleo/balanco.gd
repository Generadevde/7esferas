class_name Balanco
extends RefCounted
## Balanço do jogo (PLANO_100, parte 18): tabelas tiradas dos dados e das
## mesmas fórmulas do jogo (dano, defesa, fome, sede, XP), e a primeira hora
## simulada de quem começa (pelo começo do ofício e da ambição). Gera
## docs/BALANCO.md (ferramentas/balanco.gd) e é conferido em teste_balanco.

## 1 segundo de jogo = 1 minuto do mundo (Relogio.escala = 1).
const MIN_POR_SEG := 1.0


static func _golpe(id: String) -> Dictionary:
	return Registro.obter("golpes", id) if Registro.existe("golpes", id) else {}


## Dano por golpe e por segundo de uma arma (golpe leve da família, força 10,
## sem crítico) contra quem tem a defesa dada.
static func dano_arma(d: Dictionary, forca := 10.0, defesa_alvo := 0.0) -> Dictionary:
	var fam := Registro.obter("familias_arma", Armas.familia_do_item(d))
	var g := _golpe(str(fam.get("leve", "soco_1")))
	var at: Dictionary = d.get("ataque", {})
	var base := float(at.get("dano", g.get("dano", 7))) * float(g.get("mult", 1.0))
	var golpe := base * (0.55 + forca / 22.0)
	golpe *= 1.0 - defesa_alvo / (defesa_alvo + 60.0)
	var dur := maxf(0.2, float(g.get("duracao", 0.5)) / maxf(0.3, float(at.get("velocidade", 1.0))))
	return {"golpe": golpe, "dps": golpe / dur, "duracao": dur, "alcance": float(at.get("alcance", g.get("alcance", 1.3)))}


static func tabela_armas() -> Array:
	var r: Array = []
	for d: Dictionary in Registro.todos("itens"):
		if str(d.get("tipo", "")) != "arma" or (d.get("ataque", {}) as Dictionary).is_empty():
			continue
		var x := dano_arma(d)
		r.append({"id": d["id"], "nome": str(d.get("nome", d["id"])), "familia": Armas.familia_do_item(d), "dano": float(d["ataque"].get("dano", 0)),
			"golpe": x["golpe"], "dps": x["dps"], "alcance": x["alcance"], "valor": int(d.get("valor", 0)), "raridade": str(d.get("raridade", ""))})
	r.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a["dps"]) > float(b["dps"]))
	return r


## Dano de uma magia somando as peças (o "dano" de cada uma vezes os
## projéteis/acertos), sem maestria nem carga.
static func dano_magia(m: Dictionary) -> float:
	var t := 0.0
	for p: Dictionary in m.get("pecas", []):
		var dn := float(p.get("dano", 0.0))
		if dn <= 0.0:
			continue
		var n := maxf(1.0, float(p.get("quantidade", p.get("projeteis", 1))))
		if p.has("duracao") and p.has("intervalo"):
			n *= maxf(1.0, float(p["duracao"]) / maxf(0.1, float(p["intervalo"])))
		t += dn * n
	return t


static func tabela_magias() -> Array:
	var r: Array = []
	for m: Dictionary in Registro.todos("magias"):
		var dn := dano_magia(m)
		var custo := float(m.get("custo", 0))
		r.append({"id": m["id"], "nome": str(m.get("nome", m["id"])), "esfera": str(m.get("esfera", "")), "custo": custo,
			"recarga": float(m.get("recarga", 0)), "dano": dn, "por_energia": dn / maxf(1.0, custo), "raridade": str(m.get("raridade", ""))})
	return r


static func horas_para_esvaziar(nec: String) -> float:
	return float(Registro.obter("necessidades", nec).get("horas_para_esvaziar", 24.0)) if Registro.existe("necessidades", nec) else 24.0


## Quanto tempo de jogo (minutos reais) cada comida e bebida segura.
static func tabela_comida() -> Array:
	var r: Array = []
	var hf := horas_para_esvaziar("fome")
	var hs := horas_para_esvaziar("sede")
	for d: Dictionary in Registro.todos("itens"):
		var c: Dictionary = d.get("consumivel", {})
		if not (c.has("fome") or c.has("sede")):
			continue
		var mf := float(c.get("fome", 0.0)) / 100.0 * hf * 60.0 / 60.0 / MIN_POR_SEG
		var ms := float(c.get("sede", 0.0)) / 100.0 * hs * 60.0 / 60.0 / MIN_POR_SEG
		r.append({"id": d["id"], "nome": str(d.get("nome", d["id"])), "fome": float(c.get("fome", 0.0)), "sede": float(c.get("sede", 0.0)),
			"min_fome": mf, "min_sede": ms, "valor": int(d.get("valor", 0))})
	r.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a["min_fome"]) + float(a["min_sede"]) > float(b["min_fome"]) + float(b["min_sede"]))
	return r


static func tabela_xp(ate := 10) -> Array:
	var r: Array = []
	var total := 0
	for n in range(1, ate + 1):
		total += Evolucao.xp_para(n)
		r.append({"nivel": n, "para_o_proximo": Evolucao.xp_para(n), "total": total, "derrotas_iguais": int(ceil(Evolucao.xp_para(n) / (25.0 * n)))})
	return r


## Precos de base por tipo de item: [tipo, quantos, menor, mediano, maior].
static func tabela_precos() -> Array:
	var por := {}
	for d: Dictionary in Registro.todos("itens"):
		var t := str(d.get("tipo", "?"))
		if not por.has(t):
			por[t] = []
		por[t].append(int(d.get("valor", 0)))
	var r: Array = []
	for t2: String in por:
		var l: Array = por[t2]
		l.sort()
		r.append([t2, l.size(), l[0], l[l.size() / 2], l[l.size() - 1]])
	r.sort_custom(func(a: Array, b: Array) -> bool: return int(a[3]) > int(b[3]))
	return r


## Um bicho (vida, defesa, mordida) para a simulação.
static func bicho(esp: String, nivel := 1) -> Dictionary:
	var e := Registro.obter("especies", esp)
	var at: Dictionary = e.get("atributos", {})
	var g := _golpe("mordida")
	var rg := NivelRegiao.regras()
	var mult := func(k: String) -> float: return 1.0 + float(rg.get(k, 0.0)) * (nivel - 1)
	var forca := float(at.get("forca", 10.0)) * float(mult.call("forca"))
	return {"nome": str(e.get("nome", esp)), "nivel": nivel, "vida": float(at.get("vida_max", 100.0)) * float(mult.call("vida_max")),
		"defesa": float(at.get("defesa", 5.0)) * float(mult.call("defesa")) + float(at.get("resistencia", 10.0)) * float(mult.call("resistencia")) * 0.5,
		"golpe": float(g.get("dano", 8)) * (0.55 + forca / 22.0), "intervalo": float(g.get("duracao", 0.5)) + 0.9}


## A primeira hora (60 minutos reais = 60 horas do mundo) de quem começa com
## esse ofício e essa ambição. Regras do jogador simulado: come quando a fome
## passa de 60% vazia, bebe quando a sede passa de 60% (do cantil ou, sem
## cantil, num rio a cada vez que precisa: 1 minuto de desvio), encontra uma
## alcateia (`grupo` lobos, que mordem juntos) a cada 20 minutos (acerta 70%
## dos golpes; cada lobo acerta 45% das mordidas) e descansa entre as lutas
## (a vida volta pelo regen). Devolve o resumo e a linha do tempo (um
## registro a cada 10 minutos).
## Uma luta contra `grupo` lobos, passo a passo (0,1 s): usa a melhor magia
## de dano que sabe enquanto tem energia e a recarga deixa (as de área pegam
## todos), senão bate com a arma. Devolve {vida, energia, mortos, tempo}.
static func luta_alcateia(vida: float, energia: float, defesa: float, golpe_j: Dictionary, magia: Dictionary, grupo: int, lobo: Dictionary) -> Dictionary:
	var hp: Array = []
	for k in grupo:
		hp.append(float(lobo["vida"]))
	var t := 0.0
	var prox_golpe := 0.0
	var recarga := 0.0
	var mordidas: Array = []
	for k2 in grupo:
		mordidas.append(0.3 * k2)
	var dano_m := dano_magia(magia) if not magia.is_empty() else 0.0
	var area := false
	for p: Dictionary in magia.get("pecas", []):
		if float(p.get("raio", 0.0)) >= 2.5 or str(p.get("tipo", "")) in ["explodir", "onda", "area"]:
			area = true
	var reduz := 1.0 - float(lobo["defesa"]) / (float(lobo["defesa"]) + 60.0)
	var red_j := 1.0 - defesa / (defesa + 60.0)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	while t < 120.0 and vida > 0.0 and hp.any(func(h: float) -> bool: return h > 0.0):
		t += 0.1
		energia = minf(100.0, energia + float(Atributos.PADRAO["regen_energia"]) * 0.1)
		recarga -= 0.1
		prox_golpe -= 0.1
		if prox_golpe <= 0.0:
			if dano_m > 0.0 and recarga <= 0.0 and energia >= float(magia.get("custo", 999)):
				energia -= float(magia["custo"])
				recarga = float(magia.get("recarga", 3.0))
				prox_golpe = 0.8
				for i in hp.size():
					if float(hp[i]) > 0.0 and rng.randf() < 0.8:
						hp[i] = float(hp[i]) - dano_m * reduz
						if not area:
							break
			else:
				prox_golpe = float(golpe_j["duracao"])
				for i2 in hp.size():
					if float(hp[i2]) > 0.0:
						if rng.randf() < 0.7:
							hp[i2] = float(hp[i2]) - float(golpe_j["golpe"])
						break
		for k3 in hp.size():
			if float(hp[k3]) <= 0.0:
				continue
			mordidas[k3] = float(mordidas[k3]) - 0.1
			if float(mordidas[k3]) <= 0.0:
				mordidas[k3] = float(lobo["intervalo"])
				if rng.randf() < 0.45:
					vida -= float(lobo["golpe"]) * red_j
	var mortos := hp.filter(func(h: float) -> bool: return h <= 0.0).size()
	return {"vida": vida, "energia": energia, "mortos": mortos, "tempo": t}


static func primeira_hora(oficio: String, ambicao := "mais_forte", grupo := 3, esfera := "") -> Dictionary:
	var pl := Comeco.plano(oficio, ambicao)
	var arma := {}
	for id: String in pl["equip"]:
		var d := Registro.obter("itens", id)
		if str(d.get("tipo", "")) == "arma":
			arma = d
	var inv := {}
	for par: Array in pl["itens"]:
		inv[str(par[0])] = int(inv.get(str(par[0]), 0)) + int(par[1])
	var vida_max := float(Atributos.PADRAO["vida_max"])
	var regen := float(Atributos.PADRAO["regen_vida"])
	var defesa := float(Atributos.PADRAO["defesa"]) + float(Atributos.PADRAO["resistencia"]) * 0.5
	var vida := vida_max
	var fome := 100.0
	var sede := 100.0
	var hf := horas_para_esvaziar("fome")
	var hs := horas_para_esvaziar("sede")
	var lobo := bicho("lobo")
	var golpe_j := dano_arma(arma, 10.0, float(lobo["defesa"])) if not arma.is_empty() else {"golpe": 7.0 * (0.55 + 10.0 / 22.0) * (1.0 - float(lobo["defesa"]) / (float(lobo["defesa"]) + 60.0)), "duracao": 0.5}
	# a melhor magia de dano que nasce sabendo (se a esfera foi dada)
	var magia := {}
	if esfera != "":
		for mid: String in Conjurador.iniciais(esfera):
			var md := Registro.obter("magias", mid)
			if dano_magia(md) > dano_magia(magia):
				magia = md
	var energia := 100.0
	var xp := 0.0
	var nivel := 1
	var mortes := 0
	var refeicoes := 0
	var goles := 0
	var idas_rio := 0
	var pior_vida := vida
	var linha: Array = []
	var lutas := 0
	var mortes_em: Array = []
	for minuto in range(1, 61):
		# 1 minuto real = 1 hora do mundo
		fome = maxf(0.0, fome - 100.0 / hf)
		sede = maxf(0.0, sede - 100.0 / hs)
		vida = minf(vida_max, vida + regen * 60.0)
		if fome < 40.0:
			var melhor := ""
			var mv := 0.0
			for id2: String in inv:
				var c: Dictionary = Registro.obter("itens", id2).get("consumivel", {})
				if int(inv[id2]) > 0 and float(c.get("fome", 0.0)) > mv:
					mv = float(c.get("fome", 0.0))
					melhor = id2
			if melhor != "":
				inv[melhor] = int(inv[melhor]) - 1
				fome = minf(100.0, fome + mv)
				sede = minf(100.0, sede + float(Registro.obter("itens", melhor).get("consumivel", {}).get("sede", 0.0)))
				refeicoes += 1
		if sede < 40.0:
			var gole := ""
			var gv := 0.0
			for id3: String in inv:
				var c3: Dictionary = Registro.obter("itens", id3).get("consumivel", {})
				if int(inv[id3]) > 0 and float(c3.get("sede", 0.0)) > gv:
					gv = float(c3.get("sede", 0.0))
					gole = id3
			if gole != "":
				inv[gole] = int(inv[gole]) - 1
				sede = minf(100.0, sede + gv)
				goles += 1
			else:
				sede = 100.0
				idas_rio += 1
		if minuto % 20 == 10:
			lutas += 1
			# os lobos têm o nível da região naquela hora (sobe com os dias)
			lobo = bicho("lobo", NivelRegiao.nivel(null, Vector3.ZERO, minuto * 60.0))
			golpe_j = dano_arma(arma, 10.0, float(lobo["defesa"])) if not arma.is_empty() else {"golpe": 7.0 * (0.55 + 10.0 / 22.0) * (1.0 - float(lobo["defesa"]) / (float(lobo["defesa"]) + 60.0)), "duracao": 0.5}
			var res := luta_alcateia(vida, energia, defesa, golpe_j, magia, grupo, lobo)
			vida = float(res["vida"])
			energia = float(res["energia"])
			pior_vida = minf(pior_vida, vida)
			for k5 in int(res["mortos"]):
				xp += Evolucao.xp_derrota_niveis(nivel, int(lobo["nivel"]))
				while xp >= Evolucao.xp_para(nivel):
					xp -= Evolucao.xp_para(nivel)
					nivel += 1
					vida_max += float(Evolucao.POR_NIVEL["vida_max"])
			if vida <= 0.0:
				mortes += 1
				mortes_em.append(lutas)
				vida = vida_max
		energia = minf(100.0, energia + float(Atributos.PADRAO["regen_energia"]) * 60.0)
		if minuto % 10 == 0:
			linha.append({"minuto": minuto, "vida": vida, "fome": fome, "sede": sede, "nivel": nivel, "xp": xp})
	var sobra := 0
	for id4: String in inv:
		var c4: Dictionary = Registro.obter("itens", id4).get("consumivel", {})
		if c4.has("fome"):
			sobra += int(inv[id4])
	return {"oficio": oficio, "ambicao": ambicao, "arma": str(arma.get("nome", "punhos")), "magia": str(magia.get("nome", "")), "lutas": lutas, "mortes": mortes, "mortes_em": mortes_em,
		"pior_vida": pior_vida, "nivel": nivel, "refeicoes": refeicoes, "goles": goles, "idas_rio": idas_rio, "comida_sobrando": sobra,
		"ouro": int(pl["ouro"]), "fome_final": fome, "sede_final": sede, "linha": linha, "golpe": float(golpe_j["golpe"])}


static func _mortes_txt(h: Dictionary) -> String:
	if int(h["mortes"]) == 0:
		return "0"
	return "%d (luta %s)" % [int(h["mortes"]), ", ".join((h["mortes_em"] as Array).map(func(x: int) -> String: return str(x)))]


## O texto de docs/BALANCO.md (ferramentas/balanco.gd grava).
static func gerar_doc() -> String:
	var L: Array = []
	L.append("# Balanço — tabelas do jogo")
	L.append("")
	L.append("Gerado por `ferramentas/balanco.gd` a partir dos dados e das mesmas fórmulas do jogo (nucleo/balanco.gd). Rode de novo depois de mexer nos dados.")
	L.append("")
	L.append("**Ritmo do tempo:** 1 segundo de jogo = 1 minuto do mundo. Uma hora jogando = 60 horas do mundo (2,5 dias). A fome esvazia em %d horas do mundo (%d min jogando) e a sede em %d (%d min jogando)." % [int(horas_para_esvaziar("fome")), int(horas_para_esvaziar("fome")), int(horas_para_esvaziar("sede")), int(horas_para_esvaziar("sede"))])
	L.append("")
	L.append("## Primeira hora simulada (por ofício)")
	L.append("")
	L.append("Jogador novo (nível 1, atributos de base), o kit do começo, uma alcateia de 3 lobos a cada 20 minutos (minutos 10, 30 e 50; os lobos têm o nível da região na hora: 1, 1 e 2, porque a região sobe 1 nível a cada 2 dias do mundo e a hora jogando é 2,5 dias). Os lobos mordem juntos; o jogador acerta 70% dos golpes, cada lobo acerta 45% das mordidas; come com a fome em 40%, bebe com a sede em 40% (do cantil ou num rio). Não conta magia, esquiva, defesa nem fugir: é o pior caso de quem só bate.")
	L.append("")
	L.append("| Ofício | Arma | Dano/golpe no lobo | Menor vida | Mortes (em quais lutas) | Nível ao fim | Refeições | Goles | Idas ao rio | Comida sobrando | Ouro |")
	L.append("|---|---|---|---|---|---|---|---|---|---|---|")
	for of: String in (Comeco.regras()["oficios"] as Dictionary):
		var h := primeira_hora(of)
		L.append("| %s | %s | %.1f | %d | %s | %d | %d | %d | %d | %d | %d |" % [str(Registro.obter("profissoes", of).get("nome", of)), h["arma"], float(h["golpe"]), int(maxf(0.0, float(h["pior_vida"]))), _mortes_txt(h), int(h["nivel"]), int(h["refeicoes"]), int(h["goles"]), int(h["idas_rio"]), int(h["comida_sobrando"]), int(h["ouro"])])
	L.append("")
	L.append("### Com a magia que nasce sabendo (sem ofício, de punhos)")
	L.append("")
	L.append("A mesma hora, usando a melhor magia de dano que a esfera dá ao nascer enquanto tem energia (as de área pegam todos os lobos).")
	L.append("")
	L.append("| Esfera | Magia | Menor vida | Mortes (em quais lutas) | Nível ao fim |")
	L.append("|---|---|---|---|---|")
	for es: Dictionary in Registro.todos("esferas"):
		var h2 := primeira_hora("sem_oficio", "mais_forte", 3, str(es["id"]))
		L.append("| %s | %s | %d | %s | %d |" % [str(es.get("nome", es["id"])), h2["magia"] if str(h2["magia"]) != "" else "(nenhuma de dano)", int(maxf(0.0, float(h2["pior_vida"]))), _mortes_txt(h2), int(h2["nivel"])])
	L.append("")
	L.append("## Armas (golpe leve, força 10, sem crítico, alvo sem defesa)")
	L.append("")
	L.append("| Arma | Família | Dano | Dano/golpe | Dano/segundo | Alcance | Valor | Raridade |")
	L.append("|---|---|---|---|---|---|---|---|")
	for a: Dictionary in tabela_armas():
		L.append("| %s | %s | %d | %.1f | %.1f | %.1f | %d | %s |" % [a["nome"], a["familia"], int(a["dano"]), float(a["golpe"]), float(a["dps"]), float(a["alcance"]), int(a["valor"]), a["raridade"]])
	L.append("")
	L.append("## Comida e bebida (quanto segura, em minutos jogando)")
	L.append("")
	L.append("| Item | Fome | Sede | Min. de fome | Min. de sede | Valor |")
	L.append("|---|---|---|---|---|---|")
	for c: Dictionary in tabela_comida():
		L.append("| %s | %d | %d | %.0f | %.0f | %d |" % [c["nome"], int(c["fome"]), int(c["sede"]), float(c["min_fome"]), float(c["min_sede"]), int(c["valor"])])
	L.append("")
	L.append("## Experiência")
	L.append("")
	L.append("| Nível | XP para o próximo | XP total | Derrotas de alguém do mesmo nível |")
	L.append("|---|---|---|---|")
	for x: Dictionary in tabela_xp(12):
		L.append("| %d | %d | %d | %d |" % [x["nivel"], x["para_o_proximo"], x["total"], x["derrotas_iguais"]])
	L.append("")
	L.append("## Preços de base por tipo de item")
	L.append("")
	L.append("| Tipo | Itens | Menor | Mediano | Maior |")
	L.append("|---|---|---|---|---|")
	for p: Array in tabela_precos():
		L.append("| %s | %d | %d | %d | %d |" % p)
	L.append("")
	var mg := tabela_magias()
	var por_esf := {}
	for m: Dictionary in mg:
		var e := str(m["esfera"])
		if not por_esf.has(e):
			por_esf[e] = []
		por_esf[e].append(m)
	L.append("## Magias por esfera (dano somado das peças, sem maestria nem carga)")
	L.append("")
	L.append("| Esfera | Magias | Custo médio | Recarga média (s) | Dano médio (das que dão dano) | Dano por energia |")
	L.append("|---|---|---|---|---|---|")
	for e2: String in por_esf:
		var l: Array = por_esf[e2]
		var com_dano := l.filter(func(m: Dictionary) -> bool: return float(m["dano"]) > 0.0)
		var cm := 0.0
		var rc := 0.0
		for m2: Dictionary in l:
			cm += float(m2["custo"])
			rc += float(m2["recarga"])
		var dm := 0.0
		var pe := 0.0
		for m3: Dictionary in com_dano:
			dm += float(m3["dano"])
			pe += float(m3["por_energia"])
		L.append("| %s | %d | %.0f | %.1f | %.0f | %.1f |" % [str(Registro.obter("esferas", e2).get("nome", e2)), l.size(), cm / maxf(1, l.size()), rc / maxf(1, l.size()), dm / maxf(1, com_dano.size()), pe / maxf(1, com_dano.size())])
	L.append("")
	L.append("## Magias que mais dão dano por energia (as 15 primeiras)")
	L.append("")
	L.append("| Magia | Esfera | Custo | Recarga | Dano | Dano/energia |")
	L.append("|---|---|---|---|---|---|")
	mg.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a["por_energia"]) > float(b["por_energia"]))
	for m4: Dictionary in mg.slice(0, 15):
		L.append("| %s | %s | %d | %.1f | %.0f | %.1f |" % [m4["nome"], str(Registro.obter("esferas", str(m4["esfera"])).get("nome", m4["esfera"])), int(m4["custo"]), float(m4["recarga"]), float(m4["dano"]), float(m4["por_energia"])])
	return "\n".join(L) + "\n"
