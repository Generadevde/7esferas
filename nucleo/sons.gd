extends Node
## Sons do jogo. Enquanto não houver arquivos de som, os sons básicos são
## sintetizados aqui (passos, golpes, esquiva, magia, interface) e guardados em
## memória. Um arquivo em res://assets/sons/<nome>.ogg|wav tem prioridade.
## Também toca as músicas que o criador põe nos espaços de música.

const TAXA := 22050

var _cache := {}
var _musica: AudioStreamPlayer
var _musica_atual := ""
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_rng.seed = 1234
	for nome in ["Musica", "Efeitos", "Ambiente", "Interface"]:
		if AudioServer.get_bus_index(nome) < 0:
			AudioServer.add_bus()
			var i := AudioServer.bus_count - 1
			AudioServer.set_bus_name(i, nome)
			AudioServer.set_bus_send(i, "Master")
	_musica = AudioStreamPlayer.new()
	_musica.bus = "Musica"
	add_child(_musica)
	aplicar_volumes()
	Config.mudou.connect(aplicar_volumes)


func aplicar_volumes() -> void:
	var a: Dictionary = Config.audio
	AudioServer.set_bus_volume_db(0, linear_to_db(float(a.get("geral", 0.9))))
	for par: Array in [["Musica", "musica"], ["Efeitos", "efeitos"], ["Ambiente", "ambiente"], ["Interface", "efeitos"]]:
		var i := AudioServer.get_bus_index(par[0])
		if i >= 0:
			AudioServer.set_bus_volume_db(i, linear_to_db(maxf(0.0001, float(a.get(par[1], 0.8)))))


func obter(nome: String) -> AudioStream:
	if _cache.has(nome):
		return _cache[nome]
	var s: AudioStream = null
	for ext in ["ogg", "wav", "mp3"]:
		var arq := "res://assets/sons/%s.%s" % [nome, ext]
		if ResourceLoader.exists(arq):
			s = load(arq)
			break
	if s == null:
		s = _sintetizar(nome)
	_cache[nome] = s
	return s


## Toca um som no espaço (3D). `onde` é a posição no mundo.
func tocar_3d(nome: String, onde: Vector3, volume_db := 0.0, tom := 1.0) -> void:
	var s := obter(nome)
	if s == null or get_tree().current_scene == null:
		return
	var p := AudioStreamPlayer3D.new()
	p.stream = s
	p.bus = "Efeitos"
	p.volume_db = volume_db
	p.pitch_scale = tom * _rng.randf_range(0.94, 1.06)
	p.unit_size = 6.0
	p.max_distance = 80.0
	p.attenuation_model = AudioStreamPlayer3D.ATTENUATION_INVERSE_DISTANCE
	get_tree().current_scene.add_child(p)
	p.global_position = onde
	p.finished.connect(p.queue_free)
	p.play()


## Toca um som sem posição (interface).
func tocar(nome: String, volume_db := 0.0, tom := 1.0) -> void:
	var s := obter(nome)
	if s == null:
		return
	var p := AudioStreamPlayer.new()
	p.stream = s
	p.bus = "Interface"
	p.volume_db = volume_db
	p.pitch_scale = tom
	add_child(p)
	p.finished.connect(p.queue_free)
	p.play()


## Música: caminho de arquivo (res:// ou user://) que o criador pôs num espaço.
func musica(caminho: String, fade := 1.5) -> void:
	if caminho == _musica_atual:
		return
	_musica_atual = caminho
	var tw := create_tween()
	tw.tween_property(_musica, "volume_db", -40.0, fade * 0.5)
	tw.tween_callback(func() -> void:
		if caminho == "":
			_musica.stop()
			return
		var s := _carregar_audio(caminho)
		if s == null:
			_musica.stop()
			return
		_musica.stream = s
		_musica.play())
	tw.tween_property(_musica, "volume_db", 0.0, fade * 0.5)


