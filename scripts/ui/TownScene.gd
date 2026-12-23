extends Control

var current_tab: int = 0 # 0: Personagens, 1: Praca, 2: Construir Cidade, 3: Esquadrao
var selected_char: String = "kaelen"
var active_dialogue: Dictionary = {}
var active_is_date: bool = false
var last_feedback: String = ""
# Reação local à conversa. Não altera as relações nem o formato do save.
var reaction_mood := ""
var character_portrait: TextureRect
var character_presentation: CharacterPresentation = null
var square_presentations: Array = []
var _portrait_states: Dictionary = {}
var _last_portrait_char: String = ""
var _last_portrait_mood: String = ""
var _pair_reaction_moods: Dictionary = {}
var _select_pulse_t: float = 0.0
var show_deck_preview: bool = false
var show_potential_preview: bool = false

var header_status: Label
var tab_btns: Array = []
var mute_btn: Button
var content_container: Control
var ash_canvas: Control
var embers: Array = []
var city_map: CityView
var _shell_nodes: Array = []

var _screenshot_done: bool = false
var _frame_cnt: int = 0


func _ready() -> void:
	var direct_tab := GameState.cli_initial_tab >= 0
	if GameState.cli_initial_tab >= 0:
		current_tab = GameState.cli_initial_tab
		GameState.cli_initial_tab = -1
	# 5.44 hook QA: abre subpainel de Personagens p/ captura.
	match GameState.cli_char_view:
		"dialogo":
			active_dialogue = TownDB.get_dialogue_for(selected_char, GameState.get_affection(selected_char), GameState.get_rivalry(selected_char), GameState.cycle)
		"encontro":
			active_is_date = true
			active_dialogue = TownDB.get_date_scene_for(selected_char, GameState.get_affection(selected_char), GameState.get_rivalry(selected_char))
		"potencial":
			show_potential_preview = true
		"cartas":
			show_deck_preview = true
	GameState.cli_char_view = ""
	_init_embers()
	_build_shell()
	_build_city_map()
	_refresh_all()
	# A cidade abre no mapa; hooks de QA (town2..4) entram direto na aba.
	if not direct_tab:
		_open_city_map()
	if GameState.cli_interior != "":
		city_map.open_district(GameState.cli_interior)
		GameState.cli_interior = ""


func _init_embers() -> void:
	embers.clear()
	for _i in range(28):
		embers.append({
			"x": randf_range(0.0, 1280.0),
			"y": randf_range(0.0, 720.0),
			"vx": randf_range(-14.0, 18.0),
			"vy": randf_range(-26.0, -10.0),
			"r": randf_range(1.4, 3.2),
			"a": randf_range(0.25, 0.72),
			"cyan": randf() < 0.45
		})


func _process(delta: float) -> void:
	_frame_cnt += 1
	var red_motion := GameState.reduced_motion
	if not red_motion:
		for e in embers:
			e["x"] = fposmod(float(e["x"]) + float(e["vx"]) * delta, 1280.0)
			e["y"] = fposmod(float(e["y"]) + float(e["vy"]) * delta, 720.0)
		if ash_canvas != null:
			ash_canvas.queue_redraw()
	_select_pulse_t = maxf(0.0, _select_pulse_t - delta)
	var paused := city_map != null and city_map.visible
	if is_instance_valid(character_presentation):
		var target_focus := 1.0 if _select_pulse_t > 0.0 else (0.35 if not active_dialogue.is_empty() else 0.0)
		character_presentation.step(delta, target_focus, 0.0, paused)
		_portrait_states[selected_char] = {
			"breath_phase": character_presentation.breath_phase,
			"wind_time": character_presentation.wind_time,
			"blink_timer": character_presentation.blink_timer,
		}
	for sp in square_presentations:
		if is_instance_valid(sp):
			(sp as CharacterPresentation).step(delta, 0.25 if GameState.pair_event_done_this_cycle else 0.0, 0.0, paused)

	if GameState.cli_screenshot_target != "" and not _screenshot_done and _frame_cnt >= 90:
		_screenshot_done = true
		_capture_screenshot()


func _draw_embers() -> void:
	for e in embers:
		var col := Color(0.42, 0.86, 1.0, float(e["a"])) if bool(e["cyan"]) else Color(1.0, 0.65, 0.28, float(e["a"]))
		ash_canvas.draw_circle(Vector2(float(e["x"]), float(e["y"])), float(e["r"]), col)


func _capture_screenshot() -> void:
	var out := GameState.cli_screenshot_target
	GameState.cli_screenshot_target = ""
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	if img != null:
		img.save_png(out)
	await AudioManager.drain_for_qa()
	get_tree().quit()


func _build_shell() -> void:
	var bg := TextureRect.new()
	bg.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	# 5.39: shell das abas sobre a pintura atual de Vespa, nao o fundo antigo.
	bg.texture = ThemeUI.load_tex_safe("res://assets/city/02_city_master/city_vespera_clean.webp")
	add_child(bg)

	var shade := ColorRect.new()
	shade.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	shade.color = Color(0.030, 0.034, 0.052, 0.58)
	add_child(shade)

	ash_canvas = Control.new()
	ash_canvas.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	ash_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ash_canvas.draw.connect(_draw_embers)
	add_child(ash_canvas)

	var root_vb := VBoxContainer.new()
	root_vb.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	root_vb.offset_left = 16
	root_vb.offset_right = -16
	root_vb.offset_top = 12
	root_vb.offset_bottom = -12
	root_vb.add_theme_constant_override("separation", 10)
	add_child(root_vb)
	ThemeUI.apply_safe_area(root_vb)

	# === TOP BAR ===
	var top_panel := PanelContainer.new()
	# Barra do topo em vidro, fio neutro: mesma familia da barra do combate.
	top_panel.add_theme_stylebox_override("panel", ThemeUI.make_panel_style(
		UITokens.with_alpha(UITokens.PLANE_VOID, 0.72),
		UITokens.with_alpha(UITokens.TEXT_3, 0.30), 8, 1))
	root_vb.add_child(top_panel)

	var top_hb := HBoxContainer.new()
	top_hb.add_theme_constant_override("separation", 8)
	top_panel.add_child(top_hb)

	var left_info := VBoxContainer.new()
	left_info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_hb.add_child(left_info)

	var city_lbl := Label.new()
	city_lbl.text = "CIDADE-FAROL: VÉSPERA"
	city_lbl.add_theme_font_size_override("font_size", 18)
	city_lbl.add_theme_color_override("font_color", Color.WHITE)
	left_info.add_child(city_lbl)

	header_status = Label.new()
	header_status.clip_text = true
	header_status.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	header_status.add_theme_font_size_override("font_size", 12)
	header_status.add_theme_color_override("font_color", UITokens.TEXT_2)
	left_info.add_child(header_status)

	var tabs := ["1. Personagens", "2. Praça (Pares)", "3. Construir", "4. Expedição"]
	tab_btns.clear()
	for i in range(tabs.size()):
		var b := Button.new()
		b.custom_minimum_size = Vector2(142, 40)
		b.text = tabs[i]
		b.add_theme_font_size_override("font_size", 13)
		var idx := i
		b.pressed.connect(func():
			AudioManager.play("ui_click")
			_switch_tab(idx)
		)
		top_hb.add_child(b)
		tab_btns.append(b)

	var map_btn := Button.new()
	map_btn.custom_minimum_size = Vector2(72, 40)
	map_btn.text = "Mapa"
	ThemeUI.style_button(map_btn)
	map_btn.pressed.connect(func():
		AudioManager.play("ui_click")
		_open_city_map()
	)
	top_hb.add_child(map_btn)

	mute_btn = Button.new()
	mute_btn.custom_minimum_size = Vector2(58, 40)
	mute_btn.text = "MUDO" if AudioManager.muted else "SOM"
	ThemeUI.style_button(mute_btn, Color(0.085, 0.070, 0.056))
	mute_btn.pressed.connect(func():
		var m := AudioManager.toggle_mute()
		mute_btn.text = "MUDO" if m else "SOM"
	)
	top_hb.add_child(mute_btn)

	var menu_btn := Button.new()
	menu_btn.custom_minimum_size = Vector2(72, 40)
	menu_btn.text = "Menu"
	ThemeUI.style_button(menu_btn, Color(0.085, 0.070, 0.056))
	menu_btn.pressed.connect(func():
		AudioManager.play("ui_click")
		get_tree().change_scene_to_file("res://scenes/MainMenu.tscn")
	)
	top_hb.add_child(menu_btn)

	content_container = Control.new()
	content_container.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root_vb.add_child(content_container)


