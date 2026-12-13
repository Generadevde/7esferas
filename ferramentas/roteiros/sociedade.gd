extends Node
## Foto da organização: facção do jogador com membros, ordem e o quadro de
## procurados (crimes vistos de verdade por testemunhas).

func rodar() -> void:
	var F := Fotografo
	await F.esperar(5)
	Projeto.abrir("fotos_vila")
	Relogio.restaurar({"minutos": 4 * 1440.0 + 11.0 * 60.0})
	get_tree().change_scene_to_file("res://interface/jogo.tscn")
	await F.esperar(3)
	var jogo := get_tree().current_scene
	while not jogo.get("pronto"):
		await F.esperar(5)
	var mundo_j: Mundo = jogo.get("mundo")
	Registro.registrar("regioes", {"id": "foto_reino", "nome": "Terra da foto", "reino": "SOL", "area": [[-4000, -4000], [4000, -4000], [4000, 4000], [-4000, 4000]]}, false)
	var jog: Pessoa = jogo.get("jogador")
	jog.ficha["ouro"] = 320
	jog.ficha["renome"] = 800.0
	var fa := Faccoes.fundar(jog.ficha, "Companhia do Sol", "Companhia")
	fa["salario"] = 8
	fa["tesouro"] = 260
	var vivos: Array = mundo_j.populacao.vivos.values()
	var n := 0
	for p: Pessoa in vivos:
		if n >= 4 or float(p.ficha.get("idade", 30.0)) < 16.0:
			continue
		Relacoes.mudar_afinidade_f(p.ficha, str(jog.ficha["id"]), 80.0)
		if Faccoes.recrutar(p.ficha, fa, jog.ficha) == "":
			n += 1
	# dois crimes vistos: viram procurados
	var c := 0
	for p2: Pessoa in vivos:
		if c >= 2 or Faccoes.de(p2.ficha) == fa:
			continue
		mundo_j.sociedade.crime(p2, ["furto", "agressao"][c], p2.global_position)
		if not mundo_j.sociedade.procurado(p2).is_empty():
			c += 1
	jogo.abrir_faccao()
	await F.esperar_seg(2.0)
	await F.foto("30_organizacao")
	Registro.remover("regioes", "foto_reino")
