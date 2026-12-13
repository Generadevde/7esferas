extends Node
## Eventos (ESPEC 15 a 17): regras que observam o mundo, avaliam condições e
## produzem consequências. Cada evento (Registro "eventos") responde às seis
## perguntas do editor:
##   quando  {gatilho, ...parâmetros}        — o que dispara
##   onde    {tipo: qualquer|regiao|area, regiao, centro, raio}
##   quem    {tipo: jogador|qualquer|pessoa|profissao|especie|reino, valor}
##   condicoes {op: E|OU, itens: [{tipo, nao, ...} ou subgrupo]}
##   acoes   [{tipo, ...}]  (com se/chance/repetir/escolha/esperar dentro)
##   depois  {escopo: uma_vez|por_personagem|por_regiao|por_visita|sempre,
##            cooldown (minutos do mundo), max_vezes}
## mais prioridade, chance e grupo de exclusão.
##
## Fila com ordem estável (prioridade, chegada), orçamento por quadro e limite
## de profundidade; ids processados para não repetir (idempotência); reserva
## por quadro de recursos disputados (porta, clima, hora): quem tem mais
## prioridade fica, o outro é registrado como bloqueado. Agenda e esperas em
## minutos do mundo, salvas. Log com instante, regra, entidade, ação, motivo
## e id de correlação. Modo de teste: descreve o que faria, sem mexer no mundo.

signal registrou(linha: Dictionary)
signal pediu_escolha(pedido: Dictionary)
signal pediu_cena(cena: Dictionary)

const ORCAMENTO := 16
const MAX_PROFUNDIDADE := 8
const MAX_LOG := 300
const MAX_REPETIR := 20

## Gatilhos: id -> [nome, evento do barramento ("" = por verificação), parâmetros]
const GATILHOS := {
	"entrar_area": ["Entrar na área", "", []],
	"sair_area": ["Sair da área", "", []],
	"inicio": ["Começo do jogo", "jogo_comecou", []],
	"hora": ["Hora do dia", "", [["hora", "Hora", "numero", 18.0]]],
	"dia": ["Dia do calendário", "", [["dia", "Dia (do mundo)", "numero", 10.0], ["hora", "Hora", "numero", 8.0]]],
	"recorrente": ["A cada tantos dias", "", [["a_cada", "A cada (dias)", "numero", 3.0], ["hora", "Hora", "numero", 8.0]]],
	"estacao": ["Mudar a estação", "", [["estacao", "Estação (0 a 3, -1 = qualquer)", "numero", -1.0]]],
	"clima": ["Mudar o tempo", "", [["clima", "Tempo", "clima", "chuva"]]],
	"aleatorio": ["Ao acaso (por hora)", "", [["chance", "Chance por hora (0 a 1)", "numero", 0.1]]],
	"variavel": ["Quando as condições ficarem verdadeiras", "", []],
	"interagir": ["Interagir com construção", "interagiu", [["funcao", "Função (porta, alavanca…; vazio = qualquer)", "texto", ""]]],
	"coletar": ["Pegar um item", "item_ganho", [["item", "Item (vazio = qualquer)", "item", ""]]],
	"fabricar": ["Fabricar", "fabricou", [["item", "Item (vazio = qualquer)", "item", ""]]],
	"destruir": ["Construção desabar", "construcao_desabou", []],
	"morte": ["Alguém morrer", "morte", [["motivo", "Motivo (vazio = qualquer; velhice)", "texto", ""]]],
	"derrota": ["Alguém ser derrotado", "derrota", []],
	"dano": ["Receber dano", "dano", []],
	"atacar": ["Atacar", "golpe_comecou", []],
	"aparar": ["Aparar um golpe", "aparou", [["perfeito", "Só aparo perfeito (1 = sim)", "numero", 0.0]]],
	"render": ["Alguém se render", "rendeu", []],
	"rendicao_aceita": ["Rendição aceita", "rendicao_aceita", []],
	"reforco": ["Pedir reforço", "pediu_reforco", []],
	"cair_montaria": ["Cair da montaria", "caiu_da_montaria", []],
	"nascer_pessoa": ["Nascer uma pessoa", "nasceu_pessoa", []],
	"casar": ["Duas pessoas se casarem", "casou", []],
	"discipulo": ["Virar discípulo de um mestre", "discipulo", []],
	"formar": ["Discípulo se formar", "formou", []],
	"desafio": ["Desafio por posição", "desafio", []],
	"heranca": ["Herança repartida", "heranca", []],
	"traicao": ["Alguém trair", "traiu", []],
	"tratado": ["Reinos fazerem um tratado", "tratado", []],
	"batalha": ["Batalha terminar", "batalha", []],
	"caravana_chegou": ["Caravana chegar", "caravana_chegou", []],
	"caravana_saqueada": ["Caravana ser saqueada", "caravana_saqueada", []],
	"faccao_relacao": ["Facções se aliarem ou brigarem", "faccao_relacao", []],
	"abandono": ["Companheiro ir embora", "abandonou", []],
	"jeito_mudou": ["O jeito de alguém mudar", "jeito_mudou", []],
	"aprender_magia": ["Aprender uma magia", "magia_aprendida", [["magia", "Magia (vazio = qualquer)", "magia", ""]]],
	"usar_magia": ["Lançar uma magia", "magia_lancada", [["magia", "Magia (vazio = qualquer)", "magia", ""]]],
	"conversar": ["Conversar", "conversa", []],
	"missao": ["Missão terminar", "missao_fim", [["missao", "Missão (vazio = qualquer)", "missao", ""]]],
	"domesticar": ["Domesticar um bicho", "domesticou", []],
	"crime": ["Virar procurado", "procurado", []],
	"faccao": ["Entrar numa facção", "entrou_faccao", []],
	"nascer": ["Nascer um bicho", "nasceu", []],
	"descobrir": ["Alguém descobrir uma função", "descobriu_magia", [["magia", "Magia (vazio = qualquer)", "magia", ""]]],
	"profissao": ["Mudar de ofício", "mudou_profissao", []],
	"mestre": ["Virar mestre de uma esfera", "virou_mestre", []],
	"titulo": ["Ganhar um título", "titulo", []],
	"migrar": ["Mudar de povoado", "migrou", []],
	"rivalidade": ["Virar rival", "rivalidade", []],
	"vinganca": ["Jurar vingança", "vinganca", []],
	"amizade": ["Dois ficarem amigos", "amizade", []],
	"morte_importante": ["Morrer alguém importante", "morte_importante", []],
	"recompensa": ["Alguém receber uma recompensa", "recompensa_paga", []],
	"guerra": ["Reinos entrarem em guerra", "guerra", []],
	"conquista": ["Reino conquistar região", "conquista", []],
	"paz": ["Reinos fazerem as pazes", "paz", []],
	"destruicao_regiao": ["Região ser destruída", "destruicao_regiao", []],
	"ataque_bandidos": ["Bando atacar longe", "ataque_bandidos", []],
	"invasao_fim": ["Invasão terminar", "invasao_fim", []],
	"evento": ["Outro evento do jogo", "*", [["nome", "Nome do evento", "texto", ""]]],
	"manual": ["Só quando outro evento chamar", "", []],
}
## Condições: id -> [nome, parâmetros]
const CONDICOES := {
	"variavel": ["Variável", [["nome", "Variável", "texto", ""], ["comp", "Comparação", "comp", ">="], ["valor", "Valor", "numero", 1.0]]],
	"hora_entre": ["Hora entre", [["de", "De", "numero", 18.0], ["ate", "Até", "numero", 6.0]]],
	"clima": ["Tempo é", [["clima", "Tempo", "clima", "chuva"]]],
	"estacao": ["Estação é", [["estacao", "Estação (0 a 3)", "numero", 0.0]]],
	"tem_item": ["Jogador tem item", [["item", "Item", "item", ""], ["qtd", "Quantos", "numero", 1.0]]],
	"ouro": ["Ouro do jogador", [["comp", "Comparação", "comp", ">="], ["valor", "Ouro", "numero", 10.0]]],
	"nivel": ["Nível do jogador", [["comp", "Comparação", "comp", ">="], ["valor", "Nível", "numero", 2.0]]],
	"reputacao": ["Reputação no reino", [["reino", "Reino", "reino", ""], ["comp", "Comparação", "comp", ">="], ["valor", "Reputação", "numero", 0.0]]],
	"missao": ["Estado de missão", [["missao", "Missão", "missao", ""], ["estado", "Estado (ativa, feita, falhou, nenhuma)", "texto", "feita"]]],
	"sabe_magia": ["Jogador sabe a magia", [["magia", "Magia", "magia", ""]]],
	"esfera": ["Esfera do jogador", [["esfera", "Esfera", "esfera", ""]]],
	"vivo": ["Pessoa está viva", [["pessoa", "Pessoa", "pessoa", ""]]],
	"perto": ["Jogador perto de", [["centro", "Ponto (x, y, z)", "ponto", [0, 0, 0]], ["raio", "Raio (m)", "numero", 10.0]]],
	"chance": ["Por sorte", [["valor", "Chance (0 a 1)", "numero", 0.5]]],
	"dia_min": ["Já passou do dia", [["dia", "Dia", "numero", 1.0]]],
}
## Ações: id -> [nome, parâmetros]. "acoes"/"senao" são listas dentro.
const ACOES := {
	"mensagem": ["Mostrar mensagem", [["texto", "Texto", "texto", ""], ["quem", "Quem fala (opcional)", "texto", ""]]],
	"cronica": ["Escrever na crônica", [["texto", "Texto", "texto", ""]]],
	"variavel": ["Mudar variável", [["nome", "Variável", "texto", ""], ["op", "Como (=, +, -)", "texto", "+"], ["valor", "Valor", "numero", 1.0]]],
	"dar_item": ["Dar item ao jogador", [["item", "Item", "item", ""], ["qtd", "Quantos", "numero", 1.0]]],
	"tirar_item": ["Tirar item do jogador", [["item", "Item", "item", ""], ["qtd", "Quantos", "numero", 1.0]]],
	"dar_ouro": ["Dar ouro (negativo tira)", [["qtd", "Ouro", "numero", 10.0]]],
	"dar_magia": ["Ensinar magia ao jogador", [["magia", "Magia", "magia", ""]]],
	"dar_receita": ["Ensinar receita ao jogador", [["receita", "Receita (id)", "texto", ""]]],
	"achado": ["Deixar um achado no chão", [["tabela", "Tabela de loot", "texto", "regiao"], ["centro", "Onde (vazio = onde aconteceu)", "ponto", []]]],
	"reputacao": ["Mudar reputação", [["reino", "Reino", "reino", ""], ["valor", "Quanto", "numero", 10.0]]],
	"clima": ["Mudar o tempo", [["clima", "Tempo", "clima", "chuva"], ["horas", "Por quantas horas (0 = segue normal)", "numero", 0.0]]],
	"hora": ["Mudar a hora", [["hora", "Hora", "numero", 6.0]]],
	"spawn_pessoas": ["Fazer aparecer pessoas", [["quantas", "Quantas", "numero", 3.0], ["cultura", "Cultura", "cultura", ""], ["profissao", "Profissão", "profissao", "soldado"],
		["hostis", "Contra o jogador", "bool", true], ["centro", "Onde (vazio = onde aconteceu)", "ponto", []]]],
	"spawn_bichos": ["Fazer aparecer bichos", [["especie", "Bicho", "especie", "lobo"], ["quantos", "Quantos", "numero", 3.0], ["hostis", "Contra o jogador", "bool", true],
		["centro", "Onde (vazio = onde aconteceu)", "ponto", []]]],
	"missao": ["Dar missão", [["missao", "Missão", "missao", ""]]],
	"missao_avancar": ["Avançar objetivo de missão", [["missao", "Missão", "missao", ""], ["objetivo", "Objetivo (nº, começa em 0)", "numero", 0.0]]],
	"missao_fim": ["Terminar missão", [["missao", "Missão", "missao", ""], ["falhou", "Falhou", "bool", false]]],
	"porta": ["Abrir ou fechar porta", [["construcao", "Construção", "construcao", ""], ["peca", "Peça (nº)", "numero", 0.0], ["abrir", "Abrir", "bool", true]]],
	"prefab": ["Construir pré-fabricado", [["prefab", "Pré-fabricado", "prefab", "cabana"], ["centro", "Onde", "ponto", [0, 0, 0]], ["giro", "Giro (graus)", "numero", 0.0]]],
	"destruir_area": ["Destruir área", [["centro", "Onde (vazio = onde aconteceu)", "ponto", []], ["raio", "Raio", "numero", 6.0], ["dano", "Dano", "numero", 200.0]]],
	"terreno": ["Mudar o chão", [["centro", "Onde", "ponto", []], ["raio", "Raio", "numero", 8.0], ["altura", "Subir (negativo desce)", "numero", 2.0]]],
	"som": ["Tocar som", [["som", "Som (nivel, trovao, sino…)", "texto", "nivel"]]],
	"vfx": ["Efeito visual", [["efeito", "Efeito (explosao, poeira, faisca)", "texto", "explosao"], ["centro", "Onde (vazio = onde aconteceu)", "ponto", []]]],
	"mover_jogador": ["Levar o jogador", [["centro", "Para onde", "ponto", [0, 0, 0]]]],
	"npc": ["Mandar numa pessoa", [["pessoa", "Pessoa", "pessoa", ""], ["fazer", "O quê (seguir, fugir, atacar, ir)", "texto", "seguir"], ["centro", "Ponto (para ir)", "ponto", []]]],
	"disparar": ["Disparar outro evento", [["evento", "Evento", "evento", ""]]],
	"agendar": ["Agendar outro evento", [["evento", "Evento", "evento", ""], ["horas", "Daqui a (horas do mundo)", "numero", 1.0]]],
	"ondas": ["Invasão em ondas", [["ondas", "Quantas ondas", "numero", 3.0], ["por_onda", "Inimigos por onda", "numero", 4.0], ["quem_vem", "Quem vem (pessoas ou bichos)", "texto", "pessoas"],
		["profissao", "Profissão (pessoas)", "profissao", "soldado"], ["cultura", "Cultura (pessoas)", "cultura", ""], ["especie", "Bicho (bichos)", "especie", "lobo"],
		["centro", "Lugar a defender (vazio = onde aconteceu)", "ponto", []], ["raio", "Raio (m)", "numero", 20.0], ["intervalo", "Minutos do mundo entre ondas", "numero", 5.0],
		["evento_vitoria", "Se defender, dispara", "evento", ""], ["evento_derrota", "Se perder, dispara", "evento", ""]]],
	"cena": ["Cena (câmera)", [["centro", "Câmera em", "ponto", []], ["alvo", "Olhando para", "ponto", []], ["segundos", "Segundos", "numero", 4.0], ["texto", "Texto", "texto", ""]]],
	"dimensao": ["Levar a outra dimensão", [["dimensao", "Dimensão (vazio = mundo principal)", "texto", ""], ["centro", "Chegada", "ponto", [0, 0, 0]]]],
	"portal": ["Abrir portal entre dimensões", [["para", "Para a dimensão (vazio = principal)", "texto", ""], ["centro", "Onde (vazio = onde aconteceu)", "ponto", []], ["nome", "Nome", "texto", "Portal"]]],
	"esperar": ["Esperar", [["horas", "Horas do mundo", "numero", 1.0]]],
	"se": ["Se… senão…", [["condicoes", "Condições", "condicoes", {}]]],
	"chance": ["Com chance de", [["valor", "Chance (0 a 1)", "numero", 0.5]]],
	"repetir": ["Repetir", [["vezes", "Vezes (até 20)", "numero", 2.0]]],
	"escolha": ["Escolha do jogador", [["pergunta", "Pergunta", "texto", ""], ["opcoes", "Opções (vírgula)", "lista", ["Sim", "Não"]]]],
}
const ESCOPOS := {"uma_vez": "Uma vez só no jogo", "por_personagem": "Uma vez por vida (personagem)", "por_regiao": "Uma vez por região",
	"por_visita": "Uma vez por visita à área", "sempre": "Toda vez"}

