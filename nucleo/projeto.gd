extends Node
## Projetos (mundos) e saves.
##
## Cada mundo fica em user://projetos/<id>/:
##   projeto.json        nome, tamanho, semente, datas, versão
##   dados/<tipo>/*.json definições criadas nos editores (sobrescrevem as de base)
##   mundo/              edições do terreno por pedaço, construções, regiões…
##   save/estado.json    estado do jogo (pessoas, relógio, o que mudou)
##   save/backup_N.json  cópias antigas do estado
##
## Tudo é gravado de forma atômica: escreve num arquivo temporário e troca.

signal aberto(info: Dictionary)
signal salvo

const PASTA := "user://projetos"
const VERSAO := 1
const ID_PRINCIPAL := "principal"
const TAMANHOS := {
	"Pequeno (1 km)": 1024,
	"Médio (2 km)": 2048,
	"Grande (4 km)": 4096,
	"Enorme (8 km)": 8192,
}

var info: Dictionary = {}
var pasta := ""
## Estado do jogo carregado (cada sistema guarda a sua parte com uma chave).
var estado: Dictionary = {}
## Quem quer guardar algo no save se registra aqui: chave -> Callable que devolve um Dictionary.
var _coletores := {}
var autosave_minutos := 5.0
var _tempo_autosave := 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	DirAccess.make_dir_recursive_absolute(PASTA)


func _process(delta: float) -> void:
	if pasta == "" or get_tree().paused:
		return
	_tempo_autosave += delta
	if _tempo_autosave >= autosave_minutos * 60.0:
		_tempo_autosave = 0.0
		salvar_jogo()


func aberto_algum() -> bool:
	return pasta != ""


func listar() -> Array:
	var l: Array = []
	var d := DirAccess.open(PASTA)
	if d == null:
		return l
	for nome in d.get_directories():
		var arq := PASTA.path_join(nome).path_join("projeto.json")
		if FileAccess.file_exists(arq):
			var i: Variant = JSON.parse_string(FileAccess.get_file_as_string(arq))
			if i is Dictionary:
				l.append(i)
	l.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if a["id"] == ID_PRINCIPAL:
			return true
		if b["id"] == ID_PRINCIPAL:
			return false
		return str(a.get("aberto_em", "")) > str(b.get("aberto_em", "")))
	return l


func existe(id: String) -> bool:
	return FileAccess.file_exists(PASTA.path_join(id).path_join("projeto.json"))


## Cria um mundo novo e devolve o id.
func criar(nome: String, tamanho: int, semente: int, id := "", povoar := {}) -> String:
	if id == "":
		id = Registro.slug(nome)
		if id == "":
			id = "mundo"
		var base := id
		var n := 2
		while existe(id):
			id = "%s_%d" % [base, n]
			n += 1
	var p := PASTA.path_join(id)
	for sub in ["dados", "mundo", "save"]:
		DirAccess.make_dir_recursive_absolute(p.path_join(sub))
	var agora := Time.get_datetime_string_from_system()
	var i := {"id": id, "nome": nome, "tamanho": tamanho, "semente": semente, "criado_em": agora,
		"aberto_em": agora, "versao": VERSAO, "nivel_mar": 0.0}
	# povoados por reino na primeira vez que abrir (PovoamentoInicial)
	if not povoar.is_empty():
		i["povoar"] = true
		i["povoar_op"] = povoar
	salvar_json_atomico(p.path_join("projeto.json"), i)
	return id


## O mundo principal existe sempre; se ainda não existe, é criado.
func garantir_principal() -> void:
	if not existe(ID_PRINCIPAL):
		criar("Mundo principal", 4096, 7, ID_PRINCIPAL)


func abrir(id: String) -> bool:
	var p := PASTA.path_join(id)
	var arq := p.path_join("projeto.json")
	if not FileAccess.file_exists(arq):
		return false
	var i: Variant = JSON.parse_string(FileAccess.get_file_as_string(arq))
	if not i is Dictionary:
		return false
	info = i
	pasta = p
	info["aberto_em"] = Time.get_datetime_string_from_system()
	_migrar()
	salvar_json_atomico(arq, info)
	Registro.carregar_projeto(pasta)
	Comandos.limpar()
	estado = ler_json(pasta.path_join("save/estado.json"), {})
	if estado.has("relogio"):
		Relogio.restaurar(estado["relogio"])
	else:
		Relogio.restaurar({"minutos": float(info.get("hora_inicial", 8.0)) * 60.0})
	# o calendário feito no editor de mundo vale sobre o do save
	if info.has("calendario"):
		Relogio.restaurar({"minutos": Relogio.minutos, "calendario": info["calendario"]})
	_tempo_autosave = 0.0
	aberto.emit(info)
	return true


