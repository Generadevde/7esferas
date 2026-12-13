class_name Magias
extends RefCounted
## Ajuda para as definições de magia (dados/magias e as do projeto).
##
## Uma magia é uma lista de peças (Condensar, Lançar, Explodir, Feixe…). A
## ordem dos tipos das peças é a combinação secreta que se descobre meditando.
## Cada peça tem parâmetros (dados/pecas/pecas.json); o que faltar numa magia
## vem do padrão da peça. O executor (InstanciaMagia) é o mesmo para jogador
## e NPC.

## Escalas de poder (seção 24): até onde o domínio da pessoa pode levar a magia.
const ESCALAS := ["pessoal", "alvo", "area", "edificio", "vila", "cidade", "regiao", "reino", "continente", "planeta", "dimensional"]
const NOMES_ESCALAS := {"pessoal": "Pessoal", "alvo": "Alvo", "area": "Área", "edificio": "Edifício", "vila": "Vila", "cidade": "Cidade",
	"regiao": "Região", "reino": "Reino", "continente": "Continente", "planeta": "Planeta", "dimensional": "Dimensional"}
## Metros de raio por ponto de domínio em cada escala.
const FATOR_ESCALA := {"pessoal": 1.0, "alvo": 1.5, "area": 2.5, "edificio": 5.0, "vila": 25.0, "cidade": 80.0,
	"regiao": 300.0, "reino": 1000.0, "continente": 4000.0, "planeta": 1.0e9, "dimensional": 1.0e9}
const TIPOS := {"funcao": "Função", "marca": "Marca"}
const RARIDADES := {"comum": "Comum", "rara": "Rara", "lendaria": "Lendária"}
const APRENDER := {"ensinavel": "Pode ser ensinada", "meditacao": "Só meditando", "item": "Só pelo poder de um item"}
## Quantas mãos a magia ocupa (1.5): "" = pela regra das peças.
const MAOS := {"": "Pela regra das peças", "nenhuma": "Nenhuma mão", "uma": "Uma mão", "duas": "Duas mãos"}
## A regra (decisão do Claude, editável magia a magia): invocar, abrir portal,
## erguer torre ou colosso, mexer na gravidade ou no ambiente, feixe e poder
## global pedem as duas mãos; marcas, efeitos, tempo, anular, copiar e trocar
## de lugar não pedem nenhuma; o resto (lançar, condensar, explodir, onda,
## campo, barreira, orbitais…) pede uma.
const PECAS_DUAS_MAOS := ["invocar", "portal", "torre", "colosso", "gravidade", "ambiente", "feixe", "chao", "bolsao"]
const PECAS_SEM_MAOS := ["marcar", "efeito", "tempo", "esperar", "anular", "copiar", "trocar"]


## Quantas mãos a magia ocupa: 0, 1 ou 2.
static func maos(def: Dictionary) -> int:
	match str(def.get("maos", "")):
		"nenhuma":
			return 0
		"uma":
			return 1
		"duas":
			return 2
	if def.has("cataclismo"):
		return 2
	var tipos := pecas_da_senha(def)
	if tipos.is_empty():
		return 1
	for t: String in tipos:
		if t in PECAS_DUAS_MAOS:
			return 2
	for t: String in tipos:
		if not t in PECAS_SEM_MAOS:
			return 1
	return 0


static func nome_maos(n: int) -> String:
	return ["nenhuma mão", "uma mão", "duas mãos"][clampi(n, 0, 2)]


static func peca_def(tipo: String) -> Dictionary:
	return Registro.obter("pecas", tipo)


static func padrao_peca(tipo: String) -> Dictionary:
	var d := {"tipo": tipo}
	for prm: Dictionary in peca_def(tipo).get("params", []):
		d[prm["id"]] = prm["padrao"]
	return d


## Completa uma definição com os valores padrão (não muda o original).
static func normalizar(def: Dictionary) -> Dictionary:
	var d := def.duplicate(true)
	d["id"] = str(d.get("id", ""))
	d["nome"] = str(d.get("nome", "Magia sem nome"))
	d["esfera"] = str(d.get("esfera", "energia"))
	d["tipo"] = str(d.get("tipo", "funcao"))
	d["descricao"] = str(d.get("descricao", ""))
	d["raridade"] = str(d.get("raridade", "comum"))
	d["escala"] = str(d.get("escala", "area"))
	d["aprender"] = str(d.get("aprender", "ensinavel"))
	d["inicial"] = bool(d.get("inicial", false))
	d["custo"] = float(d.get("custo", 20.0))
	d["recarga"] = float(d.get("recarga", 3.0))
	d["cargas"] = maxi(1, int(d.get("cargas", 1)))
	var pecas: Array = []
	var i := 0
	for p: Dictionary in d.get("pecas", []):
		var tipo := str(p.get("tipo", ""))
		if peca_def(tipo).is_empty():
			continue
		var n := padrao_peca(tipo)
		for k: String in p:
			n[k] = p[k]
		if i == 0 and str(n.get("origem", "anterior")) == "anterior":
			n["origem"] = "mao"
		pecas.append(n)
		i += 1
	d["pecas"] = pecas
	return d