var ligado := false             # o jogo liga; o editor não
var variaveis := {}
var feitos := {}                # evento -> {"vezes", "ultimo", "chaves": {}}
var agendados: Array = []       # {"evento", "quando", "acoes", "ctx"}
var log: Array = []
var _fila: Array = []
var _seq := 0
var _processados := {}          # "evento|correlacao" -> true
var _ordem_proc: Array = []
var _dentro := {}               # evento -> {entidade: true}
var _visitas := {}              # evento -> {entidade: nº da visita}
var _reservas := {}             # recurso -> {"evento", "prioridade"}
var _verdade := {}              # evento (gatilho variavel) -> estava verdadeiro
var _t := 0.0
var _hora_antes := -1.0
var _dia_antes := -1
var _estacao_antes := -1
var _clima_antes := ""
var _correlacao := 0
var invasoes := {}              # id -> {evento, def, onda, total, centro, raio, prox, mortos, nascidos, sem_defesa}
var _encontros_hoje := {}       # encontro -> vezes hoje
var _ultimo_encontro := {}      # encontro -> minutos
var _dia_encontros := -1


func _ready() -> void:
	Projeto.aberto.connect(_ao_abrir)
	Barramento.ouvir("*", _ao_barramento)


func _ao_abrir(_info: Dictionary) -> void:
	var e: Dictionary = Projeto.estado.get("eventos", {})
	variaveis = (e.get("variaveis", {}) as Dictionary).duplicate(true)
	feitos = (e.get("feitos", {}) as Dictionary).duplicate(true)
	agendados = (e.get("agendados", []) as Array).duplicate(true)
	_dentro = (e.get("dentro", {}) as Dictionary).duplicate(true)
	invasoes = (e.get("invasoes", {}) as Dictionary).duplicate(true)
	_ultimo_encontro = (e.get("encontros", {}) as Dictionary).duplicate(true)
	Sorte.carregar(Projeto.estado)
	Projeto.coletor("sorte", Sorte.estado)
	_processados.clear()
	_ordem_proc.clear()
	_fila.clear()
	log.clear()
	_hora_antes = -1.0
	_dia_antes = -1
	_estacao_antes = -1
	_clima_antes = ""
	_verdade.clear()
	Projeto.coletor("eventos", estado)


func estado() -> Dictionary:
	return {"variaveis": variaveis.duplicate(true), "feitos": feitos.duplicate(true), "agendados": agendados.duplicate(true), "dentro": _dentro.duplicate(true),
		"invasoes": invasoes.duplicate(true), "encontros": _ultimo_encontro.duplicate(true)}


func limpar() -> void:
	variaveis.clear()
	feitos.clear()
	agendados.clear()
	log.clear()
	_fila.clear()
	_dentro.clear()
	invasoes.clear()
	_ultimo_encontro.clear()
	_encontros_hoje.clear()
	_visitas.clear()
	_processados.clear()
	_ordem_proc.clear()


# ---------------------------------------------------------------- ajudantes do mundo

func mundo() -> Mundo:
	var ms := get_tree().get_nodes_in_group("mundo")
	for m: Node in ms:
		if m is Mundo and m.is_inside_tree():
			return m
	return null


func jogador() -> Pessoa:
	var j: Variant = Missoes.jogador
	if j is Pessoa and is_instance_valid(j):
		return j
	for n: Node in get_tree().get_nodes_in_group("pessoas"):
		if (n as Pessoa).eh_jogador:
			return n
	return null


func _id_jogador() -> String:
	var j := jogador()
	return str(j.ficha.get("id", "")) if j else ""


func _vec(v: Variant) -> Vector3:
	if v is Vector3:
		return v
	if v is Array and (v as Array).size() >= 3:
		return Vector3(float(v[0]), float(v[1]), float(v[2]))
	if v is Array and (v as Array).size() == 2:
		return Vector3(float(v[0]), 0.0, float(v[1]))
	return Vector3.INF


func _registrar(ev: Dictionary, ctx: Dictionary, acao: String, motivo: String, ok: bool) -> void:
	var l := {"minutos": Relogio.minutos, "hora": Relogio.texto_hora(), "dia": Relogio.dia(), "regra": str(ev.get("id", "")), "nome": str(ev.get("nome", "")),
		"entidade": str(ctx.get("sujeito", "")), "acao": acao, "motivo": motivo, "ok": ok, "correlacao": int(ctx.get("correlacao", 0)), "teste": bool(ctx.get("teste", false))}
	log.append(l)
	if log.size() > MAX_LOG:
		log.pop_front()
	registrou.emit(l)


# ---------------------------------------------------------------- disparo

