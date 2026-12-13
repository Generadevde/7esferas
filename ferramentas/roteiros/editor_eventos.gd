extends Node
## Fotos do editor de eventos: um evento com as seis perguntas, uma missão
## com duas saídas e o resultado do Testar.

func rodar() -> void:
	var F := Fotografo
	Projeto.abrir("fotos_editor")
	Registro.registrar("regioes", {"id": "foto_ponte", "nome": "Ponte velha", "area": [[0, 0], [60, 0], [60, 60], [0, 60]]}, false)
	Registro.registrar("missoes", {"id": "foto_missao", "titulo": "Os lobos da ponte", "descricao": "Exemplo do editor (pode apagar).",
		"resolucoes": [{"nome": "Caçar", "objetivos": [{"tipo": "derrotar", "alvo": "lobo", "qtd": 3}], "recompensa": {"ouro": 40, "xp": 30}},
			{"nome": "Espantar", "objetivos": [{"tipo": "usar_magia", "magia": ""}, {"tipo": "sobreviver", "horas": 2}], "recompensa": {"ouro": 15}}],
		"falha": {"prazo_dias": 2}}, false)
	Registro.registrar("eventos", {"id": "foto_evento", "nome": "Uivos na ponte", "ativo": true, "quando": {"gatilho": "entrar_area"},
		"onde": {"tipo": "regiao", "regiao": "foto_ponte"}, "quem": {"tipo": "jogador"},
		"condicoes": {"op": "E", "itens": [{"tipo": "hora_entre", "de": 19, "ate": 5}]},
		"acoes": [{"tipo": "mensagem", "texto": "Uivos do outro lado da ponte…"}, {"tipo": "spawn_bichos", "especie": "lobo", "quantos": 3, "hostis": true, "centro": []},
			{"tipo": "se", "condicoes": {"op": "E", "itens": [{"tipo": "nivel", "comp": "<", "valor": 3}]}, "acoes": [{"tipo": "missao", "missao": "foto_missao"}], "senao": []},
			{"tipo": "variavel", "nome": "lobos_na_ponte", "op": "+", "valor": 1}],
		"depois": {"escopo": "por_visita", "cooldown": 120}}, false)
	get_tree().change_scene_to_file("res://editores/editor.tscn")
	await F.esperar(8)
	var te: TelaEditores = get_tree().current_scene
	te._abrir("eventos")
	await F.esperar(6)
	var ed: EditorEventos = null
	for c: Node in te.find_children("*", "EditorEventos", true, false):
		ed = c
	ed.atual = "foto_evento"
	ed._montar()
	await F.esperar_seg(1.5)
	await F.foto("42_editor_eventos")
	ed._testar(true)
	await F.esperar_seg(0.5)
	var rol := ed._dir.get_parent() as ScrollContainer
	rol.scroll_vertical = 100000
	await F.esperar_seg(1.0)
	await F.foto("43_editor_eventos_teste")
	ed.secao = "missoes"
	ed.atual = "foto_missao"
	ed._montar()
	await F.esperar_seg(1.5)
	await F.foto("44_editor_missoes")
