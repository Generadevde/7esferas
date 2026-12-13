extends Node
## Registro de todas as definições do jogo (esferas, peças, magias, marcas, itens,
## pessoas, biomas, eventos…), por tipo e ID estável.
##
## Definições base vêm de res://dados/<tipo>/*.json. O projeto aberto pode
## acrescentar ou sobrescrever em <pasta do projeto>/dados/<tipo>/<id>.json.
## Referências entre recursos são sempre por ID, nunca por caminho de arquivo.

signal mudou(tipo: String, id: String)

const PASTA_BASE := "res://dados"

var _defs := {}      # tipo -> {id -> Dictionary}
var _origem := {}    # "tipo/id" -> "base" | "projeto"
var _pasta_projeto := ""


func _ready() -> void:
	carregar_base()


func carregar_base() -> void:
	_defs.clear()
	_origem.clear()
	_ler_pasta(PASTA_BASE, "base")
	# 1.5: os livros de peça e os tomos de magia saem das magias
	Conhecimento.gerar_livros()


## Lê também as definições do projeto (por cima das de base).
func carregar_projeto(pasta: String) -> void:
	carregar_base()
	_pasta_projeto = pasta
	if pasta != "":
		_ler_pasta(pasta.path_join("dados"), "projeto")
		# as magias do projeto também ganham livro
		Conhecimento.gerar_livros()


func _ler_pasta(raiz: String, origem: String) -> void:
	var d := DirAccess.open(raiz)
	if d == null:
		return
	for tipo in d.get_directories():
		var pasta := raiz.path_join(tipo)
		for arq in DirAccess.get_files_at(pasta):
			if not arq.ends_with(".json"):
				continue
			var txt := FileAccess.get_file_as_string(pasta.path_join(arq))
			var lido: Variant = JSON.parse_string(txt)
			if lido is Dictionary:
				var dd: Dictionary = lido
				if dd.has("lista"):
					for item: Variant in dd["lista"]:
						if item is Dictionary:
							_por(tipo, item, origem)
				else:
					if not dd.has("id"):
						dd["id"] = arq.get_basename()
					_por(tipo, dd, origem)
			elif lido is Array:
				for item2: Variant in lido:
					if item2 is Dictionary:
						_por(tipo, item2, origem)
			else:
				push_warning("Registro: arquivo inválido %s" % pasta.path_join(arq))


## Sobe a cada mudança (quem guarda contas feitas sobre o Registro sabe quando refazer).
var versao := 0


func _por(tipo: String, def: Dictionary, origem: String) -> void:
	var id := str(def.get("id", ""))
	if id == "":
		return
	versao += 1
	if not _defs.has(tipo):
		_defs[tipo] = {}
	_defs[tipo][id] = def
	_origem[tipo + "/" + id] = origem


func tipos() -> Array:
	return _defs.keys()


func existe(tipo: String, id: String) -> bool:
	return _defs.has(tipo) and (_defs[tipo] as Dictionary).has(id)


## A definição (o dicionário guardado; não modifique sem passar por registrar()).
func obter(tipo: String, id: String) -> Dictionary:
	if not existe(tipo, id):
		return {}
	return _defs[tipo][id]


## Todas as definições de um tipo, ordenadas pelo nome.
func todos(tipo: String) -> Array:
	if not _defs.has(tipo):
		return []
	var l: Array = (_defs[tipo] as Dictionary).values()
	l.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var oa := int(a.get("ordem", 0))
		var ob := int(b.get("ordem", 0))
		if oa != ob:
			return oa < ob
		return str(a.get("nome", a["id"])).naturalnocasecmp_to(str(b.get("nome", b["id"]))) < 0)
	return l


func origem(tipo: String, id: String) -> String:
	return _origem.get(tipo + "/" + id, "")


