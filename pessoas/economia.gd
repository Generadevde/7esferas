class_name Economia
extends RefCounted
## Preços e serviços (I-17 a I-19).
## Preço = preço-base × fator regional × fator de oferta × fator de reputação,
## arredondado uma vez e com limites. Todos os fatores começam em 1:
## - regional: "preco_regional" do reino (editável) e a taxa de comércio;
## - oferta: só quando o reino liga "oferta_demanda" (comida cara quando falta,
##   estoque baixo encarece um pouco);
## - reputação: afinidade com quem vende e reputação no reino.
## Vender para a loja paga a "revenda" do modelo (45% de base).


static func reino_de(vendedor: Dictionary, onde: Vector3) -> Dictionary:
	if Sociedade.atual == null:
		return {}
	var id := Sociedade.atual.reino_em(onde) if onde != Vector3.INF else ""
	if id == "":
		id = str(vendedor.get("reino", ""))
	return Sociedade.atual.reinos.get(id, {})


static func fatores(id: String, vendedor: Dictionary, comprador_id: String, comprador: Dictionary, onde := Vector3.INF) -> Dictionary:
	var r := reino_de(vendedor, onde)
	var regional := float(r.get("preco_regional", 1.0)) * (1.0 + float(r.get("taxa_comercio", 0.0)))
	var oferta := 1.0
	if bool(r.get("oferta_demanda", false)):
		var item := Inventario.item(id)
		if str(item.get("tipo", "")) == "consumivel" and (item.get("consumivel", {}) as Dictionary).has("fome"):
			var por_pessoa := float(r.get("comida", 4000.0)) / maxf(float(r.get("populacao", 6000.0)), 1.0)
			oferta = clampf(1.0 + (0.6 - por_pessoa) * 0.8, 0.8, 1.6)
		for par: Array in Loja.modelo(vendedor).get("estoque", []):
			if str(par[0]) == id and int(par[1]) > 0:
				var rel := float(Inventario.quantos(vendedor, id)) / float(par[1])
				oferta *= clampf(1.15 - rel * 0.15, 0.9, 1.15)
	var af := Relacoes.afinidade_f(vendedor, comprador_id) if comprador_id != "" else 0.0
	var rep := float((comprador.get("reputacao", {}) as Dictionary).get(str(r.get("id", "")), 0.0))
	var reputacao := clampf(1.0 - clampf(af, -50.0, 80.0) / 400.0 - clampf(rep, -100.0, 100.0) / 1000.0, 0.7, 1.3)
	return {"regional": regional, "oferta": oferta, "reputacao": reputacao}


## Quanto custa comprar (vendendo=false) ou quanto a loja paga (vendendo=true).
static func preco(id: String, vendedor: Dictionary, comprador_id: String, comprador: Dictionary, vendendo: bool, onde := Vector3.INF) -> int:
	var base := float(Inventario.item(id).get("valor", 1))
	var f := fatores(id, vendedor, comprador_id, comprador, onde)
	var v := base * float(f["regional"]) * float(f["oferta"])
	if vendendo:
		var rev := float(Loja.modelo(vendedor).get("revenda", 0.45))
		v *= rev * (2.0 - float(f["reputacao"]))
		return clampi(int(roundf(v)), 0, int(ceil(base)))
	v *= float(f["reputacao"])
	return clampi(int(roundf(v)), 1, int(ceil(base * 3.0)))


# ---------------------------------------------------------------- serviços

## Serviços que esta pessoa presta (do modelo da loja e da profissão).
static func servicos_de(f: Dictionary) -> Array:
	var ids: Array = (Loja.modelo(f).get("servicos", []) as Array).duplicate()
	var prof := str(f.get("profissao", ""))
	for s: Dictionary in Registro.todos("servicos"):
		if (s.get("prestadores", []) as Array).has(prof) and not ids.has(str(s["id"])):
			ids.append(str(s["id"]))
	# mestre de esfera ensina as funções dela
	if bool(f.get("mestre", false)) and not ids.has("aprender_magia"):
		ids.append("aprender_magia")
	return ids.filter(func(id: String) -> bool: return Registro.existe("servicos", id))


