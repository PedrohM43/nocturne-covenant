extends RefCounted
## O punho guia a arma, o pomo guia a segunda mão. Posições no espaço da pintura.
const FEET := Vector2(520, 1466)
const EDGE := Vector2(541,392) - Vector2(32.83,29.83)
const HILT := Vector2(3,20)
const GRIP_GAP := 87.0
const STEEL := 1.20
var _fist: Sprite2D
var _arm_z := 0
var _open: Sprite2D
var _forearm: Sprite2D
var grip_error := 0.0

func _grasp(j: Dictionary, locked: bool) -> void:
	if not is_instance_valid(_fist):
		_open = j.mao_esq.find_children("*","Sprite2D",false,false)[0]
		_forearm = j.antebraco_esq.find_children("*","Sprite2D",false,false)[0]
		var right: Sprite2D = j.mao_dir.find_children("*","Sprite2D",false,false)[0]
		_arm_z = _forearm.z_index
		_fist = right.duplicate() as Sprite2D
		_fist.name = "ManoplaPomo"
		j.mao_esq.add_child(_fist)
	_fist.visible = locked
	_open.visible = not locked
	_forearm.z_index = _fist.z_index - 5 if locked else _arm_z

# Alongar apenas o eixo do aço, deixando a guarda e a largura intactas.
func _steel(j: Dictionary, rest: Dictionary, twist: float) -> void:
	var a := EDGE.angle()
	j.espada.transform = Transform2D(twist+a, Vector2(STEEL,1), 0, rest.espada) * Transform2D(-a, Vector2.ZERO)

func rest_weapon(j: Dictionary, rest: Dictionary, twist: float) -> void:
	_grasp(j, false)
	j.empunhadura.transform = Transform2D(0, HILT)
	_steel(j, rest, twist)

func stride(actor: Dictionary, origin: Vector2, scale: float, t: float, reduced: bool) -> float:
	var targets: Array = actor.meta.get("targets",[])
	if targets.is_empty():
		return 0.0
	var dx: float = targets[0].x - origin.x
	var step := clampf(dx - 357.0, 55.0, 1090.0)
	var excess := step / scale - 728.0
	if reduced:
		excess = minf(excess, 0.0)
	return excess * smoothstep(0.19,0.425,t) * (1.0-smoothstep(0.655,0.985,t))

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

func solve(actor: Dictionary, t: float, heavy: bool, origin: Vector2, scale: float) -> void:
	var j: Dictionary = actor.bones
	var rest: Dictionary = actor.rest_pos
	var rig: Node2D = actor.rig
	var chest: Node2D = j.tronco
	var right: Node2D = j.mao_dir
	var left: Node2D = j.mao_esq
	var w := smoothstep(0,0.175,t) * (1.0-smoothstep(0.80,1.035,t))
	var lift := smoothstep(0.06,0.266,t)
	var extend := smoothstep(0.30 if heavy else 0.265,0.48,t)
	var settle := smoothstep(0.48,0.645,t)
	var gather := smoothstep(0.647,0.85,t)
	var shoulder_y := maxf(550.0, FEET.y + (115.0-origin.y)/scale + 885.0)
	var grip := Vector2(685,733).lerp(Vector2(718 if heavy else 684,shoulder_y), lift)
	grip = grip.lerp(Vector2(848,537),extend).lerp(Vector2(731,706 if heavy else 661),settle)
	grip = grip.lerp(Vector2(655,741),gather)
	# A posição central fica mais ao fundo. Armar pela diagonal para
	# preservar o comprimento da lâmina sem invadir a faixa superior.
	var guard := -102.0 if heavy else -84.0
	if int(actor.get("slot",-1))==1:
		guard = -63.0 if heavy else -55.0
	var angle := lerpf(14.0,guard,lift)
	var targets: Array = actor.meta.get("targets",[])
	var aim := -6.0
	if not targets.is_empty():
		aim = clampf(rad_to_deg(asin(clampf((targets[0].y-origin.y+929.0*scale)/(828.0*scale),-0.35,0.13))),-18,6)
	# A velocidade atravessa o contato. A desaceleração ocorre na saída.
	var start := 0.338 if heavy else 0.31
	var end := 0.61 if heavy else 0.585
	var progress := clampf((t-start)/(end-start),0,1)
	var contact := (0.48-start)/(end-start)
	var low := 44.0 if heavy else 34.0
	var rise := (aim-angle)/(low-angle)
	# Trecho linear central para não parar duas vezes sobre a vítima.
	var k := (rise - smoothstep(0,1,contact))/(contact*contact*(1.0-contact)*(1.0-contact))
	var shape := smoothstep(0,1,progress) + k*progress*progress*(1.0-progress)*(1.0-progress)
	angle = lerpf(lerpf(angle,low,shape),18.0,gather)
	var inv := chest.global_transform.affine_inverse()*rig.global_transform
	# A mão de trás deve alcançar o pomo durante a elevação. Ajustar
	# a trajetória comum antes de resolver os cotovelos, sem esticar braços.
	var gap := Vector2.from_angle(deg_to_rad(angle))*GRIP_GAP
	var rear: Vector2 = j.ombro_esq.position
	var reach: float = (j.braco_esq.position+j.antebraco_esq.position).length()+j.mao_esq.position.length()-2.0
	grip = inv.affine_inverse()*(rear+(inv*(grip-gap)-rear).limit_length(reach))+gap
	_reach(j.ombro_dir,j.braco_dir,j.antebraco_dir,right,inv*grip,1.0,w)
	var held := rig.to_local(right.global_position)
	var pommel := held - gap
	_reach(j.ombro_esq,j.braco_esq,j.antebraco_esq,left,inv*pommel,-1.0,w)
	grip_error = rig.to_local(left.global_position).distance_to(pommel)
	var twist := deg_to_rad(angle) - EDGE.angle()
	var axis := rig.global_transform * Transform2D(twist,held)
	right.rotation += wrapf(axis.get_rotation()-right.global_rotation,-PI,PI) * w
	left.rotation += wrapf(axis.get_rotation()-left.global_rotation,-PI,PI) * w
	_grasp(j, w > 0.87)
	var locked := right.global_transform.affine_inverse()*axis*Transform2D(0,HILT)
	j.empunhadura.transform = Transform2D(0,HILT).interpolate_with(locked,w)
	_steel(j,rest,0.0)
