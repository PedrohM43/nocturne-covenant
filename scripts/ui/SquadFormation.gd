extends HBoxContainer
# Os três lugares da expedição são também a ordem das Supremas.
# Comparar nunca modifica o trio salvo nem cria cartas com UIDs aleatórios.

var selected := 1
var comparing := false
var cards_open := false
var departing := false
var shown: Array = []
var heroes: Array = []
var bonds: Dictionary
var elapsed := 0.0
var stage: Control
var crown: Control
var threads: Control
var embers: Control
var stage_title: Label
var stage_hint: Label
var reserve_photo: TextureRect
var reserve_name: Label
var reserve_role: Label
var reserve_button: Button
var details: VBoxContainer
var scroll: ScrollContainer
var card_button: Button
var action: Button
var error_label: Label


func _ready() -> void:
	name = "SquadFormation"
	add_theme_constant_override("separation", 18)
	var left := VBoxContainer.new()
	left.size_flags_horizontal = SIZE_EXPAND_FILL
	left.add_theme_constant_override("separation", 12)
	add_child(left)
	_build_stage(left)
	_build_reserve(left)
	_build_details()
	_refresh()
	_entrance()


func _text(parent: Control, value: String, px: int, color: Color, title := false) -> Label:
	var label := Label.new()
	label.text = value
	if title:
		label.add_theme_font_override("font", ThemeUI.title_font())
	label.add_theme_font_size_override("font_size", px)
	label.add_theme_color_override("font_color", color)
	label.mouse_filter = MOUSE_FILTER_IGNORE
	parent.add_child(label)
	return label


func _panel(parent: Control) -> PanelContainer:
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", ThemeUI.role_panel(UITokens.with_alpha(UITokens.PLANE_VOID, 0.86)))
	parent.add_child(panel)
	return panel


func _button(parent: Control, call: Callable, primary := false) -> Button:
	var b := Button.new()
	b.custom_minimum_size.y = 46
	ThemeUI.role_button(b, primary)
	b.pressed.connect(call)
	parent.add_child(b)
	return b


func _picture(parent: Control, tex: Texture2D) -> TextureRect:
	var pic := TextureRect.new()
	pic.texture = tex
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	pic.mouse_filter = MOUSE_FILTER_IGNORE
	parent.add_child(pic)
	return pic


