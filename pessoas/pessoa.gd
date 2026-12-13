class_name Pessoa
extends CharacterBody3D
## Uma pessoa do mundo. O jogador é uma Pessoa com ControleJogador; um NPC é
## a mesma Pessoa com um ControleIA. Corpo, atributos, movimento, luta e magia
## são os mesmos para os dois.
##
## O controle só preenche as intenções (querer_*) e pede ações (pedir_*,
## luta.pedir, magia.lancar).

signal morreu(pessoa: Pessoa)
signal derrotada(pessoa: Pessoa, por: Node)
signal levantou(pessoa: Pessoa)
signal levou_golpe(pessoa: Pessoa, dano: float, de: Node)
signal acao_comecou(pessoa: Pessoa, acao: String)
signal subiu_nivel(pessoa: Pessoa, nivel: int)

const GRAVIDADE := 20.0
const VEL_ANDAR := 1.8
const VEL_TROTAR := 4.3
const VEL_CORRER := 7.2
const VEL_NADAR := 2.6
const VEL_DEFENDENDO := 1.6
const PULO := 6.6
const CUSTO_CORRER := 11.0      # estamina por segundo
const CUSTO_ESQUIVA := 20.0
const CUSTO_PULO := 6.0
const TEMPO_CAIDO := 25.0       # o jogador derrotado fica no chão isto; o NPC, "derrotado_seg" (regras da luta)

## Ficha: id, nome, sexo, esfera, nascimento, nível, xp, aparência, treino…
var ficha: Dictionary = {}
var atributos := Atributos.new()
var corpo: Corpo
var mundo: Mundo
var luta: Luta
var estados: Estados
var conjurador: Conjurador
var marcas: MarcasPessoa
var eh_jogador := false
var raio_alvo := 0.32
## Armadura gigante projetada (peça Colosso) em volta desta pessoa, se tiver.
var colosso: ColossoMagia
## Para onde está mirando (jogador: câmera; NPC: o alvo). INF = para a frente.
var mira_ponto := Vector3.INF
## Usando um consumível agora (tempo de uso; golpe interrompe). Ver Consumo.
var uso_atual := {}
var montaria: Pessoa = null        # bicho em que está montado
var rendido_a: Pessoa = null       # para quem se rendeu (estado "rendido")

# intenções (o controle preenche)
var querer_dir := Vector3.ZERO     # direção no mundo, tamanho 0..1
var querer_correr := false
var querer_andar := false
var querer_olhar := Vector3.ZERO   # para onde virar (mira); zero = vira para onde anda
var querer_subir := false          # montado num bicho que voa: subir / descer
var querer_descer := false
var mirando := false
var direcao_mira := Vector3.ZERO   # para onde o controle está olhando (câmera do jogador, alvo da IA)

# estado
var estado := "normal"             # normal | ar | esquiva | acao | atordoado | caido | nadando | meditando | montado | rendido | morto
var invencivel := false
var no_chao_antes := true
var ultimo_agressor: Node = null
var em_combate := 0.0              # segundos desde a última troca de golpes
## A arma foi guardada para as mãos ficarem livres para uma magia (1.5):
## os golpes saem sem arma até a pessoa pegar a arma de novo.
var arma_recolhida := false
var _t_estado := 0.0
var _dur_estado := 0.0
var _t_passo := 0.0
var _t_sem_gastar := 0.0
var _dir_esquiva := Vector3.ZERO
var _pedido_pulo := false
var _pedido_esquiva := false
var _vel_queda := 0.0
var _congelado := 0.0
var _empurrao := Vector3.ZERO
var _desloc := Vector3.ZERO
var _t_golpe_cabeca := false
var _esc := 1.0
## Nível de detalhe (orçamento de gente perto do jogador, por peso): 0 = tudo
## a cada quadro (perto, em luta, o jogador); 1 = corpo e mente a cada 2
## quadros; 2 = longe: anda sem física (segue o chão), anima e pensa espaçado.
var detalhe := 0
## Altura do ponto para onde a mente está levando (escada, andar de cima): longe
## do jogador, quem precisa subir ou descer usa o motor de física.
var alvo_altura := NAN
var _lod_acc := 0.0
var _lod_k := 0

const DIAS_FOME := 5.0     # dias do mundo para a fome ir de cheia a vazia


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
	add_to_group("pessoas")
	add_to_group("alvos")


func _ready() -> void:
	if ficha.is_empty():
		ficha = ficha_padrao()
	name = "Pessoa_" + str(ficha.get("id", "x"))
	corpo = _criar_corpo()
	corpo.rotation.y = PI      # o modelo olha para +Z; a pessoa olha para -Z
	add_child(corpo)
	luta = Luta.new(self)
	add_child(luta)
	estados = Estados.new(self)
	add_child(estados)
	conjurador = Conjurador.new(self)
	add_child(conjurador)
	marcas = MarcasPessoa.new(self)
	add_child(marcas)
	if ficha.has("atributos"):
		atributos.restaurar(ficha["atributos"])
	else:
		GeradorPessoas.aplicar_base(self)
	if not ficha.has("nascimento"):
		ficha["nascimento"] = Idade.nascimento_para(float(ficha.get("idade", 20)))
	Idade.aplicar(self)
	if not (ficha.get("equip", {}) as Dictionary).is_empty() or not (ficha.get("aparencia_equip", {}) as Dictionary).is_empty():
		Inventario.aplicar.call_deferred(self)
	if not ficha.has("atributos"):
		atributos.encher()
	Relogio.dia_mudou.connect(_novo_dia)
	Relogio.hora_mudou.connect(func(_h: int) -> void: Consumo.hora(self))


## O corpo visível. Bichos trocam por um corpo de peças (CorpoBicho).
func _criar_corpo() -> Corpo:
	return Corpo.criar(ficha.get("aparencia", {}))


## Bicho ou gente: os sistemas sociais (crime, conversa, testemunha) só valem para gente.
func eh_bicho() -> bool:
	return false


## A que distância fica para atacar com as mãos.
func distancia_luta() -> float:
	# arco e besta com munição: luta de longe
	if luta and Armas.a_distancia(self) and not bool(Armas.familia(self).get("arremesso", false)) and Armas.tem_municao(self):
		return 11.0
	var at := Armas.ataque(self)
	if not at.is_empty():
		return maxf(1.15, float(at.get("alcance", 1.3)) * 0.8) * escala()
	return 1.15 * escala()


## Monta num bicho (o bicho passa a obedecer às intenções de quem monta).
func montar(b: Pessoa) -> void:
	if b == null or montaria != null or not b.has_method("pode_montar"):
		return
	montaria = b
	b.set("cavaleiro", self)
	if luta:
		luta.cancelar()
	_mudar("montado")
	# as pernas ficam no assento mesmo batendo de cima
	var cp := corpo as Corpo
	if cp and cp.esqueleto and cp.esqueleto.get_node_or_null("PernasMontado") == null:
		var pm := PernasMontado.new()
		pm.name = "PernasMontado"
		pm.pessoa = self
		cp.esqueleto.add_child(pm)
	set_meta("camadas", [collision_layer, collision_mask])
	collision_layer = 0
	collision_mask = 0
	velocity = Vector3.ZERO
	Barramento.emitir("montou", {"origem": ficha.get("id", ""), "alvo": b.ficha.get("id", ""), "posicao": global_position})


