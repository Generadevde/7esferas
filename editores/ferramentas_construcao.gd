class_name FerramentasConstrucao
extends Node
## Ferramentas "Construir" do editor de mundo: pôr peça (com prévia que fica
## verde quando encaixa e vermelha quando bate), pôr prefab (com paleta),
## muro/cerca por linha (com torres e portão), apagar peça, ligar alavanca a
## portão, testar destruição (sem gravar) e salvar uma construção como prefab.

const FERRAMENTAS := ["peca", "prefab", "muralha", "apagar_peca", "conectar", "destruir"]
const NOMES := {"peca": "Peça", "prefab": "Prefab (casa, torre…)", "muralha": "Muro e cerca (linha)", "apagar_peca": "Apagar peça",
	"conectar": "Ligar mecanismo", "destruir": "Testar destruição"}
const LINHAS := ["cerca", "cerca_estacas", "muro", "muro_ameia", "barricada", "ponte"]

var ed: EditorMundo
var modulo := "parede"
var material := ""
var giro := 0.0
var grade := 1.0
var prefab := "casa"
var paleta := ""
var linha_mod := "muro"
var torre_cada := 0.0
var portao := true
var dano := 300.0
var raio_dano := 3.0
var tipo_dano := "impacto"
var _fantasma: Node3D
var _mat_ok: ShaderMaterial
var _mat_ruim: ShaderMaterial
var _ok := true
var _ponto := Vector3.INF
var _ligar_de := {}


func _ready() -> void:
	_mat_ok = ShaderMaterial.new()
	_mat_ok.shader = load("res://construcoes/fantasma.gdshader")
	_mat_ruim = ShaderMaterial.new()
	_mat_ruim.shader = _mat_ok.shader
	_mat_ruim.set_shader_parameter("cor", Color(1.0, 0.3, 0.25))


func ativa(f: String) -> bool:
	return f in FERRAMENTAS


# ---------------------------------------------------------------- propriedades

func props(f: String, caixa: VBoxContainer) -> void:
	_ligar_de = {}
	match f:
		"peca":
			_escolha(caixa, "Peça", _lista_modulos(), modulo, func(v: String) -> void:
				modulo = v
				material = ""
				_refazer_fantasma()
				ed._montar_props())
			_escolha(caixa, "Material", _lista_materiais(true), material, func(v: String) -> void:
				material = v
				_refazer_fantasma())
			_giro_e_grade(caixa)
			ed._dica("Clique para pôr. A peça encaixa em cima de outra peça e na grade; R gira 90° (Shift+R gira 15°). Vermelho = bate em algo.")
			_lista_construcoes(caixa)
		"prefab":
			_escolha(caixa, "Prefab", _lista_prefabs(), prefab, func(v: String) -> void:
				prefab = v
				paleta = ""
				_refazer_fantasma()
				ed._montar_props())
			var pals: Array = [["", "Do jeito que foi feito"]]
			for k: String in (Registro.obter("prefabs", prefab).get("paletas", {}) as Dictionary):
				pals.append([k, k])
			_escolha(caixa, "Paleta (troca os materiais)", pals, paleta, func(v: String) -> void:
				paleta = v
				_refazer_fantasma())
			_giro_e_grade(caixa)
			ed._dica("Clique para pôr. R gira 90°.")
		"muralha":
			var ls: Array = []
			for id: String in LINHAS:
				ls.append([id, str(Registro.obter("modulos", id).get("nome", id))])
			_escolha(caixa, "Do que é feita", ls, linha_mod, func(v: String) -> void: linha_mod = v)
			_escolha(caixa, "Material", _lista_materiais(true), material, func(v: String) -> void: material = v)
			ed._num("Torre a cada (m; 0 = sem)", torre_cada, 0, 200, 2, func(v: float) -> void: torre_cada = v)
			var cb := CheckBox.new()
			cb.text = "Portão no meio do primeiro trecho"
			cb.button_pressed = portao
			cb.toggled.connect(func(v: bool) -> void: portao = v)
			caixa.add_child(cb)
			ed._dica("Clique os pontos. Botão direito ou Enter termina. Os trechos acompanham o chão. Ponte: clique as duas pontas (ela passa por cima da água e ganha pilares onde fica alta).")
		"apagar_peca":
			ed._dica("Clique numa peça para tirar. Desfazer (Ctrl+Z) volta.")
			_lista_construcoes(caixa)
		"conectar":
			ed._dica("Clique na alavanca, placa ou sino; depois no que ela faz funcionar (portão, porta, armadilha, luz).")
		"destruir":
			ed._num("Dano", dano, 1, 20000, 10, func(v: float) -> void: dano = v)
			ed._num("Raio (m)", raio_dano, 0.5, 40, 0.5, func(v: float) -> void: raio_dano = v)
			_escolha(caixa, "Tipo", [["impacto", "Impacto"], ["corte", "Corte"], ["fogo", "Fogo"], ["magia", "Magia"]], tipo_dano, func(v: String) -> void: tipo_dano = v)
			var b := Button.new()
			b.text = "Restaurar tudo"
			b.pressed.connect(restaurar_tudo)
			caixa.add_child(b)
			ed._dica("Testa sem gravar: o que quebrar aqui volta com \"Restaurar tudo\" e não vai para o jogo.")
	_refazer_fantasma()


