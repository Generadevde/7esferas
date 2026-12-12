class_name Populacao
extends Node
## Os moradores do mundo (Registro "habitantes", feitos no editor). Perto do
## jogador (até 110 m) a pessoa existe de verdade: corpo, animação, luta,
## magia e a Mente. Mais longe vira só registro: as necessidades seguem e a
## posição é a esperada pela hora (casa de noite, trabalho de dia). O que
## muda (vida, fome, memória, relações, morte) vai para o save.

const RAIO_ENTRAR := 110.0
const RAIO_SAIR := 150.0
const MAX_VIVOS := 64

var mundo: Mundo
var alvo: Node3D
var vivos := {}             # id -> Pessoa
var registros := {}         # id -> ficha atual (com o que mudou)
var _t := 0.0
var _min_antes := -1.0


func _init() -> void:
	name = "Populacao"


func _ready() -> void:
	var salvo: Dictionary = Projeto.estado.get("habitantes", {})
	for d: Dictionary in Registro.todos("habitantes"):
		var id := str(d["id"])
		var f: Dictionary = (d.get("ficha", {}) as Dictionary).duplicate(true)
		f["id"] = id
		f["casa"] = d.get("casa", {})
		f["trabalho"] = d.get("trabalho", {})
		if not f.has("posicao") and d.has("pos"):
			f["posicao"] = d["pos"]
		if salvo.has(id):
			for k: String in salvo[id]:
				f[k] = salvo[id][k]
		registros[id] = f
	Projeto.coletor("habitantes", estado)
	Registro.mudou.connect(_ao_mudar)


func _ao_mudar(tipo: String, id: String) -> void:
	if tipo != "habitantes":
		return
	if not Registro.existe("habitantes", id):
		if vivos.has(id):
			(vivos[id] as Node).queue_free()
			vivos.erase(id)
		registros.erase(id)
		return
	var d := Registro.obter("habitantes", id)
	var f: Dictionary = (d.get("ficha", {}) as Dictionary).duplicate(true)
	f["id"] = id
	f["casa"] = d.get("casa", {})
	f["trabalho"] = d.get("trabalho", {})
	f["posicao"] = d.get("pos", [0, 0, 0])
	registros[id] = f


func estado() -> Dictionary:
	var r := {}
	for id: String in registros:
		if vivos.has(id) and is_instance_valid(vivos[id]):
			registros[id] = (vivos[id] as Pessoa).estado_salvo()
			registros[id]["casa"] = (vivos[id] as Pessoa).ficha.get("casa", {})
			registros[id]["trabalho"] = (vivos[id] as Pessoa).ficha.get("trabalho", {})
		var f: Dictionary = registros[id]
		r[id] = {}
		for k: String in ["atributos", "posicao", "giro", "estado", "fome", "necessidades", "memoria", "relacoes", "personalidade", "magias", "barra", "nivel", "xp", "treino", "renome", "titulos", "companheiro_de", "profissao"]:
			if f.has(k):
				r[id][k] = f[k]
	return r


func _process(delta: float) -> void:
	_t -= delta
	if _t > 0.0:
		return
	_t = 0.5
	if alvo == null or not is_instance_valid(alvo):
		return
	var centro := alvo.global_position
	_regional()
	# quem sai de perto vira registro
	for id: String in vivos.keys():
		var p := vivos[id] as Pessoa
		if not is_instance_valid(p):
			vivos.erase(id)
			continue
		if p.global_position.distance_to(centro) > RAIO_SAIR and str(p.ficha.get("companheiro_de", "")) == "":
			_guardar(id, p)
	# quem chega perto ganha corpo (os mais perto primeiro)
	var fila: Array = []
	for id2: String in registros:
		if vivos.has(id2):
			continue
		var f: Dictionary = registros[id2]
		if str(f.get("estado", "")) == "morto":
			continue
		var pos := posicao_esperada(f)
		var d := pos.distance_to(centro)
		if d < RAIO_ENTRAR:
			fila.append([d, id2, pos])
	fila.sort_custom(func(a: Array, b: Array) -> bool: return float(a[0]) < float(b[0]))
	for it: Array in fila:
		if vivos.size() >= MAX_VIVOS:
			break
		criar(str(it[1]), it[2])


