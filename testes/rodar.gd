extends SceneTree
## Roda todos os testes (testes/teste_*.gd). Cada função teste_* é um teste.
## Uso: godot --headless --path . -s testes/rodar.gd [filtro]

var ok := 0
var falhas := 0
var _falhou_agora := false
var _nome := ""


func _init() -> void:
	await process_frame
	# nos testes o orçamento de gente não muda sozinho nem espalha a criação
	# pelos quadros (o teste do orçamento liga isso de novo)
	(load("res://mundo/orcamento.gd") as GDScript).call("modo_teste")
	var filtro := ""
	var args := OS.get_cmdline_user_args()
	if not args.is_empty():
		filtro = args[0]
	var arquivos := DirAccess.get_files_at("res://testes")
	arquivos.sort()
	for arq in arquivos:
		if not (arq.begins_with("teste_") and arq.ends_with(".gd")):
			continue
		var s: GDScript = load("res://testes/" + arq)
		if s == null or not s.can_instantiate():
			printerr("FALHA %s: não carregou (erro de script)" % arq)
			falhas += 1
			continue
		var t: Object = s.new()
		if t is Node:
			root.add_child(t)
		t.set("r", self)
		for m: Dictionary in s.get_script_method_list():
			var nome: String = m["name"]
			if not nome.begins_with("teste_"):
				continue
			if filtro != "" and not (arq + ":" + nome).contains(filtro):
				continue
			_nome = arq.trim_suffix(".gd") + "." + nome
			_falhou_agora = false
			await t.call(nome)
			if _falhou_agora:
				falhas += 1
			else:
				ok += 1
		if t is Node:
			(t as Node).queue_free()
		elif not (t is RefCounted):
			t.free()
	print("\n%d ok, %d falhas" % [ok, falhas])
	quit(1 if falhas > 0 else 0)


func checar(cond: bool, msg := "") -> void:
	if not cond:
		_falhou_agora = true
		printerr("FALHA %s: %s" % [_nome, msg])


func igual(a: Variant, b: Variant, msg := "") -> void:
	if a != b:
		_falhou_agora = true
		printerr("FALHA %s: %s (veio %s, esperava %s)" % [_nome, msg, str(a), str(b)])


func perto(a: float, b: float, tol: float, msg := "") -> void:
	if absf(a - b) > tol:
		_falhou_agora = true
		printerr("FALHA %s: %s (veio %f, esperava %f ± %f)" % [_nome, msg, a, b, tol])
