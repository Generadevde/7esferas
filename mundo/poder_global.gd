class_name PoderGlobal
extends Node
## Poderes de grande escala (ESPEC 24 e 25). Uma magia com "cataclismo" vira
## uma operação com id, alvo resolvido pela escala (vila, cidade, região,
## reino, continente, planeta, dimensional), frente de propagação que sai do
## centro, duração e reversão quando der. Cada operação é uma lista de ações
## genéricas em lote — nada é código de uma magia só:
##   luz, clima, bioma, fissuras, estruturas, populacao, crescimento,
##   invocar, magia_alvos, mutacao, protecao, atracao, relogio, retorno,
##   dimensao.
## Perto do jogador vale o detalhe (física, corpos, efeitos); longe, a conta
## é feita nos registros (vida, estado, morte) e fica salva. A fila trabalha
## com orçamento por quadro, um pedaço (chunk) por vez, sem repetir pedaço
## (idempotente) e continua depois de salvar e carregar.

const ORCAMENTO := 6                    # pedaços por quadro
const PEDACO := 64.0                    # metros de cada pedaço da frente
const RAIOS := {"vila": 60.0, "cidade": 120.0, "regiao": 300.0, "reino": 900.0, "continente": 2000.0, "planeta": 99999.0, "dimensional": 99999.0}

## As operações em lote que um poder global pode usar (editor de magias).
const OPERACOES := {
	"luz": ["Tingir a luz e o céu", {"cor": "1a1030", "forca": 0.8}],
	"clima": ["Forçar um clima", {"clima": "tempestade"}],
	"bioma": ["Converter o bioma", {"bioma": "vulcao", "chao": "grama"}],
	"fissuras": ["Abrir fissuras no chão", {"chance": 0.5, "largura": 2.5, "fundo": 2.0}],
	"estruturas": ["Dano em construções", {"dano": 80.0, "dano_tipo": "impacto"}],
	"crescimento": ["Fazer a natureza crescer de volta", {}],
	"populacao": ["Afetar pessoas (perto e longe)", {"dano": 0.0, "cura": 0.0, "estado": "", "segundos": 30.0, "alvos": "inimigos", "dano_tipo": "magia"}],
	"atracao": ["Puxar para o centro", {"forca": 6.0, "alvos": "menos_dono"}],
	"mutacao": ["Mutar espécies", {"alvos": "bichos", "atributos": {"vida_max": 1.2}, "cor": "6ab06a"}],
	"invocar": ["Invocar bichos ou espíritos", {"especie": "", "por_pedaco": 1, "ancestrais": false, "orcamento": 8, "horas": 2.0}],
	"magia_alvos": ["Lançar uma magia nos alvos", {"magia": "", "por_pedaco": 2}],
	"relogio": ["Mudar o tempo", {"fator": 0.0, "excluir_dono": true}],
	"protecao": ["Proteger construções", {"contra": ["impacto", "fogo", "corte"]}],
	"retorno": ["Voltar ao último retrato do mundo", {"reviver": true}],
	"dimensao": ["Levar para outra dimensão", {"dimensao": "nova_dimensao", "nome_dimensao": "Nova dimensão", "cor_ceu": "3a2a5a"}],
	"tita": ["Marca do titã em quem lança", {"horas": 6.0}],
}
const ALVOS := ["todos", "inimigos", "menos_dono", "bichos", "pessoas"]

var mundo: Mundo
var ativos := {}            # id -> operação
var checkpoints: Array = [] # [{dia, construcoes, pessoas}]
var _seq := 0


func _init() -> void:
	name = "PoderGlobal"


func _ready() -> void:
	var e: Dictionary = Projeto.estado.get("poder_global", {})
	ativos = (e.get("ativos", {}) as Dictionary).duplicate(true)
	checkpoints = (e.get("checkpoints", []) as Array).duplicate(true)
	_seq = int(e.get("seq", 0))
	Projeto.coletor("poder_global", estado)
	Relogio.dia_mudou.connect(_novo_dia)