# ==============================================================================
# VÉSPERA INTERATIVA (5.21B) — mapa panorâmico em scripts/ui/city/.
# As funções reais continuam nas abas; a vista só apresenta e navega.
# ==============================================================================
func _build_city_map() -> void:
	# 5.22: a cidade é uma superfície dedicada em tela cheia; todo o
	# shell antigo (fundo, abas, Ressonadores, painéis) some enquanto
	# ela está aberta — nada aparece pelas laterais nem recebe clique.
	_shell_nodes = get_children()
	city_map = CityView.new()
	add_child(city_map)
	city_map.enter_tab.connect(func(tab: int, _district_id: String) -> void:
		_close_city_map()
		_switch_tab(tab))
	city_map.closed.connect(_close_city_map)


func _set_shell_visible(v: bool) -> void:
	for n in _shell_nodes:
		if is_instance_valid(n) and n is CanvasItem:
			(n as CanvasItem).visible = v
			if n is Control:
				(n as Control).mouse_filter = Control.MOUSE_FILTER_STOP \
					if v else Control.MOUSE_FILTER_IGNORE


func shell_hidden() -> bool:
	for n in _shell_nodes:
		if is_instance_valid(n) and n is CanvasItem and (n as CanvasItem).visible:
			return false
	return true


func _open_city_map() -> void:
	if city_map == null:
		return
	_refresh_city_map()
	_set_shell_visible(false)
	city_map.open_city()
	if GameState.cli_city_district != "":
		var did := GameState.cli_city_district
		GameState.cli_city_district = ""
		city_map.focus_district(did)
		city_map.open_district(did)


func _close_city_map() -> void:
	if city_map == null:
		return
	city_map.close_city()
	_set_shell_visible(true)


func _refresh_city_map() -> void:
	if city_map == null or not is_instance_valid(city_map):
		return
	var header := "Ciclo %d   •   ✦ %d Cinzas   •   Esperança do Farol %d%%   •   Presentes: %d" % [
		GameState.cycle, GameState.memory_ash, GameState.beacon_hope, _total_gift_count()]
	var status_map := {}
	for d in CityAssetRegistry.DISTRICTS:
		var key := String(d["id"])
		status_map[key] = {"text": _city_label_for(key), "alert": _city_alert(key)}
	city_map.refresh_status(header, status_map)


func _city_label_for(key: String) -> String:
	var lv := GameState.get_building_level(key)
	match key:
		"beacon_tower":
			return "Nv. %d  •  +%d PV Máx." % [lv, lv * 14]
		"ash_tavern":
			return "Nv. %d  •  Conversas e Encontros" % lv
		"memory_forge":
			return "Nv. %d  •  +%d ◈ iniciais" % [lv, lv * 20]
		"veil_garden":
			return "Nv. %d  •  Presentes do Ciclo" % lv
		"plaza_bonds":
			return "Pares, tensões e encontros"
		"city_walls":
			return "Esquadrão e expedições"
	return ""


func _city_alert(key: String) -> bool:
	match key:
		"ash_tavern":
			for cid in ["kaelen", "sera", "rinne", "vex"]:
				if not bool(GameState.talked_this_cycle.get(cid, false)):
					return true
		"veil_garden":
			return _total_gift_count() > 0
		"memory_forge", "beacon_tower":
			var lv := GameState.get_building_level(key)
			if lv < 3:
				var costs: Array = TownDB.BUILDINGS[key]["costs"]
				return GameState.memory_ash >= int(costs[lv])
		"plaza_bonds":
			return not GameState.pair_event_done_this_cycle
	return false



func _switch_tab(idx: int) -> void:
	reaction_mood = ""
	_last_portrait_char = ""
	_last_portrait_mood = ""
	current_tab = idx
	active_dialogue = {}
	active_is_date = false
	last_feedback = ""
	show_deck_preview = false
	show_potential_preview = false
	_refresh_all()


func _refresh_all() -> void:
	var date_txt := ""
	if GameState.date_blessing_char != "":
		date_txt = "  •  ♥ Encontro: %s" % TownDB.get_character(GameState.date_blessing_char).get("short", "")
	header_status.text = "Ciclo %d  •  ✦ Cinzas: %d  •  Esperança: %d%%  •  Vitórias: %d/%d  •  Presentes: %d%s" % [
		GameState.cycle, GameState.memory_ash, GameState.beacon_hope, GameState.runs_won, GameState.runs_completed, _total_gift_count(), date_txt
	]
	if current_tab == 3:
		# A bênção já aparece no resumo, inclusive ao trocar o trio.
		header_status.text = "Ciclo %d  •  ✦ Cinzas %d  •  Esperança %d%%  •  Vitórias %d/%d" % [
			GameState.cycle, GameState.memory_ash, GameState.beacon_hope, GameState.runs_won, GameState.runs_completed]
	header_status.tooltip_text = header_status.text
	_refresh_city_map()
	for i in range(tab_btns.size()):
		var b: Button = tab_btns[i]
		if i == current_tab:
			# Aba atual = alvo: e o unico lugar com ouro alem do CTA.
			ThemeUI.role_button(b, true)
		else:
			ThemeUI.style_button(b)

	character_presentation = null
	square_presentations.clear()
	for ch in content_container.get_children():
		ch.queue_free()

	match current_tab:
		0:
			_build_characters_tab()
		1:
			_build_square_tab()
		2:
			_build_buildings_tab()
		3:
			_build_squad_tab()


func _total_gift_count() -> int:
	var sum := 0
	for k in GameState.gifts.keys():
		sum += int(GameState.gifts[k])
	return sum


# ==============================================================================
# TAB 1: PERSONAGENS (DATE SIM, CONVERSAS, ENCONTRO NOTURNO, PRESENTES)
# ==============================================================================
func _character_mood() -> String:
	if show_deck_preview or show_potential_preview:
		return "determined"
	if not active_dialogue.is_empty():
		return String(active_dialogue.get("mood", "neutral"))
	if not reaction_mood.is_empty() and not last_feedback.is_empty():
		return reaction_mood
	return CharacterExpressions.resolve_town_rest_mood(selected_char)


