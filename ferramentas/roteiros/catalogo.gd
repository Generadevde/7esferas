extends Node
## Fotos de poderes novos do catálogo na arena. CATALOGO="id:segundos,id:segundos…"

var F: Node
var jogo: Jogo
var j: Pessoa
var cam: CameraOmbro


func rodar() -> void:
	F = Fotografo
	Jogo.modo_inicial = "arena"
	get_tree().change_scene_to_file("res://interface/jogo.tscn")
	await F.esperar(5)
	jogo = get_tree().current_scene
	while not jogo.pronto:
		await F.esperar(5)
	Relogio.restaurar({"minutos": 16.5 * 60.0})
	Relogio.escala = 0.0
	j = jogo.jogador
	cam = jogo.camera
	jogo.painel_arena.visible = false
	j.conjurador.livre = true
	j.rotation.y = 0.0
	cam.guinada = 0.45
	cam.arfagem = -0.16
	cam.distancia = 6.5
	await F.esperar_seg(0.8)
	var lista := OS.get_environment("CATALOGO").split(",")
	var n := 55
	for item: String in lista:
		var par := item.split(":")
		var id := par[0]
		var seg := float(par[1]) if par.size() > 1 else 1.2
		var alvos: Array = []
		for i in 3:
			var b := Boneco.new()
			jogo.mundo.entidades.add_child(b)
			var p := j.global_position + Vector3((i - 1) * 3.0, 0, -10.0 - absf(i - 1.0))
			p.y = jogo.mundo.altura(p.x, p.z)
			b.global_position = p
			alvos.append(b)
		var mira := (alvos[1] as Node3D).global_position + Vector3(0, 1.0, 0)
		j.atributos.energia = j.atributos.valor("energia_max")
		j.conjurador.recargas.clear()
		j.conjurador.usar(id, mira, alvos[1], func() -> Vector3: return mira)
		await F.esperar_seg(seg)
		await F.foto("%d_%s" % [n, id])
		n += 1
		await F.esperar_seg(4.0)
		for b2: Node in alvos:
			if is_instance_valid(b2):
				b2.queue_free()
		for c: Node in jogo.mundo.entidades.get_children():
			if c is Pessoa and str((c as Pessoa).ficha.get("aliado_de", "")) != "":
				c.queue_free()
		await F.esperar_seg(1.0)