func estado() -> Dictionary:
	return {"ativos": ativos.duplicate(true), "checkpoints": checkpoints.duplicate(true), "seq": _seq}


# ---------------------------------------------------------------- alcance

## Que regiões e que raio a escala pega a partir do centro (para a prévia).
func alcance(escala: String, centro: Vector3, excluir: Array = []) -> Dictionary:
	var raio := float(RAIOS.get(escala, 60.0))
	var regs: Array = []
	var reg_aqui := mundo.regiao_em(centro) if mundo else {}
	match escala:
		"vila", "cidade", "regiao":
			if not reg_aqui.is_empty():
				regs.append(str(reg_aqui["id"]))
		"reino":
			var reino := Sociedade.atual.reino_em(centro) if Sociedade.atual else str(reg_aqui.get("reino", ""))
			for r: Dictionary in Registro.todos("regioes"):
				var dono: String = str(Sociedade.atual.regioes_reino.get(str(r["id"]), str(r.get("reino", ""))) if Sociedade.atual else str(r.get("reino", "")))
				if reino != "" and dono == reino:
					regs.append(str(r["id"]))
		_:
			for r2: Dictionary in Registro.todos("regioes"):
				if Economia._centro(r2).distance_to(centro) <= raio:
					regs.append(str(r2["id"]))
	regs = regs.filter(func(id: String) -> bool: return not excluir.has(id) and not bool(Registro.obter("regioes", id).get("intocavel", false)))
	return {"raio": raio, "regioes": regs}


## Prévia antes de confirmar: regiões, pedaços, gente e construções no alcance.
func prever(def: Dictionary, centro: Vector3) -> Dictionary:
	var c: Dictionary = def.get("cataclismo", {})
	var a := alcance(str(def.get("escala", "regiao")), centro, c.get("excluir", []))
	var raio: float = minf(float(a["raio"]), float(mundo.dados.tamanho) * 1.5) if mundo else float(a["raio"])
	var pedacos := int(PI * pow(raio / PEDACO, 2.0)) + 1
	var pessoas := 0
	if mundo and mundo.populacao:
		for f: Dictionary in mundo.populacao.registros.values():
			var p: Array = f.get("posicao", [0, 0, 0])
			if Vector2(float(p[0]) - centro.x, float(p[2]) - centro.z).length() <= raio:
				pessoas += 1
	var cons := 0
	if mundo:
		for n: Node in mundo.construcoes.get_children():
			if (n as Node3D).global_position.distance_to(centro) <= raio:
				cons += 1
	return {"regioes": a["regioes"], "raio": raio, "pedacos": pedacos, "pessoas": pessoas, "construcoes": cons,
		"segundos": snappedf(pedacos / float(ORCAMENTO) / 60.0, 0.1), "permanente": not bool(c.get("reversivel", false))}


# ---------------------------------------------------------------- execução

func executar(def: Dictionary, centro: Vector3, dono_id: String) -> String:
	var c: Dictionary = def.get("cataclismo", {})
	if c.is_empty() or mundo == null:
		return ""
	_seq += 1
	var id := "pg_%s_%d" % [str(def.get("id", "")), _seq]
	var a := alcance(str(def.get("escala", "regiao")), centro, c.get("excluir", []))
	var raio := minf(float(a["raio"]), float(mundo.dados.tamanho) * 1.5)
	ativos[id] = {"magia": str(def.get("id", "")), "nome": str(def.get("nome", "")), "centro": [centro.x, centro.y, centro.z], "raio": raio, "regioes": a["regioes"],
		"ops": (c.get("operacoes", []) as Array).duplicate(true), "velocidade": float(c.get("velocidade", 200.0)), "inicio": Relogio.minutos,
		"fim": Relogio.minutos + float(c.get("duracao_h", 0.0)) * 60.0, "feitos": {}, "dono": dono_id, "reversivel": bool(c.get("reversivel", false)),
		"t": 0.0, "fase": "frente", "dur_seg": float(c.get("dur_seg", 0.0))}
	_globais(ativos[id], true)
	Cronica.registrar("cataclismo", "%s foi lançado." % def.get("nome", "Um poder"), [dono_id], mundo.nome_lugar(centro), "mundo", {"posicao": centro})
	Barramento.emitir("cataclismo", {"id": id, "magia": def.get("id", ""), "origem": dono_id, "posicao": centro, "raio": raio})
	if dono_id != "":
		var dono := MarcasPessoa.achar_pessoa(dono_id)
		if dono:
			Renome.feito(dono.ficha, "cataclismo")
	return id


