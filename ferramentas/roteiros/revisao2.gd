extends Node
## Revisão 2 (experiência): o que o jogador e o criador veem — menu, criar
## pessoa, configurações, pausa, diário, editor Sistema e editor de bichos.

func rodar() -> void:
	var F := Fotografo
	await F.esperar(12)
	await F.foto("r2_01_menu")
	# configurações (pelo menu)
	var cfg := TelaConfig.new()
	get_tree().current_scene.add_child(cfg)
	await F.esperar(4)
	for t: Node in cfg.find_children("*", "TabContainer", true, false):
		(t as TabContainer).current_tab = 1
	await F.esperar(3)
	await F.foto("r2_02_config_graficos")
	for t2: Node in cfg.find_children("*", "TabContainer", true, false):
		(t2 as TabContainer).current_tab = 3
	await F.esperar(3)
	await F.foto("r2_03_config_acessibilidade")
	cfg.queue_free()
	await F.esperar(2)
	# criar pessoa
	var cp := CriarPessoa.new()
	get_tree().current_scene.add_child(cp)
	await F.esperar(10)
	await F.foto("r2_04_criar_pessoa")
	cp.queue_free()
	await F.esperar(2)
	# editores: Sistema (conferir) e bichos (poderes e chefe)
	Projeto.abrir("fotos_editor")
	get_tree().change_scene_to_file("res://editores/editor.tscn")
	await F.esperar(10)
	var tela: Node = get_tree().current_scene
	tela.call("_abrir", "sistema")
	await F.esperar(4)
	for s: Node in tela.find_children("*", "EditorSistema", true, false):
		(s as EditorSistema)._conferir()
	await F.esperar(3)
	await F.foto("r2_05_editor_sistema")
	tela.call("_abrir", "pessoas")
	await F.esperar(5)
	var ep: EditorPessoas = null
	for e: Node in tela.find_children("*", "EditorPessoas", true, false):
		ep = e
	ep.secao = "bichos"
	ep._montar()
	await F.esperar(6)
	var eb: EditorBichos = null
	for e2: Node in tela.find_children("*", "EditorBichos", true, false):
		eb = e2
	if eb:
		eb.atual = "dragao_de_tempestade"
		eb.grupo = "Poderes e chefe"
		eb._montar_lista()
		eb._previa()
		eb._montar_dir()
	await F.esperar(10)
	await F.foto("r2_06_editor_chefe")
