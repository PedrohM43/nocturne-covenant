extends "res://scripts/ui/VesperaStage.gd"
## Planos do Capítulo I. Toda a composição usa a tela lógica de 1280 × 720.
const WindowArt := preload("res://scripts/ui/LanternWindow.gd")
const BRAM := preload("res://assets/forja/bram.png")
const BENCH := preload("res://assets/forja/worktop.png")
const HAMMER := preload("res://assets/forja/hammer.png")
const GARDEN := preload("res://assets/city/05_interiors/veil_garden.webp")
const SERA := preload("res://assets/prologue/sera.png")
const STRIKE := preload("res://assets/forja/strike.wav")
const PLATE := preload("res://assets/forja/plate.wav")
const RIVET := Vector2(811, 450)
const PALM := Vector2(541, 363)
const SEAL := Vector2(640, 397)
const CONTACT := 0.50
const RELEASE := 0.72
const COVER := [Vector2(466, 241), Vector2(812, 241), Vector2(839, 266), Vector2(839, 455),
	Vector2(812, 482), Vector2(464, 482), Vector2(436, 453), Vector2(436, 267)]
var speaker := ""
var hammer_sound := AudioStreamPlayer.new()
var plate_sound := AudioStreamPlayer.new()

func _ready() -> void:
	super()
	hammer_sound.stream = STRIKE
	hammer_sound.volume_db = -8.0
	plate_sound.stream = PLATE
	plate_sound.max_polyphony = 2
	plate_sound.volume_db = -2.0
	add_child(hammer_sound)
	add_child(plate_sound)

func _exit_tree() -> void:
	hammer_sound.stop()
	plate_sound.stop()
	super()

func set_shot(id: String) -> void:
	var old := place
	var age := place_time
	super(id)
	match id:
		"rattle": place = "dock_lamp"
		"smith", "return_smith": place = "forge"
		"copper", "strike", "ringing", "open_plate", "etching": place = "workbench"
		"iris", "raise": place = "garden"
		"glass", "touch", "signal", "palm", "echo", "hand": place = "passage"
	if place == old:
		place_time = age

func _process(delta: float) -> void:
	# 15 quadros de 1/30 podem somar 0,499999… . Evitar adiar o som um quadro.
	var before := snappedf(elapsed, 0.000001)
	super(delta)
	var now := snappedf(elapsed, 0.000001)
	if shot == "rattle":
		if before < 0.38 and now >= 0.38:
			_metal(plate_sound, -6.0)
		if before < 0.83 and now >= 0.83:
			_metal(plate_sound, -10.0)
	elif shot in ["strike", "open_plate"]:
		# Mesma referência temporal para o contato, o clarão e o som. Sem depender do FPS.
		if before < CONTACT and now >= CONTACT:
			_metal(hammer_sound)
		if before < RELEASE and now >= RELEASE:
			_metal(plate_sound, -10.0 if shot == "strike" else -2.0)
		if GameState.reduced_motion and elapsed < 1.1:
			queue_redraw()
	elif shot == "palm":
		if before < 0.19 and now >= 0.19:
			knock(false)
		if before < 0.92 and now >= 0.92:
			knock(true)
		if GameState.reduced_motion and elapsed < 1.1:
			queue_redraw()

func _metal(player: AudioStreamPlayer, db := -8.0) -> void:
	if not AudioManager.muted and not DisplayServer.get_name().contains("headless"):
		player.volume_db = db
		player.play()

func _draw() -> void:
	match place:
		"dock_lamp": _dock_lamp()
		"forge": _smith()
		"workbench": _workbench()
		"garden": _garden()
		"passage": _passage()
		_:
			super()
			return
	_frame()

