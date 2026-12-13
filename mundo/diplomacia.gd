class_name Diplomacia
extends RefCounted
## Diplomacia (RENOME_FACCOES_EXERCITOS 06, IA_MUNDO_VIVO 10): reinos e
## facções. Relações aliado, neutro, rival, hostil e em guerra (pelos valores,
## com limites editáveis) e tratados: aliança, paz, tributo, comércio e
## embaixada. Os reinos decidem sozinhos, um passo por dia, pela relação,
## pela força e pelo ânimo. Números no Registro "diplomacia" (padrao).

const PADRAO := {
	"aliado": 50.0, "rival": -20.0, "hostil": -45.0,   # limites da relação (a guerra já começa em -60)
	"alianca_chance": 0.05, "embaixada_chance": 0.03, "comercio_chance": 0.05,
	"embaixada_por_dia": 0.6,        # quanto a embaixada sobe a relação por dia
	"comercio_por_dia": 0.004,       # parte da população que vira tesouro (cada lado) por dia
	"tributo_parte": 0.02,           # parte do tesouro que o tributário paga por dia
	"tributo_dias": 60, "paz_dias": 60,
	"aliado_entra_chance": 0.6,      # aliado de quem é atacado entra na guerra
}

const NOMES := {"aliado": "Aliado", "neutro": "Neutro", "rival": "Rival", "hostil": "Hostil", "guerra": "Em guerra"}
const TRATADOS := {"alianca": "Aliança", "paz": "Paz", "tributo": "Tributo", "comercio": "Comércio", "embaixada": "Embaixada"}


static func regras() -> Dictionary:
	var r := PADRAO.duplicate()
	if Registro.existe("diplomacia", "padrao"):
		r.merge(Registro.obter("diplomacia", "padrao"), true)
	return r


## Como `a` está com `b`: aliado, neutro, rival, hostil ou guerra.
static func estado(soc: Sociedade, a: String, b: String) -> String:
	if soc.em_guerra(a, b):
		return "guerra"
	if tem(soc, a, b, "alianca"):
		return "aliado"
	var rg := regras()
	var rel := minf(soc.relacao(a, b), soc.relacao(b, a))
	if rel >= float(rg["aliado"]):
		return "aliado"
	if rel <= float(rg["hostil"]):
		return "hostil"
	if rel <= float(rg["rival"]):
		return "rival"
	return "neutro"


static func tem(soc: Sociedade, a: String, b: String, tipo: String) -> bool:
	return not achar(soc, a, b, tipo).is_empty()


static func achar(soc: Sociedade, a: String, b: String, tipo: String) -> Dictionary:
	for t: Dictionary in soc.tratados:
		if str(t["tipo"]) == tipo and ((t["a"] == a and t["b"] == b) or (t["a"] == b and t["b"] == a and tipo != "tributo")):
			return t
	return {}


## Faz um tratado (tributo: `a` paga a `b`). Devolve o tratado.
static func firmar(soc: Sociedade, tipo: String, a: String, b: String, dias := 0) -> Dictionary:
	if a == b or not soc.reinos.has(a) or not soc.reinos.has(b):
		return {}
	var velho := achar(soc, a, b, tipo)
	if not velho.is_empty():
		return velho
	var t := {"tipo": tipo, "a": a, "b": b, "desde": Relogio.dia()}
	if dias > 0:
		t["ate"] = Relogio.dia() + dias
	soc.tratados.append(t)
	var na := str(soc.reinos[a].get("nome", a))
	var nb := str(soc.reinos[b].get("nome", b))
	var texto := ""
	match tipo:
		"alianca":
			texto = "%s e %s fizeram uma aliança." % [na, nb]
		"paz":
			texto = "%s e %s assinaram a paz." % [na, nb]
		"tributo":
			texto = "%s passou a pagar tributo a %s." % [na, nb]
		"comercio":
			texto = "%s e %s abriram comércio." % [na, nb]
		"embaixada":
			texto = "%s e %s trocaram embaixadas." % [na, nb]
	Cronica.registrar("tratado", texto, [], "", "mundo")
	Barramento.emitir("tratado", {"tipo": tipo, "a": a, "b": b})
	return t


