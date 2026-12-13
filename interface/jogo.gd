class_name Jogo
extends Node3D
## A cena do jogo: mundo, jogador, câmera, HUD, pausa, morte e troca de pessoa.
## No modo "arena" é a arena de testes: chão plano, nada é salvo no mundo.

## O próximo modo a abrir ("jogo" ou "arena"). O menu muda isso antes de trocar de cena.
static var modo_inicial := "jogo"

var modo := "jogo"
var mundo: Mundo
var jogador: Pessoa
var camera: CameraOmbro
var controle: ControleJogador
var hud: Hud
var pausa: Control
var interface: CanvasLayer
var painel_arena: Control
var pronto := false
var _numeros := true
var carregando: TelaCarregando
var exploracao: Exploracao
var imagem_mundo: ImagemMundo
var tela_aberta: TelaJogo


var objetivos: Objetivos

func _ready() -> void:
	modo = modo_inicial
	modo_inicial = "jogo"
	interface = CanvasLayer.new()
	interface.name = "Interface"
	add_child(interface)
	carregando = TelaCarregando.new()
	interface.add_child(carregando)
	carregando.definir("Abrindo o mundo…", 0.04)
	await get_tree().process_frame
	await get_tree().process_frame
	if modo == "arena":
		Projeto.fechar()
		Missoes.limpar()
	elif not Projeto.aberto_algum():
		Projeto.garantir_principal()
		Projeto.abrir(Projeto.ID_PRINCIPAL)
	Mundo.dimensao = str((Projeto.estado.get("jogador", {}) as Dictionary).get("dimensao", "")) if modo == "jogo" else ""
	mundo = Mundo.new()
	mundo.adiar_construcoes = true
	add_child(mundo)
	if modo == "arena":
		mundo.montar(512, 99, {"colinas": 0.0, "montanhas": 0.0, "detalhe": 0.15, "base": 6.0, "costa": 0.95})
	else:
		mundo.montar()
	if modo == "jogo" and Mundo.dimensao == "" and PovoamentoInicial.pendente() and not Fotografo.ativo:
		await _povoar_mundo_novo()
	carregando.definir("Afinando os sons…", 0.17)
	await get_tree().process_frame
	Sons.preparar_todos()
	carregando.definir("Lendo o que já foi explorado…", 0.18)
	await get_tree().process_frame
	exploracao = Exploracao.new(mundo.dados.tamanho)
	if modo == "jogo":
		exploracao.carregar(Projeto.caminho("mundo/explorado.bin"))
	add_child(exploracao)
	imagem_mundo = ImagemMundo.new()
	imagem_mundo.comecar(mundo.dados)
	var f: Dictionary = Projeto.estado.get("jogador", {}) if modo == "jogo" else {}
	if f.is_empty() or str(f.get("estado", "")) == "morto":
		if Fotografo.ativo or modo == "arena":
			f = GeradorPessoas.gerar(7, {"esfera": "energia", "idade": 24.0, "sexo": "Male", "traje": "Ranger"})
			f["id"] = "jogador"
		else:
			carregando.visible = false
			var c := CriarPessoa.new()
			interface.add_child(c)
			f = await c.pronto
			f["id"] = "jogador_%d" % Time.get_unix_time_from_system()
			carregando.visible = true
	carregando.definir("Acordando as pessoas…", 0.28)
	var pos: Vector3
	if f.has("posicao"):
		var p: Array = f["posicao"]
		pos = Vector3(float(p[0]), float(p[1]), float(p[2]))
	else:
		pos = mundo.dados.ponto_inicial() if modo == "jogo" else Vector3(256, 0, 256)
		# começo pelo ofício e pela ambição, no reino da esfera (Comeco)
		if modo == "jogo" and f.has("comeco"):
			var rng_c := RandomNumberGenerator.new()
			rng_c.randomize()
			pos = Comeco.posicao(mundo, f, rng_c)
	_criar_jogador(f, pos)
	camera = CameraOmbro.new()
	camera.alvo = jogador
	add_child(camera)
	camera.global_position = pos + Vector3(0, 1.5, 0)
	camera.guinada = jogador.rotation.y
	mundo.alvo = camera
	controle = ControleJogador.new()
	controle.pessoa = jogador
	controle.camera = camera
	jogador.add_child(controle)
	hud = Hud.new()
	hud.pessoa = jogador
	hud.mundo = mundo
	hud.camera = camera
	interface.add_child(hud)
	var inter := Interacao.new()
	inter.jogo = self
	interface.add_child(inter)
	if modo == "jogo":
		mundo.populacao = Populacao.new()
		mundo.populacao.mundo = mundo
		mundo.populacao.alvo = jogador
		mundo.add_child(mundo.populacao)
		mundo.fauna = Fauna.new()
		mundo.fauna.mundo = mundo
		mundo.fauna.alvo = jogador
		mundo.add_child(mundo.fauna)
		objetivos = Objetivos.new()
		objetivos.jogador = jogador
		objetivos.mundo = mundo
		add_child(objetivos)
		var dicas := Dicas.new()
		dicas.jogo = self
		add_child(dicas)
		_preparar_ambicao()
	var trilha := TrilhaJogo.new()
	trilha.jogo = self
	add_child(trilha)
	Barramento.ouvir("dano", _numero_dano)
	Barramento.ouvir("chefe_fase", _aviso_chefe)
	Barramento.ouvir("maestria_subiu", _aviso_maestria)
	Barramento.ouvir("item_raro", _aviso_item_raro)
	Barramento.ouvir("aviso_jogador", func(d: Dictionary) -> void:
		if hud and str(d.get("texto", "")) != "":
			hud.avisar(str(d["texto"]), 2.0))
	_ouvir_luta()
	for ev: String in ["uso_interrompido", "intoxicado", "abstinencia"]:
		var nome_ev := ev
		Barramento.ouvir(ev, func(d: Dictionary) -> void:
			if hud and bool(d.get("jogador", false)):
				hud.avisar({"uso_interrompido": "Interrompido!", "intoxicado": "Você passou do limite: está intoxicado.", "abstinencia": "Seu corpo sente falta da substância."}[nome_ev], 3.0))
	if modo == "jogo":
		Projeto.coletor("jogador", func() -> Dictionary: return jogador.estado_salvo())
		Projeto.coletor("marcas_lugar", func() -> Array: return MarcaLugar.estado_todas())
		for dl: Dictionary in Projeto.estado.get("marcas_lugar", []):
			var ml := MarcaLugar.new()
			ml.dados = dl.duplicate(true)
			mundo.entidades.add_child(ml)
		Projeto.salvo.connect(_ao_salvar)
	# espera o chão para não cair
	carregando.definir("Desenhando o chão…", 0.34)
	jogador.set_physics_process(false)
	await mundo.esperar_chao(pos, 20.0, func(fr: float) -> void: carregando.definir("Desenhando o chão…", 0.34 + 0.62 * fr))
	jogador.global_position.y = mundo.altura(jogador.global_position.x, jogador.global_position.z) + 0.1
	jogador.set_physics_process(true)
	pronto = true
	carregando.terminar()
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED if not Fotografo.ativo else Input.MOUSE_MODE_VISIBLE
	if modo == "arena":
		# na arena a pessoa conhece todas as magias, para testar
		for d: Dictionary in Registro.todos("magias"):
			jogador.conjurador.aprender(str(d["id"]))
		painel_arena = PainelArena.new()
		painel_arena.set("jogo", self)
		interface.add_child(painel_arena)
		hud.avisar("Arena de testes", 2.0)
	else:
		hud.avisar(mundo.nome_lugar(jogador.global_position), 3.0)
	Eventos.ligado = modo == "jogo"
	if not Eventos.pediu_escolha.is_connected(_escolha_evento):
		Eventos.pediu_escolha.connect(_escolha_evento)
	if not Eventos.pediu_cena.is_connected(_cena_evento):
		Eventos.pediu_cena.connect(_cena_evento)
	Barramento.emitir("jogo_comecou", {"projeto": Projeto.info.get("id", ""), "modo": modo, "origem": str(jogador.ficha.get("id", ""))})


