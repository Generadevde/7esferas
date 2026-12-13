class_name PecaChao
extends PecaMagia
## Chão andável: cria uma ponte (rampa reta de quem lança até a mira) ou uma
## escada (degraus até a altura da mira) de verdade, com colisão: gente e
## bichos andam por cima. Dura um tempo e some.


func comecar() -> void:
	var forma := str(p.get("forma", "ponte"))
	var de := inst.no_chao(inst.dono.global_position) if inst.dono else inst.mira
	var para := inst.mira
	var plano := Vector3(para.x - de.x, 0, para.z - de.z)
	var alcance := float(p.get("alcance", 20.0))
	if plano.length() > alcance:
		para = de + plano.normalized() * alcance + Vector3(0, para.y - de.y, 0)
	if plano.length() < 1.0:
		plano = inst.dono.global_transform.basis.z * -1.0 if inst.dono else Vector3.FORWARD
		para = de + plano.normalized() * 6.0
	var corpo := StaticBody3D.new()
	corpo.collision_layer = 1
	corpo.collision_mask = 0
	VisualMagia.raiz().add_child(corpo)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = inst.cor(p).lerp(Color.WHITE, 0.25)
	mat.albedo_color.a = 0.85
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.emission_enabled = true
	mat.emission = inst.cor(p)
	mat.emission_energy_multiplier = 0.6
	var largura := float(p.get("largura", 1.8))
	if forma == "escada":
		var dir := Vector3(para.x - de.x, 0, para.z - de.z).normalized()
		var subir := maxf(para.y - de.y, 0.5)
		var n := clampi(int(ceil(subir / 0.3)), 2, 60)
		var degrau := subir / n
		var fundo := 0.45
		for i in n:
			var c := de + dir * (0.6 + fundo * (i + 0.5)) + Vector3(0, degrau * (i + 0.5), 0)
			_bloco(corpo, mat, c, Vector3(largura, degrau * (i + 1), fundo), dir, Vector3(0, -degrau * i * 0.5, 0))
	else:
		var meio := (de + para) * 0.5
		var comp := de.distance_to(para)
		var dir2 := (para - de).normalized()
		_bloco(corpo, mat, meio, Vector3(largura, 0.25, comp), dir2, Vector3.ZERO)
	acertou = true
	inst.som("defesa", para, 0.0, 0.6)
	VisualMagia.anel_chao(de, 1.5, inst.cor2(p), 0.5, 0.1, 2.0)
	Barramento.emitir("chao_criado", {"origem": InstanciaMagia._id(inst.dono), "forma": forma, "posicao": para})
	var dura := float(p.get("duracao", 30.0))
	corpo.get_tree().create_timer(dura, false).timeout.connect(func() -> void:
		if is_instance_valid(corpo):
			corpo.queue_free())
	acabar({"pos": para, "dir": ctx.get("dir", Vector3.FORWARD), "acertou": true})


## Um bloco com colisão, virado para `dir` (a ponte inclina junto). A forma
## de colisão tem de ser filha direta do corpo.
func _bloco(corpo: StaticBody3D, mat: Material, centro: Vector3, tam: Vector3, dir: Vector3, desloc: Vector3) -> void:
	var xf := Transform3D(Basis(), centro + desloc)
	if dir.length() > 0.01:
		xf.basis = Basis.looking_at(dir.normalized(), Vector3.UP if absf(dir.normalized().y) < 0.95 else Vector3.FORWARD)
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = tam
	mi.mesh = bm
	mi.material_override = mat
	mi.transform = xf
	var cs := CollisionShape3D.new()
	var bx := BoxShape3D.new()
	bx.size = tam
	cs.shape = bx
	cs.transform = xf
	corpo.add_child(mi)
	corpo.add_child(cs)
