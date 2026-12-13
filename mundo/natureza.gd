class_name Natureza
extends Node3D
## Árvores, arbustos e pedras espalhados pelo gerador (sempre iguais para a
## mesma semente), desenhados com MultiMesh por pedaço. As plantas são
## definições do Registro (tipo "plantas"), então o editor muda tudo.
## O que foi cortado ou destruído fica em `removidas` e vai para o save.

const MAX_TAREFAS := 2
const MAX_BIOMA := 2.5       # o bioma mais cheio tem até 2,5 vezes as plantas da base

var dados: DadosTerreno
var alvo: Node3D
var ancoras: Array[Node3D] = []
var raio := 5                # em pedaços
var removidas := {}          # "cx_cz" -> {indice: true}

var _material: ShaderMaterial
var _floresta := FastNoiseLite.new()
var _pedacos := {}           # Vector2i -> {"no": Node3D, "dados": Dictionary}
var _colisoes := {}          # Vector2i -> StaticBody3D
var _tarefas := {}           # id -> Vector2i
var _feitos: Array = []
var _mutex := Mutex.new()
var _centro := Vector2i(-999, -999)
var _sujos := {}
var _defs: Array = []


func _init(d: DadosTerreno) -> void:
	dados = d
	_floresta.seed = d.semente + 77
	_floresta.frequency = 1.0 / 220.0
	_floresta.fractal_octaves = 3
	_material = ShaderMaterial.new()
	_material.shader = load("res://mundo/vegetacao.gdshader")


func _ready() -> void:
	_defs = Registro.todos("plantas")
	Registro.mudou.connect(func(tipo: String, _id: String) -> void:
		if tipo == "plantas":
			_defs = Registro.todos("plantas")
			for c: Vector2i in _pedacos:
				_sujos[c] = true
			_centro = Vector2i(-999, -999))


func _exit_tree() -> void:
	for id: int in _tarefas:
		WorkerThreadPool.wait_for_task_completion(id)


func _process(_d: float) -> void:
	var _perfil_t := Perfil.t0()
	_process_medido(_d)
	Perfil.soma("natureza", _perfil_t)


func _process_medido(_d: float) -> void:
	_receber()
	if alvo == null:
		return
	var c := dados.pedaco_de(alvo.global_position.x, alvo.global_position.z)
	if c != _centro or not _sujos.is_empty():
		_centro = c
		_planejar()
	_colisoes_perto()


func refazer(lista: Array) -> void:
	for c: Vector2i in lista:
		_sujos[c] = true
		if _colisoes.has(c):
			(_colisoes[c] as Node).queue_free()
			_colisoes.erase(c)


func _planejar() -> void:
	var quer := {}
	for dz in range(-raio, raio + 1):
		for dx in range(-raio, raio + 1):
			var c := _centro + Vector2i(dx, dz)
			if c.x >= 0 and c.y >= 0 and c.x < dados.pedacos and c.y < dados.pedacos:
				quer[c] = true
	for c: Vector2i in _pedacos.keys():
		if not quer.has(c):
			(_pedacos[c]["no"] as Node).queue_free()
			_pedacos.erase(c)
	var fila: Array = []
	for c: Vector2i in quer:
		if not _pedacos.has(c) or _sujos.has(c):
			fila.append(c)
	fila.sort_custom(func(a: Vector2i, b: Vector2i) -> bool:
		return (a - _centro).length_squared() < (b - _centro).length_squared())
	for c: Vector2i in fila:
		if _tarefas.size() >= MAX_TAREFAS:
			break
		if _tarefas.values().has(c):
			continue
		_sujos.erase(c)
		var id := WorkerThreadPool.add_task(_calcular.bind(c), false, "natureza")
		_tarefas[id] = c


