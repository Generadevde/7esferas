extends Node
## Fotos da 1.5: HUD com a barra nova, inventário com desenhos, magias,
## meditação e mapa. FOTO_FILTRO escolhe só algumas ("hud,inventario").

var F = Fotografo
var jogo: Node


func _quer(nome: String) -> bool:
	var f := OS.get_environment("FOTO_FILTRO")
	return f == "" or nome in f.split(",")


func rodar() -> void:
	await F.esperar(10)
	Projeto.garantir_principal()
	Projeto.abrir(Projeto.ID_PRINCIPAL)
	Relogio.restaurar({"minutos": 17 * 1440.0 + 10.6 * 60.0})
	get_tree().change_scene_to_file("res://interface/jogo.tscn")
	await F.esperar(3)
	jogo = get_tree().current_scene
	while not jogo.get("pronto"):
		await F.esperar(5)
	Relogio.escala = 0.0
	var cam: CameraOmbro = jogo.get("camera")
	var jog: Pessoa = jogo.get("jogador")
	# itens só para a foto (o projeto não é salvo)
	for par: Array in [["espada_ferro", 1], ["arco_caca", 1], ["martelo_guerra", 1], ["adaga_ferro", 1], ["escudo_madeira", 1], ["pocao_regeneracao", 3],
			["pao_rustico", 4], ["carne_assada", 2], ["elmo_ferro", 1], ["peitoral_ferro", 1], ["botas_couro", 1], ["calcas_couro", 1], ["manoplas_ferro", 1],
			["capa_couro", 1], ["anel_cronologico", 1], ["tomo_vortice", 1], ["tora", 6], ["pedra_bruta", 9], ["rubi", 2], ["flecha", 20], ["agua", 2], ["couro", 3]]:
		Inventario.dar(jog.ficha, str(par[0]), int(par[1]))
	BarraRapida.por(jog.ficha, 3, "arma", "espada_ferro")
	BarraRapida.por(jog.ficha, 4, "arma", "arco_caca")
	BarraRapida.por(jog.ficha, 5, "arma", "martelo_guerra")
	Consumo.definir_rapido(jog, 0, "pocao_regeneracao")
	Consumo.definir_rapido(jog, 1, "pao_rustico")
	BarraRapida.escolher(jog, 3)
	BarraRapida.escolher(jog, 0)
	Inventario.equipar(jog, "peitoral_ferro", "corpo")
	Inventario.equipar(jog, "botas_couro", "pes")
	cam.guinada = jog.rotation.y + 0.5
	cam.arfagem = -0.15
	await F.esperar_seg(3.0)
	if _quer("hud"):
		await F.foto("01_hud")
	for tela in ["inventario", "grimorio", "meditacao", "mapa"]:
		if not _quer(tela):
			continue
		jogo.abrir_tela(tela)
		await F.esperar(6)
		if tela == "mapa":
			var im: ImagemMundo = jogo.get("imagem_mundo")
			while not im.pronta():
				await F.esperar(5)
			await F.esperar(6)
		if tela == "meditacao":
			var tm: TelaMeditacao = jogo.get("tela_aberta")
			tm._seq = ["condensar", "lancar", "explodir", "selo:energia"]
			tm._tentar()
			tm._seq = ["condensar", "lancar", "selo:tempo"]
			tm._mouse = Vector2(200, 120)
		# os ícones dos itens ficam prontos um por quadro
		await F.esperar(40)
		await F.foto("02_" + tela)
		var t: Variant = jogo.get("tela_aberta")
		if t is TelaJogo:
			(t as TelaJogo).fechar()
		await F.esperar(4)
