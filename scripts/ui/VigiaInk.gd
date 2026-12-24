extends RefCounted
## Caligrafia em curvas. A pena anda sobre o traço pela distância percorrida, incluindo as
## pausas entre a inicial, a palavra ligada e os acentos. A folha usa a fibra do mapa de Nina.
const Paper := preload("res://scripts/ui/WatchPaper.gd")
const BLUE := Color("143874")
const STROKES := [
	# A, haste e floreio
	[3,59, -11,81, 21,85, 43,40, 54,17, 71,-15, 79,-17, 83,-19, 65,66, 80,70, 85,72, 90,68, 96,61],
	[16,53, 9,33, 88,47, 98,31],
	# l
	[90,66, 114,46, 153,-18, 131,-12, 118,-9, 80,98, 122,62,
	# m
	130,55, 145,23, 136,40, 128,55, 127,75, 127,70,
	140,42, 172,15, 155,50, 154,54, 147,71, 150,68,
	166,40, 193,24, 180,48, 164,79, 185,76, 198,59,
	# i
	206,45, 214,29, 208,43, 196,70, 205,82, 229,54,
	# r
	247,33, 236,25, 233,35, 230,47, 259,33, 253,43,
	240,68, 247,79, 270,59,
	# a
	280,48, 306,48, 298,39, 285,24, 245,74, 273,70,
	289,68, 307,21, 301,39, 287,79, 304,77, 322,55,
	# n
	336,33, 330,32, 328,39, 324,52, 317,73, 320,69,
	331,47, 373,17, 352,50, 331,82, 363,74, 379,52,
	# t
	387,39, 413,-16, 403,7, 380,60, 364,93, 414,53,
	# e e saída
	451,18, 414,32, 409,56, 407,78, 434,79, 463,50,
	478,35, 487,45, 479,52],
	[369,34, 379,29, 411,36, 428,28],
	[214,21, 213,16, 218,14, 217,17]
]
var paths: Array[PackedVector2Array] = []
var lengths: Array[PackedFloat32Array] = []
var distance := 0.0

func _init(strokes: Array = STROKES) -> void:
	for stroke in strokes:
		var from := Vector2(stroke[0], stroke[1])
		var line := PackedVector2Array([from])
		var at := PackedFloat32Array([distance])
		for i in range(2, stroke.size(), 6):
			var a := Vector2(stroke[i], stroke[i + 1])
			var b := Vector2(stroke[i + 2], stroke[i + 3])
			var to := Vector2(stroke[i + 4], stroke[i + 5])
			for j in range(1, 17):
				var p := from.bezier_interpolate(a, b, to, j / 16.0)
				distance += line[-1].distance_to(p)
				line.append(p)
				at.append(distance)
			from = to
		paths.append(line)
		lengths.append(at)
		distance += 47.0
	distance -= 47.0

func _on_fold(point: Vector2, angle: float) -> Vector2:
	var p := point - Vector2(242, 30)
	if p.x > 0:
		p.y += (0.39 * p.y - 174) * sin(angle) * p.x / 300
		p.x *= cos(angle)
	return p

func write(c: CanvasItem, progress: float, quill := false, angle := -1.0) -> void:
	var limit := distance * progress
	var head := paths[0][0]
	for i in paths.size():
		var line := paths[i]
		var at := lengths[i]
		if limit < at[0]:
			var lift := clampf((limit - at[0] + 47.0) / 47.0, 0, 1)
			head = head.lerp(line[0], lift) - Vector2(0, 18 * sin(PI * lift))
			break
		for j in range(1, line.size()):
			var a := line[j - 1]
			var b := line[j]
			var pressure := maxf(0, a.direction_to(b).y)
			var nib := 1.0 + pressure * 1.95
			if at[j] > limit:
				b = a.lerp(b, inverse_lerp(at[j - 1], at[j], limit))
			if angle >= 0:
				if angle >= PI * 0.5 and a.x >= 242:
					continue
				a = _on_fold(a, angle)
				b = _on_fold(b, angle)
			c.draw_line(a, b, Color(BLUE, 0.18), nib * 2 + 2.8, true)
			c.draw_line(a, b, BLUE, nib * 2, true)
			c.draw_circle(b, nib, BLUE, true, -1, true)
			head = b
			if at[j] >= limit:
				break
		if limit <= at[-1]:
			break
	if quill:
		_pen(c, head, progress)

