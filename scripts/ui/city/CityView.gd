class_name CityView
extends Control
## Véspera interativa (5.21B + finalização 5.21.1): mapa panorâmico
## navegável com polígonos UV de clique, rótulos em espaço de tela,
## ícones ornamentais, cidade viva desenhada e interiores. As funções
## reais continuam nas abas da TownScene — esta vista apresenta/navega.

signal enter_tab(tab: int, district_id: String)
signal closed

var registry := CityAssetRegistry.new()
var quality := CityQualityManager.new()
var camera := CityCameraController.new()
var layers: CityLayerManager
var interior: CityInteriorView
var transition: CityTransition
var districts: Array = [] ## CityDistrict
var status_label: Label
var quality_btn: Button
var nav_panel: PanelContainer
var _dragging := false
var _drag_moved := 0.0
var _last_mouse := Vector2.ZERO
var _touches: Dictionary = {}
var _pinch_dist := 0.0
var _saved_center := Vector2.ZERO
var _saved_zoom := 1.0
var _open := false
var _status_map: Dictionary = {}
var _labels: Control
var _hover_id := ""
var _selected_id := ""
var _hint_panel: PanelContainer
var settings_panel: PanelContainer
var label_rects: Dictionary = {} ## id -> Rect2 (QA colisão)
var _indicators: Dictionary = {} ## 5.92: id -> Button (indicacao fora da vista)
var _tooltip_id := ""


func _init() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false


func _ready() -> void:
	# Superfície dedicada opaca: nada da interface antiga aparece atrás.
	var backdrop := ColorRect.new()
	backdrop.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	backdrop.color = Color(0.016, 0.022, 0.040, 1.0)
	backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(backdrop)
	registry.load_manifest()
	quality.set_level(GameState.city_quality)
	camera.reduced = quality.reduced()
	layers = CityLayerManager.new()
	add_child(layers)
	layers.build(registry, quality)
	_build_hotspots()
	_labels = Control.new()
	_labels.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_labels.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_labels.draw.connect(_draw_labels)
	add_child(_labels)
	_build_chrome()
	var vignette := Control.new()
	vignette.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	vignette.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vignette.draw.connect(func() -> void:
		var vp := vignette.size
		if vp.x < 10.0:
			return
		for i in range(14):
			var t := float(i) / 14.0
			var a := 0.16 * (1.0 - t)
			var inset := t * vp.y * 0.16
			vignette.draw_rect(Rect2(0, inset, vp.x, vp.y * 0.012),
				Color(0.01, 0.012, 0.02, a))
			vignette.draw_rect(Rect2(0, vp.y - inset - vp.y * 0.012, vp.x,
				vp.y * 0.012), Color(0.01, 0.012, 0.02, a * 1.2)))
	vignette.resized.connect(vignette.queue_redraw)
	add_child(vignette)
	interior = CityInteriorView.new()
	add_child(interior)
	interior.enter_requested.connect(_on_interior_enter)
	interior.back_requested.connect(close_interior)
	transition = CityTransition.new()
	transition.registry = registry
	add_child(transition)
	resized.connect(_on_resized)
	_on_resized()
	camera.reset_overview()
	_apply_camera()


func _build_hotspots() -> void:
	# Menor polígono por cima: Quarto do Vigia vence a Torre na sobreposição.
	var ordered: Array = CityAssetRegistry.DISTRICTS.duplicate()
	ordered.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return registry.district_polygon_area(String(a["id"])) > \
			registry.district_polygon_area(String(b["id"])))
	var ring := registry.load_named("ui", "marker_selected_ring")
	for d in ordered:
		var dist := CityDistrict.new(d)
		var hs := CityHotspot.new()
		var center := registry.district_pos(dist.id) * CityAssetRegistry.WORLD_SIZE
		hs.setup(d, center, registry.district_polygon(dist.id),
			ThemeUI.load_tex_safe(registry.icon_path(dist.id)), ring)
		hs.activated.connect(open_district)
		hs.press_started.connect(func(_id: String, pos: Vector2) -> void:
			_dragging = true
			_drag_moved = 0.0
			_last_mouse = pos)
		hs.hover_changed.connect(func(id: String, hov: bool) -> void:
			layers.lighting.hover_id = id if hov else ""
			_hover_id = id if hov else ""
			_tooltip_id = _hover_id
			if hov:
				AudioManager.play("hover"))
		dist.hotspot = hs
		districts.append(dist)
		layers.hotspot_layer.add_child(hs)


