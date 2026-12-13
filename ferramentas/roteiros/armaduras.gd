extends Node
## Fotos das armaduras no corpo: os três conjuntos de material, o conjunto do
## Dragão com o Manto do Vazio, escudo, amuleto e anéis; frente, costas e
## parado em pose de luta. Homem e mulher, os dois trajes.

const LINHA := [
	{"ap": {"sexo": "Male", "traje": "Peasant", "partes": ["Arms", "Legs", "Feet"], "cabelo": "Hair_SimpleParted"},
		"equip": {"cabeca": "capuz_tecido", "ombros": "mantelete_tecido", "corpo": "tunica_tecido", "maos": "luvas_tecido", "cinto": "faixa_tecido",
			"pernas": "calcas_tecido", "pes": "sapatos_tecido", "capa": "capa_tecido"}},
	{"ap": {"sexo": "Female", "traje": "Ranger", "partes": ["Arms", "Legs", "Feet"], "cabelo": "Hair_Long"},
		"equip": {"cabeca": "capuz", "ombros": "ombreiras_couro", "corpo": "roupa_couro", "maos": "bracadeiras_couro", "cinto": "bolsa_dimensional",
			"pernas": "calcas_couro", "pes": "botas_couro", "capa": "capa_couro", "amuleto": "amuleto_ametista"}},
	{"ap": {"sexo": "Male", "traje": "Ranger", "partes": ["Arms", "Legs", "Feet_Boots"], "cabelo": "Hair_Beard"},
		"equip": {"cabeca": "elmo_ferro", "ombros": "ombreiras_ferro", "corpo": "peitoral_ferro", "maos": "manoplas_ferro", "cinto": "cinturao_ferro",
			"pernas": "grevas_ferro", "pes": "botas_ferro", "mao_esquerda": "escudo_ferro", "arma": "espada_ferro"}},
	{"ap": {"sexo": "Female", "traje": "Peasant", "partes": ["Arms", "Legs", "Feet"], "cabelo": "Hair_Buns"},
		"equip": {"cabeca": "elmo_dragao", "corpo": "armadura_dragao", "maos": "manoplas_dragao", "pernas": "grevas_dragao", "pes": "botas_dragao",
			"capa": "manto_vazio", "anel_1": "anel_cronologico", "anel_2": "anel_cronologico"}},
	{"ap": {"sexo": "Male", "traje": "Peasant", "partes": ["Arms", "Legs", "Feet"], "cabelo": "Hair_Buzzed"},
		"equip": {"pes": "botas_cronavia", "corpo": "roupa_couro", "capa": "manto_ancestral", "mao_esquerda": "escudo_horizonte"}},
]


func rodar() -> void:
	var F := Fotografo
	var cena := Node3D.new()
	get_tree().root.add_child(cena)
	get_tree().current_scene.visible = false
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color("39404c")
	env.environment.ambient_light_color = Color(0.7, 0.7, 0.75)
	env.environment.ambient_light_energy = 0.9
	cena.add_child(env)
	var sol := DirectionalLight3D.new()
	sol.rotation_degrees = Vector3(-35, 25, 0)
	sol.shadow_enabled = true
	cena.add_child(sol)
	var sol2 := DirectionalLight3D.new()
	sol2.rotation_degrees = Vector3(-30, 200, 0)
	sol2.light_energy = 0.45
	cena.add_child(sol2)
	var chao := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(20, 20)
	chao.mesh = pm
	var mc := StandardMaterial3D.new()
	mc.albedo_color = Color("5a5448")
	chao.material_override = mc
	cena.add_child(chao)
	var corpos: Array = []
	for i in LINHA.size():
		var l: Dictionary = LINHA[i]
		var c := Corpo.criar(l["ap"])
		cena.add_child(c)
		c.position = Vector3((i - (LINHA.size() - 1) * 0.5) * 1.05, 0, 0)
		VisualEquipamento.refazer_corpo(c, {"equip": l["equip"]})
		corpos.append(c)
	var cam := Camera3D.new()
	cena.add_child(cam)
	cam.fov = 40
	cam.current = true
	cam.look_at_from_position(Vector3(0, 1.25, 6.2), Vector3(0, 0.95, 0))
	await F.esperar(6)
	await F.foto("armaduras_frente")
	for c: Corpo in corpos:
		c.rotation.y = PI
	await F.esperar(3)
	await F.foto("armaduras_costas")
	for c: Corpo in corpos:
		c.rotation.y = PI * 0.3
	await F.esperar(3)
	await F.foto("armaduras_lado")
	# de perto: cabeças e mãos
	for c: Corpo in corpos:
		c.rotation.y = 0.25
	cam.look_at_from_position(Vector3(0, 1.62, 3.2), Vector3(0, 1.45, 0))
	await F.esperar(3)
	await F.foto("armaduras_perto")
	# em movimento (as peças seguem os ossos)
	for c: Corpo in corpos:
		c.rotation.y = 0.5
		c.tocar("trotar", 0.0)
	cam.look_at_from_position(Vector3(0, 1.25, 6.2), Vector3(0, 0.95, 0))
	await F.esperar(14)
	await F.foto("armaduras_correndo")
	for c: Corpo in corpos:
		c.tocar("defender", 0.0)
	await F.esperar(14)
	await F.foto("armaduras_defendendo")
