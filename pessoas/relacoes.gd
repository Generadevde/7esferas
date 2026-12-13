class_name Relacoes
extends RefCounted
## Quem é inimigo de quem. Nesta etapa: listas de hostilidade na ficha e quem
## atacou por último. As etapas 7 e 8 somam reinos, facções e afinidade.


## `quem` enxerga `o_que`? Uma ilusão com "observadores" só existe para eles.
static func ve(quem: Pessoa, o_que: Pessoa) -> bool:
	var obs: Array = o_que.ficha.get("observadores", []) if o_que.ficha else []
	if obs.is_empty():
		return true
	return obs.has(str(quem.ficha.get("id", ""))) or str(quem.ficha.get("id", "")) == str(o_que.ficha.get("aliado_de", ""))


static func hostil(a: Pessoa, b: Pessoa) -> bool:
	if a == b:
		return false
	# ilusão por observador: só quem está na lista dela a vê (e luta com ela)
	if not ve(a, b) or not ve(b, a):
		return false
	# quem se rendeu não é inimigo de ninguém enquanto está rendido
	if a.estado == "rendido" or b.estado == "rendido":
		return false
	# invocados e controlados lutam do lado de quem os chamou
	var la := lider(a)
	var lb := lider(b)
	if la != null or lb != null:
		var xa: Pessoa = la if la != null else a
		var xb: Pessoa = lb if lb != null else b
		if xa == xb:
			return false
		if la != null and xa != a and is_instance_valid(xa):
			return _hostil_base(xa, xb) or _hostil_base(xb, xa)
		if lb != null and xb != b and is_instance_valid(xb):
			return _hostil_base(a, xb) or _hostil_base(xb, a)
	return _hostil_base(a, b)


## Quem manda nesta pessoa agora (invocação ou controle mental), ou null.
static func lider(p: Pessoa) -> Pessoa:
	if p.estados and p.estados.tem("controlado"):
		var de: Variant = p.estados.ativos["controlado"].get("de")
		if de is Pessoa and is_instance_valid(de):
			return de
	var id := str(p.ficha.get("aliado_de", ""))
	if id != "":
		return MarcasPessoa.achar_pessoa(id)
	var cid := str(p.ficha.get("companheiro_de", ""))
	if cid != "":
		return MarcasPessoa.achar_pessoa(cid)
	# bicho domesticado que anda com o dono fica do lado dele
	if p.eh_bicho() and str(p.ficha.get("ordem", "")) == "seguir":
		var dn := str((p.ficha.get("dom", {}) as Dictionary).get("dono", ""))
		if dn != "":
			return MarcasPessoa.achar_pessoa(dn)
	return null


static func _hostil_base(a: Pessoa, b: Pessoa) -> bool:
	if a == b:
		return false
	# rendição aceita hoje: os dois se deixam em paz até amanhã (a procura não para)
	if Rendicao.poupou(a, b) and not (a.ultimo_agressor == b and b.em_combate > 0.0):
		var justica := str(a.ficha.get("profissao", "")) in ["guarda", "soldado"] or bool(a.ficha.get("cacador", false))
		if not (justica and Sociedade.atual and not Sociedade.atual.procurado(b).is_empty()):
			return false
	var hs: Array = a.ficha.get("hostis", [])
	var id_b := str(b.ficha.get("id", ""))
	if hs.has(id_b) or hs.has("todos"):
		return true
	if b.eh_jogador and hs.has("jogador"):
		return true
	var grupo_b := str(b.ficha.get("grupo", ""))
	if grupo_b != "" and hs.has("grupo:" + grupo_b):
		return true
	if a.ultimo_agressor == b and b.em_combate > 0.0:
		return true
	# fora da lei atacam quem não é do bando; guardas vão atrás de fora da lei e procurados
	if hs.has("viajantes") and not bool(b.ficha.get("fora_da_lei", false)) and str(b.ficha.get("grupo", "")) != str(a.ficha.get("grupo", "-")):
		return true
	# guarda e soldado enfrentam invasores
	if str(b.ficha.get("invasor", "")) != "" and str(a.ficha.get("invasor", "")) != str(b.ficha.get("invasor", "")) and str(a.ficha.get("profissao", "")) in ["guarda", "soldado"] \
			and a.global_position.distance_to(b.global_position) < 40.0:
		return true
	# guarda e soldado defendem gente de bicho que está atacando alguém
	if b.eh_bicho() and str(a.ficha.get("profissao", "")) in ["guarda", "soldado"] and a.global_position.distance_to(b.global_position) < 25.0:
		var iab := b.get_node_or_null("ControleIA") as ControleIA
		if iab and iab.alvo and is_instance_valid(iab.alvo) and not iab.alvo.eh_bicho():
			return true
	# caçador de recompensas vai atrás de quem vale a pena (e tem coragem para enfrentar)
	if bool(a.ficha.get("cacador", false)) and Sociedade.atual and a.global_position.distance_to(b.global_position) < 35.0:
		var prc := Sociedade.atual.procurado(b)
		if not prc.is_empty() and int(prc.get("recompensa", 0)) >= 20 and Sociedade.vale_cacar(a.ficha, b.ficha):
			return true
	# guarda e soldado não vão atrás de quem governa o reino deles
	if str(a.ficha.get("profissao", "")) in ["guarda", "soldado"] and Sociedade.atual \
			and str(Sociedade.atual.reinos.get(str(a.ficha.get("reino", "")), {}).get("governante", "-")) == id_b:
		return false
	# facções inimigas
	if Diplomacia.faccoes_inimigas(a, b):
		return true
	# soldados de reinos em guerra, numa batalha, se enfrentam
	if str(a.ficha.get("batalha", "")) != "" and str(b.ficha.get("profissao", "")) in ["soldado", "guarda"] and Sociedade.atual \
			and Sociedade.atual.em_guerra(str(a.ficha.get("reino", "")), str(b.ficha.get("reino", ""))):
		return true
	if str(a.ficha.get("profissao", "")) == "guarda":
		if bool(b.ficha.get("fora_da_lei", false)) and a.global_position.distance_to(b.global_position) < 30.0:
			return true
		if Sociedade.atual and not Sociedade.atual.procurado(b).is_empty():
			var reino := str(Sociedade.atual.procurado(b).get("reino", ""))
			if reino == "" or reino == Sociedade.atual.reino_em(a.global_position) or reino == str(a.ficha.get("reino", "")):
				return true
	return false


