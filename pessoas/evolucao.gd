class_name Evolucao
extends RefCounted
## Evolução de uma pessoa (jogador e NPC iguais): experiência e nível, e o
## treino pelo uso (lutar, treinar e meditar fazem os atributos subirem).

## Quanto cada nível soma aos atributos de base.
const POR_NIVEL := {
	"vida_max": 8.0, "energia_max": 6.0, "estamina_max": 4.0, "forca": 0.8, "agilidade": 0.8,
	"resistencia": 0.8, "defesa": 0.5, "precisao": 0.5, "velocidade": 0.3, "percepcao": 0.5,
	"fluxo": 0.8, "forca_funcional": 0.8, "dominio": 0.25,
}
const NIVEL_MAX := 200


static func xp_para(nivel: int) -> int:
	return int(100.0 * pow(float(nivel), 1.5))


static func ganhar_xp(p: Pessoa, q: float, motivo := "") -> void:
	if q <= 0.0 or not p.viva():
		return
	var f := p.ficha
	f["xp"] = float(f.get("xp", 0.0)) + q
	var subiu := false
	while int(f.get("nivel", 1)) < NIVEL_MAX and float(f["xp"]) >= xp_para(int(f.get("nivel", 1))):
		f["xp"] = float(f["xp"]) - xp_para(int(f["nivel"]))
		f["nivel"] = int(f["nivel"]) + 1
		for k: String in POR_NIVEL:
			p.atributos.base[k] = float(p.atributos.base.get(k, 0.0)) + float(POR_NIVEL[k])
		subiu = true
	if subiu:
		p.atributos._mudou()
		p.atributos.encher()
		Sons.tocar_3d("nivel", p.global_position + Vector3(0, 1.5, 0))
		Barramento.emitir("subiu_nivel", {"alvo": f.get("id", ""), "nivel": f["nivel"], "motivo": motivo, "posicao": p.global_position})
		p.subiu_nivel.emit(p, int(f["nivel"]))


## Treino pelo uso: acumula e, ao passar do limiar, o atributo de base sobe um pouco.
## Quanto maior o atributo, mais treino precisa (retorno decrescente).
static func treinar(p: Pessoa, atributo: String, q: float) -> void:
	if q <= 0.0 or not p.viva():
		return
	var f := p.ficha
	if not f.has("treino"):
		f["treino"] = {}
	var tr: Dictionary = f["treino"]
	tr[atributo] = float(tr.get(atributo, 0.0)) + q
	var base := float(p.atributos.base.get(atributo, 10.0))
	var limiar := 12.0 * (1.0 + base / 12.0)
	if atributo.ends_with("_max"):
		limiar = 12.0 * (1.0 + base / 100.0)
	if float(tr[atributo]) >= limiar:
		tr[atributo] = float(tr[atributo]) - limiar
		var passo := 1.0 if atributo.ends_with("_max") else 0.2
		p.atributos.base[atributo] = base + passo
		p.atributos._mudou()
		Barramento.emitir("treinou", {"alvo": f.get("id", ""), "atributo": atributo, "valor": base + passo})


## Recompensa por derrotar alguém (depende da diferença de nível).
static func xp_derrota(vencedor: Pessoa, derrotado: Pessoa) -> float:
	return xp_derrota_niveis(int(vencedor.ficha.get("nivel", 1)), int(derrotado.ficha.get("nivel", 1)))


static func xp_derrota_niveis(nivel_vencedor: int, nivel_derrotado: int) -> float:
	var nv := float(nivel_vencedor)
	var nd := float(nivel_derrotado)
	return 25.0 * nd * clampf(1.0 + (nd - nv) * 0.15, 0.2, 3.0)