static func desfazer(soc: Sociedade, t: Dictionary, motivo := "") -> void:
	soc.tratados.erase(t)
	Barramento.emitir("tratado_fim", {"tipo": t["tipo"], "a": t["a"], "b": t["b"], "motivo": motivo})


## Um dia de diplomacia entre os reinos: os tratados fazem efeito e vencem;
## os reinos decidem novos (aliança, embaixada, comércio, tributo para sair
## da guerra perdendo) e os aliados entram nas guerras uns dos outros.
static func dia(soc: Sociedade, rng: RandomNumberGenerator) -> Array:
	var rg := regras()
	var feitos: Array = []
	var hoje := Relogio.dia()
	for t: Dictionary in soc.tratados.duplicate():
		var a := str(t["a"])
		var b := str(t["b"])
		if not soc.reinos.has(a) or not soc.reinos.has(b) or (t.has("ate") and hoje > int(t["ate"])):
			desfazer(soc, t, "venceu")
			continue
		match str(t["tipo"]):
			"tributo":
				var paga := floorf(float(soc.reinos[a].get("tesouro", 0.0)) * float(rg["tributo_parte"]))
				soc.reinos[a]["tesouro"] = float(soc.reinos[a]["tesouro"]) - paga
				soc.reinos[b]["tesouro"] = float(soc.reinos[b].get("tesouro", 0.0)) + paga
			"embaixada":
				for par: Array in [[a, b], [b, a]]:
					var rl: Dictionary = soc.reinos[par[0]].get("relacoes", {})
					rl[par[1]] = clampf(float(rl.get(par[1], 0.0)) + float(rg["embaixada_por_dia"]), -100.0, 100.0)
					soc.reinos[par[0]]["relacoes"] = rl
			"comercio":
				if soc.em_guerra(a, b):
					desfazer(soc, t, "guerra")
					continue
				for k: String in [a, b]:
					soc.reinos[k]["tesouro"] = float(soc.reinos[k].get("tesouro", 0.0)) + float(soc.reinos[k].get("populacao", 1000.0)) * float(rg["comercio_por_dia"])
			"alianca":
				if minf(soc.relacao(a, b), soc.relacao(b, a)) < 0.0 or soc.em_guerra(a, b):
					desfazer(soc, t, "rompeu")
					Cronica.registrar("tratado", "A aliança entre %s e %s acabou." % [soc.reinos[a].get("nome", a), soc.reinos[b].get("nome", b)], [], "", "mundo")
	var ids: Array = soc.reinos.keys()
	for i in ids.size():
		for j in range(i + 1, ids.size()):
			var x: String = ids[i]
			var y: String = ids[j]
			var rel := minf(soc.relacao(x, y), soc.relacao(y, x))
			if soc.em_guerra(x, y):
				# perdendo feio há uns dias: oferece tributo em troca da paz
				var g := _guerra(soc, x, y)
				var ex := float(soc.reinos[x].get("exercito", 0.0))
				var ey := float(soc.reinos[y].get("exercito", 0.0))
				var fraco := x if ex < ey * 0.5 else (y if ey < ex * 0.5 else "")
				if fraco != "" and hoje - int(g.get("desde", hoje)) >= 5 and rng.randf() < 0.15:
					var forte := y if fraco == x else x
					soc._paz(g, "%s pediu a paz e vai pagar tributo a %s." % [soc.reinos[fraco].get("nome", fraco), soc.reinos[forte].get("nome", forte)])
					firmar(soc, "tributo", fraco, forte, int(rg["tributo_dias"]))
					firmar(soc, "paz", x, y, int(rg["paz_dias"]))
					feitos.append("tributo")
				continue
			if rel >= float(rg["aliado"]) and not tem(soc, x, y, "alianca") and rng.randf() < float(rg["alianca_chance"]):
				firmar(soc, "alianca", x, y)
				feitos.append("alianca")
			if rel >= 10.0 and not tem(soc, x, y, "comercio") and rng.randf() < float(rg["comercio_chance"]):
				firmar(soc, "comercio", x, y)
				feitos.append("comercio")
			if rel > float(rg["hostil"]) and rel < float(rg["aliado"]) and not tem(soc, x, y, "embaixada") and rng.randf() < float(rg["embaixada_chance"]):
				firmar(soc, "embaixada", x, y, 120)
				feitos.append("embaixada")
	return feitos


