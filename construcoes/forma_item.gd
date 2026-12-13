class_name FormaItem
extends RefCounted
## Malha low poly de um item pela "forma" (espada, machado, frasco…), com as
## mesmas primitivas das construções. Serve para a mão, o chão e o ícone.

static var _cache := {}


static func partes(forma: String) -> Array:
	match forma:
		"espada":
			return [{"forma": "caixa", "tam": [0.06, 0.8, 0.012], "pos": [0, 0.55, 0], "mat": "ferro"}, {"forma": "caixa", "tam": [0.2, 0.03, 0.04], "pos": [0, 0.14, 0], "mat": "base"},
				{"forma": "caixa", "tam": [0.035, 0.14, 0.035], "pos": [0, 0.05, 0], "mat": "madeira_escura"}]
		"adaga":
			return [{"forma": "caixa", "tam": [0.045, 0.32, 0.01], "pos": [0, 0.3, 0], "mat": "base"}, {"forma": "caixa", "tam": [0.12, 0.025, 0.03], "pos": [0, 0.13, 0], "mat": "ferro"},
				{"forma": "caixa", "tam": [0.03, 0.11, 0.03], "pos": [0, 0.05, 0], "mat": "madeira_escura"}]
		"machado", "picareta":
			var lamina := {"forma": "caixa", "tam": [0.24, 0.16, 0.025], "pos": [0.1, 0.62, 0], "mat": "base"} if forma == "machado" else {"forma": "caixa", "tam": [0.42, 0.05, 0.04], "pos": [0, 0.64, 0], "mat": "base"}
			return [{"forma": "caixa", "tam": [0.035, 0.72, 0.035], "pos": [0, 0.33, 0], "mat": "madeira"}, lamina]
		"martelo":
			return [{"forma": "caixa", "tam": [0.04, 0.75, 0.04], "pos": [0, 0.35, 0], "mat": "madeira"}, {"forma": "caixa", "tam": [0.3, 0.16, 0.16], "pos": [0, 0.74, 0], "mat": "base"}]
		"lanca":
			return [{"forma": "caixa", "tam": [0.035, 1.6, 0.035], "pos": [0, 0.55, 0], "mat": "madeira"}, {"forma": "cunha", "tam": [0.06, 0.25, 0.02], "pos": [0, 1.35, 0], "mat": "base"}]
		"cajado":
			return [{"forma": "caixa", "tam": [0.045, 1.5, 0.045], "pos": [0, 0.5, 0], "mat": "base"}, {"forma": "caixa", "tam": [0.1, 0.1, 0.1], "pos": [0, 1.28, 0], "mat": "cristal", "rot": [45, 45, 0]}]
		"arco":
			return [{"forma": "caixa", "tam": [0.03, 1.1, 0.03], "pos": [0, 0.3, 0], "mat": "base"}, {"forma": "caixa", "tam": [0.006, 1.0, 0.006], "pos": [0, 0.3, -0.08], "mat": "tecido_claro"}]
		"escudo":
			return [{"forma": "cilindro", "raio": 0.32, "alt": 0.05, "pos": [0, 0, 0], "lados": 10, "mat": "base"}]
		"fruta":
			return [{"forma": "cilindro", "raio": 0.06, "alt": 0.11, "pos": [0, 0.055, 0], "lados": 7, "mat": "base"}, {"forma": "cunha", "tam": [0.04, 0.05, 0.008], "pos": [0.02, 0.13, 0], "mat": "madeira"}]
		"foice":
			return [{"forma": "caixa", "tam": [0.035, 1.4, 0.035], "pos": [0, 0.5, 0], "mat": "madeira"}, {"forma": "caixa", "tam": [0.5, 0.05, 0.012], "pos": [0.22, 1.17, 0], "mat": "base", "rot": [0, 0, -18]},
				{"forma": "cunha", "tam": [0.12, 0.08, 0.012], "pos": [0.48, 1.08, 0], "mat": "base", "rot": [0, 0, -60]}]
		"chicote":
			return [{"forma": "caixa", "tam": [0.035, 0.2, 0.035], "pos": [0, 0.07, 0], "mat": "madeira_escura"}, {"forma": "caixa", "tam": [0.014, 0.5, 0.014], "pos": [0, 0.42, 0], "mat": "base"},
				{"forma": "caixa", "tam": [0.01, 0.4, 0.01], "pos": [0.05, 0.85, 0], "mat": "base", "rot": [0, 0, -14]}]
		"garras":
			return [{"forma": "caixa", "tam": [0.1, 0.06, 0.08], "pos": [0, 0.03, 0], "mat": "base"}, {"forma": "cunha", "tam": [0.02, 0.2, 0.01], "pos": [-0.035, 0.15, 0], "mat": "ferro"},
				{"forma": "cunha", "tam": [0.02, 0.22, 0.01], "pos": [0, 0.16, 0], "mat": "ferro"}, {"forma": "cunha", "tam": [0.02, 0.2, 0.01], "pos": [0.035, 0.15, 0], "mat": "ferro"}]
		"besta":
			return [{"forma": "caixa", "tam": [0.05, 0.6, 0.06], "pos": [0, 0.2, 0], "mat": "madeira"}, {"forma": "caixa", "tam": [0.6, 0.04, 0.03], "pos": [0, 0.42, 0], "mat": "base"},
				{"forma": "caixa", "tam": [0.004, 0.004, 0.36], "pos": [0, 0.42, -0.02], "mat": "tecido_claro", "rot": [0, 90, 0]}]
		"faca":
			return [{"forma": "cunha", "tam": [0.04, 0.2, 0.008], "pos": [0, 0.17, 0], "mat": "ferro"}, {"forma": "caixa", "tam": [0.025, 0.09, 0.025], "pos": [0, 0.04, 0], "mat": "madeira_escura"}]
		"machadinha":
			return [{"forma": "caixa", "tam": [0.03, 0.42, 0.03], "pos": [0, 0.2, 0], "mat": "madeira"}, {"forma": "caixa", "tam": [0.15, 0.11, 0.02], "pos": [0.06, 0.37, 0], "mat": "base"}]
		"flecha", "virote":
			var comp := 0.75 if forma == "flecha" else 0.45
			return [{"forma": "caixa", "tam": [0.015, comp, 0.015], "pos": [0, comp * 0.5, 0], "mat": "madeira"}, {"forma": "cunha", "tam": [0.04, 0.07, 0.01], "pos": [0, comp + 0.03, 0], "mat": "ferro"},
				{"forma": "caixa", "tam": [0.04, 0.08, 0.004], "pos": [0, 0.06, 0], "mat": "tecido_claro"}]
		"frasco":
			return [{"forma": "cilindro", "raio": 0.07, "alt": 0.16, "pos": [0, 0, 0], "lados": 8, "mat": "base"}, {"forma": "caixa", "tam": [0.04, 0.06, 0.04], "pos": [0, 0.19, 0], "mat": "madeira"}]
		"pao":
			return [{"forma": "caixa", "tam": [0.22, 0.1, 0.12], "pos": [0, 0.05, 0], "mat": "base"}]
		"carne":
			return [{"forma": "caixa", "tam": [0.18, 0.08, 0.12], "pos": [0, 0.04, 0], "mat": "base", "rot": [0, 20, 0]}]
		"tora":
			return [{"forma": "cilindro", "raio": 0.12, "alt": 0.8, "pos": [0, 0, 0], "lados": 7, "mat": "base"}]
		"lingote":
			return [{"forma": "caixa", "tam": [0.2, 0.06, 0.08], "pos": [0, 0.03, 0], "mat": "base"}]
		"livro":
			return [{"forma": "caixa", "tam": [0.2, 0.05, 0.26], "pos": [0, 0.025, 0], "mat": "base"}]
		"chave":
			return [{"forma": "caixa", "tam": [0.025, 0.14, 0.01], "pos": [0, 0.07, 0], "mat": "base"}, {"forma": "caixa", "tam": [0.06, 0.06, 0.012], "pos": [0, 0.16, 0], "mat": "base"}]
		"anel":
			return [{"forma": "cilindro", "raio": 0.03, "alt": 0.012, "pos": [0, 0, 0], "lados": 8, "mat": "base"}]
		"ovo_comum":
			return [{"forma": "cilindro", "raio": 0.035, "alt": 0.08, "pos": [0, 0, 0], "lados": 6, "mat": "base"}]
		"pena":
			return [{"forma": "caixa", "tam": [0.04, 0.005, 0.2], "pos": [0, 0.003, 0], "mat": "base", "rot": [0, 25, 0]}]
		"sela":
			return [{"forma": "caixa", "tam": [0.4, 0.08, 0.5], "pos": [0, 0.04, 0], "mat": "base"}, {"forma": "caixa", "tam": [0.3, 0.1, 0.08], "pos": [0, 0.12, 0.2], "mat": "base"},
				{"forma": "caixa", "tam": [0.03, 0.3, 0.06], "pos": [0.22, -0.1, 0], "mat": "base"}, {"forma": "caixa", "tam": [0.03, 0.3, 0.06], "pos": [-0.22, -0.1, 0], "mat": "base"}]
		"ovo":
			return [{"forma": "cilindro", "raio": 0.08, "alt": 0.2, "pos": [0, 0, 0], "lados": 6, "mat": "cristal"}]
		"gema":
			return [{"forma": "caixa", "tam": [0.06, 0.06, 0.06], "pos": [0, 0.04, 0], "mat": "base", "rot": [45, 45, 0]}]
		"runa":
			return [{"forma": "caixa", "tam": [0.09, 0.025, 0.07], "pos": [0, 0.012, 0], "mat": "base"}, {"forma": "caixa", "tam": [0.05, 0.006, 0.01], "pos": [0, 0.027, 0], "mat": "tecido_claro"}]
		"elmo":
			return [{"forma": "cilindro", "raio": 0.13, "alt": 0.16, "pos": [0, 0, 0], "lados": 8, "mat": "base"}, {"forma": "caixa", "tam": [0.03, 0.08, 0.02], "pos": [0, 0.04, 0.13], "mat": "base"}]
		"luvas":
			return [{"forma": "caixa", "tam": [0.09, 0.05, 0.16], "pos": [-0.07, 0.025, 0], "mat": "base"}, {"forma": "caixa", "tam": [0.09, 0.05, 0.16], "pos": [0.07, 0.025, 0], "mat": "base"}]
		"calca":
			return [{"forma": "caixa", "tam": [0.3, 0.1, 0.06], "pos": [0, 0.5, 0], "mat": "base"}, {"forma": "caixa", "tam": [0.13, 0.46, 0.06], "pos": [-0.08, 0.23, 0], "mat": "base", "rot": [0, 0, -3]},
				{"forma": "caixa", "tam": [0.13, 0.46, 0.06], "pos": [0.08, 0.23, 0], "mat": "base", "rot": [0, 0, 3]}]
		"cinto":
			return [{"forma": "caixa", "tam": [0.36, 0.02, 0.05], "pos": [0, 0.01, 0], "mat": "base"}, {"forma": "caixa", "tam": [0.05, 0.025, 0.06], "pos": [0, 0.013, 0], "mat": "ferro"}]
		"ombreira":
			return [{"forma": "cilindro", "raio": 0.1, "alt": 0.06, "pos": [-0.13, 0, 0], "lados": 7, "mat": "base"}, {"forma": "cilindro", "raio": 0.1, "alt": 0.06, "pos": [0.13, 0, 0], "lados": 7, "mat": "base"}]
		# 1.5: formas que faltavam (aparecem no chão e no ícone do inventário)
		"botas":
			return [{"forma": "caixa", "tam": [0.08, 0.2, 0.09], "pos": [-0.06, 0.1, 0], "mat": "base"}, {"forma": "caixa", "tam": [0.08, 0.06, 0.17], "pos": [-0.06, 0.03, 0.04], "mat": "base"},
				{"forma": "caixa", "tam": [0.08, 0.2, 0.09], "pos": [0.06, 0.1, 0], "mat": "base"}, {"forma": "caixa", "tam": [0.08, 0.06, 0.17], "pos": [0.06, 0.03, 0.04], "mat": "base"},
				{"forma": "caixa", "tam": [0.09, 0.025, 0.1], "pos": [-0.06, 0.2, 0], "mat": "madeira_escura"}, {"forma": "caixa", "tam": [0.09, 0.025, 0.1], "pos": [0.06, 0.2, 0], "mat": "madeira_escura"}]
		"manto":
			return [{"forma": "cunha", "tam": [0.5, 0.6, 0.03], "pos": [0, 0.3, 0], "mat": "base"}, {"forma": "caixa", "tam": [0.2, 0.05, 0.05], "pos": [0, 0.6, 0], "mat": "base"},
				{"forma": "caixa", "tam": [0.04, 0.04, 0.02], "pos": [0, 0.6, 0.03], "mat": "ferro"}]
		"armadura":
			return [{"forma": "caixa", "tam": [0.34, 0.38, 0.16], "pos": [0, 0.19, 0], "mat": "base"}, {"forma": "caixa", "tam": [0.12, 0.08, 0.18], "pos": [-0.2, 0.34, 0], "mat": "base"},
				{"forma": "caixa", "tam": [0.12, 0.08, 0.18], "pos": [0.2, 0.34, 0], "mat": "base"}, {"forma": "caixa", "tam": [0.3, 0.03, 0.17], "pos": [0, 0.06, 0], "mat": "madeira_escura"}]
		"capuz":
			return [{"forma": "cilindro", "raio": 0.12, "alt": 0.18, "pos": [0, 0, 0], "lados": 7, "mat": "base"}, {"forma": "cunha", "tam": [0.14, 0.1, 0.12], "pos": [0, 0.22, -0.03], "mat": "base"},
				{"forma": "caixa", "tam": [0.3, 0.04, 0.2], "pos": [0, 0.02, 0], "mat": "base"}]
		"pedra":
			return [{"forma": "caixa", "tam": [0.2, 0.13, 0.16], "pos": [0, 0.065, 0], "mat": "base", "rot": [8, 25, 12]}, {"forma": "caixa", "tam": [0.1, 0.08, 0.1], "pos": [0.07, 0.12, 0.02], "mat": "base", "rot": [20, 10, 30]}]
		"pano":
			return [{"forma": "caixa", "tam": [0.3, 0.025, 0.22], "pos": [0, 0.012, 0], "mat": "base"}, {"forma": "caixa", "tam": [0.28, 0.025, 0.2], "pos": [0.01, 0.04, 0.01], "mat": "base", "rot": [0, 6, 0]},
				{"forma": "caixa", "tam": [0.26, 0.025, 0.18], "pos": [-0.01, 0.068, 0], "mat": "base", "rot": [0, -5, 0]}]
		"feixe":
			return [{"forma": "cilindro", "raio": 0.025, "alt": 0.6, "pos": [-0.04, 0, 0], "lados": 5, "mat": "base"}, {"forma": "cilindro", "raio": 0.025, "alt": 0.62, "pos": [0.01, 0, 0.03], "lados": 5, "mat": "base"},
				{"forma": "cilindro", "raio": 0.025, "alt": 0.58, "pos": [0.04, 0, -0.02], "lados": 5, "mat": "base"}, {"forma": "caixa", "tam": [0.14, 0.03, 0.12], "pos": [0, 0.3, 0], "mat": "tecido_claro"}]
		"bolsa":
			return [{"forma": "caixa", "tam": [0.2, 0.16, 0.1], "pos": [0, 0.08, 0], "mat": "base"}, {"forma": "cunha", "tam": [0.2, 0.06, 0.1], "pos": [0, 0.17, 0.01], "mat": "base"},
				{"forma": "caixa", "tam": [0.03, 0.03, 0.02], "pos": [0, 0.13, 0.06], "mat": "ferro"}]
	return [{"forma": "caixa", "tam": [0.22, 0.18, 0.22], "pos": [0, 0.09, 0], "mat": "base"}]


static func malha(d: Dictionary) -> ArrayMesh:
	var chave := str(d.get("id", "")) + str(d.get("forma", "")) + str(d.get("cor", ""))
	if _cache.has(chave):
		return _cache[chave]
	# a cor do item vira um material provisório "base"
	var mat := "item_" + str(d.get("cor", "888888"))
	if not Registro.existe("materiais_construcao", mat):
		Registro._por("materiais_construcao", {"id": mat, "nome": "cor de item", "cor": str(d.get("cor", "888888")), "cor2": Color.html(str(d.get("cor", "888888"))).lightened(0.15).to_html(false), "interno": true}, "base")
	var m := FormaPeca.malha({"id": "item_" + str(d.get("id", "")), "partes": partes(str(d.get("forma", "")))}, mat)
	_cache[chave] = m
	return m
