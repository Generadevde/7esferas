class_name Inventario
extends RefCounted
## Inventário, equipamentos e ouro de qualquer pessoa (jogador e NPC iguais).
## Na ficha: inventario [{id, qtd}], equip {slot: id}, ouro.
## Equipar soma os atributos do item (fonte "equip:<slot>"); armadura com
## Marca põe a Marca; arma muda o golpe (dano, alcance, tipo); consumível usa
## fome, vida, energia e estados. Nada se duplica: tudo passa por aqui.

## Lugares do corpo (Registro "slots": o criador pode pôr slots dele). Cada
## slot aceita tipos de peça ("aceita"); dois anéis usam os slots anel_1 e anel_2.
const SLOTS_PADRAO := [
	{"id": "cabeca", "nome": "Cabeça", "aceita": ["cabeca"], "ordem": 1},
	{"id": "ombros", "nome": "Ombros", "aceita": ["ombros"], "ordem": 2},
	{"id": "corpo", "nome": "Torso", "aceita": ["corpo"], "ordem": 3},
	{"id": "capa", "nome": "Capa", "aceita": ["capa"], "ordem": 4},
	{"id": "costas", "nome": "Costas", "aceita": ["costas"], "ordem": 5},
	{"id": "maos", "nome": "Mãos", "aceita": ["maos"], "ordem": 6},
	{"id": "cinto", "nome": "Cintura", "aceita": ["cinto"], "ordem": 7},
	{"id": "pernas", "nome": "Pernas", "aceita": ["pernas"], "ordem": 8},
	{"id": "pes", "nome": "Pés", "aceita": ["pes"], "ordem": 9},
	{"id": "amuleto", "nome": "Amuleto", "aceita": ["amuleto"], "ordem": 10},
	{"id": "anel_1", "nome": "Anel", "aceita": ["anel"], "ordem": 11},
	{"id": "anel_2", "nome": "Anel", "aceita": ["anel"], "ordem": 12},
	{"id": "acessorio", "nome": "Acessório", "aceita": ["acessorio"], "ordem": 13},
	{"id": "arma", "nome": "Arma", "aceita": ["arma"], "ordem": 14},
	{"id": "mao_esquerda", "nome": "Mão esquerda", "aceita": ["mao_esquerda"], "ordem": 15},
]
## Tipos de peça (o campo "slot" do item) e o nome de cada um.
const NOMES_TIPO_SLOT := {"cabeca": "Cabeça", "ombros": "Ombros", "corpo": "Torso", "capa": "Capa", "costas": "Costas",
	"maos": "Mãos", "cinto": "Cintura", "pernas": "Pernas", "pes": "Pés", "amuleto": "Amuleto", "anel": "Anel",
	"acessorio": "Acessório", "arma": "Arma", "mao_esquerda": "Mão esquerda", "sela": "Sela (bicho)"}
const CAPACIDADE := 30


static func item(id: String) -> Dictionary:
	return Registro.obter("itens", id) if Registro.existe("itens", id) else {}


## Os slots do corpo, em ordem (os do criador por cima dos padrões).
static func slots() -> Array:
	var l: Array = Registro.todos("slots")
	if l.is_empty():
		return SLOTS_PADRAO
	l = l.duplicate()
	l.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a.get("ordem", 99)) < int(b.get("ordem", 99)))
	return l


static func ids_slots() -> Array:
	return slots().map(func(s: Dictionary) -> String: return str(s["id"]))


static func nome_slot(id: String) -> String:
	for s: Dictionary in slots():
		if str(s["id"]) == id:
			return str(s.get("nome", id))
	return str(NOMES_TIPO_SLOT.get(id, id))


