extends Control

var help_panel: PanelContainer
var options_panel: PanelContainer
var confirm_panel: PanelContainer
var menu_shade: ColorRect
var confirm_body: Label
var status_lbl: Label
var _navigating: bool = false # 5.93.1 (D07)
const Shore := preload("res://scripts/ui/TitleShore.gd")
var _coast: Shore
var _choices: VBoxContainer
var _new: Button
var _options: Button
var _start: Button
var _save_options: Button
var _guide: Button
var _cancel: Button
var _help_close: Button
var _instructions: RichTextLabel
var _from_options := false


func _ready() -> void:
	_build_ui()
	_animate_entrance()
	if GameState.cli_menu_options:
		_show_options()
	elif GameState.cli_menu_help:
		_show_help(false)
	elif GameState.cli_menu_confirm:
		_show_confirm()
	elif GameState.cli_focus_qa and not _new.disabled:
		_new.grab_focus()
	else:
		_start.grab_focus()
	# Se iniciado com --screenshot ou --self-test, redireciona para a cena apropriada
	if GameState.cli_qa_step != "":
		call_deferred("_run_qa_harness")
	elif GameState.cli_screenshot_target != "" or GameState.cli_selftest_target != "":
		call_deferred("_handle_cli_automation")
	elif GameState.cli_qa59 != "" or GameState.cli_qa510 != "" or OS.get_cmdline_args().has("--qa-battle"):
		# QA em video (--write-movie): entra no combate sem alvo de screenshot.
		call_deferred("_qa_jump_battle")


func _run_qa_harness() -> void:
	var script: GDScript = load("res://scripts/core/QaHarness.gd")
	if script == null:
		push_error("QA: QaHarness.gd nao encontrado")
		get_tree().quit(2)
		return
	var harness: Node = script.new()
	add_child(harness)


func _qa_jump_battle() -> void:
	GameState.start_new_run()
	GameState.enter_map_node(String(GameState.available_node_ids[0]))
	get_tree().change_scene_to_file("res://scenes/RunScene.tscn")