## Onde fica cada planta de um pedaço (roda em thread).
func posicoes(c: Vector2i) -> Dictionary:
	var r := {}
	var rng := RandomNumberGenerator.new()
	var chave := "%d_%d" % [c.x, c.y]
	var tirar: Dictionary = removidas.get(chave, {})
	for def: Dictionary in _defs:
		rng.seed = hash([dados.semente, c.x, c.y, str(def["id"])])
		var regras: Dictionary = def.get("regras", {})
		var dens := float(def.get("densidade", 0.3))
		var flo := float(def.get("floresta", 0.5))
		var tentativas := int(dens * 110.0 * MAX_BIOMA)
		var lista: Array = []
		var alt: Array = def.get("altura", [1.0, 2.0])
		var nat := Formas.altura_natural(def)
		for k in tentativas:
			var x := c.x * DadosTerreno.PEDACO + rng.randf() * DadosTerreno.PEDACO
			var z := c.y * DadosTerreno.PEDACO + rng.randf() * DadosTerreno.PEDACO
			var sorte := rng.randf()
			var giro := rng.randf() * TAU
			var t_alt := rng.randf()
			var tom := rng.randf_range(0.86, 1.12)
			var s_bioma := rng.randf()
			var s_aceita := rng.randf()
			var indice := "%s:%d" % [def["id"], k]
			var mascara := _floresta.get_noise_2d(x, z) * 0.5 + 0.5
			mascara = smoothstep(0.35, 0.7, mascara)
			if sorte > lerpf(1.0, mascara, flo):
				continue
			var h := dados.altura(x, z)
			if h < float(regras.get("altura_min", 1.0)) + dados.nivel_mar or h > float(regras.get("altura_max", 200.0)):
				continue
			var inc := dados.inclinacao(x, z)
			if inc > float(regras.get("inclinacao_max", 0.4)):
				continue
			var pesos := dados.pesos_bioma(x, z, h)
			var mult := 1.0
			if not dados.biomas.is_empty():
				var bio := dados.sortear_bioma(pesos, s_bioma)
				var veg: Dictionary = bio.get("vegetacao", {})
				mult = float(veg.get(str(def["id"]), bio.get("outras", 0.5)))
			if s_aceita * MAX_BIOMA > mult:
				continue
			var pint := dados.pintura_vertice(int(x), int(z), h, inc, dados.mistura_de_pesos(pesos))
			if float(regras.get("evita_terra", 0.0)) > 0.0 and pint[0] > float(regras["evita_terra"]):
				continue
			if float(regras.get("evita_areia", 0.0)) > 0.0 and pint[2] > float(regras["evita_areia"]):
				continue
			if pint[3] > 0.5 and not str(def.get("forma")) in ["pedra", "cristal"]:
				continue
			if tirar.has(indice):
				continue
			var esc := lerpf(float(alt[0]), float(alt[1]), t_alt) / nat
			var b := Basis(Vector3.UP, giro).scaled(Vector3(esc, esc, esc))
			lista.append({"t": Transform3D(b, Vector3(x, h - 0.08 * esc, z)), "tom": tom, "i": indice, "esc": esc})
		r[def["id"]] = lista
	return r


func _calcular(c: Vector2i) -> void:
	var p := posicoes(c)
	_mutex.lock()
	_feitos.append({"c": c, "p": p})
	_mutex.unlock()


func _receber() -> void:
	for id: int in _tarefas.keys():
		if WorkerThreadPool.is_task_completed(id):
			WorkerThreadPool.wait_for_task_completion(id)
			_tarefas.erase(id)
	_mutex.lock()
	var lista := _feitos.duplicate()
	_feitos.clear()
	_mutex.unlock()
	for r: Dictionary in lista:
		_montar(r["c"], r["p"])


func _montar(c: Vector2i, p: Dictionary) -> void:
	if _pedacos.has(c):
		(_pedacos[c]["no"] as Node).queue_free()
	var no := Node3D.new()
	no.name = "N_%d_%d" % [c.x, c.y]
	add_child(no)
	for def: Dictionary in _defs:
		var lista: Array = p.get(def["id"], [])
		if lista.is_empty():
			continue
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = Formas.planta(def, c.x * 7 + c.y)
		mm.instance_count = lista.size()
		for i in lista.size():
			var it: Dictionary = lista[i]
			mm.set_instance_transform(i, it["t"])
		var mmi := MultiMeshInstance3D.new()
		mmi.multimesh = mm
		mmi.material_override = _material
		var alta := str(def.get("forma")) in ["pinheiro", "copa"]
		mmi.visibility_range_end = (raio + 0.5) * DadosTerreno.PEDACO if alta else 3.5 * DadosTerreno.PEDACO
		mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if alta else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		no.add_child(mmi)
	_pedacos[c] = {"no": no, "dados": p}
	if _colisoes.has(c):
		(_colisoes[c] as Node).queue_free()
		_colisoes.erase(c)


