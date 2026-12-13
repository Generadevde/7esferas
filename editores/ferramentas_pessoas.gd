class_name FerramentasPessoas
extends Node
## Ferramentas "Pessoas" do editor de mundo: pôr moradores numa construção
## (uma pessoa por cama) e pôr uma pessoa num ponto. A lista mostra quem mora
## no mundo; cada um se edita na aba Pessoas.

const FERRAMENTAS := ["vila", "moradores", "pessoa_solta", "bichos"]
const NOMES := {"vila": "Gerar vila", "moradores": "Moradores de uma casa", "pessoa_solta": "Pôr uma pessoa", "bichos": "Pôr bichos"}

var ed: EditorMundo
var cultura := ""
var profissao := "sem_oficio"
var idade := 30.0
var especie := "cavalo"
var quantos := 1
var manso := false
var vila_tam := "vila"
var vila_nome := ""
var vila_bichos := true
var vila_defesa := true
var vila_semente := 1


func ativa(f: String) -> bool:
	return f in FERRAMENTAS


func props(f: String, caixa: VBoxContainer) -> void:
	if f == "bichos":
		_props_bichos(caixa)
		return
	if f == "vila":
		_props_vila(caixa)
		return
	if cultura == "" and not Registro.todos("culturas").is_empty():
		cultura = str(Registro.todos("culturas")[0]["id"])
	var lc := Label.new()
	lc.text = "Cultura (o reino vem da esfera)"
	caixa.add_child(lc)
	var op := OptionButton.new()
	var sel := 0
	for c: Dictionary in Registro.todos("culturas"):
		op.add_item("%s (%s)" % [c.get("nome", c["id"]), c.get("esfera_id", "")])
		op.set_item_metadata(op.item_count - 1, str(c["id"]))
		if str(c["id"]) == cultura:
			sel = op.item_count - 1
	op.select(sel)
	op.item_selected.connect(func(i: int) -> void: cultura = str(op.get_item_metadata(i)))
	caixa.add_child(op)
	if f == "pessoa_solta":
		var lp := Label.new()
		lp.text = "Profissão"
		caixa.add_child(lp)
		var pr := OptionButton.new()
		var s2 := 0
		for p: Dictionary in Registro.todos("profissoes"):
			pr.add_item(str(p.get("nome", p["id"])))
			pr.set_item_metadata(pr.item_count - 1, str(p["id"]))
			if str(p["id"]) == profissao:
				s2 = pr.item_count - 1
		pr.select(s2)
		pr.item_selected.connect(func(i: int) -> void: profissao = str(pr.get_item_metadata(i)))
		caixa.add_child(pr)
		ed._num("Idade", idade, 3, 110, 1, func(v: float) -> void: idade = v)
		ed._dica("Clique no chão para pôr a pessoa.")
	else:
		ed._dica("Clique numa construção com camas: entra uma pessoa por cama, com o ofício do que a casa tem (forja, altar, bancada…).")
	_lista(caixa)


func _lista(caixa: VBoxContainer) -> void:
	caixa.add_child(HSeparator.new())
	var todos := Registro.todos("habitantes")
	var l := Label.new()
	l.text = "Moradores (%d)" % todos.size()
	l.add_theme_color_override("font_color", Config.DOURADO)
	caixa.add_child(l)
	for d: Dictionary in todos.slice(0, 60):
		var h := HBoxContainer.new()
		var f: Dictionary = d.get("ficha", {})
		var nome := Label.new()
		nome.text = "%s · %s · %d anos" % [f.get("nome", ""), Registro.obter("profissoes", str(f.get("profissao", ""))).get("nome", "") if Registro.existe("profissoes", str(f.get("profissao", ""))) else "", int(Idade.anos(f))]
		nome.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		nome.clip_text = true
		h.add_child(nome)
		var x := Button.new()
		x.text = "✕"
		var def := d
		x.pressed.connect(func() -> void:
			Comandos.executar("Tirar morador", func() -> void: Registro.remover("habitantes", str(def["id"])), func() -> void: Registro.registrar("habitantes", def, true))
			ed._montar_props())
		h.add_child(x)
		caixa.add_child(h)


