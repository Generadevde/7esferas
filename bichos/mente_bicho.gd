class_name MenteBicho
extends Node
## O que um bicho quer agora, pelo comportamento da espécie (sem código por
## espécie): fugir de quem assusta, pastar e vagar perto do lugar dele, ficar
## com o bando, dormir de noite (ou caçar, se for noturno), caçar presas
## quando tem fome, defender o território, seguir o dono e obedecer.
## A luta é do ControleIA (o mesmo das pessoas); aqui só se decide com quem.

const RAIO_BANDO := 7.0

var bicho: Bicho
var ia: ControleIA
var acao := "vagar"
var motivo := ""
var lar := Vector3.ZERO          # centro de onde ele vive
var raio_lar := 18.0
var lider: Bicho = null          # quem o bando segue (null = ele mesmo lidera)
var perigo: Pessoa = null
var presa: Pessoa = null
var destino := Vector3.ZERO
var _t := 0.0
var _t_acao := 0.0
var _t_pasto := 0.0
var _min_antes := -1.0
var _rng := RandomNumberGenerator.new()
var _agua := Vector3.INF          # beira de água conhecida (para beber)
var _t_agua := 0.0
## Sede abaixo disto: vai beber (bicho de água não precisa).
const SEDE_BEBER := 35.0


func _init(b: Bicho) -> void:
	bicho = b
	name = "MenteBicho"
	_rng.randomize()


func _ready() -> void:
	ia = bicho.get_node_or_null("ControleIA") as ControleIA
	if lar == Vector3.ZERO:
		lar = bicho.global_position
	destino = bicho.global_position
	_t = _rng.randf_range(0.0, 0.6)   # cada um decide num quadro diferente


func c(chave: String, padrao: Variant) -> Variant:
	return bicho.comp.get(chave, padrao)


# ------------------------------------------------------------ quem enfrentar

## Chamado pelo ControleIA: luta com este (true) ou foge/ignora (false)?
func vai_lutar(o: Pessoa) -> bool:
	if o == presa:
		return true
	var dn := bicho.dono_id()
	if dn != "" and str(o.ficha.get("id", "")) == dn:
		return false
	var medo := float(c("medo", 0.5))
	var agress := float(c("agressividade", 0.0))
	var forca_dele := Mente.pontos_combate(o)
	var minha := Mente.pontos_combate(bicho)
	if o == bicho.ultimo_agressor:
		return medo < 0.55 or forca_dele < minha * 0.6
	# cão de guarda defende o dono
	if bool(c("guarda", false)) and dn != "":
		var dono := MarcasPessoa.achar_pessoa(dn)
		if dono and Relacoes._hostil_base(o, dono) and o.global_position.distance_to(dono.global_position) < 15.0:
			return true
	return agress >= 0.35 and forca_dele < minha * 2.5


func _assusta(o: Pessoa) -> bool:
	if o == bicho or not o.viva() or o.estado == "caido":
		return false
	if o.eh_bicho():
		var ob := o as Bicho
		if ob.especie.get("id", "") == bicho.especie.get("id", ""):
			return false
		# predador que caça a minha espécie
		var presas: Array = ob.comp.get("presas", [])
		return presas.has(str(bicho.especie.get("id", "")))
	if bicho.conhece(o) or bool(bicho.ficha.get("manso", false)):
		return false
	return float(c("medo", 0.5)) >= 0.3


# ------------------------------------------------------------ ciclo

var _lod_acc := 0.0
var _lod_k := 0


func _process(delta: float) -> void:
	var _perfil_t := Perfil.t0()
	_process_medido(delta)
	Perfil.soma("mentes_bichos", _perfil_t)


func _process_medido(delta: float) -> void:
	if bicho == null or not bicho.viva() or bicho.estado in ["caido", "morto"]:
		return
	if bicho.detalhe > 0:
		_lod_acc += delta
		_lod_k += 1
		if _lod_k % (bicho.detalhe * 2) != 0:
			return
		delta = _lod_acc
		_lod_acc = 0.0
	_fome_e_producao()
	if bicho.cavaleiro != null:
		bicho.pose = ""
		if ia:
			ia.ativo = false
		return
	if ia:
		ia.ativo = true
	var lutando := ia != null and ia.alvo != null and is_instance_valid(ia.alvo)
	_t -= delta
	if _t <= 0.0:
		_t = _rng.randf_range(0.4, 0.8)
		_decidir()
	if lutando and acao != "fugir":
		bicho.pose = ""
		if bicho.voando and ia.alvo.global_position.distance_to(bicho.global_position) < 6.0:
			bicho.altura_voo = 0.0
		return
	_executar(delta)


