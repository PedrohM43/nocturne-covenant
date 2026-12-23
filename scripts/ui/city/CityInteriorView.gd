class_name CityInteriorView
extends Control
## Interior de um distrito: fundo próprio (asset do Muse quando houver,
## senão background existente tingido), descrição, estado e entrada para
## a função real. Locais ambientais não exibem botão funcional falso.

signal enter_requested(district_id: String)
signal back_requested

var district_id := ""
var _bg: TextureRect
var _shade: ColorRect
var _title: Label
var _desc: Label
var _status: Label
var _enter_btn: Button
var _portraits: HBoxContainer
var _features: Label
var _panel: PanelContainer
var _icon: TextureRect
var _deco: TextureRect
var _back_btn: Button
var _ambient: Control
var _watermark: TextureRect # 5.43: icone fantasma no painel ambiental
var _ambient_color := Color(1.0, 0.72, 0.40)
var _time := 0.0
var _motes: Array = []


func _init() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	_bg = TextureRect.new()
	_bg.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_bg)
	_shade = ColorRect.new()
	_shade.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_shade.color = Color(0.02, 0.022, 0.036, 0.26)
	_shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_shade)
	# Ambiente vivo do interior: partículas lentas na cor do local
	# (brasas na forja, poeira quente na taverna, esporos no jardim...).
	_ambient = Control.new()
	_ambient.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_ambient.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ambient.draw.connect(_draw_ambient)
	add_child(_ambient)
	var rng := RandomNumberGenerator.new()
	rng.seed = 522522
	for i in range(46):
		_motes.append({"p": Vector2(rng.randf(), rng.randf()),
			"ph": rng.randf_range(0.0, TAU), "sp": rng.randf_range(0.008, 0.03),
			"r": rng.randf_range(1.0, 2.6)})

	var panel := PanelContainer.new()
	_panel = panel
	panel.anchor_left = 1.0
	panel.anchor_right = 1.0
	panel.anchor_top = 0.0
	panel.anchor_bottom = 1.0
	panel.offset_left = -430
	panel.offset_right = -24
	panel.offset_top = 84
	panel.offset_bottom = -24
	panel.offset_bottom = -24
	panel.add_theme_stylebox_override("panel", ThemeUI.make_panel_style(
		Color(0.022, 0.028, 0.046, 0.86),
		Color(0.72, 0.60, 0.34, 0.42), 8, 1))
	add_child(panel)
	var margin := MarginContainer.new()
	for m in ["margin_left", "margin_right", "margin_top", "margin_bottom"]:
		margin.add_theme_constant_override(m, 20)
	panel.add_child(margin)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 12)
	margin.add_child(vb)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 12)
	vb.add_child(head)
	_icon = TextureRect.new()
	_icon.custom_minimum_size = Vector2(54, 54)
	_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	head.add_child(_icon)
	_title = Label.new()
	_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_title.custom_minimum_size = Vector2(200, 0)
	_title.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	ThemeUI.header(_title, 24, UITokens.TEXT)
	head.add_child(_title)
	_deco = TextureRect.new()
	_deco.custom_minimum_size = Vector2(0, 14)
	_deco.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_deco.stretch_mode = TextureRect.STRETCH_SCALE
	_deco.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_child(_deco)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.custom_minimum_size = Vector2(0, 110)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	vb.add_child(scroll)
	var body := VBoxContainer.new()
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 12)
	scroll.add_child(body)
	_desc = Label.new()
	_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_desc.add_theme_font_size_override("font_size", 15)
	_desc.add_theme_color_override("font_color", UITokens.TEXT_2)
	body.add_child(_desc)
	_status = Label.new()
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_status.add_theme_font_size_override("font_size", 13)
	_status.add_theme_color_override("font_color", UITokens.ACCENT_LIGHT)
	body.add_child(_status)
	_features = Label.new()
	_features.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_features.add_theme_font_size_override("font_size", 13)
	_features.add_theme_color_override("font_color", UITokens.TEXT_2)
	body.add_child(_features)
	_portraits = HBoxContainer.new()
	_portraits.add_theme_constant_override("separation", 8)
	body.add_child(_portraits)
	# 5.43: locais ambientais tinham meio painel vazio; o icone do
	# distrito em marca d'agua ocupa o espaco com identidade do local.
	_watermark = TextureRect.new()
	_watermark.custom_minimum_size = Vector2(0, 300)
	_watermark.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_watermark.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_watermark.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_watermark.modulate = Color(1, 1, 1, 0.58) # 5.55 presenca do distrito
	_watermark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	body.add_child(_watermark)
	# Botões ancorados ao rodapé do painel: sempre visíveis, fora do
	# fluxo do conteúdo rolável (antes vazavam abaixo da tela).
	_enter_btn = Button.new()
	_enter_btn.custom_minimum_size = Vector2(0, 48)
	ThemeUI.role_button(_enter_btn, true)
	_enter_btn.pressed.connect(func() -> void: enter_requested.emit(district_id))
	add_child(_enter_btn)
	_back_btn = Button.new()
	_back_btn.custom_minimum_size = Vector2(0, 44)
	_back_btn.text = "← Voltar a Véspera"
	ThemeUI.style_button(_back_btn)
	_back_btn.pressed.connect(func() -> void: back_requested.emit())
	add_child(_back_btn)


func _process(delta: float) -> void:
	if visible and not GameState.reduced_motion:
		_time += delta
		_ambient.queue_redraw()