static func preco_servico(sid: String, prestador: Dictionary, cliente_id: String, cliente: Dictionary, extra := 0.0, onde := Vector3.INF) -> int:
	var s := Registro.obter("servicos", sid)
	var f := fatores("", prestador, cliente_id, cliente, onde)
	var v := (float(s.get("preco", 10)) + extra) * float(f["regional"]) * float(f["reputacao"])
	# o mestre ensina o próprio discípulo mais barato
	if str(s.get("acao", "")) == "ensinar" and Discipulos.mestre_de(cliente) != "" and Discipulos.mestre_de(cliente) == str(prestador.get("id", "-")):
		v *= float(Discipulos.regras()["desconto_discipulo"])
	return maxi(1, int(roundf(v)))


## O que o serviço faria agora (sem cobrar): {pode, motivo, extra, alvo}.
static func avaliar(sid: String, prestador: Pessoa, cliente: Pessoa, opcao := "") -> Dictionary:
	var s := Registro.obter("servicos", sid)
	match str(s.get("acao", "")):
		"ensinar_receita":
			# as receitas "por NPC" da estação do ofício dele que o cliente não sabe
			var ests: Array = Registro.obter("profissoes", str(prestador.ficha.get("profissao", ""))).get("estacoes", [])
			var ops: Array = []
			for rc: Dictionary in Registro.todos("receitas"):
				if str(rc.get("aprender", "")) in ["npc", "experimentar"] and ests.has(str(rc.get("estacao", ""))) and not Craft.conhece(cliente.ficha, rc):
					ops.append(str(rc["id"]))
			if ops.is_empty():
				return {"pode": false, "motivo": "Não tem receita nova para ensinar."}
			var al := opcao if ops.has(opcao) else str(ops[0])
			return {"pode": true, "alvo": al, "opcoes": ops, "extra": 20.0}
		"ensinar":
			var esf := str(cliente.ficha.get("esfera", ""))
			var opcoes: Array = []
			for mid: String in prestador.ficha.get("magias", []):
				var md := Registro.obter("magias", mid)
				if str(md.get("esfera", "")) == esf and not cliente.conjurador.conhece(mid):
					opcoes.append(mid)
			if opcoes.is_empty():
				return {"pode": false, "motivo": "Não sabe nada da sua esfera que você ainda não saiba."}
			var alvo := opcao if opcoes.has(opcao) else str(opcoes[0])
			var md2 := Magias.normalizar(Registro.obter("magias", alvo))
			return {"pode": true, "alvo": alvo, "opcoes": opcoes, "extra": float(md2.get("custo", 10)) * 3.0}
		"trocar_moedas":
			var reino := Sociedade.atual.reino_em(prestador.global_position) if Sociedade.atual else ""
			if reino == "":
				reino = str(prestador.ficha.get("reino", ""))
			var mt := Moedas.do_reino(reino)
			if mt.is_empty():
				return {"pode": false, "motivo": "Aqui só se usa ouro."}
			return {"pode": true, "moeda": mt, "nome": str(mt.get("nome", mt["id"])), "modo": opcao if opcao != "" else "comprar"}
		"contratar":
			if prestador.ficha.has("companheiro_de"):
				return {"pode": false, "motivo": "Já está acompanhando alguém."}
			if Companheiros.de(cliente).size() >= Companheiros.MAX:
				return {"pode": false, "motivo": "Você já tem %d companheiros." % Companheiros.MAX}
			if Relacoes.hostil(prestador, cliente):
				return {"pode": false, "motivo": "Não trabalha para você."}
		"treinar_bicho":
			var b := _bicho_do(cliente)
			if b == null:
				return {"pode": false, "motivo": "Traga o seu bicho (ele precisa estar seguindo você)."}
			if int(b.ficha.get("treinos", 0)) >= 5:
				return {"pode": false, "motivo": "%s já aprendeu tudo o que dava." % b.ficha.get("nome", "")}
			return {"pode": true, "alvo": b}
		"dar_bicho":
			if not Registro.existe("especies", str(s.get("especie", ""))):
				return {"pode": false, "motivo": "Não tem esse bicho."}
		"viajar":
			if opcao == "":
				return {"pode": false, "motivo": "Escolha o destino."}
			var reg := Registro.obter("regioes", opcao)
			if reg.is_empty():
				return {"pode": false, "motivo": "Lugar desconhecido."}
			var c := _centro(reg)
			return {"pode": true, "alvo": c, "extra": c.distance_to(cliente.global_position) / 40.0}
		"curar":
			if cliente.atributos.vida >= cliente.atributos.valor("vida_max") and not cliente.estados.tem("veneno"):
				return {"pode": false, "motivo": "Você não precisa."}
		"consertar":
			var gs := Equipamento.gastos(cliente.ficha)
			if gs.is_empty():
				return {"pode": false, "motivo": "Nada seu está gasto."}
			var custo := 0.0
			for g: Dictionary in gs:
				custo += float((g["custo"] as Dictionary).get("ouro", 1))
			return {"pode": true, "alvo": gs, "extra": custo}
	return {"pode": true}