func desmontar() -> void:
	var b := montaria
	montaria = null
	if b and is_instance_valid(b):
		b.set("cavaleiro", null)
		var lado := b.global_transform.basis.x.normalized()
		var pos := b.global_position + lado * (b.raio_alvo + 0.7)
		if mundo:
			pos.y = mundo.altura(pos.x, pos.z) + 0.1
		global_position = pos
	if has_meta("camadas"):
		var cm: Array = get_meta("camadas")
		collision_layer = int(cm[0])
		collision_mask = int(cm[1])
	if estado == "montado":
		_mudar("normal")
	var cp := corpo as Corpo
	if cp and cp.esqueleto and cp.esqueleto.get_node_or_null("PernasMontado"):
		cp.esqueleto.get_node("PernasMontado").queue_free()
	corpo.tocar("parado", 0.2)


func _mover_montado(_dt: float) -> void:
	var b := montaria
	if b == null or not is_instance_valid(b) or not b.viva():
		desmontar()
		return
	var cb := b.corpo as CorpoBicho
	global_position = cb.assento() + Vector3(0, -0.98 * escala(), 0) if cb else b.global_position + Vector3(0, 1.0, 0)
	velocity = Vector3.ZERO
	_desloc = Vector3.ZERO
	# batendo ou mirando de cima da montaria: vira para o alvo e a animação é a do golpe
	if luta and (luta.atacando() or luta.mirando_arco):
		return
	rotation.y = b.rotation.y
	corpo.tocar("montado", 0.25)


## Até onde a água pode subir antes de nadar (gente: 1,25 m; bicho: pela altura dele).
func fundo_nado() -> float:
	return 1.25


func _novo_dia(_d: int) -> void:
	Idade.aplicar(self)
	Relacoes.esquecer_um_dia(ficha)


static func ficha_padrao() -> Dictionary:
	return {
		"id": "p%d" % (randi() % 1000000), "nome": "Sem nome", "sexo": "Male", "esfera": "energia",
		"idade": 20, "nivel": 1, "xp": 0,
		"aparencia": {"sexo": "Male", "traje": "Ranger", "partes": ["Arms", "Legs", "Feet_Boots", "Acc_Pauldron"], "cabelo": "Hair_SimpleParted"},
	}


func definir_escala(esc: float) -> void:
	_esc = esc
	if corpo:
		corpo.scale = Vector3.ONE * esc
	var forma := get_node_or_null("Forma") as CollisionShape3D
	if forma:
		(forma.shape as CapsuleShape3D).height = 1.75 * esc
		(forma.shape as CapsuleShape3D).radius = 0.32 * clampf(esc, 0.6, 1.2)
		forma.position.y = 0.875 * esc
	raio_alvo = 0.32 * clampf(esc, 0.6, 1.2)


func escala() -> float:
	return _esc


func viva() -> bool:
	return estado != "morto"


func de_pe() -> bool:
	return estado not in ["morto", "caido"]


func pode_agir() -> bool:
	return estado in ["normal", "ar", "montado"]


func pedir_pulo() -> void:
	_pedido_pulo = true


func pedir_esquiva() -> void:
	_pedido_esquiva = true


func definir_detalhe(n: int) -> void:
	if eh_jogador or em_combate > 0.0 or estado not in ["normal", "ar", "meditando"]:
		n = 0
	if n == detalhe:
		return
	detalhe = n
	_lod_acc = 0.0
	# longe, as pessoas não se esbarram (só o chão e as paredes): bem mais barato
	if collision_mask != 0:
		collision_mask = 1 if n >= 1 else (1 | 2)
	if corpo is Corpo:
		(corpo as Corpo).definir_detalhe(n)


## Rastro (replay de ações): de 0,1 em 0,1 s, onde estava, para onde olhava e
## o golpe que começou; guarda os últimos RASTRO_SEG segundos. As magias de
## tempo usam para chamar ecos que repetem o que a pessoa fez.
const RASTRO_SEG := 12.0
var rastro: Array = []        # [{t, pos, giro, acao, anda}]
var _rastro_t := 0.0
var _rastro_relogio := 0.0
var _rastro_golpe := ""


func _gravar_rastro(delta: float) -> void:
	_rastro_relogio += delta
	_rastro_t += delta
	var acao := ""
	if luta and not luta.golpe.is_empty():
		var gid := str(luta.golpe.get("id", ""))
		if gid != _rastro_golpe:
			_rastro_golpe = gid
			acao = "forte" if bool(luta.golpe.get("forte", false)) else str(luta.golpe.get("tipo", "soco"))
	elif luta:
		_rastro_golpe = ""
	if _rastro_t < 0.1 and acao == "":
		return
	_rastro_t = 0.0
	var vel := Vector2(velocity.x, velocity.z).length()
	rastro.append({"t": _rastro_relogio, "pos": global_position, "giro": rotation.y, "acao": acao, "anda": vel})
	while not rastro.is_empty() and _rastro_relogio - float(rastro[0]["t"]) > RASTRO_SEG:
		rastro.pop_front()


## O trecho do rastro dos últimos `seg` segundos (tempo a partir de 0).
func trecho_rastro(seg: float) -> Array:
	var r: Array = []
	var ini := _rastro_relogio - seg
	for a: Dictionary in rastro:
		if float(a["t"]) >= ini:
			var b := a.duplicate()
			b["t"] = float(a["t"]) - ini
			r.append(b)
	return r


func _physics_process(delta: float) -> void:
	var _perfil_t := Perfil.t0()
	_physics_process_medido(delta)
	Perfil.soma("pessoas_fisica", _perfil_t)


func _physics_process_medido(delta: float) -> void:
	_vis_ticks += 1
	if detalhe > 0:
		if em_combate > 0.0 or estado not in ["normal", "ar", "meditando"]:
			definir_detalhe(0)
		else:
			_lod_acc += delta
			_lod_k += 1
			if _lod_k % (detalhe + 1) != 0:
				return
			delta = _lod_acc
			_lod_acc = 0.0
	var dt := delta * Relogio.fator(get_instance_id())
	if _congelado > 0.0:
		_congelado -= delta
		corpo.anim.speed_scale = 0.02
		if _congelado <= 0.0:
			corpo.anim.speed_scale = 1.0
		return
	_t_estado += dt
	_checar_fluido(dt)
	_gravar_rastro(delta)
	if luta:
		luta.processar(dt)
	match estado:
		"morto":
			_mover_morto(dt)
		"caido":
			_mover_caido(dt)
		"esquiva":
			_mover_esquiva(dt)
		"nadando":
			_mover_nadando(dt)
		"atordoado":
			_mover_atordoado(dt)
		"meditando":
			_mover_parado(dt)
		"montado":
			_mover_montado(dt)
		"rendido":
			_mover_rendido(dt)
		"voando":
			_mover_voando(dt)
		_:
			if detalhe >= 2 and estado == "normal":
				_mover_simples(dt)
			else:
				_mover_normal(dt)
	_registrar_visual()
	_regenerar(dt)
	_fome(dt)
	Consumo.processar(self, dt)
	_nao_afundar()
	_pedido_pulo = false
	_pedido_esquiva = false