func _exit_tree() -> void:
	Eventos.ligado = false
	if Eventos.pediu_escolha.is_connected(_escolha_evento):
		Eventos.pediu_escolha.disconnect(_escolha_evento)
	if Eventos.pediu_cena.is_connected(_cena_evento):
		Eventos.pediu_cena.disconnect(_cena_evento)
	Barramento.parar("dano", _numero_dano)
	Barramento.parar("chefe_fase", _aviso_chefe)
	if imagem_mundo:
		imagem_mundo.esperar()


## Mundo novo: ergue os povoados de cada reino uma vez (PovoamentoInicial).
func _povoar_mundo_novo() -> void:
	var op: Dictionary = (Projeto.info.get("povoar_op", {}) as Dictionary).duplicate()
	op["semente"] = int(Projeto.info.get("semente", 7))
	carregando.definir("Escolhendo onde ficam os reinos…", 0.05)
	await get_tree().process_frame
	var plano := PovoamentoInicial.planejar(mundo, op)
	for i in plano.size():
		var item: Dictionary = plano[i]
		carregando.definir("Erguendo %s (%d de %d)…" % [item["nome"], i + 1, plano.size()], 0.05 + 0.11 * float(i) / maxf(1.0, plano.size()))
		await get_tree().process_frame
		var res := PovoamentoInicial.construir_um(mundo, item, int(op["semente"]) + i * 101)
		for cid: String in res["construcoes"]:
			mundo.guardar_construcao(cid)
	carregando.definir("Abrindo as estradas entre os povoados…", 0.16)
	await get_tree().process_frame
	PovoamentoInicial.estradas(mundo, plano)
	PovoamentoInicial.territorios(mundo, plano)
	Projeto.info["povoado"] = true
	Projeto.info["povoados"] = plano.map(func(p: Dictionary) -> Dictionary:
		return {"nome": p["nome"], "reino": p["reino"], "tamanho": p["tamanho"], "pos": [(p["centro"] as Vector2).x, (p["centro"] as Vector2).y]})
	Projeto.salvar_info()
	mundo.salvar()