func _ao_barramento(d: Dictionary) -> void:
	if not ligado:
		return
	var nome := str(d.get("evento", ""))
	if nome in ["evento_disparou", "evento_acao"]:
		return
	for ev: Dictionary in Registro.todos("eventos"):
		if not bool(ev.get("ativo", true)):
			continue
		var g: Dictionary = ev.get("quando", {})
		var gat := str(g.get("gatilho", ""))
		var info: Array = GATILHOS.get(gat, ["", "", []])
		var nome_bar := str(info[1])
		if nome_bar == "":
			continue
		if nome_bar == "*":
			if str(g.get("nome", "")) != nome:
				continue
		elif nome_bar != nome:
			continue
		if not _filtro_gatilho(gat, g, d):
			continue
		var ctx := {"sujeito": _sujeito(gat, d), "outro": str(d.get("origem", "")), "dados": d, "correlacao": int(d.get("correlacao", d.get("seq", 0)))}
		if d.get("posicao") is Vector3:
			ctx["posicao"] = d["posicao"]
		enfileirar(ev, ctx)


func _sujeito(gat: String, d: Dictionary) -> String:
	match gat:
		"morte", "derrota", "dano", "coletar", "aprender_magia", "domesticar", "nascer", "descobrir", "profissao", "mestre", "titulo", "migrar", "rivalidade", "vinganca", "amizade", "morte_importante", "aparar", "render", "rendicao_aceita", "cair_montaria", "nascer_pessoa", "discipulo", "formar", "heranca", "jeito_mudou":
			return str(d.get("alvo", d.get("origem", "")))
		"recompensa":
			return str(d.get("quem", ""))
		"crime":
			return str(d.get("alvo", ""))
	return str(d.get("origem", d.get("alvo", "")))


func _filtro_gatilho(gat: String, g: Dictionary, d: Dictionary) -> bool:
	match gat:
		"interagir":
			return str(g.get("funcao", "")) == "" or str(g.get("funcao", "")) == str(d.get("funcao", ""))
		"coletar", "fabricar":
			return str(g.get("item", "")) == "" or str(g.get("item", "")) == str(d.get("item", d.get("saida", "")))
		"aprender_magia", "usar_magia", "descobrir":
			return str(g.get("magia", "")) == "" or str(g.get("magia", "")) == str(d.get("magia", ""))
		"missao":
			return str(g.get("missao", "")) == "" or str(g.get("missao", "")) == str(d.get("modelo", d.get("id", "")))
		"aparar":
			return float(g.get("perfeito", 0.0)) < 1.0 or bool(d.get("perfeito", false))
		"morte":
			return str(g.get("motivo", "")) == "" or str(g.get("motivo", "")) == str(d.get("motivo", ""))
	return true


## Põe um evento na fila (com o contexto de quem/onde disparou).
func enfileirar(ev: Dictionary, ctx: Dictionary) -> void:
	_seq += 1
	if not ctx.has("correlacao") or int(ctx["correlacao"]) == 0:
		_correlacao += 1
		ctx["correlacao"] = 1000000 + _correlacao
	_fila.append({"ev": ev, "ctx": ctx, "prio": int(ev.get("prioridade", 0)), "seq": _seq})


## Roda um evento já (botão Testar, disparo manual, ação "disparar").
func disparar(id: String, ctx := {}) -> bool:
	var ev := Registro.obter("eventos", id)
	if ev.is_empty():
		return false
	return _avaliar_e_rodar(ev, ctx)


func _process(delta: float) -> void:
	var _perfil_t := Perfil.t0()
	_process_medido(delta)
	Perfil.soma("eventos", _perfil_t)


func _process_medido(delta: float) -> void:
	if not ligado:
		return
	_reservas.clear()
	_t -= delta
	if _t <= 0.0:
		_t = 0.25
		_verificar()
	_rodar_agenda()
	if _fila.is_empty():
		return
	_fila.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if int(a["prio"]) != int(b["prio"]):
			return int(a["prio"]) > int(b["prio"])
		return int(a["seq"]) < int(b["seq"]))
	var n := 0
	while not _fila.is_empty() and n < ORCAMENTO:
		var it: Dictionary = _fila.pop_front()
		_avaliar_e_rodar(it["ev"], it["ctx"])
		n += 1


## Processa a fila inteira agora (testes).
func processar_tudo() -> void:
	var antes := ligado
	ligado = true
	_reservas.clear()
	_fila.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if int(a["prio"]) != int(b["prio"]):
			return int(a["prio"]) > int(b["prio"])
		return int(a["seq"]) < int(b["seq"]))
	var guarda := 0
	while not _fila.is_empty() and guarda < 500:
		var it: Dictionary = _fila.pop_front()
		_avaliar_e_rodar(it["ev"], it["ctx"])
		guarda += 1
	ligado = antes


## Gatilhos por verificação: área, hora, dia, estação, clima, sorte, variável.
func _verificar() -> void:
	var h := Relogio.hora()
	var dia := Relogio.dia()
	var est := Relogio.estacao()
	var m := mundo()
	var clima := str(m.clima.tipo) if m and m.clima else ""
	var virou_hora := _hora_antes >= 0.0 and int(floor(h)) != int(floor(_hora_antes))
	for ev: Dictionary in Registro.todos("eventos"):
		if not bool(ev.get("ativo", true)):
			continue
		var g: Dictionary = ev.get("quando", {})
		match str(g.get("gatilho", "")):
			"entrar_area", "sair_area":
				_verificar_area(ev, str(g["gatilho"]) == "entrar_area")
			"hora":
				if _hora_antes >= 0.0 and _cruzou(_hora_antes, h, float(g.get("hora", 18.0))):
					enfileirar(ev, {"sujeito": _id_jogador()})
			"dia":
				if _hora_antes >= 0.0 and dia == int(g.get("dia", 0)) and _cruzou(_hora_antes, h, float(g.get("hora", 8.0))):
					enfileirar(ev, {"sujeito": _id_jogador()})
			"recorrente":
				if _hora_antes >= 0.0 and int(g.get("a_cada", 1)) > 0 and dia % maxi(1, int(g.get("a_cada", 1))) == 0 and _cruzou(_hora_antes, h, float(g.get("hora", 8.0))):
					enfileirar(ev, {"sujeito": _id_jogador()})
			"estacao":
				if _estacao_antes >= 0 and est != _estacao_antes and (int(g.get("estacao", -1)) < 0 or int(g.get("estacao", -1)) == est):
					enfileirar(ev, {"sujeito": _id_jogador()})
			"clima":
				if _clima_antes != "" and clima != _clima_antes and clima == str(g.get("clima", "")):
					enfileirar(ev, {"sujeito": _id_jogador()})
			"aleatorio":
				if virou_hora and Sorte.rng("acaso:%s:%d:%d" % [str(ev.get("id", "")), dia, int(h)]).randf() < float(g.get("chance", 0.1)):
					enfileirar(ev, {"sujeito": _id_jogador()})
			"variavel":
				var ok := condicoes_ok(ev.get("condicoes", {}), {"sujeito": _id_jogador()})
				var id := str(ev.get("id", ""))
				if ok and not bool(_verdade.get(id, false)):
					enfileirar(ev, {"sujeito": _id_jogador()})
				_verdade[id] = ok
	_invasoes()
	if virou_hora:
		diretor()
	_hora_antes = h
	_dia_antes = dia
	_estacao_antes = est
	_clima_antes = clima


func _cruzou(antes: float, agora: float, alvo: float) -> bool:
	if agora >= antes:
		return antes < alvo and agora >= alvo
	return antes < alvo or agora >= alvo   # virou a meia-noite


func _candidatos(ev: Dictionary) -> Array:
	var q: Dictionary = ev.get("quem", {})
	var r: Array = []
	match str(q.get("tipo", "jogador")):
		"jogador":
			var j := jogador()
			if j:
				r.append(j)
		_:
			for n: Node in get_tree().get_nodes_in_group("pessoas"):
				if _quem_ok(ev, n as Pessoa):
					r.append(n)
	return r


func _verificar_area(ev: Dictionary, entrar: bool) -> void:
	var id := str(ev.get("id", ""))
	if not _dentro.has(id):
		_dentro[id] = {}
	var dentro: Dictionary = _dentro[id]
	var agora := {}
	for p: Pessoa in _candidatos(ev):
		if not p.viva():
			continue
		var pid := str(p.ficha.get("id", ""))
		if lugar_ok(ev.get("onde", {}), p.global_position):
			agora[pid] = true
			if not dentro.has(pid):
				if not _visitas.has(id):
					_visitas[id] = {}
				_visitas[id][pid] = int(_visitas[id].get(pid, 0)) + 1
				if entrar:
					enfileirar(ev, {"sujeito": pid, "posicao": p.global_position})
	if not entrar:
		for pid2: String in dentro:
			if not agora.has(pid2):
				var p2 := MarcasPessoa.achar_pessoa(pid2)
				enfileirar(ev, {"sujeito": pid2, "posicao": p2.global_position if p2 else Vector3.INF})
	_dentro[id] = agora


# ---------------------------------------------------------------- avaliação

func lugar_ok(onde: Dictionary, pos: Vector3) -> bool:
	match str(onde.get("tipo", "qualquer")):
		"regiao":
			var reg := Registro.obter("regioes", str(onde.get("regiao", "")))
			var area: Array = reg.get("area", [])
			if area.size() < 3 or pos == Vector3.INF:
				return false
			var poli := PackedVector2Array()
			for v: Variant in area:
				poli.append(Vector2(float(v[0]), float(v[1])))
			return Geometry2D.is_point_in_polygon(Vector2(pos.x, pos.z), poli)
		"area":
			var c := _vec(onde.get("centro", []))
			if c == Vector3.INF or pos == Vector3.INF:
				return false
			return Vector2(pos.x - c.x, pos.z - c.z).length() <= float(onde.get("raio", 10.0))
	return true


func _quem_ok(ev: Dictionary, p: Pessoa) -> bool:
	var q: Dictionary = ev.get("quem", {})
	if p == null:
		return str(q.get("tipo", "jogador")) == "qualquer"
	var v := str(q.get("valor", ""))
	match str(q.get("tipo", "jogador")):
		"jogador":
			return p.eh_jogador
		"pessoa":
			return str(p.ficha.get("id", "")) == v
		"profissao":
			return str(p.ficha.get("profissao", "")) == v
		"especie":
			return str(p.ficha.get("especie", "humano")) == v
		"reino":
			return str(p.ficha.get("reino", p.ficha.get("cultura", ""))) == v
		"pessoas":
			return not p.eh_bicho()
	return true