static func _guerra(soc: Sociedade, a: String, b: String) -> Dictionary:
	for g: Dictionary in soc.guerras:
		if (g["a"] == a and g["b"] == b) or (g["a"] == b and g["b"] == a):
			return g
	return {}


## Começou uma guerra entre `a` e `b`: os aliados de cada lado podem entrar.
static func guerra_comecou(soc: Sociedade, a: String, b: String, rng: RandomNumberGenerator) -> Array:
	var rg := regras()
	var entraram: Array = []
	for t: Dictionary in soc.tratados.duplicate():
		if str(t["tipo"]) != "alianca":
			continue
		for par: Array in [[a, b], [b, a]]:
			var atacado: String = par[0]
			var inimigo: String = par[1]
			var aliado := str(t["b"]) if str(t["a"]) == atacado else (str(t["a"]) if str(t["b"]) == atacado else "")
			if aliado == "" or aliado == inimigo or soc.em_guerra(aliado, inimigo) or tem(soc, aliado, inimigo, "alianca"):
				continue
			if rng.randf() < float(rg["aliado_entra_chance"]) * (0.5 + float(soc.reinos[aliado].get("animo", 0.5))):
				soc.guerras.append({"a": aliado, "b": inimigo, "desde": Relogio.dia(), "por_alianca": atacado})
				Cronica.registrar("guerra", "%s entrou na guerra ao lado de %s." % [soc.reinos[aliado].get("nome", aliado), soc.reinos[atacado].get("nome", atacado)], [], "", "mundo")
				Barramento.emitir("guerra", {"a": aliado, "b": inimigo, "alianca": atacado})
				entraram.append(aliado)
	return entraram


# ---------------------------------------------------------------- facções

## Como a facção `a` está com a `b`: aliado, neutro ou inimigo.
static func faccao_estado(soc: Sociedade, a: String, b: String) -> String:
	var fa: Dictionary = soc.faccoes.get(a, {})
	if (fa.get("aliados", []) as Array).has(b):
		return "aliado"
	if (fa.get("inimigos", []) as Array).has(b):
		return "inimigo"
	return "neutro"


static func faccao_mudar(soc: Sociedade, a: String, b: String, estado_novo: String) -> void:
	for par: Array in [[a, b], [b, a]]:
		var f: Dictionary = soc.faccoes.get(par[0], {})
		if f.is_empty():
			continue
		var al: Array = f.get("aliados", [])
		var ini: Array = f.get("inimigos", [])
		al.erase(par[1])
		ini.erase(par[1])
		if estado_novo == "aliado":
			al.append(par[1])
		elif estado_novo == "inimigo":
			ini.append(par[1])
		f["aliados"] = al
		f["inimigos"] = ini
	var na := str(soc.faccoes.get(a, {}).get("nome", a))
	var nb := str(soc.faccoes.get(b, {}).get("nome", b))
	var txt: String = {"aliado": "%s e %s se aliaram.", "inimigo": "%s e %s viraram inimigos.", "neutro": "%s e %s fizeram as pazes."}.get(estado_novo, "%s e %s") % [na, nb]
	Cronica.registrar("faccao", txt, [], "", "regiao")
	Barramento.emitir("faccao_relacao", {"a": a, "b": b, "estado": estado_novo})