func _ao_salvar() -> void:
	mundo.salvar()
	exploracao.salvar(Projeto.caminho("mundo/explorado.bin"))
	hud.avisar("Jogo salvo", 1.5)


func _criar_jogador(f: Dictionary, pos: Vector3) -> void:
	f["jogador"] = true
	jogador = Pessoa.new(f)
	jogador.eh_jogador = true
	jogador.mundo = mundo
	mundo.entidades.add_child(jogador)
	pos.y = mundo.altura(pos.x, pos.z) + 0.2
	jogador.global_position = pos
	if f.has("giro"):
		jogador.rotation.y = float(f["giro"])
	mundo.terreno.ancoras.append(jogador)
	mundo.natureza.ancoras.append(jogador)
	jogador.morreu.connect(_jogador_morreu)
	if exploracao:
		exploracao.alvo = jogador
	Missoes.jogador = jogador


## Cria um NPC com cérebro de luta (o mesmo corpo do jogador).
func criar_npc(f: Dictionary, pos: Vector3) -> Pessoa:
	var p := Pessoa.new(f)
	p.mundo = mundo
	mundo.entidades.add_child(p)
	pos.y = mundo.altura(pos.x, pos.z) + 0.2
	p.global_position = pos
	var ia := ControleIA.new(p)
	p.add_child(ia)
	mundo.terreno.ancoras.append(p)
	return p


func _jogador_morreu(p: Pessoa) -> void:
	if p != jogador:
		return
	var leg: Array = Objetivos.ao_morrer_jogador(p.ficha, Sociedade.atual) if Sociedade.atual else []
	var vida := Cronica.guardar_vida(p.ficha, "morte")
	vida["legado"] = leg
	controle.ativo = false
	await get_tree().create_timer(2.2).timeout
	var t := TelaMorte.new()
	t.morto = p.ficha.duplicate(true)
	t.vida = vida
	var nivel := int(p.ficha.get("nivel", 1))
	for i in 5:
		var semente := hash([p.ficha.get("id", ""), i, Relogio.dia()])
		t.candidatos.append(GeradorPessoas.gerar(semente, {"nivel": nivel}))
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	interface.add_child(t)
	t.escolheu.connect(_nova_vida.bind(p))