func _process(delta: float) -> void:
	if ativos.is_empty():
		return
	for id: String in ativos.keys():
		var op: Dictionary = ativos[id]
		op["t"] = float(op["t"]) + delta
		if float(op.get("dur_seg", 0.0)) > 0.0 and float(op["t"]) >= float(op["dur_seg"]):
			terminar(id)
			continue
		if str(op["fase"]) == "frente":
			_frente(id, op)
		elif float(op["fim"]) > float(op["inicio"]) and Relogio.minutos >= float(op["fim"]):
			terminar(id)
		elif float(op["fim"]) <= float(op["inicio"]) and float(op.get("dur_seg", 0.0)) <= 0.0:
			ativos.erase(id)


## A frente anda do centro para fora; cada pedaço alcançado recebe as ações uma vez.
func _frente(id: String, op: Dictionary) -> void:
	var c := Eventos._vec(op["centro"])
	var raio := float(op["raio"])
	var ate := minf(raio, float(op["t"]) * float(op["velocidade"]))
	var feitos: Dictionary = op["feitos"]
	var n := 0
	var r_ped := int(ceil(ate / PEDACO))
	for dz in range(-r_ped, r_ped + 1):
		for dx in range(-r_ped, r_ped + 1):
			if n >= ORCAMENTO:
				return
			var k := "%d,%d" % [dx, dz]
			if feitos.has(k):
				continue
			var pc := c + Vector3(dx * PEDACO, 0, dz * PEDACO)
			if Vector2(dx, dz).length() * PEDACO > ate + PEDACO * 0.5:
				continue
			feitos[k] = true
			if not mundo.dados.dentro(pc.x, pc.z) and Vector2(dx, dz).length() > 0.5:
				continue
			_pedaco(op, pc, Vector2(dx, dz).length() * PEDACO / maxf(raio, 1.0))
			n += 1
	if ate >= raio:
		op["fase"] = "durando"
		_longe(op)
		if float(op["fim"]) <= float(op["inicio"]) and float(op.get("dur_seg", 0.0)) <= 0.0:
			ativos.erase(id)