func _build_stage(parent: Control) -> void:
	stage = Control.new()
	stage.size_flags_vertical = SIZE_EXPAND_FILL
	stage.clip_contents = true
	parent.add_child(stage)
	# Arte panorâmica sob o elenco. As brasas da cidade seguem visíveis.
	var bg := _picture(stage, ThemeUI.load_tex_safe("res://assets/city/02_city_master/city_vespera_clean.webp")) # 5.90 mesma pintura master do menu/abas
	bg.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	bg.modulate.a = 0.62
	var sky := _picture(stage, ThemeUI.vertical_fade(UITokens.PLANE_VOID, UITokens.CLEAR))
	sky.set_anchors_and_offsets_preset(PRESET_TOP_WIDE)
	sky.offset_bottom = 142
	sky.stretch_mode = TextureRect.STRETCH_SCALE
	crown = Control.new()
	crown.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	crown.mouse_filter = MOUSE_FILTER_IGNORE
	crown.draw.connect(_draw_crown.bind(crown))
	stage.add_child(crown)
	var layer := Control.new()
	layer.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	layer.mouse_filter = MOUSE_FILTER_IGNORE
	stage.add_child(layer)
	for i in range(3):
		var art := _picture(layer, null)
		art.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		var pres := CharacterPresentation.new()
		pres.signature_alpha = 0.85
		art.add_child(pres)
		heroes.append({"art": art, "pres": pres, "focus": 0.0, "cid": "", "arrival": 1.0})
	var dusk := _picture(stage, ThemeUI.vertical_fade(UITokens.CLEAR, UITokens.PLANE_VOID))
	dusk.set_anchors_and_offsets_preset(PRESET_BOTTOM_WIDE)
	dusk.offset_top = -210
	dusk.stretch_mode = TextureRect.STRETCH_SCALE
	threads = Control.new()
	threads.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	threads.mouse_filter = MOUSE_FILTER_IGNORE
	threads.draw.connect(_draw_bonds.bind(threads))
	stage.add_child(threads)
	var sparks := Control.new()
	sparks.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	sparks.mouse_filter = MOUSE_FILTER_IGNORE
	sparks.draw.connect(_draw_embers.bind(sparks))
	stage.add_child(sparks)
	embers = sparks
	for i in range(3):
		var pick := Button.new()
		pick.flat = true
		pick.mouse_default_cursor_shape = CURSOR_POINTING_HAND
		pick.add_theme_stylebox_override("focus", ThemeUI.focus_ring()) # 5.82
		for state in ["normal", "hover", "pressed", "disabled"]:
			pick.add_theme_stylebox_override(state, StyleBoxEmpty.new())
		pick.anchor_left = i / 3.0
		pick.anchor_right = (i + 1) / 3.0
		pick.anchor_bottom = 1.0
		pick.offset_top = 56
		pick.pressed.connect(_select.bind(i))
		stage.add_child(pick)
		var captions := VBoxContainer.new()
		captions.set_anchors_and_offsets_preset(PRESET_BOTTOM_WIDE)
		captions.offset_top = -93
		captions.mouse_filter = MOUSE_FILTER_IGNORE
		captions.add_theme_constant_override("separation", 0)
		pick.add_child(captions)
		var hero_name := _text(captions, "", 24, UITokens.TEXT, true)
		var job := _text(captions, "", 17, UITokens.TEXT_2)
		var stats := _text(captions, "", 14, UITokens.TEXT_2)
		for label in [hero_name, job, stats]:
			label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			label.add_theme_constant_override("outline_size", 3)
			label.add_theme_color_override("font_outline_color", UITokens.PLANE_VOID)
		heroes[i].merge({"pick": pick, "name": hero_name, "job": job, "stats": stats})
	stage_title = _text(stage, "", 21, UITokens.TEXT, true)
	stage_title.position = Vector2(18, 10)
	stage_hint = _text(stage, "", 15, UITokens.TEXT_2)
	stage_hint.set_anchors_and_offsets_preset(PRESET_TOP_WIDE)
	stage_hint.offset_top = 16
	stage_hint.offset_right = -18
	stage_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	stage.resized.connect(func():
		crown.queue_redraw()
		threads.queue_redraw())


func _build_reserve(parent: Control) -> void:
	var panel := _panel(parent)
	var row := HBoxContainer.new()
	panel.add_child(row)
	row.add_theme_constant_override("separation", 16)
	reserve_photo = _picture(row, null)
	reserve_photo.custom_minimum_size = Vector2(80, 86)
	reserve_photo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	var names := VBoxContainer.new()
	names.size_flags_horizontal = SIZE_EXPAND_FILL
	names.alignment = BoxContainer.ALIGNMENT_CENTER
	names.add_theme_constant_override("separation", 1)
	row.add_child(names)
	_text(names, "Reserva", 13, UITokens.ACCENT_LIGHT, true)
	reserve_name = _text(names, "", 19, UITokens.TEXT, true)
	reserve_role = _text(names, "", 15, UITokens.TEXT_2)
	reserve_button = _button(row, _toggle_preview)
	reserve_button.custom_minimum_size.x = 192
	reserve_button.size_flags_vertical = SIZE_SHRINK_CENTER


func _build_details() -> void:
	var panel := _panel(self)
	panel.custom_minimum_size.x = 370
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 9)
	panel.add_child(column)
	scroll = ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_vertical = SIZE_EXPAND_FILL
	column.add_child(scroll)
	details = VBoxContainer.new()
	details.size_flags_horizontal = SIZE_EXPAND_FILL
	details.add_theme_constant_override("separation", 5)
	scroll.add_child(details)
	error_label = _text(column, "", 14, UITokens.HP_ENEMY.lightened(0.5))
	error_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	error_label.hide()
	card_button = _button(column, _toggle_cards)
	action = _button(column, _accept, true)
	action.custom_minimum_size.y = 54


func _short(cid: String) -> String:
	return TownDB.get_character(cid)["short"]


func _reserve(squad: Array) -> String:
	for cid in TownDB.CHAR_ORDER:
		if not squad.has(cid):
			return cid
	return ""


func _select(i: int) -> void:
	if departing or selected == i:
		return
	selected = i
	AudioManager.play("ui_click")
	_refresh()


func _toggle_preview() -> void:
	if departing:
		return
	comparing = not comparing
	AudioManager.play("ui_click")
	_refresh()


