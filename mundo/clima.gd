class_name Clima
extends Node3D
## Tempo do mundo: limpo, nublado, chuva, tempestade, neve e neblina.
## O tempo é sorteado pelas chances do bioma onde a câmera está (a região
## pode fixar um tempo, e o mundo todo também, em Projeto.info.clima.fixo).
## Muda aos poucos: céu, névoa, chão molhado, neve que acumula e derrete,
## vento nas plantas, chuva e flocos em volta da câmera, relâmpagos.
## As estações (do calendário) esfriam ou esquentam e secam o capim.

const TIPOS := ["limpo", "nublado", "chuva", "tempestade", "neve", "neblina"]
const NOMES := {"limpo": "Céu limpo", "nublado": "Nublado", "chuva": "Chuva", "tempestade": "Tempestade", "neve": "Neve", "neblina": "Neblina"}
const NUVENS := {"limpo": 0.0, "nublado": 0.65, "chuva": 0.85, "tempestade": 1.0, "neve": 0.8, "neblina": 0.5}
const NEVOA := {"limpo": 0.0, "nublado": 0.3, "chuva": 1.2, "tempestade": 2.0, "neve": 2.0, "neblina": 6.0}
## Primavera, verão, outono, inverno (se o calendário tiver 4 estações).
const ESTACAO_CALOR := [0.0, 0.08, -0.03, -0.16]
const ESTACAO_SECA := [0.0, 0.55, 0.35, 0.1]

var mundo: Mundo
var tipo := "limpo"
var intensidade := 0.0
var molhado := 0.0
var neve_chao := 0.0
var previa := ""            # o editor força um tempo para ver como fica
var _alvo_int := 0.0
var _resta := 0.0           # minutos de jogo até sortear de novo
var _min_antes := -1.0
var _rng := RandomNumberGenerator.new()
var _chuva: CPUParticles3D
var _flocos: CPUParticles3D
var _t_raio := 8.0
var _t_trovao := -1.0
var _t_olhar := 0.0
var _fixo := ""
var _bioma: Dictionary = {}
var _calor := 0.5


func _init() -> void:
	name = "Clima"
	_rng.randomize()


func _ready() -> void:
	_chuva = _particulas(1800, 0.9, Vector2(0.015, 0.6), Color(0.75, 0.82, 0.95, 0.3), Vector3(0, -24, 0), 22.0)
	_flocos = _particulas(1400, 7.0, Vector2(0.09, 0.09), Color(1, 1, 1, 0.85), Vector3(0, -1.1, 0), 1.0)
	_flocos.spread = 30.0
	_flocos.damping_min = 0.5
	_flocos.damping_max = 1.0


func _particulas(qtd: int, vida: float, tam: Vector2, cor: Color, grav: Vector3, vel: float) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.amount = qtd
	p.lifetime = vida
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(28, 1, 28)
	p.direction = Vector3.DOWN
	p.spread = 4.0
	p.gravity = grav
	p.initial_velocity_min = vel * 0.8
	p.initial_velocity_max = vel
	p.local_coords = false
	p.emitting = false
	var q := QuadMesh.new()
	q.size = tam
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = cor
	m.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y if tam.y > tam.x * 2.0 else BaseMaterial3D.BILLBOARD_ENABLED
	m.disable_fog = true
	q.material = m
	p.mesh = q
	p.visibility_aabb = AABB(Vector3(-40, -40, -40), Vector3(80, 80, 80))
	add_child(p)
	return p


## O editor (ou um evento) força um tempo agora.
func forcar(t: String, quanto := 1.0) -> void:
	tipo = t
	_alvo_int = 0.0 if t == "limpo" else quanto
	_resta = 240.0


## Temperatura do lugar com a estação.
func calor_em(x: float, z: float) -> float:
	var c := mundo.dados.clima_em(x, z).x
	var ests: Array = Relogio.calendario.get("estacoes", [])
	if ests.size() == 4:
		c += ESTACAO_CALOR[Relogio.estacao()]
	return c


func _process(delta: float) -> void:
	var _perfil_t := Perfil.t0()
	_process_medido(delta)
	Perfil.soma("clima", _perfil_t)


