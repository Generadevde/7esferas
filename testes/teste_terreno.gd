extends RefCounted
## Terreno: altura determinística, edição nas bordas, disco, malha.

var r: Object


func teste_mesma_semente_mesmo_mundo() -> void:
	var a := DadosTerreno.new(1024, 5)
	var b := DadosTerreno.new(1024, 5)
	var c := DadosTerreno.new(1024, 6)
	r.perto(a.altura(300.5, 412.25), b.altura(300.5, 412.25), 0.0001, "mesma semente")
	r.checar(absf(a.altura(300.5, 412.25) - c.altura(300.5, 412.25)) > 0.0001, "semente diferente muda")


func teste_borda_vira_mar() -> void:
	var d := DadosTerreno.new(1024, 3)
	r.checar(d.altura(2, 2) < d.nivel_mar, "canto é mar")
	var p := d.ponto_inicial()
	r.checar(p.y > d.nivel_mar + 2.0, "nasce em terra firme")


func teste_edicao_na_borda_vale_dos_dois_lados() -> void:
	var d := DadosTerreno.new(1024, 3)
	var antes := d.altura_vertice(128, 100)
	d.somar_altura(128, 100, 5.0)
	r.perto(d.altura_vertice(128, 100), antes + 5.0, 0.001)
	# o vértice 128 está nos pedaços 1 e 2: as duas grades precisam concordar
	var g1 := d.grade(Vector2i(1, 1), 1)
	var g2 := d.grade(Vector2i(2, 1), 1)
	var n := 65 + 2
	var j := 100 - 64 + 1
	r.perto(g1[j * n + 65], g2[j * n + 1], 0.0001, "borda igual")
	r.checar(d.sujos.size() == 2, "dois pedaços sujos")


func teste_salvar_e_carregar() -> void:
	var pasta := "user://teste_terreno"
	var d := DadosTerreno.new(1024, 9)
	d.somar_altura(200, 300, 3.5)
	d.somar_pintura(200, 300, 1, 0.8)
	var h := d.altura_vertice(200, 300)
	d.salvar(pasta)
	var e := DadosTerreno.new(1024, 9)
	e.carregar(pasta)
	r.perto(e.altura_vertice(200, 300), h, 0.0001, "altura volta")
	var p := e.pintura_vertice(200, 300, h, 0.0)
	r.checar(p[1] > 0.7, "pintura volta")
	for f in DirAccess.get_files_at(pasta):
		DirAccess.remove_absolute(pasta.path_join(f))
	DirAccess.remove_absolute(pasta)


func teste_malha() -> void:
	var d := DadosTerreno.new(1024, 2)
	for passo: int in [1, 2, 4, 8]:
		var arr := MalhaTerreno.arrays(d, Vector2i(5, 5), passo)
		var n := 64 / passo + 1
		var vs: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var borda := (n - 1) * 4
		r.igual(vs.size(), n * n + borda, "vértices passo %d" % passo)
		var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
		r.igual(idx.size(), (n - 1) * (n - 1) * 6 + borda * 6, "índices passo %d" % passo)


func teste_altura_igual_a_malha() -> void:
	var d := DadosTerreno.new(1024, 4)
	var arr := MalhaTerreno.arrays(d, Vector2i(6, 7), 1)
	var vs: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var v: Vector3 = vs[10 * 65 + 20]
	r.perto(d.altura(6 * 64 + 20, 7 * 64 + 10), v.y, 0.0001, "altura no vértice")


func teste_natureza_deterministica() -> void:
	var d := DadosTerreno.new(1024, 4)
	var n := Natureza.new(d)
	n._defs = Registro.todos("plantas")
	var c := Vector2i(8, 8)
	var a := n.posicoes(c)
	var b := n.posicoes(c)
	var total := 0
	for k: String in a:
		r.igual((a[k] as Array).size(), (b[k] as Array).size(), "mesma quantidade de " + k)
		total += (a[k] as Array).size()
	r.checar(total > 0, "tem planta")
	# tirar uma planta
	var primeira := ""
	for k: String in a:
		if not (a[k] as Array).is_empty():
			primeira = str((a[k] as Array)[0]["i"])
			break
	n.removidas["8_8"] = {primeira: true}
	var depois := n.posicoes(c)
	var total2 := 0
	for k: String in depois:
		total2 += (depois[k] as Array).size()
	r.igual(total2, total - 1, "planta removida some")
	n.free()
