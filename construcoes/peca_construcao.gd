class_name PecaConstrucao
extends StaticBody3D
## Uma peça de uma construção (parede, porta, cama, alavanca…). Tem vida
## estrutural pelo material, resistência por tipo de dano, pega fogo se o
## material queima, e faz a função do módulo (abrir, dormir, sentar, guardar,
## acender, alavanca, placa, armadilha, sino).

const CAMADA := 8   # camada própria das construções (além da 1, que todos tocam)

var construcao: Construcao
var indice := -1
var modulo: Dictionary
var material_id := "madeira"
var vida := 100.0
var vida_max := 100.0
var queimando := 0.0
var aberta := false
var ligada := false
var base := Transform3D()
var malha: MeshInstance3D
var luz: OmniLight3D
var _fogo: CPUParticles3D
var _ang := 0.0
var _area: Area3D
var _t_area := 0.0


func _init() -> void:
	collision_layer = 1 | CAMADA
	collision_mask = 0
	add_to_group("pecas_construcao")


func montar(mod: Dictionary, mat: String, t: Transform3D) -> void:
	modulo = mod
	material_id = mat
	base = t
	transform = t
	FormaPeca.materiais()
	malha = MeshInstance3D.new()
	malha.mesh = FormaPeca.malha(mod, mat)
	malha.material_override = FormaPeca.mat_normal
	malha.visibility_range_end = 450.0
	add_child(malha)
	for par: Array in FormaPeca.colisoes(mod):
		var cs := CollisionShape3D.new()
		cs.shape = par[0]
		cs.transform = par[1]
		add_child(cs)
	var md := Registro.obter("materiais_construcao", mat) if Registro.existe("materiais_construcao", mat) else {}
	vida_max = float(mod.get("vida", 100.0)) * float(md.get("vida", 1.0))
	vida = vida_max
	if mod.has("luz"):
		var c: Array = mod["luz"]
		luz = OmniLight3D.new()
		luz.light_color = Color(float(c[0]), float(c[1]), float(c[2]))
		luz.omni_range = 7.0
		luz.light_energy = 1.4
		luz.distance_fade_enabled = true
		luz.distance_fade_begin = 50.0
		luz.distance_fade_length = 20.0
		luz.position = Vector3(0, 1.6, 0.3)
		add_child(luz)
		ligada = true
	var f := funcao()
	if f in ["placa", "armadilha"]:
		_area = Area3D.new()
		_area.collision_layer = 0
		_area.collision_mask = 2
		var cs2 := CollisionShape3D.new()
		var b := BoxShape3D.new()
		var aabb := malha.mesh.get_aabb()
		b.size = Vector3(aabb.size.x, 1.0, aabb.size.z)
		cs2.shape = b
		cs2.position = aabb.get_center() + Vector3(0, 0.4, 0)
		_area.add_child(cs2)
		add_child(_area)
		if f == "placa":
			_area.body_entered.connect(func(c2: Node3D) -> void:
				if c2 is Pessoa and construcao:
					construcao.acionar(indice, c2))
		ligada = f == "armadilha"


func funcao() -> String:
	return str(modulo.get("funcao", ""))


func nome() -> String:
	return str(modulo.get("nome", modulo.get("id", "")))


## Caixa da peça no mundo (para encaixe, suporte e área de dano).
func caixa_mundo() -> AABB:
	return global_transform * malha.mesh.get_aabb()


## Dano por tipo: "corte", "impacto", "fogo", "magia". Devolve o dano feito.
func receber_dano(qtd: float, tipo := "impacto", de: Node = null) -> float:
	if vida <= 0.0 or qtd <= 0.0:
		return 0.0
	# proteção de poder (ex.: Lei do Inquebrável) contra estes tipos de dano
	if construcao and (construcao.estado.get("protegida", {}) as Dictionary).has(tipo):
		return 0.0
	var md := Registro.obter("materiais_construcao", material_id) if Registro.existe("materiais_construcao", material_id) else {}
	var feito := qtd * float(md.get(tipo, 1.0))
	vida -= feito
	if tipo == "fogo" and bool(md.get("inflamavel", false)):
		pegar_fogo(10.0)
	if construcao:
		construcao.ao_danificar(indice, de)
	_visual()
	if vida <= 0.0 and construcao:
		construcao.destruir(indice, true)
	return feito


