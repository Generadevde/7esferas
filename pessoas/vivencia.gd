class_name Vivencia
extends Node
## A personalidade muda com o que a pessoa vive (PLANO_100, parte 10). Cada
## vivência é uma regra do Registro "vivencias": quando acontece um evento do
## jogo, quem (o autor, o alvo, a família do alvo…) muda um pouco os traços.
## Um traço não anda mais que `max_dia` num dia, para ninguém virar outra
## pessoa de uma vez. O jogador não muda sozinho (o jeito dele é dele).
## Também cuida da traição (Traicao) no fim de cada dia.

const MAX_DIA := 0.06

static var atual: Vivencia
var _eventos: Dictionary = {}     # nome do evento -> Callable


func _ready() -> void:
	atual = self
	name = "Vivencia"
	_ligar()
	Registro.mudou.connect(func(tipo: String, _id: String) -> void:
		if tipo == "vivencias":
			_ligar())


func _exit_tree() -> void:
	for ev: String in _eventos:
		Barramento.parar(ev, _eventos[ev])
	_eventos.clear()
	if atual == self:
		atual = null


## Escuta os eventos que alguma vivência usa.
func _ligar() -> void:
	for ev: String in _eventos:
		Barramento.parar(ev, _eventos[ev])
	_eventos.clear()
	for v: Dictionary in Registro.todos("vivencias"):
		var ev2 := str(v.get("evento", ""))
		if ev2 == "" or _eventos.has(ev2):
			continue
		var nome := ev2
		var cb := func(d: Dictionary) -> void: aplicar_evento(nome, d)
		_eventos[ev2] = cb
		Barramento.ouvir(ev2, cb)


## Um evento aconteceu: cada vivência dele que bate muda quem ela diz.
static func aplicar_evento(evento: String, d: Dictionary) -> Array:
	var mudou: Array = []
	for v: Dictionary in Registro.todos("vivencias"):
		if str(v.get("evento", "")) != evento or not bool(v.get("ativo", true)):
			continue
		if not _condicoes(v.get("se", []), d):
			continue
		for f: Dictionary in _quem(str(v.get("quem", "alvo")), d):
			for par: Variant in v.get("mudar", []):
				var t := str(par).get_slice(":", 0).strip_edges()
				var q := float(str(par).get_slice(":", 1))
				if t != "" and mudar(f, t, q):
					mudou.append([str(f.get("id", "")), t])
	return mudou


## "campo:valor" — o dado do evento tem de bater (true/false, número ou texto).
static func _condicoes(se: Array, d: Dictionary) -> bool:
	for c: Variant in se:
		var campo := str(c).get_slice(":", 0).strip_edges()
		var valor := str(c).get_slice(":", 1).strip_edges()
		var tem: Variant = d.get(campo)
		if valor in ["true", "false"]:
			if bool(tem) != (valor == "true"):
				return false
		elif valor == "*":
			if tem == null or str(tem) == "":
				return false
		elif str(tem) != valor:
			return false
	return true


## De quem é a vivência: origem, alvo, a família ou os amigos do alvo.
static func _quem(quem: String, d: Dictionary) -> Array:
	var r: Array = []
	match quem:
		"origem", "alvo":
			var f := ficha_de(str(d.get(quem, "")))
			if not f.is_empty():
				r.append(f)
		"familia_do_alvo", "amigos_do_alvo":
			var alvo := ficha_de(str(d.get("alvo", "")))
			var rels: Dictionary = alvo.get("relacoes", {})
			for oid: String in rels:
				var tipo := str((rels[oid] as Dictionary).get("tipo", ""))
				var ok := tipo == "familia" if quem == "familia_do_alvo" else (tipo == "amigo" or float((rels[oid] as Dictionary).get("afinidade", 0.0)) >= 60.0)
				if ok:
					var f2 := ficha_de(oid)
					if not f2.is_empty() and str(f2.get("estado", "")) != "morto":
						r.append(f2)
		"pais":
			for k: String in ["mae", "pai"]:
				var f3 := ficha_de(str(d.get(k, "")))
				if not f3.is_empty():
					r.append(f3)
		_:
			# outro campo do evento com um id (ex.: "quem" da recompensa)
			var f4 := ficha_de(str(d.get(quem, "")))
			if not f4.is_empty():
				r.append(f4)
	return r


## A ficha de alguém pelo id (registros da população, depois quem tem corpo).
static func ficha_de(id: String) -> Dictionary:
	if id == "" or id == "jogador":
		return {}
	var soc := Sociedade.atual
	if soc and soc.mundo and soc.mundo.populacao and soc.mundo.populacao.registros.has(id):
		return soc.mundo.populacao.registros[id]
	var p := MarcasPessoa.achar_pessoa(id)
	if p and not p.eh_jogador:
		return p.ficha
	return {}


## Muda um traço (com o limite do dia). Devolve se mudou.
static func mudar(f: Dictionary, traco: String, quanto: float) -> bool:
	if f.is_empty() or bool(f.get("jogador", false)) or str(f.get("id", "")) == "jogador" or quanto == 0.0:
		return false
	var dia := Relogio.dia()
	var vd: Dictionary = f.get("vivencia_dia", {})
	if int(vd.get("dia", -1)) != dia:
		vd = {"dia": dia}
	var ja := float(vd.get(traco, 0.0))
	var pode := clampf(ja + quanto, -MAX_DIA, MAX_DIA) - ja
	if absf(pode) < 0.0001:
		return false
	vd[traco] = ja + pode
	f["vivencia_dia"] = vd
	var p: Dictionary = f.get("personalidade", {})
	var antes := float(p.get(traco, 0.5))
	GeradorPessoas.marcar_traco(f, traco, pode)
	var depois := float((f["personalidade"] as Dictionary).get(traco, 0.5))
	# passou de uma faixa (pouco, médio, muito): avisa
	for corte: float in [0.25, 0.5, 0.75]:
		if (antes < corte) != (depois < corte):
			Barramento.emitir("jeito_mudou", {"alvo": str(f.get("id", "")), "traco": traco, "de": antes, "para": depois})
			break
	return true
