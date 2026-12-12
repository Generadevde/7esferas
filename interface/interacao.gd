class_name Interacao
extends Control
## Interagir com o mundo (tecla F): portas, baús, camas, cadeiras, luzes,
## alavancas, sinos. Mostra embaixo do centro o que a tecla faz.

var jogo: Node
var _alvo: PecaConstrucao
var _pessoa: Pessoa
var _t := 0.0
var _texto: Label


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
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
	for ev: String in ["loot", "dormir", "sentar", "porta_trancada"]:
		Barramento.ouvir(ev, _evento.bind(ev))


func _exit_tree() -> void:
	for ev: String in ["loot", "dormir", "sentar", "porta_trancada"]:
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
	if _pessoa and (_alvo == null or mp < melhor):
		_alvo = null
		_texto.text = "%s — Conversar (%s)" % [Config.nome_tecla("interagir"), _pessoa.ficha.get("nome", "")]
	elif _alvo:
		_pessoa = null
		_texto.text = "%s — %s (%s)" % [Config.nome_tecla("interagir"), _alvo.acao_texto(), _alvo.nome()]
	else:
		_texto.text = ""


## Inspeção (F3): o que cada pessoa perto está fazendo e por quê.
var inspecao := false
var _etiquetas := {}


func _inspecionar() -> void:
	var j := _jogador()
	var vistos := {}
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


func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventKey and e.pressed and not e.echo and (e as InputEventKey).keycode == KEY_F3:
		inspecao = not inspecao
		_inspecionar()
		get_viewport().set_input_as_handled()
		return
	if e.is_action_pressed("interagir") and _pessoa != null and is_instance_valid(_pessoa) and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		if jogo.has_method("abrir_conversa"):
			jogo.abrir_conversa(_pessoa)
			get_viewport().set_input_as_handled()
			return
	if e.is_action_pressed("interagir") and _alvo != null and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		if interagir():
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
			if d.get("quem") == j and hud:
				hud.avisar("Você abriu o baú (os itens chegam com o inventário, na etapa 8)", 3.0)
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
