extends "res://scripts/ui/VesperaStage.gd"
## Capítulo I, V. O livro e o bilhete são desenhados sobre a mesa.
const Ledger := preload("res://scripts/ui/WitnessLedger.gd")
const Text := preload("res://scripts/ui/WitnessText.gd")
const HOME := preload("res://assets/witness/return.png")
const COMPANY := preload("res://assets/witness/company.png")
const CLOSE := preload("res://assets/witness/blue.png")
const CUFF := preload("res://assets/council/cuff.png")
const DOOR := preload("res://assets/witness/threshold.png")
const SCORE := Rect2(117,379,254,160)
const RECEIPT := Rect2(546,389,662,149)
const AREAS := {
	"receipt": Rect2(696,237,264,96), "compare": Rect2(663,337,326,156),
	"open": Rect2(527,146,272,300), "admiral": Rect2(256,188,760,282)
}
const SOUNDS := {
	"score": [preload("res://assets/council/ivory.wav"), -9],
	"book": [preload("res://assets/council/fold.wav"), -1],
	"chair": [preload("res://assets/council/wood.wav"), -9],
	"turn": [preload("res://assets/witness/leaves.wav"), -2],
	"door": [preload("res://assets/witness/door.wav"), -3]
}
const CAMERA := {
	"source": [1.13,Vector2(825,191)], "maren": [1.15,Vector2(283,216)],
	"kaelen": [1.12,Vector2(197,4)], "father": [1.04,Vector2(516,4)],
	"vex": [1.18,Vector2(1000,4)], "rinne": [1.15,Vector2(593,4)],
	"seam": [1.14,Vector2(201,4)], "nights": [1.23,Vector2(838,189)],
	"door": [1.01,Vector2(631,465)],
	"gaze": [1.05,Vector2(672,230)], "explain": [1.16,Vector2(701,201)],
	"open": [1.12,Vector2(695,282)], "ask": [1.16,Vector2(851,190)]
}
var books := Ledger.new()
var fx := {}
var zoom := 1.0
var offset := Vector2.ZERO

func _ready() -> void:
	super()
	for id in SOUNDS:
		var player := AudioStreamPlayer.new()
		player.stream = SOUNDS[id][0]
		player.volume_db = SOUNDS[id][1]
		add_child(player)
		fx[id]=player

func _exit_tree() -> void:
	for p in fx.values():
		p.stop()
	super()

func pause_sounds(enabled: bool) -> void:
	for p in fx.values():
		p.stream_paused = enabled

func _play(id: String) -> void:
	if not AudioManager.muted and not DisplayServer.get_name().contains("headless"):
		fx[id].play()

func set_shot(id: String) -> void:
	var prior := place
	shot = id
	elapsed = 0.0
	match shot:
		"home","source","maren","choose","ask","nights": place = "home"
		"kaelen","father","vex","rinne","seam": place = "company"
		"door": place = "door"
		"cuff","open": place = "cuff"
		"unfold","admiral","appear","word": place = "paper"
		"gaze","explain": place = "eyes"
		_: place = "book"
	if prior!=place:
		place_time = 0.0
	match shot:
		"turn","door": _play(shot)
		"receipt","compare","unfold": _play("book")
		"last": _play("score")
		"rinne": _play("chair")
	_camera(0.0)
	queue_redraw()

func _camera(dt: float) -> void:
	var target: Array = CAMERA.get(shot,[1.0,Vector2(640,360)])
	var settle := 1.0 if GameState.reduced_motion or place_time == 0.0 or shot == "choose" else 1.0-exp(-3.8*dt)
	var push := 0.0
	if not GameState.reduced_motion and shot in CAMERA:
		push = 0.027*smoothstep(0.05,4.6,elapsed)
	var goal: float = target[0] + push
	zoom = lerpf(zoom,goal,settle)
	offset = offset.lerp(target[1]*(1.0-goal),settle)

func _process(dt: float) -> void:
	elapsed += dt
	place_time += dt
	if not GameState.reduced_motion:
		clock += dt
		_camera(dt)
		queue_redraw()

func _rain(corner: Vector2, w: int, h: int) -> void:
	if GameState.reduced_motion:
		return
	for i in 42:
		var p := corner+Vector2(fposmod(93.7*i,w),fposmod(i*61.7+clock*(158+i%7*9),h))
		draw_line(p,p+Vector2(-1,8+i%8),Color("d1f5ff3c"),1,true)