## As ações num pedaço (perto: detalhe; a força cai com a distância).
func _pedaco(op: Dictionary, p: Vector3, d_rel: float) -> void:
	var forca := clampf(1.0 - d_rel * 0.7, 0.3, 1.0)
	p.y = mundo.altura(p.x, p.z)
	for a: Dictionary in op["ops"]:
		match str(a.get("tipo", "")):
			"bioma":
				if Registro.existe("biomas", str(a.get("bioma", ""))):
					var mex := PincelTerreno.pintar_bioma(mundo.dados, str(a["bioma"]), p, PEDACO * 0.75, {})
					# o chão também muda de material (o solo que mais pesa no bioma novo)
					var solo: Dictionary = Registro.obter("biomas", str(a["bioma"])).get("solo", {})
					var mat := ""
					var peso := 0.0
					for sk: String in solo:
						if float(solo[sk]) > peso and PincelTerreno.PINTAR.has(sk):
							mat = sk
							peso = float(solo[sk])
					if mat == "" and not solo.is_empty():
						mat = "grama"
						peso = 1.0
					if a.has("chao"):    # "grama" = a cor do próprio bioma
						mat = str(a["chao"])
						peso = 1.0
					if mat != "":
						for m2: Vector2i in PincelTerreno.aplicar(mundo.dados, mat, p, PEDACO * 0.75, 1.0, 0.35, 3.0 * peso, 0.0, 1.0, {}):
							if not m2 in mex:
								mex.append(m2)
					mundo.terreno.refazer(mex)
					mundo.natureza.refazer(mex)
			"fissuras":
				var rng := RandomNumberGenerator.new()
				rng.seed = hash([op["magia"], int(p.x), int(p.z)])
				if rng.randf() < float(a.get("chance", 0.5)):
					var dir := Vector3(cos(rng.randf() * TAU), 0, sin(rng.randf() * TAU))
					for i in 4:
						var q := p + dir * (i * 6.0 - 9.0)
						_cratera(q, float(a.get("largura", 2.5)), float(a.get("fundo", 2.0)) * forca)
			"estruturas":
				Destruicao.dano_area(mundo, p + Vector3(0, 1, 0), PEDACO * 0.75, float(a.get("dano", 100.0)) * forca, str(a.get("dano_tipo", "impacto")))
			"crescimento":
				var ch := mundo.dados.pedaco_de(p.x, p.z)
				var chave := "%d_%d" % [ch.x, ch.y]
				if mundo.natureza.removidas.has(chave):
					mundo.natureza.removidas.erase(chave)
					mundo.natureza.refazer([ch])
			"invocar":
				_invocar(op, a, p)
			"magia_alvos":
				_magia_alvos(op, a, p)
		if str(a.get("tipo", "")) in ["populacao", "atracao", "mutacao"]:
			_perto(op, a, p, forca)
	if d_rel < 0.05:
		VFX.anel(p + Vector3(0, 0.5, 0), Vector3.UP, Color.html(str(op.get("cor", "e8d7a0"))), 12.0, 1.2)


func _cratera(q: Vector3, raio: float, fundo: float) -> void:
	if fundo <= 0.0:
		return
	var mex := PincelTerreno.aplicar(mundo.dados, "abaixar", q, raio, fundo * 3.0, 0.5, 0.5, 0.0, 1.0, {})
	mundo.terreno.refazer(mex)


## Gente e bichos materializados no pedaço.
func _perto(op: Dictionary, a: Dictionary, p: Vector3, forca: float) -> void:
	for n: Node in mundo.get_tree().get_nodes_in_group("pessoas"):
		var pe := n as Pessoa
		if not pe.viva() or Vector2(pe.global_position.x - p.x, pe.global_position.z - p.z).length() > PEDACO * 0.72:
			continue
		if not _filtro(op, a, pe.ficha):
			continue
		match str(a["tipo"]):
			"populacao":
				if float(a.get("cura", 0.0)) > 0.0:
					pe.atributos.vida = minf(pe.atributos.valor("vida_max"), pe.atributos.vida + pe.atributos.valor("vida_max") * float(a["cura"]))
				if float(a.get("dano", 0.0)) > 0.0:
					pe.receber_dano(float(a["dano"]) * forca, MarcasPessoa.achar_pessoa(str(op["dono"])), str(a.get("dano_tipo", "magia")))
				if str(a.get("estado", "")) != "" and pe.estados:
					pe.estados.por(str(a["estado"]), MarcasPessoa.achar_pessoa(str(op["dono"])), float(a.get("segundos", 10.0)))
			"atracao":
				var dir := Eventos._vec(op["centro"]) - pe.global_position
				dir.y = 0
				if dir.length() > 1.0:
					pe.impulso(dir.normalized() * float(a.get("forca", 6.0)) * forca)
			"mutacao":
				if pe.eh_bicho():
					_mutar(pe.ficha, a, str(op["magia"]))
					pe.atributos.restaurar({"base": pe.ficha.get("atributos_base", {})})


func _filtro(op: Dictionary, a: Dictionary, f: Dictionary) -> bool:
	var id := str(f.get("id", ""))
	match str(a.get("alvos", "todos")):
		"inimigos":
			if id == str(op["dono"]):
				return false
			var dono := MarcasPessoa.achar_pessoa(str(op["dono"]))
			var p := MarcasPessoa.achar_pessoa(id)
			return dono != null and p != null and Relacoes.hostil(dono, p)
		"aliados":
			if id == str(op["dono"]):
				return true
			var dono2 := MarcasPessoa.achar_pessoa(str(op["dono"]))
			var p2 := MarcasPessoa.achar_pessoa(id)
			return dono2 != null and p2 != null and not Relacoes.hostil(dono2, p2)
		"menos_dono":
			return id != str(op["dono"])
		"bichos":
			return bool(f.get("bicho", false))
	return true


