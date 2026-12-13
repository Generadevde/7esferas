class_name EditorSistema
extends Control
## Sistema: conferir o projeto inteiro (o que aponta para algo que não existe),
## quanto há de cada coisa, a situação do catálogo dos 200 poderes e a pasta
## do mundo. Um modo só: um botão e uma lista em português.

var _saida: RichTextLabel


func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)


func _ready() -> void:
	var h := HSplitContainer.new()
	h.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	h.split_offset = 360
	add_child(h)
	var esq := VBoxContainer.new()
	esq.custom_minimum_size = Vector2(330, 0)
	esq.add_theme_constant_override("separation", 8)
	h.add_child(esq)
	esq.add_child(Config.titulo("Conferir o projeto", 20))
	var ex := Label.new()
	ex.text = "Olha cada magia, evento, missão, bicho, loja, receita, tabela de loot, ameaça e portal e diz o que aponta para algo que não existe."
	ex.autowrap_mode = TextServer.AUTOWRAP_WORD
	ex.modulate = Color(1, 1, 1, 0.7)
	esq.add_child(ex)
	var b := Button.new()
	b.text = "Conferir tudo"
	b.pressed.connect(_conferir)
	esq.add_child(b)
	var pasta := Button.new()
	pasta.text = "Abrir a pasta deste mundo"
	pasta.pressed.connect(func() -> void:
		var caminho := Projeto.caminho("")
		if caminho != "":
			OS.shell_open(ProjectSettings.globalize_path(caminho)))
	esq.add_child(pasta)
	esq.add_child(HSeparator.new())
	# sorte do mundo (Aleatoriedade): repetir os sorteios com uma semente
	esq.add_child(Config.titulo("Sorte do mundo", 18))
	Sorte.carregar(Projeto.estado)
	var rep := CheckBox.new()
	rep.text = "Sorteio repetível (mesma semente, mesmo resultado)"
	rep.button_pressed = Sorte.repetir
	var sem := SpinBox.new()
	sem.min_value = 0
	sem.max_value = 999999999
	sem.value = Sorte.semente
	sem.prefix = "Semente"
	var gravar := func() -> void:
		Sorte.repetir = rep.button_pressed
		Sorte.semente = int(sem.value)
		Projeto.estado["sorte"] = Sorte.estado()
		Projeto.salvar_jogo()
	rep.toggled.connect(func(_v: bool) -> void: gravar.call())
	sem.value_changed.connect(func(_v: float) -> void: gravar.call())
	esq.add_child(rep)
	esq.add_child(sem)
	var ex2 := Label.new()
	ex2.text = "Ligado: o que cai de quem morre, o que tem nos baús, os encontros e os acontecimentos de cada hora saem sempre iguais neste mundo."
	ex2.autowrap_mode = TextServer.AUTOWRAP_WORD
	ex2.modulate = Color(1, 1, 1, 0.7)
	esq.add_child(ex2)
	esq.add_child(HSeparator.new())
	esq.add_child(Config.titulo("Catálogo dos 200 poderes", 18))
	var cat := Conferencia.catalogo()
	var lc := Label.new()
	lc.text = "Aprovados: %d   Parciais: %d   Bloqueados: %d\nO que falta em cada um está na ficha da magia (editor de magias) e em docs/CATALOGO.md." % [int(cat["aprovado"]), int(cat["parcial"]), int(cat["bloqueado"])]
	lc.autowrap_mode = TextServer.AUTOWRAP_WORD
	esq.add_child(lc)
	_saida = RichTextLabel.new()
	_saida.bbcode_enabled = true
	_saida.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(_saida)
	_resumo()


const NOMES := {"magias": "Magias", "eventos": "Eventos", "missoes": "Missões", "encontros": "Encontros", "ameacas": "Ameaças", "itens": "Itens",
	"loot": "Tabelas de loot", "receitas": "Receitas", "lojas": "Lojas", "servicos": "Serviços", "especies": "Espécies e bichos", "regioes": "Regiões",
	"construcoes": "Construções", "habitantes": "Moradores", "reinos": "Reinos", "culturas": "Culturas", "profissoes": "Profissões", "biomas": "Biomas",
	"prefabs": "Prefabs", "modulos": "Módulos de construção", "portais": "Portais", "dimensoes": "Dimensões", "titulos": "Títulos", "crimes": "Crimes"}


func _resumo() -> void:
	var r := Conferencia.resumo()
	var t := "[font_size=18][color=#c9a54a]O que este mundo tem[/color][/font_size]\n"
	for k: String in NOMES:
		if r.has(k):
			t += "%s: %d\n" % [NOMES[k], int(r[k])]
	_saida.text = t


func _conferir() -> void:
	var ps := Conferencia.tudo()
	var t := "[font_size=18][color=#c9a54a]Conferência[/color][/font_size]\n"
	if ps.is_empty():
		t += "[color=#8fd18f]Tudo certo: nada aponta para algo que não existe.[/color]\n"
	else:
		t += "%d problema%s:\n" % [ps.size(), "" if ps.size() == 1 else "s"]
		for p: Array in ps:
			var d := Registro.obter(str(p[0]), str(p[1]))
			t += "• [b]%s[/b] — %s: %s\n" % [NOMES.get(str(p[0]), str(p[0])), d.get("nome", d.get("titulo", p[1])), p[2]]
	_saida.text = t
