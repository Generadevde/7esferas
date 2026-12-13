extends RefCounted
## 1.5: peças conhecidas, livros de peça e tomos, só da própria esfera.

var r: Object


func _pessoa(esfera: String, id: String) -> Pessoa:
	var f := GeradorPessoas.gerar(hash(id), {"idade": 25.0, "esfera": esfera, "sem_equipamento": true})
	f["id"] = id
	f["magias"] = Conjurador.iniciais(esfera)
	var p := Pessoa.new(f)
	(Engine.get_main_loop() as SceneTree).root.add_child(p)
	return p


func teste_livros_existem_por_esfera() -> void:
	r.checar(Registro.existe("itens", "livro_energia_condensar"), "livro de Condensar (Energia)")
	r.checar(Registro.existe("itens", "livro_espaco_portal"), "livro de Portal (Espaço)")
	r.checar(not Registro.existe("itens", "livro_vida_portal"), "Vida não usa Portal: não tem livro")
	r.checar(Registro.existe("itens", "tomo_esfera_cinergica"), "tomo da Esfera Cinérgica")
	r.igual(str(Registro.obter("itens", "tomo_esfera_cinergica").get("ensina", "")), "esfera_cinergica", "o tomo ensina a magia")
	r.checar(Loot.itens_do_filtro({"etiqueta": "livro_peca"}).size() >= 60, "livros de peça para o loot")


func teste_ler_so_da_propria_esfera() -> void:
	var p := _pessoa("energia", "t_conh_1")
	await (Engine.get_main_loop() as SceneTree).process_frame
	var sabe: Array = Conhecimento.pecas(p.ficha)
	r.checar(sabe.has("condensar") and sabe.has("lancar"), "nasce sabendo as peças das magias que já sabe (%s)" % str(sabe))
	r.checar(not sabe.has("explodir"), "e não as outras")
	Inventario.dar(p.ficha, "livro_espaco_portal", 1)
	r.checar(Inventario.usar(p, "livro_espaco_portal").begins_with("Este livro é de"), "livro de outra esfera: não entende")
	r.igual(Inventario.quantos(p.ficha, "livro_espaco_portal"), 1, "e o livro fica")
	Inventario.dar(p.ficha, "livro_energia_explodir", 1)
	r.checar(Inventario.usar(p, "livro_energia_explodir").begins_with("Aprendeu a peça"), "livro da própria esfera ensina a peça")
	r.checar(Conhecimento.conhece_peca(p.ficha, "explodir"), "agora sabe Explodir")
	r.igual(Inventario.quantos(p.ficha, "livro_energia_explodir"), 0, "o livro foi lido (gasto)")
	Inventario.dar(p.ficha, "tomo_buraco_negro", 1)
	r.checar(Inventario.usar(p, "tomo_buraco_negro").begins_with("Este livro é de"), "tomo de outra esfera também não")
	Inventario.dar(p.ficha, "tomo_esfera_cinergica", 1)
	Inventario.usar(p, "tomo_esfera_cinergica")
	r.checar(p.conjurador.conhece("esfera_cinergica"), "tomo da própria esfera ensina a magia inteira")
	p.queue_free()


func teste_meditar_so_com_as_pecas_que_sabe() -> void:
	var p := _pessoa("energia", "t_conh_2")
	await (Engine.get_main_loop() as SceneTree).process_frame
	var ids: Array = Meditacao.possiveis(p).map(func(d: Dictionary) -> String: return str(d["id"]))
	r.checar(not ids.has("esfera_cinergica"), "sem Explodir, a Esfera Cinérgica não aparece para descobrir")
	Conhecimento.aprender_peca(p.ficha, "explodir")
	ids = Meditacao.possiveis(p).map(func(d: Dictionary) -> String: return str(d["id"]))
	r.checar(ids.has("esfera_cinergica"), "com Explodir, dá para descobrir")
	var senha := Magias.senha(Magias.normalizar(Registro.obter("magias", "esfera_cinergica")))
	var res := Meditacao.tentar(p, senha)
	r.igual(str(res["descobriu"]), "esfera_cinergica", "a senha certa descobre")
	var res2 := Meditacao.tentar(p, ["portal", "lancar", "selo:energia", "selo:tempo"])
	r.igual(str(res2.get("desconhecida", "")), "portal", "peça que não sabe não entra na ordem")
	p.queue_free()


func teste_npc_le_e_estuda() -> void:
	var f := GeradorPessoas.gerar(77, {"idade": 30.0, "esfera": "tempo"})
	f["id"] = "t_conh_npc"
	f["magias"] = []
	Inventario.dar(f, "livro_tempo_invocar", 1)
	Inventario.dar(f, "livro_energia_feixe", 1)
	var lidos := Conhecimento.ler_livros(f)
	r.igual(lidos, ["livro_tempo_invocar"], "o NPC lê só o livro da esfera dele")
	r.checar(Conhecimento.conhece_peca(f, "invocar"), "e aprende a peça")
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	var antes: int = Conhecimento.pecas(f).size()
	for k in 3000:
		VidaMundo._estudar(f, {"curiosidade": 1.0}, rng)
	r.checar(Conhecimento.pecas(f).size() > antes, "estudando com o tempo, aprende peças da esfera (%d → %d)" % [antes, Conhecimento.pecas(f).size()])
	for t: String in Conhecimento.pecas(f):
		r.checar(Conhecimento.pecas_da_esfera("tempo").has(t), "só peças de Tempo (%s)" % t)
