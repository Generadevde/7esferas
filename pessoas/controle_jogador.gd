class_name ControleJogador
extends Node
## Lê o teclado e o mouse e preenche as intenções da Pessoa do jogador.
## As ações de luta e magia (etapas 2 e 3) entram por `acoes`.

signal acao_pedida(acao: String)

var pessoa: Pessoa
var camera: CameraOmbro
var ativo := true
## Ações que só avisam (a luta e a magia escutam acao_pedida).
const ACOES := ["pocao_1", "pocao_2", "arma_1", "arma_2", "arma_3", "interagir", "meditar", "companheiros"]


func _init() -> void:
	name = "ControleJogador"


func _unhandled_input(e: InputEvent) -> void:
	if not ativo or pessoa == null:
		return
	if e is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		var m := e as InputEventMouseMotion
		camera.girar(m.relative.x, m.relative.y)
		return
	if e.is_action_pressed("camera"):
		camera.trocar_pessoa()
	elif e.is_action_pressed("pular") and pessoa.montaria == null:
		pessoa.pedir_pulo()
	elif e.is_action_pressed("esquivar") and pessoa.montaria == null and pessoa.estado != "voando":
		pessoa.pedir_esquiva()
	elif e.is_action_pressed("soco") or e.is_action_pressed("chute") or e.is_action_pressed("empurrao"):
		if Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
			return
		var a := "soco" if e.is_action_pressed("soco") else ("chute" if e.is_action_pressed("chute") else "empurrao")
		if pessoa.estado == "meditando":
			return
		# o ataque: apertar = leve; segurar = forte; arco: segura e solta
		if a == "soco":
			pessoa.luta.apertar_ataque()
		else:
			pessoa.luta.pedir(a)
		acao_pedida.emit(a)
	elif e.is_action_released("soco"):
		pessoa.luta.soltar_ataque(camera.ponto_mira())
	elif e.is_action_pressed("rendicao"):
		_t_rendicao = 0.0
		_segurando_rendicao = true
	elif e.is_action_released("rendicao"):
		# tocar: pede que o inimigo da frente se renda (segurar: se rende, ver _physics_process)
		if _segurando_rendicao and _t_rendicao < Rendicao.n("segurar_render"):
			pedir_rendicao()
		_segurando_rendicao = false
	else:
		for i in SLOTS_MAGIA.size():
			var am: String = SLOTS_MAGIA[i]
			if e.is_action_pressed(am):
				_usar_magia(i)
				acao_pedida.emit(am)
				return
			if e.is_action_released(am):
				pessoa.conjurador.soltar()
				return
		for a: String in ACOES:
			if e.is_action_pressed(a):
				if Input.mouse_mode != Input.MOUSE_MODE_CAPTURED and a in ["soco", "chute"]:
					Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
					return
				# atalhos de item (Z, X): comer, beber, poção
				if a in ["pocao_1", "pocao_2"]:
					var txt := Consumo.usar_rapido(pessoa, 0 if a == "pocao_1" else 1)
					Barramento.emitir("aviso_jogador", {"texto": txt})
				# atalhos de arma (Q, E, R)
				if a in ["arma_1", "arma_2", "arma_3"]:
					var txt2 := Inventario.usar_atalho_arma(pessoa, ["arma_1", "arma_2", "arma_3"].find(a))
					Barramento.emitir("aviso_jogador", {"texto": txt2})
				acao_pedida.emit(a)
				return


const SLOTS_MAGIA := ["magia_1", "magia_2", "magia_3", "magia_4", "magia_q", "magia_e", "magia_r"]


func _usar_magia(slot: int) -> void:
	if Input.mouse_mode != Input.MOUSE_MODE_CAPTURED and not Fotografo.ativo:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		return
	var c := pessoa.conjurador
	var id := c.id_do_slot(slot)
	var motivo := c.motivo(id)
	if motivo != "":
		Barramento.emitir("magia_negada", {"slot": slot, "motivo": motivo, "alvo": str(pessoa.ficha.get("id", ""))})
		return
	var cam := camera
	c.usar(id, cam.ponto_mira(), cam.alvo_na_mira(), func() -> Vector3: return cam.ponto_mira())