func _dock_lamp() -> void:
	draw_texture_rect_region(ART.nina, SCREEN, Rect2(0, 455, 552, 310.5))
	draw_rect(SCREEN, Color("050f1aba"))
	var t := 6.0 if GameState.reduced_motion else elapsed
	var lifted := smoothstep(0, 0.41, t)
	var origin := Vector2(637, 89 + 295 * (1 - lifted))
	var swing := 0.15 * exp(-1.65 * t) * cos(7.0 * t + 0.51)
	draw_set_transform(origin, swing)
	_light(Vector2(0, 258), 726, 674, Color("37ebeb59"))
	draw_texture_rect_region(ART.lantern, Rect2(-211, -14, 422, 457), Rect2(26, 0, 631, 683))
	_light(Vector2(0, 269), 162, 179, Color(BLUE, 0.34 + sin(clock * 7.5) * 0.08))
	for beat in [0.38, 0.83]:
		var f := clampf((t - float(beat)) / 0.48, 0.0, 1.0)
		if f > 0 and f < 1:
			var a := Color(GOLD, 1.0 - f)
			draw_arc(Vector2(0, 42), 39 + 62 * f, -0.48, 0.58, 25, a, 2.3, true)
			draw_arc(Vector2(0, 42), 39 + 62 * f, PI - 0.58, PI + 0.48, 25, a, 2.3, true)
			_light(Vector2(0, 26), 149, 136, a)
	draw_set_transform(Vector2.ZERO)

func _smith() -> void:
	var zoom := 1.0 if GameState.reduced_motion else smoothstep(0, 6.8, place_time)
	var k := 1.0 + 0.028 * zoom
	var focus := Vector2(733, 244)
	draw_texture_rect(BRAM, Rect2(focus * (1 - k), SCREEN.size * k), false)
	var flicker := sin(clock * 8.2) * 0.06 + sin(clock * 19.3) * 0.03
	_light(Vector2(80, 261), 420, 350, Color("ff9638", 0.27 + flicker))
	_light(Vector2(298, 376) * k + focus * (1-k), 297, 303, Color("39fff0", 0.22 - flicker * 0.75))
	_mist(Rect2(0, 60, 184, 240), 28, GOLD)
	if not GameState.reduced_motion:
		for i in 42:
			var p := Vector2(1082 + fposmod(i * 19.8, 183), fposmod(i * 25.2 + clock * (153 + i % 6 * 31), 280))
			draw_line(p, p + Vector2(-3, 14), Color("bfeaff34"), 1, true)

func _workbench() -> void:
	draw_texture_rect(BENCH, SCREEN, false)
	_light(Vector2(80, 174), 280, 267, Color("44ffef", 0.21 + sin(clock * 4) * 0.045))
	if shot == "etching":
		_uncover(2.5 + elapsed)
	elif shot == "open_plate" and elapsed >= RELEASE:
		_uncover(2.5 if GameState.reduced_motion else elapsed - RELEASE)
	if shot in ["strike", "open_plate"] and not GameState.reduced_motion:
		var t := snappedf(elapsed, 0.000001)
		_hammer(t)
		_sparks(t - CONTACT)
	if cue:
		_focus(RIVET)

func _hammer(t: float) -> void:
	if t > 1.15:
		return
	# A mão com o martelo é uma camada única. A face de aço toca o rebite
	# no instante CONTACT. No recuo, a mão se afasta antes da chapa deslizar.
	const WRIST := Vector2(1174, 398)
	const FACE := Vector2(145, 620)
	const K := 0.354
	var hand := RIVET - (FACE - WRIST) * K
	var wind := 1.0 - pow(clampf((t - 0.29) / (CONTACT - 0.29), 0, 1), 2.05)
	var kick := smoothstep(CONTACT, 0.615, t)
	var leave := smoothstep(0.68, 1.15, t)
	var angle := wind * (0.16 + 0.24 * smoothstep(0.0, 0.29, t)) + kick * (0.18 - 0.055 * smoothstep(0.615, 0.72, t))
	hand += Vector2(526, -50) * (1 - smoothstep(0, 0.29, t)) + Vector2(537, -91) * leave
	hand.y -= 24.0 * wind + 22.0 * kick
	draw_set_transform(hand + Vector2(-5, 13), angle, Vector2.ONE * K)
	draw_texture(HAMMER, -WRIST, Color("0d080663"))
	draw_set_transform(hand, angle, Vector2.ONE * K)
	draw_texture(HAMMER, -WRIST)
	draw_set_transform(Vector2.ZERO)