func _fome_e_producao() -> void:
	if _min_antes < 0.0:
		_min_antes = Relogio.minutos
		return
	var dm := clampf(Relogio.minutos - _min_antes, 0.0, 600.0)
	_min_antes = Relogio.minutos
	if dm <= 0.0:
		return
	if acao == "pastar" and bicho.pose == "comer":
		bicho.ficha["fome"] = minf(100.0, float(bicho.ficha.get("fome", 50.0)) + dm * 0.5)
	bicho.produzir_sozinho()


func _decidir() -> void:
	var pos := bicho.global_position
	var arvore := bicho.get_tree()
	var fome := float(bicho.ficha.get("fome", 70.0))
	var noite := Relogio.hora() >= 21.0 or Relogio.hora() < 5.5
	var noturno := bool(c("noturno", false))
	# 1. perigo
	perigo = null
	var raio := float(c("raio_medo", 6.0))
	if raio > 0.0 or bicho.ultimo_agressor != null:
		var melhor := raio
		for n: Node in Vizinhanca.perto(bicho, pos, maxf(raio, 14.0) + 0.5):
			var o := n as Pessoa
			var d := o.global_position.distance_to(pos)
			if d > maxf(raio, 14.0):
				continue
			var r := raio * (0.5 if o.querer_andar or o.velocity.length() < 1.0 else 1.0)
			if o == bicho.ultimo_agressor and bicho.em_combate > 0.0 and not vai_lutar(o):
				r = 18.0
			if d < r and d < melhor + (6.0 if o == bicho.ultimo_agressor else 0.0) and _assusta(o) and not vai_lutar(o):
				melhor = d
				perigo = o
	if perigo:
		_mudar("fugir", "medo de %s" % perigo.ficha.get("nome", "?"))
		_avisar_bando()
		return
	# 2. dono e ordens
	var dn := bicho.dono_id()
	if dn != "":
		var dono := MarcasPessoa.achar_pessoa(dn)
		match str(bicho.ficha.get("ordem", "solto")):
			"seguir":
				if dono and dono.viva():
					_mudar("seguir_dono", "segue o dono")
					destino = dono.global_position
					# bicho de guarda avisa quando alguém hostil chega perto do dono
					var visto := TreinoBicho.vigiar(bicho, dono)
					if visto and Time.get_ticks_msec() - int(bicho.get_meta("alertou_em", -99999)) > 15000:
						bicho.set_meta("alertou_em", Time.get_ticks_msec())
						bicho.corpo.tocar("rugir", 0.1, 1.0, true)
						Barramento.emitir("bicho_alerta", {"alvo": str(bicho.ficha.get("id", "")), "quem": Relacoes._id_de(visto), "dono": dn, "posicao": bicho.global_position})
					return
			"esperar":
				_mudar("esperar", "espera")
				return
	# 3. sede: vai até a beira da água e bebe (bicho de água bebe nadando)
	var aquatico := bool(c("nada", false)) or str(bicho.especie.get("tipo", "")) == "peixe"
	if aquatico:
		bicho.beber(100.0)
	elif acao == "beber" or float(bicho.ficha.get("sede", 100.0)) < SEDE_BEBER:
		if acao == "beber" and float(bicho.ficha.get("sede", 100.0)) >= 98.0:
			_mudar("vagar", "bebeu")
			destino = pos
		else:
			var ag := achar_agua(pos)
			if ag != Vector3.INF:
				destino = ag
				_mudar("beber", "sede %.0f" % float(bicho.ficha.get("sede", 100.0)))
				return
	# 4. território: quem chega perto vira inimigo
	var terr := float(c("territorio", 0.0))
	if terr > 0.0:
		var hs: Array = bicho.ficha.get("hostis", [])
		for n2: Node in arvore.get_nodes_in_group("pessoas"):
			var o2 := n2 as Pessoa
			if o2 == bicho or not o2.viva() or (o2.eh_bicho() and (o2 as Bicho).especie.get("id") == bicho.especie.get("id")):
				continue
			var id2 := Relacoes._id_de(o2)
			var d2 := o2.global_position.distance_to(pos)
			if d2 < terr and not hs.has(id2):
				hs.append(id2)
				bicho.corpo.tocar("rugir", 0.1, 1.0, true)
				Sons.tocar_3d("trovao", pos, -18.0, 2.4)
			elif d2 > terr * 2.5 and hs.has(id2) and o2 != bicho.ultimo_agressor:
				hs.erase(id2)
		bicho.ficha["hostis"] = hs
	# 5. caçar
	var presas: Array = c("presas", [])
	var hora_caca := noturno == noite or fome < 30.0
	if presa and (not is_instance_valid(presa) or not presa.viva()):
		if is_instance_valid(presa) and presa.global_position.distance_to(pos) < 20.0:
			_mudar("comer_presa", "come a caça")
			destino = presa.global_position
		_soltar_presa()
	if acao == "comer_presa":
		return
	if not presas.is_empty() and fome < 55.0 and hora_caca and presa == null:
		var melhor2 := float(c("raio_caca", 22.0))
		for n3: Node in Vizinhanca.perto(bicho, pos, melhor2):
			var o3 := n3 as Pessoa
			if o3 == bicho or not o3.viva() or o3.estado == "caido":
				continue
			var tipo := str((o3 as Bicho).especie.get("id", "")) if o3.eh_bicho() else "pessoa"
			if not presas.has(tipo):
				continue
			if tipo == "pessoa" and (fome > 25.0 and not _bando_grande()):
				continue
			if str(o3.ficha.get("id", "")) == dn:
				continue
			var d3 := o3.global_position.distance_to(pos)
			if d3 < melhor2:
				melhor2 = d3
				presa = o3
		if presa:
			var hs2: Array = bicho.ficha.get("hostis", [])
			hs2.append(Relacoes._id_de(presa))
			bicho.ficha["hostis"] = hs2
			_mudar("cacar", "fome")
			if ia:
				ia.alvo = presa
			for m: Bicho in _bando():
				var mb := m.get_node_or_null("MenteBicho") as MenteBicho
				if mb and mb.presa == null and m != bicho:
					mb.presa = presa
					var hm: Array = m.ficha.get("hostis", [])
					hm.append(Relacoes._id_de(presa))
					m.ficha["hostis"] = hm
			return
	if presa:
		return
	# 6. dormir
	if noite and not noturno:
		if pos.distance_to(lar) > raio_lar * 0.6 and acao != "dormir":
			_mudar("voltar", "vai dormir")
			destino = lar
		else:
			_mudar("dormir", "noite")
		return
	# 7. bando: fica perto de quem lidera
	if lider and is_instance_valid(lider) and lider.viva() and lider.global_position.distance_to(pos) > RAIO_BANDO:
		_mudar("bando", "volta para o bando")
		destino = lider.global_position + Vector3(_rng.randf_range(-3, 3), 0, _rng.randf_range(-3, 3))
		return
	# 8. pastar ou vagar
	if acao in ["pastar", "vagar", "esperar_um_pouco"] and _t_acao < _rng.randf_range(6.0, 14.0):
		return
	if bool(c("pasta", false)) and fome < 90.0 and _rng.randf() < 0.65:
		_mudar("pastar", "fome %.0f" % fome)
	elif _rng.randf() < 0.35:
		_mudar("esperar_um_pouco", "descansa")
	else:
		_mudar("vagar", "anda por aí")
		var centro := lider.global_position if lider and is_instance_valid(lider) and lider.viva() else lar
		var ang := _rng.randf() * TAU
		destino = centro + Vector3(cos(ang), 0, sin(ang)) * _rng.randf_range(3.0, raio_lar if lider == null else RAIO_BANDO)
		# bicho de água só vai para onde tem água (fora dela, procura a mais perto)
		if aquatico:
			destino = _destino_na_agua(centro, pos)
		if bool(c("voa", false)) and lider == null and _rng.randf() < 0.6:
			bicho.decolar(float(c("altura_voo", 20.0)) * _rng.randf_range(0.6, 1.2))
			destino = lar + Vector3(cos(ang), 0, sin(ang)) * _rng.randf_range(10.0, 45.0)


