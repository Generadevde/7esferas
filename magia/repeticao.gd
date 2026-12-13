class_name Repeticao
extends Node
## Replay de ações (magias de tempo): um eco refaz o caminho e os golpes que
## foram gravados (o rastro de quem lançou), em laço, até a invocação acabar.
## Os golpes saem de verdade (o eco é uma pessoa com a mesma luta).

var pessoa: Pessoa
var amostras: Array = []
var atraso := 0.0          # começa um pouco depois (vários ecos em fila)
var desloca := Vector3.ZERO
var _t := 0.0
var _i := 0


func _init(p: Pessoa, gravacao: Array, comeca_em := 0.0, deslocamento := Vector3.ZERO) -> void:
	pessoa = p
	amostras = gravacao
	atraso = comeca_em
	desloca = deslocamento
	name = "Repeticao"


func duracao() -> float:
	return float(amostras[amostras.size() - 1]["t"]) if not amostras.is_empty() else 0.0


func _physics_process(delta: float) -> void:
	if pessoa == null or not is_instance_valid(pessoa) or amostras.size() < 2:
		return
	if atraso > 0.0:
		atraso -= delta
		return
	if not pessoa.estado in ["normal", "ar", "acao"]:
		return
	_t += delta
	var fim := duracao()
	if _t > fim:
		_t = 0.0
		_i = 0
	# os golpes entre a amostra de antes e a de agora
	while _i < amostras.size() - 1 and float(amostras[_i + 1]["t"]) <= _t:
		_i += 1
		var ac := str(amostras[_i].get("acao", ""))
		if ac != "" and pessoa.luta:
			pessoa.luta.pedir(ac)
	var a: Dictionary = amostras[_i]
	var b: Dictionary = amostras[mini(_i + 1, amostras.size() - 1)]
	var span := maxf(0.001, float(b["t"]) - float(a["t"]))
	var k := clampf((_t - float(a["t"])) / span, 0.0, 1.0)
	var pa: Vector3 = a["pos"]
	var pb: Vector3 = b["pos"]
	var alvo := pa.lerp(pb, k) + desloca
	pessoa.velocity = (alvo - pessoa.global_position) / maxf(delta, 0.001)
	pessoa.global_position = alvo
	pessoa.rotation.y = lerp_angle(float(a["giro"]), float(b["giro"]), k)
	var anda := lerpf(float(a.get("anda", 0.0)), float(b.get("anda", 0.0)), k)
	if pessoa.estado == "normal" and (pessoa.luta == null or pessoa.luta.golpe.is_empty()):
		pessoa.corpo.tocar("correr" if anda > 4.5 else ("andar" if anda > 0.6 else "parado"), 0.15)