## Continua o jogo com outra pessoa (criada ou escolhida). A anterior fica no mundo.
func _nova_vida(f: Dictionary, perto: bool, antigo: Pessoa) -> void:
	var pos := antigo.global_position
	if perto:
		var ang := randf() * TAU
		pos += Vector3(cos(ang), 0, sin(ang)) * 12.0
	else:
		pos = mundo.dados.ponto_inicial() if modo == "jogo" else Vector3(256, 0, 256)
		if modo == "jogo" and f.has("comeco"):
			var rng_c := RandomNumberGenerator.new()
			rng_c.randomize()
			pos = Comeco.posicao(mundo, f, rng_c)
	if not f.has("id") or str(f["id"]).begins_with("p"):
		f["id"] = str(f.get("id", "jogador")) + "_j"
	controle.queue_free()
	antigo.eh_jogador = false
	antigo.morreu.disconnect(_jogador_morreu)
	_criar_jogador(f, pos)
	controle = ControleJogador.new()
	controle.pessoa = jogador
	controle.camera = camera
	jogador.add_child(controle)
	camera.alvo = jogador
	camera.braco.clear_excluded_objects()
	camera.braco.add_excluded_object(jogador.get_rid())
	if mundo.populacao:
		mundo.populacao.alvo = jogador
	if mundo.fauna:
		mundo.fauna.alvo = jogador
	hud.pessoa = jogador
	if objetivos:
		objetivos.jogador = jogador
		_preparar_ambicao()
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	Cronica.registrar("nova_vida", "%s começa a sua história." % f.get("nome", ""), [str(f["id"])], mundo.nome_lugar(pos))
	if modo == "jogo":
		Projeto.salvar_jogo()


## Ambição de vingança: quem fez o mal passa a existir no mundo.
func _preparar_ambicao() -> void:
	if jogador == null or Sociedade.atual == null:
		return
	var f: Dictionary = jogador.ficha
	if Objetivos.id_ambicao(f) == "vinganca" and str(f.get("vinganca_alvo", "")) == "":
		var gp := jogador.global_position
		f["posicao"] = [gp.x, gp.y, gp.z]
		Objetivos.criar_algoz(Sociedade.atual, f)


func _aviso_item_raro(d: Dictionary) -> void:
	if hud and bool(d.get("jogador", false)):
		var it := Inventario.item(str(d.get("item", "")))
		hud.avisar("[%s] %s" % [Raridade.nome(it), it.get("nome", "")], 3.0)


