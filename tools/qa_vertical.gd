extends "res://tools/qa_k01.gd"
## Prova dos dois sentidos do corte em uma partida com cartas determinísticas.
var in_front := true
var over_head := 0
var extended := 0
var belt := 0
var view_high := INF
var on_screen := true
var peak_time := 0.0
var min_angle := 180.0
var max_angle := -180.0
var raised := 0
var glowing := 0
var frames := 0
var touch := -1.0
var frozen := Vector2.ZERO
var drift := 0.0
var deepest := -1.0
var loft := 0.0
var low := -INF
var high := INF
var lean := 0.0
var prepared := 0
var hidden_torso := false

func _process(dt: float) -> void:
	super._process(dt)
	if not observe: return
	var h: Dictionary = stage._heroes.kaelen
	if h.action not in ["attack","execute"]: return
	var t: float = h.time
	var rig = stage._hero_rigs.kaelen
	var tip: Vector2 = h.space.transform * rig.last_sword_tip
	var heel: Vector2 = h.space.transform * rig.last_sword_base
	var local: Transform2D = h.rig.global_transform.affine_inverse()
	var right: Vector2 = local*h.bones.mao_dir.global_position
	var left: Vector2 = local*h.bones.mao_esq.global_position
	var head: Vector2 = local*h.bones.cabeca.global_position
	for fl in battle.card_fly:
		if fl.get("phase","")!="prep" or not fl.get("sword_flight",false): continue
		var card := fl.get("face_node") as Control
		if not is_instance_valid(card): continue
		prepared += 1
		var bounds := card.get_global_rect().grow(5.0)
		var chest: Vector2 = h.bones.tronco.to_global(Vector2(0,-112))
		hidden_torso = hidden_torso or bounds.has_point(chest) or bounds.has_point(h.bones.cabeca.global_position)
	var angle := rad_to_deg((tip-heel).angle())
	var handle_tip: Vector2 = local*watch._shaft.to_global(Vector2(18,17))
	var guard: Vector2 = local*watch._blade.to_global(watch.ANCHOR)
	var point: Vector2 = local*watch._blade.to_global(watch.POINT)
	var eye := head+Vector2(0,-39)
	# Na subida a lâmina cruza a vertical ainda à frente da testa.
	# Se a guarda vier para cima do rosto, todo o fio deve estar acima.
	var above: bool = h.action=="execute" and angle < -90.0 and t>0.125 and t<0.45 \
		and (guard.x>head.x+160 or guard.y<head.y-140)
	var visible: bool = above or (tip.x>heel.x and guard.x>head.x+85.0)
	in_front = in_front and visible and handle_tip.distance_to(eye)>98.0 and watch._blade.z_index>watch._pauldron.z_index \
		and Geometry2D.get_closest_point_to_segment(eye,guard,point).distance_to(eye)>100.0
	var screen: Vector2 = stage._camera.world_to_screen(stage._actors_root.transform*tip)
	view_high = minf(view_high,screen.y)
	on_screen = on_screen and screen.x>10 and screen.x<1910 and screen.y>78
	if h.action == "attack":
		if t>0.33 and t<0.43: high = minf(high,tip.y)
		if t>0.52 and t<0.61: low = maxf(low,tip.y)
		lean = maxf(lean,h.bones.tronco.rotation_degrees)
		return
	var margin := head.y - maxf(right.y,left.y)
	frames += 1
	if t>0.18 and t<0.38:
		loft = maxf(loft,margin)
		if min_angle>angle:
			min_angle = angle
			peak_time = t
		if angle < -130 and margin>95: over_head += 1
		if margin>90.0 and angle < -15.0 and left.x>head.x+100.0 and watch._fist.visible: raised += 1
	if t>0.40 and t<0.48 and angle>-65 and angle<-15 and right.x>head.x+302 and left.x>head.x+160:
		extended += 1
	if t>0.53 and t<0.69:
		var waist: float = h.bones.quadril.position.y
		if absf(right.y-waist)<60 and absf(angle)<11.0 and watch._fist.visible: belt += 1
		max_angle = maxf(max_angle,angle)
		deepest = maxf(deepest,tip.y)
	if rig.last_trail_points>0 and rig._trail_mesh_node.material==rig._vertical_mat:
		glowing += 1
	if h.fx_flags.has("steel_contact"):
		if touch<0:
			touch = t
			frozen = h.fx_flags.steel_contact
		drift = maxf(drift,frozen.distance_to(h.fx_flags.steel_contact))

func _cut(id: String, aimed: int = 0) -> void:
	await super._cut(id,aimed)
	if not observe: return
	_check(id+" rosto livre, pomo sem contato e lâmina no primeiro plano",in_front)
	in_front = true
	print("MARGEM ",id," ",view_high)
	_check(id+" ponta visível com câmera ativa",on_screen)
	on_screen = true
	view_high = INF
	_check(id+" carta fora do peito e do rosto na preparação",prepared>0 and not hidden_torso)
	prepared = 0
	hidden_torso = false
	if id=="kaelen_iron_slash":
		print("D10E varredura ",low-high," tronco ",lean)
		_check("Ferro corta da guarda ao flanco",is_finite(low-high) and low-high>240.0)
		_check("Tronco acompanha o impulso",lean>20.0)
		return
	if id!="kaelen_execution": return
	var h: Dictionary = stage._heroes.kaelen
	var rig = stage._hero_rigs.kaelen
	var clearance: float = stage._hero_slot_feet[int(h.slot)].y-deepest
	print("D10E amostras ",frames," guarda ",raised," margem ",loft," arco ",min_angle,"..",max_angle," folga ",clearance," rastro ",glowing," contato ",touch," desvio ",drift)
	_check("Guarda sustentada com as duas mãos acima da cabeça",raised>=3)
	print("SUBURI ",over_head," / ",extended," / ",belt," ápice ",peak_time)
	_check("1. Guarda alta sobre a cabeça",min_angle < -138.0 and min_angle > -155.0 and peak_time>0.27 and peak_time<0.345 and over_head>=4)
	_check("2. Extensão diagonal antes do contato",extended>=1)
	_check("3. Parada baixa junto ao cinto",belt>=4 and max_angle<14 and max_angle>3 and clearance>100 and clearance<185)
	_check("Enquadramento restaurado",stage._actors_root.transform.is_equal_approx(Transform2D.IDENTITY) and stage._vfx_layer.transform==stage._actors_root.transform)
	_check("Dano no instante contratado",absf(touch-0.48)<0.002)
	_check("Ponto de impacto fixo",drift<0.01)
	_check("Rastro da execução e limpeza",glowing>=4 and rig.last_trail_points==0 and not rig._trail_mesh_node.visible)
	_check("Ombros de volta à base",h.bones.ombro_esq.position==h.rest_pos.ombro_esq and h.bones.ombro_dir.position==h.rest_pos.ombro_dir)