func _build_characters_tab() -> void:
	var hb := HBoxContainer.new()
	hb.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	hb.add_theme_constant_override("separation", 14)
	content_container.add_child(hb)

	var list_panel := PanelContainer.new()
	list_panel.custom_minimum_size = Vector2(255, 0)
	list_panel.add_theme_stylebox_override("panel", ThemeUI.role_panel())
	hb.add_child(list_panel)

	var list_scroll := ScrollContainer.new()
	list_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	list_panel.add_child(list_scroll)

	var list_vb := VBoxContainer.new()
	list_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list_vb.add_theme_constant_override("separation", 10)
	list_scroll.add_child(list_vb)

	var lhdr := Label.new()
	lhdr.text = "RESSONADORES"
	lhdr.add_theme_font_size_override("font_size", 15)
	lhdr.add_theme_color_override("font_color", UITokens.TEXT_2)
	list_vb.add_child(lhdr)

	for cid in TownDB.CHAR_ORDER:
		var c := TownDB.get_character(String(cid))
		var aff := GameState.get_affection(String(cid))
		var riv := GameState.get_rivalry(String(cid))
		var btn := Button.new()
		btn.custom_minimum_size = Vector2(0, 108)
		btn.size_flags_vertical = Control.SIZE_EXPAND_FILL # 5.66: lista preenche a coluna
		var is_sel: bool = String(cid) == selected_char
		var accent: Color = c["accent"]
		ThemeUI.style_button(btn, Color(0.145, 0.105, 0.075) if is_sel else Color(0.068, 0.056, 0.046), ThemeUI.heraldic(accent) if is_sel else ThemeUI.COL_BORDER)
		var sel_id: String = String(cid)
		btn.pressed.connect(func():
			AudioManager.play("ui_click")
			if selected_char != sel_id:
				_last_portrait_char = ""
				_last_portrait_mood = ""
			_select_pulse_t = 0.55
			reaction_mood = ""
			selected_char = sel_id
			active_dialogue = {}
			active_is_date = false
			last_feedback = ""
			show_deck_preview = false
			show_potential_preview = false
			_refresh_all()
		)
		list_vb.add_child(btn)

		var row := HBoxContainer.new()
		row.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
		row.offset_left = 8
		row.offset_right = -8
		row.offset_top = 6
		row.offset_bottom = -6
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_theme_constant_override("separation", 10)
		btn.add_child(row)

		var thumb := TextureRect.new()
		thumb.custom_minimum_size = Vector2(66, 88)
		thumb.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		thumb.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		thumb.texture = ThemeUI.load_tex_safe(c["portrait"])
		thumb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(thumb)

		var info := VBoxContainer.new()
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(info)

		var nm := Label.new()
		nm.text = String(c["short"]) + (" ★" if GameState.date_blessing_char == sel_id else "")
		nm.add_theme_font_size_override("font_size", 16)
		nm.add_theme_color_override("font_color", ThemeUI.COL_GOLD if GameState.date_blessing_char == sel_id else Color.WHITE)
		nm.mouse_filter = Control.MOUSE_FILTER_IGNORE
		info.add_child(nm)

		var ttl := Label.new()
		ttl.text = c["title"]
		ttl.add_theme_font_size_override("font_size", 12)
		ttl.add_theme_color_override("font_color", accent.lightened(0.25))
		ttl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		info.add_child(ttl)

		var rel := Label.new()
		rel.text = "♥ %d   ⚡ %d" % [aff, riv]
		rel.add_theme_font_size_override("font_size", 13)
		rel.add_theme_color_override("font_color", ThemeUI.COL_TEXT)
		rel.mouse_filter = Control.MOUSE_FILTER_IGNORE
		info.add_child(rel)

		var flags_txt := ""
		if not bool(GameState.talked_this_cycle.get(sel_id, false)):
			flags_txt += "Conversar "
		if not GameState.dated_this_cycle and GameState.get_building_level("ash_tavern") > 0:
			flags_txt += "· Encontro "
		if not bool(GameState.gifted_this_cycle.get(sel_id, false)):
			flags_txt += "· Presente"
		if flags_txt != "":
			var fl := Label.new()
			fl.text = flags_txt # 5.43: sem prefixo p/ caber no card
			fl.autowrap_mode = TextServer.AUTOWRAP_OFF # 5.43: quebra cortava "Presente" no card
			fl.clip_text = true
			fl.add_theme_font_size_override("font_size", 11) # 5.83
			fl.add_theme_color_override("font_color", UITokens.TEXT_2)
			fl.mouse_filter = Control.MOUSE_FILTER_IGNORE
			info.add_child(fl)

	# Coluna Central: Retrato e Lore
	var ch := TownDB.get_character(selected_char)
	var center_panel := PanelContainer.new()
	center_panel.custom_minimum_size = Vector2(335, 0)
	center_panel.add_theme_stylebox_override("panel", ThemeUI.make_panel_style(ThemeUI.COL_PANEL, ThemeUI.heraldic(ch["accent"])))
	hb.add_child(center_panel)

	var cvb := VBoxContainer.new()
	cvb.add_theme_constant_override("separation", 8)
	center_panel.add_child(cvb)

	var port_frame := PanelContainer.new()
	port_frame.custom_minimum_size = Vector2(0, 345)
	port_frame.size_flags_vertical = Control.SIZE_EXPAND_FILL # 5.66: retrato cresce em janela alta, sem vazio morto
	port_frame.add_theme_stylebox_override("panel", ThemeUI.make_panel_style(Color(0.055, 0.044, 0.034), ThemeUI.heraldic(ch["accent"]), 4, 2))
	cvb.add_child(port_frame)

	var portrait := TextureRect.new()
	portrait.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	var mood := _character_mood()
	portrait.texture = ThemeUI.portrait_for(ch, mood)
	portrait.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	portrait.material = CharacterExpressions.portrait_material(selected_char, mood)
	portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
	portrait.set_meta("mood", mood)
	character_portrait = portrait
	port_frame.add_child(portrait)

	var pres := CharacterPresentation.new()
	port_frame.add_child(pres)
	pres.setup(selected_char, portrait, "portrait", maxi(0, TownDB.CHAR_ORDER.find(selected_char)))
	if _portrait_states.has(selected_char):
		var st: Dictionary = _portrait_states[selected_char]
		pres.breath_phase = float(st.get("breath_phase", pres.breath_phase))
		pres.wind_time = float(st.get("wind_time", pres.wind_time))
		pres.blink_timer = float(st.get("blink_timer", pres.blink_timer))
	if _last_portrait_char == selected_char and _last_portrait_mood != "" and _last_portrait_mood != mood:
		pres.set_mood(_last_portrait_mood, true)
		pres.set_mood(mood, false)
	else:
		pres.set_mood(mood, true)
	if _select_pulse_t > 0.0:
		pres.snap_focus(0.65)
	character_presentation = pres
	_last_portrait_char = selected_char
	_last_portrait_mood = mood

	var cname := Label.new()
	cname.text = ch["name"]
	cname.add_theme_font_size_override("font_size", 19)
	cname.add_theme_color_override("font_color", Color.WHITE)
	cvb.add_child(cname)

	var crole := Label.new()
	crole.text = "%s  •  %s" % [ch["title"], ch["role"]]
	crole.add_theme_font_size_override("font_size", 13)
	crole.add_theme_color_override("font_color", ch["accent"].lightened(0.25))
	cvb.add_child(crole)

	var bio := Label.new()
	bio.text = ch["bio"]
	bio.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	bio.add_theme_font_size_override("font_size", 13)
	bio.add_theme_color_override("font_color", ThemeUI.COL_MUTED)
	cvb.add_child(bio)

	var aff_val := GameState.get_affection(selected_char)
	var riv_val := GameState.get_rivalry(selected_char)
	var secret_lbl := Label.new()
	secret_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	secret_lbl.add_theme_font_size_override("font_size", 12)
	if aff_val >= 40 or riv_val >= 40:
		secret_lbl.text = "Segredo Revelado: " + String(ch["secret"])
		secret_lbl.add_theme_color_override("font_color", UITokens.TEXT)
	else:
		secret_lbl.text = "Segredo Sombrio: Alcance 40 de Afeição ou Inimizade para desbloquear."
		secret_lbl.add_theme_color_override("font_color", Color(0.5, 0.52, 0.6))
	cvb.add_child(secret_lbl)

	var likes_names: Array = []
	for gid in ch["likes"]:
		likes_names.append(TownDB.get_gift(String(gid)).get("name", gid))
	var hates_names: Array = []
	for gid in ch["hates"]:
		hates_names.append(TownDB.get_gift(String(gid)).get("name", gid))
	var pref_lbl := Label.new()
	pref_lbl.text = "Aprecia: %s  |  Detesta: %s" % [", ".join(likes_names), ", ".join(hates_names)]
	pref_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	pref_lbl.add_theme_font_size_override("font_size", 12)
	pref_lbl.add_theme_color_override("font_color", ThemeUI.COL_CYAN)
	cvb.add_child(pref_lbl)

	# Coluna Direita: Relacionamento, Conversa, Encontro (Date) e Presentes
	var right_panel := PanelContainer.new()
	right_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_panel.add_theme_stylebox_override("panel", ThemeUI.make_panel_style(ThemeUI.COL_PANEL, ThemeUI.COL_BORDER))
	hb.add_child(right_panel)
	# 5.50: marca dagua discreta do retrato atras de todo o painel direito
	# (dialogo/potencial/cartas sem vazio morto). PanelContainer ajusta os
	# dois filhos ao retangulo: wm atras, scroll na frente.
	var rwm := TextureRect.new()
	rwm.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	rwm.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	rwm.texture = ThemeUI.portrait_for(ch, _character_mood())
	rwm.modulate = Color(1, 1, 1, 0.07)
	rwm.mouse_filter = Control.MOUSE_FILTER_IGNORE
	right_panel.add_child(rwm)

	# Coluna direita rola em telas 20:9, onde a altura visivel e menor que 720.
	var rscroll := ScrollContainer.new()
	rscroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	rscroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right_panel.add_child(rscroll)

	var rvb := VBoxContainer.new()
	rvb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rvb.add_theme_constant_override("separation", 10)
	rscroll.add_child(rvb)

	var meters_hb := HBoxContainer.new()
	meters_hb.add_theme_constant_override("separation", 14)
	rvb.add_child(meters_hb)

	meters_hb.add_child(_make_meter_box("Afeição: %d/100 (%s)" % [aff_val, TownDB.get_affection_rank(aff_val)], aff_val, Color(0.86, 0.34, 0.56)))
	meters_hb.add_child(_make_meter_box("Inimizade: %d/100 (%s)" % [riv_val, TownDB.get_rivalry_rank(riv_val)], riv_val, Color(0.88, 0.36, 0.24)))

	var act_hb := HBoxContainer.new()
	act_hb.add_theme_constant_override("separation", 8)
	rvb.add_child(act_hb)

	var talked := bool(GameState.talked_this_cycle.get(selected_char, false))
	var btn_talk := Button.new()
	btn_talk.custom_minimum_size = Vector2(124, 40)
	btn_talk.text = "Conversar" if not talked else "Conversou"
	btn_talk.disabled = talked
	ThemeUI.style_button(btn_talk, Color(0.135, 0.180, 0.140), Color(0.62, 0.68, 0.48))
	btn_talk.pressed.connect(func():
		if bool(GameState.talked_this_cycle.get(selected_char, false)):
			return
		AudioManager.play("ui_click")
		show_deck_preview = false
		show_potential_preview = false
		last_feedback = ""
		active_is_date = false
		active_dialogue = TownDB.get_dialogue_for(selected_char, aff_val, riv_val, GameState.cycle)
		_refresh_all()
	)
	act_hb.add_child(btn_talk)

	var tavern_lvl := GameState.get_building_level("ash_tavern")
	var btn_date := Button.new()
	btn_date.custom_minimum_size = Vector2(132, 40)
	if tavern_lvl <= 0:
		btn_date.text = "Encontro"
		btn_date.disabled = true
	elif GameState.dated_this_cycle:
		btn_date.text = "Encontro feito"
		btn_date.disabled = true
	else:
		btn_date.text = "Encontro"
		btn_date.disabled = false
	ThemeUI.style_button(btn_date, Color(0.400, 0.130, 0.180), ThemeUI.COL_GOLD)
	btn_date.pressed.connect(func():
		if GameState.dated_this_cycle or GameState.get_building_level("ash_tavern") <= 0:
			return
		AudioManager.play("chime")
		show_deck_preview = false
		show_potential_preview = false
		last_feedback = ""
		active_is_date = true
		active_dialogue = TownDB.get_date_scene_for(selected_char, aff_val, riv_val)
		_refresh_all()
	)
	act_hb.add_child(btn_date)

	var btn_pot := Button.new()
	btn_pot.custom_minimum_size = Vector2(128, 40)
	btn_pot.text = "Potencial (%d/3)" % GameState.get_potential_level(selected_char)
	ThemeUI.style_button(btn_pot, Color(0.200, 0.135, 0.110) if show_potential_preview else Color(0.085, 0.070, 0.056), ThemeUI.COL_GOLD)
	btn_pot.pressed.connect(func():
		AudioManager.play("ui_click")
		show_potential_preview = not show_potential_preview
		show_deck_preview = false
		active_dialogue = {}
		_refresh_all()
	)
	act_hb.add_child(btn_pot)

	var btn_cards := Button.new()
	btn_cards.custom_minimum_size = Vector2(108, 40)
	btn_cards.text = "Ocultar" if show_deck_preview else "Cartas"
	ThemeUI.style_button(btn_cards, Color(0.135, 0.105, 0.078), ThemeUI.heraldic(ch["accent"]))
	btn_cards.pressed.connect(func():
		AudioManager.play("ui_click")
		show_deck_preview = not show_deck_preview
		show_potential_preview = false
		active_dialogue = {}
		_refresh_all()
	)
	act_hb.add_child(btn_cards)

	if not reaction_mood.is_empty() and last_feedback != "" and not show_deck_preview and not show_potential_preview:
		_build_reaction(rvb)
		return
	if last_feedback != "":
		var fb_box := PanelContainer.new()
		fb_box.add_theme_stylebox_override("panel", ThemeUI.make_panel_style(Color(0.075, 0.060, 0.046), ThemeUI.COL_GOLD, 4, 1))
		rvb.add_child(fb_box)
		var fb_lbl := Label.new()
		fb_lbl.text = last_feedback
		fb_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		fb_lbl.add_theme_font_size_override("font_size", 14)
		fb_lbl.add_theme_color_override("font_color", Color.WHITE)
		fb_box.add_child(fb_lbl)

	if show_potential_preview:
		_build_potential_preview(rvb, selected_char)
	elif show_deck_preview:
		_build_char_deck_preview(rvb, selected_char)
	elif not active_dialogue.is_empty():
		_build_dialogue_box(rvb)
	else:
		_build_gift_section(rvb)


