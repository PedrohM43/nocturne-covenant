extends SceneTree
## Verifica a geometria entre os quadros exibidos, sem interpolar poses prontas.
const Rig := preload("res://scripts/d1/KaelenStrikeRig.gd")
const SCALE := 0.327844
const FEET := Vector2(520,1466)
const GROUND := Vector2(653,277)

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	var failures := 0
	for slot in 3:
		for heavy in [false,true]:
			if not _sweep(slot,heavy):
				failures += 1
	print("QA_ARCO_D10E CHECKS 6 FAILURES ", failures)
	quit(1 if failures else 0)

func _sweep(slot: int, heavy: bool) -> bool:
	var floor_y := float([574,546,580][slot])
	var space := Node2D.new()
	root.add_child(space)
	space.scale = Vector2.ONE*0.88
	space.position = Vector2(float([260,485,710][slot]),floor_y)-(GROUND+FEET*SCALE)*0.88
	var holder := Node2D.new()
	space.add_child(holder)
	holder.scale = Vector2.ONE*SCALE
	holder.position = GROUND
	var pv := Node2D.new()
	holder.add_child(pv)
	pv.position = FEET
	var body := Node2D.new()
	pv.add_child(body)
	body.position = -FEET
	var bones := {}
	var rest := {}
	var parts: Array = JSON.parse_string(FileAccess.get_file_as_string("res://assets/d1/stage/rig.json")).kaelen
	for piece in parts:
		var node := Node2D.new()
		node.position = Vector2(piece.at[0],piece.at[1])
		bones[piece.name] = node
		rest[piece.name] = node.position
	for piece in parts:
		var node: Node2D = bones[piece.name]
		bones.get(piece.parent,body).add_child(node)
		var sp := Sprite2D.new()
		sp.z_index = 8+int(piece.z)
		sp.texture = load("res://assets/d1/stage/"+piece.file)
		sp.centered = false
		sp.position = -Vector2(piece.anchor[0],piece.anchor[1])
		node.add_child(sp)
	var actor := {"root":holder,"rig":body,"pivot":pv,"slot":slot,"space":space,
		"bones":bones,"rest_pos":rest,"meta":{"targets":[Vector2(1260,310)]}}
	var rig := Rig.new()
	rig.setup(actor,space,8)
	var ymax := 0.0
	var ymin := 10000.0
	var at := 0.0
	var length_span := Vector2(10000.0,0.0)
	var pommel := 10000.0
	var when := 0.0
	var min_forward := 10000.0
	var min_face := 10000.0
	var steel_clearance := INF
	var min_angle := 180.0
	var course := 0
	var backwards_ok := true
	var previous_angle := 0.0
	var drift := 0.0
	var front_layer := true
	var min_tip := 10000.0
	var margin_x := INF
	var gap := 0.0
	var raised := -999.0
	var last_y := -999.0
	var delta_hip := 0.0
	var before := Vector2.ZERO
	var after := Vector2.ZERO
	var floor_error := Vector2.ZERO
	var peak := 0.0
	var extension := 0.0
	var reversal := 0.0
	var mode := "execute" if heavy else "attack"
	for i in 250:
		var t := i/240.0
		rig.apply_rest_pose(t,1)
		rig.update_attack(actor,t,1.0/240,1.0,false,mode)
		var lens := Rig.HeavyStrike.framing(t,slot) if heavy else Transform2D.IDENTITY
		var tip: Vector2 = lens * (space.transform*rig.last_sword_tip)
		margin_x = minf(margin_x,minf(tip.x,1920.0-tip.x))
		var right := body.to_local(bones.mao_dir.global_position)
		var left := body.to_local(bones.mao_esq.global_position)
		var head := body.to_local(bones.cabeca.global_position)
		var heel := body.to_local(space.to_global(rig.last_sword_base))
		var point := body.to_local(space.to_global(rig.last_sword_tip))
		var angle := rad_to_deg((point-heel).angle())
		min_angle = minf(min_angle,angle)
		var eye := head+Vector2(0,-39)
		steel_clearance = minf(steel_clearance,eye.distance_to(Geometry2D.get_closest_point_to_segment(eye,heel,point)))
		if angle < -90.0:
			backwards_ok = backwards_ok and heavy and t>0.125 and t<0.45 and (heel.x>head.x+160 or heel.y<head.y-140.0)
		if heavy:
			if course==0 and t>0.265 and t<0.336 and angle < -138 and maxf(right.y,left.y)<head.y-120: course = 1
			if course==1 and t>0.4 and t<0.48 and angle>-55 and angle<-20 and right.x>head.x+325: course = 2
			if course==2 and t>0.55 and t<0.66 and right.y>774 and absf(angle)<12 and left.y>730: course = 3
			if t>0.325 and t<0.479:
				drift=maxf(drift,previous_angle-angle)
			previous_angle=angle
		var length := point.distance_to(heel)
		length_span = Vector2(minf(length_span.x,length),maxf(length_span.y,length))
		var tail := body.to_local(rig.longsword._shaft.to_global(Vector2(18,17)))
		if tail.distance_to(head+Vector2(0,-39))<pommel:
			pommel = tail.distance_to(head+Vector2(0,-39))
			when = t
		min_forward = minf(min_forward,point.x-heel.x)
		min_tip = minf(min_tip,heel.x-head.x)
		front_layer = front_layer and rig.longsword._blade.z_index>rig.longsword._pauldron.z_index
		if t>0.15 and t<0.455:
			min_face = minf(min_face,right.x-head.x)
		if tip.y < ymin:
			ymin = tip.y
			at = t
		ymax = maxf(ymax,tip.y)
		if t>0.14 and t<0.795:
			gap = maxf(gap,rig.longsword.gap_error)
			raised = maxf(raised,head.y-maxf(right.y,left.y))
		var sole := body.to_local(bones.bota_esq.to_global(Rig.ESQ_ANKLE_TO_SOLE))
		var toe := body.to_local(bones.bota_dir.to_global(Rig.DIR_ANKLE_TO_TOE))
		if t>0.46 and t<0.632: floor_error.x = maxf(floor_error.x,absf(sole.y-1403.0))
		if t>0.06 and t<0.301: floor_error.y = maxf(floor_error.y,absf(toe.y-1459.0))
		if i==98: before = tip
		if i==130: after = tip
		if i==115: extension = right.x-530.0
		peak = maxf(peak,bones.tronco.rotation_degrees)
		delta_hip = maxf(delta_hip,bones.quadril.position.y-665.0)
		if i%4==0 and slot==2 and t>0.115 and t<0.71:
			print("POSE %.3f %s H %s L %s HEAD %s tip %s sole %.1f toe %.1f"%[t,mode,right.round(),left.round(),head.round(),tip.round(),sole.y,toe.y])
		if t>=0.352 and t<0.552:
			var sign_y := 1.0
			var ordinate := right.y*sign_y
			reversal = maxf(reversal,last_y-ordinate)
			last_y = maxf(last_y,ordinate)
		if i==115:
			print("Antes do contato, comprimento %.3f a %.3f"%[length_span.x,length_span.y])
	var arc := after.y-before.y
	print("PASSADA erro %s curva %.1f corpo %.1f alcance %.1f quadril %.1f"%[floor_error,arc,peak,extension,delta_hip])
	space.free()
	print("pomo %d em %.3f frente %d  base %d  pulso %d  camada %s"%[pommel,when,min_forward,min_tip,min_face,front_layer])
	print("%d %s min %.2f (%.3f) max %.2f gap %.4f altura %.1f recuo %.1f"%[slot,mode,ymin,at,ymax,gap,raised,reversal])
	var grounded := floor_error.x<4.0 and floor_error.y<4.0
	var motion := arc>300.0 and peak>20.0 and extension>410.0 and delta_hip>140.0
	var grip := gap<1.0 and raised>(90.0 if heavy else 25.0) and reversal<8.0
	var clear := min_forward>300.0 and min_tip>85.0 and min_face>112.0 and front_layer and pommel>98.0
	if heavy:
		print("CENTRAL sequência ",course," rosto ",steel_clearance," ângulo ",min_angle," retorno ",drift," topo ",backwards_ok)
		clear = front_layer and backwards_ok and course==3 and drift<0.01 and min_face>85.0 and steel_clearance>120.0 and pommel>120.0
	return grounded and motion and grip and clear and margin_x>30.0 and ymin>78 and ymax<floor_y and length_span.y-length_span.x<0.1
