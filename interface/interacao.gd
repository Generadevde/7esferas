class_name Interacao
extends Control
## Interagir com o mundo (tecla F): portas, baús, camas, cadeiras, luzes,
## alavancas, sinos. Mostra embaixo do centro o que a tecla faz.

var jogo: Node
var _alvo: PecaConstrucao
var _pessoa: Pessoa
var _bicho: Bicho
var _portal: Dictionary = {}
var _consertar: Construcao
var _obra: Construcao
var _t := 0.0
var _texto: Label


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_texto = Label.new()
	_texto.anchor_left = 0.5
	_texto.anchor_right = 0.5
	_texto.anchor_top = 0.5
	_texto.anchor_bottom = 0.5
	_texto.offset_left = -260
	_texto.offset_right = 260
	_texto.offset_top = 60
	_texto.offset_bottom = 90
	_texto.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_texto.add_theme_color_override("font_color", Color("f0dfb0"))
	_texto.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	_texto.add_theme_constant_override("outline_size", 4)
	add_child(_texto)
	for ev: String in ["loot", "dormir", "sentar", "porta_trancada", "usar_estacao"]:
		Barramento.ouvir(ev, _evento.bind(ev))


func _exit_tree() -> void:
	for ev: String in ["loot", "dormir", "sentar", "porta_trancada", "usar_estacao"]:
		Barramento.parar(ev, _evento.bind(ev))


func _jogador() -> Pessoa:
	return jogo.get("jogador") as Pessoa if jogo else null