## Onde a pessoa deve estar agora, pela hora: na cama de noite, no trabalho no turno.
func posicao_esperada(f: Dictionary) -> Vector3:
	var h := Relogio.hora()
	var alvo_pt := {}
	var prof := Registro.obter("profissoes", str(f.get("profissao", ""))) if Registro.existe("profissoes", str(f.get("profissao", ""))) else {}
	var hor: Array = prof.get("horario", [0, 0])
	var casa: Dictionary = f.get("casa", {})
	var trab: Dictionary = f.get("trabalho", {})
	if (h >= 22.0 or h < 6.0) and not casa.is_empty():
		alvo_pt = casa
	elif float(hor[0]) != float(hor[1]) and h >= float(hor[0]) and h < float(hor[1]) and not trab.is_empty():
		alvo_pt = trab
	elif not casa.is_empty():
		alvo_pt = casa
	if not alvo_pt.is_empty():
		var c := mundo.construcao(str(alvo_pt.get("c", "")))
		if c:
			var pu := c.ponto_uso(int(alvo_pt.get("i", -1)))
			if pu.has("pos"):
				return pu["pos"]
			return c.global_position
	var p: Array = f.get("posicao", [0, 0, 0])
	return Vector3(float(p[0]), float(p[1]), float(p[2]))


func criar(id: String, pos: Vector3) -> Pessoa:
	var f: Dictionary = registros[id]
	var p := Pessoa.new(f)
	p.mundo = mundo
	mundo.entidades.add_child(p)
	pos.y = mundo.altura(pos.x, pos.z) + 0.15
	p.global_position = pos
	if f.has("giro"):
		p.rotation.y = float(f["giro"])
	var ia := ControleIA.new(p)
	p.add_child(ia)
	var m := Mente.new(p)
	p.add_child(m)
	ia.mente = m
	mundo.terreno.ancoras.append(p)
	vivos[id] = p
	p.morreu.connect(func(_q: Pessoa) -> void: registros[id] = p.estado_salvo())
	return p


func _guardar(id: String, p: Pessoa) -> void:
	var casa: Variant = p.ficha.get("casa", {})
	var trab: Variant = p.ficha.get("trabalho", {})
	registros[id] = p.estado_salvo()
	registros[id]["casa"] = casa
	registros[id]["trabalho"] = trab
	var m := p.get_node_or_null("Mente") as Mente
	if m:
		m._liberar()
	mundo.terreno.ancoras.erase(p)
	vivos.erase(id)
	p.queue_free()


## Simulação simplificada de quem está longe: as necessidades seguem a hora
## (de noite dorme, nas refeições come), sem corpo.
func _regional() -> void:
	if _min_antes < 0.0:
		_min_antes = Relogio.minutos
		return
	var dm := clampf(Relogio.minutos - _min_antes, 0.0, 1440.0)
	_min_antes = Relogio.minutos
	if dm <= 0.0:
		return
	var h := Relogio.hora()
	var dormindo := h >= 22.0 or h < 6.0
	for id: String in registros:
		if vivos.has(id):
			continue
		var f: Dictionary = registros[id]
		var nec: Dictionary = f.get("necessidades", {})
		nec["sono"] = clampf(float(nec.get("sono", 80.0)) + dm * (100.0 / 420.0 if dormindo else -100.0 / 1200.0), 0.0, 100.0)
		nec["social"] = clampf(float(nec.get("social", 80.0)) + dm * (-100.0 / 840.0 if dormindo else 100.0 / 600.0), 0.0, 100.0)
		nec["lazer"] = clampf(float(nec.get("lazer", 80.0)) + dm * 0.02, 0.0, 100.0)
		f["necessidades"] = nec
		var fome := float(f.get("fome", 100.0)) - dm * 100.0 / (5.0 * 1440.0)
		if absf(h - 7.0) < 0.5 or absf(h - 12.5) < 0.5 or absf(h - 19.0) < 0.5:
			fome = maxf(fome, 85.0)
		f["fome"] = clampf(fome, 0.0, 100.0)
		var pe := posicao_esperada(f)
		f["posicao"] = [pe.x, pe.y, pe.z]


func pessoa(id: String) -> Pessoa:
	return vivos.get(id) as Pessoa