func _pen(c: CanvasItem, p: Vector2, t: float) -> void:
	# O aparo é o pivô. A pena acompanha a direção da mão sem perder contato com a tinta.
	var slope := 0.60 + 0.03 * sin(12.0 * t)
	var up := Vector2.UP.rotated(slope)
	var side := Vector2.RIGHT.rotated(slope)
	var tip := p - Vector2(0, 44.0 * smoothstep(0.98, 1.0, t))
	var root := tip + up * 88
	c.draw_line(tip, tip + Vector2(131, -65), Color("1b0f1533"), 8, true)
	c.draw_line(tip, tip + up * 280, Color("372331"), 8, true)
	c.draw_line(tip + side, tip + up * 282, Color("f3d799"), 4.3, true)
	for i in range(0, 88):
		var f := i / 87.0
		var center := root + up * 195 * f + side * (16 * f * f)
		var width := (0.83 + sin(9.6 * i) * 0.05) * pow(sin(f * PI), 0.62) * (1.0 - 0.22 * f)
		if i in [24, 25, 26, 61, 62]:
			width *= 0.59
		for s in [-1, 1]:
			var h := 46.0 if s > 0 else 33.0
			var outer := center + (up * (43 + 61 * f) + side * h * float(s)) * width
			var tone := Color("b18a59") if s > 0 else Color("eac290")
			c.draw_line(center, outer, tone.lightened(0.11 + 0.15 * sin(4.3 * i)), 3.2, true)
			c.draw_line(center, outer, Color("fff3cd54"), 0.8, true)
	c.draw_line(root, root + up * 195 + side * 15, Color("ffefd8"), 3.1, true)
	c.draw_colored_polygon(PackedVector2Array([tip, tip + up * 26 + side * 9, tip + up * 41, tip + up * 24 - side * 7]), Color("c58442"))
	c.draw_line(tip, tip + up * 30, BLUE, 2.6, true)
	for j in [41, 47, 54, 83]:
		c.draw_line(tip + up * j - side * 6, tip + up * j + side * 6, Color("ffd387"), 4, true)

func sheet(c: CanvasItem, origin: Vector2, scale: float, progress: float, pen: bool) -> void:
	c.draw_set_transform(origin, -0.078, Vector2.ONE * scale)
	Paper._sheet(c, Rect2(-300, -98, 600, 196), 17)
	c.draw_rect(Rect2(-297, -96, 594, 192), Color("fff4da55"))
	for i in 2:
		c.draw_line(Vector2(-275, -77 + 154 * i), Vector2(275, -77 + 154 * i), Color("965c3156"), 1.0, true)
	c.draw_set_transform(origin + (Vector2(-242, -30) * scale).rotated(-0.078), -0.078, Vector2.ONE * scale)
	write(c, progress, pen)
	c.draw_set_transform(Vector2.ZERO)

func fold(c: CanvasItem, center: Vector2, t: float) -> void:
	# O papel desce até a mão, o lado direito vira sobre o esquerdo ao redor do vinco.
	# O ângulo muda a borda livre, a sombra projetada e o verso. A tinta fica por dentro.
	var k := smoothstep(0, 0.72, t)
	var u := smoothstep(0.42, 1.0, t)
	var p := Vector2(492, 456).lerp(center, k) - Vector2(0, 121 * sin(PI * k))
	var scale := lerpf(0.78, 0.30, k)
	var r := lerpf(-0.08, 0.16, k) - 0.16 * sin(PI * k)
	var base := p + (Vector2(150 * u, 0) * scale).rotated(r)
	c.draw_set_transform(base, r, Vector2(scale, scale * 0.72))
	var half := Rect2(-300, -100, 300, 200)
	c.draw_rect(Rect2(-298, -88, 306, 207), Color("421e259c"))
	c.draw_rect(Rect2(-310, -85, 328, 220), Color("38131735"))
	c.draw_texture_rect_region(Paper.CHART, half, Rect2(Paper.CHART.get_size() * Vector2(0.4, 0.28), Paper.CHART.get_size() * Vector2(0.17, 0.3)))
	c.draw_rect(half, Color("fff5e284"))
	var angle := u * PI
	var x := 300 * cos(angle)
	var y := 174 * sin(angle)
	var w := 39 * sin(angle)
	var front := PackedVector2Array([Vector2(0,-100), Vector2(x, -100-y-w), Vector2(x, 100-y+w), Vector2(0,100)])
	if x < 0:
		if u < 1.0:
			write(c, 1.0, false, angle)
		c.draw_rect(Rect2(x, -100, -x, 200), Color(0.17, 0.1, 0.15, 0.48 * sin(angle)))
	if absf(x) > 0.9:
		var color := Color("fff0e6").darkened(sin(angle) * 0.23)
		c.draw_colored_polygon(front, color, PackedVector2Array([Vector2(.44,.32),Vector2(.58,.32),Vector2(.58,.6),Vector2(.44,.6)]), Paper.CHART)
		c.draw_colored_polygon(front, Color("fff6ee75"))
		c.draw_polyline(front, Color("995d35"), 2.2, true)
		if x < -120:
			c.draw_circle(Vector2(x * 0.9, 80 - y), 6, Color("294879"), true, -1, true)
			c.draw_circle(Vector2(x * 0.84, 76 - y), 2, Color("294879"))
	if x >= 0:
		write(c, 1.0, false, angle)
	c.draw_set_transform(Vector2.ZERO)
