class_name CorpoBicho
extends Corpo
## O corpo de um bicho, montado por peças a partir da "forma" da espécie
## (tronco, pescoço, cabeça, focinho, bico, orelhas, chifres, pernas, cauda,
## asas, crina, crista, lã…). Low poly puro, cores por vértice, uma malha por
## articulação. As animações são feitas por código para qualquer forma
## (andar, trote, galope, pastar, deitar, morder, voar…), sem código por espécie.
## Tem a mesma interface do Corpo das pessoas: tocar, atual, terminou, anexar,
## posicao_osso. Olha para +Z, como o modelo das pessoas.

const ALIAS := {"guarda": "defender", "sentar": "deitado", "agachado": "deitado", "conversar": "parado", "magia_preparar": "rugir",
	"magia_segurar": "parado", "magia_lancar": "rugir", "magia_soltar": "parado", "interagir": "comer", "pegar": "comer",
	"colher": "comer", "meditar": "deitado", "dancar": "parado", "sim": "parado", "nao": "parado", "bracos_cruzados": "parado",
	"chute": "morder", "chute_forte": "morder", "soco_1": "morder", "soco_2": "morder", "soco_3": "morder", "empurrao": "investir",
	"aparar": "defender", "arremessar": "rugir", "subir": "pular_inicio", "consertar": "comer", "cortar_arvore": "comer"}

static var _libs := {}        # espécie+forma -> AnimationLibrary

var especie: Dictionary
var forma: Dictionary
var pivos := {}               # nome -> Node3D
var base := {}                # caminho -> rotação/posição de descanso
var perna_total := 0.5        # altura das pernas (m)
var altura_total := 1.0
var comprimento := 1.0
var raio := 0.3
var inclinacao := 0.0         # tronco de pé (aves pousadas), em radianos
var _seed := 0


static func criar_bicho(esp: Dictionary, ficha: Dictionary) -> CorpoBicho:
	var c := CorpoBicho.new()
	c.especie = esp
	c.forma = esp.get("forma", {})
	c._seed = hash(str(ficha.get("id", "")))
	c.aparencia = ficha.get("aparencia", {})
	c._montar_bicho()
	return c


# ------------------------------------------------------------ medidas

func _v(chave: String, padrao: Array) -> Array:
	var a: Variant = forma.get(chave, padrao)
	return a if a is Array and (a as Array).size() >= padrao.size() else padrao


func _cor(chave: String, padrao: String) -> Color:
	var cs: Dictionary = aparencia.get("cores", especie.get("cores", {}))
	return Color.html(str(cs.get(chave, (especie.get("cores", {}) as Dictionary).get(chave, padrao))))


# ------------------------------------------------------------ malhas

class Malha:
	var st := SurfaceTool.new()
	var vazio := true

	func _init() -> void:
		st.begin(Mesh.PRIMITIVE_TRIANGLES)

	## Caixa afunilada: `frente` e `tras` escalam a face +Z e -Z (x, y).
	func caixa(c: Vector3, t: Vector3, cor: Color, frente := Vector2.ONE, tras := Vector2.ONE, b := Basis(), dy_frente := 0.0) -> void:
		vazio = false
		var h := t * 0.5
		var p := []
		for i in 8:
			var x := -1.0 if i & 1 == 0 else 1.0
			var y := -1.0 if i & 2 == 0 else 1.0
			var z := -1.0 if i & 4 == 0 else 1.0
			var e := frente if z > 0 else tras
			var v := Vector3(x * h.x * e.x, y * h.y * e.y + (dy_frente if z > 0 else 0.0), z * h.z)
			p.append(c + b * v)
		var faces := [[0, 1, 3, 2], [4, 6, 7, 5], [0, 4, 5, 1], [2, 3, 7, 6], [0, 2, 6, 4], [1, 5, 7, 3]]
		var lin := cor.srgb_to_linear()
		for f: Array in faces:
			var a: Vector3 = p[f[0]]
			var b2: Vector3 = p[f[1]]
			var c2: Vector3 = p[f[2]]
			var d: Vector3 = p[f[3]]
			var n := (b2 - a).cross(c2 - a)
			if n.length() < 1e-9:
				n = (c2 - a).cross(d - a)
			n = n.normalized()
			# a normal aponta para fora; a ordem fica no sentido horário visto de fora
			if n.dot((a + b2 + c2 + d) * 0.25 - c) < 0.0:
				n = -n
				var tmp := b2
				b2 = d
				d = tmp
			# leve sombra de baixo para cima, como nas construções
			var cor_f := lin * (0.82 if n.y < -0.5 else (1.0 if n.y > 0.5 else 0.92))
			cor_f.a = 1.0
			for v2: Vector3 in [a, c2, b2, a, d, c2]:
				st.set_color(cor_f)
				st.set_normal(n)
				st.add_vertex(v2)

	func instancia(mat: Material) -> MeshInstance3D:
		var mi := MeshInstance3D.new()
		mi.mesh = st.commit()
		mi.material_override = mat
		return mi


static var _mat: StandardMaterial3D


static func material() -> StandardMaterial3D:
	if _mat == null:
		_mat = StandardMaterial3D.new()
		_mat.vertex_color_use_as_albedo = true
		_mat.roughness = 0.95
		_mat.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	return _mat


func _pivo(nome: String, pai: Node3D, pos: Vector3, rot := Vector3.ZERO) -> Node3D:
	var n := Node3D.new()
	n.name = nome
	n.position = pos
	n.rotation = rot
	pai.add_child(n)
	pivos[nome] = n
	return n


func _por(pivo: Node3D, m: Malha) -> void:
	if not m.vazio:
		pivo.add_child(m.instancia(material()))


# ------------------------------------------------------------ montagem