## A combinação secreta: os tipos das peças, na ordem.
# ---------------------------------------------------------------- senha da meditação
## Regra do criador: a ordem das peças é a senha. Como são 20 tipos de peça
## para mais de 200 magias, a senha é completada com selos (os símbolos das 7
## esferas) até ter de 4 a 6 passos, e cada senha é única dentro da esfera.
## A senha automática sai do ID da magia (sempre a mesma); o editor pode
## escolher outra ("senha" na magia), que vale enquanto começar pelas peças.
const SENHA_MIN := 4
const SENHA_MAX := 6
static var _senhas := {}
static var _versao_senhas := -1


static func pecas_da_senha(def: Dictionary) -> Array:
	return (def.get("pecas", []) as Array).map(func(p: Dictionary) -> String: return str(p.get("tipo", "")))


static func selos() -> Array:
	return Registro.todos("esferas").map(func(e: Dictionary) -> String: return "selo:" + str(e["id"]))


static func eh_selo(s: String) -> bool:
	return s.begins_with("selo:")


static func nome_simbolo(s: String) -> String:
	if eh_selo(s):
		return "Selo de %s" % Registro.obter("esferas", s.trim_prefix("selo:")).get("nome", s.trim_prefix("selo:"))
	return str(peca_def(s).get("nome", s))


static func icone_simbolo(s: String) -> String:
	return "◈" if eh_selo(s) else str(peca_def(s).get("icone", ""))


## A senha escolhida no editor vale se começar com as peças, na ordem.
static func senha_propria_valida(def: Dictionary) -> bool:
	var s: Array = def.get("senha", [])
	var pc := pecas_da_senha(def)
	if s.size() < pc.size() or s.size() > SENHA_MAX + 2:
		return false
	for i in pc.size():
		if str(s[i]) != str(pc[i]):
			return false
	return true


static func senha(def: Dictionary) -> Array:
	if senha_propria_valida(def) and not (def.get("senha", []) as Array).is_empty():
		return (def["senha"] as Array).duplicate()
	if _versao_senhas != Registro.versao:
		_calcular_senhas()
	var id := str(def.get("id", ""))
	if _senhas.has(id) and (_senhas[id] as Array).slice(0, pecas_da_senha(def).size()) == pecas_da_senha(def):
		return (_senhas[id] as Array).duplicate()
	return senha_automatica(def, {}, 0)


## Uma senha automática: as peças e depois selos sorteados pelo ID (tentativa k).
static func senha_automatica(def: Dictionary, usadas: Dictionary, k0 := 0) -> Array:
	var pc := pecas_da_senha(def)
	var sl := selos()
	if sl.is_empty():
		return pc
	var s: Array = pc
	for k in range(k0, k0 + 60):
		var rng := RandomNumberGenerator.new()
		rng.seed = hash(str(def.get("id", ""))) + k * 7919
		var alvo := maxi(pc.size() + 1, SENHA_MIN + rng.randi() % (SENHA_MAX - SENHA_MIN + 1))
		s = pc.duplicate()
		while s.size() < alvo:
			s.append(sl[rng.randi() % sl.size()])
		if not usadas.has(str(s)):
			return s
	return s


static func _calcular_senhas() -> void:
	_versao_senhas = Registro.versao
	_senhas.clear()
	var usadas := {}     # esfera -> {senha: id}
	var todas: Array = Registro.todos("magias").duplicate()
	todas.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return str(a["id"]) < str(b["id"]))
	for d: Dictionary in todas:
		var e := str(d.get("esfera", ""))
		if not usadas.has(e):
			usadas[e] = {}
		if senha_propria_valida(d) and not (d.get("senha", []) as Array).is_empty():
			usadas[e][str(d["senha"])] = str(d["id"])
	for d2: Dictionary in todas:
		if senha_propria_valida(d2) and not (d2.get("senha", []) as Array).is_empty():
			continue
		var e2 := str(d2.get("esfera", ""))
		var s := senha_automatica(d2, usadas[e2])
		_senhas[str(d2["id"])] = s
		usadas[e2][str(s)] = str(d2["id"])


