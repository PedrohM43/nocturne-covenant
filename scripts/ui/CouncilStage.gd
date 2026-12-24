extends "res://scripts/ui/VesperaStage.gd"
## Direção de fotografia da reunião, das duas ordens e do bilhete de Sera.
const Writing := preload("res://scripts/ui/VigiaInk.gd")
const ESCORT := Rect2(139, 439, 383, 59)
const WINDOWS := Rect2(758, 439, 383, 59)
const PLAN_PANELS := [Rect2(47, 114, 568, 407), Rect2(665, 114, 568, 407)]
const STONES := Vector2(543, 472)
const HAND := Vector2(260, 459)
const PAPER_ANCHOR := Vector2(763, 321)
const HOTSPOTS := {
	"tiles": Rect2(STONES - Vector2(149, 96), Vector2(298, 135)),
	"chart": Rect2(POOL - Vector2(185, 161), Vector2(370, 271)),
	"written": Rect2(PAPER_ANCHOR - Vector2(308, 128), Vector2(616, 286)),
	"palm": Rect2(HAND - Vector2(175, 84), Vector2(330, 154))
}
const ALBUM := {
	"ache": preload("res://assets/council/maren.png"),
	"table": preload("res://assets/council/table.png"),
	"seat": preload("res://assets/council/seat.png"),
	"lantern": preload("res://assets/council/window.png"),
	"palm": preload("res://assets/council/sera.png"),
	"cuff": preload("res://assets/council/cuff.png"),
	"gate": preload("res://assets/city/05_interiors/east_cistern.webp"),
	"bridge": preload("res://assets/council/bridge.png"),
	"street": preload("res://assets/council/street.png")
}
const FOLEY := {
	"ivory": preload("res://assets/council/ivory.wav"),
	"wood": preload("res://assets/council/wood.wav"),
	"quill": preload("res://assets/council/quill.wav"),
	"fold": preload("res://assets/council/fold.wav")
}
const FIRST_HIT := 0.32
const NEXT_HIT := 0.76
const WRITE_START := 0.46
# O ruído de papel começa leve. O vinco de maior intensidade vem 0,47 s depois.
const CREASE := 0.14
var speaker := ""
var ink := Writing.new()
var sounds := {}
var key_light := 0.0

func _ready() -> void:
	super()
	for key in FOLEY:
		var fx := AudioStreamPlayer.new()
		fx.stream = FOLEY[key]
		fx.volume_db = -7 if key in ["ivory", "wood"] else -3
		add_child(fx)
		sounds[key] = fx

func _exit_tree() -> void:
	for fx in sounds.values():
		fx.stop()
	super()

func set_shot(id: String) -> void:
	var old := place
	var age := place_time
	super(id)
	match id:
		"inn", "tiles", "score", "winner", "ache": place = "inn"
		"table", "stay", "volunteer": place = "table"
		"seat", "cup": place = "seat"
		"lantern", "light": place = "lantern"
		"chart", "ink", "written": place = "chart"
		"palm", "give", "fold": place = "palm"
	if old == place:
		place_time = age
	if id == "chart":
		AudioManager.play("card_draw", 0)
	if id == "give":
		sounds.quill.stop()
	if id == "stroke":
		AudioManager.play("card_draw", 0)
	key_light = _key() if old != place or GameState.reduced_motion else key_light
	queue_redraw()

func _key() -> float:
	return float({"Kaelen": 276, "Rinne": 509, "Vex": 743, "Sera": 1075}.get(speaker, 640))

func _process(delta: float) -> void:
	var before := snappedf(elapsed, 0.000001)
	super(delta)
	var now := snappedf(elapsed, 0.000001)
	key_light = lerpf(key_light, _key(), 1.0 - exp(-6.4 * delta))
	if AudioManager.muted or DisplayServer.get_name().contains("headless"):
		return
	match shot:
		"score":
			if before < FIRST_HIT and now >= FIRST_HIT:
				sounds.ivory.play()
			if before < NEXT_HIT and now >= NEXT_HIT:
				sounds.wood.play()
		"ink":
			if before < WRITE_START and now >= WRITE_START:
				sounds.quill.play()
		"give":
			if before < CREASE and now >= CREASE:
				sounds.fold.play()