func _ghost_btn(text: String, tip: String) -> Button:
	var b := Button.new()
	b.text = text
	b.tooltip_text = tip
	b.custom_minimum_size = Vector2(0, 34)
	b.add_theme_font_size_override("font_size", 13)
	ThemeUI.style_button(b, Color(0.05, 0.055, 0.075, 0.72))
	# 5.92: margens PAD do estilo inflavam o botao (e o cabecalho para 80 px).
	for state_name in ["normal", "hover", "pressed", "focus", "disabled"]:
		var sb := b.get_theme_stylebox(state_name) as StyleBoxFlat
		if sb != null:
			sb.content_margin_top = 6.0
			sb.content_margin_bottom = 6.0
	return b


func _build_chrome() -> void:
	# 5.22: chrome fino translúcido — a pintura é a protagonista.
	# Cabeçalho: Véspera, ciclo/recursos/Esperança, configurações.
	var top := PanelContainer.new()
	top.set_anchors_and_offsets_preset(PRESET_TOP_WIDE)
	top.offset_bottom = 48
	# 5.92: sem zerar as margens PAD do painel, o cabecalho media 80 px e
	# cobria cathedral/watcher_room em ultrawide (primeiro clique impossivel).
	var top_style := ThemeUI.make_panel_style(
		Color(0.020, 0.026, 0.042, 0.66),
		Color(0.72, 0.60, 0.34, 0.35), 0, 1)
	top_style.content_margin_top = 0.0
	top_style.content_margin_bottom = 0.0
	top.add_theme_stylebox_override("panel", top_style)
	add_child(top)
	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 18)
	margin.add_theme_constant_override("margin_right", 14)
	margin.add_theme_constant_override("margin_top", 7)
	margin.add_theme_constant_override("margin_bottom", 7)
	top.add_child(margin)
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 14)
	margin.add_child(hb)
	var title := Label.new()
	title.text = "VÉSPERA"
	ThemeUI.header(title, 21, Color(0.92, 0.86, 0.70))
	hb.add_child(title)
	var sub := Label.new()
	sub.text = "Cidade-Farol de Orvela"
	sub.add_theme_font_size_override("font_size", 11)
	sub.add_theme_color_override("font_color", UITokens.TEXT_2)
	sub.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	hb.add_child(sub)
	status_label = Label.new()
	status_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	status_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	status_label.clip_text = true
	status_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	status_label.add_theme_font_size_override("font_size", 13)
	status_label.add_theme_color_override("font_color", UITokens.TEXT_2)
	hb.add_child(status_label)
	var settings_btn := _ghost_btn("⚙", "Configurações da cidade: qualidade visual e movimento")
	settings_btn.custom_minimum_size = Vector2(42, 34)
	settings_btn.pressed.connect(func() -> void:
		AudioManager.play("ui_click")
		settings_panel.visible = not settings_panel.visible)
	hb.add_child(settings_btn)
	var close_btn := _ghost_btn("Fechar", "Fechar o mapa de Véspera (Esc)")
	close_btn.pressed.connect(func() -> void:
		AudioManager.play("ui_click")
		closed.emit())
	hb.add_child(close_btn)

	# Configurações (qualidade saiu da barra principal).
	settings_panel = PanelContainer.new()
	settings_panel.anchor_left = 1.0
	settings_panel.anchor_right = 1.0
	settings_panel.offset_left = -286
	settings_panel.offset_right = -14
	settings_panel.offset_top = 60
	settings_panel.offset_bottom = 196
	settings_panel.add_theme_stylebox_override("panel", ThemeUI.make_panel_style(
		Color(0.025, 0.030, 0.048, 0.94),
		Color(0.72, 0.60, 0.34, 0.40), 8, 1))
	settings_panel.visible = false
	add_child(settings_panel)
	var sm := MarginContainer.new()
	for m in ["margin_left", "margin_right", "margin_top", "margin_bottom"]:
		sm.add_theme_constant_override(m, 14)
	settings_panel.add_child(sm)
	var svb := VBoxContainer.new()
	svb.add_theme_constant_override("separation", 8)
	sm.add_child(svb)
	var st := Label.new()
	st.text = "CONFIGURAÇÕES DA CIDADE"
	st.add_theme_font_size_override("font_size", 11)
	st.add_theme_color_override("font_color", UITokens.TEXT_2)
	svb.add_child(st)
	quality_btn = _ghost_btn("", "Qualidade visual: camadas, névoa, população e reflexos")
	quality_btn.pressed.connect(_cycle_quality)
	svb.add_child(quality_btn)
	_update_quality_btn()
	var mute_btn := _ghost_btn("Som: ligado" if not AudioManager.muted else "Som: desligado",
		"Alternar o som do jogo")
	mute_btn.pressed.connect(func() -> void:
		var m := AudioManager.toggle_mute()
		mute_btn.text = "Som: desligado" if m else "Som: ligado")
	svb.add_child(mute_btn)
	var hint2 := Label.new()
	hint2.text = "Arraste para explorar • roda/pinça aproxima • setas e +/- no teclado"
	hint2.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hint2.add_theme_font_size_override("font_size", 11)
	hint2.add_theme_color_override("font_color", UITokens.TEXT_2)
	svb.add_child(hint2)

	# Lista discreta de navegação direta (acessibilidade).
	nav_panel = PanelContainer.new()
	nav_panel.anchor_top = 0.0
	nav_panel.anchor_bottom = 1.0
	nav_panel.offset_left = 14
	nav_panel.offset_right = 266
	nav_panel.offset_top = 60
	nav_panel.offset_bottom = -84 # 5.37
	nav_panel.add_theme_stylebox_override("panel", ThemeUI.make_panel_style(
		Color(0.022, 0.028, 0.046, 0.92),
		Color(0.72, 0.60, 0.34, 0.38), 8, 1))
	nav_panel.visible = false
	add_child(nav_panel)
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	nav_panel.add_child(scroll)
	var vb := VBoxContainer.new()
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.add_theme_constant_override("separation", 3)
	scroll.add_child(vb)
	var nav_title := Label.new()
	nav_title.text = "DISTRITOS DE VÉSPERA"
	nav_title.add_theme_font_size_override("font_size", 11)
	nav_title.add_theme_color_override("font_color", UITokens.TEXT_2)
	vb.add_child(nav_title)
	for d in CityAssetRegistry.DISTRICTS:
		var b := Button.new()
		var functional := int(d["tab"]) >= 0
		b.text = ("◆ " if functional else "◇ ") + String(d["name"])
		var icon_tex := ThemeUI.load_tex_safe(registry.icon_path(String(d["id"])))
		if icon_tex != null:
			b.icon = icon_tex
			b.expand_icon = true
			b.add_theme_constant_override("icon_max_width", 18)
		b.add_theme_font_size_override("font_size", 12)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.custom_minimum_size = Vector2(0, 30)
		b.focus_mode = Control.FOCUS_ALL # 5.92: lista navegavel por teclado
		b.tooltip_text = String(d["desc"])
		ThemeUI.style_button(b, Color(0.08, 0.075, 0.095, 0.85) if functional else Color(0.055, 0.05, 0.065, 0.85))
		var did := String(d["id"])
		b.pressed.connect(func() -> void:
			AudioManager.play("ui_click")
			nav_panel.visible = false
			focus_district(did)
			open_district(did))
		vb.add_child(b)

	# Rodapé fino: esquadrão, distritos, visão geral, expedição.
	var bottom := PanelContainer.new()
	bottom.set_anchors_and_offsets_preset(PRESET_BOTTOM_WIDE)
	bottom.offset_top = -60 # 5.92: rodape fino de verdade (antes 86 com PAD)
	var bottom_style := ThemeUI.make_panel_style(
		Color(0.020, 0.026, 0.042, 0.66),
		Color(0.72, 0.60, 0.34, 0.35), 0, 1)
	bottom_style.content_margin_top = 0.0
	bottom_style.content_margin_bottom = 0.0
	bottom.add_theme_stylebox_override("panel", bottom_style)
	add_child(bottom)
	var bm := MarginContainer.new()
	bm.add_theme_constant_override("margin_left", 14)
	bm.add_theme_constant_override("margin_right", 14)
	bm.add_theme_constant_override("margin_top", 8)
	bm.add_theme_constant_override("margin_bottom", 8)
	bottom.add_child(bm)
	var bb := HBoxContainer.new()
	bb.add_theme_constant_override("separation", 10)
	bm.add_child(bb)
	var squad_btn := _ghost_btn("Esquadrão", "Formação do esquadrão nas Muralhas")
	squad_btn.pressed.connect(func() -> void:
		AudioManager.play("ui_click")
		enter_tab.emit(3, "city_walls"))
	bb.add_child(squad_btn)
	var nav_btn := _ghost_btn("Distritos", "Lista de navegação direta pelos distritos de Véspera")
	nav_btn.pressed.connect(func() -> void:
		AudioManager.play("ui_click")
		nav_panel.visible = not nav_panel.visible)
	bb.add_child(nav_btn)
	var home_btn := _ghost_btn("Visão geral", "Retornar à vista completa da cidade (Home)")
	home_btn.pressed.connect(func() -> void:
		AudioManager.play("ui_click")
		clear_selection()
		camera.reset_overview(true))
	bb.add_child(home_btn)
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bb.add_child(spacer)
	var compass := TextureRect.new()
	compass.texture = registry.load_named("ui", "navigation_compass")
	compass.custom_minimum_size = Vector2(36, 36)
	compass.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	compass.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	compass.mouse_filter = Control.MOUSE_FILTER_IGNORE
	compass.modulate = Color(1, 1, 1, 0.75)
	compass.visible = compass.texture != null
	bb.add_child(compass)
	var run_btn := Button.new()
	run_btn.text = "Iniciar Expedição"
	run_btn.custom_minimum_size = Vector2(196, 38)
	run_btn.add_theme_font_size_override("font_size", 14)
	ThemeUI.role_button(run_btn, true)
	run_btn.pressed.connect(func() -> void:
		AudioManager.play("card_play")
		enter_tab.emit(3, "city_walls"))
	bb.add_child(run_btn)
	_build_indicators()
	_hint_panel = null


