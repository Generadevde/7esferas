class_name Terreno
extends Node3D
## Desenha o chão em pedaços em volta da câmera, com nível de detalhe (LOD):
## perto o passo é 1 m, longe 2, 4 e 8 m. As malhas são montadas em threads.
## A colisão (HeightMapShape3D) existe só perto das "âncoras" (jogador, NPCs).

signal pedaco_pronto(c: Vector2i)

const PASSOS := [1, 2, 4, 8]
const MAX_TAREFAS := 3

var dados: DadosTerreno
var material: ShaderMaterial
var alvo: Node3D
var ancoras: Array[Node3D] = []
var distancia := 8          # em pedaços (passo 8 até aqui)

var _pedacos := {}          # Vector2i -> {"mi": MeshInstance3D, "lod": int, "versao": int}
var _colisoes := {}         # Vector2i -> {"corpo": StaticBody3D, "versao": int}
var _tarefas := {}          # id da tarefa -> {"c", "lod", "versao", "res"}
var _mutex := Mutex.new()
var _feitos: Array = []     # resultados prontos para virar malha
var _ultimo_centro := Vector2i(-999, -999)
var _versao_vista := -1
var _sujos := {}            # pedaços a refazer (edição)
var _quer_total := 1


func _init(d: DadosTerreno) -> void:
	dados = d
	material = ShaderMaterial.new()
	material.shader = load("res://mundo/chao.gdshader")


func _ready() -> void:
	distancia = int(Config.graficos.get("distancia_visao", 8))


func _exit_tree() -> void:
	for id: int in _tarefas:
		WorkerThreadPool.wait_for_task_completion(id)
	_tarefas.clear()


func _process(_d: float) -> void:
	var _perfil_t := Perfil.t0()
	_process_medido(_d)
	Perfil.soma("terreno", _perfil_t)


func _process_medido(_d: float) -> void:
	_receber()
	if alvo == null:
		_colisoes_perto()
		return
	var p := alvo.global_position
	var centro := dados.pedaco_de(p.x, p.z)
	if centro != _ultimo_centro or dados.versao != _versao_vista:
		_ultimo_centro = centro
		_versao_vista = dados.versao
		_planejar(centro)
	_colisoes_perto()


## Marca pedaços para refazer depois de uma edição.
func refazer(lista: Array) -> void:
	for c: Vector2i in lista:
		_sujos[c] = true
		if _colisoes.has(c):
			(_colisoes[c]["corpo"] as Node).queue_free()
			_colisoes.erase(c)
	_versao_vista = -1


func lod_para(centro: Vector2i, c: Vector2i) -> int:
	var d := maxi(absi(c.x - centro.x), absi(c.y - centro.y))
	if d <= 1:
		return 0
	if d <= 3:
		return 1
	if d <= 5:
		return 2
	if d <= distancia:
		return 3
	return -1


func _planejar(centro: Vector2i) -> void:
	var quer := {}
	for dz in range(-distancia, distancia + 1):
		for dx in range(-distancia, distancia + 1):
			var c := centro + Vector2i(dx, dz)
			if c.x < 0 or c.y < 0 or c.x >= dados.pedacos or c.y >= dados.pedacos:
				continue
			quer[c] = lod_para(centro, c)
	_quer_total = maxi(1, quer.size())
	# tira o que saiu da vista
	for c: Vector2i in _pedacos.keys():
		if not quer.has(c):
			(_pedacos[c]["mi"] as Node).queue_free()
			_pedacos.erase(c)
	# fila: o que falta ou mudou de LOD, do mais perto ao mais longe
	var fila: Array = []
	for c: Vector2i in quer:
		var lod: int = quer[c]
		var tem: Dictionary = _pedacos.get(c, {})
		if tem.is_empty() or int(tem["lod"]) != lod or _sujos.has(c):
			fila.append(c)
	fila.sort_custom(func(a: Vector2i, b: Vector2i) -> bool:
		return (a - centro).length_squared() < (b - centro).length_squared())
	for c: Vector2i in fila:
		if _tarefas.size() >= MAX_TAREFAS:
			_versao_vista = -1   # volta a planejar no próximo quadro
			break
		if _em_andamento(c):
			continue
		_sujos.erase(c)
		_lancar(c, quer[c])


