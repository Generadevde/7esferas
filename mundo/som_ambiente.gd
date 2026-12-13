class_name SomAmbiente
extends Node
## Som ambiente por bioma e por região (a região pode trocar o som e pôr uma
## música própria). Camadas em laço com troca suave: o som do lugar, a chuva
## e os insetos da noite; e de vez em quando um pássaro (de dia) ou um sapo.

const SONS := {"campo": "amb_vento", "floresta": "amb_folhas", "vento": "amb_vento", "pantano": "amb_pantano", "mar": "amb_mar"}
const VOL := {"campo": -14.0, "floresta": -10.0, "vento": -6.0, "pantano": -9.0, "mar": -5.0}

var mundo: Mundo
var lugar := ""             # som escolhido agora (para a interface e testes)
var _base: Array[AudioStreamPlayer] = []   # dois, para trocar suave
var _qual := 0
var _chuva: AudioStreamPlayer
var _noite: AudioStreamPlayer
var _t := 0.0
var _t_bicho := 4.0
var _rng := RandomNumberGenerator.new()


func _init() -> void:
	name = "SomAmbiente"
	_rng.randomize()


func _ready() -> void:
	for i in 2:
		var p := AudioStreamPlayer.new()
		p.bus = "Ambiente"
		p.volume_db = -60.0
		add_child(p)
		_base.append(p)
	_chuva = _laco("amb_chuva")
	_noite = _laco("amb_insetos")
	# 1.5: os sons de lugar já ficam prontos ao abrir o mundo (feitos na hora
	# davam uma travada ao mudar de bioma)
	for n: Variant in SONS.values():
		Sons.obter(str(n))
	for n2: String in ["passaro", "sapo"]:
		Sons.obter(n2)


func _laco(nome: String) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.bus = "Ambiente"
	p.volume_db = -60.0
	p.stream = Sons.obter(nome)
	add_child(p)
	return p


func _process(delta: float) -> void:
	var _perfil_t := Perfil.t0()
	_process_medido(delta)
	Perfil.soma("som_ambiente", _perfil_t)


func _process_medido(delta: float) -> void:
	if mundo == null or mundo.dados == null:
		return
	_t -= delta
	if _t <= 0.0:
		_t = 1.0
		_olhar()
	var noite := 1.0 - Relogio.claridade()
	var chuva := 0.0
	if mundo.clima and mundo.clima.tipo in ["chuva", "tempestade"]:
		chuva = mundo.clima.intensidade
	_ajustar(_chuva, -60.0 + 54.0 * sqrt(chuva))
	_ajustar(_noite, -60.0 + 44.0 * clampf((noite - 0.4) * 2.0, 0.0, 1.0) * (1.0 - chuva))
	_t_bicho -= delta
	if _t_bicho <= 0.0:
		_t_bicho = _rng.randf_range(3.0, 11.0)
		var cam := get_viewport().get_camera_3d()
		if cam and chuva < 0.3:
			var onde := cam.global_position + Vector3(_rng.randf_range(-25, 25), _rng.randf_range(2, 8), _rng.randf_range(-25, 25))
			if lugar in ["floresta", "campo"] and noite < 0.4:
				Sons.tocar_3d("passaro", onde, -8.0, _rng.randf_range(0.85, 1.2))
			elif lugar == "pantano" and noite > 0.3:
				Sons.tocar_3d("sapo", onde, -6.0, _rng.randf_range(0.85, 1.15))


func _ajustar(p: AudioStreamPlayer, db: float) -> void:
	p.volume_db = move_toward(p.volume_db, db, get_process_delta_time() * 12.0)
	if db > -59.0 and not p.playing:
		p.play()
	elif p.volume_db <= -59.5 and p.playing:
		p.stop()


func _olhar() -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	var pos := cam.global_position
	var reg := mundo.regiao_em(pos)
	var som := str(reg.get("som", ""))
	if som == "":
		som = str(mundo.dados.bioma_em(pos.x, pos.z).get("som", "campo"))
	if pos.y < mundo.dados.nivel_mar + 6.0 and mundo.dados.altura(pos.x, pos.z) < mundo.dados.nivel_mar + 2.0:
		som = "mar"
	# a música (inclusive a da região) é da TrilhaJogo
	if som == lugar:
		_ajustar_tween(_base[_qual], float(VOL.get(som, -12.0)))
		return
	lugar = som
	var velho := _base[_qual]
	_qual = 1 - _qual
	var novo := _base[_qual]
	_ajustar_tween(velho, -60.0)
	if SONS.has(som):
		novo.stream = Sons.obter(SONS[som])
		novo.volume_db = -60.0
		novo.play()
		_ajustar_tween(novo, float(VOL.get(som, -12.0)))


func _ajustar_tween(p: AudioStreamPlayer, db: float) -> void:
	if absf(p.volume_db - db) < 0.5:
		return
	var tw := create_tween()
	tw.tween_property(p, "volume_db", db, 2.0)
	if db <= -59.0:
		tw.tween_callback(p.stop)
