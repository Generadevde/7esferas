class_name Sincronia
extends Node
## Sincronia (regra do criador): duas pessoas da mesma esfera, com afinidade
## entre elas, controlam a frequência das energias e lutam juntas. Os pontos de
## combate dos dois sobem bastante e os ataques ficam sincronizados (quando um
## ataca, o outro ataca o mesmo alvo). Começa pelo diálogo; NPCs também
## sincronizam sozinhos. Não custa nada a mais. Acaba ao encerrar, a mais de
## 30 m por 5 s, desmaio ou morte; quem sobra fica abalado por 30 s.

const AFINIDADE_MINIMA := 60.0
const BONUS := 1.35
const ABALO := 0.8
const ATRIBUTOS := ["forca", "agilidade", "resistencia", "fluxo", "forca_funcional", "defesa"]

static var pares: Array = []     # [Sincronia]

var a: Pessoa
var b: Pessoa
var _longe := 0.0
var _aura: Array = []


static func pode(x: Pessoa, y: Pessoa) -> String:
	if x == null or y == null or x == y or not x.de_pe() or not y.de_pe():
		return "os dois precisam estar de pé"
	if str(x.ficha.get("esfera", "")) != str(y.ficha.get("esfera", "")):
		return "só pessoas da mesma esfera sincronizam"
	if Relacoes.afinidade(x, y) < AFINIDADE_MINIMA or Relacoes.afinidade(y, x) < AFINIDADE_MINIMA:
		return "a afinidade entre os dois ainda é pouca"
	if de(x) or de(y):
		return "um dos dois já está em sincronia"
	if x.global_position.distance_to(y.global_position) > 30.0:
		return "estão longe demais"
	return ""


static func de(p: Pessoa) -> Sincronia:
	for s: Sincronia in pares:
		if is_instance_valid(s) and (s.a == p or s.b == p):
			return s
	return null


static func iniciar(x: Pessoa, y: Pessoa) -> Sincronia:
	if pode(x, y) != "":
		return null
	var s := Sincronia.new()
	s.a = x
	s.b = y
	s.name = "Sincronia"
	x.add_child(s)
	pares.append(s)
	for p: Pessoa in [x, y]:
		for k: String in ATRIBUTOS:
			p.atributos.por_mod("sincronia", k, "multiplicar", BONUS)
		var aura := MeshInstance3D.new()
		var esf := SphereMesh.new()
		esf.radius = 0.75
		esf.height = 2.2
		aura.mesh = esf
		aura.position = Vector3(0, 1.0, 0)
		aura.material_override = VisualMagia.mat_aura(Color(0.55, 0.85, 1.0), 1.1, 2.5)
		p.add_child(aura)
		s._aura.append(aura)
		p.acao_comecou.connect(s._ao_agir)
	Barramento.emitir("sincronia", {"a": Relacoes._id_de(x), "b": Relacoes._id_de(y), "comecou": true, "posicao": x.global_position})
	Cronica.registrar("sincronia", "%s e %s sincronizaram as energias." % [x.ficha.get("nome", ""), y.ficha.get("nome", "")],
		[Relacoes._id_de(x), Relacoes._id_de(y)], x.mundo.nome_lugar(x.global_position) if x.mundo else "", "local")
	return s


## Quando um ataca, o outro vai junto no mesmo alvo.
func _ao_agir(quem: Pessoa, acao: String) -> void:
	var outro := b if quem == a else a
	if not is_instance_valid(outro) or outro.eh_jogador or not outro.pode_agir():
		return
	var ia := outro.get_node_or_null("ControleIA") as ControleIA
	var alvo_q: Node = null
	var iaq := quem.get_node_or_null("ControleIA") as ControleIA
	if iaq and iaq.alvo:
		alvo_q = iaq.alvo
	elif quem.eh_jogador:
		var cam := quem.get_tree().get_first_node_in_group("camera_jogador")
		if cam and cam.has_method("alvo_na_mira"):
			alvo_q = cam.alvo_na_mira()
	if ia and alvo_q is Pessoa and Relacoes.hostil(outro, alvo_q as Pessoa):
		ia.alvo = alvo_q
	if acao in ["soco", "chute"] and ia and ia.alvo and ia.alvo.global_position.distance_to(outro.global_position) < 2.2:
		outro.luta.pedir(acao)


func _process(delta: float) -> void:
	if not is_instance_valid(a) or not is_instance_valid(b):
		encerrar("morte")
		return
	if not a.de_pe() or not b.de_pe():
		encerrar("desmaio")
		return
	if a.global_position.distance_to(b.global_position) > 30.0:
		_longe += delta
		if _longe > 5.0:
			encerrar("distancia")
			return
	else:
		_longe = 0.0
	for au: Variant in _aura:
		if is_instance_valid(au):
			(au as MeshInstance3D).rotation.y += delta


func encerrar(motivo := "encerrou") -> void:
	pares.erase(self)
	for p: Variant in [a, b]:
		if not is_instance_valid(p):
			continue
		var pp := p as Pessoa
		pp.atributos.tirar_mod("sincronia")
		if pp.acao_comecou.is_connected(_ao_agir):
			pp.acao_comecou.disconnect(_ao_agir)
		# quem sobra depois de desmaio ou morte do outro fica abalado
		if motivo in ["morte", "desmaio"] and pp.de_pe():
			for k: String in ["forca", "agilidade", "fluxo"]:
				pp.atributos.por_mod("abalado", k, "multiplicar", ABALO)
			var t := pp.get_tree().create_timer(30.0, false)
			t.timeout.connect(func() -> void:
				if is_instance_valid(pp):
					pp.atributos.tirar_mod("abalado"))
	for au: Variant in _aura:
		if is_instance_valid(au):
			(au as Node).queue_free()
	Barramento.emitir("sincronia", {"a": Relacoes._id_de(a) if is_instance_valid(a) else "", "b": Relacoes._id_de(b) if is_instance_valid(b) else "", "comecou": false, "motivo": motivo})
	queue_free()
