extends RefCounted
## O punho guia a arma, o pomo guia a segunda mão. Posições no espaço da pintura.
const HeavyStrike := preload("res://scripts/d1/KaelenOverhead.gd")
const FEET := Vector2(520, 1466)
const Hand := preload("res://scripts/d1/K01Offhand.gd")
var _half: Hand
var _fist: Sprite2D
var _open: Sprite2D
var grip_error := 0.0

# Pivôs no PNG com margem. As coordenadas não são intercambiáveis com a D9.
const PALM_R := Vector2(76,113)
const PALM_L := Vector2(73,106)
const WRIST_R := Vector2(61,32)
const WRIST_L := Vector2(119,33)
const HAND_R := Vector2(255,187)
const HAND_L := Vector2(107,81)
const SOCKET := Vector2(346,253)
const ANCHOR := Vector2(30,37)
const POINT := Vector2(674,499)
const HANDLE_SCALE := 0.86
const GUARD_WIDTH := 1.055
const DIR := HAND_R - HAND_L
const BLADE := POINT - ANCHOR
# Mesmo ponto usado pela centelha no palco, a 90% do fio a partir da guarda.
var _iron_edge := (SOCKET - HAND_R).rotated(-DIR.angle()) * Vector2(HANDLE_SCALE, GUARD_WIDTH) + Vector2.RIGHT * BLADE.length() * 0.90
var _rear: Sprite2D
var _front: Sprite2D
var _shaft: Sprite2D
var _blade: Sprite2D
var _l_arm: Sprite2D
var _r_arm: Sprite2D
var _old_l: Sprite2D
var _old_arm: Sprite2D
var _free_z: int
var _free_hand: Transform2D
var armor := preload("res://scripts/d1/K01Armor.gd").new()
var _pauldron: Polygon2D
var _rest_axis := 0.0
var wrist_error := 0.0
var socket_error := 0.0
var gap_error := 0.0

func _part(template: Sprite2D, name: String, z: int, offset: Vector2) -> Sprite2D:
	var s := template.duplicate() as Sprite2D
	s.name = "K01_"+name
	s.texture = load("res://assets/k01/kaelen_"+name+".png")
	s.centered = false
	s.position = -offset
	s.z_index = z
	template.get_parent().add_child(s)
	return s

func _original(joint: Node2D) -> Sprite2D:
	return joint.find_children("*","Sprite2D",false,false)[0]

func _setup(j: Dictionary) -> void:
	var hand := _original(j.mao_dir)
	var arm := _original(j.antebraco_dir)
	var handle := _original(j.empunhadura)
	var blade := _original(j.espada)
	_old_l = _original(j.mao_esq)
	_old_arm = _original(j.antebraco_esq)
	_free_z = _old_l.z_index
	_free_hand = _old_l.transform
	var z := hand.z_index
	armor.setup(j,z)
	_pauldron = armor.near_plate
	_shaft = _part(handle,"punho",z-4,HAND_R)
	# Ajuste único do punho. A largura da boca da guarda passa de 41 px
	# para 51 px. Punho e lâmina permanecem rígidos ao longo da ação.
	var along := Transform2D(DIR.angle(),Vector2.ZERO)
	var fit := Transform2D(0.0,Vector2(HANDLE_SCALE,GUARD_WIDTH),0.0,Vector2.ZERO)
	_shaft.transform = along*fit*along.inverse()*Transform2D(0,-HAND_R)
	_blade = _part(blade,"lamina",z-2,ANCHOR)
	_front = _part(hand,"mao_dir_guarda_frente",z,PALM_R)
	_rear = _part(hand,"mao_dir_guarda_tras",z-5,PALM_R)
	_fist = _part(_old_l,"mao_esq_pomo_frente",z-3,PALM_L)
	_open = _part(_old_l,"mao_esq_pomo_tras",z-5,PALM_L)
	_half = Hand.new()
	j.mao_esq.add_child(_half)
	_half.setup(_fist)
	_r_arm = _part(arm,"antebraco_dir",z-3,Vector2.ZERO)
	_l_arm = _part(_old_arm,"antebraco_esq",z-8,Vector2.ZERO)
	# Duas manchas isoladas na margem da luva não pertencem aos dedos.
	_old_l.region_enabled = true
	_old_l.region_rect = Rect2(14,0,93,140)
	_old_l.offset += Vector2(14,0)
	for s in [hand,arm,handle,blade]:
		s.visible=false

