class_name Meditacao
extends RefCounted
## Meditar: a pessoa tenta uma ordem de peças e selos. Se for a senha de uma
## magia da esfera dela que ainda não conhece, descobre a magia (a senha é a
## ordem das peças, completada com selos: ver Magias.senha). Regra do
## criador: com 2 peças certas no lugar certo a energia vibra; quem tem mais
## percepção também vê quantas estão certas. Cada tentativa custa tempo do
## mundo e um pouco de energia, e treina a pessoa. Jogador e NPC iguais.

const MINUTOS_POR_TENTATIVA := 15.0
const ENERGIA_POR_TENTATIVA := 5.0
const PERCEPCAO_PARA_CONTAR := 16.0
const MAX_PECAS := 8   # senha: as peças e os selos (4 a 6 passos; magia longa um pouco mais)


## Magias que esta pessoa pode descobrir meditando (da esfera dela, que ainda
## não conhece, e de que já sabe todas as peças: 1.5).
static func possiveis(p: Pessoa) -> Array:
	var r: Array = []
	var esf := str(p.ficha.get("esfera", ""))
	for d: Dictionary in Registro.todos("magias"):
		if str(d.get("esfera", "")) == esf and not p.conjurador.conhece(str(d["id"])) and Conhecimento.sabe_as_pecas(p.ficha, d):
			r.append(d)
	return r


static func tentar(p: Pessoa, sequencia: Array) -> Dictionary:
	var r := {"descobriu": "", "vibra": false, "certas": -1, "tamanho_certo": false}
	if sequencia.is_empty():
		return r
	# só as peças que a pessoa conhece (os selos todo mundo conhece)
	for s: Variant in sequencia:
		if not Conhecimento.conhece_peca(p.ficha, str(s)):
			r["desconhecida"] = str(s)
			return r
	if not Relogio.pausado:
		Relogio.avancar(MINUTOS_POR_TENTATIVA)
	p.atributos.energia = maxf(0.0, p.atributos.energia - ENERGIA_POR_TENTATIVA)
	Evolucao.treinar(p, "energia_max", 0.6)
	Evolucao.treinar(p, "percepcao", 0.3)
	Evolucao.treinar(p, "dominio", 0.25)
	Evolucao.treinar(p, "fluxo", 0.25)
	Evolucao.ganhar_xp(p, 2.0, "meditacao")
	var melhor := 0
	for d: Dictionary in possiveis(p):
		var senha := Magias.senha(Magias.normalizar(d))
		if senha == sequencia:
			p.conjurador.aprender(str(d["id"]))
			r["descobriu"] = str(d["id"])
			Barramento.emitir("descobriu_magia", {"alvo": str(p.ficha.get("id", "")), "magia": d["id"], "posicao": p.global_position})
			Cronica.registrar("descoberta", "%s descobriu %s meditando." % [p.ficha.get("nome", ""), d.get("nome", "")],
				[str(p.ficha.get("id", ""))], p.mundo.nome_lugar(p.global_position) if p.mundo else "", "local" if str(d.get("raridade", "")) != "lendaria" else "reino",
				{"posicao": p.global_position, "magia": str(d.get("nome", ""))})
			return r
		var certas := 0
		for i in mini(senha.size(), sequencia.size()):
			if senha[i] == sequencia[i]:
				certas += 1
		if certas > melhor:
			melhor = certas
			r["tamanho_certo"] = senha.size() == sequencia.size()
	r["vibra"] = melhor >= 2
	if p.atributos.valor("percepcao") >= PERCEPCAO_PARA_CONTAR:
		r["certas"] = melhor
	Barramento.emitir("meditou", {"alvo": str(p.ficha.get("id", "")), "vibra": r["vibra"]})
	return r


## Ensinar: quem conhece uma magia "pode ser ensinada" passa para outra pessoa.
static func ensinar(de: Pessoa, para: Pessoa, id: String) -> bool:
	var d := Registro.obter("magias", id)
	if d.is_empty() or not de.conjurador.conhece(id) or str(d.get("aprender", "ensinavel")) != "ensinavel":
		return false
	if para.conjurador.conhece(id):
		return false
	# 1.5: só se aprende o que é da própria esfera
	if str(d.get("esfera", "")) != str(para.ficha.get("esfera", "")):
		return false
	para.conjurador.aprender(id)
	Barramento.emitir("ensinou", {"origem": str(de.ficha.get("id", "")), "alvo": str(para.ficha.get("id", "")), "magia": id})
	return true