# ---------------------------------------------------------------- corpo suave (1.5)
## A física anda a 60 passos por segundo (e, longe, a cada 2 ou 3 passos); a
## tela pode desenhar em outro ritmo. Sem isto o corpo anda aos trancos. O
## corpo que se vê fica entre a posição do passo anterior e a do último,
## pela fração de tempo até o próximo passo (um passo de atraso, invisível).
var _vis_ant := Vector3.ZERO
var _vis_cur := Vector3.ZERO
var _vis_ticks := 0
var _vis_passo := 1
var _vis_ok := false
## Liga e desliga para todo mundo (testes comparam com e sem).
static var corpo_suave := true


func _registrar_visual() -> void:
	_vis_ant = _vis_cur if _vis_ok else global_position
	_vis_cur = global_position
	_vis_passo = maxi(1, _vis_ticks)
	_vis_ticks = 0
	_vis_ok = true
	# pulo grande (teleporte, portal, carregar): não escorrega pelo caminho
	if _vis_ant.distance_squared_to(_vis_cur) > 16.0:
		_vis_ant = _vis_cur


## Onde o corpo aparece agora (a câmera segue isto).
func posicao_visual() -> Vector3:
	if corpo and is_instance_valid(corpo) and _vis_ok and corpo_suave:
		return corpo.global_position
	return global_position


func _process(_d: float) -> void:
	var _perfil_t := Perfil.t0()
	_process_medido(_d)
	Perfil.soma("pessoas", _perfil_t)


func _process_medido(_d: float) -> void:
	if not corpo_suave or not _vis_ok or corpo == null or not is_instance_valid(corpo):
		return
	if has_meta("corpo_fixo"):
		return
	if estado == "montado" or (_vis_ant == _vis_cur and _vis_cur == global_position):
		if corpo.position != Vector3.ZERO:
			corpo.position = Vector3.ZERO
		return
	var f := (float(_vis_ticks) + Engine.get_physics_interpolation_fraction()) / float(_vis_passo)
	var alvo_vis := _vis_ant.lerp(_vis_cur, clampf(f, 0.0, 1.0))
	# o quanto o corpo fica para trás de onde a física está agora
	var atras := alvo_vis - global_position
	if atras.length_squared() > 4.0:
		atras = Vector3.ZERO
	corpo.position = global_basis.inverse() * atras


const DEGRAU := 0.7


## Sobe degraus baixos (fundação de casa, calçada, pedra) andando, sem pular.
func _subir_degrau() -> void:
	if not is_on_wall() or querer_dir.length() < 0.2 or not (is_on_floor() or no_chao_antes):
		return
	var t := global_transform
	# degrau alto (fundação, calçada) ou de escada (37 cm, com o teto perto)
	for alto: float in [DEGRAU, 0.42]:
		if test_move(t, Vector3.UP * alto):
			continue
		var em_cima := t.translated(Vector3.UP * alto)
		# degrau largo: passo de 35 cm; escada íngreme (degraus de 25 cm): passo curto
		for passo: float in [0.35, 0.16]:
			var dir := Vector3(querer_dir.x, 0, querer_dir.z).normalized() * passo
			if test_move(em_cima, dir):
				continue
			var adiante := em_cima.translated(dir)
			var col := KinematicCollision3D.new()
			if test_move(adiante, Vector3.DOWN * (alto + 0.05), col) and col.get_normal().y > 0.7:
				var subir := alto - col.get_travel().length() + 0.02
				if subir > 0.05:
					global_position += Vector3.UP * subir + dir * 0.5
					return


## Se por algum motivo a pessoa ficou dentro do chão, volta para cima dele.
func _nao_afundar() -> void:
	if mundo == null or not mundo.dados.dentro(global_position.x, global_position.z):
		return
	var h := mundo.dados.altura(global_position.x, global_position.z)
	if global_position.y < h - 0.6 and estado != "nadando":
		global_position.y = h + 0.05
		velocity.y = maxf(velocity.y, 0.0)


func _mudar(novo: String, dur := 0.0) -> void:
	estado = novo
	_t_estado = 0.0
	_dur_estado = dur


func entrar_acao() -> void:
	if estado in ["normal", "ar"]:
		_mudar("acao")


func sair_acao() -> void:
	if estado == "acao":
		_mudar("normal")


## Desloca a pessoa (avanço de golpe, empurrão de magia).
func empurrar_se(v: Vector3) -> void:
	_desloc += v


## Empurrão com velocidade (golpe, onda de choque).
func impulso(v: Vector3) -> void:
	_empurrao += Vector3(v.x, 0, v.z)
	if v.y > 0.0:
		velocity.y = maxf(velocity.y, v.y)


func _aplicar_empurroes(_dt: float) -> void:
	if _empurrao.length() > 0.001:
		velocity.x += _empurrao.x
		velocity.z += _empurrao.z
		_empurrao = Vector3.ZERO
	if _desloc.length() > 0.0001:
		move_and_collide(Vector3(_desloc.x, 0, _desloc.z))
		_desloc = Vector3.ZERO


