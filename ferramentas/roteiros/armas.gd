extends Node
## Fotos das armas: espada no golpe (trilha), espada guardada na cintura, lança
## guardada nas costas, arco mirando e a flecha no ar, as formas novas no chão.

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
	Relogio.restaurar({"minutos": 15.5 * 60.0})
	Relogio.escala = 0.0
	j = jogo.jogador
	cam = jogo.camera
	jogo.painel_arena.visible = false
	var lugar := j.global_position + Vector3(-14, 0, 12)
	lugar.y = jogo.mundo.altura(lugar.x, lugar.z) + 0.1
	j.global_position = lugar
	await F.esperar_seg(0.5)
	var frente := j.frente()
	var lado := frente.cross(Vector3.UP).normalized()
	var livre := Camera3D.new()
	jogo.add_child(livre)
	livre.fov = 45
	# espada guardada
	Inventario.dar(j.ficha, "espada_ferro", 1)
	Inventario.equipar(j, "espada_ferro")
	Inventario.dar(j.ficha, "escudo_madeira", 1)
	Inventario.equipar(j, "escudo_madeira")
	await F.esperar_seg(3.2)
	livre.look_at_from_position(j.global_position - frente * 2.2 + lado * 1.6 + Vector3(0, 1.4, 0), j.global_position + Vector3(0, 1.0, 0))
	livre.current = true
	await F.esperar_seg(0.3)
	await F.foto("80_espada_guardada_escudo")
	# golpe com trilha
	livre.look_at_from_position(j.global_position + frente * 2.5 + lado * 3.0 + Vector3(0, 1.5, 0), j.global_position + Vector3(0, 1.1, 0))
	j.luta.pedir("soco")
	await F.esperar_seg(0.22)
	await F.foto("81_espada_golpe_trilha")
	await F.esperar_seg(1.0)
	# golpe forte
	j.luta.pedir("forte")
	await F.esperar_seg(0.55)
	await F.foto("82_espada_golpe_pesado")
	await F.esperar_seg(1.2)
	# lança nas costas
	Inventario.dar(j.ficha, "lanca_ferro", 1)
	Inventario.equipar(j, "lanca_ferro")
	await F.esperar_seg(3.2)
	livre.look_at_from_position(j.global_position - frente * 2.4 - lado * 1.2 + Vector3(0, 1.6, 0), j.global_position + Vector3(0, 1.1, 0))
	await F.esperar_seg(0.3)
	await F.foto("83_lanca_nas_costas")
	# arco: mirando e flecha no ar
	Inventario.dar(j.ficha, "arco_caca", 1)
	Inventario.equipar(j, "arco_caca")
	Inventario.dar(j.ficha, "flecha", 10)
	var alvo := j.global_position + frente * 20.0
	alvo.y = jogo.mundo.altura(alvo.x, alvo.z)
	var b := Boneco.new()
	jogo.mundo.entidades.add_child(b)
	b.global_position = alvo
	await F.esperar_seg(0.3)
	j.rotation.y = atan2(-frente.x, -frente.z)
	j.luta.comecar_mira()
	await F.esperar_seg(0.1)
	frente = j.frente()
	lado = frente.cross(Vector3.UP).normalized()
	livre.look_at_from_position(j.global_position + frente * 2.5 + lado * 3.2 + Vector3(0, 1.5, 0), j.global_position + frente * 1.0 + Vector3(0, 1.3, 0))
	await F.esperar_seg(1.0)
	await F.foto("84_arco_puxado")
	alvo = j.global_position + frente * 20.0
	alvo.y = jogo.mundo.altura(alvo.x, alvo.z)
	b.global_position = alvo
	livre.look_at_from_position(j.global_position + frente * 4.0 + lado * 5.0 + Vector3(0, 1.6, 0), j.global_position + frente * 6.0 + Vector3(0, 1.4, 0))
	j.luta.atirar(alvo + Vector3(0, 1.4, 0))
	await F.esperar_seg(0.08)
	await F.foto("85_flecha_no_ar")
	await F.esperar_seg(1.0)
	# as formas novas no chão
	var formas := ["foice", "chicote", "garras_ferro", "besta", "faca_arremesso", "machadinha", "martelo_guerra", "adaga_ferro"]
	for i in formas.size():
		var pos := j.global_position + frente * 3.0 + lado * (float(i) - 3.5) * 0.7
		ItemNoChao.criar(pos, {"itens": [{"id": formas[i], "qtd": 1}], "ouro": 0}, jogo.mundo)
	livre.look_at_from_position(j.global_position + frente * 0.8 + Vector3(0, 2.4, 0), j.global_position + frente * 3.0)
	await F.esperar_seg(0.8)
	await F.foto("86_armas_novas_no_chao")
