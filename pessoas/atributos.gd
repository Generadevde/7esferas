class_name Atributos
extends RefCounted
## Atributos de uma pessoa (jogador e NPC iguais): valor de base, modificadores
## por fonte (marca, item, magia, idade…) e os recursos que gastam (vida,
## energia, estamina). Seção 18 da especificação: separa base, modificadores e
## valores atuais.

signal mudou

const PADRAO := {
	"vida_max": 100.0, "energia_max": 100.0, "estamina_max": 100.0,
	"forca": 10.0, "agilidade": 10.0, "resistencia": 10.0, "percepcao": 10.0,
	"velocidade": 10.0, "defesa": 5.0, "precisao": 10.0,
	"regen_vida": 0.4, "regen_energia": 2.0, "regen_estamina": 22.0,
	"dominio": 6.0, "fluxo": 10.0, "forca_funcional": 10.0,
}
## Nomes para a interface.
const NOMES := {
	"vida_max": "Vida", "energia_max": "Energia", "estamina_max": "Estamina", "forca": "Força",
	"agilidade": "Agilidade", "resistencia": "Resistência", "percepcao": "Percepção", "velocidade": "Velocidade",
	"defesa": "Defesa", "precisao": "Precisão", "regen_vida": "Regeneração de vida",
	"regen_energia": "Regeneração de energia", "regen_estamina": "Regeneração de estamina",
	"dominio": "Domínio", "fluxo": "Fluxo", "forca_funcional": "Força funcional",
}

var base := PADRAO.duplicate()
## Modificadores: lista de {"fonte", "atributo", "op": "somar"|"multiplicar", "valor"}
var mods: Array = []
var vida := 100.0
var energia := 100.0
var estamina := 100.0
var _cache := {}


func valor(nome: String) -> float:
	if _cache.has(nome):
		return _cache[nome]
	var v := float(base.get(nome, 0.0))
	var mult := 1.0
	for m: Dictionary in mods:
		if m["atributo"] != nome:
			continue
		if m["op"] == "multiplicar":
			mult *= float(m["valor"])
		else:
			v += float(m["valor"])
	v *= mult
	_cache[nome] = v
	return v


## Põe um modificador. Uma fonte só tem um modificador por atributo (é idempotente).
func por_mod(fonte: String, atributo: String, op: String, v: float) -> void:
	tirar_mod(fonte, atributo, false)
	mods.append({"fonte": fonte, "atributo": atributo, "op": op, "valor": v})
	_mudou()


func tirar_mod(fonte: String, atributo := "", avisar := true) -> void:
	var antes := mods.size()
	mods = mods.filter(func(m: Dictionary) -> bool:
		return not (m["fonte"] == fonte and (atributo == "" or m["atributo"] == atributo)))
	if avisar and mods.size() != antes:
		_mudou()


func tem_fonte(fonte: String) -> bool:
	for m: Dictionary in mods:
		if m["fonte"] == fonte:
			return true
	return false


func _mudou() -> void:
	_cache.clear()
	vida = minf(vida, valor("vida_max"))
	energia = minf(energia, valor("energia_max"))
	estamina = minf(estamina, valor("estamina_max"))
	mudou.emit()


## Soma de vários atributos (regra da sincronia: "pontos de combate").
func pontos_combate() -> float:
	return roundf(valor("forca") * 2.0 + valor("agilidade") * 1.5 + valor("resistencia") * 1.5 + valor("defesa")
		+ valor("precisao") + valor("velocidade") + valor("fluxo") * 1.5 + valor("forca_funcional") * 2.0
		+ valor("vida_max") * 0.1 + valor("energia_max") * 0.1)


func encher() -> void:
	vida = valor("vida_max")
	energia = valor("energia_max")
	estamina = valor("estamina_max")
	mudou.emit()


func estado() -> Dictionary:
	return {"base": base.duplicate(), "mods": mods.duplicate(true), "vida": vida, "energia": energia, "estamina": estamina}


func restaurar(d: Dictionary) -> void:
	base = PADRAO.duplicate()
	var b: Dictionary = d.get("base", {})
	for k: String in b:
		base[k] = float(b[k])
	mods = (d.get("mods", []) as Array).duplicate(true)
	_cache.clear()
	vida = float(d.get("vida", valor("vida_max")))
	energia = float(d.get("energia", valor("energia_max")))
	estamina = float(d.get("estamina", valor("estamina_max")))
	mudou.emit()
