class_name IconesItens
extends Node
## Ícones dos itens (1.5): o próprio modelo low poly do item (FormaItem),
## fotografado de lado e na diagonal num SubViewport separado, uma vez por
## item, e guardado. `de(id)` devolve o ícone pronto ou null (e põe na fila);
## quando fica pronto avisa por `pronto`.

signal pronto(id: String)

const TAM := 96

static var _cache := {}
static var _no: IconesItens

var _fila: Array = []
var _vp: SubViewport
var _mi: MeshInstance3D
var _cam: Camera3D
var _ocupado := false


static func de(id: String) -> Texture2D:
	if id == "":
		return null
	if _cache.has(id):
		return _cache[id]
	if DisplayServer.get_name() == "headless":
		return null
	var no := instancia()
	if no and not no._fila.has(id):
		no._fila.append(id)
	return null


static func instancia() -> IconesItens:
	if _no and is_instance_valid(_no):
		return _no
	var arvore := Engine.get_main_loop() as SceneTree
	if arvore == null or arvore.root == null:
		return null
	_no = IconesItens.new()
	arvore.root.add_child.call_deferred(_no)
	return _no


## Ícones feitos de novo (o item mudou no editor).
static func esquecer(id := "") -> void:
	if id == "":
		_cache.clear()
	else:
		_cache.erase(id)


func _ready() -> void:
	name = "IconesItens"
	process_mode = Node.PROCESS_MODE_ALWAYS
	_vp = SubViewport.new()
	_vp.size = Vector2i(TAM, TAM)
	_vp.transparent_bg = true
	_vp.own_world_3d = true
	_vp.msaa_3d = Viewport.MSAA_4X
	_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(_vp)
	var amb := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_CLEAR_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.75, 0.72, 0.68)
	env.ambient_light_energy = 1.1
	amb.environment = env
	_vp.add_child(amb)
	var luz := DirectionalLight3D.new()
	luz.rotation_degrees = Vector3(-40, -35, 0)
	luz.light_energy = 1.9
	luz.light_color = Color(1.0, 0.95, 0.86)
	_vp.add_child(luz)
	var luz2 := DirectionalLight3D.new()
	luz2.rotation_degrees = Vector3(-20, 150, 0)
	luz2.light_energy = 0.9
	luz2.light_color = Color(0.7, 0.8, 1.0)
	_vp.add_child(luz2)
	_cam = Camera3D.new()
	_cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	_cam.position = Vector3(0, 0, 4)
	_vp.add_child(_cam)
	_mi = MeshInstance3D.new()
	FormaPeca.materiais()
	_mi.material_override = FormaPeca.mat_normal
	_vp.add_child(_mi)


func _process(_d: float) -> void:
	if _ocupado or _fila.is_empty():
		return
	_fotografar(str(_fila.pop_front()))


func _fotografar(id: String) -> void:
	_ocupado = true
	var d := Inventario.item(id)
	if d.is_empty():
		_ocupado = false
		return
	_mi.mesh = FormaItem.malha(d)
	# de pé (lâmina para cima) e na diagonal, como nos jogos de RPG; o que é
	# deitado (livro, pão, pano) fica meio de cima
	var forma := str(d.get("forma", ""))
	var deitado := forma in ["livro", "pao", "carne", "lingote", "pano", "calca", "luvas", "sela", "pena", "runa", "cinto", "anel", "chave"]
	if deitado:
		_mi.rotation_degrees = Vector3(58, -25, 0)
	elif str(d.get("slot", "")) == "arma" or forma in ["tora", "feixe", "flecha", "virote"]:
		_mi.rotation_degrees = Vector3(0, 30, -45)
	else:
		_mi.rotation_degrees = Vector3(14, -28, 0)
	var caixa := _mi.get_aabb()
	var b := Transform3D(Basis.from_euler(_mi.rotation), Vector3.ZERO) * caixa
	var centro := b.get_center()
	_mi.position = -centro
	_cam.size = maxf(b.size.x, b.size.y) * (1.0 if not deitado else 1.08) + 0.02
	_vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var img := _vp.get_texture().get_image()
	if img and not img.is_empty():
		_cache[id] = ImageTexture.create_from_image(img)
		pronto.emit(id)
	_ocupado = false