func _update_quality_btn() -> void:
	quality_btn.text = "Qualidade: " + String(CityQualityManager.LABELS[quality.level])


func _cycle_quality() -> void:
	AudioManager.play("ui_click")
	quality.set_level(quality.next_level())
	GameState.city_quality = quality.level
	GameState.save_settings()
	camera.reduced = quality.reduced()
	layers.set_frozen(quality.reduced())
	_update_quality_btn()


func apply_quality(level: String) -> void:
	quality.set_level(level)
	camera.reduced = quality.reduced()
	if layers != null:
		layers.set_frozen(quality.reduced())
	if quality_btn != null:
		_update_quality_btn()


func _on_resized() -> void:
	camera.set_viewport(size)
	if _hint_panel != null:
		_hint_panel.offset_right = minf(760.0, maxf(size.x - 290.0, 420.0))
	_apply_camera()


func _apply_camera() -> void:
	if layers != null:
		layers.apply_camera(camera)


func open_city() -> void:
	_open = true
	visible = true
	registry.load_manifest()
	camera.reduced = quality.reduced()
	layers.set_frozen(quality.reduced())
	camera.set_viewport(size)
	clear_selection()
	camera.play_entry()
	_apply_camera()
	AudioManager.play_city_ambience("city")
	refresh_status()