func _process_medido(delta: float) -> void:
	if mundo == null or mundo.dados == null:
		return
	var cam := get_viewport().get_camera_3d()
	var foco := cam.global_position if cam else Vector3.ZERO
	var dm := 0.0
	if _min_antes >= 0.0:
		dm = clampf(Relogio.minutos - _min_antes, 0.0, 60.0)
	_min_antes = Relogio.minutos
	_t_olhar -= delta
	if _t_olhar <= 0.0:
		_t_olhar = 2.0
		_bioma = mundo.dados.bioma_em(foco.x, foco.z)
		_calor = calor_em(foco.x, foco.z)
		var reg := mundo.regiao_em(foco)
		var fixo_mundo := str((Projeto.info.get("clima", {}) as Dictionary).get("fixo", ""))
		_fixo = previa if previa != "" else (str(reg.get("clima_fixo", "")) if str(reg.get("clima_fixo", "")) != "" else fixo_mundo)
		if _fixo != "" and _fixo != tipo:
			forcar(_fixo, 0.85)
	_resta -= dm
	if _resta <= 0.0 and _fixo == "":
		_sortear()
	intensidade = move_toward(intensidade, _alvo_int, delta * 0.06)
	var mostra := tipo if intensidade > 0.02 or _alvo_int > 0.0 else "limpo"
	var i := intensidade
	# chuva vira neve no frio
	var chovendo := mostra in ["chuva", "tempestade"] and _calor > 0.16
	var nevando := mostra == "neve" or (mostra in ["chuva", "tempestade"] and _calor <= 0.16)
	# céu e névoa
	var base: Dictionary = Projeto.info.get("clima", {})
	mundo.ceu.nublado = lerpf(float(base.get("nublado", 0.0)), maxf(float(base.get("nublado", 0.0)), float(NUVENS.get(mostra, 0.0))), i)
	mundo.ceu.fator_clima = 1.0 + float(NEVOA.get(mostra, 0.0)) * i
	# chão
	molhado = move_toward(molhado, 1.0 if chovendo else 0.0, dm * (0.02 if chovendo else 0.004) * maxf(i, 0.3))
	neve_chao = move_toward(neve_chao, 1.0 if nevando else 0.0, dm * (0.006 if nevando else (0.004 if _calor > 0.2 else 0.0)))
	var mt := mundo.terreno.material
	mt.set_shader_parameter("molhado", molhado * 0.8)
	mt.set_shader_parameter("neve_extra", neve_chao)
	var ests: Array = Relogio.calendario.get("estacoes", [])
	var seca := float(ESTACAO_SECA[Relogio.estacao()]) if ests.size() == 4 else 0.0
	mt.set_shader_parameter("estacao_seca", seca)
	# vento nas plantas
	var vento := float((_bioma.get("clima", {}) as Dictionary).get("vento", 0.3)) + (1.5 if mostra == "tempestade" else 0.5 if mostra == "chuva" else 0.0) * i
	mundo.natureza._material.set_shader_parameter("vento", 0.6 + vento)
	mundo.natureza._material.set_shader_parameter("estacao_seca", seca)
	var mc := mundo.capim.material_override as ShaderMaterial
	mc.set_shader_parameter("vento", 0.6 + vento)
	mc.set_shader_parameter("estacao_seca", seca)
	mundo.capim.visible = neve_chao < 0.45 and mundo.capim.densidade > 0.0
	# partículas em volta da câmera
	_chuva.global_position = foco + Vector3(0, 16, 0)
	_flocos.global_position = foco + Vector3(0, 12, 0)
	_chuva.emitting = chovendo and i > 0.05
	_flocos.emitting = nevando and i > 0.05
	# a quantidade não muda sem reiniciar as partículas: a intensidade vai na transparência
	((_chuva.mesh as QuadMesh).material as StandardMaterial3D).albedo_color.a = 0.34 * clampf(i, 0.1, 1.0)
	((_flocos.mesh as QuadMesh).material as StandardMaterial3D).albedo_color.a = 0.9 * clampf(i * 1.3, 0.15, 1.0)
	# relâmpagos
	mundo.ceu.clarao = move_toward(mundo.ceu.clarao, 0.0, delta * 3.0)
	if mostra == "tempestade" and i > 0.5:
		_t_raio -= delta
		if _t_raio <= 0.0:
			_t_raio = _rng.randf_range(7.0, 22.0)
			mundo.ceu.clarao = _rng.randf_range(0.6, 1.0)
			_t_trovao = _rng.randf_range(0.4, 2.2)
	if _t_trovao > 0.0:
		_t_trovao -= delta
		if _t_trovao <= 0.0:
			Sons.tocar("trovao", _rng.randf_range(-6.0, 0.0), _rng.randf_range(0.8, 1.1))


func _sortear() -> void:
	var ch: Dictionary = _bioma.get("clima", {})
	var r := _rng.randf()
	var acc := 0.0
	var novo := ""
	for t: String in ["chuva", "tempestade", "neve", "neblina"]:
		acc += float(ch.get(t, 0.0))
		if r < acc:
			novo = t
			break
	if novo == "":
		novo = "limpo" if _rng.randf() < 0.6 else "nublado"
	if novo == "neve" and _calor > 0.3:
		novo = "chuva"
	tipo = novo
	_alvo_int = 0.0 if novo == "limpo" else _rng.randf_range(0.5, 1.0)
	_resta = _rng.randf_range(60.0, 300.0)


func nome() -> String:
	return str(NOMES.get(tipo if intensidade > 0.05 else "limpo", ""))


func estado() -> Dictionary:
	return {"tipo": tipo, "intensidade": intensidade, "alvo": _alvo_int, "resta": _resta, "molhado": molhado, "neve": neve_chao}


func restaurar(d: Dictionary) -> void:
	tipo = str(d.get("tipo", "limpo"))
	intensidade = float(d.get("intensidade", 0.0))
	_alvo_int = float(d.get("alvo", intensidade))
	_resta = float(d.get("resta", 60.0))
	molhado = float(d.get("molhado", 0.0))
	neve_chao = float(d.get("neve", 0.0))
