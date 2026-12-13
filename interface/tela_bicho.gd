class_name TelaBicho
extends TelaJogo
## Um bicho de perto: dar comida (domesticar), tirar leite ou lã, dar ordens
## ao seu bicho, pôr a sela e montar.

var jogador: Pessoa
var bicho: Bicho
var _v: VBoxContainer
var _msg: Label


func _init() -> void:
	super()
	margem = Vector2(380, 150)


func montar() -> void:
	titulo = str(bicho.ficha.get("nome", "Bicho"))
	_v = VBoxContainer.new()
	_v.set_anchors_preset(Control.PRESET_FULL_RECT)
	_v.add_theme_constant_override("separation", 8)
	conteudo.add_child(_v)
	_atualizar()


func _botao(texto: String, f: Callable) -> void:
	var b := Button.new()
	b.text = texto
	b.pressed.connect(func() -> void:
		f.call()
		if is_instance_valid(self) and not _fechando:
			_atualizar())
	_v.add_child(b)


func _avisar(t: String) -> void:
	_msg_texto = t


var _msg_texto := ""


func _atualizar() -> void:
	for c: Node in _v.get_children():
		c.queue_free()
	_moldura.queue_redraw()
	var dm := bicho.dom()
	var info := Label.new()
	var idade := Idade.anos(bicho.ficha)
	var maior := float(bicho.especie.get("maioridade", 1.0))
	info.text = "%s · %s · %s\nVida %d/%d · Fome %d%% · Sede %d%% · Nível %d" % [bicho.especie.get("nome", ""), "filhote" if idade < maior else "adulto", str(dm.get("estado", "selvagem")),
		int(bicho.atributos.vida), int(bicho.atributos.valor("vida_max")), int(float(bicho.ficha.get("fome", 50.0))), int(float(bicho.ficha.get("sede", 100.0))), int(bicho.ficha.get("nivel", 1))]
	_v.add_child(info)
	var eu := str(jogador.ficha.get("id", ""))
	var meu := bicho.dono_id() == eu
	# comida
	var tem_comida := false
	for cid: String in bicho.comidas():
		var q := Inventario.quantos(jogador.ficha, cid)
		if q > 0:
			tem_comida = true
			var c2 := cid
			_botao("Dar %s (você tem %d)" % [Inventario.item(cid).get("nome", cid), q], func() -> void:
				_avisar(bicho.alimentar(jogador, c2))
				jogador.corpo.tocar("interagir", 0.15))
	if not tem_comida and not meu:
		var dica := Label.new()
		var nomes: Array = bicho.comidas().map(func(x: String) -> String: return str(Inventario.item(x).get("nome", x)))
		dica.text = "Não se deixa domesticar." if nomes.is_empty() else "Come na mão: %s." % ", ".join(nomes)
		dica.modulate = Color(1, 1, 1, 0.7)
		_v.add_child(dica)
	# produção
	var m := bicho.colheita()
	if m != "":
		_botao({"ordenhar": "Tirar leite", "tosquiar": "Tosquiar"}.get(m, "Colher"), func() -> void:
			_avisar(bicho.colher(jogador))
			jogador.corpo.tocar("colher", 0.15))
	# ordens e montaria
	if meu:
		var h := HBoxContainer.new()
		for par: Array in [["seguir", "Me siga"], ["esperar", "Espere aqui"], ["solto", "Fique à vontade"]]:
			var b := Button.new()
			b.text = str(par[1])
			b.toggle_mode = true
			b.button_pressed = str(bicho.ficha.get("ordem", "solto")) == str(par[0])
			var o := str(par[0])
			b.pressed.connect(func() -> void:
				bicho.ficha["ordem"] = o
				if o == "solto":
					var mb := bicho.get_node_or_null("MenteBicho") as MenteBicho
					if mb:
						mb.lar = bicho.global_position
				_atualizar())
			h.add_child(b)
		_v.add_child(h)
		# treino com o dono: especialidade e treinar junto
		var rg := TreinoBicho.regras()
		var esps: Dictionary = rg["especialidades"]
		var lt := Label.new()
		var esp_atual := TreinoBicho.especialidade(bicho)
		var graus: Array = rg["graus"]
		var prox := ""
		for lim: Variant in graus:
			if int(bicho.ficha.get("treinos_dono", 0)) < int(lim):
				prox = " · próximo grau em %d" % (int(lim) - int(bicho.ficha.get("treinos_dono", 0)))
				break
		lt.text = "Treino: %s · grau %d · %d treinos%s" % [str((esps.get(esp_atual, {}) as Dictionary).get("nome", "nenhum")), TreinoBicho.grau(bicho), int(bicho.ficha.get("treinos_dono", 0)), prox]
		_v.add_child(lt)
		var he := HBoxContainer.new()
		for eid: String in esps:
			var be := Button.new()
			be.text = str((esps[eid] as Dictionary).get("nome", eid))
			be.toggle_mode = true
			be.button_pressed = esp_atual == eid
			var esc := eid
			be.pressed.connect(func() -> void:
				TreinoBicho.escolher(bicho, esc)
				_atualizar())
			he.add_child(be)
		_v.add_child(he)
		if esp_atual != "":
			_botao("Treinar junto (%d min)" % int(rg["minutos"]), func() -> void:
				var t := TreinoBicho.treinar(jogador, bicho)
				_avisar(t.trim_prefix("!")))
		var mt := bicho.especie.get("montaria", {}) as Dictionary
		if not mt.is_empty():
			var sela := str((bicho.ficha.get("equip", {}) as Dictionary).get("sela", ""))
			if sela == "" and Inventario.quantos(jogador.ficha, "sela") > 0:
				_botao("Pôr a sela", func() -> void:
					Inventario.tirar(jogador.ficha, "sela", 1)
					var eq: Dictionary = bicho.ficha.get("equip", {})
					eq["sela"] = "sela"
					bicho.ficha["equip"] = eq
					bicho.atualizar_sela()
					_avisar("Sela posta."))
			elif sela != "":
				_botao("Tirar a sela", func() -> void:
					(bicho.ficha["equip"] as Dictionary).erase("sela")
					bicho.atualizar_sela()
					Inventario.dar(jogador.ficha, "sela", 1)
					_avisar("Sela de volta na bolsa."))
			var pode := bicho.pode_montar(jogador)
			if pode == "":
				_botao("Montar", func() -> void:
					fechar()
					jogador.montar(bicho))
			else:
				var l := Label.new()
				l.text = pode
				l.modulate = Color(1, 1, 1, 0.7)
				_v.add_child(l)
	_msg = Label.new()
	_msg.text = _msg_texto
	_msg.add_theme_color_override("font_color", Color("e2c27a"))
	_msg.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_v.add_child(_msg)