## Avisos da luta (rendição, reforço, aparo perfeito, queda da montaria).
func _ouvir_luta() -> void:
	var nome := func(id: String) -> String:
		var q := MarcasPessoa.achar_pessoa(id)
		return str(q.ficha.get("nome", "")) if q else "Alguém"
	var perto := func(d: Dictionary, raio: float) -> bool:
		return jogador != null and d.get("posicao") is Vector3 and (d["posicao"] as Vector3).distance_to(jogador.global_position) < raio
	Barramento.ouvir("pediu_rendicao", func(d: Dictionary) -> void:
		if hud and str(d.get("alvo", "")) == "jogador":
			hud.avisar("%s manda você se render. Segure %s para se render." % [nome.call(str(d.get("origem", ""))), Config.nome_tecla("rendicao")], 3.5))
	Barramento.ouvir("rendeu", func(d: Dictionary) -> void:
		# NPC que se rendeu sozinho para o jogador (o pedido do jogador já avisou)
		if hud and str(d.get("origem", "")) == "jogador" and not bool(d.get("jogador", false)) and str(d.get("pedido", "")) == "":
			hud.avisar("%s se rendeu. %s para decidir." % [nome.call(str(d.get("alvo", ""))), Config.nome_tecla("interagir")], 3.0))
	Barramento.ouvir("rendicao_aceita", func(d: Dictionary) -> void:
		if hud == null or str(d.get("alvo", "")) != "jogador":
			return
		var r := str(d.get("resultado", ""))
		var quem: String = nome.call(str(d.get("origem", "")))
		var t := "%s aceitou a sua rendição." % quem
		if r.begins_with("pagou"):
			t = "Você pagou a multa (%s de ouro) e não é mais procurado." % r.get_slice(" ", 1)
		elif r.begins_with("levaram"):
			t = "Sem ouro para a multa: os guardas levaram o que você tinha (%s). Você não é mais procurado." % r.get_slice(" ", 1)
		elif r.begins_with("levou"):
			t = "%s levou %s de ouro e deixou você ir." % [quem, r.get_slice(" ", 1)]
		hud.avisar(t, 4.0))
	Barramento.ouvir("pediu_reforco", func(d: Dictionary) -> void:
		if hud and perto.call(d, 40.0) and int(d.get("quantos", 0)) > 0:
			hud.avisar("%s chamou ajuda (%d vieram)." % [nome.call(str(d.get("origem", ""))), int(d.get("quantos", 0))], 2.5))
	Barramento.ouvir("aparo_perfeito", func(d: Dictionary) -> void:
		if hud and bool(d.get("jogador", false)):
			hud.avisar("Aparo perfeito!", 1.2))
	Barramento.ouvir("traiu", func(d: Dictionary) -> void:
		if hud and str(d.get("alvo", "")) == "jogador":
			var o := int(d.get("ouro", 0))
			hud.avisar("%s traiu você%s!" % [nome.call(str(d.get("origem", ""))), (" e levou %d de ouro" % o) if o > 0 else ""], 4.0))
	Barramento.ouvir("abandonou", func(d: Dictionary) -> void:
		if hud and str(d.get("alvo", "")) == "jogador":
			hud.avisar("%s perdeu a confiança em você e foi embora." % nome.call(str(d.get("origem", ""))), 3.5))
	Barramento.ouvir("montou", func(d: Dictionary) -> void:
		if hud and jogador and str(d.get("origem", "")) == str(jogador.ficha.get("id", "-")) and jogador.montaria is Bicho:
			var b := jogador.montaria as Bicho
			if bool((b.especie.get("montaria", {}) as Dictionary).get("voa", false)):
				hud.avisar("%s sobe · %s desce" % [Config.nome_tecla("pular"), Config.nome_tecla("esquivar")], 4.0))
	Barramento.ouvir("bicho_alerta", func(d: Dictionary) -> void:
		if hud and jogador and str(d.get("dono", "")) == str(jogador.ficha.get("id", "-")):
			var b := MarcasPessoa.achar_pessoa(str(d.get("alvo", "")))
			hud.avisar("%s rosna: tem alguém hostil por perto." % (str(b.ficha.get("nome", "")) if b else "Seu bicho"), 3.0))
	Barramento.ouvir("batalha_comecou", func(d: Dictionary) -> void:
		if hud and Sociedade.atual:
			var rs := Sociedade.atual.reinos
			hud.avisar("Os exércitos de %s e %s estão lutando perto daqui!" % [rs.get(str(d.get("a", "")), {}).get("nome", d.get("a", "")), rs.get(str(d.get("b", "")), {}).get("nome", d.get("b", ""))], 4.0))
	Barramento.ouvir("caravana_perto", func(d: Dictionary) -> void:
		if hud:
			hud.avisar("Uma caravana de %s para %s passa por aqui." % [d.get("de", ""), d.get("para", "")], 3.0))
	Barramento.ouvir("bolsao_aberto", func(d: Dictionary) -> void:
		if bool(d.get("jogador", false)) and pronto and not (tela_aberta and is_instance_valid(tela_aberta) and not tela_aberta.is_queued_for_deletion()):
			var tb := TelaBolsao.new()
			tb.jogador = jogador
			tela_aberta = tb
			interface.add_child.call_deferred(tb))
	Barramento.ouvir("copiou_poder", func(d: Dictionary) -> void:
		if hud and bool(d.get("jogador", false)):
			hud.avisar("Copiou %s por um tempo." % Registro.obter("magias", str(d.get("magia", ""))).get("nome", d.get("magia", "")), 3.0))
	Barramento.ouvir("caiu_da_montaria", func(d: Dictionary) -> void:
		if hud and jogador and str(d.get("alvo", "")) == str(jogador.ficha.get("id", "-")):
			hud.avisar("Você caiu da montaria!", 2.0))


func _aviso_maestria(d: Dictionary) -> void:
	if hud and bool(d.get("jogador", false)):
		var def := Registro.obter("magias", str(d.get("magia", "")))
		hud.avisar("Maestria em %s: nível %d" % [def.get("nome", d.get("magia", "")), int(d.get("nivel", 0))], 3.0)


func _aviso_chefe(d: Dictionary) -> void:
	if hud and jogador and d.get("posicao") is Vector3 and (d["posicao"] as Vector3).distance_to(jogador.global_position) < 80.0:
		var t := str(d.get("aviso", ""))
		hud.avisar("%s — %s" % [d.get("titulo", d.get("nome", "")), t] if t != "" else str(d.get("titulo", "")), 3.0)