func _mudar(a: String, por: String) -> void:
	if a != acao:
		_t_acao = 0.0
	acao = a
	motivo = por


func _soltar_presa() -> void:
	if presa and is_instance_valid(presa):
		(bicho.ficha.get("hostis", []) as Array).erase(Relacoes._id_de(presa))
	presa = null


func _bando() -> Array:
	var g := str(bicho.ficha.get("grupo", ""))
	if g == "":
		return [bicho]
	return bicho.get_tree().get_nodes_in_group("bando_" + g).filter(func(n: Node) -> bool: return (n as Bicho).viva())


func _bando_grande() -> bool:
	return _bando().size() >= 3


func _avisar_bando() -> void:
	for m: Bicho in _bando():
		var mb := m.get_node_or_null("MenteBicho") as MenteBicho
		if mb and mb != self and mb.perigo == null and m.global_position.distance_to(bicho.global_position) < 15.0:
			mb.perigo = perigo
			mb._mudar("fugir", "o bando fugiu")


# ------------------------------------------------------------ execução

func _executar(delta: float) -> void:
	_t_acao += delta
	var pos := bicho.global_position
	bicho.querer_olhar = Vector3.ZERO
	bicho.querer_andar = false
	bicho.querer_correr = false
	match acao:
		"fugir":
			bicho.pose = ""
			if perigo == null or not is_instance_valid(perigo) or perigo.global_position.distance_to(pos) > float(c("raio_medo", 6.0)) * 3.0 + 6.0:
				perigo = null
				_mudar("vagar", "passou o susto")
				destino = pos
				return
			var fuga := pos - perigo.global_position
			fuga.y = 0
			# não foge para dentro d'água funda nem para longe demais de casa
			var para_casa := (lar - pos)
			para_casa.y = 0
			var dir := fuga.normalized()
			if pos.distance_to(lar) > raio_lar * 2.5:
				dir = (dir + para_casa.normalized() * 0.6).normalized()
			bicho.querer_dir = _desviar_agua(dir)
			bicho.querer_correr = true
			if bool(c("voa", false)) and not bicho.voando:
				bicho.decolar(float(c("altura_voo", 20.0)))
		"cacar":
			bicho.pose = ""
			if presa == null or not is_instance_valid(presa):
				_mudar("vagar", "perdeu a caça")
				return
			if bicho.voando:
				var dp := presa.global_position - pos
				dp.y = 0
				bicho.altura_voo = 0.0 if dp.length() < 4.0 else 3.0
				bicho.querer_dir = dp.normalized()
				bicho.querer_correr = true
		"comer_presa":
			if _ir(destino, 0.9 + bicho.distancia_luta(), false):
				bicho.pose = "comer"
				if _t_acao > 8.0:
					bicho.ficha["fome"] = minf(100.0, float(bicho.ficha.get("fome", 50.0)) + 60.0)
					_mudar("vagar", "comeu")
					destino = pos
		"seguir_dono":
			var dono := MarcasPessoa.achar_pessoa(bicho.dono_id())
			if dono == null:
				return
			var d := dono.global_position.distance_to(pos)
			if d > 3.0:
				bicho.pose = ""
				var dd := dono.global_position - pos
				dd.y = 0
				bicho.querer_dir = dd.normalized()
				bicho.querer_correr = d > 8.0
				bicho.querer_andar = d < 5.0
				if d > 60.0 and not bicho.voando:
					# ficou muito para trás: aparece atrás do dono
					var atras := dono.global_position - dono.frente() * 3.0
					if bicho.mundo:
						atras.y = bicho.mundo.altura(atras.x, atras.z) + 0.1
					bicho.global_position = atras
			else:
				bicho.querer_dir = Vector3.ZERO
				bicho.pose = ""
		"esperar", "esperar_um_pouco":
			bicho.querer_dir = Vector3.ZERO
			bicho.pose = ""
		"dormir":
			bicho.querer_dir = Vector3.ZERO
			bicho.pose = "deitado"
			if bicho.voando:
				bicho.altura_voo = 0.0
		"pastar":
			bicho.querer_dir = Vector3.ZERO
			bicho.pose = "comer"
			# dá uns passinhos enquanto pasta
			_t_pasto -= delta
			if _t_pasto <= 0.0:
				_t_pasto = _rng.randf_range(3.0, 7.0)
				var ang := _rng.randf() * TAU
				destino = pos + Vector3(cos(ang), 0, sin(ang)) * 1.2
			if pos.distance_to(destino) > 0.4 and _t_pasto > 2.0:
				bicho.pose = ""
				_ir(destino, 0.3, true)
		"beber":
			var na_beira := bicho.estado == "nadando"
			var m2 := bicho.mundo
			if m2 and not na_beira:
				var aonde := destino - pos
				aonde.y = 0
				var pf := pos + (aonde.normalized() if aonde.length() > 0.1 else bicho.frente()) * 2.0
				na_beira = m2.nivel_agua(pf.x, pf.z) - m2.altura(pf.x, pf.z) > 0.05 and aonde.length() < 4.0
			if na_beira or _ir(destino, 1.2, false):
				bicho.querer_dir = Vector3.ZERO
				bicho.pose = "comer"
				var olhar := destino - pos
				olhar.y = 0
				if olhar.length() > 0.1:
					bicho.querer_olhar = olhar.normalized()
				bicho.beber(delta * 10.0)
			else:
				bicho.pose = ""
		"voltar", "bando", "vagar":
			bicho.pose = ""
			if bicho.voando:
				var dv := destino - pos
				dv.y = 0
				if dv.length() < 4.0:
					bicho.altura_voo = 0.0 if _rng.randf() < 0.5 else bicho.altura_voo
					bicho.querer_dir = Vector3.ZERO
					_mudar("esperar_um_pouco", "pousou")
				else:
					bicho.querer_dir = dv.normalized()
				return
			if _ir(destino, 0.8, acao == "vagar"):
				_mudar("esperar_um_pouco", "chegou")


