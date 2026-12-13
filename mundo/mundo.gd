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
var clima: Clima
var som: SomAmbiente
var entidades: Node3D      # pessoas, bichos, magias, objetos soltos
var lagos: Node3D
var construcoes: Node3D
var _estado_construcoes := {}
var _lagos: Array = []
var _rios: Array = []      # {pts, meia, vel, fluido, grade}
const CEL_RIO := 16.0
var alvo: Node3D:
	set(v):
		alvo = v
		if terreno:
			terreno.alvo = v
			natureza.alvo = v
			capim.alvo = v
			agua.alvo = v
		if v and construcoes:
			_atualizar_construcoes.call_deferred(true)

## Construções por perto (PLANO_100, parte 15): com povoados no mundo todo,
## só as construções perto de quem joga ficam montadas; as outras ficam nos
## dados, com o estado guardado, e voltam quando alguém chega perto. Sem
## alvo (editor sem câmera, testes), todas ficam montadas, como antes.
const RAIO_CONSTRUCOES := 420.0
const RAIO_TIRAR := 520.0
## O jogo liga isto antes de montar: não monta nada até ter alvo.
var adiar_construcoes := false
var _cons_tempo := 0.0
var _cons_fila: Array = []


var populacao: Populacao
var fauna: Fauna
var poder_global: PoderGlobal
## Dimensão em que o jogo está ("" = o mundo principal). Construções,
## moradores, regiões e portais têm o campo "dimensao"; só os desta aparecem.
static var dimensao := ""


## Chave de save desta dimensão (cada dimensão guarda o seu).
static func chave(nome: String) -> String:
	return nome if dimensao == "" else "%s@%s" % [nome, dimensao]


static func desta_dimensao(d: Dictionary) -> bool:
	return str(d.get("dimensao", "")) == dimensao
var sociedade: Sociedade


func _init() -> void:
	name = "Mundo"
	add_to_group("mundo")


## Monta o mundo do projeto aberto (ou um mundo de teste, sem projeto).
func montar(tamanho := -1, semente := -1, ajustes := {}) -> void:
	var dim := Registro.obter("dimensoes", dimensao) if dimensao != "" else {}
	if tamanho < 0:
		tamanho = int(dim.get("tamanho", Projeto.info.get("tamanho", 1024)))
	if semente < 0:
		semente = int(dim.get("semente", Projeto.info.get("semente", 7)))
	if not dim.is_empty():
		for k0: String in (dim.get("ajustes", {}) as Dictionary):
			if not ajustes.has(k0):
				ajustes[k0] = dim["ajustes"][k0]
	dados = DadosTerreno.new(tamanho, semente)
	dados.nivel_mar = float(Projeto.info.get("nivel_mar", 0.0))
	for k: String in ajustes:
		dados.gerador[k] = ajustes[k]
	dados.definir_biomas(Registro.todos("biomas"))
	if Projeto.aberto_algum():
		dados.carregar(Projeto.caminho("mundo/terreno" if dimensao == "" else "mundo/dim_%s" % dimensao))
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
	construcoes = Node3D.new()
	construcoes.name = "Construcoes"
	add_child(construcoes)
	if Projeto.estado.has("construcoes"):
		_estado_construcoes = (Projeto.estado["construcoes"] as Dictionary).duplicate(true)
	if not adiar_construcoes:
		for d: Dictionary in Registro.todos("construcoes"):
			refazer_construcao(str(d["id"]))
	Projeto.coletor("construcoes", estado_construcoes)
	for ic: Dictionary in Projeto.estado.get(chave("itens_no_chao"), []):
		var pp: Array = ic.get("pos", [0, 0, 0])
		var b := ItemNoChao.criar(Vector3(float(pp[0]), float(pp[1]), float(pp[2])), ic.get("conteudo", {}), self, str(ic.get("dono", "")), str(ic.get("tipo", "loot")))
		if b:
			b.criado = float(ic.get("criado", Relogio.minutos))
			b._caindo = false
			b.global_position = Vector3(float(pp[0]), float(pp[1]), float(pp[2]))
	# de hora em hora o chão é limpo (comum some, raro fica)
	Relogio.hora_mudou.connect(_limpar_chao)
	Projeto.coletor(chave("itens_no_chao"), func() -> Array:
		return get_tree().get_nodes_in_group("itens_no_chao").map(func(n: Node) -> Dictionary: return (n as ItemNoChao).estado()))
	# relíquias que já saíram (uma só no mundo)
	Loot.unicos = (Projeto.estado.get("loot_unicos", {}) as Dictionary).duplicate()
	Projeto.coletor("loot_unicos", func() -> Dictionary: return Loot.unicos.duplicate())
	Barramento.ouvir("morte", _ao_morrer)
	Barramento.ouvir("loot", _ao_loot)
	Registro.mudou.connect(func(tipo: String, _id: String) -> void:
		if tipo == "construcoes":
			refazer_construcao(_id)
			return
		if tipo == "portais":
			_montar_portais()
			return
		if tipo in ["modulos", "materiais_construcao"]:
			FormaPeca.limpar_cache()
			for c0: Node in construcoes.get_children():
				(c0 as Construcao).montar()
			return
		if tipo in ["lagos", "rios", "fluidos"]:
			refazer_lagos()
		elif tipo == "materiais_chao":
			aplicar_materiais()
		elif tipo == "biomas":
			dados.definir_biomas(Registro.todos("biomas"))
			refazer_tudo())
	var cl: Dictionary = Projeto.info.get("clima", {})
	ceu.nublado = float(cl.get("nublado", ceu.nublado))
	ceu.nevoa_base = float(cl.get("nevoa", ceu.nevoa_base))
	aplicar_materiais()
	sociedade = Sociedade.new()
	sociedade.mundo = self
	add_child(sociedade)
	clima = Clima.new()
	clima.mundo = self
	add_child(clima)
	som = SomAmbiente.new()
	som.mundo = self
	add_child(som)
	if Projeto.estado.has("clima"):
		clima.restaurar(Projeto.estado["clima"])
	Projeto.coletor("clima", clima.estado)
	if Projeto.estado.has(chave("natureza")):
		natureza.restaurar(Projeto.estado[chave("natureza")])
	Projeto.coletor(chave("natureza"), natureza.estado)
	poder_global = PoderGlobal.new()
	poder_global.mundo = self
	add_child(poder_global)
	_montar_portais()
	_assentar_chegadas()
	if not dim.is_empty() and ceu:
		ceu.tinta = Color.html(str(dim.get("cor_ceu", "3a2a5a")))
		ceu.forca_tinta = clampf(1.0 - float(dim.get("luz", 0.6)), 0.0, 0.9)
	pronto.emit()


