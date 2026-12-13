class_name EditorEventos
extends Control
## Editor de eventos (um modo só), com três partes no topo:
## - Eventos: cada evento responde às seis perguntas (Quando? Onde? Com quem?
##   Sob quais condições? O que acontece? O que muda depois?), com o resumo em
##   português no alto, Validar e Testar (diz o que faria, sem mexer no mundo).
##   As ações podem ter "se/senão", "com chance", "repetir", "escolha do
##   jogador" e "esperar" dentro — dá para montar histórias sem grafo.
## - Missões: modelos com objetivos (ou duas ou mais saídas), prazo,
##   recompensa única e consequências.
## - Log: o que os eventos fizeram no jogo (instante, regra, quem, ação, motivo
##   e correlação), as variáveis e "Exportar relatório".

const TIPOS_REG := {"item": "itens", "magia": "magias", "missao": "missoes", "evento": "eventos", "especie": "especies", "prefab": "prefabs",
	"construcao": "construcoes", "reino": "reinos", "cultura": "culturas", "profissao": "profissoes", "regiao": "regioes", "esfera": "esferas"}
const OBJETIVOS := {
	"alcancar": [["regiao", "Região (ou use o ponto)", "regiao", ""], ["ponto", "Ponto (x, y, z)", "ponto", []], ["raio", "Raio (m)", "numero", 6.0]],
	"coletar": [["item", "Item", "item", ""], ["qtd", "Quantos", "numero", 1.0]],
	"entregar": [["item", "Item", "item", ""], ["qtd", "Quantos", "numero", 1.0], ["pessoa", "Para quem", "pessoa", ""]],
	"derrotar": [["alvo", "Quem (id da pessoa, espécie, profissão, fora_da_lei ou qualquer)", "texto", "qualquer"], ["qtd", "Quantos", "numero", 1.0]],
	"conversar": [["pessoa", "Com quem", "pessoa", ""]],
	"usar_magia": [["magia", "Magia (vazio = qualquer)", "magia", ""]],
	"fabricar": [["item", "Item", "item", ""], ["qtd", "Quantos", "numero", 1.0]],
	"proteger": [["pessoa", "Quem", "pessoa", ""], ["horas", "Por quantas horas", "numero", 2.0]],
	"sobreviver": [["horas", "Horas", "numero", 2.0]],
	"investigar": [["ponto", "Ponto (x, y, z)", "ponto", []], ["raio", "Raio (m)", "numero", 6.0]],
	"condicao": [["condicoes", "Condições", "condicoes", {}]],
}

var secao := "eventos"
var atual := ""
var _ed: Dictionary = {}          # cópia em edição do evento/missão atual
var _box: Control
var _lista: VBoxContainer
var _dir: VBoxContainer
var _resumo: RichTextLabel
var _saida: RichTextLabel
var _gravando := false


func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)


func _ready() -> void:
	var v := VBoxContainer.new()
	v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(v)
	var topo := HBoxContainer.new()
	v.add_child(topo)
	var g := ButtonGroup.new()
	for s: Array in [["eventos", "Eventos"], ["missoes", "Missões"], ["encontros", "Encontros"], ["ameacas", "Ameaça grande"], ["log", "Log e variáveis"]]:
		var b := Button.new()
		b.text = s[1]
		b.toggle_mode = true
		b.button_group = g
		b.button_pressed = s[0] == secao
		var id: String = s[0]
		b.pressed.connect(func() -> void:
			secao = id
			atual = ""
			_montar())
		topo.add_child(b)
	_box = Control.new()
	_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(_box)
	Registro.mudou.connect(_ao_mudar)
	_montar()


func _exit_tree() -> void:
	if Registro.mudou.is_connected(_ao_mudar):
		Registro.mudou.disconnect(_ao_mudar)


func _ao_mudar(tipo: String, id: String) -> void:
	if _gravando or tipo != _tipo() or id != atual:
		return
	# desfazer/refazer: recarrega a cópia e redesenha
	_carregar()
	_montar_dir()


func _tipo() -> String:
	return secao if secao in ["eventos", "missoes", "encontros", "ameacas"] else "eventos"


func _carregar() -> void:
	_ed = Registro.obter(_tipo(), atual).duplicate(true)


## Grava a cópia em edição (com desfazer).
func _gravar(rever := false) -> void:
	if _ed.is_empty():
		return
	var tipo := _tipo()
	var antes := Registro.obter(tipo, atual).duplicate(true)
	var depois := _ed.duplicate(true)
	_gravando = true
	Comandos.executar("Editar " + {"eventos": "evento", "missoes": "missão", "encontros": "encontro", "ameacas": "ameaça"}.get(tipo, tipo), func() -> void: Registro.registrar(tipo, depois, true),
		func() -> void:
			if antes.is_empty():
				Registro.remover(tipo, str(depois["id"]))
			else:
				Registro.registrar(tipo, antes, true))
	_gravando = false
	_atualizar_resumo()
	if rever:
		_montar_dir()


