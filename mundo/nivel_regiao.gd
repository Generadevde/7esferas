class_name NivelRegiao
extends RefCounted
## Nível dos bichos por região (pedido de 13/12): cada região começa no
## nível 1 e sobe +1 a cada 2 dias do mundo (o número é editável). A região
## pode somar ou tirar níveis ("Nível a mais" no editor de mundo). Os bichos
## soltos vão subindo junto: quando aparecem e a cada dia novo, ficam com o
## nível da região onde estão (nunca descem). Cada nível aumenta vida, força,
## resistência e defesa (em porcentagem da espécie) e a experiência de quem
## derrota (a mesma regra das pessoas). Chefes têm o nível deles; bichos
## mansos e de dono ficam no nível em que estão.

static var _regras := {}
static var _versao := -1


static func regras() -> Dictionary:
	if _versao != Registro.versao:
		_regras = Registro.obter("niveis", "padrao")
		if _regras.is_empty():
			_regras = {"dias_por_nivel": 2, "nivel_max": 60, "vida_max": 0.12, "forca": 0.06, "resistencia": 0.06, "defesa": 0.06,
				"agilidade": 0.03, "percepcao": 0.03, "domesticos": 0}
		_versao = Registro.versao
	return _regras


## O nível da região num ponto, agora.
static func nivel(m: Mundo, pos: Vector3, minutos := -1.0) -> int:
	var rg := regras()
	if minutos < 0.0:
		minutos = Relogio.minutos
	var dias := int(floor(minutos / maxf(1.0, Relogio.mpd())))
	var n := 1 + dias / maxi(1, int(rg.get("dias_por_nivel", 2)))
	if m:
		n += int(m.regiao_em(pos).get("nivel_extra", 0))
	return clampi(n, 1, int(rg.get("nivel_max", 60)))


## O bicho entra no nível da região (se for solto e não for chefe).
static func atualizar(b: Bicho) -> void:
	if b == null or b.ficha.has("chefe") or not b.viva():
		return
	var dom := str((b.ficha.get("dom", {}) as Dictionary).get("estado", "selvagem"))
	if dom != "selvagem" and int(regras().get("domesticos", 0)) == 0:
		aplicar(b)
		return
	var n := nivel(b.mundo, b.global_position)
	if n > int(b.ficha.get("nivel", 1)):
		b.ficha["nivel"] = n
	aplicar(b)


## Os atributos do nível (modificadores "nivel", sobre os da espécie).
static func aplicar(b: Pessoa) -> void:
	var rg := regras()
	var n := int(b.ficha.get("nivel", 1))
	var cheia := b.atributos.vida >= b.atributos.valor("vida_max") - 0.5
	b.atributos.tirar_mod("nivel", "", false)
	if n > 1:
		for k: String in ["vida_max", "forca", "resistencia", "defesa", "agilidade", "percepcao"]:
			var por := float(rg.get(k, 0.0))
			if por > 0.0:
				b.atributos.por_mod("nivel", k, "multiplicar", 1.0 + por * (n - 1))
	if cheia:
		b.atributos.vida = b.atributos.valor("vida_max")
