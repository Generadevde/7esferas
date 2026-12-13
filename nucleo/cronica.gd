extends Node
## Crônica do mundo: os acontecimentos que importam (mortes, vitórias,
## descobertas, fundações, níveis marcantes…), com dia do mundo, quem
## participou, onde e o alcance da notícia. Não registra cada golpe.
## Também guarda as vidas anteriores do jogador (para a próxima pessoa ler).

signal registrou(entrada: Dictionary)

var entradas: Array = []
var vidas: Array = []          # vidas anteriores do jogador
var _seq := 0


func _ready() -> void:
	Barramento.ouvir("morte", _ao_morrer)
	Barramento.ouvir("subiu_nivel", _ao_subir)
	Barramento.ouvir("construcao_desabou", _ao_desabar)
	Barramento.ouvir("morte", Renome.ao_morrer)
	Barramento.ouvir("descobriu_magia", Renome.ao_descobrir)
	Projeto.aberto.connect(_ao_abrir)


func _ao_abrir(_info: Dictionary) -> void:
	var d: Dictionary = Projeto.estado.get("cronica", {})
	entradas = (d.get("entradas", []) as Array).duplicate(true)
	vidas = (d.get("vidas", []) as Array).duplicate(true)
	_seq = int(d.get("seq", entradas.size()))
	Projeto.coletor("cronica", estado)


func estado() -> Dictionary:
	return {"entradas": entradas, "vidas": vidas, "seq": _seq}


## Registra um acontecimento. `participantes`: ids; `alcance`: "local", "regiao", "reino", "mundo".
func registrar(tipo: String, texto: String, participantes: Array = [], local := "", alcance := "local", extra := {}) -> Dictionary:
	_seq += 1
	var e := {"id": "c%d" % _seq, "tipo": tipo, "texto": texto, "participantes": participantes, "local": local,
		"alcance": alcance, "dia": Relogio.dia(), "hora": Relogio.texto_hora(), "data": Relogio.texto_data()}
	for k: String in extra:
		e[k] = extra[k]
	if e.has("posicao") and e["posicao"] is Vector3:
		var pos: Vector3 = e["posicao"]
		e["posicao"] = [pos.x, pos.y, pos.z]
		if is_inside_tree():
			Memoria.testemunhas(get_tree(), pos, {"tipo": tipo, "evento": e["id"], "texto": texto, "local": local,
				"participantes": participantes, "peso": 3.0 if tipo in ["morte", "destruicao", "descoberta"] else 1.5}, participantes.slice(0, 1) if tipo == "morte" else [])
	entradas.append(e)
	registrou.emit(e)
	return e


func sobre(id: String) -> Array:
	return entradas.filter(func(e: Dictionary) -> bool: return (e.get("participantes", []) as Array).has(id))


func _ao_morrer(d: Dictionary) -> void:
	var nome := str(d.get("nome", ""))
	if nome == "" or nome == "Boneco de treino" or bool(d.get("bicho", false)):
		return
	var quem := str(d.get("alvo", ""))
	var por := str(d.get("origem", ""))
	var texto := "%s morreu." % nome
	var local := str(d.get("local", ""))
	var mundos := get_tree().get_nodes_in_group("mundo") if is_inside_tree() else []
	if local == "" and not mundos.is_empty() and d.get("posicao") is Vector3:
		local = (mundos[0] as Mundo).nome_lugar(d["posicao"])
	registrar("morte", texto, [quem, por] if por != "" else [quem], local, "regiao", {"posicao": d.get("posicao", null)} if d.get("posicao") is Vector3 else {})


func _ao_desabar(d: Dictionary) -> void:
	var extra := {"posicao": d["posicao"]} if d.get("posicao") is Vector3 else {}
	registrar("destruicao", "%s desabou." % str(d.get("nome", "Uma construção")), [], str(d.get("local", "")), "regiao", extra)


func _ao_subir(d: Dictionary) -> void:
	var nivel := int(d.get("nivel", 1))
	if nivel % 5 != 0:
		return
	registrar("nivel", "Chegou ao nível %d." % nivel, [str(d.get("alvo", ""))], "", "local")


## Guarda o resumo de uma vida do jogador que acabou.
func guardar_vida(ficha: Dictionary, como: String) -> Dictionary:
	var v := {"id": ficha.get("id", ""), "nome": ficha.get("nome", ""), "esfera": ficha.get("esfera", ""),
		"nivel": ficha.get("nivel", 1), "idade": ficha.get("idade", 0), "nascimento": ficha.get("nascimento", 0),
		"morte_dia": Relogio.dia(), "como": como, "feitos": sobre(str(ficha.get("id", ""))).map(func(e: Dictionary) -> String: return str(e["texto"]))}
	vidas.append(v)
	return v