func _mover_normal(dt: float) -> void:
	var no_chao := is_on_floor()
	var pode_mover := estado in ["normal", "ar"]
	var defendendo := luta != null and luta.defendendo and estado == "normal"
	var dir := querer_dir if pode_mover else Vector3.ZERO
	var alvo_vel := VEL_TROTAR
	var correndo := false
	if defendendo:
		alvo_vel = VEL_DEFENDENDO
	elif querer_andar:
		alvo_vel = VEL_ANDAR
	elif querer_correr and dir.length() > 0.1 and atributos.estamina > 1.0:
		alvo_vel = VEL_CORRER
		correndo = true
	alvo_vel *= velocidade_mult() * float(_chao.get("velocidade", 1.0))
	var vh := Vector3(velocity.x, 0, velocity.z)
	var quer := dir * alvo_vel
	var acel := 14.0 if no_chao else 3.0
	if estado == "acao":
		acel = 10.0
	vh = vh.move_toward(quer, acel * maxf(alvo_vel, 3.0) * dt / 4.0)
	velocity.x = vh.x
	velocity.z = vh.z
	if correndo and no_chao:
		gastar_estamina(CUSTO_CORRER * dt)
		Evolucao.treinar(self, "estamina_max", 0.4 * dt)
	# no ar, com a Marca de voo: pular de novo começa a voar
	if pode_mover and _pedido_pulo and not no_chao and pode_voar():
		comecar_voo()
		return
	# pulo e esquiva
	if pode_mover and _pedido_pulo and no_chao and atributos.estamina > CUSTO_PULO and not defendendo:
		velocity.y = PULO
		gastar_estamina(CUSTO_PULO)
		corpo.tocar("pular_inicio", 0.08, 1.4, true)
		_mudar("ar")
		Sons.tocar_3d("pulo", global_position)
		no_chao = false
	var pode_esquivar := (pode_mover or (estado == "acao" and luta != null and luta.fase() != "ativo")) and no_chao
	if pode_esquivar and _pedido_esquiva and atributos.estamina >= CUSTO_ESQUIVA * 0.5:
		if luta:
			luta.cancelar()
		_comecar_esquiva(dir if dir.length() > 0.1 else querer_dir)
		return
	# gravidade
	if not no_chao:
		velocity.y -= GRAVIDADE * dt
		_vel_queda = maxf(_vel_queda, -velocity.y)
	_aplicar_empurroes(dt)
	# parado no chão (NPC): não precisa do motor de física neste quadro
	var parado := not eh_jogador and no_chao and absf(velocity.y) < 0.01 and Vector3(velocity.x, 0, velocity.z).length() < 0.05 \
		and quer.length() < 0.01 and _empurrao.length() < 0.001
	if parado:
		velocity = Vector3.ZERO
	elif detalhe > 0:
		# quadro espaçado: anda o tempo dos quadros que pulou
		var k := dt / maxf(get_physics_process_delta_time(), 0.0001)
		velocity *= k
		move_and_slide()
		velocity /= k
	else:
		move_and_slide()
	_subir_degrau()
	var agora_chao := is_on_floor()
	if agora_chao and not no_chao_antes:
		# golpe de queda: a pancada no chão (e sem dano de queda para quem bateu)
		if luta and luta.queda_ativa:
			luta.impacto_queda(_vel_queda)
			_vel_queda = minf(_vel_queda, 7.0)
		if _vel_queda > 7.0:
			corpo.tocar("aterrissar", 0.05, 1.6, true)
			Sons.tocar_3d("queda", global_position, -4.0)
			var leve := (ficha.get("equip", {}) as Dictionary).values().any(func(x: Variant) -> bool: return bool(Inventario.item(str(x)).get("queda_leve", false)))
			if _vel_queda > 14.0 and not leve:
				receber_dano((_vel_queda - 14.0) * 6.0, null, "queda")
		if estado == "ar":
			_mudar("normal")
		_vel_queda = 0.0
	if not agora_chao and estado == "normal" and velocity.y < -2.0:
		_mudar("ar")
	no_chao_antes = agora_chao
	# virar
	var olhar := querer_olhar if querer_olhar.length() > 0.1 else Vector3(velocity.x, 0, velocity.z)
	if estado == "acao":
		olhar = querer_olhar
	if olhar.length() > 0.2:
		_virar_para(olhar, dt, 12.0 if mirando or defendendo else 9.0)
	# água
	if mundo and global_position.y < mundo.nivel_agua(global_position.x, global_position.z) - fundo_nado():
		if luta:
			luta.cancelar()
		_mudar("nadando")
		corpo.tocar("nadar", 0.3)
		return
	if estado in ["normal", "ar"]:
		if defendendo and agora_chao:
			corpo.tocar("guarda", 0.12)
		else:
			_animar_locomocao(agora_chao, vh.length(), correndo)
	_passos(dt, agora_chao, vh.length(), correndo)


## Longe do jogador: anda pelo chão sem o motor de física (barato). Num piso
## (casa, ponte) fica na altura em que está; no chão aberto segue o terreno.
func _mover_simples(dt: float) -> void:
	if not is_nan(alvo_altura) and absf(alvo_altura - global_position.y) > 0.35:
		_mover_normal(dt)
		return
	var dir := Vector3(querer_dir.x, 0, querer_dir.z)
	var vel := 0.0
	if dir.length() > 0.1:
		dir = dir.normalized()
		vel = (VEL_ANDAR if querer_andar else (VEL_CORRER if querer_correr else VEL_TROTAR)) * velocidade_mult()
	velocity = dir * vel
	var p := global_position + velocity * dt
	if mundo:
		var h := mundo.altura(p.x, p.z)
		var acima := global_position.y - h
		if acima < 0.4 or acima > 3.0:
			p.y = h
	global_position = p
	no_chao_antes = true
	var olhar := querer_olhar if querer_olhar.length() > 0.1 else dir
	if olhar.length() > 0.2:
		_virar_para(olhar, dt, 9.0)
	_animar_locomocao(true, vel, querer_correr)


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
	return "guarda" if em_combate > 0.0 else "parado"


func _passos(dt: float, no_chao: bool, vel: float, correndo: bool) -> void:
	if not no_chao or vel < 0.5:
		_t_passo = 0.0
		return
	_t_passo -= dt
	if _t_passo <= 0.0:
		_t_passo = 0.27 if correndo else (0.34 if vel > VEL_ANDAR * 1.3 else 0.5)
		var som := "passo"
		if mundo:
			_chao = mundo.chao_em(global_position)
			som = str(_chao.get("som_passo", "passo"))
			var inc := mundo.dados.inclinacao(global_position.x, global_position.z)
			if inc > 0.25:
				som = "passo_pedra"
		Sons.tocar_3d(som, global_position, -10.0 if not correndo else -6.0)


func _virar_para(dir: Vector3, dt: float, rapidez: float) -> void:
	var alvo_ang := atan2(-dir.x, -dir.z)
	rotation.y = lerp_angle(rotation.y, alvo_ang, clampf(rapidez * dt, 0.0, 1.0))


func _comecar_esquiva(dir: Vector3) -> void:
	gastar_estamina(CUSTO_ESQUIVA * float(Equipamento.calc(self).get("custo_esquiva", 1.0)))
	if Equipamento.tem_especial(self, "imagem_residual"):
		VFX.imagem_residual(self)
		set_meta("imagem_residual_ate", Time.get_ticks_msec() / 1000.0 + 1.4)
	if dir.length() < 0.1:
		dir = global_transform.basis.z   # para trás
	_dir_esquiva = Vector3(dir.x, 0, dir.z).normalized()
	rotation.y = atan2(-_dir_esquiva.x, -_dir_esquiva.z)
	corpo.tocar("rolar", 0.06, 1.65, true)
	Sons.tocar_3d("esquiva", global_position, -3.0)
	_mudar("esquiva")
	acao_comecou.emit(self, "esquiva")


func _mover_esquiva(dt: float) -> void:
	var dur := 0.82
	var p := _t_estado / dur
	invencivel = p > 0.06 and p < 0.62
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
	var ag := mundo.agua_em(global_position.x, global_position.z) if mundo else {"nivel": 0.0, "corrente": Vector3.ZERO, "fluido": "agua"}
	var nivel: float = ag["nivel"]
	var alvo_y := nivel - fundo_nado() + 0.1
	velocity.y = lerpf(velocity.y, (alvo_y - global_position.y) * 3.0, clampf(4.0 * dt, 0.0, 1.0))
	var fl := Registro.obter("fluidos", str(ag["fluido"])) if Registro.existe("fluidos", str(ag["fluido"])) else {}
	var vh := querer_dir * VEL_NADAR * velocidade_mult() * float(fl.get("nado", 1.0)) + (ag["corrente"] as Vector3)
	velocity.x = lerpf(velocity.x, vh.x, clampf(3.0 * dt, 0.0, 1.0))
	velocity.z = lerpf(velocity.z, vh.z, clampf(3.0 * dt, 0.0, 1.0))
	move_and_slide()
	if querer_dir.length() > 0.1:
		_virar_para(querer_dir, dt, 5.0)
		corpo.tocar("nadar", 0.3)
	else:
		corpo.tocar("boiar", 0.3)
	gastar_estamina(3.0 * dt * querer_dir.length())
	if mundo and mundo.dados.altura(global_position.x, global_position.z) > nivel - fundo_nado() + 0.25:
		_mudar("normal")


