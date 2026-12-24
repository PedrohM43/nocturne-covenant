extends Control
## Ilustrações em 1280 × 720. Tempo de plano e de cenário independentes das falas.
const Paper := preload("res://scripts/ui/WatchPaper.gd")
const TABLE := Vector2(596, 487)
const LAMP := Vector2(505, 480)
const POOL := Paper.POOL
const GUARD_RECT := Rect2(104, 380, 232, 57)
const ARCHIVE_RECT := Rect2(946, 168, 259, 57)
const DOCK := Vector2(417, 408)
const ARCHIVE := Vector2(867, 197)
const SCREEN := Rect2(0, 0, 1280, 720)
const GOLD := Color("ffcf86")
const BLUE := Color("90ecff")
const ART := {
	"inn": preload("res://assets/vespera/maren.png"),
	"room": preload("res://assets/city/05_interiors/watcher_room.webp"),
	"lantern": preload("res://assets/prologue/lantern.png"),
	"city": preload("res://assets/city/02_city_master/city_vespera_clean.webp"),
	"guard": preload("res://assets/city/09_ui/icon_lower_docks.png"),
	"archive": preload("res://assets/city/09_ui/icon_order_archive.png"),
	"docks": preload("res://assets/city/05_interiors/lower_docks.webp"),
	"rinne": preload("res://assets/prologue/rinne.png"),
	"library": preload("res://assets/city/05_interiors/order_archive.webp"),
	"ines": preload("res://assets/vespera/ines.png"),
	"nina": preload("res://assets/vespera/nina.png")
}
const KNOCK := preload("res://assets/vespera/knock.wav")
const REPLY := preload("res://assets/vespera/reply.wav")
var shot := ""
var place := ""
var elapsed := 0.0
var clock := 0.0
var place_time := 0.0
var hovered := ""
var selected := ""
var cue := false
var route_time := 0.0
var taps: Array[float] = []
var reply := false
var glow := GradientTexture2D.new()
var shade := GradientTexture2D.new()
var tap_player := AudioStreamPlayer.new()
var reply_player := AudioStreamPlayer.new()

func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	glow.fill = GradientTexture2D.FILL_RADIAL
	glow.fill_from = Vector2(0.5, 0.5)
	glow.fill_to = Vector2(1, 0.5)
	glow.width = 192
	glow.height = 192
	glow.gradient = Gradient.new()
	glow.gradient.set_color(0, Color.WHITE)
	glow.gradient.set_color(1, Color(1, 1, 1, 0))
	glow.gradient.add_point(0.46, Color(1, 1, 1, 0.25))
	shade.fill_to = Vector2(0, 1)
	shade.height = 512
	shade.gradient = Gradient.new()
	shade.gradient.set_color(0, Color("050810dd"))
	shade.gradient.set_color(1, Color("070911ff"))
	shade.gradient.add_point(0.155, Color("05071100"))
	shade.gradient.add_point(0.65, Color("06081400"))
	shade.gradient.add_point(0.775, Color("080c19db"))
	shade.gradient.add_point(0.90, Color("070912f0"))
	for player in [tap_player, reply_player]:
		player.max_polyphony = 2
		player.volume_db = -6.0
		add_child(player)
	tap_player.stream = KNOCK
	reply_player.stream = REPLY

func _exit_tree() -> void:
	tap_player.stop()
	reply_player.stop()

func set_shot(id: String) -> void:
	if shot == id:
		return
	shot = id
	elapsed = 0
	var location := id
	match shot:
		"tea", "tap", "again", "silence", "answer": location = "inn"
		"room", "vow": location = "room"
		"docks", "call": location = "docks"
		"archive", "scraps": location = "library"
		"chart", "ink": location = "chart"
		"nina", "back": location = "nina"
	if place != location:
		place = location
		place_time = 0
	queue_redraw()

func select_order(id: String) -> void:
	selected = id
	route_time = 0
	queue_redraw()