func _process(delta: float) -> void:
	_t -= delta
	if _t > 0.0:
		return
	_t = 0.15
	_inspecionar()
	var j := _jogador()
	_alvo = null
	if j == null or not j.viva():
		_texto.text = ""
		return
	var olho := j.global_position + Vector3(0, 1.2, 0)
	var frente := -j.global_transform.basis.z
	var melhor := 3.0
	for n: Node in get_tree().get_nodes_in_group("pecas_construcao"):
		var pc := n as PecaConstrucao
		if pc == null or pc.acao_texto() == "":
			continue
		var cx := pc.caixa_mundo()
		var perto := Vector3(clampf(olho.x, cx.position.x, cx.end.x), clampf(olho.y, cx.position.y, cx.end.y), clampf(olho.z, cx.position.z, cx.end.z))
		var d := perto.distance_to(olho)
		var dir := perto - olho
		dir.y = 0
		if d > 2.4 or (dir.length() > 0.3 and dir.normalized().dot(frente) < -0.2):
			continue
		if d < melhor:
			melhor = d
			_alvo = pc
	# coisas no chão
	_chao = null
	for n3: Node in get_tree().get_nodes_in_group("itens_no_chao"):
		var ic := n3 as ItemNoChao
		var di := ic.global_position.distance_to(j.global_position)
		if di < 2.0:
			_chao = ic
	# árvore na frente, com machado (ou pedra, com picareta)
	_arvore = {}
	var ferr := str(Inventario.arma(j).get("ferramenta", ""))
	if ferr != "" and j.mundo:
		_arvore = _planta_na_frente(j, ferr)
	# gente: conversar
	_pessoa = null
	var mp := 2.6
	for n2: Node in get_tree().get_nodes_in_group("pessoas"):
		var o := n2 as Pessoa
		if o == j or o == null or not o.de_pe() or o.get_node_or_null("Mente") == null or Relacoes.hostil(o, j):
			continue
		var dv := o.global_position - j.global_position
		var dd := dv.length()
		dv.y = 0
		if dd < mp and (dv.length() < 0.3 or dv.normalized().dot(frente) > 0.2):
			mp = dd
			_pessoa = o
	# bicho na frente (que não esteja brigando com você)
	_bicho = null
	var mb := 2.6
	for n4: Node in get_tree().get_nodes_in_group("bichos"):
		var b := n4 as Bicho
		if b == null or not b.de_pe() or Relacoes.hostil(b, j):
			continue
		var dvb := b.global_position - j.global_position
		dvb.y = 0
		var ddb := dvb.length() - b.raio_alvo
		if ddb < mb and (dvb.length() < 0.3 or dvb.normalized().dot(frente) > 0.2):
			mb = ddb
			_bicho = b
	if j.montaria:
		_alvo = null
		_pessoa = null
		_bicho = null
		_chao = null
		_texto.text = "%s — Desmontar" % Config.nome_tecla("interagir")
		return
	_portal = {}
	for np: Node in get_tree().get_nodes_in_group("portais_dimensao"):
		if (np as Node3D).global_position.distance_to(j.global_position) < 2.6:
			_portal = np.get_meta("portal")
			_alvo = null
			_pessoa = null
			_bicho = null
			_chao = null
			_texto.text = "%s — %s" % [Config.nome_tecla("interagir"), str(_portal.get("nome", "Atravessar"))]
			return
	if _chao:
		_alvo = null
		_pessoa = null
		_texto.text = "%s — Pegar (%s)" % [Config.nome_tecla("interagir"), _chao.nome()]
		return
	# obra (construir jogando) perto: trabalhar
	_obra = null
	if _pessoa == null and _bicho == null and _arvore.is_empty():
		var mo := 9.0
		for no: Node in get_tree().get_nodes_in_group("construcoes"):
			var co := no as Construcao
			if co == null or not co.def.has("obra"):
				continue
			var dco := co.global_position.distance_to(j.global_position)
			if dco < mo:
				mo = dco
				_obra = co
	if _obra:
		_alvo = null
		var fo := int(_obra.def["obra"].get("fase", 0))
		var pago := int(_obra.def["obra"].get("pago", -1)) >= fo
		var custo: Dictionary = Obra.custo_fases(_obra.def["pecas"])[fo] if not pago else {}
		_texto.text = "%s — Trabalhar na obra (%s %d%%)%s" % [Config.nome_tecla("interagir"), Obra.FASES[fo], int(Obra.progresso(_obra.def) * 100.0),
			("  ·  paga ao começar: " + Obra.texto_custo(custo)) if not custo.is_empty() else ""]
		return
	# construção quebrada perto (e nada mais na frente): consertar
	_consertar = null
	if _pessoa == null and _bicho == null and _arvore.is_empty():
		var mc := 7.0
		for nc: Node in get_tree().get_nodes_in_group("construcoes"):
			var cons := nc as Construcao
			if cons == null or cons.danificadas().is_empty():
				continue
			var dc := cons.global_position.distance_to(j.global_position)
			if dc < mc:
				mc = dc
				_consertar = cons
	if _consertar and (_alvo == null or _alvo.construcao == _consertar or _alvo.acao_texto() == ""):
		var ds := _consertar.danificadas()
		var custo: Array = Construcao.CUSTO_REPARO.get(_consertar.material_de(ds[0]), [])
		var preco := (" (%d %s)" % [int(custo[1]), str(Registro.obter("itens", str(custo[0])).get("nome", custo[0])).to_lower()]) if not custo.is_empty() else ""
		_alvo = null
		_texto.text = "%s — Consertar %s%s" % [Config.nome_tecla("interagir"), _consertar.def.get("nome", "a construção"), preco]
		return
	if not _arvore.is_empty():
		_alvo = null
		_pessoa = null
		_texto.text = "%s — %s" % [Config.nome_tecla("interagir"), "Cortar a árvore" if str(_arvore["ferr"]) == "machado" else "Quebrar a pedra"]
		return
	if _bicho and (_pessoa == null or mb < mp) and (_alvo == null or mb < melhor):
		_alvo = null
		_pessoa = null
		_texto.text = "%s — %s (%s)" % [Config.nome_tecla("interagir"), _bicho.ficha.get("nome", ""), _bicho.dom().get("estado", "")]
	elif _pessoa and (_alvo == null or mp < melhor):
		_alvo = null
		if _pessoa.estado == "rendido":
			_texto.text = ("%s — Decidir (%s se rendeu)" % [Config.nome_tecla("interagir"), _pessoa.ficha.get("nome", "")]) if _pessoa.rendido_a == j else ""
		else:
			_texto.text = "%s — Conversar (%s)" % [Config.nome_tecla("interagir"), _pessoa.ficha.get("nome", "")]
	elif _alvo:
		_pessoa = null
		_texto.text = "%s — %s (%s)" % [Config.nome_tecla("interagir"), _alvo.acao_texto(), _alvo.nome()]
	elif _na_agua(j):
		# na água: beber (ou encher os frascos vazios)
		_texto.text = "%s — %s" % [Config.nome_tecla("interagir"), "Encher os frascos" if Inventario.quantos(j.ficha, "frasco_vazio") > 0 else "Beber água"]
	else:
		_texto.text = ""


## O pé está na água (rio, lago, mar raso).
func _na_agua(j: Pessoa) -> bool:
	return j.mundo != null and j.mundo.nivel_agua(j.global_position.x, j.global_position.z) > j.global_position.y + 0.05