func _toggle_cards() -> void:
	cards_open = not cards_open
	AudioManager.play("ui_click")
	_render_details()


func _accept() -> void:
	if departing or action.disabled:
		return
	if comparing:
		var previous := GameState.selected_squad
		GameState.selected_squad = shown.duplicate()
		if not GameState.save_game():
			GameState.selected_squad = previous
			error_label.text = GameState.save_error
			error_label.show()
			return
		AudioManager.play("chime")
		comparing = false
		_refresh()
		# O mesmo botão volta a iniciar uma expedição. Ignore o segundo
		# toque da confirmação até o jogador conseguir ler o novo resumo.
		action.disabled = true
		create_tween().tween_callback(action.set_disabled.bind(false)).set_delay(0.45)
		return
	departing = true
	action.disabled = true
	AudioManager.play("card_play")
	# 5.93.1 (D04): se o checkpoint inicial nao gravou, nao entra na Espiral
	# fingindo que gravou; o jogador pode tentar de novo.
	if not GameState.start_new_run():
		departing = false
		action.disabled = false
		error_label.text = GameState.save_error
		error_label.show()
		return
	get_tree().change_scene_to_file("res://scenes/RunScene.tscn")


func _refresh() -> void:
	error_label.hide()
	shown = GameState.selected_squad.duplicate()
	var spare := _reserve(shown)
	if comparing:
		shown[selected] = spare
	bonds = GameState.get_squad_synergy_summary(shown)
	stage_title.text = "Prévia da troca" if comparing else "Formação do esquadrão"
	stage_hint.text = "Escolha quem sai ou confirme a troca" if comparing else "Selecione um herói para ver suas cartas ou trocá-lo"
	if not comparing and GameState.can_retry_sentinel():
		stage_hint.text = "Próxima luta na escada do cais    ·    Sentinela Oca"
	for i in range(3):
		var hb: Dictionary = heroes[i]
		var cid := String(shown[i])
		var ch := TownDB.get_character(cid)
		var art: TextureRect = hb.art
		if hb.cid != cid:
			var entering: bool = hb.cid != ""
			if entering:
				_depart_slot(art, hb.arrival)
			hb.cid = cid
			art.texture = ThemeUI.load_tex_safe("res://assets/portraits/cut/%s.webp" % cid)
			art.material = ThemeUI.hero_material(cid, ch, 1)
			(hb.pres as CharacterPresentation).setup(cid, art, "stage", i)
			if entering:
				_entrance_slot(i)
		var slot_mood := CharacterExpressions.resolve_formation_mood(cid, i == selected)
		(hb.pres as CharacterPresentation).set_mood(slot_mood)
		hb.name.text = ch.short
		hb.name.add_theme_color_override("font_color", UITokens.ACCENT_LIGHT if selected == i else UITokens.TEXT)
		hb.job.text = ch.role
		hb.job.add_theme_color_override("font_color", ch.accent.lightened(0.55))
		hb.stats.text = "Afeição %d   ·   Inimizade %d" % [GameState.get_affection(cid), GameState.get_rivalry(cid)]
		hb.pick.tooltip_text = ch.title
		hb.pick.accessibility_name = "Posição %d, %s" % [i + 1, ch.short]
	heroes[selected].art.move_to_front()
	crown.queue_redraw()
	threads.queue_redraw()
	var bench := _reserve(shown)
	var reserve := TownDB.get_character(bench)
	reserve_photo.texture = CharacterExpressions.portrait_for(reserve, CharacterExpressions.resolve_formation_mood(bench, false))
	reserve_name.text = reserve.short + "   ·   " + reserve.title
	reserve_role.text = "%s   •   Afeição %d   •   Inimizade %d" % [reserve.role, GameState.get_affection(bench), GameState.get_rivalry(bench)]
	reserve_button.text = "Cancelar troca" if comparing else "Trocar %s por %s" % [_short(shown[selected]), _short(bench)]
	action.text = "Confirmar troca" if comparing else "Entrar na Espiral"
	_render_details()


