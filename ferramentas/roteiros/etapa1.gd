extends Node
## Fotos da etapa 1: menu, mundo de manhã, andando, 1ª pessoa, tarde e noite.

func rodar() -> void:
	var F := Fotografo
	await F.esperar(10)
	await F.foto("01_menu")
	Projeto.garantir_principal()
	Projeto.abrir(Projeto.ID_PRINCIPAL)
	Relogio.restaurar({"minutos": 9.5 * 60.0})
	get_tree().change_scene_to_file("res://interface/jogo.tscn")
	await F.esperar(5)
	var jogo := get_tree().current_scene
	while not jogo.get("pronto"):
		await F.esperar(5)
	Relogio.escala = 0.0
	var cam: CameraOmbro = jogo.get("camera")
	var jog: Pessoa = jogo.get("jogador")
	cam.guinada = jog.rotation.y + 0.6
	cam.arfagem = -0.18
	await F.esperar_seg(4.0)
	await F.foto("02_manha")
	# anda para a frente
	Input.action_press("frente")
	await F.esperar_seg(1.5)
	await F.foto("03_andando")
	Input.action_press("correr")
	await F.esperar_seg(1.2)
	await F.foto("04_correndo")
	Input.action_release("correr")
	Input.action_release("frente")
	await F.esperar_seg(1.0)
	cam.trocar_pessoa()
	await F.esperar_seg(0.5)
	await F.foto("05_primeira_pessoa")
	cam.trocar_pessoa()
	Relogio.restaurar({"minutos": 17.6 * 60.0})
	Relogio.escala = 0.0
	cam.guinada += 2.5
	await F.esperar_seg(2.0)
	await F.foto("06_por_do_sol")
	Relogio.restaurar({"minutos": 22.5 * 60.0})
	Relogio.escala = 0.0
	await F.esperar_seg(1.5)
	await F.foto("07_noite")
	print("terreno pedaços: ", (jogo.get("mundo") as Mundo).terreno.pedacos_visiveis(), "  plantas: ", (jogo.get("mundo") as Mundo).natureza.quantas(), "  capim: ", (jogo.get("mundo") as Mundo).capim.quantos(), "  fps: ", Engine.get_frames_per_second())
