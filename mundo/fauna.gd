class_name Fauna
extends Node
## Os bichos comuns do mundo. O mundo é dividido em células de 128 m; quando
## o jogador chega perto de uma célula pela primeira vez, ela ganha os bandos
## das espécies que vivem naquele bioma (densidade da espécie). Perto do
## jogador (100 m) o bicho existe de verdade (corpo, mente, luta); longe vira
## registro e fica onde estava. A população se refaz devagar: a cada 6 dias um
## bando que perdeu bichos ganha um filhote com as cores de um dos pais.
## Só bichos comuns aparecem sozinhos; os fantásticos, só quando o criador põe.

const CELULA := 128.0
const RAIO_GERAR := 200.0
const RAIO_ENTRAR := 100.0
const RAIO_SAIR := 140.0
## Bichos com corpo entram no mesmo orçamento por peso das pessoas (sem teto
## fixo); ficam com até 40% dele, para a gente vir primeiro.
const PARTE_DO_ORCAMENTO := 0.4
const DIAS_FILHOTE := 6

var mundo: Mundo
var alvo: Node3D
var registros := {}      # id -> ficha (com posição)
var celulas := {}        # "cx,cz" -> {"grupos": {grupo: {especie, n}}, "dia": int}
var vivos := {}          # id -> Bicho
var ligada := true
var _t := 0.0


func _init() -> void:
	name = "Fauna"


func _ready() -> void:
	var salvo: Dictionary = Projeto.estado.get(Mundo.chave("fauna"), {})
	celulas = (salvo.get("celulas", {}) as Dictionary).duplicate(true)
	registros = (salvo.get("bichos", {}) as Dictionary).duplicate(true)
	Projeto.coletor(Mundo.chave("fauna"), estado)
	Relogio.dia_mudou.connect(_novo_dia)
	_postos()


## Os bandos que o criador pôs no editor (uma vez cada; depois seguem a vida).
func _postos() -> void:
	var feitos := {}
	for id: String in registros:
		var p := str(registros[id].get("posto", ""))
		if p != "":
			feitos[p] = true
	for d: Dictionary in Registro.todos("bichos_postos"):
		if not Mundo.desta_dimensao(d):
			continue
		var pid := str(d["id"])
		if feitos.has(pid) or not Registro.existe("especies", str(d.get("especie", ""))):
			continue
		var rng := RandomNumberGenerator.new()
		rng.seed = hash(pid)
		var pos: Array = d.get("pos", [0, 0, 0])
		var c := Vector3(float(pos[0]), float(pos[1]), float(pos[2]))
		for i in int(d.get("n", 1)):
			var p2 := c + (Vector3(rng.randf_range(-3, 3), 0, rng.randf_range(-3, 3)) if i > 0 else Vector3.ZERO)
			var extra := {"grupo": pid, "lar": pos, "posicao": [p2.x, p2.y, p2.z], "lidera": i == 0, "posto": pid}
			if bool(d.get("manso", false)):
				extra["manso"] = true
			var f := Bicho.nova_ficha(str(d["especie"]), rng, extra)
			registros[str(f["id"])] = f


func estado() -> Dictionary:
	for id: String in vivos:
		if is_instance_valid(vivos[id]):
			registros[id] = (vivos[id] as Bicho).estado_salvo()
	return {"celulas": celulas, "bichos": registros}


func _process(delta: float) -> void:
	var _perfil_t := Perfil.t0()
	_process_medido(delta)
	Perfil.soma("fauna", _perfil_t)