func _montar() -> void:
	for c: Node in _box.get_children():
		c.queue_free()
	if secao == "log":
		_montar_log()
		return
	var h := HSplitContainer.new()
	h.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_box.add_child(h)
	var esq := VBoxContainer.new()
	esq.custom_minimum_size = Vector2(250, 0)
	h.add_child(esq)
	var hb := HBoxContainer.new()
	esq.add_child(hb)
	var novo := Button.new()
	novo.text = "+ Novo"
	novo.pressed.connect(_novo)
	hb.add_child(novo)
	var dup := Button.new()
	dup.text = "Duplicar"
	dup.tooltip_text = "Copia para usar em outra região"
	dup.pressed.connect(_duplicar)
	hb.add_child(dup)
	var apagar := Button.new()
	apagar.text = "Apagar"
	apagar.pressed.connect(_apagar)
	hb.add_child(apagar)
	var rol := ScrollContainer.new()
	rol.size_flags_vertical = Control.SIZE_EXPAND_FILL
	esq.add_child(rol)
	_lista = VBoxContainer.new()
	_lista.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rol.add_child(_lista)
	var rol2 := ScrollContainer.new()
	rol2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rol2.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	h.add_child(rol2)
	_dir = VBoxContainer.new()
	_dir.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_dir.add_theme_constant_override("separation", 6)
	rol2.add_child(_dir)
	var todos := Registro.todos(_tipo())
	if atual == "" and not todos.is_empty():
		atual = str(todos[0]["id"])
	_montar_lista()
	_carregar()
	_montar_dir()


func _montar_lista() -> void:
	for c: Node in _lista.get_children():
		c.queue_free()
	for d: Dictionary in Registro.todos(_tipo()):
		var b := Button.new()
		var nome := str(d.get("nome", d.get("titulo", d["id"])))
		b.text = nome if bool(d.get("ativo", true)) else nome + "  (desligado)"
		b.toggle_mode = true
		b.button_pressed = str(d["id"]) == atual
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.clip_text = true
		var id := str(d["id"])
		b.pressed.connect(func() -> void:
			atual = id
			_montar_lista()
			_carregar()
			_montar_dir())
		_lista.add_child(b)


func _novo() -> void:
	var tipo := _tipo()
	var d := {}
	if tipo == "eventos":
		d = {"id": Registro.novo_id("eventos", "evento"), "nome": "Novo evento", "ativo": true, "quando": {"gatilho": "entrar_area"}, "onde": {"tipo": "qualquer"},
			"quem": {"tipo": "jogador"}, "condicoes": {"op": "E", "itens": []}, "acoes": [{"tipo": "mensagem", "texto": ""}], "depois": {"escopo": "uma_vez"}, "prioridade": 0, "chance": 1.0}
	elif tipo == "ameacas":
		d = {"id": Registro.novo_id("ameacas", "ameaca"), "nome": "Nova ameaça", "ativa": false,
			"capitulos": [{"titulo": "Capítulo 1", "texto": "", "missao": "", "evento": ""}]}
	elif tipo == "encontros":
		d = {"id": Registro.novo_id("encontros", "encontro"), "nome": "Novo encontro", "ativo": true, "evento": "", "onde": {"tipo": "qualquer"}, "hora": [0, 24],
			"estacao": -1, "clima": "", "peso": 1.0, "chance": 0.25, "intervalo_h": 24.0, "max_por_dia": 1, "distancia": 25.0}
	else:
		d = {"id": Registro.novo_id("missoes", "missao"), "titulo": "Nova missão", "descricao": "", "objetivos": [{"tipo": "alcancar", "raio": 6.0}], "recompensa": {"ouro": 0}}
	Comandos.executar("Novo", func() -> void: Registro.registrar(tipo, d, true), func() -> void: Registro.remover(tipo, str(d["id"])))
	atual = str(d["id"])
	_montar()


func _duplicar() -> void:
	var tipo := _tipo()
	var d := Registro.obter(tipo, atual).duplicate(true)
	if d.is_empty():
		return
	d["id"] = Registro.novo_id(tipo, str(d.get("nome", d.get("titulo", "copia"))) + " copia")
	if d.has("nome"):
		d["nome"] = str(d["nome"]) + " (cópia)"
	else:
		d["titulo"] = str(d.get("titulo", "")) + " (cópia)"
	Comandos.executar("Duplicar", func() -> void: Registro.registrar(tipo, d, true), func() -> void: Registro.remover(tipo, str(d["id"])))
	atual = str(d["id"])
	_montar()


func _apagar() -> void:
	var tipo := _tipo()
	var d := Registro.obter(tipo, atual).duplicate(true)
	if d.is_empty():
		return
	Comandos.executar("Apagar", func() -> void: Registro.remover(tipo, str(d["id"])), func() -> void: Registro.registrar(tipo, d, true))
	atual = ""
	_montar()


# ================================================================ widgets genéricos

func _titulo(onde: Control, t: String, n := 17) -> void:
	onde.add_child(Config.titulo(t, n))


func _rot(onde: Control, t: String) -> Label:
	var l := Label.new()
	l.text = t
	l.add_theme_color_override("font_color", Color(0.8, 0.77, 0.7))
	onde.add_child(l)
	return l


func _caixa(onde: Control, nivel: int) -> VBoxContainer:
	var mc := MarginContainer.new()
	mc.add_theme_constant_override("margin_left", 18 * nivel)
	onde.add_child(mc)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 4)
	mc.add_child(v)
	return v


func _opcoes_reg(tipo: String, vazio: String) -> Array:
	var r: Array = [["", vazio]]
	if tipo == "regioes":
		for d: Dictionary in Registro.todos("regioes"):
			r.append([str(d["id"]), str(d.get("nome", d["id"]))])
		return r
	for d2: Dictionary in Registro.todos(tipo):
		if tipo == "especies" and not bool(d2.get("bicho", false)) and str(d2["id"]) != "humano":
			continue
		r.append([str(d2["id"]), str(d2.get("nome", d2.get("titulo", d2["id"])))])
	return r