func close_city() -> void:
	_open = false
	visible = false
	interior.close_interior()
	AudioManager.stop_city_ambience()


func is_open() -> bool:
	return _open and visible


## status_map: district_id -> {"text": String, "alert": bool}; header: texto da barra.
func refresh_status(header: String = "", status_map: Dictionary = {}) -> void:
	if header != "":
		status_label.text = header
	if not status_map.is_empty():
		_status_map = status_map
	for dist in districts:
		var s: Dictionary = _status_map.get(dist.id, {})
		dist.status_text = String(s.get("text", ""))
		dist.alert = bool(s.get("alert", false))
		dist.hotspot.set_status(dist.status_text, dist.alert)


func clear_selection() -> void:
	_selected_id = ""
	_hover_id = ""
	_tooltip_id = ""
	for dist in districts:
		dist.hotspot.set_selected(false)


func focus_district(id: String) -> void:
	_selected_id = id
	camera.focus_world(registry.district_pos(id) * CityAssetRegistry.WORLD_SIZE)
	for dist in districts:
		dist.hotspot.set_selected(dist.id == id)


func open_district(id: String) -> void:
	var d := CityAssetRegistry.district(id)
	if d.is_empty():
		return
	_saved_center = camera.center
	_saved_zoom = camera.zoom
	focus_district(id)
	AudioManager.play("ui_click")
	var status := ""
	for dist in districts:
		if dist.id == id:
			status = dist.status_text
	transition.fade_through(quality.reduced(), func() -> void:
		interior.open_district(d, registry, status)
		AudioManager.play_city_ambience(_ambience_for(id)))


