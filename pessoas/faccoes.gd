class_name Faccoes
extends RefCounted
## Facções (documento de renome, R-03 a R-05): fundar em poucos cliques,
## recrutar (a pessoa avalia), cargos, tesouro, salário diário em ouro (pago
## uma vez por dia, sem cobrar duas vezes), atraso derruba a lealdade e quem
## fica sem lealdade deserta. Ordens simples (seguir, defender, patrulhar,
## treinar, voltar). NPC e jogador usam as mesmas regras. Ficam no estado da
## Sociedade (vão para o save).

const TIPOS := ["Ordem", "Companhia", "Guilda", "Bando", "Clã"]
const CARGOS := ["Líder", "Comandante", "Membro"]
const ORDENS := {"livre": "Cada um cuida da vida", "seguir": "Seguir o líder", "defender": "Defender um lugar", "patrulhar": "Patrulhar", "treinar": "Treinar", "voltar": "Voltar para casa"}


static func todas() -> Dictionary:
	return Sociedade.atual.faccoes if Sociedade.atual else {}


static func de(f: Dictionary) -> Dictionary:
	return todas().get(str(f.get("faccao", "")), {})


static func fundar(lider: Dictionary, nome: String, tipo: String) -> Dictionary:
	var fs := todas()
	var id := Registro.slug(nome)
	while fs.has(id):
		id += "_2"
	var fa := {"id": id, "nome": nome, "tipo": tipo, "lider": str(lider.get("id", "")), "fundador": str(lider.get("id", "")), "membros": {str(lider.get("id", "")): "Líder"},
		"tesouro": 0, "salario": 5, "lealdade": {}, "atrasos": {}, "dia_pago": Relogio.dia(), "ordem": "livre", "fundada": Relogio.dia()}
	fs[id] = fa
	lider["faccao"] = id
	Renome.ganhar(lider, 50.0, "fundou")
	Renome.feito(lider, "faccao_relevante", 0)
	Cronica.registrar("faccao", "%s fundou %s." % [lider.get("nome", ""), nome], [str(lider.get("id", ""))], "", "regiao")
	Barramento.emitir("faccao_fundada", {"faccao": id, "lider": str(lider.get("id", ""))})
	return fa


## A pessoa topa entrar? Afinidade com o líder, renome dele, salário, lealdade e ambição.
static func vontade(npc: Dictionary, fa: Dictionary, lider: Dictionary) -> Array:
	var p: Dictionary = npc.get("personalidade", {})
	var af := Relacoes.afinidade_f(npc, str(fa.get("lider", "")))
	if str(lider.get("id", "")).begins_with("jogador"):
		af = maxf(af, Relacoes.afinidade_f(npc, "jogador"))
	var v := 0.15 + af / 100.0 * 0.45 + float(lider.get("renome", 0.0)) / 2000.0 * 0.25 + float(fa.get("salario", 0)) / 40.0 * 0.2
	v += float(p.get("ambicao", 0.5)) * 0.15 + float(p.get("lealdade", 0.5)) * 0.1 - float(p.get("prudencia", 0.5)) * 0.1
	if str(npc.get("faccao", "")) != "":
		v -= 0.4
	return [clampf(v, 0.0, 1.0), "afinidade %.0f, salário %d" % [af, int(fa.get("salario", 0))]]


static func recrutar(npc: Dictionary, fa: Dictionary, lider: Dictionary) -> String:
	var vv := vontade(npc, fa, lider)
	if float(vv[0]) < 0.5:
		return "%s não quer entrar (%s)." % [npc.get("nome", ""), vv[1]]
	var id := str(npc.get("id", ""))
	fa["membros"][id] = "Membro"
	fa["lealdade"][id] = 0.6 + float((npc.get("personalidade", {}) as Dictionary).get("lealdade", 0.5)) * 0.3
	npc["faccao"] = str(fa["id"])
	Barramento.emitir("entrou_faccao", {"alvo": id, "faccao": fa["id"]})
	return ""


static func sair(npc: Dictionary, fa: Dictionary, motivo := "saiu") -> void:
	var id := str(npc.get("id", ""))
	(fa["membros"] as Dictionary).erase(id)
	(fa["lealdade"] as Dictionary).erase(id)
	npc.erase("faccao")
	if motivo == "desertou":
		Relacoes.mudar_afinidade_f(npc, str(fa.get("lider", "")), -20.0)
		Cronica.registrar("desercao", "%s abandonou %s." % [npc.get("nome", ""), fa.get("nome", "")], [id], "", "local")


## Um dia: paga o salário de cada membro uma vez; sem ouro, atrasa e a lealdade cai.
static func dia(fa: Dictionary, fichas: Dictionary) -> Array:
	var hoje := Relogio.dia()
	if int(fa.get("dia_pago", -1)) >= hoje:
		return []
	fa["dia_pago"] = hoje
	var desertores: Array = []
	for id: String in (fa["membros"] as Dictionary).keys():
		if id == str(fa.get("lider", "")):
			continue
		var sal := int(fa.get("salario", 0))
		var f: Dictionary = fichas.get(id, {})
		if int(fa.get("tesouro", 0)) >= sal:
			fa["tesouro"] = int(fa["tesouro"]) - sal
			if not f.is_empty():
				Inventario.mudar_ouro(f, sal)
			fa["lealdade"][id] = minf(1.0, float(fa["lealdade"].get(id, 0.6)) + 0.02)
			fa["atrasos"][id] = 0
		else:
			fa["atrasos"][id] = int(fa["atrasos"].get(id, 0)) + 1
			fa["lealdade"][id] = float(fa["lealdade"].get(id, 0.6)) - 0.15
			if float(fa["lealdade"][id]) < 0.2:
				desertores.append(id)
	for d: String in desertores:
		if fichas.has(d):
			sair(fichas[d], fa, "desertou")
		else:
			(fa["membros"] as Dictionary).erase(d)
	return desertores