func _escolha(caixa: VBoxContainer, titulo: String, itens: Array, atual: String, ao_mudar: Callable) -> OptionButton:
	var l := Label.new()
	l.text = titulo
	caixa.add_child(l)
	var op := OptionButton.new()
	var sel := 0
	for it: Array in itens:
		op.add_item(str(it[1]))
		op.set_item_metadata(op.item_count - 1, str(it[0]))
		if str(it[0]) == atual:
			sel = op.item_count - 1
	if op.item_count > 0:
		op.select(sel)
	op.item_selected.connect(func(i: int) -> void: ao_mudar.call(str(op.get_item_metadata(i))))
	caixa.add_child(op)
	return op


func _giro_e_grade(caixa: VBoxContainer) -> void:
	ed._num("Giro (graus)", giro, -360, 360, 15, func(v: float) -> void:
		giro = v
		_refazer_fantasma())
	_escolha(caixa, "Grade", [["0.5", "0,5 m"], ["1", "1 m"], ["2", "2 m"]], str(grade).trim_suffix(".0"), func(v: String) -> void: grade = float(v))


func _lista_modulos() -> Array:
	var r: Array = []
	var cats := {"estrutura": "Estrutura", "porta": "Portas", "defesa": "Defesa", "movel": "Móveis", "trabalho": "Trabalho",
		"decoracao": "Decoração", "obstaculo": "Obstáculo", "armadilha": "Armadilha", "mecanismo": "Mecanismo", "caverna": "Caverna"}
	var ms := Registro.todos("modulos")
	ms.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return str(a.get("categoria", "")) < str(b.get("categoria", "")))
	for m: Dictionary in ms:
		r.append([str(m["id"]), "%s — %s" % [cats.get(str(m.get("categoria", "")), str(m.get("categoria", ""))), str(m.get("nome", m["id"]))]])
	return r


func _lista_materiais(com_padrao: bool) -> Array:
	var r: Array = []
	if com_padrao:
		r.append(["", "O da peça"])
	for m: Dictionary in Registro.todos("materiais_construcao"):
		if bool(m.get("interno", false)):
			continue
		r.append([str(m["id"]), str(m.get("nome", m["id"]))])
	return r


func _lista_prefabs() -> Array:
	var r: Array = []
	for m: Dictionary in Registro.todos("prefabs"):
		r.append([str(m["id"]), str(m.get("nome", m["id"]))])
	return r


