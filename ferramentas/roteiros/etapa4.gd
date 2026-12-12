extends Node
## Fotos da etapa 4: marcas, tempo, portal, invocação, medo, gravidade,
## ambiente e a tela de meditação. PARTE=<nome> tira só uma parte.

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
	Relogio.restaurar({"minutos": 15.0 * 60.0})
	Relogio.escala = 0.0
	j = jogo.jogador
	cam = jogo.camera
	jogo.painel_arena.visible = false
	j.conjurador.livre = true
	j.rotation.y = 0.0
	cam.guinada = 0.5
	cam.arfagem = -0.15
	await F.esperar_seg(0.6)
	var parte := OS.get_environment("PARTE")
	if parte == "" or parte == "marcas":
		await _marcas()
	if parte == "" or parte == "tempo":
		await _tempo()
	if parte == "" or parte == "invocar":
		await _invocar()
	if parte == "" or parte == "espaco":
		await _espaco()
	if parte == "" or parte == "meditar":
		await _meditar()


func _npc(seed: int, pos: Vector3, hostil := true, esfera := "materia") -> Pessoa:
	var f := GeradorPessoas.gerar(seed, {"nivel": 2, "idade": 30.0, "esfera": esfera})
	if hostil:
		f["hostis"] = ["jogador"]
	var p := jogo.criar_npc(f, pos)
	for c: Node in p.get_children():
		if c is ControleIA:
			(c as ControleIA).ativo = false
	p.rotation.y = PI
	return p


func _marcas() -> void:
	var aliado := _npc(31, j.global_position + Vector3(2.5, 0, -3), false, "vida")
	aliado.rotation.y = 0.0
	j.conjurador.usar("marca_de_elite", aliado.global_position + Vector3(0, 1, 0), aliado)
	await F.esperar_seg(1.3)
	j.conjurador.recargas.clear()
	j.sair_acao()
	j.conjurador.usar("marca_do_dragao", j.global_position + Vector3(0, 1, -5))
	await F.esperar_seg(0.8)
	j.conjurador.recargas.clear()
	j.conjurador.usar("marca_do_guardiao", j.global_position + Vector3(0, 1, -5))
	await F.esperar_seg(1.2)
	cam.guinada = 2.6
	cam.arfagem = -0.25
	await F.esperar_seg(0.6)
	await F.foto("01_marcas")
	aliado.queue_free()
	cam.guinada = 0.5
	cam.arfagem = -0.15
	await F.esperar_seg(0.5)


func _tempo() -> void:
	var ini := _npc(41, j.global_position + Vector3(0, 0, -10))
	var ini2 := _npc(42, j.global_position + Vector3(3, 0, -12))
	ini2.conjurador.livre = true
	ini2.conjurador.aprender("bola_de_fogo")
	ini2.conjurador.usar("bola_de_fogo", j.global_position + Vector3(0, 1, 0), j)
	await F.esperar_seg(0.6)
	j.conjurador.usar("prisao_temporal", ini.global_position + Vector3(0, 1, -1), ini)
	await F.esperar_seg(0.6)
	await F.foto("02_prisao_temporal")
	await F.esperar_seg(4.0)
	ini.queue_free()
	ini2.queue_free()
	Relogio.locais.clear()
	await F.esperar_seg(0.4)


func _invocar() -> void:
	var ini := _npc(51, j.global_position + Vector3(0, 0, -12))
	for c: Node in ini.get_children():
		if c is ControleIA:
			(c as ControleIA).ativo = true
	j.conjurador.usar("guardiao_ancestral", j.global_position + Vector3(0, 1, -5))
	await F.esperar_seg(1.6)
	j.conjurador.usar("copia_ilusoria", j.global_position + Vector3(0, 1, -5))
	await F.esperar_seg(1.2)
	await F.foto("03_guardiao_e_ilusoes")
	j.conjurador.usar("sussurro_do_medo", j.global_position + Vector3(0, 1, -5))
	await F.esperar_seg(0.5)
	await F.foto("04_sussurro_do_medo")
	await F.esperar_seg(1.5)
	await F.foto("05_inimigo_com_medo")
	ini.queue_free()
	j.conjurador.cancelar()
	await F.esperar_seg(0.5)


func _espaco() -> void:
	var ini := _npc(61, j.global_position + Vector3(0, 0, -12))
	j.conjurador.usar("portal_gemeo", j.global_position + Vector3(6, 0, -14))
	await F.esperar_seg(0.8)
	await F.foto("06_portal_gemeo")
	j.conjurador.usar("gravidade_invertida", ini.global_position + Vector3(0, 1, 0), ini)
	await F.esperar_seg(1.4)
	await F.foto("07_gravidade_invertida")
	await F.esperar_seg(2.5)
	j.conjurador.usar("eclipse_negro", j.global_position + Vector3(0, 1, -5))
	await F.esperar_seg(1.6)
	await F.foto("08_eclipse_negro")
	ini.queue_free()


func _meditar() -> void:
	jogo.abrir_tela("meditacao")
	await F.esperar(6)
	var t: TelaMeditacao = jogo.get("tela_aberta")
	t._seq = ["condensar", "lancar", "onda"]
	t._tentar()
	t._seq = ["condensar", "lancar", "explodir"]
	t._tentar()
	await F.esperar(4)
	await F.foto("09_meditacao")