## As senhas já usadas na esfera (menos a desta magia).
static func senhas_usadas(esfera: String, exceto_id: String) -> Dictionary:
	var u := {}
	for d: Dictionary in Registro.todos("magias"):
		if str(d.get("esfera", "")) == esfera and str(d["id"]) != exceto_id:
			u[str(senha(d))] = true
	return u


## Outras magias da mesma esfera com a mesma senha (o editor avisa).
static func senha_repetida(def: Dictionary) -> Array:
	var s := str(senha(def))
	var r: Array = []
	for d: Dictionary in Registro.todos("magias"):
		if str(d["id"]) != str(def.get("id", "")) and str(d.get("esfera", "")) == str(def.get("esfera", "")) and str(senha(d)) == s:
			r.append(str(d.get("nome", d["id"])))
	return r


static func texto_senha(def: Dictionary) -> String:
	var nomes: Array = []
	for t: String in senha(def):
		nomes.append(nome_simbolo(t))
	return " → ".join(nomes)


## Problemas que impedem a magia de funcionar (vazio = está boa).
static func validar(def: Dictionary) -> Array:
	var r: Array = []
	if str(def.get("nome", "")).strip_edges() == "":
		r.append("Falta o nome.")
	if Registro.obter("esferas", str(def.get("esfera", ""))).is_empty():
		r.append("Esfera desconhecida.")
	var pecas: Array = def.get("pecas", [])
	if pecas.is_empty():
		r.append("Precisa de pelo menos uma peça.")
	for p: Dictionary in pecas:
		if peca_def(str(p.get("tipo", ""))).is_empty():
			r.append("Peça desconhecida: %s." % p.get("tipo", ""))
	if not str(def.get("escala", "")) in ESCALAS:
		r.append("Escala desconhecida.")
	if not (def.get("senha", []) as Array).is_empty() and not senha_propria_valida(def):
		r.append("A senha escolhida não começa com as peças (mudaram?): vale a automática.")
	var rep := senha_repetida(def)
	if not rep.is_empty():
		r.append("A senha é igual à de %s (mesma esfera): na meditação só uma seria achada." % ", ".join(rep))
	return r


static func cor_esfera(def: Dictionary) -> Color:
	return Config.cor_esfera(str(def.get("esfera", "")))


## Cor de um parâmetro de peça: "esfera", "clara", "escura" ou um código.
static func cor(def: Dictionary, p: Dictionary, chave := "cor") -> Color:
	var v := str(p.get(chave, "esfera"))
	var base := cor_esfera(def)
	match v:
		"esfera", "":
			return base
		"clara":
			return base.lerp(Color(1.0, 0.92, 0.75), 0.55)
		"escura":
			return base.darkened(0.6)
	return Color.from_string(v, base)


## Alcance aproximado (para a IA escolher a magia certa e para a ficha).
static func alcance(def: Dictionary) -> float:
	var a := 2.0
	for p: Dictionary in def.get("pecas", []):
		match str(p.get("tipo")):
			"lancar", "feixe":
				a = maxf(a, float(p.get("alcance", 20)))
			"avancar":
				a = maxf(a, float(p.get("distancia", 8)))
			"orbitais":
				a = maxf(a, float(p.get("alcance_busca", 10)))
			"explodir", "onda", "campo":
				if str(p.get("origem", "")) in ["si", "chao", "peito"]:
					a = maxf(a, float(p.get("raio", 4)) * 0.8)
	return a


## Dano aproximado num alvo (sem estados), para a ficha e o balanceamento.
static func dano_estimado(def: Dictionary) -> float:
	var t := 0.0
	for p: Dictionary in def.get("pecas", []):
		match str(p.get("tipo")):
			"lancar":
				t += float(p.get("dano", 0)) * (1.0 if not bool(p.get("perfura", false)) else 1.0)
			"explodir", "onda":
				t += float(p.get("dano", 0))
			"feixe":
				t += float(p.get("dano", 0)) * float(p.get("duracao", 1))
			"campo":
				t += float(p.get("dano", 0)) * float(p.get("duracao", 1)) / maxf(0.1, float(p.get("intervalo", 1)))
			"orbitais":
				t += float(p.get("dano", 0)) * minf(float(p.get("quantidade", 1)), float(p.get("duracao", 1)) / maxf(0.1, float(p.get("intervalo", 1))))
			"corrente":
				t += float(p.get("dano", 0))
			"avancar":
				t += float(p.get("dano", 0))
	return t