func _opcao(onde: Control, itens: Array, atual_v: String, ao_mudar: Callable) -> OptionButton:
	var op := OptionButton.new()
	var sel := 0
	for it: Array in itens:
		op.add_item(str(it[1]))
		op.set_item_metadata(op.item_count - 1, str(it[0]))
		if str(it[0]) == atual_v:
			sel = op.item_count - 1
	if op.item_count > 0:
		op.select(sel)
	op.item_selected.connect(func(i: int) -> void: ao_mudar.call(str(op.get_item_metadata(i))))
	onde.add_child(op)
	return op


## Um parâmetro [chave, rótulo, tipo, padrão] de um dicionário em edição.
func _param(onde: Control, d: Dictionary, p: Array, nivel := 0) -> void:
	var k := str(p[0])
	var tipo := str(p[2])
	if not d.has(k):
		d[k] = p[3] if not (p[3] is Array or p[3] is Dictionary) else p[3].duplicate(true)
	var h := HBoxContainer.new()
	h.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var l := Label.new()
	l.text = str(p[1])
	l.custom_minimum_size = Vector2(230, 0)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	h.add_child(l)
	match tipo:
		"texto":
			var le := LineEdit.new()
			le.text = str(d[k])
			le.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			le.text_changed.connect(func(t: String) -> void: d[k] = t)
			le.focus_exited.connect(func() -> void: _gravar())
			le.text_submitted.connect(func(_t: String) -> void: _gravar())
			h.add_child(le)
		"numero":
			var s := SpinBox.new()
			s.min_value = -100000
			s.max_value = 100000
			s.step = 0.01 if absf(float(p[3])) < 2.0 and k in ["chance", "valor"] else 1.0
			s.value = float(d[k])
			s.custom_minimum_size = Vector2(110, 0)
			s.value_changed.connect(func(x: float) -> void:
				d[k] = x
				_gravar())
			h.add_child(s)
		"bool":
			var cb := CheckBox.new()
			cb.button_pressed = bool(d[k])
			cb.toggled.connect(func(on: bool) -> void:
				d[k] = on
				_gravar())
			h.add_child(cb)
		"comp":
			_opcao(h, [[">=", "≥"], [">", ">"], ["=", "="], ["!=", "≠"], ["<", "<"], ["<=", "≤"]], str(d[k]), func(x: String) -> void:
				d[k] = x
				_gravar())
		"clima":
			_opcao(h, Clima.TIPOS.map(func(t: String) -> Array: return [t, Clima.NOMES.get(t, t)]), str(d[k]), func(x: String) -> void:
				d[k] = x
				_gravar())
		"pessoa":
			var ps: Array = [["", "— escolha —"]]
			for hd: Dictionary in Registro.todos("habitantes"):
				ps.append([str(hd["id"]), str((hd.get("ficha", {}) as Dictionary).get("nome", hd["id"]))])
			_opcao(h, ps, str(d[k]), func(x: String) -> void:
				d[k] = x
				_gravar())
		"ponto":
			var arr: Array = d[k] if d[k] is Array else []
			for i in 3:
				var s2 := SpinBox.new()
				s2.min_value = -100000
				s2.max_value = 100000
				s2.step = 0.5
				s2.prefix = ["x", "y", "z"][i]
				s2.value = float(arr[i]) if arr.size() > i else 0.0
				s2.custom_minimum_size = Vector2(90, 0)
				var idx := i
				s2.value_changed.connect(func(x: float) -> void:
					var a2: Array = (d[k] as Array).duplicate() if d[k] is Array else []
					while a2.size() < 3:
						a2.append(0.0)
					a2[idx] = x
					d[k] = a2
					_gravar())
				h.add_child(s2)
			var limpar := Button.new()
			limpar.text = "vazio"
			limpar.tooltip_text = "Sem ponto: usa onde o evento aconteceu"
			limpar.pressed.connect(func() -> void:
				d[k] = []
				_gravar(true))
			h.add_child(limpar)
		"lista":
			var le2 := LineEdit.new()
			le2.text = ", ".join(d[k] if d[k] is Array else [])
			le2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			le2.text_submitted.connect(func(t: String) -> void:
				d[k] = Array(t.split(",")).map(func(x: String) -> String: return x.strip_edges()).filter(func(x: String) -> bool: return x != "")
				_gravar(true))
			le2.focus_exited.connect(func() -> void:
				d[k] = Array(le2.text.split(",")).map(func(x: String) -> String: return x.strip_edges()).filter(func(x: String) -> bool: return x != "")
				_gravar(true))
			h.add_child(le2)
		"condicoes":
			onde.add_child(h)
			if not d[k] is Dictionary or (d[k] as Dictionary).is_empty():
				d[k] = {"op": "E", "itens": []}
			_condicoes(onde, d[k], nivel + 1)
			return
		_:
			if TIPOS_REG.has(tipo):
				_opcao(h, _opcoes_reg(TIPOS_REG[tipo], "— nenhum —" if tipo in ["item", "magia", "missao"] and str(p[1]).contains("vazio") else "— escolha —"), str(d[k]), func(x: String) -> void:
					d[k] = x
					_gravar())
	onde.add_child(h)


func _botao(onde: Control, t: String, f: Callable) -> Button:
	var b := Button.new()
	b.text = t
	b.pressed.connect(f)
	onde.add_child(b)
	return b


# ================================================================ condições

