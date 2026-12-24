extends "res://scripts/ui/VesperaStage.gd"
## Cena VI e coda. Câmera, movimento físico e som têm relógios separados das falas.
const Drawing := preload("res://scripts/ui/TideDrawing.gd")
const RIPPLE := preload("res://assets/mare/ripples.gdshader")
const DOOR := preload("res://assets/witness/threshold.png")
const AREAS := {
	"knot": Rect2(515,169,288,206), "tea": Rect2(539,85,318,176),
	"tracks": Rect2(240,376,665,157), "chart": Rect2(716,231,217,188),
	"ready": Rect2(342,125,291,313)
}
const IMAGES := {
	"entry":preload("res://assets/mare/entry.png"),
	"company":preload("res://assets/witness/company.png"),
	"table":preload("res://assets/mare/table.png"),
	"knot":preload("res://assets/mare/knot.png"),
	"loose":preload("res://assets/mare/loose.png"),
	"livia":preload("res://assets/mare/livia.png"),
	"breath":preload("res://assets/mare/breath.png"),
	"shoe":preload("res://assets/mare/toll.png"),
	"shore":preload("res://assets/prologue/shore.png"),
	"pool":preload("res://assets/mare/pool.png"),
	"coat":preload("res://assets/mare/coat.png"),
	"listen":preload("res://assets/mare/listen.png"),
	"relief":preload("res://assets/mare/relief.png")
}
const TRACKS := {
	"open":[preload("res://assets/witness/door.wav"),-10],
	"seat":[preload("res://assets/council/wood.wav"),-8],
	"place":[preload("res://assets/mare/leather.wav"),-3],
	"tug":[preload("res://assets/mare/lace.wav"),-3],
	"toll":[preload("res://assets/mare/greatbell.wav"),-5],
	"paper":[preload("res://assets/council/fold.wav"),-3],
	"clue":[preload("res://assets/witness/leaves.wav"),-4],
	"pencil":[preload("res://assets/mare/charcoal.wav"),-5],
	"pool":[preload("res://assets/mare/pool.wav"),-5]
}
# O foco permanece nos olhos durante a mudança de expressão.
const CAMERA := {
	"entry":[1.065,Vector2(616,0)], "hello":[1.098,Vector2(605,10)],
	"seat":[1.21,Vector2(214,18)],"window":[1.2,Vector2(586,29)],
	"place":[1.08,Vector2(638,1124)], "laugh":[1.13,Vector2(699,70)],
	"news":[1.22,Vector2(734,27)], "happy":[1.28,Vector2(817,23)],
	"maren":[1.23,Vector2(241,17)], "pause":[1.12,Vector2(603,553)],
	"choice":[1.04,Vector2(634,135)], "first":[1.07,Vector2(624,155)],
	"twice":[1.094,Vector2(622,168)], "mother":[1.115,Vector2(622,169)],
	"come":[1.134,Vector2(622,164)],
	"clue":[1.24,Vector2(1272,135)], "coat":[1.045,Vector2(439,43)],
	"wait":[1.18,Vector2(1229,15)], "test":[1.22,Vector2(912,32)],
	"listen":[1.098,Vector2(543,138)], "relief":[1.04,Vector2(514,163)]
}
var water := TextureRect.new()
var optics := ShaderMaterial.new()
var drawing := Drawing.new()
var players := {}
var pan := Vector2.ZERO
var dolly := 1.0
var landing := false
var room := AudioStreamPlayer.new()
var ambient_target := -6.0

func _ready() -> void:
	super()
	water.mouse_filter = MOUSE_FILTER_IGNORE
	water.size = SCREEN.size
	water.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	water.show_behind_parent = true
	optics.shader = RIPPLE
	water.material = optics
	add_child(water)
	add_child(room)
	room.add_to_group(AudioManager.SCENE_PLAYERS)
	drawing.show_behind_parent = true
	add_child(drawing)
	for id in TRACKS:
		var p := AudioStreamPlayer.new()
		p.stream = TRACKS[id][0]
		p.volume_db = TRACKS[id][1]
		add_child(p)
		p.add_to_group(AudioManager.SCENE_PLAYERS)
		players[id] = p

func ambience(beach: bool) -> void:
	if AudioManager.muted or DisplayServer.get_name()=="headless":
		return
	room.stream = preload("res://assets/mare/cove.ogg") if beach else preload("res://assets/mare/shelter.ogg")
	room.volume_db = -54.0
	room.play()


func _exit_tree() -> void:
	room.stop()
	room.stream = null
	for p in players.values():
		p.stop()
	super()

func pause_sounds(enabled: bool) -> void:
	room.stream_paused = enabled
	for p in players.values():
		p.stream_paused = enabled

func _play(id: String) -> void:
	if not AudioManager.muted and DisplayServer.get_name()!="headless":
		players[id].play()

