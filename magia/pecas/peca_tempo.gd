class_name PecaTempo
extends PecaMagia
## Tempo: muda o relógio local de quem está na área (e dos projéteis):
## 0 congela, menos de 1 desacelera, mais de 1 acelera. Também pode guardar
## o estado de quem lança (vida e lugar) e voltar a ele no fim.

## Zonas de tempo ativas (os projéteis consultam): {"inst", "centro", "raio", "fator", "quem"}
static var zonas: Array = []

var zona: Dictionary
var centro: Vector3
var _pegos := {}
var _esfera: MeshInstance3D
var _mat: ShaderMaterial
var _gravado: Dictionary = {}


static func fator_em(pos: Vector3, inst_projetil: InstanciaMagia) -> float:
	var f := 1.0
	for z: Dictionary in zonas:
		if z["inst"] == inst_projetil or not bool(z.get("projeteis", true)):
			continue
		if (z["centro"] as Vector3).distance_to(pos) <= float(z["raio"]):
			f = minf(f, float(z["fator"])) if float(z["fator"]) < 1.0 else maxf(f, float(z["fator"]))
	return f


func comecar() -> void:
	var quem := str(p.get("quem", "inimigos"))
	var o := inst.origem(p, ctx)
	centro = inst.dono.global_position + Vector3(0, 1.0, 0) if quem == "si" else o["pos"]
	var raio := inst.raio_efetivo(float(p.get("raio", 6.0))) if quem != "si" else 1.2
	zona = {"inst": inst, "centro": centro, "raio": raio, "fator": float(p.get("fator", 0.2)), "projeteis": bool(p.get("projeteis", true))}
	if quem != "si":
		zonas.append(zona)
	if bool(p.get("gravar", false)) and inst.dono is Pessoa:
		var pe := inst.dono as Pessoa
		_gravado = {"pos": pe.global_position, "vida": pe.atributos.vida, "energia": pe.atributos.energia}
		VisualMagia.coluna(pe.global_position, inst.cor2(p), 2.2, 0.4)
	_esfera = MeshInstance3D.new()
	_esfera.mesh = VisualMagia.malha("esfera")
	_mat = VisualMagia.mat_aura(inst.cor(p), 0.0, 2.0)
	_mat.set_shader_parameter("dentro", 0.08)
	_mat.set_shader_parameter("ruido_vel", 0.2)
	_esfera.material_override = _mat
	_esfera.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	VisualMagia.raiz().add_child(_esfera)
	_esfera.global_position = centro
	_esfera.scale = Vector3.ONE * raio * 2.0
	VisualMagia.anel_chao(inst.no_chao(centro), raio, inst.cor2(p), 0.6, 0.08, 1.6)
	inst.som("magia_carga", centro, -2.0, 0.5 if float(zona["fator"]) < 1.0 else 1.6)


func processar(dt: float) -> void:
	t += dt
	var dur := float(p.get("duracao", 4.0))
	var quem := str(p.get("quem", "inimigos"))
	var fator := float(zona["fator"])
	if quem == "si" and is_instance_valid(inst.dono):
		centro = inst.dono.global_position + Vector3(0, 1.0, 0)
		zona["centro"] = centro
	if is_instance_valid(_esfera):
		_esfera.global_position = centro
		var vis := minf(clampf(t / 0.3, 0.0, 1.0), clampf((dur - t) / 0.3, 0.0, 1.0))
		_mat.set_shader_parameter("intensidade", 0.8 * vis)
	var agora := {}
	var alvos: Array = []
	if quem == "si":
		alvos = [inst.dono]
	else:
		alvos = inst.alvos_em_raio(centro, float(zona["raio"]), "todos" if quem == "todos" else quem, quem in ["todos", "aliados"])
	for a: Node3D in alvos:
		if not (a is Pessoa):
			continue
		var pe := a as Pessoa
		agora[pe.get_instance_id()] = pe
		Relogio.locais[pe.get_instance_id()] = fator
		if fator <= 0.05:
			pe.congelar(0.2)
		else:
			pe.atributos.por_mod("tempo_%d" % inst.get_instance_id(), "velocidade", "multiplicar", fator)
			pe.atributos.por_mod("tempo_%d" % inst.get_instance_id(), "agilidade", "multiplicar", fator)
			if pe.corpo:
				pe.corpo.anim.speed_scale = fator
	for id: int in _pegos:
		if not agora.has(id):
			_soltar(_pegos[id])
	_pegos = agora
	if t >= dur:
		_terminar()


func _soltar(pe: Pessoa) -> void:
	if not is_instance_valid(pe):
		return
	Relogio.locais.erase(pe.get_instance_id())
	pe.atributos.tirar_mod("tempo_%d" % inst.get_instance_id())
	if pe.corpo:
		pe.corpo.anim.speed_scale = 1.0


func _terminar() -> void:
	zonas.erase(zona)
	for id: int in _pegos:
		_soltar(_pegos[id])
	_pegos.clear()
	if is_instance_valid(_esfera):
		_esfera.queue_free()
	if not _gravado.is_empty() and inst.dono is Pessoa:
		var pe := inst.dono as Pessoa
		VisualMagia.coluna(pe.global_position, inst.cor2(p), 2.2, 0.4)
		pe.global_position = _gravado["pos"]
		pe.atributos.vida = maxf(pe.atributos.vida, float(_gravado["vida"]))
		VisualMagia.coluna(pe.global_position, inst.cor2(p), 2.2, 0.4)
		Barramento.emitir("tempo_voltou", {"alvo": InstanciaMagia._id(pe)})
	var saida := {"pos": centro, "dir": ctx.get("dir", Vector3.FORWARD), "nucleo": nucleo_do_contexto(), "alvo": ctx.get("alvo"), "acertou": not _pegos.is_empty()}
	# gravou: o que quem lançou fez durante a peça vai para as próximas (ecos)
	if bool(p.get("gravar", false)) and inst.dono is Pessoa and is_instance_valid(inst.dono):
		saida["gravacao"] = (inst.dono as Pessoa).trecho_rastro(minf(t, float(p.get("duracao", 4.0))))
	acabar(saida)


func cancelar() -> void:
	zonas.erase(zona)
	for id: int in _pegos:
		_soltar(_pegos[id])
	if is_instance_valid(_esfera):
		_esfera.queue_free()
	terminou = true
