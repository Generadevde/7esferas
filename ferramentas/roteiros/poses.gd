extends Node
## Fotos de animações (lado e frente) para conferir poses feitas por código.

func rodar() -> void:
	var F := Fotografo
	var cena := Node3D.new()
	get_tree().root.add_child(cena)
	get_tree().current_scene.visible = false
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color("2a2e38")
	env.environment.ambient_light_color = Color(0.6, 0.6, 0.65)
	env.environment.ambient_light_energy = 0.8
	cena.add_child(env)
	var sol := DirectionalLight3D.new()
	sol.rotation_degrees = Vector3(-40, 30, 0)
	cena.add_child(sol)
	var chao := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(10, 10)
	chao.mesh = pm
	cena.add_child(chao)
	var anims := OS.get_environment("ANIMS").split(",")
	var corpos: Array = []
	for i in 2:
		var c := Corpo.criar({"sexo": "Male", "traje": "Ranger", "partes": ["Arms", "Legs", "Feet_Boots"], "cabelo": "Hair_SimpleParted"})
		cena.add_child(c)
		c.position = Vector3(i * 1.8 - 0.9, 0, 0)
		c.rotation.y = PI * 0.5 if i == 0 else 0.0
		corpos.append(c)
	var cam := Camera3D.new()
	cena.add_child(cam)
	cam.look_at_from_position(Vector3(0, 1.0, 3.0), Vector3(0, 0.85, 0))
	cam.current = true
	for nome in anims:
		for c: Corpo in corpos:
			c.tocar(nome, 0.0)
		var dur: float = (corpos[0] as Corpo).duracao(nome)
		for k in 4:
			var t := dur * (k + 0.5) / 4.0
			for c: Corpo in corpos:
				c.anim.seek(t, true)
				c.anim.pause()
			await F.esperar(3)
			await F.foto("%s_%d" % [nome, k])
