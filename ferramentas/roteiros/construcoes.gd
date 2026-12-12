extends Node
## Fotos da etapa 6: vila de prefabs com muro e torres, interior, fogo e
## desabamento. PARTE=a|b.

func rodar() -> void:
	var F := Fotografo
	var parte := OS.get_environment("PARTE")
	if Projeto.existe("fotos_construcao") and parte in ["", "a"]:
		Projeto.remover("fotos_construcao")
	if not Projeto.existe("fotos_construcao"):
		Projeto.criar("Fotos da construção", 4096, 7, "fotos_construcao")
	Projeto.abrir("fotos_construcao")
	get_tree().change_scene_to_file("res://editores/editor.tscn")
	await F.esperar(8)
	var tela: TelaEditores = get_tree().current_scene
	tela._abrir("mundo")
	await F.esperar(10)
	var ed: EditorMundo = null
	for c: Node in tela.find_children("*", "EditorMundo", true, false):
		ed = c
	Relogio.restaurar({"minutos": 15.5 * 60.0})
	Relogio.escala = 0.0
	ed.mundo.clima.previa = "limpo"
	ed.mundo.clima.forcar("limpo")
	ed.mundo.clima.intensidade = 0.0
	var pivo := ed.cam.get_parent() as Node3D
	var c0 := ed.mundo.dados.ponto_inicial()
	var cs := ed._cons
	if parte in ["", "a"]:
		# aplaina o lugar da vila
		ed._escolher("nivelar")
		ed.raio = 34.0
		ed.forca = 8.0
		ed.queda = 0.6
		ed._mira = c0
		ed._alvo_h = c0.y
		ed._pintando = true
		ed._registro = {}
		for i in 30:
			ed._pincelar(0.1)
		ed._pintando = false
		ed._escolher("prefab")
		var lugares := [["casa", "", Vector3(-12, 0, -8), 0.0], ["casa_grande", "Pedra e telha", Vector3(6, 0, -12), 0.0],
			["taverna", "", Vector3(-6, 0, 10), 180.0], ["cabana", "Madeira escura", Vector3(14, 0, 6), 270.0],
			["torre_madeira", "", Vector3(22, 0, -4), 0.0], ["oficina", "", Vector3(-22, 0, 4), 90.0], ["templo", "", Vector3(4, 0, 26), 180.0]]
		for l: Array in lugares:
			var p: Vector3 = c0 + (l[2] as Vector3)
			p.y = ed.mundo.altura(p.x, p.z)
			cs.por_prefab(str(l[0]), str(l[1]), p, float(l[3]))
		# muro com torres e portão
		ed._escolher("muralha")
		cs.linha_mod = "muro_ameia"
		cs.torre_cada = 26.0
		cs.portao = true
		var pts: Array = []
		for q: Vector3 in [Vector3(-34, 0, 40), Vector3(-34, 0, -30), Vector3(34, 0, -30), Vector3(34, 0, 40)]:
			var w := c0 + q
			pts.append(Vector3(w.x, ed.mundo.altura(w.x, w.z), w.z))
		cs.criar_linha(pts)
		ed._escolher("muralha")
		cs.linha_mod = "cerca"
		cs.torre_cada = 0.0
		cs.portao = false
		var pc: Array = []
		for q2: Vector3 in [Vector3(-30, 0, 30), Vector3(-18, 0, 30), Vector3(-18, 0, 20)]:
			var w2 := c0 + q2
			pc.append(Vector3(w2.x, ed.mundo.altura(w2.x, w2.z), w2.z))
		cs.criar_linha(pc)
		ed._escolher("elevar")
		ed.raio = 0.5
		pivo.global_position = c0 + Vector3(-38, 34, 52)
		ed._guinada = -0.62
		ed._arfagem = -0.5
		await F.esperar_seg(10.0)
		await F.foto("10_vila")
		# dentro da taverna
		var tv: Construcao = null
		for n: Node in get_tree().get_nodes_in_group("construcoes"):
			if str((n as Construcao).def.get("prefab", "")) == "taverna":
				tv = n
		var lar: Vector3 = tv.global_position
		for pl: Variant in tv.pecas:
			if pl != null and (pl as PecaConstrucao).modulo["id"] == "lareira":
				lar = (pl as PecaConstrucao).global_position
		var olho: Vector3 = tv.global_transform * Vector3(2.6, 2.4, 1.6)
		pivo.global_position = olho
		var dirv := lar + Vector3(0, 0.8, 0) - olho
		ed._guinada = atan2(-dirv.x, -dirv.z)
		ed._arfagem = atan2(dirv.y, Vector2(dirv.x, dirv.z).length())
		ed.raio = 0.5
		Relogio.restaurar({"minutos": 20.5 * 60.0})
		await F.esperar_seg(4.0)
		await F.foto("11_dentro_da_taverna")
	if parte in ["", "b"]:
		Relogio.restaurar({"minutos": 17.0 * 60.0})
		var torre: Construcao = null
		var tv2: Construcao = null
		for n: Node in get_tree().get_nodes_in_group("construcoes"):
			var cc := n as Construcao
			if str(cc.def.get("prefab", "")) == "torre_madeira":
				torre = cc
			if str(cc.def.get("prefab", "")) == "taverna":
				tv2 = cc
		pivo.global_position = torre.global_position + Vector3(-16, 7, 14)
		ed._guinada = -0.75
		ed._arfagem = -0.18
		await F.esperar_seg(3.0)
		await F.foto("12_torre_antes")
		ed._escolher("destruir")
		cs.dano = 900.0
		cs.raio_dano = 2.2
		cs.tipo_dano = "impacto"
		cs.clique(torre.global_position + Vector3(0, 0.5, 0))
		await F.esperar_seg(0.6)
		await F.foto("13_torre_caindo")
		await F.esperar_seg(3.0)
		await F.foto("14_torre_no_chao")
		# fogo na taverna
		cs.dano = 80.0
		cs.raio_dano = 5.0
		cs.tipo_dano = "fogo"
		cs.clique(tv2.global_position + Vector3(0, 1.0, 0))
		pivo.global_position = tv2.global_position + Vector3(-12, 6, -14)
		ed._guinada = -2.4
		ed._arfagem = -0.25
		Relogio.restaurar({"minutos": 19.3 * 60.0})
		await F.esperar_seg(5.0)
		await F.foto("15_taverna_pegando_fogo")
		cs.restaurar_tudo()