func _appear(from: float, to: float, time: float) -> float:
	return 1.0 if GameState.reduced_motion else smoothstep(from, to, time)

func _rain(box: Rect2, drops: int, intensity := 1.0) -> void:
	for i in drops:
		var p := box.position + Vector2(fposmod(i * 79.03 - clock * 13.0, box.size.x),
				fposmod(i * 41.21 + clock * (245 + (i * 37) % 178), box.size.y))
		draw_line(p, p + Vector2(-1, 5 + i % 12), Color(0.64, 0.83, 0.98, intensity * (0.066 + (i % 9) * 0.018)), 1, true)

func _flame(p: Vector2, radius: float) -> void:
	var pulse := sin(clock * 8.3 + p.x) * 0.048 + sin(clock * 15.5 + p.y) * 0.023
	_light(p, radius, radius * 1.37, Color(GOLD, 0.31 + pulse))
	_light(p, radius * 0.33, radius * 0.43, Color("fff8d96a"))

func _steam(p: Vector2) -> void:
	for i in 3:
		var path := PackedVector2Array()
		for j in 28:
			path.append(p + Vector2(i * 13 + sin(clock * 1.6 + j * 0.21 + i) * (j + 3) * 0.46, -j * 2.6))
		draw_polyline(path, Color(0.96, 0.92, 0.87, 0.112 + sin(clock * 1.5 + i) * 0.03), 3, true)

func _stone(pos: Vector2, turn: float, left: int, right: int, t: float) -> void:
	var flip := t * PI
	var stretch := absf(cos(flip))
	var lift := sin(flip)
	draw_set_transform(pos + Vector2(7, 10), turn, Vector2(1, 0.61))
	draw_rect(Rect2(-56, -28, 112, 56), Color(0.06, 0.03, 0.05, 0.61 - 0.39 * lift))
	draw_set_transform(pos - Vector2(0, 66 * lift), turn, Vector2(1, 0.61))
	var box := Rect2(-55, -28 * stretch, 110, 56 * stretch)
	draw_rect(Rect2(box.position, box.size + Vector2(0, 14)), Color("492911"))
	draw_rect(Rect2(box.position, box.size + Vector2(0, 10)), Color("a96f39"))
	draw_rect(box, Color("fbe0ab") if t >= 0.5 else Color("482e25"))
	draw_rect(box.grow(-1.2), Color("9a6638"), false, 2.1, true)
	if stretch > 0.31:
		if t < 0.5:
			draw_rect(box.grow(-5), Color("c19654"), false, 1.5, true)
			_diamond(Vector2.ZERO, 11, GOLD)
			_diamond(Vector2.ZERO, 5.5, GOLD, true)
		else:
			draw_line(Vector2(0, box.position.y + 2), Vector2(0, box.end.y - 2), Color("97663b"), 2.4, true)
			for k in 2:
				var n := right if k else left
				var center := Vector2(27.5 if k else -27.5, 0)
				var pip := Color("361e14") if n != 1 else Color("9e3522")
				if n % 2:
					draw_circle(center, 5.2, pip, true, -1, true)
				for j in n - n % 2:
					var spots := [Vector2(-13, -13), Vector2(13, 13), Vector2(13, -13), Vector2(-13, 13)]
					draw_circle(center + spots[j] * Vector2(1, stretch), 4.85, pip, true, -1, true)
	draw_set_transform(Vector2.ZERO)

