extends RefCounted
## D10H. Uma fase por ação. O avanço no palco não altera a amostragem da pose.
const HIT := 0.48
const IRON_HAND := Vector2(1068, 624)
const BRACE_STEP := 58.0
const REST := Vector2(530,665)
const BACK := Vector2(325.93,1466)
const LEAD := Vector2(730.12,1403)
# Movimentos adaptados de HumanM@Attack2H01 para a anatomia 2D do Kaelen.
# Queda do quadril, inclinação relativa, rotação do ombro e elevação da guarda.
const BODY := [
	Vector4(0.0,0.0,0.000,0.000), Vector4(16.4,1.2,0.012,0.034), Vector4(32.9,0.3,-0.052,0.168),
	Vector4(33.9,-5.7,-0.252,0.447), Vector4(25.3,-14.3,-0.479,0.754), Vector4(13.1,-20.0,-0.588,0.920),
	Vector4(3.6,-23.1,-0.600,0.987), Vector4(-3.0,-24.3,-0.600,0.994), Vector4(-3.8,-23.9,-0.599,0.983),
	Vector4(19.7,-16.8,-0.501,0.981), Vector4(75.8,3.0,-0.016,0.844), Vector4(139.4,18.2,0.725,0.193),
	Vector4(163.9,21.7,0.992,-0.355), Vector4(168.3,21.8,1.000,-0.500), Vector4(172.5,21.0,0.999,-0.573),
	Vector4(174.9,20.1,0.986,-0.601), Vector4(174.2,19.6,0.972,-0.616), Vector4(170.0,19.4,0.967,-0.620),
	Vector4(162.8,19.3,0.964,-0.620), Vector4(152.8,19.3,0.954,-0.620), Vector4(140.3,19.0,0.929,-0.620),
	Vector4(126.3,18.3,0.881,-0.620), Vector4(111.9,17.3,0.803,-0.620), Vector4(98.3,15.7,0.701,-0.615),
	Vector4(86.1,13.9,0.589,-0.570), Vector4(73.6,11.7,0.476,-0.487), Vector4(59.6,9.4,0.364,-0.385),
	Vector4(44.7,7.0,0.261,-0.277), Vector4(30.1,4.8,0.171,-0.179), Vector4(17.4,2.8,0.099,-0.102),
	Vector4(7.9,1.3,0.046,-0.046), Vector4(2.2,0.4,0.013,-0.013), Vector4(0.0,0.0,0.000,0.000)
]

static func _window(t: float, a: float, b: float, c: float, d: float) -> float:
	return smoothstep(a,b,t)*(1.0-smoothstep(c,d,t))

static func _body(t: float) -> Vector4:
	# O contato da mão com a extensão máxima cai na amostra 34/96 do FBX.
	var f := t*34.0/HIT if t<HIT else 34.0+(t-HIT)*62.0/0.55
	var u := clampf(f/3.0,0.0,BODY.size()-1.0)
	var i := mini(floori(u),BODY.size()-2)
	var a: Vector4 = BODY[i]
	return a.cubic_interpolate(BODY[i+1],BODY[maxi(i-1,0)],BODY[mini(i+2,BODY.size()-1)],u-i)

