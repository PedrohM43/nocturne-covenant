extends "res://scripts/ui/VesperaStage.gd"
## A mesma cozinha no lado seco e no lado molhado do vidro.
const Hands := preload("res://scripts/ui/CisternHands.gd")
const Letter := preload("res://scripts/ui/CisternNote.gd")
const Glass := preload("res://assets/cistern/glass.gdshader")
const CLEAR := preload("res://assets/cistern/clear.png")
const FAMILY := preload("res://assets/cistern/family.png")
const TURN := preload("res://assets/cistern/turn.png")
const EMPTY := preload("res://assets/cistern/absent.png")
const FACE := preload("res://assets/cistern/face.png")
const SALT := preload("res://assets/cistern/vex.png")
const PIPE := preload("res://assets/cistern/rinne.png")
const HUSH := preload("res://assets/cistern/hush.png")
const WAVE := preload("res://assets/cistern/wave.png")
const PLANK := preload("res://assets/cistern/plank.png")
const ECHOES := {
	"windows": preload("res://assets/council/window.png"),
	"escort": preload("res://assets/council/seat.png")
}
const SFX := {
	"rush": preload("res://assets/cistern/surge.wav"),
	"pipe": preload("res://assets/cistern/valve.wav"),
	"trace": preload("res://assets/council/wood.wav"),
	"ink": preload("res://assets/council/quill.wav")
}
const HOTSPOTS := {
	"salt": Rect2(799, 152, 376, 273), "watch": Rect2(894, 366, 282, 164),
	"reply": Rect2(821, 170, 308, 251), "cup": Rect2(672, 290, 442, 233),
	"paper": Rect2(105, 152, 692, 336)
}
const SPOON := Rect2(368, 206, 160, 130)
const STRIKES := [0.58, 1.16]
const DELAY := 0.134
const SECOND_WHISTLE := 0.96
var plate := TextureRect.new()
var glass := ShaderMaterial.new()
var hands := Hands.new()
var note := Letter.new()
var fx := {}
var sent: Array[float] = []
var received := 0
var answers := 0
var replay := -10.0
var seek := Vector2.ZERO
var camera := 1.0
var has_blade := false
var has_scout := false
var has_guard := false

func _ready() -> void:
	super()
	has_blade = GameState.selected_squad.has("kaelen")
	has_scout = GameState.selected_squad.has("vex")
	has_guard = GameState.selected_squad.has("rinne")
	glass.shader = Glass
	plate.material = glass
	plate.show_behind_parent = true
	plate.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	plate.mouse_filter = MOUSE_FILTER_IGNORE
	plate.size = SCREEN.size
	add_child(plate)
	for id in SFX:
		var player := AudioStreamPlayer.new()
		player.stream = SFX[id]
		player.volume_db = {"trace": -9, "rush": -6, "ink": -4, "pipe": -12}[id]
		add_child(player)
		fx[id] = player

func _exit_tree() -> void:
	for sound in fx.values():
		sound.stop()
	super()

func pause_sounds(enabled: bool) -> void:
	for sound in fx.values() + [tap_player, reply_player]:
		sound.stream_paused = enabled

func _sound(id: String) -> void:
	if not AudioManager.muted and not DisplayServer.get_name().contains("headless"):
		fx[id].play()

func _plate(image: Texture2D, mode := 0, back: Texture2D = null) -> void:
	plate.texture = image
	plate.flip_h = image == PLANK
	glass.set_shader_parameter("effect", mode)
	glass.set_shader_parameter("other_side", back if back != null else image)
	glass.set_shader_parameter("gleam", 0.0)
	glass.set_shader_parameter("current", 0.0)
	glass.set_shader_parameter("gone", 0.0)
	glass.set_shader_parameter("clear_salt", 1.0)
	plate.scale = Vector2.ONE
	plate.position = Vector2.ZERO