func close_interior() -> void:
	transition.fade_through(quality.reduced(), func() -> void:
		interior.close_interior()
		camera.target_center = _saved_center
		camera.target_zoom = _saved_zoom
		if quality.reduced():
			camera.center = _saved_center
			camera.zoom = _saved_zoom
		AudioManager.play_city_ambience("city"))


func _on_interior_enter(id: String) -> void:
	var tab := int(CityAssetRegistry.district(id).get("tab", -1))
	if tab >= 0:
		AudioManager.play("card_play")
		enter_tab.emit(tab, id)


func _ambience_for(id: String) -> String:
	match id:
		"ash_tavern":
			return "tavern"
		"memory_forge", "iron_docks":
			return "forge"
		"lower_docks", "city_walls", "east_cistern":
			return "sea"
		"veil_garden", "cathedral":
			return "wind"
		_:
			return "city"


func _process(delta: float) -> void:
	if not visible:
		return
	camera.step(delta)
	_apply_camera()
	_update_indicators()
	if _labels != null:
		_labels.queue_redraw()
	if not interior.visible:
		layers.step(delta)


func _input(event: InputEvent) -> void:
	if not visible or interior.visible:
		return
	if event is InputEventMouseButton:
		var wb := event as InputEventMouseButton
		if wb.pressed and wb.button_index == MOUSE_BUTTON_WHEEL_UP:
			camera.zoom_at(wb.position, 1.12)
			get_viewport().set_input_as_handled()
			return
		if wb.pressed and wb.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			camera.zoom_at(wb.position, 1.0 / 1.12)
			get_viewport().set_input_as_handled()
			return
	if event is InputEventScreenTouch:
		var st := event as InputEventScreenTouch
		if st.pressed:
			_touches[st.index] = st.position
		else:
			_touches.erase(st.index)
			_pinch_dist = 0.0
			camera.release_drag()
		return
	if event is InputEventScreenDrag:
		var sd := event as InputEventScreenDrag
		_touches[sd.index] = sd.position
		if _touches.size() >= 2:
			var pts: Array = _touches.values()
			var dist := (pts[0] as Vector2).distance_to(pts[1])
			var mid := ((pts[0] as Vector2) + (pts[1] as Vector2)) * 0.5
			if _pinch_dist > 0.0:
				camera.zoom_at(mid, dist / _pinch_dist)
			_pinch_dist = dist
		else:
			camera.pan_by_screen_delta(sd.relative)
		return
	if event is InputEventKey and event.pressed and not event.echo:
		var k := (event as InputEventKey).keycode
		var step := 140.0
		match k:
			KEY_LEFT, KEY_A:
				camera.pan_by_screen_delta(Vector2(step, 0))
			KEY_RIGHT, KEY_D:
				camera.pan_by_screen_delta(Vector2(-step, 0))
			KEY_UP, KEY_W:
				camera.pan_by_screen_delta(Vector2(0, step))
			KEY_DOWN, KEY_S:
				camera.pan_by_screen_delta(Vector2(0, -step))
			KEY_EQUAL, KEY_KP_ADD:
				camera.zoom_at(size * 0.5, 1.18)
			KEY_MINUS, KEY_KP_SUBTRACT:
				camera.zoom_at(size * 0.5, 1.0 / 1.18)
			KEY_HOME:
				clear_selection()
				camera.reset_overview(true)
			_:
				pass
		if k in [KEY_LEFT, KEY_RIGHT, KEY_UP, KEY_DOWN, KEY_A, KEY_D, KEY_W,
				KEY_S, KEY_EQUAL, KEY_MINUS, KEY_HOME]:
			camera.release_drag()
			get_viewport().set_input_as_handled()
			return
	if event is InputEventMouseMotion and _dragging:
		var mm := event as InputEventMouseMotion
		var delta := mm.position - _last_mouse
		_last_mouse = mm.position
		_drag_moved += delta.length()
		if _drag_moved > 3.0:
			camera.pan_by_screen_delta(delta)
	elif event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if not mb.pressed and (mb.button_index == MOUSE_BUTTON_LEFT or
				mb.button_index == MOUSE_BUTTON_MIDDLE):
			_dragging = false
			camera.release_drag()


