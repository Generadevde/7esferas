class_name NomesLugar
extends RefCounted
## Gerador de nomes de lugar pela cultura (PLANO_100, parte 15). Junta
## sílabas dos nomes de exemplo da cultura (os do documento dele: Aurel,
## Lia, Elian, Sora…), então cada reino tem o seu som. Não usa palavras
## inventadas fora disso; o nome pode ser trocado no editor de mundo.

const VOGAIS := "aeiouáéíóúâêôãõày"
## Palavras comuns do português que o gerador pode formar por acaso: ficam de fora.
const PALAVRAS := ["zero", "dona", "dono", "nana", "lula", "lulas", "raro", "rara", "mera", "mero", "aura", "sola", "sono",
	"tara", "taro", "nora", "rato", "rata", "mala", "mola", "bola", "tora", "toro", "sala", "rede", "rena", "lira", "mina",
	"sina", "tina", "dama", "lama", "cama", "cana", "sela", "vela", "vila", "lia", "teia", "ateu", "rei", "lei", "ira",
	"bina", "dora", "lume", "sora", "ana", "elia", "coral", "moral", "rural", "anel", "mel", "aval", "orar", "amar"]
static var _re: RegEx


static func silabas(nome: String) -> Array:
	if _re == null:
		_re = RegEx.new()
		_re.compile("[^%s]*[%s]+(?:[^%s](?![%s]))?" % [VOGAIS, VOGAIS, VOGAIS, VOGAIS])
	var r: Array = []
	for m: RegExMatch in _re.search_all(nome.to_lower()):
		r.append(m.get_string())
	return r


static func gerar(cultura: String, rng: RandomNumberGenerator, usados := {}) -> String:
	var fonte: Array = []
	for c: Dictionary in Registro.todos("culturas"):
		if str(c.get("id", "")) == cultura:
			fonte = c.get("nomes", [])
	if fonte.is_empty():
		var cd := Registro.obter("culturas", cultura)
		fonte = cd.get("nomes", [])
	if fonte.is_empty():
		fonte = ["Aurel", "Lia"]
	var inicios: Array = []
	var meios: Array = []
	var fins: Array = []
	for n: Variant in fonte:
		var s := silabas(str(n))
		if s.is_empty():
			continue
		inicios.append(s[0])
		for k in range(1, s.size() - 1):
			meios.append(s[k])
		if s.size() > 1:
			fins.append(s[s.size() - 1])
	if fins.is_empty():
		fins = inicios.duplicate()
	var proibidos := {}
	for n2: Variant in fonte:
		proibidos[str(n2).to_lower()] = true
	for tentativa in 60:
		var t: String = inicios[rng.randi() % inicios.size()]
		if not meios.is_empty() and rng.randf() < 0.35:
			t += str(meios[rng.randi() % meios.size()])
		t += str(fins[rng.randi() % fins.size()])
		if tentativa > 30:
			t += str(fins[rng.randi() % fins.size()])
		if t.length() < 4 or t.length() > 11 or proibidos.has(t) or PALAVRAS.has(t) or _tres_iguais(t):
			continue
		var nome := t.substr(0, 1).to_upper() + t.substr(1)
		if usados.has(nome):
			continue
		return nome
	return "%s %d" % [str(fonte[0]), usados.size() + 1]


static func _tres_iguais(t: String) -> bool:
	var seguidas := 0
	var vog := false
	for ch in t:
		var v := VOGAIS.contains(ch)
		if v == vog:
			seguidas += 1
		else:
			seguidas = 1
			vog = v
		if seguidas >= 3:
			return true
	for i in t.length() - 1:
		if t[i] == t[i + 1] and not VOGAIS.contains(t[i]):
			return true
	return false