func set_shot(id: String) -> void:
	var was := place
	var age := place_time
	super(id)
	elapsed = 0.0
	if id != "ink":
		fx.ink.stop()
	match id:
		"trace":
			place = "corridor"
			_plate(CLEAR, 3, ECHOES[GameState.watch_plan])
			glass.set_shader_parameter("glimpse", 0.34 if GameState.watch_plan == "escort" else 0.55)
		"salt":
			place = "salt"
			_plate(SALT if has_scout else CLEAR)
		"wipe", "four", "watch", "spoon", "blue":
			place = "kitchen"
			_plate(FAMILY, 1, TURN)
		"listen", "gone", "cup", "ink", "paper":
			place = "kitchen"
			_plate(TURN, 1, EMPTY)
		"wood":
			place = "wood"
			_plate(PLANK)
			received = 0
			sent.clear()
			answers = 0
		"reply":
			place = "wall"
			_plate(CLEAR)
		"face", "ask", "bento", "once":
			place = "face"
			_plate(FACE, 4)
		"rush":
			place = "wave"
			_plate(WAVE, 2)
			_sound("rush")
		_:
			place = "pipe"
			var quiet := id in ["pause", "still"]
			var portrait := HUSH if quiet else PIPE
			_plate(portrait if has_guard else CLEAR, 4)
			if id == "pipe":
				replay = 0.0
				_sound("pipe")
			else:
				replay = -10.0
	if was == place:
		place_time = age
	else:
		place_time = 0.0
		camera = 1.0
		seek = Vector2.ZERO
	cue = HOTSPOTS.has(shot)
	_update_plate(0.0)
	queue_redraw()

func respond() -> bool:
	if shot != "reply" or sent.size() >= 2 or (not sent.is_empty() and elapsed - sent[-1] < 0.32):
		return false
	sent.append(elapsed + DELAY)
	cue = false
	return true

func heard_both() -> bool:
	return answers == 2 and elapsed - sent[1] >= 0.48

func hear_again() -> void:
	if elapsed - replay < 2.5:
		return
	replay = elapsed
	_sound("pipe")
	queue_redraw()

func _process(delta: float) -> void:
	var was := elapsed
	super(delta)
	match shot:
		"trace":
			if was < 0.46 and elapsed >= 0.46 and GameState.watch_plan == "escort":
				_sound("trace")
		"wood":
			while received < STRIKES.size() and elapsed + 0.000001 >= STRIKES[received]:
				received += 1
				knock(true)
		"reply":
			while answers < sent.size() and elapsed + 0.000001 >= sent[answers]:
				answers += 1
				knock(false)
			cue = sent.is_empty() or (sent.size() == 1 and elapsed - sent[0] >= 0.32)
		"ink":
			if was + 0.000001 < 0.4 and elapsed + 0.000001 >= 0.4:
				_sound("ink")
			if was < 1.69 and elapsed >= 1.69:
				_sound("ink")
	_update_plate(delta)
	if GameState.reduced_motion and (shot in ["reply", "wood", "pipe"] or elapsed - replay < 2.62):
		queue_redraw()

func _update_plate(delta: float) -> void:
	var still := GameState.reduced_motion
	var t := 20.0 if still else elapsed
	glass.set_shader_parameter("clock", clock)
	var zoom := 1.0
	var point := Vector2(640, 360)
	var shift := Vector2.ZERO
	match place:
		"corridor":
			glass.set_shader_parameter("gleam", 0.91 * smoothstep(0, 1.12, t))
			zoom += 0.093 * smoothstep(0, 5.0, t)
			point = Vector2(1018, 321)
		"salt":
			zoom += 0.043 * smoothstep(0, 3.8, t)
			point = Vector2(1003, 285)
		"kitchen":
			if shot == "wipe":
				glass.set_shader_parameter("clear_salt", smoothstep(0.04, 1.44, t))
			elif shot == "spoon":
				zoom = 1.48
				point = Vector2(363, 223)
			elif shot == "blue":
				zoom = 1.95
				point = Vector2(1274, 647)
				glass.set_shader_parameter("current", smoothstep(0.12, 2.06, t))
				glass.set_shader_parameter("gleam", 1.0 if t >= 0.78 else 0.0)
			elif shot == "listen":
				point = Vector2(1258, 292)
				zoom = 1.38
				glass.set_shader_parameter("current", 0.47)
			elif shot in ["gone", "cup", "ink", "paper"]:
				var f := smoothstep(0.22, 2.19, t) if shot == "gone" else 1.0
				glass.set_shader_parameter("gone", f)
				glass.set_shader_parameter("current", 0.48 + 0.51 * f)
				zoom = 1.62 if shot == "cup" else 1.16
				point = Vector2(1050, 582)
		"face":
			zoom += 0.086 * smoothstep(0, 9.0, place_time)
			point = Vector2(790, 255)
			if shot == "once":
				glass.set_shader_parameter("gleam", smoothstep(0, 3.1, t))
		"wave":
			glass.set_shader_parameter("current", smoothstep(0.0, 2.85, t))
			zoom += 0.09 * smoothstep(0.0, 2.75, t)
			point = Vector2(310, 270)
		"pipe":
			if shot == "pipe" and has_guard:
				zoom = 1.72
			elif shot in ["pause", "still"]:
				zoom = 1.145
			else:
				zoom += 0.047 * smoothstep(1.05, 12, place_time)
			point = Vector2(375, 205)
			glass.set_shader_parameter("gleam", 0.28)
	if still and shot not in ["cup", "spoon", "blue", "ink", "paper", "gone"]:
		zoom = 1.0
	shift = point * (1.0 - zoom)
	var move := 1.0 if still or place_time == 0.0 else 1.0 - exp(-4.15 * delta)
	camera = lerpf(camera, zoom, move)
	seek = seek.lerp(shift, move)
	plate.scale = Vector2.ONE * camera
	plate.position = seek