func _portrait() -> void:
	draw_set_transform(offset,0,Vector2.ONE*zoom)
	var flicker := 0.20+0.021*sin(clock*10.5)+0.015*sin(clock*3.7)
	match place:
		"home":
			draw_texture_rect(HOME,SCREEN,false)
			_rain(Vector2(1056,6),217,224)
			_light(Vector2(54,343),222,254,Color(GOLD,flicker))
			_light(Vector2(449,473),142,27,Color(GOLD,0.055+flicker*0.1))
			if shot=="choose":
				_focus(SCORE.get_center()+Vector2(0,16),GOLD)
				_focus(RECEIPT.get_center(),BLUE)
		"company":
			draw_texture_rect(COMPANY,SCREEN,false)
			_rain(Vector2(1118,14),149,140)
			_light(Vector2(54,385),181,194,Color(GOLD,flicker))
		"door":
			draw_texture_rect(DOOR,SCREEN,false)
			_light(Vector2(46,166),287,295,Color(GOLD,flicker))
			var k := 1.0 if GameState.reduced_motion else smoothstep(0.82,1.52,elapsed)
			_light(Vector2(646,397),815,118,Color(BLUE,0.22*k))
			if not GameState.reduced_motion:
				for i in 3:
					var age := fposmod(elapsed - 0.86 - 0.67*i,2.5)
					if age>1.28 or elapsed<0.86+0.67*i:
						continue
					var p := Vector2(525+100*i,424+16*sin(3.8*i))
					draw_set_transform(offset+p*zoom,0,Vector2(zoom,zoom*0.14))
					draw_arc(Vector2.ZERO,6+age*68,0,TAU,64,Color(BLUE,0.71*(1.0-age/1.28)),2.1,true)
		"cuff":
			draw_texture_rect(CUFF,SCREEN,false)
			_light(Vector2(75,196),179,246,Color(GOLD,flicker))
		"eyes":
			draw_texture_rect(CLOSE,SCREEN,false)
			_rain(Vector2(1092,3),165,143)
			var pulse := 0.0 if GameState.reduced_motion else 1.0-smoothstep(0.12,2.8,place_time)
			_light(Vector2(524,391),331,210,Color(BLUE,0.24+0.21*pulse))
			_light(Vector2(714,237),358,209,Color(BLUE,0.13*pulse))
		"paper":
			draw_texture_rect(HOME,SCREEN,false,Color("524554"))
			_light(Vector2(54,343),222,254,Color(GOLD,flicker))
		"book":
			draw_texture_rect(Ledger.BOOK,SCREEN,false)
			_light(Vector2(74,80),255,293,Color(GOLD,flicker))
	draw_set_transform(Vector2.ZERO)

func _billet(t: float) -> void:
	var opening := smoothstep(0.0,0.99,t) if shot=="unfold" else 1.0
	var a := 0.64*opening
	draw_rect(SCREEN,Color(0.014,0.031,0.067,a))
	var center := Vector2(530,389).lerp(Vector2(640,305),opening)
	var scale_factor := lerpf(0.39,1.16,opening)
	var writing := 1.0 if shot=="word" else (smoothstep(0.38,2.42,t) if shot=="appear" else 0.0)
	_light(center,1060,647,Color(BLUE,0.14+0.14*writing))
	books.ink.note(self,center,scale_factor,writing,opening)
	if writing>0 and writing<1:
		var head := Vector2(505+280*writing,377-26*writing)
		_light(head,166,104,Color("4ca0fa62"))
		for i in 12:
			var life := fposmod(i*0.17+t*1.26,1)
			var p := head+Vector2(-51*life+29*sin(i*2.9),18*cos(i*1.7)-74*life)
			draw_circle(p,1.45,Color("e6ffff",sin(PI*life)*0.84),true,-1,true)

func _draw() -> void:
	var t := 30.0 if GameState.reduced_motion else elapsed
	_portrait()
	if place=="book":
		books.paint(self,shot,t)
		if shot=="receipt":
			_focus(Vector2(954,288),Color("70432b"))
		if shot=="compare":
			_focus(Vector2(973,421),GOLD)
	if place=="paper":
		_billet(t)
	if shot=="open":
		_focus(Vector2(650,377))
	_frame()