var _t_fluido := 0.0
var _t_perigo := 0.0
var _atacantes := {}      # quem bateu nesta pessoa há pouco (para a afinidade de quem luta junto)
var _chao: Dictionary = {}   # material do chão sob os pés (atualizado a cada passo)
var _perigos: Array = []


## Lava, ácido e outros fluidos põem o estado deles em quem entra.
func _checar_fluido(dt: float) -> void:
	_t_fluido -= dt
	if mundo == null or _t_fluido > 0.0 or estado == "morto":
		return
	_t_fluido = 0.5
	var ag := mundo.agua_em(global_position.x, global_position.z)
	if global_position.y > float(ag["nivel"]) - 0.05:
		return
	var id := str(ag["fluido"])
	if not Registro.existe("fluidos", id):
		return
	var est := str(Registro.obter("fluidos", id).get("estado", ""))
	if est != "" and estados:
		estados.por(est, null, 3.0)


func _mover_parado(dt: float) -> void:
	velocity.x = move_toward(velocity.x, 0, 10.0 * dt)
	velocity.z = move_toward(velocity.z, 0, 10.0 * dt)
	if not is_on_floor():
		velocity.y -= GRAVIDADE * dt
	move_and_slide()


func _mover_atordoado(dt: float) -> void:
	_aplicar_empurroes(dt)
	velocity.x = move_toward(velocity.x, 0, 9.0 * dt)
	velocity.z = move_toward(velocity.z, 0, 9.0 * dt)
	if not is_on_floor():
		velocity.y -= GRAVIDADE * dt
	move_and_slide()
	if _t_estado >= _dur_estado:
		_mudar("normal")


func _mover_caido(dt: float) -> void:
	_mover_morto(dt)
	if _t_estado >= (Rendicao.n("derrotado_seg") if not eh_jogador else TEMPO_CAIDO):
		_levantar()


func _levantar() -> void:
	atributos.vida = atributos.valor("vida_max") * 0.15
	corpo.tocar("deitado_levantar", 0.2, 1.0, true)
	_mudar("atordoado", 1.6)
	levantou.emit(self)
	Barramento.emitir("levantou", {"alvo": ficha.get("id", ""), "posicao": global_position})


func _mover_morto(dt: float) -> void:
	_aplicar_empurroes(dt)
	velocity.x = move_toward(velocity.x, 0, 8.0 * dt)
	velocity.z = move_toward(velocity.z, 0, 8.0 * dt)
	if not is_on_floor():
		velocity.y -= GRAVIDADE * dt
	move_and_slide()


func velocidade_mult() -> float:
	var v := clampf(0.75 + atributos.valor("velocidade") / 40.0, 0.5, 2.5)
	# dentro da armadura gigante: mais lento e pesado
	if colosso != null and is_instance_valid(colosso) and colosso.ativo():
		v *= colosso.lentidao
	return v


func velocidade_golpe() -> float:
	return clampf(0.8 + atributos.valor("agilidade") / 50.0, 0.6, 2.0)


func gastar_estamina(q: float) -> void:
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
	if estado in ["morto", "caido"]:
		return
	em_combate = maxf(0.0, em_combate - dt)
	_t_sem_gastar += dt
	var a := atributos
	if _t_sem_gastar > 0.8:
		a.estamina = minf(a.valor("estamina_max"), a.estamina + a.valor("regen_estamina") * dt)
	var fora_combate := 1.0 if em_combate <= 0.0 else 0.35
	# dentro da armadura gigante a energia não volta: só gasta
	if colosso == null or not is_instance_valid(colosso) or not colosso.ativo():
		a.energia = minf(a.valor("energia_max"), a.energia + a.valor("regen_energia") * dt)
	a.vida = minf(a.valor("vida_max"), a.vida + a.valor("regen_vida") * dt * fora_combate)


## Fome (necessidade básica): vai de 100 (cheia) a 0 em DIAS_FOME dias do mundo,
## mais rápido correndo ou lutando. Com fome zerada a vida para de voltar, a
## estamina cai um pouco e a vida desce devagar até 10% — a fome sozinha não mata.
func _fome(dt: float) -> void:
	if estado == "morto" or Relogio.pausado:
		return
	var f := float(ficha.get("fome", 100.0))
	var ritmo := 1.5 if querer_correr or em_combate > 0.0 else 1.0
	_t_perigo -= dt
	if _t_perigo <= 0.0 and mundo:
		_t_perigo = 2.0
		_perigos = mundo.perigos_em(global_position)
		# a roupa protege do clima (ITENS 04): proteção 1 tira o efeito todo;
		# bebida fria ou comida quente mexem na temperatura do corpo (ITENS 05)
		var calor := _perigos.has("calor") and Equipamento.protecao_clima(self, "calor") < 1.0 and float(ficha.get("temperatura", 50.0)) > 60.0
		if calor:
			atributos.por_mod("calor", "regen_estamina", "multiplicar", lerpf(0.7, 1.0, Equipamento.protecao_clima(self, "calor")))
		elif atributos.tem_fonte("calor"):
			atributos.tirar_mod("calor")
	_temperatura(dt)
	if _perigos.has("frio") and float(ficha.get("temperatura", 50.0)) < 40.0:
		ritmo *= lerpf(1.5, 1.0, Equipamento.protecao_clima(self, "frio"))
	f = maxf(0.0, f - dt * Relogio.escala * ritmo * 100.0 / (DIAS_FOME * Relogio.mpd()))
	_sede(dt, ritmo)
	ficha["fome"] = f
	var faminto := f <= 0.0
	if faminto != atributos.tem_fonte("fome"):
		if faminto:
			atributos.por_mod("fome", "regen_vida", "multiplicar", 0.0)
			atributos.por_mod("fome", "estamina_max", "multiplicar", 0.8)
			atributos.por_mod("fome", "regen_estamina", "multiplicar", 0.7)
		else:
			atributos.tirar_mod("fome")
	if faminto:
		var minimo := atributos.valor("vida_max") * 0.1
		if atributos.vida > minimo:
			atributos.vida = maxf(minimo, atributos.vida - dt * Relogio.escala * 0.05)


## Sede (ITENS 05): como a fome, mais rápida e mais ainda no calor. Zerada,
## a estamina volta devagar e a vida desce devagar até 10%.
func _sede(dt: float, ritmo: float) -> void:
	var s := float(ficha.get("sede", 100.0))
	var horas := float(Registro.obter("necessidades", "sede").get("horas_para_esvaziar", 60.0)) if Registro.existe("necessidades", "sede") else 60.0
	if float(ficha.get("temperatura", 50.0)) > 70.0:
		ritmo *= 2.0
	s = maxf(0.0, s - dt * Relogio.escala * ritmo * 100.0 / (horas * 60.0))
	ficha["sede"] = s
	var seco := s <= 0.0
	if seco != atributos.tem_fonte("sede"):
		if seco:
			atributos.por_mod("sede", "regen_estamina", "multiplicar", 0.5)
			atributos.por_mod("sede", "regen_energia", "multiplicar", 0.6)
		else:
			atributos.tirar_mod("sede")
	if seco:
		var minimo := atributos.valor("vida_max") * 0.1
		if atributos.vida > minimo:
			atributos.vida = maxf(minimo, atributos.vida - dt * Relogio.escala * 0.08)


