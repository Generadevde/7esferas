class_name Traicao
extends RefCounted
## Traição (IA_MUNDO_VIVO 10: "traições", "companheiros poderão abandonar
## pessoas nas quais perderam a confiança"). Companheiro, membro de facção ou
## aliado que tem pouca lealdade, pouca honestidade e muita ganância (ou que
## perdeu a confiança em quem segue) pode trair: leva ouro, larga quem seguia
## e, se é cruel e o outro está ferido, ataca. Ninguém trai por sorteio puro:
## o risco sai da personalidade e da afinidade. Números no Registro
## "vida" (padrao).

const PADRAO := {
	"traicao_limiar": 0.55,        # risco acima disto pode trair
	"traicao_chance_dia": 0.25,    # por dia: (risco - limiar) × isto
	"traicao_leva": 0.3,           # parte do ouro que o traidor leva (× ganância)
	"abandono_afinidade": -15.0,   # companheiro com afinidade abaixo disto vai embora
}


static func regras() -> Dictionary:
	var r := PADRAO.duplicate()
	if Registro.existe("vida", "padrao"):
		var v := Registro.obter("vida", "padrao")
		for k: String in PADRAO:
			if v.has(k):
				r[k] = v[k]
	return r


## Quanto `f` está perto de trair quem segue (0 a 1).
static func risco(f: Dictionary, lider_id: String) -> float:
	var p: Dictionary = f.get("personalidade", {})
	var af := Relacoes.afinidade_f(f, lider_id)
	var r := (1.0 - float(p.get("lealdade", 0.5))) * 0.4 + (1.0 - float(p.get("honestidade", 0.6))) * 0.3 \
		+ float(p.get("ganancia", 0.4)) * 0.2 + float(p.get("crueldade", 0.25)) * 0.1 - af / 200.0
	return clampf(r, 0.0, 1.0)


## O dia das traições: companheiros (do jogador e de NPCs) e membros de facção.
static func dia(soc: Sociedade, fichas: Dictionary, pessoas: Dictionary, rng: RandomNumberGenerator) -> Array:
	var rg := regras()
	var feitos: Array = []
	for id: String in fichas.keys():
		var f: Dictionary = fichas[id]
		if id == "jogador" or str(f.get("estado", "")) == "morto":
			continue
		var lid := str(f.get("companheiro_de", ""))
		if lid == "":
			continue
		# perdeu a confiança: só vai embora
		if Relacoes.afinidade_f(f, lid) < float(rg["abandono_afinidade"]):
			abandonar(f, lid, pessoas.get(id))
			feitos.append("abandonou")
			continue
		var rs := risco(f, lid)
		if rs > float(rg["traicao_limiar"]) and rng.randf() < (rs - float(rg["traicao_limiar"])) * float(rg["traicao_chance_dia"]):
			trair(f, lid, "companheiro", pessoas.get(id), pessoas.get(lid) if pessoas.has(lid) else MarcasPessoa.achar_pessoa(lid))
			feitos.append("traiu")
	for fid: String in soc.faccoes.keys():
		var fa: Dictionary = soc.faccoes[fid]
		var lid2 := str(fa.get("lider", ""))
		for mid: String in (fa.get("membros", {}) as Dictionary).keys():
			if mid == lid2 or mid == "jogador" or not fichas.has(mid):
				continue
			var lealdade := float((fa.get("lealdade", {}) as Dictionary).get(mid, 0.6))
			var rs2 := risco(fichas[mid], lid2) + (0.5 - lealdade) * 0.4
			if rs2 > float(rg["traicao_limiar"]) and rng.randf() < (rs2 - float(rg["traicao_limiar"])) * float(rg["traicao_chance_dia"]) * 0.5:
				trair_faccao(fichas[mid], fa)
				feitos.append("traiu_faccao")
	return feitos


## Perdeu a confiança: deixa de seguir, sem levar nada.
static func abandonar(f: Dictionary, lider_id: String, corpo: Variant = null) -> void:
	if corpo is Pessoa and is_instance_valid(corpo):
		Companheiros.dispensar(corpo)
	else:
		f.erase("companheiro_de")
	Cronica.registrar("abandono", "%s deixou de seguir %s." % [f.get("nome", ""), _nome(lider_id)], [str(f.get("id", "")), lider_id], "", "local")
	Barramento.emitir("abandonou", {"origem": str(f.get("id", "")), "alvo": lider_id})