func _relation_changes(old_aff: int, old_riv: int) -> String:
	var aff := GameState.get_affection(selected_char) - old_aff
	var riv := GameState.get_rivalry(selected_char) - old_riv
	var changes := PackedStringArray()
	if aff != 0:
		changes.append("Afeição %+d" % aff)
	if riv != 0:
		changes.append("Inimizade %+d" % riv)
	return "   •   ".join(changes)


func _build_reaction(parent: Control) -> void:
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", ThemeUI.role_panel(UITokens.PLANE_CARD))
	parent.add_child(panel)
	var stack := VBoxContainer.new()
	stack.add_theme_constant_override("separation", 15)
	panel.add_child(stack)
	var speaker := Label.new()
	var ch := TownDB.get_character(selected_char)
	speaker.text = ch["name"]
	ThemeUI.apply_title_face(speaker, 18)
	speaker.add_theme_color_override("font_color", ch["accent"].lightened(0.45))
	stack.add_child(speaker)
	var reply := Label.new()
	reply.text = last_feedback
	reply.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	reply.add_theme_font_size_override("font_size", 19)
	reply.add_theme_color_override("font_color", UITokens.TEXT)
	stack.add_child(reply)
	var done := Button.new()
	done.text = "Continuar"
	done.custom_minimum_size.y = 48
	ThemeUI.role_button(done, true)
	done.pressed.connect(func():
		last_feedback = ""
		reaction_mood = ""
		_refresh_all())
	stack.add_child(done)


func _make_meter_box(title_txt: String, val: int, bar_col: Color) -> Control:
	var vb := VBoxContainer.new()
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.add_theme_constant_override("separation", 4)
	var lbl := Label.new()
	lbl.text = title_txt
	lbl.add_theme_font_size_override("font_size", 13)
	lbl.add_theme_color_override("font_color", Color.WHITE)
	vb.add_child(lbl)

	var pb := ProgressBar.new()
	pb.custom_minimum_size = Vector2(0, 15)
	pb.max_value = 100
	pb.value = val
	pb.show_percentage = false
	var fill := StyleBoxFlat.new()
	fill.bg_color = bar_col
	fill.set_corner_radius_all(4)
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(0.060, 0.048, 0.038)
	bg.set_corner_radius_all(4)
	pb.add_theme_stylebox_override("fill", fill)
	pb.add_theme_stylebox_override("background", bg)
	vb.add_child(pb)
	return vb


