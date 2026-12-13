class_name Armas
extends RefCounted
## Armas (ITENS 03): cada família tem o seu jeito (Registro "familias_arma"):
## golpe leve (encadeia), golpe forte (segurando o ataque), mãos (uma, duas,
## esquerda), onde guarda (costas, cintura), e as de distância (arco, besta,
## arremessáveis) com munição, tensão e velocidade. A família vem do item
## ("familia") ou da forma dele; uma arma de uma mão em cada mão vira "duplas".

const FORMA_FAMILIA := {"espada": "espada", "adaga": "adaga", "faca": "adaga", "machado": "machado", "picareta": "machado",
	"lanca": "lanca", "martelo": "martelo", "cajado": "cajado", "foice": "foice", "chicote": "chicote", "garras": "garras",
	"arco": "arco", "besta": "besta", "escudo": "escudo", "machadinha": "arremesso"}


static func familia_do_item(d: Dictionary) -> String:
	if d.is_empty():
		return "punhos"
	var f := str(d.get("familia", ""))
	if f != "":
		return f
	return str(FORMA_FAMILIA.get(str(d.get("forma", "")), "espada"))


## A família da pessoa agora (o que tem na mão direita e na esquerda).
static func familia_id(p: Pessoa) -> String:
	var dir := Inventario.arma(p)
	var esq := arma_esquerda(p)
	var fd := familia_do_item(dir)
	if not esq.is_empty() and familia_do_item(esq) != "escudo" and fd not in ["punhos", "arco", "besta"] and maos(dir) == "uma":
		return "duplas"
	return fd


static func familia(p: Pessoa) -> Dictionary:
	var id := familia_id(p)
	return Registro.obter("familias_arma", id) if Registro.existe("familias_arma", id) else {"id": "punhos", "leve": "soco_1", "forte": "chute_1"}


## O que está na mão esquerda (escudo ou outra arma).
static func arma_esquerda(p: Pessoa) -> Dictionary:
	if p.arma_recolhida:
		return {}
	var eq: Dictionary = p.ficha.get("equip", {})
	return Inventario.item(str(eq.get("mao_esquerda", ""))) if eq.has("mao_esquerda") else {}


static func tem_escudo(p: Pessoa) -> bool:
	var e := arma_esquerda(p)
	return not e.is_empty() and familia_do_item(e) == "escudo"


## Mãos livres para magia com o que está equipado (sem contar se a arma foi
## guardada): sem nada 2; arma de uma mão 1; de duas mãos 0; algo na mão
## esquerda tira mais uma.
static func maos_livres(p: Pessoa) -> int:
	var eq: Dictionary = p.ficha.get("equip", {})
	var livres := 2
	var dir := Inventario.item(str(eq.get("arma", ""))) if eq.has("arma") else {}
	if not dir.is_empty():
		livres -= 2 if maos(dir) == "duas" else 1
	if eq.has("mao_esquerda") and str(eq["mao_esquerda"]) != "":
		livres -= 1
	return maxi(0, livres)


## Ajusta a arma para uma magia que pede `precisa` mãos: guarda a arma se
## faltar mão; devolve true se guardou agora. Mesma regra para jogador e NPC.
static func liberar_maos(p: Pessoa, precisa: int) -> bool:
	if precisa <= maos_livres(p):
		return false
	if p.arma_recolhida:
		return false
	p.arma_recolhida = true
	if p.corpo is Corpo:
		VisualEquipamento.guardar_arma(p.corpo as Corpo, true)
	return true


## "uma", "duas" ou "esquerda" (escudo). Item pode dizer; se não, a família diz.
static func maos(d: Dictionary) -> String:
	if d.has("maos"):
		return str(d["maos"])
	var f := familia_do_item(d)
	if Registro.existe("familias_arma", f):
		return str(Registro.obter("familias_arma", f).get("maos", "uma"))
	return "uma"


## O primeiro golpe para uma ação ("soco" = ataque, "forte" = segurando, "chute", "empurrao").
static func golpe_para(p: Pessoa, acao: String) -> String:
	var fam := familia(p)
	# arco e besta de perto: bate com o punho (atirar é pela mira)
	if bool(fam.get("distancia", false)) and not bool(fam.get("arremesso", false)) and acao in ["soco", "forte"]:
		return "soco_1" if acao == "soco" else "chute_1"
	match acao:
		"soco":
			return str(fam.get("leve", "soco_1"))
		"forte":
			return str(fam.get("forte", "chute_1"))
		"empurrao":
			if tem_escudo(p):
				return "escudo_golpe"
			return "empurrao"
		"chute":
			return "chute_1"
	return acao


static func a_distancia(p: Pessoa) -> bool:
	return bool(familia(p).get("distancia", false))


## A munição que a arma pede ("" = não pede: arremessa a própria arma).
static func municao(p: Pessoa) -> String:
	var a := Inventario.arma(p)
	return str(a.get("municao", familia(p).get("municao", "")))


static func tem_municao(p: Pessoa) -> bool:
	var m := municao(p)
	if m == "":
		return not Inventario.arma(p).is_empty()
	return Inventario.quantos(p.ficha, m) > 0


## Qualidade da arma na mão (quem fez) e o encanto dela.
static func qualidade(p: Pessoa) -> float:
	return float(((p.ficha.get("equip_estado", {}) as Dictionary).get("arma", {}) as Dictionary).get("qualidade", 1.0))


static func encanto(p: Pessoa) -> Dictionary:
	var id := str(((p.ficha.get("equip_estado", {}) as Dictionary).get("arma", {}) as Dictionary).get("encanto", ""))
	return Registro.obter("encantos", id) if id != "" and Registro.existe("encantos", id) else {}


## Dano, alcance e tipo do ataque da arma (sem arma: os punhos).
static func ataque(p: Pessoa) -> Dictionary:
	var a := Inventario.arma(p)
	return a.get("ataque", {}) if not a.is_empty() else {}
