extends Control

signal node_selected(node_id: String)

var map_canvas: Control
const WatchJournal := preload("res://scripts/ui/WatchJournal.gd")
var journal: WatchJournal
var journal_button: Button
var page_button: Button
var forge_button: Button
var council_button: Button
var map_heading: Label
const EXPEDITION_TITLE := "MAPA DA ESPIRAL     ·     Escolha a próxima sala"
var node_positions: Dictionary = {}
var _screenshot_done: bool = false
var _frame_cnt: int = 0
var _t529: float = 0.0
var _avail_buttons529: Array = []


func _ready() -> void:
	_build_ui()


func _toggle_journal() -> void:
	journal.visible = not journal.visible
	map_canvas.visible = not journal.visible
	journal_button.text = "Voltar ao mapa" if journal.visible else "Caderno do Vigia"
	map_heading.text = "VÉSPERA     ·     Anotações do Vigia" if journal.visible else _map_title()
	if page_button != null:
		page_button.visible = journal.visible
	if forge_button != null:
		forge_button.visible = not journal.visible
	if council_button != null:
		council_button.visible = not journal.visible
	AudioManager.play("card_draw", 0.0)


func _map_title() -> String:
	if GameState.current_act == 1 and GameState.lantern_stage == "lit":
		return "LANTERNA DE ALDEN     ·     No próximo combate, cada carta acende um vidro."
	if GameState.current_act == 1 and GameState.lantern_stage == "seen":
		if GameState.can_visit_council():
			return "VÉSPERA     ·     O conselho aguarda sua ordem"
		if GameState.council_stage == "done":
			if GameState.tide_stage == "trail":
				return "O SAPATO ESQUERDO     ·     O sino responde na Fenda"
			if GameState.tide_stage == "done":
				return "ECOS DA MARÉ ZERO     ·     O desenho está no caderno"
			if GameState.witness_stage == "done":
				return "A TESTEMUNHA     ·     O bilhete de Sera está no caderno"
			if GameState.cistern_stage == "done":
				return "CISTERNA DOS ECOS     ·     Taverna após o 5º andar"
			var route := "Famílias na taverna" if GameState.watch_plan == "escort" else "Vigília nas janelas"
			return route + "     ·     Cisterna após o 4º andar"
		return "MAPA DA ESPIRAL     ·     Pista anotada no caderno do Vigia"
	return EXPEDITION_TITLE


func _flip_page() -> void:
	page_button.text = journal.next_page()
	AudioManager.play("card_draw", 0.0)


func _visit_council() -> void:
	if not GameState.can_visit_council():
		return
	council_button.disabled = true
	GameState.council_stage = "brief"
	GameState.save_checkpoint()
	get_tree().change_scene_to_file("res://scenes/Council.tscn")


func _visit_forge() -> void:
	if not GameState.can_visit_forge():
		return
	forge_button.disabled = true
	GameState.prologue_stage = "forge"
	GameState.save_checkpoint()
	get_tree().change_scene_to_file("res://scenes/FirstOrder.tscn")


func _map_button(bar: HBoxContainer, caption: String, action: Callable) -> Button:
	var b := Button.new()
	b.text = caption
	b.custom_minimum_size = Vector2(178, 34)
	b.add_theme_font_override("font", ThemeUI.body_font())
	b.add_theme_font_size_override("font_size", 19)
	ThemeUI.style_button(b, Color("1c2333"), Color("ba945e"))
	b.pressed.connect(action)
	bar.add_child(b)
	return b


func _unhandled_input(event: InputEvent) -> void:
	if journal != null and journal.visible and event.is_action_pressed("ui_cancel"):
		_toggle_journal()
		get_viewport().set_input_as_handled()


