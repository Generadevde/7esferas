class_name TelaPersonagem
extends TelaJogo
## Ficha da pessoa (tecla I): o corpo girando, nome, esfera e reino, idade,
## nível e experiência, ambição, fome e todos os atributos (com os
## modificadores já somados).

var jogador: Pessoa
var _vp: SubViewport
var _corpo: Corpo


func _init() -> void:
	super()
	titulo = "Personagem"
	acao_fechar = "personagem"
	margem = Vector2(150, 50)


func montar() -> void:
	var h := HBoxContainer.new()
	h.set_anchors_preset(Control.PRESET_FULL_RECT)
	h.add_theme_constant_override("separation", 26)
	conteudo.add_child(h)
	# corpo
	var cont := SubViewportContainer.new()
	cont.stretch = true
	cont.custom_minimum_size = Vector2(300, 0)
	h.add_child(cont)
	_vp = SubViewport.new()
	_vp.own_world_3d = true
	_vp.transparent_bg = true
	cont.add_child(_vp)
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0, 0, 0, 0)
	e.ambient_light_color = Color("a89880")
	e.ambient_light_energy = 0.7
	env.environment = e
	_vp.add_child(env)
	var luz := DirectionalLight3D.new()
	luz.light_color = Color("ffe3bd")
	luz.rotation_degrees = Vector3(-30, 35, 0)
	_vp.add_child(luz)
	var cam := Camera3D.new()
	cam.fov = 30
	_vp.add_child(cam)
	var esc := jogador.escala()
	cam.look_at_from_position(Vector3(0, 1.0 * esc, 3.6 * maxf(esc, 0.65)), Vector3(0, 0.88 * esc, 0))
	_corpo = Corpo.criar(jogador.ficha.get("aparencia", {}))
	_corpo.scale = Vector3.ONE * esc
	_vp.add_child(_corpo)
	_corpo.tocar("parado", 0.0)
	# ficha
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation", 6)
	h.add_child(v)
	var f := jogador.ficha
	var nome := Config.titulo(str(f.get("nome", "")), 30, Color("f6ecd2"))
	v.add_child(nome)
	var esfera := str(f.get("esfera", ""))
	var def_esf := Registro.obter("esferas", esfera)
	var reino := ""
	for c: Dictionary in Registro.todos("culturas"):
		if str(c.get("esfera_id", "")) == esfera:
			reino = str(c.get("reino_nome", c.get("nome", "")))
	var linha := Label.new()
	linha.text = "Esfera %s%s" % [str(def_esf.get("nome", esfera)), ("  ·  Reino de " + reino) if reino != "" else ""]
	linha.add_theme_color_override("font_color", Config.cor_esfera(esfera).lightened(0.25))
	v.add_child(linha)
	var anos := int(Idade.anos(f))
	var info := Label.new()
	info.text = "Nível %d  ·  %d anos (%s)  ·  %s" % [int(f.get("nivel", 1)), anos, Idade.nome_faixa(f), "Mulher" if str(f.get("sexo", "")) == "Female" else "Homem"]
	v.add_child(info)
	var xp := Label.new()
	var precisa := Evolucao.xp_para(int(f.get("nivel", 1)))
	xp.text = "Experiência: %d / %d" % [int(f.get("xp", 0)), int(precisa)]
	xp.add_theme_color_override("font_color", Color("c9b98a"))
	v.add_child(xp)
	if str(f.get("ambicao", "")) != "":
		var amb := Label.new()
		amb.text = "Ambição: " + str(f["ambicao"])
		amb.add_theme_color_override("font_color", Config.DOURADO)
		v.add_child(amb)
	var fome := Label.new()
	var fv := float(f.get("fome", 100.0))
	fome.text = "Fome: %d%%  %s" % [int(fv), "— faminto" if fv <= 0.0 else ("— com fome" if fv < 25.0 else "")]
	v.add_child(fome)
	var ren := Label.new()
	var rv := float(f.get("renome", 0.0))
	var tits: Array = []
	for t: String in f.get("titulos", []):
		tits.append(str(Registro.obter("titulos", t).get("nome", t)))
	ren.text = "Renome: %d (%s)%s" % [int(rv), Renome.faixa(rv), ("  ·  " + ", ".join(tits)) if not tits.is_empty() else ""]
	ren.add_theme_color_override("font_color", Config.DOURADO)
	v.add_child(ren)
	var comps := Companheiros.de(jogador)
	if not comps.is_empty():
		var cl := Label.new()
		cl.text = "Companheiros: " + ", ".join(comps.map(func(n: Node) -> String:
			var s := Sincronia.de(n as Pessoa)
			return str((n as Pessoa).ficha.get("nome", "")) + (" (em sincronia)" if s and (s.a == jogador or s.b == jogador) else "")))
		v.add_child(cl)
	var org := Button.new()
	org.text = "Organização e procurados"
	org.pressed.connect(func() -> void:
		var jogo := get_tree().current_scene
		fechar()
		if jogo.has_method("abrir_faccao"):
			jogo.abrir_faccao.call_deferred())
	v.add_child(org)
	v.add_child(HSeparator.new())
	var a := jogador.atributos
	var pc := Label.new()
	pc.text = "Pontos de combate: %d" % int(a.pontos_combate())
	pc.add_theme_font_override("font", Config.fonte_titulo)
	pc.add_theme_font_size_override("font_size", 18)
	pc.add_theme_color_override("font_color", Color("f0dca8"))
	v.add_child(pc)
	var grade := GridContainer.new()
	grade.columns = 4
	grade.add_theme_constant_override("h_separation", 18)
	grade.add_theme_constant_override("v_separation", 4)
	v.add_child(grade)
	for k: String in Atributos.PADRAO:
		var n := Label.new()
		n.text = str(Atributos.NOMES.get(k, k))
		n.add_theme_color_override("font_color", Color(0.78, 0.76, 0.7))
		grade.add_child(n)
		var val := Label.new()
		var x := a.valor(k)
		val.text = ("%.1f" % x) if x < 10.0 and absf(x - roundf(x)) > 0.05 else str(int(roundf(x)))
		var bas := float(a.base.get(k, x))
		val.add_theme_color_override("font_color", Color("9ee07a") if x > bas + 0.05 else (Color("e08a7a") if x < bas - 0.05 else Color("f6ecd2")))
		val.tooltip_text = "Base %.1f" % bas
		grade.add_child(val)


func _process(delta: float) -> void:
	if _corpo:
		_corpo.rotation.y += delta * 0.5