func _montar_bicho() -> void:
	name = "Corpo"
	var rng := RandomNumberGenerator.new()
	rng.seed = _seed
	var tipo := str(especie.get("tipo", "quadrupede"))
	# corpos sem pernas: serpente (segmentos que ondulam) e peixe (cauda e barbatanas)
	if tipo in ["serpente", "peixe"]:
		_montar_sem_pernas(tipo, rng)
		return
	var ave := tipo == "ave"
	var tr := _v("tronco", [1.0, 0.5, 0.5])
	var pe := _v("perna", [0.5, 0.1])
	var comp := float(tr[0])
	var larg := float(tr[1])
	var alt := float(tr[2])
	perna_total = float(pe[0])
	var esp_perna := float(pe[1])
	var cor := _cor("corpo", "8a6a4a")
	var cor_b := _cor("barriga", cor.to_html(false))
	var cor_d := _cor("detalhe", cor.darkened(0.4).to_html(false))
	var cor_p := _cor("pernas", cor.to_html(false))
	var cor_c := _cor("cascos", cor_d.to_html(false))
	var cor_f := _cor("focinho", cor.to_html(false))
	var raiz := _pivo("Raiz", self, Vector3.ZERO)
	var h := perna_total + alt * 0.38
	inclinacao = deg_to_rad(float(forma.get("inclinacao", 0.0)))
	var tronco := _pivo("Tronco", raiz, Vector3(0, h, 0), Vector3(-inclinacao, 0, 0))
	comprimento = comp
	# tronco: peito mais alto que o quadril
	var mt := Malha.new()
	var la := bool(forma.get("la", false))
	var cor_pele := cor if not la else _cor("pele", "c8bcb0")
	mt.caixa(Vector3.ZERO, Vector3(larg, alt, comp), cor_pele, Vector2(0.92, 1.0) if not ave else Vector2(0.8, 0.85), Vector2(0.85, 0.88) if not ave else Vector2(0.7, 0.75))
	if cor_b != cor_pele and not ave:
		mt.caixa(Vector3(0, -alt * 0.42, 0), Vector3(larg * 0.82, alt * 0.2, comp * 0.8), cor_b)
	if ave:
		mt.caixa(Vector3(0, -alt * 0.12, comp * 0.18), Vector3(larg * 0.85, alt * 0.75, comp * 0.5), cor_b)
	# manchas
	var manchas := int(forma.get("manchas", 0))
	for i in manchas:
		var lado := -1.0 if rng.randf() < 0.5 else 1.0
		var tm := Vector3(0.02, alt * rng.randf_range(0.25, 0.45), comp * rng.randf_range(0.14, 0.26))
		mt.caixa(Vector3(lado * larg * 0.47, rng.randf_range(-0.15, 0.25) * alt, rng.randf_range(-0.35, 0.35) * comp), tm, cor_d)
		if rng.randf() < 0.5:
			mt.caixa(Vector3(0, alt * 0.49, rng.randf_range(-0.3, 0.3) * comp), Vector3(larg * rng.randf_range(0.3, 0.6), 0.02, comp * 0.18), cor_d)
	_por(tronco, mt)
	# lã por cima (some quando tosquia)
	if la:
		var ml := Malha.new()
		var cl := _cor("la", "ece6d6")
		ml.caixa(Vector3(0, alt * 0.05, 0), Vector3(larg * 1.12, alt * 1.08, comp * 1.06), cl, Vector2(0.95, 0.95), Vector2(0.9, 0.9))
		for i2 in 7:
			var px := rng.randf_range(-0.42, 0.42) * larg
			var pz := rng.randf_range(-0.42, 0.42) * comp
			ml.caixa(Vector3(px, alt * 0.52, pz), Vector3(larg * 0.32, alt * 0.22, comp * 0.24), cl.lightened(rng.randf_range(-0.04, 0.06)))
		var nl := _pivo("La", tronco, Vector3.ZERO)
		_por(nl, ml)
	# pernas
	var nomes_pernas := ["PernaFE", "PernaFD"] if ave else ["PernaFE", "PernaFD", "PernaTE", "PernaTD"]
	for nome: String in nomes_pernas:
		var esq := nome.ends_with("E")
		var frente := nome.begins_with("PernaF")
		var x := (1.0 if esq else -1.0) * larg * (0.3 if not ave else 0.22)
		var z := 0.0 if ave else (comp * 0.36 if frente else -comp * 0.36)
		var quadril := _pivo(nome, tronco, Vector3(x, -alt * 0.38 + (0.0 if not ave else alt * 0.05), z), Vector3(inclinacao, 0, 0))
		var l1 := perna_total * 0.52 + alt * 0.0
		var l2 := perna_total * 0.48
		var grosso := esp_perna * (1.25 if not frente and not ave else 1.1)
		var m1 := Malha.new()
		m1.caixa(Vector3(0, -l1 * 0.5 + alt * 0.08, 0), Vector3(grosso, l1 + alt * 0.16, grosso * 1.15), cor_p if ave else cor.lerp(cor_p, 0.5), Vector2.ONE, Vector2.ONE)
		_por(quadril, m1)
		var joelho := _pivo(nome + "J", quadril, Vector3(0, -l1, 0))
		var m2 := Malha.new()
		m2.caixa(Vector3(0, -l2 * 0.5, 0), Vector3(grosso * 0.78, l2, grosso * 0.85), cor_p)
		if ave:
			m2.caixa(Vector3(0, -l2 + 0.01, grosso * 0.9), Vector3(grosso * 2.2, 0.02, grosso * 2.6), cor_p)
		else:
			m2.caixa(Vector3(0, -l2 + grosso * 0.3, grosso * 0.05), Vector3(grosso * 0.95, grosso * 0.6, grosso * 1.1), cor_c)
		_por(joelho, m2)
	# pescoço e cabeça
	var pc := _v("pescoco", [0.3, 0.2, 40])
	var ang := deg_to_rad(float(pc[2]))
	var pesc := _pivo("Pescoco", tronco, Vector3(0, alt * 0.2, comp * 0.42), Vector3(-ang + inclinacao, 0, 0))
	var mp := Malha.new()
	var gp := float(pc[1])
	mp.caixa(Vector3(0, 0, float(pc[0]) * 0.5), Vector3(gp * (0.85 if not ave else 0.7), gp, float(pc[0]) + gp * 0.5), cor, Vector2(0.8, 0.85), Vector2.ONE)
	if bool(forma.get("crina", false)):
		var cr := _cor("crina", cor_d.to_html(false))
		mp.caixa(Vector3(0, gp * 0.55, float(pc[0]) * 0.45), Vector3(gp * 0.22, gp * 0.35, float(pc[0]) * 1.05), cr)
	_por(pesc, mp)
	var cb := _v("cabeca", [0.3, 0.2, 0.2])
	var cab := _pivo("Cabeca", pesc, Vector3(0, 0, float(pc[0])), Vector3(ang + deg_to_rad(float(forma.get("cabeca_angulo", 8.0))), 0, 0))
	var mc := Malha.new()
	var cl2 := float(cb[0])
	var cw := float(cb[1])
	var chh := float(cb[2])
	mc.caixa(Vector3(0, 0, cl2 * 0.3), Vector3(cw, chh, cl2), cor, Vector2(0.78, 0.8), Vector2.ONE)
	if cor_b != cor and not ave and bool(forma.get("cara_clara", false)):
		mc.caixa(Vector3(0, -chh * 0.1, cl2 * 0.62), Vector3(cw * 0.55, chh * 0.5, cl2 * 0.3), cor_b)
	var fo := _v("focinho", [0.0, 0.0, 0.0])
	var ponta := cl2 * 0.8
	if float(fo[0]) > 0.0:
		mc.caixa(Vector3(0, -chh * 0.12, cl2 * 0.8 + float(fo[0]) * 0.5), Vector3(float(fo[1]), float(fo[2]), float(fo[0])), cor_f, Vector2(0.85, 0.85))
		mc.caixa(Vector3(0, -chh * 0.12 + float(fo[2]) * 0.3, cl2 * 0.8 + float(fo[0]) + 0.004), Vector3(float(fo[1]) * 0.45, float(fo[2]) * 0.3, 0.012), _cor("nariz", "2a2220"))
		ponta += float(fo[0])
	var bi := _v("bico", [0.0, 0.0])
	if float(bi[0]) > 0.0:
		mc.caixa(Vector3(0, -chh * 0.08, cl2 * 0.8 + float(bi[0]) * 0.5), Vector3(float(bi[1]), float(bi[1]) * 0.8, float(bi[0])), _cor("bico", "d9a441"), Vector2(0.2, 0.3), Vector2.ONE, Basis(), -float(bi[1]) * (0.25 if bool(forma.get("bico_curvo", false)) else 0.0))
		ponta += float(bi[0])
	# olhos
	for s: float in [-1.0, 1.0]:
		var ex := s * cw * 0.5 * (0.9 if float(fo[0]) > 0 else 0.82)
		mc.caixa(Vector3(ex, chh * 0.15, cl2 * 0.45), Vector3(0.012 + cw * 0.04, chh * 0.16, chh * 0.16), _cor("olhos", "141210"))
	# orelhas
	var orl := _v("orelhas", ["", 0.0])
	var ot := float(orl[1])
	for s2: float in [-1.0, 1.0]:
		match str(orl[0]):
			"pontuda":
				mc.caixa(Vector3(s2 * cw * 0.3, chh * 0.5 + ot * 0.45, cl2 * 0.05), Vector3(ot * 0.5, ot, ot * 0.22), cor, Vector2.ONE, Vector2.ONE, Basis(Vector3.FORWARD, s2 * 0.25))
			"caida":
				mc.caixa(Vector3(s2 * (cw * 0.5 + ot * 0.12), chh * 0.15, cl2 * 0.05), Vector3(ot * 0.22, ot * 1.1, ot * 0.6), cor_d, Vector2.ONE, Vector2.ONE, Basis(Vector3.FORWARD, s2 * 0.2))
			"lateral":
				mc.caixa(Vector3(s2 * (cw * 0.5 + ot * 0.45), chh * 0.25, cl2 * 0.0), Vector3(ot, ot * 0.25, ot * 0.5), cor_d if la else cor, Vector2.ONE, Vector2.ONE, Basis(Vector3.FORWARD, s2 * -0.3))
			"redonda":
				mc.caixa(Vector3(s2 * cw * 0.38, chh * 0.5 + ot * 0.3, cl2 * 0.0), Vector3(ot, ot * 0.8, ot * 0.3), cor)
	# chifres
	var ch := _v("chifres", ["", 0.0])
	var tc := float(ch[1])
	if str(ch[0]) != "":
		var ccor := _cor("chifre", "e8dcc0")
		for s3: float in [-1.0, 1.0]:
			if str(ch[0]) == "curvo_tras":
				mc.caixa(Vector3(s3 * cw * 0.22, chh * 0.5 + tc * 0.3, -cl2 * 0.05), Vector3(tc * 0.18, tc * 0.7, tc * 0.2), ccor, Vector2.ONE, Vector2.ONE, Basis(Vector3.RIGHT, -0.7))
				mc.caixa(Vector3(s3 * cw * 0.24, chh * 0.5 + tc * 0.55, -cl2 * 0.05 - tc * 0.35), Vector3(tc * 0.14, tc * 0.5, tc * 0.16), ccor, Vector2(0.6, 0.6), Vector2.ONE, Basis(Vector3.RIGHT, -1.9))
			else:
				mc.caixa(Vector3(s3 * (cw * 0.5 + tc * 0.3), chh * 0.42, cl2 * 0.05), Vector3(tc * 0.7, tc * 0.2, tc * 0.2), ccor, Vector2.ONE, Vector2.ONE, Basis(Vector3.FORWARD, s3 * -0.2))
				mc.caixa(Vector3(s3 * (cw * 0.5 + tc * 0.65), chh * 0.42 + tc * 0.25, cl2 * 0.05), Vector3(tc * 0.16, tc * 0.45, tc * 0.16), ccor, Vector2(0.6, 0.6), Vector2.ONE)
	if bool(forma.get("crista", false)):
		var cc := _cor("crista", "c0392b")
		mc.caixa(Vector3(0, chh * 0.62, cl2 * 0.25), Vector3(cw * 0.18, chh * 0.4, cl2 * 0.55), cc)
		mc.caixa(Vector3(0, -chh * 0.55, cl2 * 0.7), Vector3(cw * 0.15, chh * 0.35, cl2 * 0.2), cc)
	if bool(forma.get("barba", false)):
		mc.caixa(Vector3(0, -chh * 0.7, cl2 * 0.55), Vector3(cw * 0.2, chh * 0.6, cl2 * 0.15), cor_d)
	if bool(forma.get("crina", false)):
		mc.caixa(Vector3(0, chh * 0.5, cl2 * 0.1), Vector3(cw * 0.25, chh * 0.25, cl2 * 0.35), _cor("crina", cor_d.to_html(false)))
	_por(cab, mc)
	# boca: só o queixo, para morder e mastigar
	var boca := _pivo("Boca", cab, Vector3(0, -chh * 0.35, cl2 * 0.15))
	var mb := Malha.new()
	var comp_boca := (ponta - cl2 * 0.15) * 0.85
	if float(bi[0]) <= 0.0:
		mb.caixa(Vector3(0, -chh * 0.05, comp_boca * 0.5), Vector3(cw * 0.55, chh * 0.14, comp_boca), cor_f.darkened(0.15), Vector2(0.7, 1.0))
	_por(boca, mb)
	# cauda
	var ca := _v("cauda", [0.0, 0.0, 0.0])
	if float(ca[0]) > 0.0:
		var angc := deg_to_rad(float(ca[2]))
		var cauda := _pivo("Cauda", tronco, Vector3(0, alt * 0.25, -comp * 0.48), Vector3(angc, 0, 0))
		var mca := Malha.new()
		var cor_cauda := _cor("cauda", (cor if not bool(forma.get("crina", false)) else _cor("crina", cor_d.to_html(false))).to_html(false))
		if ave:
			mca.caixa(Vector3(0, 0, -float(ca[0]) * 0.5), Vector3(float(ca[1]), 0.03, float(ca[0])), cor_cauda, Vector2(0.5, 1.0), Vector2(1.2, 1.0))
		else:
			mca.caixa(Vector3(0, 0, -float(ca[0]) * 0.5), Vector3(float(ca[1]), float(ca[1]), float(ca[0])), cor_cauda, Vector2(0.8, 0.8), Vector2(0.6 if not bool(forma.get("cauda_cheia", false)) else 1.3, 0.6 if not bool(forma.get("cauda_cheia", false)) else 1.3))
		_por(cauda, mca)
	# asas
	var asa := _v("asas", [0.0])
	if float(asa[0]) > 0.0:
		var env := float(asa[0]) * 0.5
		for s4: float in [-1.0, 1.0]:
			var n_asa := "AsaE" if s4 > 0 else "AsaD"
			var piv := _pivo(n_asa, tronco, Vector3(s4 * larg * 0.42, alt * 0.25, comp * 0.12))
			# asa de verdade: mais comprida que larga, afinando para a ponta e
			# um pouco puxada para trás; o osso da frente mais grosso
			var ma := Malha.new()
			var ca1 := _cor("asas", cor.to_html(false))
			var corda := minf(comp * 0.48, env * 0.75)
			ma.caixa(Vector3(s4 * env * 0.28, 0, -corda * 0.3), Vector3(env * 0.56, 0.03, corda), ca1)
			ma.caixa(Vector3(s4 * env * 0.28, 0.01, corda * 0.18), Vector3(env * 0.56, 0.06, 0.06 + corda * 0.08), ca1.darkened(0.25))
			_por(piv, ma)
			var ponta_asa := _pivo(n_asa + "P", piv, Vector3(s4 * env * 0.56, 0, 0), Vector3(0, s4 * -0.25, 0))
			var ma2 := Malha.new()
			var corda2 := corda * 0.7
			ma2.caixa(Vector3(s4 * env * 0.3, 0, -corda2 * 0.32), Vector3(env * 0.6, 0.025, corda2), ca1.darkened(0.12), Vector2.ONE, Vector2.ONE)
			ma2.caixa(Vector3(s4 * env * 0.3, 0.01, corda2 * 0.16), Vector3(env * 0.6, 0.05, 0.05 + corda2 * 0.06), ca1.darkened(0.3))
			_por(ponta_asa, ma2)
	altura_total = h + alt * 0.5 + maxf(0.0, sin(ang) * float(pc[0])) + chh * 0.5
	raio = clampf(minf(maxf(larg, alt) * 0.55, comprimento * 0.4), 0.08, 0.7)
	# pose de descanso e animações
	for nome2: String in pivos:
		var nd: Node3D = pivos[nome2]
		base[str(get_path_to(nd)) + ":rotation"] = nd.rotation
		base[str(get_path_to(nd)) + ":position"] = nd.position
	anim = AnimationPlayer.new()
	anim.name = "Anim"
	add_child(anim)
	var chave := str(especie.get("id", "")) + str(hash(forma))
	if not _libs.has(chave):
		_libs[chave] = _fazer_animacoes(ave)
	anim.add_animation_library("", _libs[chave])
	anim.play("parado")
	_atual = "parado"


