extends Node
## Fotos do loot: bolsas no chão por raridade, a tela de saque com comparação
## e o editor de tabelas com a simulação.

func rodar() -> void:
	var F := Fotografo
	Jogo.modo_inicial = "arena"
	get_tree().change_scene_to_file("res://interface/jogo.tscn")
	await F.esperar(5)
	var jogo: Jogo = get_tree().current_scene
	while not jogo.pronto:
		await F.esperar(5)
	Relogio.restaurar({"minutos": 19.2 * 60.0})
	Relogio.escala = 0.0
	var j := jogo.jogador
	jogo.painel_arena.visible = false
	var cam := jogo.camera
	cam.arfagem = -0.25
	await F.esperar_seg(0.5)
	var frente := j.frente()
	var lado := frente.cross(Vector3.UP).normalized()
	var coisas := [["pao_rustico", 3], ["espada_ferro", 1], ["botas_cronavia", 1], ["adaga_ocular", 1], ["armadura_dragao", 1]]
	for i in coisas.size():
		var pos := j.global_position + frente * 4.5 + lado * (float(i) - 2.0) * 1.6
		ItemNoChao.criar(pos, {"itens": [{"id": coisas[i][0], "qtd": coisas[i][1]}], "ouro": 0}, jogo.mundo)
	await F.esperar_seg(1.0)
	await F.foto("70_bolsas_por_raridade")
	var bolsa := ItemNoChao.criar(j.global_position + frente * 1.2, {"ouro": 64, "itens": [{"id": "espada_orbital", "qtd": 1}, {"id": "elmo_dragao", "qtd": 1}, {"id": "elixir_lua", "qtd": 2}, {"id": "rubi", "qtd": 1}, {"id": "pao_rustico", "qtd": 3}]}, jogo.mundo)
	jogo.abrir_saque(bolsa)
	await F.esperar_seg(0.6)
	var t: TelaSaque = jogo.tela_aberta
	t._sel = 1
	t._atualizar()
	await F.esperar_seg(0.5)
	await F.foto("71_tela_de_saque")
	t.fechar()
	await F.esperar_seg(0.5)
	Projeto.abrir("fotos_vila")
	get_tree().change_scene_to_file("res://editores/editor.tscn")
	await F.esperar(8)
	var te: TelaEditores = get_tree().current_scene
	te._abrir("itens")
	await F.esperar(6)
	var ed: EditorItens = null
	for c: Node in te.find_children("*", "EditorItens", true, false):
		ed = c
	ed.secao = "loot"
	ed._montar()
	await F.esperar_seg(1.0)
	for c2: Node in te.find_children("*", "EditorLoot", true, false):
		(c2 as EditorLoot).atual = "bandido"
		(c2 as EditorLoot).ctx_bioma = "montanha"
		(c2 as EditorLoot).montar()
	await F.esperar_seg(1.5)
	await F.foto("72_editor_loot_bandido")