func _condicoes(onde: Control, g: Dictionary, nivel: int) -> void:
	var v := _caixa(onde, nivel)
	if not g.has("itens"):
		g["itens"] = []
	var topo := HBoxContainer.new()
	v.add_child(topo)
	_opcao(topo, [["E", "Todas valem (E)"], ["OU", "Basta uma (OU)"]], str(g.get("op", "E")), func(x: String) -> void:
		g["op"] = x
		_gravar())
	_botao(topo, "+ Condição", func() -> void:
		(g["itens"] as Array).append({"tipo": "variavel", "nome": "", "comp": ">=", "valor": 1.0})
		_gravar(true))
	_botao(topo, "+ Grupo", func() -> void:
		(g["itens"] as Array).append({"op": "OU", "itens": []})
		_gravar(true))
	var itens: Array = g["itens"]
	for i in itens.size():
		var it: Dictionary = itens[i]
		var linha := HBoxContainer.new()
		v.add_child(linha)
		var nao := CheckBox.new()
		nao.text = "NÃO"
		nao.button_pressed = bool(it.get("nao", false))
		nao.toggled.connect(func(on: bool) -> void:
			it["nao"] = on
			_gravar())
		linha.add_child(nao)
		var idx := i
		if it.has("itens"):
			_rot(linha, "Grupo")
			_botao(linha, "✕", func() -> void:
				itens.remove_at(idx)
				_gravar(true))
			_condicoes(v, it, nivel + 1)
			continue
		var tipos: Array = Eventos.CONDICOES.keys().map(func(c: String) -> Array: return [c, Eventos.CONDICOES[c][0]])
		_opcao(linha, tipos, str(it.get("tipo", "")), func(x: String) -> void:
			var nao_v := bool(it.get("nao", false))
			it.clear()
			it["tipo"] = x
			it["nao"] = nao_v
			_gravar(true))
		_botao(linha, "✕", func() -> void:
			itens.remove_at(idx)
			_gravar(true))
		var pv := _caixa(v, 1)
		for p: Array in (Eventos.CONDICOES.get(str(it.get("tipo", "")), ["", []]) as Array)[1]:
			_param(pv, it, p, nivel + 1)


# ================================================================ ações

func _acoes(onde: Control, lista: Array, nivel: int) -> void:
	var v := _caixa(onde, nivel)
	for i in lista.size():
		var a: Dictionary = lista[i]
		var linha := HBoxContainer.new()
		v.add_child(linha)
		var n := Label.new()
		n.text = "%d." % (i + 1)
		n.custom_minimum_size = Vector2(26, 0)
		linha.add_child(n)
		var tipos: Array = Eventos.ACOES.keys().map(func(c: String) -> Array: return [c, Eventos.ACOES[c][0]])
		var idx := i
		_opcao(linha, tipos, str(a.get("tipo", "")), func(x: String) -> void:
			a.clear()
			a["tipo"] = x
			_gravar(true))
		_botao(linha, "↑", func() -> void:
			if idx > 0:
				var t: Variant = lista[idx - 1]
				lista[idx - 1] = lista[idx]
				lista[idx] = t
				_gravar(true))
		_botao(linha, "↓", func() -> void:
			if idx < lista.size() - 1:
				var t2: Variant = lista[idx + 1]
				lista[idx + 1] = lista[idx]
				lista[idx] = t2
				_gravar(true))
		_botao(linha, "✕", func() -> void:
			lista.remove_at(idx)
			_gravar(true))
		var pv := _caixa(v, 1)
		var tipo := str(a.get("tipo", ""))
		for p: Array in (Eventos.ACOES.get(tipo, ["", []]) as Array)[1]:
			_param(pv, a, p, nivel + 1)
		match tipo:
			"se", "chance":
				if not a.has("acoes"):
					a["acoes"] = []
				if not a.has("senao"):
					a["senao"] = []
				_rot(pv, "Então:")
				_acoes(pv, a["acoes"], 1)
				_rot(pv, "Senão:")
				_acoes(pv, a["senao"], 1)
			"repetir":
				if not a.has("acoes"):
					a["acoes"] = []
				_rot(pv, "Fazer:")
				_acoes(pv, a["acoes"], 1)
			"escolha":
				var ops: Array = a.get("opcoes", [])
				if not a.has("ramos"):
					a["ramos"] = []
				var ramos: Array = a["ramos"]
				while ramos.size() < ops.size():
					ramos.append([])
				for j in ops.size():
					_rot(pv, "Se escolher \"%s\":" % ops[j])
					_acoes(pv, ramos[j], 1)
	_botao(v, "+ Ação", func() -> void:
		lista.append({"tipo": "mensagem", "texto": ""})
		_gravar(true))


# ================================================================ evento