func _handle_cli_automation() -> void:
	var target := GameState.cli_screenshot_target
	if target.begins_with("town1:") or target.begins_with("town2:") or target.begins_with("town3:") or target.begins_with("town4:"):
		GameState.cli_initial_tab = int(target.substr(4, 1)) - 1
		GameState.cli_screenshot_target = target.substr(6)
		get_tree().change_scene_to_file("res://scenes/TownScene.tscn")
	elif target.begins_with("charview:"):
		var rest2 := target.substr(9)
		var colon2 := rest2.find(":")
		GameState.cli_char_view = rest2.substr(0, colon2)
		GameState.cli_initial_tab = 0
		GameState.cli_screenshot_target = rest2.substr(colon2 + 1)
		get_tree().change_scene_to_file("res://scenes/TownScene.tscn")
	elif target.begins_with("interior:"):
		var rest := target.substr(9)
		var colon := rest.find(":")
		GameState.cli_interior = rest.substr(0, colon)
		GameState.cli_screenshot_target = rest.substr(colon + 1)
		get_tree().change_scene_to_file("res://scenes/TownScene.tscn")
	elif target.begins_with("town:"):
		GameState.cli_screenshot_target = target.substr(5)
		get_tree().change_scene_to_file("res://scenes/TownScene.tscn")
	elif target.begins_with("map:"):
		GameState.cli_screenshot_target = target.substr(4)
		GameState.start_new_run()
		get_tree().change_scene_to_file("res://scenes/RunScene.tscn")
	elif target.begins_with("battle:"):
		GameState.cli_screenshot_target = target.substr(7)
		GameState.start_new_run()
		var first_node: String = String(GameState.available_node_ids[0])
		GameState.enter_map_node(first_node)
		get_tree().change_scene_to_file("res://scenes/RunScene.tscn")
	elif target.begins_with("boss:"):
		GameState.cli_screenshot_target = target.substr(5)
		GameState.start_new_run()
		var boss_node: Dictionary = GameState.map_floors[GameState.map_floors.size() - 1][0]
		GameState.enter_map_node(String(boss_node["id"]))
		get_tree().change_scene_to_file("res://scenes/RunScene.tscn")
	elif target.begins_with("act2:"):
		GameState.cli_screenshot_target = target.substr(5)
		GameState.start_new_run()
		GameState.advance_to_act_2()
		var act2_node: String = String(GameState.available_node_ids[0])
		GameState.enter_map_node(act2_node)
		get_tree().change_scene_to_file("res://scenes/RunScene.tscn")
	elif target.begins_with("boss2:"):
		GameState.cli_screenshot_target = target.substr(6)
		GameState.start_new_run()
		GameState.advance_to_act_2()
		var b2_node: Dictionary = GameState.map_floors[GameState.map_floors.size() - 1][0]
		GameState.enter_map_node(String(b2_node["id"]))
		get_tree().change_scene_to_file("res://scenes/RunScene.tscn")
	elif target.begins_with("elite2:"):
		GameState.cli_screenshot_target = target.substr(7)
		GameState.cli_force_room = "elite"
		GameState.start_new_run()
		GameState.advance_to_act_2()
		var e2_node: String = String(GameState.available_node_ids[0])
		GameState.enter_map_node(e2_node)
		get_tree().change_scene_to_file("res://scenes/RunScene.tscn")
	elif target.begins_with("elite:"):
		GameState.cli_screenshot_target = target.substr(6)
		GameState.cli_force_room = "elite"
		GameState.start_new_run()
		var el_node: String = String(GameState.available_node_ids[0])
		GameState.enter_map_node(el_node)
		get_tree().change_scene_to_file("res://scenes/RunScene.tscn")
	elif target.begins_with("camp:"):
		GameState.cli_screenshot_target = target.substr(5)
		GameState.cli_force_room = "campfire"
		GameState.start_new_run()
		GameState.enter_map_node(String(GameState.available_node_ids[0]))
		get_tree().change_scene_to_file("res://scenes/RunScene.tscn")
	elif target.begins_with("shop:"):
		GameState.cli_screenshot_target = target.substr(5)
		GameState.cli_force_room = "shop"
		GameState.start_new_run()
		GameState.enter_map_node(String(GameState.available_node_ids[0]))
		get_tree().change_scene_to_file("res://scenes/RunScene.tscn")
	elif target.begins_with("event"):
		var ev_colon := target.find(":", 5)
		var ev_index := -1
		var shot_path := target.substr(target.find(":") + 1)
		if ev_colon > 5 and target.substr(5, ev_colon - 5).is_valid_int():
			ev_index = int(target.substr(5, ev_colon - 5)) - 1
			shot_path = target.substr(ev_colon + 1)
		GameState.cli_event_index = ev_index
		GameState.cli_screenshot_target = shot_path
		GameState.cli_force_room = "event"
		GameState.start_new_run()
		# Evento do Ato 2 precisa do estado do ato para HUD e fundo coerentes.
		var ev_list: Array = load("res://scripts/ui/EventView.gd").get_script_constant_map().get("EVENTS", [])
		if ev_index >= 0 and ev_index < ev_list.size() and int(ev_list[ev_index].get("act", 0)) == 2:
			GameState.advance_to_act_2()
		GameState.enter_map_node(String(GameState.available_node_ids[0]))
		get_tree().change_scene_to_file("res://scenes/RunScene.tscn")
	elif target.begins_with("summary:") or target.begins_with("summary-defeat:") or target.begins_with("summary-retreat:") or target.begins_with("deck:"):
		# RunScene mantem o prefixo e chama o resumo sem efetivar a run (QA visual)
		GameState.start_new_run()
		get_tree().change_scene_to_file("res://scenes/RunScene.tscn")
	elif GameState.cli_screenshot_target != "":
		var out := GameState.cli_screenshot_target
		GameState.cli_screenshot_target = ""
		# 5.39: captura apos a cascata de entrada, nao durante o fade.
		await get_tree().create_timer(1.8).timeout
		await RenderingServer.frame_post_draw
		var img := get_viewport().get_texture().get_image()
		if img != null:
			img.save_png(out)
		get_tree().quit()
	elif GameState.cli_selftest_target != "":
		get_tree().change_scene_to_file("res://scenes/SelfTestRunner.tscn")


