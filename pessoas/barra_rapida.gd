class_name BarraRapida
extends RefCounted
## A barra de baixo (1.5): 10 espaços (teclas 1 a 0) com armas e magias
## misturadas. A rodinha do mouse passa por todos os que têm algo.
##
## Escolher uma arma põe a arma na mão; escolher uma magia põe a magia "na
## mão" (o botão direito lança). As duas ficam juntas quando cabem nas mãos:
## arma de uma mão + magia de uma mão; magia de nenhuma mão vai com qualquer
## arma; magia de duas mãos guarda a arma (os golpes saem sem arma até pegar
## a arma de novo). A regra das mãos é a mesma do NPC (Armas.liberar_maos).
##
## Na ficha: "atalhos" (10 textos: "m:<magia>", "a:<item>" ou ""),
## "atalho_sel" (o espaço escolhido) e "magia_mao" (a magia na mão).

const TAM := 10


static func garantir(f: Dictionary) -> void:
	if f.has("atalhos") and (f["atalhos"] as Array).size() == TAM:
		return
	var a: Array = []
	if f.has("atalhos"):
		a = (f["atalhos"] as Array).duplicate()
	else:
		# jogos salvos antes da 1.5: as 7 magias da barra e as 3 armas de Q, E e R
		var magias: Array = f.get("barra", f.get("magias", []))
		for id: Variant in magias:
			if str(id) != "" and a.size() < 7:
				a.append("m:" + str(id))
		for id2: Variant in f.get("armas_atalho", []):
			if str(id2) != "" and a.size() < TAM:
				a.append("a:" + str(id2))
	while a.size() < TAM:
		a.append("")
	a.resize(TAM)
	f["atalhos"] = a
	f.erase("barra")
	f.erase("armas_atalho")
	if not f.has("atalho_sel"):
		f["atalho_sel"] = -1


static func lista(f: Dictionary) -> Array:
	garantir(f)
	return f["atalhos"]


## {"tipo": "magia" | "arma" | "", "id": ...}
static func entrada(f: Dictionary, i: int) -> Dictionary:
	var a := lista(f)
	if i < 0 or i >= a.size():
		return {"tipo": "", "id": ""}
	var s := str(a[i])
	if s.begins_with("m:"):
		return {"tipo": "magia", "id": s.substr(2)}
	if s.begins_with("a:"):
		return {"tipo": "arma", "id": s.substr(2)}
	return {"tipo": "", "id": ""}


## Põe uma magia ou arma no espaço `i` (se já estava em outro, troca de lugar).
static func por(f: Dictionary, i: int, tipo: String, id: String) -> void:
	var a := lista(f)
	if i < 0 or i >= a.size():
		return
	var cod := ("m:" if tipo == "magia" else "a:") + id if id != "" else ""
	if cod != "":
		var antes := a.find(cod)
		if antes >= 0:
			a[antes] = a[i]
	a[i] = cod


static func tirar(f: Dictionary, i: int) -> void:
	var a := lista(f)
	if i >= 0 and i < a.size():
		a[i] = ""


## Põe no primeiro espaço vazio (se ainda não está na barra). Devolve o espaço ou -1.
static func por_no_vazio(f: Dictionary, tipo: String, id: String) -> int:
	var a := lista(f)
	var cod := ("m:" if tipo == "magia" else "a:") + id
	if a.has(cod):
		return a.find(cod)
	var vazio := a.find("")
	if vazio >= 0:
		a[vazio] = cod
	return vazio


static func tirar_magia(f: Dictionary, id: String) -> void:
	var a := lista(f)
	for i in a.size():
		if str(a[i]) == "m:" + id:
			a[i] = ""
	if str(f.get("magia_mao", "")) == id:
		f.erase("magia_mao")


## Onde está uma magia na barra (-1 se não está).
static func espaco_da_magia(f: Dictionary, id: String) -> int:
	return lista(f).find("m:" + id)


