class_name Sorte
extends RefCounted
## Sorteios do mundo (Aleatoriedade): por padrão cada jogo sorteia diferente;
## com "repetir" ligado, tudo o que sai ao acaso (o que cai de quem morre, o
## que tem no baú, os encontros e acontecimentos da hora) vem de uma semente:
## o mesmo mundo com a mesma semente dá a mesma coisa. Fica no save
## (Projeto.estado "sorte"); muda no editor (Sistema → Sorte do mundo).
##
## Variação dos itens: equipamento que cai ganha qualidade sorteada pela
## raridade e, do raro para cima, um bônus num atributo.

static var repetir := false
static var semente := 0

## Faixa de qualidade por raridade (o que cai no loot).
const FAIXA := {"comum": [0.8, 1.1], "incomum": [0.9, 1.15], "rara": [1.0, 1.25], "epica": [1.1, 1.35], "lendaria": [1.2, 1.45], "unica": [1.3, 1.5]}
## Bônus possíveis (raro para cima): atributo e quanto (por ordem de raridade).
const BONUS := ["forca", "agilidade", "resistencia", "percepcao", "defesa", "fluxo", "velocidade", "precisao"]


static func carregar(e: Dictionary) -> void:
	var s: Dictionary = e.get("sorte", {})
	repetir = bool(s.get("repetir", false))
	semente = int(s.get("semente", 0))


static func estado() -> Dictionary:
	return {"repetir": repetir, "semente": semente}


## Um sorteador para uma coisa (chave: "loot:id", "bau:construcao:peca",
## "encontro:dia:hora"…). Repetindo: sempre o mesmo para a mesma chave.
static func rng(chave: String) -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	if repetir:
		r.seed = hash([semente, chave])
	else:
		r.randomize()
	return r


## Varia uma entrada de loot (equipamento): qualidade pela raridade e, do raro
## para cima, um bônus num atributo. Coisa que não se veste não muda.
static func variar(e: Dictionary, r: RandomNumberGenerator) -> Dictionary:
	var d := Inventario.item(str(e.get("id", "")))
	if not d.has("slot") or str(d.get("slot", "")) == "sela" or e.has("qualidade"):
		return e
	var rar := str(d.get("raridade", "comum"))
	var fx: Array = FAIXA.get(rar, [0.85, 1.1])
	var n := e.duplicate(true)
	n["qtd"] = 1
	n["qualidade"] = snappedf(r.randf_range(float(fx[0]), float(fx[1])), 0.01)
	var ordem := Raridade.ordem(d)
	if ordem >= 2 and r.randf() < 0.5 + 0.1 * ordem:
		var at: String = BONUS[r.randi() % BONUS.size()]
		n["bonus"] = {at: float(ordem)}
	if Equipamento.dur_max(d) > 0.0:
		n["dur"] = Equipamento.dur_max(d)
	return n
