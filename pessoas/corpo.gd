class_name Corpo
extends Node3D
## O corpo visível de uma pessoa: as peças Quaternius (corpo, roupa, cabelo)
## presas num esqueleto só, com as animações da biblioteca UAL.
## Jogador e NPC usam o mesmo corpo.
##
## Aparência (dicionário):
##   sexo: "Male" | "Female"
##   traje: "Peasant" | "Ranger"
##   partes: ["Arms", "Legs", "Feet", "Head_Hood", "Acc_Pauldron", …]
##   cabelo: "Hair_Buns" | "Hair_Long" | … | ""
##   sobrancelha: "Eyebrows_Regular" | "Eyebrows_Female"
##   escala: 1.0 (crianças e idosos mudam isso)

const Q := "res://assets/quaternius/"
const CAMADA_CABECA := 1 << 19   # camada visual 20: some na 1ª pessoa

## Animações usadas e de onde vêm.
const ANIMS := {
	"parado": ["UAL1", "Idle"], "andar": ["UAL1", "Walk"], "trotar": ["UAL1", "Jog_Fwd"], "correr": ["UAL1", "Sprint"],
	"pular_inicio": ["UAL1", "Jump_Start"], "no_ar": ["UAL1", "Jump"], "aterrissar": ["UAL1", "Jump_Land"],
	"rolar": ["UAL1", "Roll"], "soco_1": ["UAL1", "Punch_Jab"], "soco_2": ["UAL1", "Punch_Cross"], "soco_3": ["UAL2", "Melee_Hook"],
	"empurrao": ["UAL1", "Push"], "golpe_peito": ["UAL1", "Hit_Chest"], "golpe_cabeca": ["UAL1", "Hit_Head"],
	"arremessado": ["UAL2", "Hit_Knockback"], "morrer": ["UAL1", "Death01"], "defender": ["UAL2", "Idle_Shield"],
	"aparar": ["UAL2", "Sword_Block"], "magia_preparar": ["UAL1", "Spell_Simple_Enter"], "magia_segurar": ["UAL1", "Spell_Simple_Idle"],
	"magia_lancar": ["UAL1", "Spell_Simple_Shoot"], "magia_soltar": ["UAL1", "Spell_Simple_Exit"], "arremessar": ["UAL2", "OverhandThrow"],
	"sentar": ["UAL1", "Sitting_Idle"], "agachado": ["UAL1", "Crouch_Idle"], "conversar": ["UAL1", "Idle_Talking"],
	"interagir": ["UAL1", "Interact"], "pegar": ["UAL1", "PickUp_Table"], "nadar": ["UAL1", "Swim_Fwd"], "boiar": ["UAL1", "Swim_Idle"],
	"comer": ["UAL2", "Consume"], "sim": ["UAL2", "Yes"], "nao": ["UAL2", "Idle_No"], "bracos_cruzados": ["UAL2", "Idle_FoldArms"],
	"colher": ["UAL2", "Farm_Harvest"], "cortar_arvore": ["UAL2", "TreeChopping"], "subir": ["UAL2", "ClimbUp_1m"],
	"deitado_levantar": ["UAL2", "LayToIdle"], "dancar": ["UAL1", "Dance"], "consertar": ["UAL1", "Fixing_Kneeling"],
	# armas (ITENS 03): golpes por família
	"espada_a": ["UAL2", "Sword_Regular_A"], "espada_b": ["UAL2", "Sword_Regular_B"], "espada_c": ["UAL2", "Sword_Regular_C"],
	"espada_pesado": ["UAL2", "Sword_Heavy_Combo"], "espada_investida": ["UAL2", "Sword_Dash"], "espada_ataque": ["UAL1", "Sword_Attack"],
	"espada_guarda": ["UAL1", "Sword_Idle"], "arranhar": ["UAL2", "Zombie_Scratch"], "escudo_golpe": ["UAL2", "Shield_OneShot"],
	"escudo_investida": ["UAL2", "Shield_Dash"], "arco_mirar": ["UAL1", "Pistol_Aim_Neutral"], "arco_recarregar": ["UAL1", "Pistol_Reload"],
}
const SEM_LOOP := ["pular_inicio", "aterrissar", "rolar", "soco_1", "soco_2", "soco_3", "empurrao", "golpe_peito", "golpe_cabeca",
	"arremessado", "morrer", "aparar", "magia_preparar", "magia_lancar", "magia_soltar", "arremessar", "interagir", "pegar",
	"comer", "sim", "nao", "subir", "deitado_levantar", "chute", "chute_forte",
	"espada_a", "espada_b", "espada_c", "espada_pesado", "espada_investida", "espada_ataque", "arranhar", "escudo_golpe", "escudo_investida",
	"arco_recarregar"]

