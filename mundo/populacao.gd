class_name Populacao
extends Node
## Os moradores do mundo (Registro "habitantes", feitos no editor), em três
## níveis (IA_MUNDO_VIVO 16):
## - perto (até 110 m): a pessoa existe de verdade — corpo, animação, luta,
##   magia e a Mente;
## - região (até 600 m): só registro; necessidades, refeições, sono e a
##   posição esperada pela hora seguem a cada meio segundo;
## - longe: registro leve, atualizado uma vez por hora do mundo; conflitos
##   entre grupos são resolvidos por cálculo (Sociedade) e o reino segue em
##   números.
## Quem chega perto ganha corpo a partir do registro (sem duplicar, com o
## mesmo equipamento, vida e memória); quem morreu continua morto.

const RAIO_ENTRAR := 110.0
const RAIO_SAIR := 150.0
const MAX_VIVOS := 64
const RAIO_REGIAO := 600.0
## O que muda numa pessoa e vai para o save (o resto vem da definição no editor).
const CHAVES_SALVAS := ["atributos", "posicao", "giro", "estado", "fome", "necessidades", "memoria", "relacoes", "personalidade", "magias", "barra",
	"nivel", "xp", "treino", "renome", "titulos", "companheiro_de", "profissao", "profissao_antes", "equip", "equip_estado", "aparencia_equip", "esconder", "inventario", "ouro", "fora_da_lei",
	"grupo", "hostis", "acampamento", "casa", "faccao", "reputacao", "nascimento", "marcas", "estados", "sincronia",
	"estoque_dia", "contratado_ate", "loja", "mestre", "cacador", "preso", "aposentado", "largou_dia", "reino", "reino_antes", "feitos",
	"atributos_base", "cargo", "trabalho", "dimensao", "espirito_de", "aliado_de", "mutacoes"]

var mundo: Mundo
var alvo: Node3D
var vivos := {}             # id -> Pessoa
var registros := {}         # id -> ficha atual (com o que mudou)
var _t := 0.0
var _min_antes := -1.0
var _min_longe := -1.0
var contagem := {"perto": 0, "regiao": 0, "longe": 0}


func _init() -> void:
	name = "Populacao"


func _ready() -> void:
	var salvo: Dictionary = Projeto.estado.get(Mundo.chave("habitantes"), {})
	for d: Dictionary in Registro.todos("habitantes"):
		if not Mundo.desta_dimensao(d):
			continue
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
	for id2: String in salvo:
		if not registros.has(id2) and bool((salvo[id2] as Dictionary).get("avulso", false)):
			registros[id2] = (salvo[id2] as Dictionary).duplicate(true)
	Projeto.coletor(Mundo.chave("habitantes"), estado)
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
	if not Mundo.desta_dimensao(d):
		if vivos.has(id):
			(vivos[id] as Node).queue_free()
			vivos.erase(id)
		registros.erase(id)
		return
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
		# quem não veio do editor (nasceu de evento, invasão, poder) vai inteiro
		if not Registro.existe("habitantes", id):
			r[id] = f.duplicate(true)
			r[id]["avulso"] = true
			continue
		r[id] = {}
		for k: String in CHAVES_SALVAS:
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
		_min_longe = Relogio.minutos
		return
	var dm := clampf(Relogio.minutos - _min_antes, 0.0, 1440.0)
	_min_antes = Relogio.minutos
	if dm <= 0.0:
		return
	var dm_longe := clampf(Relogio.minutos - _min_longe, 0.0, 1440.0)
	var hora_longe := dm_longe >= 60.0
	if hora_longe:
		_min_longe = Relogio.minutos
	var centro := alvo.global_position if alvo and is_instance_valid(alvo) else Vector3.ZERO
	var h := Relogio.hora()
	var dormindo := h >= 22.0 or h < 6.0
	contagem = {"perto": vivos.size(), "regiao": 0, "longe": 0}
	for id: String in registros:
		if vivos.has(id):
			continue
		var f: Dictionary = registros[id]
		var pp: Array = f.get("posicao", [0, 0, 0])
		var longe := Vector2(float(pp[0]) - centro.x, float(pp[2]) - centro.z).length() > RAIO_REGIAO
		contagem["longe" if longe else "regiao"] = int(contagem["longe" if longe else "regiao"]) + 1
		if str(f.get("estado", "")) == "morto":
			continue
		var dm_f := dm
		if longe:
			if not hora_longe:
				continue
			dm_f = dm_longe
		_simular_registro(f, dm_f, h, dormindo)


## Um registro passa `dm` minutos: sono, companhia, lazer, fome e onde está.
func _simular_registro(f: Dictionary, dm: float, h: float, dormindo: bool) -> void:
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
