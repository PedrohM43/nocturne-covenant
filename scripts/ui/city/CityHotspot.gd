class_name CityHotspot
extends Control
## Área selecionável de um distrito sobre o panorama (5.21.1).
## O clique usa o polígono UV do manifesto do Muse, na mesma
## transformação da arte (a camada aplica a câmera) — inclusive sob
## zoom e arraste. Marcador com ícone ornamental e anel de seleção;
## os rótulos vivem em espaço de tela (CityView) para legibilidade.

signal activated(district_id: String)
signal hover_changed(district_id: String, hovered: bool)
signal press_started(district_id: String, screen_pos: Vector2)

var district_id := ""
var title := ""
var status_text := ""
var accent := Color(0.8, 0.7, 0.45)
var functional := true
var alert := false
var hovered := false
var selected := false
var center_world := Vector2.ZERO ## âncora do marcador (mundo)
var polygon_world := PackedVector2Array() ## polígono de clique (mundo)
var _icon: Texture2D
var _ring: Texture2D
var _marker_tex: Texture2D ## 5.32: glow+disco+aro assados (1 draw)
var _marker_tex_hover: Texture2D
var _badge: Label
var _press_pos := Vector2.ZERO
var _pressing := false


## rect_world: caixa do polígono (ou fallback) em coordenadas do mundo.
func setup(d: Dictionary, center: Vector2, polygon: PackedVector2Array,
		icon: Texture2D, ring: Texture2D) -> void:
	district_id = String(d["id"])
	title = String(d["name"])
	accent = d.get("accent", accent)
	functional = int(d.get("tab", -1)) >= 0
	center_world = center
	polygon_world = polygon
	_icon = icon
	_ring = ring
	_marker_tex = _bake_marker(false)
	_marker_tex_hover = _bake_marker(true)
	var rect := Rect2(center - Vector2(90, 70), Vector2(180, 140))
	if polygon.size() >= 3:
		rect = Rect2(polygon[0], Vector2.ZERO)
		for pt in polygon:
			rect = rect.expand(pt)
		rect = rect.grow(6.0)
	position = rect.position
	size = rect.size
	custom_minimum_size = size
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	focus_mode = Control.FOCUS_ALL
	tooltip_text = title
	_badge = Label.new()
	_badge.text = "!"
	_badge.add_theme_font_size_override("font_size", 30)
	_badge.add_theme_color_override("font_color", UITokens.ACCENT_LIGHT)
	_badge.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.95))
	_badge.add_theme_constant_override("shadow_offset_x", 2)
	_badge.add_theme_constant_override("shadow_offset_y", 2)
	_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_badge.visible = false
	add_child(_badge)
	mouse_entered.connect(func() -> void:
		hovered = true
		queue_redraw()
		hover_changed.emit(district_id, true))
	mouse_exited.connect(func() -> void:
		hovered = false
		queue_redraw()
		hover_changed.emit(district_id, false))
	focus_entered.connect(queue_redraw)
	focus_exited.connect(queue_redraw)


func set_status(text: String, has_alert: bool) -> void:
	status_text = text
	alert = has_alert
	if _badge != null:
		_badge.visible = has_alert
		_badge.position = center_world - position + Vector2(16, -34)
	queue_redraw()


func set_selected(v: bool) -> void:
	selected = v
	queue_redraw()


## Teste de ponto no polígono UV (coordenadas locais do controle).
func _has_point(point: Vector2) -> bool:
	if polygon_world.size() < 3:
		return Rect2(Vector2.ZERO, size).has_point(point)
	var local := PackedVector2Array()
	for pt in polygon_world:
		local.append(pt - position)
	if Geometry2D.is_point_in_polygon(point, local):
		return true
	# Tolerância junto ao marcador para distritos pequenos (Quarto do Vigia).
	return point.distance_to(center_world - position) <= 26.0


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT:
			if mb.pressed:
				_pressing = true
				_press_pos = mb.global_position
				press_started.emit(district_id, mb.global_position)
			elif _pressing:
				_pressing = false
				if mb.global_position.distance_to(_press_pos) <= 8.0:
					accept_event()
					activated.emit(district_id)
	elif event is InputEventScreenTouch:
		var st := event as InputEventScreenTouch
		if st.pressed:
			_pressing = true
			_press_pos = st.position
			press_started.emit(district_id, st.position)
		elif _pressing:
			_pressing = false
			if st.position.distance_to(_press_pos) <= 12.0:
				accept_event()
				activated.emit(district_id)
	elif event.is_action_pressed("ui_accept"):
		accept_event()
		activated.emit(district_id)


