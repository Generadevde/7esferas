extends SceneTree
## Carrega todos os scripts do projeto e diz quais não compilam.
## Uso: godot --headless --path . -s ferramentas/checar_scripts.gd

var _feito := false


func _process(_d: float) -> bool:
	if _feito:
		return true
	_feito = true
	var falhas := 0
	for a: String in _listar("res://"):
		var s: GDScript = load(a)
		if s == null or not s.can_instantiate():
			print("FALHOU ", a)
			falhas += 1
	print("scripts com erro: %d" % falhas)
	quit(1 if falhas > 0 else 0)
	return true


func _listar(pasta: String) -> Array:
	var r: Array = []
	var d := DirAccess.open(pasta)
	if d == null:
		return r
	for f in d.get_files():
		if f.ends_with(".gd"):
			r.append(pasta.path_join(f))
	for sub in d.get_directories():
		if sub.begins_with(".") or sub == "addons":
			continue
		r.append_array(_listar(pasta.path_join(sub)))
	return r