## Cores e rugosidade dos materiais do chão (Registro "materiais_chao").
func aplicar_materiais() -> void:
	var m := terreno.material
	for d: Dictionary in Registro.todos("materiais_chao"):
		var id := str(d["id"])
		if id == "grama":
			m.set_shader_parameter("grama1", Color.html(str(d.get("cor", "5f8946"))))
			m.set_shader_parameter("grama2", Color.html(str(d.get("cor2", "6b9150"))))
		elif id in ["terra", "pedra", "areia", "neve", "lama", "cascalho", "musgo", "cinzas"]:
			m.set_shader_parameter(id, Color.html(str(d.get("cor", "888888"))).lerp(Color.html(str(d.get("cor2", d.get("cor", "888888")))), 0.5))
	_mats = {}
	for d2: Dictionary in Registro.todos("materiais_chao"):
		_mats[str(d2["id"])] = d2


var _mats := {}


## Propriedades do material do chão num ponto (velocidade, som do passo…).
func chao_em(p: Vector3) -> Dictionary:
	return _mats.get(dados.material_em(p.x, p.z), {})


func _exit_tree() -> void:
	Barramento.parar("morte", _ao_morrer)
	if Relogio.hora_mudou.is_connected(_limpar_chao):
		Relogio.hora_mudou.disconnect(_limpar_chao)
	Barramento.parar("loot", _ao_loot)