func _checkpoint_title() -> String:
	var phase := GameState.prologue_stage
	if not GameState.has_resume():
		match phase:
			"kitchen": return "Prólogo    ·    A última chama"
			"shore": return "Prólogo    ·    Praia das Cinzas"
			"street": return "Prólogo    ·    A rua repetida"
			GameState.SENTINEL_RETRY: return "Véspera    ·    A escada do cais"
		return "Véspera    ·    Ciclo %d" % GameState.cycle
	if GameState.tide_pending():
		return "Capítulo I    ·    " + ("Na praia" if GameState.tide_stage in GameState.BEACH_STEPS else "O sapato esquerdo")
	if GameState.witness_pending():
		return "Capítulo I    ·    A testemunha"
	if GameState.cistern_pending():
		return "Capítulo I    ·    A Cisterna dos Ecos"
	if GameState.council_pending():
		return "Capítulo I    ·    Quem fica"
	if GameState.first_visit_pending():
		var section := GameState.watch_order if phase == "report" else phase
		var place := String(preload("res://scripts/ui/FirstVisitText.gd").TITLES.get(section, "A primeira ordem"))
		return ("Capítulo I" if phase in ["nina", "forge", "garden", "passage"] else "Véspera") + "    ·    " + place
	if phase == "lucia":
		return "Prólogo    ·    O forno de Véspera"
	if phase == "sentinel":
		return "Prólogo    ·    Sentinela Oca"
	var cp: Dictionary = GameState.run_resume
	if bool(cp.get("pending_act2", false)):
		return "Ato 1 concluído    ·    Escolha do Ato 2"
	var level := int(cp.get("floor",0))
	if String(cp.get("node","")).is_empty() or bool(cp.get("last_room_cleared",false)):
		level += 1
	return "Expedição    ·    Ato %d    ·    Andar %d" % [int(cp.get("act",1)),clampi(level,1,8)]