func set_shot(id: String) -> void:
	var prior := place
	shot = id
	elapsed = 0
	landing = false
	# O sino e o intervalo de escuta têm espaço. A água retorna com o riso.
	ambient_target = -6.0
	if id in ["come","toll","call","listen","nina"]:
		ambient_target = -16.0
	elif id in ["pencil","ink","old","repeat","same","end","leave"]:
		ambient_target = -10.0
	match id:
		"open","entry","hello": place = "entry"
		"seat","window": place = "company"
		"place","laugh","news","happy","maren": place = "table"
		"knot","tug","loose","pause": place = "knot"
		"choice","first","twice","mother","come": place = "livia"
		"toll","tea","ripple","hear","echo": place = "shoe"
		"show","leave","chart","scratch","lend","pencil","hat","ready","ink": place = "paper"
		"shore": place = "shore"
		"coat","wait","test": place = "coat"
		"listen": place = "listen"
		"relief": place = "relief"
		_: place = "pool"
	if prior!=place:
		place_time = 0
	match id:
		"show","leave","chart": _play("paper")
		"repeat","nina": _play("pool")
		"ink":
			if GameState.reduced_motion:
				_play("pool")
				landing = true
		_:
			if id in TRACKS:
				_play(id)
	water.visible = place in ["pool","paper","shoe"]
	if water.visible:
		water.texture = IMAGES.shoe if place=="shoe" else IMAGES.pool
		optics.set_shader_parameter("beach",place!="shoe")
		optics.set_shader_parameter("still_frame",GameState.reduced_motion)
	_camera(0)
	queue_redraw()

func _camera(dt: float) -> void:
	var s := GameState.reduced_motion
	var target: Array = CAMERA.get(shot,[1.0,Vector2(640,360)])
	var settle := 1.0 if s or place_time==0 else 1.0-exp(-3.1*dt)
	var push := 0.022*smoothstep(0.05,5.0,elapsed) if shot in CAMERA and not s else 0.0
	var goal: float = target[0]+push
	dolly = lerpf(dolly,goal,settle)
	pan = pan.lerp(target[1]*(1.0-goal),settle)
	drawing.pose(shot,elapsed,s)
	if water.visible:
		var pulse := 0.0
		match shot:
			"nina": pulse = 1.32*exp(-0.39*elapsed)
			"repeat": pulse = 0.69*exp(-0.58*elapsed)
			"ink": pulse = smoothstep(1.0,2.3,elapsed)
		optics.set_shader_parameter("seconds",place_time)
		optics.set_shader_parameter("answer",pulse)

func _process(delta: float) -> void:
	elapsed += delta
	place_time += delta
	if room.playing and absf(room.volume_db-ambient_target)>0.04:
		room.volume_db = lerpf(room.volume_db,ambient_target,1.0-exp(-3.6*delta))
	if shot=="ink" and not landing and elapsed>=0.94:
		landing = true
		_play("pool")
	if not GameState.reduced_motion:
		clock += delta
		_camera(delta)
		queue_redraw()

func _door() -> void:
	if GameState.reduced_motion or elapsed>1.4:
		return
	var k := smoothstep(0.12,1.39,elapsed)
	for side: int in [-1,1]:
		var edge := 640.0+side*(640.0+440.0*k)
		var hinge := 640.0+side*(669*k)
		var left := float(side+1)*0.5
		var leaf := PackedVector2Array([Vector2(edge,-217*k),Vector2(hinge,-32*k),
			Vector2(hinge,720+36*k),Vector2(edge,720+191*k)])
		var uv := PackedVector2Array([Vector2(left,0),Vector2(0.5,0),Vector2(0.5,1),Vector2(left,1)])
		draw_colored_polygon(leaf,Color.WHITE.darkened(0.4*k),uv,DOOR)
		draw_line(leaf[1],leaf[2],Color(BLUE,0.85*sin(k*PI)),2.23,true)
		_light(Vector2(hinge,288),149,973,Color(BLUE,0.47*sin(k*PI)))

func _rain(corner: Vector2, extent: Vector2) -> void:
	if GameState.reduced_motion:
		return
	for i in 32:
		var p := corner+Vector2(fposmod(i*71.9,extent.x),fposmod(i*41.6+clock*(228+7*(i%11)),extent.y))
		draw_line(p,p+Vector2(-2,7+i%9),Color("aae0ff47"),1,true)

func _table_light() -> void:
	_light(Vector2(48,293),207,318,Color(GOLD,0.28+0.021*sin(clock*7)+0.034*sin(clock*9.5)))
	_rain(Vector2(953,8),Vector2(265,176))
	for i in 3:
		var line := PackedVector2Array()
		for j in 36:
			line.append(Vector2(356+14*i+j*0.32*sin(j*0.24+clock*2.2+i),442-j*2.7))
		draw_polyline(line,Color(0.92,0.96,1,0.079),2.8,true)
	_light(Vector2(693,504),233,126,Color(GOLD,0.09))