static func stance(t: float, heavy: bool, distance: float, middle: bool, compact: bool = false, iron: bool = false) -> Dictionary:
	var k := _body(t)
	var load := _window(t,0.025,0.186,0.198,0.356)
	var coil := _window(t,0.101,0.285,0.326,0.456)
	var drive := smoothstep(0.267, HIT if iron else 0.504, t)
	var plant := smoothstep(0.224,0.439,t)
	var chase := smoothstep(0.308,0.556,t)
	var back := smoothstep(0.658,0.979,t)
	var pull := smoothstep(0.643,0.858,t)
	var close := smoothstep(0.736,0.978,t)
	var brace := _window(t,0.337,0.479,0.528,0.781)
	var recoil := _window(t,0.675,0.868,0.875,1.025)
	var stride := minf(distance,531.0 if heavy else 455.0)
	var retreat := smoothstep(0.738,0.854,t)
	var settle := 0.0
	var finish_step := 0.0
	if not compact:
		# Recuo em três apoios. A bota de trás segura o peso durante
		# a passada da frente e termina de recolher quando ela pousa.
		retreat = smoothstep(0.674,0.938,t)
		pull = smoothstep(0.644,0.743,t)
		close = smoothstep(0.743,0.895,t)
		finish_step = smoothstep(0.895,0.993,t)
		back = smoothstep(0.687,0.972,t)
		recoil = _window(t,0.66,0.754,0.835,1.016)
		settle = _window(t,0.754,0.883,0.895,1.037)
	var leap := (distance-stride)*smoothstep(0.312,0.439,t)*(1.0-retreat)
	var x := leap+stride*drive*(1.0-back)-(108.0 if heavy else 83.0)*load
	var sink := k.x*(0.94 if heavy else 0.88) + 85.0*load+36.0*brace
	sink += (111.0 if middle else 92.0)*_window(t,0.14,0.295,0.368,0.463)
	var reach := 151.0 if heavy else 144.0
	var lead := LEAD+Vector2(leap+(stride+reach)*plant*(1.0-close),
		-98.0*sin(PI*plant)-72.0*sin(PI*close))
	var rear := BACK+Vector2(leap+(stride-144.0)*chase*(1.0-pull),
		-68.0*sin(PI*chase)-61.0*sin(PI*pull))
	if not compact:
		var rest_step := maxf(stride-144.0,0.0)*0.52
		rear.x += rest_step*(pull-finish_step)
		rear.y += 21.0*sin(PI*pull)-35.0*sin(PI*finish_step)
		lead.y += 24.0*sin(PI*close)
		sink += 18.0*_window(t,0.654,0.735,0.786,0.857)
	var hip := REST + Vector2(x+BRACE_STEP*brace,sink+39.0*recoil)
	var lean := k.y*(0.84 if heavy else 0.74) + (19.0 if heavy else 15.0)*brace + 6.0*load-6.0*recoil
	# No corte central o quadril avança sob o peito. O ombro não mergulha
	# junto com a lâmina quando a mão freia à altura do cinto.
	if heavy:
		lean += 10.0*coil - 14.0*brace
	var arm_up := smoothstep(0.14,0.96,k.w)
	var turn := maxf(k.z,0.0)
	var near := Vector2(160 if heavy else 111,-26)*arm_up + Vector2(126,-14)*turn
	var toe := _window(t,0.216,0.326,0.404,0.599)
	var heel := _window(t,0.676,0.754,0.776,0.903)
	if not compact:
		heel = _window(t,0.682,0.738,0.757,0.885)
	var cloth := 23.0*_window(t,0.311,0.455,0.504,0.665)-13.0*_window(t,0.507,0.667,0.71,0.938)+5.0*settle
	var hem := cloth
	if heavy and not compact:
		# A barra é mais pesada que a ponta do lenço e assenta depois.
		hem = 23.0*_window(t,0.348,0.492,0.539,0.703) \
			-14.0*_window(t,0.550,0.724,0.770,0.934) \
			+5.0*_window(t,0.824,0.926,0.938,1.04)
	var billow := 0.0
	if not compact:
		billow = _window(t,0.398,0.538,0.550,0.697)-0.57*_window(t,0.62,0.779,0.797,0.955)
		billow += 0.19*_window(t,0.887,0.958,0.96,1.039)
	return {"hip":hip, "lean":lean,
		"rear":{"pos":rear,"pitch":21.0*toe-6.0*sin(PI*pull)-4.0*sin(PI*finish_step),"pivot_toe":true},
		"front":{"pos":lead,"pitch":-14.0*sin(PI*plant)+12.0*heel,"pivot_toe":false},
		"near":near+Vector2(63,-12)*_window(t,0.371,0.438,0.450,0.521),
		"far":Vector2(-41,-25)*arm_up+Vector2(-85,-12)*turn,
		"gaze":-4.0*coil+3.0*brace-2.0*load,
		"cloth":cloth, "hem":hem, "billow":billow}