## Quem morre deixa o que tinha no chão (uma vez só: sai da ficha).
func _ao_morrer(d: Dictionary) -> void:
	var p := MarcasPessoa.achar_pessoa(str(d.get("alvo", "")))
	if p == null or p.mundo != self or p.eh_jogador:
		return
	var c := {"itens": (p.ficha.get("inventario", []) as Array).duplicate(true), "ouro": Inventario.ouro(p.ficha)}
	for slot: String in (p.ficha.get("equip", {}) as Dictionary):
		(c["itens"] as Array).append(Inventario.entrada_equipada(p.ficha, slot))
	for slot2: String in (p.ficha.get("aparencia_equip", {}) as Dictionary):
		(c["itens"] as Array).append({"id": str(p.ficha["aparencia_equip"][slot2]), "qtd": 1})
	p.ficha["inventario"] = []
	p.ficha["equip"] = {}
	p.ficha["equip_estado"] = {}
	p.ficha["aparencia_equip"] = {}
	p.ficha["ouro"] = 0
	# e o que a tabela de quem ele era sorteia (bandido, soldado, chefe…)
	if not p.eh_bicho() and not bool(p.ficha.get("invocado", false)):
		var rng := Sorte.rng("loot:" + str(p.ficha.get("id", "")))
		var extra := Loot.rolar(Loot.tabela_de(p.ficha), rng, Loot.contexto(self, p.global_position, {"nivel": int(p.ficha.get("nivel", 1)), "reino": str(p.ficha.get("reino", ""))}))
		c["ouro"] = int(c["ouro"]) + int(extra["ouro"])
		(c["itens"] as Array).append_array(extra["itens"])
		c["itens"] = Loot.juntar(c["itens"])
	if bool(p.ficha.get("invocado", false)):
		return
	ItemNoChao.criar(p.global_position, c, self, str(p.ficha.get("id", "")), "morte")


## Some o que passou do tempo no chão (ITENS: limpeza; raro não some).
func _limpar_chao(_h: int) -> void:
	if not is_inside_tree():
		return
	for n: Node in get_tree().get_nodes_in_group("itens_no_chao"):
		var b := n as ItemNoChao
		if b and b.vencido():
			b.queue_free()


## Baú quebrado espalha o que tinha (o aberto vai direto para quem abriu).
func _ao_loot(d: Dictionary) -> void:
	if str(d.get("motivo", "")) != "quebrou" or not d.get("posicao") is Vector3:
		return
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	ItemNoChao.criar(d["posicao"], Loot.rolar(str(d.get("tabela", "")), rng, Loot.contexto(self, d["posicao"])), self)


## Cria (ou refaz, ou tira) a construção de um id, guardando o estado do jogo.
## Longe de quem joga ela fica só nos dados (forcar = monta assim mesmo).
func refazer_construcao(id: String, forcar := false) -> void:
	var velha := construcoes.get_node_or_null("C_" + id) as Construcao
	if velha:
		_estado_construcoes[id] = velha.estado_salvo()
		construcoes.remove_child(velha)
		velha.queue_free()
	if not Registro.existe("construcoes", id):
		_estado_construcoes.erase(id)
		return
	var d := Registro.obter("construcoes", id)
	if not desta_dimensao(d):
		return
	if not forcar and (adiar_construcoes and alvo == null or not _construcao_perto(d, RAIO_CONSTRUCOES)):
		return
	var c := Construcao.criar(d, self, _estado_construcoes.get(id, {}))
	construcoes.add_child(c)


## A construção de um id montada agora (monta se estiver longe).
func garantir_construcao(id: String) -> Construcao:
	var c := construcao(id)
	if c == null:
		refazer_construcao(id, true)
		c = construcao(id)
	return c


## Desmonta uma construção e guarda o estado dela (ela volta quando chegar perto).
func guardar_construcao(id: String) -> void:
	var c := construcao(id)
	if c and not c.simulacao:
		_estado_construcoes[id] = c.estado_salvo()
		construcoes.remove_child(c)
		c.queue_free()


func _construcao_perto(d: Dictionary, raio: float) -> bool:
	if alvo == null or not is_instance_valid(alvo) or not alvo.is_inside_tree():
		return true
	var p: Array = d.get("pos", [0, 0, 0])
	var a := alvo.global_position
	return Vector2(float(p[0]) - a.x, float(p[2]) - a.z).length() < raio


