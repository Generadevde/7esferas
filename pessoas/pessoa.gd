class_name Pessoa
extends CharacterBody3D
## Uma pessoa do mundo. O jogador é uma Pessoa com ControleJogador; um NPC é
## a mesma Pessoa com um controle de IA. Corpo, atributos, movimento, luta e
## magia são os mesmos para os dois.
##
## O controle só preenche as intenções (querer_*) e pede ações (pedir_*).

signal morreu(pessoa: Pessoa)
signal levou_golpe(pessoa: Pessoa, dano: float, de: Node)
signal acao_comecou(pessoa: Pessoa, acao: String)

const GRAVIDADE := 20.0
const VEL_ANDAR := 1.8
const VEL_TROTAR := 4.3
const VEL_CORRER := 7.2
const VEL_NADAR := 2.6
const PULO := 6.6
const CUSTO_CORRER := 11.0      # estamina por segundo
const CUSTO_ESQUIVA := 20.0
const CUSTO_PULO := 6.0

## Ficha: id, nome, sexo, esfera, idade, nível, xp, aparência…
var ficha: Dictionary = {}
var atributos := Atributos.new()
var corpo: Corpo
var mundo: Mundo
var eh_jogador := false

# intenções (o controle preenche)
var querer_dir := Vector3.ZERO     # direção no mundo, tamanho 0..1
var querer_correr := false
var querer_andar := false
var querer_olhar := Vector3.ZERO   # para onde virar (mira); zero = vira para onde anda
var mirando := false

# estado
var estado := "normal"             # normal | ar | esquiva | acao | atordoado | caido | nadando | morto
var invencivel := false
var no_chao_antes := true
var _t_estado := 0.0
var _t_passo := 0.0
var _t_sem_gastar := 0.0
var _dir_esquiva := Vector3.ZERO
var _pedido_pulo := false
var _pedido_esquiva := false
var _vel_queda := 0.0


func _init(f: Dictionary = {}) -> void:
	ficha = f
	collision_layer = 2           # camada das pessoas
	collision_mask = 1 | 2        # chão/objetos e outras pessoas
	floor_snap_length = 0.35
	floor_max_angle = deg_to_rad(50)
	var cs := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.32
	cap.height = 1.75
	cs.shape = cap
	cs.position = Vector3(0, 0.875, 0)
	cs.name = "Forma"
	add_child(cs)


func _ready() -> void:
	if ficha.is_empty():
		ficha = ficha_padrao()
	name = "Pessoa_" + str(ficha.get("id", "x"))
	corpo = Corpo.criar(ficha.get("aparencia", {}))
	corpo.rotation.y = PI      # o modelo olha para +Z; a pessoa olha para -Z
	add_child(corpo)
	var esc := float((ficha.get("aparencia", {}) as Dictionary).get("escala", 1.0))
	var forma := get_node("Forma") as CollisionShape3D
	(forma.shape as CapsuleShape3D).height = 1.75 * esc
	(forma.shape as CapsuleShape3D).radius = 0.32 * clampf(esc, 0.6, 1.2)
	forma.position.y = 0.875 * esc
	if ficha.has("atributos"):
		atributos.restaurar(ficha["atributos"])


static func ficha_padrao() -> Dictionary:
	return {
		"id": "p%d" % (randi() % 1000000), "nome": "Sem nome", "sexo": "Male", "esfera": "energia",
		"idade": 20, "nivel": 1, "xp": 0,
		"aparencia": {"sexo": "Male", "traje": "Ranger", "partes": ["Arms", "Legs", "Feet_Boots", "Acc_Pauldron"], "cabelo": "Hair_SimpleParted"},
	}


func viva() -> bool:
	return estado != "morto"


func pedir_pulo() -> void:
	_pedido_pulo = true


func pedir_esquiva() -> void:
	_pedido_esquiva = true


func _physics_process(delta: float) -> void:
	var dt := delta * Relogio.fator(get_instance_id())
	_t_estado += dt
	match estado:
		"morto":
			_mover_morto(dt)
		"esquiva":
			_mover_esquiva(dt)
		"nadando":
			_mover_nadando(dt)
		_:
			_mover_normal(dt)
	_regenerar(dt)
	_nao_afundar()
	_pedido_pulo = false
	_pedido_esquiva = false


## Se por algum motivo a pessoa ficou dentro do chão, volta para cima dele.
func _nao_afundar() -> void:
	if mundo == null or not mundo.dados.dentro(global_position.x, global_position.z):
		return
	var h := mundo.dados.altura(global_position.x, global_position.z)
	if global_position.y < h - 0.6 and estado != "nadando":
		global_position.y = h + 0.05
		velocity.y = maxf(velocity.y, 0.0)


func _mudar(novo: String) -> void:
	estado = novo
	_t_estado = 0.0