func knock(from_below: bool) -> void:
	taps.append(0.0)
	reply = from_below
	if not AudioManager.muted and not DisplayServer.get_name().contains("headless"):
		(reply_player if reply else tap_player).play()
	queue_redraw()

func _process(delta: float) -> void:
	if not GameState.reduced_motion:
		clock += delta
	elapsed += delta
	place_time += delta
	route_time += delta
	for i in range(taps.size() - 1, -1, -1):
		taps[i] += delta
		if taps[i] >= 0.77:
			taps.remove_at(i)
	if not GameState.reduced_motion or elapsed < 0.4:
		queue_redraw()

func _light(center: Vector2, width: float, height: float, tint: Color) -> void:
	var extent := Vector2(width, height)
	draw_texture_rect(glow, Rect2(center - extent * 0.5, extent), false, tint)

func _diamond(point: Vector2, radius: float, tint: Color, solid := false) -> void:
	draw_set_transform(point, PI / 4.0)
	draw_rect(Rect2(-radius, -radius, radius * 2, radius * 2), tint, solid, -1 if solid else 1.5, true)
	draw_set_transform(Vector2.ZERO)

func _focus(point: Vector2, tint := GOLD) -> void:
	var f := 0.5 + 0.5 * sin(clock * 3.1)
	_light(point, 123, 105, Color(tint, 0.28 + f * 0.17))
	_diamond(point, 15 + f * 2, Color("101421ca"), true)
	_diamond(point, 15 + f * 2, tint)
	_diamond(point, 5, tint, true)

func _mist(box: Rect2, count: int, tint: Color) -> void:
	for i in count:
		var p := box.position + Vector2(fposmod(i * 131.3 + sin(i + clock * 0.84) * 16, box.size.x), fposmod(i * 56.73 - clock * (9 + i % 5), box.size.y))
		var a := 0.5 + 0.48 * sin(1.9 * i + clock * 2.1)
		draw_circle(p, 1 + i % 3 * 0.33, Color(tint, a * 0.75), true, -1, true)
		_light(p, 15, 15, Color(tint, a * 0.27))

func _tavern() -> void:
	draw_texture_rect(ART.inn, SCREEN, false)
	_light(Vector2(86, 350), 282, 304, Color(GOLD, 0.26 + sin(clock * 9.0) * 0.045))
	_light(Vector2(866, 477), 370, 90, Color(GOLD, 0.13 + sin(clock * 6.1) * 0.02))
	for i in 44:
		var p := Vector2(877 + fposmod(i * 89.4, 316), fposmod(i * 56.9 + clock * (161.5 + i % 14), 289))
		draw_line(p, p + Vector2(-1.5, 9), Color("b1e1ff45"), 1, true)
	for i in 3:
		var steam := PackedVector2Array()
		for j in 20:
			steam.append(Vector2(865 + i * 24 + j * 0.7 * sin(clock * 2.0 + j * 0.25 + i), 410 - j * 4))
		draw_polyline(steam, Color(0.9, 0.95, 1, 0.09), 2.6, true)
	if reply:
		draw_rect(SCREEN, Color("0e122f46"))
		_light(Vector2(889, 412), 373, 235, Color(BLUE, 0.19))
	if not GameState.reduced_motion:
		for age in taps:
			var shade_alpha := 1.0 - age / 0.77
			var color := BLUE if reply else GOLD
			draw_set_transform(Vector2(888, 418), -0.01, Vector2(1, 0.205))
			draw_arc(Vector2.ZERO, 8 + age * 92, 0, TAU, 48, Color(color, shade_alpha), 4.0, true)
			draw_set_transform(TABLE, 0.0, Vector2(1, 0.37))
			draw_arc(Vector2.ZERO, 22 + age * 179, 0, TAU, 72, Color(color, shade_alpha * 0.71), 2.7, true)
			draw_set_transform(Vector2.ZERO)
			_light(TABLE, 294, 129, Color(color, shade_alpha * 0.50))
	if cue:
		_focus(TABLE)