func _lista_construcoes(caixa: VBoxContainer) -> void:
	caixa.add_child(HSeparator.new())
	var l := Label.new()
	l.text = "Construções"
	l.add_theme_color_override("font_color", Config.DOURADO)
	caixa.add_child(l)
	for d: Dictionary in Registro.todos("construcoes"):
		var h := HBoxContainer.new()
		var nome := LineEdit.new()
		nome.text = str(d.get("nome", d["id"]))
		nome.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var def := d
		nome.text_submitted.connect(func(t: String) -> void:
			var d2 := def.duplicate(true)
			d2["nome"] = t
			Registro.registrar("construcoes", d2, true))
		h.add_child(nome)
		var ir := Button.new()
		ir.text = "Ver"
		ir.pressed.connect(func() -> void:
			var pos: Array = def.get("pos", [0, 0, 0])
			var pivo := ed.cam.get_parent() as Node3D
			pivo.global_position = Vector3(float(pos[0]) - 14, float(pos[1]) + 12, float(pos[2]) + 14)
			ed._guinada = -0.78
			ed._arfagem = -0.5)
		h.add_child(ir)
		var pf := Button.new()
		pf.text = "Virar prefab"
		pf.pressed.connect(func() -> void: salvar_como_prefab(str(def["id"])))
		h.add_child(pf)
		var x := Button.new()
		x.text = "✕"
		x.pressed.connect(func() -> void:
			Comandos.executar("Apagar construção", func() -> void: Registro.remover("construcoes", str(def["id"])), func() -> void: Registro.registrar("construcoes", def, true))
			ed._montar_props())
		h.add_child(x)
		caixa.add_child(h)


# ---------------------------------------------------------------- prévia

func _refazer_fantasma() -> void:
	if _fantasma:
		_fantasma.queue_free()
		_fantasma = null
	if not ed.ferramenta in ["peca", "prefab"]:
		return
	_fantasma = Node3D.new()
	ed.vp.add_child(_fantasma)
	var lista: Array = []
	if ed.ferramenta == "peca":
		lista = [{"m": modulo, "p": [0, 0, 0], "r": 0, "mat": material}]
	else:
		lista = Registro.obter("prefabs", prefab).get("pecas", [])
	for pd: Dictionary in lista:
		if not Registro.existe("modulos", str(pd.get("m", ""))):
			continue
		var mod := Registro.obter("modulos", str(pd["m"]))
		var mi := MeshInstance3D.new()
		mi.mesh = FormaPeca.malha(mod, str(pd.get("mat", "")) if str(pd.get("mat", "")) != "" else str(mod.get("material", "madeira")))
		mi.material_override = _mat_ok
		mi.transform = Construcao.transform_peca(pd)
		_fantasma.add_child(mi)
	_fantasma.visible = false


func atualizar(mira: Vector3) -> void:
	if _fantasma == null:
		return
	_ponto = _encaixe(mira)
	_fantasma.visible = _ponto != Vector3.INF
	if _ponto == Vector3.INF:
		return
	_fantasma.global_transform = Transform3D(Basis(Vector3.UP, deg_to_rad(giro)), _ponto)
	_ok = ed.ferramenta == "prefab" or not _bate()
	for mi: Node in _fantasma.get_children():
		(mi as MeshInstance3D).material_override = _mat_ok if _ok else _mat_ruim


## Onde a peça fica: na grade; em cima da peça que o mouse aponta, se tiver uma.
func _encaixe(mira: Vector3) -> Vector3:
	if mira == Vector3.INF:
		return mira
	var p := Vector3(snappedf(mira.x, grade), mira.y, snappedf(mira.z, grade))
	var sob := _peca_no_mouse()
	if sob and ed.ferramenta == "peca":
		var cx := sob.caixa_mundo()
		var topo := cx.end.y
		if mira.y > cx.position.y - 0.2:
			p.y = topo
			# alinha com a peça de baixo (mesmo giro, mesma linha)
			var bx := sob.global_transform
			var local := bx.affine_inverse() * p
			local.x = snappedf(local.x, grade)
			local.z = snappedf(local.z, 0.1)
			p = bx * Vector3(local.x, 0, local.z)
			p.y = topo
			return p
	p.y = ed.mundo.altura(p.x, p.z)
	return p


func _peca_no_mouse() -> PecaConstrucao:
	var m := ed.vista.get_local_mouse_position()
	var escala := Vector2(ed.vp.size) / ed.vista.size
	var o := ed.cam.project_ray_origin(m * escala)
	var d := ed.cam.project_ray_normal(m * escala)
	var r := Destruicao.peca_no_caminho(ed.vp.world_3d, o, o + d * 600.0)
	return r.get("peca") as PecaConstrucao if not r.is_empty() else null