## Monta as que chegaram perto e guarda as que ficaram longe. `tudo` = monta
## na hora todas as de perto (ao entrar no mundo), senão umas por quadro.
func _atualizar_construcoes(tudo := false) -> void:
	if alvo == null or not is_instance_valid(alvo) or not alvo.is_inside_tree() or construcoes == null:
		return
	var a := alvo.global_position
	# as montadas que ficaram longe: guarda (só as que estão de pé)
	for n: Node in construcoes.get_children():
		var c := n as Construcao
		if c == null or c.simulacao or c.is_queued_for_deletion():
			continue
		var pc := c.global_position
		if Vector2(pc.x - a.x, pc.z - a.z).length() > RAIO_TIRAR:
			var idc := str(c.def.get("id", ""))
			_estado_construcoes[idc] = c.estado_salvo()
			construcoes.remove_child(c)
			c.queue_free()
	# as que chegaram perto: só nas casas da grade em volta (1.5: antes olhava todas)
	var fila: Array = []
	var g := _grade_construcoes()
	var ca := Vector2i(floori(a.x / CELULA_CONS), floori(a.z / CELULA_CONS))
	var rc := ceili(RAIO_CONSTRUCOES / CELULA_CONS)
	for gz in range(ca.y - rc, ca.y + rc + 1):
		for gx in range(ca.x - rc, ca.x + rc + 1):
			for d: Dictionary in g.get(Vector2i(gx, gz), []):
				var id := str(d["id"])
				var p: Array = d.get("pos", [0, 0, 0])
				var dist := Vector2(float(p[0]) - a.x, float(p[2]) - a.z).length()
				if dist < RAIO_CONSTRUCOES and construcoes.get_node_or_null("C_" + id) == null:
					fila.append([dist, id])
	fila.sort_custom(func(x: Array, y: Array) -> bool: return x[0] < y[0])
	_cons_fila = fila.map(func(x: Array) -> String: return x[1])
	if tudo:
		while not _cons_fila.is_empty():
			refazer_construcao(_cons_fila.pop_front(), true)


## As construções desta dimensão numa grade de 128 m (refeita quando o Registro muda).
const CELULA_CONS := 128.0
var _grade_cons := {}
var _grade_chave := ""


func _grade_construcoes() -> Dictionary:
	var chave := "%d/%s" % [Registro.versao, Mundo.dimensao]
	if chave == _grade_chave:
		return _grade_cons
	_grade_cons = {}
	for d: Dictionary in Registro.todos("construcoes"):
		if not desta_dimensao(d):
			continue
		var p: Array = d.get("pos", [0, 0, 0])
		var k := Vector2i(floori(float(p[0]) / CELULA_CONS), floori(float(p[2]) / CELULA_CONS))
		if not _grade_cons.has(k):
			_grade_cons[k] = []
		(_grade_cons[k] as Array).append(d)
	_grade_chave = chave
	return _grade_cons


func _process(delta: float) -> void:
	var _perfil_t := Perfil.t0()
	_process_medido(delta)
	Perfil.soma("mundo", _perfil_t)


func _process_medido(delta: float) -> void:
	if alvo == null or construcoes == null:
		return
	_cons_tempo -= delta
	if _cons_tempo <= 0.0:
		_cons_tempo = 0.5
		_atualizar_construcoes()
	var n := 0
	while not _cons_fila.is_empty() and n < 2:
		var id: String = _cons_fila.pop_front()
		if construcao(id) == null and Registro.existe("construcoes", id):
			refazer_construcao(id, true)
			n += 1


func construcao(id: String) -> Construcao:
	return construcoes.get_node_or_null("C_" + id) as Construcao


func estado_construcoes() -> Dictionary:
	var r := _estado_construcoes.duplicate(true)
	for c: Node in construcoes.get_children():
		var cons := c as Construcao
		if cons and not cons.simulacao:
			var e := cons.estado_salvo()
			var vazio := true
			for k: String in e:
				if not (e[k] as Dictionary).is_empty():
					vazio = false
			if vazio:
				r.erase(str(cons.def.get("id", "")))
			else:
				r[str(cons.def.get("id", ""))] = e
	return r


## Refaz o chão e as plantas de todos os pedaços (bioma ou gerador mudou).
func refazer_tudo() -> void:
	var todos: Array = []
	for cz in dados.pedacos:
		for cx in dados.pedacos:
			todos.append(Vector2i(cx, cz))
	terreno.refazer(todos)
	natureza.refazer(todos)
	capim.refazer()