## Inspeção (F3): o que cada pessoa perto está fazendo e por quê.
var inspecao := false
var _etiquetas := {}


var _painel_orc: Label


func _inspecionar() -> void:
	var j := _jogador()
	var vistos := {}
	# o orçamento de gente (por peso, sem teto)
	if inspecao and _painel_orc == null:
		_painel_orc = Label.new()
		_painel_orc.position = Vector2(20, 210)
		_painel_orc.add_theme_color_override("font_color", Color(0.9, 0.95, 0.7))
		_painel_orc.add_theme_color_override("font_outline_color", Color.BLACK)
		_painel_orc.add_theme_constant_override("outline_size", 6)
		add_child(_painel_orc)
	if _painel_orc:
		_painel_orc.visible = inspecao
		var mj: Mundo = j.mundo if j else null
		if inspecao and mj and mj.populacao:
			var pc: Dictionary = mj.populacao.contagem
			_painel_orc.text = "Gente com corpo: %d pessoas, %d bichos · peso %.0f de %.0f%s\nQuadros por segundo: %.0f (alvo %.0f)\nNa região: %d · longe: %d · esperando corpo: %d" % [
				mj.populacao.vivos.size(), mj.fauna.vivos.size() if mj.fauna else 0, Orcamento.uso_atual, Orcamento.capacidade,
				" (fixo)" if Orcamento.travada else "", Orcamento.fps(), Orcamento.fps_alvo(), int(pc.get("regiao", 0)), int(pc.get("longe", 0)), mj.populacao._fila.size()]
	if inspecao and j:
		for n: Node in get_tree().get_nodes_in_group("pessoas"):
			var p := n as Pessoa
			if p == null or p == j or p.global_position.distance_to(j.global_position) > 30.0:
				continue
			var m := p.get_node_or_null("Mente") as Mente
			if m == null:
				continue
			var id := p.get_instance_id()
			vistos[id] = true
			var l: Label3D = _etiquetas.get(id)
			if l == null or not is_instance_valid(l):
				l = Label3D.new()
				l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
				l.font_size = 30
				l.pixel_size = 0.0055
				l.outline_size = 6
				l.no_depth_test = true
				l.position = Vector3(0, 2.3, 0)
				p.add_child(l)
				_etiquetas[id] = l
			l.text = "%s · %s\n%s" % [p.ficha.get("nome", ""), str(Registro.obter("profissoes", str(p.ficha.get("profissao", ""))).get("nome", "")) if Registro.existe("profissoes", str(p.ficha.get("profissao", ""))) else "", m.diagnostico()]
	for id2: int in _etiquetas.keys():
		if not vistos.has(id2):
			if is_instance_valid(_etiquetas[id2]):
				(_etiquetas[id2] as Node).queue_free()
			_etiquetas.erase(id2)


var _chao: ItemNoChao
var _arvore := {}


func _planta_na_frente(j: Pessoa, ferr: String) -> Dictionary:
	var nat := j.mundo.natureza
	var c := j.mundo.dados.pedaco_de(j.global_position.x, j.global_position.z)
	var quer := "pedra" if ferr == "picareta" else ""
	for id: String in nat.posicoes(c):
		var def := Registro.obter("plantas", id)
		var forma := str(def.get("forma", ""))
		# o criador de plantas pode dizer com que ferramenta se colhe
		var col: Dictionary = def.get("colheita", {})
		if not col.is_empty():
			if str(col.get("ferramenta", "")) != ferr:
				continue
		elif (quer == "pedra" and not forma in ["pedra", "cristal"]) or (quer == "" and not forma in ["pinheiro", "copa"]):
			continue
		for it: Dictionary in nat.posicoes(c)[id]:
			var t: Transform3D = it["t"]
			var dv := t.origin - j.global_position
			dv.y = 0
			if dv.length() < 1.9 and (dv.length() < 0.4 or dv.normalized().dot(j.frente()) > 0.3):
				return {"c": c, "i": str(it["i"]), "t": t, "def": def, "ferr": ferr, "esc": float(it.get("esc", 1.0))}
	return {}


