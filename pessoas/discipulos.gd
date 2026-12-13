class_name Discipulos
extends RefCounted
## Mestre e discípulos (IA_MUNDO_VIVO 10 e 11): o mestre de uma esfera aceita
## gente jovem e com vontade de aprender da mesma esfera; o discípulo perto do
## mestre aprende as funções que ele sabe e treina mais rápido, até se formar.
## Vale para NPCs (sozinhos, um passo por dia) e para o jogador (pede na
## conversa). Os números ficam no Registro "vida" (padrao).

const PADRAO := {
	"mestre_discipulos": 3,          # quantos um mestre aceita de cada vez
	"discipulo_idade": [12.0, 30.0], # quem pode virar discípulo
	"discipulo_chance_dia": 0.05,    # um mestre com vaga procura um por dia, com esta chance
	"discipulo_perto": 300.0,        # até onde o mestre conhece gente para aceitar e ensinar (m)
	"aprender_chance_dia": 0.03,     # chance por dia de aprender uma função (vezes percepção/10)
	"formar_parte": 0.6,             # sabendo esta parte das funções do mestre, se forma
	"desconto_discipulo": 0.5,       # o mestre ensina o discípulo por este tanto do preço
}


static func regras() -> Dictionary:
	var r := PADRAO.duplicate(true)
	if Registro.existe("vida", "padrao"):
		var v := Registro.obter("vida", "padrao")
		for k: String in PADRAO:
			if v.has(k):
				r[k] = v[k]
	return r


static func mestre_de(f: Dictionary) -> String:
	return str(f.get("mestre_id", ""))


## `d` vira discípulo de `m`. Devolve "" ou o motivo de não dar.
static func tomar(m: Dictionary, d: Dictionary) -> String:
	var rg := regras()
	var mid := str(m.get("id", ""))
	var did := str(d.get("id", ""))
	if not bool(m.get("mestre", false)):
		return "Não é mestre."
	if str(m.get("esfera", "")) != str(d.get("esfera", "")):
		return "Ensina só gente da esfera dele."
	if mestre_de(d) != "":
		return "Já tem mestre."
	var ds: Array = m.get("discipulos", [])
	if ds.size() >= int(rg["mestre_discipulos"]):
		return "Já tem discípulos demais."
	ds.append(did)
	m["discipulos"] = ds
	d["mestre_id"] = mid
	Relacoes.ligar(m, did, "discipulo")
	Relacoes.ligar(d, mid, "mestre")
	Relacoes.mudar_afinidade_f(m, did, 20.0)
	Relacoes.mudar_afinidade_f(d, mid, 25.0)
	Cronica.registrar("discipulo", "%s virou discípulo de %s." % [d.get("nome", ""), m.get("nome", "")], [did, mid], "", "local")
	Barramento.emitir("discipulo", {"origem": mid, "alvo": did, "jogador": did == "jogador"})
	return ""


## O que o mestre sabe da esfera dele e o discípulo ainda não.
static func a_aprender(m: Dictionary, d: Dictionary) -> Array:
	var esf := str(m.get("esfera", ""))
	var sabe: Array = d.get("magias", [])
	return (m.get("magias", []) as Array).filter(func(id: Variant) -> bool:
		return not sabe.has(id) and str(Registro.obter("magias", str(id)).get("esfera", "")) == esf and not bool(Registro.obter("magias", str(id)).get("global", false)))