func _montar_dir() -> void:
	if _dir == null:
		return
	for c: Node in _dir.get_children():
		c.queue_free()
	if _ed.is_empty():
		var l := Label.new()
		l.text = "Ainda não há nada aqui. Crie com \"+ Novo\"."
		_dir.add_child(l)
		return
	if secao == "missoes":
		_montar_missao()
		return
	if secao == "encontros":
		_montar_encontro()
		return
	if secao == "ameacas":
		_montar_ameaca()
		return
	var ev := _ed
	_resumo = RichTextLabel.new()
	_resumo.bbcode_enabled = true
	_resumo.fit_content = true
	_resumo.add_theme_color_override("default_color", Color("e2c27a"))
	_dir.add_child(_resumo)
	_atualizar_resumo()
	var hn := HBoxContainer.new()
	_dir.add_child(hn)
	_param(hn, ev, ["nome", "Nome", "texto", ""])
	var at := CheckBox.new()
	at.text = "Ligado"
	at.button_pressed = bool(ev.get("ativo", true))
	at.toggled.connect(func(on: bool) -> void:
		ev["ativo"] = on
		_gravar())
	hn.add_child(at)
	# 1. Quando?
	_titulo(_dir, "1. Quando?")
	if not ev.has("quando"):
		ev["quando"] = {"gatilho": "entrar_area"}
	var q: Dictionary = ev["quando"]
	var gats: Array = Eventos.GATILHOS.keys().map(func(g: String) -> Array: return [g, Eventos.GATILHOS[g][0]])
	_opcao(_dir, gats, str(q.get("gatilho", "")), func(x: String) -> void:
		q.clear()
		q["gatilho"] = x
		_gravar(true))
	for p: Array in (Eventos.GATILHOS.get(str(q.get("gatilho", "")), ["", "", []]) as Array)[2]:
		_param(_dir, q, p)
	# 2. Onde?
	_titulo(_dir, "2. Onde?")
	if not ev.has("onde"):
		ev["onde"] = {"tipo": "qualquer"}
	var o: Dictionary = ev["onde"]
	_opcao(_dir, [["qualquer", "Em qualquer lugar"], ["regiao", "Numa região (desenhada no editor de mundo)"], ["area", "Num círculo (ponto e raio)"]],
		str(o.get("tipo", "qualquer")), func(x: String) -> void:
			o["tipo"] = x
			_gravar(true))
	match str(o.get("tipo", "qualquer")):
		"regiao":
			_param(_dir, o, ["regiao", "Região", "regiao", ""])
		"area":
			_param(_dir, o, ["centro", "Centro", "ponto", [0, 0, 0]])
			_param(_dir, o, ["raio", "Raio (m)", "numero", 10.0])
	# 3. Com quem?
	_titulo(_dir, "3. Com quem?")
	if not ev.has("quem"):
		ev["quem"] = {"tipo": "jogador"}
	var qm: Dictionary = ev["quem"]
	_opcao(_dir, [["jogador", "O jogador"], ["qualquer", "Qualquer um (gente ou bicho)"], ["pessoas", "Qualquer pessoa"], ["pessoa", "Uma pessoa"],
		["profissao", "Quem tem a profissão"], ["especie", "Uma espécie (bichos)"], ["reino", "Quem é do reino"]], str(qm.get("tipo", "jogador")), func(x: String) -> void:
			qm["tipo"] = x
			qm["valor"] = ""
			_gravar(true))
	match str(qm.get("tipo", "")):
		"pessoa": _param(_dir, qm, ["valor", "Pessoa", "pessoa", ""])
		"profissao": _param(_dir, qm, ["valor", "Profissão", "profissao", ""])
		"especie": _param(_dir, qm, ["valor", "Espécie", "especie", ""])
		"reino": _param(_dir, qm, ["valor", "Reino", "reino", ""])
	# 4. Condições
	_titulo(_dir, "4. Sob quais condições?")
	if not ev.get("condicoes") is Dictionary or (ev["condicoes"] as Dictionary).is_empty():
		ev["condicoes"] = {"op": "E", "itens": []}
	_condicoes(_dir, ev["condicoes"], 0)
	# 5. O que acontece?
	_titulo(_dir, "5. O que acontece?")
	if not ev.has("acoes"):
		ev["acoes"] = []
	_acoes(_dir, ev["acoes"], 0)
	# 6. O que muda depois?
	_titulo(_dir, "6. O que muda depois?")
	if not ev.has("depois"):
		ev["depois"] = {"escopo": "uma_vez"}
	var dp: Dictionary = ev["depois"]
	_opcao(_dir, Eventos.ESCOPOS.keys().map(func(e: String) -> Array: return [e, Eventos.ESCOPOS[e]]), str(dp.get("escopo", "uma_vez")), func(x: String) -> void:
		dp["escopo"] = x
		_gravar())
	_param(_dir, dp, ["cooldown", "Intervalo mínimo (minutos do mundo)", "numero", 0.0])
	_param(_dir, dp, ["max_vezes", "No máximo (vezes; 0 = sem limite)", "numero", 0.0])
	# detalhes
	_titulo(_dir, "Detalhes", 15)
	_param(_dir, ev, ["prioridade", "Prioridade (maior ganha na disputa)", "numero", 0.0])
	_param(_dir, ev, ["chance", "Chance de acontecer (0 a 1)", "numero", 1.0])
	_param(_dir, ev, ["grupo_exclusao", "Grupo de exclusão (só um do grupo por vez)", "texto", ""])
	# testar
	_dir.add_child(HSeparator.new())
	var hb := HBoxContainer.new()
	_dir.add_child(hb)
	_botao(hb, "Validar", _validar)
	_botao(hb, "Testar", func() -> void: _testar(false))
	_botao(hb, "Testar forçando as condições", func() -> void: _testar(true))
	_saida = RichTextLabel.new()
	_saida.bbcode_enabled = true
	_saida.fit_content = true
	_dir.add_child(_saida)


func _atualizar_resumo() -> void:
	if _resumo and is_instance_valid(_resumo) and secao == "eventos":
		_resumo.text = "[b]Resumo:[/b] " + Eventos.resumo(_ed)


func _validar() -> void:
	var v := Eventos.validar(_ed)
	var t := ""
	for e: String in v["erros"]:
		t += "[color=#e06060]✕ %s[/color]\n" % e
	for a: String in v["avisos"]:
		t += "[color=#e2c27a]! %s[/color]\n" % a
	if t == "":
		t = "[color=#7fd07f]✓ Tudo certo.[/color]"
	_saida.text = t