## Afinidade de `a` por `b` (-100 a 100). Sobe lutando junto, conversando e
## ajudando; cai com o tempo e quando um ataca o outro. É o que permite a sincronia.
static func afinidade(a: Pessoa, b: Pessoa) -> float:
	return afinidade_f(a.ficha, _id_de(b))


static func afinidade_f(f: Dictionary, id: String) -> float:
	return float(((f.get("relacoes", {}) as Dictionary).get(id, {}) as Dictionary).get("afinidade", 0.0))


static func _id_de(p: Pessoa) -> String:
	return "jogador" if p.eh_jogador else str(p.ficha.get("id", ""))


static func mudar_afinidade(a: Pessoa, b: Pessoa, quanto: float) -> void:
	mudar_afinidade_f(a.ficha, _id_de(b), quanto)


static func mudar_afinidade_f(f: Dictionary, id: String, quanto: float) -> void:
	if id == "" or id == str(f.get("id", "")):
		return
	var rs: Dictionary = f.get("relacoes", {})
	var r: Dictionary = rs.get(id, {})
	r["afinidade"] = snappedf(clampf(float(r.get("afinidade", 0.0)) + quanto, -100.0, 100.0), 0.1)
	r["visto"] = Relogio.dia()
	if float(r["afinidade"]) >= 60.0 and str(r.get("tipo", "")) in ["", "conhecido"]:
		r["tipo"] = "amigo"
	elif float(r["afinidade"]) <= -50.0 and str(r.get("tipo", "")) in ["", "conhecido", "amigo"]:
		r["tipo"] = "inimigo"
	elif str(r.get("tipo", "")) == "":
		r["tipo"] = "conhecido"
	rs[id] = r
	f["relacoes"] = rs


## Laço fixo (família, mestre, discípulo, rival…).
static func ligar(f: Dictionary, id: String, tipo: String) -> void:
	var rs: Dictionary = f.get("relacoes", {})
	var r: Dictionary = rs.get(id, {})
	r["tipo"] = tipo
	rs[id] = r
	f["relacoes"] = rs


## Um dia passa: a afinidade volta um pouco para o zero.
static func esquecer_um_dia(f: Dictionary) -> void:
	var rs: Dictionary = f.get("relacoes", {})
	for id: String in rs:
		var r: Dictionary = rs[id]
		var a := float(r.get("afinidade", 0.0))
		r["afinidade"] = snappedf(move_toward(a, 0.0, maxf(0.2, absf(a) * 0.01)), 0.1)


static func tornar_hostis(a: Pessoa, b: Pessoa) -> void:
	for par: Array in [[a, b], [b, a]]:
		var x: Pessoa = par[0]
		var y: Pessoa = par[1]
		var hs: Array = x.ficha.get("hostis", [])
		var id_y := "jogador" if y.eh_jogador else str(y.ficha.get("id", ""))
		if not hs.has(id_y):
			hs.append(id_y)
		x.ficha["hostis"] = hs
