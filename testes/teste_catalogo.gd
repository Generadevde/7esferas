extends Node
## Etapa 10: os 200 poderes do catálogo (docs/CATALOGO.md) na arena — cada um
## é lançado por uma pessoa diante de dois alvos, com o mesmo executor do jogo,
## e tem de fazer o efeito da peça principal sem quebrar. Mede dano, cura e
## duração. Os bloqueados só precisam rodar sem erro.

var r: Object
const ACELERAR := 6.0
var _raiz_antes: Array = []


func _pessoa(id: String, pos: Vector3, extra := {}) -> Pessoa:
	var f := GeradorPessoas.gerar(hash(id), {"idade": 25.0})
	f["id"] = id
	for k: String in extra:
		f[k] = extra[k]
	var p := Pessoa.new(f)
	add_child(p)
	p.global_position = pos
	p.set_physics_process(false)
	return p


func _esperar(seg: float) -> void:
	var t := 0.0
	while t < seg:
		await get_tree().process_frame
		t += get_process_delta_time()    # já vem com a escala do tempo


func _limpar() -> void:
	for c in get_children():
		c.free()
	# tudo o que as peças puseram na raiz (efeitos, barreiras com colisão, invocações)
	for c3: Node in get_tree().root.get_children():
		if not _raiz_antes.has(c3) and c3 != self and not c3.is_ancestor_of(self):
			c3.free()
	for raiz: Node in [get_tree().root, get_tree().current_scene]:
		if raiz == null:
			continue
		for c2 in raiz.get_children():
			if c2 is InstanciaMagia or c2 is NucleoMagia or c2 is RastroMagia or (c2 is Pessoa and str((c2 as Pessoa).ficha.get("id", "")).begins_with("inv")):
				c2.free()
	InstanciaMagia.projeteis.clear()
	InstanciaMagia.feixes.clear()
	InstanciaMagia.barreiras.clear()
	InstanciaMagia.ativas_no_mundo.clear()
	PecaTempo.zonas.clear()
	PecaFeixe.encontros.clear()
	Sincronia.pares.clear()
	Relogio.locais.clear()
	# invocações e restos que as peças põem fora deste nó
	for n: Node in get_tree().get_nodes_in_group("pessoas"):
		if is_instance_valid(n) and not is_ancestor_of(n):
			var fid := str((n as Pessoa).ficha.get("id", ""))
			if (n as Pessoa).ficha.has("invocado_por") or fid.begins_with("inv") or str((n as Pessoa).ficha.get("aliado_de", "")) == "lancador":
				n.free()


## As linhas da matriz: [número, id, situação].
func _matriz() -> Array:
	var out: Array = []
	var f := FileAccess.open("res://docs/CATALOGO.md", FileAccess.READ)
	if f == null:
		return out
	while not f.eof_reached():
		var l := f.get_line()
		var re := RegEx.create_from_string("^\\| (\\d{3}) \\| ([a-z0-9_]+) \\|.*\\| (aprovado|parcial|bloqueado) \\|")
		var mm := re.search(l)
		if mm:
			out.append([int(mm.get_string(1)), mm.get_string(2), mm.get_string(3)])
	return out


func teste_200_no_catalogo() -> void:
	var lista := _matriz()
	r.igual(lista.size(), 200, "a matriz tem os 200")
	var faltam := lista.filter(func(x: Array) -> bool: return not Registro.existe("magias", str(x[1])))
	r.igual(faltam, [], "todos existem como magia")
	for x: Array in lista:
		var d := Registro.obter("magias", str(x[1]))
		r.checar(Magias.validar(Magias.normalizar(d)).is_empty(), "%03d %s é válida" % [int(x[0]), x[1]])


func teste_arena_dos_200() -> void:
	Engine.time_scale = ACELERAR
	_raiz_antes = get_tree().root.get_children()
	var lista := _matriz()
	var sem_efeito: Array = []
	var medicoes := {}
	for x: Array in lista:
		var id := str(x[1])
		var def := Registro.obter("magias", id)
		if def.is_empty():
			continue
		var res: Dictionary = await _provar(def)
		medicoes[id] = res
		# só espetáculo (o catálogo diz: sem dano nem efeito de combate)
		var espetaculo := str(def.get("descricao", "")).contains("sem dano ou efeito de combate")
		if str(x[2]) != "bloqueado" and not espetaculo and not bool(res["fez"]):
			sem_efeito.append("%03d %s" % [int(x[0]), id])
		_limpar()
	Engine.time_scale = 1.0
	r.igual(sem_efeito, [], "todos os aprovados e parciais fizeram efeito na arena")
	# guarda a medição para o relatório
	var arq := FileAccess.open("user://medicao_catalogo.json", FileAccess.WRITE)
	if arq:
		arq.store_string(JSON.stringify(medicoes, "\t"))