func _arm(upper: Node2D, palm: Node2D, sp: Sprite2D, glove: Sprite2D, back: Sprite2D, right: bool, roll: float) -> float:
	var elbow := armor.elbow_r if right else armor.elbow_l
	var center := palm.global_position
	var axis := center-elbow
	var finger := PALM_R if right else PALM_L
	var wrist := WRIST_R if right else WRIST_L
	var from := Vector2(77,46) if right else Vector2(50,48)
	var to := Vector2(84,245) if right else Vector2(142,236)
	# Cada manopla tem seu próprio pulso. A lâmina gira no centro da pegada.
	var unit := upper.global_transform.x.length()
	var scale_glove := unit * (0.83 if right else 0.79)
	var bend := -0.10 if right else 0.06
	if roll > 0.0:
		# A palma gira no cabo. A braçadeira segue o novo centro do
		# pulso sem deslocar os dedos nem encurtar a espada.
		var steel := _shaft.to_global(HAND_R)-_shaft.to_global(HAND_L)
		var desired := 0.83 if right else -0.93
		var turn := clampf(desired-steel.angle_to(axis),-0.33,0.33)
		bend = lerpf(bend,turn,roll)
	var angle := axis.angle() - (finger-wrist).angle() + bend
	var xf := Transform2D(angle,Vector2.ONE*scale_glove,0,center)*Transform2D(0,-finger)
	glove.global_transform = xf
	back.global_transform = xf
	var cuff := xf*wrist
	var distance := cuff-elbow
	var arm_angle := distance.angle() - (to-from).angle()
	var length_scale := distance.length()/(to-from).length()
	# Ajustar o comprimento da braçadeira sem alterar a largura da placa.
	sp.global_transform = Transform2D(arm_angle+(to-from).angle(),Vector2(length_scale,unit*0.89),0,elbow)*Transform2D(-(to-from).angle(),Vector2.ZERO)*Transform2D(0,-from)
	return (sp.to_global(to)-glove.to_global(wrist)).length()/unit

