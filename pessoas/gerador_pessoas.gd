class_name GeradorPessoas
extends RefCounted
## Gera pessoas (fichas) a partir das culturas do Registro: nome (dos nomes de
## exemplo da cultura), esfera (a esfera determina o reino), aparência, idade,
## nível e personalidade. Com a mesma semente sai sempre a mesma pessoa.

const TRAJES := ["Peasant", "Ranger"]
const CABELOS_H := ["Hair_SimpleParted", "Hair_Buzzed", "Hair_Long", "Hair_Beard", ""]
const CABELOS_M := ["Hair_Buns", "Hair_Long", "Hair_BuzzedFemale", "Hair_SimpleParted"]
const CORES_CABELO := ["1c1410", "3a281c", "5a3a22", "8a5a30", "b8894a", "d4b07a", "7a2e1c"]
const PECAS := {
	"Peasant": ["Arms", "Legs", "Feet"],
	"Ranger": ["Arms", "Legs", "Feet_Boots", "Acc_Pauldron"],
}
const PECAS_F := {
	"Peasant": ["Arms", "Legs", "Feet"],
	"Ranger": ["Arms", "Legs", "Feet", "Acc_Pauldrons"],
}


static func cultura_da_esfera(esfera: String) -> Dictionary:
	for c: Dictionary in Registro.todos("culturas"):
		if str(c.get("esfera_id", "")) == esfera:
			return c
	return {}


static func gerar(semente: int, opcoes := {}) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = semente
	var esferas := Registro.todos("esferas")
	var esfera := str(opcoes.get("esfera", ""))
	if esfera == "" and not esferas.is_empty():
		esfera = str(esferas[rng.randi() % esferas.size()]["id"])
	var cultura := cultura_da_esfera(esfera)
	var sexo := str(opcoes.get("sexo", "Male" if rng.randf() < 0.5 else "Female"))
	var nomes: Array = cultura.get("nomes", ["Sem nome"])
	var nome := str(opcoes.get("nome", nomes[rng.randi() % nomes.size()]))
	var idade := float(opcoes.get("idade", rng.randf_range(16.0, 62.0)))
	var nivel := int(opcoes.get("nivel", 1))
	var traje := str(opcoes.get("traje", TRAJES[rng.randi() % TRAJES.size()]))
	var cabelos := CABELOS_H if sexo == "Male" else CABELOS_M
	var cabelo := str(cabelos[rng.randi() % cabelos.size()])
	var cor := str(CORES_CABELO[rng.randi() % CORES_CABELO.size()])
	if idade > 58.0:
		cor = "c9c4bc"
	var pecas: Array = (PECAS if sexo == "Male" else PECAS_F)[traje]
	var f := {
		"id": str(opcoes.get("id", "p%d" % (semente & 0x7fffffff))),
		"nome": nome, "sexo": sexo, "esfera": esfera, "cultura": str(cultura.get("id", "")),
		"reino": str(cultura.get("id", "")), "nascimento": Idade.nascimento_para(idade), "idade": int(idade),
		"nivel": 1, "xp": 0.0,
		"aparencia": {"sexo": sexo, "traje": traje, "partes": pecas.duplicate(), "cabelo": cabelo, "cor_cabelo": cor},
		"personalidade": personalidade(rng, opcoes.get("personalidade", {})),
		"especie": str(opcoes.get("especie", "humano")),
		"profissao": str(opcoes.get("profissao", "sem_oficio")),
		"necessidades": {"sono": snappedf(rng.randf_range(60, 100), 1.0), "social": snappedf(rng.randf_range(40, 100), 1.0), "lazer": snappedf(rng.randf_range(40, 100), 1.0)},
		"semente": semente,
	}
	if opcoes.has("hostis"):
		f["hostis"] = opcoes["hostis"]
	if idade >= 14.0 and not opcoes.has("sem_equipamento"):
		var eq := equipamento_de(str(f["profissao"]), rng)
		if not eq.is_empty():
			f["equip"] = eq
			# arco e besta vêm com munição na bolsa
			var mun := str(Registro.obter("itens", str(eq.get("arma", ""))).get("municao", "")) if eq.has("arma") else ""
			if mun != "":
				f["inventario"] = [{"id": mun, "qtd": rng.randi_range(10, 25)}]
	if nivel > 1:
		var at := Atributos.new()
		for k: String in Evolucao.POR_NIVEL:
			at.base[k] = float(at.base.get(k, 0.0)) + float(Evolucao.POR_NIVEL[k]) * (nivel - 1)
		# um pouco de variação individual
		for k2: String in ["forca", "agilidade", "resistencia", "percepcao", "fluxo", "forca_funcional"]:
			at.base[k2] = float(at.base[k2]) * rng.randf_range(0.85, 1.15)
		f["nivel"] = nivel
		f["atributos_base"] = at.base.duplicate()
	return f


## O que a pessoa veste pelo ofício (campo "equipamento" da profissão:
## "id" ou "id:chance"). Cada peça vai no lugar dela; duas no mesmo lugar, fica a primeira.
static func equipamento_de(prof: String, rng: RandomNumberGenerator) -> Dictionary:
	var eq := {}
	var pd := Registro.obter("profissoes", prof) if Registro.existe("profissoes", prof) else {}
	for e: Variant in pd.get("equipamento", []):
		var partes := str(e).split(":")
		var id := partes[0].strip_edges()
		var chance := float(partes[1]) if partes.size() > 1 else 1.0
		if not Registro.existe("itens", id) or rng.randf() > chance:
			continue
		var d := Registro.obter("itens", id)
		var slot := Equipamento.slot_para({"equip": eq}, d)
		# arma de duas mãos não deixa escudo (e o contrário)
		if slot == "mao_esquerda" and eq.has("arma") and Armas.maos(Registro.obter("itens", str(eq["arma"]))) == "duas":
			continue
		if slot == "arma" and eq.has("mao_esquerda") and Armas.maos(d) == "duas":
			continue
		if slot != "" and slot != "sela" and not eq.has(slot):
			eq[slot] = id
	return eq


## Os 12 traços (dados/personalidade): sorteio pela distribuição de cada um.
## `fixos` sobrescreve traços (o editor de pessoas).
static func personalidade(rng: RandomNumberGenerator, fixos := {}) -> Dictionary:
	var r := {}
	for t: Dictionary in Registro.todos("personalidade"):
		var id := str(t["id"])
		if fixos.has(id):
			r[id] = float(fixos[id])
			continue
		var v := rng.randfn(float(t.get("media", 0.5)), float(t.get("desvio", 0.2)))
		r[id] = snappedf(clampf(v, float(t.get("min", 0.0)), float(t.get("max", 1.0))), 0.01)
	return r


## Muda um traço um pouco durante a vida (o que acontece marca a pessoa).
static func marcar_traco(ficha: Dictionary, traco: String, quanto: float) -> void:
	var p: Dictionary = ficha.get("personalidade", {})
	p[traco] = snappedf(clampf(float(p.get(traco, 0.5)) + quanto, 0.0, 1.0), 0.01)
	ficha["personalidade"] = p


## Aplica os atributos de base gerados (se houver) numa pessoa já criada.
static func aplicar_base(p: Pessoa) -> void:
	if p.ficha.has("atributos_base") and not p.ficha.has("atributos"):
		var b: Dictionary = p.ficha["atributos_base"]
		for k: String in b:
			p.atributos.base[k] = float(b[k])
		p.atributos._mudou()
		p.atributos.encher()