func _quem_ok_id(ev: Dictionary, sujeito: String) -> bool:
	var q: Dictionary = ev.get("quem", {})
	var tipo := str(q.get("tipo", "jogador"))
	if tipo == "qualquer":
		return true
	if tipo == "jogador":
		return sujeito != "" and (sujeito == _id_jogador() or sujeito == "jogador")
	var p := MarcasPessoa.achar_pessoa(sujeito)
	if p == null:
		if tipo == "pessoa":
			return sujeito == str(q.get("valor", ""))
		return false
	return _quem_ok(ev, p)


func _comparar(a: float, comp: String, b: float) -> bool:
	match comp:
		">": return a > b
		">=": return a >= b
		"<": return a < b
		"<=": return a <= b
		"=", "==": return is_equal_approx(a, b)
		"!=": return not is_equal_approx(a, b)
	return a >= b


## Condições com E/OU/NÃO e subgrupos.
func condicoes_ok(c: Variant, ctx: Dictionary, vars := {}) -> bool:
	if not c is Dictionary or (c as Dictionary).is_empty():
		return true
	var g: Dictionary = c
	var itens: Array = g.get("itens", [])
	if itens.is_empty():
		return true
	var ou := str(g.get("op", "E")) == "OU"
	for it: Dictionary in itens:
		var v := condicoes_ok(it, ctx, vars) if it.has("itens") else _condicao(it, ctx, vars)
		if bool(it.get("nao", false)):
			v = not v
		if ou and v:
			return true
		if not ou and not v:
			return false
	return not ou


func _var(nome: String, vars: Dictionary) -> float:
	if vars.has(nome):
		return float(vars[nome])
	return float(variaveis.get(nome, 0.0))


func _condicao(it: Dictionary, ctx: Dictionary, vars: Dictionary) -> bool:
	var j := jogador()
	match str(it.get("tipo", "")):
		"variavel":
			return _comparar(_var(str(it.get("nome", "")), vars), str(it.get("comp", ">=")), float(it.get("valor", 0)))
		"hora_entre":
			var h := Relogio.hora()
			var de := float(it.get("de", 0))
			var ate := float(it.get("ate", 24))
			return (h >= de and h < ate) if de <= ate else (h >= de or h < ate)
		"clima":
			var m := mundo()
			return m != null and m.clima != null and str(m.clima.tipo) == str(it.get("clima", ""))
		"estacao":
			return Relogio.estacao() == int(it.get("estacao", 0))
		"tem_item":
			return j != null and Inventario.quantos(j.ficha, str(it.get("item", ""))) >= int(it.get("qtd", 1))
		"ouro":
			return j != null and _comparar(float(Inventario.ouro(j.ficha)), str(it.get("comp", ">=")), float(it.get("valor", 0)))
		"nivel":
			return j != null and _comparar(float(j.ficha.get("nivel", 1)), str(it.get("comp", ">=")), float(it.get("valor", 0)))
		"reputacao":
			return j != null and _comparar(float((j.ficha.get("reputacao", {}) as Dictionary).get(str(it.get("reino", "")), 0.0)), str(it.get("comp", ">=")), float(it.get("valor", 0)))
		"missao":
			var est := Missoes.estado_de_modelo(str(it.get("missao", "")))
			return est == str(it.get("estado", "feita"))
		"sabe_magia":
			return j != null and (j.ficha.get("magias", []) as Array).has(str(it.get("magia", "")))
		"esfera":
			return j != null and str(j.ficha.get("esfera", "")) == str(it.get("esfera", ""))
		"vivo":
			var p := MarcasPessoa.achar_pessoa(str(it.get("pessoa", "")))
			if p:
				return p.viva()
			var m2 := mundo()
			if m2 and m2.populacao and m2.populacao.registros.has(str(it.get("pessoa", ""))):
				return str(m2.populacao.registros[str(it.get("pessoa", ""))].get("estado", "")) != "morto"
			return false
		"perto":
			var c := _vec(it.get("centro", []))
			return j != null and c != Vector3.INF and j.global_position.distance_to(c) <= float(it.get("raio", 10))
		"chance":
			return randf() < float(it.get("valor", 0.5))
		"dia_min":
			return Relogio.dia() >= int(it.get("dia", 0))
	return true


## Pode rodar agora? (escopo, intervalo, vezes, chance). Devolve "" ou o motivo.
func _pode(ev: Dictionary, ctx: Dictionary) -> String:
	var id := str(ev.get("id", ""))
	var dep: Dictionary = ev.get("depois", {})
	var f: Dictionary = feitos.get(id, {})
	var chave := _chave_escopo(ev, ctx)
	if chave != "" and (f.get("chaves", {}) as Dictionary).has(chave):
		return "já aconteceu (%s)" % ESCOPOS.get(str(dep.get("escopo", "uma_vez")), "")
	var maxv := int(dep.get("max_vezes", 0))
	if maxv > 0 and int(f.get("vezes", 0)) >= maxv:
		return "chegou ao limite de %d vezes" % maxv
	var cd := float(dep.get("cooldown", 0.0))
	if cd > 0.0 and f.has("ultimo") and Relogio.minutos - float(f["ultimo"]) < cd:
		return "esperando o intervalo"
	return ""


func _chave_escopo(ev: Dictionary, ctx: Dictionary) -> String:
	var dep: Dictionary = ev.get("depois", {})
	match str(dep.get("escopo", "uma_vez")):
		"uma_vez":
			return "save"
		"por_personagem":
			return "p:" + _id_jogador()
		"por_regiao":
			var m := mundo()
			var pos: Variant = ctx.get("posicao", Vector3.INF)
			var reg := m.regiao_em(pos) if m and pos is Vector3 and pos != Vector3.INF else {}
			return "r:" + str(reg.get("id", "?"))
		"por_visita":
			var id := str(ev.get("id", ""))
			var s := str(ctx.get("sujeito", ""))
			return "v:%s:%d" % [s, int((_visitas.get(id, {}) as Dictionary).get(s, 0))]
	return ""


func _avaliar_e_rodar(ev: Dictionary, ctx: Dictionary) -> bool:
	var id := str(ev.get("id", ""))
	var teste := bool(ctx.get("teste", false))
	if int(ctx.get("profundidade", 0)) > MAX_PROFUNDIDADE:
		_registrar(ev, ctx, "", "profundidade demais (evento chamando evento sem fim)", false)
		return false
	var chave_proc := "%s|%d" % [id, int(ctx.get("correlacao", 0))]
	if not teste and int(ctx.get("correlacao", 0)) > 0 and _processados.has(chave_proc):
		return false
	if not teste:
		_processados[chave_proc] = true
		_ordem_proc.append(chave_proc)
		if _ordem_proc.size() > 2000:
			_processados.erase(_ordem_proc.pop_front())
	var gat := str((ev.get("quando", {}) as Dictionary).get("gatilho", ""))
	var de_verificacao := gat in ["entrar_area", "sair_area"]
	if not teste and not bool(ctx.get("forcar", false)):
		if not de_verificacao and not _quem_ok_id(ev, str(ctx.get("sujeito", ""))):
			return false
		var pos: Variant = ctx.get("posicao", null)
		if not de_verificacao and str((ev.get("onde", {}) as Dictionary).get("tipo", "qualquer")) != "qualquer":
			if not pos is Vector3 or not lugar_ok(ev.get("onde", {}), pos):
				return false
	var motivo := _pode(ev, ctx) if not teste else ""
	if motivo != "":
		_registrar(ev, ctx, "", motivo, false)
		return false
	if not bool(ctx.get("forcar", false)) and not condicoes_ok(ev.get("condicoes", {}), ctx, ctx.get("vars", {})):
		_registrar(ev, ctx, "", "condições falsas", false)
		return false
	if not teste and float(ev.get("chance", 1.0)) < 1.0 and randf() > float(ev.get("chance", 1.0)):
		_registrar(ev, ctx, "", "sorte não ajudou", false)
		return false
	# exclusão mútua: no mesmo disparo, só o primeiro do grupo
	var grupo := str(ev.get("grupo_exclusao", ""))
	if grupo != "" and not teste:
		var rg := "grupo:%s:%d" % [grupo, int(ctx.get("correlacao", 0))]
		if _reservas.has(rg):
			_registrar(ev, ctx, "", "outro evento do grupo '%s' já rodou" % grupo, false)
			return false
		_reservas[rg] = {"evento": id, "prioridade": int(ev.get("prioridade", 0))}
	if not teste:
		var f: Dictionary = feitos.get(id, {"vezes": 0, "chaves": {}})
		f["vezes"] = int(f.get("vezes", 0)) + 1
		f["ultimo"] = Relogio.minutos
		var ch := _chave_escopo(ev, ctx)
		if ch != "":
			(f["chaves"] as Dictionary)[ch] = true
		feitos[id] = f
	_registrar(ev, ctx, "começou", "disparou (%s)" % GATILHOS.get(gat, [gat])[0], true)
	Barramento.emitir("evento_disparou", {"id": id, "sujeito": ctx.get("sujeito", ""), "teste": teste})
	rodar_acoes(ev, ev.get("acoes", []), ctx)
	return true


# ---------------------------------------------------------------- ações

func rodar_acoes(ev: Dictionary, acoes: Array, ctx: Dictionary) -> void:
	for i in acoes.size():
		var a: Dictionary = acoes[i]
		var tipo := str(a.get("tipo", ""))
		match tipo:
			"esperar":
				var resto := acoes.slice(i + 1)
				if resto.is_empty():
					return
				if bool(ctx.get("teste", false)):
					_registrar(ev, ctx, "esperar", "(teste) esperaria %s h e seguiria" % str(a.get("horas", 1)), true)
					continue
				agendados.append({"evento": str(ev.get("id", "")), "quando": Relogio.minutos + float(a.get("horas", 1.0)) * 60.0, "acoes": resto.duplicate(true), "ctx": _ctx_salvavel(ctx)})
				_registrar(ev, ctx, "esperar", "volta em %s h do mundo" % str(a.get("horas", 1)), true)
				return
			"se":
				var ok := condicoes_ok(a.get("condicoes", {}), ctx, ctx.get("vars", {}))
				_registrar(ev, ctx, "se", "verdadeiro" if ok else "falso", true)
				rodar_acoes(ev, a.get("acoes", []) if ok else a.get("senao", []), ctx)
			"chance":
				var sorte := randf() < float(a.get("valor", 0.5))
				_registrar(ev, ctx, "chance", "deu" if sorte else "não deu", true)
				rodar_acoes(ev, a.get("acoes", []) if sorte else a.get("senao", []), ctx)
			"repetir":
				for k in mini(int(a.get("vezes", 1)), MAX_REPETIR):
					rodar_acoes(ev, a.get("acoes", []), ctx)
			"escolha":
				if bool(ctx.get("teste", false)):
					_registrar(ev, ctx, "escolha", "(teste) perguntaria: %s — segue a 1ª opção" % str(a.get("pergunta", "")), true)
					var ramos0: Array = a.get("ramos", [])
					if not ramos0.is_empty():
						rodar_acoes(ev, ramos0[0], ctx)
					continue
				var resto2 := acoes.slice(i + 1)
				pediu_escolha.emit({"evento": ev, "acao": a, "ctx": ctx, "resto": resto2})
				_registrar(ev, ctx, "escolha", str(a.get("pergunta", "")), true)
				return
			_:
				_acao(ev, a, ctx)


