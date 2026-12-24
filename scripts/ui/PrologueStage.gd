extends Control
## Palco em coordenadas do viewport de projeto (1280 × 720, canvas_items / keep).
const ART := {
	"kitchen": preload("res://assets/prologue/kitchen.png"),
	"chair": preload("res://assets/prologue/chair.png"),
	"shore": preload("res://assets/prologue/shore.png"),
	"lantern": preload("res://assets/prologue/lantern.png"),
	"fisher": preload("res://assets/prologue/fisher.png"),
	"street": preload("res://assets/prologue/street.png"),
	"bakery": preload("res://assets/prologue/bakery.png"),
	"Rinne": preload("res://assets/prologue/rinne.png"),
	"Kaelen": preload("res://assets/prologue/kaelen.png"),
	"Vex": preload("res://assets/prologue/vex.png"),
	"Sera": preload("res://assets/prologue/sera.png"),
	"sentinel": preload("res://assets/enemies/sentinela_oca.png")
}
const SCREEN := Rect2(0, 0, 1280, 720)
const CUP := Vector2(802, 446)
const GOLD := Color("f4cc87")
const ICE := Color("85e8ff")
var shot := ""
var speaker := ""
var elapsed := 0.0
var clock := 0.0
var place_time := 0.0
var glow: GradientTexture2D
var shade: GradientTexture2D
var mist: NoiseTexture2D
var sentinel := Sprite2D.new()
var enemy_fx := ShaderMaterial.new()
var portrait := Sprite2D.new()
var reflected := false
var lift := 0.0

func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	glow = GradientTexture2D.new()
	glow.fill = GradientTexture2D.FILL_RADIAL
	glow.fill_from = Vector2(0.5, 0.5)
	glow.fill_to = Vector2(1.0, 0.5)
	glow.width = 192
	glow.height = 192
	glow.gradient = Gradient.new()
	glow.gradient.set_color(0, Color.WHITE)
	glow.gradient.set_color(1, Color(1, 1, 1, 0))
	glow.gradient.add_point(0.46, Color(1, 1, 1, 0.26))
	shade = GradientTexture2D.new()
	shade.fill_to = Vector2(0, 1)
	shade.height = 256
	shade.gradient = Gradient.new()
	shade.gradient.set_color(0, Color("050812c9"))
	shade.gradient.set_color(1, Color("050712fe"))
	shade.gradient.add_point(0.15, Color("05081200"))
	shade.gradient.add_point(0.64, Color("05081200"))
	shade.gradient.add_point(0.81, Color("060812db"))
	sentinel.texture = ART.sentinel
	sentinel.position = Vector2(640, 389)
	enemy_fx.shader = preload("res://assets/d1/stage/campaign_enemy.gdshader")
	enemy_fx.set_shader_parameter("key_high", 0.058)
	enemy_fx.set_shader_parameter("motion_scale", 0.0 if GameState.reduced_motion else 1.0)
	sentinel.material = enemy_fx
	sentinel.hide()
	add_child(sentinel)
	# Suaviza as bordas dos retratos quadrados sem editar a pintura original.
	var feather := ShaderMaterial.new()
	feather.shader = Shader.new()
	feather.shader.code = """
	shader_type canvas_item;
	void fragment() {
		float side = min(UV.x, 1.0 - UV.x);
		COLOR.a *= smoothstep(0.005, 0.125, side) * smoothstep(0.0, 0.17, 1.0 - UV.y);
	}
	"""
	portrait.material = feather
	portrait.hide()
	add_child(portrait)
	var veil := TextureRect.new()
	veil.texture = shade
	veil.mouse_filter = MOUSE_FILTER_IGNORE
	veil.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	add_child(veil)
	veil.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mist = NoiseTexture2D.new()
	var noise := FastNoiseLite.new()
	noise.frequency = 0.014
	noise.fractal_octaves = 4
	mist.noise = noise
	mist.seamless = true
	mist.color_ramp = Gradient.new()
	mist.color_ramp.set_color(0, Color(1, 1, 1, 0))
	mist.color_ramp.set_color(1, Color.WHITE)
	mist.color_ramp.add_point(0.37, Color(1, 1, 1, 0))

func set_shot(next: String, who: String) -> void:
	reflected = shot == "choice" and next == "fisher"
	if next != shot:
		place_time = 0
	shot = next
	sentinel.visible = shot == "sentinel"
	speaker = who
	portrait.visible = shot in ["street", "bakery"] and ART.has(speaker)
	if portrait.visible:
		portrait.texture = ART[speaker]
		portrait.scale = Vector2.ONE * 655.0 / portrait.texture.get_width()
		portrait.position = Vector2(432, 396)
	elapsed = 0
	queue_redraw()