func _domino() -> void:
	if shot == "ache":
		var chill := _appear(0, 1.05, elapsed)
		_panorama(ALBUM.ache, SCREEN, Vector2(0.46, 0.46), 1.0 + 0.055 * chill)
		_rain(Rect2(1070, 0, 201, 362), 36, 0.85)
		draw_rect(SCREEN, Color(0.055, 0.082, 0.17, 0.21 * chill))
		_light(Vector2(150, 322), 411, 217, Color(GOLD, 0.12))
		return
	var inspect := cue
	cue = false
	_tavern()
	cue = inspect
	if shot == "inn":
		return
	var age := elapsed if shot == "score" else (0.0 if shot == "tiles" else 2.0)
	var low := 0.0 if shot == "tiles" else _appear(0, FIRST_HIT, age)
	var high := 0.0 if shot == "tiles" else _appear(0.42, NEXT_HIT, age)
	_stone(STONES + Vector2(-61, 2), 0.07, 4, 3, low)
	_stone(STONES + Vector2(66, -9), -0.086, 1, 2, high)
	if inspect:
		_focus(STONES + Vector2(0, -64))

func _meeting() -> void:
	var close := shot in ["volunteer", "stay"]
	var factor := 1.0 if GameState.reduced_motion else smoothstep(0, 5, place_time)
	var zoom := (1.20 if close else 1.0) + 0.032 * factor
	var anchor := Vector2(1204, 283) if close else Vector2(674, 233)
	draw_set_transform(anchor * (1.0 - zoom), 0, Vector2.ONE * zoom)
	draw_texture_rect(ALBUM.table, SCREEN, false)
	_flame(Vector2(21, 482), 211)
	_flame(Vector2(111, 552), 174)
	_rain(Rect2(767, 0, 204, 156), 39, 0.75)
	_light(Vector2(key_light, 310), 422, 438, Color(BLUE if speaker == "Sera" else GOLD, 0.091))
	_mist(Rect2(408, 338, 513, 194), 27, GOLD)
	draw_set_transform(Vector2.ZERO)

func _fading_route() -> void:
	draw_texture_rect(Paper.CHART, SCREEN, false)
	Paper.draw_pool(self, Vector2(509, 237), 0.67, 1)
	var point := Vector2(895, 391)
	var road := PackedVector2Array([Vector2(278, 335),Vector2(409, 383),Vector2(562, 352),
			Vector2(663, 419),Vector2(769, 420),point])
	var fraction := 1.0 - 0.53 * _appear(0.42, 3.1, elapsed)
	Paper._stroke(self, road, Color("883831"), 4.6, fraction)
	draw_string(ThemeUI.title_font(), Vector2(804, 337), "Cisterna", HORIZONTAL_ALIGNMENT_LEFT, -1, 29, Color("573325"))
	_diamond(point, 28, Color("823b30"))
	for i in 4:
		var p := point + Vector2(-5 + i * 2, -10 + 5 * i)
		draw_line(p, p + Vector2(12, 0), Color("823b30"), 3, true)
	if not GameState.reduced_motion:
		for i in 32:
			var at := i / 32.0
			var f := clampf((elapsed - 0.5 - at * 2.4) * 1.65, 0, 1)
			if f > 0 and f < 1:
				var p := point.lerp(Vector2(570, 388), at) + Vector2(sin(i * 23.7) * 12, sin(at * 3.9) * 42 - 53 * f)
				draw_circle(p, 2.7 * (1 - f), Color("8e3633"))

func _panorama(texture: Texture2D, box: Rect2, center: Vector2, zoom := 1.0) -> Rect2:
	var dim := texture.get_size()
	var sample := box.size * minf(dim.x / box.size.x, dim.y / box.size.y) / zoom
	var origin := (dim * center - sample * 0.5).clamp(Vector2.ZERO, dim - sample)
	draw_texture_rect_region(texture, box, Rect2(origin, sample))
	return Rect2(origin, sample)