func _numero_dano(d: Dictionary) -> void:
	if not _numeros or not d.has("posicao"):
		return
	var v := float(d.get("valor", 0.0))
	if v < 0.5:
		return
	var l := Label3D.new()
	l.text = str(int(roundf(v)))
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.no_depth_test = true
	l.fixed_size = true
	l.pixel_size = 0.0018
	l.font_size = 28 if v < 15 else 36
	l.outline_size = 8
	var res := str(d.get("resultado", ""))
	l.modulate = Color(1, 0.95, 0.85) if str(d.get("alvo")) != str(jogador.ficha.get("id")) else Color(1, 0.45, 0.4)
	if res == "defendido":
		l.modulate = Color(0.7, 0.75, 0.85)
	add_child(l)
	l.global_position = (d["posicao"] as Vector3) + Vector3(randf_range(-0.2, 0.2), 0.3, randf_range(-0.2, 0.2))
	var tw := l.create_tween()
	tw.set_parallel(true)
	tw.tween_property(l, "global_position:y", l.global_position.y + 0.9, 0.8).set_ease(Tween.EASE_OUT)
	tw.tween_property(l, "modulate:a", 0.0, 0.8).set_delay(0.3)
	tw.chain().tween_callback(l.queue_free)


func _unhandled_input(e: InputEvent) -> void:
	if e.is_action_pressed("pausa"):
		alternar_pausa()
	elif e.is_action_pressed("mapa"):
		abrir_tela("mapa")
	elif e.is_action_pressed("diario"):
		abrir_tela("diario")
	elif e.is_action_pressed("personagem"):
		abrir_tela("personagem")
	elif e.is_action_pressed("inventario") and pronto:
		abrir_tela("inventario")
	elif e.is_action_pressed("grimorio"):
		abrir_tela("grimorio")
	elif e.is_action_pressed("construir") and pronto and modo == "jogo":
		abrir_tela("construir")
	elif e.is_action_pressed("meditar"):
		abrir_tela("meditacao")
	elif e.is_action_pressed("editor") and pronto and modo == "jogo":
		Projeto.salvar_jogo()
		TelaEditores.voltar_para_jogo = true
		get_tree().change_scene_to_file("res://editores/editor.tscn")
	elif e.is_action_pressed("salvar_rapido") and modo == "jogo":
		Projeto.salvar_jogo()
	elif e.is_action_pressed("carregar_rapido") and modo == "jogo":
		get_tree().paused = false
		Projeto.abrir(str(Projeto.info.get("id", Projeto.ID_PRINCIPAL)))
		get_tree().reload_current_scene()


## Abre uma das telas por cima do jogo (mapa, diário, personagem). Pausa o mundo.
func abrir_comercio(npc: Pessoa) -> void:
	if tela_aberta and is_instance_valid(tela_aberta):
		tela_aberta.queue_free()
	var t := TelaComercio.new()
	t.jogador = jogador
	t.npc = npc
	tela_aberta = t
	interface.add_child.call_deferred(t)


## Atravessa para outra dimensão (ou volta ao mundo principal): salva, leva a
## mesma pessoa (identidade, inventário, laços) e remonta o mundo de lá.
func viajar_dimensao(dim: String, chegada: Vector3) -> void:
	if dim != "" and not Registro.existe("dimensoes", dim):
		hud.avisar("Essa dimensão não existe.", 2.0)
		return
	Projeto.salvar_jogo()
	jogador.ficha["dimensao"] = dim
	var e := jogador.estado_salvo()
	e["posicao"] = [chegada.x + 2.5, chegada.y + 0.5, chegada.z + 2.5]
	Projeto.estado["jogador"] = e
	Mundo.dimensao = dim
	Barramento.emitir("mudou_dimensao", {"origem": str(jogador.ficha.get("id", "")), "dimensao": dim})
	Projeto.salvar_jogo()
	get_tree().change_scene_to_file("res://interface/jogo.tscn")


## Um evento pede uma cena (câmera, faixas e texto; o controle sempre volta).
func _cena_evento(c: Dictionary) -> void:
	for velha: Node in interface.get_children():
		if velha is CenaEvento:
			(velha as CenaEvento).terminar()
	var ce := CenaEvento.new()
	ce.jogo = self
	ce.dados = c
	interface.add_child(ce)


## Um evento pergunta algo ao jogador (escolha com ramos).
func _escolha_evento(pedido: Dictionary) -> void:
	var t := TelaEscolha.new()
	t.pedido = pedido
	tela_aberta = t
	interface.add_child.call_deferred(t)


## Escolha simples (sem evento): pergunta, opções e o que fazer com a escolha.
func abrir_escolha(titulo_t: String, pergunta: String, opcoes: Array, ao_escolher: Callable) -> void:
	if not pronto or (tela_aberta and is_instance_valid(tela_aberta) and not tela_aberta.is_queued_for_deletion()):
		return
	var t := TelaEscolha.new()
	t.pedido = {"evento": {"nome": titulo_t}, "acao": {"pergunta": pergunta, "opcoes": opcoes}}
	t.ao_escolher = ao_escolher
	tela_aberta = t
	interface.add_child.call_deferred(t)


