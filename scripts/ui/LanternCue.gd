extends Control
## Observa o contato visual da carta. Não resolve efeitos, custo, ordem nem alvos.
const WindowArt := preload("res://scripts/ui/LanternWindow.gd")
const FRAME := Rect2(28, 20, 65, 61)
const MINT := Color("9fffee")
const GOLD := Color("ffd89c")
var count := 0
var light := 0.0
var age := 0.0
var trails: Array[Dictionary] = []
var halo := GradientTexture2D.new()
var backing := GradientTexture2D.new()

func _ready() -> void:
	name = "LanternCue"
	mouse_filter = MOUSE_FILTER_IGNORE
	z_index = 9
	halo.width = 128
	halo.height = 128
	halo.fill = GradientTexture2D.FILL_RADIAL
	halo.fill_from = Vector2(0.5, 0.5)
	halo.fill_to = Vector2(1.0, 0.5)
	halo.gradient = Gradient.new()
	halo.gradient.set_color(0, Color.WHITE)
	halo.gradient.set_color(1, Color("ffffff00"))
	halo.gradient.add_point(0.44, Color("ffffff44"))
	backing.width = 480
	backing.gradient = Gradient.new()
	backing.gradient.set_color(0, Color("080e18ed"))
	backing.gradient.set_color(1, Color("080c1600"))
	backing.gradient.add_point(0.88, Color("080c16f3"))

func ignite(origin: Vector2) -> void:
	if count == 4:
		return
	if not GameState.reduced_motion:
		var end := WindowArt.pane_at(FRAME, count).get_center()
		trails.append({"start": origin, "end": end, "age": 0.0})
	count += 1
	age = 0.0
	if GameState.reduced_motion:
		light = count
	queue_redraw()

func complete() -> void:
	# A vitória também vale quando um único golpe ou o fim do turno resolveu a luta.
	if count == 4 and light >= 4.0:
		return
	# O painel pode aparecer em 250 ms se o último gesto foi longo.
	# Completa os vidros no contato final e deixa o brilho se dissipar.
	count = 4
	light = 4
	age = 0.0
	queue_redraw()

func _process(delta: float) -> void:
	if GameState.reduced_motion:
		if not trails.is_empty() or light != count:
			trails.clear()
			light = count
			queue_redraw()
		return
	age += delta
	for i in range(trails.size()-1, -1, -1):
		trails[i].age += delta
		if trails[i].age >= 0.49:
			trails.remove_at(i)
	if trails.is_empty() or age >= 0.21:
		light = move_toward(light, count, delta * 10)
	if age < 4.2 or light != count or not trails.is_empty():
		queue_redraw()

func _glow(point: Vector2, radius: float, color: Color) -> void:
	draw_texture_rect(halo, Rect2(point - Vector2.ONE * radius, Vector2.ONE * radius * 2.0), false, color)

func _draw() -> void:
	var earned := count == 4 and light >= 4.0
	var glow := 0.0 if GameState.reduced_motion or count == 0 else sin(PI * smoothstep(0.02, 0.85, age))
	var alpha := 1.0 if not earned or GameState.reduced_motion else 1.0 - smoothstep(2.8, 3.95, age)
	if alpha > 0.0:
		draw_texture_rect(backing, Rect2(0, 22, 401, 57), false, Color(Color.WHITE, alpha))
		for y in [22, 79]:
			draw_line(Vector2(0, y), Vector2(353, y), Color(GOLD, 0.52 * alpha), 1, true)
			draw_circle(Vector2(353, y), 2.3, Color(GOLD, alpha))
		var title := "Lanterna de Alden  ·  %d/4" % count
		var hint := "Há alguém do outro lado." if earned else "Cada carta acende um vidro."
		draw_string(ThemeUI.title_font(), Vector2(106, 45), title, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(GOLD, alpha))
		draw_string(ThemeUI.body_font(), Vector2(106, 68), hint, HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Color(MINT if earned else Color("fff6ed"), alpha))
	_glow(FRAME.get_center(), 72 + 20 * glow, Color(MINT, 0.09 + 0.57 * glow))
	WindowArt.draw_mark(self, FRAME, light)
	if glow > 0:
		var spot := WindowArt.pane_at(FRAME, count - 1).get_center()
		_glow(spot, 41, Color(MINT, glow * 0.80))
	for trail in trails:
		var end: Vector2 = trail.end
		var start: Vector2 = trail.start
		var pos := start
		var t := float(trail.age) / 0.33
		for i in 14:
			var u := clampf(t - (13-i) * 0.028, 0, 1)
			var q := start.bezier_interpolate(start + Vector2(0, -140), end + Vector2(217, 66), end, u)
			if i > 0 and u > 0 and u < 1:
				draw_line(pos, q, Color(MINT, 0.054 * i), 0.21 * i, true)
				_glow(q, 14, Color(MINT, 0.022 * i))
			pos = q
		if t < 1:
			draw_circle(pos, 3.0, Color.WHITE)
			_glow(pos, 22, Color(MINT, 0.84))
