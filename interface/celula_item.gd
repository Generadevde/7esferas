class_name CelulaItem
extends Control
## Um espaço com desenho (1.5): item do inventário, peça vestida, espaço da
## barra (arma ou magia) ou atalho Z/X. Mostra o ícone (o modelo do item ou o
## símbolo da magia), a quantidade, a durabilidade e a tecla; arrasta e
## recebe o que for arrastado; clique, clique duplo e botão direito.

var item_id := ""                  # o ícone vem do modelo do item
var magia: Dictionary = {}         # ou o símbolo da magia
var desenho: Callable              # ou um desenho próprio
var cor_borda := Color(0.42, 0.36, 0.24)
var quantidade := -1
var durabilidade := -1.0           # 0..1 (-1 = não mostra)
var tecla := ""
var rotulo := ""                   # texto pequeno embaixo (espaços vestidos)
var escolhida := false
var apagada := false
var dado_arrasto: Variant = null   # o que sai ao arrastar (null = não arrasta)
var aceita: Callable               # func(dado) -> bool
var ao_soltar: Callable            # func(dado)
var ao_clicar: Callable            # func(botao: int, duplo: bool)
var _icone: Texture2D
var _por_cima := false


func _init() -> void:
	custom_minimum_size = Vector2(64, 64)
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_entered.connect(func() -> void:
		_por_cima = true
		queue_redraw())
	mouse_exited.connect(func() -> void:
		_por_cima = false
		queue_redraw())


func _process(_d: float) -> void:
	if item_id != "" and _icone == null:
		_icone = IconesItens.de(item_id)
		if _icone:
			queue_redraw()


func mudar_item(id: String) -> void:
	item_id = id
	_icone = IconesItens.de(id) if id != "" else null
	queue_redraw()


var _apertou := false


## O clique conta ao soltar (assim dá para começar a arrastar sem a tela se
## refazer embaixo do mouse); o clique duplo conta na hora.
func _gui_input(e: InputEvent) -> void:
	if not e is InputEventMouseButton or not ao_clicar.is_valid():
		return
	var b := e as InputEventMouseButton
	if b.button_index == MOUSE_BUTTON_LEFT:
		if b.pressed and b.double_click:
			_apertou = false
			ao_clicar.call(1, true)
		elif b.pressed:
			_apertou = true
		elif _apertou:
			_apertou = false
			ao_clicar.call(1, false)
		accept_event()
	elif b.button_index == MOUSE_BUTTON_RIGHT and b.pressed:
		ao_clicar.call(2, false)
		accept_event()


func _notification(what: int) -> void:
	if what == NOTIFICATION_DRAG_BEGIN:
		_apertou = false


func _get_drag_data(_p: Vector2) -> Variant:
	if dado_arrasto == null:
		return null
	var previa := CelulaItem.new()
	previa.item_id = item_id
	previa._icone = _icone
	previa.magia = magia
	previa.desenho = desenho
	previa.cor_borda = cor_borda
	previa.size = Vector2(56, 56)
	previa.modulate = Color(1, 1, 1, 0.85)
	var c := Control.new()
	c.add_child(previa)
	previa.position = -previa.size * 0.5
	set_drag_preview(c)
	return dado_arrasto


func _can_drop_data(_p: Vector2, dado: Variant) -> bool:
	return aceita.is_valid() and bool(aceita.call(dado))


func _drop_data(_p: Vector2, dado: Variant) -> void:
	if ao_soltar.is_valid():
		ao_soltar.call(dado)


func _draw() -> void:
	var r := Rect2(Vector2.ZERO, size)
	var t := Config.tema_cores()
	var fundo := StyleBoxFlat.new()
	fundo.bg_color = t["celula"]
	fundo.border_color = cor_borda.lightened(0.25) if (_por_cima or escolhida) else cor_borda
	fundo.set_border_width_all(3 if escolhida else 2)
	fundo.set_corner_radius_all(int(t["raio"]))
	draw_style_box(fundo, r)
	# um brilho de baixo para cima na cor da borda (raridade, esfera)
	if not _vazia():
		draw_rect(Rect2(3, size.y * 0.55, size.x - 6, size.y * 0.45 - 3), Color(cor_borda, 0.16))
	var dentro := r.grow(-6)
	var a := 0.4 if apagada else 1.0
	if _icone:
		draw_circle(size * 0.5, size.x * 0.4, Color(0.85, 0.8, 0.7, 0.1 * a))
		draw_texture_rect(_icone, dentro, false, Color(1, 1, 1, a))
	elif not magia.is_empty():
		Magias.desenhar_icone(self, r.grow(-4), magia)
	elif desenho.is_valid():
		desenho.call(self)
	elif item_id != "":
		# ainda sem ícone: a inicial do nome
		var f0 := get_theme_default_font()
		var n := str(Inventario.item(item_id).get("nome", "?")).left(1)
		draw_string(f0, Vector2(size.x * 0.5 - 6, size.y * 0.5 + 8), n, HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color(1, 1, 1, 0.6))
	if escolhida:
		draw_rect(r.grow(-2), Color(1, 0.92, 0.6, 0.12))
	var f := get_theme_default_font()
	if durabilidade >= 0.0 and durabilidade < 0.999:
		var w := (size.x - 12) * clampf(durabilidade, 0.0, 1.0)
		draw_rect(Rect2(6, size.y - 7, size.x - 12, 3), Color(0, 0, 0, 0.6))
		draw_rect(Rect2(6, size.y - 7, w, 3), Color("e08a7a") if durabilidade < 0.3 else Color("9ee07a"))
	if quantidade > 1:
		var txt := str(quantidade)
		var tw := f.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x
		draw_string_outline(f, Vector2(size.x - tw - 5, size.y - 9), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, 4, Color(0, 0, 0, 0.9))
		draw_string(f, Vector2(size.x - tw - 5, size.y - 9), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color.WHITE)
	if tecla != "":
		var kw := f.get_string_size(tecla, HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x
		var caixa := Rect2(-3, -3, kw + 9, 15)
		var s2 := StyleBoxFlat.new()
		s2.bg_color = Color(0.03, 0.03, 0.04, 0.95)
		s2.border_color = t["borda"]
		s2.set_border_width_all(1)
		s2.set_corner_radius_all(3)
		draw_style_box(s2, caixa)
		draw_string(f, Vector2(caixa.position.x + 4, caixa.position.y + 11), tecla, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color("efe6cf"))
	if rotulo != "" and _vazia():
		var lw := f.get_string_size(rotulo, HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x
		draw_string(f, Vector2(size.x * 0.5 - lw * 0.5, size.y * 0.5 + 4), rotulo, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(1, 1, 1, 0.35))


func _vazia() -> bool:
	return item_id == "" and magia.is_empty() and not desenho.is_valid()
