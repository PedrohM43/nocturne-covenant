extends Control

signal room_finished
signal hud_dirty

var shop_cards: Array = []
var shop_relics: Array = []
var shop_gifts: Array = []
var remove_cost: int = 55
var remove_used: bool = false
var status_lbl: Label
var content_box: HBoxContainer
var remove_modal: PanelContainer
var _frame_cnt: int = 0
var _screenshot_done: bool = false
var _shop_revealed: bool = false
var _finished: bool = false # 5.93.1 (D07)


func _ready() -> void:
	_roll_inventory()
	_build_ui()


var _shot_t: float = 0.0
func _process(_delta: float) -> void:
	_frame_cnt += 1
	_shot_t += _delta
	# 5.42: captura apos o reveal escalonado (frames rapidos nao bastam).
	if GameState.cli_screenshot_target != "" and not _screenshot_done and _shot_t >= 1.4:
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


func _roll_inventory() -> void:
	shop_cards = CardDB.get_reward_choices(GameState.selected_squad, 3)
	for c in shop_cards:
		c["price"] = 45 + int(c["cost"]) * 15

	var rkeys: Array = []
	var rweights: Array = []
	for rk in TownDB.RELICS.keys():
		if not GameState.relics.has(rk):
			rkeys.append(rk)
			rweights.append(TownDB.relic_weight(String(rk)))
	for i in range(mini(2, rkeys.size())):
		var total := 0
		for w in rweights:
			total += int(w)
		var roll := randi() % total
		var acc := 0
		var chosen := 0
		for j in range(rkeys.size()):
			acc += int(rweights[j])
			if roll < acc:
				chosen = j
				break
		shop_relics.append(TownDB.RELICS[String(rkeys[chosen])].duplicate(true))
		rkeys.remove_at(chosen)
		rweights.remove_at(chosen)

	var gkeys := TownDB.GIFTS.keys()
	gkeys.shuffle()
	for i in range(mini(2, gkeys.size())):
		shop_gifts.append(TownDB.GIFTS[String(gkeys[i])].duplicate(true))


func _build_ui() -> void:
	var bg := TextureRect.new()
	bg.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	bg.texture = ThemeUI.load_tex_safe("res://assets/backgrounds/mist_merchant.webp")
	add_child(bg)

	var shade := ColorRect.new()
	shade.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	# Veu de void no lugar da chapa marrom: o fundo do mercador atravessa.
	shade.color = UITokens.with_alpha(UITokens.PLANE_VOID, 0.55)
	add_child(shade)

	var vb := VBoxContainer.new()
	vb.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	vb.offset_left = 24
	vb.offset_right = -24
	vb.offset_top = 18
	vb.offset_bottom = -18
	vb.add_theme_constant_override("separation", 12)
	add_child(vb)

	var top := HBoxContainer.new()
	vb.add_child(top)
	var hdr := Label.new()
	hdr.text = "◈ MERCADOR DA NÉVOA"
	hdr.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ThemeUI.header(hdr, 22, UITokens.TEXT)
	top.add_child(hdr)

	status_lbl = Label.new()
	status_lbl.add_theme_font_size_override("font_size", 15)
	status_lbl.add_theme_color_override("font_color", UITokens.TEXT_2)
	top.add_child(status_lbl)

	var leave_btn := Button.new()
	leave_btn.custom_minimum_size = Vector2(180, 42)
	leave_btn.text = "Sair do Mercador"
	# Unico CTA da tela: ouro reservado a ele.
	ThemeUI.role_button(leave_btn, true)
	leave_btn.pressed.connect(func():
		if _finished:
			return
		_finished = true
		leave_btn.disabled = true
		room_finished.emit()
	)
	top.add_child(leave_btn)

	content_box = HBoxContainer.new()
	content_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	content_box.add_theme_constant_override("separation", 14)
	vb.add_child(content_box)

	_build_remove_modal()
	_refresh_shop()