## Temperatura do corpo (0 frio, 50 bem, 100 calor): vai para a do lugar
## (bioma, noite, neve, água) devagar; a roupa protege; comida e bebida mexem.
## Muito frio: mais lento; muito calor: mais sede (em _sede).
func _temperatura(dt: float) -> void:
	var alvo := 50.0
	if _perigos.has("frio"):
		alvo = lerpf(15.0, 50.0, Equipamento.protecao_clima(self, "frio"))
	elif _perigos.has("calor"):
		alvo = lerpf(85.0, 50.0, Equipamento.protecao_clima(self, "calor"))
	if mundo and global_position.y < mundo.nivel_agua(global_position.x, global_position.z) - 0.5:
		alvo -= 15.0
	var t := float(ficha.get("temperatura", 50.0))
	t = move_toward(t, alvo, dt * 0.35)
	ficha["temperatura"] = t
	var frio := t < 28.0
	if frio != atributos.tem_fonte("temperatura_fria"):
		if frio:
			atributos.por_mod("temperatura_fria", "velocidade", "multiplicar", 0.85)
			atributos.por_mod("temperatura_fria", "agilidade", "multiplicar", 0.85)
		else:
			atributos.tirar_mod("temperatura_fria")


## Bebe (`q` de 0 a 100).
func beber(q: float) -> void:
	ficha["sede"] = clampf(float(ficha.get("sede", 100.0)) + q, 0.0, 100.0)


## Come algo (a comida de verdade chega com os itens). `q` de 0 a 100.
func comer(q: float) -> void:
	ficha["fome"] = clampf(float(ficha.get("fome", 100.0)) + q, 0.0, 100.0)
	_fome(0.0)


