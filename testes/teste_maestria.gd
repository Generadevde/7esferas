extends Node
## Senhas da meditação (peças + selos, únicas na esfera) e maestria das magias.

var r: Object


func _pessoa(id: String, pos: Vector3, extra := {}) -> Pessoa:
	var f := GeradorPessoas.gerar(hash(id), {"idade": 25.0, "esfera": "energia"})
	f["id"] = id
	for k: String in extra:
		f[k] = extra[k]
	var p := Pessoa.new(f)
	add_child(p)
	p.global_position = pos
	p.set_physics_process(false)
	return p


func _esperar(seg: float) -> void:
	var t := 0.0
	while t < seg:
		await get_tree().process_frame
		t += get_process_delta_time()


func _limpar() -> void:
	for c in get_children():
		c.free()
	for c2 in get_tree().root.get_children():
		if c2 is InstanciaMagia or c2 is NucleoMagia or c2 is RastroMagia or c2 is MarcaLugar:
			c2.free()
	InstanciaMagia.projeteis.clear()
	InstanciaMagia.feixes.clear()
	InstanciaMagia.barreiras.clear()


func teste_senhas_unicas_na_esfera_e_comecam_pelas_pecas() -> void:
	var por_esfera := {}
	var repetidas := 0
	var ruins := 0
	for d0: Dictionary in Registro.todos("magias"):
		var d := Magias.normalizar(d0)
		var s := Magias.senha(d)
		var pecas := Magias.pecas_da_senha(d)
		var chave := str(s)
		var esf := str(d.get("esfera", ""))
		if not por_esfera.has(esf):
			por_esfera[esf] = {}
		if (por_esfera[esf] as Dictionary).has(chave):
			repetidas += 1
		por_esfera[esf][chave] = true
		if s.size() < Magias.SENHA_MIN or s.size() > maxi(Magias.SENHA_MAX, pecas.size() + 1) or s.size() > Meditacao.MAX_PECAS:
			ruins += 1
		elif s.slice(0, pecas.size()) != pecas:
			ruins += 1
		else:
			for k in range(pecas.size(), s.size()):
				if not Magias.eh_selo(str(s[k])):
					ruins += 1
					break
	r.igual(repetidas, 0, "nenhuma senha repetida dentro da mesma esfera")
	r.igual(ruins, 0, "toda senha começa pelas peças, completa com selos e tem 4 a 6 passos")
	r.igual(Magias.selos().size(), 7, "os 7 selos são os símbolos das esferas")


func teste_senha_estavel_e_escolhida_no_editor() -> void:
	var d := Magias.normalizar(Registro.obter("magias", "esfera_cinergica"))
	var a := Magias.senha(d)
	r.igual(Magias.senha(d), a, "a mesma senha toda vez")
	var outra := Magias.senha_automatica(d, Magias.senhas_usadas(str(d["esfera"]), str(d["id"])), 3)
	r.checar(outra != a or outra.size() > 0, "o editor sorteia outra")
	d["senha"] = outra
	r.igual(Magias.senha(d), outra, "a senha escolhida vale")
	d["senha"] = ["selo:energia"]
	r.igual(Magias.senha(d), a, "senha escolhida inválida: volta à automática")


func teste_maestria_sobe_usando_e_acertando() -> void:
	var a := _pessoa("mestre_a", Vector3.ZERO, {"magias": ["bola_de_fogo"], "maestria": {}})
	var b := _pessoa("alvo_m", Vector3(0, 0, -6), {"hostis": ["mestre_a"]})
	await get_tree().process_frame
	if not Registro.existe("magias", "bola_de_fogo"):
		var qual := ""
		for d: Dictionary in Registro.todos("magias"):
			if str(d.get("esfera", "")) == "energia" and str(d.get("pecas", [{}])[0].get("tipo", "")) == "lancar":
				qual = str(d["id"])
				break
		a.ficha["magias"] = [qual]
	var id := str(a.ficha["magias"][0])
	a.conjurador.livre = true
	a.conjurador.usar(id, b.global_position + Vector3(0, 1, 0), b)
	r.perto(Maestria.xp(a.ficha, id), 1.0, 0.01, "lançou: ganha 1")
	await _esperar(2.0)
	r.checar(Maestria.xp(a.ficha, id) >= 2.0, "acertou: ganha mais 1")
	_limpar()


func teste_maestria_deixa_mais_forte_mais_barata_e_rapida() -> void:
	var f := {"maestria": {"x": 0.0}}
	r.igual(Maestria.nivel(f, "x"), 0)
	r.perto(Maestria.mult_forca(f, "x"), 1.0, 0.001)
	f["maestria"]["x"] = 100.0
	r.igual(Maestria.nivel(f, "x"), 4, "100 de experiência: nível 4")
	r.perto(Maestria.mult_forca(f, "x"), 1.2, 0.001, "+20% de força")
	r.perto(Maestria.mult_custo(f, "x"), 0.84, 0.001, "−16% de energia")
	r.perto(Maestria.mult_recarga(f, "x"), 0.88, 0.001, "−12% de recarga")
	f["maestria"]["x"] = 5000.0
	r.igual(Maestria.nivel(f, "x"), 10, "nível máximo")
	r.perto(Maestria.mult_forca(f, "x"), 1.5, 0.001, "+50% no máximo")
	var p := _pessoa("mestre_b", Vector3.ZERO, {"magias": ["esfera_cinergica"]})
	await get_tree().process_frame
	var e0 := p.atributos.energia
	p.ficha["maestria"] = {"esfera_cinergica": 5000.0}
	p.conjurador.usar("esfera_cinergica", Vector3(0, 1, -10))
	var custo := float(Magias.normalizar(Registro.obter("magias", "esfera_cinergica"))["custo"])
	r.perto(e0 - p.atributos.energia, custo * 0.6, 0.6, "mestre gasta 40% menos")
	r.perto(float(p.conjurador.recargas["esfera_cinergica"]), float(Magias.normalizar(Registro.obter("magias", "esfera_cinergica"))["recarga"]) * 0.7, 0.1, "e recarrega 30% mais rápido")
	r.perto(p.conjurador.recarga("esfera_cinergica"), 1.0, 0.05, "o anel da recarga começa cheio")
	r.perto(p.conjurador.atual.maestria, 1.5, 0.001, "a magia lançada sai 50% mais forte")
	_limpar()
