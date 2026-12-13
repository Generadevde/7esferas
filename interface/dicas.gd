class_name Dicas
extends Node
## Tutorial do jogo: dicas curtas que aparecem uma vez, na hora em que fazem
## sentido (a primeira luta, o primeiro item, a primeira pessoa perto…).
## As vistas ficam em user://config.json; dá para desligar nas configurações
## (Acessibilidade → Dicas) e mostrar de novo do começo.

var jogo: Node
var _fila: Array = []
var _t := 4.0
var _t_perto := 0.0
var _ouvintes := {}
const EVENTOS := ["derrota", "item_ganho", "magia_aprendida", "procurado", "mudou_dimensao", "chefe_fase", "titulo", "duelo", "reparou", "missao_fim"]


func _init() -> void:
	name = "Dicas"


func _ready() -> void:
	for nome: String in EVENTOS:
		_ouvintes[nome] = _ao_evento.bind(nome)
		Barramento.ouvir(nome, _ouvintes[nome])
	_mostrar("comeco")


func _exit_tree() -> void:
	for nome: String in _ouvintes:
		Barramento.parar(nome, _ouvintes[nome])


static func texto(id: String) -> String:
	var t := func(acao: String) -> String: return Config.nome_tecla(acao)
	match id:
		"comeco": return "%s %s %s %s para andar, o mouse para olhar. %s corre, %s pula." % [t.call("frente"), t.call("esquerda"), t.call("tras"), t.call("direita"), t.call("correr"), t.call("pular")]
		"luta": return "Soco: %s · Chute: %s · Defender e aparar: %s · Esquivar: %s." % [t.call("soco"), t.call("chute"), t.call("defender"), t.call("esquivar")]
		"magia": return "A barra de baixo tem armas e magias (%s a %s, ou a rodinha). Escolha uma magia e lance com %s (segurar carrega). Arma de uma mão e magia de uma mão vão juntas. %s abre as magias; as armas se arrastam no Inventário (%s)." % [t.call("barra_1"), t.call("barra_10"), t.call("lancar_magia"), t.call("grimorio"), t.call("inventario")]
		"meditar": return "Meditando (%s) você liga, em ordem, as peças que conhece: a ordem certa é a senha de uma magia da sua esfera. Peças novas se aprendem em livros (livreiro, baús)." % t.call("meditar")
		"item": return "Pegou algo. %s abre o inventário; %s, a sua ficha." % [t.call("inventario"), t.call("personagem")]
		"pessoa": return "%s perto de alguém para conversar, comerciar ou chamar para seguir você." % t.call("interagir")
		"diario": return "%s abre o diário: missões, objetivos, a crônica do mundo e vidas passadas." % t.call("diario")
		"mapa": return "%s abre o mapa do que você já explorou." % t.call("mapa")
		"procurado": return "Agora você é procurado. Guardas vão atrás; pagar a multa a um guarda limpa o nome."
		"dimensao": return "Você está em outra dimensão. O portal (%s) leva de volta." % t.call("interagir")
		"chefe": return "Chefe: quando a vida dele cai, ele muda de fase. Fique atento aos avisos."
		"titulo": return "Você ganhou um título. Ele aparece na ficha (%s) e as pessoas reagem a ele." % t.call("personagem")
		"duelo": return "Duelo: quem cai primeiro perde; ninguém morre."
		"derrotou": return "Quem cai na luta fica derrotado, não morto. Bata de novo para acabar com ele, ou deixe: ele se levanta fraco daqui a uns 3 minutos."
		"reparo": return "Consertar gasta o material da peça (tora, pedra, palha…). Os moradores também consertam com o tempo."
		"salvar": return "%s salva na hora; o jogo também salva sozinho. %s abre os editores." % [t.call("salvar_rapido"), t.call("editor")]
	return ""


func _ligadas() -> bool:
	return bool(Config.acessibilidade.get("dicas", true))


func _mostrar(id: String) -> void:
	if not _ligadas() or Fotografo.ativo:
		return
	var vistas: Array = Config.acessibilidade.get("dicas_vistas", [])
	if vistas.has(id) or _fila.has(id):
		return
	_fila.append(id)


func _ao_evento(_d: Dictionary, nome: String) -> void:
	var j: Pessoa = jogo.get("jogador") if jogo else null
	match nome:
		"item_ganho": _mostrar("item")
		"magia_aprendida": _mostrar("meditar")
		"procurado":
			if j and str(_d.get("alvo", "")) in [str(j.ficha.get("id", "")), "jogador"]:
				_mostrar("procurado")
		"mudou_dimensao": _mostrar("dimensao")
		"chefe_fase": _mostrar("chefe")
		"titulo":
			if j and str(_d.get("alvo", "")) == str(j.ficha.get("id", "")):
				_mostrar("titulo")
		"duelo": _mostrar("duelo")
		"derrota":
			if j and str(_d.get("origem", "")) in [str(j.ficha.get("id", "")), "jogador"]:
				_mostrar("derrotou")
		"reparou": _mostrar("reparo")
		"missao_fim": _mostrar("diario")


func _process(delta: float) -> void:
	var j: Pessoa = jogo.get("jogador") if jogo else null
	if j == null or not is_instance_valid(j):
		return
	# situações que não têm evento: luta, gente perto, as magias, o mapa
	_t_perto -= delta
	if _t_perto <= 0.0:
		_t_perto = 1.0
		if j.em_combate > 0.0:
			_mostrar("luta")
		elif not j.conjurador.conhecidas().is_empty() and Relogio.minutos > 0.0:
			_mostrar("magia")
		for n: Node in get_tree().get_nodes_in_group("pessoas"):
			var o := n as Pessoa
			if o != j and not o.eh_bicho() and o.get_node_or_null("Mente") and o.global_position.distance_to(j.global_position) < 5.0:
				_mostrar("pessoa")
				break
	_t -= delta
	if _t > 0.0 or _fila.is_empty():
		return
	var hud: Variant = jogo.get("hud")
	if hud == null:
		return
	var id: String = _fila.pop_front()
	var tx := texto(id)
	if tx == "":
		return
	hud.avisar(tx, 6.0)
	var vistas: Array = Config.acessibilidade.get("dicas_vistas", [])
	vistas.append(id)
	Config.acessibilidade["dicas_vistas"] = vistas
	Config.salvar()
	_t = 7.0
	# depois do começo, as do dia a dia
	if id == "comeco":
		_mostrar("salvar")
	elif id == "pessoa":
		_mostrar("mapa")