func clique(mira: Vector3) -> void:
	if mira == Vector3.INF:
		return
	if ed.ferramenta == "vila":
		gerar_vila(mira)
		return
	if ed.ferramenta == "bichos":
		var d := {"id": Registro.novo_id("bichos_postos", especie), "especie": especie, "n": quantos, "manso": manso, "pos": [mira.x, mira.y, mira.z]}
		Comandos.executar("Pôr bichos", func() -> void: Registro.registrar("bichos_postos", d, true), func() -> void: Registro.remover("bichos_postos", str(d["id"])))
		ed._status.text = "%d %s aqui." % [quantos, Registro.obter("especies", especie).get("nome", especie)]
		ed._montar_props()
		return
	if ed.ferramenta == "moradores":
		var c := _construcao_perto(mira)
		if c == null:
			ed._status.text = "Clique numa construção com camas."
			return
		por_moradores(c)
	else:
		var f := GeradorPessoas.gerar(randi(), {"esfera": str(Registro.obter("culturas", cultura).get("esfera_id", "")), "idade": idade, "profissao": profissao})
		f.erase("idade")
		var d := {"id": Registro.novo_id("habitantes", str(f["nome"])), "ficha": f, "pos": [mira.x, mira.y, mira.z]}
		Moradores.achar_trabalho(ed.mundo, d)
		Comandos.executar("Pôr pessoa", func() -> void: Registro.registrar("habitantes", d, true), func() -> void: Registro.remover("habitantes", str(d["id"])))
		ed._montar_props()


func por_moradores(c: Construcao) -> Array:
	var lista := Moradores.gerar_para(c, cultura, randi())
	if lista.is_empty():
		ed._status.text = "Essa construção não tem cama."
		return []
	for d: Dictionary in lista:
		Moradores.achar_trabalho(ed.mundo, d)
	Comandos.executar("Moradores", func() -> void:
		for d2: Dictionary in lista:
			Registro.registrar("habitantes", d2, true),
		func() -> void:
			for d3: Dictionary in lista:
				Registro.remover("habitantes", str(d3["id"])))
	ed._status.text = "%d moradores em %s." % [lista.size(), c.def.get("nome", "")]
	ed._montar_props()
	return lista


func _construcao_perto(p: Vector3) -> Construcao:
	var melhor: Construcao = null
	var md := 12.0
	for n: Node in get_tree().get_nodes_in_group("construcoes"):
		var c := n as Construcao
		if c.get_viewport() != ed.vp:
			continue
		for pc: Variant in c.pecas:
			if pc != null:
				var d := (pc as PecaConstrucao).caixa_mundo().get_center().distance_to(p)
				if d < md:
					md = d
					melhor = c
	return melhor


## Bichos: qualquer espécie (comuns e fantásticas), num ponto, em bando.
func _props_bichos(caixa: VBoxContainer) -> void:
	var lp := Label.new()
	lp.text = "Espécie (as ✦ só aparecem onde você põe)"
	caixa.add_child(lp)
	var op := OptionButton.new()
	var sel := 0
	for e: Dictionary in Registro.todos("especies"):
		if not bool(e.get("bicho", false)):
			continue
		op.add_item("%s%s" % [e.get("nome", e["id"]), "" if bool(e.get("comum", false)) else " ✦"])
		op.set_item_metadata(op.item_count - 1, str(e["id"]))
		if str(e["id"]) == especie:
			sel = op.item_count - 1
	op.select(sel)
	op.item_selected.connect(func(i: int) -> void: especie = str(op.get_item_metadata(i)))
	caixa.add_child(op)
	ed._num("Quantos (um bando)", quantos, 1, 30, 1, func(v: float) -> void: quantos = int(v))
	var m := CheckBox.new()
	m.text = "Mansos (não fogem de ninguém)"
	m.button_pressed = manso
	m.toggled.connect(func(on: bool) -> void: manso = on)
	caixa.add_child(m)
	ed._dica("Clique no chão para pôr. Bichos comuns já nascem sozinhos pelo bioma; aqui é para pôr um rebanho numa fazenda ou uma criatura num lugar certo.")
	caixa.add_child(HSeparator.new())
	var todos := Registro.todos("bichos_postos")
	var l := Label.new()
	l.text = "Postos pelo criador (%d)" % todos.size()
	l.add_theme_color_override("font_color", Config.DOURADO)
	caixa.add_child(l)
	for d: Dictionary in todos.slice(0, 60):
		var h := HBoxContainer.new()
		var nome := Label.new()
		var p: Array = d.get("pos", [0, 0, 0])
		nome.text = "%d %s · (%d, %d)" % [int(d.get("n", 1)), Registro.obter("especies", str(d.get("especie", ""))).get("nome", d.get("especie", "")), int(p[0]), int(p[2])]
		nome.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(nome)
		var x := Button.new()
		x.text = "✕"
		var def := d
		x.pressed.connect(func() -> void:
			Comandos.executar("Tirar bichos", func() -> void: Registro.remover("bichos_postos", str(def["id"])), func() -> void: Registro.registrar("bichos_postos", def, true))
			ed._montar_props())
		h.add_child(x)
		caixa.add_child(h)


