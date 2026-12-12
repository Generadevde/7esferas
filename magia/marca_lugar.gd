class_name MarcaLugar
extends Node3D
## Marca posta num lugar: uma área com runas no chão que dá os modificadores
## da marca a quem está dentro (aliados ou inimigos de quem criou). Gasta a
## energia de quem criou e some quando ele morre ou cancela. Fica salva com o
## mundo (Projeto, coletor "marcas_lugar").

var dados: Dictionary = {}
var _circulo: MeshInstance3D
var _dentro := {}
var _t := 0.0


static func criar(def_magia: Dictionary, p: Dictionary, criador: Node, pos: Vector3) -> MarcaLugar:
	var m := MarcaLugar.new()
	m.dados = {"uid": MarcasPessoa.novo_uid(), "magia": str(def_magia.get("id", "")), "nome": str(def_magia.get("nome", "")),
		"esfera": str(def_magia.get("esfera", "")), "criador": InstanciaMagia._id(criador), "p": p.duplicate(true),
		"restante": float(p.get("duracao", 0.0)), "pos": [pos.x, pos.y, pos.z]}
	return m


func _ready() -> void:
	add_to_group("marcas_lugar")
	var p: Dictionary = dados["p"]
	var pos: Array = dados["pos"]
	global_position = Vector3(float(pos[0]), float(pos[1]), float(pos[2]))
	var cor := Config.cor_esfera(str(dados.get("esfera", "")))
	_circulo = VisualMagia.circulo(cor.lerp(Color.WHITE, 0.25), float(p.get("raio_aliados", 6.0)))
	(_circulo.material_override as ShaderMaterial).set_shader_parameter("giro", 0.15)
	add_child(_circulo)
	_circulo.position.y = 0.06
	Barramento.ouvir("morte", _ao_morte)


func _exit_tree() -> void:
	Barramento.parar("morte", _ao_morte)
	for id: int in _dentro:
		var o: Pessoa = _dentro[id]
		if is_instance_valid(o):
			o.atributos.tirar_mod("lugar_" + str(dados["uid"]))


func _ao_morte(d: Dictionary) -> void:
	if str(d.get("alvo", "")) == str(dados.get("criador", "")):
		desfazer()


func desfazer() -> void:
	if is_instance_valid(_circulo):
		VisualMagia.apagar_circulo(_circulo, 0.5)
	var t := get_tree().create_timer(0.6)
	t.timeout.connect(queue_free)
	set_process(false)


func _process(delta: float) -> void:
	_t -= delta
	if _t > 0.0:
		return
	_t = 0.5
	var p: Dictionary = dados["p"]
	if float(p.get("duracao", 0.0)) > 0.0:
		dados["restante"] = float(dados["restante"]) - 0.5
		if float(dados["restante"]) <= 0.0:
			desfazer()
			return
	var criador := MarcasPessoa.achar_pessoa(str(dados.get("criador", "")))
	var dreno := float(p.get("dreno", 0.0)) / 120.0
	if criador and dreno > 0.0:
		if criador.atributos.energia <= 0.01:
			desfazer()
			return
		criador.atributos.energia = maxf(0.0, criador.atributos.energia - dreno)
	var raio := float(p.get("raio_aliados", 6.0))
	var inimigos := str(p.get("aura_em", "aliados")) == "inimigos"
	var agora := {}
	for n: Node in get_tree().get_nodes_in_group("pessoas"):
		var o := n as Pessoa
		if not o.viva() or Vector2(o.global_position.x - global_position.x, o.global_position.z - global_position.z).length() > raio:
			continue
		var hostil := false
		if criador and o != criador:
			hostil = Relacoes.hostil(criador, o) or Relacoes.hostil(o, criador)
		if hostil != inimigos:
			continue
		agora[o.get_instance_id()] = o
		for k in [1, 2, 3]:
			var atr := str(p.get("atributo%d" % k, ""))
			if atr == "todos":
				for k2: String in MarcasPessoa.TODOS:
					o.atributos.por_mod("lugar_" + str(dados["uid"]), k2, str(p.get("op%d" % k, "multiplicar")), float(p.get("valor%d" % k, 1.0)))
			elif atr != "":
				o.atributos.por_mod("lugar_" + str(dados["uid"]), atr, str(p.get("op%d" % k, "multiplicar")), float(p.get("valor%d" % k, 1.0)))
	for id: int in _dentro:
		if not agora.has(id) and is_instance_valid(_dentro[id]):
			(_dentro[id] as Pessoa).atributos.tirar_mod("lugar_" + str(dados["uid"]))
	_dentro = agora


static func estado_todas() -> Array:
	var r: Array = []
	var t := Engine.get_main_loop() as SceneTree
	for l: Node in t.get_nodes_in_group("marcas_lugar"):
		if not l.is_queued_for_deletion():
			r.append((l as MarcaLugar).dados.duplicate(true))
	return r