func _provar(def: Dictionary) -> Dictionary:
	var a := _pessoa("lancador", Vector3(0, 0, 0), {"esfera": str(def.get("esfera", "energia"))})
	a.atributos.base["energia_max"] = 99999.0
	a.atributos._mudou()
	a.atributos.energia = 99999.0
	a.atributos.vida = a.atributos.valor("vida_max") * 0.5
	var b := _pessoa("alvo1", Vector3(0, 0, -7), {"hostis": ["lancador"]})
	var c := _pessoa("alvo2", Vector3(2.0, 0, -1.5), {"hostis": ["lancador"]})
	a.ficha["hostis"] = ["alvo1", "alvo2"]
	var vida_b := b.atributos.vida + c.atributos.vida
	var vida_a := a.atributos.vida
	var pos_a := a.global_position
	var mods_a := a.atributos.mods.size()
	var mods_b := b.atributos.mods.size() + c.atributos.mods.size()
	var pessoas0 := get_tree().get_nodes_in_group("pessoas").size()
	var t0 := Time.get_ticks_msec()
	var inst: Object = InstanciaMagia.lancar(a, def, b.global_position + Vector3(0, 1.0, 0), b)
	var dur := 0.0
	var fez := false
	# poderes com espera (runas, atraso) ganham o tempo da espera
	var limite := 3.2
	for pc: Dictionary in def.get("pecas", []):
		if str(pc.get("tipo", "")) == "esperar":
			limite += float(pc.get("segundos", 2.0))
	var barreira := false
	var invocou := false
	while dur < limite:
		await _esperar(0.2)
		dur += 0.2
		barreira = barreira or not InstanciaMagia.barreiras.is_empty()
		invocou = invocou or get_tree().get_nodes_in_group("pessoas").size() > pessoas0
		fez = _fez(a, b, c, inst, vida_a, vida_b, pos_a, mods_a, mods_b, barreira, invocou)
		if fez and dur >= 0.6:
			break
	var valida := is_instance_valid(inst)
	return {"fez": fez, "dano": snappedf(float(inst.get("dano_total")) if valida else 0.0, 0.1), "cura": snappedf(float(inst.get("cura_total")) if valida else 0.0, 0.1),
		"seg": snappedf(dur, 0.1), "ms": Time.get_ticks_msec() - t0}


func _fez(a: Pessoa, b: Pessoa, c: Pessoa, inst, vida_a: float, vida_b: float, pos_a: Vector3, mods_a: int, mods_b: int, barreira: bool, invocou: bool) -> bool:
	if is_instance_valid(inst) and (float(inst.get("dano_total")) > 0.0 or float(inst.get("cura_total")) > 0.0):
		return true
	if b.atributos.vida + c.atributos.vida < vida_b - 0.01 or a.atributos.vida > vida_a + 0.01:
		return true
	if barreira or invocou:
		return true
	if a.global_position.distance_to(pos_a) > 0.5 or b.global_position.distance_to(Vector3(0, 0, -7)) > 0.5:
		return true
	for p0: Pessoa in [b, c]:
		if p0._empurrao.length() > 0.05 or p0._desloc.length() > 0.01 or absf(p0.velocity.y) > 0.05:
			return true
	if not PecaTempo.zonas.is_empty():
		return true
	if a.atributos.mods.size() != mods_a or b.atributos.mods.size() + c.atributos.mods.size() != mods_b:
		return true
	if (a.marcas and not a.marcas.lista.is_empty()) or (b.marcas and not b.marcas.lista.is_empty()):
		return true
	for p: Pessoa in [a, b, c]:
		if p.estados and not p.estados.ativos.is_empty():
			return true
	if not Relogio.locais.is_empty():
		return true
	if not get_tree().get_nodes_in_group("portais_magia").is_empty():
		return true
	return false