func _mover_normal(dt: float) -> void:
	var no_chao := is_on_floor()
	var pode_mover := estado in ["normal", "ar"]
	var dir := querer_dir if pode_mover else Vector3.ZERO
	var alvo_vel := VEL_TROTAR
	var correndo := false
	if querer_andar:
		alvo_vel = VEL_ANDAR
	elif querer_correr and dir.length() > 0.1 and atributos.estamina > 1.0:
		alvo_vel = VEL_CORRER
		correndo = true
	alvo_vel *= velocidade_mult()
	var vh := Vector3(velocity.x, 0, velocity.z)
	var quer := dir * alvo_vel
	var acel := 14.0 if no_chao else 3.0
	vh = vh.move_toward(quer, acel * alvo_vel * dt / 4.0)
	velocity.x = vh.x
	velocity.z = vh.z
	if correndo and no_chao:
		_gastar_estamina(CUSTO_CORRER * dt)
	# pulo e esquiva
	if pode_mover and _pedido_pulo and no_chao and atributos.estamina > CUSTO_PULO:
		velocity.y = PULO
		_gastar_estamina(CUSTO_PULO)
		corpo.tocar("pular_inicio", 0.08, 1.4, true)
		_mudar("ar")
		Sons.tocar_3d("pulo", global_position)
		no_chao = false
	if pode_mover and _pedido_esquiva and no_chao and atributos.estamina >= CUSTO_ESQUIVA * 0.5:
		_comecar_esquiva(dir)
		return
	# gravidade
	if not no_chao:
		velocity.y -= GRAVIDADE * dt
		_vel_queda = maxf(_vel_queda, -velocity.y)
	move_and_slide()
	var agora_chao := is_on_floor()
	if agora_chao and not no_chao_antes:
		if _vel_queda > 7.0:
			corpo.tocar("aterrissar", 0.05, 1.6, true)
			Sons.tocar_3d("queda", global_position, -4.0)
			if _vel_queda > 14.0:
				receber_dano((_vel_queda - 14.0) * 6.0, null, "queda")
		if estado == "ar":
			_mudar("normal")
		_vel_queda = 0.0
	if not agora_chao and estado == "normal" and velocity.y < -2.0:
		_mudar("ar")
	no_chao_antes = agora_chao
	# virar
	var olhar := querer_olhar if querer_olhar.length() > 0.1 else Vector3(velocity.x, 0, velocity.z)
	if olhar.length() > 0.2:
		_virar_para(olhar, dt, 12.0 if mirando else 9.0)
	# água
	if mundo and global_position.y < mundo.dados.nivel_mar - 1.25:
		_mudar("nadando")
		corpo.tocar("nadar", 0.3)
		return
	if estado in ["normal", "ar"]:
		_animar_locomocao(agora_chao, vh.length(), correndo)
	_passos(dt, agora_chao, vh.length(), correndo)


func _animar_locomocao(no_chao: bool, vel: float, correndo: bool) -> void:
	if not no_chao:
		if corpo.atual() == "pular_inicio" and not corpo.terminou():
			return
		corpo.tocar("no_ar", 0.2)
		return
	if corpo.atual() == "aterrissar" and not corpo.terminou():
		return
	if vel < 0.25:
		corpo.tocar(animacao_parado(), 0.2)
	elif vel < VEL_ANDAR * 1.3:
		corpo.tocar("andar", 0.2, clampf(vel / VEL_ANDAR, 0.6, 1.4))
	elif correndo:
		corpo.tocar("correr", 0.18, clampf(vel / VEL_CORRER, 0.7, 1.3))
	else:
		corpo.tocar("trotar", 0.18, clampf(vel / VEL_TROTAR, 0.6, 1.3))


func animacao_parado() -> String:
	return "parado"


func _passos(dt: float, no_chao: bool, vel: float, correndo: bool) -> void:
	if not no_chao or vel < 0.5:
		_t_passo = 0.0
		return
	_t_passo -= dt
	if _t_passo <= 0.0:
		_t_passo = 0.27 if correndo else (0.34 if vel > VEL_ANDAR * 1.3 else 0.5)
		var som := "passo"
		if mundo:
			var inc := mundo.dados.inclinacao(global_position.x, global_position.z)
			if inc > 0.25:
				som = "passo_pedra"
		Sons.tocar_3d(som, global_position, -10.0 if not correndo else -6.0)


func _virar_para(dir: Vector3, dt: float, rapidez: float) -> void:
	var alvo_ang := atan2(-dir.x, -dir.z)
	rotation.y = lerp_angle(rotation.y, alvo_ang, clampf(rapidez * dt, 0.0, 1.0))