## Anda até o ponto. Devolve true quando chegou.
func _ir(alvo: Vector3, perto: float, devagar: bool) -> bool:
	var d := alvo - bicho.global_position
	d.y = 0
	if d.length() <= perto:
		bicho.querer_dir = Vector3.ZERO
		return true
	bicho.querer_dir = _desviar_agua(d.normalized())
	bicho.querer_andar = devagar
	if _t_acao > 30.0:
		bicho.querer_dir = Vector3.ZERO
		return true
	return false


## Água perto (até 60 m): a beira em terra, do lado de onde o bicho está.
## Guarda o lugar por um tempo (o bicho lembra onde bebe).
func achar_agua(pos: Vector3) -> Vector3:
	var m := bicho.mundo
	if m == null:
		return Vector3.INF
	if _agua != Vector3.INF and Time.get_ticks_msec() / 1000.0 - _t_agua < 120.0 and _agua.distance_to(pos) < 80.0:
		return _agua
	var melhor := Vector3.INF
	var md := INF
	for i in 16:
		var dir := Vector3(cos(TAU * i / 16.0), 0, sin(TAU * i / 16.0))
		var antes := pos
		var antes2 := pos
		var r := 0.0
		while r < 60.0:
			r += 1.5
			var p := pos + dir * r
			if m.nivel_agua(p.x, p.z) - m.altura(p.x, p.z) > 0.05:
				if r < md:
					md = r
					# um passo antes da beira (barranco não derruba ninguém na água)
					melhor = antes2 if r > 3.0 else antes
				break
			antes2 = antes
			antes = p
	if melhor != Vector3.INF:
		melhor.y = m.altura(melhor.x, melhor.z)
		_agua = melhor
		_t_agua = Time.get_ticks_msec() / 1000.0
	return melhor


