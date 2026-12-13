class_name Idade
extends RefCounted
## Ciclo de vida: as pessoas nascem, crescem e envelhecem com o tempo do mundo.
## A idade muda o tamanho do corpo e os atributos (crianças são um pouco mais
## fracas). A idade vem do dia de nascimento no calendário do mundo.

## Faixas: [idade até, nome, escala do corpo, multiplicadores]
const FAIXAS := [
	[6, "Criança pequena", 0.58, {"forca": 0.45, "vida_max": 0.55, "resistencia": 0.5, "velocidade": 0.85, "estamina_max": 0.7}],
	[12, "Criança", 0.72, {"forca": 0.65, "vida_max": 0.7, "resistencia": 0.7, "velocidade": 0.95, "estamina_max": 0.85}],
	[17, "Jovem", 0.9, {"forca": 0.88, "vida_max": 0.9, "resistencia": 0.9}],
	[55, "Adulto", 1.0, {}],
	[70, "Idoso", 0.98, {"forca": 0.85, "agilidade": 0.82, "velocidade": 0.9, "percepcao": 1.1, "estamina_max": 0.85}],
	[999, "Ancião", 0.96, {"forca": 0.7, "agilidade": 0.7, "velocidade": 0.8, "percepcao": 1.15, "estamina_max": 0.7, "vida_max": 0.85}],
]


static func dias_por_ano() -> int:
	return int(Relogio.calendario["dias_por_mes"]) * (Relogio.calendario["meses"] as Array).size()


## Idade em anos (com fração) de uma ficha.
static func anos(ficha: Dictionary) -> float:
	if ficha.has("nascimento"):
		return float(Relogio.dia() - int(ficha["nascimento"])) / dias_por_ano()
	return float(ficha.get("idade", 20))


## Dia de nascimento para quem tem `anos` hoje.
static func nascimento_para(anos_hoje: float) -> int:
	return Relogio.dia() - int(anos_hoje * dias_por_ano())


static func faixa(a: float) -> Array:
	for f: Array in FAIXAS:
		if a <= float(f[0]):
			return f
	return FAIXAS[FAIXAS.size() - 1]


static func nome_faixa(ficha: Dictionary) -> String:
	return str(faixa(anos(ficha))[1])


## Aplica a idade: modificadores (fonte "idade") e o tamanho do corpo.
static func aplicar(p: Pessoa) -> void:
	var a := anos(p.ficha)
	if p.eh_bicho():
		_aplicar_bicho(p, a)
		return
	p.ficha["idade"] = int(a)
	var f := faixa(a)
	p.atributos.tirar_mod("idade")
	var mult: Dictionary = f[3]
	for k: String in mult:
		p.atributos.por_mod("idade", k, "multiplicar", float(mult[k]))
	var esc := float(f[2])
	# crescimento suave entre as faixas da infância
	if a < 17.0:
		esc = clampf(0.5 + a / 17.0 * 0.48, 0.5, 0.98)
	if p.corpo:
		p.definir_escala(esc)


## Bicho cresce até a maioridade da espécie (filhote menor e mais fraco).
static func _aplicar_bicho(p: Pessoa, a: float) -> void:
	p.ficha["idade"] = snappedf(a, 0.01)
	var e := Registro.obter("especies", str(p.ficha.get("especie", "")))
	var maior := maxf(float(e.get("maioridade", 1.0)), 0.05)
	var k := clampf(a / maior, 0.0, 1.0)
	p.atributos.tirar_mod("idade")
	if k < 1.0:
		for at: String in ["forca", "vida_max", "resistencia"]:
			p.atributos.por_mod("idade", at, "multiplicar", 0.35 + 0.65 * k)
	if p.corpo:
		p.definir_escala(0.45 + 0.55 * k)
