extends RefCounted
## Marcas no papel em coordenadas do mapa. A mesma poça aparece no caderno.
const CHART := preload("res://assets/vespera/chart.png")
const POOL := Vector2(638, 307)
const INK := Color("462a22")
const RED := Color("9a3024")
const SEA := Color("285267")

# O traço segue a distância percorrida, inclusive nos segmentos desiguais da estrela.
static func _stroke(c: CanvasItem, path: PackedVector2Array, col: Color, width: float, progress: float) -> void:
	if progress <= 0:
		return
	var length := 0.0
	for i in range(1, path.size()):
		length += path[i - 1].distance_to(path[i])
	var remaining := progress * length
	var trace := PackedVector2Array([path[0]])
	for i in range(1, path.size()):
		var a := path[i - 1]
		var b := path[i]
		if remaining < a.distance_to(b):
			trace.append(a.move_toward(b, remaining))
			break
		trace.append(b)
		remaining -= a.distance_to(b)
	c.draw_polyline(trace, col, width, true)
	c.draw_polyline(trace, Color(col, 0.43), width + 2, true)

static func draw_pool(c: CanvasItem, origin: Vector2, scale: float, progress: float) -> void:
	c.draw_set_transform(origin, -0.08, Vector2.ONE * scale)
	var edge := PackedVector2Array()
	for i in 81:
		var a := TAU * i / 80.0
		var r := 1.0 + 0.069 * sin(3 * a) + 0.049 * sin(7 * a + 1.3) + 0.012 * sin(19 * a)
		edge.append(Vector2(168 * cos(a), 91 * sin(a)) * r)
	_stroke(c, edge, SEA, 3.2, progress * 2.7)
	if progress > 0.34:
		edge.remove_at(edge.size() - 1)
		c.draw_colored_polygon(edge, Color(SEA, 0.17 * smoothstep(0.34, 0.47, progress)))
		for i in 15:
			var a := Vector2(-123 + (i * 73) % 207, -57 + (i * 29) % 116)
			var curve := PackedVector2Array()
			for j in 13:
				curve.append(a + Vector2(j * 3.0, sin(j * 0.97) * 2))
			_stroke(c, curve, Color(SEA, 0.62), 1.6, (progress - 0.34) * 10 - i * 0.07)
	for i in 3:
		var p := Vector2(-93 + i * 92, -70 + 8 * absf(i - 1))
		var offset := float(i - 1) * 28
		var leg := PackedVector2Array([p, p + Vector2(offset - 13, -44), p + Vector2(offset + 20, -73), p + Vector2(offset + 24, -61), p + Vector2(offset + 2, -39), p + Vector2(12, 0)])
		_stroke(c, leg, RED, 3.8, (progress - 0.46) * 10.0 - i)
	_stroke(c, PackedVector2Array([Vector2(-36, 46), Vector2(-5, -49), Vector2(34, 37), Vector2(-54, -18), Vector2(51, -6), Vector2(-36, 46)]), RED, 4.3, (progress - 0.76) / 0.24)
	c.draw_set_transform(Vector2.ZERO)

# Recortes com fibras irregulares, feitos com a região sem texto do próprio mapa.
static func _sheet(c: CanvasItem, box: Rect2, seed_value: int) -> void:
	var outline := PackedVector2Array()
	var uv := PackedVector2Array()
	var corners := [box.position, Vector2(box.end.x, box.position.y), box.end, Vector2(box.position.x, box.end.y)]
	for side in 4:
		for i in 36:
			var p: Vector2 = corners[side].lerp(corners[(side + 1) % 4], i / 36.0)
			p += Vector2(sin(82 * i + seed_value), cos(68 * i + seed_value)) * 1.65
			outline.append(p)
			uv.append(Vector2(0.386, 0.25) + (p - box.position) / box.size * Vector2(0.22, 0.45))
	var shadow := Transform2D(0.0, Vector2(4, 8))
	c.draw_colored_polygon(shadow * outline, Color("08091378"))
	c.draw_colored_polygon(outline, Color.WHITE, uv, CHART)
	c.draw_polyline(outline, Color("84532186"), 1.8, true)

static func _line(c: CanvasItem, xy: Vector2, words: String, px: int, col := INK, title := false) -> void:
	c.draw_string(ThemeUI.title_font() if title else ThemeUI.body_font(), xy, words, HORIZONTAL_ALIGNMENT_LEFT, -1, px, col)

static func draw_archive(c: CanvasItem, t: float, base := Vector2(673, 312), scale := 1.0) -> void:
	var u := 1.0 - smoothstep(0.08, 1.05, t)
	c.draw_set_transform(base + Vector2(38, -26) * u * scale, -0.036 + u * 0.07, Vector2.ONE * scale)
	_sheet(c, Rect2(-312, -156, 624, 161), 9)
	_line(c, Vector2(-259, -105), "Livro de rações    /    Cais Baixo", 25, INK, true)
	c.draw_line(Vector2(-260, -82), Vector2(260, -82), Color(INK, 0.69), 1.6, true)
	_line(c, Vector2(-254, -36), "Forno     ·     duas porções", 32)
	for i in 14:
		var y := -16.0 + sin(i * 3.0) * 9.0
		c.draw_line(Vector2(-244 + i * 4, y), Vector2(-42 + i * 2, y - cos(i) * 6), Color("6748346f"), 1.2, true)
	c.draw_set_transform(base + Vector2(-84, 30) * u * scale, -0.036 - u * 0.08, Vector2.ONE * scale)
	_sheet(c, Rect2(-312, 5, 624, 70), 13)
	_sheet(c, Rect2(-312 + 122 * u, 76 + 28 * u, 624, 64), 1)
	_line(c, Vector2(-251, 98), "Lúcia", 62, Color(INK, 1.0 - u))
	_line(c, Vector2(-73, 95), "·    Banco das redes", 35, Color(INK, 1.0 - u))
	c.draw_line(Vector2(-312, 76), Vector2(312, 76), Color("ab7b44c4"), 1.5, true)
	_stroke(c, PackedVector2Array([Vector2(-251, 109), Vector2(-205, 112), Vector2(-111, 109)]), RED, 2.2, (t - 1.0) * 2.5)
	c.draw_set_transform(Vector2.ZERO)

static func draw_back(c: CanvasItem, t: float) -> void:
	var enter := 1.0 - smoothstep(0, 0.48, t)
	c.draw_set_transform(Vector2(635, 301 + 48 * enter), -0.092 + 0.09 * enter, Vector2.ONE * (1.0 - 0.08 * enter))
	_sheet(c, Rect2(-211, -203, 422, 415), 2)
	c.draw_rect(Rect2(-192, -186, 384, 378), Color("8b572e60"), false, 1.4, true)
	for i in 4:
		var words: String = ["Pão", "Linha encerada", "Pregos finos", "Anis"][i]
		var y := 69.0 * i - 106.0
		_line(c, Vector2(-119, y), words, 39)
		c.draw_rect(Rect2(-157, y - 20, 14, 14), Color(INK, 0.8), false, 1.5, true)
		c.draw_line(Vector2(-160, y + 14), Vector2(155, y + 14), Color(INK, 0.24), 1.0)
	_stroke(c, PackedVector2Array([Vector2(-121, 111), Vector2(-86, 109), Vector2(-17, 112)]), RED, 2.7, (t - 0.55) * 4)
	_stroke(c, PackedVector2Array([Vector2(-126, 120), Vector2(-87, 121), Vector2(-30, 119)]), RED, 2.3, (t - 0.92) * 5)
	c.draw_set_transform(Vector2.ZERO)