## Quem se rendeu ao jogador: deixar ir, exigir o ouro ou levar à justiça.
func decidir_rendido(p: Pessoa) -> void:
	if p == null or p.estado != "rendido":
		return
	var procurado := Sociedade.atual != null and not Sociedade.atual.procurado(p).is_empty()
	var ops: Array = ["Deixar ir", "Exigir o ouro"]
	if procurado:
		ops.append("Levar à justiça (recompensa)")
	var r: Dictionary = p.ficha.get("rendicao", {})
	var aviso := "" if bool(r.get("agressor", false)) or procurado or bool(p.ficha.get("fora_da_lei", false)) else "\nFoi você quem começou: tomar o ouro é roubo."
	abrir_escolha("Rendição", "%s se rendeu a você.%s" % [str(p.ficha.get("nome", "")), aviso], ops, func(i: int) -> void:
		if not is_instance_valid(p) or p.estado != "rendido":
			return
		if i == 0:
			Rendicao.aceitar(jogador, p, true)
			hud.avisar("Você deixou %s ir." % str(p.ficha.get("nome", "")), 2.0)
		elif i == 1:
			var ouro := Rendicao.exigir_ouro(jogador, p)
			hud.avisar("Pegou %d de ouro." % ouro if ouro > 0 else "Não tinha ouro.", 2.0)
		elif i == 2:
			var antes := Inventario.ouro(jogador.ficha)
			Rendicao.aceitar(jogador, p)
			hud.avisar("Levou %s à justiça: %d de ouro de recompensa." % [str(p.ficha.get("nome", "")), Inventario.ouro(jogador.ficha) - antes], 3.0))


func abrir_bicho(b: Bicho) -> void:
	if not pronto or (tela_aberta and is_instance_valid(tela_aberta) and not tela_aberta.is_queued_for_deletion()):
		return
	var t := TelaBicho.new()
	t.jogador = jogador
	t.bicho = b
	tela_aberta = t
	interface.add_child.call_deferred(t)


func abrir_faccao() -> void:
	if not pronto or (tela_aberta and is_instance_valid(tela_aberta) and not tela_aberta.is_queued_for_deletion()):
		return
	var t := TelaFaccao.new()
	t.jogador = jogador
	tela_aberta = t
	interface.add_child.call_deferred(t)


func abrir_craft(funcao: String, estacao: Node3D = null) -> void:
	if not pronto or (tela_aberta and is_instance_valid(tela_aberta)):
		return
	var t := TelaCraft.new()
	t.jogador = jogador
	t.funcao = funcao
	t.estacao = estacao
	tela_aberta = t
	interface.add_child.call_deferred(t)


func abrir_saque(bolsa: ItemNoChao) -> void:
	if not pronto or (tela_aberta and is_instance_valid(tela_aberta)) or bolsa == null:
		return
	var t := TelaSaque.new()
	t.jogador = jogador
	t.bolsa = bolsa
	tela_aberta = t
	interface.add_child.call_deferred(t)


func abrir_conversa(npc: Pessoa) -> void:
	if not pronto or (tela_aberta and is_instance_valid(tela_aberta)) or not jogador.viva() or npc == null:
		return
	var t := TelaConversa.new()
	t.jogador = jogador
	t.npc = npc
	tela_aberta = t
	interface.add_child.call_deferred(t)


func abrir_tela(tipo: String) -> void:
	if not pronto or (tela_aberta and is_instance_valid(tela_aberta)) or (pausa and is_instance_valid(pausa)):
		return
	if not jogador.viva():
		return
	var t: TelaJogo
	match tipo:
		"mapa":
			var m := TelaMapa.new()
			m.mundo = mundo
			m.jogador = jogador
			m.exploracao = exploracao
			m.imagem_mundo = imagem_mundo
			t = m
		"diario":
			var d := TelaDiario.new()
			d.jogador = jogador
			t = d
		"personagem":
			var p := TelaPersonagem.new()
			p.jogador = jogador
			t = p
		"meditacao":
			if jogador.estado != "normal" or not jogador.is_on_floor() or jogador.em_combate > 0.0:
				hud.avisar("Não dá para meditar agora", 1.5)
				return
			var md := TelaMeditacao.new()
			md.jogador = jogador
			t = md
		"inventario":
			var iv := TelaInventario.new()
			iv.jogador = jogador
			t = iv
		"construir":
			if jogador.em_combate > 0.0:
				hud.avisar("Não dá para construir lutando", 1.5)
				return
			var tc := TelaConstruir.new()
			tc.jogador = jogador
			tc.ao_escolher = _comecar_colocar
			t = tc
		"grimorio":
			var g := TelaGrimorio.new()
			g.jogador = jogador
			g.arena = modo == "arena"
			t = g
		_:
			return
	get_viewport().set_input_as_handled()
	tela_aberta = t
	interface.add_child.call_deferred(t)