func _draw_ambient() -> void:
	var vp := _ambient.size
	if vp.x < 10.0:
		return
	# Vinheta suave + motes ascendentes na cor de identidade do local.
	for i in range(10):
		var t := float(i) / 10.0
		var a := 0.20 * (1.0 - t)
		_ambient.draw_rect(Rect2(0, vp.y - t * vp.y * 0.22, vp.x, vp.y * 0.024),
			Color(0.01, 0.012, 0.02, a))
	for m in _motes:
		var base: Vector2 = m["p"]
		var y := fposmod(base.y - _time * float(m["sp"]), 1.0)
		var x := base.x + sin(_time * 0.5 + float(m["ph"])) * 0.012
		var tw := 0.35 + 0.65 * (0.5 + 0.5 * sin(_time * 1.7 + float(m["ph"])))
		_ambient.draw_circle(Vector2(x * vp.x, y * vp.y), float(m["r"]),
			Color(_ambient_color.r, _ambient_color.g, _ambient_color.b, 0.34 * tw))


func open_district(d: Dictionary, registry: CityAssetRegistry, status: String) -> void:
	district_id = String(d["id"])
	_title.text = String(d["name"])
	_desc.text = String(d["desc"])
	_status.text = status
	var accent: Color = d["accent"]
	_bg.texture = ThemeUI.load_tex_safe(registry.interior_background(district_id))
	_icon.texture = ThemeUI.load_tex_safe(registry.icon_path(district_id))
	_icon.visible = _icon.texture != null
	_watermark.texture = _icon.texture
	_watermark.visible = _icon.texture != null # 5.47: funcional tambem, discreto
	_watermark.modulate = Color(1, 1, 1, 0.30 if int(d["tab"]) < 0 else 0.15)
	_deco.texture = registry.load_named("ui", "decorative_line")
	_deco.visible = _deco.texture != null
	# Painel responsivo: nunca cobre a cena inteira em telas estreitas.
	var pw := clampf(size.x * 0.31, 290.0, 400.0)
	_panel.offset_left = -pw - 24.0
	_panel.offset_top = 64.0
	_panel.offset_bottom = -16.0
	for btn in [_enter_btn, _back_btn]:
		btn.anchor_left = 1.0
		btn.anchor_right = 1.0
		btn.anchor_top = 1.0
		btn.anchor_bottom = 1.0
		btn.offset_left = -pw - 4.0
		btn.offset_right = -44.0
	_enter_btn.offset_top = -140.0
	_enter_btn.offset_bottom = -92.0
	_back_btn.offset_top = -84.0
	_back_btn.offset_bottom = -40.0
	_bg.modulate = Color(0.90 + accent.r * 0.16, 0.90 + accent.g * 0.16, 0.92 + accent.b * 0.14)
	_ambient_color = accent
	_features.text = _features_for(district_id)
	var tab := int(d["tab"])
	_enter_btn.visible = tab >= 0
	match district_id:
		"ash_tavern":
			_enter_btn.text = "Conversar e encontrar"
		"veil_garden":
			_enter_btn.text = "Relacionamentos e presentes"
		"plaza_bonds":
			_enter_btn.text = "Eventos entre personagens"
		"memory_forge":
			_enter_btn.text = "Construir e evoluir"
		"beacon_tower":
			_enter_btn.text = "Construções do Farol"
		"city_walls":
			_enter_btn.text = "Formar esquadrão e partir"
		_:
			_enter_btn.text = "Entrar"
	for ch in _portraits.get_children():
		ch.queue_free()
	if district_id in ["ash_tavern", "veil_garden", "plaza_bonds"]:
		for cid in TownDB.CHAR_ORDER:
			var c := TownDB.get_character(String(cid))
			# 5.40: retrato com nome e lift leve (Kaelen era quase silhueta).
			var cell := VBoxContainer.new()
			cell.add_theme_constant_override("separation", 3)
			var thumb := TextureRect.new()
			thumb.custom_minimum_size = Vector2(72, 96)
			thumb.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			thumb.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
			thumb.texture = ThemeUI.load_tex_safe(c["portrait"])
			thumb.modulate = Color(1.22, 1.20, 1.18) if String(cid) == "kaelen" else Color(1.08, 1.07, 1.06)
			thumb.tooltip_text = String(c["short"])
			cell.add_child(thumb)
			var nm := Label.new()
			nm.text = String(c["short"]).to_upper()
			nm.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			nm.add_theme_font_size_override("font_size", 11)
			nm.add_theme_color_override("font_color", Color(0.86, 0.74, 0.52))
			cell.add_child(nm)
			_portraits.add_child(cell)
	visible = true


func close_interior() -> void:
	visible = false
	district_id = ""


func _features_for(id: String) -> String:
	match id:
		"ash_tavern":
			return "Aqui: conversar com cada Ressonador, Encontros Noturnos, presentes, potencial e baralho."
		"veil_garden":
			return "Aqui: afeição e inimizade, presentes do ciclo e o descanso entre incursões."
		"plaza_bonds":
			return "Aqui: cenas entre pares, vínculos e tensões que viram bônus em combate."
		"memory_forge":
			return "Aqui: construir e evoluir distritos com Cinzas de Memória."
		"beacon_tower":
			return "Aqui: evolução do Farol e o estado da Esperança da cidade."
		"city_walls":
			return "Aqui: formar o trio, revisar sinergias e iniciar a expedição."
		_:
			return "Local de Véspera para observar e conhecer. Sem função de jogo associada — por enquanto."