func _carregar_audio(caminho: String) -> AudioStream:
	if caminho.begins_with("res://"):
		return load(caminho) if ResourceLoader.exists(caminho) else null
	if not FileAccess.file_exists(caminho):
		return null
	var ext := caminho.get_extension().to_lower()
	if ext == "ogg":
		return AudioStreamOggVorbis.load_from_file(caminho)
	if ext == "mp3":
		var m := AudioStreamMP3.new()
		m.data = FileAccess.get_file_as_bytes(caminho)
		return m
	if ext == "wav":
		return AudioStreamWAV.load_from_file(caminho)
	return null


# ---------------------------------------------------------------- síntese

func _sintetizar(nome: String) -> AudioStream:
	match nome:
		"passo": return _ruido(0.09, 900.0, 0.55, 0.012)
		"passo_pedra": return _ruido(0.07, 2200.0, 0.5, 0.006)
		"pulo": return _ruido(0.12, 700.0, 0.35, 0.02)
		"queda": return _baque(0.22, 70.0, 0.9)
		"esquiva": return _sopro(0.32, 0.55)
		"soco": return _sopro(0.16, 0.45)
		"chute": return _sopro(0.24, 0.6)
		"acerto": return _baque(0.16, 110.0, 0.85, 0.55)
		"acerto_forte": return _baque(0.28, 75.0, 1.0, 0.7)
		"defesa": return _metal(0.25, 520.0)
		"aparar": return _metal(0.45, 880.0)
		"magia_carga": return _zumbido(0.9, 220.0, 440.0)
		"magia_lancar": return _zumbido(0.35, 520.0, 260.0)
		"magia_explosao": return _explosao(1.2)
		"magia_feixe": return _zumbido(0.8, 160.0, 180.0, 0.6)
		"clique": return _tom(0.05, 1300.0, 0.25)
		"abrir": return _tom(0.09, 660.0, 0.2, 990.0)
		"fechar": return _tom(0.09, 990.0, 0.2, 660.0)
		"nivel": return _acorde(0.9)
		"morte": return _baque(0.6, 55.0, 1.0, 0.4)
	return _tom(0.08, 800.0, 0.2)


func _wav(amostras: PackedFloat32Array) -> AudioStreamWAV:
	var bytes := PackedByteArray()
	bytes.resize(amostras.size() * 2)
	for i in amostras.size():
		var v := int(clampf(amostras[i], -1.0, 1.0) * 32767.0)
		bytes.encode_s16(i * 2, v)
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = TAXA
	w.stereo = false
	w.data = bytes
	return w


func _env(t: float, dur: float, ataque := 0.005) -> float:
	if t < ataque:
		return t / ataque
	return pow(maxf(0.0, 1.0 - (t - ataque) / (dur - ataque)), 2.2)


func _ruido(dur: float, corte: float, vol: float, ataque := 0.004) -> AudioStreamWAV:
	var n := int(dur * TAXA)
	var a := PackedFloat32Array()
	a.resize(n)
	var lp := 0.0
	var k := clampf(corte / TAXA * TAU, 0.0, 1.0)
	for i in n:
		var t := float(i) / TAXA
		lp += (_rng.randf_range(-1, 1) - lp) * k
		a[i] = lp * vol * 3.0 * _env(t, dur, ataque)
	return _wav(a)


func _sopro(dur: float, vol: float) -> AudioStreamWAV:
	var n := int(dur * TAXA)
	var a := PackedFloat32Array()
	a.resize(n)
	var lp := 0.0
	for i in n:
		var t := float(i) / TAXA
		var f := lerpf(400.0, 2600.0, sin(t / dur * PI))
		var k := clampf(f / TAXA * TAU, 0.0, 1.0)
		lp += (_rng.randf_range(-1, 1) - lp) * k
		a[i] = lp * vol * 2.5 * sin(t / dur * PI)
	return _wav(a)


