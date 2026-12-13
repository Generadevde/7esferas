class_name TelaFaccao
extends TelaJogo
## Organização: fundar a facção em poucos cliques; membros com cargo e
## lealdade; tesouro (depositar o seu ouro), salário diário e a ordem para o
## grupo. Ao lado, o quadro de procurados (o que se sabe).

var jogador: Pessoa
var _v: VBoxContainer
var _quadro: VBoxContainer


func _init() -> void:
	super()
	titulo = "Organização"
	margem = Vector2(110, 50)


func montar() -> void:
	var h := HBoxContainer.new()
	h.set_anchors_preset(Control.PRESET_FULL_RECT)
	h.add_theme_constant_override("separation", 24)
	conteudo.add_child(h)
	var rol := ScrollContainer.new()
	rol.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(rol)
	_v = VBoxContainer.new()
	_v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rol.add_child(_v)
	var rol2 := ScrollContainer.new()
	rol2.custom_minimum_size = Vector2(380, 0)
	h.add_child(rol2)
	_quadro = VBoxContainer.new()
	_quadro.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rol2.add_child(_quadro)
	_atualizar()


var _msg_diplo := ""


func _atualizar() -> void:
	for c: Node in _v.get_children():
		c.queue_free()
	for c2: Node in _quadro.get_children():
		c2.queue_free()
	var fa := Faccoes.de(jogador.ficha)
	if fa.is_empty():
		_v.add_child(Config.titulo("Fundar uma facção", 20))
		var nome := LineEdit.new()
		nome.placeholder_text = "Nome"
		_v.add_child(nome)
		var tipo := OptionButton.new()
		for t: String in Faccoes.TIPOS:
			tipo.add_item(t)
		_v.add_child(tipo)
		var b := Button.new()
		b.text = "Fundar"
		b.pressed.connect(func() -> void:
			if nome.text.strip_edges() == "":
				return
			Faccoes.fundar(jogador.ficha, nome.text.strip_edges(), Faccoes.TIPOS[tipo.selected])
			_atualizar())
		_v.add_child(b)
	else:
		_v.add_child(Config.titulo("%s (%s)" % [fa.get("nome", ""), fa.get("tipo", "")], 20))
		var info := Label.new()
		info.text = "Tesouro: %d de ouro  ·  Salário: %d por dia  ·  %d membros  ·  Seu ouro: %d" % [int(fa.get("tesouro", 0)), int(fa.get("salario", 0)), (fa.get("membros", {}) as Dictionary).size(), Inventario.ouro(jogador.ficha)]
		_v.add_child(info)
		var hb := HBoxContainer.new()
		var dep := SpinBox.new()
		dep.max_value = maxf(1, Inventario.ouro(jogador.ficha))
		dep.value = mini(50, Inventario.ouro(jogador.ficha))
		hb.add_child(dep)
		var bd := Button.new()
		bd.text = "Pôr no tesouro"
		bd.pressed.connect(func() -> void:
			var q := int(dep.value)
			if Inventario.mudar_ouro(jogador.ficha, -q):
				fa["tesouro"] = int(fa.get("tesouro", 0)) + q
			_atualizar())
		hb.add_child(bd)
		var ls := Label.new()
		ls.text = "   Salário por dia:"
		hb.add_child(ls)
		var sal := SpinBox.new()
		sal.max_value = 500
		sal.custom_minimum_size = Vector2(90, 0)
		sal.value = int(fa.get("salario", 0))
		sal.value_changed.connect(func(x: float) -> void: fa["salario"] = int(x))
		hb.add_child(sal)
		_v.add_child(hb)
		var ho := HBoxContainer.new()
		var lo := Label.new()
		lo.text = "Ordem para o grupo:"
		ho.add_child(lo)
		var op := OptionButton.new()
		var ks := Faccoes.ORDENS.keys()
		for k: String in ks:
			op.add_item(str(Faccoes.ORDENS[k]))
		op.select(maxi(0, ks.find(str(fa.get("ordem", "livre")))))
		op.item_selected.connect(func(i: int) -> void:
			fa["ordem"] = ks[i]
			if ks[i] == "defender":
				fa["ordem_pos"] = [jogador.global_position.x, jogador.global_position.y, jogador.global_position.z])
		ho.add_child(op)
		_v.add_child(ho)
		_v.add_child(HSeparator.new())
		var fichas := Sociedade.atual.fichas_todas() if Sociedade.atual else {}
		for id: String in (fa.get("membros", {}) as Dictionary):
			var m := HBoxContainer.new()
			var f: Dictionary = fichas.get(id, {})
			var nl := Label.new()
			nl.text = str(f.get("nome", id)) if not f.is_empty() else (str(jogador.ficha.get("nome", "")) + " (você)" if id == str(jogador.ficha.get("id", "")) else id)
			nl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			m.add_child(nl)
			var cargo := OptionButton.new()
			for c3: String in Faccoes.CARGOS:
				cargo.add_item(c3)
			cargo.select(maxi(0, Faccoes.CARGOS.find(str(fa["membros"][id]))))
			cargo.disabled = id == str(fa.get("lider", ""))
			var mid := id
			cargo.item_selected.connect(func(i: int) -> void: fa["membros"][mid] = Faccoes.CARGOS[i])
			m.add_child(cargo)
			var leal := Label.new()
			leal.text = "lealdade %d%%" % int(float((fa.get("lealdade", {}) as Dictionary).get(id, 1.0)) * 100.0) if id != str(fa.get("lider", "")) else ""
			leal.custom_minimum_size = Vector2(110, 0)
			m.add_child(leal)
			_v.add_child(m)
		# diplomacia com as outras facções (quem manda é o líder)
		if Sociedade.atual and str(fa.get("lider", "")) == str(jogador.ficha.get("id", "")):
			_v.add_child(HSeparator.new())
			_v.add_child(Config.titulo("Outras facções", 17))
			var soc := Sociedade.atual
			var nenhuma := true
			for oid: String in soc.faccoes:
				if oid == str(fa.get("id", "")):
					continue
				nenhuma = false
				var of: Dictionary = soc.faccoes[oid]
				var est := Diplomacia.faccao_estado(soc, str(fa["id"]), oid)
				var hd := HBoxContainer.new()
				var ld := Label.new()
				ld.text = "%s (%s) — %s" % [of.get("nome", oid), of.get("tipo", ""), {"aliado": "aliada", "inimigo": "inimiga", "neutro": "neutra"}.get(est, est)]
				ld.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				hd.add_child(ld)
				for par: Array in [["aliado", "Propor aliança"], ["neutro", "Fazer as pazes"], ["inimigo", "Declarar inimiga"]]:
					if str(par[0]) == est:
						continue
					var bp := Button.new()
					bp.text = str(par[1])
					var prop := str(par[0])
					var o2 := oid
					bp.pressed.connect(func() -> void:
						_msg_diplo = Diplomacia.propor_faccao(soc, str(fa["id"]), o2, prop, jogador.ficha)
						_atualizar())
					hd.add_child(bp)
				_v.add_child(hd)
			if nenhuma:
				var ln := Label.new()
				ln.text = "Nenhuma outra facção conhecida."
				_v.add_child(ln)
			if _msg_diplo != "":
				var lm := Label.new()
				lm.text = _msg_diplo
				lm.add_theme_color_override("font_color", Color("e2c27a"))
				_v.add_child(lm)
	# quadro de procurados
	_quadro.add_child(Config.titulo("Procurados", 20))
	var n := 0
	if Sociedade.atual:
		for pid: String in Sociedade.atual.procurados:
			var pr: Dictionary = Sociedade.atual.procurados[pid]
			if str(pr.get("situacao", "")) != "procurado":
				continue
			n += 1
			var l := RichTextLabel.new()
			l.bbcode_enabled = true
			l.fit_content = true
			var reino := str(Sociedade.atual.reinos.get(str(pr.get("reino", "")), {}).get("nome", pr.get("reino", "")))
			var crimes: Array = (pr.get("crimes", []) as Array).map(func(c: Dictionary) -> String: return str(Registro.obter("crimes", str(c["crime"])).get("nome", c["crime"])))
			l.text = "[b]%s[/b] — %s, esfera %s\n%s · recompensa [color=#e2c27a]%d de ouro[/color] · perigo %d" % [pr.get("nome", ""), reino, pr.get("esfera", ""), ", ".join(crimes), int(pr.get("recompensa", 0)), int(pr.get("perigo", 1))]
			_quadro.add_child(l)
	if n == 0:
		var l2 := Label.new()
		l2.text = "Ninguém procurado (que se saiba)."
		_quadro.add_child(l2)
