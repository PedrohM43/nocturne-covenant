# Baralho/descarte como medidor circular: arco de proporcao, contagem e legenda.
# Desenhado em _draw para nao depender de arte de carta em tamanho pequeno.
class_name PileGauge
extends Control

signal pressed_gauge

var is_draw: bool = true
var accent: Color = Color(0.72, 0.56, 0.30)
var count: int = 0
var ratio: float = 0.0
var caption: String = "COMPRA"

var compact := false
var _hover: bool = false
var _held: bool = false
# Pulso curto quando a contagem muda (compra, descarte, embaralhar).
var pop: float = 0.0


func _ready() -> void:
	custom_minimum_size = Vector2(94, 36) if compact else Vector2(76, 92)
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	mouse_entered.connect(_set_hover.bind(true))
	mouse_exited.connect(_set_hover.bind(false))


func _process(delta: float) -> void:
	if pop > 0.0:
		pop = maxf(0.0, pop - delta * 3.2)
		queue_redraw()


func set_data(n: int, r: float) -> void:
	if n != count:
		pop = 1.0
	count = n
	ratio = clampf(r, 0.0, 1.0)
	queue_redraw()


func _set_hover(v: bool) -> void:
	_hover = v
	queue_redraw()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT:
			if mb.pressed:
				_held = true
				queue_redraw()
				accept_event()
			elif _held:
				_held = false
				queue_redraw()
				pressed_gauge.emit()
				accept_event()


func _draw() -> void:
	if compact:
		var pen := Color("#ffe5ab") if _hover else Color("#dfc593")
		var p := Vector2(0, size.y * 0.5)
		for step in [5, 2, -1]:
			draw_rect(Rect2(p + Vector2(5+step,-9-step*0.5),Vector2(12,16)),Color("#171420"))
			draw_rect(Rect2(p + Vector2(5+step,-9-step*0.5),Vector2(12,16)),pen,false,1.0,true)
		var text := ("Compra" if is_draw else "Descarte") + " " + str(count)
		draw_string(preload("res://assets/fonts/ebgaramond.ttf"),p+Vector2(22,5),text,HORIZONTAL_ALIGNMENT_CENTER,size.x-21,15,pen)
		if _hover:
			draw_line(Vector2(8,size.y-4),Vector2(size.x-4,size.y-4),pen,1.0)
		return
	var font := get_theme_default_font()
	var center := Vector2(size.x * 0.5, 38.0)
	var rad := 32.0

	draw_circle(center, rad, Color(0.048, 0.036, 0.028, 0.94))
	draw_arc(center, rad - 1.0, 0.0, TAU, 48, Color(accent.r, accent.g, accent.b, 0.14), 1.5, true)

	# Doze marcas de escala; a cada tres, mais longa.
	for k in range(12):
		var a := TAU * float(k) / 12.0 - PI * 0.5
		var dir := Vector2(cos(a), sin(a))
		var r0 := rad - 6.0
		var r1 := rad - (10.0 if k % 3 == 0 else 8.0)
		draw_line(center + dir * r0, center + dir * r1, Color(accent.r, accent.g, accent.b, 0.22), 1.0, true)

	# Arco de proporcao: quanto do baralho esta naquela pilha.
	if ratio > 0.002:
		var start := -PI * 0.5
		var finish := start + TAU * ratio
		draw_arc(center, rad - 4.0, start, finish, 48, Color(accent.r, accent.g, accent.b, 0.16), 8.0, true)
		draw_arc(center, rad - 4.0, start, finish, 48, Color(accent.r, accent.g, accent.b, 1.0), 3.5, true)

	# Estouro de contagem: um anel sai do medidor por 0,3 s.
	if pop > 0.0:
		var pr := rad + (1.0 - pop) * 12.0
		draw_arc(center, pr, 0.0, TAU, 40, Color(accent.r, accent.g, accent.b, 0.55 * pop), 2.0, true)

	# Glifo de pilha (tres laminas) acima da contagem.
	var gx := center.x
	var gy := center.y - 18.0
	var bars := 3 if is_draw else 2
	for k in range(bars):
		var w := 13.0 - float(k) * 2.0
		draw_line(Vector2(gx - w * 0.5, gy + float(k) * 3.0), Vector2(gx + w * 0.5, gy + float(k) * 3.0),
			Color(accent.r, accent.g, accent.b, 0.50), 1.5, true)

	var count_str := str(count)
	var fs := 20
	var num_font: Font = ThemeUI.title_font()
	if num_font == null:
		num_font = font
	var tw := num_font.get_string_size(count_str, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	draw_string(num_font, Vector2(center.x - tw * 0.5, center.y + 15.0), count_str,
		HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(0.94, 0.90, 0.81))

	var cap_fs := 9
	var cap_font: Font = ThemeUI.title_font()
	if cap_font == null:
		cap_font = font
	var cw := cap_font.get_string_size(caption, HORIZONTAL_ALIGNMENT_LEFT, -1, cap_fs).x
	draw_string(cap_font, Vector2(size.x * 0.5 - cw * 0.5, 87.0), caption,
		HORIZONTAL_ALIGNMENT_LEFT, -1, cap_fs, Color(accent.r, accent.g, accent.b, 1.0 if _hover else 0.72))

	if _held:
		draw_circle(center, rad, Color(0.0, 0.0, 0.0, 0.18))
