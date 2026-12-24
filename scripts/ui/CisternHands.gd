extends RefCounted
## Ambos os braços giram pelo cotovelo, com palma e dedos no mesmo corpo rígido.
## As placas sem braço mantêm as tábuas e a parede fixas durante cada batida.
const WOOD := preload("res://assets/cistern/wood.png")
const ANSWER := preload("res://assets/cistern/answer.png")
const SIZE := Vector2(1672, 941)
const BENTO := [
	1672,610, 1596,593, 1506,585, 1470,568, 1399,534, 1356,524, 1300,528,
	1259,542, 1234,528, 1218,507, 1199,495, 1185,462, 1166,443, 1160,402,
	1148,380, 1135,334, 1108,292, 1092,285, 1075,259, 1057,246, 1036,243,
	1003,246, 977,227, 947,216, 926,216, 901,227, 891,234, 867,228, 841,232,
	816,250, 808,266, 785,267, 760,280, 741,299, 732,318, 732,341, 741,383,
	738,397, 722,393, 705,402, 693,422, 692,441, 705,469, 737,497, 786,517,
	809,535, 834,555, 849,561, 882,588, 934,603, 950,617, 1017,634,
	1034,634, 1085,681, 1118,700, 1123,765, 1153,813, 1176,838, 1202,941, 1672,941
]
const GAUNTLET := [
	465,941, 583,836, 619,816, 644,799, 695,778, 723,767, 743,743, 787,723, 833,705,
	850,688, 884,676, 965,598, 961,581, 965,564, 993,554, 1000,539, 1037,516, 1034,500,
	1049,486, 1065,436, 1084,401, 1096,378, 1110,374, 1119,365, 1141,369, 1199,353,
	1226,358, 1247,369, 1250,387, 1249,399, 1254,419, 1246,434, 1250,455,
	1239,478, 1232,496, 1200,516, 1189,499, 1167,549, 1151,568, 1122,603, 1105,609,
	1101,642, 1072,673, 1064,694, 990,790, 956,808, 937,862, 883,928, 873,941
]
const KNIGHT := [0,0, 848,0, 795,112, 738,350, 771,601, 681,724, 559,820, 473,941, 0,941]

var bento := _shape(BENTO)
var gauntlet := _shape(GAUNTLET)
var knight := _shape(KNIGHT)

# A parte que encosta na alça é uma peça da mesma pintura. No plano fechado,
# o antebraço recua, o punho articula e a borda da mesa passa à frente.
const HANDLE := [
	1279,575, 1283,573, 1291,571, 1302,562, 1328,565, 1337,565, 1360,576,
	1382,590, 1391,593, 1395,587, 1406,586, 1412,581, 1441,575, 1467,566, 1488,567,
	1505,558, 1519,556, 1533,548, 1560,544, 1578,536, 1614,546, 1654,552, 1672,570,
	1672,718, 1634,698, 1608,683, 1582,673, 1547,671, 1508,673, 1490,671,
	1473,676, 1446,664, 1421,668, 1410,662, 1403,661, 1396,653,
	1379,652, 1361,655, 1332,654, 1326,652, 1312,651, 1306,647, 1304,639, 1298,637,
	1294,630, 1294,626, 1297,624, 1289,623, 1285,620, 1284,614, 1287,607, 1291,605,
	1310,600, 1314,596, 1291,601, 1284,605, 1279,604, 1276,599,
	1278,591, 1284,584, 1290,581, 1318,575, 1300,578, 1281,580
]
var grip := _shape(HANDLE)
const ELBOW := Vector2(1659, 614)
const KNUCKLE := Vector2(1382, 612)