# A tomada acompanha todo o plano de combate. O piso fica praticamente
# fixo e a espada passa pela vertical com seu comprimento real nas duas fases.
static func framing(t: float, slot: int) -> Transform2D:
	const width := [0.174, 0.202, 0.145]
	var w := float(width[slot])*_window(t,0.0,0.208,0.402,0.742)
	var pivot := Vector2(960,770)
	return Transform2D(0.0,Vector2.ONE*(1.0-w),0.0,pivot*w)

static func _arc(a: Vector3,b: Vector3,c: Vector3,d: Vector3,t: float) -> Vector3:
	return a.bezier_interpolate(b,c,d,clampf(t,0.0,1.0))

# Vista lateral espelhada da referência. Cada vetor descreve a mão
# junto à guarda em pixels da pintura e a direção absoluta do fio em graus.
static func _central(t: float, aim: float) -> Vector3:
	var low := Vector3(649,714,24)
	var lead := Vector3(884,598,-44)
	var high := Vector3(599,159,-145)
	var through := Vector3(1032,475,-37+0.45*aim)
	var contact := Vector3(1102,573,aim)
	var brake := Vector3(987,838,8.6)
	if t < 0.145:
		return _arc(low,Vector3(723,758,18),Vector3(873,689,6),lead,t/0.145)
	if t < 0.304:
		return _arc(lead,Vector3(896,498,-99),Vector3(622,165,-143),high,(t-0.145)/0.159)
	if t < 0.452:
		return _arc(high,Vector3(578,153,-147),Vector3(902,382,-112),through,(t-0.304)/0.148)
	if t < HIT:
		return _arc(through,Vector3(1057,493,through.z+(through.z+112)*0.19),Vector3(1092,541,aim-11.0),contact,(t-0.452)/(HIT-0.452))
	# A lâmina segue o impacto, os braços cedem até o cinto e o peito
	# inicia a volta antes da ponta. As tangentes coincidem nas emendas.
	var follow := Vector3(1101,670,clampf(11.6+aim*0.22,6.0,12.1))
	if t < 0.514:
		var impulse := (contact-Vector3(1092,541,aim-11.0))*(0.034/(HIT-0.452))
		return _arc(contact,contact+impulse,follow+Vector3(9,-28,-0.4),follow,(t-HIT)/0.034)
	if t < 0.610:
		return _arc(follow,follow+Vector3(-9,28,0.4)*(0.096/0.034),
			brake+Vector3(15,0,1.6),brake,(t-0.514)/0.096)
	var guard := Vector3(965,774,3.2)
	if t < 0.722:
		return _arc(brake,brake-Vector3(17.5,0,1.867),guard+Vector3(12,28,0.6),guard,(t-0.610)/0.112)
	return _arc(guard,guard-Vector3(12,28,0.6)*(0.266/0.112),
		Vector3(813,607,12),low,(t-0.722)/0.266)

# Golpe de Ferro. Cada ponto fixa o centro da mão junto à guarda no
# desenho original e o ângulo do aço. As tangentes estão em unidades/s.
# A entrada e a saída de cada pose compartilham a mesma velocidade.
static func iron_pose(t: float, aim_degrees: float) -> Vector3:
	const times := [0.0, 0.11, 0.26, 0.327, 0.412, HIT, 0.568, 0.65, 0.807, 1.035]
	const poses := [
		Vector3(649,714,24), Vector3(676,568,-27), Vector3(645,235,-134),
		Vector3(641,220,-145), Vector3(867,337,-99), Vector3(IRON_HAND.x,IRON_HAND.y,0),
		Vector3(1016,784,31), Vector3(922,809,34), Vector3(775,663,12), Vector3(649,714,24)
	]
	const velocities := [
		Vector3.ZERO, Vector3(220,-2100,-720), Vector3(-175,-520,-260),
		Vector3(520,230,150), Vector3(3340,3550,1570), Vector3(1240,2750,560),
		Vector3(-1020,760,175), Vector3(-920,-140,-68), Vector3(-880,-160,-45), Vector3.ZERO
	]
	var section := 0
	while section < times.size() - 2 and t > times[section + 1]:
		section += 1
	var span: float = times[section + 1] - times[section]
	var u := clampf((t - float(times[section])) / span, 0.0, 1.0)
	var a: Vector3 = poses[section]
	var b: Vector3 = poses[section + 1]
	var pose := _arc(a, a + velocities[section] * span / 3.0, b - velocities[section + 1] * span / 3.0, b, u)
	pose.z += aim_degrees * _window(t, 0.40, HIT, HIT, 0.61)
	return pose

