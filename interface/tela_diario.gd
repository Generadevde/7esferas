class_name TelaDiario
extends TelaJogo
## Diário (tecla J): missões (ativas e terminadas, qual seguir no HUD), a
## crônica do mundo e as vidas passadas do jogador.

var jogador: Pessoa
var _lista: ItemList
var _detalhe: RichTextLabel
var _seguir: Button
var _ids: Array = []


func _init() -> void:
	super()
	titulo = "Diário"
	acao_fechar = "diario"


func montar() -> void:
	var abas := TabContainer.new()
	abas.set_anchors_preset(Control.PRESET_FULL_RECT)
	conteudo.add_child(abas)
	abas.add_child(_aba_missoes())
	abas.add_child(_aba_objetivos())
	abas.add_child(_aba_cronica())
	abas.add_child(_aba_vidas())


func _aba_missoes() -> Control:
	var h := HSplitContainer.new()
	h.name = "Missões"
	h.split_offset = 340
	var esq := VBoxContainer.new()
	esq.custom_minimum_size = Vector2(300, 0)
	h.add_child(esq)
	if jogador and str(jogador.ficha.get("ambicao", "")) != "":
		var amb := Label.new()
		amb.text = "Ambição: " + str(jogador.ficha["ambicao"])
		amb.add_theme_color_override("font_color", Config.DOURADO)
		amb.autowrap_mode = TextServer.AUTOWRAP_WORD
		esq.add_child(amb)
	_lista = ItemList.new()
	_lista.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_lista.item_selected.connect(_mostrar)
	esq.add_child(_lista)
	var dir := VBoxContainer.new()
	dir.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(dir)
	_detalhe = RichTextLabel.new()
	_detalhe.bbcode_enabled = true
	_detalhe.size_flags_vertical = Control.SIZE_EXPAND_FILL
	dir.add_child(_detalhe)
	_seguir = Button.new()
	_seguir.text = "Seguir esta missão"
	_seguir.disabled = true
	_seguir.pressed.connect(_ao_seguir)
	dir.add_child(_seguir)
	_preencher()
	return h


func _preencher() -> void:
	_lista.clear()
	_ids.clear()
	var ordem := Missoes.lista.duplicate()
	ordem.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var aa := 0 if a.get("estado") == "ativa" else 1
		var bb := 0 if b.get("estado") == "ativa" else 1
		return aa < bb if aa != bb else int(a.get("dia", 0)) > int(b.get("dia", 0)))
	for m: Dictionary in ordem:
		var marca := "◆ " if m.get("id") == Missoes.rastreada_id else ""
		var fim := "" if m.get("estado") == "ativa" else ("  (feita)" if m.get("estado") == "feita" else "  (falhou)")
		var i := _lista.add_item(marca + str(m.get("titulo", "")) + fim)
		if m.get("estado") != "ativa":
			_lista.set_item_custom_fg_color(i, Color(0.6, 0.6, 0.58))
		_ids.append(m.get("id"))
	if _ids.is_empty():
		_detalhe.text = "[color=#b8b0a0]Nenhuma missão por enquanto.[/color]"
	else:
		_lista.select(0)
		_mostrar(0)


func _mostrar(i: int) -> void:
	var m := Missoes.achar(str(_ids[i]))
	var t := "[font_size=22][color=#f0dca8]%s[/color][/font_size]\n" % m.get("titulo", "")
	t += "[color=#9a9282]Desde o dia %d[/color]\n\n" % int(m.get("dia", 1))
	if str(m.get("descricao", "")) != "":
		t += str(m["descricao"]) + "\n\n"
	for o: Dictionary in m.get("objetivos", []):
		var feito := bool(o.get("feito", false))
		var linha := str(o.get("texto", ""))
		if int(o.get("total", 0)) > 0:
			linha += " (%d/%d)" % [int(o.get("atual", 0)), int(o["total"])]
		t += ("[color=#9ee07a]☑[/color] [color=#9a9a90]%s[/color]\n" if feito else "☐ %s\n") % linha
	_detalhe.text = t
	_seguir.disabled = m.get("estado") != "ativa" or m.get("id") == Missoes.rastreada_id


func _ao_seguir() -> void:
	var sel := _lista.get_selected_items()
	if sel.is_empty():
		return
	Missoes.rastrear(str(_ids[sel[0]]))
	_preencher()