## A tela de escolha chama isto com a opção escolhida.
func escolheu(pedido: Dictionary, indice: int) -> void:
	var a: Dictionary = pedido["acao"]
	var ramos: Array = a.get("ramos", [])
	var ev: Dictionary = pedido["evento"]
	var ctx: Dictionary = pedido["ctx"]
	_registrar(ev, ctx, "escolha", "escolheu: %s" % str((a.get("opcoes", []) as Array)[indice] if indice < (a.get("opcoes", []) as Array).size() else indice), true)
	if indice < ramos.size():
		rodar_acoes(ev, ramos[indice], ctx)
	rodar_acoes(ev, pedido.get("resto", []), ctx)


func _ctx_salvavel(ctx: Dictionary) -> Dictionary:
	var c := {"sujeito": ctx.get("sujeito", ""), "correlacao": ctx.get("correlacao", 0)}
	if ctx.get("posicao") is Vector3:
		var p: Vector3 = ctx["posicao"]
		c["posicao"] = [p.x, p.y, p.z]
	return c


func _rodar_agenda() -> void:
	if agendados.is_empty():
		return
	var agora := Relogio.minutos
	var prontos := agendados.filter(func(a: Dictionary) -> bool: return float(a["quando"]) <= agora)
	if prontos.is_empty():
		return
	agendados = agendados.filter(func(a: Dictionary) -> bool: return float(a["quando"]) > agora)
	for a2: Dictionary in prontos:
		var ev := Registro.obter("eventos", str(a2.get("evento", "")))
		if ev.is_empty():
			continue
		var ctx: Dictionary = (a2.get("ctx", {}) as Dictionary).duplicate()
		if ctx.get("posicao") is Array:
			ctx["posicao"] = _vec(ctx["posicao"])
		if a2.has("acoes"):
			_registrar(ev, ctx, "continua", "depois da espera", true)
			rodar_acoes(ev, a2["acoes"], ctx)
		elif str(a2.get("tipo", "")) == "restaurar_clima":
			var m := mundo()
			if m and m.clima:
				m.clima.previa = ""
				_registrar(ev, ctx, "clima", "o tempo volta ao normal", true)
		else:
			ctx["correlacao"] = 0
			ctx["profundidade"] = int(ctx.get("profundidade", 0)) + 1
			enfileirar(ev, ctx)


func _onde(a: Dictionary, ctx: Dictionary) -> Vector3:
	var c := _vec(a.get("centro", []))
	if c != Vector3.INF:
		var m := mundo()
		if m and is_equal_approx(c.y, 0.0):
			c.y = m.altura(c.x, c.z)
		return c
	if ctx.get("posicao") is Vector3 and ctx["posicao"] != Vector3.INF:
		return ctx["posicao"]
	var j := jogador()
	return j.global_position if j else Vector3.ZERO


## Recurso disputado no mesmo quadro: quem tem mais prioridade fica.
func _reservar(ev: Dictionary, ctx: Dictionary, recurso: String) -> bool:
	var prio := int(ev.get("prioridade", 0))
	if _reservas.has(recurso):
		var r: Dictionary = _reservas[recurso]
		if str(r["evento"]) != str(ev.get("id", "")) and int(r["prioridade"]) >= prio:
			_registrar(ev, ctx, recurso, "bloqueado: '%s' (prioridade %d) já mexeu nisso agora" % [r["evento"], int(r["prioridade"])], false)
			return false
	_reservas[recurso] = {"evento": str(ev.get("id", "")), "prioridade": prio}
	return true


func _acao(ev: Dictionary, a: Dictionary, ctx: Dictionary) -> void:
	var tipo := str(a.get("tipo", ""))
	var teste := bool(ctx.get("teste", false))
	var j := jogador()
	var m := mundo()
	if teste:
		if tipo == "variavel":
			var vars: Dictionary = ctx.get("vars", {})
			vars[str(a.get("nome", ""))] = _nova_var(_var(str(a.get("nome", "")), vars), a)
			ctx["vars"] = vars
		_registrar(ev, ctx, tipo, "(teste) " + descrever_acao(a), true)
		return
	match tipo:
		"mensagem":
			var t := str(a.get("texto", ""))
			if str(a.get("quem", "")) != "":
				t = "%s: %s" % [a["quem"], t]
			_avisar(t)
		"cronica":
			Cronica.registrar("evento", str(a.get("texto", "")), [str(ctx.get("sujeito", ""))], m.nome_lugar(_onde(a, ctx)) if m else "", "regiao")
		"variavel":
			variaveis[str(a.get("nome", ""))] = _nova_var(_var(str(a.get("nome", "")), {}), a)
		"achado":
			var m_a := mundo()
			if m_a:
				var onde_a := _onde(a, ctx)
				var rr := Sorte.rng("achado:%d:%d" % [Relogio.dia(), Relogio.hora_int()])
				var l_a := Loot.rolar(str(a.get("tabela", "regiao")), rr, Loot.contexto(m_a, onde_a))
				ItemNoChao.criar(onde_a, l_a, m_a, "", "achado")
		"dar_receita":
			if j and Craft.aprender(j, str(a.get("receita", "")), "evento"):
				_avisar("Aprendeu a receita: %s" % Registro.obter("receitas", str(a.get("receita", ""))).get("nome", ""))
		"dar_item":
			if j:
				Inventario.dar(j.ficha, str(a.get("item", "")), int(a.get("qtd", 1)))
				_avisar("+%d %s" % [int(a.get("qtd", 1)), Inventario.item(str(a.get("item", ""))).get("nome", "")])
		"tirar_item":
			if j:
				Inventario.tirar(j.ficha, str(a.get("item", "")), int(a.get("qtd", 1)))
		"dar_ouro":
			if j:
				var q := int(a.get("qtd", 0))
				if q < 0:
					Inventario.mudar_ouro(j.ficha, -mini(-q, Inventario.ouro(j.ficha)))
				else:
					Inventario.mudar_ouro(j.ficha, q)
		"dar_magia":
			if j and j.conjurador:
				j.conjurador.aprender(str(a.get("magia", "")))
		"reputacao":
			if j:
				Renome.mudar_reputacao(j.ficha, str(a.get("reino", "")), float(a.get("valor", 0)))
		"clima":
			if m and m.clima and _reservar(ev, ctx, "clima"):
				m.clima.previa = str(a.get("clima", "limpo"))
				m.clima.forcar(str(a.get("clima", "limpo")))
				if float(a.get("horas", 0.0)) > 0.0:
					agendados.append({"evento": str(ev.get("id", "")), "quando": Relogio.minutos + float(a["horas"]) * 60.0, "tipo": "restaurar_clima", "ctx": _ctx_salvavel(ctx)})
		"hora":
			if _reservar(ev, ctx, "hora"):
				var alvo := float(a.get("hora", 6.0))
				var agora := Relogio.hora()
				var dh := alvo - agora
				if dh < 0.0:
					dh += 24.0
				Relogio.minutos += dh * 60.0
		"spawn_pessoas":
			_spawn_pessoas(ev, a, ctx)
		"spawn_bichos":
			_spawn_bichos(ev, a, ctx)
		"missao":
			Missoes.dar_modelo(str(a.get("missao", "")), str(ev.get("id", "")))
		"missao_avancar":
			Missoes.avancar_modelo(str(a.get("missao", "")), int(a.get("objetivo", 0)))
		"missao_fim":
			Missoes.terminar_modelo(str(a.get("missao", "")), bool(a.get("falhou", false)))
		"porta":
			if m and _reservar(ev, ctx, "porta:%s:%d" % [a.get("construcao", ""), int(a.get("peca", 0))]):
				var c := m.construcao(str(a.get("construcao", "")))
				if c == null or not c.definir_porta(int(a.get("peca", 0)), bool(a.get("abrir", true))):
					_registrar(ev, ctx, tipo, "porta não encontrada", false)
					return
		"prefab":
			if m:
				var pos := _onde(a, ctx)
				var cid := "ev_%s_%d_%d" % [str(ev.get("id", "")), int(pos.x), int(pos.z)]
				if not Registro.existe("construcoes", cid):
					var d := Construcao.de_prefab(Registro.obter("prefabs", str(a.get("prefab", ""))), cid, pos, float(a.get("giro", 0)))
					Registro.registrar("construcoes", d, true)
		"destruir_area":
			if m:
				var pe := _onde(a, ctx)
				Destruicao.dano_area(m, pe, float(a.get("raio", 6.0)), float(a.get("dano", 200.0)), "impacto")
				_explosao(pe, float(a.get("raio", 6.0)))
		"terreno":
			if m:
				var p2 := _onde(a, ctx)
				var mex := PincelTerreno.aplicar(m.dados, "elevar" if float(a.get("altura", 1)) >= 0.0 else "abaixar", p2, float(a.get("raio", 8)), absf(float(a.get("altura", 1))) * 2.0, 0.6, 1.0, 0.0, 1.0, {})
				m.terreno.refazer(mex)
				m.natureza.refazer(mex)
		"som":
			Sons.tocar(str(a.get("som", "nivel")))
		"vfx":
			var p3 := _onde(a, ctx)
			match str(a.get("efeito", "explosao")):
				"poeira": VFX.poeira(p3, 1.5)
				"faisca": VFX.faiscas(p3, Vector3.UP, Color(1, 0.9, 0.5), 20, 1.2)
				_: _explosao(p3, 3.0)
		"mover_jogador":
			if j:
				var p4 := _onde(a, ctx)
				j.global_position = p4 + Vector3(0, 0.3, 0)
		"npc":
			_npc(ev, a, ctx)
		"disparar":
			var outro := Registro.obter("eventos", str(a.get("evento", "")))
			if outro.is_empty():
				_registrar(ev, ctx, tipo, "evento não existe: %s" % a.get("evento", ""), false)
				return
			var c2 := ctx.duplicate()
			c2["profundidade"] = int(ctx.get("profundidade", 0)) + 1
			c2["correlacao"] = 0
			enfileirar(outro, c2)
		"agendar":
			agendados.append({"evento": str(a.get("evento", "")), "quando": Relogio.minutos + float(a.get("horas", 1.0)) * 60.0, "ctx": _ctx_salvavel(ctx)})
		"ondas":
			comecar_invasao(ev, a, ctx)
		"dimensao":
			var cena := get_tree().current_scene
			if cena and cena.has_method("viajar_dimensao"):
				cena.call_deferred("viajar_dimensao", str(a.get("dimensao", "")), _onde(a, ctx))
		"portal":
			var pp := _onde(a, ctx)
			var pid := "ev_portal_%s_%d_%d" % [str(ev.get("id", "")), int(pp.x), int(pp.z)]
			if not Registro.existe("portais", pid):
				Registro.registrar("portais", {"id": pid, "nome": str(a.get("nome", "Portal")), "pos": [pp.x, pp.y, pp.z], "de": Mundo.dimensao, "para": str(a.get("para", ""))}, true)
		"cena":
			var cam := _vec(a.get("centro", []))
			var alvo := _vec(a.get("alvo", []))
			if alvo == Vector3.INF:
				alvo = _onde({}, ctx)
			if cam == Vector3.INF:
				cam = alvo + Vector3(8, 6, 8)
			pediu_cena.emit({"camera": cam, "alvo": alvo, "segundos": float(a.get("segundos", 4.0)), "texto": str(a.get("texto", "")), "evento": str(ev.get("nome", ""))})
		_:
			_registrar(ev, ctx, tipo, "ação desconhecida", false)
			return
	_registrar(ev, ctx, tipo, descrever_acao(a), true)
	Barramento.emitir("evento_acao", {"id": ev.get("id", ""), "acao": tipo})