func _testar(forcar: bool) -> void:
	_gravar()
	var linhas := Eventos.testar(atual, forcar)
	var t := "[b]Teste[/b] (nada do mundo muda):\n"
	for l: Dictionary in linhas:
		t += "%s %s — %s\n" % ["•" if bool(l["ok"]) else "✕", str(l.get("acao", "")), str(l.get("motivo", ""))]
	_saida.text = t


# ================================================================ missão

func _montar_missao() -> void:
	var m := _ed
	_param(_dir, m, ["titulo", "Título", "texto", ""])
	_param(_dir, m, ["descricao", "Descrição (vai para o diário)", "texto", ""])
	_param(_dir, m, ["posicao", "Marca na bússola (opcional)", "ponto", []])
	_param(_dir, m, ["repetivel", "Pode ser feita de novo", "bool", false])
	_titulo(_dir, "Objetivos")
	var com_saidas := not (m.get("resolucoes", []) as Array).is_empty()
	var modo := CheckBox.new()
	modo.text = "Tem mais de uma saída (cada uma com seus objetivos e recompensa)"
	modo.button_pressed = com_saidas
	modo.toggled.connect(func(on: bool) -> void:
		if on:
			m["resolucoes"] = [{"nome": "Saída 1", "objetivos": m.get("objetivos", []).duplicate(true), "recompensa": m.get("recompensa", {}).duplicate(true)},
				{"nome": "Saída 2", "objetivos": [], "recompensa": {}}]
			m["objetivos"] = []
		else:
			var r0: Dictionary = (m.get("resolucoes", [{}]) as Array)[0]
			m["objetivos"] = r0.get("objetivos", []).duplicate(true)
			m.erase("resolucoes")
		_gravar(true))
	_dir.add_child(modo)
	if com_saidas:
		var rs: Array = m["resolucoes"]
		for i in rs.size():
			var r: Dictionary = rs[i]
			var cx := _caixa(_dir, 1)
			var h := HBoxContainer.new()
			cx.add_child(h)
			_param(h, r, ["nome", "Saída", "texto", ""])
			var idx := i
			_botao(h, "✕", func() -> void:
				rs.remove_at(idx)
				_gravar(true))
			if not r.has("objetivos"):
				r["objetivos"] = []
			_objetivos(cx, r["objetivos"])
			_rot(cx, "Recompensa desta saída")
			if not r.has("recompensa"):
				r["recompensa"] = {}
			_recompensa(cx, r["recompensa"])
			_param(cx, r, ["evento", "Depois dispara o evento", "evento", ""])
		_botao(_dir, "+ Saída", func() -> void:
			rs.append({"nome": "Saída %d" % (rs.size() + 1), "objetivos": [], "recompensa": {}})
			_gravar(true))
	else:
		if not m.has("objetivos"):
			m["objetivos"] = []
		_objetivos(_dir, m["objetivos"])
		_titulo(_dir, "Recompensa (paga uma vez só)")
		if not m.has("recompensa"):
			m["recompensa"] = {}
		_recompensa(_dir, m["recompensa"])
		_param(_dir, m, ["evento", "Depois de cumprir, dispara o evento", "evento", ""])
	_titulo(_dir, "Falha")
	if not m.has("falha"):
		m["falha"] = {}
	_param(_dir, m["falha"], ["prazo_dias", "Prazo (dias; 0 = sem prazo)", "numero", 0.0])
	_param(_dir, m["falha"], ["evento", "Se falhar, dispara o evento", "evento", ""])
	_dir.add_child(HSeparator.new())
	_saida = RichTextLabel.new()
	_saida.bbcode_enabled = true
	_saida.fit_content = true
	_dir.add_child(_saida)
	_botao(_dir, "Validar", func() -> void:
		var erros: Array = []
		var tem_obj := not (m.get("objetivos", []) as Array).is_empty() or (m.get("resolucoes", []) as Array).any(func(r2: Dictionary) -> bool: return not (r2.get("objetivos", []) as Array).is_empty())
		if not tem_obj:
			erros.append("A missão não tem como terminar: falta objetivo.")
		for ref: String in [str(m.get("evento", "")), str((m.get("falha", {}) as Dictionary).get("evento", ""))]:
			if ref != "" and not Registro.existe("eventos", ref):
				erros.append("Evento \"%s\" não existe." % ref)
		_saida.text = "[color=#7fd07f]✓ Tudo certo.[/color]" if erros.is_empty() else "\n".join(erros.map(func(e: String) -> String: return "[color=#e06060]✕ %s[/color]" % e)))


func _objetivos(onde: Control, lista: Array) -> void:
	var v := _caixa(onde, 1)
	for i in lista.size():
		var o: Dictionary = lista[i]
		var linha := HBoxContainer.new()
		v.add_child(linha)
		var idx := i
		_opcao(linha, Missoes.TIPOS_OBJETIVO.keys().map(func(t: String) -> Array: return [t, Missoes.TIPOS_OBJETIVO[t]]), str(o.get("tipo", "")), func(x: String) -> void:
			o.clear()
			o["tipo"] = x
			_gravar(true))
		var op := CheckBox.new()
		op.text = "opcional"
		op.button_pressed = bool(o.get("opcional", false))
		op.toggled.connect(func(on: bool) -> void:
			o["opcional"] = on
			_gravar())
		linha.add_child(op)
		_botao(linha, "✕", func() -> void:
			lista.remove_at(idx)
			_gravar(true))
		var pv := _caixa(v, 1)
		for p: Array in OBJETIVOS.get(str(o.get("tipo", "")), []):
			_param(pv, o, p, 1)
		_param(pv, o, ["texto", "Texto no diário (vazio = automático)", "texto", ""])
	_botao(v, "+ Objetivo", func() -> void:
		lista.append({"tipo": "coletar", "item": "", "qtd": 1.0})
		_gravar(true))