## Serpente: cabeça, pescoço e uma corrente de segmentos que afinam até a
## ponta da cauda. Peixe: corpo afunilado, cauda com barbatana em pé,
## barbatana nas costas (crista) e dos lados. Os dois sem pernas.
func _montar_sem_pernas(tipo: String, rng: RandomNumberGenerator) -> void:
	var tr := _v("tronco", [1.0, 0.3, 0.3])
	var comp := float(tr[0])
	var larg := float(tr[1])
	var alt := float(tr[2])
	var cor := _cor("corpo", "5a7a6a")
	var cor_b := _cor("barriga", cor.to_html(false))
	var cor_d := _cor("detalhe", cor.darkened(0.4).to_html(false))
	var raiz := _pivo("Raiz", self, Vector3.ZERO)
	var cb := _v("cabeca", [0.3, 0.2, 0.2])
	var cl2 := float(cb[0])
	var cw := float(cb[1])
	var chh := float(cb[2])
	comprimento = comp
	if tipo == "serpente":
		var ca := _v("cauda", [comp * 0.5, larg * 0.4, 0.0])
		var n := 7
		var seg := comp / float(n)
		var y := alt * 0.5
		var tronco := _pivo("Tronco", raiz, Vector3(0, y, comp * 0.5 - seg * 0.5))
		var pai := tronco
		for i in n:
			var no := tronco if i == 0 else _pivo("Seg%d" % i, pai, Vector3(0, 0, -seg))
			var k := 1.0 - float(i) / float(n) * 0.25
			var m := Malha.new()
			m.caixa(Vector3(0, 0, 0), Vector3(larg * k, alt * k, seg * 1.08), cor, Vector2(1.0, 1.0), Vector2(0.94, 0.94))
			m.caixa(Vector3(0, -alt * k * 0.42, 0), Vector3(larg * k * 0.8, alt * k * 0.16, seg * 1.04), cor_b)
			if i % 2 == 1:
				m.caixa(Vector3(0, alt * k * 0.5, 0), Vector3(larg * k * 0.5, 0.02, seg * 0.5), cor_d)
			_por(no, m)
			pai = no
		# cauda: dois pedaços que afinam
		var lc := float(ca[0])
		var cauda := _pivo("Cauda", pai, Vector3(0, 0, -seg * 0.5))
		var mc := Malha.new()
		mc.caixa(Vector3(0, 0, -lc * 0.25), Vector3(larg * 0.7, alt * 0.7, lc * 0.5), cor, Vector2(1.0, 1.0), Vector2(0.55, 0.55))
		_por(cauda, mc)
		var ponta := _pivo("CaudaP", cauda, Vector3(0, 0, -lc * 0.5))
		var mp := Malha.new()
		mp.caixa(Vector3(0, 0, -lc * 0.25), Vector3(larg * 0.4, alt * 0.4, lc * 0.5), cor_d.lerp(cor, 0.5), Vector2(1.0, 1.0), Vector2(0.15, 0.15))
		_por(ponta, mp)
		# pescoço e cabeça (na frente)
		var pc := _v("pescoco", [0.3, larg * 0.8, 15])
		var pesc := _pivo("Pescoco", tronco, Vector3(0, 0, seg * 0.5), Vector3(-deg_to_rad(float(pc[2])), 0, 0))
		var mn := Malha.new()
		mn.caixa(Vector3(0, 0, float(pc[0]) * 0.5), Vector3(larg * 0.85, alt * 0.85, float(pc[0])), cor)
		_por(pesc, mn)
		var cab := _pivo("Cabeca", pesc, Vector3(0, 0, float(pc[0])), Vector3(deg_to_rad(float(pc[2])), 0, 0))
		var mh := Malha.new()
		mh.caixa(Vector3(0, 0, cl2 * 0.45), Vector3(cw, chh, cl2), cor, Vector2(0.7, 0.75), Vector2.ONE)
		for sl: float in [-1.0, 1.0]:
			mh.caixa(Vector3(sl * cw * 0.42, chh * 0.25, cl2 * 0.55), Vector3(0.02, chh * 0.22, chh * 0.22), _cor("olhos", "d8c040"))
		_por(cab, mh)
		var boca := _pivo("Boca", cab, Vector3(0, -chh * 0.3, cl2 * 0.1))
		var mb := Malha.new()
		mb.caixa(Vector3(0, -chh * 0.05, cl2 * 0.4), Vector3(cw * 0.85, chh * 0.2, cl2 * 0.8), cor_b.darkened(0.1), Vector2(0.7, 1.0))
		mb.caixa(Vector3(0, -chh * 0.02, cl2 * 0.95), Vector3(0.015, 0.012, cl2 * 0.35), Color("b8283a"))
		_por(boca, mb)
		perna_total = seg * 0.5
		altura_total = alt + 0.05
		raio = clampf(maxf(larg, alt) * 0.8, 0.12, 0.6)
	else:
		# peixe: o corpo é o tronco, a cabeça na frente, a cauda atrás
		var tronco2 := _pivo("Tronco", raiz, Vector3(0, alt * 0.6, 0))
		var mt := Malha.new()
		mt.caixa(Vector3(0, 0, 0), Vector3(larg, alt, comp * 0.7), cor, Vector2(0.8, 0.85), Vector2(0.45, 0.5))
		mt.caixa(Vector3(0, -alt * 0.3, comp * 0.05), Vector3(larg * 0.85, alt * 0.35, comp * 0.55), cor_b, Vector2(0.8, 0.8), Vector2(0.5, 0.5))
		for i3 in int(forma.get("manchas", 3)):
			var lado := -1.0 if rng.randf() < 0.5 else 1.0
			mt.caixa(Vector3(lado * larg * 0.47, rng.randf_range(-0.1, 0.25) * alt, rng.randf_range(-0.25, 0.25) * comp), Vector3(0.015, alt * 0.18, comp * 0.1), cor_d)
		_por(tronco2, mt)
		var cab2 := _pivo("Cabeca", tronco2, Vector3(0, 0, comp * 0.35))
		var mh2 := Malha.new()
		mh2.caixa(Vector3(0, 0, cl2 * 0.35), Vector3(larg * 0.85, alt * 0.85, cl2 * 0.7), cor, Vector2(0.55, 0.6), Vector2(1.0, 1.0))
		for sl2: float in [-1.0, 1.0]:
			mh2.caixa(Vector3(sl2 * larg * 0.36, alt * 0.12, cl2 * 0.4), Vector3(0.02, alt * 0.2, alt * 0.2), _cor("olhos", "141210"))
		_por(cab2, mh2)
		var boca2 := _pivo("Boca", cab2, Vector3(0, -alt * 0.18, cl2 * 0.55))
		var mb2 := Malha.new()
		mb2.caixa(Vector3(0, 0, cl2 * 0.1), Vector3(larg * 0.4, alt * 0.12, cl2 * 0.2), cor_b.darkened(0.2))
		_por(boca2, mb2)
		# cauda com a barbatana em pé
		var ca2 := _v("cauda", [comp * 0.35, alt * 0.8, 0.0])
		var cauda2 := _pivo("Cauda", tronco2, Vector3(0, 0, -comp * 0.35))
		var mc2 := Malha.new()
		mc2.caixa(Vector3(0, 0, -float(ca2[0]) * 0.2), Vector3(larg * 0.35, alt * 0.35, float(ca2[0]) * 0.4), cor, Vector2(1.0, 1.0), Vector2(0.6, 0.6))
		var fin := _cor("detalhe", cor.to_html(false))
		mc2.caixa(Vector3(0, 0, -float(ca2[0]) * 0.65), Vector3(0.025, float(ca2[1]), float(ca2[0]) * 0.5), fin, Vector2(0.4, 0.4), Vector2(1.0, 1.0))
		_por(cauda2, mc2)
		# barbatanas: nas costas (crista) e dos lados
		if bool(forma.get("crista", true)):
			var md := Malha.new()
			md.caixa(Vector3(0, alt * 0.55, -comp * 0.02), Vector3(0.02, alt * 0.4, comp * 0.35), _cor("crista", fin.to_html(false)), Vector2(0.3, 0.3), Vector2(1.0, 1.0))
			_por(tronco2, md)
		for sl3: float in [-1.0, 1.0]:
			var nb := "BarbatanaE" if sl3 > 0 else "BarbatanaD"
			var bp := _pivo(nb, tronco2, Vector3(sl3 * larg * 0.48, -alt * 0.15, comp * 0.18), Vector3(0, 0, sl3 * 0.5))
			var mf := Malha.new()
			mf.caixa(Vector3(sl3 * alt * 0.15, 0, -comp * 0.06), Vector3(alt * 0.3, 0.015, comp * 0.14), fin)
			_por(bp, mf)
		perna_total = 0.0
		altura_total = alt * 1.2 + 0.05
		raio = clampf(maxf(larg, alt) * 0.6, 0.08, 0.6)
	for nome2: String in pivos:
		var nd: Node3D = pivos[nome2]
		base[str(get_path_to(nd)) + ":rotation"] = nd.rotation
		base[str(get_path_to(nd)) + ":position"] = nd.position
	anim = AnimationPlayer.new()
	anim.name = "Anim"
	add_child(anim)
	var chave := str(especie.get("id", "")) + str(hash(forma)) + tipo
	if not _libs.has(chave):
		_libs[chave] = _animacoes_sem_pernas(tipo)
	anim.add_animation_library("", _libs[chave])
	anim.play("parado")
	_atual = "parado"


