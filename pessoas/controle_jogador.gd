class_name ControleJogador
extends Node
## Lê o teclado e o mouse e preenche as intenções da Pessoa do jogador.
## As ações de luta e magia (etapas 2 e 3) entram por `acoes`.

signal acao_pedida(acao: String)

var pessoa: Pessoa
var camera: CameraOmbro
var ativo := true
## Ações que só avisam (a luta e a magia escutam acao_pedida).
const ACOES := ["soco", "chute", "empurrao", "defender", "magia_1", "magia_2", "magia_3", "magia_4",
	"magia_q", "magia_e", "magia_r", "pocao_1", "pocao_2", "interagir", "meditar", "companheiros"]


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
	else:
		for a: String in ACOES:
			if e.is_action_pressed(a):
				if Input.mouse_mode != Input.MOUSE_MODE_CAPTURED and a in ["soco", "chute"]:
					Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
					return
				acao_pedida.emit(a)
				return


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
	if pessoa.mirando or pessoa.estado == "acao":
		pessoa.querer_olhar = camera.frente_plana()
	else:
		pessoa.querer_olhar = Vector3.ZERO