## Só processa a cada quadro quando há o que fazer (fogo, porta mexendo,
## armadilha ligada): uma cidade tem milhares de peças paradas.
func atualizar_processo() -> void:
	var f := funcao()
	var porta_mexe := f == "porta" and absf(_ang - (deg_to_rad(95.0) if aberta else 0.0)) > 0.001
	set_process(queimando > 0.0 or porta_mexe or (f == "armadilha" and ligada))


## A peça está como saiu da fábrica (vai na malha juntada da construção)?
func estatica() -> bool:
	return funcao() != "porta" and queimando <= 0.0 and vida >= vida_max * 0.6 and _fogo == null


func pegar_fogo(seg: float) -> void:
	var md := Registro.obter("materiais_construcao", material_id) if Registro.existe("materiais_construcao", material_id) else {}
	if not bool(md.get("inflamavel", false)) or vida <= 0.0:
		return
	queimando = maxf(queimando, seg)
	set_process(true)
	if _fogo == null:
		var caixa := malha.mesh.get_aabb()
		_fogo = VisualMagia.particulas(int(clampf(caixa.size.length() * 8.0, 10.0, 50.0)), 1.1, 0.7, Color(1.0, 0.6, 0.2, 0.9), Color(0.35, 0.12, 0.05, 0.0))
		_fogo.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
		_fogo.emission_box_extents = caixa.size * 0.45
		_fogo.direction = Vector3.UP
		_fogo.spread = 15.0
		_fogo.gravity = Vector3(0, 2.5, 0)
		_fogo.initial_velocity_min = 0.6
		_fogo.initial_velocity_max = 1.6
		_fogo.scale_amount_min = 0.6
		_fogo.scale_amount_max = 1.4
		_fogo.position = caixa.get_center()
		add_child(_fogo)
	_fogo.emitting = true
	_visual()


func _visual() -> void:
	if malha == null:
		return
	if queimando > 0.0 or (vida < vida_max * 0.35 and _fogo != null):
		malha.material_override = FormaPeca.mat_queimado
	elif vida < vida_max * 0.6:
		malha.material_override = FormaPeca.mat_danificado
	else:
		malha.material_override = FormaPeca.mat_normal
	if construcao:
		construcao.peca_mudou(indice)


func _process(delta: float) -> void:
	if queimando > 0.0:
		queimando -= delta
		receber_dano(6.0 * delta, "impacto")
		if randf() < delta * 0.25 and construcao:
			construcao.espalhar_fogo(indice)
		if queimando <= 0.0:
			if is_instance_valid(_fogo):
				_fogo.emitting = false
			_visual()
	if funcao() == "porta":
		var alvo := deg_to_rad(95.0) if aberta else 0.0
		if absf(_ang - alvo) > 0.001:
			_ang = move_toward(_ang, alvo, delta * 3.5)
			var pv: Array = modulo.get("pivo", [0, 0, 0])
			var pivo := Vector3(float(pv[0]), float(pv[1]), float(pv[2]))
			transform = base * Transform3D(Basis(Vector3.UP, _ang), pivo) * Transform3D(Basis(), -pivo)
	if funcao() == "armadilha" and ligada and _area:
		_t_area -= delta
		if _t_area <= 0.0:
			_t_area = 1.0
			for c: Node3D in _area.get_overlapping_bodies():
				if c is Pessoa and (c as Pessoa).estado != "morto":
					(c as Pessoa).receber_golpe({"dano": float(modulo.get("dano", 10.0)), "de": null, "dir": Vector3.UP, "empurrao": 1.0, "tipo": "armadilha"})
	if queimando <= 0.0 and not (funcao() == "armadilha" and ligada):
		var alvo2 := deg_to_rad(95.0) if aberta else 0.0
		if funcao() != "porta" or absf(_ang - alvo2) <= 0.001:
			set_process(false)


## O que aparece no aviso de interação (vazio = não interage).
func acao_texto() -> String:
	match funcao():
		"porta": return "Fechar" if aberta else "Abrir"
		"dormir": return "Dormir"
		"sentar": return "Sentar"
		"armazenar": return "Abrir" if not (construcao and construcao.saqueada(indice)) else ""
		"cozinhar": return "Cozinhar"
		"fabricar", "trabalhar": return "Fabricar"
		"luz", "rezar", "cristal": return "Apagar" if ligada else "Acender"
		"alavanca": return "Puxar"
		"sino": return "Tocar"
	return ""


func interagir(quem: Node) -> void:
	if construcao:
		construcao.interagir(indice, quem)
