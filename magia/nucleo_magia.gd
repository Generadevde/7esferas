class_name NucleoMagia
extends Node3D
## O "corpo" visível de uma magia: núcleo com o material do preset, aura que
## brilha por cima, luz e faíscas em volta. Condensar faz crescer, Lançar
## carrega, Explodir desfaz.

var malha: MeshInstance3D
var aura: MeshInstance3D
var luz: OmniLight3D
var faiscas: CPUParticles3D
var sugar: CPUParticles3D
var mat: ShaderMaterial
var mat_aura: ShaderMaterial
var cor := Color.RED
var cor2 := Color.WHITE
var tamanho := 0.5:
	set(v):
		tamanho = maxf(v, 0.01)
		_aplicar_tamanho()
var forma := "esfera"
var girar := Vector3(0.0, 1.5, 0.0)


static func criar(preset: String, forma_n: String, c: Color, c2: Color, brilho := 1.0, tam := 0.5) -> NucleoMagia:
	var n := NucleoMagia.new()
	n.forma = forma_n
	n.cor = c
	n.cor2 = c2
	n.malha = MeshInstance3D.new()
	n.malha.mesh = VisualMagia.malha(forma_n)
	n.mat = VisualMagia.mat_nucleo(preset, c, c2, brilho)
	n.malha.material_override = n.mat
	n.malha.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.add_child(n.malha)
	n.aura = MeshInstance3D.new()
	n.aura.mesh = VisualMagia.malha("esfera")
	n.mat_aura = VisualMagia.mat_aura(c.lerp(c2, 0.25), 0.7, 2.6)
	n.mat_aura.set_shader_parameter("dentro", 0.0)
	n.aura.material_override = n.mat_aura
	n.aura.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.add_child(n.aura)
	n.luz = VisualMagia.luz(c, 2.5 * brilho, 4.0)
	n.add_child(n.luz)
	n.faiscas = VisualMagia.particulas(16, 0.6, 0.09, c2.lerp(Color.WHITE, 0.5), Color(c, 0))
	n.faiscas.direction = Vector3.UP
	n.faiscas.spread = 180.0
	n.faiscas.initial_velocity_min = 0.6
	n.faiscas.initial_velocity_max = 1.6
	n.faiscas.gravity = Vector3.ZERO
	n.faiscas.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	n.add_child(n.faiscas)
	n.tamanho = tam
	return n


## Uma fase a mais da carga: brilha mais, puxa para a cor da borda e solta mais faíscas.
func reforcar(fracao: float) -> void:
	if mat:
		mat.set_shader_parameter("brilho", float(mat.get_shader_parameter("brilho")) * 1.25)
		mat.set_shader_parameter("cor", cor.lerp(cor2, clampf(fracao, 0.0, 1.0) * 0.45))
	if luz:
		luz.light_energy *= 1.3
		luz.omni_range *= 1.15
	if faiscas:
		faiscas.amount = mini(64, faiscas.amount + 8)
		faiscas.initial_velocity_max *= 1.2


func _aplicar_tamanho() -> void:
	if malha == null:
		return
	var esc := tamanho * (1.6 if forma == "anel" else 1.0)
	malha.scale = Vector3.ONE * esc
	aura.scale = Vector3.ONE * tamanho * 1.45
	luz.omni_range = 2.0 + tamanho * 6.0
	faiscas.emission_sphere_radius = tamanho * 0.6
	faiscas.scale_amount_min = clampf(tamanho, 0.4, 3.0)
	faiscas.scale_amount_max = clampf(tamanho * 1.5, 0.6, 4.0)


## Partículas sendo puxadas para o núcleo (enquanto condensa).
func sugar_energia(raio: float, ligar: bool) -> void:
	if ligar and sugar == null:
		sugar = VisualMagia.particulas(40, 0.7, 0.1, Color(cor2, 0.0), cor2.lerp(Color.WHITE, 0.5))
		sugar.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE_SURFACE
		sugar.emission_sphere_radius = raio
		sugar.gravity = Vector3.ZERO
		sugar.radial_accel_min = -raio * 6.0
		sugar.radial_accel_max = -raio * 4.0
		sugar.local_coords = true
		add_child(sugar)
	if sugar:
		sugar.emitting = ligar


func _process(delta: float) -> void:
	if malha:
		malha.rotation += girar * delta
	if luz:
		luz.light_energy *= 1.0 + sin(Time.get_ticks_msec() * 0.02) * 0.01


## Some se desfazendo (dissolve) e se apaga.
func desfazer(dur := 0.35) -> void:
	if not is_inside_tree():
		queue_free()
		return
	set_process(false)
	if faiscas:
		faiscas.emitting = false
	if sugar:
		sugar.emitting = false
	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_method(func(v: float) -> void: mat.set_shader_parameter("dissolve", v), 0.0, 1.0, dur)
	tw.tween_method(func(v: float) -> void: mat_aura.set_shader_parameter("intensidade", v), 0.7, 0.0, dur)
	tw.tween_property(luz, "light_energy", 0.0, dur)
	tw.chain().tween_callback(queue_free)