func _build_dialogue_box(parent_vb: VBoxContainer) -> void:
	var border_c := ThemeUI.COL_GOLD if active_is_date else ThemeUI.COL_CYAN
	var dpanel := PanelContainer.new()
	dpanel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	dpanel.add_theme_stylebox_override("panel", ThemeUI.make_panel_style(ThemeUI.COL_PANEL_DARK, border_c, 8, 2))
	parent_vb.add_child(dpanel)

	var dvb := VBoxContainer.new()
	dvb.add_theme_constant_override("separation", 10)
	dpanel.add_child(dvb)

	if active_dialogue.has("title"):
		var t := Label.new()
		t.text = "★ " + String(active_dialogue["title"])
		t.add_theme_font_size_override("font_size", 16)
		t.add_theme_color_override("font_color", ThemeUI.COL_GOLD)
		dvb.add_child(t)

	var prompt := Label.new()
	prompt.text = String(active_dialogue.get("prompt", ""))
	prompt.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	prompt.custom_minimum_size = Vector2(0, 46) # 5.49 holder nao colapsa o prompt
	prompt.add_theme_font_size_override("font_size", 14)
	prompt.add_theme_color_override("font_color", Color.WHITE)
	dvb.add_child(prompt)

	var choices: Array = active_dialogue.get("choices", [])
	for c in choices:
		var btn := Button.new()
		btn.custom_minimum_size = Vector2(0, 56) # 5.35 escolhas legiveis
		btn.text = String(c["label"])
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		btn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		ThemeUI.style_button(btn, Color(0.150, 0.108, 0.098) if active_is_date else Color(0.095, 0.080, 0.064), border_c)
		var choice_data: Dictionary = c
		btn.pressed.connect(func():
			if active_dialogue.is_empty():
				return
			AudioManager.play("chime")
			var old_aff := GameState.get_affection(selected_char)
			var old_riv := GameState.get_rivalry(selected_char)
			var bonus_msg := ""
			var was_date := active_is_date
			var blessing_before := GameState.date_blessing_char
			if active_is_date:
				GameState.dated_this_cycle = true
				GameState.date_blessing_char = selected_char
				var bonus_val := GameState.date_bonus()
				bonus_msg = "\nBênção do Encontro • +%d de dano e escudo nas cartas de %s e +1 carta no primeiro turno da próxima expedição." % [bonus_val, TownDB.get_character(selected_char)["short"]]
			else:
				GameState.talked_this_cycle[selected_char] = true
			if not GameState.modify_relation(selected_char, int(choice_data["aff"]), int(choice_data["riv"])):
				# 5.93.1 (D04): sem gravar, a acao do ciclo nao e consumida.
				if was_date:
					GameState.dated_this_cycle = false
					GameState.date_blessing_char = blessing_before
				else:
					GameState.talked_this_cycle.erase(selected_char)
				last_feedback = "⚠ " + GameState.save_error
				active_dialogue = {}
				active_is_date = false
				_refresh_all()
				return
			reaction_mood = String(choice_data.get("mood", ""))
			if old_aff < 40 and old_riv < 40 and (GameState.get_affection(selected_char) >= 40 or GameState.get_rivalry(selected_char) >= 40):
				if reaction_mood.is_empty() or reaction_mood == "neutral":
					reaction_mood = "surprised"
			last_feedback = ("%s\n\n%s%s" % [choice_data.reply, _relation_changes(old_aff, old_riv), bonus_msg]).strip_edges()
			active_dialogue = {}
			active_is_date = false
			_refresh_all()
		)
		dvb.add_child(btn)


func _build_char_deck_preview(parent_vb: VBoxContainer, cid: String) -> void:
	# 5.44: ScrollContainer colapsava a largura do filho (painel vazio na
	# captura); baralho inicial cabe sem rolagem, VBox direto.
	var vb := VBoxContainer.new()
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vb.add_theme_constant_override("separation", 8)
	parent_vb.add_child(vb)

	var hdr := Label.new()
	hdr.text = "CARTAS INICIAIS NO BARALHO UNIFICADO:"
	hdr.add_theme_font_size_override("font_size", 14)
	hdr.add_theme_color_override("font_color", ThemeUI.COL_GOLD)
	vb.add_child(hdr)

	for card in CardDB.get_starter_deck_for(cid):
		var row := PanelContainer.new()
		row.add_theme_stylebox_override("panel", ThemeUI.make_panel_style(ThemeUI.COL_PANEL_DARK, ThemeUI.COL_BORDER, 6, 1))
		vb.add_child(row)
		var c_lbl := Label.new()
		c_lbl.text = "[%d PA]  %s — %s" % [int(card["cost"]), String(card["name"]), String(card["desc"])]
		c_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		c_lbl.add_theme_font_size_override("font_size", 13)
		row.add_child(c_lbl)


func _build_potential_preview(parent_vb: VBoxContainer, cid: String) -> void:
	var ch := TownDB.get_character(cid)
	var ego: Dictionary = ch.get("ego_skill", {})
	var pots: Array = ch.get("potentials", [])
	var cur_lvl := GameState.get_potential_level(cid)

	var box := PanelContainer.new()
	box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_theme_stylebox_override("panel", ThemeUI.make_panel_style(ThemeUI.COL_PANEL_DARK, ThemeUI.COL_CYAN, 8, 1))
	parent_vb.add_child(box)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)
	box.add_child(vb)

	# Ego Skill Showcase
	var ego_card := PanelContainer.new()
	ego_card.add_theme_stylebox_override("panel", ThemeUI.make_panel_style(Color(0.130, 0.075, 0.070), ThemeUI.COL_GOLD, 4, 2))
	vb.add_child(ego_card)
	var evb := VBoxContainer.new()
	ego_card.add_child(evb)
	var eff_ep := maxi(1, int(ego.get("cost_ep", 5)) - (1 if cur_lvl >= 2 else 0))
	var et := Label.new()
	et.text = "♛ SUPREMA: %s  [%d EP]" % [String(ego.get("name", "")), eff_ep]
	et.add_theme_font_size_override("font_size", 14)
	et.add_theme_color_override("font_color", ThemeUI.COL_GOLD)
	evb.add_child(et)
	var ed := Label.new()
	ed.text = String(ego.get("desc", ""))
	ed.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	ed.add_theme_font_size_override("font_size", 12)
	ed.add_theme_color_override("font_color", ThemeUI.COL_TEXT)
	evb.add_child(ed)

	var phdr := Label.new()
	phdr.text = "ÁRVORE DE POTENCIAL  (Cinzas disponíveis: %d ✦)" % GameState.memory_ash
	phdr.add_theme_font_size_override("font_size", 14)
	phdr.add_theme_color_override("font_color", ThemeUI.COL_GOLD) # 5.52 cabecalho dourado
	vb.add_child(phdr)

	for i in range(pots.size()):
		var p: Dictionary = pots[i]
		var unlocked := i < cur_lvl
		var next_up := i == cur_lvl
		var cost := int(p["cost"])
		var pbtn := Button.new()
		pbtn.custom_minimum_size = Vector2(0, 56)
		pbtn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		pbtn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		pbtn.disabled = not next_up or GameState.memory_ash < cost
		var status_tag := "[DESBLOQUEADO]" if unlocked else ("[%d ✦ — DESBLOQUEAR]" % cost if next_up else "[BLOQUEADO]")
		pbtn.text = "Nó %d: %s  %s\n%s" % [i + 1, String(p["name"]), status_tag, String(p["desc"])]
		var bcol := Color(0.135, 0.190, 0.135) if unlocked else (Color(0.170, 0.135, 0.100) if next_up else Color(0.070, 0.058, 0.048))
		var brd := Color(0.40, 0.92, 0.68) if unlocked else (ThemeUI.COL_GOLD if next_up else ThemeUI.COL_BORDER)
		ThemeUI.style_button(pbtn, bcol, brd)
		var expected_lvl := cur_lvl
		pbtn.pressed.connect(func():
			pbtn.disabled = true
			if GameState.unlock_next_potential(cid, expected_lvl):
				AudioManager.play("ego_ult")
				reaction_mood = "determined"
				last_feedback = "Potencial Desperto: %s (%s)!" % [String(p["name"]), ch["short"]]
			else:
				last_feedback = ("⚠ " + GameState.save_error) if GameState.save_error != "" else "Potencial já desbloqueado ou Cinzas insuficientes."
			_refresh_all()
		)
		vb.add_child(pbtn)


