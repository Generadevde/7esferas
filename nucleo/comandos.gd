extends Node
## Desfazer e refazer para todos os editores.
## Um comando é um par de funções (fazer, desfazer) com uma descrição.
## Uma transação junta vários comandos num passo só (ex.: uma pincelada).

signal mudou

const LIMITE := 200

var _feitos: Array = []      # cada item: {"desc", "fazer": Array[Callable], "desfazer": Array[Callable]}
var _desfeitos: Array = []
var _transacao: Dictionary = {}


## Executa e guarda. `fazer` já roda agora.
func executar(desc: String, fazer: Callable, desfazer: Callable) -> void:
	fazer.call()
	if not _transacao.is_empty():
		(_transacao["fazer"] as Array).append(fazer)
		(_transacao["desfazer"] as Array).append(desfazer)
		return
	_guardar({"desc": desc, "fazer": [fazer], "desfazer": [desfazer]})


## Guarda um comando que já foi feito por fora.
func registrar(desc: String, fazer: Callable, desfazer: Callable) -> void:
	if not _transacao.is_empty():
		(_transacao["fazer"] as Array).append(fazer)
		(_transacao["desfazer"] as Array).append(desfazer)
		return
	_guardar({"desc": desc, "fazer": [fazer], "desfazer": [desfazer]})


func comecar(desc: String) -> void:
	if not _transacao.is_empty():
		return
	_transacao = {"desc": desc, "fazer": [], "desfazer": []}


func terminar() -> void:
	if _transacao.is_empty():
		return
	var t := _transacao
	_transacao = {}
	if not (t["fazer"] as Array).is_empty():
		_guardar(t)


func _guardar(c: Dictionary) -> void:
	_feitos.append(c)
	if _feitos.size() > LIMITE:
		_feitos.pop_front()
	_desfeitos.clear()
	mudou.emit()


func pode_desfazer() -> bool:
	return not _feitos.is_empty()


func pode_refazer() -> bool:
	return not _desfeitos.is_empty()


func desfazer() -> String:
	if _feitos.is_empty():
		return ""
	var c: Dictionary = _feitos.pop_back()
	var lista: Array = c["desfazer"]
	for i in range(lista.size() - 1, -1, -1):
		(lista[i] as Callable).call()
	_desfeitos.append(c)
	mudou.emit()
	return c["desc"]


func refazer() -> String:
	if _desfeitos.is_empty():
		return ""
	var c: Dictionary = _desfeitos.pop_back()
	for f: Callable in c["fazer"]:
		f.call()
	_feitos.append(c)
	mudou.emit()
	return c["desc"]


func historico() -> Array:
	return _feitos.map(func(c: Dictionary) -> String: return c["desc"])


func limpar() -> void:
	_feitos.clear()
	_desfeitos.clear()
	_transacao = {}
	mudou.emit()
