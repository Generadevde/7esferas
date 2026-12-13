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
	"chute": ["tecla:Q"],
	"empurrao": ["tecla:G"],
	"defender": ["tecla:C"],
	"mirar": ["mouse:3", "tecla:Alt"],
	"lancar_magia": ["mouse:2"],
	"barra_prox": ["mouse:5"],
	"barra_ant": ["mouse:4"],
	"barra_1": ["tecla:1"],
	"barra_2": ["tecla:2"],
	"barra_3": ["tecla:3"],
	"barra_4": ["tecla:4"],
	"barra_5": ["tecla:5"],
	"barra_6": ["tecla:6"],
	"barra_7": ["tecla:7"],
	"barra_8": ["tecla:8"],
	"barra_9": ["tecla:9"],
	"barra_10": ["tecla:0"],
	"pocao_1": ["tecla:Z"],
	"pocao_2": ["tecla:X"],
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
	"mirar": "Mira de precisão", "lancar_magia": "Lançar a magia da mão (segurar carrega)",
	"barra_prox": "Barra: próximo", "barra_ant": "Barra: anterior",
	"barra_1": "Barra 1", "barra_2": "Barra 2", "barra_3": "Barra 3", "barra_4": "Barra 4", "barra_5": "Barra 5",
	"barra_6": "Barra 6", "barra_7": "Barra 7", "barra_8": "Barra 8", "barra_9": "Barra 9", "barra_10": "Barra 10",
	"pocao_1": "Poção 1", "pocao_2": "Poção 2", "construir": "Construir", "interagir": "Interagir / conversar",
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
## O tema das janelas e do HUD (1.5).
var aparencia := {"tema": "classico"}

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

