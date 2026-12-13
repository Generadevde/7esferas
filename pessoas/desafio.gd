class_name Desafio
extends RefCounted
## Desafiar por posição (IA_MUNDO_VIVO 11: "desafiar adversários", "conquistar
## posições importantes"). Posições: líder de facção e campeão do reino. Quem
## é ambicioso, orgulhoso e quase tão forte desafia quem está no lugar: um
## duelo (ninguém morre). Longe do jogador a luta é por cálculo; perto, os
## dois lutam de verdade e a derrota decide. O jogador pode desafiar o líder
## da facção dele (na conversa); o campeão já tinha duelo.

const PADRAO := {
	"desafio_chance_dia": 0.02,   # por candidato, por dia
	"desafio_forca": 0.8,         # o candidato precisa ter esta parte da força de quem está no lugar
	"desafio_ambicao": 0.7,
	"desafio_orgulho": 0.5,
}


static func regras() -> Dictionary:
	var r := PADRAO.duplicate()
	if Registro.existe("vida", "padrao"):
		var v := Registro.obter("vida", "padrao")
		for k: String in PADRAO:
			if v.has(k):
				r[k] = v[k]
	return r


## Quem pode desafiar quem, agora (posições ocupadas por NPCs).
## Cada item: {"quem": id, "alvo": id, "posicao": "lider:<faccao>" ou "campeao:<reino>"}.
static func candidatos(soc: Sociedade, fichas: Dictionary) -> Array:
	var rg := regras()
	var r: Array = []
	var quer := func(f: Dictionary) -> bool:
		var p: Dictionary = f.get("personalidade", {})
		return str(f.get("estado", "")) != "morto" and Idade.anos(f) >= 16.0 and float(p.get("ambicao", 0.5)) >= float(rg["desafio_ambicao"]) \
			and float(p.get("orgulho", 0.5)) >= float(rg["desafio_orgulho"])
	for fid: String in soc.faccoes:
		var fa: Dictionary = soc.faccoes[fid]
		var lid := str(fa.get("lider", ""))
		if lid == "" or lid == "jogador" or not fichas.has(lid):
			continue
		var pl := Sociedade.pontos_ficha(fichas[lid])
		for mid: String in (fa.get("membros", {}) as Dictionary):
			if mid == lid or mid == "jogador" or not fichas.has(mid) or not quer.call(fichas[mid]):
				continue
			if Sociedade.pontos_ficha(fichas[mid]) >= pl * float(rg["desafio_forca"]):
				r.append({"quem": mid, "alvo": lid, "posicao": "lider:" + fid})
	for rid: String in soc.reinos:
		var cid := str(soc.reinos[rid].get("campeao", ""))
		if cid == "" or not fichas.has(cid):
			continue
		var pc := Sociedade.pontos_ficha(fichas[cid])
		for id: String in fichas:
			var f: Dictionary = fichas[id]
			if id == cid or id == "jogador" or str(f.get("reino", "")) != rid or not str(f.get("profissao", "")) in ["soldado", "guarda", "aventureiro"] or not quer.call(f):
				continue
			if Sociedade.pontos_ficha(f) >= pc * float(rg["desafio_forca"]):
				r.append({"quem": id, "alvo": cid, "posicao": "campeao:" + rid})
	return r


## O dia dos desafios: cada candidato, com a chance do dia, desafia. Os dois
## longe: cálculo. Os dois com corpo perto: luta de verdade.
static func dia(soc: Sociedade, fichas: Dictionary, pessoas: Dictionary, rng: RandomNumberGenerator) -> Array:
	var rg := regras()
	var feitos: Array = []
	var ocupados := {}
	for c: Dictionary in candidatos(soc, fichas):
		var q := str(c["quem"])
		var a := str(c["alvo"])
		if ocupados.has(q) or ocupados.has(a) or rng.randf() > float(rg["desafio_chance_dia"]):
			continue
		ocupados[q] = true
		ocupados[a] = true
		var pq: Variant = pessoas.get(q)
		var pa: Variant = pessoas.get(a)
		if pq is Pessoa and pa is Pessoa and is_instance_valid(pq) and is_instance_valid(pa) and (pq as Pessoa).de_pe() and (pa as Pessoa).de_pe():
			comecar(pq, pa, str(c["posicao"]))
			feitos.append("duelo")
		else:
			var venceu := rng.randf() < Sociedade.pontos_ficha(fichas[q]) / maxf(Sociedade.pontos_ficha(fichas[q]) + Sociedade.pontos_ficha(fichas[a]), 1.0)
			resolver(soc, fichas[q], fichas[a], str(c["posicao"]), venceu, true)
			feitos.append("venceu" if venceu else "perdeu")
	return feitos


