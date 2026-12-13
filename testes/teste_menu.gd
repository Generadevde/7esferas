extends RefCounted
## Menu inicial (resumo do save) e o Atualizar (git).

var r: Object


func teste_atualizador_le_a_versao() -> void:
	if not Atualizador.tem_git():
		r.checar(not Atualizador.procurar()["ok"], "sem git, avisa que não dá para atualizar por aqui")
		return
	var v := Atualizador.versao_atual()
	r.checar(str(v.get("curta", "")).length() >= 7, "lê a versão que está rodando (%s)" % str(v.get("curta", "")))
	r.checar(str(v.get("data", "")).contains("/"), "com a data")


func teste_resumo_do_save() -> void:
	var MP: GDScript = load("res://interface/menu_principal.gd")
	var vazio: Dictionary = MP.call("resumo_save", "")
	r.checar(vazio.is_empty(), "sem mundo, sem resumo")
	var pid := Projeto.criar("teste menu", 512, 3, "teste_menu_resumo")
	var pasta := Projeto.PASTA.path_join(pid)
	Projeto.salvar_json_atomico(pasta.path_join("save/estado.json"), {"jogador": {"nome": "Aurel", "nivel": 3}, "relogio": {"minutos": 1440.0 * 4 + 30.0}})
	var rs: Dictionary = MP.call("resumo_save", pid)
	r.igual(str(rs.get("texto", "")), "Aurel, nível 3 · dia 5", "mostra quem joga, o nível e o dia")
	Projeto.remover(pid)