func _process(delta: float) -> void:
	elapsed += delta
	place_time += delta
	if not GameState.reduced_motion:
		clock += delta
	if shot in ["shore_held", "letter"]:
		lift = 1.0 if GameState.reduced_motion else minf(1.0, lift + delta * 1.35)
	if portrait.visible and not GameState.reduced_motion:
		portrait.position.x = 432 - 38 * exp(-elapsed * 6.5)
		portrait.modulate.a = smoothstep(0.0, 0.32, elapsed)
	if sentinel.visible:
		enemy_fx.set_shader_parameter("flow_time", clock)
		var rise := 1.0 if GameState.reduced_motion else smoothstep(0.0, 0.9, elapsed)
		enemy_fx.set_shader_parameter("dissolve_amount", (1.0 - rise) * 0.8)
		sentinel.scale = Vector2.ONE * (0.72 + 0.13 * rise)
	queue_redraw()

func _light(center: Vector2, radius: Vector2, tint: Color) -> void:
	draw_texture_rect(glow, Rect2(center - radius, radius * 2), false, tint)

func _backdrop(key: String, focus := Vector2(640, 360), zoom := 1.0) -> void:
	draw_texture_rect(ART[key], Rect2(focus * (1.0 - zoom), SCREEN.size * zoom), false)

func _rain(area: Rect2, count: int) -> void:
	if GameState.reduced_motion:
		return
	for i in count:
		var z := 0.35 + 0.65 * fmod(i * 0.38197, 1.0)
		var y := fposmod(i * 79.07 + clock * (250 + 350 * z), area.size.y)
		var p := area.position + Vector2(fposmod(i * 47.13 - y * 0.08, area.size.x), y)
		draw_line(p, p + Vector2(-1.1, 14) * z, Color(ICE, 0.17 * z), 0.9, true)

func _fog(opacity: float) -> void:
	var shift := fmod(clock * 22, 1280.0)
	for x in [-1280, 0]:
		draw_texture_rect(mist, Rect2(x + shift, 0, 1280, 720), false, Color("bceaff", opacity))

func _kitchen() -> void:
	var close := smoothstep(0.0, 1.65, elapsed) if shot == "steam" else 0.0
	if GameState.reduced_motion:
		close = 0
	var scale_in := 1.0 + 1.55 * close
	draw_set_transform((1.0 - scale_in) * CUP + Vector2(-130, -108) * close, 0, Vector2.ONE * scale_in)
	_backdrop("kitchen")
	_rain(Rect2(546, 0, 380, 160), 65)
	_light(Vector2(96, 329), Vector2(135, 166), Color(1.0, 0.48, 0.09, 0.26 + sin(clock * 6.0) * 0.04))
	_light(Vector2(929, 97), Vector2(58, 55), Color("fff1d2a0"))
	# Mostrador independente, parado em 03h07.
	var face := Vector2(1088, 58)
	draw_circle(face, 37, Color("886143"), true, -1, true)
	for i in 12:
		var d := Vector2.UP.rotated(TAU * i / 12.0)
		draw_line(face + d * 30, face + d * 35, Color("24160e"), 2, true)
	for hand in [Vector2(24, 1.5), Vector2(21, -23)]:
		draw_line(face, face + hand, Color("1b1310"), 3.4, true)
	draw_circle(face, 4.2, Color("231412"))
	for i in 27:
		var life := fmod(i / 27.0 + clock * 0.37, 1.0)
		var drift := 12.0 * sin(life * 6.0 + clock * 1.3) + 5.0 * sin(i * 7.81)
		_light(CUP + Vector2(drift, -105 * life), Vector2(13 + 22 * life, 20), Color(0.89, 0.96, 1.0, 0.13 * (1 - life)))
	draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)
	var flash := shot == "flash"
	var sweep := smoothstep(0.0, 1.55, elapsed)
	if shot == "kitchen" or flash:
		var drift := 0.0 if GameState.reduced_motion else sin(clock * 0.28) * 5.0
		var opacity := 1.0 - smoothstep(0.27, 0.57, sweep) if flash else 1.0
		draw_texture_rect(ART.chair, Rect2(642 + drift, 452, 555, 278), false, Color(0.82, 0.79, 0.82, opacity))
	if flash and not GameState.reduced_motion:
		var power := sin(sweep * PI)
		draw_rect(SCREEN, Color(0.09, 0.48, 0.89, power * 0.46))
		_light(Vector2(1550 - sweep * 1850, 340), Vector2(780, 1000), Color(0.72, 0.94, 1, power * 0.91))
	if shot == "steam" and not GameState.reduced_motion:
		_fog(close)
		draw_rect(SCREEN, Color(0.71, 0.84, 0.91, smoothstep(1.15, 2.1, elapsed) * 0.93))

