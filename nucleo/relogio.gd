extends Node
## Tempo do mundo: minutos desde o começo, dia e noite, calendário e estações.
## O tempo de simulação pode ser acelerado ou pausado sem mexer no tempo da
## interface, da câmera nem dos saves (seção 05 e 12 da especificação).

signal hora_mudou(hora: int)
signal dia_mudou(dia: int)

## Calendário (o criador muda no editor de mundo).
var calendario := {
	"minutos_por_dia": 1440,
	"dias_por_mes": 30,
	"meses": ["Mês 1", "Mês 2", "Mês 3", "Mês 4", "Mês 5", "Mês 6", "Mês 7", "Mês 8", "Mês 9", "Mês 10", "Mês 11", "Mês 12"],
	"estacoes": ["Primavera", "Verão", "Outono", "Inverno"],
	"nascer": 6.0,
	"por": 18.5,
}

var minutos := 8.0 * 60.0     # começa no dia 1, às 8h
## Minutos de jogo por segundo de verdade (1 = um dia dura 24 minutos).
var escala := 1.0
var pausado := false
## Escalas locais (tempo de magias): id da entidade -> fator.
var locais := {}

var _hora_antes := -1
var _dia_antes := -1


func _process(delta: float) -> void:
	if pausado or get_tree().paused:
		return
	avancar(delta * escala)


func avancar(qtd: float) -> void:
	minutos += qtd
	var h := hora_int()
	if h != _hora_antes:
		_hora_antes = h
		hora_mudou.emit(h)
	var d := dia()
	if d != _dia_antes:
		_dia_antes = d
		dia_mudou.emit(d)


func mpd() -> float:
	return float(calendario["minutos_por_dia"])


## Hora do dia com fração (0..24).
func hora() -> float:
	return fposmod(minutos, mpd()) / mpd() * 24.0


func hora_int() -> int:
	return int(hora())


## Dia do mundo, a partir de 1.
func dia() -> int:
	return int(minutos / mpd()) + 1


func dia_do_mes() -> int:
	return (dia() - 1) % int(calendario["dias_por_mes"]) + 1


func mes() -> int:
	return int((dia() - 1) / int(calendario["dias_por_mes"])) % (calendario["meses"] as Array).size()


func ano() -> int:
	var dias_ano := int(calendario["dias_por_mes"]) * (calendario["meses"] as Array).size()
	return int((dia() - 1) / dias_ano) + 1


func nome_mes() -> String:
	return str((calendario["meses"] as Array)[mes()])


func estacao() -> int:
	var n_est := (calendario["estacoes"] as Array).size()
	var n_mes := (calendario["meses"] as Array).size()
	return int(float(mes()) / float(n_mes) * n_est) % n_est


func nome_estacao() -> String:
	return str((calendario["estacoes"] as Array)[estacao()])


## 0 à noite, 1 no meio do dia (suave no nascer e no pôr do sol).
func claridade() -> float:
	var h := hora()
	var n: float = calendario["nascer"]
	var p: float = calendario["por"]
	return clampf(smoothstep(n - 0.75, n + 1.0, h) - smoothstep(p - 1.0, p + 0.75, h), 0.0, 1.0)


## Ângulo do sol: 0 no nascer, PI no pôr do sol (negativo à noite).
func angulo_sol() -> float:
	var h := hora()
	var n: float = calendario["nascer"]
	var p: float = calendario["por"]
	if h >= n and h <= p:
		return (h - n) / (p - n) * PI
	var noite := 24.0 - (p - n)
	var dt := fposmod(h - p, 24.0)
	return -(dt / noite) * PI


func texto_hora() -> String:
	var h := hora()
	return "%02d:%02d" % [int(h), int(fmod(h, 1.0) * 60.0)]


func texto_data() -> String:
	return "Dia %d de %s, ano %d (%s)" % [dia_do_mes(), nome_mes(), ano(), nome_estacao()]


func estado() -> Dictionary:
	return {"minutos": minutos, "escala": escala, "calendario": calendario}


func restaurar(d: Dictionary) -> void:
	minutos = float(d.get("minutos", minutos))
	escala = float(d.get("escala", escala))
	if d.has("calendario"):
		var c: Dictionary = d["calendario"]
		for k: String in c:
			calendario[k] = c[k]
	_hora_antes = -1
	_dia_antes = -1


## Fator de tempo de uma entidade (magias de tempo mudam isso).
func fator(id: Variant) -> float:
	return float(locais.get(id, 1.0))
