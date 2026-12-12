class_name Companheiros
extends RefCounted
## Companheiros do jogador (até 3): seguem, lutam do lado dele e não somem
## quando ele se afasta. A pessoa decide se vai: afinidade, sociabilidade,
## lealdade, coragem e a força do jogador pesam; prudência e o trabalho
## pesam contra.

const MAX := 3


static func de(jogador: Pessoa) -> Array:
	var id := str(jogador.ficha.get("id", ""))
	return jogador.get_tree().get_nodes_in_group("pessoas").filter(func(n: Node) -> bool:
		return str((n as Pessoa).ficha.get("companheiro_de", "")) == id and (n as Pessoa).viva())


## Quanto a pessoa quer ir (0 a 1) e por quê.
static func vontade(npc: Pessoa, jogador: Pessoa) -> Array:
	var p: Dictionary = npc.ficha.get("personalidade", {})
	var af := Relacoes.afinidade(npc, jogador)
	var v := 0.25 + af / 100.0 * 0.6 + float(p.get("sociabilidade", 0.5)) * 0.2 + float(p.get("lealdade", 0.5)) * 0.1 + float(p.get("coragem", 0.5)) * 0.1
	v -= float(p.get("prudencia", 0.5)) * 0.15
	var forca := Mente.pontos_combate(jogador) / maxf(Mente.pontos_combate(npc), 1.0)
	v += clampf((forca - 1.0) * 0.1, -0.1, 0.15)
	if Idade.anos(npc.ficha) < 13.0:
		v -= 0.5
	var motivo := "afinidade %.0f" % af
	if str(npc.ficha.get("profissao", "")) in ["guarda", "sacerdote", "taverneiro"] and Relogio.hora() > 6.0 and Relogio.hora() < 20.0:
		v -= 0.2
		motivo += ", está no trabalho"
	return [clampf(v, 0.0, 1.0), motivo]


static func chamar(npc: Pessoa, jogador: Pessoa) -> String:
	if de(jogador).size() >= MAX:
		return "Você já tem %d companheiros." % MAX
	if Relacoes.hostil(npc, jogador):
		return "%s não quer saber de você." % npc.ficha.get("nome", "")
	var vv := vontade(npc, jogador)
	if float(vv[0]) < 0.5:
		return "%s não quer ir agora (%s)." % [npc.ficha.get("nome", ""), vv[1]]
	npc.ficha["companheiro_de"] = str(jogador.ficha.get("id", ""))
	var m := npc.get_node_or_null("Mente") as Mente
	if m:
		m.lider = jogador
		m.comecar("seguir", "chamado por %s" % jogador.ficha.get("nome", ""))
	Relacoes.mudar_afinidade(npc, jogador, 5.0)
	Barramento.emitir("companheiro", {"alvo": str(npc.ficha.get("id", "")), "entrou": true})
	return ""


static func dispensar(npc: Pessoa) -> void:
	npc.ficha.erase("companheiro_de")
	var m := npc.get_node_or_null("Mente") as Mente
	if m:
		m.lider = null
		m._t_decidir = 0.0
	var s := Sincronia.de(npc)
	if s:
		s.encerrar("encerrou")
	Barramento.emitir("companheiro", {"alvo": str(npc.ficha.get("id", "")), "entrou": false})