static func iron_weight(body: Dictionary, t: float) -> void:
	var gather := _window(t, 0.028, 0.178, 0.212, 0.365)
	var lift := _window(t, 0.13, 0.274, 0.328, 0.446)
	var brake := _window(t, HIT, 0.57, 0.626, 0.77)
	body.hip += Vector2(-33, 26) * gather + Vector2(16, 26) * brake
	body.lean += -5.5 * gather + 4.5 * brake
	body.near += Vector2(-46, -40) * lift
	body.far += Vector2(28, -28) * lift
	body.cloth += 8.0 * _window(t, 0.395, 0.504, 0.543, 0.686)

# O modo reduzido conserva a guarda frontal, sem abrir o enquadramento.
static func sample(t: float, target_y: float, floor_y: float, scale: float, heavy: bool, compact: bool = false) -> Vector3:
	var k := _body(t)
	var h := clampf(k.w,0.0,1.0)
	var turn := smoothstep(0.315,0.491,t)
	var load := smoothstep(0.0,0.127,t)
	var y := 573.0 if heavy else 624.0
	var aim := rad_to_deg(asin(clampf((target_y-floor_y+(1466.0-y)*scale)/(812.0*scale),-0.43,0.16)))
	if heavy and not compact:
		return _central(t,aim)
	var p := Vector2(649,714).lerp(Vector2(770,765),load)
	p.x += 134.0*h+46.0*sin(PI*h)
	p.y -= (509.0 if heavy else 397.0)*h
	if heavy:
		var fold_up := _window(t,0.210,0.304,0.319,0.398)
		p += Vector2(-215,-110)*fold_up
	var angle := lerpf(24.0,8.0,load)
	angle = lerpf(angle,-21.0 if heavy else -29.0,smoothstep(0.156,0.325,t))

	if t<=HIT:
		p.x = lerpf(p.x,1108.0 if heavy else 1068.0,turn)
		var drop := smoothstep(0.350,0.512,t)/smoothstep(0.350,0.512,HIT)
		p.y = lerpf(lerpf(p.y,268.0 if heavy else 377.0,smoothstep(0.326,0.389,t)),y,drop)
		var whip := smoothstep(0.333,0.443,t)
		var from := -44.0 if heavy else -36.0
		angle = lerpf(angle,from,whip)

		# Trazer o fio ao plano do alvo logo antes do impacto.
		var release := clampf((t-0.421)/(HIT-0.421),0.0,1.0)
		angle = lerpf(angle,aim,release*release*(1.72-0.72*release))

	else:
		var cut := clampf((t-HIT)/(0.09 if heavy else 0.08),0.0,1.0)
		var follow := 1.0-pow(1.0-cut,2.0)
		var fold := smoothstep(0.496,0.601,t)
		p.x = lerpf(1102.0 if heavy else 1063.0,1008.0 if heavy else 980.0,fold)
		p.y = lerpf(y,723.0 if heavy else 790.0,follow)
		angle = lerpf(aim,51.5 if heavy else 28.0,follow)

		var recover := smoothstep(0.605,0.955,t)
		var open := sin(PI*recover)
		angle = lerpf(angle,22.0,recover)-22.0*open
		p = p.lerp(Vector2(649,714),recover)
		p.y -= 88.0*open
		if not compact:
			# Manter o pomo à frente da couraça até a abertura da mão.
			p += Vector2(128,42)*_window(t,0.624,0.802,0.816,0.966)

	# Reduzir a inclinação na vista mais alta sem alterar o tamanho físico da arma.
	var max_rise := (floor_y-86.0)/scale - 1466.0 + p.y
	var projected := 892.0
	angle = maxf(angle,-rad_to_deg(asin(clampf(max_rise/projected,0.0,1.0))))
	return Vector3(p.x,p.y,angle)