func _gui_input(event: InputEvent) -> void:
	if interior.visible:
		return
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_WHEEL_UP and mb.pressed:
			camera.zoom_at(mb.position, 1.12)
			accept_event()
		elif mb.button_index == MOUSE_BUTTON_WHEEL_DOWN and mb.pressed:
			camera.zoom_at(mb.position, 1.0 / 1.12)
			accept_event()
		elif mb.button_index == MOUSE_BUTTON_LEFT or mb.button_index == MOUSE_BUTTON_MIDDLE:
			_dragging = mb.pressed
			_drag_moved = 0.0
			_last_mouse = mb.position
			if not mb.pressed:
				camera.release_drag()
			accept_event()
	elif event is InputEventScreenTouch:
		var st := event as InputEventScreenTouch
		if st.pressed:
			_touches[st.index] = st.position
		else:
			_touches.erase(st.index)
			_pinch_dist = 0.0
			camera.release_drag()
		accept_event()
	elif event is InputEventScreenDrag:
		var sd := event as InputEventScreenDrag
		_touches[sd.index] = sd.position
		if _touches.size() >= 2:
			var pts: Array = _touches.values()
			var dist := (pts[0] as Vector2).distance_to(pts[1])
			var mid := ((pts[0] as Vector2) + (pts[1] as Vector2)) * 0.5
			if _pinch_dist > 0.0:
				camera.zoom_at(mid, dist / _pinch_dist)
			_pinch_dist = dist
		else:
			camera.pan_by_screen_delta(sd.relative)
		accept_event()


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if event.is_action_pressed("ui_cancel"):
		if interior.visible:
			close_interior()
		else:
			closed.emit()
		get_viewport().set_input_as_handled()
		return
	if interior.visible:
		return
	var step := 140.0
	if event is InputEventKey and event.pressed:
		var k := (event as InputEventKey).keycode
		match k:
			KEY_LEFT, KEY_A:
				camera.pan_by_screen_delta(Vector2(step, 0))
			KEY_RIGHT, KEY_D:
				camera.pan_by_screen_delta(Vector2(-step, 0))
			KEY_UP, KEY_W:
				camera.pan_by_screen_delta(Vector2(0, step))
			KEY_DOWN, KEY_S:
				camera.pan_by_screen_delta(Vector2(0, -step))
			KEY_EQUAL, KEY_KP_ADD:
				camera.zoom_at(size * 0.5, 1.18)
			KEY_MINUS, KEY_KP_SUBTRACT:
				camera.zoom_at(size * 0.5, 1.0 / 1.18)
			KEY_HOME:
				clear_selection()
				camera.reset_overview(true)
			_:
				return
		camera.release_drag()
		get_viewport().set_input_as_handled()


