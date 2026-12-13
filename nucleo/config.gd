extends Node
## Configurações do jogador: teclas (remapeáveis), gráficos, câmera e acessibilidade.
## Fica em user://config.json. Também monta o tema escuro com dourado da interface.

signal mudou

const ARQUIVO := "user://config.json"

## Ação -> lista de teclas. Cada tecla é "tecla:W", "mouse:1" (esquerdo), "mouse:2" (direito), "mouse:3" (meio).
const TECLAS_PADRAO := {
	"frente": ["tecla:W"],
	"tras": ["tecla:S"],
	"esquerda": ["tecla:A"],
	"direita": ["tecla:D"],
	"correr": ["tecla:Shift"],
	"esquivar": ["tecla:Ctrl"],
	"pular": ["tecla:Space"],
	"soco": ["mouse:1"],
	"chute": ["mouse:2"],
	"empurrao": ["tecla:G"],
	"defender": ["tecla:C"],
	"mirar": ["mouse:3", "tecla:Alt"],
	"magia_1": ["tecla:1"],
	"magia_2": ["tecla:2"],
	"magia_3": ["tecla:3"],
	"magia_4": ["tecla:4"],
	"magia_q": ["tecla:5"],
	"magia_e": ["tecla:6"],
	"magia_r": ["tecla:7"],
	"pocao_1": ["tecla:Z"],
	"pocao_2": ["tecla:X"],
	"arma_1": ["tecla:Q"],
	"arma_2": ["tecla:E"],
	"arma_3": ["tecla:R"],
	"interagir": ["tecla:F"],
	"construir": ["tecla:N"],
	"camera": ["tecla:V"],
	"mapa": ["tecla:M"],
	"personagem": ["tecla:I"],
	"inventario": ["tecla:B"],
	"diario": ["tecla:J"],
	"grimorio": ["tecla:K"],
	"meditar": ["tecla:T"],
	"rendicao": ["tecla:Y"],
	"companheiros": ["tecla:H"],
	"pausa": ["tecla:Escape"],
	"salvar_rapido": ["tecla:F5"],
	"carregar_rapido": ["tecla:F9"],
	"editor": ["tecla:F2"],
}

## Nomes em português para a tela de teclas.
const NOMES_ACOES := {
	"frente": "Andar para a frente", "tras": "Andar para trás", "esquerda": "Andar para a esquerda",
	"direita": "Andar para a direita", "correr": "Correr", "esquivar": "Esquivar", "pular": "Pular",
	"soco": "Soco", "chute": "Chute", "empurrao": "Empurrão", "defender": "Defender / aparar",
	"mirar": "Mira de precisão", "magia_1": "Magia 1", "magia_2": "Magia 2", "magia_3": "Magia 3",
	"magia_4": "Magia 4", "magia_q": "Magia 5", "magia_e": "Magia 6", "magia_r": "Magia 7",
	"pocao_1": "Poção 1", "pocao_2": "Poção 2", "construir": "Construir", "arma_1": "Arma do atalho 1", "arma_2": "Arma do atalho 2", "arma_3": "Arma do atalho 3", "interagir": "Interagir / conversar",
	"camera": "1ª / 3ª pessoa", "mapa": "Mapa", "personagem": "Personagem", "inventario": "Inventário",
	"diario": "Diário (missões)", "grimorio": "Magias",
	"meditar": "Meditar", "rendicao": "Pedir rendição (tocar) / render-se (segurar)", "companheiros": "Companheiros", "pausa": "Pausa", "salvar_rapido": "Salvar rápido",
	"carregar_rapido": "Carregar rápido", "editor": "Abrir os editores",
}

var teclas := {}
var graficos := {
	"qualidade": "media",          # baixa | media | alta
	"distancia_visao": 6,          # em pedaços de 64 m
	"capim": 1.0,                  # densidade (0 desliga)
	"sombras": true,
	"fov": 70.0,
	"tela_cheia": false,
	"fps_alvo": 60,                # quadros por segundo que o orçamento de gente tenta manter
}
var controle := {
	"sensibilidade": 0.25,
	"inverter_y": false,
}
var acessibilidade := {
	"tremor": 1.0,                 # 0 desliga o tremor de câmera
	"flashes": 1.0,                # 0 desliga clarões fortes
	"escala_interface": 1.0,
	"dicas": true,                 # dicas do tutorial na hora certa
	"dicas_vistas": [],
}
var audio := {"geral": 0.9, "musica": 0.6, "efeitos": 0.9, "ambiente": 0.7}

var tema: Theme
var fonte_titulo: Font
var fonte_texto: Font

