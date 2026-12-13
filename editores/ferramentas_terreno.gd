class_name FerramentasTerreno
extends Node
## Pincéis a mais do editor de mundo (PLANO_100, parte 16):
## - Carimbo: uma forma pronta (morro, cratera, platô, duna, vale) ou o que
##   foi copiado, de uma vez, no tamanho, altura e giro escolhidos.
## - Máscara (vale para todos os pincéis): só no plano, só no declive, só
##   acima/abaixo de uma altura ou só dentro da seleção.
## - Simetria (vale para todos os pincéis): espelho lado a lado, frente e
##   trás, quatro lados ou giro em 4, em volta de um centro.
## - Selecionar área (arraste): copiar (relevo e pintura), colar com um
##   clique, girar 90° o que foi copiado e regenerar só a seleção (volta ao
##   chão do gerador). Tudo desfaz com Ctrl+Z.

const FERRAMENTAS := ["carimbo", "selecao"]
const NOMES := {"carimbo": "Carimbo", "selecao": "Selecionar área"}
const CARIMBOS := [["morro", "Morro"], ["cratera", "Cratera"], ["plato", "Platô"], ["duna", "Duna"], ["vale", "Vale"], ["copiado", "O que foi copiado"]]
const MASCARAS := [["", "Sem máscara"], ["plano", "Só no plano"], ["declive", "Só no declive"], ["acima", "Só acima da altura"],
	["abaixo", "Só abaixo da altura"], ["selecao", "Só dentro da seleção"]]
const SIMETRIAS := [["", "Sem simetria"], ["x", "Espelho lado a lado"], ["z", "Espelho frente e trás"], ["xz", "Quatro lados"], ["giro4", "Giro em 4"]]

var ed: EditorMundo
var carimbo := "morro"
var tamanho := 20.0
var altura := 8.0
var giro := 0.0
var mascara := ""
var mascara_h := 10.0
var simetria := ""
var centro_sim := Vector2.INF
var selecao := Rect2()
var copia := {}
var _sel_ini := Vector3.INF
var _vis: MeshInstance3D


func ativa(f: String) -> bool:
	return f in FERRAMENTAS


# ---------------------------------------------------------------- formas

## Altura (0 a 1, ou negativa) do carimbo no ponto (u, v) de -1 a 1.
static func forma(tipo: String, u: float, v: float) -> float:
	var r := sqrt(u * u + v * v)
	match tipo:
		"morro":
			return pow(maxf(0.0, 1.0 - r * r), 2.0)
		"cratera":
			var fundo := -0.7 * maxf(0.0, 1.0 - pow(r / 0.62, 2.0))
			var borda := 0.4 * exp(-pow((r - 0.78) / 0.14, 2.0))
			return (fundo + borda) * (1.0 - smoothstep(0.92, 1.0, r))
		"plato":
			return 1.0 - smoothstep(0.62, 1.0, r)
		"duna":
			var perfil := smoothstep(-1.0, 0.35, u) if u < 0.35 else 1.0 - smoothstep(0.35, 0.62, u)
			return perfil * (1.0 - smoothstep(0.5, 1.0, absf(v)))
		"vale":
			return -(1.0 - smoothstep(0.0, 1.0, absf(u))) * (1.0 - smoothstep(0.7, 1.0, absf(v)))
	return 0.0


static func _somar_h(d: DadosTerreno, vx: int, vz: int, dh: float, registro: Dictionary) -> void:
	if absf(dh) < 0.0001:
		return
	if not registro.has("h"):
		registro["h"] = {}
	d.somar_altura(vx, vz, dh)
	var k := Vector2i(vx, vz)
	registro["h"][k] = float(registro["h"].get(k, 0.0)) + dh


static func _somar_p(d: DadosTerreno, vx: int, vz: int, ch: int, v: float, registro: Dictionary) -> void:
	if absf(v) < 0.01:
		return
	if not registro.has("p"):
		registro["p"] = {}
	d.somar_pintura(vx, vz, ch, v)
	var k := Vector3i(vx, vz, ch)
	registro["p"][k] = float(registro["p"].get(k, 0.0)) + v