func _process(delta: float) -> void:
	_frame_cnt += 1
	# 5.29: pulso dos caminhos abertos + fluxo nas arestas ativas.
	if not GameState.reduced_motion:
		_t529 += delta
		var pulse := 0.86 + 0.14 * sin(_t529 * 2.6)
		for b in _avail_buttons529:
			if is_instance_valid(b):
				b.modulate = Color(pulse + 0.14, pulse + 0.12, pulse + 0.08)
		if map_canvas != null and _frame_cnt % 2 == 0:
			map_canvas.queue_redraw()
	if GameState.cli_screenshot_target != "" and not _screenshot_done and _frame_cnt >= 15:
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
	bg.texture = ThemeUI.act_background(GameState.current_act)
	add_child(bg)

	var shade := ColorRect.new()
	shade.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	# Veu de void: o mapa flutua sobre o palco em vez de tapar tudo.
	shade.color = UITokens.with_alpha(UITokens.PLANE_VOID, 0.50)
	add_child(shade)

	var hb := HBoxContainer.new()
	hb.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	hb.offset_left = 18
	hb.offset_right = -18
	hb.offset_top = 14
	hb.offset_bottom = -14
	hb.add_theme_constant_override("separation", 14)
	add_child(hb)

	# Painel do Mapa Ramificado
	var map_panel := PanelContainer.new()
	map_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	map_panel.add_theme_stylebox_override("panel", ThemeUI.make_panel_style(
		UITokens.with_alpha(UITokens.PLANE_VOID, 0.76),
		UITokens.with_alpha(UITokens.TEXT_3, 0.30), 4, 1))
	hb.add_child(map_panel)

	var mvb := VBoxContainer.new()
	mvb.add_theme_constant_override("separation", 6)
	map_panel.add_child(mvb)

	var mhdr_row := HBoxContainer.new()
	mhdr_row.alignment = BoxContainer.ALIGNMENT_CENTER
	mhdr_row.add_theme_constant_override("separation", 8)
	mvb.add_child(mhdr_row)

	var crest_path := "res://assets/ui/rift_crest.webp"
	if ResourceLoader.exists(crest_path):
		var crest := TextureRect.new()
		crest.custom_minimum_size = Vector2(34, 34)
		crest.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		crest.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		crest.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		crest.texture = ThemeUI.load_tex_safe(crest_path)
		mhdr_row.add_child(crest)

	var mhdr := Label.new()
	mhdr.text = "MAPA DA ESPIRAL (ESCOLHA A PRÓXIMA SALA — DO ANDAR 1 AO CHEFE)"
	var has_journal := GameState.prologue_stage == "recorded" and GameState.watch_order in GameState.WATCH_ORDERS
	if has_journal:
		map_heading = mhdr
		mhdr.text = _map_title()
	elif GameState.prologue_stage == "recorded" and GameState.runs_completed == 0 and GameState.current_act == 1 and GameState.current_floor == 1:
		mhdr.text = "MARGEM DO MAPA     •     Lúcia, do forno. Duas pontas queimadas, pela metade."
	mhdr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	mhdr.add_theme_font_size_override("font_size", 15)
	mhdr.add_theme_color_override("font_color", UITokens.TEXT_2)
	mhdr_row.add_child(mhdr)

	map_canvas = Control.new()
	map_canvas.size_flags_vertical = Control.SIZE_EXPAND_FILL
	map_canvas.draw.connect(_draw_map_edges)
	map_canvas.resized.connect(_layout_map_nodes)
	mvb.add_child(map_canvas)
	if has_journal:
		if GameState.can_visit_forge():
			forge_button = _map_button(mhdr_row, "Visitar a Forja", _visit_forge)
		if GameState.can_visit_council():
			council_button = _map_button(mhdr_row, "Reunir conselho", _visit_council)
		journal = WatchJournal.new()
		journal.size_flags_vertical = Control.SIZE_EXPAND_FILL
		journal.hide()
		mvb.add_child(journal)
		if not GameState.lantern_stage.is_empty():
			page_button = _map_button(mhdr_row, journal.next_title(), _flip_page)
			page_button.hide()
		journal_button = _map_button(mhdr_row, "Caderno do Vigia", _toggle_journal)

	# Painel Lateral: Esquadrao + Estresse + Legenda
	var side := PanelContainer.new()
	side.custom_minimum_size = Vector2(320, 0)
	side.add_theme_stylebox_override("panel",
		ThemeUI.role_panel(UITokens.with_alpha(UITokens.PLANE_VOID, 0.72)))
	hb.add_child(side)

	var svb := VBoxContainer.new()
	svb.add_theme_constant_override("separation", 10)
	side.add_child(svb)

	var shdr := Label.new()
	shdr.text = "ESTADO DO ESQUADRÃO"
	shdr.add_theme_font_size_override("font_size", 15)
	shdr.add_theme_color_override("font_color", UITokens.TEXT_2)
	svb.add_child(shdr)

	for cid in GameState.selected_squad:
		var ch := TownDB.get_character(String(cid))
		var st_val := int(GameState.stress.get(String(cid), 0))
		var is_bd := GameState.is_in_breakdown(String(cid))
		var card := PanelContainer.new()
		# Fio neutro; so o colapso mantem vermelho (estado, nao identidade).
		card.add_theme_stylebox_override("panel", ThemeUI.make_panel_style(
			UITokens.PLANE_CARD,
			UITokens.with_alpha(UITokens.HP_ENEMY, 0.75) if is_bd else UITokens.with_alpha(UITokens.TEXT_3, 0.32)))
		svb.add_child(card)
		var chb := HBoxContainer.new()
		chb.add_theme_constant_override("separation", 8)
		card.add_child(chb)
		var tex := TextureRect.new()
		tex.custom_minimum_size = Vector2(46, 56)
		tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		tex.texture = ThemeUI.load_tex_safe(ch["portrait"])
		chb.add_child(tex)
		var ivb := VBoxContainer.new()
		ivb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		chb.add_child(ivb)
		var nl := Label.new()
		nl.text = "%s  %s" % [ch["short"], "[COLAPSO!]" if is_bd else ""]
		nl.add_theme_font_size_override("font_size", 14)
		nl.add_theme_color_override("font_color", Color(0.80, 0.42, 0.40) if is_bd else Color(0.93, 0.89, 0.80))
		ivb.add_child(nl)
		var sl := Label.new()
		sl.text = "Estresse: %d / 100" % st_val
		sl.add_theme_font_size_override("font_size", 12)
		sl.add_theme_color_override("font_color", UITokens.TEXT_2)
		ivb.add_child(sl)

	var sep := HSeparator.new()
	svb.add_child(sep)

	var leg_hdr := Label.new()
	leg_hdr.text = "TIPOS DE SALA"
	leg_hdr.add_theme_font_size_override("font_size", 14)
	leg_hdr.add_theme_color_override("font_color", UITokens.TEXT_2)
	svb.add_child(leg_hdr)

	var boss_label := "Chefe — O Soberano do Eclipse (Andar 8)"
	if GameState.current_act < 2:
		boss_label = "Chefe — O Arauto da Maré Zero (Andar 8)"
	var legend_items := [
		["combat", "Combate — Inimigos da Espiral + Carta + Estilhaços"],
		["elite", "Elite — Inimigo forte + Relíquia + Presente"],
		["event", "Evento Sombrio — Escolhas narrativas e riscos"],
		["campfire", "Fogueira — Curar PV, Acalmar Estresse ou Aprimorar"],
		["shop", "Mercador — Cartas, Relíquias, Presentes e Remoção"],
		["boss", boss_label]
	]
	for item in legend_items:
		var lbl := Label.new()
		lbl.text = "%s  %s" % [MapGenerator.get_room_icon_char(item[0]), item[1]]
		lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		lbl.add_theme_font_size_override("font_size", 12)
		lbl.add_theme_color_override("font_color", ThemeUI.heraldic(MapGenerator.get_room_color(item[0])).lightened(0.10))
		svb.add_child(lbl)

	# Caminhos abertos: o mapa ja acende nos e arestas. O aviso extra existe
	# para a unica saida que leva a uma Elite, onde a decisao pesa.
	var open_count: Dictionary = {}
	for nid in GameState.available_node_ids:
		var node := GameState.get_node_by_id(String(nid))
		if node.is_empty():
			continue
		var lab := MapGenerator.get_room_label(String(node["type"]))
		open_count[lab] = int(open_count.get(lab, 0)) + 1
	var open_parts: Array = []
	for lab in open_count:
		var qty := int(open_count[lab])
		open_parts.append(("%d× %s" % [qty, String(lab)]) if qty > 1 else String(lab))
	var only_elite := open_count.size() == 1 and int(open_count.get("Elite", 0)) == 1
	if not open_parts.is_empty():
		var open_lbl := Label.new()
		open_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		open_lbl.text = ("A única saída leva a uma Elite — prepare defesa e Estresse." if only_elite
			else "Caminhos abertos: %s" % ", ".join(open_parts))
		open_lbl.add_theme_font_size_override("font_size", 12)
		open_lbl.add_theme_color_override("font_color",
			ThemeUI.COL_GOLD if only_elite else UITokens.TEXT_2)
		svb.add_child(open_lbl)

	call_deferred("_layout_map_nodes")