func _explosao(p: Vector3, raio: float) -> void:
	VFX.clarao(p + Vector3(0, 1, 0), Color(1.0, 0.7, 0.35), raio * 0.6, 0.25)
	VFX.anel(p + Vector3(0, 0.2, 0), Vector3.UP, Color(1.0, 0.6, 0.3), raio, 0.45)
	VFX.poeira(p, clampf(raio * 0.4, 1.0, 4.0))
	VFX.faiscas(p + Vector3(0, 0.5, 0), Vector3.UP, Color(1.0, 0.75, 0.4), 24, 1.6)
	VFX.luz(p + Vector3(0, 1.5, 0), Color(1.0, 0.6, 0.3), 6.0, raio * 2.0, 0.35)
	Sons.tocar_3d("magia_explosao", p, 0.0)


func _nova_var(atual: float, a: Dictionary) -> float:
	var v := float(a.get("valor", 0))
	match str(a.get("op", "+")):
		"=": return v
		"-": return atual - v
	return atual + v


func _avisar(t: String) -> void:
	var cena := get_tree().current_scene
	var hud: Variant = cena.get("hud") if cena else null
	if hud and is_instance_valid(hud) and (hud as Object).has_method("avisar"):
		hud.avisar(t, 4.0)
	Barramento.emitir("aviso", {"texto": t})


func _spawn_pessoas(ev: Dictionary, a: Dictionary, ctx: Dictionary) -> void:
	var m := mundo()
	if m == null or m.populacao == null:
		return
	var pos := _onde(a, ctx)
	var n := clampi(int(a.get("quantas", 1)), 1, 30)
	var base_id := "ev_%s_%d" % [str(ev.get("id", "")), int(ctx.get("correlacao", 0))]
	var esfera := str(Registro.obter("culturas", str(a.get("cultura", ""))).get("esfera_id", "")) if str(a.get("cultura", "")) != "" else ""
	for i in n:
		var id := "%s_%d" % [base_id, i]
		if m.populacao.registros.has(id):
			continue      # já apareceu (não duplica ao repetir ou recarregar)
		var opcoes := {"idade": randf_range(20.0, 45.0), "profissao": str(a.get("profissao", "soldado"))}
		if esfera != "":
			opcoes["esfera"] = esfera
		var f := GeradorPessoas.gerar(hash(id), opcoes)
		f["id"] = id
		f["evento"] = str(ev.get("id", ""))
		var p := pos + Vector3(randf_range(-4, 4), 0, randf_range(-4, 4))
		p.y = m.altura(p.x, p.z)
		f["posicao"] = [p.x, p.y, p.z]
		if bool(a.get("hostis", true)):
			f["hostis"] = ["jogador", _id_jogador()]
		m.populacao.registros[id] = f
	m.populacao._t = 0.0


func _spawn_bichos(ev: Dictionary, a: Dictionary, ctx: Dictionary) -> void:
	var m := mundo()
	if m == null or m.fauna == null or not Registro.existe("especies", str(a.get("especie", ""))):
		return
	var pos := _onde(a, ctx)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([ev.get("id", ""), ctx.get("correlacao", 0)])
	var grupo := "ev_%s_%d" % [str(ev.get("id", "")), int(ctx.get("correlacao", 0))]
	for i in clampi(int(a.get("quantos", 1)), 1, 30):
		var id := "%s_%d" % [grupo, i]
		if m.fauna.registros.has(id):
			continue
		var f := Bicho.nova_ficha(str(a["especie"]), rng, {"grupo": grupo})
		f["id"] = id
		if bool(a.get("hostis", true)):
			f["hostis"] = ["jogador", _id_jogador()]
		var p := pos + Vector3(rng.randf_range(-4, 4), 0, rng.randf_range(-4, 4))
		p.y = m.altura(p.x, p.z) + 0.1
		m.fauna.soltar(f, p)


func _npc(ev: Dictionary, a: Dictionary, ctx: Dictionary) -> void:
	var p := MarcasPessoa.achar_pessoa(str(a.get("pessoa", "")))
	if p == null:
		_registrar(ev, ctx, "npc", "pessoa longe ou não existe (fica para quando estiver perto)", false)
		return
	var j := jogador()
	var mt := p.get_node_or_null("Mente") as Mente
	match str(a.get("fazer", "seguir")):
		"seguir":
			if j:
				p.ficha["companheiro_de"] = str(j.ficha.get("id", ""))
				if mt:
					mt.lider = j
					mt.comecar("seguir", "evento")
		"fugir":
			if mt and j:
				mt.perigo = j
				mt.comecar("fugir", "evento")
		"atacar":
			if j:
				Relacoes.tornar_hostis(p, j)
		"ir":
			if mt:
				var alvo := _onde(a, ctx)
				mt.comecar("passear", "evento")
				mt.destino = {"pos": alvo}
				mt._rota = mt._planejar(alvo)


# ---------------------------------------------------------------- textos (resumo do editor e log)

func _nome_de(tipo: String, id: String) -> String:
	if id == "":
		return "?"
	var d := Registro.obter(tipo, id)
	return str(d.get("nome", d.get("titulo", id))) if not d.is_empty() else id


func descrever_acao(a: Dictionary) -> String:
	match str(a.get("tipo", "")):
		"mensagem": return "mostrar \"%s\"" % a.get("texto", "")
		"cronica": return "escrever na crônica \"%s\"" % a.get("texto", "")
		"variavel": return "%s %s %s" % [a.get("nome", ""), {"=": "vira", "-": "menos"}.get(str(a.get("op", "+")), "mais"), str(a.get("valor", 0))]
		"dar_item": return "dar %d %s" % [int(a.get("qtd", 1)), _nome_de("itens", str(a.get("item", "")))]
		"tirar_item": return "tirar %d %s" % [int(a.get("qtd", 1)), _nome_de("itens", str(a.get("item", "")))]
		"dar_ouro": return "%s %d de ouro" % ["dar" if int(a.get("qtd", 0)) >= 0 else "tirar", absi(int(a.get("qtd", 0)))]
		"dar_magia": return "ensinar %s" % _nome_de("magias", str(a.get("magia", "")))
		"dar_receita": return "ensinar a receita %s" % _nome_de("receitas", str(a.get("receita", "")))
		"achado": return "deixar um achado (%s)" % str(a.get("tabela", "regiao"))
		"reputacao": return "reputação em %s %+d" % [_nome_de("reinos", str(a.get("reino", ""))), int(a.get("valor", 0))]
		"clima": return "tempo vira %s%s" % [a.get("clima", ""), (" por %d h" % int(a.get("horas", 0))) if float(a.get("horas", 0)) > 0 else ""]
		"hora": return "hora vira %d h" % int(a.get("hora", 0))
		"spawn_pessoas": return "aparecem %d %s%s" % [int(a.get("quantas", 1)), _nome_de("profissoes", str(a.get("profissao", ""))), " contra o jogador" if bool(a.get("hostis", true)) else ""]
		"spawn_bichos": return "aparecem %d %s%s" % [int(a.get("quantos", 1)), _nome_de("especies", str(a.get("especie", ""))), " contra o jogador" if bool(a.get("hostis", true)) else ""]
		"missao": return "dar a missão %s" % _nome_de("missoes", str(a.get("missao", "")))
		"missao_avancar": return "avançar o objetivo %d de %s" % [int(a.get("objetivo", 0)), _nome_de("missoes", str(a.get("missao", "")))]
		"missao_fim": return "%s a missão %s" % ["falhar" if bool(a.get("falhou", false)) else "cumprir", _nome_de("missoes", str(a.get("missao", "")))]
		"porta": return "%s a porta %d de %s" % ["abrir" if bool(a.get("abrir", true)) else "fechar", int(a.get("peca", 0)), _nome_de("construcoes", str(a.get("construcao", "")))]
		"prefab": return "construir %s" % _nome_de("prefabs", str(a.get("prefab", "")))
		"destruir_area": return "destruir em volta (raio %d)" % int(a.get("raio", 6))
		"terreno": return "%s o chão (raio %d)" % ["subir" if float(a.get("altura", 1)) >= 0 else "baixar", int(a.get("raio", 8))]
		"som": return "tocar %s" % a.get("som", "")
		"vfx": return "efeito %s" % a.get("efeito", "")
		"mover_jogador": return "levar o jogador"
		"npc": return "%s: %s" % [_nome_pessoa(str(a.get("pessoa", ""))), a.get("fazer", "")]
		"disparar": return "disparar %s" % _nome_de("eventos", str(a.get("evento", "")))
		"agendar": return "agendar %s daqui a %s h" % [_nome_de("eventos", str(a.get("evento", ""))), str(a.get("horas", 1))]
		"esperar": return "esperar %s h" % str(a.get("horas", 1))
		"ondas": return "invasão: %d ondas de %d %s" % [int(a.get("ondas", 1)), int(a.get("por_onda", 1)), _nome_de("especies", str(a.get("especie", ""))) if str(a.get("quem_vem", "pessoas")) == "bichos" else _nome_de("profissoes", str(a.get("profissao", "")))]
		"dimensao": return "levar à dimensão %s" % (a.get("dimensao", "") if str(a.get("dimensao", "")) != "" else "principal")
		"portal": return "abrir portal para %s" % (a.get("para", "") if str(a.get("para", "")) != "" else "o mundo principal")
		"cena": return "cena de %d s%s" % [int(a.get("segundos", 4)), (": \"%s\"" % a["texto"]) if str(a.get("texto", "")) != "" else ""]
		"se": return "se %s" % descrever_condicoes(a.get("condicoes", {}))
		"chance": return "com %d%% de chance" % int(float(a.get("valor", 0.5)) * 100)
		"repetir": return "repetir %d vezes" % int(a.get("vezes", 1))
		"escolha": return "perguntar \"%s\" (%s)" % [a.get("pergunta", ""), ", ".join(a.get("opcoes", []))]
	return str(a.get("tipo", ""))