func _process_medido(delta: float) -> void:
	_t -= delta
	if _t > 0.0 or not ligada:
		return
	_t = 0.5
	if alvo == null or not is_instance_valid(alvo):
		return
	var centro := alvo.global_position
	_gerar_celulas(centro)
	for id: String in vivos.keys():
		var b := vivos[id] as Bicho
		if not is_instance_valid(b):
			vivos.erase(id)
			continue
		var segue := b.dono_id() != "" and str(b.ficha.get("ordem", "")) == "seguir"
		var db := b.global_position.distance_to(centro)
		if db > RAIO_SAIR and not segue and b.cavaleiro == null:
			guardar(id, b)
			continue
		b.definir_detalhe(Orcamento.detalhe_para(db))
	var fila: Array = []
	for id2: String in registros:
		if vivos.has(id2):
			continue
		var f: Dictionary = registros[id2]
		if str(f.get("estado", "")) == "morto":
			continue
		var p: Array = f.get("posicao", [0, 0, 0])
		var pos := Vector3(float(p[0]), float(p[1]), float(p[2]))
		var d := pos.distance_to(centro)
		if d < RAIO_ENTRAR:
			fila.append([d, id2, pos])
	fila.sort_custom(func(a: Array, b2: Array) -> bool: return float(a[0]) < float(b2[0]))
	var meu := 0.0
	for b2: Variant in vivos.values():
		if is_instance_valid(b2):
			meu += Orcamento.peso(b2 as Pessoa)
	if not Orcamento.travada:
		Orcamento.uso(get_tree())
	for it: Array in fila:
		var w := Orcamento.peso_estimado(float(it[0]), true)
		if meu + w > maxf(12.0, Orcamento.capacidade * PARTE_DO_ORCAMENTO) or not Orcamento.cabe(w):
			Orcamento.demanda = true
			break
		var nb := criar(str(it[1]), it[2])
		if nb:
			nb.definir_detalhe.call_deferred(Orcamento.detalhe_para(float(it[0])))
		meu += w
		Orcamento.uso_atual += w


func _chave(cx: int, cz: int) -> String:
	return "%d,%d" % [cx, cz]


func _gerar_celulas(centro: Vector3) -> void:
	var r := int(ceil(RAIO_GERAR / CELULA))
	var c0 := Vector2i(floori(centro.x / CELULA), floori(centro.z / CELULA))
	for dx in range(-r, r + 1):
		for dz in range(-r, r + 1):
			var cx := c0.x + dx
			var cz := c0.y + dz
			var k := _chave(cx, cz)
			if celulas.has(k):
				continue
			var cc := Vector3((cx + 0.5) * CELULA, 0, (cz + 0.5) * CELULA)
			if Vector2(cc.x - centro.x, cc.z - centro.z).length() > RAIO_GERAR + CELULA * 0.7:
				continue
			gerar_celula(cx, cz)


## Gera os bandos de uma célula (uma vez só; depois fica salvo).
func gerar_celula(cx: int, cz: int) -> void:
	var k := _chave(cx, cz)
	var info := {"grupos": {}, "dia": Relogio.dia()}
	celulas[k] = info
	if mundo == null or not mundo.dados.dentro((cx + 0.5) * CELULA, (cz + 0.5) * CELULA):
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([mundo.dados.semente, cx, cz, "fauna"])
	var cc := Vector3((cx + 0.5) * CELULA, 0, (cz + 0.5) * CELULA)
	var bioma := str(mundo.dados.bioma_em(cc.x, cc.z).get("id", ""))
	for e: Dictionary in Registro.todos("especies"):
		if not bool(e.get("bicho", false)) or not bool(e.get("comum", false)):
			continue
		if not (e.get("biomas", []) as Array).has(bioma):
			continue
		var dens := float(e.get("densidade", 0.1))
		var n_grupos := int(dens) + (1 if rng.randf() < dens - floorf(dens) else 0)
		for g in n_grupos:
			var pos := _lugar_bom(cc, rng)
			if pos == Vector3.INF:
				continue
			var tg: Array = (e.get("comportamento", {}) as Dictionary).get("tamanho_grupo", [1, 1])
			var n := rng.randi_range(int(tg[0]), int(tg[1]))
			var gid := "%s_%d" % [str(e["id"]), rng.randi() % 10000000]
			info["grupos"][gid] = {"especie": str(e["id"]), "n": n, "lar": [pos.x, pos.y, pos.z]}
			for i in n:
				var p := pos + Vector3(rng.randf_range(-4, 4), 0, rng.randf_range(-4, 4))
				p.y = mundo.altura(p.x, p.z) + 0.1
				var f := Bicho.nova_ficha(str(e["id"]), rng, {"grupo": gid, "lar": [pos.x, pos.y, pos.z], "posicao": [p.x, p.y, p.z], "lidera": i == 0})
				registros[str(f["id"])] = f


## Um lugar seco e não muito íngreme dentro da célula (ou INF se não achar).
func _lugar_bom(cc: Vector3, rng: RandomNumberGenerator) -> Vector3:
	for i in 8:
		var p := cc + Vector3(rng.randf_range(-0.45, 0.45) * CELULA, 0, rng.randf_range(-0.45, 0.45) * CELULA)
		if not mundo.dados.dentro(p.x, p.z):
			continue
		var h := mundo.altura(p.x, p.z)
		if mundo.nivel_agua(p.x, p.z) > h - 0.2:
			continue
		if mundo.dados.inclinacao(p.x, p.z) > 0.6:
			continue
		return Vector3(p.x, h, p.z)
	return Vector3.INF


