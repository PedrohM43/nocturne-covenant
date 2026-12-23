extends Control

signal room_finished
signal hud_dirty

var main_box: VBoxContainer
var upgrade_box: VBoxContainer
var result_box: VBoxContainer
var result_lbl: Label
var _frame_cnt: int = 0
var _screenshot_done: bool = false
var _used: bool = false # 5.93.1 (D07): um beneficio por fogueira
var _finished: bool = false


func _ready() -> void:
	_build_ui()


func _process(_delta: float) -> void:
	_frame_cnt += 1
	if GameState.cli_screenshot_target != "" and not _screenshot_done and _frame_cnt >= 20:
		_screenshot_done = true
		_capture_screenshot()


func _capture_screenshot() -> void:
	var out := GameState.cli_screenshot_target
	GameState.cli_screenshot_target = ""
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	if img != null:
		img.save_png(out)
	get_tree().quit()


func _build_ui() -> void:
	var bg := TextureRect.new()
	bg.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	bg.texture = ThemeUI.load_tex_safe("res://assets/backgrounds/campfire_sanctuary.webp")
	add_child(bg)

	var shade := ColorRect.new()
	shade.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	# Veu de void: a chama e o santuario continuam visiveis atras do painel.
	shade.color = UITokens.with_alpha(UITokens.PLANE_VOID, 0.55)
	add_child(shade)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	add_child(center)

	var panel := PanelContainer.new()
	# Altura pelo conteudo: 480 fixo deixava ~215 px de vazio sob o ultimo botao.
	panel.custom_minimum_size = Vector2(780, 0)
	panel.add_theme_stylebox_override("panel",
		ThemeUI.role_panel(UITokens.with_alpha(UITokens.PLANE_VOID, 0.86)))
	center.add_child(panel)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 12)
	panel.add_child(vb)

	var hdr := Label.new()
	hdr.text = "FOGUEIRA DE REFÚGIO"
	ThemeUI.header(hdr, 24, UITokens.TEXT)
	vb.add_child(hdr)

	var sub := Label.new()
	sub.text = "Uma pequena chama resiste à névoa da Espiral. Escolha como preparar o esquadrão:"
	sub.add_theme_font_size_override("font_size", 15)
	sub.add_theme_color_override("font_color", UITokens.TEXT_2)
	vb.add_child(sub)

	main_box = VBoxContainer.new()
	main_box.add_theme_constant_override("separation", 10)
	vb.add_child(main_box)

	var heal_amt := maxi(15, int(round(float(GameState.squad_max_hp) * 0.30)))
	var btn_heal := Button.new()
	btn_heal.custom_minimum_size = Vector2(0, 56)
	btn_heal.text = "Descansar junto à Chama — Recupera +%d PV do esquadrão (30%% do máximo)" % heal_amt
	# Jade e a cor de cura (HP_ALLY): fica so como sinal, sem fio dourado.
	ThemeUI.style_button(btn_heal, UITokens.with_alpha(UITokens.HP_ALLY, 0.20),
		UITokens.with_alpha(UITokens.HP_ALLY, 0.45))
	btn_heal.pressed.connect(func():
		if _used:
			return
		_used = true
		AudioManager.play("chime")
		var gained := GameState.heal_squad(heal_amt)
		_finish("O calor aliviou os ferimentos do grupo (+%d PV)." % gained)
	)
	main_box.add_child(btn_heal)

	var btn_calm := Button.new()
	btn_calm.custom_minimum_size = Vector2(0, 56)
	btn_calm.text = "Acalmar Mentes — Reduz 45 de Estresse em todos e remove estado de COLAPSO"
	ThemeUI.style_button(btn_calm)
	btn_calm.pressed.connect(func():
		if _used:
			return
		_used = true
		AudioManager.play("chime")
		var before: Array = []
		for cid in GameState.selected_squad:
			before.append(int(GameState.stress.get(String(cid), 0)))
		GameState.reduce_all_stress(45, true)
		var deltas: Array = []
		for i in range(GameState.selected_squad.size()):
			deltas.append(int(before[i]) - int(GameState.stress.get(String(GameState.selected_squad[i]), 0)))
		var lo := 999
		var hi := 0
		for d in deltas:
			lo = mini(lo, int(d))
			hi = maxi(hi, int(d))
		var amt := str(hi) if lo == hi else "%d a %d" % [lo, hi]
		_finish("Você ancorou novamente a lucidez dos três Ressonadores (-%s Estresse, Colapso estabilizado)." % amt)
	)
	main_box.add_child(btn_calm)

	var btn_up := Button.new()
	btn_up.custom_minimum_size = Vector2(0, 56)
	btn_up.text = "Forjar Memória — Aprimorar (+) 1 carta do baralho"
	ThemeUI.style_button(btn_up)
	btn_up.pressed.connect(func():
		if not _used:
			_open_upgrade_picker()
	)
	main_box.add_child(btn_up)

	upgrade_box = VBoxContainer.new()
	upgrade_box.visible = false
	upgrade_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	upgrade_box.add_theme_constant_override("separation", 8)
	vb.add_child(upgrade_box)

	result_box = VBoxContainer.new()
	result_box.visible = false
	result_box.add_theme_constant_override("separation", 14)
	vb.add_child(result_box)

	result_lbl = Label.new()
	result_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	result_lbl.add_theme_font_size_override("font_size", 17)
	result_lbl.add_theme_color_override("font_color", UITokens.TEXT)
	result_box.add_child(result_lbl)

	var back := Button.new()
	back.custom_minimum_size = Vector2(220, 46)
	back.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	back.text = "Seguir para o Mapa"
	# CTA unico da sala.
	ThemeUI.role_button(back, true)
	back.pressed.connect(func():
		if _finished:
			return
		_finished = true
		back.disabled = true
		room_finished.emit()
	)
	result_box.add_child(back)


