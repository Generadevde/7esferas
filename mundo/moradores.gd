class_name Moradores
extends RefCounted
## Gera moradores para uma construção: cada cama dorme quantos ela cabe (cama
## de casal: o casal; beliche: dois filhos; cama de solteiro: um adulto, às
## vezes um avô ou um filho já crescido); profissão pelo que a casa tem
## (forja → ferreiro, altar → sacerdote…) ou pelo que existe perto. Tudo vai para o
## Registro "habitantes" (o editor de pessoas edita cada um depois).

const OFICIO_DA_FUNCAO := {"fabricar": "ferreiro", "trabalhar": "artesao", "cozinhar": "taverneiro", "rezar": "sacerdote",
	"treinar": "soldado", "sino": "guarda", "beber": "lavrador"}


static func gerar_para(c: Construcao, cultura_id: String, semente: int) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = semente
	var cultura := Registro.obter("culturas", cultura_id) if Registro.existe("culturas", cultura_id) else {}
	var esfera := str(cultura.get("esfera_id", ""))
	var camas := c.pontos("dormir")
	if camas.is_empty():
		return []
	# ofício: o que esta construção tem; se não tiver, algo comum
	var oficio := ""
	var trabalho := {}
	var pref := Registro.obter("prefabs", str(c.def.get("prefab", ""))) if Registro.existe("prefabs", str(c.def.get("prefab", ""))) else {}
	# casa é casa: a lareira dela não faz de ninguém taverneiro
	var de_trabalho := str(pref.get("categoria", "")) not in ["casa", ""]
	for f: String in (OFICIO_DA_FUNCAO if de_trabalho else {}):
		var pts := c.pontos(f)
		if not pts.is_empty():
			oficio = OFICIO_DA_FUNCAO[f]
			trabalho = {"c": str(c.def["id"]), "i": int(pts[0]["peca"])}
			break
	var r: Array = []
	var familia: Array = []
	# um lugar por pessoa: casal primeiro, depois os adultos, os filhos por último
	var lugares: Array = []
	for cm: Dictionary in camas:
		var mid := str(c.peca(int(cm["peca"])).modulo.get("id", "cama")) if c.peca(int(cm["peca"])) else "cama"
		var ordem := 0 if mid == "cama_casal" else (2 if mid == "beliche" else 1)
		for vez in maxi(1, int(cm.get("capacidade", 1))):
			lugares.append([ordem, cm, mid])
	lugares.sort_custom(func(a: Array, b: Array) -> bool: return int(a[0]) < int(b[0]))
	var so_um := lugares.size() == 1
	var tem_casal := lugares.any(func(x: Array) -> bool: return str(x[2]) == "cama_casal")
	var sexo_casal := "Male" if rng.randf() < 0.5 else "Female"
	for k in lugares.size():
		var cama: Dictionary = lugares[k][1]
		var tipo: String = lugares[k][2]
		var adulto := tipo != "beliche" or so_um
		var idade := rng.randf_range(22.0, 58.0)
		if tipo == "beliche":
			idade = rng.randf_range(5.0, 15.0) if rng.randf() < 0.8 else rng.randf_range(16.0, 21.0)
			adulto = idade >= 16.0
		elif tipo == "cama" and tem_casal:
			# o terceiro adulto da casa: avô, avó, ou um filho crescido
			idade = rng.randf_range(62.0, 80.0) if rng.randf() < 0.5 else rng.randf_range(17.0, 26.0)
		elif k == 0 and rng.randf() < 0.12:
			idade = rng.randf_range(62.0, 78.0)
		var oficios := ["lavrador", "lavrador", "comerciante", "artesao", "ferreiro", "taverneiro", "guarda", "soldado", "sacerdote", "aventureiro", "sem_oficio"]
		var prof: String = oficio if (adulto and k == 0 and oficio != "") else (str(oficios[rng.randi() % oficios.size()]) if adulto else "sem_oficio")
		var sexo := "Male" if rng.randf() < 0.5 else "Female"
		if tipo == "cama_casal":
			sexo = sexo_casal if k % 2 == 0 else ("Female" if sexo_casal == "Male" else "Male")
		var f := GeradorPessoas.gerar(rng.randi(), {"esfera": esfera, "idade": idade, "profissao": prof, "sexo": sexo})
		f.erase("idade")
		var id := Registro.novo_id("habitantes", str(f["nome"]))
		while r.any(func(x: Dictionary) -> bool: return str(x["id"]) == id):
			id = id + "_%d" % rng.randi_range(2, 99)
		var pos: Vector3 = cama["posicao"]
		var d := {"id": id, "ficha": f, "casa": {"c": str(c.def["id"]), "i": int(cama["peca"])}, "pos": [pos.x, pos.y, pos.z]}
		if prof == oficio and not trabalho.is_empty():
			d["trabalho"] = trabalho
		d["cama_tipo"] = tipo
		r.append(d)
		familia.append(id)
	# a mesma casa é uma família
	for d2: Dictionary in r:
		for outro: String in familia:
			if outro != str(d2["id"]):
				Relacoes.ligar(d2["ficha"], outro, "familia")
				Relacoes.mudar_afinidade_f(d2["ficha"], outro, 45.0)
	# os dois da cama de casal são casal; quem dorme no beliche é filho deles
	var casal: Array = r.filter(func(x: Dictionary) -> bool: return str(x["cama_tipo"]) == "cama_casal")
	if casal.size() >= 2:
		var a: Dictionary = casal[0]["ficha"]
		var b: Dictionary = casal[1]["ficha"]
		a["id"] = str(casal[0]["id"])
		b["id"] = str(casal[1]["id"])
		a["conjuge"] = b["id"]
		b["conjuge"] = a["id"]
		Relacoes.mudar_afinidade_f(a, str(b["id"]), 30.0)
		Relacoes.mudar_afinidade_f(b, str(a["id"]), 30.0)
		for d3: Dictionary in r:
			if str(d3["cama_tipo"]) == "beliche":
				d3["ficha"]["pais"] = [str(casal[0]["id"]), str(casal[1]["id"])]
				for pf: Dictionary in [a, b]:
					var fs: Array = pf.get("filhos", [])
					fs.append(str(d3["id"]))
					pf["filhos"] = fs
	for d4: Dictionary in r:
		d4.erase("cama_tipo")
	return r


## Liga quem não tem trabalho a uma estação da profissão por perto.
static func achar_trabalho(m: Mundo, d: Dictionary) -> void:
	if d.has("trabalho"):
		return
	var prof := Registro.obter("profissoes", str((d["ficha"] as Dictionary).get("profissao", ""))) if Registro.existe("profissoes", str((d["ficha"] as Dictionary).get("profissao", ""))) else {}
	var est: Array = prof.get("estacoes", [])
	var p: Array = d.get("pos", [0, 0, 0])
	var aqui := Vector3(float(p[0]), float(p[1]), float(p[2]))
	var melhor := {}
	var md := 160.0
	for n: Node in m.construcoes.get_children():
		var c := n as Construcao
		for f: String in est:
			for pt: Dictionary in c.pontos(f):
				var dd := (pt["posicao"] as Vector3).distance_to(aqui)
				if dd < md:
					md = dd
					melhor = {"c": str(c.def["id"]), "i": int(pt["peca"])}
	if not melhor.is_empty():
		d["trabalho"] = melhor
