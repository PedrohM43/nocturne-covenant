extends RefCounted
## A mesma janela física na gravação de Bram, no combate e na parede alagada.
const GLASS := preload("res://assets/forja/glass.png")
const PLANE := Vector2(1280, 720)
const FRAME := Rect2(435, 80, 414, 390)
const PANES := [Rect2(470, 116, 162, 152), Rect2(650, 116, 162, 152),
	Rect2(650, 283, 162, 152), Rect2(470, 283, 162, 152)]
const EDGE := Color("c79255")
const GLINT := Color("ffe7aa")

static func pane_at(frame: Rect2, i: int) -> Rect2:
	var k := frame.size / FRAME.size
	return Rect2(frame.position + (PANES[i].position - FRAME.position) * k, PANES[i].size * k)

static func draw_mark(canvas: CanvasItem, box: Rect2, light: float, carved := false) -> void:
	var k := box.size.x / FRAME.size.x
	var line := maxf(k * 5, 1.0)
	canvas.draw_rect(box.grow(line * 1.5), Color("100c0de6"))
	if carved:
		canvas.draw_rect(box, Color("321e15"))
	else:
		var src := GLASS.get_size() / PLANE
		canvas.draw_texture_rect_region(GLASS, box, Rect2(FRAME.position * src, FRAME.size * src))
	canvas.draw_rect(box, EDGE, false, line, true)
	canvas.draw_line(box.position, box.position + Vector2(box.size.x, 0), GLINT, line, true)
	for i in 4:
		var pane := pane_at(box, i)
		var lit := smoothstep(0.0, 1.0, light - i)
		if carved:
			canvas.draw_rect(pane, Color("6d391b").lerp(Color("21625d"), lit))
			canvas.draw_line(pane.position + pane.size * Vector2(0.14, 0.67),
					pane.position + pane.size * Vector2(0.68, 0.13), Color("f7e6b29a"), line, true)
			canvas.draw_line(pane.position + pane.size * Vector2(0.27, 0.8),
					pane.position + pane.size * Vector2(0.52, 0.55), Color("f7e6b289"), line, true)
		else:
			canvas.draw_rect(pane.grow(0.6), Color("06111c", (1.0 - lit) * 0.97))
		canvas.draw_rect(pane, EDGE.lerp(Color("abfff0"), lit), false, line * 0.79, true)
		var corner: Vector2 = box.position + box.size * [Vector2(0.04, 0.04), Vector2(0.96, 0.04), Vector2(0.96, 0.96), Vector2(0.04, 0.96)][i]
		canvas.draw_circle(corner, maxf(1.0, k * 7.0), GLINT)
