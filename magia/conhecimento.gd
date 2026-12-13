class_name Conhecimento
extends RefCounted
## O que cada pessoa sabe para criar magia (1.5, pedido do criador):
## - cada pessoa conhece PEÇAS (Condensar, Lançar, Explodir…). Quem nasce
##   sabe as peças das magias que já conhece; aprende peças novas lendo
##   livros (ou com quem ensina), e só as da própria esfera;
## - a meditação junta as peças que a pessoa conhece (a mesa de ligar peças):
##   só dá para descobrir a magia cujas peças ela já sabe;
## - os livros: "Livro de <peça> (<esfera>)" ensina a peça; "Tomo: <magia>"
##   ensina a magia inteira. Só quem é da esfera do livro consegue ler. Os
##   livros se compram (livreiro, mercador arcano) ou se acham (baús, loot,
##   quem morre). Os selos das sete esferas todo mundo conhece (são o
##   alfabeto da senha).
## Na ficha: "pecas_conhecidas" (tipos de peça). Jogador e NPC iguais.

## Peças mais simples: livro incomum e barato; as outras, raras.
const PECAS_SIMPLES := ["condensar", "lancar", "explodir", "onda", "campo", "barreira", "efeito", "marcar", "esperar"]


static func pecas(f: Dictionary) -> Array:
	if not f.has("pecas_conhecidas"):
		var r: Array = []
		for mid: Variant in f.get("magias", []):
			for t: String in Magias.pecas_da_senha(Registro.obter("magias", str(mid))):
				if not r.has(t):
					r.append(t)
		f["pecas_conhecidas"] = r
	return f["pecas_conhecidas"]


static func conhece_peca(f: Dictionary, tipo: String) -> bool:
	return Magias.eh_selo(tipo) or pecas(f).has(tipo)


## Aprende uma peça (livro, mestre, estudo). Devolve false se já sabia.
static func aprender_peca(f: Dictionary, tipo: String, como := "livro") -> bool:
	if tipo == "" or Magias.peca_def(tipo).is_empty() or pecas(f).has(tipo):
		return false
	(f["pecas_conhecidas"] as Array).append(tipo)
	Barramento.emitir("peca_aprendida", {"alvo": str(f.get("id", "")), "peca": tipo, "como": como})
	return true


## As peças que aparecem nas magias de uma esfera (as que valem estudar nela).
static func pecas_da_esfera(esfera: String) -> Array:
	var r: Array = []
	for d: Dictionary in Registro.todos("magias"):
		if str(d.get("esfera", "")) != esfera or d.has("cataclismo") or bool(d.get("gerado_livro", false)):
			continue
		for t: String in Magias.pecas_da_senha(d):
			if not r.has(t):
				r.append(t)
	return r


## Sabe todas as peças desta magia?
static func sabe_as_pecas(f: Dictionary, def: Dictionary) -> bool:
	for t: String in Magias.pecas_da_senha(def):
		if not pecas(f).has(t):
			return false
	return true


## Por que esta pessoa não consegue ler o livro ("" = consegue).
static func motivo_livro(f: Dictionary, d: Dictionary) -> String:
	var esf := str(d.get("esfera", ""))
	if esf == "" and d.has("ensina"):
		esf = str(Registro.obter("magias", str(d["ensina"])).get("esfera", ""))
	if esf != "" and esf != str(f.get("esfera", "")):
		return "Este livro é de %s: quem não é dessa esfera não entende." % Registro.obter("esferas", esf).get("nome", esf)
	return ""


# ---------------------------------------------------------------- livros gerados

## Põe no Registro os livros de peça (um por peça de cada esfera) e os tomos
## (um por magia que pode ser ensinada). Nomes são rótulos: a peça, a magia e
## a esfera, que já são do criador.
static func gerar_livros() -> void:
	for e: Dictionary in Registro.todos("esferas"):
		var esf := str(e["id"])
		var cor := Color.html(str(e.get("cor", "8a6a46"))).darkened(0.25).to_html(false)
		for t: String in pecas_da_esfera(esf):
			var pd := Magias.peca_def(t)
			var simples := PECAS_SIMPLES.has(t)
			Registro._por("itens", {"id": "livro_%s_%s" % [esf, t], "nome": "Livro de %s (%s)" % [pd.get("nome", t), e.get("nome", esf)],
				"tipo": "livro", "forma": "livro", "cor": cor, "valor": 60 if simples else 160, "peso": 0.5,
				"raridade": "incomum" if simples else "rara", "esfera": esf, "ensina_peca": t, "gerado": "livros",
				"etiquetas": ["livro_peca", "livro_" + esf],
				"descricao": "Ensina a peça %s a quem é de %s. Com ela, a meditação junta magias novas." % [pd.get("nome", t), e.get("nome", esf)]}, "base")
	for d: Dictionary in Registro.todos("magias"):
		if str(d.get("aprender", "ensinavel")) != "ensinavel" or d.has("cataclismo") or str(d.get("esfera", "")) == "":
			continue
		var esf2 := str(d["esfera"])
		var rar := str(d.get("raridade", "comum"))
		Registro._por("itens", {"id": "tomo_" + str(d["id"]), "nome": "Tomo: %s" % d.get("nome", d["id"]),
			"tipo": "livro", "forma": "livro", "cor": Color.html(str(Registro.obter("esferas", esf2).get("cor", "8a6a46"))).darkened(0.45).to_html(false), "peso": 0.8,
			"valor": {"comum": 120, "rara": 380, "lendaria": 1200}.get(rar, 200), "raridade": {"comum": "incomum", "rara": "rara", "lendaria": "lendaria"}.get(rar, "rara"),
			"esfera": esf2, "ensina": str(d["id"]), "gerado": "livros", "etiquetas": ["tomo", "tomo_" + esf2],
			"descricao": "Ensina %s inteira a quem é de %s." % [d.get("nome", d["id"]), Registro.obter("esferas", esf2).get("nome", esf2)]}, "base")


## NPC lendo os livros que tem (o mesmo que o jogador faz pelo inventário).
static func ler_livros(p_f: Dictionary) -> Array:
	var lidos: Array = []
	for e: Dictionary in Inventario.lista(p_f).duplicate():
		var d := Inventario.item(str(e["id"]))
		if not (d.has("ensina_peca") or d.has("ensina")) or motivo_livro(p_f, d) != "":
			continue
		if d.has("ensina_peca") and aprender_peca(p_f, str(d["ensina_peca"]), "livro"):
			Inventario.tirar(p_f, str(e["id"]), 1)
			lidos.append(str(e["id"]))
		elif d.has("ensina") and not (p_f.get("magias", []) as Array).has(str(d["ensina"])):
			(p_f["magias"] as Array).append(str(d["ensina"]))
			Inventario.tirar(p_f, str(e["id"]), 1)
			lidos.append(str(e["id"]))
	return lidos