func _build_ui() -> void:
	_coast = Shore.new()
	add_child(_coast)
	var playing := GameState.has_resume() or GameState.has_save
	_choices = VBoxContainer.new()
	_choices.name = "Menu"
	add_child(_choices)
	_choices.position = Vector2(Shore.MID - 200,324 if playing else 344)
	_choices.size = Vector2(400,0)
	_choices.add_theme_constant_override("separation",7 if playing else 10)

	status_lbl = Label.new()
	status_lbl.name = "Status"
	add_child(status_lbl)
	status_lbl.position = Vector2(22,584 if playing else 564)
	status_lbl.size = Vector2(460,110)
	status_lbl.mouse_filter = MOUSE_FILTER_IGNORE
	status_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	status_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	status_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	status_lbl.add_theme_font_override("font",ThemeUI.body_font())
	status_lbl.add_theme_font_size_override("font_size",18 if playing else 21)
	status_lbl.add_theme_color_override("font_color",Color("e8dfce"))
	status_lbl.add_theme_color_override("font_outline_color",Color("050a12"))
	status_lbl.add_theme_constant_override("outline_size",4)
	status_lbl.add_theme_constant_override("line_spacing",3)
	if not GameState.save_issue.is_empty() or not GameState.save_error.is_empty():
		var notes: PackedStringArray = []
		for note in [GameState.save_issue,GameState.save_error]:
			if note != "" and not notes.has(note):
				notes.append(note)
		status_lbl.text = "\n".join(notes)
		status_lbl.add_theme_font_size_override("font_size",17)
		status_lbl.add_theme_color_override("font_color",Color("ffd1ad"))
	elif playing:
		var runs := "1 incursão" if GameState.runs_completed == 1 else "%d incursões" % GameState.runs_completed
		var wins := "1 vitória" if GameState.runs_won == 1 else "%d vitórias" % GameState.runs_won
		status_lbl.text = "Ciclo %d    ·    %s    ·    %s\nEsperança do Farol   %d%%" % [
			GameState.cycle, runs, wins, GameState.beacon_hope]
	else:
		status_lbl.text = "Às 3h07, um lugar à mesa ficou vazio.\nA xícara ainda está quente."

	var btn_continue := Button.new()
	btn_continue.name = "Continue"
	btn_continue.text = "Continuar"
	btn_continue.disabled = not playing or GameState.save_future_version
	btn_continue.visible = playing and not GameState.save_future_version
	_choices.add_child(btn_continue)
	_coast.style_choice(btn_continue,true,_checkpoint_title())
	btn_continue.tooltip_text = "Voltar à última etapa salva da campanha."
	btn_continue.pressed.connect(func():
		# 5.93.1 (D07): segundo disparo nao pode cair no ramo da cidade.
		if _navigating or menu_shade.visible or btn_continue.disabled:
			return
		_navigating = true
		btn_continue.disabled = true
		AudioManager.play("ui_click")
		if GameState.has_resume():
			if GameState.resume_run():
				var destination := "res://scenes/RunScene.tscn"
				if GameState.tide_available():
					destination = "res://scenes/Tide.tscn"
				elif GameState.witness_available():
					destination = "res://scenes/Witness.tscn"
				elif GameState.cistern_available():
					destination = "res://scenes/Cistern.tscn"
				elif GameState.council_available():
					destination = "res://scenes/Council.tscn"
				elif GameState.first_visit_available():
					destination = "res://scenes/FirstOrder.tscn"
				elif GameState.prologue_stage == "lucia":
					destination = "res://scenes/Prologue.tscn"
				get_tree().change_scene_to_file(destination)
			else:
				# Checkpoint preservado no disco: nao troca de cena nem apaga.
				_navigating = false
				btn_continue.disabled = false
				status_lbl.text = GameState.save_issue
				btn_continue.grab_focus()
		elif GameState.prologue_stage in ["kitchen", "shore", "street"]:
			get_tree().change_scene_to_file("res://scenes/Prologue.tscn")
		else:
			get_tree().change_scene_to_file("res://scenes/TownScene.tscn")
	)

	_new = Button.new()
	_new.name = "NewGame"
	_new.text = "Novo Jogo"
	_new.disabled = GameState.save_future_version
	_new.pressed.connect(_on_new_campaign)
	_new.tooltip_text = "Começar no prólogo como o Nono Vigia. O primeiro trio já está formado."
	_choices.add_child(_new)
	_coast.style_choice(_new,not playing,"Prólogo    ·    A última chama" if not playing and not _new.disabled else "")

	_options = Button.new()
	_options.name = "Options"
	_options.text = "Opções"
	_options.tooltip_text = "Som, velocidade, movimento reduzido e guia de jogo."
	_options.pressed.connect(_show_options)
	_choices.add_child(_options)
	_coast.style_choice(_options,false)

	var quit := Button.new()
	quit.name = "Exit"
	quit.text = "Sair"
	quit.pressed.connect(func(): get_tree().quit())
	_choices.add_child(quit)
	_coast.style_choice(quit,false)
	_start = _options if _new.disabled else (btn_continue if playing else _new)
	var active: Array[Control] = []
	for b in _choices.get_children():
		if b.visible and not b.disabled:
			active.append(b)
	_focus_loop(active)

	menu_shade = ColorRect.new()
	menu_shade.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	menu_shade.color = Color(0.01, 0.02, 0.047, 0.76)
	menu_shade.visible = false
	menu_shade.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(menu_shade)

	_build_help_modal()
	_build_options_modal()
	_build_confirm_modal()