## Um golpe chegou (soco, chute, magia física…). Devolve o que aconteceu.
func receber_golpe(info: Dictionary) -> Dictionary:
	var de_v: Variant = info.get("de")
	var de: Node = de_v if de_v != null and is_instance_valid(de_v) else null
	if estado == "morto":
		return {"resultado": "nada"}
	if invencivel:
		Evolucao.treinar(self, "agilidade", 1.5)
		Barramento.emitir("esquivou", {"alvo": ficha.get("id", ""), "posicao": global_position})
		return {"resultado": "esquivou"}
	# a imagem residual (Botas de Cronávia) leva o próximo golpe de perto
	if has_meta("imagem_residual_ate") and not bool(info.get("magia", false)) and Time.get_ticks_msec() / 1000.0 < float(get_meta("imagem_residual_ate")):
		remove_meta("imagem_residual_ate")
		VFX.quebrar_imagem(self)
		Barramento.emitir("esquivou", {"alvo": ficha.get("id", ""), "posicao": global_position, "imagem": true})
		return {"resultado": "imagem", "dano": 0.0}
	if estado == "rendido" and de is Pessoa:
		sair_rendicao("atacado")
	em_combate = 6.0
	if de is Pessoa:
		(de as Pessoa).em_combate = 6.0
		if ultimo_agressor != de:
			Memoria.lembrar(ficha, {"tipo": "atacado", "quem": Relacoes._id_de(de as Pessoa), "nome": str((de as Pessoa).ficha.get("nome", "")), "peso": 2.0})
		if ultimo_agressor != de and Sociedade.atual:
			Sociedade.atual.golpe(de as Pessoa, self)
		ultimo_agressor = de
		Relacoes.mudar_afinidade(self, de as Pessoa, -clampf(float(info.get("dano", 5.0)) * 0.4, 0.5, 15.0))
		# quem bate no mesmo inimigo junto vai ganhando afinidade
		var agora := Time.get_ticks_msec()
		for idv: int in _atacantes.keys():
			var outro: Variant = instance_from_id(idv)
			if outro is Pessoa and outro != de and is_instance_valid(outro) and agora - int(_atacantes[idv]) < 6000 and not Relacoes.hostil(outro as Pessoa, de as Pessoa):
				Relacoes.mudar_afinidade(de as Pessoa, outro as Pessoa, 0.8)
				Relacoes.mudar_afinidade(outro as Pessoa, de as Pessoa, 0.8)
		_atacantes[de.get_instance_id()] = agora
	var dir: Vector3 = info.get("dir", Vector3.ZERO)
	var ponto: Vector3 = info.get("ponto", global_position + Vector3(0, 1.2 * _esc, 0))
	# armadura gigante: apanha antes de quem está dentro
	if colosso != null and is_instance_valid(colosso) and colosso.ativo() and estado != "caido":
		var sobra := colosso.absorver(float(info.get("dano", 0.0)))
		VFX.impacto("faisca_forte", ponto + Vector3(0, 1.0, 0), dir)
		Barramento.emitir("dano", {"alvo": ficha.get("id", ""), "origem": _id_de(de), "valor": float(info.get("dano", 0.0)) - sobra, "posicao": ponto, "tipo": "colosso"})
		if sobra <= 0.0:
			return {"resultado": "absorvido", "dano": float(info.get("dano", 0.0))}
		info = info.duplicate()
		info["dano"] = sobra
	# caído: quem bate num derrotado escolhe terminar
	if estado == "caido":
		VFX.impacto(str(info.get("efeito", "faisca")), ponto, dir)
		morrer(de)
		return {"resultado": "matou"}
	var r := luta.defender_golpe(info) if luta else {"dano": info["dano"], "resultado": "acerto"}
	var res := str(r["resultado"])
	if res == "aparado":
		var perfeito := bool(r.get("perfeito", false))
		Sons.tocar_3d("aparo_perfeito" if perfeito else "aparar", ponto, 0.0)
		VFX.impacto("aparar", ponto, dir)
		Evolucao.treinar(self, "percepcao", 2.5 if perfeito else 1.5)
		Evolucao.treinar(self, "agilidade", 0.5)
		congelar(0.12 if not perfeito else 0.2)
		if de is Pessoa:
			(de as Pessoa).congelar(0.12 if not perfeito else 0.2)
		if perfeito:
			# aparo perfeito: brilho, fôlego de volta e o evento próprio
			atributos.estamina = minf(atributos.valor("estamina_max"), atributos.estamina + Rendicao.n("aparo_perfeito_estamina"))
			VFX.anel(ponto, dir if dir.length() > 0.1 else Vector3.FORWARD, Color(1.0, 0.85, 0.35), 0.9, 0.25)
			VFX.faiscas(ponto, -dir if dir.length() > 0.1 else Vector3.UP, Color(1.0, 0.9, 0.5), 18, 0.9)
		Barramento.emitir("aparou", {"alvo": ficha.get("id", ""), "origem": _id_de(de), "posicao": ponto, "perfeito": perfeito})
		if perfeito:
			Barramento.emitir("aparo_perfeito", {"alvo": ficha.get("id", ""), "origem": _id_de(de), "posicao": ponto, "jogador": eh_jogador})
		return {"resultado": "aparado", "dano": 0.0, "perfeito": perfeito}
	var dano := float(r["dano"])
	# postura (ITENS 03): golpe enche; cheia, cambaleia
	if luta and float(info.get("postura", 0.0)) > 0.0 and res != "aparado":
		luta.receber_postura(float(info["postura"]))
	# defesa e resistência (rompe-armadura ignora parte)
	var rompe := clampf(float(info.get("perfura_armadura", 0.0)), 0.0, 1.0)
	var def := (atributos.valor("defesa") + atributos.valor("resistencia") * 0.5) * (1.0 - rompe)
	dano *= 1.0 - def / (def + 60.0)
	# o que está vestido: defesa por tipo de dano e absorção (ITENS 04)
	var tipo_dano := Equipamento.tipo_do_golpe(info)
	dano = lerpf(Equipamento.reduzir(self, dano, tipo_dano), dano, rompe)
	if not bool(info.get("leve", false)):
		Equipamento.desgastar(self, dano)
	# montado: a montaria leva parte do golpe (ITENS: dano compartilhado)
	if montaria != null and is_instance_valid(montaria) and montaria.viva() and not bool(info.get("leve", false)):
		var parte := dano * Rendicao.n("montado_divide")
		if parte > 0.0:
			montaria.receber_dano(parte, de, "golpe")
			dano -= parte
	var dano_real := minf(dano, maxf(atributos.vida, 0.0))
	atributos.vida -= dano
	levou_golpe.emit(self, dano, de)
	Evolucao.treinar(self, "resistencia", 0.6)
	if res == "defendido":
		Sons.tocar_3d("defesa", ponto, -2.0)
		VFX.impacto("defesa", ponto, dir)
		Evolucao.treinar(self, "defesa", 0.6)
		_empurrao += dir * float(info.get("empurrao", 1.0)) * 0.3
	elif bool(info.get("leve", false)):
		# dano contínuo (feixe, campo): sem parar a pessoa a cada toque
		_empurrao += dir * float(info.get("empurrao", 0.0)) * 0.5
	else:
		var forte := bool(info.get("forte", false))
		# o som muda com o material do golpe (corte agudo, impacto grave)
		var tom := {"corte": 1.25, "perfura": 1.4, "impacto": 0.85}.get(tipo_dano, 1.0) as float
		Sons.tocar_3d("acerto_forte" if forte else "acerto", ponto, 0.0, tom)
		VFX.impacto(str(info.get("efeito", "faisca")), ponto, dir)
		var emp := float(info.get("empurrao", 1.0)) / clampf(atributos.valor("resistencia") / 10.0, 0.6, 3.0)
		emp *= 1.0 - float(Equipamento.calc(self).get("impacto", 0.0)) / 100.0
		if luta:
			luta.cancelar()
		if montaria != null and is_instance_valid(montaria):
			# em cima da montaria: só cai com empurrão forte ou guarda quebrada
			if emp > Rendicao.n("montado_queda") or res == "guarda_quebrada":
				var b := montaria
				desmontar()
				_empurrao += dir * emp
				corpo.tocar("arremessado", 0.05, 1.2, true)
				_mudar("atordoado", 0.9)
				Barramento.emitir("caiu_da_montaria", {"alvo": ficha.get("id", ""), "origem": _id_de(de), "montaria": b.ficha.get("id", ""), "posicao": global_position})
			congelar(0.07)
		elif res == "guarda_quebrada":
			_empurrao += dir * emp
			corpo.tocar("arremessado", 0.05, 1.3, true)
			_mudar("atordoado", 0.9)
		elif emp > 4.5:
			_empurrao += dir * emp
			corpo.tocar("arremessado", 0.05, 1.2, true)
			_mudar("atordoado", 0.85)
		else:
			_empurrao += dir * emp
			_t_golpe_cabeca = not _t_golpe_cabeca
			corpo.tocar("golpe_cabeca" if _t_golpe_cabeca else "golpe_peito", 0.04, 1.5, true)
			_mudar("atordoado", 0.32 if not forte else 0.5)
		congelar(0.07 if not forte else 0.11)
		if de is Pessoa:
			(de as Pessoa).congelar(0.06 if not forte else 0.1)
	if de is Pessoa and de != self:
		var quem := de as Pessoa
		var treino := 0.15 if bool(ficha.get("boneco", false)) else 1.0
		if str(info.get("tipo")) == "magia":
			Evolucao.treinar(quem, "fluxo", 0.5 * treino)
			Evolucao.treinar(quem, "forca_funcional", 0.4 * treino)
		else:
			Evolucao.treinar(quem, "forca", (1.3 if str(info.get("tipo")) == "chute" else 1.0) * treino)
		if str(info.get("tipo")) == "chute":
			Evolucao.treinar(quem, "agilidade", 0.3 * treino)
		Evolucao.ganhar_xp(quem, dano_real * (0.5 if treino >= 1.0 else 0.12), "luta")
	Barramento.emitir("dano", {"origem": _id_de(de), "alvo": ficha.get("id", ""), "valor": dano, "tipo": str(info.get("tipo", "golpe")),
		"tipo_dano": tipo_dano, "resultado": res, "posicao": ponto})
	if atributos.vida <= 0.0:
		_derrotar(de)
	return {"resultado": res, "dano": dano}


static func _id_de(n: Node) -> String:
	if n is Pessoa:
		return str((n as Pessoa).ficha.get("id", ""))
	return ""


## Dano direto (queda, energia que acabou, magia que não é golpe).
func receber_dano(dano: float, de: Node, tipo := "golpe") -> void:
	if estado == "morto" or (invencivel and tipo != "energia"):
		return
	if estado == "caido" and tipo != "energia":
		morrer(de)
		return
	# armadura gigante segura o dano de fora (o gasto de energia não)
	if colosso != null and is_instance_valid(colosso) and colosso.ativo() and tipo not in ["energia", "queda", "fome"]:
		dano = colosso.absorver(dano)
		if dano <= 0.0:
			return
	atributos.vida -= dano
	levou_golpe.emit(self, dano, de)
	Barramento.emitir("dano", {"origem": _id_de(de), "alvo": ficha.get("id", ""), "valor": dano, "tipo": tipo, "posicao": global_position})
	if atributos.vida <= 0.0:
		if tipo == "queda":
			morrer(de)
		else:
			atributos.vida = 0.0
			_derrotar(de)    # quem gasta a vida toda em magia desmaia


## Vida acabou numa luta: a pessoa cai derrotada. Quem venceu decide se termina.
func _derrotar(por: Node) -> void:
	if estado in ["caido", "morto"]:
		return
	if bool(ficha.get("boneco", false)):
		atributos.vida = atributos.valor("vida_max")
		return
	atributos.vida = 0.0
	if luta:
		luta.cancelar()
	_mudar("caido")
	invencivel = false
	corpo.tocar("morrer", 0.1, 1.0, true)
	Sons.tocar_3d("queda", global_position)
	VFX.poeira(global_position + Vector3(0, 0.2, 0), 0.8)
	if por is Pessoa and por != self:
		Evolucao.ganhar_xp(por as Pessoa, Evolucao.xp_derrota(por as Pessoa, self), "vitoria")
	Barramento.emitir("derrota", {"alvo": ficha.get("id", ""), "origem": _id_de(por), "posicao": global_position})
	derrotada.emit(self, por)