func _draw() -> void:
	var c := center_world - position
	# 5.22: sem polígono geométrico visível — o realce é luz localizada
	# suave sobre a arquitetura + marcador pequeno e elegante.
	if hovered or selected or has_focus():
		var lr := 150.0 if functional else 110.0
		for i in range(5, 0, -1):
			draw_circle(c, lr * float(i) / 5.0,
				Color(accent.r, accent.g, accent.b,
					(0.10 if hovered else 0.07) / float(i)))
	# 5.23: marcador legivel (disco de contraste, brilho, aro dourado).
	# 5.32: os tres circulos+disco+aro viraram textura assada por distrito
	# (mesmo visual, 1 draw call em vez de 5; -64 draws na vista geral).
	var mt := _marker_tex_hover if (hovered or selected) else _marker_tex
	if mt != null:
		draw_texture_rect(mt, Rect2(c - Vector2(38, 38), Vector2(76, 76)), false)
	# Anel ornamental do Muse sob o ícone (quando houver).
	var r := 30.0 if functional else 21.0
	if hovered or selected:
		r *= 1.22
	if _ring != null:
		draw_texture_rect(_ring, Rect2(c - Vector2(r, r), Vector2(r, r) * 2.0),
			false, Color(1, 1, 1, 0.98 if hovered or selected else 0.88))
	if _icon != null:
		var ir := r * 0.72
		draw_texture_rect(_icon, Rect2(c - Vector2(ir, ir), Vector2(ir, ir) * 2.0),
			false, Color(1, 1, 1, 1.0 if functional else 0.95))
	else:
		var dr := 11.0 if functional else 8.0
		var diamond := PackedVector2Array([c + Vector2(0, -dr), c + Vector2(dr, 0),
			c + Vector2(0, dr), c + Vector2(-dr, 0)])
		draw_colored_polygon(diamond, Color(accent.r, accent.g, accent.b, 0.95))
		draw_polyline(PackedVector2Array([diamond[0], diamond[1], diamond[2],
			diamond[3], diamond[0]]), Color(1, 1, 1, 0.5), 2.0)


## 5.32: assa glow radial + disco escuro + aro na cor do distrito numa
## textura 76x76 (escala 1:1 com o mundo), gerada uma vez no setup.
func _bake_marker(hover_state: bool) -> Texture2D:
	var size_px := 76
	var img := Image.create(size_px, size_px, false, Image.FORMAT_RGBA8)
	var glow_r := 34.0 if functional else 25.0
	var disc_r := 21.0 if functional else 15.5
	var glow_a := 0.40 if hover_state else 0.32
	if not functional:
		glow_a *= 0.65
	var arc_a := 0.92 if functional else 0.65
	var center := Vector2(size_px, size_px) * 0.5
	for y in range(size_px):
		for x in range(size_px):
			var d := Vector2(x + 0.5, y + 0.5).distance_to(center)
			var col := Color(0, 0, 0, 0)
			# Glow em 3 degraus suaves, como os circulos originais somados.
			var ga := 0.0
			for i in range(3, 0, -1):
				var rr := glow_r * float(i) / 3.0
				if d < rr:
					ga += (glow_a / float(i)) * clampf((rr - d) / 3.0, 0.0, 1.0)
			if ga > 0.0:
				col = Color(accent.r, accent.g, accent.b, minf(ga, 0.85))
			# Disco escuro de contraste com borda suave.
			var disc_t := clampf((disc_r - d) / 1.5 + 0.5, 0.0, 1.0)
			if disc_t > 0.0:
				var disc := Color(0.03, 0.04, 0.09, 0.72 * disc_t)
				col = disc.blend(col) if col.a > 0.0 else disc
				if col.a < disc.a:
					col = Color(disc.r, disc.g, disc.b, disc.a)
			# Aro dourado (linha de 2.2px centrada em disc_r).
			var arc_t := clampf(1.0 - absf(d - disc_r) / 1.6, 0.0, 1.0)
			if arc_t > 0.0:
				var arc := Color(accent.r, accent.g, accent.b, arc_a * arc_t)
				col = arc.blend(col)
			img.set_pixel(x, y, col)
	return ImageTexture.create_from_image(img)