func _sparks(age: float) -> void:
	if age < 0 or age > 0.46:
		return
	_light(RIVET, 200, 141, Color("ffe395", 0.72 * (1.0 - smoothstep(0, 0.17, age))))
	for i in 19:
		var u := minf(1, age / (0.2 + i % 5 * 0.053))
		var v := Vector2.from_angle(-2.96 + fposmod(i * 1.61, 2.77)) * (56 + i % 7 * 17)
		var p := RIVET + v * u + Vector2(0, 89 * u * u)
		draw_line(p, p - v * 0.071, Color("ffce76", 1.0 - u), 1.9, true)
		_light(p, 14, 14, Color("ffc155", 0.67 * (1.0-u)))

func _uncover(age: float) -> void:
	var slide := smoothstep(0.03, 0.73, age)
	var tilt := -0.13 * slide - 0.12 * sin(slide * PI)
	var base := PackedVector2Array(COVER)
	var center := Vector2(638, 362)
	draw_colored_polygon(base, Color("190f0c"))
	var plate := PackedVector2Array()
	var uv := PackedVector2Array()
	var shadow := PackedVector2Array()
	var trim := PackedVector2Array()
	for v in base:
		var inset := center + (v - center) * Vector2(0.963, 0.942)
		trim.append(inset)
		var q := center + (v - center).rotated(tilt) + Vector2(-435, 49) * slide
		plate.append(q)
		shadow.append(q + Vector2(8, 19) * slide)
		uv.append(v / SCREEN.size)
	draw_colored_polygon(trim, Color("774526"), uv, BENCH)
	trim.append(trim[0])
	draw_polyline(trim, Color("dfaa63"), 2.1, true)
	var count := 4.0 * smoothstep(0.36, 1.24, age)
	var mark := Rect2(553, 281, 172, 162)
	WindowArt.draw_mark(self, mark, count, true)
	for i in 4:
		var pt := WindowArt.pane_at(mark, i).get_center()
		var bright := smoothstep(0, 1, count - i)
		_light(pt, 119, 106, Color("65ffdc", (0.28 + sin(clock * 2.1 + i) * 0.079) * bright))
	for sign_x in [-1, 1]:
		var pin := center + Vector2(131 * sign_x, 0)
		draw_line(pin - Vector2(25, 0), pin + Vector2(25, 0), Color("d49756"), 1.6, true)
		_diamond(pin, 9, Color("3d1e0c"), true)
		_diamond(pin, 9, GOLD)
		_diamond(pin, 3.1, GOLD, true)
	draw_colored_polygon(shadow, Color("0c0805bd"))
	draw_colored_polygon(plate, Color.WHITE, uv, BENCH)
	plate.append(plate[0])
	draw_polyline(plate, Color("e3ac6e"), 2, true)