## Duelo de verdade (perto): os dois brigam até um cair; ninguém acaba com o outro.
static func comecar(quem: Pessoa, alvo: Pessoa, posicao: String) -> String:
	if not quem.de_pe() or not alvo.de_pe():
		return "Agora não dá."
	var iq := Relacoes._id_de(quem)
	var ia := Relacoes._id_de(alvo)
	quem.ficha["duelo_com"] = str(alvo.ficha.get("id", ""))
	alvo.ficha["duelo_com"] = str(quem.ficha.get("id", ""))
	quem.ficha["desafio"] = {"com": ia, "posicao": posicao, "desafiante": true}
	alvo.ficha["desafio"] = {"com": iq, "posicao": posicao, "desafiante": false}
	Relacoes.tornar_hostis(quem, alvo)
	for p: Pessoa in [quem, alvo]:
		var ctl := p.get_node_or_null("ControleIA") as ControleIA
		if ctl:
			ctl.alvo = alvo if p == quem else quem
	Barramento.emitir("duelo", {"origem": str(quem.ficha.get("id", "")), "alvo": str(alvo.ficha.get("id", "")), "posicao": posicao, "desafio": true})
	return "%s aceitou o desafio." % alvo.ficha.get("nome", "")


## Alguém caiu: se era um desafio, quem ficou de pé ganha (ou mantém) a posição.
static func ao_derrota(soc: Sociedade, d: Dictionary) -> void:
	var caiu := MarcasPessoa.achar_pessoa(str(d.get("alvo", "")))
	if caiu == null or not caiu.ficha.has("desafio"):
		return
	var des: Dictionary = caiu.ficha["desafio"]
	var outro := MarcasPessoa.achar_pessoa(str(des.get("com", "")))
	caiu.ficha.erase("desafio")
	caiu.ficha.erase("duelo_com")
	if outro == null:
		return
	outro.ficha.erase("desafio")
	outro.ficha.erase("duelo_com")
	for par: Array in [[caiu, outro], [outro, caiu]]:
		var x: Pessoa = par[0]
		var y: Pessoa = par[1]
		var hs: Array = x.ficha.get("hostis", [])
		hs.erase(str(y.ficha.get("id", "")))
		hs.erase(Relacoes._id_de(y))
		if x.ultimo_agressor == y:
			x.ultimo_agressor = null
		var ctl := x.get_node_or_null("ControleIA") as ControleIA
		if ctl and ctl.alvo == y:
			ctl.alvo = null
	var desafiante: Pessoa = outro if bool(des.get("desafiante", false)) == false else caiu
	var defensor: Pessoa = caiu if desafiante == outro else outro
	resolver(soc, desafiante.ficha, defensor.ficha, str(des.get("posicao", "")), desafiante == outro, false)


## Quem venceu: no desafio, o desafiante ganha a posição; perdendo, o
## defensor fica e o desafiante perde um pouco de orgulho.
static func resolver(soc: Sociedade, quem: Dictionary, alvo: Dictionary, posicao: String, venceu: bool, longe: bool) -> void:
	var iq := str(quem.get("id", ""))
	var ia := str(alvo.get("id", ""))
	var tipo := posicao.get_slice(":", 0)
	var de := posicao.get_slice(":", 1)
	var nome_pos := ""
	if tipo == "lider" and soc.faccoes.has(de):
		var fa: Dictionary = soc.faccoes[de]
		nome_pos = "a liderança de %s" % fa.get("nome", de)
		if venceu:
			fa["lider"] = iq
			fa["membros"][iq] = "Líder"
			if (fa["membros"] as Dictionary).has(ia):
				fa["membros"][ia] = "Membro"
			# orgulhoso demais não fica sob quem o venceu
			if float((alvo.get("personalidade", {}) as Dictionary).get("orgulho", 0.5)) > 0.8:
				Faccoes.sair(alvo, fa, "saiu")
	elif tipo == "campeao" and soc.reinos.has(de):
		nome_pos = "o posto de campeão de %s" % soc.reinos[de].get("nome", de)
		if venceu:
			soc.reinos[de]["campeao"] = iq
			quem["cargo"] = "campeao"
			quem["campeao_de"] = de
			alvo.erase("cargo")
			alvo.erase("campeao_de")
	if venceu:
		Renome.ganhar(quem, 60.0, "desafio")
		Relacoes.mudar_afinidade_f(alvo, iq, -25.0)
	else:
		Renome.ganhar(alvo, 30.0, "desafio")
		GeradorPessoas.marcar_traco(quem, "orgulho", -0.05)
		Relacoes.mudar_afinidade_f(quem, ia, -10.0)
	var texto := "%s desafiou %s por %s e %s." % [quem.get("nome", ""), alvo.get("nome", ""), nome_pos, "venceu" if venceu else "perdeu"]
	Cronica.registrar("desafio", texto, [iq, ia], "", "regiao")
	Barramento.emitir("desafio", {"origem": iq, "alvo": ia, "posicao": posicao, "venceu": venceu, "longe": longe})
