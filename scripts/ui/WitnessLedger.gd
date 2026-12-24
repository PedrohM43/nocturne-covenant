extends RefCounted
## Marcas nas páginas do livro aberto em 1280 × 720. A lombada fica em x = 640.
const Ink := preload("res://scripts/ui/WitnessInk.gd")
const Paper := preload("res://scripts/ui/WatchPaper.gd")
const BOOK := preload("res://assets/witness/ledger.png")
const SEPIA := Color("502417")
const RED := Color("8b3322")
const NAVY := Color("18355b")
const RULE := Color("773e2a99")
const LEFT := 450.0
const RIGHT := 827.0
var ink := Ink.new()
var promise := preload("res://scripts/ui/CisternNote.gd").new()

func _text(c: CanvasItem, x: float, y: float, words: String, px: int, color := SEPIA, title := false) -> void:
	var font := ThemeUI.title_font() if title else ThemeUI.body_font()
	c.draw_string(font, Vector2(x-160,y), words, HORIZONTAL_ALIGNMENT_CENTER,320,px,color)

func _rule(c: CanvasItem, x: float, y: float, half := 138.0) -> void:
	c.draw_line(Vector2(x-half,y),Vector2(x+half,y),RULE,1.3,true)
	for tip in [-half,half]:
		c.draw_circle(Vector2(x+tip,y),2.5,RULE,true,-1,true)

func _header(c: CanvasItem, x: float, top: String, title: String) -> void:
	_text(c,x,126,top,17,RED,true)
	_rule(c,x,143)
	_text(c,x,190,title,29,SEPIA,true)
	_rule(c,x,215)
	_rule(c,x,471)

func _receipt(c: CanvasItem, x: float, shot: String, t: float) -> void:
	_header(c,x,"Arquivo da Ordem","Recibo")
	_text(c,x,265,"Data",22)
	_rule(c,x,307,104)
	for i in 31:
		var p := Vector2(x-70+(i*43)%106,282+(i*17)%24)
		var v := Vector2(22+(i*7)%17,3-(i*11)%13)
		c.draw_line(p,p+v,Color("95543168"),2,true)
		c.draw_line(p+Vector2.DOWN,p+v+Vector2.DOWN,Color("fff6d8a6"),2,true)
	for i in 8:
		c.draw_circle(Vector2(x-76+i*21,282+(i*23)%19),1.3,Color("8055449b"))
	if shot=="scratch":
		var u := smoothstep(0.0,0.8,t)
		for i in 48:
			var p := Vector2(x-86+i*3.6,281+(i*29)%23)
			c.draw_line(p,p+Vector2(8,-3),Color("fffbe7",u*0.8),1.8,true)
		c.draw_line(Vector2(x-62,305),Vector2(x+42,278),Color("461f157f",u*0.7),2.2,true)
	_text(c,x,361,"Assinatura",19,RED,true)
	ink.sign_book(c,Vector2(x,413),0.78)
	if shot in ["name","compare"]:
		_trace(c,Vector2(x-67,414),t)

func _trace(c: CanvasItem, center: Vector2, t: float) -> void:
	c.draw_set_transform(center, -0.32,Vector2(0.83,1))
	c.draw_arc(Vector2.ZERO,47,-2,-2+6.49*maxf(0.004,smoothstep(0.0,0.85,t)),64,Color("97341abf"),2.6,true)
	c.draw_set_transform(Vector2.ZERO)

func _meal(c: CanvasItem, x: float, compare: bool, t: float) -> void:
	_header(c,x,"Caderno de Maren","Conta da casa")
	_text(c,x,263,"Jantar de Alden",27)
	_text(c,x,296,"Dois pratos de caldo",22)
	_rule(c,x,321,115)
	_text(c,x,361,"Pago por",19,RED,true)
	ink.sign_book(c,Vector2(x,413),0.78)
	if compare:
		_trace(c,Vector2(x-67,414),t)

func _game(c: CanvasItem, show_tile: bool) -> void:
	_header(c,LEFT,"Quarta-feira","Dominó")
	c.draw_line(Vector2(LEFT,233),Vector2(LEFT,361),RULE,1.7,true)
	for i in 2:
		var x := LEFT-78+i*156
		_text(c,x,262,"Alden" if i==0 else "Bento",25)
		_text(c,x,339,"43" if i==0 else "12",65,RED if i==0 else SEPIA)
	_rule(c,LEFT,377)
	_text(c,LEFT,427,"Valendo o jantar",24)
	if not show_tile:
		return
	# Duplo seis guardado na manga da encadernação.
	c.draw_set_transform(Vector2(339,473),0.26,Vector2.ONE)
	c.draw_rect(Rect2(-39,-15,93,46),Color("4a1e189a"))
	c.draw_rect(Rect2(-45,-22,90,45),Color("ffddb0"))
	c.draw_rect(Rect2(-45,-22,90,45),Color("9c542e"),false,2.3,true)
	c.draw_line(Vector2(0,-19),Vector2(0,20),Color("704832"),1.8,true)
	for k in [-33,-12,12,33]:
		for j in [-12,0,12]:
			c.draw_circle(Vector2(k,j),3.6,Color("411d1d"),true,-1,true)
	c.draw_set_transform(Vector2.ZERO)

