class_name Mundo
extends Node3D
## O mundo aberto de um projeto: chão, plantas, capim, água e céu.
## Quem usa (jogo ou editor) diz quem é o alvo (a câmera ou o jogador).

signal pronto

var dados: DadosTerreno
var terreno: Terreno
var natureza: Natureza
var capim: Capim
var agua: Agua
var ceu: Ceu
var entidades: Node3D      # pessoas, bichos, magias, objetos soltos
var lagos: Node3D
var alvo: Node3D:
	set(v):
		alvo = v
		if terreno:
			terreno.alvo = v
			natureza.alvo = v
			capim.alvo = v
			agua.alvo = v


func _init() -> void:
	name = "Mundo"


## Monta o mundo do projeto aberto (ou um mundo de teste, sem projeto).
func montar(tamanho := -1, semente := -1, ajustes := {}) -> void:
	if tamanho < 0:
		tamanho = int(Projeto.info.get("tamanho", 1024))
	if semente < 0:
		semente = int(Projeto.info.get("semente", 7))
	dados = DadosTerreno.new(tamanho, semente)
	dados.nivel_mar = float(Projeto.info.get("nivel_mar", 0.0))
	for k: String in ajustes:
		dados.gerador[k] = ajustes[k]
	if Projeto.aberto_algum():
		dados.carregar(Projeto.caminho("mundo/terreno"))
	ceu = Ceu.new()
	add_child(ceu)
	terreno = Terreno.new(dados)
	terreno.name = "Terreno"
	add_child(terreno)
	natureza = Natureza.new(dados)
	natureza.name = "Natureza"
	add_child(natureza)
	capim = Capim.new(dados)
	add_child(capim)
	agua = Agua.new()
	agua.nivel = dados.nivel_mar
	add_child(agua)
	entidades = Node3D.new()
	entidades.name = "Entidades"
	add_child(entidades)
	lagos = Node3D.new()
	lagos.name = "Lagos"
	add_child(lagos)
	refazer_lagos()
	Registro.mudou.connect(func(tipo: String, _id: String) -> void:
		if tipo == "lagos":
			refazer_lagos())
	var clima: Dictionary = Projeto.info.get("clima", {})
	ceu.nublado = float(clima.get("nublado", ceu.nublado))
	ceu.nevoa_base = float(clima.get("nevoa", ceu.nevoa_base))
	if Projeto.estado.has("natureza"):
		natureza.restaurar(Projeto.estado["natureza"])
	Projeto.coletor("natureza", natureza.estado)
	pronto.emit()


func refazer_lagos() -> void:
	if lagos == null:
		return
	for c: Node in lagos.get_children():
		c.queue_free()
	for d: Dictionary in Registro.todos("lagos"):
		lagos.add_child(Lago.criar(d))


## Nível da água num ponto: o do lago, se tiver um ali, senão o do mar.
func nivel_agua(x: float, z: float) -> float:
	for d: Dictionary in Registro.todos("lagos"):
		var c: Array = d.get("centro", [0, 0])
		if Vector2(x - float(c[0]), z - float(c[1])).length() <= float(d.get("raio", 0.0)):
			return float(d.get("nivel", 0.0))
	return dados.nivel_mar


func salvar() -> void:
	if Projeto.aberto_algum() and dados:
		dados.salvar(Projeto.caminho("mundo/terreno"))


func altura(x: float, z: float) -> float:
	return dados.altura(x, z)


## Ponto no chão (com a altura certa).
func no_chao(x: float, z: float) -> Vector3:
	return Vector3(x, dados.altura(x, z), z)


## Nome do lugar onde está um ponto (as regiões vêm do editor de mundo).
func nome_lugar(_p: Vector3) -> String:
	var regioes := Registro.todos("regioes")
	for r: Dictionary in regioes:
		var area: Array = r.get("area", [])
		if area.size() >= 3:
			var poli := PackedVector2Array()
			for v: Variant in area:
				poli.append(Vector2(float(v[0]), float(v[1])))
			if Geometry2D.is_point_in_polygon(Vector2(_p.x, _p.z), poli):
				return str(r.get("nome", ""))
	return "Lugar sem nome"


## Espera o chão em volta de um ponto estar desenhado e com colisão.
func esperar_chao(p: Vector3, max_seg := 20.0, ao_avancar := Callable()) -> void:
	terreno.preparar_em(p)
	var t := 0.0
	while t < max_seg:
		await get_tree().process_frame
		t += get_process_delta_time()
		if ao_avancar.is_valid():
			ao_avancar.call(terreno.progresso())
		if not terreno.ocupado() and terreno.pedacos_visiveis() > 0:
			break
