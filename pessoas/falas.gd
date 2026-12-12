class_name Falas
extends RefCounted
## Escolhe falas do banco de 2.100 (Registro "falas"): pela cultura de
## origem da pessoa (não pelo lugar onde está), pela voz (Criança, Adulto,
## Idoso, Soldado, Comerciante), pelo contexto da situação e pelo que ela
## sabe de verdade. Os requisitos de cada fala viram verificações; sem
## conhecimento a fala some (nunca inventa). Sorteio pelo peso, preferindo as
## falas autorais, sem repetir (180 s de jogo por pessoa e as últimas do mundo).

const RECENTES_MUNDO := 40

static var _por_chave := {}       # "SOL|Adulto|social" -> [falas]
static var _versao := -1
static var _ultimas: Array = []


static func _indexar() -> void:
	var todas := Registro.todos("falas")
	if _versao == todas.size() and not _por_chave.is_empty():
		return
	_por_chave.clear()
	for f: Dictionary in todas:
		var k := "%s|%s|%s" % [f.get("reino", ""), f.get("perfil", ""), f.get("contexto", "")]
		if not _por_chave.has(k):
			_por_chave[k] = []
		(_por_chave[k] as Array).append(f)
	_versao = todas.size()


## Voz da pessoa: faixa de idade, ou a profissão quando ela fala como soldado/comerciante.
static func perfil(f: Dictionary) -> String:
	var anos := Idade.anos(f)
	if anos < 13.0:
		return "Criança"
	if anos >= 60.0:
		return "Idoso"
	var prof := Registro.obter("profissoes", str(f.get("profissao", ""))) if Registro.existe("profissoes", str(f.get("profissao", ""))) else {}
	var v := str(prof.get("perfil_fala", "Adulto"))
	return v if v in ["Soldado", "Comerciante"] else "Adulto"


static func cultura(f: Dictionary) -> String:
	var c := str(f.get("cultura", ""))
	if c == "" or not Registro.existe("culturas", c):
		var cd := GeradorPessoas.cultura_da_esfera(str(f.get("esfera", "")))
		c = str(cd.get("id", "SOL"))
	return c


## A pessoa sabe/tem o que a fala precisa? `ctx`: {com (id de quem ouve), perigo (bool)}
static func pode(fala: Dictionary, f: Dictionary, ctx: Dictionary) -> bool:
	var com := str(ctx.get("com", ""))
	var mem: Array = f.get("memoria", [])
	var prof := Registro.obter("profissoes", str(f.get("profissao", ""))) if Registro.existe("profissoes", str(f.get("profissao", ""))) else {}
	for req: String in fala.get("requisitos", []):
		match req:
			"estado_atual_compativel":
				if bool(ctx.get("perigo", false)) and str(fala.get("contexto", "")) != "perigo":
					return false
			"se_alerta_imediato_exigir_perigo_confirmado":
				var recente := mem.any(func(m: Dictionary) -> bool: return str(m.get("tipo", "")) in ["atacado", "morte", "destruicao"] and Relogio.dia() - int(m.get("dia", -99)) <= 2)
				if not recente and not bool(ctx.get("perigo", false)):
					return false
			"relacao_pessoal_compativel":
				if Relacoes.afinidade_f(f, com) < 15.0:
					return false
			"familiaridade_e_relacao_compativeis":
				if not (f.get("relacoes", {}) as Dictionary).has(com) or Relacoes.afinidade_f(f, com) < 5.0:
					return false
			"biografia_ou_memoria_compativel":
				if Idade.anos(f) < 16.0 and mem.is_empty():
					return false
			"conhecimento_da_magia_ou_marca_mencionada":
				if (f.get("magias", []) as Array).is_empty():
					return false
			"oferta_ou_servico_compativel", "dialogo_comercial_ou_assunto_economico":
				if str(prof.get("perfil_fala", "")) != "Comerciante" and str(f.get("profissao", "")) not in ["comerciante", "taverneiro", "ferreiro", "artesao"]:
					return false
			"evento_de_dano_ou_reconstrucao_conhecido", "regiao_e_alvo_da_fala_compativeis", "verificar_evento_quando_fato_real":
				if not mem.any(func(m: Dictionary) -> bool: return str(m.get("tipo", "")) in ["destruicao", "cratera", "cataclismo"]):
					return false
	return true


## Uma fala para esta pessoa num contexto (ou em vários, o primeiro que tiver).
## Devolve {} se nada serve (melhor calar do que inventar).
static func escolher(f: Dictionary, contextos: Array, ctx := {}, rng: RandomNumberGenerator = null) -> Dictionary:
	_indexar()
	if rng == null:
		rng = RandomNumberGenerator.new()
		rng.randomize()
	var c := cultura(f)
	var v := perfil(f)
	var recentes: Dictionary = f.get("falas_recentes", {})
	var agora := Relogio.minutos
	for contexto: String in contextos:
		var lista: Array = _por_chave.get("%s|%s|%s" % [c, v, contexto], [])
		var boas: Array = []
		var pesos: Array = []
		var soma := 0.0
		for fala: Dictionary in lista:
			var id := str(fala["id"])
			if recentes.has(id) and agora - float(recentes[id]) < 3.0:
				continue
			if _ultimas.has(id):
				continue
			if not pode(fala, f, ctx):
				continue
			var p := float(fala.get("peso", 1.0)) * (1.5 if str(fala.get("origem", "")) == "fala_local_autoral" else 1.0)
			boas.append(fala)
			pesos.append(p)
			soma += p
		if boas.is_empty():
			continue
		var r := rng.randf() * soma
		var escolhida: Dictionary = boas[boas.size() - 1]
		for i in boas.size():
			r -= float(pesos[i])
			if r <= 0.0:
				escolhida = boas[i]
				break
		recentes[str(escolhida["id"])] = agora
		# limpa o histórico velho
		for k: String in recentes.keys():
			if agora - float(recentes[k]) > 60.0:
				recentes.erase(k)
		f["falas_recentes"] = recentes
		_ultimas.append(str(escolhida["id"]))
		if _ultimas.size() > RECENTES_MUNDO:
			_ultimas.pop_front()
		return escolhida
	return {}


## Notícia que a pessoa conhece de verdade (da memória), com "ouvi dizer" se for boato.
static func noticia(f: Dictionary, rng: RandomNumberGenerator) -> String:
	var lista: Array = (f.get("memoria", []) as Array).filter(func(m: Dictionary) -> bool: return str(m.get("texto", "")) != "")
	if lista.is_empty():
		return ""
	lista.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a.get("dia", 0)) > int(b.get("dia", 0)))
	var m: Dictionary = lista[rng.randi() % mini(3, lista.size())]
	var texto := str(m["texto"])
	var local := str(m.get("local", ""))
	var onde := (" Foi em %s." % local) if local != "" and local != "Lugar sem nome" and not texto.contains(local) else ""
	if bool(m.get("viu", false)):
		return "Eu vi com estes olhos: %s%s" % [texto, onde]
	return "Ouvi dizer que %s%s (é boato)" % [texto.substr(0, 1).to_lower() + texto.substr(1), onde]
