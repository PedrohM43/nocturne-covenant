extends RefCounted
## A letra do bilhete é a do Vigia. A rubrica de Bento nos dois livros tem outra mão.
const Ink := preload("res://scripts/ui/VigiaInk.gd")
const Paper := preload("res://scripts/ui/WatchPaper.gd")
const SIGN := [
	[0,52, 29,31, 36,-26, 30,-16, 28,-7, 23,48, 24,73],
	[7,11, 49,-36, 97,-16, 57,16, 50,21, 36,27, 32,26,
	76,11, 86,51, 48,62, 16,73, -6,66, 12,56],
	[42,60, 71,86, 107,30, 89,35, 71,39, 72,86, 104,55,
	122,39, 105,21, 110,66, 127,21, 136,29, 135,54, 134,74, 148,64, 159,48,
	172,27, 176,-10, 166,-2, 155,11, 145,85, 171,61,
	178,54, 180,30, 200,35, 178,27, 161,83, 192,63,
	207,50, 203,32, 195,37, 189,44, 209,52, 232,30],
	[133,27, 156,21, 171,23, 182,21],
	[225,60, 207,66, 114,70, 73,83, 110,76, 204,74, 255,79]
]
const WORD := [
	# S
	[57,17, 83,-20, 16,-22, 13,12, 9,36, 78,28, 56,58,
	44,76, -9,79, 0,55, 4,45, 16,52, 10,58],
	# o l t o
	[95,34, 70,20, 50,77, 80,69, 101,64, 106,31, 90,34,
	76,36, 88,72, 119,46, 152,18, 170,-25, 150,-15,
	128,-3, 92,98, 142,62, 172,40, 181,4, 173,8,
	165,18, 129,94, 178,63, 189,55, 196,30, 214,35,
	193,27, 167,81, 199,70, 219,63, 224,32, 209,35,
	196,38, 214,64, 242,42],
	[136,34, 144,28, 175,33, 191,28],
	[238,68, 237,61, 245,61, 240,68]
]
var name_ink := Ink.new(SIGN)
var original := Ink.new()
var second := Ink.new(WORD)

func sign_book(c: CanvasItem, mid: Vector2, size: float, tilt := -0.055) -> void:
	c.draw_set_transform(mid - (Vector2(122,34)*size).rotated(tilt), tilt, Vector2.ONE*size)
	name_ink.write(c,1)
	c.draw_set_transform(Vector2.ZERO)

func note(c: CanvasItem, center: Vector2, scale: float, fraction: float, open := 1.0) -> void:
	# Um só vinco vertical. O traço da primeira palavra acompanha a aba ao abrir.
	var angle := (1.0 - open) * PI
	var r := -0.074 + 0.18 * (1.0 - open)
	var pos := center + (Vector2(145,-51) * (1.0 - open) * scale).rotated(r)
	c.draw_set_transform(pos, r, Vector2.ONE * scale)
	var half := Rect2(-300,-125,300,250)
	var uv := Rect2(Paper.CHART.get_size() * Vector2(0.394,0.278),Paper.CHART.get_size()*Vector2(0.165,0.353))
	c.draw_rect(Rect2(-297,-113,299+maxf(0,300*cos(angle)),250),Color("100b15ab"))
	c.draw_texture_rect_region(Paper.CHART, half, uv)
	c.draw_rect(half,Color("fff3d46a"))
	for y in [-106,106]:
		c.draw_line(Vector2(-282,y),Vector2(0,y),Color("9c5c395f"),1.6,true)
	c.draw_set_transform(pos + Vector2(0,-51*scale).rotated(r),r, Vector2.ONE * scale)
	if angle >= PI / 2:
		original.write(c,1,false,angle)
	c.draw_set_transform(pos,r,Vector2.ONE * scale)
	var edge := 300.0 * cos(angle)
	var arc := sin(angle)
	var corner := Vector2(edge, -125 - 221 * arc)
	var foot := Vector2(edge, 125 - 124 * arc)
	if absf(edge) > 0.8:
		var page := PackedVector2Array([Vector2(0,-125),corner,foot,Vector2(0,125)])
		var tex := PackedVector2Array([Vector2(.4,.28),Vector2(.565,.28),Vector2(.565,.633),Vector2(.4,.633)])
		c.draw_colored_polygon(page,Color.WHITE.darkened(0.24*arc),tex,Paper.CHART)
		c.draw_colored_polygon(page,Color("fff3d46a"))
		c.draw_line(corner,foot,Color("77401d75"),1.8,true)
		if edge>0:
			c.draw_line(Vector2(0,-106),corner+Vector2(-18*cos(angle),19),Color("9c5c395f"),1.6,true)
			c.draw_line(Vector2(0,106),foot-Vector2(18*cos(angle),19),Color("9c5c395f"),1.6,true)
	c.draw_line(Vector2(0,-125),Vector2(0,125),Color("80533140"),1.5,true)
	c.draw_line(Vector2(2,-125),Vector2(2,125),Color("ffefc5a8"),1.7,true)
	if angle < PI / 2:
		c.draw_set_transform(pos+Vector2(0,-51*scale).rotated(r),r,Vector2.ONE*scale)
		original.write(c,1,false,angle)
	if fraction>0.0:
		c.draw_set_transform(pos+(Vector2(-114,29)*scale).rotated(r),r,Vector2.ONE*scale*0.90)
		second.write(c,fraction)
	c.draw_set_transform(Vector2.ZERO)
