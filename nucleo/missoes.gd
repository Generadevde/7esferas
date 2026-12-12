extends Node
## Missões e objetivos do jogador: a lista, qual está sendo seguida (aparece no
## HUD) e as marcas na bússola. As missões do mundo (eventos, pedidos de NPCs)
## chegam na etapa 9 e entram por `adicionar`. Enquanto não houver nenhuma, o
## HUD mostra a ambição que a pessoa escolheu ao nascer.

signal mudou

## Cada missão: {"id", "titulo", "descricao", "estado": "ativa"|"feita"|"falhou",
##  "objetivos": [{"texto", "feito", "atual", "total"}], "posicao": [x, y, z] (opcional),
##  "origem", "dia"}
var lista: Array = []
var rastreada_id := ""
## Quem é o jogador agora (o jogo põe aqui) — para mostrar a ambição.
var jogador: Node
var _seq := 0


func _ready() -> void:
	Projeto.aberto.connect(_ao_abrir)


func _ao_abrir(_info: Dictionary) -> void:
	var d: Dictionary = Projeto.estado.get("missoes", {})
	lista = (d.get("lista", []) as Array).duplicate(true)
	rastreada_id = str(d.get("rastreada", ""))
	_seq = int(d.get("seq", lista.size()))
	Projeto.coletor("missoes", estado)
	mudou.emit()


func estado() -> Dictionary:
	return {"lista": lista.duplicate(true), "rastreada": rastreada_id, "seq": _seq}


func limpar() -> void:
	lista.clear()
	rastreada_id = ""
	_seq = 0
	mudou.emit()


## Põe uma missão nova. Devolve o id.
func adicionar(m: Dictionary) -> String:
	_seq += 1
	var nova := m.duplicate(true)
	if not nova.has("id"):
		nova["id"] = "m%d" % _seq
	nova["estado"] = str(nova.get("estado", "ativa"))
	nova["dia"] = int(nova.get("dia", Relogio.dia()))
	if not nova.has("objetivos"):
		nova["objetivos"] = []
	lista.append(nova)
	if rastreada_id == "" or achar(rastreada_id).get("estado", "") != "ativa":
		rastreada_id = str(nova["id"])
	Barramento.emitir("missao_nova", {"id": nova["id"], "titulo": nova.get("titulo", "")})
	mudou.emit()
	return str(nova["id"])


func achar(id: String) -> Dictionary:
	for m: Dictionary in lista:
		if str(m.get("id", "")) == id:
			return m
	return {}


func rastrear(id: String) -> void:
	rastreada_id = id
	mudou.emit()


## Avança um objetivo (quantidade) ou marca como feito. Fecha a missão quando todos ficam feitos.
func avancar(id: String, indice: int, qtd := 1) -> void:
	var m := achar(id)
	if m.is_empty() or m.get("estado") != "ativa":
		return
	var objs: Array = m["objetivos"]
	if indice < 0 or indice >= objs.size():
		return
	var o: Dictionary = objs[indice]
	if int(o.get("total", 0)) > 0:
		o["atual"] = mini(int(o.get("atual", 0)) + qtd, int(o["total"]))
		o["feito"] = int(o["atual"]) >= int(o["total"])
	else:
		o["feito"] = true
	if objs.all(func(x: Dictionary) -> bool: return bool(x.get("feito", false))):
		concluir(id)
	mudou.emit()


func concluir(id: String, falhou := false) -> void:
	var m := achar(id)
	if m.is_empty():
		return
	m["estado"] = "falhou" if falhou else "feita"
	m["dia_fim"] = Relogio.dia()
	Barramento.emitir("missao_fim", {"id": id, "titulo": m.get("titulo", ""), "falhou": falhou})
	Cronica.registrar("missao", "%s: %s." % ["Falhou" if falhou else "Cumpriu", m.get("titulo", "")],
		[str(jogador.ficha.get("id", ""))] if jogador else [], "", "local")
	if rastreada_id == id:
		rastreada_id = ""
		for o: Dictionary in lista:
			if o.get("estado") == "ativa":
				rastreada_id = str(o["id"])
				break
	mudou.emit()


func ativas() -> Array:
	return lista.filter(func(m: Dictionary) -> bool: return m.get("estado") == "ativa")


## O que o HUD mostra no canto: a missão seguida ou, sem missões, a ambição.
func rastreada() -> Dictionary:
	var m := achar(rastreada_id)
	if not m.is_empty() and m.get("estado") == "ativa":
		return m
	if jogador and is_instance_valid(jogador):
		var amb := str(jogador.ficha.get("ambicao", ""))
		if amb != "":
			return {"id": "", "titulo": "Ambição", "descricao": amb, "objetivos": []}
	return {}


## Pontos para a bússola: missões ativas com lugar.
func marcas_bussola() -> Array:
	var r: Array = []
	for m: Dictionary in ativas():
		if m.has("posicao"):
			var p: Array = m["posicao"]
			r.append({"id": m["id"], "posicao": Vector3(float(p[0]), float(p[1]), float(p[2])), "seguida": m["id"] == rastreada_id})
	return r