## Cobra e faz. Devolve o texto do que aconteceu.
static func contratar_servico(sid: String, prestador: Pessoa, cliente: Pessoa, opcao := "") -> String:
	var s := Registro.obter("servicos", sid)
	var av := avaliar(sid, prestador, cliente, opcao)
	if not bool(av.get("pode", false)):
		return str(av.get("motivo", "Não dá."))
	var preco_v := preco_servico(sid, prestador.ficha, Relacoes._id_de(cliente), cliente.ficha, float(av.get("extra", 0.0)), prestador.global_position)
	var reino := Sociedade.atual.reino_em(prestador.global_position) if Sociedade.atual else str(prestador.ficha.get("reino", ""))
	if reino == "":
		reino = str(prestador.ficha.get("reino", ""))
	var m := Moedas.do_reino(reino)
	var pode_pagar := Inventario.ouro(cliente.ficha) >= preco_v if m.is_empty() else (Moedas.saldo(cliente.ficha, str(m["id"])) >= Moedas.em_moeda(preco_v, m) or Inventario.ouro(cliente.ficha) >= int(ceil(preco_v * (1.0 + float(m.get("taxa", 0.1))))))
	if preco_v > 0 and not pode_pagar:
		return "Custa %s; você não tem." % Moedas.texto(preco_v, reino)
	var feito := _fazer(s, av, prestador, cliente)
	if feito.begins_with("!"):
		return feito.substr(1)
	if preco_v > 0:
		Moedas.pagar(cliente.ficha, prestador.ficha, preco_v, reino)
	Relacoes.mudar_afinidade(prestador, cliente, 1.0)
	Barramento.emitir("servico", {"servico": sid, "origem": cliente.ficha.get("id", ""), "alvo": prestador.ficha.get("id", ""), "preco": preco_v})
	return feito