func _on_new_campaign() -> void:
	if _navigating or menu_shade.visible or GameState.save_future_version:
		return
	AudioManager.play("ui_click")
	if GameState.has_save or GameState.has_resume():
		_show_confirm()
	else:
		_start_new_campaign()


func _show_confirm() -> void:
	confirm_body.text = "O progresso do ciclo %d e os vínculos de Véspera serão apagados.\nEsta ação não pode ser desfeita." % GameState.cycle
	menu_shade.visible = true
	confirm_panel.visible = true
	_cancel.grab_focus()


func _back_from_confirm() -> void:
	confirm_panel.visible = false
	menu_shade.visible = false
	if not _new.disabled:
		_new.grab_focus()


func _show_options() -> void:
	AudioManager.play("ui_click")
	menu_shade.visible = true
	options_panel.visible = true
	_guide.grab_focus()


func _show_help(inside: bool) -> void:
	_from_options = inside
	options_panel.visible = false
	menu_shade.visible = true
	help_panel.visible = true
	_instructions.scroll_to_line(0)
	_help_close.grab_focus()


func _back_from_help() -> void:
	help_panel.visible = false
	if _from_options:
		options_panel.visible = true
		_guide.grab_focus()
	else:
		menu_shade.visible = false
		_start.grab_focus()


func _focus_loop(list: Array[Control]) -> void:
	for i in list.size():
		var here := list[i]
		var prev := here.get_path_to(list[posmod(i - 1, list.size())])
		var following := here.get_path_to(list[(i+1)%list.size()])
		here.focus_neighbor_top = prev
		here.focus_neighbor_bottom = following
		here.focus_previous = prev
		here.focus_next = following
		if not (here is Slider):
			here.focus_neighbor_left = prev
			here.focus_neighbor_right = following


func _input(event: InputEvent) -> void:
	if not menu_shade.visible or not event.is_pressed():
		return
	if help_panel.visible and event is InputEventKey:
		var scroll := _instructions.get_v_scroll_bar()
		var key := (event as InputEventKey).keycode
		var offsets := {KEY_UP:-30.0,KEY_DOWN:30.0,KEY_PAGEUP:-scroll.page*0.85,KEY_PAGEDOWN:scroll.page*0.85}
		if offsets.has(key):
			scroll.value += float(offsets[key])
			get_viewport().set_input_as_handled()
			return
	if not event.is_action_pressed("ui_cancel"):
		return
	get_viewport().set_input_as_handled()
	if confirm_panel.visible:
		_back_from_confirm()
	elif help_panel.visible:
		_back_from_help()
	elif options_panel.visible:
		_save_options.pressed.emit()


func _start_new_campaign() -> void:
	if _navigating:
		return
	_navigating = true
	# 5.93.1 (D04/D05): so troca de cena se a nova campanha gravou; em falha
	# a campanha anterior continua valendo e o erro fica visivel no menu.
	if GameState.start_new_campaign(true):
		get_tree().change_scene_to_file("res://scenes/Prologue.tscn")
	else:
		_navigating = false
		confirm_panel.visible = false
		menu_shade.visible = false
		_new.grab_focus()
		status_lbl.text = GameState.save_error
		status_lbl.add_theme_color_override("font_color", UITokens.HP_ENEMY)