## Refaz lagos e rios (água, lava, ácido…) a partir do Registro.
func refazer_lagos() -> void:
	if lagos == null:
		return
	for c: Node in lagos.get_children():
		c.queue_free()
	_lagos = Registro.todos("lagos")
	for d: Dictionary in _lagos:
		lagos.add_child(Lago.criar(d))
	_rios.clear()
	for d: Dictionary in Registro.todos("rios"):
		lagos.add_child(Rio.criar(d))
		var pts := PackedVector3Array()
		for c: Variant in d.get("curva", []):
			pts.append(Vector3(float(c[0]), float(c[1]), float(c[2])))
		var meia := float(d.get("largura", 6.0)) * 0.5
		var alc := int(ceil((meia + Rio.PASSO) / CEL_RIO))
		var grade := {}
		for i in pts.size():
			var cel := Vector2i(floori(pts[i].x / CEL_RIO), floori(pts[i].z / CEL_RIO))
			for oz in range(-alc, alc + 1):
				for ox in range(-alc, alc + 1):
					var k := cel + Vector2i(ox, oz)
					if not grade.has(k):
						grade[k] = []
					(grade[k] as Array).append(i)
		_rios.append({"pts": pts, "meia": meia, "vel": float(d.get("velocidade", 1.5)), "fluido": str(d.get("fluido", "agua")), "grade": grade})


## A água num ponto: {"nivel", "corrente" (m/s), "fluido"}. Lago, rio ou mar.
func agua_em(x: float, z: float) -> Dictionary:
	for d: Dictionary in _lagos:
		var c: Array = d.get("centro", [0, 0])
		if Vector2(x - float(c[0]), z - float(c[1])).length() <= float(d.get("raio", 0.0)):
			return {"nivel": float(d.get("nivel", 0.0)), "corrente": Vector3.ZERO, "fluido": str(d.get("fluido", "agua"))}
	var cel := Vector2i(floori(x / CEL_RIO), floori(z / CEL_RIO))
	for r: Dictionary in _rios:
		var lista: Variant = (r["grade"] as Dictionary).get(cel)
		if lista == null:
			continue
		var pts: PackedVector3Array = r["pts"]
		var melhor := -1
		var md := INF
		for i: int in lista:
			var dd := Vector2(pts[i].x - x, pts[i].z - z).length_squared()
			if dd < md:
				md = dd
				melhor = i
		var meia: float = r["meia"]
		if melhor >= 0 and md <= (meia + 0.5) * (meia + 0.5):
			var dir := pts[mini(melhor + 1, pts.size() - 1)] - pts[maxi(melhor - 1, 0)]
			var corrente := Vector3(dir.x, 0.0, dir.z).normalized() * float(r["vel"])
			return {"nivel": pts[melhor].y, "corrente": corrente, "fluido": r["fluido"]}
	return {"nivel": dados.nivel_mar, "corrente": Vector3.ZERO, "fluido": "agua"}


## Nível da água num ponto: o do lago ou do rio, se tiver ali, senão o do mar.
func nivel_agua(x: float, z: float) -> float:
	return float(agua_em(x, z)["nivel"])


func salvar() -> void:
	if Projeto.aberto_algum() and dados:
		dados.salvar(Projeto.caminho("mundo/terreno" if dimensao == "" else "mundo/dim_%s" % dimensao))


func altura(x: float, z: float) -> float:
	return dados.altura(x, z)


## Ponto no chão (com a altura certa).
func no_chao(x: float, z: float) -> Vector3:
	return Vector3(x, dados.altura(x, z), z)


## Nome do lugar onde está um ponto (as regiões vêm do editor de mundo).
func nome_lugar(p: Vector3) -> String:
	var r := regiao_em(p)
	return str(r.get("nome", "")) if not r.is_empty() else "Lugar sem nome"


## A região (definição) que contém um ponto; a menor ganha quando uma está dentro da outra.
func regiao_em(p: Vector3) -> Dictionary:
	var achou: Dictionary = {}
	var menor := INF
	for r: Dictionary in Registro.todos("regioes"):
		var area: Array = r.get("area", [])
		if area.size() < 3 or not desta_dimensao(r):
			continue
		var poli := PackedVector2Array()
		for v: Variant in area:
			poli.append(Vector2(float(v[0]), float(v[1])))
		if Geometry2D.is_point_in_polygon(Vector2(p.x, p.z), poli):
			var caixa := Rect2(poli[0], Vector2.ZERO)
			for q in poli:
				caixa = caixa.expand(q)
			var tam := caixa.get_area()
			if tam < menor:
				menor = tam
				achou = r
	return achou


