class_name PecaMagia
extends RefCounted
## Uma peça rodando dentro de uma InstanciaMagia. Cada tipo (Condensar,
## Lançar, Explodir…) é uma classe filha. A peça lê os parâmetros em `p`, o
## contexto de entrada em `ctx` e deixa o contexto de saída em `ctx_saida`.

var inst: InstanciaMagia
var p: Dictionary
var indice := 0
var grupo: Dictionary
var ctx: Dictionary
var ctx_saida: Dictionary = {}
var terminou := false
var acertou := false
var t := 0.0


static func criar(tipo: String) -> PecaMagia:
	match tipo:
		"condensar":
			return PecaCondensar.new()
		"lancar":
			return PecaLancar.new()
		"explodir":
			return PecaExplodir.new()
		"feixe":
			return PecaFeixe.new()
		"onda":
			return PecaOnda.new()
		"campo":
			return PecaCampo.new()
		"barreira":
			return PecaBarreira.new()
		"avancar":
			return PecaAvancar.new()
		"orbitais":
			return PecaOrbitais.new()
		"corrente":
			return PecaCorrente.new()
		"efeito":
			return PecaEfeito.new()
		"marcar":
			return PecaMarcar.new()
		"esperar":
			return PecaEsperar.new()
		"tempo":
			return PecaTempo.new()
		"portal":
			return PecaPortal.new()
		"trocar":
			return PecaTrocar.new()
		"gravidade":
			return PecaGravidade.new()
		"invocar":
			return PecaInvocar.new()
		"anular":
			return PecaAnular.new()
		"ambiente":
			return PecaAmbiente.new()
		"torre":
			return PecaTorre.new()
		"colosso":
			return PecaColosso.new()
		"copiar":
			return PecaCopiar.new()
		"bolsao":
			return PecaBolsao.new()
		"chao":
			return PecaChao.new()
	return PecaMagia.new()


func comecar() -> void:
	acabar()


func processar(dt: float) -> void:
	t += dt


func cancelar() -> void:
	terminou = true


func acabar(saida := {}) -> void:
	ctx_saida = saida if not saida.is_empty() else ctx
	terminou = true


func pessoa() -> Pessoa:
	return inst.dono as Pessoa if is_instance_valid(inst.dono) else null


## Vira quem lançou para a mira (enquanto conjura).
func virar_para_mira() -> void:
	var pe := pessoa()
	if pe == null:
		return
	var d := inst.mira - pe.global_position
	d.y = 0
	if d.length() > 0.1:
		pe.querer_olhar = d.normalized()
		pe.direcao_mira = d.normalized()


func preset() -> String:
	return str(p.get("visual", "plasma"))


func brilho() -> float:
	return float(p.get("brilho", 1.0))


func nucleo_do_contexto() -> NucleoMagia:
	var n: Variant = ctx.get("nucleo")
	if n != null and is_instance_valid(n):
		return n as NucleoMagia
	return null
