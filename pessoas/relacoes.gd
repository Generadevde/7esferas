class_name Relacoes
extends RefCounted
## Quem é inimigo de quem. Nesta etapa: listas de hostilidade na ficha e quem
## atacou por último. As etapas 7 e 8 somam reinos, facções e afinidade.


static func hostil(a: Pessoa, b: Pessoa) -> bool:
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