func _refresh_shop() -> void:
	hud_dirty.emit()
	status_lbl.text = "Seus Estilhaços: %d   " % GameState.shards
	for c in content_box.get_children():
		c.queue_free()
	# A entrada escalonada é só da primeira montagem; comprar algo não pode
	# reanimar a loja inteira.
	var animate := not _shop_revealed
	_shop_revealed = true

	# Coluna 1: Cartas
	var col_cards := _make_col("CARTAS DO ESQUADRÃO")
	for i in range(shop_cards.size()):
		var card: Dictionary = shop_cards[i]
		var price := int(card["price"])
		var sold := bool(card.get("_sold", false))
		var btn := Button.new()
		btn.custom_minimum_size = Vector2(0, 96)
		btn.disabled = sold or GameState.shards < price
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		ThemeUI.style_button(btn)

		var row := HBoxContainer.new()
		row.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
		row.offset_left = 8
		row.offset_right = -8
		row.offset_top = 6
		row.offset_bottom = -6
		row.add_theme_constant_override("separation", 8)
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		btn.add_child(row)

		var card_art := "res://assets/cards/%s.webp" % String(card.get("id", ""))
		if ResourceLoader.exists(card_art):
			var cap := TextureRect.new()
			cap.custom_minimum_size = Vector2(60, 0)
			cap.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			cap.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
			cap.texture = ThemeUI.load_tex_safe(card_art)
			cap.mouse_filter = Control.MOUSE_FILTER_IGNORE
			row.add_child(cap)

		var clbl := Label.new()
		clbl.text = (" [VENDIDO]" if sold else "[%d ◈]  %s (%d PA)\n%s" % [price, card["name"], int(card["cost"]), card["desc"]])
		clbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		clbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		clbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(clbl)
		var idx := i
		btn.pressed.connect(func():
			# 5.93.1 (D07): revalidar no handler; sinal duplicado nao debita 2x.
			if bool(shop_cards[idx].get("_sold", false)):
				return
			shop_cards[idx]["_sold"] = true
			btn.disabled = true
			if not GameState.spend_shards(price):
				shop_cards[idx]["_sold"] = false
				_refresh_shop()
				return
			AudioManager.play("chime")
			var copy: Dictionary = (shop_cards[idx] as Dictionary).duplicate(true)
			copy.erase("_sold")
			copy.erase("price")
			GameState.run_deck.append(copy)
			_refresh_shop()
		)
		col_cards.add_child(btn)
		_reveal_row(btn, i, animate)

	# Coluna 2: Reliquias & Servico
	var col_rel := _make_col("RELÍQUIAS E PURIFICAÇÃO")
	for i in range(shop_relics.size()):
		var rel: Dictionary = shop_relics[i]
		var price := int(rel["price"])
		var sold := bool(rel.get("_sold", false))
		var btn := Button.new()
		btn.custom_minimum_size = Vector2(0, 96)
		btn.disabled = sold or GameState.shards < price
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		ThemeUI.style_button(btn)

		var rrow := HBoxContainer.new()
		rrow.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
		rrow.offset_left = 8
		rrow.offset_right = -8
		rrow.offset_top = 6
		rrow.offset_bottom = -6
		rrow.add_theme_constant_override("separation", 8)
		rrow.mouse_filter = Control.MOUSE_FILTER_IGNORE
		btn.add_child(rrow)

		var relic_art := "res://assets/relics/%s.webp" % String(rel.get("id", ""))
		if ResourceLoader.exists(relic_art):
			var rcap := TextureRect.new()
			rcap.custom_minimum_size = Vector2(56, 56)
			rcap.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			rcap.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			rcap.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
			rcap.texture = ThemeUI.load_tex_safe(relic_art)
			rcap.mouse_filter = Control.MOUSE_FILTER_IGNORE
			rrow.add_child(rcap)

		var rtext := Label.new()
		rtext.text = (" [VENDIDO]" if sold else "[%d ◈]  %s\n%s" % [price, rel["name"], rel["desc"]])
		rtext.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		rtext.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		rtext.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		rtext.mouse_filter = Control.MOUSE_FILTER_IGNORE
		rrow.add_child(rtext)
		var idx := i
		btn.pressed.connect(func():
			if bool(shop_relics[idx].get("_sold", false)) or GameState.relics.has(String(shop_relics[idx]["id"])):
				_refresh_shop()
				return
			shop_relics[idx]["_sold"] = true
			btn.disabled = true
			if not GameState.spend_shards(price):
				shop_relics[idx]["_sold"] = false
				_refresh_shop()
				return
			AudioManager.play("chime")
			GameState.add_relic(String(shop_relics[idx]["id"]))
			_refresh_shop()
		)
		col_rel.add_child(btn)
		_reveal_row(btn, shop_cards.size() + i, animate)

	var rem_btn := Button.new()
	rem_btn.custom_minimum_size = Vector2(0, 82)
	rem_btn.disabled = remove_used or GameState.shards < remove_cost or GameState.run_deck.size() <= 5
	rem_btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
	rem_btn.text = "[EXPURGADO]" if remove_used else "[%d ◈]  Expurgar 1 Carta do Baralho\nRemove permanentemente uma carta fraca ou Trauma." % remove_cost
	rem_btn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	# Expurgar e destrutivo: vermelho no fundo, fio neutro (sem ouro).
	ThemeUI.style_button(rem_btn, UITokens.with_alpha(UITokens.HP_ENEMY, 0.30))
	rem_btn.pressed.connect(_open_remove_modal)
	col_rel.add_child(rem_btn)
	_reveal_row(rem_btn, shop_cards.size() + shop_relics.size(), animate)

	# Coluna 3: Presentes para a Town
	var col_gifts := _make_col("PRESENTES PARA V\u00c9SPERA")
	for i in range(shop_gifts.size()):
		var g: Dictionary = shop_gifts[i]
		var price := int(g["price"])
		var sold := bool(g.get("_sold", false))
		var btn := Button.new()
		btn.custom_minimum_size = Vector2(0, 82)
		btn.disabled = sold or GameState.shards < price
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		btn.text = (" [COMPRADO]" if sold else "[%d ◈]  %s \u00b7 %s\n%s" % [price, g["name"], String(g.get("rarity", "")), g["desc"]])
		btn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		ThemeUI.style_button(btn)
		var idx := i
		btn.pressed.connect(func():
			if bool(shop_gifts[idx].get("_sold", false)):
				return
			shop_gifts[idx]["_sold"] = true
			btn.disabled = true
			if not GameState.spend_shards(price):
				shop_gifts[idx]["_sold"] = false
				_refresh_shop()
				return
			AudioManager.play("chime")
			GameState.add_gift(String(shop_gifts[idx]["id"]), 1)
			GameState.run_gifts_earned.append(String(shop_gifts[idx]["id"]))
			_refresh_shop()
		)
		col_gifts.add_child(btn)
		_reveal_row(btn, shop_cards.size() + shop_relics.size() + 1 + i, animate)
	if shop_gifts.is_empty():
		var empty535 := Label.new()
		empty535.text = "O mercador n\u00e3o trouxe presentes nesta visita."
		empty535.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		ThemeUI.apply_label(empty535, "meta", UITokens.TEXT_2)
		col_gifts.add_child(empty535)