static var _biblioteca: AnimationLibrary
static var _cabecas := {}   # sexo -> Array de [mesh, skin]

var esqueleto: Skeleton3D
var anim: AnimationPlayer
var aparencia: Dictionary
var _atual := ""
var _anexos := {}


static func criar(ap: Dictionary) -> Corpo:
	var c := Corpo.new()
	c.aparencia = ap
	c._montar()
	return c


func _montar() -> void:
	name = "Corpo"
	var sexo := str(aparencia.get("sexo", "Male"))
	var traje := str(aparencia.get("traje", "Peasant"))
	var base_arq := Q + "trajes/%s_%s_Body.gltf" % [sexo, traje]
	if not ResourceLoader.exists(base_arq):
		base_arq = Q + "trajes/%s_Peasant_Body.gltf" % sexo
	var base: Node3D = (load(base_arq) as PackedScene).instantiate()
	add_child(base)
	esqueleto = base.find_child("Skeleton3D", true, false) as Skeleton3D
	for mb in esqueleto.get_children():
		if mb is MeshInstance3D:
			mb.set_meta("regiao", "corpo")
	# cabeça do corpo base (o resto do corpo fica por baixo da roupa)
	if not _cabecas.has(sexo):
		var lista: Array = []
		var corpo: Node = (load(Q + "corpos/Superhero_%s_FullBody.gltf" % sexo) as PackedScene).instantiate()
		var sk_c := corpo.find_child("Skeleton3D", true, false) as Skeleton3D
		for ch in sk_c.get_children():
			if ch is MeshInstance3D:
				var mi_c := ch as MeshInstance3D
				lista.append([_so_cabeca(mi_c.mesh as ArrayMesh, sk_c), mi_c.skin])
		corpo.free()
		_cabecas[sexo] = lista
	for par: Array in _cabecas[sexo]:
		var mi_n := MeshInstance3D.new()
		mi_n.mesh = par[0]
		mi_n.skin = par[1]
		mi_n.layers = CAMADA_CABECA
		mi_n.set_meta("regiao", "pele")
		esqueleto.add_child(mi_n)
		mi_n.skeleton = NodePath("..")
	var partes: Array = aparencia.get("partes", ["Arms", "Legs", "Feet"])
	for p: Variant in partes:
		_por_peca(Q + "trajes/%s_%s_%s.gltf" % [sexo, traje, str(p)], str(p).begins_with("Head"), Color(-1, 0, 0), regiao_da_peca(str(p)))
	var cor_cabelo := Color(str(aparencia.get("cor_cabelo", "3a281c")))
	var cabelo := str(aparencia.get("cabelo", ""))
	if cabelo != "":
		_por_peca(Q + "cabelos/%s.gltf" % cabelo, true, cor_cabelo, "cabelo")
	var sob := str(aparencia.get("sobrancelha", "Eyebrows_Female" if sexo == "Female" else "Eyebrows_Regular"))
	if sob != "":
		_por_peca(Q + "cabelos/%s.gltf" % sob, true, cor_cabelo, "sobrancelha")
	for mi in esqueleto.get_children():
		if mi is MeshInstance3D:
			(mi as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	anim = AnimationPlayer.new()
	anim.name = "Anim"
	base.add_child(anim)
	anim.root_node = anim.get_path_to(base)
	anim.add_animation_library("", biblioteca())
	anim.playback_default_blend_time = 0.15
	var esc := float(aparencia.get("escala", 1.0))
	scale = Vector3.ONE * esc
	tocar("parado", 0.0)


## Região do corpo de cada peça de traje (o equipamento tinge, esconde e mede por ela).
static func regiao_da_peca(p: String) -> String:
	if p.begins_with("Arms"):
		return "bracos"
	if p.begins_with("Legs"):
		return "pernas"
	if p.begins_with("Feet"):
		return "pes"
	if p.begins_with("Head"):
		return "capuz"
	if p.begins_with("Acc_Pauldron"):
		return "ombreira"
	return "outro"


## Põe as malhas de um gltf no esqueleto; devolve as malhas postas.
func _por_peca(arq: String, cabeca: bool, tinta := Color(-1, 0, 0), regiao := "") -> Array:
	var postas: Array = []
	if not ResourceLoader.exists(arq):
		return postas
	var inst: Node = (load(arq) as PackedScene).instantiate()
	var s2 := inst.find_child("Skeleton3D", true, false) as Skeleton3D
	if s2 == null:
		inst.free()
		return postas
	for ch in s2.get_children():
		if ch is MeshInstance3D:
			s2.remove_child(ch)
			ch.owner = null
			esqueleto.add_child(ch)
			(ch as MeshInstance3D).skeleton = NodePath("..")
			if regiao != "":
				ch.set_meta("regiao", regiao)
			if cabeca:
				(ch as MeshInstance3D).layers = CAMADA_CABECA
			if tinta.r >= 0.0:
				_tingir(ch as MeshInstance3D, tinta)
			postas.append(ch)
	inst.free()
	return postas


## Malhas de uma região (corpo, bracos, pernas, pes, capuz, ombreira, cabelo, pele…).
func malhas_da_regiao(regiao: String) -> Array:
	var r: Array = []
	if esqueleto == null:
		return r
	for ch in esqueleto.get_children():
		if ch is MeshInstance3D and str(ch.get_meta("regiao", "")) == regiao:
			r.append(ch)
	return r


## Posição de descanso de um osso (no espaço do esqueleto).
func repouso(osso: String) -> Transform3D:
	var i := esqueleto.find_bone(osso)
	return esqueleto.get_bone_global_rest(i) if i >= 0 else Transform3D()


## Pinta uma peça (cabelo, roupa) multiplicando a cor do material.
func _tingir(mi: MeshInstance3D, cor: Color) -> void:
	for s_i in mi.mesh.get_surface_count():
		var m := mi.get_active_material(s_i)
		if m is BaseMaterial3D:
			var m2 := (m as BaseMaterial3D).duplicate() as BaseMaterial3D
			m2.albedo_color = cor * 2.2
			mi.set_surface_override_material(s_i, m2)


static func biblioteca() -> AnimationLibrary:
	if _biblioteca:
		return _biblioteca
	var lib := AnimationLibrary.new()
	var fontes := {}
	for f: String in ["UAL1", "UAL2"]:
		var s: Node = (load(Q + "animacoes/%s_Standard.glb" % f) as PackedScene).instantiate()
		fontes[f] = s
	for nome: String in ANIMS:
		var de: Array = ANIMS[nome]
		var ap := (fontes[de[0]] as Node).find_child("AnimationPlayer", true, false) as AnimationPlayer
		if not ap.has_animation(de[1]):
			continue
		var a := ap.get_animation(de[1]).duplicate(true) as Animation
		_limpar(a)
		a.loop_mode = Animation.LOOP_NONE if nome in SEM_LOOP else Animation.LOOP_LINEAR
		lib.add_animation(nome, a)
	for s2: Node in fontes.values():
		s2.free()
	for extra: Animation in AnimacoesExtras.todas(lib):
		lib.add_animation(extra.resource_name, extra)
	_biblioteca = lib
	return lib


static func _limpar(a: Animation) -> void:
	for t in range(a.get_track_count() - 1, -1, -1):
		var osso := str(a.track_get_path(t)).get_slice(":", 1)
		var tipo := a.track_get_type(t)
		if tipo == Animation.TYPE_SCALE_3D or (tipo == Animation.TYPE_POSITION_3D and osso != "pelvis"):
			a.remove_track(t)


func tocar(nome: String, mistura := -1.0, velocidade := 1.0, reiniciar := false) -> void:
	if not anim.has_animation(nome):
		return
	if nome == _atual and not reiniciar and anim.is_playing():
		anim.speed_scale = velocidade
		return
	_atual = nome
	anim.speed_scale = velocidade
	if reiniciar and anim.current_animation == nome:
		anim.stop()
	anim.play(nome, mistura)


func atual() -> String:
	return _atual


func duracao(nome: String) -> float:
	if not anim.has_animation(nome):
		return 0.0
	return anim.get_animation(nome).length


func terminou() -> bool:
	return not anim.is_playing() or anim.current_animation_position >= anim.current_animation_length - 0.02


func progresso() -> float:
	if anim.current_animation_length <= 0.0:
		return 1.0
	return anim.current_animation_position / anim.current_animation_length


## Prende um nó num osso (mão, cabeça…). Devolve o BoneAttachment3D.
## Longe do jogador a animação anda a cada 2 quadros (o mesmo tempo, menos conta; 1.5: era 3).
var _anim_acc := 0.0
var _anim_k := 0


func definir_detalhe(n: int) -> void:
	if anim == null:
		return
	if n >= 2:
		anim.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
		set_process(true)
	else:
		anim.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_IDLE
		set_process(false)
		_anim_acc = 0.0


func _process(delta: float) -> void:
	if anim == null or anim.callback_mode_process != AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL:
		set_process(false)
		return
	_anim_acc += delta * anim.speed_scale
	_anim_k += 1
	if _anim_k % 2 == 0:
		anim.advance(_anim_acc)
		_anim_acc = 0.0


func anexar(osso: String, no: Node3D) -> BoneAttachment3D:
	var ba: BoneAttachment3D = _anexos.get(osso)
	if ba == null:
		ba = BoneAttachment3D.new()
		ba.bone_name = osso
		esqueleto.add_child(ba)
		_anexos[osso] = ba
	ba.add_child(no)
	return ba


func posicao_osso(osso: String) -> Vector3:
	var i := esqueleto.find_bone(osso)
	if i < 0:
		return global_position + Vector3(0, 1.5, 0)
	return esqueleto.global_transform * esqueleto.get_bone_global_pose(i).origin


## Só os triângulos da cabeça e do pescoço (o resto do corpo fica por baixo da roupa).
static func _so_cabeca(m: ArrayMesh, sk: Skeleton3D) -> ArrayMesh:
	var quer := {}
	for nome in ["Head", "neck_01", "neck_02"]:
		var i := sk.find_bone(nome)
		if i >= 0:
			quer[i] = true
	for b in sk.get_bone_count():
		var pai := sk.get_bone_parent(b)
		while pai >= 0:
			if sk.get_bone_name(pai) == "Head":
				quer[b] = true
			pai = sk.get_bone_parent(pai)
	var nova := ArrayMesh.new()
	for s_i in m.get_surface_count():
		var arr := m.surface_get_arrays(s_i)
		var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
		var ossos: PackedInt32Array = arr[Mesh.ARRAY_BONES]
		var pesos: PackedFloat32Array = arr[Mesh.ARRAY_WEIGHTS]
		var por := ossos.size() / (arr[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
		var novo := PackedInt32Array()
		for t in range(0, idx.size(), 3):
			var ok := true
			for q in 3:
				var v := idx[t + q]
				var melhor := -1
				var peso := -1.0
				for k in por:
					if pesos[v * por + k] > peso:
						peso = pesos[v * por + k]
						melhor = ossos[v * por + k]
				if not quer.has(melhor):
					ok = false
					break
			if ok:
				novo.append_array([idx[t], idx[t + 1], idx[t + 2]])
		if novo.is_empty():
			continue
		arr[Mesh.ARRAY_INDEX] = novo
		for cc in [Mesh.ARRAY_CUSTOM0, Mesh.ARRAY_CUSTOM1, Mesh.ARRAY_CUSTOM2, Mesh.ARRAY_CUSTOM3]:
			arr[cc] = null
		nova.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], {}, Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS if por == 8 else 0)
		nova.surface_set_material(nova.get_surface_count() - 1, m.surface_get_material(s_i))
	return nova
