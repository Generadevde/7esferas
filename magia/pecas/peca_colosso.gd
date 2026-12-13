class_name PecaColosso
extends PecaMagia
## Colosso: projeta uma armadura gigante de energia em volta de quem lança.
## Segurando a tecla ela cresce em fases (esqueleto → tronco e braços → corpo
## inteiro com espada); soltando, fica na fase em que estava. Depois quem
## está dentro anda e luta normalmente: o gigante anda junto, copia os
## golpes e segura o dano. Lançar de novo desfaz. Ver ColossoMagia.

var g: ColossoMagia
var _t_fase := 0.0
var _formando := true


func comecar() -> void:
	var pe := pessoa()
	if pe == null:
		acabar()
		return
	var velho := ColossoMagia.de(pe)
	if velho:
		velho.desfazer(false)
	# "esfera" aqui é a esfera de quem lança (pedido dele: energia da esfera)
	var de_quem := {"esfera": str(pe.ficha.get("esfera", inst.def.get("esfera", "")))}
	g = ColossoMagia.criar(pe, p, Magias.cor(de_quem, p, "cor"), Magias.cor(de_quem, p, "cor2"), inst.maestria)
	VisualMagia.raiz().add_child(g)
	pe.colosso = g
	pe.entrar_acao()
	pe.corpo.tocar("magia_preparar", 0.12, 0.8, true)
	g.subir_fase(1)
	inst.som("magia_carga", pe.global_position, 0.0, 0.6)


func processar(dt: float) -> void:
	t += dt
	if g == null or not is_instance_valid(g) or g.acabou:
		_soltar()
		acabar()
		return
	if _formando:
		var pe := pessoa()
		if pe and pe.corpo.atual() == "magia_preparar" and pe.corpo.terminou():
			pe.corpo.tocar("magia_segurar", 0.1)
		_t_fase += dt
		if inst.segurando and g.fase < g.fases:
			if _t_fase >= float(p.get("tempo_fase", 0.9)):
				_t_fase = 0.0
				g.subir_fase(g.fase + 1)
		elif _t_fase >= 0.35 or not inst.segurando:
			_soltar()


## Termina de formar: quem lançou volta a andar e lutar.
func _soltar() -> void:
	if not _formando:
		return
	_formando = false
	var pe := pessoa()
	if pe and pe.estado == "acao":
		pe.sair_acao()


func cancelar() -> void:
	if g and is_instance_valid(g):
		g.desfazer(false)
	_soltar()
	terminou = true