## O dia de mestres e discípulos (NPCs): mestre com vaga procura alguém; quem
## é discípulo e está perto do mestre aprende e treina; quem já sabe o
## bastante se forma. `pessoas`: id -> Pessoa de quem tem corpo agora.
static func dia(fichas: Dictionary, pessoas: Dictionary, rng: RandomNumberGenerator) -> Array:
	var rg := regras()
	var feitos: Array = []
	var faixa: Array = rg["discipulo_idade"]
	# quem tem corpo: a posição de agora
	for pid: String in pessoas:
		var pc: Variant = pessoas[pid]
		if pc is Pessoa and is_instance_valid(pc) and fichas.has(pid):
			var gp := (pc as Pessoa).global_position
			(fichas[pid] as Dictionary)["posicao"] = [gp.x, gp.y, gp.z]
	for mid: String in fichas.keys():
		var m: Dictionary = fichas[mid]
		if not bool(m.get("mestre", false)) or str(m.get("estado", "")) == "morto" or mid == "jogador":
			continue
		# limpa quem morreu ou se foi
		var ds: Array = (m.get("discipulos", []) as Array).filter(func(x: Variant) -> bool:
			return fichas.has(str(x)) and str((fichas[str(x)] as Dictionary).get("estado", "")) != "morto" and mestre_de(fichas[str(x)]) == mid)
		m["discipulos"] = ds
		if ds.size() < int(rg["mestre_discipulos"]) and rng.randf() < float(rg["discipulo_chance_dia"]):
			var melhor := ""
			var nota := 0.9
			for did: String in fichas:
				var d: Dictionary = fichas[did]
				if did == mid or did == "jogador" or str(d.get("estado", "")) == "morto" or mestre_de(d) != "" or bool(d.get("mestre", false)):
					continue
				if str(d.get("esfera", "")) != str(m.get("esfera", "")):
					continue
				var a := Idade.anos(d)
				if a < float(faixa[0]) or a > float(faixa[1]) or _longe(m, d) > float(rg["discipulo_perto"]):
					continue
				var pd: Dictionary = d.get("personalidade", {})
				var n := float(pd.get("ambicao", 0.5)) + float(pd.get("curiosidade", 0.5)) + Relacoes.afinidade_f(d, mid) / 100.0
				if n > nota:
					nota = n
					melhor = did
			if melhor != "" and tomar(m, fichas[melhor]) == "":
				feitos.append("discipulo")
	# os discípulos aprendem
	for did2: String in fichas.keys():
		var d2: Dictionary = fichas[did2]
		var mid2 := mestre_de(d2)
		if mid2 == "" or did2 == "jogador" or str(d2.get("estado", "")) == "morto" or not fichas.has(mid2):
			continue
		var m2: Dictionary = fichas[mid2]
		if str(m2.get("estado", "")) == "morto" or _longe(m2, d2) > float(rg["discipulo_perto"]):
			continue
		var r := ensinar_um_dia(m2, d2, pessoas.get(did2), rng)
		if r != "":
			feitos.append(r)
	return feitos


## Um dia de aula: treina (mais que sozinho), talvez aprende uma função e,
## sabendo o bastante, se forma. Devolve "aprendeu", "formou" ou "".
static func ensinar_um_dia(m: Dictionary, d: Dictionary, corpo: Variant, rng: RandomNumberGenerator) -> String:
	var rg := regras()
	var at: String = ["forca", "agilidade", "resistencia", "percepcao", "fluxo", "forca_funcional"][rng.randi() % 6]
	if corpo is Pessoa and is_instance_valid(corpo):
		Evolucao.treinar(corpo as Pessoa, at, 3.0)
	else:
		var b := VidaMundo._base(d)
		var v := float(b.get(at, 10.0))
		if v < 45.0:
			b[at] = snappedf(v + 0.3, 0.01)
	var faltam := a_aprender(m, d)
	var total := faltam.size() + (d.get("magias", []) as Array).filter(func(id: Variant) -> bool: return (m.get("magias", []) as Array).has(id)).size()
	var perc := float(VidaMundo._base(d).get("percepcao", 10.0))
	if corpo is Pessoa and is_instance_valid(corpo):
		perc = (corpo as Pessoa).atributos.valor("percepcao")
	if not faltam.is_empty() and rng.randf() < float(rg["aprender_chance_dia"]) * maxf(perc, 1.0) / 10.0:
		var mid := str(faltam[rng.randi() % faltam.size()])
		if corpo is Pessoa and is_instance_valid(corpo):
			(corpo as Pessoa).conjurador.aprender(mid)
		else:
			var sabe: Array = d.get("magias", [])
			sabe.append(mid)
			d["magias"] = sabe
		Cronica.registrar("aprendeu", "%s aprendeu %s com o mestre %s." % [d.get("nome", ""), Registro.obter("magias", mid).get("nome", mid), m.get("nome", "")],
			[str(d.get("id", "")), str(m.get("id", ""))], "", "local")
		Barramento.emitir("aprendeu_com_mestre", {"alvo": str(d.get("id", "")), "origem": str(m.get("id", "")), "magia": mid, "longe": not corpo is Pessoa})
		faltam = a_aprender(m, d)
		if total > 0 and float(total - faltam.size()) / float(total) >= float(rg["formar_parte"]):
			formar(m, d)
			return "formou"
		return "aprendeu"
	return ""


## O discípulo se forma: deixa de ser discípulo (o laço de mestre fica).
static func formar(m: Dictionary, d: Dictionary) -> void:
	var did := str(d.get("id", ""))
	d.erase("mestre_id")
	d["formado_por"] = str(m.get("id", ""))
	(m.get("discipulos", []) as Array).erase(did)
	Renome.ganhar(d, 40.0, "formou")
	Renome.ganhar(m, 25.0, "ensinou")
	Cronica.registrar("formou", "%s se formou com o mestre %s." % [d.get("nome", ""), m.get("nome", "")], [did, str(m.get("id", ""))], "", "local")
	Barramento.emitir("formou", {"alvo": did, "origem": str(m.get("id", ""))})


static func _longe(a: Dictionary, b: Dictionary) -> float:
	var pa: Array = a.get("posicao", [0, 0, 0])
	var pb: Array = b.get("posicao", [0, 0, 0])
	return Vector2(float(pa[0]) - float(pb[0]), float(pa[2]) - float(pb[2])).length()
