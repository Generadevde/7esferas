extends Node
## Foto de uma invasão em ondas numa vila gerada (guardas defendendo) e de
## uma cena de evento.

func rodar() -> void:
	var F := Fotografo
	await F.esperar(5)
	Projeto.abrir("fotos_vila_gerada")
	Projeto.estado.erase("eventos")
	Relogio.restaurar({"minutos": 2 * 1440.0 + 15.0 * 60.0})
	get_tree().change_scene_to_file("res://interface/jogo.tscn")
	await F.esperar(3)
	var jogo := get_tree().current_scene
	while not jogo.get("pronto"):
		await F.esperar(5)
	var mundo_j: Mundo = jogo.get("mundo")
	mundo_j.clima.previa = "limpo"
	mundo_j.clima.forcar("limpo")
	var jog: Pessoa = jogo.get("jogador")
	var cam: CameraOmbro = jogo.get("camera")
	await F.esperar_seg(3.0)
	var c := jog.global_position
	# dois guardas defendendo
	for i in 2:
		var g := GeradorPessoas.gerar(500 + i, {"idade": 30.0, "profissao": "guarda", "esfera": "energia"})
		g["id"] = "foto_guarda_%d" % i
		var p := c + Vector3(3 + i * 2, 0, 2)
		p.y = mundo_j.altura(p.x, p.z)
		g["posicao"] = [p.x, p.y, p.z]
		mundo_j.populacao.registros[g["id"]] = g
	Registro.registrar("eventos", {"id": "foto_inv", "nome": "Invasão", "ativo": true, "quando": {"gatilho": "manual"}, "quem": {"tipo": "qualquer"},
		"acoes": [{"tipo": "cena", "centro": [c.x + 14, c.y + 7, c.z + 14], "alvo": [c.x, c.y + 1, c.z], "segundos": 3.0, "texto": "Soldados estranhos se aproximam da vila…"},
			{"tipo": "ondas", "ondas": 2, "por_onda": 4, "quem_vem": "pessoas", "profissao": "soldado", "cultura": "FER", "centro": [c.x, c.y, c.z], "raio": 10, "intervalo": 1}]}, false)
	Eventos.disparar("foto_inv", {"sujeito": str(jog.ficha["id"]), "posicao": c})
	await F.esperar_seg(1.0)
	await F.foto("45_cena_evento")
	await F.esperar_seg(4.0)
	Relogio.escala = 1.0
	cam.guinada = jog.rotation.y + PI
	cam.arfagem = -0.3
	cam.distancia = 9.0
	await F.esperar_seg(10.0)
	await F.foto("46_invasao")
	print("INVASAO ", Eventos.invasoes, " log=", Eventos.log.slice(maxi(0, Eventos.log.size() - 4)).map(func(l: Dictionary) -> String: return str(l["motivo"])))
