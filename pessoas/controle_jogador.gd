class_name ControleJogador
extends Node
## Lê o teclado e o mouse e preenche as intenções da Pessoa do jogador.
## As ações de luta e magia (etapas 2 e 3) entram por `acoes`.

signal acao_pedida(acao: String)

var pessoa: Pessoa
var camera: CameraOmbro
var ativo := true
## Ações que só avisam (a luta e a magia escutam acao_pedida).
const ACOES := ["pocao_1", "pocao_2", "interagir", "meditar", "companheiros"]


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
	elif e.is_action_pressed("pular"):
		pessoa.pedir_pulo()
	elif e.is_action_pressed("esquivar"):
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


func _physics_process(_d: float) -> void:
	if pessoa == null:
		return
	if not ativo:
		pessoa.querer_dir = Vector3.ZERO
		pessoa.querer_correr = false
		return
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
