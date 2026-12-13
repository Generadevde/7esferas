class_name Caravanas
extends Node
## Caravanas entre povoados (IA_MUNDO_VIVO 13: "caravanas transportando
## mercadorias"; 8: "ataques a caravanas"). Saem entre povoados do mesmo reino
## ou de reinos com tratado de comércio, andam pelo mapa no tempo do mundo e,
## chegando, rendem para os dois reinos. Perto do jogador viram gente de
## verdade: o mercador com a mercadoria, os guardas e o burro de carga, que
## seguem viagem andando. Longe, um acampamento de bandidos no caminho pode
## saquear (por cálculo). Números no Registro "diplomacia" (caravana_*).

const PADRAO := {
	"chance_dia": 0.5,          # chance por dia de sair uma caravana (no mundo todo)
	"maximo": 4,                # caravanas na estrada ao mesmo tempo
	"velocidade": 1.6,          # m por minuto do jogo (o mesmo que anda na tela)
	"valor": [80, 240],         # quanto a mercadoria vale
	"guardas": [1, 3],
	"raio_aparecer": 130.0,     # perto do jogador ela aparece com gente
	"saque_raio": 150.0,        # acampamento de bandidos tão perto do caminho pode atacar
	"saque_chance_hora": 0.08,
}

var soc: Sociedade
var lista: Array = []          # {id, de, para, reino_de, reino_para, inicio_min, dist, valor, guardas, corpos, estado}
var _seq := 0


func _init(s: Sociedade = null) -> void:
	soc = s
	name = "Caravanas"


func _ready() -> void:
	lista = (Projeto.estado.get("caravanas", []) as Array).duplicate(true)
	Projeto.coletor("caravanas", func() -> Array: return lista)
	Relogio.hora_mudou.connect(_hora)
	Relogio.dia_mudou.connect(_dia)
	Barramento.ouvir("chegou_viagem", _chegou_corpo)
	Barramento.ouvir("morte", _morte)


func _exit_tree() -> void:
	if Relogio.hora_mudou.is_connected(_hora):
		Relogio.hora_mudou.disconnect(_hora)
	if Relogio.dia_mudou.is_connected(_dia):
		Relogio.dia_mudou.disconnect(_dia)
	Barramento.parar("chegou_viagem", _chegou_corpo)
	Barramento.parar("morte", _morte)


static func regras() -> Dictionary:
	var r := PADRAO.duplicate(true)
	if Registro.existe("diplomacia", "padrao"):
		var v := Registro.obter("diplomacia", "padrao")
		for k: String in PADRAO:
			if v.has("caravana_" + k):
				r[k] = v["caravana_" + k]
	return r


## Povoados com reino (e onde ficam).
func povoados() -> Array:
	var r: Array = []
	for reg: Dictionary in Registro.todos("regioes"):
		if str(reg.get("tipo", "")) != "povoado" or soc.regioes_destruidas.has(str(reg["id"])):
			continue
		var dono := str(soc.regioes_reino.get(str(reg["id"]), reg.get("reino", "")))
		if dono == "":
			continue
		var c := Economia._centro(reg)
		if soc.mundo:
			c.y = soc.mundo.altura(c.x, c.z)
		r.append({"id": str(reg["id"]), "nome": str(reg.get("nome", "")), "reino": dono, "centro": c})
	return r