## Cores das sete esferas (as mesmas dos esboços combinados com o criador).
const CORES_ESFERAS := {
	"energia": Color("E5484D"), "materia": Color("E2862E"), "vida": Color("46A758"),
	"ancestralidade": Color("9B6CD8"), "peculiaridade": Color("D6409F"),
	"espaco": Color("4C7BE8"), "tempo": Color("D4B13A"),
}
const DOURADO := Color("c9a54a")
const FUNDO := Color("14161c")


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	teclas = TECLAS_PADRAO.duplicate(true)
	carregar()
	aplicar_teclas()
	_montar_tema()
	get_tree().root.theme = tema
	# o tamanho da interface escolhido vale desde a abertura do jogo
	get_tree().root.set_deferred("content_scale_factor", float(acessibilidade.get("escala_interface", 1.0)))


## Atalho de qualidade (valores também ajustáveis um a um nas configurações).
func aplicar_qualidade(q: String) -> void:
	graficos["qualidade"] = q
	match q:
		"baixa":
			graficos["distancia_visao"] = 4
			graficos["capim"] = 0.4
			graficos["sombras"] = false
		"alta":
			graficos["distancia_visao"] = 9
			graficos["capim"] = 1.5
			graficos["sombras"] = true
		_:
			graficos["distancia_visao"] = 6
			graficos["capim"] = 1.0
			graficos["sombras"] = true


func carregar() -> void:
	if not FileAccess.file_exists(ARQUIVO):
		return
	var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(ARQUIVO))
	if not d is Dictionary:
		return
	var dd: Dictionary = d
	for k: String in (dd.get("teclas", {}) as Dictionary):
		if TECLAS_PADRAO.has(k):
			teclas[k] = dd["teclas"][k]
	# antes Q e E eram magias; agora são as armas (as magias foram para 5 e 6)
	if not (dd.get("teclas", {}) as Dictionary).has("arma_1"):
		if teclas.get("magia_q", []) == ["tecla:Q"]:
			teclas["magia_q"] = TECLAS_PADRAO["magia_q"].duplicate()
		if teclas.get("magia_e", []) == ["tecla:E"]:
			teclas["magia_e"] = TECLAS_PADRAO["magia_e"].duplicate()
	if not (dd.get("teclas", {}) as Dictionary).has("arma_3") and teclas.get("magia_r", []) == ["tecla:R"]:
		teclas["magia_r"] = TECLAS_PADRAO["magia_r"].duplicate()
	# configurações antigas (antes da tecla de personagem): I era o inventário
	if not (dd.get("teclas", {}) as Dictionary).has("personagem") and teclas.get("inventario", []) == ["tecla:I"]:
		teclas["inventario"] = TECLAS_PADRAO["inventario"].duplicate()
	for grupo: Array in [[graficos, "graficos"], [controle, "controle"], [acessibilidade, "acessibilidade"], [audio, "audio"]]:
		var alvo: Dictionary = grupo[0]
		var lido: Dictionary = dd.get(grupo[1], {})
		for k: String in lido:
			if alvo.has(k):
				alvo[k] = lido[k]


func salvar() -> void:
	var d := {"teclas": teclas, "graficos": graficos, "controle": controle, "acessibilidade": acessibilidade, "audio": audio}
	var f := FileAccess.open(ARQUIVO, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(d, "\t"))
	mudou.emit()


func aplicar_teclas() -> void:
	for acao: String in TECLAS_PADRAO:
		if InputMap.has_action(acao):
			InputMap.action_erase_events(acao)
		else:
			InputMap.add_action(acao, 0.2)
		for t: String in teclas.get(acao, []):
			var ev := evento_de(t)
			if ev:
				InputMap.action_add_event(acao, ev)


func trocar_tecla(acao: String, indice: int, codigo: String) -> void:
	var lista: Array = teclas.get(acao, []).duplicate()
	while lista.size() <= indice:
		lista.append("")
	lista[indice] = codigo
	lista = lista.filter(func(x: String) -> bool: return x != "")
	teclas[acao] = lista
	aplicar_teclas()
	salvar()


func restaurar_teclas() -> void:
	teclas = TECLAS_PADRAO.duplicate(true)
	aplicar_teclas()
	salvar()


static func evento_de(codigo: String) -> InputEvent:
	var partes := codigo.split(":", true, 1)
	if partes.size() != 2:
		return null
	if partes[0] == "tecla":
		var ev := InputEventKey.new()
		ev.physical_keycode = OS.find_keycode_from_string(partes[1])
		if ev.physical_keycode == KEY_NONE:
			return null
		return ev
	if partes[0] == "mouse":
		var m := InputEventMouseButton.new()
		m.button_index = int(partes[1]) as MouseButton
		return m
	return null