## Carimba uma forma em volta de `centro` (raio = metade do tamanho).
static func carimbar(d: DadosTerreno, tipo: String, centro: Vector3, raio: float, alt: float, giro_graus: float, registro: Dictionary, protegido := Callable()) -> Array:
	var mex := {}
	var rot := Vector2.from_angle(-deg_to_rad(giro_graus))
	for vz in range(int(floor(centro.z - raio)), int(ceil(centro.z + raio)) + 1):
		for vx in range(int(floor(centro.x - raio)), int(ceil(centro.x + raio)) + 1):
			if not d.dentro(vx, vz) or (protegido.is_valid() and protegido.call(vx, vz)):
				continue
			var rel := Vector2(vx - centro.x, vz - centro.z) / raio
			var loc := Vector2(rel.x * rot.x - rel.y * rot.y, rel.x * rot.y + rel.y * rot.x)
			if loc.length() > 1.0 and tipo != "duna" and tipo != "vale":
				continue
			if absf(loc.x) > 1.0 or absf(loc.y) > 1.0:
				continue
			var f := forma(tipo, loc.x, loc.y)
			if f == 0.0:
				continue
			_somar_h(d, vx, vz, f * alt, registro)
			mex[d.pedaco_de(vx, vz)] = true
	return mex.keys()


# ---------------------------------------------------------------- seleção

static func copiar(d: DadosTerreno, r: Rect2) -> Dictionary:
	var x0 := int(floor(r.position.x))
	var z0 := int(floor(r.position.y))
	var w := int(ceil(r.size.x)) + 1
	var h := int(ceil(r.size.y)) + 1
	var base := _media_borda(d, x0, z0, w, h)
	var alt := PackedFloat32Array()
	var pint := PackedFloat32Array()
	alt.resize(w * h)
	pint.resize(w * h * 8)
	for j in h:
		for i in w:
			var vx := x0 + i
			var vz := z0 + j
			var hv := d.altura_vertice(vx, vz)
			alt[j * w + i] = hv - base
			var p := d.pintura_vertice(vx, vz, hv, d.inclinacao(vx, vz))
			for ch in 8:
				pint[(j * w + i) * 8 + ch] = p[ch]
	return {"w": w, "h": h, "alt": alt, "pint": pint}


## Altura média da borda de uma área (a referência do relevo copiado: o que
## sobe acima do chão em volta continua subindo onde for colado).
static func _media_borda(d: DadosTerreno, x0: int, z0: int, w: int, h: int) -> float:
	var soma := 0.0
	var n := 0
	for i in w:
		for j: int in [0, h - 1]:
			soma += d.altura_vertice(x0 + i, z0 + j)
			n += 1
	for j2 in range(1, h - 1):
		for i2: int in [0, w - 1]:
			soma += d.altura_vertice(x0 + i2, z0 + j2)
			n += 1
	return soma / maxf(1.0, n)


## Gira 90° o que foi copiado.
static func girar(c: Dictionary) -> Dictionary:
	var w: int = c["w"]
	var h: int = c["h"]
	var alt: PackedFloat32Array = c["alt"]
	var pint: PackedFloat32Array = c["pint"]
	var a2 := PackedFloat32Array()
	var p2 := PackedFloat32Array()
	a2.resize(w * h)
	p2.resize(w * h * 8)
	# (i, j) -> (h - 1 - j, i); a largura nova é h
	for j in h:
		for i in w:
			var ni := h - 1 - j
			var nj := i
			a2[nj * h + ni] = alt[j * w + i]
			for ch in 8:
				p2[(nj * h + ni) * 8 + ch] = pint[(j * w + i) * 8 + ch]
	return {"w": h, "h": w, "alt": a2, "pint": p2}