func _make_col(title: String) -> VBoxContainer:
	var p := PanelContainer.new()
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	# Altura pelo conteudo: esticada ate o rodape sobrava vidro vazio sob os itens.
	p.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	p.add_theme_stylebox_override("panel",
		ThemeUI.role_panel(UITokens.with_alpha(UITokens.PLANE_VOID, 0.62)))
	content_box.add_child(p)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)
	p.add_child(vb)
	var l := Label.new()
	l.text = title
	ThemeUI.apply_label(l, "meta", UITokens.TEXT_2)
	vb.add_child(l)
	return vb


func _build_remove_modal() -> void:
	remove_modal = PanelContainer.new()
	remove_modal.visible = false
	remove_modal.set_anchors_and_offsets_preset(PRESET_CENTER)
	remove_modal.custom_minimum_size = Vector2(760, 460)
	remove_modal.offset_left = -380
	remove_modal.offset_right = 380
	remove_modal.offset_top = -230
	remove_modal.offset_bottom = 230
	remove_modal.add_theme_stylebox_override("panel",
		ThemeUI.role_panel(UITokens.with_alpha(UITokens.PLANE_VOID, 0.94)))
	add_child(remove_modal)


func _open_remove_modal() -> void:
	# 5.93.1 (D07): revalidar ao abrir, nao so na montagem do botao.
	if remove_used or GameState.shards < remove_cost or GameState.run_deck.size() <= 5:
		_refresh_shop()
		return
	for c in remove_modal.get_children():
		c.queue_free()
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 8)
	remove_modal.add_child(vb)

	var top := HBoxContainer.new()
	vb.add_child(top)
	var lbl := Label.new()
	lbl.text = "Escolha 1 carta para expurgar (%d Estilhaços):" % remove_cost
	lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lbl.add_theme_font_size_override("font_size", 16)
	lbl.add_theme_color_override("font_color", UITokens.TEXT)
	top.add_child(lbl)

	var close := Button.new()
	close.custom_minimum_size = Vector2(110, 40)
	close.text = "Cancelar"
	ThemeUI.style_button(close)
	close.pressed.connect(func(): remove_modal.visible = false)
	top.add_child(close)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vb.add_child(scroll)

	var grid := GridContainer.new()
	grid.columns = 3
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	scroll.add_child(grid)

	for i in range(GameState.run_deck.size()):
		var c: Dictionary = GameState.run_deck[i]
		var btn := Button.new()
		btn.custom_minimum_size = Vector2(220, 62)
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		btn.text = "%s (%d PA)\n%s" % [String(c["name"]), int(c["cost"]), String(c["desc"])]
		ThemeUI.style_button(btn)
		var idx := i
		btn.pressed.connect(func():
			# 5.93.1 (D07): sem revalidacao o 2o disparo expurgava outra carta.
			if remove_used or idx >= GameState.run_deck.size() or GameState.run_deck.size() <= 5:
				return
			remove_used = true
			btn.disabled = true
			if not GameState.spend_shards(remove_cost):
				remove_used = false
				_refresh_shop()
				return
			GameState.run_deck.remove_at(idx)
			remove_modal.visible = false
			_refresh_shop()
		)
		grid.add_child(btn)

	remove_modal.visible = true


# Entrada curta da loja: as linhas surgem em cascata na primeira montagem.
func _reveal_row(node: Control, idx: int, animate: bool) -> void:
	if not animate:
		return
	node.modulate = Color(1, 1, 1, 0.0)
	var tw := node.create_tween()
	tw.tween_interval(0.05 * float(idx))
	tw.tween_property(node, "modulate:a", 1.0, 0.16)