func _trace() -> void:
	_mist(Rect2(762, 111, 432, 361), 32, BLUE)
	var p := Vector2(1024, 278)
	var escort := GameState.watch_plan == "escort"
	var pulse := 0.25 if GameState.reduced_motion else 0.19 + 0.12 * sin(clock * 3.0)
	_light(p, 318, 301, Color(GOLD, pulse))
	if not escort:
		_light(Vector2(212, 182), 216, 209, Color(GOLD, 0.41 - pulse))
		_light(Vector2(222, 455), 170, 236, Color(GOLD, 0.34 - pulse))

func _scene_point(x: float, y: float) -> Vector2:
	return Vector2(x, y) * camera + seek

func marker() -> Vector2:
	match shot:
		"salt": return Vector2(1052, 279)
		"watch": return _scene_point(1080, 409)
		"reply": return Vector2(1044, 285)
		"cup": return _scene_point(855, 438)
		"paper": return Vector2(727, 451)
	return Vector2.ZERO

func _supper() -> void:
	if shot == "blue" and not GameState.reduced_motion:
		hands.release_cup(self, FAMILY, elapsed, camera, seek, smoothstep(0.12, 2.06, elapsed))
	if shot != "wipe" or GameState.reduced_motion or elapsed > 1.2:
		var cup := _scene_point(940, 456)
		var candle := _scene_point(78, 371)
		var heat := 0.25 + 0.061 * sin(clock * 4.4)
		_light(cup, 182 * camera, 104 * camera, Color(GOLD, heat))
		_light(candle, 186, 185, Color(GOLD, heat + 0.052 * sin(clock * 13.0)))
		for i in 10:
			var f := fposmod(i * 0.332 + clock * 0.22, 1.0)
			var center := cup + Vector2(13 * sin(7 * f + i) - 2, -142 * f) * camera
			_light(center, 27 + f * 27, 43, Color("ffeada", sin(f * PI) * 0.13))
	if shot in ["wipe", "four", "watch"]:
		_mist(Rect2(22, 73, 1222, 442), 37, GOLD)
	if shot == "wipe" and not GameState.reduced_motion:
		var x := 1150 - 1370 * smoothstep(0.13, 1.28, elapsed)
		_mist(Rect2(x - 85, 159, 127, 306), 36, BLUE)
	if shot in ["blue", "gone", "cup"]:
		_mist(Rect2(744, 85, 485, 427), 43, BLUE)
	if shot in ["ink", "paper"]:
		draw_rect(SCREEN, Color("040c1e5f"))
		var f := 1.0 if GameState.reduced_motion or shot == "paper" else smoothstep(0, 0.37, elapsed)
		var amount := 1.0 if GameState.reduced_motion or shot == "paper" else clampf((elapsed - 0.40) / 3.094, 0, 1)
		note.draw(self, Vector2(446, 323 + 565.0 * (1.0 - f)), 1.03, amount, shot == "ink")
	if cue:
		_focus(marker(), BLUE if shot == "paper" else GOLD)
		if shot == "watch":
			_focus(_scene_point(419, 231), BLUE)