## Animações da serpente (ondulação de lado, bote, enrolar) e do peixe
## (cauda que bate, barbatanas, se debater fora da água).
func _animacoes_sem_pernas(tipo: String) -> AnimationLibrary:
	var lib := AnimationLibrary.new()
	var tr := _v("tronco", [1.0, 0.3, 0.3])
	var alt := float(tr[2])
	var segs: Array = []
	for i in 12:
		var nm := "Tronco" if i == 0 else "Seg%d" % i
		if pivos.has(nm):
			segs.append(nm)
	for extra: String in ["Cauda", "CaudaP"]:
		if pivos.has(extra):
			segs.append(extra)
	if tipo == "serpente":
		# onda que corre do pescoço para a ponta da cauda; a cabeça fica olhando para a frente
		var onda := func(d: Dictionary, t: float, amp: float, ciclos: float) -> void:
			var soma := 0.0
			for i2 in segs.size():
				var a := amp * sin(TAU * (t * ciclos) - float(i2) * 0.9)
				d[_cam(segs[i2])] = Vector3(0, a, 0)
				soma += a
			d[_cam("Pescoco")] = Vector3(0, -amp * sin(TAU * t * ciclos) * 0.6, 0)
		_amostrar(lib, "parado", 3.0, true, 13, func(t: float) -> Dictionary:
			var d := {}
			onda.call(d, t, 0.14, 1.0)
			d[_cam("Cabeca")] = Vector3(sin(t * TAU) * 0.05, sin(t * TAU * 2.0) * 0.15, 0)
			return d)
		for par: Array in [["andar", 0.28, 1.0], ["trotar", 0.34, 1.0], ["correr", 0.4, 1.0], ["nadar", 0.38, 1.0]]:
			var amp: float = par[1]
			_amostrar(lib, str(par[0]), 1.0, true, 17, func(t: float) -> Dictionary:
				var d := {}
				onda.call(d, t, amp, 1.0)
				return d)
		_amostrar(lib, "boiar", 2.0, true, 9, func(t: float) -> Dictionary:
			var d := {}
			onda.call(d, t, 0.12, 1.0)
			return d)
		# enrolada (dormir, se defender): cada segmento dobra para o mesmo lado
		var enrolar := func(d: Dictionary, k: float) -> void:
			for i3 in segs.size():
				d[_cam(segs[i3])] = Vector3(0, (0.75 if i3 > 0 else 0.0) * k, 0)
		_amostrar(lib, "deitado", 4.0, true, 9, func(t: float) -> Dictionary:
			var d := {}
			enrolar.call(d, 1.0)
			d[_cam("Pescoco")] = Vector3(0.1, -0.6, 0)
			d[_cam("Cabeca")] = Vector3(sin(t * TAU) * 0.03, 0, 0)
			return d)
		_amostrar(lib, "defender", 1.2, true, 7, func(t: float) -> Dictionary:
			var d := {}
			enrolar.call(d, 0.6)
			d[_cam("Pescoco")] = Vector3(-0.9, 0, 0)
			d[_cam("Cabeca")] = Vector3(0.7, sin(t * TAU) * 0.1, 0)
			d[_cam("Boca")] = Vector3(0.35, 0, 0)
			return d)
		lib.add_animation("comer", lib.get_animation("parado"))
		# bote: recua o pescoço e dá o bote com a boca aberta
		_amostrar(lib, "morder", 0.5, false, 9, func(t: float) -> Dictionary:
			var d := {}
			var prep := clampf(t / 0.45, 0.0, 1.0)
			var bote := clampf((t - 0.45) / 0.2, 0.0, 1.0) * (1.0 - clampf((t - 0.75) / 0.25, 0.0, 1.0))
			d[_cam("Pescoco")] = Vector3(-prep * 0.9 + bote * 1.1, 0, 0)
			d[_cam("Cabeca")] = Vector3(prep * 0.6 - bote * 0.4, 0, 0)
			d[_cam("Boca")] = Vector3(prep * 0.7 * (1.0 - bote * 0.6), 0, 0)
			d[_cam("Raiz", "position")] = Vector3(0, 0, bote * comprimento * 0.12)
			return d)
		lib.add_animation("investir", lib.get_animation("morder"))
		lib.add_animation("patada", lib.get_animation("morder"))
		_amostrar(lib, "rugir", 1.0, false, 9, func(t: float) -> Dictionary:
			var d := {}
			var k := sin(t * PI)
			d[_cam("Pescoco")] = Vector3(-k * 1.0, 0, 0)
			d[_cam("Cabeca")] = Vector3(k * 0.8, 0, 0)
			d[_cam("Boca")] = Vector3(k * 0.8, 0, 0)
			return d)
	else:
		var bater := func(d: Dictionary, t: float, amp: float) -> void:
			d[_cam("Cauda")] = Vector3(0, amp * sin(t * TAU), 0)
			d[_cam("Tronco")] = Vector3(0, -amp * 0.25 * sin(t * TAU), 0)
			d[_cam("BarbatanaE")] = Vector3(0, 0, amp * 0.6 * sin(t * TAU + 1.0))
			d[_cam("BarbatanaD")] = Vector3(0, 0, -amp * 0.6 * sin(t * TAU + 1.0))
		_amostrar(lib, "nadar", 0.6, true, 13, func(t: float) -> Dictionary:
			var d := {}
			bater.call(d, t, 0.6)
			return d)
		_amostrar(lib, "boiar", 2.0, true, 13, func(t: float) -> Dictionary:
			var d := {}
			bater.call(d, t, 0.2)
			d[_cam("Raiz", "position")] = Vector3(0, sin(t * TAU) * 0.02, 0)
			return d)
		lib.add_animation("parado", lib.get_animation("boiar"))
		# fora da água: se debate de lado
		_amostrar(lib, "andar", 0.5, true, 9, func(t: float) -> Dictionary:
			var d := {}
			var k := sin(t * TAU)
			d[_cam("Raiz")] = Vector3(0, 0, PI * 0.5)
			d[_cam("Raiz", "position")] = Vector3(0, absf(k) * alt * 0.6 - alt * 0.25, 0)
			d[_cam("Cauda")] = Vector3(0, k * 0.8, 0)
			d[_cam("Tronco")] = Vector3(0, -k * 0.3, 0)
			return d)
		lib.add_animation("trotar", lib.get_animation("andar"))
		lib.add_animation("correr", lib.get_animation("nadar"))
		lib.add_animation("comer", lib.get_animation("boiar"))
		lib.add_animation("deitado", lib.get_animation("boiar"))
		lib.add_animation("defender", lib.get_animation("nadar"))
		_amostrar(lib, "morder", 0.4, false, 7, func(t: float) -> Dictionary:
			var d := {}
			var k := sin(t * PI)
			d[_cam("Raiz", "position")] = Vector3(0, 0, k * comprimento * 0.25)
			d[_cam("Boca")] = Vector3(k * 0.5, 0, 0)
			d[_cam("Cauda")] = Vector3(0, k * 0.7, 0)
			return d)
		lib.add_animation("investir", lib.get_animation("morder"))
		lib.add_animation("patada", lib.get_animation("morder"))
		lib.add_animation("rugir", lib.get_animation("nadar"))
	# comuns: golpe, morrer, pulo
	_amostrar(lib, "golpe_peito", 0.4, false, 6, func(t: float) -> Dictionary:
		var d := {}
		var k := sin(t * PI)
		d[_cam("Tronco")] = Vector3(-k * 0.15, k * 0.2, 0)
		d[_cam("Raiz", "position")] = Vector3(0, 0, -k * 0.06)
		return d)
	lib.add_animation("golpe_cabeca", lib.get_animation("golpe_peito"))
	lib.add_animation("arremessado", lib.get_animation("golpe_peito"))
	var virar := func(d: Dictionary, k: float) -> void:
		d[_cam("Raiz")] = Vector3(0, 0, k * PI * (0.5 if tipo == "serpente" else 1.0))
		d[_cam("Raiz", "position")] = Vector3(0, k * alt * 0.3, 0)
	_amostrar(lib, "morrer", 0.9, false, 10, func(t: float) -> Dictionary:
		var d := {}
		virar.call(d, ease(t, 0.4))
		return d)
	_amostrar(lib, "deitado_levantar", 1.0, false, 10, func(t: float) -> Dictionary:
		var d := {}
		virar.call(d, 1.0 - ease(t, 2.2))
		return d)
	for nm2: String in ["pular_inicio", "no_ar", "aterrissar", "rolar"]:
		lib.add_animation(nm2, lib.get_animation("golpe_peito" if nm2 != "no_ar" else ("andar" if tipo == "serpente" else "nadar")))
	return lib