func _depart_slot(art: TextureRect, alpha: float) -> void:
	if GameState.reduced_motion:
		return
	# O material antigo permanece com o retrato que sai.
	var old := _picture(art.get_parent(), art.texture)
	old.material = art.material
	old.position = art.position
	old.size = art.size
	old.pivot_offset = art.pivot_offset
	old.scale = art.scale
	var mat := old.material as ShaderMaterial
	var tw := old.create_tween().set_parallel()
	tw.tween_property(old, "position:y", old.position.y + 20.0, 0.20).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	if mat:
		tw.tween_method(func(a: float): mat.set_shader_parameter("alpha_mul", a),
			alpha, 0.0, 0.20)
	else:
		tw.tween_property(old, "modulate:a", 0.0, 0.20)
	tw.chain().tween_callback(old.queue_free)


func _entrance() -> void:
	for i in range(3):
		_entrance_slot(i, 0.0 if GameState.reduced_motion else i * 0.045)


func _entrance_slot(i: int, delay := 0.0) -> void:
	var hb: Dictionary = heroes[i]
	if hb.has("tween"):
		hb.tween.kill()
	if GameState.reduced_motion:
		hb.arrival = 1.0
		return
	hb.arrival = 0.0
	var tw := create_tween()
	hb.tween = tw
	tw.tween_method(func(t: float): hb.arrival = t, 0.0, 1.0, 0.26).set_delay(delay).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	var red := GameState.reduced_motion
	if not red:
		elapsed += delta
		embers.queue_redraw()
	var h := maxf(1.0, minf(stage.size.y - 130.0, stage.size.x * 0.45))
	for i in range(3):
		var hb: Dictionary = heroes[i]
		var art: TextureRect = hb.art
		var pres: CharacterPresentation = hb.pres
		var is_sel := i == selected
		pres.set_mood(CharacterExpressions.resolve_formation_mood(String(hb.cid), is_sel))
		pres.step(delta, 1.0 if is_sel else 0.0, 0.0, false, pres.rig_active)
		var f := pres.focus_val
		hb.focus = f
		var enter := 1.0 if red else float(hb.arrival)
		art.size = Vector2(h * 0.75, h)
		art.pivot_offset = Vector2(art.size.x * 0.5, h)
		var enter_y := 0.0 if red else (1.0 - enter) * 26.0
		art.position = Vector2(stage.size.x * (i + 0.5) / 3.0 - art.size.x * 0.5,
			stage.size.y - 78 - h + enter_y)
		var sc := 0.94 if red else (0.90 + f * 0.095) * (0.96 + 0.04 * enter)
		art.scale = Vector2.ONE * sc
		var mat := art.material as ShaderMaterial
		if mat:
			mat.set_shader_parameter("focus", f)
			mat.set_shader_parameter("dim", 0.86 + f * 0.14) # 5.45: nao-selecionado menos escuro
			mat.set_shader_parameter("alpha_mul", 0.0 if pres.rig_active else enter)
		else:
			art.modulate.a = enter
		if pres.rig_active:
			pres.sync_stage_state("focus" if is_sel else "rest", "", 0.0, 0.52, 0.86 + f * 0.14, 0.0, f, enter)


# Movimento determinístico. Contemplar a formação não altera os sorteios da partida.
func _draw_embers(c: Control) -> void:
	if GameState.reduced_motion:
		return
	for i in range(26):
		var u := fposmod(i * 0.618 + elapsed * (0.006 + i % 4 * 0.002), 1.0)
		var t := fposmod(i * 0.383 + elapsed * (0.07 + i % 5 * 0.013), 1.0)
		var point := Vector2(u * c.size.x + sin(elapsed + i) * 7, (1.0 - t) * (c.size.y - 176) + 54)
		var light := UITokens.ACCENT_LIGHT if i % 3 else UITokens.ARCANE.lightened(0.5)
		c.draw_circle(point, 1.0 + (i % 3) * 0.28, UITokens.with_alpha(light, 0.64 * sin(t * PI)), true, -1, true)


func _draw_crown(c: Control) -> void:
	var center := Vector2(c.size.x * (selected + 0.5) / 3.0, c.size.y * 0.485)
	var r := minf(c.size.x * 0.147, c.size.y * 0.336)
	var gold := UITokens.with_alpha(UITokens.ACCENT_LIGHT, 0.68)
	var line := UITokens.with_alpha(UITokens.ACCENT, 0.34)
	c.draw_arc(center, r, 0, TAU, 144, gold, 1.2, true)
	c.draw_arc(center, r + 7, 0, TAU, 144, line, 1.0, true)
	for j in range(48):
		var dir := Vector2.from_angle(j * TAU / 48.0)
		c.draw_line(center + dir * (r + 7), center + dir * (r + (16 if j % 4 == 0 else 10)), gold, 1.0, true)