func _ripple(p: Vector2, age: float, tint: Color, aspect: float) -> void:
	if age < 0 or age > 0.77:
		return
	if GameState.reduced_motion:
		_light(p, 106, 106, Color(tint, 0.35))
		return
	var s := age / 0.77
	var k := 1.0 - s
	_light(p, 229, 183, Color(tint, k * k * 0.57))
	draw_set_transform(p, 0.0, Vector2(1, aspect))
	for i in 2:
		draw_arc(Vector2.ZERO, 18 + (143 - 22 * i) * (1.0 - k * k), 0, TAU, 72, Color(tint, k * k * 0.8), 1.2, true)
	draw_set_transform(Vector2.ZERO)
	for i in 21:
		var v := Vector2(-1.45 + 2.8 * fposmod(i * 0.77, 1.0), -0.31 - fposmod(i * 0.37, 1.0))
		var at := p + v * age * 128.0 + Vector2(0, 283 * age * age)
		draw_circle(at, float(1 + i % 2), Color(tint, k), true, -1, true)

func _pulse_marks(count: int, p: Vector2, tint: Color) -> void:
	draw_line(p - Vector2(23, 0), p + Vector2(23, 0), Color(tint, 0.67), 1.4)
	for i in 2:
		var center := p + Vector2(-24 if i == 0 else 24, 0)
		_diamond(center, 11, Color("0a0c19dd"), true)
		_diamond(center, 11, tint)
		if count > i:
			_diamond(center, 6.0, tint, true)
			_light(center, 93, 81, Color(tint, 0.38))

func _answer() -> void:
	if shot == "wood":
		var at := STRIKES[1] if elapsed > 0.89 else STRIKES[0]
		hands.table(self, elapsed - at, GameState.reduced_motion)
		var p := Vector2(568, 155)
		for time in STRIKES:
			_ripple(p, elapsed - time, GOLD, 0.34)
		_pulse_marks(received, Vector2(613, 472), GOLD)
		_mist(Rect2(16, 113, 1205, 409), 41, GOLD)
	else:
		if has_blade:
			var latest := -1.0 if sent.is_empty() or shot == "listen" else sent[-1]
			hands.glass(self, elapsed - latest, GameState.reduced_motion)
		var p := Vector2(966, 308)
		if shot == "reply":
			for time in sent:
				_ripple(p, elapsed - time, BLUE, 1.24)
		if cue:
			_focus(marker(), GOLD)
		_pulse_marks(answers, Vector2(1012, 446), BLUE)

func _draw() -> void:
	match place:
		"corridor", "salt":
			_trace()
			if cue:
				_focus(marker())
		"kitchen":
			_supper()
		"face":
			_mist(Rect2(91, 114, 401, 392), 24, BLUE)
			_light(Vector2(1190, 354), 311, 293, Color(GOLD, 0.14 + 0.05 * sin(clock * 4.5)))
		"wood", "wall":
			_answer()
		"wave":
			if not GameState.reduced_motion:
				_spray()
		"pipe":
			var p := _scene_point(271, 216) if has_guard else Vector2(1219, 302)
			var passed := elapsed - replay
			var count := int(passed >= 0.08) + int(passed >= SECOND_WHISTLE)
			_ripple(p, passed - 0.08, GOLD, 0.79)
			_ripple(p, passed - SECOND_WHISTLE, GOLD, 0.79)
			if passed < 3.18:
				_pulse_marks(count, Vector2(205, 427) if has_guard else Vector2(1089, 427), GOLD)
			_mist(Rect2(857, 221, 377, 240), 19, BLUE)
	_frame()

func _spray() -> void:
	# As gotas caem em parábolas distintas no jato e ao bater no primeiro degrau.
	for i in 166:
		var t := fposmod(elapsed + 3.731 * i, 0.83)
		var start := _scene_point(227, 165) if i < 89 else _scene_point(388 + (i * 69) % 821, 430)
		var vx := 245 + 66 * sin(11.48 * i) if i < 89 else 117 * sin(i * 13.3)
		var vy := -61.0 - 82.0 * sin(i * 11.3) if i < 89 else -359.0 + 107.0 * cos(i * 4.02)
		var p := start + Vector2(vx * t, vy * t + 658.0 * t * t)
		var life := sin(PI * t / 0.83)
		draw_line(p, p + Vector2(vx, vy + 1316.0 * t) * 0.012, Color("c5f7ff", life * 0.81), 0.75 + (i % 4) * 0.25, true)