func _build_confirm_modal() -> void:
	confirm_panel = PanelContainer.new()
	confirm_panel.visible = false
	confirm_panel.set_anchors_and_offsets_preset(PRESET_CENTER)
	confirm_panel.custom_minimum_size = Vector2(540, 240)
	confirm_panel.offset_left = -270
	confirm_panel.offset_right = 270
	confirm_panel.offset_top = -120
	confirm_panel.offset_bottom = 120
	confirm_panel.add_theme_stylebox_override("panel", ThemeUI.make_panel_style(Color("0b111dfa"), ThemeUI.COL_GOLD, 4, 2))
	add_child(confirm_panel)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 12)
	confirm_panel.add_child(vb)

	var title := Label.new()
	title.text = "COMEÇAR UM NOVO JOGO?"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 22)
	title.add_theme_color_override("font_color", ThemeUI.COL_GOLD)
	vb.add_child(title)

	confirm_body = Label.new()
	confirm_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	confirm_body.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	confirm_body.add_theme_font_override("font", ThemeUI.body_font())
	confirm_body.add_theme_font_size_override("font_size", 20)
	confirm_body.add_theme_color_override("font_color", Color("ece2ce"))
	vb.add_child(confirm_body)

	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 12)
	vb.add_child(row)

	var yes := Button.new()
	yes.custom_minimum_size = Vector2(200, 46)
	yes.text = "Sim, recomeçar"
	ThemeUI.style_button(yes, Color(0.48, 0.15, 0.24), ThemeUI.COL_ACCENT)
	yes.pressed.connect(func():
		AudioManager.play("card_play")
		confirm_panel.visible = false
		_start_new_campaign()
	)
	row.add_child(yes)

	var no := Button.new()
	no.custom_minimum_size = Vector2(150, 46)
	no.text = "Cancelar"
	ThemeUI.style_button(no, Color(0.105, 0.086, 0.068), ThemeUI.COL_GOLD)
	no.pressed.connect(func():
		AudioManager.play("ui_click")
		_back_from_confirm()
	)
	row.add_child(no)
	_cancel = no
	_focus_loop([no,yes])