func _fit(j: Dictionary, amount: float, phase: float = 0.0, two_handed: bool = false, heavy: bool = false) -> void:
	var locked := amount>0.997
	var partial := two_handed and not locked and amount>0.68
	_half.visible = partial
	_old_l.visible = not locked and not partial
	_old_l.transform = _free_hand
	_old_l.z_index = _free_z
	_shaft.z_index = _front.z_index-(1 if locked else 4)
	_rear.z_index = _shaft.z_index-1
	_fist.z_index = _front.z_index
	_open.z_index = _shaft.z_index-1
	_old_arm.visible = false
	_l_arm.visible = true
	_fist.visible = locked
	_open.visible = locked
	j.espada.transform = Transform2D(DIR.angle()-BLADE.angle(), _shaft.transform*SOCKET)
	armor.solve(j,phase,two_handed,heavy,_shaft.to_global(HAND_R)-_shaft.to_global(HAND_L))
	var roll := smoothstep(0.375,0.445,phase)*(1.0-smoothstep(0.776,0.948,phase)) if two_handed else 0.0
	wrist_error = _arm(j.antebraco_dir,j.mao_dir,_r_arm,_front,_rear,true,roll)
	if locked:
		var counter := roll*smoothstep(0.441,0.500,phase)*(1.0-smoothstep(0.699,0.800,phase))
		wrist_error = maxf(wrist_error,_arm(j.antebraco_esq,j.mao_esq,_l_arm,_fist,_open,false,counter))
	else:
		var free: Vector2 = j.mao_esq.global_position
		var axis := free-armor.elbow_l
		var part := Vector2(142,236)-Vector2(50,48)
		var unit_l: float = j.antebraco_esq.global_transform.x.length()
		var span := axis.normalized()*(axis.length()+12*unit_l)
		var curl := smoothstep(0.41,0.997,amount) if two_handed else 0.0
		var arc := smoothstep(0.801,0.888,phase)*(1.0-smoothstep(0.90,1.008,phase)) if two_handed else 0.0
		if curl > 0.0 or arc > 0.0:
			# Ao soltar o cabo, a mão aberta começa pelo mesmo pulso da
			# manopla fechada. Os dedos abrem antes de baixar o antebraço.
			var target := axis.angle()+0.06
			var cuff := axis-Vector2.from_angle(target)*WRIST_L.distance_to(PALM_L)*0.79*unit_l
			span = span.lerp(cuff,curl)
			var wrist_pos := free.lerp(armor.elbow_l+cuff,curl)
			if arc>0.0:
				# A mão passa pela lateral do cinto, em vez de cruzar a
				# barriga ao desfazer a cadeia de duas mãos.
				var rig: Node2D = j.quadril.get_parent()
				var route := rig.to_global(Vector2(679,lerpf(769,810,smoothstep(0.815,0.932,phase))))
				var shift := (route-wrist_pos)*arc
				wrist_pos += shift
				span += shift
				target = span.angle()+0.06+0.20*arc
			var opening := 1.0-smoothstep(0.68,0.997,amount)
			var open_angle := lerp_angle(_old_l.global_rotation,target-1.38,maxf(curl,arc))
			if partial:
				var facing := lerp_angle(target,open_angle+1.38,opening)
				_half.pose(wrist_pos,facing,unit_l,opening,_shaft.z_index,_free_z)
			else:
				_old_l.global_transform = Transform2D(open_angle,Vector2.ONE*unit_l,0,wrist_pos)*Transform2D(0,-Vector2(60,17))
		_l_arm.global_transform = Transform2D(span.angle(),Vector2(span.length()/part.length(),unit_l*lerpf(0.87,0.89,curl)),0,armor.elbow_l)*Transform2D(-part.angle(),Vector2.ZERO)*Transform2D(0,-Vector2(50,48))
	_l_arm.z_index = _free_z-1
	if locked and not two_handed:
		_l_arm.z_index = _front.z_index-8
	var unit: float = j.espada.global_transform.x.length()
	socket_error = _blade.to_global(ANCHOR).distance_to(_shaft.to_global(SOCKET))/unit
	gap_error = _fist.to_global(PALM_L).distance_to(_shaft.to_global(HAND_L))/unit if locked else 0.0

func rest_weapon(j: Dictionary, rest: Dictionary, twist: float) -> void:
	if not is_instance_valid(_blade):
		_setup(j)
	j.mao_esq.position = rest.mao_esq
	# Guarda baixa já à frente da cintura. A posição relaxada e a saída
	# do golpe usam o mesmo braço articulado e a mesma orientação do aço.
	j.ombro_dir.position = rest.ombro_dir
	j.ombro_esq.position = rest.ombro_esq
	var initial: float = j.mao_dir.global_rotation
	var sway: float = j.ombro_dir.rotation
	var low: Vector2 = j.ombro_dir.position + Vector2(165.0-135.0*sway,391.0+40.0*sway)
	_reach(j.ombro_dir,j.braco_dir,j.antebraco_dir,j.mao_dir,low,1.0,1.0)
	j.mao_dir.global_rotation = initial
	_rest_axis = initial + twist + DIR.angle()
	j.empunhadura.transform = Transform2D(twist,Vector2.ZERO)
	_fit(j,0.0)

# Resolver os dois segmentos no espaço do tronco mesmo durante sua torção.
func _reach(shoulder: Node2D, upper: Node2D, elbow: Node2D, hand: Node2D,
	goal: Vector2, side: float, w: float) -> void:
	var u := upper.position + elbow.position
	var v := hand.position
	var line := goal - shoulder.position
	var d := clampf(line.length(), absf(u.length()-v.length())+0.01, u.length()+v.length()-0.01)
	var bend := acos(clampf((u.length_squared()+d*d-v.length_squared())/(2.0*u.length()*d),-1,1))
	var a := line.angle() + side * bend
	var b := (line.normalized()*d - Vector2.from_angle(a)*u.length()).angle()
	shoulder.rotation = lerp_angle(shoulder.rotation, a-u.angle(), w)
	upper.rotation *= 1.0-w
	elbow.rotation = lerp_angle(elbow.rotation, b-v.angle()-a+u.angle(), w)