static func codigo_de(ev: InputEvent) -> String:
	if ev is InputEventKey:
		var k := ev as InputEventKey
		var kc := k.physical_keycode if k.physical_keycode != KEY_NONE else k.keycode
		return "tecla:" + OS.get_keycode_string(kc)
	if ev is InputEventMouseButton:
		return "mouse:%d" % (ev as InputEventMouseButton).button_index
	return ""


## Texto curto da tecla de uma ação, para mostrar na interface ("Q", "Mouse esq.").
func nome_tecla(acao: String) -> String:
	var lista: Array = teclas.get(acao, [])
	if lista.is_empty():
		return "—"
	return nome_codigo(lista[0])


static func nome_codigo(codigo: String) -> String:
	var p := codigo.split(":", true, 1)
	if p.size() < 2:
		return codigo
	if p[0] == "mouse":
		return {"1": "Mouse esq.", "2": "Mouse dir.", "3": "Mouse meio"}.get(p[1], "Mouse " + p[1])
	return {"Space": "Espaço", "Escape": "Esc", "Ctrl": "Ctrl", "Shift": "Shift"}.get(p[1], p[1])


func cor_esfera(esfera: String) -> Color:
	return CORES_ESFERAS.get(esfera, DOURADO)


# ---------------------------------------------------------------- tema