var _t_rendicao := 0.0
var _segurando_rendicao := false


## Pede rendição ao inimigo mais perto na frente. Devolve o que aconteceu.
func pedir_rendicao() -> String:
	var alvo := inimigo_perto(true)
	if alvo == null:
		Barramento.emitir("aviso_jogador", {"texto": "Ninguém para pedir rendição."})
		return ""
	var r := Rendicao.pedir(pessoa, alvo)
	var nome := str(alvo.ficha.get("nome", ""))
	match r:
		"aceitou":
			Barramento.emitir("aviso_jogador", {"texto": "%s se rendeu. %s para decidir." % [nome, Config.nome_tecla("interagir")]})
		"recusou":
			Barramento.emitir("aviso_jogador", {"texto": "%s não aceita se render." % nome})
		"espera":
			Barramento.emitir("aviso_jogador", {"texto": "%s acabou de recusar." % nome})
		_:
			Barramento.emitir("aviso_jogador", {"texto": "%s está longe demais." % nome})
	return r


## Segurou a tecla: o jogador se rende para quem está brigando com ele.
func render_se() -> bool:
	var quem := inimigo_perto(false)
	if quem == null:
		Barramento.emitir("aviso_jogador", {"texto": "Ninguém para quem se render."})
		return false
	if Rendicao.render(pessoa, quem):
		Barramento.emitir("aviso_jogador", {"texto": "Você se rendeu a %s. Ande para levantar depois que decidirem." % str(quem.ficha.get("nome", ""))})
		return true
	return false


## O inimigo mais perto (na frente, se `frente`), que não seja bicho.
func inimigo_perto(frente: bool) -> Pessoa:
	var melhor: Pessoa = null
	var md := 20.0
	var f := camera.frente_plana() if camera else pessoa.frente()
	for nd: Node in Vizinhanca.perto(pessoa, pessoa.global_position, 20.0):
		var o := nd as Pessoa
		if o == null or o == pessoa or o.eh_bicho() or not o.de_pe() or o.estado == "rendido":
			continue
		if not Relacoes.hostil(o, pessoa) and not Relacoes.hostil(pessoa, o):
			continue
		var d := o.global_position - pessoa.global_position
		d.y = 0
		if frente and d.length() > 1.0 and f.angle_to(d) > deg_to_rad(60):
			continue
		if d.length() < md:
			md = d.length()
			melhor = o
	return melhor


func _physics_process(_d: float) -> void:
	if pessoa == null:
		return
	if _segurando_rendicao:
		_t_rendicao += _d
		if _t_rendicao >= Rendicao.n("segurar_render"):
			_segurando_rendicao = false
			render_se()
	if not ativo:
		pessoa.querer_dir = Vector3.ZERO
		pessoa.querer_correr = false
		return
	# montado num bicho que voa: pular sobe, esquivar desce
	var no_alto := pessoa.montaria != null or pessoa.estado == "voando"
	pessoa.querer_subir = no_alto and Input.is_action_pressed("pular")
	pessoa.querer_descer = no_alto and Input.is_action_pressed("esquivar")
	var v := Input.get_vector("esquerda", "direita", "tras", "frente")
	var dir := camera.direita_plana() * v.x + camera.frente_plana() * v.y
	pessoa.querer_dir = dir.limit_length(1.0)
	pessoa.querer_correr = Input.is_action_pressed("correr")
	camera.mira = Input.is_action_pressed("mirar")
	pessoa.mirando = camera.mira or camera.primeira_pessoa
	if Input.is_action_pressed("defender") and pessoa.de_pe():
		pessoa.luta.comecar_defesa()
	else:
		pessoa.luta.parar_defesa()
	pessoa.direcao_mira = camera.frente_plana()
	pessoa.mira_ponto = camera.ponto_mira()
	if pessoa.mirando or pessoa.luta.defendendo or pessoa.conjurador.conjurando():
		pessoa.querer_olhar = camera.frente_plana()
	else:
		pessoa.querer_olhar = Vector3.ZERO