func _build_options_modal() -> void:
	options_panel = PanelContainer.new()
	options_panel.visible = false
	options_panel.set_anchors_and_offsets_preset(PRESET_CENTER)
	options_panel.custom_minimum_size = Vector2(560, 440)
	options_panel.offset_left = -280
	options_panel.offset_right = 280
	options_panel.offset_top = -220
	options_panel.offset_bottom = 220
	options_panel.add_theme_stylebox_override("panel", ThemeUI.make_panel_style(Color("0b111dfa"), ThemeUI.COL_GOLD, 4, 2))
	add_child(options_panel)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 12)
	options_panel.add_child(vb)

	var title := Label.new()
	title.text = "OPÇÕES"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 24)
	title.add_theme_color_override("font_color", ThemeUI.COL_GOLD)
	vb.add_child(title)

	var vol_lbl := Label.new()
	vol_lbl.text = "Volume geral: %d%%" % int(round(GameState.master_volume * 100.0))
	vol_lbl.add_theme_font_size_override("font_size", 14)
	vol_lbl.add_theme_color_override("font_color", ThemeUI.COL_GOLD)
	vb.add_child(vol_lbl)

	var slider := HSlider.new()
	slider.min_value = 0
	slider.max_value = 100
	slider.step = 5
	slider.accessibility_name = "Volume geral"
	slider.value = GameState.master_volume * 100.0
	slider.custom_minimum_size = Vector2(0, 30)
	ThemeUI.style_slider(slider)
	slider.value_changed.connect(func(v: float):
		GameState.set_master_volume(v / 100.0)
		vol_lbl.text = "Volume geral: %d%%" % int(round(v))
	)
	vb.add_child(slider)

	var speed_btn := Button.new()
	speed_btn.custom_minimum_size = Vector2(0, 44)
	speed_btn.text = "Velocidade de Batalha: %s" % ("1,8x" if GameState.battle_speed > 1.2 else "1x")
	ThemeUI.style_button(speed_btn, Color(0.090, 0.074, 0.058))
	speed_btn.pressed.connect(func():
		AudioManager.play("ui_click")
		GameState.battle_speed = 1.0 if GameState.battle_speed > 1.2 else 1.8
		speed_btn.text = "Velocidade de Batalha: %s" % ("1,8x" if GameState.battle_speed > 1.2 else "1x")
	)
	vb.add_child(speed_btn)

	var motion_btn := Button.new()
	motion_btn.name = "ReducedMotionBtn"
	motion_btn.custom_minimum_size = Vector2(0, 44)
	motion_btn.text = "Movimento Reduzido: %s" % ("Ativado" if GameState.reduced_motion else "Desativado")
	ThemeUI.style_button(motion_btn, Color(0.090, 0.074, 0.058))
	motion_btn.pressed.connect(func():
		AudioManager.play("ui_click")
		GameState.reduced_motion = not GameState.reduced_motion
		_coast.set_motion(not GameState.reduced_motion)
		motion_btn.text = "Movimento Reduzido: %s" % ("Ativado" if GameState.reduced_motion else "Desativado")
	)
	vb.add_child(motion_btn)

	# 5.43: qualidade da cidade nas opcoes (antes so no rodape da cidade).
	var quality_btn := Button.new()
	quality_btn.custom_minimum_size = Vector2(0, 44)
	quality_btn.text = "Qualidade de Véspera: %s" % CityQualityManager.LABELS.get(GameState.city_quality, "Alto")
	ThemeUI.style_button(quality_btn, Color(0.090, 0.074, 0.058))
	quality_btn.pressed.connect(func():
		AudioManager.play("ui_click")
		var levels: Array = CityQualityManager.LEVELS
		var idx := levels.find(GameState.city_quality)
		GameState.city_quality = String(levels[(idx + 1) % levels.size()])
		quality_btn.text = "Qualidade de Véspera: %s" % CityQualityManager.LABELS.get(GameState.city_quality, "Alto")
	)
	vb.add_child(quality_btn)

	var guide_btn := Button.new()
	guide_btn.custom_minimum_size = Vector2(0, 44)
	guide_btn.text = "Como jogar"
	ThemeUI.style_button(guide_btn, Color(0.090, 0.074, 0.058))
	_guide = guide_btn
	guide_btn.pressed.connect(_show_help.bind(true))
	vb.add_child(guide_btn)

	var close_btn := Button.new()
	close_btn.custom_minimum_size = Vector2(0, 44)
	close_btn.text = "Salvar e fechar"
	ThemeUI.style_button(close_btn, Color(0.105, 0.086, 0.068), ThemeUI.COL_GOLD)
	close_btn.pressed.connect(func():
		AudioManager.play("ui_click")
		# Opcoes antes de Novo Jogo gravam so as configuracoes; save_game aqui
		# criava uma campanha padrao e habilitava Continuar do nada. Com save,
		# o bloco "run" e o checkpoint pendente que vao para o disco.
		var settings_ok := GameState.save_settings()
		var save_ok := true
		if not GameState.save_future_version and (GameState.has_save or GameState.has_resume()):
			save_ok = GameState.save_game()
		if not settings_ok or not save_ok:
			status_lbl.text = GameState.save_error if GameState.save_error != "" else GameState.settings_error
			status_lbl.add_theme_color_override("font_color", UITokens.HP_ENEMY)
		options_panel.visible = false
		menu_shade.visible = false
		_options.grab_focus()
	)
	vb.add_child(close_btn)
	_save_options = close_btn
	_focus_loop([slider,speed_btn,motion_btn,quality_btn,guide_btn,close_btn])


