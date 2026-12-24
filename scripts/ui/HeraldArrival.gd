extends "res://scripts/ui/StoryControls.gd"
## A entrada é anterior à criação do combate. Nada anda por trás da cartela.
signal finished
const IMAGE := preload("res://assets/mare/herald.png")
const SURGE := preload("res://assets/mare/undertow.wav")
const BELL := preload("res://assets/mare/greatbell.wav")
const BLOOD := Color("ff4661")
const SCREEN := Rect2(0,0,1280,720)
const DURATION := 4.95
const STILL_DURATION := 3.84
var elapsed := 0.0
var done := false
var veil := GradientTexture2D.new()
var glow := GradientTexture2D.new()
var wind := AudioStreamPlayer.new()
var bronze := AudioStreamPlayer.new()
var letters := Control.new()
var memory := Control.new()
var skip: Button
var struck := false

func _ready() -> void:
	name = "HeraldArrival"
	mouse_filter = MOUSE_FILTER_STOP
	clip_contents = true
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	veil.width = 384
	veil.gradient = Gradient.new()
	veil.gradient.set_color(0,Color("030611ef"))
	veil.gradient.set_color(1,Color("070a1904"))
	veil.gradient.add_point(0.33,Color("07101ca6"))
	veil.gradient.add_point(0.57,Color("05091d00"))
	glow.width = 168
	glow.height = 168
	glow.fill = GradientTexture2D.FILL_RADIAL
	glow.fill_from = Vector2(0.5,0.5)
	glow.fill_to = Vector2(1,0.5)
	glow.gradient = Gradient.new()
	glow.gradient.set_color(0,Color.WHITE)
	glow.gradient.set_color(1,Color(1,1,1,0))
	glow.gradient.add_point(0.38, Color(1,1,1,0.28))
	for layer in [letters,memory]:
		add_child(layer)
		layer.mouse_filter = MOUSE_FILTER_IGNORE
		layer.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_label(Rect2(78,172,492,42),19,GOLD,true,letters).text = "Fenda de Obsidiana      ·      Andar 8"
	_label(Rect2(75,218,511,98),68,PAPER,true,letters).text = "O Arauto"
	_label(Rect2(77,294,536,86),49,PAPER,true,letters).text = "da Maré Zero"
	if GameState.tide_stage=="trail":
		_label(Rect2(80,443,431,34),18,BLUE,true,memory).text = "Voz na água"
		_label(Rect2(79,490,488,92),28,PAPER,false,memory).text = "“Se ele demorar, eu posso comer\na parte dele?”"
	skip = _button("Skip","Ir para a luta",Rect2(1059,642,167,45),_finish,19)
	skip.disabled = true
	add_child(wind)
	wind.add_to_group(AudioManager.SCENE_PLAYERS)
	wind.stream = SURGE
	wind.volume_db = -7
	add_child(bronze)
	bronze.add_to_group(AudioManager.SCENE_PLAYERS)
	bronze.stream = BELL
	bronze.pitch_scale = 0.78
	bronze.volume_db = -8
	if _audible():
		wind.play()
	_animate()

func _audible() -> bool:
	return not AudioManager.muted and DisplayServer.get_name()!="headless"

func _exit_tree() -> void:
	wind.stop()
	bronze.stop()

func _process(dt: float) -> void:
	if done:
		return
	elapsed += dt
	if not struck and elapsed>=0.42:
		struck = true
		skip.disabled = false
		if _audible():
			bronze.play()
	if elapsed >= (STILL_DURATION if GameState.reduced_motion else DURATION):
		_finish()
		return
	if not GameState.reduced_motion:
		_animate()

func _animate() -> void:
	var still := GameState.reduced_motion
	var out := smoothstep(DURATION-0.44,DURATION,elapsed) if not still else 0.0
	var u := 1.0 if still else smoothstep(0.29,0.94,elapsed)
	letters.modulate.a = u*(1.0-out)
	letters.position.y = 15*(1.0-u)
	memory.modulate.a = 1.0 if still else smoothstep(0.85,1.40,elapsed)*(1.0-out)
	skip.modulate.a = u*(1.0-out)
	wind.volume_db = -7-47*out
	bronze.volume_db = -8-47*out
	queue_redraw()

func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed:
		get_viewport().set_input_as_handled()
		if not event.echo and event.keycode in [KEY_ESCAPE,KEY_SPACE,KEY_ENTER,KEY_KP_ENTER]:
			_finish()

func _finish() -> void:
	if done or elapsed<0.4:
		return
	done = true
	hide()
	queue_free()
	finished.emit()

func _draw() -> void:
	var still := GameState.reduced_motion
	var t := 1.8 if still else elapsed
	var reveal := smoothstep(0,0.63,t)
	var s := 1.018+0.062*smoothstep(0.13,5.5,t)
	var offset := Vector2(839,201)*(1.0-s)
	draw_texture_rect(IMAGE,Rect2(offset,SCREEN.size*s),false)
	draw_texture_rect(veil,SCREEN,false)
	var light := 0.22*exp(-3.0*absf(t-0.53))+0.07
	draw_texture_rect(glow,Rect2(521,-225,686,574),false,Color(BLOOD,light))
	for i in 73:
		var p := Vector2(556.0+fposmod(i*111.4+21*sin(2*t+i),721),fposmod(i*83.19-t*(23.5+i%11*3),743))
		var energy := 0.4+0.4*sin(i*38.2+t*2.8)
		draw_texture_rect(glow,Rect2(p-Vector2(11,11),Vector2(22,22)),false,Color(BLOOD,energy*0.67))
		draw_line(p,p+Vector2(0.8,-2.7-i%3),Color(GOLD,energy),1.25,true)
	var line := smoothstep(0.32,1.02,t)
	for sign_x: int in [-1,1]:
		var a := Vector2(262+sign_x*14,401)
		draw_line(a,a+Vector2(168*line*sign_x,0),Color(GOLD,0.67*line),1.5,true)
	draw_set_transform(Vector2(262,401),PI/4)
	draw_rect(Rect2(-6,-6,12,12),Color(GOLD,line),false,1.5,true)
	draw_rect(Rect2(-2,-2,4,4),Color(BLOOD,line))
	draw_set_transform(Vector2.ZERO)
	var cover := 1.0-reveal+0.84*smoothstep(DURATION-0.34,DURATION,t)
	draw_rect(SCREEN,Color("03101a",cover))
