extends Node
## Bichos lado a lado num estúdio (FOCO=ids). FANTASTICOS=1: os 12 fantásticos.

func rodar() -> void:
	var F := Fotografo
	var cena := Node3D.new()
	get_tree().root.add_child(cena)
	get_tree().current_scene.visible = false
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color("9fb8cc")
	env.environment.ambient_light_color = Color(0.75, 0.78, 0.85)
	env.environment.ambient_light_energy = 0.7
	env.environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	cena.add_child(env)
	var sol := DirectionalLight3D.new()
	sol.rotation_degrees = Vector3(-50, 35, 0)
	sol.shadow_enabled = true
	cena.add_child(sol)
	var chao := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(40, 40)
	chao.mesh = pm
	var mc := StandardMaterial3D.new()
	mc.albedo_color = Color("6f8a4a")
	chao.material_override = mc
	cena.add_child(chao)
	var ids := ["galinha", "gato", "aguia", "cao", "porco", "ovelha", "cabra", "lobo", "burro", "vaca", "cavalo", "urso"]
	var foco := OS.get_environment("FOCO")
	if foco != "":
		ids = Array(foco.split(","))
	var rng := RandomNumberGenerator.new()
	rng.seed = int(OS.get_environment("SEMENTE")) if OS.get_environment("SEMENTE") != "" else 3
	var corpos: Array = []
	var x := -7.0
	for i in ids.size():
		var esp := Registro.obter("especies", ids[i])
		var f := Bicho.nova_ficha(ids[i], rng)
		var c := CorpoBicho.criar_bicho(esp, f)
		cena.add_child(c)
		var fila := 0 if i < 6 else 1
		if i == 6:
			x = -8.0
		c.position = Vector3(x + c.comprimento * 0.5, 0, -fila * 3.2)
		x += c.comprimento + 0.7
		c.rotation.y = PI * 0.5
		corpos.append(c)
	if OS.get_environment("FANTASTICOS") != "":
		# os grandes atrás, mais espaçados
		var xs := [-9.0, -9.0]
		for i2 in corpos.size():
			var c3: CorpoBicho = corpos[i2]
			var fila2 := 0 if i2 < 6 else 1
			c3.position = Vector3(xs[fila2] + c3.comprimento * 0.5, 0, -fila2 * 7.0)
			xs[fila2] += c3.comprimento + (0.9 if fila2 == 0 else 1.6)
	var cam := Camera3D.new()
	cena.add_child(cam)
	cam.fov = 40
	cam.look_at_from_position(Vector3(-1.0, 4.2, 9.5), Vector3(-1.0, 0.6, -1.6))
	if foco != "" and OS.get_environment("FANTASTICOS") == "":
		cam.look_at_from_position(Vector3(-6.0, 1.3, 2.2), Vector3(-6.4, 0.25, 0.0))
	elif OS.get_environment("FANTASTICOS") != "":
		cam.look_at_from_position(Vector3(2.0, 7.5, 17.0), Vector3(2.0, 1.0, -3.0))
	cam.current = true
	var poses := OS.get_environment("POSES") if OS.get_environment("POSES") != "" else "parado:0.3,andar:0.3,correr:0.55,comer:0.5,deitado:0.5,morrer:1.0,morder:0.6,voar:0.25"
	for txt: String in poses.split(","):
		var par := [txt.get_slice(":", 0), float(txt.get_slice(":", 1))]
		for c2: CorpoBicho in corpos:
			c2.tocar(str(par[0]), 0.0, 1.0, true)
			c2.anim.seek(c2.anim.current_animation_length * float(par[1]), true)
			c2.anim.pause()
		await F.esperar(3)
		await F.foto("bichos_%s" % par[0])
