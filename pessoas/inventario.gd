class_name Inventario
extends RefCounted
## Inventário, equipamentos e ouro de qualquer pessoa (jogador e NPC iguais).
## Na ficha: inventario [{id, qtd}], equip {slot: id}, ouro.
## Equipar soma os atributos do item (fonte "equip:<slot>"); armadura com
## Marca põe a Marca; arma muda o golpe (dano, alcance, tipo); consumível usa
## fome, vida, energia e estados. Nada se duplica: tudo passa por aqui.

const SLOTS := ["cabeca", "corpo", "costas", "maos", "pernas", "pes", "acessorio", "cinto", "arma", "mao_esquerda"]
const NOMES_SLOT := {"cabeca": "Cabeça", "corpo": "Corpo", "costas": "Costas", "maos": "Mãos", "pernas": "Pernas", "pes": "Pés",
	"acessorio": "Acessório", "cinto": "Cinto", "arma": "Arma", "mao_esquerda": "Mão esquerda"}
const CAPACIDADE := 30


static func item(id: String) -> Dictionary:
	return Registro.obter("itens", id) if Registro.existe("itens", id) else {}


static func lista(f: Dictionary) -> Array:
	if not f.has("inventario"):
		f["inventario"] = []
	return f["inventario"]


static func capacidade(f: Dictionary) -> int:
	var c := CAPACIDADE
	for slot: String in (f.get("equip", {}) as Dictionary):
		c += int(item(str(f["equip"][slot])).get("armazenamento", 0))
	return c


static func quantos(f: Dictionary, id: String) -> int:
	var n := 0
	for e: Dictionary in lista(f):
		if str(e["id"]) == id:
			n += int(e.get("qtd", 1))
	return n


## Põe itens; devolve quantos não couberam.
static func dar(f: Dictionary, id: String, qtd := 1) -> int:
	var sobra := _dar(f, id, qtd)
	if sobra < qtd and bool(f.get("jogador", false)):
		Barramento.emitir("item_ganho", {"alvo": str(f.get("id", "")), "item": id, "qtd": qtd - sobra})
	return sobra


static func _dar(f: Dictionary, id: String, qtd := 1) -> int:
	var d := item(id)
	if d.is_empty() or qtd <= 0:
		return qtd
	var pilha := int(d.get("pilha", 1))
	var l := lista(f)
	for e: Dictionary in l:
		if str(e["id"]) == id and int(e.get("qtd", 1)) < pilha:
			var cabe := mini(qtd, pilha - int(e["qtd"]))
			e["qtd"] = int(e["qtd"]) + cabe
			qtd -= cabe
			if qtd <= 0:
				return 0
	while qtd > 0 and l.size() < capacidade(f):
		var n := mini(qtd, pilha)
		l.append({"id": id, "qtd": n})
		qtd -= n
	return qtd


static func tirar(f: Dictionary, id: String, qtd := 1) -> bool:
	if quantos(f, id) < qtd:
		return false
	var l := lista(f)
	for i in range(l.size() - 1, -1, -1):
		var e: Dictionary = l[i]
		if str(e["id"]) != id:
			continue
		var tira := mini(qtd, int(e.get("qtd", 1)))
		e["qtd"] = int(e["qtd"]) - tira
		qtd -= tira
		if int(e["qtd"]) <= 0:
			l.remove_at(i)
		if qtd <= 0:
			break
	return true


static func ouro(f: Dictionary) -> int:
	return int(f.get("ouro", 0))


static func mudar_ouro(f: Dictionary, quanto: int) -> bool:
	if ouro(f) + quanto < 0:
		return false
	f["ouro"] = ouro(f) + quanto
	return true


# ---------------------------------------------------------------- equipar

static func equipar(p: Pessoa, id: String) -> String:
	var d := item(id)
	var slot := str(d.get("slot", ""))
	if slot == "":
		return "Isso não se veste."
	if slot == "sela" and not p.eh_bicho():
		return "A sela vai num bicho de montaria."
	if quantos(p.ficha, id) <= 0:
		return "Não tem esse item."
	var eq: Dictionary = p.ficha.get("equip", {})
	if eq.has(slot):
		desequipar(p, slot)
	tirar(p.ficha, id, 1)
	eq[slot] = id
	p.ficha["equip"] = eq
	aplicar(p)
	return ""


static func desequipar(p: Pessoa, slot: String) -> void:
	var eq: Dictionary = p.ficha.get("equip", {})
	if not eq.has(slot):
		return
	var id := str(eq[slot])
	eq.erase(slot)
	p.ficha["equip"] = eq
	dar(p.ficha, id, 1)
	aplicar(p)


