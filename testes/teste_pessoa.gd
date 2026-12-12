extends RefCounted
## Atributos e regras básicas da pessoa.

var r: Object


func teste_modificadores_idempotentes() -> void:
	var a := Atributos.new()
	r.perto(a.valor("forca"), 10.0, 0.001)
	a.por_mod("marca_elite", "forca", "multiplicar", 2.0)
	a.por_mod("marca_elite", "forca", "multiplicar", 2.0)
	r.perto(a.valor("forca"), 20.0, 0.001, "a mesma fonte não soma duas vezes")
	a.por_mod("espada", "forca", "somar", 5.0)
	r.perto(a.valor("forca"), 30.0, 0.001, "soma antes de multiplicar")
	a.tirar_mod("marca_elite")
	r.perto(a.valor("forca"), 15.0, 0.001, "tirar só a fonte")


func teste_estado_ida_e_volta() -> void:
	var a := Atributos.new()
	a.base["forca"] = 14.0
	a.por_mod("x", "vida_max", "somar", 50.0)
	a.vida = 120.0
	var b := Atributos.new()
	b.restaurar(a.estado())
	r.perto(b.valor("vida_max"), 150.0, 0.001)
	r.perto(b.vida, 120.0, 0.001)
	r.perto(b.valor("forca"), 14.0, 0.001)


func teste_pontos_combate_sobem() -> void:
	var a := Atributos.new()
	var p0 := a.pontos_combate()
	a.por_mod("sincronia", "forca", "multiplicar", 1.5)
	r.checar(a.pontos_combate() > p0, "pontos de combate sobem")