func _build_gift_section(parent_vb: VBoxContainer) -> void:
	var gifted := bool(GameState.gifted_this_cycle.get(selected_char, false))
	var gbox := PanelContainer.new()
	gbox.size_flags_vertical = Control.SIZE_EXPAND_FILL
	gbox.add_theme_stylebox_override("panel", ThemeUI.make_panel_style(ThemeUI.COL_PANEL_DARK, ThemeUI.COL_BORDER, 8, 1))
	parent_vb.add_child(gbox)

	var gvb := VBoxContainer.new()
	gvb.add_theme_constant_override("separation", 8)
	gbox.add_child(gvb)

	var ghdr := Label.new()
	ghdr.text = "SISTEMA DE PRESENTES" + ("  (Já presenteado neste ciclo)" if gifted else "  (Escolha 1 presente da mochila)")
	ghdr.add_theme_font_size_override("font_size", 14)
	ghdr.add_theme_color_override("font_color", ThemeUI.COL_GOLD if not gifted else ThemeUI.COL_MUTED)
	gvb.add_child(ghdr)

	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 8)
	gvb.add_child(list)

	if GameState.gifts.is_empty():
		var empty := Label.new()
		empty.text = "Mochila vazia. Vença combates, construa o Jardim do Véu ou compre presentes no Mercador dentro da Espiral."
		empty.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		empty.add_theme_color_override("font_color", ThemeUI.COL_MUTED)
		list.add_child(empty)
		return

	for gid in GameState.gifts.keys():
		var qty: int = int(GameState.gifts[gid])
		var g := TownDB.get_gift(String(gid))
		if g.is_empty():
			continue
		var btn := Button.new()
		btn.custom_minimum_size = Vector2(0, 58)
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.disabled = gifted
		ThemeUI.style_button(btn, Color(0.100, 0.082, 0.062), ThemeUI.COL_BORDER)

		var gvb_inner := VBoxContainer.new()
		gvb_inner.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
		gvb_inner.offset_left = 10
		gvb_inner.offset_right = -10
		gvb_inner.offset_top = 5
		gvb_inner.offset_bottom = -5
		gvb_inner.mouse_filter = Control.MOUSE_FILTER_IGNORE
		gvb_inner.add_theme_constant_override("separation", 2)
		btn.add_child(gvb_inner)

		var gt := Label.new()
		gt.text = "%s (x%d)  [%s]" % [g["name"], qty, g["rarity"]]
		gt.add_theme_font_size_override("font_size", 14)
		gt.add_theme_color_override("font_color", ThemeUI.COL_GOLD if not gifted else ThemeUI.COL_MUTED)
		gt.mouse_filter = Control.MOUSE_FILTER_IGNORE
		gvb_inner.add_child(gt)

		var gd := Label.new()
		gd.text = String(g["desc"])
		gd.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		gd.add_theme_font_size_override("font_size", 12)
		gd.add_theme_color_override("font_color", ThemeUI.COL_MUTED)
		gd.mouse_filter = Control.MOUSE_FILTER_IGNORE
		gvb_inner.add_child(gd)

		var gift_id := String(gid)
		btn.set_meta("gift_id", gift_id)
		btn.pressed.connect(func():
			var gifts_before := GameState.gifts.duplicate(true)
			if not GameState.gifted_this_cycle.get(selected_char, false) and GameState.consume_gift(gift_id):
				var react := TownDB.get_gift_reaction(selected_char, gift_id)
				AudioManager.play("stress" if react["tier"] == "hated" else "chime")
				var old_aff := GameState.get_affection(selected_char)
				var old_riv := GameState.get_rivalry(selected_char)
				GameState.gifted_this_cycle[selected_char] = true
				# modify_relation grava também o inventário e o uso desta ação.
				if not GameState.modify_relation(selected_char, int(react["aff"]), int(react["riv"])):
					# 5.93.1 (D04): presente e acao voltam se nao gravou.
					GameState.gifts = gifts_before
					GameState.gifted_this_cycle.erase(selected_char)
					last_feedback = "⚠ " + GameState.save_error
					_refresh_all()
					return
				reaction_mood = String(react.get("mood", ""))
				if old_aff < 40 and old_riv < 40 and (GameState.get_affection(selected_char) >= 40 or GameState.get_rivalry(selected_char) >= 40):
					if reaction_mood.is_empty() or reaction_mood == "neutral":
						reaction_mood = "surprised"
				last_feedback = String(react["text"])
				if not reaction_mood.is_empty():
					last_feedback = (last_feedback + "\n\n" + _relation_changes(old_aff, old_riv)).strip_edges()
				_refresh_all()
		)
		list.add_child(btn)


