extends Node2D
## A nave recebe os contatos já apresentados. Não lê intenções nem resolve dano.
const VAULT := preload("res://assets/mare/vault.png")
const WATER := preload("res://assets/mare/vault.gdshader")
const Chamber := preload("res://scripts/d1/HeraldAudio.gd")
const CLAPPER := Vector2(965,395)
const GROUND := Vector2(965,573)
const FROST := Color("aaf6ff")
const HONEY := Color("ffe1a3")
const CRACKS := [
	[Vector2(1019,330),Vector2(1012,313),Vector2(1005,306),Vector2(1007,288),Vector2(987,273),Vector2(993,252),
		Vector2(982,243),Vector2(996,223),Vector2(990,197),Vector2(1005,180),Vector2(992,167),Vector2(1002,141),
		Vector2(1001,136),Vector2(1021,108),Vector2(1015,89)],
	[Vector2(987,273),Vector2(953,284),Vector2(923,274),Vector2(909,281),Vector2(894,277),Vector2(872,290),Vector2(869,317),Vector2(858,335)],
	[Vector2(996,223),Vector2(1013,211),Vector2(1031,211),Vector2(1045,190),Vector2(1059,193),Vector2(1075,182)],
	[Vector2(990,197),Vector2(969,187),Vector2(951,153),Vector2(931,154),Vector2(927,140),Vector2(906,127),Vector2(901,98)],
	[Vector2(1005,306),Vector2(1046,292),Vector2(1058,298),Vector2(1071,274),Vector2(1089,271),Vector2(1108,246)],
	[Vector2(923,274),Vector2(915,246),Vector2(896,237),Vector2(888,224),Vector2(876,226),Vector2(855,207)]
]
const THRESHOLDS := [0.0,0.24,0.425,0.54,0.668,0.83]
var water := ShaderMaterial.new()
var sound := Chamber.new()
var halo := GradientTexture2D.new()
var clock := 0.0
var damage := 0.0
var shown := 0.0
var severity := 0.0
var age := 3.0
var crack_age := 3.0
var victory_age := -1.0
var reduced := false

func _ready() -> void:
	name = "HeraldArena"
	var sky := Sprite2D.new()
	sky.centered = false
	sky.scale = Vector2(1920,1080)/VAULT.get_size()
	sky.texture = VAULT
	water.shader = WATER
	sky.material = water
	sky.show_behind_parent = true
	add_child(sky)
	halo.fill = GradientTexture2D.FILL_RADIAL
	halo.fill_from = Vector2(0.5,0.5)
	halo.fill_to = Vector2(1,0.5)
	halo.width = 196
	halo.height = 196
	halo.gradient = Gradient.new()
	halo.gradient.set_color(0,Color.WHITE)
	halo.gradient.set_color(1,Color(1,1,1,0))
	halo.gradient.add_point(0.46,Color(1,1,1,0.18))
	add_child(sound)

func hit(strong: bool) -> void:
	age = 0
	severity = 1.0 if strong else 0.59
	queue_redraw()

func health(hp: int, capacity: int) -> void:
	if capacity<=0:
		return
	var value := 1.0-clampf(float(hp)/capacity,0,1)
	if damage<0.50 and value>=0.50:
		crack_age = 0
		sound.crack()
	damage = value
	queue_redraw()

func victory() -> void:
	if victory_age<0:
		victory_age = 0.0
		sound.release()
		health(0,1)
		hit(true)

func advance(delta: float, still: bool) -> void:
	var change := still!=reduced or not is_equal_approx(damage,shown)
	reduced = still
	clock += delta if not still else 0.0
	age += delta
	crack_age += delta
	if victory_age>=0:
		victory_age += delta
	shown = damage if still else move_toward(shown,damage,delta*1.9)
	if still and not change and victory_age<0:
		return
	water.set_shader_parameter("seconds",clock if not still else 0.0)
	water.set_shader_parameter("strike",severity*exp(-age*1.92) if not still else 0.0)
	water.set_shader_parameter("radius",age*1034.0)
	water.set_shader_parameter("damage",shown)
	water.set_shader_parameter("freedom",1.0 if still and victory_age>=0 else smoothstep(0,1.23,victory_age))
	queue_redraw()