## Cola com o meio em `centro` (o relevo fica igual ao copiado, a partir da
## altura do chão ali; a borda de 3 m se mistura com o chão em volta).
static func colar(d: DadosTerreno, c: Dictionary, centro: Vector3, registro: Dictionary, protegido := Callable()) -> Array:
	var w: int = c["w"]
	var h: int = c["h"]
	var alt: PackedFloat32Array = c["alt"]
	var pint: PackedFloat32Array = c["pint"]
	var x0 := int(roundf(centro.x)) - w / 2
	var z0 := int(roundf(centro.z)) - h / 2
	var base := _media_borda(d, x0, z0, w, h)
	var mex := {}
	for j in h:
		for i in w:
			var vx := x0 + i
			var vz := z0 + j
			if not d.dentro(vx, vz) or (protegido.is_valid() and protegido.call(vx, vz)):
				continue
			var borda := minf(minf(i, w - 1 - i), minf(j, h - 1 - j))
			var mistura := clampf(borda / 3.0, 0.0, 1.0)
			var atual := d.altura_vertice(vx, vz)
			_somar_h(d, vx, vz, (base + alt[j * w + i] - atual) * mistura, registro)
			var pa := d.pintura_vertice(vx, vz, atual, 0.0)
			for ch in 8:
				_somar_p(d, vx, vz, ch, (pint[(j * w + i) * 8 + ch] - pa[ch]) * mistura, registro)
			mex[d.pedaco_de(vx, vz)] = true
	return mex.keys()


## Volta a área ao chão do gerador: tira as edições de altura e a pintura.
static func regenerar(d: DadosTerreno, r: Rect2, registro: Dictionary, protegido := Callable()) -> Array:
	var mex := {}
	for vz in range(int(floor(r.position.y)), int(ceil(r.end.y)) + 1):
		for vx in range(int(floor(r.position.x)), int(ceil(r.end.x)) + 1):
			if not d.dentro(vx, vz) or (protegido.is_valid() and protegido.call(vx, vz)):
				continue
			_somar_h(d, vx, vz, d.altura_base(vx, vz) - d.altura_vertice(vx, vz), registro)
			var g := d.pintura_guardada(vx, vz)
			for ch in 8:
				_somar_p(d, vx, vz, ch, -g[ch], registro)
			mex[d.pedaco_de(vx, vz)] = true
	return mex.keys()


# ---------------------------------------------------------------- máscara e simetria

## Junta a proteção do editor (regiões intocáveis) com a máscara escolhida.
func protecao(base: Callable) -> Callable:
	var d := ed.mundo.dados
	var m := mascara
	var hm := mascara_h + d.nivel_mar
	var sel := selecao
	return func(vx: int, vz: int) -> bool:
		if base.is_valid() and base.call(vx, vz):
			return true
		match m:
			"plano": return d.inclinacao(vx, vz) > 0.18
			"declive": return d.inclinacao(vx, vz) <= 0.18
			"acima": return d.altura_vertice(vx, vz) < hm
			"abaixo": return d.altura_vertice(vx, vz) > hm
			"selecao": return not sel.has_point(Vector2(vx, vz))
		return false


## Os pontos onde o pincel age (o da mira e os espelhados).
func pontos(mira: Vector3) -> Array:
	var r: Array = [mira]
	if simetria == "" or mira == Vector3.INF:
		return r
	var c := centro_sim
	if c == Vector2.INF:
		c = Vector2(ed.mundo.dados.tamanho, ed.mundo.dados.tamanho) * 0.5
	var rel := Vector2(mira.x - c.x, mira.z - c.y)
	var outros: Array = []
	match simetria:
		"x": outros = [Vector2(-rel.x, rel.y)]
		"z": outros = [Vector2(rel.x, -rel.y)]
		"xz": outros = [Vector2(-rel.x, rel.y), Vector2(rel.x, -rel.y), -rel]
		"giro4": outros = [rel.rotated(PI * 0.5), rel.rotated(PI), rel.rotated(PI * 1.5)]
	for o: Vector2 in outros:
		var q := c + o
		r.append(Vector3(q.x, ed.mundo.altura(q.x, q.y), q.y))
	return r


# ---------------------------------------------------------------- editor