func _shore() -> void:
	draw_texture_rect(IMAGES.shore, Rect2(0,-24,1280,744),false)
	_light(Vector2(679,358),881,392,Color(BLUE,0.12))
	_mist(Rect2(68,133,1083,374),22,Color("d3e7ee"))

func _ocean() -> void:
	var response := shot=="nina" or shot=="repeat"
	var hue := GOLD if shot=="nina" else BLUE
	var wave := 0.0 if GameState.reduced_motion else minf(1.0,elapsed*0.62)
	if response:
		_light(Vector2(656,245),574,240,Color(hue,0.44-0.29*wave))
		for i in 12:
			var p := Vector2(640+sin(i*2.4)*(58+i*16),239+cos(i*2.4)*67-61*wave)
			_light(p,13,17,Color(hue,0.92-wave*0.6))
			draw_circle(p,1.5,Color(hue,0.94-0.41*wave),true,-1,true)
	_light(Vector2(133,160),135,179,Color(GOLD,0.25+0.032*sin(clock*8.6)))
	_light(Vector2(899,161),65,49,Color(GOLD,0.20+0.18*cos(clock*1.8)))
	for i in 26:
		var p := Vector2(843+57*sin(i*2.8),199+(i*17)%106)
		var intensity := 0.47+0.45*sin(i+clock*4.5)
		draw_line(p,p+Vector2(3+12*intensity,0),Color(GOLD,0.54*intensity),1.4,true)
	if shot=="tracks":
		_focus(Vector2(468,453),BLUE)
	if shot=="end":
		draw_rect(SCREEN,Color("021127",0.13))
		_light(Vector2(637,250),539,233,Color("ffd27527"))

func _draw() -> void:
	if place.is_empty():
		return
	if not water.visible:
		draw_set_transform(pan,0,Vector2.ONE*dolly)
		match place:
			"knot":
				var free := shot in ["loose","pause"] or (shot=="tug" and (GameState.reduced_motion or elapsed>=0.60))
				draw_texture_rect(IMAGES.loose if free else IMAGES.knot,SCREEN,false)
				_light(Vector2(178,410),353,190,Color(GOLD,0.092+0.014*sin(clock*7.4)))
			"livia":
				var eyes := shot=="mother" or (not GameState.reduced_motion and shot=="twice" and elapsed>1.79)
				draw_texture_rect(IMAGES.breath if eyes else IMAGES.livia,SCREEN,false)
				_light(Vector2(155,253),366,298,Color(GOLD,0.119+0.042*sin(clock*5.9)))
				_rain(Vector2(997,3),Vector2(194,228))
			"shore": _shore()
			_: draw_texture_rect(IMAGES[place],SCREEN,false)
		match place:
			"entry":
				_rain(Vector2(357,7),Vector2(118,215))
				_rain(Vector2(799,6),Vector2(139,197))
				_light(Vector2(51,422),253,293,Color(GOLD,0.22+0.04*sin(clock*8.2)))
			"company": _light(Vector2(54,385),181,194,Color(GOLD,0.26))
			"table": _table_light()
			"coat":
				_light(Vector2(74,528),186,226,Color(GOLD,0.31+0.03*sin(clock*8.2)))
				_light(Vector2(1190,40),136,72,Color(GOLD,0.23))
			"listen","relief":
				_light(Vector2(207,498),460,314,Color(GOLD,0.14+0.026*sin(clock*3.4)))
				_mist(Rect2(853,61,347,301),19,GOLD)
		draw_set_transform(Vector2.ZERO)
		if shot=="open":
			_door()
		if shot=="knot":
			_focus(Vector2(617,224))
	elif place=="shoe":
		if shot=="tea":
			_focus(Vector2(797,212),BLUE)
		# A luz do sino também respeita o limite de couro. O chá não recebe o pulso.
		_light(Vector2(685,164),164,99,Color(BLUE,0.17))
	elif place=="pool":
		_ocean()
	elif place=="paper":
		if shot in ["show","leave"]:
			_light(Paper.POOL,153,148,Color(BLUE,0.27))
			_diamond(Paper.POOL+Vector2(0,-77),5,Color("224365"),true)
		if shot=="chart":
			_focus(Drawing.STAR+Vector2(51,-51),GOLD)
		if shot=="ready":
			_focus(Vector2(602,391))
		if shot=="ink" and not GameState.reduced_motion:
			_light(Vector2(677,238),256,117,Color(BLUE,0.37*smoothstep(2.03,2.58,elapsed)))
	if shot in ["toll","tug","pencil","ink","listen"]:
		# Nos intervalos sem legenda, deixar mais da arte à vista.
		draw_texture_rect(shade,SCREEN,false,Color(1,1,1,0.68))
		return
	_frame()
