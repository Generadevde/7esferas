class_name TreinoBicho
extends RefCounted
## Treino do bicho pelo dono (ITENS, "Treino e progressão": atributos por
## experiência, habilidades aprendidas, especializações). O dono escolhe uma
## especialidade e treina junto (gasta tempo e fôlego dos dois); cada treino
## sobe os atributos dela e a confiança. A cada tantos treinos o bicho chega
## a um grau novo da especialidade, com o que ela dá. Fora isso o bicho ganha
## experiência lutando (como todo mundo). Números no Registro "treino_bicho".

const PADRAO := {
	"minutos": 30.0,                 # quanto tempo de jogo leva um treino
	"estamina_dono": 20.0,
	"estamina_bicho": 30.0,
	"graus": [5, 15, 30],            # treinos para cada grau
	"especialidades": {
		"luta": {"nome": "Luta", "atributos": ["forca", "resistencia", "defesa"], "grau": {"forca": 1.1, "defesa": 1.1}},
		"corrida": {"nome": "Corrida", "atributos": ["velocidade", "agilidade", "estamina_max"], "grau": {"velocidade": 1.08, "estamina_max": 1.1}},
		"carga": {"nome": "Carga", "atributos": ["resistencia", "vida_max", "forca"], "grau": {"vida_max": 1.1, "resistencia": 1.1, "estamina_max": 1.05}},
		"guarda": {"nome": "Guarda", "atributos": ["percepcao", "agilidade"], "grau": {"percepcao": 1.15}, "alerta_por_grau": 8.0},
	},
}


static func regras() -> Dictionary:
	var r := PADRAO.duplicate(true)
	if Registro.existe("treino_bicho", "padrao"):
		r.merge(Registro.obter("treino_bicho", "padrao"), true)
	return r


static func especialidade(b: Pessoa) -> String:
	return str(b.ficha.get("especialidade", ""))


static func grau(b: Pessoa) -> int:
	var n := int(b.ficha.get("treinos_dono", 0))
	var g := 0
	for limite: Variant in regras()["graus"]:
		if n >= int(limite):
			g += 1
	return g


## Muda a especialidade (os treinos feitos contam para a nova; o grau é recalculado).
static func escolher(b: Pessoa, esp: String) -> void:
	if not (regras()["especialidades"] as Dictionary).has(esp):
		return
	b.ficha["especialidade"] = esp
	aplicar_grau(b)


## Treina junto: devolve o texto do que aconteceu ("!" na frente = não deu).
static func treinar(dono: Pessoa, b: Pessoa) -> String:
	var rg := regras()
	var esp := especialidade(b)
	var e: Dictionary = (rg["especialidades"] as Dictionary).get(esp, {})
	if e.is_empty():
		return "!Escolha no que treinar."
	if str((b.ficha.get("dom", {}) as Dictionary).get("dono", "")) != str(dono.ficha.get("id", "")):
		return "!Só o dono treina."
	if b.global_position.distance_to(dono.global_position) > 6.0:
		return "!O bicho precisa estar perto."
	if dono.atributos.estamina < float(rg["estamina_dono"]) or b.atributos.estamina < float(rg["estamina_bicho"]):
		return "!Cansados demais para treinar agora."
	if float(b.ficha.get("fome", 100.0)) < 20.0:
		return "!Ele está com fome."
	dono.gastar_estamina(float(rg["estamina_dono"]))
	b.gastar_estamina(float(rg["estamina_bicho"]))
	Relogio.minutos += float(rg["minutos"])
	var grau_antes := grau(b)
	for at: String in e.get("atributos", []):
		Evolucao.treinar(b, at, 6.0)
	Evolucao.ganhar_xp(b, 8.0, "treino")
	Evolucao.treinar(dono, "percepcao", 0.5)
	b.ficha["treinos_dono"] = int(b.ficha.get("treinos_dono", 0)) + 1
	var d: Dictionary = b.ficha.get("dom", {})
	d["confianca"] = int(d.get("confianca", 0)) + 1
	b.ficha["dom"] = d
	b.ficha["atributos_base"] = b.atributos.base.duplicate()
	var g := grau(b)
	var txt := "Treinaram %s (%d treinos)." % [str(e.get("nome", esp)).to_lower(), int(b.ficha["treinos_dono"])]
	if g > grau_antes:
		aplicar_grau(b)
		txt = "%s chegou ao grau %d em %s!" % [b.ficha.get("nome", ""), g, str(e.get("nome", esp)).to_lower()]
		Barramento.emitir("bicho_grau", {"alvo": str(b.ficha.get("id", "")), "especialidade": esp, "grau": g, "dono": str(dono.ficha.get("id", ""))})
	Barramento.emitir("bicho_treinou", {"alvo": str(b.ficha.get("id", "")), "especialidade": esp, "origem": str(dono.ficha.get("id", ""))})
	return txt


## O que o grau da especialidade dá: atributos multiplicados (fonte
## "especialidade") e, na guarda, o alcance do alerta.
static func aplicar_grau(b: Pessoa) -> void:
	b.atributos.tirar_mod("especialidade")
	var e: Dictionary = (regras()["especialidades"] as Dictionary).get(especialidade(b), {})
	var g := grau(b)
	if e.is_empty() or g <= 0:
		b.ficha.erase("alerta")
		return
	var por: Dictionary = e.get("grau", {})
	for at: String in por:
		b.atributos.por_mod("especialidade", at, "multiplicar", pow(float(por[at]), g))
	if e.has("alerta_por_grau"):
		b.ficha["alerta"] = float(e["alerta_por_grau"]) * g + 10.0
	else:
		b.ficha.erase("alerta")


## Bicho de guarda que segue o dono avisa quando alguém hostil chega perto.
## Devolve quem ele viu (ou null).
static func vigiar(b: Pessoa, dono: Pessoa) -> Pessoa:
	var alcance := float(b.ficha.get("alerta", 0.0))
	if alcance <= 0.0 or dono == null:
		return null
	for nd: Node in Vizinhanca.perto(b, b.global_position, alcance):
		var o := nd as Pessoa
		if o == null or o == b or o == dono or not o.viva():
			continue
		if Relacoes.hostil(o, dono) and o.global_position.distance_to(dono.global_position) < alcance:
			return o
	return null