func _shore() -> void:
	_backdrop("shore", Vector2(926, 161), 1.045)
	_rain(SCREEN, 115)
	_fog(0.25)
	var rise := smoothstep(0.0, 1.0, lift)
	_light(Vector2(497, 527), Vector2(286, 55), Color(0.02, 0.03, 0.06, 0.88 - 0.55 * rise))
	var anchor := Vector2(497, 334)
	var push := Vector2.ONE * (0.83 + 0.3 * rise)
	var lifted := Vector2(497 + 70 * rise, 361 - 70 * rise)
	draw_set_transform(lifted - anchor * push, 0, push)
	draw_texture_rect_region(ART.lantern, Rect2(295, 95, 404, 438), Rect2(26, 0, 631, 683))
	_light(Vector2(497, 334), Vector2(200, 220), Color(0.05, 1, 0.93, 0.28 + 0.05 * sin(clock * 3)))
	if shot == "letter":
		for i in 66:
			var life := fposmod(i * 0.763 + clock * (0.23 + i % 4 * 0.04), 1.0)
			var p := Vector2(497 + sin(i * 19.8 + life * 2.0) * (24 + life * 210), 320 - life * 335)
			draw_circle(p, 1.0 + i % 3, Color(ICE, sin(life * PI) * 0.9), true, -1, true)
			_light(p, Vector2(9, 15), Color(ICE, 0.36))
	draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)
	if shot == "shore" and not GameState.reduced_motion:
		draw_rect(SCREEN, Color(0.71, 0.84, 0.91, 0.88 * (1.0 - smoothstep(0.0, 0.72, place_time))))

func _crossroads() -> void:
	_backdrop("street")
	draw_rect(SCREEN, Color("040813ce"))
	for i in 2:
		var box := Rect2(52 + 604 * i, 102, 572, 397)
		var region := Rect2(12, 0, 1356, 941)
		if i == 0:
			# O reflexo troca a agulha de mão.
			draw_set_transform(Vector2(box.end.x, box.position.y), 0.0, Vector2(-1, 1))
			draw_texture_rect_region(ART.fisher, Rect2(Vector2.ZERO, box.size), region)
			draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)
		else:
			draw_texture_rect_region(ART.fisher, box, region)
		draw_rect(box.grow(1), Color(GOLD, 0.7), false, 1.5)
		draw_rect(box.grow(6), Color(GOLD, 0.24), false, 1)
	_rain(Rect2(56, 107, 1166, 378), 98)

func _draw() -> void:
	var drift := 0.0 if GameState.reduced_motion else 1.0 - exp(-place_time * 0.14)
	match shot:
		"kitchen", "flash", "cup", "steam":
			_kitchen()
		"shore", "shore_held", "letter":
			_shore()
		"fisher":
			_backdrop("fisher", Vector2(550, 280), 1.0 + drift * 0.12)
			_rain(SCREEN, 120)
			if reflected and not GameState.reduced_motion and elapsed < 0.85:
				var fall := smoothstep(0.0, 0.85, elapsed)
				# A rua falsa desaba em tiras de papel molhado.
				for i in 26:
					var y := fall * fall * (690 + 210 * sin(i * 0.53))
					var strip := Rect2(52 + i * 22, 102 + y, 22, 397)
					var src := Rect2(12 + (25 - i) * 1356.0 / 26.0, 0, 1356.0 / 26.0, 941)
					draw_set_transform(Vector2(strip.end.x, strip.position.y), 0.0, Vector2(-1, 1))
					draw_texture_rect_region(ART.fisher, Rect2(Vector2.ZERO, strip.size), src, Color(0.79, 0.91, 1, 1.0 - fall))
					draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)
		"choice":
			_crossroads()
		"street", "bakery", "sentinel":
			_backdrop("bakery" if shot == "bakery" else "street", Vector2(820, 310), 1.0 + drift * 0.06)
			if shot != "bakery":
				_rain(SCREEN, 170)
			if shot == "sentinel":
				draw_rect(SCREEN, Color("18061c83"))
				_light(Vector2(670, 385), Vector2(550, 514), Color("bd0d2ab3"))
				_fog(0.34)
			elif ART.has(speaker):
				_light(Vector2(490, 390), Vector2(570, 490), Color("0a071fc6"))
		_:
			draw_rect(SCREEN, Color.BLACK)
	if shot == "cup" or shot == "shore":
		var p := Vector2(805, 468) if shot == "cup" else Vector2(497, 361)
		var pulse := 0.5 + 0.5 * sin(clock * 3.0)
		_light(p, Vector2(68, 68), Color(ICE, 0.24 + pulse * 0.2))
		draw_arc(p, 24.0 + 5.0 * pulse, 0, TAU, 56, Color(ICE, 0.85), 1.4, true)
		draw_set_transform(p, PI / 4, Vector2.ONE)
		draw_rect(Rect2(-9, -9, 18, 18), Color("0b1928e6"))
		draw_rect(Rect2(-9, -9, 18, 18), ICE, false, 2.0)
		draw_rect(Rect2(-3, -3, 6, 6), Color.WHITE)
		draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)
