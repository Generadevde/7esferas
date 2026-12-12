class_name Relacoes
extends RefCounted
## Quem é inimigo de quem. Nesta etapa: listas de hostilidade na ficha e quem
## atacou por último. As etapas 7 e 8 somam reinos, facções e afinidade.


static func hostil(a: Pessoa, b: Pessoa) -> bool:
	if a == b:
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
	return null


static func _hostil_base(a: Pessoa, b: Pessoa) -> bool:
	if a == b:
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
	return false


static func tornar_hostis(a: Pessoa, b: Pessoa) -> void:
	for par: Array in [[a, b], [b, a]]:
		var x: Pessoa = par[0]
		var y: Pessoa = par[1]
		var hs: Array = x.ficha.get("hostis", [])
		var id_y := "jogador" if y.eh_jogador else str(y.ficha.get("id", ""))
		if not hs.has(id_y):
			hs.append(id_y)
		x.ficha["hostis"] = hs