## Gerar vila: tamanho, cultura, nome, bichos de fazenda e defesa. Um clique
## no chão é o centro (a praça). Desfaz tudo de uma vez.
func _props_vila(caixa: VBoxContainer) -> void:
	if cultura == "" and not Registro.todos("culturas").is_empty():
		cultura = str(Registro.todos("culturas")[0]["id"])
	var lt := Label.new()
	lt.text = "Tamanho"
	caixa.add_child(lt)
	var ot := OptionButton.new()
	var ks := GeradorVila.TAMANHOS.keys()
	for k: String in ks:
		var t: Dictionary = GeradorVila.TAMANHOS[k]
		ot.add_item("%s (%d casas, %d ruas)" % [t["nome"], t["casas"], t["ruas"]])
	ot.select(maxi(0, ks.find(vila_tam)))
	ot.item_selected.connect(func(i: int) -> void: vila_tam = str(ks[i]))
	caixa.add_child(ot)
	var lc := Label.new()
	lc.text = "Cultura (moradores e reino)"
	caixa.add_child(lc)
	var op := OptionButton.new()
	var sel := 0
	for c: Dictionary in Registro.todos("culturas"):
		op.add_item(str(c.get("nome", c["id"])))
		op.set_item_metadata(op.item_count - 1, str(c["id"]))
		if str(c["id"]) == cultura:
			sel = op.item_count - 1
	op.select(sel)
	op.item_selected.connect(func(i: int) -> void: cultura = str(op.get_item_metadata(i)))
	caixa.add_child(op)
	var ln := Label.new()
	ln.text = "Nome (você escolhe; vazio = sem nome)"
	caixa.add_child(ln)
	var le := LineEdit.new()
	le.text = vila_nome
	le.text_changed.connect(func(t: String) -> void: vila_nome = t)
	caixa.add_child(le)
	var cb := CheckBox.new()
	cb.text = "Bichos de fazenda (mansos)"
	cb.button_pressed = vila_bichos
	cb.toggled.connect(func(on: bool) -> void: vila_bichos = on)
	caixa.add_child(cb)
	var cd := CheckBox.new()
	cd.text = "Torres e guaritas nas entradas"
	cd.button_pressed = vila_defesa
	cd.toggled.connect(func(on: bool) -> void: vila_defesa = on)
	caixa.add_child(cd)
	var hs := HBoxContainer.new()
	var ls := Label.new()
	ls.text = "Semente"
	ls.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hs.add_child(ls)
	var sp := SpinBox.new()
	sp.max_value = 999999
	sp.value = vila_semente
	sp.value_changed.connect(func(v: float) -> void: vila_semente = int(v))
	hs.add_child(sp)
	var sorte := Button.new()
	sorte.text = "Sortear"
	sorte.pressed.connect(func() -> void:
		vila_semente = randi() % 999999
		sp.value = vila_semente)
	hs.add_child(sorte)
	caixa.add_child(hs)
	ed._dica("Clique no chão onde fica a praça. As ruas saem dela; cada casa olha para a rua. Depois dá para mexer em cada prédio com as ferramentas de construção.")


func gerar_vila(centro: Vector3) -> Dictionary:
	var m := ed.mundo
	var res := GeradorVila.gerar(m, centro, {"tamanho": vila_tam, "cultura": cultura, "nome": vila_nome, "semente": vila_semente, "bichos": vila_bichos, "defesa": vila_defesa})
	var copia := res.duplicate(true)
	var defs := {}
	for tipo: String in ["construcoes", "habitantes", "estradas"]:
		defs[tipo] = (res[tipo] as Array).map(func(id: String) -> Dictionary: return Registro.obter(tipo, id).duplicate(true))
	defs["bichos_postos"] = (res["bichos"] as Array).map(func(id: String) -> Dictionary: return Registro.obter("bichos_postos", id).duplicate(true))
	defs["regioes"] = [Registro.obter("regioes", str(res["regiao"])).duplicate(true)]
	Comandos.registrar("Gerar vila",
		func() -> void:
			m.terreno.refazer(PincelTerreno.reverter(m.dados, copia["terreno"], 1.0))
			for tipo2: String in defs:
				for dd: Dictionary in defs[tipo2]:
					Registro.registrar(tipo2, dd, true),
		func() -> void: GeradorVila.apagar(m, copia))
	ed._status.text = "%s: %d prédios, %d moradores, %d ruas." % [Registro.obter("regioes", str(res["regiao"])).get("nome", ""), (res["construcoes"] as Array).size(), (res["habitantes"] as Array).size(), (res["estradas"] as Array).size()]
	ed._sujo = true
	vila_semente += 1
	ed._montar_props()
	return res
