extends Node2D
## Caderno do Vigia sobre a poça. A ponta e o grafite percorrem a mesma polilinha.
const Paper := preload("res://scripts/ui/WatchPaper.gd")
const HAND := preload("res://assets/mare/pencil.png")
const CRAB := Vector2(488,324)
const STAR := Vector2(826,325)
const NIB := Vector2(168,762)
const CHARCOAL := Color("382723")
const RUST := Color("9a341f")
const HAT := [
	[Vector2(-82,-58),Vector2(-77,-85),Vector2(-74,-119),Vector2(-72,-144),
		Vector2(-68,-151),Vector2(-37,-160),Vector2(13,-165),Vector2(47,-163),
		Vector2(54,-159),Vector2(65,-129),Vector2(74,-99),Vector2(85,-75)],
	[Vector2(84,-74),Vector2(95,-71),Vector2(89,-65),Vector2(60,-67),Vector2(13,-64),
		Vector2(-35,-59),Vector2(-84,-50),Vector2(-94,-52),Vector2(-85,-58),
		Vector2(-52,-65),Vector2(7,-71),Vector2(60,-74),Vector2(86,-73)],
	[Vector2(-69,-143),Vector2(-40,-150),Vector2(-4,-154),Vector2(36,-157),Vector2(55,-155)],
	[Vector2(-74,-105),Vector2(-94,-99),Vector2(-96,-83),Vector2(-73,-50),Vector2(-52,-41),
		Vector2(-25,-37),Vector2(22,-38),Vector2(58,-46),Vector2(81,-71),Vector2(84,-99),Vector2(72,-110)],
	[Vector2(67,-112),Vector2(74,-114),Vector2(78,-108),Vector2(72,-104),Vector2(66,-109)],
	[Vector2(-53,-132),Vector2(-56,-95),Vector2(-47,-126),Vector2(-47,-93),Vector2(-39,-125),Vector2(-36,-96)]
]
const START := [0.0,0.54,1.06,1.25,1.78,1.98]
const STOP := [0.49,0.99,1.19,1.72,1.92,2.31]
var draw_crab := false
var pencil_time := -1.0
var ink := 0.0
var moving := false
var blot: Array[PackedVector2Array] = []

func _ready() -> void:
	# A triangulação usa sempre o desenho em tamanho natural. No instante em
	# que a tinta aparece, coordenadas minúsculas perderiam precisão no mapa.
	for j in 6:
		var edge := PackedVector2Array()
		for i in 100:
			var a := TAU*i/100.0
			var radius := (124-j*9)*(1+0.1*sin(6*a+j*0.19)+0.05*sin(a*17)+0.04*cos(a*31+j))
			edge.append(Vector2(cos(a)*radius,sin(a)*radius*0.87))
		blot.append(edge)

func pose(shot: String, t: float, still: bool) -> void:
	visible = shot in ["show","leave","chart","scratch","lend","pencil","hat","ready","ink"]
	if not visible:
		return
	draw_crab = shot not in ["show","leave"]
	moving = shot=="pencil" and not still
	pencil_time = t if moving else (3.0 if shot in ["pencil","hat","ready","ink"] else -1.0)
	ink = (1.0 if still else smoothstep(0.56,2.16,t)) if shot=="ink" else 0.0
	var lower := (1.0 if still else smoothstep(0.04,1.36,t)) if shot=="ink" else 0.0
	scale = Vector2.ONE * lerpf(1,0.46,lower)
	rotation = -0.094*lower
	position = Vector2(640,345).lerp(Vector2(590,244),lower) - Vector2(640,345).rotated(rotation)*scale
	modulate = Color.WHITE.lerp(Color("a9ceda"),lower*0.68)
	if shot=="ink" and not still:
		modulate.a = 1.0-smoothstep(2.12,2.93,t)
	queue_redraw()

# O traço recebe uma segunda passada mais fraca na borda.
static func _mark(c: CanvasItem, points: Array, col: Color, width: float, unit := 1.0) -> Vector2:
	var line := PackedVector2Array([points[0]])
	var length := 0.0
	for i in range(1,points.size()):
		length += points[i-1].distance_to(points[i])
	var rest := maxf(0,unit)*length
	for i in range(1,points.size()):
		var a: Vector2 = points[i-1]
		var b: Vector2 = points[i]
		var n := a.distance_to(b)
		if rest < n:
			line.append(a.move_toward(b,rest))
			break
		line.append(b)
		rest -= n
	if unit>0:
		c.draw_polyline(line, Color(col,0.24),width+2.8,true)
		c.draw_polyline(line,col,width,true)
		for p in line:
			c.draw_circle(p,width*0.52,col,true,-1,true)
	return line[-1]