func _layout_map_nodes() -> void:
	if map_canvas == null:
		return
	for ch in map_canvas.get_children():
		ch.queue_free()
	node_positions.clear()
	_avail_buttons529.clear()

	var sz := map_canvas.size
	if sz.x < 100 or sz.y < 100:
		return

	var pad_x := 64.0
	var pad_y := 34.0
	var usable_w := sz.x - pad_x * 2.0
	var usable_h := sz.y - pad_y * 2.0
	var total_f := GameState.map_floors.size()

	# Primeiro calcular posicoes (Andar 1 embaixo -> Andar 8 no topo)
	for fi in range(total_f):
		var row: Array = GameState.map_floors[fi]
		var t_y := 1.0 - (float(fi) / float(maxi(1, total_f - 1)))
		var py := pad_y + t_y * usable_h
		for n in row:
			var nid := String(n["id"])
			var px := pad_x + float(n.get("x", 0.5)) * usable_w
			node_positions[nid] = Vector2(px, py)

	# Criar botoes dos nos
	for fi in range(total_f):
		var row: Array = GameState.map_floors[fi]
		var flbl := Label.new()
		flbl.text = "A%d" % (fi + 1)
		var first_pos: Vector2 = node_positions[String(row[0]["id"])]
		flbl.position = Vector2(10, first_pos.y - 10)
		flbl.add_theme_font_size_override("font_size", 12)
		flbl.add_theme_color_override("font_color", ThemeUI.COL_MUTED)
		map_canvas.add_child(flbl)

		for n in row:
			var nid := String(n["id"])
			var rtype := String(n["type"])
			var cleared := bool(n.get("cleared", false))
			var avail := GameState.available_node_ids.has(nid)
			var is_curr := GameState.current_node_id == nid
			var pos: Vector2 = node_positions[nid]

			var b := Button.new()
			var bsize := Vector2(118, 42) if rtype == "boss" else Vector2(106, 36)
			b.custom_minimum_size = bsize
			b.size = bsize
			b.position = pos - bsize * 0.5
			b.text = "%s %s" % [MapGenerator.get_room_icon_char(rtype), MapGenerator.get_room_label(rtype)]
			b.add_theme_font_size_override("font_size", 12)
			b.disabled = not avail

			var rcol := MapGenerator.get_room_color(rtype)
			if avail:
				# Sala disponivel: fio claro, sem ouro. A cor da sala fica no rotulo.
				ThemeUI.style_button(b, ThemeUI.heraldic(rcol).darkened(0.42),
					UITokens.with_alpha(UITokens.TEXT, 0.45))
			elif cleared or is_curr:
				ThemeUI.style_button(b, Color(0.155, 0.200, 0.145),
					UITokens.with_alpha(UITokens.TEXT_3, 0.40))
			else:
				ThemeUI.style_button(b, Color(0.070, 0.058, 0.048), ThemeUI.heraldic(rcol).darkened(0.52))

			if avail:
				_avail_buttons529.append(b)
			var target_id := nid
			if avail:
				b.mouse_entered.connect(func() -> void: AudioManager.play("hover", 0.03))
			b.pressed.connect(func() -> void:
				AudioManager.play("ui_click")
				node_selected.emit(target_id))
			map_canvas.add_child(b)

	map_canvas.queue_redraw()