func props_extra(caixa: VBoxContainer) -> void:
	_rotulo(caixa, "Máscara")
	_escolha(caixa, MASCARAS, mascara, func(v: String) -> void:
		mascara = v
		ed._montar_props())
	if mascara in ["acima", "abaixo"]:
		ed._num("Altura da máscara (m acima do mar)", mascara_h, -50, 400, 0.5, func(v: float) -> void: mascara_h = v)
	_rotulo(caixa, "Simetria")
	_escolha(caixa, SIMETRIAS, simetria, func(v: String) -> void:
		simetria = v
		ed._montar_props())
	if simetria != "":
		var b := Button.new()
		b.text = "Centro da simetria no meio da tela"
		b.pressed.connect(func() -> void:
			var pv := (ed.cam.get_parent() as Node3D).global_position
			centro_sim = Vector2(pv.x, pv.z)
			ed._status.text = "Centro da simetria em %.0f, %.0f." % [centro_sim.x, centro_sim.y])
		caixa.add_child(b)


func props(f: String, caixa: VBoxContainer) -> void:
	match f:
		"carimbo":
			_rotulo(caixa, "Forma")
			_escolha(caixa, CARIMBOS, carimbo, func(v: String) -> void:
				carimbo = v
				ed._montar_props())
			if carimbo != "copiado":
				ed._num("Tamanho (m)", tamanho, 4, 400, 1, func(v: float) -> void: tamanho = v)
				ed._num("Altura (m; negativo afunda)", altura, -80, 120, 0.5, func(v: float) -> void: altura = v)
			ed._num("Giro (graus)", giro, 0, 359, 5, func(v: float) -> void: giro = v)
			props_extra(caixa)
			ed._dica("Clique para carimbar. R gira 15°. Para carimbar o que copiou, selecione uma área, copie e escolha \"O que foi copiado\".")
		"selecao":
			var info := Label.new()
			info.text = "Seleção: %.0f × %.0f m" % [selecao.size.x, selecao.size.y] if selecao.has_area() else "Nada selecionado"
			caixa.add_child(info)
			for a: Array in [["Copiar (relevo e pintura)", _copiar], ["Girar 90° o que foi copiado", _girar],
					["Regenerar só a seleção", _regenerar], ["Tirar a seleção", _limpar]]:
				var b := Button.new()
				b.text = a[0]
				b.pressed.connect(a[1])
				b.disabled = (a[0] != "Girar 90° o que foi copiado" and not selecao.has_area()) or (a[0] == "Girar 90° o que foi copiado" and copia.is_empty())
				caixa.add_child(b)
			var colar := CheckBox.new()
			colar.text = "Colar com um clique" + (" (%d × %d m)" % [int(copia["w"]) - 1, int(copia["h"]) - 1] if not copia.is_empty() else "")
			colar.disabled = copia.is_empty()
			colar.button_pressed = _colando
			colar.toggled.connect(func(v: bool) -> void: _colando = v)
			caixa.add_child(colar)
			ed._dica("Arraste no mundo para marcar a área. Copiar guarda o relevo e a pintura; com \"Colar com um clique\" ligado, clique onde vai o meio. Regenerar volta a área ao chão do gerador (tira o que foi esculpido e pintado ali).")


var _colando := false


func clique(mira: Vector3) -> void:
	if mira == Vector3.INF:
		return
	var d := ed.mundo.dados
	match ed.ferramenta:
		"carimbo":
			var reg := {}
			var cs: Array = []
			for p: Vector3 in pontos(mira):
				if carimbo == "copiado":
					if copia.is_empty():
						ed._status.text = "Nada copiado ainda: selecione uma área e copie."
						return
					cs.append_array(colar(d, girar_graus(copia, giro), p, reg, protecao(ed._protegido)))
				else:
					cs.append_array(carimbar(d, carimbo, p, tamanho * 0.5, altura, giro, reg, protecao(ed._protegido)))
			_feito("Carimbo", reg, cs)
		"selecao":
			if _colando and not copia.is_empty():
				var reg2 := {}
				_feito("Colar", reg2, colar(d, copia, mira, reg2, ed._protegido))
				return
			_sel_ini = mira


## O copiado girado em passos de 90° (o giro do carimbo).
static func girar_graus(c: Dictionary, graus: float) -> Dictionary:
	var r := c
	for k in int(roundf(fposmod(graus, 360.0) / 90.0)) % 4:
		r = girar(r)
	return r