func release_cup(c: CanvasItem, image: Texture2D, t: float, zoom: float, offset: Vector2, cold: float) -> void:
	if t < 0.78 or t > 2.18:
		return
	var free_handle := smoothstep(0.81, 1.14, t)
	var retract := smoothstep(1.07, 1.83, t)
	var lower := smoothstep(1.46, 2.12, t)
	var wrist := 0.15 * free_handle - 0.37 * lower
	var turn := -0.05 + 0.05 * (1.0 - free_handle) + 0.12 * retract - 0.32 * lower
	var retreat := Vector2(34 * free_handle + 160 * retract, -31 * free_handle + 105 * lower)
	var reach := Transform2D(turn, ELBOW + retreat - ELBOW.rotated(turn))
	var bend := Transform2D(wrist, KNUCKLE - KNUCKLE.rotated(wrist))
	var source: PackedVector2Array = grip[0]
	var moved := PackedVector2Array()
	for p in source:
		var ball := 1.0 - smoothstep(1381, 1406, p.x)
		moved.append(reach * p.lerp(bend * p, ball))
	var edge := 732 - 117 * smoothstep(1.28, 1.67, t)
	var table := PackedVector2Array([Vector2(1130, 200), Vector2(2190, 200),
		Vector2(2190, edge + 135), Vector2(1680, edge + 85), Vector2(1440, edge + 19), Vector2(1130, edge)])
	var clipped := Geometry2D.intersect_polygons(moved, table)
	if clipped.is_empty():
		return
	var base := Transform2D(0.0, Vector2(1280, 720) * zoom / SIZE, 0.0, offset)
	c.draw_set_transform_matrix(base)
	# A quina da mesa recorta a manga. As coordenadas voltam ao espaço do punho
	# e do cotovelo para o tecido acompanhar a articulação sem esticar na borda.
	var inverse := reach.affine_inverse()
	var unbend := bend.affine_inverse()
	for piece in clipped:
		var uv := PackedVector2Array()
		for point in piece:
			var p := inverse * point
			var mix := 1.0 - smoothstep(1381, 1406, p.x)
			uv.append(p.lerp(unbend * p, mix) / SIZE)
		if piece.size() >= 3:
			var shade := Color.WHITE.lerp(Color("91bced"), cold * 0.82)
			c.draw_colored_polygon(piece, shade, uv, image)
	c.draw_set_transform(Vector2.ZERO)

func _shape(coords: Array) -> Array:
	var points := PackedVector2Array()
	var uv := PackedVector2Array()
	for i in range(0, coords.size(), 2):
		var point := Vector2(coords[i], coords[i + 1])
		points.append(point)
		uv.append(point / SIZE)
	return [points, uv]

func _hinge(c: CanvasItem, tex: Texture2D, part: Array, pivot: Vector2, angle: float, mirror: bool) -> void:
	# A imagem do pescador é vista pelo reverso do vidro. Polegar da esquerda à direita.
	var ground := Transform2D(0, Vector2(-1 if mirror else 1, 1) * Vector2(1280, 720) / SIZE, 0, Vector2(1280 if mirror else 0, 0))
	var joint := Transform2D(angle, pivot - pivot.rotated(angle))
	c.draw_set_transform_matrix(ground * joint)
	c.draw_colored_polygon(part[0], Color.WHITE, part[1], tex)
	c.draw_set_transform(Vector2.ZERO)

func table(c: CanvasItem, age: float, reduced: bool) -> void:
	var opening := 0.06
	if not reduced:
		# Levanta rápido, recua um pouco no contato e deixa o peso assentar.
		opening = 0.065 + 0.013 * smoothstep(-0.249, -0.153, age)
		opening -= 0.116 * smoothstep(-0.153, 0.0, age)
		opening += 0.075 * smoothstep(0.0, 0.105, age) + 0.028 * smoothstep(0.096, 0.234, age)
	_hinge(c, WOOD, bento, Vector2(1643, 877), -opening, true)

func glass(c: CanvasItem, age: float, reduced: bool) -> void:
	_hinge(c, ANSWER, knight, Vector2.ZERO, 0, false)
	var amount := 0.0
	if not reduced:
		amount = -0.050 * (1.0 - smoothstep(-0.122, 0.0, age)) + 0.009 * smoothstep(0, 0.044, age)
		amount -= 0.058 * smoothstep(0.046, 0.3, age)
	_hinge(c, ANSWER, gauntlet, Vector2(557, 912), amount, false)