## Tipos de peça que algum slot aceita: [[tipo, nome], …] (editor de itens).
static func tipos_slot() -> Array:
	var r: Array = []
	var vistos := {}
	for s: Dictionary in slots():
		for t: Variant in s.get("aceita", [s["id"]]):
			if not vistos.has(str(t)):
				vistos[str(t)] = true
				r.append([str(t), str(NOMES_TIPO_SLOT.get(str(t), s.get("nome", t)))])
	r.append(["sela", NOMES_TIPO_SLOT["sela"]])
	return r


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
	# perecível: a pilha guarda o dia em que foi feita (só junta do mesmo dia)
	var perecivel := float((d.get("consumivel", {}) as Dictionary).get("estraga_em", 0.0)) > 0.0
	var hoje := Relogio.dia()
	for e: Dictionary in l:
		if perecivel and int(e.get("dia", hoje)) != hoje:
			continue
		if str(e["id"]) == id and int(e.get("qtd", 1)) < pilha:
			var cabe := mini(qtd, pilha - int(e["qtd"]))
			e["qtd"] = int(e["qtd"]) + cabe
			qtd -= cabe
			if qtd <= 0:
				return 0
	while qtd > 0 and l.size() < capacidade(f):
		var n := mini(qtd, pilha)
		var nova := {"id": id, "qtd": n}
		if perecivel:
			nova["dia"] = hoje
			nova["hora"] = snappedf(Relogio.hora(), 0.5)
		l.append(nova)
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


## Campos de uma unidade que não empilha (durabilidade, gemas encaixadas).
const CAMPOS_PECA := ["dur", "encaixes", "qualidade", "encanto", "bonus"]


## Põe uma entrada {id, qtd, dur?, encaixes?}; devolve quantos não couberam.
## Peça com estado próprio entra sozinha, sem misturar com as outras.
static func dar_entrada(f: Dictionary, e: Dictionary) -> int:
	var id := str(e.get("id", ""))
	var qtd := int(e.get("qtd", 1))
	var extras := {}
	for k: String in CAMPOS_PECA:
		if e.has(k):
			extras[k] = e[k]
	if extras.is_empty():
		return dar(f, id, qtd)
	var l := lista(f)
	if item(id).is_empty() or l.size() >= capacidade(f):
		return qtd
	var n := {"id": id, "qtd": 1}
	n.merge(extras.duplicate(true))
	l.append(n)
	if bool(f.get("jogador", false)):
		Barramento.emitir("item_ganho", {"alvo": str(f.get("id", "")), "item": id, "qtd": 1})
	return qtd - 1


## Tira uma unidade de `id` (a do índice, se dado) e devolve o estado dela.
static func _tirar_unidade(f: Dictionary, id: String, indice := -1) -> Dictionary:
	var l := lista(f)
	var i := indice
	if i < 0 or i >= l.size() or str(l[i]["id"]) != id:
		i = -1
		for j in range(l.size() - 1, -1, -1):
			if str(l[j]["id"]) == id:
				i = j
				break
	if i < 0:
		return {"falhou": true}
	var e: Dictionary = l[i]
	var extras := {}
	for k: String in CAMPOS_PECA:
		if e.has(k):
			extras[k] = e[k]
	e["qtd"] = int(e.get("qtd", 1)) - 1
	if int(e["qtd"]) <= 0:
		l.remove_at(i)
	return extras


## A peça vestida num slot como entrada de inventário (com o estado dela).
static func entrada_equipada(f: Dictionary, slot: String) -> Dictionary:
	var eq: Dictionary = f.get("equip", {})
	if not eq.has(slot):
		return {}
	var e := {"id": str(eq[slot]), "qtd": 1}
	var est: Dictionary = (f.get("equip_estado", {}) as Dictionary).get(slot, {})
	for k: String in CAMPOS_PECA:
		if est.has(k) and not (k == "encaixes" and (est[k] as Array).is_empty()):
			e[k] = est[k]
	return e


static func ouro(f: Dictionary) -> int:
	return int(f.get("ouro", 0))


static func mudar_ouro(f: Dictionary, quanto: int) -> bool:
	if ouro(f) + quanto < 0:
		return false
	f["ouro"] = ouro(f) + quanto
	return true


# ---------------------------------------------------------------- equipar

## Veste a peça (a do índice do inventário, se dado). "" = deu certo.
# ---------------------------------------------------------------- atalhos de arma (Q, E e R)

const ATALHOS_ARMA := 3

## A arma guardada no atalho `i` (0 = Q, 1 = E, 2 = R), ou "".
static func atalho_arma(f: Dictionary, i: int) -> String:
	var a: Array = f.get("armas_atalho", ["", "", ""])
	return str(a[i]) if i >= 0 and i < a.size() else ""