# ---------------------------------------------------------------- construir jogando

var _colocar_pref := ""
var _colocar_giro := 0.0
var _fantasma: Node3D
var _mat_ok: ShaderMaterial
var _mat_ruim: ShaderMaterial
var _colocar_ok := ""


func _comecar_colocar(pid: String) -> void:
	_parar_colocar()
	_colocar_pref = pid
	_colocar_giro = jogador.rotation_degrees.y + 180.0
	if _mat_ok == null:
		_mat_ok = ShaderMaterial.new()
		_mat_ok.shader = load("res://construcoes/fantasma.gdshader")
		_mat_ruim = ShaderMaterial.new()
		_mat_ruim.shader = _mat_ok.shader
		_mat_ruim.set_shader_parameter("cor", Color(1.0, 0.3, 0.25))
	_fantasma = Node3D.new()
	mundo.add_child(_fantasma)
	for pd: Dictionary in Registro.obter("prefabs", pid).get("pecas", []):
		if not Registro.existe("modulos", str(pd.get("m", ""))):
			continue
		var mod := Registro.obter("modulos", str(pd["m"]))
		var mi := MeshInstance3D.new()
		mi.mesh = FormaPeca.malha(mod, str(pd.get("mat", "")) if str(pd.get("mat", "")) != "" else str(mod.get("material", "madeira")))
		mi.material_override = _mat_ok
		mi.transform = Construcao.transform_peca(pd)
		_fantasma.add_child(mi)
	hud.avisar("Roda do mouse gira · clique põe · botão direito desiste", 3.0)


func _parar_colocar() -> void:
	_colocar_pref = ""
	if _fantasma and is_instance_valid(_fantasma):
		_fantasma.queue_free()
	_fantasma = null


func _ponto_colocar() -> Vector3:
	var p := jogador.global_position + jogador.frente() * 9.0
	p.y = mundo.altura(p.x, p.z)
	return p


func _process(_dt: float) -> void:
	_process_colocar()


func _process_colocar() -> void:
	if _colocar_pref == "" or _fantasma == null:
		return
	var p := _ponto_colocar()
	var pref := Registro.obter("prefabs", _colocar_pref)
	_colocar_ok = Obra.lugar_ok(mundo, pref, p, _colocar_giro)
	_fantasma.global_transform = Construcao.transform_base_de({"pos": [p.x, p.y, p.z], "r": _colocar_giro})
	for mi: Node in _fantasma.get_children():
		(mi as MeshInstance3D).material_override = _mat_ok if _colocar_ok == "" else _mat_ruim


func _input(e: InputEvent) -> void:
	if _colocar_pref == "":
		return
	if e is InputEventMouseButton and (e as InputEventMouseButton).pressed:
		var b := e as InputEventMouseButton
		if b.button_index == MOUSE_BUTTON_WHEEL_UP:
			_colocar_giro += 15.0
		elif b.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_colocar_giro -= 15.0
		elif b.button_index == MOUSE_BUTTON_RIGHT:
			_parar_colocar()
			hud.avisar("Desistiu de construir", 1.5)
		elif b.button_index == MOUSE_BUTTON_LEFT:
			if _colocar_ok != "":
				hud.avisar(_colocar_ok, 2.5)
			else:
				var p := _ponto_colocar()
				Obra.comecar(mundo, Registro.obter("prefabs", _colocar_pref), p, _colocar_giro, jogador.ficha)
				hud.avisar("Obra começada. Vá até ela e trabalhe com %s." % Config.nome_tecla("interagir"), 3.0)
				_parar_colocar()
		get_viewport().set_input_as_handled()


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
	if modo == "jogo":
		Projeto.salvar_jogo()
	get_tree().paused = false
	Engine.time_scale = 1.0
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	get_tree().change_scene_to_file("res://interface/menu_principal.tscn")
