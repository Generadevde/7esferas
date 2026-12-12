extends Node
## Fotos da magia na arena: Esfera Cinérgica (carregar, lançar, explodir,
## cratera), Olho da Marquesa, Espadas do Sentinela, choque de feixes,
## Buraco Negro, Chuva de Meteoros e explosão à noite.
## Use MAGIA_SO=<nome> para tirar só uma parte.

var F: Node
var jogo: Jogo
var j: Pessoa
var cam: CameraOmbro
var painel: PainelArena


func rodar() -> void:
	F = Fotografo
	Jogo.modo_inicial = "arena"
	get_tree().change_scene_to_file("res://interface/jogo.tscn")
	await F.esperar(5)
	jogo = get_tree().current_scene
	while not jogo.pronto:
		await F.esperar(5)
	Relogio.restaurar({"minutos": 10.5 * 60.0})
	Relogio.escala = 0.0
	j = jogo.jogador
	cam = jogo.camera
	painel = jogo.painel_arena
	painel.visible = false
	j.conjurador.livre = true
	j.rotation.y = 0.0
	cam.guinada = 0.35
	cam.arfagem = -0.12
	await F.esperar_seg(0.8)
	var so := OS.get_environment("MAGIA_SO")
	if so == "" or so == "cinergica":
		await _cinergica()
	if so == "" or so == "marquesa":
		await _marquesa()
	if so == "" or so == "espadas":
		await _espadas()
	if so == "" or so == "choque":
		await _choque()
	if so == "" or so == "buraco":
		await _buraco()
	if so == "" or so == "meteoros":
		await _meteoros()
	if so == "" or so == "noite":
		await _noite()


func _bonecos(qtd: int, dist: float, abertura := 6.0) -> Array:
	var r: Array = []
	for i in qtd:
		var b := Boneco.new()
		jogo.mundo.entidades.add_child(b)
		var x := (i - (qtd - 1) * 0.5) * abertura / maxf(1.0, qtd - 1.0) if qtd > 1 else 0.0
		var p := j.global_position + Vector3(x, 0, -dist - absf(x) * 0.3)
		p.y = jogo.mundo.altura(p.x, p.z)
		b.global_position = p
		r.append(b)
	return r


func _tirar(lista: Array) -> void:
	for n: Node in lista:
		if is_instance_valid(n):
			n.queue_free()


func _cinergica() -> void:
	var alvos := _bonecos(1, 14.0)
	var b: Node3D = alvos[0]
	var mira := b.global_position + Vector3(0, 1.0, 0)
	j.conjurador.usar("esfera_cinergica", mira, b, func() -> Vector3: return mira)
	await F.esperar_seg(1.1)
	await F.foto("01_cinergica_condensar")
	await F.esperar_seg(0.6)
	await F.foto("02_cinergica_carregada")
	j.conjurador.soltar()
	await F.esperar_seg(0.35)
	await F.foto("03_cinergica_lancar")
	await F.esperar_seg(0.33)
	await F.foto("04_cinergica_explosao")
	await F.esperar_seg(0.25)
	await F.foto("05_cinergica_onda")
	await F.esperar_seg(2.2)
	await F.foto("06_cinergica_cratera")
	_tirar(alvos)
	await F.esperar_seg(1.0)


func _marquesa() -> void:
	var alvos := _bonecos(3, 16.0, 4.0)
	var mira := (alvos[1] as Node3D).global_position + Vector3(0, 1.0, 0)
	j.conjurador.usar("olho_da_marquesa", mira, alvos[1], func() -> Vector3: return mira)
	await F.esperar_seg(0.6)
	await F.foto("07_marquesa_olhos")
	await F.esperar_seg(0.9)
	await F.foto("08_marquesa_feixe")
	cam.guinada = 1.2
	await F.esperar_seg(0.4)
	await F.foto("09_marquesa_lado")
	await F.esperar_seg(3.0)
	cam.guinada = 0.35
	_tirar(alvos)
	await F.esperar_seg(0.5)


