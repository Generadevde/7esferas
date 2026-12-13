extends Node
## Objetivos: diário com ambição, campeões, reinos e legado; trabalho para o
## reino na conversa com um guarda. Usa uma cópia descartável da vila.

func rodar() -> void:
	var F := Fotografo
	await F.esperar(5)
	Projeto.abrir("fotos_objetivos")
	Relogio.restaurar({"minutos": 2 * 1440.0 + 10.0 * 60.0})
	# a região da vila passa a ser de Solária (só nesta cópia, sem gravar)
	for reg: Dictionary in Registro.todos("regioes"):
		var r2 := reg.duplicate(true)
		r2["reino"] = "SOL"
		Registro.registrar("regioes", r2, false)
	get_tree().change_scene_to_file("res://interface/jogo.tscn")
	await F.esperar(3)
	var jogo := get_tree().current_scene
	while not jogo.get("pronto"):
		await F.esperar(5)
	var mundo_j: Mundo = jogo.get("mundo")
	mundo_j.clima.previa = "limpo"
	mundo_j.clima.forcar("limpo")
	var jog: Pessoa = jogo.get("jogador")
	var soc := Sociedade.atual
	jog.ficha["ambicao_id"] = "trono"
	jog.ficha["ambicao"] = "Chegar ao trono"
	jog.ficha["renome"] = 640.0
	jog.ficha["reputacao"] = {"SOL": 52.0, "FER": 12.0}
	Objetivos.garantir_campeoes(soc)
	soc.reinos["SOL"]["comida"] = 1.0
	await F.esperar_seg(2.0)
	jogo.abrir_tela("diario")
	await F.esperar(6)
	var tela: TelaJogo = jogo.get("tela_aberta")
	for t: Node in tela.find_children("*", "TabContainer", true, false):
		(t as TabContainer).current_tab = 1
	await F.esperar(4)
	await F.foto("52_diario_objetivos")
	tela.fechar()
	await F.esperar(3)
	# um guarda do reino oferece trabalho
	var guarda: Pessoa = null
	for n: Node in get_tree().get_nodes_in_group("pessoas"):
		var p := n as Pessoa
		if p != jog and not p.eh_bicho() and p.viva():
			guarda = p
			break
	guarda.ficha["profissao"] = "guarda"
	guarda.ficha["reino"] = "SOL"
	guarda.global_position = jog.global_position + jog.frente() * 1.8
	await F.esperar_seg(1.0)
	jogo.abrir_conversa(guarda)
	await F.esperar_seg(1.5)
	var conv: TelaConversa = null
	for t2: Node in jogo.find_children("*", "TelaConversa", true, false):
		conv = t2
	conv._menu("reino")
	await F.esperar_seg(1.0)
	await F.foto("53_trabalho_para_o_reino")
	conv.fechar()
	await F.esperar(3)
	# o HUD mostra a ambição quando nenhuma missão está sendo seguida
	Missoes.rastreada_id = ""
	await F.esperar_seg(1.0)
	await F.foto("54_hud_ambicao")