## Para onde nadar: um ponto com água funda perto do centro (ou o mais perto de onde está).
func _destino_na_agua(centro: Vector3, pos: Vector3) -> Vector3:
	var m := bicho.mundo
	if m == null:
		return centro
	for i in 10:
		var ang := _rng.randf() * TAU
		var p := centro + Vector3(cos(ang), 0, sin(ang)) * _rng.randf_range(2.0, raio_lar)
		if m.nivel_agua(p.x, p.z) - m.altura(p.x, p.z) > 0.6:
			return p
	var ag := achar_agua(pos)
	if ag != Vector3.INF:
		# um pouco para dentro da água
		var dentro := ag + (ag - pos).normalized() * 3.0
		return dentro
	return pos


## Não entra em água funda (a não ser que esteja fugindo e não tenha outro jeito).
## Bicho de água faz o contrário: não sai dela.
func _desviar_agua(dir: Vector3) -> Vector3:
	var m := bicho.mundo
	if m == null or bicho.voando:
		return dir
	if bool(c("nada", false)) or str(bicho.especie.get("tipo", "")) == "peixe":
		var na_agua := func(q: Vector3) -> bool: return m.nivel_agua(q.x, q.z) - m.altura(q.x, q.z) > 0.4
		if not na_agua.call(bicho.global_position) or na_agua.call(bicho.global_position + dir * 2.0):
			return dir
		for ang2: float in [0.6, -0.6, 1.2, -1.2, 1.8, -1.8, PI]:
			var d3 := dir.rotated(Vector3.UP, ang2)
			if na_agua.call(bicho.global_position + d3 * 2.0):
				return d3
		return Vector3.ZERO
	var p := bicho.global_position + dir * 2.5
	if m.nivel_agua(p.x, p.z) - m.altura(p.x, p.z) < bicho.fundo_nado() * 0.8:
		return dir
	for ang: float in [0.6, -0.6, 1.2, -1.2, 1.8, -1.8]:
		var d2 := dir.rotated(Vector3.UP, ang)
		var p2 := bicho.global_position + d2 * 2.5
		if m.nivel_agua(p2.x, p2.z) - m.altura(p2.x, p2.z) < bicho.fundo_nado() * 0.8:
			return d2
	return dir


func _liberar() -> void:
	_soltar_presa()
