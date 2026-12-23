extends Control

var help_panel: PanelContainer
var options_panel: PanelContainer
var confirm_panel: PanelContainer
var menu_shade: ColorRect
var confirm_body: Label
var status_lbl: Label
var _navigating: bool = false # 5.93.1 (D07)
var _card530: PanelContainer
var _vb530: VBoxContainer


func _ready() -> void:
	_build_ui()
	_animate_entrance530()
	if GameState.cli_menu_options:
		menu_shade.visible = true
		options_panel.visible = true
	elif GameState.cli_menu_help:
		menu_shade.visible = true
		help_panel.visible = true
	elif GameState.cli_menu_confirm:
		confirm_body.text = "Isso apaga o progresso atual (Ciclo %d, %d incursões, %d vitórias) e reinicia os laços na Cidade-Farol. Não há como voltar atrás." % [
			GameState.cycle, GameState.runs_completed, GameState.runs_won
		]
		menu_shade.visible = true
		confirm_panel.visible = true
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


func _build_ui() -> void:
	var bg := TextureRect.new()
	bg.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	# 5.39: primeira impressao com a pintura atual de Vespa (master 5.21A).
	bg.texture = ThemeUI.load_tex_safe("res://assets/city/02_city_master/city_vespera_clean.webp")
	add_child(bg)

	var shade := ColorRect.new()
	shade.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	shade.color = Color(0.030, 0.034, 0.052, 0.46)
	add_child(shade)
	# 5.23: menu vivo — brasas/cinzas ascendentes discretas e respiracao
	# lenta do fundo (profundidade sem distrair dos botoes).
	if not GameState.reduced_motion:
		bg.pivot_offset = Vector2(640, 360)
		var breathe := create_tween().set_loops()
		breathe.tween_property(bg, "scale", Vector2(1.035, 1.035), 14.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		breathe.tween_property(bg, "scale", Vector2.ONE, 14.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		var embers := CPUParticles2D.new()
		embers.amount = 42
		embers.lifetime = 7.0
		embers.preprocess = 7.0
		embers.position = Vector2(640, 740)
		embers.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
		embers.emission_rect_extents = Vector2(660, 8)
		embers.direction = Vector2(0, -1)
		embers.spread = 14.0
		embers.gravity = Vector2(6, -14)
		embers.initial_velocity_min = 16.0
		embers.initial_velocity_max = 42.0
		embers.scale_amount_min = 1.2
		embers.scale_amount_max = 2.8
		embers.color = Color(1.0, 0.72, 0.38, 0.5)
		add_child(embers)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	add_child(center)

	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(560, 500)
	card.add_theme_stylebox_override("panel", ThemeUI.make_panel_style(Color(0.070, 0.054, 0.042, 0.82), Color(0.60, 0.46, 0.26, 0.75), 4, 2))
	center.add_child(card)
	_card530 = card

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 14)
	card.add_child(vb)
	_vb530 = vb

	var sub_top := Label.new()
	sub_top.text = "CONTO GÓTICO DE CARTAS E PACTOS"
	sub_top.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ThemeUI.header(sub_top, 10, Color(0.78, 0.66, 0.46))
	vb.add_child(sub_top)

	var title := Label.new()
	title.text = "NOCTURNE COVENANT"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var bf := ThemeUI.black_font()
	if bf != null:
		title.add_theme_font_override("font", bf)
	title.add_theme_font_size_override("font_size", 52)
	title.add_theme_color_override("font_color", Color(0.94, 0.87, 0.72))
	title.add_theme_constant_override("outline_size", 6)
	title.add_theme_color_override("font_outline_color", Color(0.06, 0.03, 0.02, 0.90))
	vb.add_child(title)

	var tagline := Label.new()
	tagline.text = "Ancore mentes partidas na Cidade-Farol.\nSobreviva às Espirais do Pesadelo — ou quebre junto."
	tagline.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tagline.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tagline.add_theme_font_size_override("font_size", 15)
	tagline.add_theme_color_override("font_color", ThemeUI.COL_MUTED)
	vb.add_child(tagline)

	# Divisor com losango: filete dourado em vez do separador cinza padrao.
	var orn := HBoxContainer.new()
	orn.alignment = BoxContainer.ALIGNMENT_CENTER
	orn.add_theme_constant_override("separation", 8)
	vb.add_child(orn)
	var orn_l := ColorRect.new()
	orn_l.custom_minimum_size = Vector2(150, 1)
	orn_l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	orn_l.color = Color(0.55, 0.40, 0.20, 0.55)
	orn.add_child(orn_l)
	var orn_d := Label.new()
	orn_d.text = "❖"
	orn_d.add_theme_font_size_override("font_size", 12)
	orn_d.add_theme_color_override("font_color", ThemeUI.COL_GOLD)
	orn.add_child(orn_d)
	var orn_r := ColorRect.new()
	orn_r.custom_minimum_size = Vector2(150, 1)
	orn_r.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	orn_r.color = Color(0.55, 0.40, 0.20, 0.55)
	orn.add_child(orn_r)

	status_lbl = Label.new()
	status_lbl.text = "Ciclo Atual: %d  |  Incursões: %d  |  Vitórias: %d  |  Esperança do Farol: %d%%" % [
		GameState.cycle, GameState.runs_completed, GameState.runs_won, GameState.beacon_hope
	]
	status_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	status_lbl.add_theme_font_size_override("font_size", 12)
	status_lbl.add_theme_color_override("font_color", Color(0.80, 0.66, 0.42))
	vb.add_child(status_lbl)

	if GameState.save_issue != "":
		var issue := Label.new()
		issue.text = GameState.save_issue
		issue.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		issue.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		issue.add_theme_font_size_override("font_size", UITokens.FONT_META)
		issue.add_theme_color_override("font_color", UITokens.TEXT_2)
		vb.add_child(issue)

	# Falha de gravacao nao pode passar silenciosa: fica na tela inicial ate
	# uma gravacao voltar a funcionar.
	if GameState.save_error != "":
		var serr := Label.new()
		serr.text = GameState.save_error
		serr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		serr.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		serr.add_theme_font_size_override("font_size", UITokens.FONT_META)
		serr.add_theme_color_override("font_color", UITokens.HP_ENEMY)
		vb.add_child(serr)

	var btn_continue := Button.new()
	btn_continue.custom_minimum_size = Vector2(0, 50)
	if GameState.has_resume():
		var cp: Dictionary = GameState.run_resume
		# 5.93.1 (D11): andar real do checkpoint (nunca "Andar 9").
		if bool(cp.get("pending_act2", false)):
			btn_continue.text = "Continuar Expedição — Ato 1 concluído  •  Escolha do Ato 2"
		elif String(cp.get("node", "")) != "" and not bool(cp.get("last_room_cleared", false)):
			btn_continue.text = "Continuar Expedição — Ato %d  •  Andar %d" % [
				int(cp.get("act", 1)), maxi(1, int(cp.get("floor", 1)))
			]
		else:
			btn_continue.text = "Continuar Expedição — Ato %d  •  Andar %d" % [
				int(cp.get("act", 1)), mini(8, int(cp.get("floor", 0)) + 1)
			]
		ThemeUI.style_button(btn_continue, Color(0.32, 0.095, 0.095), Color(0.66, 0.47, 0.24))
	elif GameState.has_save:
		btn_continue.text = "Continuar — Ciclo %d  •  Esperança %d%%" % [GameState.cycle, GameState.beacon_hope]
		ThemeUI.style_button(btn_continue, Color(0.32, 0.095, 0.095), Color(0.66, 0.47, 0.24))
	else:
		btn_continue.text = "Continuar — nenhum progresso salvo"
		btn_continue.disabled = true
		ThemeUI.style_button(btn_continue, Color(0.10, 0.085, 0.070))
	btn_continue.pressed.connect(func():
		# 5.93.1 (D07): segundo disparo nao pode cair no ramo da cidade.
		if _navigating:
			return
		_navigating = true
		btn_continue.disabled = true
		AudioManager.play("ui_click")
		if GameState.has_resume():
			if GameState.resume_run():
				get_tree().change_scene_to_file("res://scenes/RunScene.tscn")
			else:
				# Checkpoint preservado no disco: nao troca de cena nem apaga.
				_navigating = false
				btn_continue.disabled = false
				status_lbl.text = GameState.save_issue
		else:
			get_tree().change_scene_to_file("res://scenes/TownScene.tscn")
	)
	vb.add_child(btn_continue)

	var btn_new := Button.new()
	btn_new.custom_minimum_size = Vector2(0, 44)
	btn_new.text = "Novo Jogo"
	if GameState.save_future_version:
		# 5.93.1 (D06): save de versao futura nao e apagado por esta versao.
		btn_new.disabled = true
		btn_new.text = "Novo Jogo — indisponível (save de versão mais nova)"
	ThemeUI.style_button(btn_new, Color(0.11, 0.090, 0.070))
	btn_new.pressed.connect(_on_new_campaign)
	vb.add_child(btn_new)

	var btn_options := Button.new()
	btn_options.custom_minimum_size = Vector2(0, 44)
	btn_options.text = "Opções"
	ThemeUI.style_button(btn_options, Color(0.11, 0.090, 0.070), Color(0.55, 0.42, 0.24))
	btn_options.pressed.connect(func():
		AudioManager.play("ui_click")
		menu_shade.visible = true
		options_panel.visible = true
	)
	vb.add_child(btn_options)

	var btn_quit := Button.new()
	btn_quit.custom_minimum_size = Vector2(0, 44)
	btn_quit.text = "Sair"
	ThemeUI.style_button(btn_quit, Color(0.085, 0.070, 0.058))
	btn_quit.pressed.connect(func(): get_tree().quit())
	vb.add_child(btn_quit)
	# 5.19: primeira partida — finalidade de cada acao sem tutorial longo.
	btn_continue.tooltip_text = "Retoma a expedição ou a cidade de onde você parou."
	btn_new.tooltip_text = "Começa um novo ciclo: forme o trio, explore o mapa e enfrente o Eclipse."
	btn_options.tooltip_text = "Velocidade de batalha, movimento reduzido e guia de termos."
	if GameState.cli_focus_qa:
		btn_new.grab_focus.call_deferred()
	btn_quit.tooltip_text = "Fecha o jogo. Seu progresso salvo é preservado."
	if not GameState.has_save and not GameState.has_resume():
		var hint := Label.new()
		hint.text = "Primeira vez em Véspera? Toque em Novo Jogo — você forma um trio de heróis e avança pelo mapa, carta a carta."
		hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		hint.add_theme_font_size_override("font_size", UITokens.FONT_META)
		hint.add_theme_color_override("font_color", UITokens.TEXT_2)
		hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
		vb.add_child(hint)

	menu_shade = ColorRect.new()
	menu_shade.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	menu_shade.color = Color(0.02, 0.016, 0.012, 0.84)
	menu_shade.visible = false
	menu_shade.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(menu_shade)

	_build_help_modal()
	_build_options_modal()
	_build_confirm_modal()


func _on_new_campaign() -> void:
	AudioManager.play("ui_click")
	if GameState.has_save:
		confirm_body.text = "Isso apaga o progresso atual (Ciclo %d, %d incursões, %d vitórias) e reinicia os laços na Cidade-Farol. Não há como voltar atrás." % [
			GameState.cycle, GameState.runs_completed, GameState.runs_won
		]
		menu_shade.visible = true
		confirm_panel.visible = true
	else:
		_start_new_campaign()


func _start_new_campaign() -> void:
	if _navigating:
		return
	_navigating = true
	# 5.93.1 (D04/D05): so troca de cena se a nova campanha gravou; em falha
	# a campanha anterior continua valendo e o erro fica visivel no menu.
	if GameState.start_new_campaign():
		get_tree().change_scene_to_file("res://scenes/TownScene.tscn")
	else:
		_navigating = false
		confirm_panel.visible = false
		menu_shade.visible = false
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
	confirm_panel.add_theme_stylebox_override("panel", ThemeUI.make_panel_style(ThemeUI.COL_PANEL_DARK, ThemeUI.COL_ACCENT, 4, 2))
	add_child(confirm_panel)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 12)
	confirm_panel.add_child(vb)

	var title := Label.new()
	title.text = "COMEÇAR UM NOVO JOGO?"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 22)
	title.add_theme_color_override("font_color", ThemeUI.COL_ACCENT)
	vb.add_child(title)

	confirm_body = Label.new()
	confirm_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	confirm_body.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	confirm_body.add_theme_font_size_override("font_size", 14)
	confirm_body.add_theme_color_override("font_color", ThemeUI.COL_MUTED)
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
		confirm_panel.visible = false
		menu_shade.visible = false
	)
	row.add_child(no)