## Sela em cima do tronco (some quando tira).
func mostrar_sela(sim: bool) -> void:
	var velha: Node = pivos.get("Sela")
	if velha:
		velha.queue_free()
		pivos.erase("Sela")
	if not sim:
		return
	var tr := _v("tronco", [1.0, 0.5, 0.5])
	var larg := float(tr[1])
	var alt := float(tr[2])
	var comp := float(tr[0])
	var s := _pivo("Sela", pivos["Tronco"], Vector3(0, alt * 0.5, comp * 0.05))
	var m := Malha.new()
	var couro := Color("6a4026")
	m.caixa(Vector3(0, 0.005, 0), Vector3(larg * 1.08, 0.03, comp * 0.34), Color("8a2a22"))
	m.caixa(Vector3(0, 0.04, 0), Vector3(larg * 0.78, 0.06, comp * 0.26), couro)
	m.caixa(Vector3(0, 0.1, comp * 0.12), Vector3(larg * 0.42, 0.1, 0.06), couro.darkened(0.15))
	m.caixa(Vector3(0, 0.09, -comp * 0.12), Vector3(larg * 0.6, 0.08, 0.06), couro.darkened(0.15))
	for lado: float in [-1.0, 1.0]:
		m.caixa(Vector3(lado * larg * 0.56, -alt * 0.3, 0), Vector3(0.02, alt * 0.6, 0.04), couro.darkened(0.3))
		m.caixa(Vector3(lado * larg * 0.58, -alt * 0.62, 0), Vector3(0.05, 0.03, 0.1), Color("7a7e86"))
	_por(s, m)