func _dia(_d: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	if rng.randf() < float(regras()["chance_dia"]):
		sair(rng)


## Sai uma caravana entre dois povoados que podem negociar. Devolve ela (ou {}).
func sair(rng: RandomNumberGenerator, de_id := "", para_id := "") -> Dictionary:
	var rg := regras()
	if lista.filter(func(c: Dictionary) -> bool: return str(c["estado"]) == "estrada").size() >= int(rg["maximo"]):
		return {}
	var ps := povoados()
	var pares: Array = []
	for a: Dictionary in ps:
		for b: Dictionary in ps:
			if a["id"] == b["id"] or (a["centro"] as Vector3).distance_to(b["centro"]) < 60.0:
				continue
			if de_id != "" and (a["id"] != de_id or b["id"] != para_id):
				continue
			var ra := str(a["reino"])
			var rb := str(b["reino"])
			if ra == rb or Diplomacia.tem(soc, ra, rb, "comercio"):
				if not soc.em_guerra(ra, rb):
					pares.append([a, b])
	if pares.is_empty():
		return {}
	var par: Array = pares[rng.randi() % pares.size()]
	_seq += 1
	var faixa_v: Array = rg["valor"]
	var faixa_g: Array = rg["guardas"]
	var de := par[0]["centro"] as Vector3
	var para := par[1]["centro"] as Vector3
	var c := {"id": "car%d_%d" % [Relogio.dia(), _seq], "de": [de.x, de.y, de.z], "para": [para.x, para.y, para.z],
		"nome_de": par[0]["nome"], "nome_para": par[1]["nome"], "reino_de": par[0]["reino"], "reino_para": par[1]["reino"],
		"inicio_min": Relogio.minutos, "dist": de.distance_to(para), "valor": rng.randi_range(int(faixa_v[0]), int(faixa_v[1])),
		"guardas": rng.randi_range(int(faixa_g[0]), int(faixa_g[1])), "corpos": [], "estado": "estrada"}
	lista.append(c)
	Cronica.registrar("caravana", "Uma caravana saiu de %s para %s." % [c["nome_de"], c["nome_para"]], [], str(c["nome_de"]), "regiao")
	Barramento.emitir("caravana_saiu", {"id": c["id"], "de": c["nome_de"], "para": c["nome_para"]})
	return c


## Onde a caravana está agora (pelo tempo, ou pelo mercador, se ele tem corpo).
func posicao(c: Dictionary) -> Vector3:
	var corpos: Array = c.get("corpos", [])
	if not corpos.is_empty() and soc.mundo and soc.mundo.populacao:
		var f: Dictionary = soc.mundo.populacao.registros.get(str(corpos[0]), {})
		var p: Variant = soc.mundo.populacao.vivos.get(str(corpos[0]))
		if p is Pessoa and is_instance_valid(p):
			return (p as Pessoa).global_position
		if f.has("posicao"):
			var fp: Array = f["posicao"]
			return Vector3(float(fp[0]), float(fp[1]), float(fp[2]))
	var a: Array = c["de"]
	var b: Array = c["para"]
	var de := Vector3(float(a[0]), float(a[1]), float(a[2]))
	var para := Vector3(float(b[0]), float(b[1]), float(b[2]))
	# um minuto do jogo é um segundo na tela: anda no mesmo ritmo de quem tem corpo
	var andou := (Relogio.minutos - float(c["inicio_min"])) * float(regras()["velocidade"])
	return de.lerp(para, clampf(andou / maxf(float(c["dist"]), 1.0), 0.0, 1.0))


func _hora(_h: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	atualizar(rng)


## Cada hora: chega quem chegou, aparece perto do jogador, bandidos atacam longe.
func atualizar(rng: RandomNumberGenerator) -> void:
	var rg := regras()
	var j: Node3D = null
	if soc.mundo and soc.mundo.populacao and soc.mundo.populacao.alvo is Node3D and is_instance_valid(soc.mundo.populacao.alvo):
		j = soc.mundo.populacao.alvo
	for c: Dictionary in lista.duplicate():
		if str(c["estado"]) != "estrada":
			lista.erase(c)
			continue
		var p := posicao(c)
		var b: Array = c["para"]
		var fim := Vector3(float(b[0]), float(b[1]), float(b[2]))
		if (c["corpos"] as Array).is_empty():
			if Vector2(p.x - fim.x, p.z - fim.z).length() < 6.0:
				chegar(c)
				continue
			if j and j.global_position.distance_to(p) < float(rg["raio_aparecer"]):
				aparecer(c, p, rng)
				continue
			# bandidos perto do caminho
			for a: Dictionary in soc.acampamentos:
				var ap: Array = a.get("pos", [0, 0, 0])
				if Vector2(float(ap[0]) - p.x, float(ap[2]) - p.z).length() < float(rg["saque_raio"]) and rng.randf() < float(rg["saque_chance_hora"]):
					saquear(c, a)
					break


## Vira gente de verdade: mercador (com a mercadoria), guardas e um burro de carga.
func aparecer(c: Dictionary, p: Vector3, rng: RandomNumberGenerator) -> Array:
	var pop := soc.mundo.populacao
	var b: Array = c["para"]
	var ids: Array = []
	var cult := str(c["reino_de"])
	var esf := str(Registro.obter("culturas", cult).get("esfera_id", "")) if Registro.existe("culturas", cult) else ""
	for i in 1 + int(c["guardas"]):
		var uid := "%s_%d" % [c["id"], i]
		var f := GeradorPessoas.gerar(hash(uid), {"idade": rng.randf_range(22.0, 50.0), "profissao": "comerciante" if i == 0 else "guarda", "esfera": esf})
		f["id"] = uid
		f["reino"] = cult
		f["cultura"] = cult
		f["temporario"] = true
		f["caravana"] = str(c["id"])
		f["casa"] = {}
		var q := p + Vector3(rng.randf_range(-3, 3), 0, rng.randf_range(-3, 3))
		q.y = soc.mundo.altura(q.x, q.z) + 0.1
		f["posicao"] = [q.x, q.y, q.z]
		if i == 0:
			f["viagem"] = {"para": b.duplicate(), "caravana": str(c["id"])}
			Inventario.mudar_ouro(f, int(c["valor"]) / 4)
			for item: String in ["pao_rustico", "frasco_vazio", "couro", "tecido"]:
				if Registro.existe("itens", item):
					Inventario.dar(f, item, rng.randi_range(2, 6))
		else:
			f["companheiro_de"] = str(ids[0])
		pop.registros[uid] = f
		ids.append(uid)
	# o burro de carga segue o mercador
	if soc.mundo.fauna and Registro.existe("especies", "burro"):
		var fb := Bicho.nova_ficha("burro", rng, {"dom": {"estado": "domesticado", "confianca": 9, "dono": str(ids[0]), "conhecidos": [str(ids[0])]}, "ordem": "seguir"})
		fb["id"] = "%s_burro" % c["id"]
		fb["temporario"] = true
		fb["caravana"] = str(c["id"])
		fb["equip"] = {"sela": "sela"}
		soc.mundo.fauna.soltar(fb, p + Vector3(2, 0, 0))
		ids.append(fb["id"])
	c["corpos"] = ids
	pop._t = 0.0
	Barramento.emitir("caravana_perto", {"id": c["id"], "posicao": p, "de": c["nome_de"], "para": c["nome_para"]})
	return ids


## Chegou: os dois reinos ganham com o comércio e se gostam um pouco mais.
func chegar(c: Dictionary) -> void:
	c["estado"] = "chegou"
	var v := float(c["valor"])
	for r: String in [str(c["reino_de"]), str(c["reino_para"])]:
		if soc.reinos.has(r):
			soc.reinos[r]["tesouro"] = float(soc.reinos[r].get("tesouro", 0.0)) + v * 0.1
	var ra := str(c["reino_de"])
	var rb := str(c["reino_para"])
	if ra != rb and soc.reinos.has(ra) and soc.reinos.has(rb):
		for par: Array in [[ra, rb], [rb, ra]]:
			var rl: Dictionary = soc.reinos[par[0]].get("relacoes", {})
			rl[par[1]] = clampf(float(rl.get(par[1], 0.0)) + 1.0, -100.0, 100.0)
			soc.reinos[par[0]]["relacoes"] = rl
	_soltar_corpos(c)
	Cronica.registrar("caravana", "A caravana de %s chegou a %s." % [c["nome_de"], c["nome_para"]], [], str(c["nome_para"]), "regiao")
	Barramento.emitir("caravana_chegou", {"id": c["id"], "de": c["nome_de"], "para": c["nome_para"], "valor": c["valor"]})


## Bandidos saquearam (longe): a mercadoria vira ouro do bando; o reino sente.
func saquear(c: Dictionary, acamp: Dictionary) -> void:
	c["estado"] = "saqueada"
	var r := str(c["reino_de"])
	if soc.reinos.has(r):
		soc.reinos[r]["animo"] = maxf(0.0, float(soc.reinos[r].get("animo", 0.5)) - 0.01)
	var fichas := soc.fichas_todas()
	var bando := str(acamp.get("grupo", ""))
	var membros: Array = fichas.values().filter(func(f: Dictionary) -> bool: return str(f.get("grupo", "")) == bando and str(f.get("estado", "")) != "morto")
	if not membros.is_empty():
		Inventario.mudar_ouro(membros[0], int(c["valor"]) / 2)
		var p := posicao(c)
		for f2: Dictionary in membros.slice(0, 3):
			soc.crime_registro(f2, "ataque_comerciante", p)
	_soltar_corpos(c)
	Cronica.registrar("caravana", "Bandidos saquearam a caravana que ia de %s para %s." % [c["nome_de"], c["nome_para"]], [], "", "regiao")
	Barramento.emitir("caravana_saqueada", {"id": c["id"], "de": c["nome_de"], "para": c["nome_para"]})


## Quem tinha corpo deixa de ser da caravana (some quando o jogador se afasta).
func _soltar_corpos(c: Dictionary) -> void:
	if soc.mundo == null or soc.mundo.populacao == null:
		return
	for id: Variant in c.get("corpos", []):
		var f: Dictionary = soc.mundo.populacao.registros.get(str(id), {})
		f.erase("caravana")
		f.erase("viagem")
		if not soc.mundo.populacao.vivos.has(str(id)):
			soc.mundo.populacao.registros.erase(str(id))


func _chegou_corpo(d: Dictionary) -> void:
	var cid := str(d.get("caravana", ""))
	for c: Dictionary in lista:
		if str(c["id"]) == cid and str(c["estado"]) == "estrada":
			chegar(c)


## O mercador morreu: a caravana acabou ali (o que ele levava fica no chão).
func _morte(d: Dictionary) -> void:
	var aid := str(d.get("alvo", ""))
	for c: Dictionary in lista:
		var corpos: Array = c.get("corpos", [])
		if not corpos.is_empty() and str(corpos[0]) == aid and str(c["estado"]) == "estrada":
			c["estado"] = "perdida"
			_soltar_corpos(c)
			Cronica.registrar("caravana", "A caravana que ia de %s para %s foi atacada e perdeu o mercador." % [c["nome_de"], c["nome_para"]], [], "", "regiao")
			Barramento.emitir("caravana_perdida", {"id": c["id"], "origem": str(d.get("origem", ""))})