func _cortar() -> void:
	var j := _jogador()
	var a := _arvore
	j.corpo.tocar("cortar_arvore" if str(a["ferr"]) == "machado" else "consertar", 0.15)
	Sons.tocar_3d("acerto", (a["t"] as Transform3D).origin + Vector3(0, 1, 0), -2.0)
	j.mundo.natureza.remover(a["c"], str(a["i"]))
	var hud: Variant = jogo.get("hud")
	var col: Dictionary = (a["def"] as Dictionary).get("colheita", {})
	if not col.is_empty() and Registro.existe("itens", str(col.get("item", ""))):
		var qn := maxi(1, int(roundf(float(col.get("qtd", 1)) * maxf(0.5, float(a["esc"])))))
		Inventario.dar(j.ficha, str(col["item"]), qn)
		if str(a["ferr"]) == "machado":
			Destroco.de_arvore(Formas.planta(a["def"], (a["c"] as Vector2i).x * 7 + (a["c"] as Vector2i).y), a["t"], j.mundo, j.global_position, false, j.mundo.natureza._material)
		if hud:
			hud.avisar("+%d %s" % [qn, str(Registro.obter("itens", str(col["item"])).get("nome", col["item"]))], 2.0)
	elif str(a["ferr"]) == "machado":
		Destroco.de_arvore(Formas.planta(a["def"], (a["c"] as Vector2i).x * 7 + (a["c"] as Vector2i).y), a["t"], j.mundo, j.global_position, false, j.mundo.natureza._material)
		var n := maxi(1, int(roundf(3.0 * float(a["esc"]))))
		Inventario.dar(j.ficha, "tora", n)
		if hud:
			hud.avisar("+%d toras de madeira" % n, 2.0)
	else:
		var rng := RandomNumberGenerator.new()
		rng.randomize()
		Inventario.dar(j.ficha, "pedra_bruta", 2)
		var extra := ""
		if rng.randf() < 0.35:
			Inventario.dar(j.ficha, "minerio_ferro", 1)
			extra = " e minério de ferro"
		if hud:
			hud.avisar("+2 pedras%s" % extra, 2.0)
	Evolucao.treinar(j, "forca", 0.4)
	_arvore = {}


func _unhandled_input(e: InputEvent) -> void:
	if e.is_action_pressed("interagir") and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		var jj := _jogador()
		if jj and jj.montaria:
			jj.desmontar()
			get_viewport().set_input_as_handled()
			return
		if not _portal.is_empty() and jogo.has_method("viajar_dimensao"):
			var pp: Array = _portal.get("pos", [0, 0, 0])
			get_viewport().set_input_as_handled()
			jogo.viajar_dimensao(str(_portal.get("para", "")), Vector3(float(pp[0]), float(pp[1]), float(pp[2])))
			return
		if _bicho and is_instance_valid(_bicho) and _texto.text.contains(str(_bicho.ficha.get("nome", "-"))) and jogo.has_method("abrir_bicho"):
			jogo.abrir_bicho(_bicho)
			get_viewport().set_input_as_handled()
			return
		if _chao and is_instance_valid(_chao):
			# coisa comum vai direto; o resto abre a tela de saque
			if Loot.so_comum(_chao.conteudo) or not jogo.has_method("abrir_saque"):
				var hud2: Variant = jogo.get("hud")
				var txt := _chao.pegar(_jogador())
				if hud2:
					hud2.avisar(txt, 2.5)
			else:
				jogo.abrir_saque(_chao)
			get_viewport().set_input_as_handled()
			return
		if not _arvore.is_empty():
			_cortar()
			get_viewport().set_input_as_handled()
			return
		if _obra and is_instance_valid(_obra) and _texto.text.contains("Trabalhar na obra"):
			var hud4: Variant = jogo.get("hud")
			var msg2 := Obra.trabalhar(_jogador(), str(_obra.def.get("id", "")))
			_jogador().corpo.tocar("consertar", 0.15)
			Sons.tocar_3d("acerto", _obra.global_position + Vector3(0, 1, 0), -6.0)
			if hud4:
				hud4.avisar(msg2, 2.0)
			_t = 0.0
			get_viewport().set_input_as_handled()
			return
		if _consertar and is_instance_valid(_consertar) and _texto.text.contains("Consertar"):
			var hud3: Variant = jogo.get("hud")
			var msg := _consertar.reparar_por(_jogador())
			_jogador().corpo.tocar("interagir", 0.15)
			if hud3:
				hud3.avisar(msg, 2.0)
			_t = 0.0
			get_viewport().set_input_as_handled()
			return
	if e is InputEventKey and e.pressed and not e.echo and (e as InputEventKey).keycode == KEY_F3:
		inspecao = not inspecao
		_inspecionar()
		get_viewport().set_input_as_handled()
		return
	if e.is_action_pressed("interagir") and _pessoa != null and is_instance_valid(_pessoa) and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		if _pessoa.estado == "rendido":
			if _pessoa.rendido_a == _jogador() and jogo.has_method("decidir_rendido"):
				jogo.decidir_rendido(_pessoa)
			get_viewport().set_input_as_handled()
			return
		if jogo.has_method("abrir_conversa"):
			jogo.abrir_conversa(_pessoa)
			get_viewport().set_input_as_handled()
			return
	if e.is_action_pressed("interagir") and _alvo != null and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		if interagir():
			get_viewport().set_input_as_handled()
			return
	if e.is_action_pressed("interagir") and _alvo == null and _pessoa == null and _chao == null and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		var ja := _jogador()
		if ja and _na_agua(ja):
			var hud4: Variant = jogo.get("hud")
			var n := mini(Inventario.quantos(ja.ficha, "frasco_vazio"), 10)
			if n > 0:
				Inventario.tirar(ja.ficha, "frasco_vazio", n)
				Inventario.dar(ja.ficha, "agua", n)
				if hud4:
					hud4.avisar("Encheu %d frasco%s de água" % [n, "s" if n > 1 else ""], 2.0)
			else:
				ja.beber(40.0)
				ja.corpo.tocar("pegar", 0.15)
				if randf() < 0.15 and ja.estados:
					ja.estados.por("veneno", null, 6.0)
				if hud4:
					hud4.avisar("Bebeu água", 1.5)
			get_viewport().set_input_as_handled()


