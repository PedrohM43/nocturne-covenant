extends Control

# Selo heraldico da tela de resultado. Desenhado em vetor para casar com a paleta
# (ouro envelhecido, cera oxblood, aco morto) sem depender de folha de imagem.
# kind: "victory" (coroa), "retreat" (escudo rachado), "defeat" (lamina partida).

var kind: String = "victory"

const GOLD := Color(0.86, 0.68, 0.36)
const GOLD_DIM := Color(0.58, 0.45, 0.26)
const WAX := Color(0.14, 0.04, 0.05, 0.94)
const WAX_EDGE := Color(0.26, 0.06, 0.07)
const STEEL := Color(0.66, 0.63, 0.58)
const CRACK := Color(0.66, 0.16, 0.18)


func set_kind(k: String) -> void:
	kind = k
	queue_redraw()


func _draw() -> void:
	var c := size * 0.5
	var r := minf(size.x, size.y) * 0.5 - 3.0
	if r <= 6.0:
		return
	var gold := GOLD
	var gold_dim := GOLD_DIM
	if kind == "defeat":
		gold = Color(0.54, 0.31, 0.27)
		gold_dim = Color(0.40, 0.22, 0.20)
	elif kind == "retreat":
		gold = Color(0.68, 0.56, 0.38)
		gold_dim = Color(0.46, 0.37, 0.26)

	# Sombra de pressao: o selo parece cravado no pergaminho, nao flutuando.
	draw_circle(c + Vector2(2.0, 3.0), r, Color(0.0, 0.0, 0.0, 0.34))
	draw_circle(c, r * 0.94, WAX)
	draw_arc(c, r * 0.90, 0.0, TAU, 64, WAX_EDGE, 2.0, true)
	draw_arc(c, r * 0.985, 0.0, TAU, 96, gold, 2.6, true)
	draw_arc(c, r * 0.80, 0.0, TAU, 72, gold, 1.2, true)

	# Marca de cunho em volta: riscos alternados, como a borda de uma moeda.
	for i in range(48):
		var ang := TAU * float(i) / 48.0
		var inner := r * 0.81
		var outer := inner + r * (0.055 if i % 2 == 0 else 0.032)
		draw_line(c + Vector2(cos(ang), sin(ang)) * inner, c + Vector2(cos(ang), sin(ang)) * outer, gold_dim, 1.2, true)

	match kind:
		"defeat":
			_draw_broken_blade(c, r, gold_dim)
			_draw_ring_cracks(c, r)
		"retreat":
			_draw_shield(c, r, gold)
		_:
			_draw_crown(c, r, gold)


func _draw_crown(c: Vector2, r: float, gold: Color) -> void:
	var pts := PackedVector2Array([
		c + Vector2(-0.34, 0.22) * r,
		c + Vector2(-0.34, -0.10) * r,
		c + Vector2(-0.17, 0.05) * r,
		c + Vector2(0.0, -0.30) * r,
		c + Vector2(0.17, 0.05) * r,
		c + Vector2(0.34, -0.10) * r,
		c + Vector2(0.34, 0.22) * r,
	])
	pts.append(pts[0])
	draw_polyline(pts, gold, maxf(1.6, r * 0.045), true)
	draw_line(c + Vector2(-0.40, 0.29) * r, c + Vector2(0.40, 0.29) * r, gold, maxf(1.6, r * 0.05), true)
	for tip in [Vector2(-0.34, -0.10), Vector2(0.0, -0.30), Vector2(0.34, -0.10)]:
		draw_circle(c + tip * r, maxf(1.4, r * 0.035), gold)
	draw_circle(c + Vector2(0.0, 0.29) * r, maxf(1.2, r * 0.03), gold)


func _draw_shield(c: Vector2, r: float, gold: Color) -> void:
	var pts := PackedVector2Array([
		c + Vector2(-0.30, -0.30) * r,
		c + Vector2(0.30, -0.30) * r,
		c + Vector2(0.30, 0.02) * r,
		c + Vector2(0.18, 0.20) * r,
		c + Vector2(0.0, 0.36) * r,
		c + Vector2(-0.18, 0.20) * r,
		c + Vector2(-0.30, 0.02) * r,
	])
	pts.append(pts[0])
	draw_polyline(pts, gold, maxf(1.6, r * 0.05), true)
	# Fenda unica: o escudo aguentou, nao foi despedacado.
	var split := PackedVector2Array([
		c + Vector2(0.03, -0.26) * r,
		c + Vector2(-0.04, -0.06) * r,
		c + Vector2(0.05, 0.04) * r,
		c + Vector2(-0.02, 0.24) * r,
	])
	draw_polyline(split, WAX_EDGE, maxf(1.2, r * 0.03), true)


func _draw_broken_blade(c: Vector2, r: float, gold_dim: Color) -> void:
	var blade := PackedVector2Array([
		c + Vector2(0.0, 0.34) * r,
		c + Vector2(0.075, 0.06) * r,
		c + Vector2(0.06, -0.30) * r,
		c + Vector2(-0.06, -0.30) * r,
		c + Vector2(-0.075, 0.06) * r,
	])
	draw_colored_polygon(blade, STEEL)
	blade.append(blade[0])
	draw_polyline(blade, Color(0.10, 0.08, 0.07), maxf(1.0, r * 0.018), true)
	draw_line(c + Vector2(-0.28, -0.02) * r, c + Vector2(0.28, -0.02) * r, gold_dim, maxf(1.6, r * 0.05), true)
	draw_circle(c + Vector2(0.0, -0.35) * r, maxf(1.6, r * 0.045), gold_dim)
	# Fratura: a lamina partiu em tres estilhacos.
	var break_line := PackedVector2Array([
		c + Vector2(0.10, 0.12) * r,
		c + Vector2(0.0, 0.03) * r,
		c + Vector2(0.065, -0.09) * r,
		c + Vector2(-0.02, -0.22) * r,
	])
	draw_polyline(break_line, WAX_EDGE, maxf(1.2, r * 0.03), true)


func _draw_ring_cracks(c: Vector2, r: float) -> void:
	for base_ang in [3.35, 4.30, 5.55]:
		var pts := PackedVector2Array()
		var ang: float = base_ang
		for step in range(4):
			var rad := r * (0.58 + 0.14 * float(step))
			ang += (0.06 if step % 2 == 0 else -0.05)
			pts.append(c + Vector2(cos(ang), sin(ang)) * rad)
		draw_polyline(pts, Color(CRACK.r, CRACK.g, CRACK.b, 0.75), 1.8, true)
