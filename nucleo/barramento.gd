extends Node
## Barramento de eventos comum aos quatro editores e ao jogo.
## Todo evento leva: nome, origem, alvo, posição, contexto, instante (minuto do
## mundo), ms (tempo real) e um id de correlação. Quem quiser ouvir usa `ouvir`.

signal evento(nome: String, dados: Dictionary)

const MAX_HISTORICO := 300

var historico: Array = []
var _ouvintes := {}   # nome -> Array[Callable]
var _seq := 0
var _profundidade := 0
const MAX_PROFUNDIDADE := 32


func emitir(nome: String, dados := {}) -> int:
	if _profundidade >= MAX_PROFUNDIDADE:
		push_warning("Barramento: evento recursivo demais, ignorado: " + nome)
		return -1
	_seq += 1
	var d := dados.duplicate()
	d["evento"] = nome
	if not d.has("correlacao"):
		d["correlacao"] = _seq
	d["seq"] = _seq
	d["instante"] = Relogio.minutos if is_instance_valid(Relogio) else 0.0
	d["ms"] = Time.get_ticks_msec()
	historico.append(d)
	if historico.size() > MAX_HISTORICO:
		historico.pop_front()
	_profundidade += 1
	evento.emit(nome, d)
	for c: Callable in _ouvintes.get(nome, []).duplicate():
		if c.is_valid():
			c.call(d)
	for c2: Callable in _ouvintes.get("*", []).duplicate():
		if c2.is_valid():
			c2.call(d)
	_profundidade -= 1
	return _seq


func ouvir(nome: String, c: Callable) -> void:
	if not _ouvintes.has(nome):
		_ouvintes[nome] = []
	if not (_ouvintes[nome] as Array).has(c):
		(_ouvintes[nome] as Array).append(c)


func parar(nome: String, c: Callable) -> void:
	if _ouvintes.has(nome):
		(_ouvintes[nome] as Array).erase(c)


func limpar() -> void:
	historico.clear()