func _register(c: CanvasItem) -> void:
	_header(c,LEFT,"Ordem da Vigília","Livro de rações")
	var origin := Vector2(LEFT,329)
	for r in [67,74]:
		c.draw_arc(origin,r,0,TAU,84,RED,1.7,true)
	for i in 8:
		var u := Vector2.UP.rotated(i*PI/4)
		var v := u.orthogonal()
		c.draw_colored_polygon(PackedVector2Array([origin+u*57,origin+v*10,origin-u*6,origin-v*10]),Color("943723cb"))
	c.draw_circle(origin,14,Color("f0c78e"),true,-1,true)
	c.draw_circle(origin,9,RED,true,-1,true)
	_text(c,LEFT,447,"Véspera",23,RED,true)

func _count(c: CanvasItem, n: int) -> void:
	_header(c,LEFT,"Conferência do Vigia","Recibos")
	_text(c,LEFT,307,str(n),69,NAVY)
	for i in n:
		var x := LEFT-104+40*(i%6)
		var y := 359 + 42 * floori(i/6.0)
		c.draw_line(Vector2(x+5,y-13),Vector2(x-3,y+11),NAVY,3.5,true)
		c.draw_line(Vector2(x-3,y+11),Vector2(x-7,y+13),NAVY,1.7,true)
	_text(c,LEFT,452,"A mesma assinatura",21,SEPIA)

func _turn(c: CanvasItem, u: float) -> void:
	# A extremidade livre encurva, sobe e troca de face ao passar pela lombada.
	var curl := sin(u*PI)
	var a := PI*smoothstep(0,1,u)
	var strips := 18
	var prev_a := Vector2(640,76)
	var prev_b := Vector2(640,558)
	var shadow_edge := 640 + 344*cos(a) + 21*curl
	c.draw_rect(Rect2(minf(shadow_edge,640),76,absf(640-shadow_edge),480), Color("492718",0.32*curl))
	for i in range(1,strips+1):
		var s := float(i)/strips
		var theta := a+0.54*curl*s
		var x := 640+361*s*cos(theta)
		var y := sin(theta)*s
		var top := Vector2(x,76-45*y-10*s)
		var bottom := Vector2(x,558-34*y-6*s)
		var x0 := 0.515 + 0.237*(s-1.0/strips)
		var x1 := 0.515 + 0.237*s
		if absf(x-prev_a.x)>0.05:
			var mesh := PackedVector2Array([prev_a,top,bottom,prev_b])
			var uv := PackedVector2Array([Vector2(x0,0.15),Vector2(x1,0.15),Vector2(x1,0.724),Vector2(x0,0.724)])
			c.draw_colored_polygon(mesh,Color.WHITE.darkened(0.19*sin(theta)),uv,BOOK)
		prev_a = top
		prev_b = bottom
	c.draw_line(prev_a,prev_b,Color("904a2b8e"),2.2,true)

func paint(c: CanvasItem, shot: String, t: float) -> void:
	match shot:
		"score","last","supper":
			_game(c,shot!="score")
			_meal(c,RIGHT,false,t)
		"receipt","scratch","name":
			_register(c)
			_receipt(c,RIGHT,shot,t)
		"compare":
			_meal(c,LEFT,true,t)
			_receipt(c,RIGHT,shot,t)
		"turn","counted":
			var pages := 11.0 if shot=="counted" else 11.0*clampf((t-0.06)/1.98,0.0,1.0)
			var n := mini(12,1+floori(pages))
			_count(c,n)
			_receipt(c,RIGHT,shot,t)
			if n<12:
				_turn(c,pages-floorf(pages))
		"promise","twelve":
			_header(c,LEFT,"Conferência do Vigia","12 recibos")
			_receipt(c,RIGHT,shot,t)
			var slide := 1.0-smoothstep(0,0.54,t) if shot=="promise" else 0.0
			promise.draw(c,Vector2(411-188*slide,354+231*slide),0.69,1.0,false)