func _draw_bonds(c: Control) -> void:
	var base := c.size.y - 102.0
	var width := c.size.x / 3.0
	if shown.is_empty():
		return
	for pair in bonds.pairs:
		var a := shown.find(pair.a)
		var b := shown.find(pair.b)
		var x1 := width * (a + 0.5)
		var x2 := width * (b + 0.5)
		var amount := int(pair.bond)
		var col := UITokens.TEXT_3
		if amount > 0:
			col = UITokens.HP_ALLY.lightened(0.34)
		elif amount < 0:
			col = UITokens.HP_ENEMY.lightened(0.34)
		var strong: bool = (amount > 0 and bonds.harmony) or (amount < 0 and bonds.tension) or amount >= 35
		var path := PackedVector2Array()
		for j in range(41):
			var t := float(j) / 40
			var rise := 4.0 * t * (1.0 - t) * (32.0 if b - a == 2 else 7.0)
			path.append(Vector2(lerpf(x1, x2, t), base - rise))
		c.draw_polyline(path, UITokens.with_alpha(col, 0.94 if strong else 0.55), 2.0 if strong else 1.0, true)
	for i in range(3):
		var x := width * (i + 0.5)
		var r := 7 if i == selected else 4
		var color := UITokens.ACCENT_LIGHT if i == selected else UITokens.TEXT_2
		c.draw_colored_polygon(PackedVector2Array([Vector2(x, base-r), Vector2(x+r, base), Vector2(x, base+r), Vector2(x-r, base)]), color)


func _rule() -> void:
	var line := ColorRect.new()
	line.custom_minimum_size.y = 1
	line.color = ThemeUI.COL_BORDER
	details.add_child(line)


func _note(value: String, col: Color) -> void:
	var line := _text(details, value, 16, col)
	line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART


func _render_details() -> void:
	for child in details.get_children():
		details.remove_child(child)
		child.queue_free()
	scroll.scroll_vertical = 0
	var cid := String(shown[selected])
	card_button.text = "Voltar ao resumo" if cards_open else "Ver cartas de %s" % _short(cid)
	if cards_open:
		_cards(cid)
		return
	_text(details, "Após a troca" if comparing else "Resumo da expedição", 19, UITokens.ACCENT_LIGHT, true)
	var forge := GameState.get_building_level("memory_forge")
	var count := 1 if bonds.synergy_card != "" else 0
	for member in shown:
		count += CardDB.STARTER_DECKS[member].size()
	var metrics := HBoxContainer.new()
	details.add_child(metrics)
	for metric in [["PV", GameState.calculate_expected_max_hp(shown)], ["Cartas", count], ["Estilhaços", 65 + forge * 20]]:
		var box := VBoxContainer.new()
		box.size_flags_horizontal = SIZE_EXPAND_FILL
		box.add_theme_constant_override("separation", 0)
		metrics.add_child(box)
		_text(box, str(metric[1]), 26, UITokens.TEXT, true)
		_text(box, metric[0], 15, UITokens.TEXT_2)
	if comparing:
		var baseline := GameState.get_squad_synergy_summary()
		var delta_hp := GameState.calculate_expected_max_hp(shown) - GameState.calculate_expected_max_hp()
		var diff := int(bonds.total_bond) - int(baseline.total_bond)
		var delta_cards := int(bonds.synergy_card != "") - int(baseline.synergy_card != "")
		_note("%s → %s   •   %+d PV   •   %+d vínculo" % [_short(GameState.selected_squad[selected]), _short(cid), delta_hp, diff], UITokens.ACCENT_LIGHT)
		var changes := PackedStringArray()
		for effect in ["harmony", "tension"]:
			if baseline[effect] != bonds[effect]:
				var tag := "Harmonia" if effect == "harmony" else "Tensão"
				changes.append(("Ganha " if bonds[effect] else "Perde ") + tag)
		if delta_cards != 0:
			changes.append("%+d carta" % delta_cards)
		if baseline.synergy_card != "" and baseline.synergy_card != bonds.synergy_card:
			changes.append("Sai " + CardDB.CARDS[baseline.synergy_card].name)
		if baseline.date_char != bonds.date_char:
			changes.append("Ganha a bênção" if bonds.date_char != "" else "Perde a bênção")
		if not changes.is_empty():
			_note("  ·  ".join(changes), UITokens.TEXT)
	_rule()
	_text(details, "Vínculos   /   %+d" % bonds.total_bond, 16, UITokens.TEXT, true)
	var synergy_source := ""
	for pair in bonds.pairs:
		var row := HBoxContainer.new()
		details.add_child(row)
		var names := "%s  ↔  %s" % [_short(pair.a), _short(pair.b)]
		if GameState.pair_key(pair.a, pair.b) == bonds.synergy_pair:
			synergy_source = names
		var amount := int(pair.bond)
		var label := _text(row, names, 16, UITokens.TEXT)
		label.size_flags_horizontal = SIZE_EXPAND_FILL
		var tint := UITokens.HP_ALLY if amount >= 0 else UITokens.HP_ENEMY
		_text(row, "%+d" % amount, 16, tint.lightened(0.44))
	_rule()
	_text(details, "Efeitos do trio", 16, UITokens.TEXT, true)
	if bonds.harmony:
		_note("Harmonia  •  +8 de Escudo ao entrar em combate.", UITokens.HP_ALLY.lightened(0.47))
	if bonds.tension:
		_note("Tensão  •  +2 de dano. Alternar rivais pode gerar +8 de Estresse.", UITokens.HP_ENEMY.lightened(0.5))
	if not bonds.harmony and not bonds.tension:
		_note("Equilíbrio  •  Sem Harmonia ou Tensão.", UITokens.TEXT_2)
	if not bonds.harmony:
		var missing := 20 - int(bonds.total_bond)
		_note("Com +%d de vínculo, o trio ganha 8 de Escudo." % missing, UITokens.TEXT_2)
	if bonds.synergy_card != "":
		_note("%s  •  %s" % [synergy_source, CardDB.CARDS[bonds.synergy_card].name], UITokens.ARCANE.lightened(0.55))
	if bonds.date_char != "":
		_note("Bênção de %s  •  +%d de dano e escudo. +1 carta no primeiro turno." % [_short(bonds.date_char), GameState.date_bonus()], UITokens.ACCENT_LIGHT)
	elif GameState.date_blessing_char != "":
		_note("Bênção inativa. %s está na reserva." % _short(GameState.date_blessing_char), UITokens.TEXT_2)
	for rival in bonds.dark_pact_chars:
		_note("Pacto de %s  •  Cartas sombrias custam 0 PA." % _short(rival), UITokens.HP_ENEMY.lightened(0.5))
	if forge:
		_note("Forja  •  %d melhorias aleatórias no baralho." % forge, UITokens.TEXT_2)
	if not comparing:
		_rule()
		var ch := TownDB.get_character(cid)
		_text(details, ch.short + "   /   " + ch.title, 15, ch.accent.lightened(0.57), true)
		_note("Suprema  •  " + ch.ego_skill.name, UITokens.TEXT)
		_note(ch.ego_skill.desc, UITokens.TEXT_2)


func _cards(cid: String) -> void:
	var ch := TownDB.get_character(cid)
	_text(details, ch.short + "   /   Cartas iniciais", 18, UITokens.ACCENT_LIGHT, true)
	var counts := {}
	for id in CardDB.STARTER_DECKS[cid]:
		counts[id] = int(counts.get(id, 0)) + 1
	for id in counts:
		var card: Dictionary = CardDB.CARDS[id]
		_rule()
		var line := HBoxContainer.new()
		line.add_theme_constant_override("separation", 10)
		details.add_child(line)
		var art := _picture(line, ThemeUI.load_tex_safe("res://assets/cards/%s.webp" % id))
		art.custom_minimum_size = Vector2(52, 72)
		art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		var lines := VBoxContainer.new()
		lines.size_flags_horizontal = SIZE_EXPAND_FILL
		line.add_child(lines)
		var copies := "  ×%d" % counts[id] if counts[id] > 1 else ""
		_text(lines, "%d PA  •  %s%s" % [card.cost, card.name, copies], 16, UITokens.TEXT)
		var desc := _text(lines, card.desc, 15, UITokens.TEXT_2)
		desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_rule()
	_note("Suprema  •  " + ch.ego_skill.name, ch.accent.lightened(0.5))
	_note(ch.ego_skill.desc, UITokens.TEXT_2)