func _bate() -> bool:
	if _fantasma == null or _fantasma.get_child_count() == 0:
		return false
	var mi := _fantasma.get_child(0) as MeshInstance3D
	var cx := (mi.global_transform * mi.mesh.get_aabb()).grow(-0.12)
	for n: Node in get_tree().get_nodes_in_group("pecas_construcao"):
		var pc := n as PecaConstrucao
		if pc and pc.is_inside_tree() and pc.get_viewport() == ed.vp and pc.caixa_mundo().grow(-0.12).intersects(cx):
			return true
	return false


# ---------------------------------------------------------------- ações

func clique(mira: Vector3) -> void:
	match ed.ferramenta:
		"peca":
			if _ponto != Vector3.INF and _ok:
				por_peca(modulo, material, _ponto, giro)
		"prefab":
			if _ponto != Vector3.INF:
				por_prefab(prefab, paleta, _ponto, giro)
		"muralha":
			ed._pontos.append(mira)
			ed._marcar_ponto(mira)
		"apagar_peca":
			var pc := _peca_no_mouse()
			if pc:
				apagar_peca(pc)
		"conectar":
			var pc2 := _peca_no_mouse()
			if pc2 == null:
				return
			if _ligar_de.is_empty():
				if pc2.funcao() in ["alavanca", "placa", "sino"]:
					_ligar_de = {"c": str(pc2.construcao.def["id"]), "i": pc2.indice}
					ed._status.text = "Agora clique no que %s faz funcionar." % pc2.nome()
				else:
					ed._status.text = "Comece pela alavanca, placa ou sino."
			else:
				if str(pc2.construcao.def["id"]) != str(_ligar_de["c"]):
					ed._status.text = "Os dois precisam ser da mesma construção."
					_ligar_de = {}
					return
				ligar(str(_ligar_de["c"]), int(_ligar_de["i"]), pc2.indice)
				ed._status.text = "Ligado: %s → %s" % [pc2.construcao.peca(int(_ligar_de["i"])).nome(), pc2.nome()]
				_ligar_de = {}
		"destruir":
			if mira != Vector3.INF:
				for c: Node in get_tree().get_nodes_in_group("construcoes"):
					if (c as Construcao).get_viewport() == ed.vp:
						(c as Construcao).simulacao = true
				Destruicao.dano_area(ed.mundo, mira + Vector3(0, 1.0, 0), raio_dano, dano, tipo_dano)


func girar(passo: float) -> void:
	giro = fposmod(giro + passo, 360.0)
	if ed.ferramenta in ["peca", "prefab"]:
		ed._montar_props()


## Põe uma peça: na construção que estiver perto (até 14 m), ou numa nova.
func por_peca(mod_id: String, mat: String, p: Vector3, giro_graus: float) -> void:
	var alvo := ""
	var melhor := 14.0
	for c: Node in get_tree().get_nodes_in_group("construcoes"):
		var cons := c as Construcao
		if cons == null or cons.get_viewport() != ed.vp:
			continue
		for pc: Variant in cons.pecas:
			if pc != null and (pc as PecaConstrucao).caixa_mundo().get_center().distance_to(p) < melhor:
				melhor = (pc as PecaConstrucao).caixa_mundo().get_center().distance_to(p)
				alvo = str(cons.def["id"])
	var antes: Dictionary = Registro.obter("construcoes", alvo).duplicate(true) if alvo != "" else {}
	var depois: Dictionary
	if alvo == "":
		var n := Registro.todos("construcoes").size() + 1
		depois = {"id": Registro.novo_id("construcoes", "construcao %d" % n), "nome": "Construção %d" % n, "pos": [p.x, p.y, p.z], "r": 0.0, "pecas": [], "conexoes": []}
	else:
		depois = antes.duplicate(true)
	var cons_t := Construcao.transform_base_de(depois)
	var local := cons_t.affine_inverse() * p
	var pd := {"m": mod_id, "p": [snappedf(local.x, 0.01), snappedf(local.y, 0.01), snappedf(local.z, 0.01)], "r": fposmod(giro_graus - float(depois.get("r", 0.0)), 360.0)}
	if mat != "":
		pd["mat"] = mat
	(depois["pecas"] as Array).append(pd)
	_trocar(antes, depois, "Pôr peça")


func por_prefab(pid: String, pal: String, p: Vector3, giro_graus: float) -> Dictionary:
	var pref := Registro.obter("prefabs", pid)
	var d := Construcao.de_prefab(pref, Registro.novo_id("construcoes", str(pref.get("nome", pid))), p, giro_graus, pal)
	_trocar({}, d, "Pôr " + str(pref.get("nome", pid)))
	return d


