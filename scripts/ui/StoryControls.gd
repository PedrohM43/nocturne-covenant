extends Control
## Tipografia e controles compartilhados pela abertura e a primeira visita a Véspera.
const GOLD := Color("f5cf90")
const PAPER := Color("fff6e4")
const BLUE := Color("a2e2ef")

func _label(box: Rect2, px: int, tint: Color, title := false, holder: Control = self) -> Label:
	var l := Label.new()
	holder.add_child(l)
	l.position = box.position
	l.size = box.size
	l.mouse_filter = MOUSE_FILTER_IGNORE
	l.add_theme_font_override("font", ThemeUI.title_font() if title else ThemeUI.body_font())
	l.add_theme_font_size_override("font_size", px)
	l.add_theme_color_override("font_color", tint)
	l.add_theme_color_override("font_outline_color", Color("070711bc"))
	l.add_theme_constant_override("outline_size", 4)
	return l

func _button(id: String, caption: String, box: Rect2, callback: Callable, px := 23, holder: Control = self) -> Button:
	var b := Button.new()
	holder.add_child(b)
	b.name = id
	b.text = caption
	b.position = box.position
	b.size = box.size
	b.mouse_default_cursor_shape = CURSOR_POINTING_HAND
	b.add_theme_font_override("font", ThemeUI.body_font())
	b.add_theme_font_size_override("font_size", px)
	b.add_theme_color_override("font_color", PAPER)
	b.add_theme_color_override("font_hover_color", BLUE)
	b.add_theme_color_override("font_focus_color", GOLD)
	for state in ["normal", "pressed", "hover", "focus"]:
		var style := StyleBoxFlat.new()
		style.bg_color = Color("0a0d19dd") if state == "normal" else Color("162538ee")
		style.border_color = Color(GOLD, 0.63) if state == "normal" else BLUE
		style.draw_center = state != "focus"
		style.set_border_width_all(1)
		style.set_corner_radius_all(3)
		b.add_theme_stylebox_override(state, style)
	b.pressed.connect(callback)
	return b