func _mutar(f: Dictionary, a: Dictionary, origem: String) -> void:
	var hist: Array = f.get("mutacoes", [])
	if hist.has(origem):
		return
	hist.append(origem)
	f["mutacoes"] = hist
	var b: Dictionary = f.get("atributos_base", {})
	for k: String in (a.get("atributos", {}) as Dictionary):
		b[k] = float(b.get(k, 10.0)) * float(a["atributos"][k])
	f["atributos_base"] = b
	if str(a.get("cor", "")) != "":
		var ap: Dictionary = f.get("aparencia", {})
		var cores: Dictionary = ap.get("cores", {})
		cores["detalhe"] = str(a["cor"])
		ap["cores"] = cores
		f["aparencia"] = ap


## Longe do jogador: a conta nos registros (sem corpos).
func _longe(op: Dictionary) -> void:
	var c := Eventos._vec(op["centro"])
	var raio := float(op["raio"])
	for a: Dictionary in op["ops"]:
		var t := str(a.get("tipo", ""))
		if not t in ["populacao", "mutacao"]:
			continue
		var regs: Dictionary = {}
		if t == "populacao" and mundo.populacao:
			regs = mundo.populacao.registros
		elif t == "mutacao" and mundo.fauna:
			regs = mundo.fauna.registros
		var vivos: Dictionary = mundo.populacao.vivos if t == "populacao" and mundo.populacao else (mundo.fauna.vivos if mundo.fauna else {})
		for id: String in regs:
			if vivos.has(id):
				continue
			var f: Dictionary = regs[id]
			if str(f.get("estado", "")) == "morto" or not _filtro(op, a, f):
				continue
			var p: Array = f.get("posicao", [0, 0, 0])
			var d := Vector2(float(p[0]) - c.x, float(p[2]) - c.z).length()
			if d > raio:
				continue
			if t == "mutacao":
				_mutar(f, a, str(op["magia"]))
				continue
			var at: Dictionary = f.get("atributos", {})
			var vmax := float((at.get("base", f.get("atributos_base", {})) as Dictionary).get("vida_max", 100.0))
			var vida := float(at.get("vida", vmax))
			vida = minf(vmax, vida + vmax * float(a.get("cura", 0.0))) - float(a.get("dano", 0.0)) * clampf(1.0 - d / raio * 0.7, 0.3, 1.0)
			at["vida"] = vida
			f["atributos"] = at
			if vida <= 0.0:
				f["estado"] = "morto"
				Barramento.emitir("morte", {"alvo": id, "origem": str(op["dono"]), "nome": str(f.get("nome", "")), "longe": true})