## Os objetivos grandes: ambição, campeões, reinos, ameaça e legado.
func _aba_objetivos() -> Control:
	var r := RichTextLabel.new()
	r.name = "Objetivos"
	r.bbcode_enabled = true
	var soc := Sociedade.atual
	if jogador == null or soc == null:
		r.text = "[color=#b8b0a0]Os objetivos aparecem quando o mundo está aberto.[/color]"
		return r
	var f: Dictionary = jogador.ficha
	var t := ""
	var ou := "[color=#c9a54a]"
	var amb := Objetivos.ambicao(f, soc, jogador.atributos.pontos_combate())
	t += "[font_size=20]%sAmbição[/color][/font_size]  %s\n" % [ou, amb.get("nome", "nenhuma")]
	for p: Dictionary in amb.get("passos", []):
		var marca := "[color=#8fd18f]✔[/color]" if bool(p.get("feito", false)) else "◻"
		var conta := (" (%d/%d)" % [int(p.get("atual", 0)), int(p["total"])]) if p.has("total") and int(p["total"]) > 0 else ""
		t += "   %s %s%s\n" % [marca, p["texto"], conta]
	t += "\n[font_size=20]%sOs mestres das esferas[/color][/font_size]\n" % ou
	var vencidos: Array = f.get("campeoes_vencidos", [])
	var camps := Objetivos.campeoes(soc)
	if camps.is_empty():
		t += "   [color=#b8b0a0]Nenhum reino tem campeão ainda (precisa de uma região do reino no mapa).[/color]\n"
	for c: Dictionary in camps:
		var r_id := str(c.get("campeao_de", ""))
		var cor := Config.cor_esfera(str(c.get("esfera", ""))).to_html(false)
		var st := "vencido" if vencidos.has(r_id) else ("morto" if str(c.get("estado", "")) == "morto" else "invicto")
		t += "   [color=#%s]◆[/color] %s — campeão de %s · Nv. %d · %s\n" % [cor, c.get("nome", ""), soc.reinos.get(r_id, {}).get("nome", r_id), int(c.get("nivel", 1)), st]
	var u := Objetivos.reinos(f, soc)
	t += "\n[font_size=20]%sUnir ou dominar os reinos[/color][/font_size]  %d de %d\n" % [ou, (u["unidos"] as Array).size() + (u["dominados"] as Array).size(), int(u["total"])]
	for rid: String in soc.reinos:
		t += "   %s: %s\n" % [soc.reinos[rid].get("nome", rid), (u["detalhe"] as Dictionary).get(rid, "")]
	var am := Objetivos.ameaca_texto()
	if not am.is_empty():
		t += "\n[font_size=20]%s%s[/color][/font_size]  capítulo %d de %d\n   %s\n" % [ou, am["nome"], int(am["capitulo"]), int(am["de"]), am["titulo"]]
		if str(am["texto"]) != "":
			t += "   [color=#d8d2c4]%s[/color]\n" % am["texto"]
	var leg := Objetivos.legado(f, soc)
	t += "\n[font_size=20]%sLegado[/color][/font_size]\n" % ou
	t += ("   " + "\n   ".join(leg) + "\n") if not leg.is_empty() else "   [color=#b8b0a0]Nada ainda: o que você construir, fundar ou conquistar fica depois que você morrer.[/color]\n"
	r.text = t
	return r


func _aba_cronica() -> Control:
	var r := RichTextLabel.new()
	r.name = "Crônica"
	r.bbcode_enabled = true
	var t := ""
	var lista := Cronica.entradas.duplicate()
	lista.reverse()
	for e: Dictionary in lista:
		t += "[color=#c9a54a]Dia %d · %s[/color]  %s" % [int(e.get("dia", 1)), e.get("hora", ""), e.get("texto", "")]
		if str(e.get("local", "")) != "":
			t += "  [color=#8a8578](%s)[/color]" % e["local"]
		t += "\n"
	r.text = t if t != "" else "[color=#b8b0a0]Nada aconteceu ainda que mereça ficar na história.[/color]"
	return r


func _aba_vidas() -> Control:
	var r := RichTextLabel.new()
	r.name = "Vidas passadas"
	r.bbcode_enabled = true
	var t := ""
	var lista := Cronica.vidas.duplicate()
	lista.reverse()
	for v: Dictionary in lista:
		var cor := Config.cor_esfera(str(v.get("esfera", ""))).to_html(false)
		t += "[font_size=20][color=#%s]◆[/color] [color=#f0dca8]%s[/color][/font_size]  Nv. %d · morreu no dia %d\n" % [cor, v.get("nome", ""), int(v.get("nivel", 1)), int(v.get("morte_dia", 1))]
		for f: String in v.get("feitos", []):
			t += "    · %s\n" % f
		if not (v.get("legado", []) as Array).is_empty():
			t += "    [color=#c9a54a]Ficou:[/color] %s\n" % ", ".join(v["legado"])
		t += "\n"
	r.text = t if t != "" else "[color=#b8b0a0]Esta é a primeira vida.[/color]"
	return r