## Refaz os efeitos dos equipamentos (atributos, Marca, arma na mão).
static func aplicar(p: Pessoa) -> void:
	for slot: String in SLOTS:
		p.atributos.tirar_mod("equip:" + slot)
	var eq: Dictionary = p.ficha.get("equip", {})
	for slot2: String in eq:
		var d := item(str(eq[slot2]))
		var at: Dictionary = d.get("atributos", {})
		for k: String in at:
			p.atributos.por_mod("equip:" + slot2, k, "somar", float(at[k]))
		var marca := str(d.get("marca", ""))
		if marca != "" and p.marcas and Registro.existe("magias", marca) and not p.marcas.tem_fonte("item:" + marca):
			var md := Registro.obter("magias", marca)
			for pc: Dictionary in md.get("pecas", []):
				if str(pc.get("tipo", "")) == "marcar":
					var pc2 := pc.duplicate(true)
					pc2["duracao"] = 0.0
					var m := p.marcas.adicionar(md, pc2, p)
					if not m.is_empty():
						m["fonte_item"] = "item:" + marca
	# Marcas de itens que saíram somem
	if p.marcas:
		p.marcas.tirar_de_itens(eq.values().map(func(x: Variant) -> String: return "item:" + str(item(str(x)).get("marca", ""))))
	_visual(p)


static func arma(p: Pessoa) -> Dictionary:
	var eq: Dictionary = p.ficha.get("equip", {})
	return item(str(eq.get("arma", "")))


static func _visual(p: Pessoa) -> void:
	if p.corpo == null:
		return
	if p.corpo.has_meta("arma_no"):
		var velho: Variant = p.corpo.get_meta("arma_no")
		if velho is Node and is_instance_valid(velho):
			(velho as Node).queue_free()
		p.corpo.remove_meta("arma_no")
	var a := arma(p)
	if a.is_empty():
		return
	var mi := MeshInstance3D.new()
	mi.mesh = FormaItem.malha(a)
	FormaPeca.materiais()
	mi.material_override = FormaPeca.mat_normal
	mi.rotation_degrees = Vector3(90, 0, 0)
	mi.position = Vector3(0, 0.06, 0.02)
	p.corpo.anexar("hand_r", mi)
	p.corpo.set_meta("arma_no", mi)


# ---------------------------------------------------------------- usar

## Usa um item (comer, beber, ler, ligar o poder). Devolve um texto para o aviso.
static func usar(p: Pessoa, id: String) -> String:
	var d := item(id)
	if d.is_empty() or quantos(p.ficha, id) <= 0:
		return ""
	if d.has("consumivel"):
		var c: Dictionary = d["consumivel"]
		tirar(p.ficha, id, 1)
		if c.has("fome"):
			p.ficha["fome"] = clampf(float(p.ficha.get("fome", 100.0)) + float(c["fome"]), 0.0, 100.0)
		if c.has("vida"):
			p.atributos.vida = minf(p.atributos.valor("vida_max"), p.atributos.vida + float(c["vida"]))
		if c.has("energia"):
			p.atributos.energia = minf(p.atributos.valor("energia_max"), p.atributos.energia + float(c["energia"]))
		if c.has("estado") and p.estados:
			p.estados.por(str(c["estado"]), p, 20.0)
		if c.has("tirar_estado") and p.estados:
			p.estados.tirar(str(c["tirar_estado"]))
		p.corpo.tocar("comer", 0.2)
		return "Usou %s." % d.get("nome", id)
	if d.has("ensina"):
		var mid := str(d["ensina"])
		if p.conjurador.conhece(mid):
			return "Você já sabe isso."
		tirar(p.ficha, id, 1)
		p.conjurador.aprender(mid)
		Barramento.emitir("aprendeu_magia", {"alvo": str(p.ficha.get("id", "")), "magia": mid, "por": "tomo"})
		return "Aprendeu %s." % Registro.obter("magias", mid).get("nome", mid)
	if d.has("poder"):
		return usar_poder(p, d)
	return "Não dá para usar isso assim."


## Poder de arma/escudo: lança a magia ligada pelo mesmo executor do jogador.
static func usar_poder(p: Pessoa, d: Dictionary) -> String:
	var pd: Dictionary = d.get("poder", {})
	var mid := str(pd.get("magia", ""))
	if not Registro.existe("magias", mid):
		return "Esse poder ainda não tem magia ligada."
	var rec: Dictionary = p.ficha.get("recarga_itens", {})
	var agora := Time.get_ticks_msec() / 1000.0
	if agora < float(rec.get(str(d["id"]), 0.0)):
		return "Ainda recarregando."
	rec[str(d["id"])] = agora + float(pd.get("recarga", 10.0))
	p.ficha["recarga_itens"] = rec
	var mira := p.global_position + p.direcao_mira * 12.0 if p.direcao_mira.length() > 0.1 else p.global_position - p.global_transform.basis.z * 12.0
	InstanciaMagia.lancar(p, Registro.obter("magias", mid), mira, null)
	return "%s: %s" % [d.get("nome", ""), Registro.obter("magias", mid).get("nome", mid)]


## Preço de um item numa loja (o comerciante cobra mais de quem não gosta).
## Preço (ver Economia): base × regional × oferta × reputação.
static func preco(id: String, vendedor: Dictionary, comprador_id: String, vendendo: bool, comprador: Dictionary = {}, onde := Vector3.INF) -> int:
	return Economia.preco(id, vendedor, comprador_id, comprador, vendendo, onde)
