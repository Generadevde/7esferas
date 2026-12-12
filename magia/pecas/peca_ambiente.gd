class_name PecaAmbiente
extends PecaMagia
## Ambiente: muda o céu e a luz por um tempo (escurecer, tingir na cor da
## magia, nublar) e depois devolve como estava.

var _ceu: Ceu
var _antes := {}


func comecar() -> void:
	if inst.mundo == null or inst.mundo.ceu == null:
		acabar()
		return
	_ceu = inst.mundo.ceu
	_antes = {"tinta": _ceu.tinta, "forca_tinta": _ceu.forca_tinta, "nublado": _ceu.nublado, "escuridao": _ceu.escuridao}
	_ceu.tinta = inst.cor(p)
	var tw := _ceu.create_tween()
	tw.set_parallel(true)
	tw.tween_property(_ceu, "forca_tinta", float(p.get("tinta", 0.6)), 1.0)
	tw.tween_property(_ceu, "nublado", maxf(_ceu.nublado, float(p.get("nuvens", 0.0))), 1.0)
	tw.tween_property(_ceu, "escuridao", float(p.get("escurecer", 0.0)), 1.0)
	inst.som("magia_carga", inst.dono.global_position, 0.0, 0.4)
	Barramento.emitir("ambiente_mudou", {"origem": InstanciaMagia._id(inst.dono), "magia": inst.def.get("id", "")})


func processar(dt: float) -> void:
	t += dt
	if t >= float(p.get("duracao", 10.0)):
		_voltar()
		acabar()


func _voltar() -> void:
	if _ceu and is_instance_valid(_ceu) and not _antes.is_empty():
		var tw := _ceu.create_tween()
		tw.set_parallel(true)
		tw.tween_property(_ceu, "forca_tinta", float(_antes["forca_tinta"]), 2.0)
		tw.tween_property(_ceu, "nublado", float(_antes["nublado"]), 2.0)
		tw.tween_property(_ceu, "escuridao", float(_antes["escuridao"]), 2.0)


func cancelar() -> void:
	_voltar()
	terminou = true