func _plans() -> void:
	draw_texture_rect(ART.city, SCREEN, false, Color("797784"))
	draw_rect(SCREEN, Color("070e1c8b"))
	for i in 2:
		var plan := "escort" if i == 0 else "windows"
		var box: Rect2 = PLAN_PANELS[i]
		var marked := selected == plan
		var highlight := hovered == plan or marked
		var tint := GOLD if i == 0 else BLUE
		var side := Vector2(0.50, 0.48 if i == 0 else 0.54)
		var image: Texture2D = ALBUM.bridge if i == 0 else ALBUM.street
		var appear := _appear(0, 0.36, route_time) if marked else 0.0
		draw_rect(box.grow(7), Color("060a14da"))
		_panorama(image, box, side, 1.0 + 0.045 * appear)
		if not highlight:
			draw_rect(box, Color("050b1d50"))
		if not selected.is_empty() and not marked:
			draw_rect(box, Color("070b1960"))
		draw_texture_rect(shade, box, false)
		draw_rect(box.grow(1), Color(tint, 1.0 if highlight else 0.58), false, 2 if highlight else 1, true)
		draw_rect(box.grow(-5), Color(tint, 0.42), false, 1, true)
		for x in [box.position.x, box.end.x]:
			for y in [box.position.y, box.end.y]:
				_diamond(Vector2(x, y), 5.6, tint, true)
		draw_string(ThemeUI.title_font(), Vector2(box.position.x, 164), "A ponte" if i == 0 else "O canal",
				HORIZONTAL_ALIGNMENT_CENTER, box.size.x, 26, Color("fff4dd"))
		if marked:
			var seal := Vector2(box.get_center().x, 400)
			_light(seal, 240, 165, Color(tint, 0.55))
			_diamond(seal, 21, Color("0b1124"), true)
			_diamond(seal, 21, tint)
			_diamond(seal, 8, tint, true)
			for sign_value in [-1,1]:
				var step := Vector2(sign_value, 0)
				draw_line(seal + step * 22, seal + step * (22 + 140 * appear), tint, 1.25, true)

func _deliver() -> void:
	var bridge := shot == "bridge"
	var slide := _appear(0.0, 5.0, elapsed)
	var view := _panorama(ALBUM[shot], SCREEN, Vector2(0.5, 0.39 + 0.052 * slide) if bridge else Vector2(0.5, 0.52), 1.0 + 0.045 * slide)
	_rain(Rect2(0, 0, 1280, 550), 132)
	# Coordenadas da arte original. Usar o mesmo recorte do panorama durante a aproximação.
	var points := [Vector2(87, 205), Vector2(132, 232), Vector2(239, 229), Vector2(295, 277),
			Vector2(391, 315), Vector2(478, 334), Vector2(590, 369), Vector2(706, 396), Vector2(801, 441)]
	if not bridge:
		points = [Vector2(57, 147), Vector2(929, 265), Vector2(170, 223), Vector2(848, 340),
				Vector2(220, 184), Vector2(778, 226), Vector2(501, 183), Vector2(714, 233)]
	for i in points.size():
		var t := _appear(i * 0.26, i * 0.26 + 0.49, elapsed)
		var pos: Vector2 = (points[i] - view.position) * SCREEN.size / view.size
		_light(pos, 151, 156, Color(GOLD, t * 0.46))
		_light(pos, 33, 45, Color("fffdd4", t * 0.84))
		if t > 0 and t < 1:
			draw_arc(pos, 10 + t * 56, 0, TAU, 36, Color(GOLD, 1.0 - t), 1.6, true)