func mostrar_la(sim: bool) -> void:
	if pivos.has("La"):
		(pivos["La"] as Node3D).visible = sim


# ------------------------------------------------------------ animações

## Monta uma animação amostrando uma função que devolve a pose (deltas sobre
## a pose de descanso). Toda animação tem todas as trilhas.
func _amostrar(lib: AnimationLibrary, nome: String, dur: float, loop: bool, n: int, f: Callable) -> void:
	var a := Animation.new()
	a.length = dur
	a.loop_mode = Animation.LOOP_LINEAR if loop else Animation.LOOP_NONE
	var trilhas := {}
	for cam: String in base:
		var t := a.add_track(Animation.TYPE_VALUE)
		a.track_set_path(t, NodePath(cam))
		a.value_track_set_update_mode(t, Animation.UPDATE_CONTINUOUS)
		a.track_set_interpolation_type(t, Animation.INTERPOLATION_LINEAR)
		trilhas[cam] = t
	var passos := n if loop else n - 1
	for i in n:
		var tn := float(i) / float(passos)
		var d: Dictionary = f.call(tn)
		for cam2: String in base:
			var v: Vector3 = base[cam2]
			if d.has(cam2):
				v += d[cam2] as Vector3
			a.track_insert_key(trilhas[cam2], tn * dur, v)
	lib.add_animation(nome, a)


func _cam(no: String, prop := "rotation") -> String:
	if not pivos.has(no):
		return "_"
	return str(get_path_to(pivos[no])) + ":" + prop


func _pernas(d: Dictionary, fases: Dictionary, amp: float, dobra: float, t: float) -> void:
	for nome: String in fases:
		if not pivos.has(nome):
			continue
		var ph := TAU * (t + float(fases[nome]))
		var ang := amp * sin(ph)
		var lift := maxf(0.0, -cos(ph))
		d[_cam(nome)] = Vector3(-ang, 0, 0)
		var tras := nome.begins_with("PernaT")
		d[_cam(nome + "J")] = Vector3((-dobra if tras else dobra) * lift, 0, 0)


## No voo as pernas vão para trás, dobradas (as da frente e as de trás).
func _pernas_no_voo(d: Dictionary) -> void:
	for nome: String in ["PernaFE", "PernaFD", "PernaTE", "PernaTD"]:
		if pivos.has(nome):
			var tras := nome.begins_with("PernaT")
			d[_cam(nome)] = Vector3(1.25 if not tras else 1.0, 0, 0)
			d[_cam(nome + "J")] = Vector3(-0.9 if not tras else 0.5, 0, 0)