## Perigos do lugar agora: "frio" (de noite, nevando ou no inverno) e "calor" (de dia).
func perigos_em(p: Vector3) -> Array:
	var r: Array = []
	var lista: Array = dados.bioma_em(p.x, p.z).get("perigos", [])
	var reg := regiao_em(p)
	if reg.has("perigos"):
		lista = reg["perigos"]
	var dia := Relogio.claridade()
	var nevando := clima != null and clima.tipo == "neve" and clima.intensidade > 0.2
	var inverno := (Relogio.calendario.get("estacoes", []) as Array).size() == 4 and Relogio.estacao() == 3
	if lista.has("frio") and (dia < 0.5 or nevando or inverno):
		r.append("frio")
	if lista.has("calor") and dia > 0.6:
		r.append("calor")
	return r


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



# ---------------------------------------------------------------- portais entre dimensões

## Portais desta dimensão (Registro "portais": pos, de, para): um anel que brilha.
func _montar_portais() -> void:
	for velho: Node in get_tree().get_nodes_in_group("portais_dimensao") if is_inside_tree() else []:
		velho.queue_free()
	for d: Dictionary in Registro.todos("portais"):
		if str(d.get("de", "")) != dimensao:
			continue
		var p: Array = d.get("pos", [0, 0, 0])
		var pos := Vector3(float(p[0]), 0.0, float(p[2]))
		pos.y = altura(pos.x, pos.z)
		var n := Node3D.new()
		n.name = "Portal_" + str(d["id"])
		n.add_to_group("portais_dimensao")
		n.set_meta("portal", d)
		add_child(n)
		n.global_position = pos
		var anel := MeshInstance3D.new()
		var t := TorusMesh.new()
		t.inner_radius = 1.1
		t.outer_radius = 1.35
		t.rings = 24
		t.ring_segments = 8
		anel.mesh = t
		anel.rotation.x = PI * 0.5
		anel.position.y = 1.4
		var mt := StandardMaterial3D.new()
		mt.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mt.albedo_color = Color(0.75, 0.55, 1.0)
		mt.emission_enabled = true
		mt.emission = Color(0.6, 0.4, 1.0)
		anel.material_override = mt
		n.add_child(anel)
		var miolo := MeshInstance3D.new()
		var q := QuadMesh.new()
		q.size = Vector2(2.2, 2.2)
		miolo.mesh = q
		miolo.position.y = 1.4
		var mm := StandardMaterial3D.new()
		mm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mm.albedo_color = Color(0.35, 0.2, 0.6, 0.55)
		mm.cull_mode = BaseMaterial3D.CULL_DISABLED
		miolo.material_override = mm
		n.add_child(miolo)
		var luz := OmniLight3D.new()
		luz.light_color = Color(0.7, 0.5, 1.0)
		luz.omni_range = 6.0
		luz.position.y = 1.4
		n.add_child(luz)



## Construções que chegaram de outra dimensão: o chão de cá se nivela embaixo
## delas e as plantas saem de dentro (uma vez só).
func _assentar_chegadas() -> void:
	var areas: Array = []
	var mex := {}
	for d: Dictionary in Registro.todos("construcoes"):
		if not bool(d.get("assentar", false)) or not desta_dimensao(d):
			continue
		var p: Array = d.get("pos", [0, 0, 0])
		var pos := Vector3(float(p[0]), float(p[1]), float(p[2]))
		var r := 5.0
		var c := construcao(str(d.get("id", "")))
		if c:
			for pc: Variant in c.pecas:
				if pc and is_instance_valid(pc):
					var cx := (pc as PecaConstrucao).caixa_mundo()
					for q: Vector3 in [cx.position, cx.end, Vector3(cx.position.x, 0, cx.end.z), Vector3(cx.end.x, 0, cx.position.z)]:
						r = maxf(r, Vector2(q.x - pos.x, q.z - pos.z).length())
		# assenta na altura do chão de cá (não abre buraco nem fica no ar)
		pos.y = GeradorVila._altura_lote(dados, pos, r)
		for ch: Vector2i in PincelTerreno.aplicar(dados, "nivelar", pos, r + 1.5, 6.0, 0.35, 1.0, pos.y, 1.0, {}):
			mex[ch] = true
		areas.append([pos, r + 2.0])
		var d2 := d.duplicate(true)
		d2["pos"] = [pos.x, pos.y, pos.z]
		d2.erase("assentar")
		Registro.registrar("construcoes", d2, true)
	if not areas.is_empty():
		terreno.refazer(mex.keys())
		GeradorVila._tirar_plantas(self, areas)