## Os temas (1.5). Cada um tem as cores das janelas, dos botões, dos espaços
## e do HUD; o desenho do fundo (pergaminho, pedra, madeira) sai de TemaRpg.
const TEMAS := {
	"classico": {"nome": "Clássico (azul e dourado)", "estilo": "classico", "textura": "",
		"painel": Color(0.08, 0.085, 0.105, 0.94), "popup": Color(0.07, 0.075, 0.09, 0.98), "borda": Color("c9a54a"),
		"ouro": Color("c9a54a"), "texto": Color("e8e2d4"), "fraco": Color("9a978f"), "titulo": Color("c9a54a"),
		"botao": Color("1d2028"), "botao_hover": Color("262a35"), "botao_press": Color("2e2a1e"), "botao_texto": Color("e8e2d4"),
		"campo": Color("101217"), "celula": Color(0.06, 0.065, 0.08, 0.9), "raio": 5, "hud": Color(0.05, 0.05, 0.065, 0.82),
		"acento": Color("d8b36a"), "acento_claro": Color("e2c27a"), "acento_escuro": Color("8c6a2c"), "contorno": Color("3a2a0c"),
		"costura": Color("d8b36a"), "tinta": Color(1, 1, 1)},
	"couro": {"nome": "Pergaminho e couro", "estilo": "couro", "textura": "couro", "textura_hud": "couro", "textura_botao": "pergaminho",
		"painel": Color(0.2, 0.12, 0.07, 0.97), "popup": Color(0.17, 0.1, 0.06, 0.98), "borda": Color("b08850"),
		"ouro": Color("dcb66c"), "texto": Color("ecdfc4"), "fraco": Color("ab9c82"), "titulo": Color("4a2a14"),
		"botao": Color("d8c49a"), "botao_hover": Color("e6d4ac"), "botao_press": Color("b8a27a"), "botao_texto": Color("3b2414"),
		"campo": Color("1a110b"), "celula": Color(0.13, 0.08, 0.05, 0.92), "raio": 3, "hud": Color(0.16, 0.1, 0.06, 0.9),
		"acento": Color("c89a52"), "acento_claro": Color("e0bb74"), "acento_escuro": Color("6b4522"), "contorno": Color("1f120a"),
		"costura": Color("d8c49a"), "tinta": Color(1, 1, 1)},
	"pedra": {"nome": "Pedra e ferro escuro", "estilo": "ferro", "textura": "pedra", "textura_hud": "ferro", "textura_botao": "ferro",
		"painel": Color(0.12, 0.12, 0.13, 0.97), "popup": Color(0.1, 0.1, 0.11, 0.98), "borda": Color("7a7f86"),
		"ouro": Color("cdb479"), "texto": Color("dedcd6"), "fraco": Color("9a9894"), "titulo": Color("ece8de"),
		"botao": Color("2c2e31"), "botao_hover": Color("3a3d41"), "botao_press": Color("222326"), "botao_texto": Color("e4e2dc"),
		"campo": Color("101012"), "celula": Color(0.09, 0.09, 0.1, 0.92), "raio": 2, "hud": Color(0.1, 0.1, 0.11, 0.9),
		"acento": Color("aeb3ba"), "acento_claro": Color("cfd3d8"), "acento_escuro": Color("4d5157"), "contorno": Color("121315"),
		"costura": Color("aeb3ba"), "tinta": Color(0.95, 0.95, 0.97)},
	"madeira": {"nome": "Madeira e bronze", "estilo": "bronze", "textura": "madeira", "textura_hud": "madeira", "textura_botao": "madeira",
		"painel": Color(0.16, 0.1, 0.06, 0.97), "popup": Color(0.14, 0.09, 0.05, 0.98), "borda": Color("b07a3a"),
		"ouro": Color("e0a95a"), "texto": Color("f0e2c8"), "fraco": Color("b09c80"), "titulo": Color("f6dcae"),
		"botao": Color("4a2e1a"), "botao_hover": Color("5c3a22"), "botao_press": Color("38220f"), "botao_texto": Color("f2e2c4"),
		"campo": Color("1c120a"), "celula": Color(0.12, 0.07, 0.04, 0.92), "raio": 3, "hud": Color(0.14, 0.09, 0.05, 0.9),
		"acento": Color("c98a46"), "acento_claro": Color("e6a862"), "acento_escuro": Color("7a4a22"), "contorno": Color("1e1008"),
		"costura": Color("c98a46"), "tinta": Color(1, 1, 1)},
}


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
	# 1.5: o botão direito lança a magia da mão; o chute foi para o Q
	if not (dd.get("teclas", {}) as Dictionary).has("lancar_magia") and teclas.get("chute", []) == ["mouse:2"]:
		teclas["chute"] = TECLAS_PADRAO["chute"].duplicate()
	# configurações antigas (antes da tecla de personagem): I era o inventário
	if not (dd.get("teclas", {}) as Dictionary).has("personagem") and teclas.get("inventario", []) == ["tecla:I"]:
		teclas["inventario"] = TECLAS_PADRAO["inventario"].duplicate()
	for grupo: Array in [[graficos, "graficos"], [controle, "controle"], [acessibilidade, "acessibilidade"], [audio, "audio"], [aparencia, "aparencia"]]:
		var alvo: Dictionary = grupo[0]
		var lido: Dictionary = dd.get(grupo[1], {})
		for k: String in lido:
			if alvo.has(k):
				alvo[k] = lido[k]


func salvar() -> void:
	var d := {"teclas": teclas, "graficos": graficos, "controle": controle, "acessibilidade": acessibilidade, "audio": audio, "aparencia": aparencia}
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
		return {"1": "Mouse esq.", "2": "Mouse dir.", "3": "Mouse meio", "4": "Rodinha ↑", "5": "Rodinha ↓"}.get(p[1], "Mouse " + p[1])
	return {"Space": "Espaço", "Escape": "Esc", "Ctrl": "Ctrl", "Shift": "Shift"}.get(p[1], p[1])


## As cores do tema escolhido.
func tema_cores() -> Dictionary:
	return TEMAS.get(str(aparencia.get("tema", "classico")), TEMAS["classico"])


func cor_esfera(esfera: String) -> Color:
	return CORES_ESFERAS.get(esfera, DOURADO)


# ---------------------------------------------------------------- tema

