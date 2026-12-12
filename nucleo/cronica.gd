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
	entradas.append(e)
	registrou.emit(e)
	return e


func sobre(id: String) -> Array:
	return entradas.filter(func(e: Dictionary) -> bool: return (e.get("participantes", []) as Array).has(id))


func _ao_morrer(d: Dictionary) -> void:
	var nome := str(d.get("nome", ""))
	if nome == "" or nome == "Boneco de treino":
		return
	var quem := str(d.get("alvo", ""))
	var por := str(d.get("origem", ""))
	var texto := "%s morreu." % nome
	registrar("morte", texto, [quem, por] if por != "" else [quem], str(d.get("local", "")), "regiao")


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