## Um dia das facções de NPCs: bando e ordem se estranham; líderes que se
## gostam aliam as facções; líderes que se odeiam viram inimigos.
static func faccoes_dia(soc: Sociedade, fichas: Dictionary, rng: RandomNumberGenerator) -> Array:
	var feitos: Array = []
	var ids: Array = soc.faccoes.keys()
	for i in ids.size():
		for j in range(i + 1, ids.size()):
			var a: String = ids[i]
			var b: String = ids[j]
			var fa: Dictionary = soc.faccoes[a]
			var fb: Dictionary = soc.faccoes[b]
			var la := str(fa.get("lider", ""))
			var lb := str(fb.get("lider", ""))
			if la == "jogador" or lb == "jogador":
				continue
			var atual := faccao_estado(soc, a, b)
			var bando := (str(fa.get("tipo", "")) == "Bando") != (str(fb.get("tipo", "")) == "Bando")
			var af := (Relacoes.afinidade_f(fichas.get(la, {}), lb) + Relacoes.afinidade_f(fichas.get(lb, {}), la)) * 0.5
			var novo := atual
			if bando or af <= -40.0:
				novo = "inimigo"
			elif af >= 40.0 and str(fa.get("tipo", "")) != "Bando":
				novo = "aliado"
			elif atual == "inimigo" and af > -10.0 and not bando:
				novo = "neutro"
			if novo != atual and rng.randf() < 0.3:
				faccao_mudar(soc, a, b, novo)
				feitos.append(novo)
	return feitos


## A facção do jogador propõe algo a outra: o líder NPC aceita pela afinidade
## com o jogador e pela relação das duas. Devolve o texto.
static func propor_faccao(soc: Sociedade, minha: String, outra: String, proposta: String, jogador_f: Dictionary) -> String:
	var fb: Dictionary = soc.faccoes.get(outra, {})
	if fb.is_empty():
		return "Essa facção não existe mais."
	var lb := str(fb.get("lider", ""))
	var lider_f: Dictionary = Vivencia.ficha_de(lb)
	var af := Relacoes.afinidade_f(lider_f, "jogador") if not lider_f.is_empty() else 0.0
	match proposta:
		"aliado":
			if str(fb.get("tipo", "")) == "Bando" and str(soc.faccoes.get(minha, {}).get("tipo", "")) != "Bando":
				return "%s não se alia com quem não é do crime." % fb.get("nome", outra)
			if af < 20.0 and faccao_estado(soc, minha, outra) != "aliado":
				return "%s não confia em você o bastante." % lider_f.get("nome", "O líder")
			faccao_mudar(soc, minha, outra, "aliado")
			return "Agora vocês são aliados de %s." % fb.get("nome", outra)
		"inimigo":
			faccao_mudar(soc, minha, outra, "inimigo")
			if not lider_f.is_empty():
				Relacoes.mudar_afinidade_f(lider_f, "jogador", -30.0)
			return "%s agora é inimiga." % fb.get("nome", outra)
		"neutro":
			if faccao_estado(soc, minha, outra) == "inimigo" and af < -20.0:
				return "%s não quer saber de paz." % lider_f.get("nome", "O líder")
			faccao_mudar(soc, minha, outra, "neutro")
			return "Ficou tudo em paz com %s." % fb.get("nome", outra)
	return ""


## Membros de facções inimigas brigam quando se veem.
static func faccoes_inimigas(a: Pessoa, b: Pessoa) -> bool:
	var soc := Sociedade.atual
	if soc == null:
		return false
	var fa := str(a.ficha.get("faccao", ""))
	var fb := str(b.ficha.get("faccao", ""))
	if fa == "" or fb == "" or fa == fb:
		return false
	return ((soc.faccoes.get(fa, {}) as Dictionary).get("inimigos", []) as Array).has(fb)


static func faccoes_aliadas(a: Dictionary, b: Dictionary) -> bool:
	var soc := Sociedade.atual
	if soc == null:
		return false
	var fa := str(a.get("faccao", ""))
	var fb := str(b.get("faccao", ""))
	if fa == "" or fb == "" or fa == fb:
		return false
	return ((soc.faccoes.get(fa, {}) as Dictionary).get("aliados", []) as Array).has(fb)
