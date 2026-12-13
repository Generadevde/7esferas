class_name Atualizador
extends RefCounted
## Atualizar o jogo pelo GitHub (pedido de 13/12; o repositório é público).
## Funciona quando o jogo roda da pasta baixada com git (git clone
## https://github.com/Generadevde/7esferas): procura versões novas (git
## fetch do ramo atual), mostra o que mudou e baixa (avança só se não
## precisar misturar: mudanças suas na pasta nunca são apagadas; se houver
## conflito, avisa e não mexe). Depois reinicia. Usa o git do computador.

const REPO := "https://github.com/Generadevde/7esferas"


static func pasta() -> String:
	return ProjectSettings.globalize_path("res://").trim_suffix("/")


static func tem_git() -> bool:
	if not DirAccess.dir_exists_absolute(pasta().path_join(".git")):
		return false
	return _git(["--version"])["ok"]


static func _git(args: Array) -> Dictionary:
	var saida: Array = []
	var a := PackedStringArray(["-C", pasta()])
	for x: Variant in args:
		a.append(str(x))
	var codigo := OS.execute("git", a, saida, true)
	var texto := ""
	for s: Variant in saida:
		texto += str(s)
	return {"ok": codigo == 0, "codigo": codigo, "saida": texto.strip_edges()}


## A versão que está rodando: {curta, data, mensagem} (vazio sem git).
static func versao_atual() -> Dictionary:
	if not tem_git():
		return {}
	var r := _git(["log", "-1", "--format=%h|%cd|%s", "--date=format:%d/%m/%Y %H:%M"])
	if not r["ok"]:
		return {}
	var p := str(r["saida"]).split("|", true, 2)
	return {"curta": p[0], "data": p[1] if p.size() > 1 else "", "mensagem": p[2] if p.size() > 2 else ""}


## Procura versão nova: {ok, novas (quantas), lista (as mensagens), erro}.
static func procurar() -> Dictionary:
	if not tem_git():
		return {"ok": false, "erro": "Esta cópia do jogo não veio do git. Para atualizar por aqui, baixe com: git clone %s" % REPO}
	var f := _buscar()
	if not f["ok"]:
		return {"ok": false, "erro": "Não deu para falar com o GitHub (sem internet?).\n" + str(f["saida"])}
	var n := _git(["rev-list", "--count", "HEAD..FETCH_HEAD"])
	if not n["ok"]:
		return {"ok": false, "erro": "Não achei a versão do GitHub para comparar.\n" + str(n["saida"])}
	var novas := int(str(n["saida"]))
	var lista: Array = []
	if novas > 0:
		var l := _git(["log", "--format=%h  %s", "HEAD..FETCH_HEAD", "-n", "12"])
		lista = Array(str(l["saida"]).split("\n", false))
	return {"ok": true, "novas": novas, "lista": lista}


## Busca o ramo atual no GitHub (fica em FETCH_HEAD).
static func _buscar() -> Dictionary:
	var ramo := _git(["rev-parse", "--abbrev-ref", "HEAD"])
	var nome := str(ramo["saida"]) if ramo["ok"] and str(ramo["saida"]) != "HEAD" else "main"
	return _git(["fetch", "--quiet", "origin", nome])


## Baixa a versão nova. Mudanças suas na pasta ficam como estão (se o git
## não puder avançar sem mexer nelas, avisa e não faz nada).
static func baixar() -> Dictionary:
	if not tem_git():
		return {"ok": false, "erro": "Esta cópia do jogo não veio do git."}
	var f := _buscar()
	if not f["ok"]:
		return {"ok": false, "erro": "Não deu para falar com o GitHub (sem internet?).\n" + str(f["saida"])}
	var r := _git(["merge", "--ff-only", "--quiet", "FETCH_HEAD"])
	if not r["ok"]:
		return {"ok": false, "erro": "Não deu para atualizar sem mexer em mudanças desta pasta. Nada foi mudado.\n" + str(r["saida"])}
	return {"ok": true}


## Abre o jogo de novo (na mesma pasta) e fecha este.
static func reiniciar(arvore: SceneTree) -> void:
	var args := PackedStringArray(["--path", pasta()])
	OS.create_process(OS.get_executable_path(), args)
	arvore.quit()
