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


# ---------------------------------------------------------------- trilha por momento

## Momentos da trilha. As músicas ficam em res://assets/musica/<momento>/ e,
## para pôr as suas, na pasta do mundo: musica/<momento>/ (ogg, mp3 ou wav).
const MOMENTOS := ["menu", "explorar", "vila", "luta", "chefe", "perigo", "vitoria"]
## Silêncio entre uma música e outra (segundos, mínimo e máximo) por momento;
## luta e chefe emendam direto.
const PAUSAS := {"menu": [2.0, 4.0], "explorar": [25.0, 70.0], "vila": [8.0, 25.0], "perigo": [20.0, 50.0],
	"luta": [0.0, 0.0], "chefe": [0.0, 0.0], "vitoria": [0.0, 0.0]}
const TROCA := 2.5

var momento_atual := ""
var faixa_atual := ""
var _tocadores: Array[AudioStreamPlayer] = []
var _qual_t := 0
var _espera := -1.0
var _ultima := {}          # momento -> última faixa (para não repetir)
var _depois_vitoria := ""


## Todas as faixas de um momento (do jogo e da pasta do mundo).
func faixas(m: String) -> Array:
	var r: Array = []
	for raiz: String in ["res://assets/musica/" + m, (Projeto.caminho("musica/" + m) if Projeto.aberto_algum() else "")]:
		if raiz == "" or not DirAccess.dir_exists_absolute(raiz):
			continue
		for arq: String in DirAccess.get_files_at(raiz):
			var a := arq.trim_suffix(".import").trim_suffix(".remap")
			if a.get_extension().to_lower() in ["ogg", "mp3", "wav"] and not r.has(raiz.path_join(a)):
				r.append(raiz.path_join(a))
	r.sort()
	return r


## Muda o momento da trilha (troca suave). Uma faixa de arquivo também vale
## (a música própria de uma região).
func momento(m: String) -> void:
	if m == momento_atual:
		return
	if momento_atual == "vitoria" and _tocando():
		_depois_vitoria = m
		return
	momento_atual = m
	_proxima(true)


func _tocando() -> bool:
	return not _tocadores.is_empty() and _tocadores[_qual_t].playing


func _proxima(trocar_ja: bool) -> void:
	if _tocadores.is_empty():
		for i in 2:
			var p := AudioStreamPlayer.new()
			p.bus = "Musica"
			p.volume_db = -60.0
			add_child(p)
			p.finished.connect(_acabou.bind(p))
			_tocadores.append(p)
	var m := momento_atual
	var lista: Array = [m] if m.get_extension() != "" else faixas(m)
	if m == "" or lista.is_empty():
		_desligar()
		return
	var escolha: String = lista[_rng.randi() % lista.size()]
	if lista.size() > 1:
		while escolha == str(_ultima.get(m, "")):
			escolha = lista[_rng.randi() % lista.size()]
	_ultima[m] = escolha
	var s := _carregar_audio(escolha)
	if s == null:
		_desligar()
		return
	if s is AudioStreamOggVorbis:
		(s as AudioStreamOggVorbis).loop = false
	elif s is AudioStreamMP3:
		(s as AudioStreamMP3).loop = false
	faixa_atual = escolha
	_espera = -1.0
	var velho := _tocadores[_qual_t]
	_qual_t = 1 - _qual_t
	var novo := _tocadores[_qual_t]
	novo.stream = s
	novo.volume_db = -40.0 if trocar_ja else -60.0
	novo.play()
	var tw := create_tween().set_parallel(true)
	tw.tween_property(novo, "volume_db", 0.0, TROCA if trocar_ja else 1.0)
	if velho.playing:
		tw.tween_property(velho, "volume_db", -60.0, TROCA)
		tw.chain().tween_callback(velho.stop)


func _desligar() -> void:
	faixa_atual = ""
	for p: AudioStreamPlayer in _tocadores:
		if p.playing:
			var tw := create_tween()
			tw.tween_property(p, "volume_db", -60.0, TROCA)
			tw.tween_callback(p.stop)


func _acabou(p: AudioStreamPlayer) -> void:
	if p != _tocadores[_qual_t]:
		return
	if momento_atual == "vitoria":
		var volta := _depois_vitoria if _depois_vitoria != "" else "explorar"
		_depois_vitoria = ""
		momento_atual = volta
		_proxima(true)
		return
	var pz: Array = PAUSAS.get(momento_atual, [20.0, 40.0])
	_espera = _rng.randf_range(float(pz[0]), float(pz[1]))
	if _espera <= 0.01:
		_proxima(false)


func _process(delta: float) -> void:
	if _espera > 0.0:
		_espera -= delta
		if _espera <= 0.0:
			_espera = -1.0
			_proxima(false)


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

## Os sons feitos por código (sem arquivo), para preparar na tela de carregar.
const SINTETIZADOS := ["passo", "passo_pedra", "pulo", "queda", "esquiva", "soco", "chute", "acerto", "acerto_forte", "defesa", "aparar", "aparo_perfeito", "chamado", "magia_carga", "magia_lancar", "magia_explosao", "magia_feixe", "clique", "abrir", "fechar", "nivel", "morte", "amb_vento", "amb_folhas", "amb_chuva", "amb_mar", "amb_pantano", "amb_insetos", "passaro", "sapo", "trovao"]