## Quanto tempo a magia leva do começo até soltar o golpe principal.
static func tempo_conjurar(def: Dictionary) -> float:
	var t := 0.0
	for p: Dictionary in def.get("pecas", []):
		if str(p.get("tipo")) == "condensar":
			t += float(p.get("duracao", 1))
		else:
			break
	return t


## O que a magia faz, em uma linha (ficha, grimório).
static func resumo(def: Dictionary) -> String:
	var partes: Array = []
	partes.append("%s · %s" % [TIPOS.get(def.get("tipo", "funcao"), ""), NOMES_ESCALAS.get(def.get("escala", "area"), "")])
	partes.append("custo %d" % int(def.get("custo", 0)))
	partes.append("recarga %.1f s" % float(def.get("recarga", 0)))
	var d := dano_estimado(def)
	if d > 0:
		partes.append("dano ~%d" % int(d))
	partes.append("alcance %d m" % int(alcance(def)))
	return " · ".join(partes)


## Ícone da magia: a cor da esfera e o desenho da peça principal.
static func desenhar_icone(c: CanvasItem, r: Rect2, def: Dictionary) -> void:
	var cor_e := cor_esfera(def)
	var centro := r.get_center()
	var raio := minf(r.size.x, r.size.y) * 0.5
	c.draw_rect(r, cor_e.darkened(0.78))
	for k in 6:
		c.draw_circle(centro, raio * (0.95 - k * 0.12), Color(cor_e, 0.1 + k * 0.06))
	c.draw_circle(centro, raio * 0.3, cor_e.lightened(0.25))
	c.draw_circle(centro, raio * 0.16, Color(1, 1, 1, 0.9))
	var pecas: Array = def.get("pecas", [])
	var principal := ""
	for p: Dictionary in pecas:
		if str(p.get("tipo")) != "condensar":
			principal = str(p.get("tipo"))
	if principal == "" and not pecas.is_empty():
		principal = str(pecas[0].get("tipo"))
	var branco := Color(1, 1, 1, 0.85)
	match principal:
		"lancar":
			c.draw_line(centro + Vector2(-raio * 0.7, raio * 0.7), centro + Vector2(raio * 0.7, -raio * 0.7), branco, 2.5, true)
			c.draw_colored_polygon(PackedVector2Array([centro + Vector2(raio * 0.75, -raio * 0.75), centro + Vector2(raio * 0.3, -raio * 0.65), centro + Vector2(raio * 0.65, -raio * 0.3)]), branco)
		"explodir":
			for k in 8:
				var a := k * TAU / 8.0
				c.draw_line(centro + Vector2(cos(a), sin(a)) * raio * 0.4, centro + Vector2(cos(a), sin(a)) * raio * 0.8, branco, 2.0, true)
		"feixe":
			c.draw_line(centro + Vector2(-raio * 0.85, 0), centro + Vector2(raio * 0.85, 0), branco, 4.0, true)
			c.draw_line(centro + Vector2(-raio * 0.85, 0), centro + Vector2(raio * 0.85, 0), cor_e.lightened(0.6), 1.5, true)
		"onda", "campo":
			c.draw_arc(centro, raio * 0.55, 0, TAU, 32, branco, 2.0, true)
			c.draw_arc(centro, raio * 0.8, 0, TAU, 32, Color(branco, 0.5), 1.5, true)
		"barreira":
			c.draw_arc(centro + Vector2(0, raio * 0.3), raio * 0.7, PI, TAU, 24, branco, 3.0, true)
		"avancar":
			for k in 2:
				var x := -raio * 0.4 + k * raio * 0.4
				c.draw_polyline(PackedVector2Array([centro + Vector2(x, -raio * 0.4), centro + Vector2(x + raio * 0.35, 0), centro + Vector2(x, raio * 0.4)]), branco, 2.5, true)
		"orbitais":
			for k in 6:
				var a := k * TAU / 6.0
				c.draw_circle(centro + Vector2(cos(a), sin(a)) * raio * 0.65, raio * 0.1, branco)
		"corrente":
			c.draw_polyline(PackedVector2Array([centro + Vector2(-raio * 0.2, -raio * 0.8), centro + Vector2(-raio * 0.35, 0), centro + Vector2(raio * 0.25, -raio * 0.05), centro + Vector2(0, raio * 0.8)]), branco, 2.5, true)
		"efeito":
			c.draw_line(centro + Vector2(0, -raio * 0.55), centro + Vector2(0, raio * 0.55), branco, 3.0)
			c.draw_line(centro + Vector2(-raio * 0.55, 0), centro + Vector2(raio * 0.55, 0), branco, 3.0)