func _open_upgrade_picker() -> void:
	main_box.visible = false
	upgrade_box.visible = true
	for c in upgrade_box.get_children():
		c.queue_free()

	var top := HBoxContainer.new()
	upgrade_box.add_child(top)
	var lbl := Label.new()
	lbl.text = "Escolha uma carta para aprimorar:"
	lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lbl.add_theme_font_size_override("font_size", 15)
	lbl.add_theme_color_override("font_color", UITokens.TEXT_2)
	top.add_child(lbl)

	var cancel := Button.new()
	cancel.custom_minimum_size = Vector2(110, 40)
	cancel.text = "Voltar"
	ThemeUI.style_button(cancel)
	cancel.pressed.connect(func():
		upgrade_box.visible = false
		main_box.visible = true
	)
	top.add_child(cancel)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	upgrade_box.add_child(scroll)

	var grid := GridContainer.new()
	grid.columns = 2
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	scroll.add_child(grid)

	for i in range(GameState.run_deck.size()):
		var c: Dictionary = GameState.run_deck[i]
		if bool(c.get("upgraded", false)) or bool(c.get("trauma", false)):
			continue
		var up := CardDB.upgrade_card(c)
		var btn := Button.new()
		btn.custom_minimum_size = Vector2(320, 64)
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		btn.text = "%s  →  %s\n%s" % [String(c["name"]), String(up["name"]), String(up["desc"])]
		ThemeUI.style_button(btn)
		var idx := i
		btn.pressed.connect(func():
			if _used or idx >= GameState.run_deck.size() or bool(GameState.run_deck[idx].get("upgraded", false)) or bool(GameState.run_deck[idx].get("trauma", false)):
				return
			_used = true
			btn.disabled = true
			GameState.run_deck[idx] = CardDB.upgrade_card(GameState.run_deck[idx])
			upgrade_box.visible = false
			_finish("Carta aprimorada: %s!" % String(GameState.run_deck[idx]["name"]))
		)
		grid.add_child(btn)


func _finish(msg: String) -> void:
	main_box.visible = false
	upgrade_box.visible = false
	result_lbl.text = msg
	result_box.visible = true
	hud_dirty.emit()
