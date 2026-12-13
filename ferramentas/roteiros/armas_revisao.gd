extends Node
## Revisão das armas (pedido de 13/12): cada família na mão (em guarda), no
## meio do golpe e guardada (costas ou cintura). Uma foto de cada.

const ARMAS := [["espada", "espada_ferro"], ["adaga", "adaga_ferro"], ["machado", "machado"], ["martelo", "martelo_guerra"],
	["lanca", "lanca_ferro"], ["cajado", "cajado_vital"], ["foice", "foice"], ["chicote", "chicote"], ["garras", "garras_ferro"],
	["arco", "arco_caca"], ["besta", "besta"], ["machadinha", "machadinha"], ["faca", "faca_arremesso"]]

var F: Node


func rodar() -> void:
	F = Fotografo
	Jogo.modo_inicial = "arena"
	get_tree().change_scene_to_file("res://interface/jogo.tscn")
	await F.esperar(5)
	var jogo: Jogo = get_tree().current_scene
	while not jogo.pronto:
		await F.esperar(5)
	Relogio.restaurar({"minutos": 13.0 * 60.0})
	Relogio.escala = 0.0
	jogo.painel_arena.visible = false
	jogo.hud.visible = false
	var j := jogo.jogador
	var lugar := j.global_position + Vector3(-14, 0, 12)
	lugar.y = jogo.mundo.altura(lugar.x, lugar.z) + 0.1
	j.global_position = lugar
	await F.esperar_seg(0.5)
	var livre := Camera3D.new()
	jogo.add_child(livre)
	livre.fov = 42
	var filtro := OS.get_environment("FOTO_FILTRO")
	for par: Array in ARMAS:
		var nome: String = par[0]
		if filtro != "" and not filtro.split(",").has(nome):
			continue
		var id: String = par[1]
		if not Registro.existe("itens", id):
			continue
		Inventario.dar(j.ficha, id, 1)
		Inventario.equipar(j, id)
		Inventario.dar(j.ficha, "flecha", 10)
		Inventario.dar(j.ficha, "virote", 10)
		if nome == "espada":
			Inventario.dar(j.ficha, "escudo_ferro", 1)
			Inventario.equipar(j, "escudo_ferro")
		var frente := j.frente()
		var lado := frente.cross(Vector3.UP).normalized()
		# guardada (fora da luta)
		j.em_combate = 0.0
		j.luta.mirando_arco = false
		await F.esperar_seg(3.6)
		livre.look_at_from_position(j.global_position - frente * 1.6 + lado * 2.0 + Vector3(0, 1.3, 0), j.global_position + Vector3(0, 1.0, 0))
		livre.current = true
		await F.esperar_seg(0.25)
		await F.foto("arma_%s_1_guardada" % nome)
		# na mão, em guarda
		livre.look_at_from_position(j.global_position + frente * 1.8 + lado * 2.0 + Vector3(0, 1.3, 0), j.global_position + Vector3(0, 1.0, 0))
		j.em_combate = 6.0
		if nome == "espada":
			j.luta.comecar_defesa()
		await F.esperar_seg(0.6)
		await F.foto("arma_%s_2_na_mao" % nome)
		j.luta.parar_defesa()
		# golpe
		if nome in ["arco", "besta"]:
			j.luta.comecar_mira()
			await F.esperar_seg(0.9)
		else:
			j.luta.pedir("soco")
			await F.esperar_seg(0.2)
		await F.foto("arma_%s_3_golpe" % nome)
		await F.esperar_seg(1.2)
		if j.luta.mirando_arco:
			j.luta.mirando_arco = false
		await F.esperar_seg(0.4)
		if nome == "espada":
			Inventario._desequipar(j, "mao_esquerda")