func _comecar_esquiva(dir: Vector3) -> void:
	_gastar_estamina(CUSTO_ESQUIVA)
	if dir.length() < 0.1:
		dir = basis.z   # para trás
	_dir_esquiva = Vector3(dir.x, 0, dir.z).normalized()
	rotation.y = atan2(-_dir_esquiva.x, -_dir_esquiva.z)
	corpo.tocar("rolar", 0.06, 1.65, true)
	Sons.tocar_3d("esquiva", global_position, -3.0)
	_mudar("esquiva")
	acao_comecou.emit(self, "esquiva")


func _mover_esquiva(dt: float) -> void:
	var dur := 0.82
	var p := _t_estado / dur
	invencivel = p > 0.08 and p < 0.62
	var vel := lerpf(8.5, 2.0, clampf(p, 0.0, 1.0)) * velocidade_mult()
	velocity.x = _dir_esquiva.x * vel
	velocity.z = _dir_esquiva.z * vel
	if not is_on_floor():
		velocity.y -= GRAVIDADE * dt
	move_and_slide()
	if _t_estado >= dur:
		invencivel = false
		_mudar("normal")


func _mover_nadando(dt: float) -> void:
	var nivel := mundo.dados.nivel_mar if mundo else 0.0
	var alvo_y := nivel - 1.15
	velocity.y = lerpf(velocity.y, (alvo_y - global_position.y) * 3.0, clampf(4.0 * dt, 0.0, 1.0))
	var vh := querer_dir * VEL_NADAR * velocidade_mult()
	velocity.x = lerpf(velocity.x, vh.x, clampf(3.0 * dt, 0.0, 1.0))
	velocity.z = lerpf(velocity.z, vh.z, clampf(3.0 * dt, 0.0, 1.0))
	move_and_slide()
	if querer_dir.length() > 0.1:
		_virar_para(querer_dir, dt, 5.0)
		corpo.tocar("nadar", 0.3)
	else:
		corpo.tocar("boiar", 0.3)
	_gastar_estamina(3.0 * dt * querer_dir.length())
	if mundo and mundo.dados.altura(global_position.x, global_position.z) > nivel - 1.0:
		_mudar("normal")


func _mover_morto(dt: float) -> void:
	velocity.x = move_toward(velocity.x, 0, 8.0 * dt)
	velocity.z = move_toward(velocity.z, 0, 8.0 * dt)
	if not is_on_floor():
		velocity.y -= GRAVIDADE * dt
	move_and_slide()


func velocidade_mult() -> float:
	return clampf(0.75 + atributos.valor("velocidade") / 40.0, 0.5, 2.5)


func _gastar_estamina(q: float) -> void:
	atributos.estamina = maxf(0.0, atributos.estamina - q)
	_t_sem_gastar = 0.0


## Gasta energia; se não tiver, gasta a própria vida (regra das esferas).
func gastar_energia(q: float) -> void:
	var tem := atributos.energia
	if tem >= q:
		atributos.energia -= q
	else:
		atributos.energia = 0.0
		receber_dano(q - tem, self, "energia")


func _regenerar(dt: float) -> void:
	if estado == "morto":
		return
	_t_sem_gastar += dt
	var a := atributos
	if _t_sem_gastar > 0.8:
		a.estamina = minf(a.valor("estamina_max"), a.estamina + a.valor("regen_estamina") * dt)
	a.energia = minf(a.valor("energia_max"), a.energia + a.valor("regen_energia") * dt)
	a.vida = minf(a.valor("vida_max"), a.vida + a.valor("regen_vida") * dt)


## Dano (o sistema de luta da etapa 2 trata defesa, aparar e reação).
func receber_dano(dano: float, de: Node, tipo := "golpe") -> void:
	if estado == "morto" or (invencivel and tipo != "energia"):
		return
	atributos.vida -= dano
	levou_golpe.emit(self, dano, de)
	Barramento.emitir("dano", {"origem": de.get("ficha").get("id") if de and de.get("ficha") else "", "alvo": ficha.get("id", ""), "valor": dano, "tipo": tipo, "posicao": global_position})
	if atributos.vida <= 0.0:
		morrer(de)


func morrer(de: Node = null) -> void:
	if estado == "morto":
		return
	atributos.vida = 0.0
	_mudar("morto")
	corpo.tocar("morrer", 0.1, 1.0, true)
	Sons.tocar_3d("morte", global_position)
	Barramento.emitir("morte", {"alvo": ficha.get("id", ""), "origem": de.get("ficha").get("id") if de and de.get("ficha") else "", "posicao": global_position})
	morreu.emit(self)


## Posição da cabeça (para a câmera de 1ª pessoa e para mirar dos olhos).
func cabeca() -> Vector3:
	return corpo.posicao_osso("Head") if corpo else global_position + Vector3(0, 1.6, 0)


func frente() -> Vector3:
	return -global_transform.basis.z


func estado_salvo() -> Dictionary:
	var f := ficha.duplicate(true)
	f["atributos"] = atributos.estado()
	f["posicao"] = [global_position.x, global_position.y, global_position.z]
	f["giro"] = rotation.y
	return f