func _baque(dur: float, freq: float, vol: float, ruido := 0.4) -> AudioStreamWAV:
	var n := int(dur * TAXA)
	var a := PackedFloat32Array()
	a.resize(n)
	var fase := 0.0
	var lp := 0.0
	for i in n:
		var t := float(i) / TAXA
		var f := freq * (1.0 + 2.5 * exp(-t * 40.0))
		fase += f / TAXA * TAU
		lp += (_rng.randf_range(-1, 1) - lp) * 0.25
		var s := sin(fase) * (1.0 - ruido) + lp * ruido * 2.0 * exp(-t * 30.0)
		a[i] = s * vol * _env(t, dur, 0.002)
	return _wav(a)


func _metal(dur: float, freq: float) -> AudioStreamWAV:
	var n := int(dur * TAXA)
	var a := PackedFloat32Array()
	a.resize(n)
	for i in n:
		var t := float(i) / TAXA
		var s := sin(t * freq * TAU) + 0.6 * sin(t * freq * 2.76 * TAU) + 0.4 * sin(t * freq * 5.4 * TAU)
		s += _rng.randf_range(-1, 1) * exp(-t * 80.0)
		a[i] = s * 0.28 * exp(-t * 9.0) * _env(t, dur, 0.001)
	return _wav(a)


func _zumbido(dur: float, f0: float, f1: float, vol := 0.45) -> AudioStreamWAV:
	var n := int(dur * TAXA)
	var a := PackedFloat32Array()
	a.resize(n)
	var fase := 0.0
	var fase2 := 0.0
	for i in n:
		var t := float(i) / TAXA
		var f := lerpf(f0, f1, t / dur)
		fase += f / TAXA * TAU
		fase2 += f * 1.503 / TAXA * TAU
		var s := sin(fase) * 0.6 + sin(fase2) * 0.3 + sin(fase * 3.0) * 0.1
		s *= 0.7 + 0.3 * sin(t * 30.0)
		a[i] = s * vol * sin(clampf(t / dur, 0.0, 1.0) * PI)
	return _wav(a)


func _explosao(dur: float) -> AudioStreamWAV:
	var n := int(dur * TAXA)
	var a := PackedFloat32Array()
	a.resize(n)
	var lp := 0.0
	var lp2 := 0.0
	var fase := 0.0
	for i in n:
		var t := float(i) / TAXA
		lp += (_rng.randf_range(-1, 1) - lp) * lerpf(0.6, 0.04, minf(1.0, t * 3.0))
		lp2 += (lp - lp2) * 0.3
		fase += (60.0 + 140.0 * exp(-t * 8.0)) / TAXA * TAU
		var s := lp2 * 2.2 + sin(fase) * 0.7 * exp(-t * 3.0)
		a[i] = s * _env(t, dur, 0.003)
	return _wav(a)


func _tom(dur: float, f0: float, vol: float, f1 := -1.0) -> AudioStreamWAV:
	if f1 < 0:
		f1 = f0
	var n := int(dur * TAXA)
	var a := PackedFloat32Array()
	a.resize(n)
	var fase := 0.0
	for i in n:
		var t := float(i) / TAXA
		fase += lerpf(f0, f1, t / dur) / TAXA * TAU
		a[i] = sin(fase) * vol * _env(t, dur, 0.003)
	return _wav(a)


func _acorde(dur: float) -> AudioStreamWAV:
	var n := int(dur * TAXA)
	var a := PackedFloat32Array()
	a.resize(n)
	var notas := [523.25, 659.25, 783.99, 1046.5]
	for i in n:
		var t := float(i) / TAXA
		var s := 0.0
		for k in notas.size():
			var ini := k * 0.08
			if t > ini:
				s += sin((t - ini) * float(notas[k]) * TAU) * exp(-(t - ini) * 3.0)
		a[i] = s * 0.18
	return _wav(a)
