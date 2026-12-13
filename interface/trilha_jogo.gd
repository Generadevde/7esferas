class_name TrilhaJogo
extends Node
## Escolhe o momento da trilha durante o jogo (a música toca em Sons):
## chefe (chefe na luta ou cataclismo perto), luta (em combate), vitória
## (a luta acabou e o jogador derrubou alguém), a música da região (se o
## editor pôs uma), vila (dentro de um povoado), perigo (de noite fora dos
## povoados) e explorar (o resto). Olha uma vez por segundo.

var jogo: Node
var _t := 0.0
var _chefe_ate := -1.0
var _ganhou_ate := -1.0
var _lutou_ate := -1.0
var _agora := 0.0


func _ready() -> void:
	name = "TrilhaJogo"
	Barramento.ouvir("chefe_fase", _ao_chefe)
	Barramento.ouvir("cataclismo", _ao_cataclismo)
	Barramento.ouvir("morte", _ao_morte)


func _exit_tree() -> void:
	Barramento.parar("chefe_fase", _ao_chefe)
	Barramento.parar("cataclismo", _ao_cataclismo)
	Barramento.parar("morte", _ao_morte)


func _jogador() -> Pessoa:
	return jogo.get("jogador") as Pessoa if jogo else null


func _ao_chefe(_d: Dictionary) -> void:
	_chefe_ate = _agora + 30.0


func _ao_cataclismo(d: Dictionary) -> void:
	var j := _jogador()
	if j and d.get("posicao") is Vector3 and (d["posicao"] as Vector3).distance_to(j.global_position) < float(d.get("raio", 100.0)) + 250.0:
		_chefe_ate = _agora + 60.0


func _ao_morte(d: Dictionary) -> void:
	if str(d.get("origem", "")) == "jogador" or (_jogador() and str(d.get("origem", "")) == str(_jogador().ficha.get("id", ""))):
		_ganhou_ate = _agora + 10.0


## A regra, sem nada do mundo (os testes usam): ctx tem lutando, chefe,
## ganhou, lutou_agora, regiao_musica, povoado e noite.
static func escolher(ctx: Dictionary) -> String:
	if bool(ctx.get("chefe", false)) and bool(ctx.get("lutando", false)):
		return "chefe"
	if bool(ctx.get("lutando", false)):
		return "luta"
	if bool(ctx.get("ganhou", false)) and bool(ctx.get("lutou_agora", false)):
		return "vitoria"
	if str(ctx.get("regiao_musica", "")) != "":
		return str(ctx["regiao_musica"])
	if bool(ctx.get("povoado", false)):
		return "vila"
	if bool(ctx.get("noite", false)):
		return "perigo"
	return "explorar"


func _process(delta: float) -> void:
	_agora += delta
	_t -= delta
	if _t > 0.0:
		return
	_t = 1.0
	var j := _jogador()
	var m: Mundo = jogo.get("mundo") if jogo else null
	if j == null or m == null or not is_instance_valid(j):
		return
	var lutando := j.em_combate > 0.0
	if lutando:
		_lutou_ate = _agora + 12.0
	var reg := m.regiao_em(j.global_position)
	var mus := str(reg.get("musica", ""))
	if mus != "" and mus.get_extension() == "" and not mus in Sons.MOMENTOS:
		mus = ""
	var h := Relogio.hora()
	Sons.momento(escolher({"lutando": lutando, "chefe": _agora < _chefe_ate, "ganhou": _agora < _ganhou_ate,
		"lutou_agora": _agora < _lutou_ate, "regiao_musica": mus, "povoado": str(reg.get("tipo", "")) == "povoado",
		"noite": h >= 19.5 or h < 5.5}))
