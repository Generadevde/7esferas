class_name Maestria
extends RefCounted
## Maestria de cada magia, por pessoa (jogador e NPC iguais): quanto mais usa,
## mais forte e mais barata fica. Pedido do criador (13/12): "quanto mais usa,
## mais forte e mais rentável vai ficando usar a magia".
##
## Ficha: maestria {id da magia: experiência}. Cada lançamento dá xp_uso e o
## primeiro acerto de cada lançamento dá xp_acerto. Os níveis, os nomes e o
## que cada nível dá (força, custo, recarga) estão no Registro "maestria"
## (editor de magias → Maestria).

const PADRAO := {"niveis": [10, 30, 60, 100, 160, 240, 340, 460, 600, 800],
	"por_nivel": {"forca": 0.05, "custo": -0.04, "recarga": -0.03}, "xp_uso": 1.0, "xp_acerto": 1.0, "nomes": []}


static func regras() -> Dictionary:
	var r := PADRAO.duplicate(true)
	if Registro.existe("maestria", "padrao"):
		r.merge(Registro.obter("maestria", "padrao"), true)
	return r


static func xp(f: Dictionary, mid: String) -> float:
	return float((f.get("maestria", {}) as Dictionary).get(mid, 0.0))


static func nivel(f: Dictionary, mid: String) -> int:
	var x := xp(f, mid)
	var n := 0
	for lim: Variant in regras()["niveis"]:
		if x >= float(lim):
			n += 1
	return n


static func nivel_max() -> int:
	return (regras()["niveis"] as Array).size()


static func nome_nivel(n: int) -> String:
	var nomes: Array = regras().get("nomes", [])
	return str(nomes[n]) if n < nomes.size() else "Nível %d" % n


## Quanto falta para o próximo nível: [xp atual, xp do próximo] (o próximo = -1 no máximo).
static func progresso(f: Dictionary, mid: String) -> Array:
	var x := xp(f, mid)
	for lim: Variant in regras()["niveis"]:
		if x < float(lim):
			return [x, float(lim)]
	return [x, -1.0]


static func _mult(f: Dictionary, mid: String, chave: String) -> float:
	return maxf(0.05, 1.0 + float((regras()["por_nivel"] as Dictionary).get(chave, 0.0)) * nivel(f, mid))


static func mult_forca(f: Dictionary, mid: String) -> float:
	return _mult(f, mid, "forca")


static func mult_custo(f: Dictionary, mid: String) -> float:
	return _mult(f, mid, "custo")


static func mult_recarga(f: Dictionary, mid: String) -> float:
	return _mult(f, mid, "recarga")


## Ganha experiência numa magia; avisa quando sobe de nível.
static func ganhar(p: Pessoa, mid: String, quanto: float) -> void:
	if p == null or mid == "" or quanto <= 0.0:
		return
	var m: Dictionary = p.ficha.get("maestria", {})
	var antes := nivel(p.ficha, mid)
	m[mid] = snappedf(float(m.get(mid, 0.0)) + quanto, 0.01)
	p.ficha["maestria"] = m
	var depois := nivel(p.ficha, mid)
	if depois > antes:
		Barramento.emitir("maestria_subiu", {"alvo": str(p.ficha.get("id", "")), "magia": mid, "nivel": depois,
			"nome": nome_nivel(depois), "jogador": p.eh_jogador})