static func _fazer(s: Dictionary, av: Dictionary, prestador: Pessoa, cliente: Pessoa) -> String:
	var a := cliente.atributos
	match str(s.get("acao", "")):
		"descansar":
			var h := Relogio.hora()
			var horas := (24.0 - h + 6.0) if h >= 18.0 else (6.0 - h if h < 6.0 else 8.0)
			Relogio.minutos += horas * 60.0
			a.vida = a.valor("vida_max")
			a.estamina = a.valor("estamina_max")
			cliente.ficha["fome"] = maxf(float(cliente.ficha.get("fome", 50.0)), 70.0)
			return "Dormiu %d horas. Vida e estamina cheias." % int(roundf(horas))
		"curar":
			a.vida = a.valor("vida_max")
			if cliente.estados:
				for e: String in ["veneno", "queimadura", "sangramento", "medo", "confuso"]:
					if cliente.estados.tem(e):
						cliente.estados.tirar(e)
			return "Curado."
		"consertar":
			var n := 0
			for g: Dictionary in Equipamento.gastos(cliente.ficha):
				Equipamento.consertar(cliente, g, false)
				n += 1
			Relogio.minutos += 20.0 * n
			return "%s consertou %d peça%s." % [prestador.ficha.get("nome", ""), n, "" if n == 1 else "s"]
		"treinar":
			var minutos := float(s.get("minutos", 60))
			Relogio.minutos += minutos
			Evolucao.treinar(cliente, "forca", 4.0)
			Evolucao.treinar(cliente, "agilidade", 4.0)
			Evolucao.ganhar_xp(cliente, 20.0, "treino")
			return "Treinou %d minutos com %s." % [int(minutos), prestador.ficha.get("nome", "")]
		"trocar_moedas":
			var mt: Dictionary = av["moeda"]
			if str(av.get("modo", "comprar")) == "vender":
				return Moedas.trocar(cliente.ficha, str(mt["id"]), Moedas.saldo(cliente.ficha, str(mt["id"])))
			return Moedas.trocar(cliente.ficha, str(mt["id"]), -10)
		"ensinar_receita":
			var rid := str(av["alvo"])
			if not Craft.aprender(cliente, rid, "npc"):
				return "!Já sabia."
			return "Aprendeu a receita: %s." % Registro.obter("receitas", rid).get("nome", rid)
		"ensinar":
			var mid := str(av["alvo"])
			if not cliente.conjurador.aprender(mid):
				return "!Não deu para aprender."
			return "Aprendeu %s." % Registro.obter("magias", mid).get("nome", mid)
		"contratar":
			prestador.ficha["contratado_ate"] = Relogio.dia() + int(s.get("dias", 1))
			prestador.ficha["companheiro_de"] = str(cliente.ficha.get("id", ""))
			var m := prestador.get_node_or_null("Mente") as Mente
			if m:
				m.lider = cliente
				m.comecar("seguir", "contratado")
			return "%s vai com você até amanhã." % prestador.ficha.get("nome", "")
		"viajar":
			var c: Vector3 = av["alvo"]
			var dist := c.distance_to(cliente.global_position)
			Relogio.minutos += dist / 3.0
			var pos := c + Vector3(2.0, 0, 2.0)
			if cliente.mundo:
				pos.y = cliente.mundo.altura(pos.x, pos.z) + 0.2
			cliente.global_position = pos
			for comp: Pessoa in Companheiros.de(cliente):
				comp.global_position = pos + Vector3(randf_range(-2, 2), 0, randf_range(-2, 2))
			return "Chegou depois de %d horas de estrada." % int(ceil(dist / 3.0 / 60.0))
		"treinar_bicho":
			var b: Bicho = av["alvo"]
			b.atributos.base["velocidade"] = float(b.atributos.base.get("velocidade", 10.0)) + 3.0
			b.atributos.base["vida_max"] = float(b.atributos.base.get("vida_max", 100.0)) + 10.0
			b.atributos.base["estamina_max"] = float(b.atributos.base.get("estamina_max", 100.0)) + 15.0
			b.atributos._mudou()
			b.ficha["treinos"] = int(b.ficha.get("treinos", 0)) + 1
			b.ficha["atributos_base"] = b.atributos.base.duplicate()
			return "%s ficou mais forte (%d de 5)." % [b.ficha.get("nome", ""), int(b.ficha["treinos"])]
		"dar_bicho":
			var m2 := cliente.mundo
			if m2 == null or m2.fauna == null:
				return "!Não tem como trazer o bicho aqui."
			var rng := RandomNumberGenerator.new()
			rng.randomize()
			var id := str(cliente.ficha.get("id", ""))
			var f := Bicho.nova_ficha(str(s["especie"]), rng, {"dom": {"estado": "domesticado", "confianca": 9, "dono": id, "conhecidos": [id]}, "ordem": "seguir"})
			var p := cliente.global_position + cliente.frente() * 2.0
			p.y = m2.altura(p.x, p.z) + 0.1
			m2.fauna.soltar(f, p)
			return "%s agora é seu." % f.get("nome", "")
	return "Feito."


static func _bicho_do(p: Pessoa) -> Bicho:
	var id := str(p.ficha.get("id", ""))
	for n: Node in p.get_tree().get_nodes_in_group("bichos"):
		var b := n as Bicho
		if b.viva() and b.dono_id() == id and b.global_position.distance_to(p.global_position) < 15.0:
			return b
	return null


static func _centro(reg: Dictionary) -> Vector3:
	var area: Array = reg.get("area", [])
	var c := Vector2.ZERO
	for v: Variant in area:
		c += Vector2(float(v[0]), float(v[1]))
	if area.is_empty():
		return Vector3.ZERO
	c /= area.size()
	return Vector3(c.x, 0, c.y)


## Lugares para onde dá para viajar (povoados com nome, menos onde já está).
static func destinos(cliente: Pessoa) -> Array:
	var r: Array = []
	for reg: Dictionary in Registro.todos("regioes"):
		if str(reg.get("tipo", "")) != "povoado" and str(reg.get("reino", "")) == "":
			continue
		var c := _centro(reg)
		if c.distance_to(cliente.global_position) < 150.0:
			continue
		r.append(reg)
	return r


## Contratos que venceram: a escolta volta para a vida dela.
static func fim_dos_contratos(arvore: SceneTree) -> void:
	for n: Node in arvore.get_nodes_in_group("pessoas"):
		var p := n as Pessoa
		if p.ficha.has("contratado_ate") and Relogio.dia() >= int(p.ficha["contratado_ate"]):
			p.ficha.erase("contratado_ate")
			Companheiros.dispensar(p)