func _nome_pessoa(id: String) -> String:
	var h := Registro.obter("habitantes", id)
	if not h.is_empty():
		return str((h.get("ficha", {}) as Dictionary).get("nome", id))
	return id if id != "" else "?"


func descrever_condicao(it: Dictionary) -> String:
	if it.has("itens"):
		return "(" + descrever_condicoes(it) + ")"
	var t := ""
	match str(it.get("tipo", "")):
		"variavel": t = "%s %s %s" % [it.get("nome", ""), it.get("comp", ">="), str(it.get("valor", 0))]
		"hora_entre": t = "entre %dh e %dh" % [int(it.get("de", 0)), int(it.get("ate", 24))]
		"clima": t = "o tempo for %s" % it.get("clima", "")
		"estacao": t = "for a estação %d" % int(it.get("estacao", 0))
		"tem_item": t = "o jogador tiver %d %s" % [int(it.get("qtd", 1)), _nome_de("itens", str(it.get("item", "")))]
		"ouro": t = "o ouro %s %d" % [it.get("comp", ">="), int(it.get("valor", 0))]
		"nivel": t = "o nível %s %d" % [it.get("comp", ">="), int(it.get("valor", 0))]
		"reputacao": t = "a reputação em %s %s %d" % [_nome_de("reinos", str(it.get("reino", ""))), it.get("comp", ">="), int(it.get("valor", 0))]
		"missao": t = "a missão %s estiver %s" % [_nome_de("missoes", str(it.get("missao", ""))), it.get("estado", "")]
		"sabe_magia": t = "o jogador souber %s" % _nome_de("magias", str(it.get("magia", "")))
		"esfera": t = "o jogador for de %s" % it.get("esfera", "")
		"vivo": t = "%s estiver vivo" % _nome_pessoa(str(it.get("pessoa", "")))
		"perto": t = "o jogador estiver a menos de %d m do ponto" % int(it.get("raio", 10))
		"chance": t = "a sorte ajudar (%d%%)" % int(float(it.get("valor", 0.5)) * 100)
		"dia_min": t = "já for o dia %d" % int(it.get("dia", 0))
		_: t = str(it.get("tipo", ""))
	return ("não " + t) if bool(it.get("nao", false)) else t


func descrever_condicoes(c: Variant) -> String:
	if not c is Dictionary or ((c as Dictionary).get("itens", []) as Array).is_empty():
		return "sempre"
	var g: Dictionary = c
	var partes: Array = (g["itens"] as Array).map(func(it: Dictionary) -> String: return descrever_condicao(it))
	return (" ou " if str(g.get("op", "E")) == "OU" else " e ").join(partes)


## Resumo legível do evento inteiro (aparece no topo do editor).
func resumo(ev: Dictionary) -> String:
	var g: Dictionary = ev.get("quando", {})
	var gat := str(g.get("gatilho", ""))
	var quando := str(GATILHOS.get(gat, [gat])[0]).to_lower()
	match gat:
		"hora": quando = "às %dh" % int(g.get("hora", 0))
		"dia": quando = "no dia %d às %dh" % [int(g.get("dia", 0)), int(g.get("hora", 0))]
		"recorrente": quando = "a cada %d dias às %dh" % [int(g.get("a_cada", 1)), int(g.get("hora", 0))]
		"clima": quando = "quando o tempo virar %s" % g.get("clima", "")
		"aleatorio": quando = "ao acaso (%d%% por hora)" % int(float(g.get("chance", 0.1)) * 100)
		"evento": quando = "quando acontecer \"%s\"" % g.get("nome", "")
		"entrar_area": quando = "ao entrar"
		"sair_area": quando = "ao sair"
	var onde: Dictionary = ev.get("onde", {})
	var lugar := ""
	match str(onde.get("tipo", "qualquer")):
		"regiao": lugar = " em %s" % _nome_de("regioes", str(onde.get("regiao", "")))
		"area": lugar = " num raio de %d m" % int(onde.get("raio", 10))
	var q: Dictionary = ev.get("quem", {})
	var quem: String = {"jogador": "o jogador", "qualquer": "qualquer um", "pessoas": "qualquer pessoa", "pessoa": _nome_pessoa(str(q.get("valor", ""))),
		"profissao": "um(a) %s" % _nome_de("profissoes", str(q.get("valor", ""))), "especie": "um(a) %s" % _nome_de("especies", str(q.get("valor", ""))),
		"reino": "alguém de %s" % _nome_de("reinos", str(q.get("valor", "")))}.get(str(q.get("tipo", "jogador")), "o jogador")
	var conds := descrever_condicoes(ev.get("condicoes", {}))
	var acoes: Array = (ev.get("acoes", []) as Array).map(func(a: Dictionary) -> String: return descrever_acao(a))
	var dep: Dictionary = ev.get("depois", {})
	var t := "Quando: %s%s (%s)." % [quando, lugar, quem]
	if conds != "sempre":
		t += " Se %s." % conds
	t += " Então: %s." % (", ".join(acoes) if not acoes.is_empty() else "nada ainda")
	t += " %s." % ESCOPOS.get(str(dep.get("escopo", "uma_vez")), "")
	if float(dep.get("cooldown", 0)) > 0:
		t += " Espera %d min entre uma vez e outra." % int(dep["cooldown"])
	return t


# ---------------------------------------------------------------- validação

## Erros (impedem) e avisos (só alertam) de um evento.
func validar(ev: Dictionary) -> Dictionary:
	var erros: Array = []
	var avisos: Array = []
	var g: Dictionary = ev.get("quando", {})
	var gat := str(g.get("gatilho", ""))
	if not GATILHOS.has(gat):
		erros.append("Falta dizer quando acontece.")
	var onde: Dictionary = ev.get("onde", {})
	if gat in ["entrar_area", "sair_area"] and str(onde.get("tipo", "qualquer")) == "qualquer":
		erros.append("Entrar/sair de área precisa de uma região ou área.")
	if str(onde.get("tipo", "")) == "regiao" and not Registro.existe("regioes", str(onde.get("regiao", ""))):
		erros.append("A região escolhida não existe.")
	if (ev.get("acoes", []) as Array).is_empty():
		avisos.append("Não faz nada ainda.")
	_validar_acoes(ev, ev.get("acoes", []), erros, avisos)
	if str((ev.get("depois", {}) as Dictionary).get("escopo", "uma_vez")) == "sempre" and gat in ["variavel", "entrar_area"] and float((ev.get("depois", {}) as Dictionary).get("cooldown", 0)) <= 0:
		avisos.append("Toda vez e sem intervalo: pode repetir muito.")
	return {"erros": erros, "avisos": avisos}


func _validar_acoes(ev: Dictionary, acoes: Array, erros: Array, avisos: Array) -> void:
	for a: Dictionary in acoes:
		var tipo := str(a.get("tipo", ""))
		if not ACOES.has(tipo):
			erros.append("Ação desconhecida: %s" % tipo)
			continue
		var refs := {"item": "itens", "magia": "magias", "missao": "missoes", "evento": "eventos", "especie": "especies", "prefab": "prefabs", "construcao": "construcoes", "reino": "reinos"}
		for k: String in refs:
			var nome_k: String = {"item": "o item", "magia": "a magia", "missao": "a missão", "evento": "o evento", "especie": "a espécie", "prefab": "o prefab",
				"construcao": "a construção", "reino": "o reino"}.get(k, k)
			if a.has(k) and str(a[k]) != "" and not Registro.existe(refs[k], str(a[k])):
				erros.append("%s: não existe %s \"%s\"." % [ACOES[tipo][0], nome_k, a[k]])
			elif a.has(k) and str(a[k]) == "" and k in ["item", "missao", "evento", "especie", "prefab", "construcao", "magia"]:
				erros.append("%s: falta escolher %s." % [ACOES[tipo][0], nome_k])
		if tipo in ["disparar", "agendar"] and str(a.get("evento", "")) == str(ev.get("id", "")) and tipo == "disparar":
			avisos.append("O evento dispara ele mesmo: só para porque há limite de profundidade.")
		if tipo == "missao" and Registro.existe("missoes", str(a.get("missao", ""))):
			var mm := Registro.obter("missoes", str(a["missao"]))
			if (mm.get("objetivos", []) as Array).is_empty() and (mm.get("resolucoes", []) as Array).is_empty():
				erros.append("A missão %s não tem como terminar (sem objetivos)." % mm.get("titulo", a["missao"]))
		for sub: String in ["acoes", "senao"]:
			if a.has(sub):
				_validar_acoes(ev, a[sub], erros, avisos)
		for ramo: Variant in a.get("ramos", []):
			_validar_acoes(ev, ramo, erros, avisos)


## Roda no modo de teste: descreve o que faria, sem mexer no mundo.
func testar(id: String, forcar_condicoes := false, ctx_extra := {}) -> Array:
	var ev := Registro.obter("eventos", id)
	if ev.is_empty():
		return []
	var antes := log.size()
	var ctx := {"teste": true, "sujeito": "jogador", "vars": variaveis.duplicate(true), "forcar": forcar_condicoes}
	for k: String in ctx_extra:
		ctx[k] = ctx_extra[k]
	var ok := _avaliar_e_rodar(ev, ctx)
	if not ok and not forcar_condicoes:
		_registrar(ev, ctx, "", "(teste) não rodaria agora: %s" % ("condições falsas" if not condicoes_ok(ev.get("condicoes", {}), ctx, ctx["vars"]) else "veja acima"), false)
	return log.slice(antes)