func _espadas() -> void:
	var alvos := _bonecos(3, 9.0, 7.0)
	j.conjurador.usar("espadas_do_sentinela", j.global_position + Vector3(0, 1, -5), null)
	await F.esperar_seg(0.9)
	await F.foto("10_espadas_orbita")
	await F.esperar_seg(1.4)
	await F.foto("11_espadas_atacando")
	await F.esperar_seg(1.0)
	await F.foto("12_espadas_atacando_2")
	j.conjurador.cancelar()
	_tirar(alvos)
	await F.esperar_seg(1.0)


func _choque() -> void:
	var f := GeradorPessoas.gerar(77, {"nivel": 5, "idade": 30.0, "esfera": "energia", "sexo": "Female"})
	f["magias"] = ["olho_do_sol"]
	var ini := jogo.criar_npc(f, j.global_position + Vector3(0, 0, -18))
	for c: Node in ini.get_children():
		if c is ControleIA:
			(c as ControleIA).ativo = false
	ini.rotation.y = PI
	ini.conjurador.livre = true
	await F.esperar_seg(0.6)
	var mira_j := ini.global_position + Vector3(0, 1.3, 0)
	var mira_i := j.global_position + Vector3(0, 1.3, 0)
	j.conjurador.usar("olho_da_marquesa", mira_j, ini, func() -> Vector3: return mira_j)
	await F.esperar_seg(0.85)
	ini.conjurador.usar("olho_do_sol", mira_i, j, func() -> Vector3: return mira_i)
	cam.guinada = 1.45
	cam.arfagem = -0.22
	cam.distancia = 9.0
	await F.esperar_seg(0.6)
	await F.foto("13_choque_feixes")
	await F.esperar_seg(0.8)
	await F.foto("14_choque_feixes_2")
	await F.esperar_seg(3.0)
	ini.queue_free()
	cam.distancia = 2.9
	cam.guinada = 0.35
	cam.arfagem = -0.12
	await F.esperar_seg(0.5)


func _buraco() -> void:
	var alvos := _bonecos(3, 12.0, 6.0)
	var f := GeradorPessoas.gerar(91, {"nivel": 1, "idade": 25.0})
	var npc := jogo.criar_npc(f, j.global_position + Vector3(3, 0, -11))
	for c: Node in npc.get_children():
		if c is ControleIA:
			(c as ControleIA).ativo = false
	var mira := j.global_position + Vector3(0, 1.6, -12)
	j.conjurador.usar("buraco_negro", mira, null, func() -> Vector3: return mira)
	await F.esperar_seg(1.8)
	await F.foto("15_buraco_negro")
	await F.esperar_seg(1.6)
	await F.foto("16_buraco_negro_puxando")
	await F.esperar_seg(2.0)
	await F.foto("17_buraco_negro_colapso")
	_tirar(alvos)
	if is_instance_valid(npc):
		npc.queue_free()
	await F.esperar_seg(1.0)


func _meteoros() -> void:
	var mira := j.global_position + Vector3(0, 0.5, -22)
	cam.arfagem = -0.05
	j.conjurador.usar("chuva_de_meteoros", mira, null, func() -> Vector3: return mira)
	await F.esperar_seg(0.45)
	await F.foto("18_meteoros_caindo")
	await F.esperar_seg(0.55)
	await F.foto("19_meteoros_impacto")
	await F.esperar_seg(2.5)
	await F.foto("20_meteoros_crateras")
	cam.arfagem = -0.12


func _noite() -> void:
	Relogio.restaurar({"minutos": 21.5 * 60.0})
	Relogio.escala = 0.0
	await F.esperar_seg(0.5)
	var mira := j.global_position + Vector3(4, 1.0, -16)
	j.conjurador.usar("bola_de_fogo", mira, null, func() -> Vector3: return mira)
	await F.esperar_seg(0.45)
	await F.foto("21_noite_bola_de_fogo")
	await F.esperar_seg(0.55)
	await F.foto("22_noite_explosao")