## Efeitos do mundo todo (luz, tempo, relógio, proteção, retorno, dimensão).
func _globais(op: Dictionary, comecando: bool) -> void:
	for a: Dictionary in op["ops"]:
		match str(a.get("tipo", "")):
			"luz":
				if mundo.ceu:
					mundo.ceu.tinta = Color.html(str(a.get("cor", "202030")))
					var tw := mundo.ceu.create_tween()
					tw.tween_property(mundo.ceu, "forca_tinta", float(a.get("forca", 0.85)) if comecando else 0.0, 2.0)
			"clima":
				if mundo.clima:
					mundo.clima.previa = str(a.get("clima", "tempestade")) if comecando else ""
					if comecando:
						mundo.clima.forcar(str(a.get("clima", "tempestade")))
			"relogio":
				var fator := float(a.get("fator", 0.0)) if comecando else 1.0
				for n: Node in mundo.get_tree().get_nodes_in_group("pessoas"):
					var p := n as Pessoa
					if str(p.ficha.get("id", "")) == str(op["dono"]) and bool(a.get("excluir_dono", true)):
						continue
					if Relacoes.lider(p) and str(Relacoes.lider(p).ficha.get("id", "")) == str(op["dono"]):
						continue
					if comecando:
						Relogio.locais[p.get_instance_id()] = fator
					else:
						Relogio.locais.erase(p.get_instance_id())
				Relogio.pausado = comecando and float(a.get("fator", 0.0)) <= 0.01
			"protecao":
				for rid: String in op["regioes"]:
					for n2: Node in mundo.construcoes.get_children():
						var cons := n2 as Construcao
						if Eventos.lugar_ok({"tipo": "regiao", "regiao": rid}, cons.global_position):
							var prot := {}
							if comecando:
								for t: String in a.get("contra", ["impacto", "fogo", "corte"]):
									prot[t] = true
							cons.estado["protegida"] = prot
			"retorno":
				if comecando:
					restaurar(op["regioes"], Eventos._vec(op["centro"]), float(op["raio"]), bool(a.get("reviver", true)))
			"dimensao":
				if comecando:
					mover_para_dimensao(op["regioes"], str(a.get("dimensao", "vazio")), a)
			"tita":
				var dono := MarcasPessoa.achar_pessoa(str(op["dono"]))
				if dono:
					if comecando:
						dono.ficha["tita"] = true
					else:
						dono.ficha.erase("tita")
			"invocar":
				if not comecando and bool(a.get("ancestrais", false)) and mundo.populacao:
					for id: String in mundo.populacao.registros.keys():
						if str(mundo.populacao.registros[id].get("espirito_de", "")) == str(op["magia"]):
							if mundo.populacao.vivos.has(id):
								(mundo.populacao.vivos[id] as Node).queue_free()
								mundo.populacao.vivos.erase(id)
							mundo.populacao.registros.erase(id)


func terminar(id: String) -> void:
	if not ativos.has(id):
		return
	var op: Dictionary = ativos[id]
	ativos.erase(id)
	if bool(op.get("reversivel", false)):
		_globais(op, false)
	Barramento.emitir("cataclismo_fim", {"id": id, "magia": op["magia"]})


func _invocar(op: Dictionary, a: Dictionary, p: Vector3) -> void:
	if bool(a.get("ancestrais", false)):
		_ancestrais(op, a, p)
		return
	var n := int(a.get("por_pedaco", 1))
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([op["magia"], int(p.x), int(p.z), "inv"])
	if rng.randf() > float(a.get("chance", 0.3)):
		return
	for i in n:
		var uid := "pg_%s_%d_%d_%d" % [op["magia"], int(p.x), int(p.z), i]
		if str(a.get("especie", "")) != "" and mundo.fauna and not mundo.fauna.registros.has(uid):
			var f := Bicho.nova_ficha(str(a["especie"]), rng, {"grupo": str(op["magia"])})
			f["id"] = uid
			if str(a.get("hostil_a", "")) == "inimigos_do_dono":
				f["aliado_de"] = str(op["dono"])
			var q := p + Vector3(rng.randf_range(-10, 10), 0, rng.randf_range(-10, 10))
			q.y = mundo.altura(q.x, q.z) + 0.1
			mundo.fauna.soltar(f, q)


func _magia_alvos(op: Dictionary, a: Dictionary, p: Vector3) -> void:
	var dono := MarcasPessoa.achar_pessoa(str(op["dono"]))
	var def := Registro.obter("magias", str(a.get("magia", "")))
	if dono == null or def.is_empty():
		return
	var n := 0
	for nd: Node in mundo.get_tree().get_nodes_in_group("pessoas"):
		var pe := nd as Pessoa
		if n >= int(a.get("por_pedaco", 2)) or pe == dono or not pe.viva():
			continue
		if Vector2(pe.global_position.x - p.x, pe.global_position.z - p.z).length() > PEDACO * 0.72 or not Relacoes.hostil(dono, pe):
			continue
		InstanciaMagia.lancar(dono, def, pe.global_position + Vector3(0, 1, 0), pe)
		n += 1


# ---------------------------------------------------------------- retorno (checkpoints)