func _recompensa(onde: Control, rec: Dictionary) -> void:
	var v := _caixa(onde, 1)
	_param(v, rec, ["ouro", "Ouro", "numero", 0.0])
	_param(v, rec, ["xp", "Experiência", "numero", 0.0])
	_param(v, rec, ["renome", "Renome", "numero", 0.0])
	_param(v, rec, ["reino", "Reputação no reino", "reino", ""])
	_param(v, rec, ["reputacao", "Quanto de reputação", "numero", 0.0])
	if not rec.has("itens"):
		rec["itens"] = []
	var itens: Array = rec["itens"]
	for i in itens.size():
		var h := HBoxContainer.new()
		v.add_child(h)
		var par: Array = itens[i]
		var idx := i
		_opcao(h, _opcoes_reg("itens", "— item —"), str(par[0]), func(x: String) -> void:
			par[0] = x
			_gravar())
		var s := SpinBox.new()
		s.min_value = 1
		s.max_value = 999
		s.value = float(par[1])
		s.value_changed.connect(func(x: float) -> void:
			par[1] = int(x)
			_gravar())
		h.add_child(s)
		_botao(h, "✕", func() -> void:
			itens.remove_at(idx)
			_gravar(true))
	_botao(v, "+ Item de recompensa", func() -> void:
		itens.append(["pao_rustico", 1])
		_gravar(true))


# ================================================================ log

func _montar_log() -> void:
	var v := VBoxContainer.new()
	v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_box.add_child(v)
	var hb := HBoxContainer.new()
	v.add_child(hb)
	_botao(hb, "Atualizar", _montar)
	_botao(hb, "Exportar relatório", _exportar)
	_botao(hb, "Limpar log", func() -> void:
		Eventos.log.clear()
		_montar())
	var info := Label.new()
	info.text = "  Variáveis: %s" % (", ".join(Eventos.variaveis.keys().map(func(k: String) -> String: return "%s = %s" % [k, str(Eventos.variaveis[k])])) if not Eventos.variaveis.is_empty() else "nenhuma")
	hb.add_child(info)
	var rol := ScrollContainer.new()
	rol.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(rol)
	var t := RichTextLabel.new()
	t.bbcode_enabled = true
	t.fit_content = true
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rol.add_child(t)
	var linhas: Array = Eventos.log.duplicate()
	linhas.reverse()
	var s := ""
	for l: Dictionary in linhas:
		s += "[color=#8a8478]dia %d %s · #%d[/color]  %s[b]%s[/b] %s — %s%s\n" % [int(l["dia"]), l["hora"], int(l["correlacao"]), "" if bool(l["ok"]) else "[color=#e06060]✕[/color] ",
			l["nome"], l["acao"], l["motivo"], " [color=#8a8478](teste)[/color]" if bool(l.get("teste", false)) else ""]
	t.text = s if s != "" else "Nada ainda. O log enche quando o jogo roda (ou quando você testa um evento)."


func _exportar() -> void:
	var caminho := Projeto.caminho("relatorio_eventos.txt") if Projeto.aberto_algum() else "user://relatorio_eventos.txt"
	var f := FileAccess.open(caminho, FileAccess.WRITE)
	if f == null:
		return
	f.store_line("Relatório de eventos — %s" % Time.get_datetime_string_from_system())
	f.store_line("Variáveis: %s" % JSON.stringify(Eventos.variaveis))
	for l: Dictionary in Eventos.log:
		f.store_line("dia %d %s | #%d | %s | %s | %s | %s | %s" % [int(l["dia"]), l["hora"], int(l["correlacao"]), l["regra"], l["entidade"], l["acao"], l["motivo"], "ok" if bool(l["ok"]) else "falhou"])
	for ev: Dictionary in Registro.todos("eventos"):
		var v := Eventos.validar(ev)
		f.store_line("%s: %d erros, %d avisos — %s" % [ev["id"], (v["erros"] as Array).size(), (v["avisos"] as Array).size(), Eventos.resumo(ev)])
	f.close()



# ================================================================ encontros