func _draw_map_edges() -> void:
	for row in GameState.map_floors:
		for n in row:
			var nid := String(n["id"])
			if not node_positions.has(nid):
				continue
			var p1: Vector2 = node_positions[nid]
			for nxt_id in n["next"]:
				if not node_positions.has(String(nxt_id)):
					continue
				var p2: Vector2 = node_positions[String(nxt_id)]
				var active_edge := bool(n.get("cleared", false)) and GameState.available_node_ids.has(String(nxt_id))
				var trail_edge: bool = bool(n.get("cleared", false)) and GameState.get_node_by_id(String(nxt_id)).get("cleared", false)
				var col := UITokens.with_alpha(UITokens.ACCENT, 0.85) if active_edge else (Color(0.62, 0.55, 0.38, 0.80) if trail_edge else Color(0.58, 0.49, 0.36, 0.72))
				var w := 3.5 if active_edge else (2.6 if trail_edge else 2.0)
				map_canvas.draw_line(p1, p2, col, w, true)
				# 5.29: fluxo luminoso subindo pelo caminho aberto.
				if active_edge and not GameState.reduced_motion:
					var seg := p2 - p1
					var total := seg.length()
					if total > 1.0:
						var dirv := seg / total
						var off := fposmod(_t529 * 46.0, 26.0)
						var d := off
						while d < total:
							var a := p1 + dirv * d
							var b2 := p1 + dirv * minf(d + 9.0, total)
							map_canvas.draw_line(a, b2, Color(1.0, 0.92, 0.72, 0.75), 2.0, true)
							d += 26.0
	# 5.29: marcador da posicao atual do esquadrao na Espiral.
	if GameState.current_node_id != "" and node_positions.has(GameState.current_node_id):
		var cp: Vector2 = node_positions[GameState.current_node_id]
		var rr := 34.0 + (0.0 if GameState.reduced_motion else 2.5 * sin(_t529 * 2.6))
		map_canvas.draw_arc(cp, rr, 0.0, TAU, 40, Color(0.98, 0.85, 0.55, 0.90), 2.5, true)
		map_canvas.draw_circle(cp + Vector2(0, -rr - 7.0), 3.5, Color(0.98, 0.85, 0.55, 0.95))