# ==============================================================================
# TAB 2: PRACA DA CIDADE (CENAS ENTRE PARES E MATRIZ DE VINCULOS)
# ==============================================================================
func _build_square_tab() -> void:
	var hb := HBoxContainer.new()
	hb.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	hb.add_theme_constant_override("separation", 14)
	content_container.add_child(hb)

	var scene_panel := PanelContainer.new()
	scene_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scene_panel.add_theme_stylebox_override("panel", ThemeUI.make_panel_style(Color(ThemeUI.COL_PANEL, 0.90), ThemeUI.COL_ACCENT)) # 5.35 pintura respira
	hb.add_child(scene_panel)

	var svb := VBoxContainer.new()
	svb.add_theme_constant_override("separation", 10)
	scene_panel.add_child(svb)

	var ev := GameState.get_active_pair_event()
	var ca := TownDB.get_character(String(ev["char_a"]))
	var cb := TownDB.get_character(String(ev["char_b"]))

	var stitle := Label.new()
	stitle.text = "EVENTO NA PRAÇA (CICLO %d): %s" % [GameState.cycle, String(ev["title"]).to_upper()]
	stitle.add_theme_font_size_override("font_size", 18)
	stitle.add_theme_color_override("font_color", ThemeUI.COL_GOLD)
	svb.add_child(stitle)

	var portraits_hb := HBoxContainer.new()
	portraits_hb.add_theme_constant_override("separation", 18)
	portraits_hb.alignment = BoxContainer.ALIGNMENT_CENTER
	svb.add_child(portraits_hb)

	if not GameState.pair_event_done_this_cycle:
		_pair_reaction_moods.clear()
	var pair_bond := GameState.get_pair_bond(String(ca["id"]), String(cb["id"]))
	for c_info in [ca, cb]:
		var p_cid := String(c_info["id"])
		var pmood := String(_pair_reaction_moods.get(p_cid, ""))
		if pmood == "":
			if pair_bond <= -15:
				pmood = "angry"
			elif pair_bond >= 25:
				pmood = "happy"
			else:
				pmood = CharacterExpressions.resolve_town_rest_mood(p_cid)
		var pcard := PanelContainer.new()
		pcard.custom_minimum_size = Vector2(196, 236) # 5.35 presenca na praca
		pcard.add_theme_stylebox_override("panel", ThemeUI.make_panel_style(Color(0.055, 0.044, 0.034), ThemeUI.heraldic(c_info["accent"]), 4, 2))
		var pvb535 := VBoxContainer.new()
		pvb535.add_theme_constant_override("separation", 4)
		portraits_hb.add_child(pvb535)
		pvb535.add_child(pcard)
		var tex := TextureRect.new()
		tex.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
		tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		tex.texture = ThemeUI.portrait_for(c_info, pmood)
		tex.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		tex.material = CharacterExpressions.portrait_material(p_cid, pmood)
		tex.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tex.set_meta("mood", pmood)
		pcard.add_child(tex)
		var sp := CharacterPresentation.new()
		sp.signature_alpha = 0.65
		pcard.add_child(sp)
		sp.setup(p_cid, tex, "portrait", maxi(0, TownDB.CHAR_ORDER.find(p_cid)))
		sp.set_mood(pmood, true)
		square_presentations.append(sp)
		var pname535 := Label.new()
		pname535.text = String(c_info.get("short", p_cid)).to_upper()
		pname535.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		pname535.add_theme_font_size_override("font_size", 15)
		pname535.add_theme_color_override("font_color", ThemeUI.COL_GOLD)
		pname535.mouse_filter = Control.MOUSE_FILTER_IGNORE
		pvb535.add_child(pname535)

	var scene_desc := Label.new()
	scene_desc.text = String(ev["scene"])
	scene_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	scene_desc.add_theme_font_size_override("font_size", 15)
	scene_desc.add_theme_color_override("font_color", ThemeUI.COL_MUTED)
	svb.add_child(scene_desc)

	var lines_box := PanelContainer.new()
	lines_box.add_theme_stylebox_override("panel", ThemeUI.make_panel_style(ThemeUI.COL_PANEL_DARK, ThemeUI.COL_BORDER, 6, 1))
	svb.add_child(lines_box)
	var lines_lbl := Label.new()
	lines_lbl.text = String(ev["lines"])
	lines_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lines_lbl.add_theme_font_size_override("font_size", 15)
	lines_lbl.add_theme_color_override("font_color", Color.WHITE)
	lines_box.add_child(lines_lbl)

	if GameState.pair_event_done_this_cycle:
		var done_lbl := Label.new()
		done_lbl.text = last_feedback if last_feedback != "" else "Você já interveio na cena deste ciclo. Encerre uma incursão (vitória, derrota ou recuo após concluir uma sala) para avançar o ciclo."
		done_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		done_lbl.add_theme_font_size_override("font_size", 15)
		done_lbl.add_theme_color_override("font_color", ThemeUI.COL_GOLD) # 5.52 cabecalho dourado
		svb.add_child(done_lbl)
	else:
		var choices: Array = ev["choices"]
		for ch_opt in choices:
			var btn := Button.new()
			btn.custom_minimum_size = Vector2(0, 46)
			btn.text = String(ch_opt["label"])
			btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
			btn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			ThemeUI.style_button(btn, Color(0.100, 0.082, 0.062), ThemeUI.COL_BORDER)
			var cdata: Dictionary = ch_opt
			btn.pressed.connect(func():
				AudioManager.play("chime")
				var bond_before := GameState.get_pair_bond(String(ca["id"]), String(cb["id"]))
				if not GameState.resolve_pair_choice(cdata):
					if GameState.save_error != "":
						last_feedback = "⚠ " + GameState.save_error
						_refresh_all()
					return
				var b_delta := GameState.get_pair_bond(String(ca["id"]), String(cb["id"])) - bond_before
				var pair_mood := "happy" if b_delta > 0 else ("angry" if b_delta < 0 else "determined")
				_pair_reaction_moods[String(ca["id"])] = pair_mood
				_pair_reaction_moods[String(cb["id"])] = pair_mood
				last_feedback = "%s  (Vínculo entre %s e %s: %+d)" % [String(cdata["result"]), ca["short"], cb["short"], b_delta]
				_refresh_all()
			)
			svb.add_child(btn)

	var matrix_panel := PanelContainer.new()
	matrix_panel.custom_minimum_size = Vector2(390, 0)
	matrix_panel.add_theme_stylebox_override("panel", ThemeUI.make_panel_style(Color(ThemeUI.COL_PANEL, 0.90), ThemeUI.COL_BORDER)) # 5.35
	hb.add_child(matrix_panel)

	var mvb := VBoxContainer.new()
	mvb.add_theme_constant_override("separation", 10)
	matrix_panel.add_child(mvb)

	var mhdr := Label.new()
	mhdr.text = "VÍNCULOS ENTRE O ELENCO"
	mhdr.add_theme_font_size_override("font_size", 16)
	mhdr.add_theme_color_override("font_color", ThemeUI.COL_GOLD) # 5.52 cabecalho dourado
	mvb.add_child(mhdr)

	var msub := Label.new()
	msub.text = "Some os três vínculos do trio.\n+20 ou mais • Harmonia concede 8 de escudo.\n−20 ou menos, ou uma dupla em −25 ou menos • Tensão dá +2 de dano e pode gerar Estresse.\nMelhor dupla em +35 ou mais • Carta de sinergia."
	msub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	msub.add_theme_font_size_override("font_size", 14)
	msub.add_theme_color_override("font_color", ThemeUI.COL_MUTED)
	mvb.add_child(msub)

	for i in range(TownDB.CHAR_ORDER.size()):
		for j in range(i + 1, TownDB.CHAR_ORDER.size()):
			var a: String = String(TownDB.CHAR_ORDER[i])
			var b: String = String(TownDB.CHAR_ORDER[j])
			var val := GameState.get_pair_bond(a, b)
			var card := PanelContainer.new()
			var col := Color(0.28, 0.80, 0.62) if val >= 30 else (Color(0.88, 0.34, 0.34) if val <= -30 else ThemeUI.COL_BORDER)
			card.add_theme_stylebox_override("panel", ThemeUI.make_panel_style(ThemeUI.COL_PANEL_DARK, col, 6, 1))
			mvb.add_child(card)
			var chb := HBoxContainer.new()
			card.add_child(chb)
			var nlbl := Label.new()
			nlbl.text = "%s  ↔  %s" % [TownDB.get_character(a)["short"], TownDB.get_character(b)["short"]]
			nlbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			nlbl.add_theme_font_size_override("font_size", 14)
			chb.add_child(nlbl)
			var vlbl := Label.new()
			vlbl.text = "%+d  (%s)" % [val, TownDB.get_pair_bond_label(val)]
			vlbl.add_theme_font_size_override("font_size", 13)
			var value_color := col.lightened(0.38) if abs(val) >= 30 else UITokens.TEXT
			vlbl.add_theme_color_override("font_color", value_color)
			chb.add_child(vlbl)