## Tabela de encontros do diretor: a cada hora do mundo, perto do jogador,
## um encontro que vale (lugar, hora, estação, tempo, intervalo e limite) pode
## disparar o evento dele, a uns tantos metros do jogador.
## A ameaça grande: capítulos em ordem. Cada um pode dar uma missão e disparar
## um evento; o próximo começa quando a missão do anterior termina.
func _montar_ameaca() -> void:
	var a := _ed
	var l := Label.new()
	l.text = "A história da ameaça é sua: escreva os capítulos, escolha a missão de cada um (aba Missões) e o evento que acontece quando ele começa. Ligue para ela começar no jogo."
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.modulate = Color(1, 1, 1, 0.7)
	_dir.add_child(l)
	_param(_dir, a, ["nome", "Nome", "texto", ""])
	_param(_dir, a, ["ativa", "Ligada (começa no jogo)", "bool", false])
	if not a.get("capitulos") is Array:
		a["capitulos"] = []
	var caps: Array = a["capitulos"]
	for i in caps.size():
		var c: Dictionary = caps[i]
		var v := _caixa(_dir, 1)
		var topo := HBoxContainer.new()
		v.add_child(topo)
		_rot(topo, "Capítulo %d" % (i + 1)).add_theme_color_override("font_color", Color("e2c27a"))
		var idx := i
		_botao(topo, "▲", func() -> void:
			if idx > 0:
				var tmp: Variant = caps[idx - 1]
				caps[idx - 1] = caps[idx]
				caps[idx] = tmp
				_gravar(true))
		_botao(topo, "▼", func() -> void:
			if idx < caps.size() - 1:
				var tmp2: Variant = caps[idx + 1]
				caps[idx + 1] = caps[idx]
				caps[idx] = tmp2
				_gravar(true))
		_botao(topo, "✕", func() -> void:
			caps.remove_at(idx)
			_gravar(true))
		_param(v, c, ["titulo", "Título", "texto", ""])
		var tx := TextEdit.new()
		tx.text = str(c.get("texto", ""))
		tx.placeholder_text = "O que o jogador lê no diário neste capítulo"
		tx.custom_minimum_size = Vector2(0, 70)
		tx.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
		tx.focus_exited.connect(func() -> void:
			if tx.text != str(c.get("texto", "")):
				c["texto"] = tx.text
				_gravar())
		v.add_child(tx)
		_param(v, c, ["missao", "Missão do capítulo (vazio = passa direto)", "missao", ""])
		_param(v, c, ["evento", "Evento quando começa (vazio = nenhum)", "evento", ""])
	_botao(_dir, "+ Capítulo", func() -> void:
		caps.append({"titulo": "Capítulo %d" % (caps.size() + 1), "texto": "", "missao": "", "evento": ""})
		_gravar(true))
	var estado := Missoes.ameaca
	var info := Label.new()
	info.text = ("No jogo agora: capítulo %d." % (int(estado.get("capitulo", 0)) + 1)) if str(estado.get("id", "")) == str(a.get("id", "")) else ("Já foi vencida." if (Missoes.ameaca_vencidas as Array).has(str(a.get("id", ""))) else "Ainda não começou.")
	info.modulate = Color(1, 1, 1, 0.6)
	_dir.add_child(info)


func _montar_encontro() -> void:
	var e := _ed
	var l := Label.new()
	l.text = "O diretor olha uma vez por hora do mundo. Cada encontro que vale agora entra no sorteio pelo peso; o escolhido dispara o evento dele perto do jogador."
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.modulate = Color(1, 1, 1, 0.7)
	_dir.add_child(l)
	_param(_dir, e, ["nome", "Nome", "texto", ""])
	_param(_dir, e, ["ativo", "Ligado", "bool", true])
	_param(_dir, e, ["evento", "Evento que dispara", "evento", ""])
	_titulo(_dir, "Onde")
	if not e.has("onde"):
		e["onde"] = {"tipo": "qualquer"}
	var o: Dictionary = e["onde"]
	_opcao(_dir, [["qualquer", "Em qualquer lugar"], ["regiao", "Numa região"], ["bioma", "Num bioma"], ["area", "Num círculo"]], str(o.get("tipo", "qualquer")), func(x: String) -> void:
		o["tipo"] = x
		_gravar(true))
	match str(o.get("tipo", "")):
		"regiao": _param(_dir, o, ["regiao", "Região", "regiao", ""])
		"bioma":
			var bs: Array = Registro.todos("biomas").map(func(b: Dictionary) -> Array: return [str(b["id"]), str(b.get("nome", b["id"]))])
			_opcao(_dir, bs, str(o.get("bioma", "")), func(x: String) -> void:
				o["bioma"] = x
				_gravar())
		"area":
			_param(_dir, o, ["centro", "Centro", "ponto", [0, 0, 0]])
			_param(_dir, o, ["raio", "Raio (m)", "numero", 50.0])
	_titulo(_dir, "Quando")
	if not e.get("hora") is Array:
		e["hora"] = [0, 24]
	var hs: Array = e["hora"]
	var hh := {"de": hs[0], "ate": hs[1]}
	for par: Array in [["de", "Das (hora)"], ["ate", "Até (hora)"]]:
		var h := HBoxContainer.new()
		_rot(h, str(par[1])).custom_minimum_size = Vector2(230, 0)
		var sp := SpinBox.new()
		sp.max_value = 24
		sp.value = float(hh[par[0]])
		var idx := 0 if par[0] == "de" else 1
		sp.value_changed.connect(func(x: float) -> void:
			hs[idx] = x
			_gravar())
		h.add_child(sp)
		_dir.add_child(h)
	_param(_dir, e, ["estacao", "Estação (0 a 3; -1 = qualquer)", "numero", -1.0])
	var cl: Array = [["", "Qualquer tempo"]]
	cl.append_array(Clima.TIPOS.map(func(t: String) -> Array: return [t, Clima.NOMES.get(t, t)]))
	_opcao(_dir, cl, str(e.get("clima", "")), func(x: String) -> void:
		e["clima"] = x
		_gravar())
	_titulo(_dir, "Quanto")
	_param(_dir, e, ["peso", "Peso no sorteio", "numero", 1.0])
	_param(_dir, e, ["chance", "Chance por hora (0 a 1)", "numero", 0.25])
	_param(_dir, e, ["intervalo_h", "Intervalo mínimo (horas)", "numero", 24.0])
	_param(_dir, e, ["max_por_dia", "No máximo por dia", "numero", 1.0])
	_param(_dir, e, ["distancia", "A quantos metros do jogador", "numero", 25.0])