func _build_options_modal() -> void:
	options_panel = PanelContainer.new()
	options_panel.visible = false
	options_panel.set_anchors_and_offsets_preset(PRESET_CENTER)
	options_panel.custom_minimum_size = Vector2(560, 440)
	options_panel.offset_left = -280
	options_panel.offset_right = 280
	options_panel.offset_top = -220
	options_panel.offset_bottom = 220
	options_panel.add_theme_stylebox_override("panel", ThemeUI.make_panel_style(ThemeUI.COL_PANEL_DARK, ThemeUI.COL_GOLD, 4, 2))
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
	guide_btn.text = "Como Jogar (PC e toque/Android)"
	ThemeUI.style_button(guide_btn, Color(0.090, 0.074, 0.058))
	guide_btn.pressed.connect(func():
		options_panel.visible = false
		help_panel.visible = true
	)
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
		if GameState.has_save or GameState.has_resume():
			save_ok = GameState.save_game()
		if not settings_ok or not save_ok:
			status_lbl.text = GameState.save_error if GameState.save_error != "" else GameState.settings_error
			status_lbl.add_theme_color_override("font_color", UITokens.HP_ENEMY)
		options_panel.visible = false
		menu_shade.visible = false
	)
	vb.add_child(close_btn)


func _build_help_modal() -> void:
	help_panel = PanelContainer.new()
	help_panel.visible = false
	help_panel.set_anchors_and_offsets_preset(PRESET_CENTER)
	help_panel.custom_minimum_size = Vector2(720, 460)
	help_panel.offset_left = -360
	help_panel.offset_right = 360
	help_panel.offset_top = -230
	help_panel.offset_bottom = 230
	help_panel.add_theme_stylebox_override("panel", ThemeUI.make_panel_style(ThemeUI.COL_PANEL_DARK, ThemeUI.COL_GOLD, 4, 2))
	add_child(help_panel)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)
	help_panel.add_child(vb)

	var htitle := Label.new()
	htitle.text = "GUIA RÁPIDO — NOCTURNE COVENANT"
	htitle.add_theme_font_size_override("font_size", 22)
	htitle.add_theme_color_override("font_color", ThemeUI.COL_GOLD) # 5.49 titulo dourado, sem azul generico
	vb.add_child(htitle)

	var body := RichTextLabel.new()
	body.fit_content = false
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.bbcode_enabled = true
	body.text = "[b]1. Cidade-Farol e Vínculos:[/b]\nConverse, entregue presentes ganhos nas incursões e decida conflitos entre pares de personagens.\n• [color=#8fbf9f]Afeição:[/color] Aumenta o PV máximo do trio. Vínculos fortes entre pares desbloqueiam cartas de Sinergia; Harmonia (vínculos somados) concede +8 de Escudo ao entrar em combate. Nenhum deles reduz Estresse.\n• [color=#d08a8a]Inimizade e Tensão:[/color] Aumentam o dano de ataque sob atrito e reduzem o custo de cartas sombrias, mas rivais geram Estresse ao agir juntos.\n\n[b]2. Espiral do Pesadelo:[/b]\nEscolha 3 Ressonadores e avance por 8 andares ramificados (Combates, Elites, Eventos, Fogueiras, Mercador e Chefe).\n\n[b]3. Estresse e Colapso (0–100):[/b]\nMagias sombrias e golpes mentais elevam o Estresse individual. Ao atingir 100, o personagem entra em [color=#d8a7a7]Colapso[/color], inserindo traumas ([i]Eco do Pesadelo[/i]) no baralho — menos defesa, mais fúria.\n\n[b]Controles:[/b]\nTudo funciona com toque/clique único. No PC, teclas [b]1-8[/b] jogam cartas, [b]←/→[/b] inspecionam a mão, [b]Tab[/b] alterna alvo, [b]Q/W/E[/b] usam as Supremas, [b]Espaço/Enter[/b] encerram o turno e [b]Esc[/b] fecha a ajuda."
	vb.add_child(body)

	var close_btn := Button.new()
	close_btn.custom_minimum_size = Vector2(180, 42)
	close_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	close_btn.text = "Fechar"
	ThemeUI.style_button(close_btn, Color(0.105, 0.086, 0.068), ThemeUI.COL_GOLD)
	close_btn.pressed.connect(func():
		help_panel.visible = false
		menu_shade.visible = false
	)
	vb.add_child(close_btn)