func _iron_angle(target_y: float) -> float:
	var rise := target_y + FEET.y - HeavyStrike.IRON_HAND.y
	return asin(clampf(rise / _iron_edge.length(), -0.43, 0.16)) - _iron_edge.angle()

func iron_reach(target_y: float) -> float:
	var edge := _iron_edge.rotated(_iron_angle(target_y))
	return HeavyStrike.IRON_HAND.x - FEET.x + HeavyStrike.BRACE_STEP + edge.x

func solve(actor: Dictionary, t: float, heavy: bool, origin: Vector2, scale: float, compact: bool = false) -> void:
	var j: Dictionary = actor.bones
	var rest: Dictionary = actor.rest_pos
	var rig: Node2D = actor.rig
	var chest: Node2D = j.tronco
	var right: Node2D = j.mao_dir
	var left: Node2D = j.mao_esq
	var w := smoothstep(0,0.103 if heavy and not compact else 0.134,t) * (1.0-smoothstep(0.80,1.035,t))
	var iron: bool = not compact and actor.meta.get("card_id", "") == "kaelen_iron_slash"
	if iron:
		w = smoothstep(0.0, 0.114, t) * (1.0 - smoothstep(0.825, 1.035, t))
	left.position = Vector2(rest.mao_esq).normalized()*lerpf(Vector2(rest.mao_esq).length(),217.0,w)
	var targets: Array = actor.meta.get("targets",[])
	var target_y := float(targets[0].y) if not targets.is_empty() else origin.y-265.0
	var key: Vector3
	if iron:
		key = HeavyStrike.iron_pose(t, rad_to_deg(_iron_angle((target_y - origin.y) / scale)))
	else:
		key = HeavyStrike.sample(t,target_y,origin.y,scale,heavy,compact)
	var grip := Vector2(key.x,key.y)
	var angle := key.z
	# Aço, guarda e antebraço ocupam o mesmo plano do início ao fim.
	# A pose abre espaço à frente do rosto sem alternar a profundidade.
	var inv := chest.global_transform.affine_inverse()*rig.global_transform
	# A mão de trás deve alcançar o pomo durante a elevação. Ajustar
	# a trajetória comum antes de resolver os cotovelos, sem esticar braços.
	var gap := Vector2.from_angle(deg_to_rad(angle))*DIR.length()*HANDLE_SCALE
	var rear: Vector2 = j.ombro_esq.position
	var reach: float = (j.braco_esq.position+j.antebraco_esq.position).length()+j.mao_esq.position.length()-2.0
	grip = inv.affine_inverse()*(rear+(inv*(grip-gap)-rear).limit_length(reach))+gap
	_reach(j.ombro_dir,j.braco_dir,j.antebraco_dir,right,inv*grip,1.0,w)
	var held := rig.to_local(right.global_position)
	var pommel := held - gap
	_reach(j.ombro_esq,j.braco_esq,j.antebraco_esq,left,inv*pommel,1.0,w)
	grip_error = rig.to_local(left.global_position).distance_to(pommel)
	var twist := deg_to_rad(angle) - DIR.angle()
	var axis := rig.global_transform * Transform2D(twist,held)
	right.rotation += wrapf(axis.get_rotation()-right.global_rotation,-PI,PI) * w
	left.rotation += wrapf(axis.get_rotation()-left.global_rotation,-PI,PI) * w
	# Interpolar a direção do aço no palco. No espaço local, dobrar o
	# cotovelo durante a troca de pegada também faria a lâmina girar.
	var face := lerp_angle(_rest_axis,axis.get_rotation()+DIR.angle(),w)
	var world := Transform2D(face-DIR.angle(),Vector2.ONE*rig.global_transform.x.length(),0.0,right.global_position)
	j.empunhadura.transform = right.global_transform.affine_inverse()*world
	_fit(j,w,t,not compact,heavy)