func morrer(de: Node = null) -> void:
	if estado == "morto":
		return
	# a Marca da Fênix (e parecidas) impede a morte uma vez
	if marcas and marcas.impedir_morte():
		atributos.vida = atributos.valor("vida_max") * 0.5
		_mudar("normal")
		corpo.tocar("deitado_levantar", 0.1, 1.2, true)
		return
	atributos.vida = 0.0
	if luta:
		luta.cancelar()
	var ja_no_chao := estado == "caido"
	_mudar("morto")
	if not ja_no_chao:
		corpo.tocar("morrer", 0.1, 1.0, true)
	Sons.tocar_3d("morte", global_position)
	collision_layer = 0
	remove_from_group("alvos")
	Barramento.emitir("morte", {"alvo": ficha.get("id", ""), "origem": _id_de(de), "posicao": global_position,
		"nome": ficha.get("nome", ""), "nivel": ficha.get("nivel", 1), "bicho": eh_bicho(), "motivo": str(ficha.get("motivo_morte", ""))})
	if marcas:
		marcas.limpar_tudo()
	if estados:
		estados.limpar()
	morreu.emit(self)


## Guarda aberta (foi aparado, errou um chute): fica parado um instante.
func atordoar(seg: float, _motivo := "") -> void:
	if estado in ["morto", "caido"]:
		return
	if luta:
		luta.cancelar()
	corpo.tocar("golpe_peito", 0.05, 0.8, true)
	_mudar("atordoado", seg)


## Parada curtinha no impacto (dá peso ao golpe).
func congelar(seg: float) -> void:
	_congelado = maxf(_congelado, seg)


func comecar_meditacao() -> void:
	if estado != "normal" or not is_on_floor():
		return
	_mudar("meditando")
	corpo.tocar("meditar", 0.4)


func parar_meditacao() -> void:
	if estado == "meditando":
		_mudar("normal")


## Voo de pessoa (Marca com o especial "voar"): sobe segurando pular, desce
## segurando esquivar, anda pelo ar como no chão (um pouco mais rápido).
var altura_voo_p := 0.0


func pode_voar() -> bool:
	return marcas != null and not marcas.especial("voar").is_empty()


func comecar_voo() -> void:
	if not pode_voar() or estado in ["morto", "caido", "rendido", "montado"]:
		return
	var chao := mundo.altura(global_position.x, global_position.z) if mundo else global_position.y
	altura_voo_p = maxf(1.5, global_position.y - chao)
	_mudar("voando")
	Barramento.emitir("voou", {"alvo": ficha.get("id", ""), "posicao": global_position})


func parar_voo() -> void:
	if estado == "voando":
		_mudar("ar")


func _mover_voando(dt: float) -> void:
	if not pode_voar():
		parar_voo()
		return
	var chao := mundo.altura(global_position.x, global_position.z) if mundo else 0.0
	if mundo:
		chao = maxf(chao, mundo.nivel_agua(global_position.x, global_position.z))
	if querer_subir:
		altura_voo_p = minf(altura_voo_p + 6.0 * dt, 80.0)
	elif querer_descer:
		altura_voo_p = maxf(0.0, altura_voo_p - 8.0 * dt)
	velocity.y = clampf((chao + altura_voo_p - global_position.y) * 2.0, -8.0, 6.0)
	if altura_voo_p <= 0.05:
		velocity.y = -4.0
	var alvo := querer_dir * VEL_CORRER * velocidade_mult() * (1.25 if querer_correr else 0.8)
	var vh := Vector3(velocity.x, 0, velocity.z).move_toward(alvo, 9.0 * dt)
	velocity.x = vh.x
	velocity.z = vh.z
	move_and_slide()
	if vh.length() > 0.3:
		_virar_para(vh, dt, 6.0)
	corpo.tocar("no_ar", 0.25)
	if altura_voo_p <= 0.05 and (is_on_floor() or global_position.y - chao < 0.2):
		_mudar("normal")


## Rende-se (ver Rendicao): ajoelha e espera quem venceu decidir.
func render_se(para: Pessoa) -> void:
	if montaria:
		desmontar()
	if luta:
		luta.cancelar()
		luta.parar_defesa()
	if conjurador and conjurador.conjurando():
		conjurador.cancelar()
	uso_atual = {}
	rendido_a = para
	if has_meta("rendicao_aceita"):
		remove_meta("rendicao_aceita")
	_mudar("rendido")
	querer_dir = Vector3.ZERO
	corpo.tocar("agachado", 0.3)
	_rotulo_rendido(true)


## Sai da rendição (o vencedor foi embora, o tempo passou, apanhou ou o jogador levantou).
func sair_rendicao(motivo := "") -> void:
	if estado != "rendido":
		return
	var quem := rendido_a
	rendido_a = null
	_mudar("normal")
	corpo.tocar("parado", 0.3)
	_rotulo_rendido(false)
	# NPC solto foge um pouco de quem venceu (menos quando foi atacado: aí briga)
	if motivo != "atacado" and quem != null and is_instance_valid(quem) and not eh_jogador and estados:
		estados.por("medo", null, 6.0)
		if estados.tem("medo"):
			estados.ativos["medo"]["de"] = quem
	Barramento.emitir("saiu_rendicao", {"alvo": ficha.get("id", ""), "motivo": motivo, "posicao": global_position})


func _mover_rendido(dt: float) -> void:
	_mover_parado(dt)
	corpo.tocar("agachado", 0.3)
	var q := rendido_a
	if q == null or not is_instance_valid(q) or not q.viva():
		sair_rendicao("livre")
		return
	var longe := q.global_position.distance_to(global_position) > Rendicao.n("raio_rendido")
	# quem venceu foi embora: aceitou (prende, leva o ouro ou só poupa)
	if longe and not has_meta("rendicao_aceita"):
		Rendicao.aceitar(q, self, q.eh_jogador)
	if longe or _t_estado > Rendicao.n("rendido_seg"):
		sair_rendicao("livre")
		return
	# o jogador levanta andando, depois que decidiram (ou de 5 s)
	if eh_jogador and (has_meta("rendicao_aceita") or _t_estado > 5.0) and _t_estado > 1.5 and querer_dir.length() > 0.3:
		sair_rendicao("levantou")


func _rotulo_rendido(mostrar: bool) -> void:
	var l := get_node_or_null("RotuloRendido") as Label3D
	if not mostrar:
		if l:
			l.queue_free()
		return
	if eh_jogador:
		return
	if l == null:
		l = Label3D.new()
		l.name = "RotuloRendido"
		l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		l.font_size = 22
		l.pixel_size = 0.004
		l.outline_size = 6
		l.modulate = Color(0.95, 0.95, 0.9)
		l.no_depth_test = true
		l.visibility_range_end = 25.0
		add_child(l)
	l.text = "rendido"
	l.position = Vector3(0, 1.75 * escala(), 0)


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
	f["estado"] = estado if estado in ["morto", "caido"] else "normal"
	return f