func _glow(p: Vector2, w: float, h: float, c: Color) -> void:
	draw_texture_rect(halo,Rect2(p-Vector2(w,h)*0.5,Vector2(w,h)),false,c)

func _fissure(path: Array, unit: float, width: float, tint: Color, heat: float) -> void:
	if unit<=0:
		return
	var n := unit*(path.size()-1)
	var line := PackedVector2Array()
	for i in path.size():
		if i>n:
			line.append(path[i-1].lerp(path[i],n-i+1))
			break
		line.append(path[i])
	if line.size()<2:
		return
	draw_polyline(line,Color(tint,0.093+heat*0.16),width*8,true)
	draw_polyline(line,Color(tint,0.32+heat*0.26),width*3.7,true)
	draw_polyline(line,Color("06111e"),width*2.2,true)
	draw_polyline(line,tint,width,true)
	_glow(line[-1],51,59,Color(tint,0.21+heat*0.57))

func _draw() -> void:
	var pulse := 0.0 if reduced else severity*exp(-age*3.9)
	var heat := pulse if reduced else maxf(pulse,exp(-crack_age*2.35))
	var dusk := smoothstep(0.33,0.88,shown)
	var tint := FROST.lerp(HONEY,dusk)
	_glow(CLAPPER,242+209*pulse,157+153*pulse,Color(tint,0.16+0.61*pulse))
	_glow(GROUND,659,107,Color(tint,0.17+0.38*pulse))
	for j in CRACKS.size():
		var u := smoothstep(THRESHOLDS[j],THRESHOLDS[j]+(0.51 if j==0 else 0.17),shown)
		_fissure(CRACKS[j],u,3.35 if j==0 else 2.05,tint,heat)
	if reduced:
		return
	# Sal em suspensão, água que pinga da borda e estilhaços de bronze.
	for i in 46:
		var pt := Vector2(fposmod(134.6*i+13*sin(clock+i),1760.0)+80,fposmod(71.7*i-31.6*clock,398)+117)
		var a := 0.25+0.22*cos(1.2*i+clock*2.27)
		draw_circle(pt,1.1+i%3*0.39,Color(tint,a),true,-1,true)
		_glow(pt,16,16,Color(tint,a*0.56))
	for i in 6:
		var u := fposmod(clock*0.64+i*1.81,3.0)
		var p := Vector2(790+i*69,385)
		if u<0.33:
			p.y += 1680*u*u
			draw_line(p,p+Vector2(0,10),Color(FROST,0.64),1.9,true)
		elif u<0.99:
			draw_set_transform(Vector2(p.x,573),0,Vector2(1,0.16))
			draw_arc(Vector2.ZERO,5+(u-0.33)*173,0,TAU,42,Color(FROST,0.53*(0.99-u)),2.5,true)
	draw_set_transform(Vector2.ZERO)
	if age<0.87:
		draw_set_transform(GROUND,0,Vector2(1,0.17))
		draw_arc(Vector2.ZERO,39+age*992,0,TAU,96,Color(tint,0.75*pulse),6.3,true)
		draw_set_transform(Vector2.ZERO)
	if victory_age>=0:
		_shards(victory_age,46)
	elif crack_age<1.25:
		_shards(crack_age,19)

func _shards(t: float, count: int) -> void:
	for i in count:
		var u := t-(i%13)*0.024
		if u<=0:
			continue
		var dx := sin(i*1.78)
		var p := Vector2(972+126*dx+dx*u*(212+i%8*23),278-162*(i%4)*u+884*u*u)
		if p.y>565:
			continue
		var tip := Vector2.from_angle(i*2.62+u*8.54)*(3.0+i%8)
		draw_colored_polygon(PackedVector2Array([p-tip,p+tip,p+tip.orthogonal()*0.45]),HONEY)
		_glow(p,27,31,Color(HONEY,0.47))
