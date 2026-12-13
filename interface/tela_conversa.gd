class_name TelaConversa
extends TelaJogo
## Conversa com um NPC (tecla F perto dele): a fala dele em cima (do banco de
## 2.100, pela cultura, voz e situação; notícias só do que ele sabe) e 4
## opções por vez, em árvore. Conversar sobe a afinidade e a companhia.

var jogador: Pessoa
var npc: Pessoa
var _fala: RichTextLabel
var _opcoes: VBoxContainer
var _info: Label
var _rng := RandomNumberGenerator.new()
var _nivel := "raiz"
var _ganhou_hoje := false


func _init() -> void:
	super()
	titulo = "Conversa"
	margem = Vector2(220, 120)
	_rng.randomize()


func montar() -> void:
	titulo = str(npc.ficha.get("nome", "Conversa"))
	Barramento.emitir("conversa", {"origem": str(jogador.ficha.get("id", "")), "alvo": str(npc.ficha.get("id", "")), "posicao": npc.global_position})
	var v := VBoxContainer.new()
	v.set_anchors_preset(Control.PRESET_FULL_RECT)
	v.add_theme_constant_override("separation", 12)
	conteudo.add_child(v)
	_info = Label.new()
	_info.add_theme_color_override("font_color", Color(0.75, 0.72, 0.64))
	v.add_child(_info)
	_fala = RichTextLabel.new()
	_fala.bbcode_enabled = true
	_fala.fit_content = true
	_fala.custom_minimum_size = Vector2(0, 110)
	_fala.add_theme_font_size_override("normal_font_size", 20)
	v.add_child(_fala)
	_opcoes = VBoxContainer.new()
	_opcoes.add_theme_constant_override("separation", 6)
	v.add_child(_opcoes)
	# o NPC para e olha para o jogador
	var m := npc.get_node_or_null("Mente") as Mente
	if m and m.acao != "seguir":
		m.convite(jogador)
	_atualizar_info()
	_dizer(_linha(["social"]), "")
	_menu("raiz")


func _atualizar_info() -> void:
	var prof := Registro.obter("profissoes", str(npc.ficha.get("profissao", ""))) if Registro.existe("profissoes", str(npc.ficha.get("profissao", ""))) else {}
	var cult := Registro.obter("culturas", Falas.cultura(npc.ficha))
	var af := Relacoes.afinidade(npc, jogador)
	var lado := "amigo" if af >= 60.0 else ("conhecido" if af >= 5.0 else ("desconfia de você" if af < -10.0 else "acabou de conhecer"))
	_info.text = "%s · %s · %d anos · %s · afinidade %.0f (%s)" % [str(prof.get("nome", "")), str(cult.get("nome", "")),
		int(Idade.anos(npc.ficha)), str(npc.ficha.get("esfera", "")), af, lado]


func _linha(contextos: Array) -> String:
	var perigo := npc.em_combate > 0.0
	var f := Falas.escolher(npc.ficha, contextos, {"com": Relacoes._id_de(jogador), "perigo": perigo}, _rng)
	return str(f.get("texto", ""))


func _dizer(texto: String, nota: String) -> void:
	if texto == "":
		texto = "…"
	_fala.text = "[color=#f0dfb0]“%s”[/color]%s" % [texto, ("\n[color=#9a9488][i]%s[/i][/color]" % nota) if nota != "" else ""]
	if not _ganhou_hoje:
		_ganhou_hoje = true
		Relacoes.mudar_afinidade(npc, jogador, 2.0)
		Relacoes.mudar_afinidade(jogador, npc, 2.0)
		var nec: Dictionary = npc.ficha.get("necessidades", {})
		nec["social"] = minf(100.0, float(nec.get("social", 50.0)) + 15.0)
		npc.ficha["necessidades"] = nec
	_atualizar_info()