func _tower(t: float) -> void:
	draw_texture_rect(ART.room, SCREEN, false)
	_light(Vector2(904, 274), 544, 521, Color(BLUE, 0.11))
	_mist(Rect2(160, 108, 956, 399), 27, GOLD)
	if shot == "room":
		_light(LAMP, 250, 184, Color(GOLD, 0.35 + 0.06 * sin(clock * 6.0)))
		if cue:
			_focus(LAMP)
	else:
		var u := smoothstep(0, 0.51, t)
		draw_rect(SCREEN, Color(0.017, 0.024, 0.071, 0.69 * u))
		var p := LAMP.lerp(Vector2(637, 298), u)
		var sz := Vector2(446, 483) * lerpf(0.20, 1.0, u)
		_light(p, 782, 701, Color("16c3d04f"))
		draw_texture_rect_region(ART.lantern, Rect2(p - sz * 0.5, sz), Rect2(26, 0, 631, 683))
		_light(p + Vector2(0, 61), 189, 195, Color(BLUE, 0.34 + 0.09 * sin(clock * 7.2)))
		_mist(Rect2(345, 91, 589, 430), 68, BLUE)

func _route(id: String, a: Vector2, b: Vector2, end: Vector2, rect: Rect2, color: Color) -> void:
	var active := selected == id
	var emphasis := active or hovered == id
	var opacity := 1.0 if emphasis else (0.85 if selected.is_empty() else 0.49)
	var origin := Vector2(458, 95)
	var wave := 0.5 + 0.5 * sin(clock * 3.33)
	var width := 2.0 if emphasis else 1.2
	for i in 42:
		var p := origin.bezier_interpolate(a, b, end, i / 42.0)
		var q := origin.bezier_interpolate(a, b, end, (i + 1.0) / 42.0)
		draw_line(p, q, Color("050c19a4"), width + 2, true)
		if active or i % 2 == 0:
			draw_line(p, q, Color(color, opacity * 0.88), width, true)
	if active and not GameState.reduced_motion:
		var head := origin.bezier_interpolate(a, b, end, fposmod(route_time * 0.61, 1.0))
		_light(head, 57, 57, Color(color, 0.83))
		_diamond(head, 3.7, Color.WHITE, true)
	draw_line(end, Vector2(rect.end.x if id == "guard" else rect.position.x, end.y), color, 1.1)
	_light(end, 192, 192, Color(color, opacity * 0.45))
	draw_circle(end, 52, Color("080e19ed"), true, -1, true)
	draw_arc(end, 49, 0, TAU, 72, Color(color, opacity), 1.5, true)
	draw_arc(end, 54 + 2 * wave, 0, TAU, 72, Color(color, opacity * 0.69), 1.1, true)
	draw_texture_rect(ART[id], Rect2(end - Vector2(43, 43), Vector2(86, 86)), false, Color(1, 1, 1, 0.76 + opacity * 0.24))
	for sign_y in [-1, 1]:
		_diamond(end + Vector2(0, 54 * sign_y), 4.3, color, true)
	if active:
		draw_rect(rect.grow(4), color, false, 1.6, true)
		_diamond(Vector2(rect.get_center().x, rect.end.y + 4), 5.8, color, true)

func _city() -> void:
	draw_texture_rect(ART.city, SCREEN, false)
	draw_rect(SCREEN, Color("05091659"))
	_mist(Rect2(87, 112, 1106, 394), 49, GOLD)
	_route("guard", Vector2(220, 95), Vector2(185, 308), DOCK, GUARD_RECT, BLUE)
	_route("archive", Vector2(551, 34), Vector2(793, 43), ARCHIVE, ARCHIVE_RECT, GOLD)
	_light(Vector2(458, 95), 175, 175, Color(BLUE, 0.45))
	_diamond(Vector2(458, 95), 10, Color("152849ea"), true)
	_diamond(Vector2(458, 95), 10, BLUE)
	_diamond(Vector2(458, 95), 4, Color.WHITE, true)