static func definir_atalho_arma(f: Dictionary, i: int, id: String) -> void:
	var a: Array = (f.get("armas_atalho", ["", "", ""]) as Array).duplicate()
	while a.size() < ATALHOS_ARMA:
		a.append("")
	# a mesma arma não fica nos dois atalhos
	for k in a.size():
		if str(a[k]) == id:
			a[k] = ""
	a[i] = id
	f["armas_atalho"] = a


## Aperta o atalho: a arma vai para a mão (a que estava volta para a bolsa).
## Devolve o texto do aviso.
static func usar_atalho_arma(p: Pessoa, i: int) -> String:
	var id := atalho_arma(p.ficha, i)
	if id == "":
		return "Nada neste atalho. No Inventário, clique numa arma e escolha o atalho."
	var nome := str(item(id).get("nome", id))
	var eq: Dictionary = p.ficha.get("equip", {})
	if str(eq.get("arma", "")) == id:
		return "%s já está na mão." % nome
	if quantos(p.ficha, id) <= 0:
		return "%s não está com você." % nome
	if p.estado in ["acao", "rendido", "caido", "morto"]:
		return "Agora não dá para trocar de arma."
	var erro := equipar(p, id, "arma")
	if erro != "":
		return erro
	Sons.tocar_3d("abrir", p.global_position, -8.0, 0.8)
	return "%s na mão." % nome


static func equipar(p: Pessoa, id: String, slot_pref := "", indice := -1) -> String:
	var d := item(id)
	if str(d.get("slot", "")) == "":
		return "Isso não se veste."
	var motivo := Equipamento.compativel(p, d)
	if motivo != "":
		return motivo
	if bool(d.get("cosmetico", false)):
		return vestir_aparencia(p, id, slot_pref, indice)
	if quantos(p.ficha, id) <= 0:
		return "Não tem esse item."
	var slot := Equipamento.slot_para(p.ficha, d, slot_pref)
	# arma de uma mão pode ir na mão esquerda (duas armas)
	if slot_pref == "mao_esquerda" and str(d.get("slot", "")) == "arma" and Armas.maos(d) == "uma":
		slot = "mao_esquerda"
	if slot == "":
		return "Não há lugar para isso no corpo."
	var eq: Dictionary = p.ficha.get("equip", {})
	# duas mãos: a esquerda fica livre (e o contrário)
	if slot == "arma" and Armas.maos(d) == "duas" and eq.has("mao_esquerda"):
		_desequipar(p, "mao_esquerda")
	if slot == "mao_esquerda" and eq.has("arma") and Armas.maos(item(str(eq["arma"]))) == "duas":
		return "A arma na mão direita usa as duas mãos."
	if eq.has(slot):
		_desequipar(p, slot)
	var extras := _tirar_unidade(p.ficha, id, indice)
	if extras.has("falhou"):
		return "Não tem esse item."
	if not extras.has("dur") and Equipamento.dur_max(d) > 0.0:
		extras["dur"] = Equipamento.dur_max(d)
	eq[slot] = id
	p.ficha["equip"] = eq
	var est: Dictionary = p.ficha.get("equip_estado", {})
	est[slot] = extras
	p.ficha["equip_estado"] = est
	aplicar(p)
	return ""


static func desequipar(p: Pessoa, slot: String) -> void:
	_desequipar(p, slot)
	aplicar(p)


static func _desequipar(p: Pessoa, slot: String) -> void:
	var eq: Dictionary = p.ficha.get("equip", {})
	if not eq.has(slot):
		return
	var e := entrada_equipada(p.ficha, slot)
	eq.erase(slot)
	p.ficha["equip"] = eq
	var est: Dictionary = p.ficha.get("equip_estado", {})
	est.erase(slot)
	p.ficha["equip_estado"] = est
	if dar_entrada(p.ficha, e) > 0 and p.mundo:
		ItemNoChao.criar(p.global_position + p.frente() * 0.6, {"itens": [e], "ouro": 0}, p.mundo)