func _garden() -> void:
	draw_texture_rect(GARDEN, SCREEN, false)
	_light(Vector2(312, 284), 696, 621, Color("060819b2"))
	_light(Vector2(944, 289), 666, 675, Color("100d22a0"))
	_mist(Rect2(50, 96, 1170, 441), 62, BLUE)
	var approach := 0.0 if GameState.reduced_motion else 23 * (1 - smoothstep(0, 0.72, place_time))
	var soft := Color("c5c9de")
	draw_texture_rect(ART.rinne, Rect2(-66 - approach, -18, 725, 725), false, Color.WHITE if speaker == "Rinne" else soft)
	draw_set_transform(Vector2(1350 + approach, -15), 0, Vector2(-1, 1))
	draw_texture_rect(SERA, Rect2(0, 0, 712, 712), false, Color.WHITE if speaker == "Sera" else soft)
	draw_set_transform(Vector2.ZERO)
	# A mesma chapa retirada da alça, com seus cantos e rebites originais.
	_light(SEAL, 456, 372, Color("030b17ef"))
	var k := 0.72 + (0.045 if cue else 0.0)
	var corners := PackedVector2Array()
	var surface := PackedVector2Array()
	for v: Vector2 in COVER:
		corners.append(SEAL + (v - Vector2(638, 362)) * k)
		surface.append(v / SCREEN.size)
	draw_colored_polygon(corners, Color("ac938c"), surface, BENCH)
	corners.append(corners[0])
	draw_polyline(corners, GOLD, 1.3, true)
	var extent := Vector2(172, 162) * k
	var plate := Rect2(SEAL - extent * 0.5, extent)
	WindowArt.draw_mark(self, plate, 4 if cue else 0, true)
	for dir in [-1, 1]:
		var center := SEAL + Vector2(dir * 132 * k, 0)
		draw_line(center - Vector2(18, 0), center + Vector2(18, 0), GOLD, 1.1, true)
		_diamond(center, 6.5, Color("361b0a"), true)
		_diamond(center, 6.5, GOLD)
	if cue:
		_light(SEAL, 290, 252, Color("65ffdc", 0.29))
		_focus(SEAL, BLUE)

func _passage() -> void:
	draw_texture_rect(WindowArt.GLASS, SCREEN, false)
	var see := 0.0
	if shot in ["echo", "hand"]:
		see = 1.0
	elif shot == "palm":
		see = float(elapsed >= 0.92) if GameState.reduced_motion else smoothstep(0.47, 1.18, elapsed)
	var pane: Rect2 = WindowArt.PANES[3]
	# Uma parte do mesmo vidro fosco encobre a impressão. A textura reaparece
	# por transparência, sem antecipar a silhueta nem tapar a moldura.
	var src := WindowArt.GLASS.get_size() / SCREEN.size
	var frost := Rect2(Vector2(471, 118) * src, Vector2(82, 121) * src)
	draw_texture_rect_region(WindowArt.GLASS, pane, frost, Color(0.60, 0.74, 0.85, 1.0 - see))
	_light(PALM, 188, 151, Color("41adba", 0.19 * (1 - see)))
	if not GameState.reduced_motion:
		for i in 23:
			var pt := pane.position + Vector2(7 + fposmod(i * 35.07, 142), 4 + fposmod(i * 43.3 - clock * (4 + i % 7), 142))
			draw_line(pt, pt + Vector2(0, 2 + i % 3), Color("aeffed", 0.22 * (1.0 - see)), 1.1, true)
	_light(Vector2(1102, 259), 185, 219, Color("ffae44", 0.26 + sin(clock * 8.7) * 0.05))
	for i in 3:
		var window: Rect2 = WindowArt.PANES[i]
		_light(window.get_center(), 256, 231, Color("8ffff1", 0.13 + sin(clock * 2.5 + i) * 0.055))
	_mist(Rect2(204, 294, 882, 210), 27, BLUE)
	if cue:
		_focus(PALM, BLUE)
	if shot == "signal" and not GameState.reduced_motion:
		var from: Vector2 = PALM if GameState.lantern_reply == "touch" else Vector2(726, 208)
		_light(from, 273, 268, Color(GOLD, 0.32 * sin(PI * smoothstep(0, 2.9, elapsed))))
	if shot == "palm" and not GameState.reduced_motion:
		for t in taps:
			var r := t / 0.77
			draw_arc(PALM, 17 + 136 * r, 0, TAU, 80, Color(BLUE, 0.85 * (1-r)), 1.8, true)
			_light(PALM, 242, 242, Color(BLUE, 0.43 * (1-r)))