## Trai quem segue: leva ouro (se é ganancioso), larga e, se é cruel e o
## outro está ferido e perto, ataca.
static func trair(f: Dictionary, lider_id: String, tipo: String, corpo: Variant = null, corpo_lider: Variant = null) -> Dictionary:
	var rg := regras()
	var p: Dictionary = f.get("personalidade", {})
	var lf: Dictionary = Vivencia.ficha_de(lider_id)
	if lider_id == "jogador" and corpo_lider is Pessoa:
		lf = (corpo_lider as Pessoa).ficha
	var levou := 0
	if not lf.is_empty() and float(p.get("ganancia", 0.4)) > 0.5:
		levou = int(floor(Inventario.ouro(lf) * float(rg["traicao_leva"]) * float(p.get("ganancia", 0.4))))
		if levou > 0:
			Inventario.mudar_ouro(lf, -levou)
			Inventario.mudar_ouro(f, levou)
	var atacou := false
	if corpo is Pessoa and is_instance_valid(corpo):
		Companheiros.dispensar(corpo)
		var cl := corpo_lider as Pessoa if corpo_lider is Pessoa else null
		if cl and is_instance_valid(cl) and cl.viva() and float(p.get("crueldade", 0.25)) > 0.6 \
				and cl.atributos.vida / maxf(cl.atributos.valor("vida_max"), 1.0) < 0.5 and cl.global_position.distance_to((corpo as Pessoa).global_position) < 25.0:
			Relacoes.tornar_hostis(corpo, cl)
			var ia := (corpo as Pessoa).get_node_or_null("ControleIA") as ControleIA
			if ia:
				ia.alvo = cl
			atacou = true
	else:
		f.erase("companheiro_de")
	var tid := str(f.get("id", ""))
	if not lf.is_empty():
		Relacoes.mudar_afinidade_f(lf, tid, -60.0)
		Memoria.lembrar(lf, {"tipo": "traicao", "quem": tid, "nome": str(f.get("nome", "")), "peso": 5.0})
	var txt := "%s traiu %s%s." % [f.get("nome", ""), _nome(lider_id), (" e levou %d de ouro" % levou) if levou > 0 else ""]
	Cronica.registrar("traicao", txt, [tid, lider_id], "", "local")
	Barramento.emitir("traiu", {"origem": tid, "alvo": lider_id, "tipo": tipo, "ouro": levou, "atacou": atacou, "jogador": lider_id == "jogador"})
	return {"ouro": levou, "atacou": atacou}


## Membro trai a facção: leva parte do tesouro e sai.
static func trair_faccao(f: Dictionary, fa: Dictionary) -> int:
	var rg := regras()
	var p: Dictionary = f.get("personalidade", {})
	var leva := int(floor(int(fa.get("tesouro", 0)) * float(rg["traicao_leva"]) * float(p.get("ganancia", 0.4))))
	fa["tesouro"] = int(fa.get("tesouro", 0)) - leva
	Inventario.mudar_ouro(f, leva)
	var lid := str(fa.get("lider", ""))
	Faccoes.sair(f, fa, "traiu")
	var lf := Vivencia.ficha_de(lid)
	if not lf.is_empty():
		Relacoes.mudar_afinidade_f(lf, str(f.get("id", "")), -50.0)
	Cronica.registrar("traicao", "%s traiu %s%s." % [f.get("nome", ""), fa.get("nome", ""), (" e fugiu com %d de ouro do tesouro" % leva) if leva > 0 else ""], [str(f.get("id", "")), lid], "", "regiao")
	Barramento.emitir("traiu", {"origem": str(f.get("id", "")), "alvo": lid, "tipo": "faccao", "faccao": str(fa.get("id", "")), "ouro": leva})
	return leva


## Na luta: companheiro cruel e sem lealdade vê quem segue quase caindo e muda de lado.
static func oportunidade(p: Pessoa, rng: RandomNumberGenerator) -> bool:
	var lid := str(p.ficha.get("companheiro_de", ""))
	if lid == "":
		return false
	var rg := regras()
	var rs := risco(p.ficha, lid)
	if rs <= float(rg["traicao_limiar"]) + 0.1 or float((p.ficha.get("personalidade", {}) as Dictionary).get("crueldade", 0.25)) <= 0.6:
		return false
	var l := MarcasPessoa.achar_pessoa(lid)
	if l == null or not l.viva() or l.atributos.vida / maxf(l.atributos.valor("vida_max"), 1.0) > 0.3:
		return false
	if rng.randf() > (rs - float(rg["traicao_limiar"])) * 0.3:
		return false
	trair(p.ficha, lid, "companheiro", p, l)
	return true


static func _nome(id: String) -> String:
	if id == "jogador":
		var j := MarcasPessoa.achar_pessoa("jogador")
		return str(j.ficha.get("nome", "você")) if j else "você"
	return str(Vivencia.ficha_de(id).get("nome", "alguém"))
