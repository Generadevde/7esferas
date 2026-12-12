class_name Loja
extends RefCounted
## Estoque e ouro de quem vende, pela profissão. Repõe uma vez por dia do
## mundo (sem criar ouro do nada: o caixa só volta ao mínimo do ofício).

const ESTOQUE := {
	"ferreiro": [["machado", 1], ["picareta", 1], ["espada_ferro", 1], ["lingote_ferro", 5], ["bastao", 2]],
	"taverneiro": [["pao_rustico", 10], ["carne_assada", 6], ["elixir_lua", 2]],
	"comerciante": [["tecido", 5], ["couro", 4], ["antidoto_verde", 3], ["capuz", 1], ["roupa_couro", 1], ["pao_rustico", 5], ["trigo", 8]],
	"artesao": [["bastao", 2], ["roupa_couro", 1], ["tecido", 3]],
	"lavrador": [["trigo", 10], ["carne_crua", 3], ["palha", 6]],
}
const CAIXA := {"ferreiro": 220, "taverneiro": 140, "comerciante": 300, "artesao": 120, "lavrador": 60}


static func vende(f: Dictionary) -> bool:
	return ESTOQUE.has(str(f.get("profissao", "")))


static func preparar(p: Pessoa) -> void:
	var f := p.ficha
	var prof := str(f.get("profissao", ""))
	if not ESTOQUE.has(prof) or int(f.get("estoque_dia", -1)) == Relogio.dia():
		return
	f["estoque_dia"] = Relogio.dia()
	for par: Array in ESTOQUE[prof]:
		var falta := int(par[1]) - Inventario.quantos(f, str(par[0]))
		if falta > 0:
			Inventario.dar(f, str(par[0]), falta)
	if Inventario.ouro(f) < int(CAIXA.get(prof, 50)):
		f["ouro"] = int(CAIXA.get(prof, 50))