## Faz agora os sons que seriam feitos na primeira vez que tocassem (1.5: o
## primeiro golpe, a primeira magia davam uma travadinha).
func preparar_todos() -> void:
	for n: String in SINTETIZADOS:
		obter(n)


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
		"aparo_perfeito": return _metal(0.7, 1320.0)
		"chamado": return _zumbido(0.8, 300.0, 340.0)
		"magia_carga": return _zumbido(0.9, 220.0, 440.0)
		"magia_lancar": return _zumbido(0.35, 520.0, 260.0)
		"magia_explosao": return _explosao(1.2)
		"magia_feixe": return _zumbido(0.8, 160.0, 180.0, 0.6)
		"clique": return _tom(0.05, 1300.0, 0.25)
		"abrir": return _tom(0.09, 660.0, 0.2, 990.0)
		"fechar": return _tom(0.09, 990.0, 0.2, 660.0)
		"nivel": return _acorde(0.9)
		"morte": return _baque(0.6, 55.0, 1.0, 0.4)
		# ambiente (em laço) e bichos
		"amb_vento": return _laco_ruido(6.0, 380.0, 0.5, 0.35, 0.0)
		"amb_folhas": return _laco_ruido(6.0, 1500.0, 0.16, 0.45, 0.0)
		"amb_chuva": return _laco_ruido(4.0, 3400.0, 0.42, 0.06, 0.0)
		"amb_mar": return _laco_ruido(8.0, 700.0, 0.75, 0.0, 2.0)
		"amb_pantano": return _laco_ruido(6.0, 240.0, 0.32, 0.2, 0.0)
		"amb_insetos": return _insetos(4.0)
		"passaro": return _passaro()
		"sapo": return _sapo()
		"trovao": return _trovao(3.6)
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


## Ruído em laço sem emenda (para vento, chuva, mar). `mod` = quanto o volume
## sobe e desce devagar; `ondas` = quantas ondas de mar cabem no laço.
func _laco_ruido(dur: float, corte: float, vol: float, mod: float, ondas: float) -> AudioStreamWAV:
	var n := int(dur * TAXA)
	var m := int(0.4 * TAXA)
	var a := PackedFloat32Array()
	a.resize(n + m)
	var lp := 0.0
	var lp2 := 0.0
	var k := clampf(corte / TAXA * TAU, 0.0, 1.0)
	for i in n + m:
		var t := float(i) / TAXA
		lp += (_rng.randf_range(-1, 1) - lp) * k
		lp2 += (lp - lp2) * k
		var amp := 1.0 - mod * 0.5 + mod * 0.5 * sin(TAU * t * 2.0 / dur)
		if ondas > 0.0:
			var fase := fposmod(t * ondas / dur, 1.0)
			amp *= 0.25 + 0.75 * pow(sin(PI * fase), 3.0)
		a[i] = lp2 * vol * 4.0 * amp
	for i in m:
		var f := float(i) / m
		a[i] = a[i] * f + a[n + i] * (1.0 - f)
	a.resize(n)
	var w := _wav(a)
	w.loop_mode = AudioStreamWAV.LOOP_FORWARD
	w.loop_begin = 0
	w.loop_end = n
	return w


func _insetos(dur: float) -> AudioStreamWAV:
	var n := int(dur * TAXA)
	var a := PackedFloat32Array()
	a.resize(n)
	for i in n:
		var t := float(i) / TAXA
		var pulso := pow(maxf(0.0, sin(TAU * t * 18.0)), 6.0) * (0.6 + 0.4 * sin(TAU * t * 2.0 / dur))
		a[i] = sin(TAU * 4300.0 * t) * pulso * 0.09 + sin(TAU * 3700.0 * t + 1.0) * pow(maxf(0.0, sin(TAU * t * 11.0 + 2.0)), 8.0) * 0.05
	var w := _wav(a)
	w.loop_mode = AudioStreamWAV.LOOP_FORWARD
	w.loop_end = n
	return w


func _passaro() -> AudioStreamWAV:
	var notas := _rng.randi_range(2, 5)
	var dur := notas * 0.11 + 0.05
	var n := int(dur * TAXA)
	var a := PackedFloat32Array()
	a.resize(n)
	var f0 := _rng.randf_range(2300.0, 3600.0)
	var fase := 0.0
	for i in n:
		var t := float(i) / TAXA
		var nota := int(t / 0.11)
		var tt := fmod(t, 0.11)
		var f := f0 * (1.0 + 0.25 * sin(nota * 2.1)) + 900.0 * sin(tt / 0.11 * PI)
		fase += TAU * f / TAXA
		var env := sin(clampf(tt / 0.09, 0.0, 1.0) * PI) if tt < 0.09 else 0.0
		a[i] = sin(fase) * env * 0.22
	return _wav(a)


func _sapo() -> AudioStreamWAV:
	var dur := 0.35
	var n := int(dur * TAXA)
	var a := PackedFloat32Array()
	a.resize(n)
	var fase := 0.0
	for i in n:
		var t := float(i) / TAXA
		var f := 140.0 + 40.0 * sin(t * 50.0)
		fase += TAU * f / TAXA
		var env := pow(maxf(0.0, sin(t / dur * PI)), 0.6) * (0.6 + 0.4 * signf(sin(TAU * t * 28.0)))
		a[i] = (sin(fase) + 0.4 * sin(fase * 2.0)) * env * 0.3
	return _wav(a)


func _trovao(dur: float) -> AudioStreamWAV:
	var n := int(dur * TAXA)
	var a := PackedFloat32Array()
	a.resize(n)
	var lp := 0.0
	var lp2 := 0.0
	for i in n:
		var t := float(i) / TAXA
		var k := clampf(lerpf(900.0, 90.0, t / dur) / TAXA * TAU, 0.0, 1.0)
		lp += (_rng.randf_range(-1, 1) - lp) * k
		lp2 += (lp - lp2) * k
		var env := (1.0 - exp(-t * 30.0)) * exp(-t * 1.1) * (0.7 + 0.3 * sin(t * 9.0))
		a[i] = lp2 * env * 6.0
	return _wav(a)