func _colisoes_perto() -> void:
	var quer := {}
	var lista: Array[Node3D] = ancoras.duplicate()
	if alvo:
		lista.append(alvo)
	for a: Node3D in lista:
		if not is_instance_valid(a):
			continue
		var c0 := dados.pedaco_de(a.global_position.x, a.global_position.z)
		for dz in range(-1, 2):
			for dx in range(-1, 2):
				quer[c0 + Vector2i(dx, dz)] = true
	for c: Vector2i in _colisoes.keys():
		if not quer.has(c):
			(_colisoes[c] as Node).queue_free()
			_colisoes.erase(c)
	for c: Vector2i in quer:
		if _colisoes.has(c) or not _pedacos.has(c):
			continue
		var corpo := StaticBody3D.new()
		corpo.name = "Plantas_%d_%d" % [c.x, c.y]
		corpo.set_meta("plantas", c)
		var p: Dictionary = _pedacos[c]["dados"]
		for def: Dictionary in _defs:
			if not def.get("solido", false):
				continue
			for it: Dictionary in p.get(def["id"], []):
				var cs := CollisionShape3D.new()
				var cil := CylinderShape3D.new()
				var esc := float(it["esc"])
				cil.radius = float(def.get("raio_tronco", 0.3)) * esc
				cil.height = 3.0 * esc if not str(def.get("forma")) in ["pedra", "cristal"] else (1.0 if str(def.get("forma")) == "pedra" else 1.4) * esc
				cs.shape = cil
				var t: Transform3D = it["t"]
				cs.position = t.origin + Vector3(0, cil.height * 0.5, 0)
				corpo.add_child(cs)
		add_child(corpo)
		_colisoes[c] = corpo


## Tira uma planta (cortada, queimada, destruída). Fica salvo.
## `indice` é "<id da planta>:<número>", o mesmo de posicoes().
func remover(c: Vector2i, indice: String) -> void:
	var chave := "%d_%d" % [c.x, c.y]
	if not removidas.has(chave):
		removidas[chave] = {}
	removidas[chave][indice] = true
	refazer([c])


## Tira (ou devolve) as plantas num raio — pincel de natureza do editor.
## Devolve os pedaços mexidos e o que mudou, para desfazer.
func pincel(centro: Vector3, raio: float, tirar: bool) -> Dictionary:
	var mudou := {}
	var c0 := dados.pedaco_de(centro.x - raio, centro.z - raio)
	var c1 := dados.pedaco_de(centro.x + raio, centro.z + raio)
	for cz in range(c0.y, c1.y + 1):
		for cx in range(c0.x, c1.x + 1):
			var c := Vector2i(cx, cz)
			var chave := "%d_%d" % [c.x, c.y]
			var guardadas: Dictionary = removidas.get(chave, {})
			if not tirar:
				removidas.erase(chave)
			var lugares := posicoes(c)
			if not tirar:
				removidas[chave] = guardadas
			for id_p: String in lugares:
				for it: Dictionary in lugares[id_p]:
					var o: Vector3 = (it["t"] as Transform3D).origin
					if Vector2(o.x - centro.x, o.z - centro.z).length() > raio:
						continue
					var idx := str(it["i"])
					var estava := (removidas.get(chave, {}) as Dictionary).has(idx)
					if tirar and not estava:
						if not removidas.has(chave):
							removidas[chave] = {}
						removidas[chave][idx] = true
						mudou["%s|%s" % [chave, idx]] = true
					elif not tirar and estava:
						(removidas[chave] as Dictionary).erase(idx)
						mudou["%s|%s" % [chave, idx]] = false
			if not mudou.is_empty():
				refazer([c])
	return mudou


## Desfaz/refaz o pincel de natureza (`mudou`: "chave|indice" -> foi tirada).
func reverter_pincel(mudou: Dictionary, desfazer: bool) -> void:
	var pedacos := {}
	for k: String in mudou:
		var partes := k.split("|")
		var chave := partes[0]
		var idx := partes[1]
		var tirada: bool = mudou[k]
		var tirar := tirada != desfazer
		if tirar:
			if not removidas.has(chave):
				removidas[chave] = {}
			removidas[chave][idx] = true
		elif removidas.has(chave):
			(removidas[chave] as Dictionary).erase(idx)
		var cc := chave.split("_")
		pedacos[Vector2i(int(cc[0]), int(cc[1]))] = true
	refazer(pedacos.keys())


func estado() -> Dictionary:
	return {"removidas": removidas}


func restaurar(d: Dictionary) -> void:
	removidas = {}
	var r: Dictionary = d.get("removidas", {})
	for k: String in r:
		removidas[k] = {}
		for i: Variant in r[k]:
			removidas[k][str(i)] = true


func quantas() -> int:
	var n := 0
	for c: Vector2i in _pedacos:
		for k: String in _pedacos[c]["dados"]:
			n += (_pedacos[c]["dados"][k] as Array).size()
	return n