func _em_andamento(c: Vector2i) -> bool:
	for id: int in _tarefas:
		if _tarefas[id]["c"] == c:
			return true
	return false


func _lancar(c: Vector2i, lod: int) -> void:
	var info := {"c": c, "lod": lod, "versao": dados.versao}
	var id := WorkerThreadPool.add_task(_montar.bind(c, lod), false, "terreno")
	_tarefas[id] = info


func _montar(c: Vector2i, lod: int) -> void:
	var arrays := MalhaTerreno.arrays(dados, c, PASSOS[lod])
	_mutex.lock()
	_feitos.append({"c": c, "lod": lod, "arrays": arrays})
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
		var c: Vector2i = r["c"]
		var m := ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, r["arrays"], [], {}, MalhaTerreno.FORMATO)
		var mi: MeshInstance3D
		if _pedacos.has(c):
			mi = _pedacos[c]["mi"]
		else:
			mi = MeshInstance3D.new()
			mi.material_override = material
			mi.name = "P_%d_%d" % [c.x, c.y]
			add_child(mi)
		mi.mesh = m
		mi.position = Vector3(c.x * DadosTerreno.PEDACO, 0, c.y * DadosTerreno.PEDACO)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if int(r["lod"]) <= 1 else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_pedacos[c] = {"mi": mi, "lod": r["lod"]}
		pedaco_pronto.emit(c)


## Colisão nos pedaços em volta de cada âncora (3x3).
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
				var c := c0 + Vector2i(dx, dz)
				if c.x >= 0 and c.y >= 0 and c.x < dados.pedacos and c.y < dados.pedacos:
					quer[c] = true
	for c: Vector2i in _colisoes.keys():
		if not quer.has(c):
			(_colisoes[c]["corpo"] as Node).queue_free()
			_colisoes.erase(c)
	for c: Vector2i in quer:
		if not _colisoes.has(c):
			_colisoes[c] = {"corpo": criar_colisao(c)}


func criar_colisao(c: Vector2i) -> StaticBody3D:
	var res := DadosTerreno.RES
	var hs := HeightMapShape3D.new()
	hs.map_width = res
	hs.map_depth = res
	var d := PackedFloat32Array()
	d.resize(res * res)
	for j in res:
		for i in res:
			d[j * res + i] = dados.altura_vertice(c.x * DadosTerreno.PEDACO + i, c.y * DadosTerreno.PEDACO + j)
	hs.map_data = d
	var corpo := StaticBody3D.new()
	corpo.name = "Chao_%d_%d" % [c.x, c.y]
	corpo.collision_layer = 1
	corpo.set_meta("chao", true)
	var cs := CollisionShape3D.new()
	cs.shape = hs
	corpo.add_child(cs)
	add_child(corpo)
	corpo.position = Vector3(c.x * DadosTerreno.PEDACO + DadosTerreno.PEDACO * 0.5, 0, c.y * DadosTerreno.PEDACO + DadosTerreno.PEDACO * 0.5)
	return corpo


## Força montar já os pedaços em volta de um ponto (para nascer sem cair).
func preparar_em(p: Vector3) -> void:
	var c0 := dados.pedaco_de(p.x, p.z)
	for dz in range(-1, 2):
		for dx in range(-1, 2):
			var c := c0 + Vector2i(dx, dz)
			if c.x < 0 or c.y < 0 or c.x >= dados.pedacos or c.y >= dados.pedacos:
				continue
			if not _colisoes.has(c):
				_colisoes[c] = {"corpo": criar_colisao(c)}


func pedacos_visiveis() -> int:
	return _pedacos.size()


## Quanto do chão em volta já está desenhado (0..1), para a tela de carregar.
func progresso() -> float:
	return clampf(float(_pedacos.size()) / float(_quer_total), 0.0, 1.0)


func ocupado() -> bool:
	return not _tarefas.is_empty() or _versao_vista != dados.versao
