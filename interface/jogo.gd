extends Node3D
## A cena do jogo: mundo, jogador, câmera, HUD e menu de pausa.

var mundo: Mundo
var jogador: Pessoa
var camera: CameraOmbro
var controle: ControleJogador
var hud: Hud
var pausa: Control
var interface: CanvasLayer
var pronto := false


func _ready() -> void:
	if not Projeto.aberto_algum():
		Projeto.garantir_principal()
		Projeto.abrir(Projeto.ID_PRINCIPAL)
	mundo = Mundo.new()
	add_child(mundo)
	mundo.montar()
	var f: Dictionary = Projeto.estado.get("jogador", {})
	if f.is_empty():
		f = Pessoa.ficha_padrao()
		f["id"] = "jogador"
		f["nome"] = "Jogador"
	jogador = Pessoa.new(f)
	jogador.eh_jogador = true
	jogador.mundo = mundo
	mundo.entidades.add_child(jogador)
	var pos: Vector3
	if f.has("posicao"):
		var p: Array = f["posicao"]
		pos = Vector3(float(p[0]), float(p[1]), float(p[2]))
		jogador.rotation.y = float(f.get("giro", 0.0))
	else:
		pos = mundo.dados.ponto_inicial()
	pos.y = mundo.altura(pos.x, pos.z) + 0.2
	jogador.global_position = pos
	camera = CameraOmbro.new()
	camera.alvo = jogador
	add_child(camera)
	camera.global_position = pos + Vector3(0, 1.5, 0)
	camera.guinada = jogador.rotation.y
	mundo.alvo = camera
	mundo.terreno.ancoras.append(jogador)
	mundo.natureza.ancoras.append(jogador)
	controle = ControleJogador.new()
	controle.pessoa = jogador
	controle.camera = camera
	jogador.add_child(controle)
	interface = CanvasLayer.new()
	interface.name = "Interface"
	add_child(interface)
	hud = Hud.new()
	hud.pessoa = jogador
	hud.mundo = mundo
	interface.add_child(hud)
	Projeto.coletor("jogador", jogador.estado_salvo)
	Projeto.salvo.connect(func() -> void:
		mundo.salvar()
		hud.avisar("Jogo salvo", 1.5))
	# espera o chão para não cair
	jogador.set_physics_process(false)
	await mundo.esperar_chao(pos)
	jogador.global_position.y = mundo.altura(pos.x, pos.z) + 0.1
	jogador.set_physics_process(true)
	pronto = true
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED if not Fotografo.ativo else Input.MOUSE_MODE_VISIBLE
	hud.avisar(mundo.nome_lugar(jogador.global_position), 3.0)
	Barramento.emitir("jogo_comecou", {"projeto": Projeto.info.get("id", "")})


func _unhandled_input(e: InputEvent) -> void:
	if e.is_action_pressed("pausa"):
		alternar_pausa()
	elif e.is_action_pressed("salvar_rapido"):
		Projeto.salvar_jogo()
	elif e.is_action_pressed("carregar_rapido"):
		get_tree().paused = false
		Projeto.abrir(str(Projeto.info.get("id", Projeto.ID_PRINCIPAL)))
		get_tree().reload_current_scene()


func alternar_pausa() -> void:
	if pausa and is_instance_valid(pausa):
		pausa.queue_free()
		pausa = null
		get_tree().paused = false
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		return
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	pausa = MenuPausa.new()
	pausa.jogo = self
	interface.add_child(pausa)


func sair_para_menu() -> void:
	Projeto.salvar_jogo()
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	get_tree().change_scene_to_file("res://interface/menu_principal.tscn")
