extends RefCounted
## Etapa 8 (povoamento): gerar vila por módulos e regras.

var r: Object


func _mundo() -> Mundo:
	var m := Mundo.new()
	(Engine.get_main_loop() as SceneTree).root.add_child(m)
	m.montar(256, 5, {"colinas": 0.0, "montanhas": 0.0, "detalhe": 0.0, "base": 6.0, "costa": 0.95})
	return m


func teste_gerar_vila() -> void:
	var m := _mundo()
	var h0 := m.altura(128, 128)
	var res := GeradorVila.gerar(m, Vector3(128, 0, 128), {"tamanho": "vila", "cultura": "FER", "nome": "", "semente": 4, "bichos": true, "defesa": true})
	var cs: Array = res["construcoes"]
	r.checar(cs.size() >= 10, "vila com prédios (%d)" % cs.size())
	var tipos := {}
	var porta_ok := 0
	var ruas: Array = (res["estradas"] as Array).map(func(id: String) -> Dictionary: return Registro.obter("estradas", id))
	for id: String in cs:
		var d := Registro.obter("construcoes", id)
		tipos[str(d.get("prefab", ""))] = int(tipos.get(str(d.get("prefab", "")), 0)) + 1
		var p: Array = d["pos"]
		var pos := Vector2(float(p[0]), float(p[2]))
		var giro := deg_to_rad(float(d.get("r", 0.0)))
		var frente := Vector2(sin(giro), cos(giro))
		# a rua mais perto fica na frente da porta
		var melhor := INF
		var dir_rua := Vector2.ZERO
		for e: Dictionary in ruas:
			var pts: Array = e["pontos"]
			for i in pts.size() - 1:
				var q := Geometry2D.get_closest_point_to_segment(pos, Vector2(float(pts[i][0]), float(pts[i][1])), Vector2(float(pts[i + 1][0]), float(pts[i + 1][1])))
				if q.distance_to(pos) < melhor:
					melhor = q.distance_to(pos)
					dir_rua = (q - pos).normalized()
		if frente.dot(dir_rua) > 0.6 or str(d.get("prefab", "")) in ["torre_madeira", "guarita"]:
			porta_ok += 1
	r.checar(tipos.has("taverna") and tipos.has("oficina") and tipos.has("templo"), "tem taverna, oficina e templo (%s)" % str(tipos))
	r.checar(tipos.has("celeiro"), "tem celeiro na borda")
	r.igual(porta_ok, cs.size(), "toda porta olha para a rua")
	# sem prédio em cima do outro
	var sobrepoe := false
	for i2 in cs.size():
		for j in range(i2 + 1, cs.size()):
			var a: Array = Registro.obter("construcoes", cs[i2])["pos"]
			var b: Array = Registro.obter("construcoes", cs[j])["pos"]
			if Vector2(float(a[0]) - float(b[0]), float(a[2]) - float(b[2])).length() < 4.0:
				sobrepoe = true
	r.checar(not sobrepoe, "nenhum prédio em cima do outro")
	var camas := 0
	for id3: String in cs:
		for pt: Dictionary in m.construcao(id3).pontos("dormir"):
			camas += int(pt.get("capacidade", 1))
	r.igual((res["habitantes"] as Array).size(), camas, "cada cama dorme quantos cabe (casal, beliche)")
	r.checar(camas >= 38 and camas <= 70, "vila com uns 50 moradores (%d)" % camas)
	var criancas := (res["habitantes"] as Array).filter(func(id4: String) -> bool:
		return Idade.anos((Registro.obter("habitantes", id4)["ficha"] as Dictionary)) < 16.0).size()
	r.checar(criancas >= 5, "famílias com filhos (%d crianças)" % criancas)
	var reg := Registro.obter("regioes", str(res["regiao"]))
	r.igual(str(reg.get("reino", "")), "FER", "a região é do reino da cultura")
	r.checar(str(reg.get("nome", "")).contains("sem nome"), "sem nome inventado")
	r.checar(not (res["bichos"] as Array).is_empty(), "bichos de fazenda")
	# desfazer devolve tudo
	GeradorVila.apagar(m, res)
	r.checar(not Registro.existe("construcoes", cs[0]) and Registro.todos("habitantes").filter(func(x: Dictionary) -> bool: return (res["habitantes"] as Array).has(str(x["id"]))).is_empty(), "apagar tira tudo")
	r.perto(m.altura(128, 128), h0, 0.05, "e o chão volta")
	m.free()


func teste_capital_com_uns_500() -> void:
	var m := Mundo.new()
	(Engine.get_main_loop() as SceneTree).root.add_child(m)
	m.montar(512, 9, {"colinas": 0.0, "montanhas": 0.0, "detalhe": 0.0, "base": 6.0, "costa": 0.97})
	var t0 := Time.get_ticks_msec()
	var res := GeradorVila.gerar(m, Vector3(256, 0, 256), {"tamanho": "capital", "cultura": "SOL", "semente": 12, "bichos": false, "defesa": true})
	var n := (res["habitantes"] as Array).size()
	r.checar(n >= 400 and n <= 650, "capital com uns 500 moradores (%d, %d prédios, %d ruas, %.1f s)" % [n, (res["construcoes"] as Array).size(), (res["estradas"] as Array).size(), (Time.get_ticks_msec() - t0) / 1000.0])
	r.checar((res["estradas"] as Array).size() > 10, "ruas que saem da praça e ruas em anel")
	# cada casa vira uma malha só (uma chamada de desenho por casa)
	var c0 := m.construcao(str(res["construcoes"][3]))
	r.checar(c0._juntada != null and c0._na_juntada.size() > 10, "a casa é desenhada numa malha só (%d peças juntas)" % c0._na_juntada.size())
	GeradorVila.apagar(m, res)
	m.free()


func teste_mesma_semente_mesma_vila() -> void:
	var m := _mundo()
	var a := GeradorVila.gerar(m, Vector3(128, 0, 128), {"tamanho": "aldeia", "cultura": "SOL", "semente": 9, "bichos": false})
	var pa: Array = (a["construcoes"] as Array).map(func(id: String) -> Array: return Registro.obter("construcoes", id)["pos"])
	GeradorVila.apagar(m, a)
	var b := GeradorVila.gerar(m, Vector3(128, 0, 128), {"tamanho": "aldeia", "cultura": "SOL", "semente": 9, "bichos": false})
	var pb: Array = (b["construcoes"] as Array).map(func(id: String) -> Array: return Registro.obter("construcoes", id)["pos"])
	r.igual(pa.size(), pb.size(), "mesma semente, mesmo tanto de prédios")
	var igual := pa.size() == pb.size()
	for i in mini(pa.size(), pb.size()):
		if Vector2(float(pa[i][0]) - float(pb[i][0]), float(pa[i][2]) - float(pb[i][2])).length() > 0.1:
			igual = false
	r.checar(igual, "nos mesmos lugares")
	GeradorVila.apagar(m, b)
	m.free()