# ==============================================================================
# TAB 3: CONSTRUIR E EVOLUIR DISTRITOS DE VÉSPERA
# ==============================================================================
func _build_buildings_tab() -> void:
	var panel := PanelContainer.new()
	panel.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	panel.add_theme_stylebox_override("panel", ThemeUI.make_panel_style(Color(ThemeUI.COL_PANEL, 0.92), ThemeUI.COL_GOLD)) # 5.36
	content_container.add_child(panel)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 12)
	panel.add_child(vb)

	var top_hb := HBoxContainer.new()
	vb.add_child(top_hb)

	var hdr := Label.new()
	hdr.text = "RECONSTRUÇÃO DA CIDADE-FAROL (VÉSPERA)"
	hdr.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ThemeUI.apply_title_face(hdr, 20)
	top_hb.add_child(hdr)

	var ash_lbl := Label.new()
	ash_lbl.text = "✦ Cinzas de Memória Disponíveis: %d" % GameState.memory_ash
	ash_lbl.add_theme_font_size_override("font_size", 16)
	ash_lbl.add_theme_color_override("font_color", ThemeUI.COL_GOLD) # 5.52 cabecalho dourado
	top_hb.add_child(ash_lbl)

	var sub := Label.new()
	sub.text = "Invista as Cinzas de Memória coletadas nas incursões para erguer novos espaços de convivência, encontros românticos e suporte tático."
	sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	sub.add_theme_font_size_override("font_size", 13)
	sub.add_theme_color_override("font_color", ThemeUI.COL_MUTED)
	vb.add_child(sub)

	if last_feedback != "":
		var fb := Label.new()
		fb.text = last_feedback
		fb.add_theme_font_size_override("font_size", 14)
		fb.add_theme_color_override("font_color", Color(0.45, 0.94, 0.68))
		vb.add_child(fb)

	# Em 20:9 a grade de construcoes nao cabe na altura; o painel rola.
	# Em telas altas o modo e desligado e o grid estica para preencher o painel.
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	vb.add_child(scroll)

	var grid := GridContainer.new()
	grid.columns = 2
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 14)
	grid.add_theme_constant_override("v_separation", 14)
	scroll.add_child(grid)
	scroll.resized.connect(_fit_building_scroll.bind(scroll, grid))
	call_deferred("_fit_building_scroll", scroll, grid)

	for bid in TownDB.BUILDING_ORDER:
		var b_id: String = String(bid)
		var b: Dictionary = TownDB.BUILDINGS[b_id]
		var lvl := GameState.get_building_level(b_id)
		var max_lvl := int(b["max_level"])
		var cost := GameState.get_building_upgrade_cost(b_id)

		var bcard := PanelContainer.new()
		bcard.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		bcard.size_flags_vertical = Control.SIZE_EXPAND_FILL
		var border_c := ThemeUI.COL_GOLD if lvl > 0 else ThemeUI.COL_BORDER
		bcard.add_theme_stylebox_override("panel", ThemeUI.make_panel_style(Color(ThemeUI.COL_PANEL_DARK, 0.88), border_c, 8, 2)) # 5.36
		grid.add_child(bcard)

		var cvb := VBoxContainer.new()
		cvb.add_theme_constant_override("separation", 8)
		bcard.add_child(cvb)

		var thb := HBoxContainer.new()
		cvb.add_child(thb)

		var bicon536 := TextureRect.new()
		bicon536.custom_minimum_size = Vector2(44, 44)
		bicon536.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		bicon536.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		bicon536.texture = ThemeUI.load_tex_safe("res://assets/city/09_ui/icon_%s.png" % b_id)
		bicon536.mouse_filter = Control.MOUSE_FILTER_IGNORE
		thb.add_child(bicon536)

		var nlbl := Label.new()
		nlbl.text = String(b["name"]) # 5.36 icone desenhado no lugar do emoji
		nlbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		nlbl.add_theme_font_size_override("font_size", 18)
		nlbl.add_theme_color_override("font_color", Color.WHITE)
		thb.add_child(nlbl)

		var llbl := Label.new()
		llbl.text = "\u25cf".repeat(lvl) + "\u25cb".repeat(max_lvl - lvl) + "  " + "Nível %d / %d" % [lvl, max_lvl]
		llbl.add_theme_font_size_override("font_size", 15)
		llbl.add_theme_color_override("font_color", ThemeUI.COL_GOLD if lvl > 0 else ThemeUI.COL_MUTED)
		thb.add_child(llbl)

		var dlbl := Label.new()
		dlbl.text = String(b["desc"])
		dlbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		dlbl.size_flags_vertical = Control.SIZE_EXPAND_FILL
		dlbl.add_theme_font_size_override("font_size", 13)
		dlbl.add_theme_color_override("font_color", ThemeUI.COL_MUTED)
		cvb.add_child(dlbl)

		var ubtn := Button.new()
		ubtn.custom_minimum_size = Vector2(0, 44)
		if cost < 0:
			ubtn.text = "Nível Máximo Alcançado"
			ubtn.disabled = true
		else:
			ubtn.text = ("Construir" if lvl == 0 else "Aprimorar para Nível %d" % (lvl + 1)) + "  (%d ✦ Cinzas)" % cost
			ubtn.disabled = GameState.memory_ash < cost
		ThemeUI.role_button(ubtn, true) # 5.33: primario dourado, sem azul generico
		var expected_blvl := lvl
		ubtn.pressed.connect(func():
			ubtn.disabled = true
			if GameState.upgrade_building(b_id, expected_blvl):
				AudioManager.play("victory")
				last_feedback = "%s evoluiu para o Nível %d!" % [b["name"], GameState.get_building_level(b_id)]
			else:
				last_feedback = ("⚠ " + GameState.save_error) if GameState.save_error != "" else "Cinzas insuficientes para evoluir %s." % String(b["name"])
			_refresh_all()
		)
		cvb.add_child(ubtn)

	# Rodape de estado: as 4 construcoes em 2 colunas deixam ~150 px mortos
	# abaixo do grid em 20:9; o painel usa esse espaco para resumir os bonus.
	var status_panel := PanelContainer.new()
	status_panel.custom_minimum_size = Vector2(0, 118)
	status_panel.add_theme_stylebox_override("panel", ThemeUI.make_panel_style(ThemeUI.COL_PANEL_DARK, ThemeUI.COL_BORDER, 8, 1))
	vb.add_child(status_panel)

	var status_hb := HBoxContainer.new()
	status_hb.add_theme_constant_override("separation", 18)
	status_panel.add_child(status_hb)

	var tavern := GameState.get_building_level("ash_tavern")
	var tower := GameState.get_building_level("beacon_tower")
	var forge := GameState.get_building_level("memory_forge")
	var garden := GameState.get_building_level("veil_garden")

	status_hb.add_child(_make_city_status_col("BÔNUS ATIVOS",
		"Dano/Escudo do Encontro: %s\nPV Máx. do esquadrão: +%d\nEstilhaços iniciais: %d  (%d cartas aprimoradas)\nEstresse sofrido: -%d%%  •  Presentes ao avançar o ciclo: %d" % [
			("+" + str(2 + tavern)) if tavern > 0 else "—", tower * 14, 65 + forge * 20, forge, garden * 8, 1 if garden > 0 else 0
		]))

	var cheapest_id := ""
	var cheapest_cost := -1
	for bid2 in TownDB.BUILDING_ORDER:
		var c2 := GameState.get_building_upgrade_cost(String(bid2))
		if c2 >= 0 and (cheapest_cost < 0 or c2 < cheapest_cost):
			cheapest_cost = c2
			cheapest_id = String(bid2)
	var next_txt := "Todas as construções já estão no nível máximo."
	if cheapest_id != "":
		next_txt = "%s — %d ✦\nFaltam %d Cinzas de Memória." % [
			TownDB.BUILDINGS[cheapest_id]["name"], cheapest_cost, maxi(0, cheapest_cost - GameState.memory_ash)
		]
	status_hb.add_child(_make_city_status_col("PRÓXIMO INVESTIMENTO", next_txt))

	status_hb.add_child(_make_city_status_col("FAROL DA ESPERANÇA",
		"Esperança atual: %d%%\nVitórias: %d/%d  •  Ciclo %d\nEvoluir a Torre do Farol soma +8 pontos de Esperança (máx. 100)." % [
			GameState.beacon_hope, GameState.runs_won, GameState.runs_completed, GameState.cycle
		]))


# Liga a rolagem so quando o conteudo nao cabe; caso contrario o grid estica
# para preencher a altura livre do painel (20:9 vs 16:9).
func _fit_building_scroll(scroll: ScrollContainer, grid: GridContainer) -> void:
	if not is_instance_valid(scroll) or not is_instance_valid(grid):
		return
	var need := grid.get_combined_minimum_size().y
	var fits := need <= scroll.size.y + 1.0
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED if fits else ScrollContainer.SCROLL_MODE_AUTO
	grid.size_flags_vertical = Control.SIZE_EXPAND_FILL if fits else Control.SIZE_SHRINK_BEGIN


func _make_city_status_col(title_txt: String, body_txt: String) -> Control:
	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override("separation", 4)
	var t := Label.new()
	t.text = title_txt
	t.add_theme_font_size_override("font_size", 12)
	t.add_theme_color_override("font_color", ThemeUI.COL_GOLD) # 5.45: ciano destoava
	col.add_child(t)
	var b := Label.new()
	b.text = body_txt
	b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	b.add_theme_font_size_override("font_size", 13) # 5.45: rodape legivel
	b.add_theme_color_override("font_color", ThemeUI.COL_TEXT)
	col.add_child(b)
	return col


# ==============================================================================
# TAB 4: PORTAO DA ESPIRAL (MONTAR ESQUADRAO & INICIAR RUN)
# ==============================================================================
func _build_squad_tab() -> void:
	var formation := preload("res://scripts/ui/SquadFormation.gd").new()
	formation.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	content_container.add_child(formation)
