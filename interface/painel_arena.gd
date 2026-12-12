class_name PainelArena
extends PanelContainer
## Painel da arena de testes (Tab mostra/esconde o mouse para usar o painel).
## Põe bonecos e inimigos, muda a velocidade do tempo, pausa, vida infinita,
## e mostra o dano: total, por segundo e o último golpe.

var jogo: Jogo
var _nivel: SpinBox
var _info: Label
var _lento := false
var _vida_inf := false
var _danos: Array = []        # [ms, valor]
var _total := 0.0
var _ultimo := ""
var _semente := 100
var _criados: Array = []


func _init() -> void:
	name = "PainelArena"
	process_mode = Node.PROCESS_MODE_ALWAYS


func _ready() -> void:
	# embaixo do retrato e das barras, onde ficam os objetivos (a arena não tem missões)
	set_anchors_preset(Control.PRESET_TOP_LEFT)
	position = Vector2(14, 196)
	custom_minimum_size = Vector2(250, 0)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 2)
	add_child(v)
	v.add_child(Config.titulo("Arena", 20))
	var dica := Label.new()
	dica.text = "Tab: usar o painel"
	dica.add_theme_font_size_override("font_size", 12)
	dica.add_theme_color_override("font_color", Color(0.6, 0.6, 0.6))
	v.add_child(dica)
	_botao(v, "Boneco de treino", _boneco)
	var h := HBoxContainer.new()
	v.add_child(h)
	var l := Label.new()
	l.text = "Nível"
	h.add_child(l)
	_nivel = SpinBox.new()
	_nivel.min_value = 1
	_nivel.max_value = 100
	_nivel.value = 1
	h.add_child(_nivel)
	_botao(v, "Inimigo", func() -> void: _inimigo(1))
	_botao(v, "Dois inimigos", func() -> void: _inimigo(2))
	_botao(v, "Inimigo que usa magia", _inimigo_mago)
	_botao(v, "Inimigo que defende muito", func() -> void: _inimigo(1, {"coragem": 0.9, "agressividade": 0.2, "crueldade": 0.1}))
	_botao(v, "Inimigo cruel e agressivo", func() -> void: _inimigo(1, {"coragem": 0.9, "agressividade": 0.95, "crueldade": 0.95}))
	_botao(v, "Tirar todos", _limpar)
	_botao(v, "Câmera lenta (liga/desliga)", func() -> void:
		_lento = not _lento
		Engine.time_scale = 0.3 if _lento else 1.0)
	_botao(v, "Vida infinita (liga/desliga)", func() -> void: _vida_inf = not _vida_inf)
	_botao(v, "Magia sem custo (liga/desliga)", func() -> void:
		var c := jogo.jogador.conjurador
		c.livre = not c.livre
		c.recargas.clear()
		jogo.hud.avisar("Magia sem custo" if c.livre else "Magia com custo", 1.5))
	_botao(v, "Recomeçar", _recomecar)
	_botao(v, "Sair da arena", func() -> void: jogo.sair_para_menu())
	_info = Label.new()
	_info.add_theme_font_size_override("font_size", 12)
	v.add_child(_info)
	Barramento.ouvir("dano", _ao_dano)


func _exit_tree() -> void:
	Barramento.parar("dano", _ao_dano)
	Engine.time_scale = 1.0


func _botao(pai: Control, t: String, f: Callable) -> void:
	var b := Button.new()
	b.text = t
	b.add_theme_font_size_override("font_size", 13)
	b.custom_minimum_size.y = 26
	b.pressed.connect(func() -> void:
		Sons.tocar("clique")
		f.call())
	pai.add_child(b)


func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventKey and e.pressed and (e as InputEventKey).keycode == KEY_TAB:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED else Input.MOUSE_MODE_CAPTURED
		get_viewport().set_input_as_handled()


func _na_frente(dist: float) -> Vector3:
	var j := jogo.jogador
	var f := jogo.camera.frente_plana()
	return j.global_position + f * dist + Vector3(randf_range(-1.5, 1.5), 0, randf_range(-1.5, 1.5))


func _boneco() -> void:
	var b := Boneco.new()
	jogo.mundo.entidades.add_child(b)
	var p := _na_frente(3.0)
	p.y = jogo.mundo.altura(p.x, p.z)
	b.global_position = p
	_criados.append(b)


func _inimigo(qtd: int, pers := {}) -> void:
	for i in qtd:
		_semente += 1
		var f := GeradorPessoas.gerar(_semente, {"nivel": int(_nivel.value), "hostis": ["jogador"], "idade": randf_range(18.0, 45.0)})
		if not pers.is_empty():
			f["personalidade"] = pers
		var p := jogo.criar_npc(f, _na_frente(6.0 + i * 2.0))
		_criados.append(p)


## Um inimigo que conhece as magias da esfera dele (as do editor), para testar
## a IA de magia com o mesmo executor do jogador.
func _inimigo_mago() -> void:
	_semente += 1
	var esferas: Array = []
	for d: Dictionary in Registro.todos("magias"):
		if not esferas.has(d.get("esfera")):
			esferas.append(d.get("esfera"))
	var esf: String = esferas[_semente % esferas.size()] if not esferas.is_empty() else "energia"
	var f := GeradorPessoas.gerar(_semente, {"nivel": int(_nivel.value), "hostis": ["jogador"], "esfera": esf, "idade": randf_range(20.0, 50.0)})
	var conhece: Array = []
	for d2: Dictionary in Registro.todos("magias"):
		if str(d2.get("esfera", "")) == esf:
			conhece.append(str(d2["id"]))
	f["magias"] = conhece
	var p := jogo.criar_npc(f, _na_frente(10.0))
	_criados.append(p)
	jogo.hud.avisar("Mago da esfera %s" % Registro.obter("esferas", esf).get("nome", esf), 1.5)


func _limpar() -> void:
	for n: Node in _criados:
		if is_instance_valid(n):
			n.queue_free()
	_criados.clear()


func _recomecar() -> void:
	_limpar()
	var j := jogo.jogador
	if j.estado in ["caido", "atordoado"]:
		j.estado = "normal"
	j.atributos.encher()
	_total = 0.0
	_danos.clear()


func _ao_dano(d: Dictionary) -> void:
	if str(d.get("origem", "")) != str(jogo.jogador.ficha.get("id", "")):
		return
	var v := float(d.get("valor", 0.0))
	_total += v
	_danos.append([Time.get_ticks_msec(), v])
	_ultimo = "%s %.1f (%s)" % [d.get("tipo", ""), v, d.get("resultado", "acerto")]


func _process(_d: float) -> void:
	if _vida_inf and jogo.jogador:
		jogo.jogador.atributos.encher()
	var agora := Time.get_ticks_msec()
	_danos = _danos.filter(func(x: Array) -> bool: return agora - int(x[0]) < 5000)
	var soma := 0.0
	for x: Array in _danos:
		soma += float(x[1])
	var j := jogo.jogador
	_info.text = "Dano total: %.0f\nDano por segundo: %.1f\nÚltimo: %s\nNível %d · XP %.0f/%d\nForça %.1f · Agilidade %.1f\nFluxo %.1f · Força funcional %.1f\nPontos de combate: %.0f" % [
		_total, soma / 5.0, _ultimo, int(j.ficha.get("nivel", 1)), float(j.ficha.get("xp", 0)), Evolucao.xp_para(int(j.ficha.get("nivel", 1))),
		j.atributos.valor("forca"), j.atributos.valor("agilidade"), j.atributos.valor("fluxo"), j.atributos.valor("forca_funcional"), j.atributos.pontos_combate()]
