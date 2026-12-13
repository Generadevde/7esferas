extends RefCounted
## Balanço (PLANO_100, parte 18): as tabelas saem dos dados, e a primeira
## hora simulada de cada começo.

var r: Object


func teste_tabelas() -> void:
	r.checar(Balanco.tabela_armas().size() >= 15, "armas na tabela (%d)" % Balanco.tabela_armas().size())
	r.checar(Balanco.tabela_magias().size() >= 200, "magias na tabela (%d)" % Balanco.tabela_magias().size())
	r.checar(Balanco.tabela_comida().size() >= 8, "comidas na tabela")
	var xp := Balanco.tabela_xp(5)
	r.igual(int(xp[0]["para_o_proximo"]), 100, "do nível 1 ao 2: 100 de XP")
	r.igual(int(xp[0]["derrotas_iguais"]), 4, "são 4 derrotas de alguém do mesmo nível")
	var esp := Balanco.dano_arma(Registro.obter("itens", "espada_ferro"))
	r.perto(float(esp["golpe"]), 14.0, 0.1, "espada de ferro com força 10: 14 por golpe (a fórmula do jogo)")
	r.checar(Balanco.gerar_doc().contains("Primeira hora simulada"), "o documento sai inteiro")


func teste_primeira_hora_simulada() -> void:
	var todos_vivos := true
	for of: String in (Comeco.regras()["oficios"] as Dictionary):
		var h := Balanco.primeira_hora(of, "mais_forte", 1)
		if int(h["mortes"]) > 0:
			todos_vivos = false
		r.checar(float(h["sede_final"]) > 0.0 and float(h["fome_final"]) > 0.0, "%s termina a hora sem passar fome nem sede" % of)
		r.checar(int(h["goles"]) + int(h["idas_rio"]) >= 1, "%s precisa beber na primeira hora (a sede esvazia em 60 min)" % of)
	r.checar(todos_vivos, "um lobo sozinho a cada 20 minutos não mata nenhum começo")
	# as duas primeiras alcateias são de nível 1 (a região ainda não subiu)
	var vivos_com_magia := 0
	for esf: String in ["energia", "materia", "tempo"]:
		var h2 := Balanco.primeira_hora("sem_oficio", "mais_forte", 3, esf)
		if not (h2["mortes_em"] as Array).has(1) and not (h2["mortes_em"] as Array).has(2):
			vivos_com_magia += 1
	r.igual(vivos_com_magia, 3, "Energia, Matéria e Tempo aguentam as alcateias de nível 1 com a magia de nascença")
	var guarda := Balanco.primeira_hora("guarda", "mais_forte", 3)
	r.checar(not (guarda["mortes_em"] as Array).has(1) and not (guarda["mortes_em"] as Array).has(2), "o guarda aguenta as alcateias de nível 1")
	r.checar(int(guarda["nivel"]) >= 2, "e chega ao nível 2 na primeira hora")
	r.igual(NivelRegiao.nivel(null, Vector3.ZERO, 50.0 * 60.0), 2, "no minuto 50 (dia 3 do mundo) a região já está no nível 2")