func _montar_tema() -> void:
	fonte_texto = load("res://assets/fontes/Inter.ttf")
	var titulo_f := FontVariation.new()
	titulo_f.base_font = load("res://assets/fontes/Cinzel.ttf")
	titulo_f.variation_opentype = {"wght": 600}
	fonte_titulo = titulo_f
	var p := tema_cores()
	var OURO: Color = p["ouro"]
	var t := Theme.new()
	t.default_font = fonte_texto
	t.default_font_size = 15
	var texto: Color = p["texto"]
	var fraco: Color = p["fraco"]
	var r := int(p["raio"])

	var painel := _caixa(p["painel"], Color(p["borda"]).darkened(0.45), 1, r + 1)
	t.set_stylebox("panel", "Panel", painel)
	t.set_stylebox("panel", "PanelContainer", painel)
	var popup := _caixa(p["popup"], Color(p["borda"]).darkened(0.2), 1, r + 1)
	t.set_stylebox("panel", "PopupPanel", popup)
	t.set_stylebox("panel", "PopupMenu", popup)
	t.set_stylebox("embedded_border", "Window", popup)

	var b_normal: StyleBox = TemaRpg.caixa_botao("normal")
	var b_hover: StyleBox = TemaRpg.caixa_botao("hover")
	var b_press: StyleBox = TemaRpg.caixa_botao("pressed")
	var b_off: StyleBox = TemaRpg.caixa_botao("disabled")
	if b_normal == null:
		b_normal = _caixa(p["botao"], OURO.darkened(0.55), 1, r, 10, 6)
		b_hover = _caixa(p["botao_hover"], OURO.darkened(0.15), 1, r, 10, 6)
		b_press = _caixa(p["botao_press"], OURO, 1, r, 10, 6)
		b_off = _caixa(Color(p["botao"]).darkened(0.25), Color("2a2c33"), 1, r, 10, 6)
	var b_foco := _caixa(Color(0, 0, 0, 0), OURO.lightened(0.2), 1, r, 10, 6)
	b_foco.draw_center = false
	var bt: Color = p["botao_texto"]
	for tipo: String in ["Button", "OptionButton", "MenuButton"]:
		t.set_stylebox("normal", tipo, b_normal)
		t.set_stylebox("hover", tipo, b_hover)
		t.set_stylebox("pressed", tipo, b_press)
		t.set_stylebox("hover_pressed", tipo, b_press)
		t.set_stylebox("disabled", tipo, b_off)
		t.set_stylebox("focus", tipo, b_foco)
		t.set_color("font_color", tipo, bt)
		t.set_color("font_hover_color", tipo, bt.lightened(0.2) if bt.get_luminance() > 0.5 else bt.darkened(0.2))
		t.set_color("font_pressed_color", tipo, OURO.lightened(0.3) if bt.get_luminance() > 0.5 else bt)
		t.set_color("font_disabled_color", tipo, Color(bt, 0.45))
	t.set_color("font_color", "Label", texto)
	t.set_color("font_color", "CheckBox", texto)
	t.set_color("font_color", "CheckButton", texto)

	var campo := _caixa(p["campo"], Color("30333c"), 1, r - 1, 8, 5)
	var campo_foco := _caixa(p["campo"], OURO.darkened(0.1), 1, r - 1, 8, 5)
	for tipo2: String in ["LineEdit", "TextEdit", "SpinBox"]:
		t.set_stylebox("normal", tipo2, campo)
		t.set_stylebox("focus", tipo2, campo_foco)
		t.set_stylebox("read_only", tipo2, campo)
		t.set_color("font_color", tipo2, texto)
		t.set_color("caret_color", tipo2, OURO)
		t.set_color("selection_color", tipo2, OURO.darkened(0.5))

	var aba_sel := _caixa(Color(p["botao_hover"]), OURO, 0, r - 1, 14, 6)
	aba_sel.border_width_bottom = 2
	var aba := _caixa(Color(p["campo"]), Color(0, 0, 0, 0), 0, r - 1, 14, 6)
	var aba_hover := _caixa(Color(p["botao"]), Color(0, 0, 0, 0), 0, r - 1, 14, 6)
	t.set_stylebox("tab_selected", "TabBar", aba_sel)
	t.set_stylebox("tab_unselected", "TabBar", aba)
	t.set_stylebox("tab_hovered", "TabBar", aba_hover)
	t.set_stylebox("tab_selected", "TabContainer", aba_sel)
	t.set_stylebox("tab_unselected", "TabContainer", aba)
	t.set_stylebox("tab_hovered", "TabContainer", aba_hover)
	t.set_stylebox("panel", "TabContainer", painel)
	var aba_txt := OURO.lightened(0.3) if Color(p["botao_hover"]).get_luminance() < 0.5 else Color(p["botao_texto"])
	t.set_color("font_selected_color", "TabBar", aba_txt)
	t.set_color("font_unselected_color", "TabBar", fraco)
	t.set_color("font_selected_color", "TabContainer", aba_txt)
	t.set_color("font_unselected_color", "TabContainer", fraco)

	var barra_fundo := _caixa(Color(0, 0, 0, 0.55), Color(0, 0, 0, 0.8), 1, 3)
	var barra_cheia := _caixa(OURO, Color(0, 0, 0, 0), 0, 3)
	t.set_stylebox("background", "ProgressBar", barra_fundo)
	t.set_stylebox("fill", "ProgressBar", barra_cheia)
	t.set_color("font_color", "ProgressBar", texto)

	var trilho := _caixa(p["campo"], Color("30333c"), 1, 3)
	trilho.content_margin_top = 3
	trilho.content_margin_bottom = 3
	t.set_stylebox("slider", "HSlider", trilho)
	var cheio := _caixa(OURO.darkened(0.25), Color(0, 0, 0, 0), 0, 3)
	cheio.content_margin_top = 3
	cheio.content_margin_bottom = 3
	t.set_stylebox("grabber_area", "HSlider", cheio)
	t.set_stylebox("grabber_area_highlight", "HSlider", cheio)

	var lista := _caixa(p["campo"], Color("2a2c33"), 1, r - 1)
	t.set_stylebox("panel", "ItemList", lista)
	t.set_stylebox("panel", "Tree", lista)
	t.set_stylebox("selected", "ItemList", _caixa(OURO.darkened(0.6), OURO.darkened(0.2), 1, 3))
	t.set_stylebox("selected_focus", "ItemList", _caixa(OURO.darkened(0.6), OURO, 1, 3))
	t.set_stylebox("selected", "Tree", _caixa(OURO.darkened(0.6), OURO.darkened(0.2), 1, 3))
	t.set_stylebox("selected_focus", "Tree", _caixa(OURO.darkened(0.6), OURO, 1, 3))
	t.set_color("font_color", "ItemList", texto)
	t.set_color("font_color", "Tree", texto)
	t.set_color("font_selected_color", "ItemList", Color.WHITE)
	t.set_color("font_color", "RichTextLabel", texto)
	t.set_color("default_color", "RichTextLabel", texto)
	t.set_stylebox("panel", "GraphNode", _caixa(Color("1a1c23"), Color("3a3d47"), 1, 6, 10, 6))
	t.set_stylebox("titlebar", "GraphNode", _caixa(Color("232631"), OURO.darkened(0.4), 1, 6, 10, 6))
	t.set_stylebox("titlebar_selected", "GraphNode", _caixa(Color("2b2a24"), OURO, 1, 6, 10, 6))
	t.set_stylebox("panel_selected", "GraphNode", _caixa(Color("1a1c23"), OURO, 1, 6, 10, 6))
	t.set_color("font_color", "TooltipLabel", texto)
	t.set_stylebox("panel", "TooltipPanel", _caixa(p["popup"], OURO.darkened(0.2), 1, 4, 8, 6))
	t.set_constant("separation", "HBoxContainer", 6)
	t.set_constant("separation", "VBoxContainer", 6)
	tema = t


## Troca o tema (janelas, botões, HUD) na hora.
func aplicar_tema(nome: String) -> void:
	if not TEMAS.has(nome):
		return
	aparencia["tema"] = nome
	TemaRpg.esquecer()
	_montar_tema()
	get_tree().root.theme = tema
	mudou.emit()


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
func titulo(texto: String, tamanho := 22, cor := Color(0, 0, 0, 0)) -> Label:
	var l := Label.new()
	l.text = texto
	l.add_theme_font_override("font", fonte_titulo)
	l.add_theme_font_size_override("font_size", tamanho)
	l.add_theme_color_override("font_color", cor if cor.a > 0.0 else Color(tema_cores()["ouro"]))
	return l
