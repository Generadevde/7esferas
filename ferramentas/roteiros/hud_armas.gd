extends Node
## Foto do HUD com os atalhos de arma (Q E R) preenchidos.

func rodar() -> void:
	var F := Fotografo
	Jogo.modo_inicial = "arena"
	get_tree().change_scene_to_file("res://interface/jogo.tscn")
	await F.esperar(5)
	var jogo: Jogo = get_tree().current_scene
	while not jogo.pronto:
		await F.esperar(5)
	Relogio.restaurar({"minutos": 14.0 * 60.0})
	Relogio.escala = 0.0
	jogo.painel_arena.visible = false
	var j := jogo.jogador
	for par: Array in [[0, "espada_ferro"], [1, "arco_caca"], [2, "martelo_guerra"]]:
		Inventario.dar(j.ficha, par[1], 1)
		Inventario.definir_atalho_arma(j.ficha, par[0], par[1])
	Inventario.dar(j.ficha, "pao_rustico", 3)
	Inventario.dar(j.ficha, "frasco_cura", 2)
	Inventario.usar_atalho_arma(j, 0)
	await F.esperar_seg(1.0)
	await F.foto("104_hud_armas")