## Usa o que está na frente (porta, baú, cama…).
func interagir() -> bool:
	var j := _jogador()
	if _alvo == null or not is_instance_valid(_alvo) or j == null:
		return false
	j.corpo.tocar("interagir", 0.15)
	_alvo.interagir(j)
	_t = 0.0
	return true


func _evento(d: Dictionary, ev: String) -> void:
	var j := _jogador()
	if d.get("quem") != null and d.get("quem") != j:
		return
	var hud: Variant = jogo.get("hud") if jogo else null
	match ev:
		"loot":
			if d.get("quem") == j and j:
				var rng := Sorte.rng("bau:%s:%s" % [str(d.get("construcao", "")), str(d.get("peca", ""))])
				var l := Loot.rolar(str(d.get("tabela", "")), rng, Loot.contexto(j.mundo, j.global_position, {"nivel": int(j.ficha.get("nivel", 1))}))
				if (l["itens"] as Array).is_empty() and int(l["ouro"]) <= 0:
					if hud:
						hud.avisar("Está vazio.", 2.0)
				elif Loot.so_comum(l) or not jogo.has_method("abrir_saque"):
					var sobrou := Loot.entregar(j.ficha, l)
					if not sobrou.is_empty():
						ItemNoChao.criar(j.global_position + j.frente(), {"itens": sobrou, "ouro": 0}, j.mundo)
					if hud:
						hud.avisar("No baú: " + Loot.texto(l), 3.5)
				else:
					# tem coisa boa: abre o saque (o que ficar, fica no chão na frente do baú)
					var onde: Vector3 = d.get("posicao", j.global_position + j.frente())
					var bolsa := ItemNoChao.criar(onde.lerp(j.global_position, 0.4), l, j.mundo)
					if bolsa:
						jogo.abrir_saque(bolsa)
		"usar_estacao":
			if d.get("quem") == j and jogo.has_method("abrir_craft"):
				var cons := j.mundo.construcao(str(d.get("construcao", ""))) if j.mundo else null
				jogo.abrir_craft(str(d.get("funcao", "")), cons.peca(int(d.get("peca", -1))) if cons else null)
		"porta_trancada":
			if hud:
				hud.avisar("Está trancada", 2.0)
		"dormir":
			if j == null:
				return
			var h := Relogio.hora()
			if h >= 19.0 or h < 5.0:
				var ate := 6.0 + (24.0 if h >= 19.0 else 0.0)
				Relogio.avancar((ate - h) / 24.0 * Relogio.mpd())
				j.atributos.vida = j.atributos.valor("vida_max")
				j.atributos.estamina = j.atributos.valor("estamina_max")
				if hud:
					hud.avisar("Você dormiu até de manhã", 3.0)
			elif hud:
				hud.avisar("Ainda não dá sono (dorme-se depois das 19h)", 2.5)
		"sentar":
			if j:
				j.corpo.tocar("sentar", 0.3)