## 5.22: vista geral mostra só marcadores pequenos; nomes aparecem no
## hover/foco/seleção (com função) ou, com zoom, nos funcionais.
## Layout com detecção de colisão: candidatos por prioridade tentam
## posições ao redor da âncora sem sobrepor outros rótulos nem o chrome;
## sem espaço, o rótulo contextual é ocultado (nunca empilhado).
func _draw_labels() -> void:
	label_rects.clear()
	if interior != null and interior.visible:
		return
	var font := get_theme_default_font()
	if font == null:
		return
	var zoomed := camera.zoom > camera.fit_zoom() * 1.55
	var candidates: Array = []
	for dist in districts:
		var functional: bool = dist.functional()
		var priority := -1
		if dist.id == _hover_id or dist.hotspot.has_focus():
			priority = 3
		elif dist.id == _selected_id and zoomed:
			priority = 2
		elif zoomed and functional:
			priority = 1
		if priority < 0:
			continue
		candidates.append({"dist": dist, "priority": priority})
	candidates.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return int(a["priority"]) > int(b["priority"]))
	var placed: Array[Rect2] = []
	# Zonas do chrome: nenhum rótulo sob cabeçalho/rodapé.
	placed.append(Rect2(0, 0, size.x, 54))
	placed.append(Rect2(0, size.y - 56, size.x, 56))
	for cand in candidates:
		var dist: Variant = cand["dist"]
		var d: Dictionary = dist.data
		var anchor := camera.world_to_screen(
			registry.district_pos(dist.id) * CityAssetRegistry.WORLD_SIZE)
		if anchor.x < -40.0 or anchor.y < 20.0 or anchor.x > size.x + 40.0 \
				or anchor.y > size.y - 20.0:
			continue
		var detailed: bool = int(cand["priority"]) >= 2
		var name := String(d["name"])
		var name_size := 15
		var tw := font.get_string_size(name, HORIZONTAL_ALIGNMENT_LEFT, -1,
			name_size).x
		var func_text := ""
		if detailed:
			func_text = dist.status_text
			if func_text == "":
				func_text = String(d["desc"]).split(".")[0] + "."
			if func_text.length() > 52:
				func_text = func_text.substr(0, 51) + "…"
		var fw := font.get_string_size(func_text, HORIZONTAL_ALIGNMENT_LEFT, -1,
			11).x if func_text != "" else 0.0
		var pw := maxf(tw, fw) + 26.0
		var ph := 46.0 if func_text != "" else 28.0
		var offsets := [
			Vector2(-pw * 0.5, -ph - 26.0),
			Vector2(-pw * 0.5, 26.0),
			Vector2(24.0, -ph * 0.5),
			Vector2(-pw - 24.0, -ph * 0.5),
			Vector2(18.0, -ph - 18.0),
			Vector2(-pw - 18.0, -ph - 18.0),
			Vector2(18.0, 18.0),
			Vector2(-pw - 18.0, 18.0),
		]
		var chosen := Rect2()
		var found := false
		for off in offsets:
			var pos: Vector2 = anchor + off
			pos.x = clampf(pos.x, 8.0, maxf(size.x - pw - 8.0, 8.0))
			pos.y = clampf(pos.y, 60.0, maxf(size.y - 62.0 - ph, 60.0))
			var rect := Rect2(pos, Vector2(pw, ph))
			var collides := false
			for other in placed:
				if rect.grow(4.0).intersects(other):
					collides = true
					break
			if not collides:
				chosen = rect
				found = true
				break
		if not found and int(cand["priority"]) < 3:
			continue
		if not found:
			var pos2 := anchor + Vector2(-pw * 0.5, -ph - 26.0)
			pos2.x = clampf(pos2.x, 8.0, maxf(size.x - pw - 8.0, 8.0))
			pos2.y = clampf(pos2.y, 60.0, maxf(size.y - 62.0 - ph, 60.0))
			chosen = Rect2(pos2, Vector2(pw, ph))
		placed.append(chosen)
		label_rects[dist.id] = chosen
		var accent: Color = d["accent"]
		_labels.draw_rect(chosen, Color(0.018, 0.024, 0.040, 0.88))
		_labels.draw_rect(chosen, Color(accent.r, accent.g, accent.b, 0.55),
			false, 1.0)
		_labels.draw_line(chosen.position + Vector2(0, chosen.size.y),
			chosen.position + Vector2(chosen.size.x, chosen.size.y),
			Color(0.72, 0.60, 0.34, 0.65), 1.5)
		_labels.draw_string(font, chosen.position + Vector2(13, 20), name,
			HORIZONTAL_ALIGNMENT_LEFT, -1, name_size, Color(0.94, 0.90, 0.80))
		if func_text != "":
			_labels.draw_string(font, chosen.position + Vector2(13, 37),
				func_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, UITokens.TEXT_2)
		if dist.alert:
			_labels.draw_string(font,
				chosen.position + Vector2(chosen.size.x - 15, 20), "!",
				HORIZONTAL_ALIGNMENT_LEFT, -1, 16, UITokens.ACCENT_LIGHT)