## Põe um bicho no mundo (o editor e as magias de invocação também usam).
func soltar(f: Dictionary, pos: Vector3) -> Bicho:
	f["posicao"] = [pos.x, pos.y, pos.z]
	if not f.has("lar"):
		f["lar"] = [pos.x, pos.y, pos.z]
	registros[str(f["id"])] = f
	return criar(str(f["id"]), pos)


func criar(id: String, pos: Vector3) -> Bicho:
	var f: Dictionary = registros[id]
	var b := Bicho.new(f)
	b.mundo = mundo
	mundo.entidades.add_child(b)
	pos.y = maxf(pos.y, mundo.altura(pos.x, pos.z) + 0.1) if not bool(f.get("voando", false)) else pos.y
	b.global_position = pos
	if f.has("giro"):
		b.rotation.y = float(f["giro"])
	if str(f.get("grupo", "")) != "":
		b.add_to_group("bando_" + str(f["grupo"]))
	var ia := ControleIA.new(b)
	b.add_child(ia)
	var m := MenteBicho.new(b)
	var lar: Array = f.get("lar", f.get("posicao", [pos.x, pos.y, pos.z]))
	m.lar = Vector3(float(lar[0]), float(lar[1]), float(lar[2]))
	b.add_child(m)
	ia.mente_bicho = m
	if str(f.get("estado", "")) == "morto":
		b.morrer()
	vivos[id] = b
	_ligar_lideres(str(f.get("grupo", "")))
	b.morreu.connect(func(_q: Pessoa) -> void: registros[id] = b.estado_salvo())
	mundo.terreno.ancoras.append(b)
	return b


## Quem segue quem no bando: o líder vivo (ou o primeiro vivo).
func _ligar_lideres(g: String) -> void:
	if g == "":
		return
	var membros := get_tree().get_nodes_in_group("bando_" + g).filter(func(n: Node) -> bool: return (n as Bicho).viva())
	if membros.is_empty():
		return
	var lider: Bicho = membros[0]
	for m: Bicho in membros:
		if bool(m.ficha.get("lidera", false)):
			lider = m
	for m2: Bicho in membros:
		var mb := m2.get_node_or_null("MenteBicho") as MenteBicho
		if mb:
			mb.lider = null if m2 == lider else lider


func guardar(id: String, b: Bicho) -> void:
	registros[id] = b.estado_salvo()
	var m := b.get_node_or_null("MenteBicho") as MenteBicho
	if m:
		m._liberar()
	mundo.terreno.ancoras.erase(b)
	vivos.erase(id)
	var g := str(b.ficha.get("grupo", ""))
	b.queue_free()
	if g != "":
		_ligar_lideres.call_deferred(g)


## Reprodução agregada: bando que perdeu bichos ganha um filhote de tempos em tempos.
func _novo_dia(dia: int) -> void:
	for k: String in celulas:
		var info: Dictionary = celulas[k]
		for gid: String in (info.get("grupos", {}) as Dictionary):
			var g: Dictionary = info["grupos"][gid]
			if dia - int(g.get("filhote_dia", info.get("dia", dia))) < DIAS_FILHOTE:
				continue
			var membros: Array = []
			for id: String in registros:
				var f: Dictionary = registros[id]
				if str(f.get("grupo", "")) == gid and str(f.get("estado", "")) != "morto":
					membros.append(f)
			if membros.is_empty() or membros.size() >= int(g.get("n", 1)):
				continue
			g["filhote_dia"] = dia
			var rng := RandomNumberGenerator.new()
			rng.seed = hash([gid, dia])
			var mae: Dictionary = membros[rng.randi() % membros.size()]
			var p: Array = mae.get("posicao", g.get("lar", [0, 0, 0]))
			var f2 := Bicho.nova_ficha(str(g["especie"]), rng, {"grupo": gid, "lar": g.get("lar", p), "posicao": p.duplicate(), "idade": 0.05,
				"aparencia": (mae.get("aparencia", {}) as Dictionary).duplicate(true)})
			registros[str(f2["id"])] = f2
			Barramento.emitir("nasceu", {"alvo": f2["id"], "especie": g["especie"]})


func bicho(id: String) -> Bicho:
	return vivos.get(id) as Bicho