func _fazer_animacoes(ave: bool) -> AnimationLibrary:
	var lib := AnimationLibrary.new()
	var tr := _v("tronco", [1.0, 0.5, 0.5])
	var alt := float(tr[2])
	var pl := perna_total
	var tem_asas := pivos.has("AsaE")
	var asas_fechadas := func(d: Dictionary) -> void:
		if tem_asas:
			d[_cam("AsaE")] = Vector3(0, 1.35, -0.12)
			d[_cam("AsaD")] = Vector3(0, -1.35, 0.12)
			d[_cam("AsaEP")] = Vector3(0, 2.7, 0.05)
			d[_cam("AsaDP")] = Vector3(0, -2.7, -0.05)
	# parado: respira, mexe a cauda e a cabeça
	_amostrar(lib, "parado", 3.0, true, 13, func(t: float) -> Dictionary:
		var d := {}
		asas_fechadas.call(d)
		d[_cam("Tronco", "position")] = Vector3(0, sin(t * TAU) * alt * 0.012, 0)
		d[_cam("Cauda")] = Vector3(0, sin(t * TAU * 2.0) * 0.25, 0)
		d[_cam("Cabeca")] = Vector3(sin(t * TAU) * 0.05, sin(t * TAU + 1.0) * 0.18, 0)
		return d)
	# locomoção: andar (sequência lateral), trote (diagonais), galope
	var fases_andar := {"PernaTE": 0.0, "PernaFE": 0.25, "PernaTD": 0.5, "PernaFD": 0.75} if not ave else {"PernaFE": 0.0, "PernaFD": 0.5}
	var fases_trote := {"PernaFE": 0.0, "PernaTD": 0.0, "PernaFD": 0.5, "PernaTE": 0.5} if not ave else {"PernaFE": 0.0, "PernaFD": 0.5}
	var fases_galope := {"PernaFE": 0.0, "PernaFD": 0.1, "PernaTE": 0.5, "PernaTD": 0.6} if not ave else {"PernaFE": 0.0, "PernaFD": 0.5}
	_amostrar(lib, "andar", 1.0, true, 17, func(t: float) -> Dictionary:
		var d := {}
		asas_fechadas.call(d)
		_pernas(d, fases_andar, 0.38, 0.6, t)
		d[_cam("Raiz", "position")] = Vector3(0, absf(sin(t * TAU * 2.0)) * pl * 0.03, 0)
		d[_cam("Pescoco")] = Vector3(sin(t * TAU * 2.0) * (0.06 if not ave else 0.0), 0, 0)
		if ave:
			d[_cam("Cabeca", "position")] = Vector3(0, 0, sin(t * TAU * 2.0) * 0.03)
		d[_cam("Cauda")] = Vector3(0, sin(t * TAU) * 0.2, 0)
		d[_cam("Tronco")] = Vector3(0, 0, sin(t * TAU) * 0.03)
		return d)
	_amostrar(lib, "trotar", 1.0, true, 17, func(t: float) -> Dictionary:
		var d := {}
		asas_fechadas.call(d)
		_pernas(d, fases_trote, 0.5, 0.85, t)
		d[_cam("Raiz", "position")] = Vector3(0, absf(sin(t * TAU * 2.0)) * pl * 0.07, 0)
		d[_cam("Pescoco")] = Vector3(sin(t * TAU * 2.0) * 0.08, 0, 0)
		d[_cam("Cauda")] = Vector3(-0.2, sin(t * TAU) * 0.15, 0)
		if ave and tem_asas:
			d[_cam("AsaE")] = Vector3(0, 1.0, 0.2 + absf(sin(t * TAU * 2.0)) * 0.4)
			d[_cam("AsaD")] = Vector3(0, -1.0, -0.2 - absf(sin(t * TAU * 2.0)) * 0.4)
		return d)
	_amostrar(lib, "correr", 1.0, true, 17, func(t: float) -> Dictionary:
		var d := {}
		asas_fechadas.call(d)
		_pernas(d, fases_galope, 0.75, 1.0, t)
		var onda := sin(t * TAU)
		d[_cam("Raiz", "position")] = Vector3(0, (0.5 + 0.5 * onda) * pl * 0.12, 0)
		d[_cam("Tronco")] = Vector3(onda * (0.12 if not ave else 0.05), 0, 0)
		d[_cam("Pescoco")] = Vector3(-onda * 0.15 + 0.15, 0, 0)
		d[_cam("Cauda")] = Vector3(-0.45, 0, 0)
		if ave and tem_asas:
			d[_cam("AsaE")] = Vector3(0, 0.5, 0.3 + (0.5 + 0.5 * sin(t * TAU * 3.0)) * 0.7)
			d[_cam("AsaD")] = Vector3(0, -0.5, -0.3 - (0.5 + 0.5 * sin(t * TAU * 3.0)) * 0.7)
		return d)
	# pastar / comer: cabeça no chão, mastigando
	var desce := clampf(0.55 + pl * 0.4, 0.6, 1.25)
	_amostrar(lib, "comer", 2.0, true, 17, func(t: float) -> Dictionary:
		var d := {}
		asas_fechadas.call(d)
		if ave:
			var bic := maxf(0.0, sin(t * TAU * 3.0))
			d[_cam("Tronco")] = Vector3(0.35 + bic * 0.35, 0, 0)
			d[_cam("Pescoco")] = Vector3(0.6 + bic * 0.5, 0, 0)
		else:
			d[_cam("Pescoco")] = Vector3(desce, sin(t * TAU) * 0.1, 0)
			d[_cam("Cabeca")] = Vector3(0.25, 0, 0)
			d[_cam("Boca")] = Vector3(0.12 + 0.12 * sin(t * TAU * 4.0), 0, 0)
		d[_cam("Cauda")] = Vector3(0, sin(t * TAU) * 0.3, 0)
		return d)
	# deitado (dormir)
	_amostrar(lib, "deitado", 4.0, true, 9, func(t: float) -> Dictionary:
		var d := {}
		asas_fechadas.call(d)
		d[_cam("Raiz", "position")] = Vector3(0, -pl * 0.82, 0)
		for nome: String in ["PernaFE", "PernaFD", "PernaTE", "PernaTD"]:
			var fr := nome.begins_with("PernaF")
			d[_cam(nome)] = Vector3(-1.3 if fr else 1.3, 0, 0)
			d[_cam(nome + "J")] = Vector3(2.4 if fr else -2.4, 0, 0)
		if ave:
			d[_cam("PernaFE")] = Vector3(0, 0, 0)
			d[_cam("Raiz", "position")] = Vector3(0, -pl * 0.9, 0)
		d[_cam("Pescoco")] = Vector3(0.35 + sin(t * TAU) * 0.03, 0.2, 0)
		d[_cam("Cabeca")] = Vector3(0.2, 0.15, 0.1)
		d[_cam("Tronco")] = Vector3(0, 0, sin(t * TAU) * 0.01)
		return d)
	# morrer: tomba de lado
	var deitar_lado := func(d: Dictionary, k: float) -> void:
		var lado := float(tr[1]) * 0.5 + 0.02
		d[_cam("Raiz")] = Vector3(0, 0, k * PI * 0.5)
		d[_cam("Raiz", "position")] = Vector3(k * (perna_total + alt * 0.38), k * (lado - 0.0), 0)
		d[_cam("Pescoco")] = Vector3(-k * 0.3, 0, 0)
		d[_cam("Cauda")] = Vector3(k * 0.4, 0, 0)
		for nome: String in ["PernaFE", "PernaFD", "PernaTE", "PernaTD"]:
			d[_cam(nome)] = Vector3((-0.3 if nome.begins_with("PernaF") else 0.3) * k, 0, 0)
		asas_fechadas.call(d)
	_amostrar(lib, "morrer", 0.9, false, 10, func(t: float) -> Dictionary:
		var d := {}
		var k := ease(t, 0.4)
		deitar_lado.call(d, k)
		return d)
	_amostrar(lib, "deitado_levantar", 1.0, false, 10, func(t: float) -> Dictionary:
		var d := {}
		deitar_lado.call(d, 1.0 - ease(t, 2.2))
		return d)
	# golpes recebidos e ataques
	_amostrar(lib, "golpe_peito", 0.4, false, 6, func(t: float) -> Dictionary:
		var d := {}
		asas_fechadas.call(d)
		var k := sin(t * PI)
		d[_cam("Tronco")] = Vector3(-k * 0.18, 0, k * 0.06)
		d[_cam("Pescoco")] = Vector3(-k * 0.35, 0, 0)
		d[_cam("Raiz", "position")] = Vector3(0, 0, -k * 0.06)
		return d)
	lib.add_animation("golpe_cabeca", lib.get_animation("golpe_peito"))
	_amostrar(lib, "arremessado", 0.8, false, 9, func(t: float) -> Dictionary:
		var d := {}
		asas_fechadas.call(d)
		var k := sin(t * PI)
		d[_cam("Raiz")] = Vector3(-k * 0.5, 0, k * 0.4)
		d[_cam("Pescoco")] = Vector3(-k * 0.5, 0, 0)
		return d)
	_amostrar(lib, "morder", 0.5, false, 9, func(t: float) -> Dictionary:
		var d := {}
		asas_fechadas.call(d)
		var prep := clampf(t / 0.4, 0.0, 1.0)
		var bote := clampf((t - 0.4) / 0.2, 0.0, 1.0) * (1.0 - clampf((t - 0.7) / 0.3, 0.0, 1.0))
		d[_cam("Tronco")] = Vector3(prep * 0.08 - bote * 0.12, 0, 0)
		d[_cam("Pescoco")] = Vector3(-prep * 0.35 + bote * 0.75, 0, 0)
		d[_cam("Raiz", "position")] = Vector3(0, 0, -prep * 0.05 + bote * comprimento * 0.12)
		d[_cam("Boca")] = Vector3(prep * 0.6 * (1.0 - bote) , 0, 0)
		if ave:
			d[_cam("Tronco")] = Vector3(bote * 0.5, 0, 0)
		return d)
	_amostrar(lib, "investir", 0.6, false, 9, func(t: float) -> Dictionary:
		var d := {}
		asas_fechadas.call(d)
		var prep := clampf(t / 0.45, 0.0, 1.0)
		var bote := clampf((t - 0.45) / 0.2, 0.0, 1.0) * (1.0 - clampf((t - 0.75) / 0.25, 0.0, 1.0))
		d[_cam("Pescoco")] = Vector3(prep * 0.6 - bote * 0.3, 0, 0)
		d[_cam("Cabeca")] = Vector3(prep * 0.3, 0, 0)
		d[_cam("Raiz", "position")] = Vector3(0, 0, -prep * 0.12 + bote * comprimento * 0.25)
		d[_cam("PernaTE")] = Vector3(prep * 0.3, 0, 0)
		d[_cam("PernaTD")] = Vector3(prep * 0.3, 0, 0)
		return d)
	_amostrar(lib, "patada", 0.7, false, 10, func(t: float) -> Dictionary:
		var d := {}
		asas_fechadas.call(d)
		var sobe := sin(clampf(t / 0.7, 0.0, 1.0) * PI)
		var bate := clampf((t - 0.45) / 0.2, 0.0, 1.0)
		d[_cam("Tronco")] = Vector3(-sobe * 0.55, 0, 0)
		d[_cam("Raiz", "position")] = Vector3(0, sobe * pl * 0.5, bate * comprimento * 0.15)
		d[_cam("PernaFE")] = Vector3(-sobe * 1.6 + bate * 1.4, 0, 0)
		d[_cam("PernaFD")] = Vector3(-sobe * 1.2 + bate * 1.0, 0, 0)
		d[_cam("PernaTE")] = Vector3(sobe * 0.5, 0, 0)
		d[_cam("PernaTD")] = Vector3(sobe * 0.5, 0, 0)
		d[_cam("Boca")] = Vector3(sobe * 0.5, 0, 0)
		return d)
	_amostrar(lib, "rugir", 1.0, false, 9, func(t: float) -> Dictionary:
		var d := {}
		asas_fechadas.call(d)
		var k := sin(t * PI)
		d[_cam("Pescoco")] = Vector3(-k * 0.35, 0, 0)
		d[_cam("Boca")] = Vector3(k * 0.7, 0, 0)
		d[_cam("Tronco")] = Vector3(-k * 0.08, 0, 0)
		if tem_asas:
			d[_cam("AsaE")] = Vector3(0, 1.35 - k * 1.0, k * 0.6)
			d[_cam("AsaD")] = Vector3(0, -1.35 + k * 1.0, -k * 0.6)
		return d)
	_amostrar(lib, "defender", 1.2, true, 7, func(t: float) -> Dictionary:
		var d := {}
		asas_fechadas.call(d)
		d[_cam("Pescoco")] = Vector3(0.3, 0, 0)
		d[_cam("Raiz", "position")] = Vector3(0, -pl * 0.12, -0.03)
		d[_cam("Boca")] = Vector3(0.3 + sin(t * TAU) * 0.1, 0, 0)
		return d)
	# pulo e esquiva
	_amostrar(lib, "pular_inicio", 0.25, false, 5, func(t: float) -> Dictionary:
		var d := {}
		asas_fechadas.call(d)
		d[_cam("Raiz", "position")] = Vector3(0, -sin(t * PI) * pl * 0.15, 0)
		d[_cam("Tronco")] = Vector3(-t * 0.2, 0, 0)
		return d)
	_amostrar(lib, "no_ar", 1.0, true, 5, func(_t: float) -> Dictionary:
		var d := {}
		asas_fechadas.call(d)
		for nome: String in ["PernaFE", "PernaFD"]:
			d[_cam(nome)] = Vector3(-0.6, 0, 0)
		for nome2: String in ["PernaTE", "PernaTD"]:
			d[_cam(nome2)] = Vector3(0.6, 0, 0)
		return d)
	_amostrar(lib, "aterrissar", 0.3, false, 5, func(t: float) -> Dictionary:
		var d := {}
		asas_fechadas.call(d)
		d[_cam("Raiz", "position")] = Vector3(0, -sin(t * PI) * pl * 0.2, 0)
		return d)
	_amostrar(lib, "rolar", 0.5, false, 7, func(t: float) -> Dictionary:
		var d := {}
		asas_fechadas.call(d)
		var k := sin(t * PI)
		d[_cam("Raiz", "position")] = Vector3(0, k * pl * 0.35, 0)
		_pernas(d, fases_galope, 0.6, 0.8, t)
		return d)
	# água
	_amostrar(lib, "nadar", 1.0, true, 13, func(t: float) -> Dictionary:
		var d := {}
		asas_fechadas.call(d)
		_pernas(d, fases_trote, 0.6, 0.9, t)
		d[_cam("Pescoco")] = Vector3(-0.35, 0, 0)
		return d)
	_amostrar(lib, "boiar", 2.0, true, 9, func(t: float) -> Dictionary:
		var d := {}
		asas_fechadas.call(d)
		_pernas(d, fases_trote, 0.2, 0.4, t)
		d[_cam("Pescoco")] = Vector3(-0.35, 0, 0)
		return d)
	# voo
	if tem_asas:
		_amostrar(lib, "voar", 0.7, true, 13, func(t: float) -> Dictionary:
			var d := {}
			var bat := sin(t * TAU)
			d[_cam("AsaE")] = Vector3(0, 0, -bat * 0.75)
			d[_cam("AsaD")] = Vector3(0, 0, bat * 0.75)
			d[_cam("AsaEP")] = Vector3(0, 0, -bat * 0.35)
			d[_cam("AsaDP")] = Vector3(0, 0, bat * 0.35)
			d[_cam("Raiz", "position")] = Vector3(0, -bat * 0.05, 0)
			d[_cam("Tronco")] = Vector3(inclinacao, 0, 0)
			_pernas_no_voo(d)
			d[_cam("Pescoco")] = Vector3(-0.3, 0, 0)
			return d)
		_amostrar(lib, "planar", 3.0, true, 9, func(t: float) -> Dictionary:
			var d := {}
			var bal := sin(t * TAU)
			d[_cam("AsaE")] = Vector3(0, 0, -0.12 + bal * 0.05)
			d[_cam("AsaD")] = Vector3(0, 0, 0.12 - bal * 0.05)
			d[_cam("Raiz")] = Vector3(0, 0, bal * 0.08)
			d[_cam("Tronco")] = Vector3(inclinacao, 0, 0)
			_pernas_no_voo(d)
			d[_cam("Pescoco")] = Vector3(-0.3, sin(t * TAU) * 0.2, 0)
			return d)
	return lib


# ------------------------------------------------------------ interface do Corpo

func tocar(nome: String, mistura := -1.0, velocidade := 1.0, reiniciar := false) -> void:
	if not anim.has_animation(nome):
		nome = str(ALIAS.get(nome, "parado"))
		if not anim.has_animation(nome):
			nome = "parado"
	super.tocar(nome, mistura, velocidade, reiniciar)


func anexar(osso: String, no: Node3D) -> BoneAttachment3D:
	var p: Node3D = pivos.get("Cabeca") if osso.to_lower().contains("head") or osso.to_lower().contains("hand") else pivos.get("Tronco")
	if p:
		p.add_child(no)
	return null


func posicao_osso(osso: String) -> Vector3:
	var p: Node3D = pivos.get("Cabeca") if osso.to_lower().contains("head") or osso.to_lower().contains("hand") else pivos.get("Tronco")
	return p.global_position if p else global_position + Vector3(0, altura_total * 0.6, 0)


## Onde senta quem monta.
func assento() -> Vector3:
	var t: Node3D = pivos["Tronco"]
	var tr := _v("tronco", [1.0, 0.5, 0.5])
	return t.global_transform * Vector3(0, float(tr[2]) * 0.5, float(tr[0]) * 0.05)