func _build_help_modal() -> void:
	help_panel = PanelContainer.new()
	help_panel.visible = false
	help_panel.set_anchors_and_offsets_preset(PRESET_CENTER)
	help_panel.custom_minimum_size = Vector2(720, 460)
	help_panel.offset_left = -360
	help_panel.offset_right = 360
	help_panel.offset_top = -230
	help_panel.offset_bottom = 230
	help_panel.add_theme_stylebox_override("panel", ThemeUI.make_panel_style(Color("0b111dfa"), ThemeUI.COL_GOLD, 4, 2))
	add_child(help_panel)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)
	help_panel.add_child(vb)

	var htitle := Label.new()
	htitle.text = "Guia do Vigia"
	htitle.add_theme_font_size_override("font_size", 22)
	htitle.add_theme_color_override("font_color", ThemeUI.COL_GOLD) # 5.49 titulo dourado, sem azul generico
	vb.add_child(htitle)

	var body := RichTextLabel.new()
	body.fit_content = false
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.bbcode_enabled = true
	_instructions = body
	body.add_theme_font_override("normal_font",ThemeUI.body_font())
	body.add_theme_font_size_override("normal_font_size",20)
	body.add_theme_font_size_override("bold_font_size",17)
	body.add_theme_color_override("default_color",Color("f5ecdf"))
	body.add_theme_constant_override("line_separation",3)
	body.text = """[color=#f4ce92][b]A primeira noite[/b][/color]
Você é o Nono Vigia. Examine o que chamar sua atenção ou use o botão de ação. Espaço avança. Nas escolhas, use 1 ou 2. Mesmo em leitura automática, as decisões esperam por você.

[color=#f4ce92][b]O primeiro combate[/b][/color]
Kaelen, Rinne e Vex já estão a postos. Sera orienta o grupo. Leia a intenção do inimigo e compare o dano com seu escudo. O custo no alto de cada carta é pago em pontos de ação (PA). Quebre a Tenacidade para atrasar o próximo ataque.

[color=#f4ce92][b]Cartas e Supremas[/b][/color]
Clique na carta ou arraste até um alvo válido. Para ler os detalhes, use o botão direito ou segure a carta. No teclado, 1 a 8 jogam cartas. Use as setas para inspecionar e Tab para trocar de alvo. Com pontos de Ego suficientes, use Q, W ou E para a Suprema de cada integrante. Espaço encerra o turno.

[color=#f4ce92][b]Véspera e a Espiral[/b][/color]
Dê ordens, converse e procure pistas no Caderno do Vigia. A cada andar, escolha o caminho até o chefe. Nas próximas expedições, forme seu trio na cidade. Você pode levar presentes para os companheiros e decidir como lidar com os conflitos.

[color=#f4ce92][b]Vínculos e Estresse[/b][/color]
Afeição aumenta os PV máximos do trio. Vínculos entre pares podem liberar cartas de Sinergia. Harmonia concede 8 de Escudo no início da luta. Inimizade pode ampliar o ataque e baratear cartas sombrias. Rivais acumulam Estresse quando agem juntos.

Ao chegar a 100 de Estresse, o companheiro entra em Colapso e Ecos do Pesadelo entram no baralho. Use os pontos de descanso para cuidar do trio."""
	vb.add_child(body)

	var close_btn := Button.new()
	close_btn.custom_minimum_size = Vector2(180, 42)
	close_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	close_btn.text = "Fechar"
	ThemeUI.style_button(close_btn, Color(0.105, 0.086, 0.068), ThemeUI.COL_GOLD)
	close_btn.pressed.connect(_back_from_help)
	vb.add_child(close_btn)
	_help_close = close_btn
	_focus_loop([close_btn])


func _animate_entrance() -> void:
	var delay := 0.04
	for child in _choices.get_children():
		if not child is Button or not child.visible:
			continue
		var b := child as Button
		b.mouse_entered.connect(func() -> void:
			if not b.disabled and not menu_shade.visible:
				AudioManager.play("hover", 0.03)
		)
		if not GameState.reduced_motion:
			b.modulate.a = 0.0
			create_tween().tween_property(b,"modulate:a",1.0,0.29).set_delay(delay).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
			delay += 0.045
	if not GameState.reduced_motion:
		status_lbl.modulate.a = 0.0
		create_tween().tween_property(status_lbl,"modulate:a",1.0,0.39).set_delay(delay)
