extends RefCounted
## Núcleo: Registro, Comandos, Relógio, Barramento, Projeto.

var r: Object


func teste_slug_e_ids() -> void:
	r.igual(Registro.slug("Esfera Cinérgica"), "esfera_cinergica", "slug com acento")
	r.igual(Registro.slug("  Olho da Marquesa!! "), "olho_da_marquesa", "slug com espaços")
	Registro.registrar("teste_tipo", {"id": "a", "nome": "A"}, false)
	r.igual(Registro.novo_id("teste_tipo", "A"), "a_2", "id novo não repete")


func teste_quem_usa_e_validar() -> void:
	Registro.registrar("coisas", {"id": "x", "nome": "X"}, false)
	Registro.registrar("outras", {"id": "y", "coisas_id": "x"}, false)
	Registro.registrar("outras", {"id": "z", "coisas_id": "nao_existe"}, false)
	var usa := Registro.quem_usa("coisas", "x")
	r.igual(usa.size(), 1, "quem usa x")
	var prob := Registro.validar()
	var achou := false
	for p: Dictionary in prob:
		if p["id"] == "z":
			achou = true
	r.checar(achou, "validar acha referência quebrada")


func teste_registro_base() -> void:
	r.igual(Registro.todos("esferas").size(), 7, "sete esferas na base")
	r.checar(Registro.existe("plantas", "pinheiro"), "pinheiro existe")
	r.igual(str(Registro.todos("esferas")[0]["id"]), "energia", "ordem das esferas")


func teste_comandos() -> void:
	Comandos.limpar()
	var caixa := {"v": 0}
	Comandos.executar("somar 1", func() -> void: caixa["v"] += 1, func() -> void: caixa["v"] -= 1)
	Comandos.executar("somar 1", func() -> void: caixa["v"] += 1, func() -> void: caixa["v"] -= 1)
	r.igual(caixa["v"], 2)
	Comandos.desfazer()
	r.igual(caixa["v"], 1, "desfazer")
	Comandos.refazer()
	r.igual(caixa["v"], 2, "refazer")
	Comandos.comecar("pincelada")
	for i in 5:
		Comandos.executar("x", func() -> void: caixa["v"] += 10, func() -> void: caixa["v"] -= 10)
	Comandos.terminar()
	r.igual(caixa["v"], 52)
	Comandos.desfazer()
	r.igual(caixa["v"], 2, "transação desfaz de uma vez")
	Comandos.limpar()


func teste_relogio() -> void:
	var antes := Relogio.estado()
	Relogio.restaurar({"minutos": 0.0})
	r.igual(Relogio.dia(), 1)
	Relogio.avancar(1440.0 * 31 + 12 * 60)
	r.igual(Relogio.dia(), 32)
	r.igual(Relogio.dia_do_mes(), 2)
	r.igual(Relogio.mes(), 1)
	r.perto(Relogio.hora(), 12.0, 0.01)
	r.perto(Relogio.claridade(), 1.0, 0.01, "meio-dia é claro")
	Relogio.restaurar({"minutos": 2.0 * 60.0})
	r.perto(Relogio.claridade(), 0.0, 0.01, "2h da manhã é escuro")
	Relogio.restaurar(antes)


func teste_barramento() -> void:
	var visto := []
	var c := func(d: Dictionary) -> void: visto.append(d)
	Barramento.ouvir("teste_evento", c)
	Barramento.emitir("teste_evento", {"alvo": "a"})
	Barramento.parar("teste_evento", c)
	Barramento.emitir("teste_evento", {"alvo": "b"})
	r.igual(visto.size(), 1)
	r.igual(visto[0]["alvo"], "a")
	r.checar(visto[0].has("correlacao") and visto[0].has("instante"), "payload completo")


func teste_projeto_e_save() -> void:
	var id := Projeto.criar("Teste Automático", 1024, 42)
	r.checar(Projeto.abrir(id), "abre")
	Projeto.coletor("teste", func() -> Dictionary: return {"x": 5})
	r.checar(Projeto.salvar_jogo(), "salva")
	Projeto.salvar_jogo()
	r.checar(FileAccess.file_exists(Projeto.caminho("save/backup_1.json")), "backup")
	Projeto.estado = {}
	Projeto.abrir(id)
	r.igual(int(Projeto.estado.get("teste", {}).get("x", 0)), 5, "estado volta")
	# definição do projeto sobrescreve a de base
	Registro.registrar("plantas", {"id": "pinheiro", "nome": "Pinheiro mudado"})
	Projeto.abrir(id)
	r.igual(str(Registro.obter("plantas", "pinheiro")["nome"]), "Pinheiro mudado", "def do projeto")
	Projeto.fechar()
	r.igual(str(Registro.obter("plantas", "pinheiro")["nome"]), "Pinheiro", "base volta ao fechar")
	Projeto.remover(id)
	r.checar(not Projeto.existe(id), "apagado")


func teste_json_estragado_usa_backup() -> void:
	var id := Projeto.criar("Teste Backup", 1024, 1)
	Projeto.abrir(id)
	Projeto.coletor("teste", func() -> Dictionary: return {"x": 9})
	Projeto.salvar_jogo()
	Projeto.salvar_jogo()
	var f := FileAccess.open(Projeto.caminho("save/estado.json"), FileAccess.WRITE)
	f.store_string("{ quebrado")
	f.close()
	Projeto.abrir(id)
	r.igual(int(Projeto.estado.get("teste", {}).get("x", 0)), 9, "lê o backup")
	Projeto.fechar()
	Projeto.remover(id)


func teste_conferencia_do_projeto() -> void:
	var ps := Conferencia.tudo()
	r.igual(ps, [], "nada no projeto aponta para algo que não existe")
	Registro.registrar("especies", {"id": "t_conf", "nome": "Teste", "magias": ["nao_existe"], "loot": [["item_fantasma", 1, 1]]}, false)
	var ps2 := Conferencia.tudo()
	r.igual(ps2.filter(func(p: Array) -> bool: return str(p[1]) == "t_conf").size(), 2, "acha a magia e o item que faltam")
	Registro.remover("especies", "t_conf")
	var cat := Conferencia.catalogo()
	r.igual(int(cat["aprovado"]) + int(cat["parcial"]) + int(cat["bloqueado"]) >= 156, true, "conta a situação do catálogo")