func fechar() -> void:
	pasta = ""
	info = {}
	estado = {}
	_coletores.clear()
	Registro.carregar_projeto("")


func _migrar() -> void:
	var v := int(info.get("versao", 1))
	# futuras versões: converter dados antigos aqui, passo a passo
	info["versao"] = maxi(v, VERSAO)


func salvar_info() -> void:
	if pasta != "":
		salvar_json_atomico(pasta.path_join("projeto.json"), info)


func remover(id: String) -> void:
	if id == ID_PRINCIPAL:
		return
	_apagar_pasta(PASTA.path_join(id))


func _apagar_pasta(p: String) -> void:
	var d := DirAccess.open(p)
	if d == null:
		return
	for f in d.get_files():
		DirAccess.remove_absolute(p.path_join(f))
	for sub in d.get_directories():
		_apagar_pasta(p.path_join(sub))
	DirAccess.remove_absolute(p)


# ---------------------------------------------------------------- save do jogo

func coletor(chave: String, c: Callable) -> void:
	_coletores[chave] = c


func tirar_coletor(chave: String) -> void:
	_coletores.erase(chave)


func salvar_jogo() -> bool:
	if pasta == "":
		return false
	for chave: String in _coletores:
		var c: Callable = _coletores[chave]
		if c.is_valid():
			estado[chave] = c.call()
	estado["relogio"] = Relogio.estado()
	estado["salvo_em"] = Time.get_datetime_string_from_system()
	var arq := pasta.path_join("save/estado.json")
	_girar_backups()
	var ok := salvar_json_atomico(arq, estado)
	Barramento.emitir("jogo_salvo", {"arquivo": arq})
	salvo.emit()
	return ok


func tem_save() -> bool:
	return pasta != "" and FileAccess.file_exists(pasta.path_join("save/estado.json"))


func _girar_backups() -> void:
	var s := pasta.path_join("save")
	var atual := s.path_join("estado.json")
	if not FileAccess.file_exists(atual):
		return
	for n in range(2, 0, -1):
		var de := s.path_join("backup_%d.json" % n)
		if FileAccess.file_exists(de):
			DirAccess.rename_absolute(de, s.path_join("backup_%d.json" % (n + 1)))
	DirAccess.copy_absolute(atual, s.path_join("backup_1.json"))


# ---------------------------------------------------------------- arquivos

static func salvar_json_atomico(caminho: String, dados: Variant) -> bool:
	return salvar_texto_atomico(caminho, JSON.stringify(dados, "\t", false))


static func salvar_texto_atomico(caminho: String, texto: String) -> bool:
	DirAccess.make_dir_recursive_absolute(caminho.get_base_dir())
	var tmp := caminho + ".tmp"
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	if f == null:
		push_error("Não deu para gravar " + tmp)
		return false
	f.store_string(texto)
	f.close()
	if FileAccess.file_exists(caminho):
		DirAccess.remove_absolute(caminho)
	return DirAccess.rename_absolute(tmp, caminho) == OK


static func salvar_bytes_atomico(caminho: String, bytes: PackedByteArray) -> bool:
	DirAccess.make_dir_recursive_absolute(caminho.get_base_dir())
	var tmp := caminho + ".tmp"
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	if f == null:
		return false
	f.store_buffer(bytes)
	f.close()
	if FileAccess.file_exists(caminho):
		DirAccess.remove_absolute(caminho)
	return DirAccess.rename_absolute(tmp, caminho) == OK


static func ler_json(caminho: String, padrao: Variant = {}) -> Variant:
	if not FileAccess.file_exists(caminho):
		return padrao
	var v: Variant = JSON.parse_string(FileAccess.get_file_as_string(caminho))
	if v == null:
		# arquivo estragado: tenta o backup mais novo
		var b := caminho.get_base_dir().path_join("backup_1.json")
		if FileAccess.file_exists(b) and b != caminho:
			push_warning("Arquivo estragado, usando o backup: " + caminho)
			return ler_json(b, padrao)
		return padrao
	return v


func caminho(rel: String) -> String:
	return pasta.path_join(rel)
