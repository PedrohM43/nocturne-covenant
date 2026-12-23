extends Node2D
## Traços em coordenadas do palco. A câmera move o arco e os personagens juntos.
## Sem temporizadores de cena, sem consumo do gerador aleatório da campanha.
var strokes: Array[Dictionary] = []
const GOLD := Color("ffc268")
const ICE := Color("74dfff")
const BLOOD := Color("ff384f")

func _ready() -> void:
	z_index = 47
	var light := CanvasItemMaterial.new()
	light.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	material = light

func clear() -> void:
	strokes.clear()
	queue_redraw()

func add(kind: String, origin: Vector2, dest: Vector2, tint: Color, lifetime: float, power := 1.0) -> void:
	strokes.append({"kind":kind, "a":origin,"b":dest,"col":tint,"dur":lifetime,"age":0.0,"power":power})
	queue_redraw()

func advance(dt: float, reduced: bool) -> void:
	if strokes.is_empty():
		return
	if reduced:
		clear()
		return
	for i in range(strokes.size()-1,-1,-1):
		var s := strokes[i]
		s.age += dt
		if s.age >= s.dur:
			strokes.remove_at(i)
	queue_redraw()

func _draw() -> void:
	for s in strokes:
		var u: float = clampf(s.age/s.dur,0.0,1.0)
		var col: Color = s.col
		var p: Vector2 = s.b
		var k: float = s.power
		match s.kind:
			"arc":
				# Laço da arma à criatura. A ponta chega no fim do curso, a cauda acelera.
				var a: Vector2 = s.a
				var bend := clampf(a.distance_to(p)*0.12,32.0,97.0)
				var ctrl := a.lerp(p,0.57) + Vector2(0,-bend)
				var end := 1.0 - pow(1.0-u,1.4)
				var start := u*u*0.91
				var prev := _at(a,ctrl,p,start)
				var alpha := smoothstep(0.0,0.12,u)*k
				for i in range(1,19):
					var f := float(i)/18.0
					var tip := _at(a,ctrl,p,lerpf(start,end,f))
					var width := (1.0+8.0*sin(f*PI))*k
					draw_line(prev,tip,Color(col,0.22*alpha),width*2.4,true)
					draw_line(prev,tip,Color(col,0.58*alpha),width,true)
					draw_line(prev,tip,Color(1.0,0.86,0.74,alpha*0.84),maxf(1.0,width*0.25),true)
					prev = tip
				_flare(prev,col,20.0,alpha)
			"guard", "brace":
				var forming: bool = s.kind == "brace"
				var fade := smoothstep(0.0,0.95,u)*0.57 if forming else 1.0-smoothstep(0.10,1.0,u)
				var r := 138.0 + (12.0*u if forming else 12.0+36.0*(1.0-pow(1.0-u,3.0)))
				var center := p-Vector2(r*0.42,0.0)
				for j in range(32):
					var f := j/32.0
					var edge := sin(PI*f)
					var a := center+Vector2.from_angle(lerpf(-1.32,1.32,f))*r
					var b := center+Vector2.from_angle(lerpf(-1.32,1.32,f+1.0/32.0))*r
					draw_line(a,b,Color(col,0.23*fade*edge),22.0*edge+1.0,true)
					draw_line(a,b,Color(col,0.92*fade),4.5*edge+0.6,true)
					draw_line(a,b,Color(1.0,0.97,0.83,fade),1.5,true)
				draw_arc(center,r-9.0,-1.08,1.08,42,Color(ICE,fade*0.65),1.5,true)
				for j in range(-2,3):
					var gem := center+Vector2.from_angle(j*0.435)*(r-9.0)
					_flare(gem,col,17.0 if j==0 else 8.0,fade)
			"hit":
				var fade := 1.0-smoothstep(0.03,1.0,u)
				var travel := 1.0-pow(1.0-u,3.0)
				var angle := (p-Vector2(s.a)).angle()
				for j in range(11):
					var dir := Vector2.from_angle(angle+2.39996*j)
					var long := 38.0+float(j*29%71)
					var tip := p+dir*long*travel*k+Vector2.DOWN*22.0*u*u
					var tail := tip-dir*(3.0+19.0*fade)*k
					draw_line(tail,tip,Color(col,fade*0.6),4.0*fade+0.3,true)
					draw_line(tail,tip,Color(1.0,0.90,0.65,fade),1.1,true)
				_flare(p,col,(56.0+30.0*travel)*k,fade*fade)

func _at(a: Vector2, c: Vector2, b: Vector2, t: float) -> Vector2:
	return a.lerp(c,t).lerp(c.lerp(b,t),t)

func _flare(p: Vector2, col: Color, radius: float, alpha: float) -> void:
	var x := Vector2(radius,0.0)
	var y := Vector2(0.0,radius*0.60)
	draw_colored_polygon(PackedVector2Array([p-x,p-y*0.10,p-y,p+x*0.08,p+x,p+y*0.10,p+y,p-x*0.08]),Color(col,alpha))
	draw_circle(p,radius*0.085,Color(1.0,0.96,0.86,alpha),true,-1.0,true)