func atualizar(mira: Vector3) -> void:
	if ed.ferramenta == "selecao" and _sel_ini != Vector3.INF and mira != Vector3.INF and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		selecao = Rect2(Vector2(_sel_ini.x, _sel_ini.z), Vector2.ZERO).expand(Vector2(mira.x, mira.z))
		_desenhar()


func soltar(mira: Vector3) -> void:
	if ed.ferramenta == "selecao" and _sel_ini != Vector3.INF:
		if mira != Vector3.INF:
			selecao = Rect2(Vector2(_sel_ini.x, _sel_ini.z), Vector2.ZERO).expand(Vector2(mira.x, mira.z))
		_sel_ini = Vector3.INF
		_desenhar()
		ed._montar_props()


func girar_tecla(graus: float) -> void:
	giro = fposmod(giro + graus, 360.0)
	ed._status.text = "Giro do carimbo: %.0f°" % giro


func _copiar() -> void:
	copia = copiar(ed.mundo.dados, selecao)
	ed._status.text = "Copiado: %.0f × %.0f m." % [selecao.size.x, selecao.size.y]
	ed._montar_props()


func _girar() -> void:
	copia = girar(copia)
	ed._status.text = "O que foi copiado girou 90°."
	ed._montar_props()


func _regenerar() -> void:
	var reg := {}
	_feito("Regenerar seleção", reg, regenerar(ed.mundo.dados, selecao, reg, ed._protegido))


func _limpar() -> void:
	selecao = Rect2()
	_desenhar()
	ed._montar_props()


func _feito(desc: String, reg: Dictionary, cs: Array) -> void:
	var m := ed.mundo
	var unicos := {}
	for c: Vector2i in cs:
		unicos[c] = true
	var lista := unicos.keys()
	m.terreno.refazer(lista)
	m.natureza.refazer(lista)
	m.capim.refazer()
	Comandos.registrar(desc,
		func() -> void:
			m.terreno.refazer(PincelTerreno.reverter(m.dados, reg, 1.0))
			m.natureza.refazer(lista),
		func() -> void:
			m.terreno.refazer(PincelTerreno.reverter(m.dados, reg, -1.0))
			m.natureza.refazer(lista))
	ed._sujo = true


func _desenhar() -> void:
	if _vis == null:
		_vis = MeshInstance3D.new()
		var mt := StandardMaterial3D.new()
		mt.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mt.albedo_color = Color("ffd75a")
		mt.no_depth_test = true
		_vis.material_override = mt
		ed.mundo.add_child(_vis)
	if not selecao.has_area():
		_vis.mesh = null
		return
	var im := ImmediateMesh.new()
	im.surface_begin(Mesh.PRIMITIVE_LINE_STRIP)
	var cantos := [selecao.position, Vector2(selecao.end.x, selecao.position.y), selecao.end, Vector2(selecao.position.x, selecao.end.y), selecao.position]
	for k in 4:
		var a: Vector2 = cantos[k]
		var b: Vector2 = cantos[k + 1]
		var n := maxi(1, int(a.distance_to(b) / 2.0))
		for s in n + 1:
			var q := a.lerp(b, float(s) / n)
			im.surface_add_vertex(Vector3(q.x, ed.mundo.altura(q.x, q.y) + 0.3, q.y))
	im.surface_end()
	_vis.mesh = im


func sair() -> void:
	_sel_ini = Vector3.INF


func _rotulo(caixa: VBoxContainer, t: String) -> void:
	var l := Label.new()
	l.text = t
	l.add_theme_color_override("font_color", Config.DOURADO)
	caixa.add_child(l)


func _escolha(caixa: VBoxContainer, ops: Array, atual: String, ao: Callable) -> void:
	var o := OptionButton.new()
	for i in ops.size():
		o.add_item(str(ops[i][1]))
		if ops[i][0] == atual:
			o.selected = i
	o.item_selected.connect(func(i: int) -> void: ao.call(str(ops[i][0])))
	caixa.add_child(o)