func _montar_tema() -> void:
	fonte_texto = load("res://assets/fontes/Inter.ttf")
	var titulo := FontVariation.new()
	titulo.base_font = load("res://assets/fontes/Cinzel.ttf")
	titulo.variation_opentype = {"wght": 600}
	fonte_titulo = titulo
	var t := Theme.new()
	t.default_font = fonte_texto
	t.default_font_size = 15
	var texto := Color("e8e2d4")
	var fraco := Color("9a978f")

	var painel := _caixa(Color(0.08, 0.085, 0.105, 0.94), DOURADO.darkened(0.45), 1, 6)
	t.set_stylebox("panel", "Panel", painel)
	t.set_stylebox("panel", "PanelContainer", painel)
	var popup := _caixa(Color(0.07, 0.075, 0.09, 0.98), DOURADO.darkened(0.2), 1, 6)
	t.set_stylebox("panel", "PopupPanel", popup)
	t.set_stylebox("panel", "PopupMenu", popup)
	t.set_stylebox("embedded_border", "Window", popup)

	var b_normal := _caixa(Color("1d2028"), DOURADO.darkened(0.55), 1, 5, 10, 6)
	var b_hover := _caixa(Color("262a35"), DOURADO.darkened(0.15), 1, 5, 10, 6)
	var b_press := _caixa(Color("2e2a1e"), DOURADO, 1, 5, 10, 6)
	var b_off := _caixa(Color("17191f"), Color("2a2c33"), 1, 5, 10, 6)
	var b_foco := _caixa(Color(0, 0, 0, 0), DOURADO.lightened(0.2), 1, 5, 10, 6)
	b_foco.draw_center = false
	for tipo: String in ["Button", "OptionButton", "MenuButton"]:
		t.set_stylebox("normal", tipo, b_normal)
		t.set_stylebox("hover", tipo, b_hover)
		t.set_stylebox("pressed", tipo, b_press)
		t.set_stylebox("hover_pressed", tipo, b_press)
		t.set_stylebox("disabled", tipo, b_off)
		t.set_stylebox("focus", tipo, b_foco)
		t.set_color("font_color", tipo, texto)
		t.set_color("font_hover_color", tipo, Color.WHITE)
		t.set_color("font_pressed_color", tipo, DOURADO.lightened(0.3))
		t.set_color("font_disabled_color", tipo, fraco.darkened(0.3))
	t.set_color("font_color", "Label", texto)
	t.set_color("font_color", "CheckBox", texto)
	t.set_color("font_color", "CheckButton", texto)

	var campo := _caixa(Color("101217"), Color("30333c"), 1, 4, 8, 5)
	var campo_foco := _caixa(Color("101217"), DOURADO.darkened(0.1), 1, 4, 8, 5)
	for tipo2: String in ["LineEdit", "TextEdit", "SpinBox"]:
		t.set_stylebox("normal", tipo2, campo)
		t.set_stylebox("focus", tipo2, campo_foco)
		t.set_stylebox("read_only", tipo2, campo)
		t.set_color("font_color", tipo2, texto)
		t.set_color("caret_color", tipo2, DOURADO)
		t.set_color("selection_color", tipo2, DOURADO.darkened(0.5))

	var aba_sel := _caixa(Color("232631"), DOURADO, 0, 4, 14, 6)
	aba_sel.border_width_bottom = 2
	var aba := _caixa(Color("16181e"), Color(0, 0, 0, 0), 0, 4, 14, 6)
	var aba_hover := _caixa(Color("1e2129"), Color(0, 0, 0, 0), 0, 4, 14, 6)
	t.set_stylebox("tab_selected", "TabBar", aba_sel)
	t.set_stylebox("tab_unselected", "TabBar", aba)
	t.set_stylebox("tab_hovered", "TabBar", aba_hover)
	t.set_stylebox("tab_selected", "TabContainer", aba_sel)
	t.set_stylebox("tab_unselected", "TabContainer", aba)
	t.set_stylebox("tab_hovered", "TabContainer", aba_hover)
	t.set_stylebox("panel", "TabContainer", painel)
	t.set_color("font_selected_color", "TabBar", DOURADO.lightened(0.3))
	t.set_color("font_unselected_color", "TabBar", fraco)
	t.set_color("font_selected_color", "TabContainer", DOURADO.lightened(0.3))
	t.set_color("font_unselected_color", "TabContainer", fraco)

	var barra_fundo := _caixa(Color(0, 0, 0, 0.55), Color(0, 0, 0, 0.8), 1, 3)
	var barra_cheia := _caixa(DOURADO, Color(0, 0, 0, 0), 0, 3)
	t.set_stylebox("background", "ProgressBar", barra_fundo)
	t.set_stylebox("fill", "ProgressBar", barra_cheia)
	t.set_color("font_color", "ProgressBar", texto)

	var trilho := _caixa(Color("101217"), Color("30333c"), 1, 3)
	trilho.content_margin_top = 3
	trilho.content_margin_bottom = 3
	t.set_stylebox("slider", "HSlider", trilho)
	var cheio := _caixa(DOURADO.darkened(0.25), Color(0, 0, 0, 0), 0, 3)
	cheio.content_margin_top = 3
	cheio.content_margin_bottom = 3
	t.set_stylebox("grabber_area", "HSlider", cheio)
	t.set_stylebox("grabber_area_highlight", "HSlider", cheio)

	var lista := _caixa(Color("101217"), Color("2a2c33"), 1, 4)
	t.set_stylebox("panel", "ItemList", lista)
	t.set_stylebox("panel", "Tree", lista)
	t.set_stylebox("selected", "ItemList", _caixa(DOURADO.darkened(0.6), DOURADO.darkened(0.2), 1, 3))
	t.set_stylebox("selected_focus", "ItemList", _caixa(DOURADO.darkened(0.6), DOURADO, 1, 3))
	t.set_stylebox("selected", "Tree", _caixa(DOURADO.darkened(0.6), DOURADO.darkened(0.2), 1, 3))
	t.set_stylebox("selected_focus", "Tree", _caixa(DOURADO.darkened(0.6), DOURADO, 1, 3))
	t.set_color("font_color", "ItemList", texto)
	t.set_color("font_color", "Tree", texto)
	t.set_color("font_selected_color", "ItemList", Color.WHITE)
	t.set_stylebox("panel", "GraphNode", _caixa(Color("1a1c23"), Color("3a3d47"), 1, 6, 10, 6))
	t.set_stylebox("titlebar", "GraphNode", _caixa(Color("232631"), DOURADO.darkened(0.4), 1, 6, 10, 6))
	t.set_stylebox("titlebar_selected", "GraphNode", _caixa(Color("2b2a24"), DOURADO, 1, 6, 10, 6))
	t.set_stylebox("panel_selected", "GraphNode", _caixa(Color("1a1c23"), DOURADO, 1, 6, 10, 6))
	t.set_color("font_color", "TooltipLabel", texto)
	t.set_stylebox("panel", "TooltipPanel", _caixa(Color("0e0f13"), DOURADO.darkened(0.2), 1, 4, 8, 6))
	t.set_constant("separation", "HBoxContainer", 6)
	t.set_constant("separation", "VBoxContainer", 6)
	tema = t


static func _caixa(fundo: Color, borda: Color, largura: int, raio: int, mx := 8, my := 6) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = fundo
	s.border_color = borda
	s.set_border_width_all(largura)
	s.set_corner_radius_all(raio)
	s.content_margin_left = mx
	s.content_margin_right = mx
	s.content_margin_top = my
	s.content_margin_bottom = my
	s.anti_aliasing = true
	return s


## Rótulo com a fonte de título (Cinzel).
func titulo(texto: String, tamanho := 22, cor := DOURADO) -> Label:
	var l := Label.new()
	l.text = texto
	l.add_theme_font_override("font", fonte_titulo)
	l.add_theme_font_size_override("font_size", tamanho)
	l.add_theme_color_override("font_color", cor)
	return l