## Põe (ou troca) uma definição. Se `gravar`, salva no projeto aberto.
func registrar(tipo: String, def: Dictionary, gravar := true) -> void:
	_por(tipo, def, "projeto")
	if gravar and _pasta_projeto != "":
		var pasta := _pasta_projeto.path_join("dados").path_join(tipo)
		DirAccess.make_dir_recursive_absolute(pasta)
		Projeto.salvar_json_atomico(pasta.path_join(str(def["id"]) + ".json"), def)
	mudou.emit(tipo, str(def["id"]))


func remover(tipo: String, id: String) -> void:
	if not existe(tipo, id):
		return
	(_defs[tipo] as Dictionary).erase(id)
	_origem.erase(tipo + "/" + id)
	versao += 1
	if _pasta_projeto != "":
		var arq := _pasta_projeto.path_join("dados").path_join(tipo).path_join(id + ".json")
		if FileAccess.file_exists(arq):
			DirAccess.remove_absolute(arq)
	# se havia uma versão de base, ela volta
	var base := PASTA_BASE.path_join(tipo)
	if DirAccess.dir_exists_absolute(base):
		carregar_projeto(_pasta_projeto)
	mudou.emit(tipo, id)


## Gera um ID novo e único a partir de um nome ("Esfera Cinérgica" -> "esfera_cinergica").
func novo_id(tipo: String, nome: String) -> String:
	var base := slug(nome)
	if base == "":
		base = tipo
	var id := base
	var n := 2
	while existe(tipo, id):
		id = "%s_%d" % [base, n]
		n += 1
	return id


static func slug(texto: String) -> String:
	var t := texto.strip_edges().to_lower()
	var troca := {"á": "a", "à": "a", "â": "a", "ã": "a", "ä": "a", "é": "e", "ê": "e", "è": "e", "í": "i", "ì": "i",
		"ó": "o", "ô": "o", "õ": "o", "ò": "o", "ö": "o", "ú": "u", "ù": "u", "ü": "u", "ç": "c", "ñ": "n"}
	var s := ""
	for ch in t:
		ch = troca.get(ch, ch)
		if (ch >= "a" and ch <= "z") or (ch >= "0" and ch <= "9"):
			s += ch
		elif not s.ends_with("_") and s != "":
			s += "_"
	return s.trim_suffix("_")


## Quem usa este recurso? Procura o ID em todos os campos de todas as definições.
func quem_usa(tipo: String, id: String) -> Array:
	var r: Array = []
	for t: String in _defs:
		for outro: String in _defs[t]:
			if t == tipo and outro == id:
				continue
			if _contem(_defs[t][outro], id):
				r.append({"tipo": t, "id": outro, "nome": str((_defs[t][outro] as Dictionary).get("nome", outro))})
	return r


func _contem(v: Variant, id: String) -> bool:
	if v is String:
		return v == id
	if v is Array:
		for x: Variant in v:
			if _contem(x, id):
				return true
	elif v is Dictionary:
		for k: Variant in v:
			if _contem(v[k], id):
				return true
	return false


## Procura referências quebradas: campos "<tipo>_id" ou "<tipo>_ids" que apontam para algo que não existe.
func validar() -> Array:
	var problemas: Array = []
	for t: String in _defs:
		for id: String in _defs[t]:
			_validar_valor(t, id, _defs[t][id], problemas)
	return problemas


func _validar_valor(t: String, id: String, v: Variant, problemas: Array) -> void:
	if v is Dictionary:
		for k: String in v:
			var alvo_tipo := ""
			if k.ends_with("_id"):
				alvo_tipo = k.trim_suffix("_id")
			elif k.ends_with("_ids"):
				alvo_tipo = k.trim_suffix("_ids")
			if alvo_tipo != "" and _defs.has(alvo_tipo):
				var refs: Array = v[k] if v[k] is Array else [v[k]]
				for r: Variant in refs:
					if r is String and r != "" and not existe(alvo_tipo, r):
						problemas.append({"tipo": t, "id": id, "campo": k, "falta": "%s/%s" % [alvo_tipo, r]})
			_validar_valor(t, id, v[k], problemas)
	elif v is Array:
		for x: Variant in v:
			_validar_valor(t, id, x, problemas)
