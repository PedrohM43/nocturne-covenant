extends RefCounted
## A frase pertence ao caderno. O nome do caranguejo continua na manga de Sera.
const Ink := preload("res://scripts/ui/VigiaInk.gd")
const Paper := preload("res://scripts/ui/WatchPaper.gd")
const NAME := [
	# B
	[4,30, -20,13, 38,-28, 83,-17, 124,-7, 84,27, 42,25, 77,12, 125,49, 57,69, 22,79, -4,68, 13,56],
	[59,-10, 49,18, 28,61, 27,68, 30,76, 76,74, 96,55],
	# e n t o
	[87,62, 127,42, 117,23, 103,39, 83,61, 98,90, 131,49,
	145,30, 146,31, 139,49, 131,68, 127,76, 135,64,
	154,32, 178,21, 165,50, 152,83, 170,75, 192,45,
	202,31, 220,-5, 214,0, 204,10, 164,103, 213,60,
	231,41, 231,35, 245,36, 223,31, 213,76, 235,70,
	256,63, 263,31, 242,36, 233,44, 259,68, 294,41],
	[178,32, 191,28, 216,30, 236,25],
]
# Primeira coordenada de cada glifo é o avanço da pena.
const GLYPHS := {
	"s": [41,[0,58, 31,24, 30,29, 25,42, 22,51, 38,74, 13,71, 0,70, 23,80, 41,58]],
	"ó": [46,[0,58, 11,37, 21,33, 30,35, 9,28, -3,78, 20,70, 39,64, 45,31, 26,36, 11,45, 40,65, 46,58],[19,24, 23,20, 35,9, 41,5]],
	"p": [49,[0,58, 33,11, 24,37, -2,107, 5,77, 22,29, 40,37, 60,44, 14,88, 20,62, 24,70, 37,71, 49,58]],
	"o": [46,[0,58, 11,37, 21,33, 30,35, 9,28, -3,78, 20,70, 39,64, 45,31, 26,36, 11,45, 40,65, 46,58]],
	"r": [37,[0,58, 18,44, 11,22, 6,34, -1,45, 26,32, 24,40, 9,64, 15,83, 37,58]],
	"u": [54,[0,58, 13,35, 21,23, 10,51, -3,89, 24,70, 39,36, 19,86, 40,71, 54,58]],
	"m": [73,[0,58, 25,22, 16,39, 5,69, 34,26, 46,23, 28,68, 47,37, 68,16, 56,54, 45,81, 63,69, 73,58]],
	"a": [52,[0,58, 11,33, 41,29, 35,43, 29,26, 11,42, 7,59, 1,84, 29,66, 37,36, 24,83, 37,76, 52,58]],
	"n": [51,[0,58, 25,22, 16,39, 5,69, 32,27, 50,21, 34,56, 24,76, 37,76, 51,58]],
	"i": [30,[0,58, 17,31, 20,30, 11,52, 1,80, 18,71, 30,58],[23,18, 26,12, 31,13, 26,16]],
	"t": [37,[0,58, 22,25, 36,-8, 30,3, 15,30, -11,101, 37,58],[1,32, 20,29, 27,34, 49,28]],
	"e": [44,[0,58, 44,42, 28,20, 12,43, -8,77, 26,78, 44,58]],
	".": [13,[5,67, 6,60, 13,63, 8,68]]
}
var name_ink := Ink.new(NAME)
var line: Ink

func _init() -> void:
	var strokes := []
	var x := 0
	for letter in "só por uma noite.":
		if letter == " ":
			x += 35
			continue
		var glyph: Array = GLYPHS[letter]
		for i in range(1, glyph.size()):
			var path: Array = glyph[i].duplicate()
			for j in range(0, path.size(), 2):
				path[j] += x
			strokes.append(path)
		x += int(glyph[0])
	line = Ink.new(strokes)

func draw(c: CanvasItem, center: Vector2, scale: float, progress: float, writing: bool) -> void:
	var angle := -0.075
	c.draw_set_transform(center, angle, Vector2.ONE * scale)
	c.draw_rect(Rect2(-297, -118, 615, 270), Color("11081486"))
	Paper._sheet(c, Rect2(-314, -139, 628, 278), 37)
	c.draw_rect(Rect2(-309, -135, 618, 268), Color("fff1d37f"))
	for y in [-118, 2, 116]:
		c.draw_line(Vector2(-284, y), Vector2(284, y), Color("9f633d71"), 1.3, true)
	if progress > 0:
		c.draw_set_transform(center + (Vector2(-152, -81) * scale).rotated(angle), angle, Vector2.ONE * scale * 1.04)
		name_ink.write(c, minf(1, progress / 0.365), writing and progress <= 0.365)
	if progress > 0.4:
		c.draw_set_transform(center + (Vector2(-258, 23) * scale).rotated(angle), angle, Vector2.ONE * scale * 0.765)
		line.write(c, minf(1, (progress - 0.4) / 0.60), writing and progress < 1.0)
	c.draw_set_transform(Vector2.ZERO)
