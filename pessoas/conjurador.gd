class_name Conjurador
extends Node
## As magias de uma pessoa (jogador e NPC iguais): quais ela conhece, quais
## estão na barra (1 2 3 4 Q E R), recargas, cargas e lançar.
## Fica salvo na ficha: "magias" (ids conhecidos) e "barra" (7 ids ou "").

const SLOTS := 7

var pessoa: Pessoa
var recargas := {}     # id -> segundos que faltam
var cargas := {}       # id -> cargas usadas
var atual: InstanciaMagia
## Para testes: sem custo e sem recarga.
var livre := false


func _init(p: Pessoa) -> void:
	pessoa = p
	name = "Conjurador"


func _ready() -> void:
	var f := pessoa.ficha
	if not f.has("magias"):
		f["magias"] = iniciais(str(f.get("esfera", "")))
	# poder copiado (peça Copiar) não passa de um jogo salvo para o outro
	for mid: String in (f.get("copias", {}) as Dictionary).keys():
		esquecer(mid)
	f.erase("copias")
	if not f.has("barra"):
		var barra: Array = []
		for id: String in f["magias"]:
			if barra.size() < SLOTS:
				barra.append(id)
		while barra.size() < SLOTS:
			barra.append("")
		f["barra"] = barra


## As magias que uma pessoa dessa esfera já conhece ao nascer (marcadas "inicial" no editor).
static func iniciais(esfera: String) -> Array:
	var r: Array = []
	for d: Dictionary in Registro.todos("magias"):
		if str(d.get("esfera", "")) == esfera and bool(d.get("inicial", false)):
			r.append(str(d["id"]))
	return r


func conhecidas() -> Array:
	return pessoa.ficha.get("magias", [])


func barra() -> Array:
	return pessoa.ficha.get("barra", [])


func conhece(id: String) -> bool:
	return conhecidas().has(id)


func aprender(id: String) -> bool:
	if conhece(id) or Registro.obter("magias", id).is_empty():
		return false
	(pessoa.ficha["magias"] as Array).append(id)
	var b := barra()
	var vazio := b.find("")
	if vazio >= 0:
		b[vazio] = id
	Barramento.emitir("magia_aprendida", {"alvo": str(pessoa.ficha.get("id", "")), "magia": id})
	return true


func esquecer(id: String) -> void:
	(pessoa.ficha["magias"] as Array).erase(id)
	var b := barra()
	for i in b.size():
		if b[i] == id:
			b[i] = ""


func por_na_barra(slot: int, id: String) -> void:
	var b := barra()
	if slot < 0 or slot >= b.size():
		return
	if id != "":
		var antes := b.find(id)
		if antes >= 0:
			b[antes] = b[slot]
	b[slot] = id


func id_do_slot(slot: int) -> String:
	var b := barra()
	return str(b[slot]) if slot >= 0 and slot < b.size() else ""


## Fração da recarga que falta (1 = acabou de usar, 0 = pronta).
func recarga(id: String) -> float:
	var def := Registro.obter("magias", id)
	if def.is_empty() or not recargas.has(id):
		return 0.0
	# a maestria encurta a recarga: a fração é sobre a recarga que esta pessoa tem
	var total := float(def.get("recarga", 1.0)) * Maestria.mult_recarga(pessoa.ficha, id)
	return clampf(float(recargas[id]) / maxf(0.01, total), 0.0, 1.0)


## Por que não dá para usar agora ("" = dá).
func motivo(id: String) -> String:
	if id == "":
		return "vazio"
	var def := Registro.obter("magias", id)
	if def.is_empty():
		return "não existe"
	if not conhece(id):
		return "não conhece"
	if recargas.has(id) and not livre:
		return "recarregando"
	if not pessoa.estado in ["normal", "ar", "montado"]:
		return "ocupado"
	if pessoa.estados and pessoa.estados.tem("silencio"):
		return "silenciado"
	if conjurando():
		return "conjurando"
	return ""


func conjurando() -> bool:
	return atual != null and is_instance_valid(atual) and not atual.acabou() and pessoa.estado == "acao"


## Lança a magia. `mira_viva` (opcional) é chamada a cada quadro para quem segue a mira (feixes).
func usar(id: String, mira: Vector3, alvo: Node3D = null, mira_viva := Callable()) -> InstanciaMagia:
	# lançar a armadura gigante de novo desfaz a que está de pé (sem gastar)
	var gigante := ColossoMagia.de(pessoa)
	if gigante and conhece(id) and "colosso" in Magias.pecas_da_senha(Registro.obter("magias", id)):
		gigante.desfazer(false)
		return null
	if motivo(id) != "":
		return null
	var def := Magias.normalizar(Registro.obter("magias", id))
	if not livre:
		# a maestria deixa a magia mais barata e com menos recarga
		pessoa.gastar_energia(float(def["custo"]) * Maestria.mult_custo(pessoa.ficha, id))
		recargas[id] = float(def["recarga"]) * Maestria.mult_recarga(pessoa.ficha, id)
	Evolucao.treinar(pessoa, "fluxo", 0.4)
	Evolucao.treinar(pessoa, "energia_max", 0.25)
	Evolucao.treinar(pessoa, "dominio", 0.15)
	Evolucao.treinar(pessoa, "forca_funcional", 0.2)
	if not pessoa.viva() or pessoa.estado == "caido":
		return null
	Maestria.ganhar(pessoa, id, float(Maestria.regras()["xp_uso"]))
	pessoa.ficha["ultima_magia"] = id
	atual = InstanciaMagia.lancar(pessoa, def, mira, alvo)
	if def.has("cataclismo") and pessoa.mundo and pessoa.mundo.poder_global:
		pessoa.mundo.poder_global.executar(def, mira if str(def.get("escala", "")) != "pessoal" else pessoa.global_position, Relacoes._id_de(pessoa) if not pessoa.eh_jogador else str(pessoa.ficha.get("id", "")))
	atual.segurando = true
	atual.set_meta("mira_viva", mira_viva)
	return atual


func usar_slot(slot: int, mira: Vector3, alvo: Node3D = null, mira_viva := Callable()) -> InstanciaMagia:
	return usar(id_do_slot(slot), mira, alvo, mira_viva)


## Soltou a tecla (para as magias que carregam segurando).
func soltar() -> void:
	if atual and is_instance_valid(atual):
		atual.segurando = false


func cancelar() -> void:
	if atual and is_instance_valid(atual) and not atual.acabou():
		atual.cancelar()


func _process(delta: float) -> void:
	var ritmo := 1.0
	for slot: String in (pessoa.ficha.get("equip", {}) as Dictionary):
		ritmo /= float(Inventario.item(str(pessoa.ficha["equip"][slot])).get("recarga_mult", 1.0))
	for id: String in recargas.keys():
		recargas[id] = float(recargas[id]) - delta * ritmo
		if float(recargas[id]) <= 0.0:
			recargas.erase(id)
	if atual and is_instance_valid(atual) and not atual.acabou():
		var mv: Callable = atual.get_meta("mira_viva", Callable())
		if mv.is_valid():
			atual.mira = mv.call()
		if pessoa.estado in ["caido", "morto", "atordoado"] and atual.presa_ao_dono():
			atual.cancelar()