func _docks(t: float) -> void:
	draw_texture_rect(ART.docks, SCREEN, false)
	_light(Vector2(889, 213), 470, 390, Color(BLUE, 0.14))
	_mist(Rect2(44, 255, 1190, 261), 38, GOLD)
	if shot == "docks":
		var offset := (1.0 - smoothstep(0, 0.6, t)) * 29
		_light(Vector2(493, 306), 859, 666, Color("0b0916b6"))
		draw_texture_rect(ART.rinne, Rect2(107 - offset, -31, 702, 702), false)
	else:
		# O pregão de Kenji vem das bancas acesas do outro lado da água.
		draw_rect(SCREEN, Color("10111f38"))
		_light(Vector2(550, 364), 548, 312, Color(GOLD, 0.21 + 0.035 * sin(clock * 4)))
		for i in 3:
			var k := fposmod(clock * 0.55 + i * 0.33, 1.0)
			draw_arc(Vector2(521, 363), 19 + 133 * k, -0.93, 0.52, 33, Color(GOLD, (1.0 - k) * 0.6), 1.7, true)

func _library(t: float) -> void:
	draw_texture_rect(ART.library, SCREEN, false)
	_mist(Rect2(80, 100, 1100, 428), 47, GOLD)
	if shot == "archive":
		_light(Vector2(661, 250), 821, 770, Color("d6a6784b"))
		var offset := (1.0 - smoothstep(0, 0.56, t)) * 26
		draw_texture_rect(ART.ines, Rect2(265 + offset, 47, 725, 1087), false)
	else:
		draw_rect(SCREEN, Color("0408178a"))
		Paper.draw_archive(self, t)

func _morning(t: float) -> void:
	if shot == "bench":
		draw_texture_rect_region(ART.nina, SCREEN, Rect2(0, 455, 552, 310.5))
		_light(Vector2(914, 301), 493, 339, Color(GOLD, 0.15))
	else:
		draw_texture_rect(ART.nina, SCREEN, false)
		_light(Vector2(535, 178), 335, 380, Color(GOLD, 0.14))
		for i in 15:
			var p := Vector2(410 + (i * 47) % 121, 236 + (i * 19) % 101)
			_light(p, 56, 4, Color(GOLD, 0.43 + 0.39 * sin(clock * 4.7 + i)))
		if shot == "back":
			draw_rect(SCREEN, Color("060917aa"))
			Paper.draw_back(self, t)

func _draw() -> void:
	var t := 50.0 if GameState.reduced_motion else elapsed
	match place:
		"inn": _tavern()
		"room": _tower(t)
		"city": _city()
		"docks": _docks(t)
		"library": _library(t)
		"bench", "nina": _morning(t)
		"chart":
			draw_texture_rect(Paper.CHART, SCREEN, false)
			if shot == "ink":
				Paper.draw_pool(self, POOL, 1.0, clampf(t / 2.15, 0, 1))
			elif cue:
				_focus(POOL, BLUE)
	_frame()

func _frame() -> void:
	if not GameState.reduced_motion and place_time < 0.38:
		draw_rect(SCREEN, Color(0.03, 0.034, 0.068, 0.65 * (1.0 - smoothstep(0, 0.38, place_time))))
	draw_texture_rect(shade, SCREEN, false)
	draw_line(Vector2(33, 76), Vector2(381, 76), Color(GOLD, 0.68), 1.2)
	_diamond(Vector2(33, 76), 3.9, GOLD, true)
	draw_line(Vector2(38, 546), Vector2(1242, 546), Color(GOLD, 0.62), 1.2)
	for x in [38, 1242]:
		_diamond(Vector2(x, 546), 4.1, GOLD, true)
	_diamond(Vector2(640, 546), 8.0, Color("090e19"), true)
	_diamond(Vector2(640, 546), 8.0, GOLD)
	_diamond(Vector2(640, 546), 3.5, BLUE if shot in ["answer", "vow"] else GOLD, true)