func apagar_peca(pc: PecaConstrucao) -> void:
	var antes: Dictionary = pc.construcao.def.duplicate(true)
	var depois := antes.duplicate(true)
	(depois["pecas"] as Array)[pc.indice] = {"m": "", "p": [0, 0, 0], "r": 0}
	var vazio := true
	for pd: Dictionary in depois["pecas"]:
		if str(pd.get("m", "")) != "":
			vazio = false
	_trocar(antes, {} if vazio else depois, "Apagar peça")


func ligar(cid: String, de: int, para: int) -> void:
	var antes := Registro.obter("construcoes", cid).duplicate(true)
	var depois := antes.duplicate(true)
	if not depois.has("conexoes"):
		depois["conexoes"] = []
	(depois["conexoes"] as Array).append([de, para])
	_trocar(antes, depois, "Ligar mecanismo")


## Muro/cerca pelos pontos: peças de 2 m viradas para o trecho, na altura do chão.
func criar_linha(pts: Array) -> Dictionary:
	if pts.size() < 2:
		return {}
	if linha_mod == "ponte":
		var n0 := Registro.todos("construcoes").size() + 1
		var dp := def_ponte(ed.mundo, pts[0], pts[pts.size() - 1], material, Registro.novo_id("construcoes", "Ponte %d" % n0), "Ponte %d" % n0)
		_trocar({}, dp, "Ponte")
		return dp
	var p0: Vector3 = pts[0]
	var n := Registro.todos("construcoes").size() + 1
	var nome := str(Registro.obter("modulos", linha_mod).get("nome", "Muro"))
	var d := {"id": Registro.novo_id("construcoes", "%s %d" % [nome, n]), "nome": "%s %d" % [nome, n], "pos": [p0.x, p0.y, p0.z], "r": 0.0, "pecas": [], "conexoes": []}
	var pecas: Array = d["pecas"]
	var andou := 0.0
	var proxima_torre := torre_cada
	for k in pts.size() - 1:
		var a: Vector3 = pts[k]
		var b: Vector3 = pts[k + 1]
		var v := Vector2(b.x - a.x, b.z - a.z)
		var comp := v.length()
		if comp < 0.5:
			continue
		var qtd := maxi(1, int(ceil(comp / 2.0)))
		var ang := rad_to_deg(atan2(-v.y, v.x))
		for i in qtd:
			var t := (i + 0.5) / qtd
			var x := lerpf(a.x, b.x, t)
			var z := lerpf(a.z, b.z, t)
			# a base afunda até o ponto mais baixo do chão embaixo dela
			var dx := v.normalized() * 1.0
			var y := minf(ed.mundo.altura(x - dx.x, z - dx.y), ed.mundo.altura(x + dx.x, z + dx.y)) - 0.15
			var m := linha_mod
			if portao and k == 0 and i == qtd / 2 and qtd >= 3 and linha_mod in ["muro", "muro_ameia", "cerca_estacas"]:
				m = "portao"
			var pd := {"m": m, "p": [x - p0.x, y - p0.y, z - p0.z], "r": ang}
			if material != "" and m != "portao":
				pd["mat"] = material
			pecas.append(pd)
			andou += comp / qtd
			if torre_cada > 0.0 and andou >= proxima_torre:
				proxima_torre += torre_cada
				var tm := "torre" if linha_mod in ["muro", "muro_ameia"] else ("guarita" if linha_mod == "cerca_estacas" else "pilar")
				pecas.append({"m": tm, "p": [x - p0.x, ed.mundo.altura(x, z) - 0.2 - p0.y, z - p0.z], "r": ang})
	_trocar({}, d, "Muro")
	return d