## Verdadeiro se nenhum par de rótulos visíveis se sobrepõe (QA).
func labels_overlap_free() -> bool:
	var rects: Array = label_rects.values()
	for i in range(rects.size()):
		for j in range(i + 1, rects.size()):
			if (rects[i] as Rect2).intersects(rects[j] as Rect2):
				return false
	return true


## 5.92: indicacao de distrito fora da vista (sob o chrome ou fora da tela).
## Chip discreto na borda, com nome, forma funcional/ambiente e direcao;
## clicar e acesso assistido (foco + interior), nunca "primeiro clique".
func _build_indicators() -> void:
	for d in CityAssetRegistry.DISTRICTS:
		var did := String(d["id"])
		var chip := Button.new()
		chip.focus_mode = Control.FOCUS_ALL
		chip.add_theme_font_size_override("font_size", 12)
		chip.tooltip_text = "Ir para " + String(d["name"]) + " (fora da vista atual)"
		ThemeUI.style_button(chip, Color(0.030, 0.036, 0.058, 0.92),
			Color(0.72, 0.60, 0.34, 0.55))
		for state_name in ["normal", "hover", "pressed", "focus"]:
			var sb := chip.get_theme_stylebox(state_name) as StyleBoxFlat
			if sb != null:
				sb.content_margin_top = 4.0
				sb.content_margin_bottom = 4.0
		chip.visible = false
		chip.pressed.connect(func() -> void:
			AudioManager.play("ui_click")
			focus_district(did)
			open_district(did))
		add_child(chip)
		_indicators[did] = chip


func _update_indicators() -> void:
	if _indicators.is_empty() or size.x < 10.0:
		return
	var show := visible and (interior == null or not interior.visible)
	for dist in districts:
		var chip: Button = _indicators.get(dist.id, null)
		if chip == null:
			continue
		if not show:
			chip.visible = false
			continue
		var anchor := camera.world_to_screen(
			registry.district_pos(dist.id) * CityAssetRegistry.WORLD_SIZE)
		# Fora da vista = centro do marcador sob cabecalho (48) / rodape (60)
		# ou fora da tela. Marcador visivel e clicavel nao ganha chip.
		var outside := anchor.x < 16.0 or anchor.x > size.x - 16.0 \
			or anchor.y < 48.0 or anchor.y > size.y - 60.0
		chip.visible = outside
		if not outside:
			continue
		var arrow := "▼"
		if anchor.y < 48.0:
			arrow = "▲"
		elif anchor.x < 16.0:
			arrow = "◀"
		elif anchor.x > size.x - 16.0:
			arrow = "▶"
		var mark := "◆ " if dist.functional() else "◇ "
		chip.text = mark + String(dist.data["name"]) + " " + arrow
		var w := clampf(44.0 + float(chip.text.length()) * 7.0, 132.0, 240.0)
		chip.size = Vector2(w, 30.0)
		var cx := clampf(anchor.x, w * 0.5 + 10.0, maxf(size.x - w * 0.5 - 10.0, w * 0.5 + 10.0))
		var cy := clampf(anchor.y, 54.0 + 15.0, maxf(size.y - 60.0 - 36.0, 69.0))
		if anchor.y > size.y - 60.0:
			cy = size.y - 60.0 - 36.0
		elif anchor.y < 48.0:
			cy = 54.0 + 15.0
		chip.position = Vector2(cx - w * 0.5, cy - 15.0)


## Retangulos globais das indicacoes visiveis (QA 5.92).
func offscreen_indicators() -> Dictionary:
	_update_indicators()
	var out: Dictionary = {}
	for did in _indicators:
		var chip: Button = _indicators[did]
		if chip.visible:
			out[did] = chip.get_global_rect()
	return out