## Aparência (roupa cosmética ou qualquer peça "por cima"): muda só o visual
## daquele lugar; não soma nada; tirar devolve ao inventário. Regra: a camada
## de aparência fica por cima da peça de verdade do mesmo slot.
static func vestir_aparencia(p: Pessoa, id: String, slot_pref := "", indice := -1) -> String:
	var d := item(id)
	var slot := Equipamento.slot_para({"equip": p.ficha.get("aparencia_equip", {})}, d, slot_pref)
	if slot == "" or slot == "arma":
		return "Isso não serve como aparência."
	var ap: Dictionary = p.ficha.get("aparencia_equip", {})
	if ap.has(slot):
		tirar_aparencia(p, slot)
	var extras := _tirar_unidade(p.ficha, id, indice)
	if extras.has("falhou"):
		return "Não tem esse item."
	ap[slot] = id
	p.ficha["aparencia_equip"] = ap
	_visual(p)
	return ""


static func tirar_aparencia(p: Pessoa, slot: String) -> void:
	var ap: Dictionary = p.ficha.get("aparencia_equip", {})
	if not ap.has(slot):
		return
	var id := str(ap[slot])
	ap.erase(slot)
	p.ficha["aparencia_equip"] = ap
	dar(p.ficha, id, 1)
	_visual(p)


## Esconde (ou mostra) o que está vestido num slot, sem tirar.
static func alternar_esconder(p: Pessoa, slot: String) -> void:
	var l: Array = p.ficha.get("esconder", [])
	if l.has(slot):
		l.erase(slot)
	else:
		l.append(slot)
	p.ficha["esconder"] = l
	_visual(p)


## Refaz os efeitos dos equipamentos: atributos, defesas, peso e mobilidade,
## Marcas de peças e de conjuntos, e o que aparece no corpo.
static func aplicar(p: Pessoa) -> void:
	p.atributos.tirar_mod("equip", "", false)
	p.atributos.tirar_mod("equip_x", "", false)
	p.atributos.tirar_mod("equip_peso", "", false)
	for slot: String in ids_slots():
		p.atributos.tirar_mod("equip:" + slot, "", false)
	var r := Equipamento.resumo(p.ficha, {}, float(p.atributos.base.get("forca", 10.0)))
	for k: String in (r["atributos"] as Dictionary):
		p.atributos.por_mod("equip", k, "somar", float(r["atributos"][k]))
	for k2: String in (r["mult"] as Dictionary):
		p.atributos.por_mod("equip_x", k2, "multiplicar", float(r["mult"][k2]))
	if float(r["mobilidade"]) < 1.0:
		p.atributos.por_mod("equip_peso", "velocidade", "multiplicar", float(r["mobilidade"]))
	p.atributos._mudou()
	p.set_meta("equip_calc", r)
	if p.marcas:
		p.marcas.sincronizar_fontes(["item:", "conjunto:"], r["marcas"])
	_visual(p)


static func arma(p: Pessoa) -> Dictionary:
	var eq: Dictionary = p.ficha.get("equip", {})
	return item(str(eq.get("arma", "")))


static func _visual(p: Pessoa) -> void:
	if p.corpo == null or not is_instance_valid(p.corpo):
		return
	VisualEquipamento.refazer(p)


# ---------------------------------------------------------------- usar

## Usa um item (comer, beber, ler, ligar o poder). Devolve um texto para o aviso.
static func usar(p: Pessoa, id: String) -> String:
	var d := item(id)
	if d.is_empty() or quantos(p.ficha, id) <= 0:
		return ""
	if d.has("consumivel"):
		# efeitos, substâncias, frescor: Consumo (ITENS 05)
		var t := Consumo.usar(p, id)
		if p.corpo:
			p.corpo.tocar("comer", 0.2)
		return t
	if d.has("ensina_receitas"):
		var novas: Array = []
		for rid: Variant in d["ensina_receitas"]:
			if Craft.aprender(p, str(rid), "livro"):
				novas.append(str(Registro.obter("receitas", str(rid)).get("nome", rid)))
		if novas.is_empty():
			return "Você já sabe essas receitas."
		tirar(p.ficha, id, 1)
		return "Aprendeu: %s." % ", ".join(novas)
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