# 5.30: entrada do menu - painel surge da nevoa e itens em cascata;
# hover dos botoes com brilho dourado suave. Movimento reduzido: instantaneo.
func _animate_entrance530() -> void:
	if _card530 == null or _vb530 == null:
		return
	for ch in _vb530.get_children():
		if ch is Button:
			var b := ch as Button
			b.mouse_entered.connect(func() -> void:
				if not b.disabled:
					AudioManager.play("hover", 0.03)
				if GameState.reduced_motion or b.disabled:
					return
				var tw := create_tween()
				tw.tween_property(b, "modulate", Color(1.14, 1.08, 0.96), 0.14))
			b.mouse_exited.connect(func() -> void:
				var tw := create_tween()
				tw.tween_property(b, "modulate", Color.WHITE, 0.18))
	if GameState.reduced_motion:
		return
	_card530.modulate = Color(1, 1, 1, 0)
	var tw := create_tween()
	tw.tween_property(_card530, "modulate:a", 1.0, 0.55).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	var delay := 0.12
	for ch in _vb530.get_children():
		var c := ch as Control
		if c == null:
			continue
		c.modulate = Color(1, 1, 1, 0)
		var t2 := create_tween()
		t2.tween_interval(delay)
		t2.tween_property(c, "modulate:a", 1.0, 0.38).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		delay += 0.07