static func portrait(c: CanvasItem, origin: Vector2, size: float, time: float) -> Vector2:
	c.draw_set_transform(origin,-0.043,Vector2.ONE*size)
	# Três pernas. As outras continuam molhadas.
	for i in 3:
		var leg := Vector2(-45+i*42,27+6*absf(sin(i*2)))
		var lean := 50.0*(i-1)
		_mark(c,[leg,leg+Vector2(lean*0.32,18),leg+Vector2(lean*0.89,10),leg+Vector2(lean,39)],RUST,3.1)
	for sign_x in [-1.0,1.0]:
		var claw := []
		for v in [Vector2(64,9),Vector2(92,0),Vector2(94,-20),Vector2(80,-34),Vector2(81,-52),
				Vector2(88,-61),Vector2(99,-39),Vector2(109,-44),Vector2(121,-61),Vector2(124,-42),
				Vector2(113,-21),Vector2(103,-18),Vector2(104,3),Vector2(88,18),Vector2(64,21)]:
			claw.append(Vector2(v.x*sign_x,v.y+8*sign_x))
		c.draw_colored_polygon(PackedVector2Array(claw), Color(RUST,0.15))
		_mark(c,claw,RUST,3.4)
		_mark(c,[Vector2(89*sign_x,-29),Vector2(98*sign_x,-22),Vector2(112*sign_x,-26)],RUST,1.6)
	var shell := []
	for i in 49:
		var a := TAU*i/48.0
		shell.append(Vector2(73*cos(a)+sin(a*11),6+34*sin(a)+1.9*cos(a*7)))
	c.draw_colored_polygon(PackedVector2Array(shell),Color(RUST,0.22))
	_mark(c,shell,RUST,4.0)
	for i in 8:
		var p := Vector2(27+4*i,22-0.29*i*i)
		_mark(c,[p,p+Vector2(-8,9)],Color(RUST,0.62),1.3)
	for eye in [Vector2(-31,-38),Vector2(27,-42)]:
		_mark(c,[eye,eye+Vector2(2,20)],RUST,4.0)
		c.draw_circle(eye,9,Color("ffe5ac"),true,-1,true)
		c.draw_arc(eye,9,0,TAU,22,CHARCOAL,2.4,true)
		c.draw_circle(eye+Vector2(2,-1),4,CHARCOAL,true,-1,true)
	_mark(c,[Vector2(-19,6),Vector2(-7,12),Vector2(9,10),Vector2(17,4)],CHARCOAL,3.3)
	_mark(c,[Vector2(-51,-4),Vector2(-31,-11),Vector2(-16,-12)],RUST,1.9)
	var nib: Vector2 = HAT[0][0]
	for i in HAT.size():
		if time < START[i]:
			if i>0:
				nib = nib.lerp(HAT[i][0],smoothstep(STOP[i-1],START[i],time))
			break
		nib = _mark(c,HAT[i],CHARCOAL,4.4 if i==0 else 3.1, (time-START[i])/(STOP[i]-START[i]))
		if time < STOP[i]:
			break
	c.draw_set_transform(Vector2.ZERO)
	return origin+nib.rotated(-0.043)*size

func _bleed() -> void:
	for j in blot.size():
		var p := clampf(ink*1.55-0.094*j,0,1)
		if p<0.001:
			break
		draw_set_transform(STAR,0,Vector2.ONE*pow(p,0.8))
		draw_colored_polygon(blot[j],Color("0c2d42",0.34+0.085*j))
	draw_set_transform(Vector2.ZERO)
	for i in 47:
		var u := maxf(0,ink*1.42-float(i%11)*0.08)
		if u<0.01:
			continue
		var a := Vector2.from_angle(i*2.4)
		var xy := STAR+a*u*(80+i%8*9)+Vector2(0,u*u*14)
		draw_circle(xy,u*(1.0+i%4),Color("12344d99"),true,-1,true)

func _draw() -> void:
	var sheet := Rect2(-93,-57,1466,825) if draw_crab else Rect2(0,0,1280,720)
	draw_rect(sheet.grow(8),Color("06121d8a"))
	draw_texture_rect(Paper.CHART,sheet,false)
	if not draw_crab:
		Paper.draw_pool(self,Paper.POOL,1.0,1.0)
		return
	Paper.draw_pool(self,STAR,1.05,1.0)
	Paper._sheet(self,Rect2(330,117,307,350),7)
	draw_rect(Rect2(345,131,277,323),Color("622e208e"),false,1.5)
	draw_rect(Rect2(349,135,269,315),Color("6028168e"),false,0.8)
	for p in [Vector2(356,143),Vector2(610,143),Vector2(356,442),Vector2(610,442)]:
		draw_circle(p,2.1,Paper.RED,true,-1,true)
	for i in 3:
		var q := Vector2(412+i*11,414+i*6)
		draw_line(q,q+Vector2(148-i*17,0),Color("743e2496"),2.0,true)
	if ink>0:
		_bleed()
	var point := portrait(self,CRAB,1.0,pencil_time)
	if moving and pencil_time<2.59:
		var lift := smoothstep(2.31,2.62,pencil_time)
		point += Vector2(444,-92)*lift
		draw_set_transform(point,0.33+0.039*sin(11.2*pencil_time)-0.24*lift,Vector2.ONE*0.62)
		draw_texture(HAND,-NIB+Vector2(7,25),Color("2f170f",0.32*(1.0-lift)))
		draw_texture(HAND,-NIB,Color("fff4e5",1.0-lift))
		draw_set_transform(Vector2.ZERO)