## Ponte por linha (PLANO_100, parte 15): tabuleiro reto de uma ponta à
## outra (peças "ponte" de 4 m), que sobe em arco quando precisa passar acima
## da água, e pilares empilhados até o chão (ou o fundo do rio) a cada 8 m
## onde fica alta. As pontas ficam encostadas no chão (é o apoio delas).
static func def_ponte(m: Mundo, a: Vector3, b: Vector3, mat: String, id: String, nome: String) -> Dictionary:
	var v := Vector2(b.x - a.x, b.z - a.z)
	var comp := v.length()
	var qtd := maxi(2, int(ceil(comp / 4.0)))
	var ang := rad_to_deg(atan2(v.x, v.y))
	var ya := m.altura(a.x, a.z) - 0.25
	var yb := m.altura(b.x, b.z) - 0.25
	# arco: o quanto o meio sobe para ficar 0,7 m acima da água
	var arco := 0.0
	for k in range(1, 20):
		var t := k / 20.0
		var q := Vector2(a.x, a.z) + v * t
		var falta := m.nivel_agua(q.x, q.y) + 0.7 - lerpf(ya, yb, t)
		arco = maxf(arco, falta / maxf(sin(PI * t), 0.3))
	var p0 := Vector3(a.x, m.altura(a.x, a.z), a.z)
	var d := {"id": id, "nome": nome, "pos": [p0.x, p0.y, p0.z], "r": 0.0, "pecas": [], "conexoes": [], "tipo": "ponte",
		"linha": [[a.x, a.z], [b.x, b.z]]}
	var pecas: Array = d["pecas"]
	var lado := Vector2(v.y, -v.x).normalized()
	for i in qtd:
		var t := (i + 0.5) / qtd
		var q2 := Vector2(a.x, a.z) + v * t
		var y := lerpf(ya, yb, t) + arco * sin(PI * t)
		if i == 0:
			y = minf(y, m.altura(q2.x, q2.y) - 0.22)
		elif i == qtd - 1:
			y = minf(y, m.altura(q2.x, q2.y) - 0.22)
		var pd := {"m": "ponte", "p": [q2.x - p0.x, y - p0.y, q2.y - p0.z], "r": ang}
		if mat != "":
			pd["mat"] = mat
		pecas.append(pd)
		# pilares (dois, um de cada lado) a cada duas peças, onde está alta
		var chao := m.altura(q2.x, q2.y)
		if i % 2 == 1 and i < qtd - 1 and y - chao > 0.6:
			var n := int(ceil((y - (chao - 0.3)) / 3.0))
			for s in [-0.8, 0.8]:
				var pl := q2 + lado * float(s)
				for k2 in n:
					var py := y - 3.0 * (k2 + 1)
					var pp := {"m": "pilar", "p": [pl.x - p0.x, py - p0.y, pl.y - p0.z], "r": ang}
					if mat != "":
						pp["mat"] = mat
					pecas.append(pp)
	return d


func _trocar(antes: Dictionary, depois: Dictionary, desc: String) -> void:
	var fazer := func() -> void:
		if depois.is_empty():
			Registro.remover("construcoes", str(antes["id"]))
		else:
			Registro.registrar("construcoes", depois, true)
	var desfazer := func() -> void:
		if antes.is_empty():
			Registro.remover("construcoes", str(depois["id"]))
		else:
			Registro.registrar("construcoes", antes, true)
	Comandos.executar(desc, fazer, desfazer)
	ed._sujo = true


func salvar_como_prefab(cid: String) -> void:
	var d := Registro.obter("construcoes", cid)
	var pecas: Array = []
	for pd: Dictionary in d.get("pecas", []):
		if str(pd.get("m", "")) != "":
			pecas.append(pd.duplicate(true))
	var nome := str(d.get("nome", "Meu prefab"))
	var pref := {"id": Registro.novo_id("prefabs", nome), "nome": nome, "categoria": "meus", "pecas": pecas,
		"conexoes": (d.get("conexoes", []) as Array).duplicate(true), "paletas": {}}
	Comandos.executar("Novo prefab", func() -> void: Registro.registrar("prefabs", pref, true), func() -> void: Registro.remover("prefabs", str(pref["id"])))
	ed._status.text = "Prefab \"%s\" salvo; aparece na ferramenta Prefab." % nome


func restaurar_tudo() -> void:
	for c: Node in get_tree().get_nodes_in_group("construcoes"):
		var cons := c as Construcao
		if cons and cons.get_viewport() == ed.vp:
			cons.restaurar()
			cons.simulacao = false


func sair() -> void:
	if _fantasma:
		_fantasma.queue_free()
		_fantasma = null