func _menu(nivel: String) -> void:
	_nivel = nivel
	for c: Node in _opcoes.get_children():
		c.queue_free()
	var companheiro := str(npc.ficha.get("companheiro_de", "")) == str(jogador.ficha.get("id", ""))
	var itens: Array = []
	var guarda := str(npc.ficha.get("profissao", "")) == "guarda"
	var procurado := Sociedade.atual != null and not Sociedade.atual.procurado(jogador).is_empty()
	var minha := Faccoes.de(jogador.ficha)
	match nivel:
		"raiz":
			itens.append(["Conversar…", func() -> void: _menu("lugar")])
			itens.append(["Negócios…", func() -> void: _menu("negocios")])
			itens.append(["Juntos…", func() -> void: _menu("juntos")])
			itens.append(["Despedir-se", func() -> void:
				_dizer(_linha(["social"]), "")
				fechar()])
		"negocios":
			if Loja.vende(npc.ficha):
				itens.append(["Comerciar", _comerciar])
			elif not Economia.servicos_de(npc.ficha).is_empty():
				itens.append(["Serviços", _comerciar])
			if guarda and procurado:
				itens.append(["Pagar a multa (%d de ouro)" % int(Sociedade.atual.procurado(jogador).get("multa", 0)), func() -> void:
					_dizer(_linha(["perigo", "social"]), Sociedade.atual.pagar_multa(jogador))
					_menu("raiz")])
			if (guarda or str(npc.ficha.get("profissao", "")) == "soldado") and not procurado and Sociedade.atual and Sociedade.atual.reinos.has(str(npc.ficha.get("reino", ""))):
				itens.append(["Trabalho para o reino…", func() -> void: _menu("reino")])
			itens.append(["Voltar", func() -> void: _menu("raiz")])
		"reino":
			var ms := Objetivos.missoes_do_reino(Sociedade.atual, str(npc.ficha.get("reino", "")), str(npc.ficha.get("id", "")))
			if ms.is_empty():
				_dizer(_linha(["oficio", "social"]), "Agora o reino não precisa de nada.")
			for m: Dictionary in ms:
				itens.append(["Aceitar: %s" % m["titulo"], func() -> void:
					var mid := Missoes.adicionar(m)
					Missoes.rastrear(mid)
					_dizer(_linha(["oficio"]), "%s — %s" % [m["titulo"], m["descricao"]])
					_menu("raiz")])
			itens.append(["Voltar", func() -> void: _menu("negocios")])
		"juntos":
			if companheiro:
				itens.append(["Pode ir, obrigado", func() -> void:
					Companheiros.dispensar(npc)
					_dizer(_linha(["relacoes", "social"]), "%s deixou de seguir você." % npc.ficha.get("nome", ""))
					_menu("raiz")])
			else:
				itens.append(["Venha comigo", _chamar])
			var sinc := Sincronia.de(jogador)
			if sinc and (sinc.a == npc or sinc.b == npc):
				itens.append(["Encerrar a sincronia", func() -> void:
					sinc.encerrar("encerrou")
					_dizer(_linha(["relacoes", "social"]), "A sincronia acabou.")
					_menu("raiz")])
			else:
				itens.append(["Sincronizar as energias", _sincronizar])
			if str(npc.ficha.get("cargo", "")) == "campeao" and str(npc.ficha.get("duelo_com", "")) == "":
				itens.append(["Desafiar para um duelo", func() -> void:
					var t := Objetivos.desafiar(jogador, npc)
					_dizer(_linha(["perigo", "social"]), t)
					fechar()])
			# mestre da sua esfera: pedir para ser discípulo
			if bool(npc.ficha.get("mestre", false)) and str(npc.ficha.get("esfera", "")) == str(jogador.ficha.get("esfera", "")) and Discipulos.mestre_de(jogador.ficha) == "":
				itens.append(["Pedir para ser discípulo", func() -> void:
					var aceita := Relacoes.afinidade(npc, jogador) >= 10.0 or float(jogador.ficha.get("renome", 0.0)) >= 50.0
					var erro := Discipulos.tomar(npc.ficha, jogador.ficha) if aceita else "Ainda não confia em você."
					_dizer(_linha(["magia", "relacoes"]), erro if erro != "" else "%s aceitou você como discípulo. Ele ensina as funções da esfera pela metade do preço." % npc.ficha.get("nome", ""))
					_menu("raiz")])
			# líder da sua facção (e você não é o líder): desafiar pela liderança
			if not minha.is_empty() and str(minha.get("lider", "")) == str(npc.ficha.get("id", "-")) and str(npc.ficha.get("duelo_com", "")) == "":
				itens.append(["Desafiar pela liderança", func() -> void:
					var t := Desafio.comecar(jogador, npc, "lider:" + str(minha.get("id", "")))
					_dizer(_linha(["perigo", "social"]), t)
					fechar()])
			if not minha.is_empty() and str(npc.ficha.get("faccao", "")) != str(minha.get("id", "")):
				itens.append(["Entrar em %s" % minha.get("nome", ""), func() -> void:
					var erro := Faccoes.recrutar(npc.ficha, minha, jogador.ficha)
					_dizer(_linha(["relacoes", "oficio"]), erro if erro != "" else "%s agora é de %s." % [npc.ficha.get("nome", ""), minha.get("nome", "")])
					_menu("raiz")])
			itens.append(["Voltar", func() -> void: _menu("raiz")])
		"lugar":
			itens.append(["Alguma notícia?", func() -> void:
				var n := Falas.noticia(npc.ficha, _rng)
				if n == "":
					_dizer(_linha(["memoria", "rotina"]), "Não sabe de nada que aconteceu por aqui.")
				else:
					_dizer(n, "")])
			itens.append(["Como é a vida aqui?", func() -> void: _dizer(_linha(["rotina", "oficio", "viagem"]), "")])
			itens.append(["E a magia, as esferas?", func() -> void:
				var t := _linha(["magia"])
				_dizer(t, "" if t != "" else "Prefere não falar disso.")])
			itens.append(["Voltar", func() -> void: _menu("raiz")])
	for i in itens.size():
		var it: Array = itens[i]
		var b := Button.new()
		b.text = "%d.  %s" % [i + 1, it[0]]
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.custom_minimum_size = Vector2(0, 40)
		b.pressed.connect(it[1])
		_opcoes.add_child(b)