## Um retrato por dia do que dá para voltar: construções e quem está vivo.
func _novo_dia(_d: int) -> void:
	checkpoint()


func checkpoint() -> void:
	if mundo == null:
		return
	var pessoas := {}
	if mundo.populacao:
		for id: String in mundo.populacao.registros:
			var f: Dictionary = mundo.populacao.registros[id]
			pessoas[id] = {"estado": str(f.get("estado", "")), "posicao": f.get("posicao", [0, 0, 0])}
	checkpoints.append({"dia": Relogio.dia(), "construcoes": mundo.estado_construcoes().duplicate(true), "pessoas": pessoas})
	while checkpoints.size() > 3:
		checkpoints.pop_front()


## Volta construções (e, se quiser, quem morreu) ao último retrato, só no alcance.
## Loot já pego continua pego; o que não foi gravado não volta.
func restaurar(regioes: Array, centro: Vector3, raio: float, reviver: bool) -> int:
	if checkpoints.is_empty():
		return 0
	var cp: Dictionary = checkpoints[0]
	var n := 0
	var no_alcance := func(pos: Vector3) -> bool:
		if regioes.is_empty():
			return pos.distance_to(centro) <= raio
		return regioes.any(func(r: String) -> bool: return Eventos.lugar_ok({"tipo": "regiao", "regiao": r}, pos))
	for nc: Node in mundo.construcoes.get_children().duplicate():
		var cons := nc as Construcao
		var cid := str(cons.def.get("id", ""))
		if cons == null or not no_alcance.call(cons.global_position):
			continue
		# sem estado no retrato = estava inteira
		var antes: Dictionary = ((cp["construcoes"] as Dictionary).get(cid, {}) as Dictionary).duplicate(true)
		antes["saqueadas"] = (cons.estado.get("saqueadas", {}) as Dictionary).duplicate()
		mundo.construcoes.remove_child(cons)
		cons.queue_free()
		mundo._estado_construcoes[cid] = antes
		mundo.refazer_construcao(cid)
		n += 1
	if reviver and mundo.populacao:
		for pid: String in (cp["pessoas"] as Dictionary):
			var info: Dictionary = cp["pessoas"][pid]
			var f: Dictionary = mundo.populacao.registros.get(pid, {})
			if f.is_empty() or str(f.get("estado", "")) != "morto" or str(info.get("estado", "")) == "morto":
				continue
			var pp: Array = info.get("posicao", [0, 0, 0])
			if not no_alcance.call(Vector3(float(pp[0]), float(pp[1]), float(pp[2]))):
				continue
			f["estado"] = "normal"
			f.erase("atributos")
			f["posicao"] = pp
			n += 1
	Cronica.registrar("retorno", "O tempo voltou ao dia %d em %d lugares." % [int(cp["dia"]), n], [], "", "mundo")
	return n


# ---------------------------------------------------------------- dimensões