# ---------------------------------------------------------------- invasões em ondas

## Começa uma invasão (não duplica: a mesma invasão do mesmo evento continua).
func comecar_invasao(ev: Dictionary, a: Dictionary, ctx: Dictionary) -> String:
	var id := "inv_%s_%d" % [str(ev.get("id", "")), int(ctx.get("correlacao", 0))]
	if invasoes.has(id):
		return id
	var c := _onde(a, ctx)
	invasoes[id] = {"evento": str(ev.get("id", "")), "def": a.duplicate(true), "onda": 0, "total": clampi(int(a.get("ondas", 1)), 1, 20),
		"centro": [c.x, c.y, c.z], "raio": float(a.get("raio", 20.0)), "prox": Relogio.minutos, "sem_defesa": 0, "nascidos": []}
	Cronica.registrar("invasao", "Uma invasão começou.", [], mundo().nome_lugar(c) if mundo() else "", "regiao", {"posicao": c})
	return id


func _vivo_id(id: String) -> bool:
	var p := MarcasPessoa.achar_pessoa(id)
	if p:
		return p.viva()
	var m := mundo()
	if m and m.populacao and m.populacao.registros.has(id):
		return str(m.populacao.registros[id].get("estado", "")) != "morto"
	if m and m.fauna and m.fauna.registros.has(id):
		return str(m.fauna.registros[id].get("estado", "")) != "morto"
	return false


func _invasoes() -> void:
	for id: String in invasoes.keys():
		var inv: Dictionary = invasoes[id]
		var ev := Registro.obter("eventos", str(inv.get("evento", "")))
		var a: Dictionary = inv["def"]
		var vivos: Array = (inv["nascidos"] as Array).filter(func(x: String) -> bool: return _vivo_id(x))
		var c := _vec(inv["centro"])
		# derrota: o jogador morreu ou não sobrou quem defenda
		var j := jogador()
		var defesa := 0
		for n: Node in get_tree().get_nodes_in_group("pessoas"):
			var p := n as Pessoa
			if p.viva() and not p.eh_bicho() and str(p.ficha.get("invasor", "")) == "" and p.global_position.distance_to(c) < float(inv["raio"]) * 3.0 \
					and (p.eh_jogador or str(p.ficha.get("profissao", "")) in ["guarda", "soldado", "aventureiro"]):
				defesa += 1
		inv["sem_defesa"] = int(inv["sem_defesa"]) + 1 if defesa == 0 and not vivos.is_empty() else 0
		if (j != null and not j.viva()) or int(inv["sem_defesa"]) >= 12:
			_fim_invasao(id, false, ev)
			continue
		# retirada: na última onda, quando 70% caiu, o resto foge
		if int(inv["onda"]) >= int(inv["total"]) and not vivos.is_empty() and float(vivos.size()) <= float((inv["nascidos"] as Array).size()) * 0.3 and int(a.get("por_onda", 1)) > 1:
			for vid: String in vivos:
				var pv := MarcasPessoa.achar_pessoa(vid)
				if pv:
					pv.ficha["hostis"] = []
					var mt := pv.get_node_or_null("Mente") as Mente
					if mt and j:
						mt.perigo = j
						mt.comecar("fugir", "retirada")
			_fim_invasao(id, true, ev, "recuaram")
			continue
		if not vivos.is_empty():
			continue
		if int(inv["onda"]) >= int(inv["total"]):
			_fim_invasao(id, true, ev)
			continue
		if Relogio.minutos < float(inv["prox"]):
			continue
		_onda(id, inv, ev)
		inv["prox"] = Relogio.minutos + float(a.get("intervalo", 5.0))


func _onda(id: String, inv: Dictionary, ev: Dictionary) -> void:
	var m := mundo()
	if m == null:
		return
	var a: Dictionary = inv["def"]
	inv["onda"] = int(inv["onda"]) + 1
	var n := clampi(int(a.get("por_onda", 1)), 1, 30)
	var c := _vec(inv["centro"])
	var ang := randf() * TAU
	var de := c + Vector3(cos(ang), 0, sin(ang)) * float(inv["raio"]) * 1.6
	var jid := _id_jogador()
	for i in n:
		var uid := "%s_o%d_%d" % [id, int(inv["onda"]), i]
		if (inv["nascidos"] as Array).has(uid):
			continue
		var p := de + Vector3(randf_range(-3, 3), 0, randf_range(-3, 3))
		p.y = m.altura(p.x, p.z) + 0.1
		if str(a.get("quem_vem", "pessoas")) == "bichos" and m.fauna and Registro.existe("especies", str(a.get("especie", ""))):
			var rng := RandomNumberGenerator.new()
			rng.seed = hash(uid)
			var fb := Bicho.nova_ficha(str(a["especie"]), rng, {"grupo": id})
			fb["id"] = uid
			fb["hostis"] = ["jogador", jid, "viajantes"]
			fb["invasor"] = id
			fb["lar"] = [c.x, c.y, c.z]
			m.fauna.soltar(fb, p)
		elif m.populacao:
			var op := {"idade": randf_range(20.0, 40.0), "profissao": str(a.get("profissao", "soldado"))}
			var cult := str(a.get("cultura", ""))
			if cult != "":
				op["esfera"] = str(Registro.obter("culturas", cult).get("esfera_id", ""))
			var f := GeradorPessoas.gerar(hash(uid), op)
			f["id"] = uid
			f["hostis"] = ["jogador", jid, "viajantes"]
			f["grupo"] = id
			f["invasor"] = id
			f["acampamento"] = [c.x, c.y, c.z]
			f["casa"] = {}
			f["posicao"] = [p.x, p.y, p.z]
			m.populacao.registros[uid] = f
			m.populacao._t = 0.0
		(inv["nascidos"] as Array).append(uid)
	_avisar("Onda %d de %d!" % [int(inv["onda"]), int(inv["total"])])
	_registrar(ev, {"correlacao": 0}, "ondas", "onda %d de %d com %d" % [int(inv["onda"]), int(inv["total"]), n], true)


func _fim_invasao(id: String, venceu: bool, ev: Dictionary, como := "") -> void:
	var inv: Dictionary = invasoes[id]
	invasoes.erase(id)
	var a: Dictionary = inv["def"]
	var texto := ("A invasão foi rechaçada%s." % (" (os que sobraram %s)" % como if como != "" else "")) if venceu else "A invasão venceu a defesa."
	_avisar(texto)
	var c := _vec(inv["centro"])
	Cronica.registrar("invasao", texto, [], mundo().nome_lugar(c) if mundo() else "", "regiao", {"posicao": c})
	_registrar(ev, {"correlacao": 0}, "ondas", texto, venceu)
	Barramento.emitir("invasao_fim", {"id": id, "venceu": venceu, "posicao": c})
	var seguinte := str(a.get("evento_vitoria" if venceu else "evento_derrota", ""))
	if seguinte != "" and Registro.existe("eventos", seguinte):
		enfileirar(Registro.obter("eventos", seguinte), {"sujeito": _id_jogador(), "posicao": c, "forcar": true})


# ---------------------------------------------------------------- diretor de acontecimentos

## Uma vez por hora do mundo: escolhe (pelo peso) um encontro que vale aqui,
## agora, respeitando o intervalo de cada um e o limite do dia.
func diretor() -> String:
	var j := jogador()
	var m := mundo()
	if j == null or m == null:
		return ""
	if Relogio.dia() != _dia_encontros:
		_dia_encontros = Relogio.dia()
		_encontros_hoje.clear()
	var pos := j.global_position
	var bioma := str(m.dados.bioma_em(pos.x, pos.z).get("id", "")) if m.dados else ""
	var clima := str(m.clima.tipo) if m.clima else ""
	var cands: Array = []
	var soma := 0.0
	# com a sorte repetível, a mesma hora do mesmo dia dá o mesmo encontro
	var rs := Sorte.rng("encontro:%d:%d" % [Relogio.dia(), Relogio.hora_int()])
	for e: Dictionary in Registro.todos("encontros"):
		if not bool(e.get("ativo", true)) or not Registro.existe("eventos", str(e.get("evento", ""))):
			continue
		var onde: Dictionary = e.get("onde", {})
		if str(onde.get("tipo", "qualquer")) == "bioma":
			if bioma != str(onde.get("bioma", "")):
				continue
		elif not lugar_ok(onde, pos):
			continue
		var hs: Array = e.get("hora", [0, 24])
		if not _condicao({"tipo": "hora_entre", "de": hs[0], "ate": hs[1]}, {}, {}):
			continue
		if int(e.get("estacao", -1)) >= 0 and Relogio.estacao() != int(e["estacao"]):
			continue
		if str(e.get("clima", "")) != "" and clima != str(e["clima"]):
			continue
		var eid := str(e["id"])
		if Relogio.minutos - float(_ultimo_encontro.get(eid, -1e9)) < float(e.get("intervalo_h", 24.0)) * 60.0:
			continue
		if int(_encontros_hoje.get(eid, 0)) >= int(e.get("max_por_dia", 1)):
			continue
		if rs.randf() > float(e.get("chance", 0.25)):
			continue
		cands.append(e)
		soma += maxf(0.01, float(e.get("peso", 1.0)))
	if cands.is_empty():
		return ""
	var sorte := rs.randf() * soma
	var escolhido: Dictionary = cands[0]
	for e2: Dictionary in cands:
		sorte -= maxf(0.01, float(e2.get("peso", 1.0)))
		if sorte <= 0.0:
			escolhido = e2
			break
	var eid2 := str(escolhido["id"])
	_ultimo_encontro[eid2] = Relogio.minutos
	_encontros_hoje[eid2] = int(_encontros_hoje.get(eid2, 0)) + 1
	var ang := rs.randf() * TAU
	var onde_ev := pos + Vector3(cos(ang), 0, sin(ang)) * float(escolhido.get("distancia", 25.0))
	onde_ev.y = m.altura(onde_ev.x, onde_ev.z)
	# cada vez é uma vez (os viajantes de hoje não são os de ontem)
	disparar(str(escolhido["evento"]), {"sujeito": _id_jogador(), "posicao": onde_ev, "forcar": true, "encontro": eid2, "correlacao": 500000 + Relogio.dia() * 24 + Relogio.hora_int()})
	return eid2
