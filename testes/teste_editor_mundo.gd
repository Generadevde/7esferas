extends RefCounted
## Editor de mundo: pincéis, desfazer, estrada, regiões com nome, lagos,
## gerador que mantém o que foi feito à mão.

var r: Object


func _dados() -> DadosTerreno:
	var d := DadosTerreno.new(256, 5)
	d.gerador["colinas"] = 0.0
	d.gerador["montanhas"] = 0.0
	d.gerador["detalhe"] = 0.0
	d.gerador["base"] = 6.0
	d.gerador["costa"] = 1.2
	d.configurar(256, 5)
	return d


func teste_elevar_e_desfazer() -> void:
	var d := _dados()
	var antes := d.altura(128, 128)
	var reg := {}
	var mexidos := PincelTerreno.aplicar(d, "elevar", Vector3(128, antes, 128), 6.0, 5.0, 0.5, 1.0, 0.0, 1.0, reg)
	r.checar(not mexidos.is_empty(), "mexeu em pedaços")
	r.checar(d.altura(128, 128) > antes + 2.0, "o centro subiu")
	r.perto(d.altura(140, 140), antes, 0.01, "fora do raio não mexe")
	PincelTerreno.reverter(d, reg, -1.0)
	r.perto(d.altura(128, 128), antes, 0.001, "desfazer volta exatamente")
	PincelTerreno.reverter(d, reg, 1.0)
	r.checar(d.altura(128, 128) > antes + 2.0, "refazer sobe de novo")


func teste_suavizar_e_terracear() -> void:
	var d := _dados()
	var reg := {}
	PincelTerreno.aplicar(d, "elevar", Vector3(128, 6, 128), 2.0, 20.0, 0.0, 0.5, 0.0, 1.0, reg)
	var pico := d.altura(128, 128)
	for i in 20:
		PincelTerreno.aplicar(d, "suavizar", Vector3(128, 6, 128), 6.0, 10.0, 0.3, 0.1, 0.0, 1.0, reg)
	r.checar(d.altura(128, 128) < pico, "suavizar baixa o pico")
	var reg2 := {}
	for i in 40:
		PincelTerreno.aplicar(d, "terracear", Vector3(100, 6, 100), 5.0, 10.0, 0.0, 0.2, 0.0, 4.0, reg2)
	var h := d.altura(100, 100)
	r.perto(fposmod(h + 2.0, 4.0) - 2.0, 0.0, 0.3, "terracear leva para um degrau de 4 m (%.2f)" % h)


func teste_pintar_e_estrada() -> void:
	var d := _dados()
	var reg := {}
	PincelTerreno.aplicar(d, "pedra", Vector3(60, 6, 60), 3.0, 10.0, 0.0, 1.0, 0.0, 1.0, reg)
	var p := d.pintura_vertice(60, 60, d.altura(60, 60), 0.0)
	r.checar(p[1] > 0.9, "pintou pedra")
	var reg2 := {}
	PincelTerreno.estrada(d, Vector3(20, 6, 20), Vector3(60, 6, 20), 3.0, reg2)
	var pe := d.pintura_vertice(40, 20, d.altura(40, 20), 0.0)
	r.checar(pe[0] > 0.5, "a estrada pinta terra no caminho")


func teste_protegido() -> void:
	var d := _dados()
	var antes := d.altura(128, 128)
	PincelTerreno.aplicar(d, "elevar", Vector3(128, 6, 128), 6.0, 5.0, 0.5, 1.0, 0.0, 1.0, {},
		func(vx: int, vz: int) -> bool: return vx > 100)
	r.perto(d.altura(128, 128), antes, 0.001, "zona intocável não muda")


func teste_gerador_mantem_o_manual() -> void:
	var d := _dados()
	var reg := {}
	var base := d.altura(128, 128)
	PincelTerreno.aplicar(d, "elevar", Vector3(128, 6, 128), 4.0, 5.0, 0.0, 1.0, 0.0, 1.0, reg)
	var subiu := d.altura(128, 128) - base
	d.gerador["base"] = 10.0
	d.configurar(256, 5)
	r.perto(d.altura(128, 128), d.altura_base(128, 128) + subiu, 0.01, "a base mudou e o que foi feito à mão continua por cima")


func teste_regiao_e_lago() -> void:
	var m := Mundo.new()
	(Engine.get_main_loop() as SceneTree).root.add_child(m)
	m.montar(256, 5, {"colinas": 0.0, "montanhas": 0.0, "detalhe": 0.0, "base": 6.0, "costa": 1.2})
	Registro.registrar("regioes", {"id": "teste_vale", "nome": "Vale de Teste", "area": [[10, 10], [60, 10], [60, 60], [10, 60]]}, false)
	r.igual(m.nome_lugar(Vector3(30, 0, 30)), "Vale de Teste")
	r.igual(m.nome_lugar(Vector3(100, 0, 100)), "Lugar sem nome")
	Registro.registrar("lagos", {"id": "teste_lago", "nome": "Lago", "centro": [128, 128], "raio": 10, "nivel": 7.5}, false)
	r.perto(m.nivel_agua(130, 128), 7.5, 0.001, "no lago, o nível é o do lago")
	r.perto(m.nivel_agua(200, 200), m.dados.nivel_mar, 0.001, "fora, o do mar")
	r.igual(m.lagos.get_child_count() >= 1, true, "o lago aparece")
	Registro.remover("regioes", "teste_vale")
	Registro.remover("lagos", "teste_lago")
	m.free()