## Leva as construções e moradores das regiões para outra dimensão (com portal
## de volta nos dois lados). Identidade, inventário e laços ficam iguais.
func mover_para_dimensao(regioes: Array, dim: String, a: Dictionary) -> int:
	if not Registro.existe("dimensoes", dim):
		Registro.registrar("dimensoes", {"id": dim, "nome": str(a.get("nome_dimensao", "Dimensão")), "semente": hash(dim) % 100000, "tamanho": mundo.dados.tamanho,
			"ajustes": {"colinas": 0.2, "montanhas": 0.0, "detalhe": 0.3, "base": 8.0, "costa": 0.95}, "cor_ceu": str(a.get("cor_ceu", "3a2a5a")), "luz": 0.55}, true)
	var n := 0
	for rid: String in regioes:
		var reg := Registro.obter("regioes", rid)
		if reg.is_empty():
			continue
		for d: Dictionary in Registro.todos("construcoes"):
			var p: Array = d.get("pos", [0, 0, 0])
			if str(d.get("dimensao", "")) == "" and Eventos.lugar_ok({"tipo": "regiao", "regiao": rid}, Vector3(float(p[0]), float(p[1]), float(p[2]))):
				var d2 := d.duplicate(true)
				d2["dimensao"] = dim
				d2["assentar"] = true    # na chegada o chão de lá se ajeita embaixo
				Registro.registrar("construcoes", d2, true)
				n += 1
		for h: Dictionary in Registro.todos("habitantes"):
			var hp: Array = h.get("pos", [0, 0, 0])
			if str(h.get("dimensao", "")) == "" and Eventos.lugar_ok({"tipo": "regiao", "regiao": rid}, Vector3(float(hp[0]), float(hp[1]), float(hp[2]))):
				var h2 := h.duplicate(true)
				h2["dimensao"] = dim
				Registro.registrar("habitantes", h2, true)
		var c := Economia._centro(reg)
		var portal_id := "portal_%s_%s" % [dim, rid]
		if not Registro.existe("portais", portal_id):
			Registro.registrar("portais", {"id": portal_id, "nome": "Passagem para %s" % reg.get("nome", rid), "pos": [c.x, 0.0, c.z], "de": "", "para": dim}, true)
			Registro.registrar("portais", {"id": portal_id + "_volta", "nome": "Passagem de volta", "pos": [c.x, 0.0, c.z], "de": dim, "para": ""}, true)
		var r2 := reg.duplicate(true)
		r2["dimensao"] = dim
		Registro.registrar("regioes", r2, true)
	Cronica.registrar("dimensao", "%d construções foram levadas para outra dimensão." % n, [], "", "mundo")
	return n



## Chamado das Eras: quem morreu (registros e vidas passadas) volta como
## espírito aliado de quem chamou, dentro do orçamento, e some quando acaba.
func _ancestrais(op: Dictionary, a: Dictionary, p: Vector3) -> void:
	if mundo.populacao == null:
		return
	var feitos := mundo.populacao.registros.values().filter(func(f: Dictionary) -> bool: return str(f.get("espirito_de", "")) == str(op["magia"])).size()
	if feitos >= int(a.get("orcamento", 8)):
		return
	var mortos: Array = []
	for id: String in mundo.populacao.registros:
		var f: Dictionary = mundo.populacao.registros[id]
		if str(f.get("estado", "")) == "morto" and not f.has("espirito_de"):
			mortos.append(f)
	for v: Dictionary in Cronica.vidas if "vidas" in Cronica else []:
		if v.get("ficha") is Dictionary:
			mortos.append(v["ficha"])
	if mortos.is_empty():
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([op["magia"], int(p.x), int(p.z), "esp"])
	var base: Dictionary = mortos[rng.randi() % mortos.size()]
	var uid := "esp_%s_%s" % [str(base.get("id", "x")), str(op["magia"])]
	if mundo.populacao.registros.has(uid):
		return
	var f2 := base.duplicate(true)
	f2["id"] = uid
	f2["estado"] = "normal"
	f2.erase("atributos")
	f2.erase("jogador")
	f2["nome"] = "Espírito de %s" % base.get("nome", "alguém")
	f2["espirito_de"] = str(op["magia"])
	f2["aliado_de"] = str(op["dono"])
	f2["casa"] = {}
	var q := p + Vector3(rng.randf_range(-6, 6), 0, rng.randf_range(-6, 6))
	q.y = mundo.altura(q.x, q.z)
	f2["posicao"] = [q.x, q.y, q.z]
	mundo.populacao.registros[uid] = f2
	mundo.populacao._t = 0.0



## Frase curta de uma operação (editor e prévia).
static func descrever_op(a: Dictionary) -> String:
	var t := str(a.get("tipo", ""))
	var base: String = OPERACOES.get(t, [t])[0]
	var extra: Array = []
	for k: String in a:
		if k == "tipo":
			continue
		var v: Variant = a[k]
		if v is float and is_zero_approx(float(v)) or str(v) == "" or (v is bool and not v):
			continue
		extra.append("%s %s" % [k.replace("_", " "), ", ".join(v) if v is Array else str(v)])
	return base + ((" (" + " · ".join(extra) + ")") if not extra.is_empty() else "")
