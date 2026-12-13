class_name Estados
extends Node
## Estados de uma pessoa (queimadura, veneno, gelo, atordoado, fraqueza,
## fortalecido, regeneração…), vindos de dados/estados. Cada um tem duração,
## dano (ou cura) por segundo, modificadores de atributo e pilhas.

var pessoa: Pessoa
var ativos := {}     # id -> {"fim": float, "pilhas": int, "de": Node, "def": Dictionary, "tique": float, "fx": Node}
var _t := 0.0


func _init(p: Pessoa) -> void:
	pessoa = p
	name = "Estados"
	p.levou_golpe.connect(func(_q: Pessoa, _d: float, _de: Node) -> void:
		for id: String in ativos.keys():
			if bool((ativos[id]["def"] as Dictionary).get("acorda_com_dano", false)):
				tirar(id))


func por(id: String, de: Node = null, duracao := -1.0) -> void:
	var def := Registro.obter("estados", id)
	if def.is_empty() or pessoa.estado == "morto":
		return
	if (pessoa.ficha.get("imune", []) as Array).has(id):
		return
	var dur := duracao if duracao > 0.0 else float(def.get("duracao", 4.0))
	# efeito na mente: a força funcional de quem lança contra a vontade do alvo
	# (força funcional + percepção). Mais vontade, menos tempo; muito mais, resiste.
	if bool(def.get("mental", false)) and de is Pessoa and de != pessoa:
		var f := (de as Pessoa).atributos.valor("forca_funcional")
		var vontade := pessoa.atributos.valor("forca_funcional") * 0.6 + pessoa.atributos.valor("percepcao") * 0.4
		if vontade > f:
			dur *= f / vontade
			if dur < float(def.get("duracao", 4.0)) * 0.25:
				Barramento.emitir("resistiu", {"alvo": str(pessoa.ficha.get("id", "")), "estado": id})
				VFX.faiscas(pessoa.global_position + Vector3(0, 1.6, 0), Vector3.UP, Color(0.85, 0.85, 1.0), 8, 0.7)
				return
	if ativos.has(id):
		var a: Dictionary = ativos[id]
		a["fim"] = maxf(float(a["fim"]), _t + dur)
		a["pilhas"] = mini(int(a["pilhas"]) + 1, int(def.get("acumula", 1)))
		a["de"] = de if de != null and is_instance_valid(de) else null
	else:
		ativos[id] = {"fim": _t + dur, "pilhas": 1, "de": de, "def": def, "tique": 0.5, "fx": _efeito(def)}
		for m: Dictionary in def.get("mods", []):
			pessoa.atributos.por_mod("estado_" + id, str(m["atributo"]), str(m["op"]), float(m["valor"]))
		if bool(def.get("atordoa", false)):
			pessoa.atordoar(dur, id)
	Barramento.emitir("estado", {"alvo": str(pessoa.ficha.get("id", "")), "estado": id, "pilhas": ativos[id]["pilhas"]})


func tem(id: String) -> bool:
	return ativos.has(id)


func tirar(id: String) -> void:
	if not ativos.has(id):
		return
	var fx: Node = ativos[id]["fx"]
	if is_instance_valid(fx):
		fx.queue_free()
	ativos.erase(id)
	pessoa.atributos.tirar_mod("estado_" + id)


func limpar() -> void:
	for id: String in ativos.keys():
		tirar(id)


func _process(delta: float) -> void:
	if ativos.is_empty():
		return
	var dt := delta * Relogio.fator(pessoa.get_instance_id())
	_t += dt
	if pessoa.estado == "morto":
		limpar()
		return
	for id: String in ativos.keys():
		var a: Dictionary = ativos[id]
		var def: Dictionary = a["def"]
		a["tique"] = float(a["tique"]) - dt
		if float(a["tique"]) <= 0.0:
			a["tique"] = 0.5
			var dps := float(def.get("dano_por_segundo", 0.0)) * int(a["pilhas"])
			var de: Node = a["de"] if a["de"] != null and is_instance_valid(a["de"]) else null
			if dps > 0.0 and not pessoa.estado in ["caido", "morto"]:
				pessoa.receber_dano(dps * 0.5, de, "estado")
			elif dps < 0.0:
				pessoa.atributos.vida = minf(pessoa.atributos.valor("vida_max"), pessoa.atributos.vida - dps * 0.5)
		if _t >= float(a["fim"]):
			tirar(id)


## Partículas presas no corpo, na cor do estado.
func _efeito(def: Dictionary) -> Node:
	var cor := Color.from_string(str(def.get("cor", "ffffff")), Color.WHITE)
	var p := VisualMagia.particulas(14, 0.9, 0.1, cor.lerp(Color.WHITE, 0.3), Color(cor, 0))
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(0.25, 0.7, 0.25)
	p.direction = Vector3.UP
	p.spread = 25.0
	p.initial_velocity_min = 0.4
	p.initial_velocity_max = 1.2
	p.gravity = Vector3(0, 0.4 if str(def.get("id")) != "gelo" else -1.0, 0)
	p.local_coords = false
	pessoa.add_child(p)
	p.position = Vector3(0, 0.9 * pessoa.escala(), 0)
	return p