static func magia_na_mao(p: Pessoa) -> String:
	var id := str(p.ficha.get("magia_mao", ""))
	if id != "" and p.conjurador and not p.conjurador.conhece(id):
		p.ficha.erase("magia_mao")
		return ""
	return id


static func selecionado(f: Dictionary) -> int:
	return int(f.get("atalho_sel", -1))


## Escolhe o espaço `i` (tecla ou rodinha). Devolve o texto do aviso ("" = nada a dizer).
static func escolher(p: Pessoa, i: int) -> String:
	var f := p.ficha
	var e := entrada(f, i)
	match str(e["tipo"]):
		"magia":
			var id := str(e["id"])
			var def := Registro.obter("magias", id)
			if def.is_empty() or (p.conjurador and not p.conjurador.conhece(id)):
				return "Você não conhece mais essa magia."
			f["atalho_sel"] = i
			f["magia_mao"] = id
			ajustar_maos(p)
			var n := Magias.maos(def)
			var txt := "%s na mão" % str(def.get("nome", id))
			if p.arma_recolhida and not Inventario.item(str((f.get("equip", {}) as Dictionary).get("arma", ""))).is_empty():
				txt += " (arma guardada: a magia pede %s)" % Magias.nome_maos(n)
			return txt
		"arma":
			var id2 := str(e["id"])
			var eq: Dictionary = f.get("equip", {})
			var txt2 := ""
			if str(eq.get("arma", "")) != id2:
				txt2 = _pegar_arma(p, id2)
				if txt2.begins_with("!"):
					return txt2.substr(1)
			p.arma_recolhida = false
			f["atalho_sel"] = i
			# a magia que não cabe com esta arma sai da mão
			var mm := magia_na_mao(p)
			if mm != "" and Magias.maos(Registro.obter("magias", mm)) > Armas.maos_livres(p):
				f.erase("magia_mao")
			var nome := str(Inventario.item(id2).get("nome", id2))
			return txt2 if txt2 != "" else "%s na mão" % nome
	return ""


## Põe a arma na mão (a que estava volta para a bolsa). Erro começa com "!".
static func _pegar_arma(p: Pessoa, id: String) -> String:
	var nome := str(Inventario.item(id).get("nome", id))
	if Inventario.quantos(p.ficha, id) <= 0:
		return "!%s não está com você." % nome
	if p.estado in ["acao", "rendido", "caido", "morto"]:
		return "!Agora não dá para trocar de arma."
	var erro := Inventario.equipar(p, id, "arma")
	if erro != "":
		return "!" + erro
	Sons.tocar_3d("abrir", p.global_position, -8.0, 0.8)
	return "%s na mão" % nome


## Guarda ou devolve a arma conforme a magia na mão.
static func ajustar_maos(p: Pessoa) -> void:
	var mm := magia_na_mao(p)
	var precisa := Magias.maos(Registro.obter("magias", mm)) if mm != "" else 0
	if precisa > Armas.maos_livres(p):
		Armas.liberar_maos(p, precisa)
	else:
		p.arma_recolhida = false


## Rodinha: o próximo (dir = 1) ou anterior (dir = -1) espaço que tem algo.
static func girar(p: Pessoa, dir: int) -> String:
	var a := lista(p.ficha)
	var i := selecionado(p.ficha)
	for _k in TAM:
		i = posmod(i + dir, TAM)
		if str(a[i]) != "" and _usavel(p, entrada(p.ficha, i)):
			return escolher(p, i)
	return ""


static func _usavel(p: Pessoa, e: Dictionary) -> bool:
	if str(e["tipo"]) == "magia":
		return p.conjurador == null or p.conjurador.conhece(str(e["id"]))
	if str(e["tipo"]) == "arma":
		var id := str(e["id"])
		return Inventario.quantos(p.ficha, id) > 0 or str((p.ficha.get("equip", {}) as Dictionary).get("arma", "")) == id
	return false
