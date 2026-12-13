class_name Renome
extends RefCounted
## Renome (quanto o nome circulou), reputação (como cada reino julga a
## pessoa) e poder (pontos de combate) são coisas separadas (documento de
## renome, R-02). O renome cresce com feitos relevantes e testemunhados; feito
## repetido à toa rende cada vez menos. Títulos (Registro "titulos") são
## conquistados por condições editáveis e não dão bônus de luta.

const FAIXAS := [[0, "Desconhecido"], [100, "Conhecido"], [500, "Respeitado"], [2000, "Notório"], [5000, "Renomado"],
	[10000, "Lendário"], [50000, "Mítico"], [100000, "Imortalizado"]]


static func faixa(valor: float) -> String:
	var r := "Desconhecido"
	for f: Array in FAIXAS:
		if valor >= float(f[0]):
			r = str(f[1])
	return r


## Ganha renome por um feito. O mesmo tipo de feito no mesmo dia rende menos.
static func ganhar(f: Dictionary, quanto: float, motivo: String) -> float:
	var hoje := Relogio.dia()
	var rep: Dictionary = f.get("feitos_hoje", {})
	if int(rep.get("dia", -1)) != hoje:
		rep = {"dia": hoje}
	var vezes := int(rep.get(motivo, 0))
	var ganho := quanto / (1.0 + vezes * 0.75)
	rep[motivo] = vezes + 1
	f["feitos_hoje"] = rep
	f["renome"] = snappedf(float(f.get("renome", 0.0)) + ganho, 0.1)
	return ganho


static func mudar_reputacao(f: Dictionary, reino: String, quanto: float) -> void:
	if reino == "":
		return
	var r: Dictionary = f.get("reputacao", {})
	r[reino] = snappedf(clampf(float(r.get(reino, 0.0)) + quanto, -1000.0, 1000.0), 0.1)
	f["reputacao"] = r


## Conta um feito para os títulos (duelos, funções raras…) e confere se ganhou algum.
static func feito(f: Dictionary, condicao: String, quanto := 1) -> Array:
	var fs: Dictionary = f.get("feitos", {})
	fs[condicao] = int(fs.get(condicao, 0)) + quanto
	f["feitos"] = fs
	return conferir_titulos(f)


static func conferir_titulos(f: Dictionary) -> Array:
	var novos: Array = []
	var fs: Dictionary = f.get("feitos", {})
	var ts: Array = f.get("titulos", [])
	for t: Dictionary in Registro.todos("titulos"):
		if ts.has(str(t["id"])):
			continue
		if int(fs.get(str(t.get("condicao", "")), 0)) >= int(t.get("valor", 1)):
			ts.append(str(t["id"]))
			novos.append(t)
			Cronica.registrar("titulo", "%s passou a ser chamado de %s." % [f.get("nome", ""), t.get("nome", "")], [str(f.get("id", ""))], "", str(t.get("alcance", "regiao")))
			Barramento.emitir("titulo", {"alvo": str(f.get("id", "")), "titulo": str(t["id"])})
	f["titulos"] = ts
	return novos


## Eventos do mundo que dão (ou tiram) nome.
static func ao_morrer(d: Dictionary) -> void:
	var quem := MarcasPessoa.achar_pessoa(str(d.get("origem", "")))
	if quem == null:
		return
	var nivel := float(d.get("nivel", 1))
	var meu := float(quem.ficha.get("nivel", 1))
	var vitima := MarcasPessoa.achar_pessoa(str(d.get("alvo", "")))
	var base := nivel * 8.0 + (float(vitima.ficha.get("renome", 0.0)) * 0.05 if vitima else 0.0)
	if nivel < meu - 3.0:
		base *= 0.2
	ganhar(quem.ficha, base, "vitoria")
	if nivel >= meu - 1.0:
		feito(quem.ficha, "duelos_sem_derrota")
	if vitima and not Relacoes.hostil(vitima, quem):
		mudar_reputacao(quem.ficha, str(vitima.ficha.get("reino", "")), -15.0)
	if vitima:
		# quem morreu perde a sequência
		var fs: Dictionary = vitima.ficha.get("feitos", {})
		fs["duelos_sem_derrota"] = 0
		vitima.ficha["feitos"] = fs


static func ao_descobrir(d: Dictionary) -> void:
	var quem := MarcasPessoa.achar_pessoa(str(d.get("alvo", "")))
	if quem == null:
		return
	var m := Registro.obter("magias", str(d.get("magia", ""))) if Registro.existe("magias", str(d.get("magia", ""))) else {}
	var rara := str(m.get("raridade", "")) in ["rara", "lendaria", "épica", "epica"]
	ganhar(quem.ficha, 500.0 if str(m.get("raridade", "")) == "lendaria" else 100.0, "descoberta")
	if rara:
		feito(quem.ficha, "funcoes_raras")