func _family() -> void:
	var seated := place == "seat"
	var anchor := Vector2(724, 450) if seated else Vector2(601, 362)
	var zoom := 1.0 + 0.066 * _appear(0.0, 9.0, place_time)
	draw_set_transform(anchor * (1 - zoom), 0.0, Vector2.ONE * zoom)
	draw_texture_rect(ALBUM[place], SCREEN, false)
	if seated:
		_steam(Vector2(756, 480))
		_flame(Vector2(1194, 430), 167)
		_rain(Rect2(956, 0, 315, 179), 29)
		_mist(Rect2(2, 280, 100, 193), 15, GOLD)
	else:
		_rain(Rect2(70, 3, 426, 445), 159, 1.08)
		_flame(Vector2(590, 376), 250)
		_light(Vector2(190, 250), 201, 173, Color(GOLD, 0.42 + sin(clock * 1.7) * 0.18))
		_light(Vector2(392, 286), 132, 98, Color(GOLD, 0.37 + sin(clock * 1.7 + PI) * 0.16))
		for i in 8:
			var wave := Vector2(193 + 10 * sin(i + clock), 431 + 8 * i + 2 * sin(i * 2 + clock))
			_light(wave, 62 + 34 * cos(i + clock * 2), 7, Color("ffc66b8f"))
	draw_set_transform(Vector2.ZERO)

func _conversation() -> void:
	draw_texture_rect(ALBUM[place], SCREEN, false)
	if place == "palm":
		_flame(Vector2(62, 156), 186)
		_flame(Vector2(161, 242), 129)
		_rain(Rect2(253, 0, 253, 329), 37, 0.48)
		_mist(Rect2(62, 151, 459, 245), 23, GOLD)
		if cue:
			_focus(HAND, GOLD)
		if shot in ["give", "fold"]:
			ink.fold(self, HAND, 1.0 if shot == "fold" else _appear(0, 1.31, elapsed))
	else:
		_flame(Vector2(71, 146), 154)
		_light(Vector2(704, 330), 147, 119, Color(BLUE, 0.12 + 0.06 * sin(3 * clock)))

func _write() -> void:
	draw_texture_rect(Paper.CHART, SCREEN, false)
	var opened := 0.0 if shot == "chart" else (1.0 if shot == "written" else _appear(0, 0.40, elapsed))
	Paper.draw_pool(self, POOL.lerp(Vector2(346, 283), opened), 1.0 - 0.32 * opened, 1.0)
	if shot == "chart":
		if cue:
			_focus(POOL, GOLD)
		return
	draw_rect(SCREEN, Color(0.056, 0.033, 0.09, 0.33 * opened))
	var t := 1.0 if shot == "written" or GameState.reduced_motion else clampf((elapsed - WRITE_START) / 2.05, 0, 1)
	ink.sheet(self, PAPER_ANCHOR + Vector2(105, 512) * (1.0 - opened), 1.02, t, t > 0.0 and t < 1.0)
	if cue:
		_focus(PAPER_ANCHOR + Vector2(0, 125), BLUE)

func _cistern() -> void:
	var zoom := 1.0 + 0.062 * _appear(0.0, 6.0, place_time)
	_panorama(ALBUM.gate, SCREEN, Vector2(0.75, 0.44), zoom)
	_light(Vector2(928, 307), 489, 408, Color(BLUE, 0.16))
	_mist(Rect2(303, 349, 762, 189), 54, BLUE)
	draw_set_transform(Vector2(793, 490), 0, Vector2(1, 0.195))
	for i in 3:
		var age := fposmod(clock * 0.52 + i / 3.0, 1.0)
		draw_arc(Vector2.ZERO, 2 + 194 * age, 0, TAU, 80, Color(BLUE, 0.48 * (1.0 - age)), 3.2, true)
	draw_set_transform(Vector2.ZERO)

func _draw() -> void:
	match place:
		"inn": _domino()
		"table": _meeting()
		"stroke": _fading_route()
		"plans": _plans()
		"bridge", "street": _deliver()
		"seat", "lantern": _family()
		"palm", "cuff": _conversation()
		"chart": _write()
		"gate": _cistern()
		_: draw_rect(SCREEN, Color("080914"))
	_frame()