func _comerciar() -> void:
	if not Loja.vende(npc.ficha) and Economia.servicos_de(npc.ficha).is_empty():
		_dizer(_linha(["oficio", "social"]), "%s não tem nada para vender." % npc.ficha.get("nome", ""))
		return
	var jogo := get_tree().current_scene
	if jogo.has_method("abrir_comercio"):
		var n := npc
		fechar()
		jogo.abrir_comercio(n)


func _chamar() -> void:
	if Companheiros.de(jogador).size() >= Companheiros.MAX:
		_dizer(_linha(["social"]), "Você já tem %d companheiros." % Companheiros.MAX)
		_menu("raiz")
		return
	var erro := Companheiros.chamar(npc, jogador)
	if erro == "":
		_dizer(_linha(["relacoes", "social"]), "%s agora segue você." % npc.ficha.get("nome", ""))
	else:
		_dizer(_linha(["social", "rotina"]), erro)
	_menu("raiz")


func _sincronizar() -> void:
	var erro := Sincronia.pode(jogador, npc)
	if erro == "":
		Sincronia.iniciar(jogador, npc)
		_dizer(_linha(["magia", "relacoes"]), "As energias de vocês dois estão em sincronia.")
	else:
		_dizer(_linha(["relacoes", "social"]), "Não deu: %s." % erro)
	_menu("raiz")


func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventKey and e.pressed and not e.echo:
		var k := (e as InputEventKey).keycode
		if k >= KEY_1 and k <= KEY_4:
			var i := k - KEY_1
			var bs := _opcoes.get_children().filter(func(n: Node) -> bool: return not n.is_queued_for_deletion())
			if i < bs.size():
				(bs[i] as Button).pressed.emit()
				get_viewport().set_input_as_handled()


func fechar() -> void:
	var m := npc.get_node_or_null("Mente") as Mente if is_instance_valid(npc) else null
	if m and m.par == jogador:
		m.par = null
		m._t_decidir = 0.0
		m._t_acao = 999.0
	super()
