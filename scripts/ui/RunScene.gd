extends Control

const MapViewScript = preload("res://scripts/ui/MapView.gd")
const BattleViewScript = preload("res://scripts/ui/BattleView.gd")
const EventViewScript = preload("res://scripts/ui/EventView.gd")
const CampfireViewScript = preload("res://scripts/ui/CampfireView.gd")
const ShopViewScript = preload("res://scripts/ui/ShopView.gd")
const SummarySealScript = preload("res://scripts/ui/SummarySeal.gd")
const CombatHeader = preload("res://scripts/ui/CombatHeader.gd")

const SUMMARY_W := 580.0
const SUMMARY_H := 396.0
const SEAL_SIZE := 132.0

var title_lbl: Label
var hp_lbl: Label
var shards_lbl: Label
var ash_lbl: Label
var floor_lbl: Label
var relics_lbl: Label
var save_err_lbl: Label
var save_retry_btn: Button
var _act2_decided: bool = false # 5.93.1 (D07)
var _leaving: bool = false
var relics_icons: HBoxContainer
var deck_btn: Button
var mute_btn: Button
var content_host: Control
var _run_header: PanelContainer
var _combat_header: CombatHeader
var _battle: BattleViewScript
var _arrival: Control
var deck_modal: PanelContainer
var summary_modal: PanelContainer
var summary_backdrop: TextureRect
var act2_modal: PanelContainer
var act2_backdrop: TextureRect
var act2_shade: ColorRect
var relic_tip: PanelContainer
var relic_tip_lbl: Label
const SentinelReturn := preload("res://scripts/ui/SentinelReturn.gd")
var retreat_shade: ColorRect
var retreat_modal: PanelContainer
var deck_shade: ColorRect
var relic_tip_timer: float = 0.0
var _shot_summary: bool = false
var _shot_summary_kind: String = "victory"
var _screenshot_done: bool = false
var _frame_cnt: int = 0


func _ready() -> void:
	GameState.ui_lock = false
	# 5.61: resumo capturavel nos tres desfechos (derrota era pendencia de evidencia).
	if GameState.cli_screenshot_target.begins_with("summary-defeat:"):
		GameState.cli_screenshot_target = GameState.cli_screenshot_target.substr(15)
		_shot_summary = true
		_shot_summary_kind = "defeat"
	elif GameState.cli_screenshot_target.begins_with("summary-retreat:"):
		GameState.cli_screenshot_target = GameState.cli_screenshot_target.substr(16)
		_shot_summary = true
		_shot_summary_kind = "retreat"
	elif GameState.cli_screenshot_target.begins_with("summary:"):
		GameState.cli_screenshot_target = GameState.cli_screenshot_target.substr(8)
		_shot_summary = true
	elif GameState.cli_screenshot_target.begins_with("deck:"):
		# 5.62: modal do baralho capturavel (QA visual, sem efetivar nada).
		GameState.cli_screenshot_target = GameState.cli_screenshot_target.substr(5)
		_shot_summary = true
		_shot_summary_kind = "deck"
	if not GameState.run_active:
		GameState.start_new_run()
	if GameState.tide_available():
		get_tree().call_deferred("change_scene_to_file", "res://scenes/Tide.tscn")
		return
	_build_shell()
	_refresh_view()
	# Checkpoint salvo com a escolha do Ato 2 pendente: reabre o modal em vez
	# de o mapa vazio encerrar a expedicao como vitoria.
	# Os filhos de TideCrossing nascem em _ready. Abra enquanto a cena
	# ainda está na árvore, inclusive se o menu for reaberto no mesmo quadro.
	if GameState.run_pending_act2 or GameState.cli_show_act2:
		_open_act2_modal()
	elif GameState.cli_retreat_qa:
		call_deferred("_open_retreat_confirm")
	if _shot_summary and GameState.cli_screenshot_target != "":
		if _shot_summary_kind == "deck":
			_open_deck_modal()
		else:
			_show_run_summary(_shot_summary_kind == "victory", _shot_summary_kind == "retreat", false)


func _process(_delta: float) -> void:
	if relic_tip_timer > 0.0:
		relic_tip_timer = maxf(0.0, relic_tip_timer - _delta)
		if relic_tip_timer <= 0.0 and relic_tip != null:
			relic_tip.visible = false
	if not _shot_summary or _screenshot_done or GameState.cli_screenshot_target == "":
		return
	_frame_cnt += 1
	if _frame_cnt < 20:
		return
	_screenshot_done = true
	var out := GameState.cli_screenshot_target
	GameState.cli_screenshot_target = ""
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	if img != null:
		img.save_png(out)
	get_tree().quit()


func _build_shell() -> void:
	# 5.42: fundo void atras da barra (antes vazava o cinza padrao do projeto).
	var void_bg := ColorRect.new()
	void_bg.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	void_bg.color = UITokens.PLANE_VOID
	void_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	void_bg.z_index = -100
	add_child(void_bg)
	var root_vb := VBoxContainer.new()
	root_vb.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	root_vb.add_theme_constant_override("separation", 0)
	add_child(root_vb)
	ThemeUI.apply_safe_area(root_vb)

	var bar := PanelContainer.new()
	_run_header = bar
	bar.custom_minimum_size = Vector2(0, 56)
	var bar_st := StyleBoxFlat.new()
	# Barra do topo quase sem chapa: quem segura a leitura e o contorno dos
	# rotulos, nao uma faixa preta de 56 px cortando o cenario.
	bar_st.bg_color = UITokens.with_alpha(UITokens.PLANE_VOID, 0.72)
	bar_st.border_width_bottom = 1
	bar_st.border_color = UITokens.with_alpha(UITokens.ACCENT, 0.38)
	bar_st.content_margin_left=16.0
	bar_st.content_margin_right=16.0
	bar_st.content_margin_top=8.0
	bar_st.content_margin_bottom=8.0
	bar.add_theme_stylebox_override("panel", bar_st)
	root_vb.add_child(bar)

	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 16)
	bar.add_child(hb)

	title_lbl = Label.new()
	ThemeUI.header(title_lbl, UITokens.FONT_BODY, UITokens.TEXT)
	title_lbl.add_theme_constant_override("outline_size", 3)
	title_lbl.add_theme_color_override("font_outline_color", UITokens.with_alpha(UITokens.PLANE_VOID, 0.85))
	hb.add_child(title_lbl)

	var sep_a := ColorRect.new()
	sep_a.custom_minimum_size = Vector2(1, 22)
	sep_a.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	sep_a.color = UITokens.with_alpha(UITokens.TEXT_3, 0.25)
	hb.add_child(sep_a)

	floor_lbl = Label.new()
	floor_lbl.add_theme_font_size_override("font_size", UITokens.FONT_BODY)
	floor_lbl.add_theme_color_override("font_color", UITokens.TEXT)
	floor_lbl.add_theme_constant_override("outline_size", 3)
	floor_lbl.add_theme_color_override("font_outline_color", UITokens.with_alpha(UITokens.PLANE_VOID, 0.85))
	hb.add_child(floor_lbl)

	hp_lbl = Label.new()
	hp_lbl.add_theme_font_size_override("font_size", UITokens.FONT_BODY)
	# PV do esquadrao e recurso de aliado: jade, nunca o vermelho do inimigo.
	hp_lbl.add_theme_color_override("font_color", UITokens.HP_ALLY.lightened(0.5))
	hp_lbl.add_theme_constant_override("outline_size", 3)
	hp_lbl.add_theme_color_override("font_outline_color", UITokens.with_alpha(UITokens.PLANE_VOID, 0.85))
	hb.add_child(hp_lbl)

	var sep_b := ColorRect.new()
	sep_b.custom_minimum_size = Vector2(1, 22)
	sep_b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	sep_b.color = UITokens.with_alpha(UITokens.TEXT_3, 0.25)
	hb.add_child(sep_b)

	shards_lbl = Label.new()
	shards_lbl.add_theme_font_size_override("font_size", UITokens.FONT_BODY)
	shards_lbl.add_theme_color_override("font_color", UITokens.TEXT_2)
	shards_lbl.add_theme_constant_override("outline_size", 3)
	shards_lbl.add_theme_color_override("font_outline_color", UITokens.with_alpha(UITokens.PLANE_VOID, 0.85))
	hb.add_child(shards_lbl)

	ash_lbl = Label.new()
	ash_lbl.add_theme_font_size_override("font_size", UITokens.FONT_BODY)
	ash_lbl.add_theme_color_override("font_color", UITokens.TEXT_2)
	ash_lbl.add_theme_constant_override("outline_size", 3)
	ash_lbl.add_theme_color_override("font_outline_color", UITokens.with_alpha(UITokens.PLANE_VOID, 0.85))
	hb.add_child(ash_lbl)

	relics_icons = HBoxContainer.new()
	relics_icons.add_theme_constant_override("separation", 4)
	relics_icons.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	hb.add_child(relics_icons)

	relics_lbl = Label.new()
	relics_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	relics_lbl.clip_text = true
	relics_lbl.add_theme_font_size_override("font_size", UITokens.FONT_META)
	relics_lbl.add_theme_color_override("font_color", UITokens.ACCENT) # 5.62: rotulo da barra dourado
	hb.add_child(relics_lbl)

	# Falha de gravacao durante a expedicao: sem isso o jogador so descobriria
	# ao fechar o jogo que o progresso nao foi para o disco.
	save_err_lbl = Label.new()
	save_err_lbl.visible = false
	save_err_lbl.clip_text = true
	save_err_lbl.custom_minimum_size = Vector2(0, 0)
	save_err_lbl.add_theme_font_size_override("font_size", UITokens.FONT_META)
	save_err_lbl.add_theme_color_override("font_color", UITokens.HP_ENEMY)
	save_err_lbl.add_theme_constant_override("outline_size", 3)
	save_err_lbl.add_theme_color_override("font_outline_color", UITokens.with_alpha(UITokens.PLANE_VOID, 0.85))
	hb.add_child(save_err_lbl)

	# 5.93.1 (D04): retry seguro da gravacao, sem reaplicar a transicao.
	save_retry_btn = Button.new()
	save_retry_btn.visible = false
	save_retry_btn.custom_minimum_size = Vector2(150, 40)
	save_retry_btn.text = "Tentar gravar"
	_style_top_btn(save_retry_btn, UITokens.with_alpha(UITokens.HP_ENEMY, 0.35), UITokens.HP_ENEMY)
	save_retry_btn.pressed.connect(func():
		GameState.retry_save()
		update_top_bar()
	)
	hb.add_child(save_retry_btn)

	deck_btn = Button.new()
	deck_btn.custom_minimum_size = Vector2(132, 40)
	_style_top_btn(deck_btn, UITokens.with_alpha(UITokens.PLANE_VOID, 0.62), UITokens.with_alpha(UITokens.TEXT_3, 0.40))
	deck_btn.pressed.connect(func():
		AudioManager.play("ui_click")
		_open_deck_modal()
	)
	hb.add_child(deck_btn)

	mute_btn = Button.new()
	mute_btn.custom_minimum_size = Vector2(58, 40)
	mute_btn.text = "MUDO" if AudioManager.muted else "SOM"
	_style_top_btn(mute_btn, UITokens.with_alpha(UITokens.PLANE_VOID, 0.62), UITokens.with_alpha(UITokens.TEXT_3, 0.40))
	mute_btn.pressed.connect(func():
		var m := AudioManager.toggle_mute()
		mute_btn.text = "MUDO" if m else "SOM"
	)
	hb.add_child(mute_btn)

	var retreat_btn := Button.new()
	retreat_btn.custom_minimum_size = Vector2(132, 40)
	retreat_btn.text = "Recuar"
	retreat_btn.add_theme_color_override("font_color", UITokens.TEXT_2)
	retreat_btn.add_theme_color_override("font_hover_color", UITokens.TEXT)
	_style_top_btn(retreat_btn, UITokens.with_alpha(UITokens.PLANE_VOID, 0.62), UITokens.with_alpha(UITokens.TEXT_3, 0.40))
	retreat_btn.pressed.connect(func():
		AudioManager.play("ui_click")
		_open_retreat_confirm()
	)
	hb.add_child(retreat_btn)

	# Só uma faixa ocupa espaço no VBox. O mapa conserva os controles originais.
	_combat_header = CombatHeader.new()
	_combat_header.hide()
	root_vb.add_child(_combat_header)
	_combat_header.deck.pressed.connect(func():
		if _can_open_combat_menu():
			deck_btn.pressed.emit()
	)
	_combat_header.sound.pressed.connect(func():
		mute_btn.pressed.emit()
		_combat_header.update_sound()
	)
	_combat_header.retreat.pressed.connect(func():
		if _can_open_combat_menu():
			retreat_btn.pressed.emit()
	)
	_combat_header.supplies.pressed.connect(func():
		if _can_open_combat_menu():
			if GameState.save_error != "":
				save_retry_btn.pressed.emit()
			else:
				AudioManager.play("ui_click")
				_open_deck_modal(true)
	)

	content_host = Control.new()
	content_host.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root_vb.add_child(content_host)

	# Ficha flutuante da relíquia: toque no ícone abre nome + efeito.
	relic_tip = PanelContainer.new()
	relic_tip.visible = false
	relic_tip.set_anchors_and_offsets_preset(PRESET_TOP_RIGHT)
	relic_tip.offset_left=-432
	relic_tip.offset_right=-16
	relic_tip.offset_top=56
	relic_tip.offset_bottom=144
	relic_tip.add_theme_stylebox_override("panel", ThemeUI.make_panel_style(UITokens.PLANE_CHROME, UITokens.ARCANE))
	add_child(relic_tip)

	relic_tip_lbl = Label.new()
	relic_tip_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	relic_tip_lbl.add_theme_font_size_override("font_size", UITokens.FONT_META)
	relic_tip.add_child(relic_tip_lbl)

	_build_deck_modal()
	_build_summary_modal()
	_build_act2_modal()
	_build_retreat_confirm()


# Botoes do topo do run: painel escuro com borda viva e halo curto.
func _style_top_btn(btn: Button, tint: Color, edge: Color) -> void:
	var normal := ThemeUI.make_panel_style(tint, edge)
	normal.shadow_color = UITokens.SHADOW_COLOR
	normal.shadow_size = UITokens.SHADOW_SIZE
	var hover := ThemeUI.make_panel_style(tint.lightened(0.10), edge.lightened(0.28))
	hover.shadow_color = UITokens.SHADOW_COLOR
	hover.shadow_size = UITokens.SHADOW_SIZE
	var pressed := ThemeUI.make_panel_style(tint.darkened(0.18), UITokens.ACCENT)
	btn.add_theme_stylebox_override("normal", normal)
	btn.add_theme_stylebox_override("hover", hover)
	btn.add_theme_stylebox_override("pressed", pressed)
	btn.add_theme_stylebox_override("focus", ThemeUI.focus_ring())
	btn.add_theme_color_override("font_focus_color", UITokens.ACCENT_LIGHT)
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND # 5.78


func _can_open_combat_menu() -> bool:
	return is_instance_valid(_battle) and not _battle._ui_locked() and not _battle._is_suprema_blocking_input()


func update_top_bar() -> void:
	if is_instance_valid(_battle):
		_combat_header.refresh(_battle.turn, _battle.visible_shield(), _battle.visible_hp())
		return
	title_lbl.text = "ATO %d :  %s" % [GameState.current_act, "FENDA DE OBSIDIANA" if GameState.current_act == 1 else "ABISMO DO ECLIPSE"]
	var display_floor := GameState.current_floor
	if GameState.current_node_id == "" or GameState.last_room_cleared:
		display_floor = mini(MapGenerator.TOTAL_FLOORS, GameState.current_floor + 1)
	display_floor = maxi(1, display_floor)
	floor_lbl.text = "Andar  %d/%d" % [display_floor, MapGenerator.TOTAL_FLOORS]
	hp_lbl.text = "♥ %d/%d" % [GameState.squad_hp, GameState.squad_max_hp]
	shards_lbl.text = "◈ %d" % GameState.shards
	ash_lbl.text = "✦ %d" % GameState.memory_ash
	var rnames: Array = []
	for c in relics_icons.get_children():
		c.queue_free()
	var shown := 0
	for rid in GameState.relics:
		var rd: Dictionary = TownDB.RELICS.get(String(rid), {})
		rnames.append(rd.get("name", rid))
		var rart := "res://assets/relics/%s.webp" % String(rid)
		if shown < 9 and ResourceLoader.exists(rart):
			var ic := TextureRect.new()
			ic.custom_minimum_size = Vector2(22, 22)
			ic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
			ic.texture = ThemeUI.load_tex_safe(rart)
			ic.tooltip_text = "%s — %s" % [rd.get("name", rid), rd.get("desc", "")]
			ic.mouse_filter = Control.MOUSE_FILTER_STOP
			var info: Dictionary = rd
			ic.gui_input.connect(func(ev: InputEvent):
				var tapped := false
				if ev is InputEventMouseButton:
					tapped = (ev as InputEventMouseButton).pressed and (ev as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT
				elif ev is InputEventScreenTouch:
					tapped = (ev as InputEventScreenTouch).pressed
				if tapped:
					AudioManager.play("relic_tap")
					if relic_tip_lbl != null:
						relic_tip_lbl.text = "◈ %s\n%s" % [String(info.get("name", "")), String(info.get("desc", ""))]
					if relic_tip != null:
						relic_tip.visible = true
					relic_tip_timer = 4.5
			)
			relics_icons.add_child(ic)
			shown += 1
	# Sem reliquias não escreve nada: o texto "Nenhuma" só poluía a barra.
	relics_lbl.text = ""
	if rnames.size() > shown:
		relics_lbl.text = "+%d" % (rnames.size() - shown)
	deck_btn.text = "Baralho (%d)" % GameState.run_deck.size()
	if save_err_lbl != null:
		save_err_lbl.visible = GameState.save_error != ""
		if save_err_lbl.visible:
			save_err_lbl.text = "⚠ " + GameState.save_error
	if save_retry_btn != null:
		save_retry_btn.visible = GameState.save_error != ""


func _exit_tree() -> void:
	GameState.ui_lock = false


func _input(event: InputEvent) -> void:
	if not (event is InputEventKey and event.pressed and not event.echo):
		return
	if event.keycode != KEY_ESCAPE:
		return
	# Esc fecha a camada superior; escolha de Ato 2 e resumo sao obrigatorios.
	if retreat_modal != null and retreat_modal.visible:
		_close_retreat_confirm()
		get_viewport().set_input_as_handled()
	elif deck_modal != null and deck_modal.visible:
		_close_deck_modal()
		get_viewport().set_input_as_handled()


func _refresh_view() -> void:
	_battle = null
	_combat_header.hide()
	_run_header.show()
	update_top_bar()
	for c in content_host.get_children():
		c.queue_free()

	if GameState.run_pending_act2:
		return
	if GameState.squad_hp <= 0:
		_show_run_summary(false, false)
		return
	if GameState.cistern_available():
		get_tree().change_scene_to_file("res://scenes/Cistern.tscn")
		return
	if GameState.witness_available():
		get_tree().change_scene_to_file("res://scenes/Witness.tscn")
		return
	if GameState.tide_available():
		get_tree().change_scene_to_file("res://scenes/Tide.tscn")
		return

	if GameState.current_node_id == "" or GameState.last_room_cleared:
		if GameState.available_node_ids.is_empty() and GameState.current_floor >= MapGenerator.TOTAL_FLOORS:
			_show_run_summary(true, false)
			return
		var mv: Control = MapViewScript.new()
		mv.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
		mv.node_selected.connect(_on_map_node_selected)
		content_host.add_child(mv)
		return

	var node := GameState.get_node_by_id(GameState.current_node_id)
	var rtype := String(node.get("type", "combat"))
	if GameState.cli_force_room != "":
		rtype = GameState.cli_force_room
		GameState.cli_force_room = ""
	# Mesma sala, mesmos inimigos/eventos: a semente foi gravada na entrada.
	if GameState.room_seed != 0:
		seed(GameState.room_seed)
	match rtype:
		"combat", "elite", "boss":
			if rtype=="boss" and GameState.current_act==1 and node.get("type","")=="boss" \
					and GameState.cli_screenshot_target.is_empty() and GameState.cli_selftest_target.is_empty():
				_run_header.hide()
				GameState.ui_lock = true
				_arrival = preload("res://scripts/ui/HeraldArrival.gd").new()
				_arrival.connect("finished",_start_combat.bind(rtype),CONNECT_ONE_SHOT)
				add_child(_arrival)
			else:
				_start_combat(rtype)
		"event":
			var ev: Control = EventViewScript.new()
			ev.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
			ev.room_finished.connect(_on_non_combat_finished)
			ev.hud_dirty.connect(update_top_bar)
			content_host.add_child(ev)
		"campfire":
			var cv: Control = CampfireViewScript.new()
			cv.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
			cv.room_finished.connect(_on_non_combat_finished)
			cv.hud_dirty.connect(update_top_bar)
			content_host.add_child(cv)
		"shop":
			var sv: Control = ShopViewScript.new()
			sv.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
			sv.room_finished.connect(_on_non_combat_finished)
			sv.hud_dirty.connect(update_top_bar)
			content_host.add_child(sv)


func _start_combat(rtype: String) -> void:
	if is_instance_valid(_battle) or not is_inside_tree():
		return
	if is_instance_valid(_arrival):
		_arrival = null
		GameState.ui_lock = false
		# A duração da entrada e a tecla para pular não participam do sorteio.
		if GameState.room_seed != 0:
			seed(GameState.room_seed)
	var bv := BattleViewScript.new()
	_battle = bv
	_run_header.hide()
	_combat_header.show()
	bv.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	bv.room_type = rtype
	bv.battle_finished.connect(_on_battle_finished)
	bv.hud_dirty.connect(update_top_bar)
	content_host.add_child(bv)
	update_top_bar()


func _on_map_node_selected(node_id: String) -> void:
	AudioManager.play("ui_click")
	if GameState.enter_map_node(node_id):
		_refresh_view()


func _on_battle_finished(won: bool) -> void:
	if not won:
		_show_run_summary(false, false)
		return
	var node := GameState.get_node_by_id(GameState.current_node_id)
	var is_boss := String(node.get("type", "")) == "boss"
	if GameState.in_prologue_battle():
		# O nome de Lúcia e o avanço da sala pertencem ao mesmo checkpoint.
		GameState.prologue_stage = "lucia"
		GameState.complete_current_node()
		get_tree().change_scene_to_file("res://scenes/Prologue.tscn")
		return
	var reveal := GameState.in_lantern_battle()
	if reveal and not is_boss:
		# Recompensa e passagem são gravadas juntas. A cena oferece retry sem repetir a sala.
		GameState.prologue_stage = "passage"
		GameState.complete_current_node()
		get_tree().change_scene_to_file("res://scenes/FirstOrder.tscn")
		return
	GameState.complete_current_node()
	if is_boss:
		if GameState.current_act == 1:
			# Marca a escolha antes de gravar: queda no modal retoma no modal.
			GameState.run_pending_act2 = true
			if reveal:
				GameState.prologue_stage = "passage"
			else:
				GameState.mark_tide_entrance()
			GameState.save_checkpoint()
			if reveal:
				# Rota só com salas pacíficas. O RunScene reabrirá a escolha já pendente.
				get_tree().change_scene_to_file("res://scenes/FirstOrder.tscn")
				return
			if GameState.tide_available():
				get_tree().change_scene_to_file("res://scenes/Tide.tscn")
				return
			_open_act2_modal()
		else:
			_show_run_summary(true, false)
	else:
		_refresh_view()


func _on_non_combat_finished() -> void:
	GameState.complete_current_node()
	_refresh_view()


func _build_act2_modal() -> void:
	act2_backdrop = TextureRect.new()
	act2_backdrop.visible = false
	act2_backdrop.z_index = 60
	act2_backdrop.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	act2_backdrop.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	act2_backdrop.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	act2_backdrop.texture = preload("res://assets/mare/pool.png") if GameState.tide_stage=="done" else ThemeUI.load_tex_safe("res://assets/ui/act2_portal.webp")
	act2_backdrop.modulate = UITokens.with_alpha(UITokens.TEXT, 1.0)
	act2_backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(act2_backdrop)

	act2_shade = ColorRect.new()
	act2_shade.visible = false
	act2_shade.z_index = 61
	act2_shade.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	act2_shade.color = UITokens.with_alpha(UITokens.PLANE_VOID, 0.71)
	# STOP: o veu do Ato 2 deixava clicar em Recuar/Baralho atras da escolha.
	act2_shade.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(act2_shade)

	act2_modal = PanelContainer.new()
	act2_modal.visible = false
	act2_modal.z_index = 62
	act2_modal.set_anchors_and_offsets_preset(PRESET_CENTER)
	act2_modal.custom_minimum_size = Vector2(1120,656)
	act2_modal.offset_left = -560
	act2_modal.offset_right = 560
	act2_modal.offset_top = -328
	act2_modal.offset_bottom = 328
	act2_modal.add_theme_stylebox_override("panel",StyleBoxEmpty.new())
	add_child(act2_modal)


func _open_act2_modal() -> void:
	if not is_inside_tree() or is_queued_for_deletion() or _act2_decided:
		return
	if not is_instance_valid(act2_modal) or act2_modal.visible:
		return
	if GameState.tide_stage != "done":
		AudioManager.play("victory")
	var options := preload("res://scripts/ui/TideCrossing.gd").new()
	act2_modal.add_child(options)
	var btn_descend := options.descend
	var btn_return := options.back
	btn_descend.pressed.connect(func():
		if _act2_decided:
			return
		_act2_decided = true
		btn_descend.disabled = true
		options.depart(false)
		act2_modal.visible = false
		act2_backdrop.visible = false
		act2_shade.visible = false
		GameState.ui_lock = false
		GameState.advance_to_act_2()
		_refresh_view()
	)
	btn_return.pressed.connect(func():
		if _act2_decided:
			return
		_act2_decided = true
		btn_return.disabled = true
		options.depart(true)
		act2_modal.visible = false
		act2_backdrop.visible = false
		act2_shade.visible = false
		GameState.ui_lock = true
		_show_run_summary(true, false)
	)

	act2_backdrop.visible = true
	act2_shade.visible = true
	act2_modal.visible = true
	GameState.ui_lock = true
	# Nenhuma decisão armada até que o jogador escolha um destino.
	options.grab_focus()


func _build_deck_modal() -> void:
	# Veu proprio: sem ele, Baralho aberto deixava Recuar e o topo clicaveis.
	deck_shade = ColorRect.new()
	deck_shade.visible = false
	deck_shade.z_index = 60
	deck_shade.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	deck_shade.color = UITokens.with_alpha(UITokens.PLANE_VOID, 0.62)
	deck_shade.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(deck_shade)

	deck_modal = PanelContainer.new()
	deck_modal.visible = false
	deck_modal.z_index = 61
	deck_modal.set_anchors_and_offsets_preset(PRESET_CENTER)
	deck_modal.custom_minimum_size = Vector2(820, 500)
	deck_modal.offset_left=-408
	deck_modal.offset_right=408
	deck_modal.offset_top=-248
	deck_modal.offset_bottom=248
	deck_modal.add_theme_stylebox_override("panel", ThemeUI.make_panel_style(UITokens.PLANE_CHROME, UITokens.ACCENT)) # 5.62: fio dourado, nao azul generico
	add_child(deck_modal)


func _open_deck_modal(show_supplies := false) -> void:
	GameState.ui_lock = true
	for c in deck_modal.get_children():
		c.queue_free()
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 8)
	deck_modal.add_child(vb)

	var top := HBoxContainer.new()
	vb.add_child(top)
	var lbl := Label.new()
	lbl.text = "BARALHO UNIFICADO DO ESQUADRÃO  (%d CARTAS)" % GameState.run_deck.size()
	if show_supplies:
		lbl.text = "EXPEDIÇÃO  ·  ANDAR %d/%d" % [maxi(1, GameState.current_floor), MapGenerator.TOTAL_FLOORS]
	lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lbl.add_theme_font_size_override("font_size", UITokens.FONT_UNIT)
	lbl.add_theme_color_override("font_color", UITokens.ACCENT) # 5.62: titulo dourado
	top.add_child(lbl)

	var close := Button.new()
	close.custom_minimum_size = Vector2(110, 40)
	close.text = "Fechar"
	ThemeUI.style_button(close, UITokens.PLANE_VOID)
	close.pressed.connect(_close_deck_modal)
	top.add_child(close)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vb.add_child(scroll)

	if show_supplies:
		_show_expedition_supplies(scroll)
		deck_modal.show()
		deck_shade.show()
		return

	var grid := GridContainer.new()
	grid.columns = 3
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	scroll.add_child(grid)

	for c in GameState.run_deck:
		var owner_id: String = String(c.get("owner", "neutral"))
		var ch := TownDB.get_character(owner_id)
		var col: Color = ThemeUI.heraldic(ch.get("accent", UITokens.STATUS_CORROSION))
		var p := PanelContainer.new()
		p.custom_minimum_size = Vector2(245, 78)
		p.add_theme_stylebox_override("panel", ThemeUI.make_panel_style(UITokens.PLANE_CHROME, col))
		grid.add_child(p)
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		p.add_child(row)

		var thumb_path := "res://assets/cards/%s.webp" % String(c.get("id", ""))
		if ResourceLoader.exists(thumb_path):
			var thumb := TextureRect.new()
			thumb.custom_minimum_size = Vector2(34, 50)
			thumb.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			thumb.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			thumb.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
			thumb.texture = ThemeUI.load_tex_safe(thumb_path)
			row.add_child(thumb)

		var cvb := VBoxContainer.new()
		cvb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(cvb)
		var t := Label.new()
		t.text = "[%d PA] %s (%s)" % [int(c["cost"]), String(c["name"]), String(ch.get("short", "Trauma"))]
		t.add_theme_font_size_override("font_size", UITokens.FONT_BODY)
		t.add_theme_color_override("font_color", col.lightened(0.22))
		cvb.add_child(t)
		var d := Label.new()
		d.text = String(c["desc"])
		d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		d.add_theme_font_size_override("font_size", UITokens.FONT_META)
		cvb.add_child(d)

	deck_modal.visible = true
	if deck_shade != null:
		deck_shade.visible = true


func _show_expedition_supplies(scroll: ScrollContainer) -> void:
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 14)
	scroll.add_child(list)
	var overview := Label.new()
	overview.text = "%d Estilhaços    ·    %d Cinzas    ·    %d Relíquias" % [
		GameState.shards, GameState.memory_ash, GameState.relics.size()]
	overview.add_theme_font_size_override("font_size", UITokens.FONT_UNIT)
	overview.add_theme_color_override("font_color", UITokens.TEXT)
	list.add_child(overview)
	for rid in GameState.relics:
		var data: Dictionary = TownDB.RELICS.get(String(rid), {})
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 12)
		list.add_child(row)
		var path := "res://assets/relics/%s.webp" % rid
		if ResourceLoader.exists(path):
			var icon := TextureRect.new()
			icon.texture = ThemeUI.load_tex_safe(path)
			icon.custom_minimum_size = Vector2(50, 50)
			icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			row.add_child(icon)
		var info := Label.new()
		info.text = "%s\n%s" % [String(data.get("name", rid)), String(data.get("desc", ""))]
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		info.add_theme_font_size_override("font_size", UITokens.FONT_BODY)
		row.add_child(info)


func _close_deck_modal() -> void:
	if deck_modal != null:
		deck_modal.visible = false
	if deck_shade != null:
		deck_shade.visible = false
	GameState.ui_lock = false


# Recuar encerra a expedicao. Antes de commitar, o jogador ve o preco: dois
# cliques no mesmo ponto ja encerraram uma run inteira sem confirmacao.
func _build_retreat_confirm() -> void:
	retreat_shade = ColorRect.new()
	retreat_shade.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	retreat_shade.color = UITokens.with_alpha(UITokens.PLANE_VOID, 0.72)
	retreat_shade.mouse_filter = Control.MOUSE_FILTER_STOP
	retreat_shade.visible = false
	retreat_shade.z_index = 60
	add_child(retreat_shade)

	retreat_modal = PanelContainer.new()
	retreat_modal.visible = false
	retreat_modal.z_index = 61
	retreat_modal.set_anchors_and_offsets_preset(PRESET_CENTER)
	retreat_modal.custom_minimum_size = Vector2(520, 0)
	retreat_modal.offset_left = -260
	retreat_modal.offset_right = 260
	retreat_modal.add_theme_stylebox_override("panel",
		ThemeUI.role_panel(UITokens.with_alpha(UITokens.PLANE_VOID, 0.985)))
	add_child(retreat_modal)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)
	retreat_modal.add_child(vb)

	var h := Label.new()
	h.text = "RECUAR PARA A CIDADE?"
	h.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	h.add_theme_font_size_override("font_size", UITokens.FONT_UNIT)
	h.add_theme_color_override("font_color", UITokens.TEXT)
	vb.add_child(h)

	var body := Label.new()
	body.name = "Consequences"
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	body.add_theme_font_size_override("font_size", UITokens.FONT_BODY)
	body.add_theme_color_override("font_color", UITokens.TEXT_2)
	vb.add_child(body)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	vb.add_child(row)

	var stay := Button.new()
	stay.text = "Continuar a incursão"
	stay.custom_minimum_size = Vector2(0, 42)
	stay.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ThemeUI.style_button(stay, UITokens.PLANE_CHROME)
	stay.pressed.connect(func():
		AudioManager.play("ui_click")
		_close_retreat_confirm())
	row.add_child(stay)

	var go := Button.new()
	go.text = "Confirmar recuo"
	go.custom_minimum_size = Vector2(0, 42)
	go.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ThemeUI.style_button(go, UITokens.PLANE_VOID, UITokens.HP_ENEMY)
	go.pressed.connect(func():
		AudioManager.play("ui_click")
		_close_retreat_confirm()
		_show_run_summary(false, true))
	row.add_child(go)


func _open_retreat_confirm() -> void:
	if retreat_modal == null or retreat_modal.visible:
		return
	if (act2_modal != null and act2_modal.visible) or (summary_modal != null and summary_modal.visible):
		return
	for view in content_host.get_children():
		if view is BattleViewScript and view.battle_over:
			return
	GameState.ui_lock = true
	var body := retreat_modal.find_child("Consequences", true, false) as Label
	body.text = ("Você ainda não concluiu uma sala. Voltar agora mantém o ciclo, os vínculos e a Esperança. As ações da cidade não serão renovadas."
		if GameState.run_floors_cleared == 0 else
		"O ciclo avança. O trio recebe +3 de Afeição e +2 de Inimizade. A Esperança cai 5 pontos. Você mantém as Cinzas e os presentes das salas concluídas.")
	if GameState.in_unfinished_room():
		# 5.93.1 (D03): a sala atual e desfeita, como ao fechar o jogo nela.
		body.text = "Você está no meio de uma sala não concluída: ganhos e custos dela serão desfeitos. " + body.text
	retreat_shade.visible = true
	retreat_modal.visible = true
	retreat_modal.modulate = UITokens.with_alpha(UITokens.TEXT, 0.0)
	var tw := retreat_modal.create_tween()
	tw.tween_property(retreat_modal, "modulate:a", 1.0, 0.15)


func _close_retreat_confirm() -> void:
	if retreat_shade != null:
		retreat_shade.visible = false
	if retreat_modal != null:
		retreat_modal.visible = false
	GameState.ui_lock = false


func _build_summary_modal() -> void:
	summary_backdrop = TextureRect.new()
	summary_backdrop.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	summary_backdrop.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	summary_backdrop.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	summary_backdrop.texture = ThemeUI.load_tex_safe("res://assets/backgrounds/run_summary.webp")
	# STOP e proposital: o fundo cobria a tela mas deixava o clique passar para
	# Recuar/Baralho, e dois cliques no mesmo ponto commitavam a run duas vezes.
	summary_backdrop.mouse_filter = Control.MOUSE_FILTER_STOP
	summary_backdrop.visible = false
	summary_backdrop.z_index = 65
	add_child(summary_backdrop)

	# Altura pelo conteudo: 380 fixos sobravam sob o CTA e o texto varia por desfecho.
	var host := CenterContainer.new()
	host.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	host.mouse_filter = Control.MOUSE_FILTER_IGNORE
	host.z_index = 66
	add_child(host)

	summary_modal = PanelContainer.new()
	summary_modal.visible = false
	summary_modal.custom_minimum_size = Vector2(580, 0)
	# Vidro sobre a cidade, fio neutro: o ouro fica para o titulo da vitoria.
	summary_modal.add_theme_stylebox_override("panel",
		ThemeUI.role_panel(UITokens.with_alpha(UITokens.PLANE_VOID, 0.86)))
	host.add_child(summary_modal)


func _show_run_summary(won: bool, retreated: bool, commit: bool = true) -> void:
	# Um encerramento por expedicao. Sem esta guarda, reabrir o resumo (ou um
	# sinal atrasado) chamava finish_run outra vez.
	if not GameState.run_active:
		return
	if not (won and GameState.current_act==1 and _act2_decided and GameState.tide_stage=="done"):
		AudioManager.play("victory" if won else "stress")
	GameState.ui_lock = true
	if retreated and not won:
		# 5.93.1 (D03): desfazer a sala antes de capturar o resumo, para o
		# texto nao listar Cinzas/presentes que foram desfeitos.
		GameState.abandon_unfinished_room()
		if GameState.squad_hp <= 0:
			retreated = false # PV zerado em evento e derrota, nao recuo
	if summary_backdrop != null and summary_backdrop.texture != null:
		summary_backdrop.visible = true
		if won:
			summary_backdrop.modulate = UITokens.TEXT
		elif retreated:
			summary_backdrop.modulate = UITokens.TEXT
		else:
			summary_backdrop.modulate = UITokens.HP_ENEMY
	for c in summary_modal.get_children():
		c.queue_free()

	var gifts_copy := GameState.run_gifts_earned.duplicate()
	var floors := GameState.run_floors_cleared
	var kills := GameState.run_kills
	var ash_earned := GameState.run_ash_earned
	var act_reached := GameState.current_act
	var next_cycle := GameState.cycle + 1
	if commit:
		GameState.finish_run(won, retreated)
		next_cycle = GameState.cycle
	if commit and not won and GameState.can_retry_sentinel():
		var steps := SentinelReturn.new()
		summary_modal.add_theme_stylebox_override("panel",StyleBoxEmpty.new())
		summary_modal.add_child(steps)
		steps.requested_city.connect(_sentinel_city.bind(steps))
		steps.requested_save.connect(_sentinel_save.bind(steps))
		steps.requested_retry.connect(_sentinel_again.bind(steps))
		summary_modal.visible = true
		steps.present(retreated,ash_earned,gifts_copy.size())
		return
	if won and act_reached==1 and _act2_decided and GameState.tide_stage=="done" and GameState.save_error.is_empty():
		var landing := preload("res://scripts/ui/TideHome.gd").new()
		summary_modal.add_theme_stylebox_override("panel",StyleBoxEmpty.new())
		summary_modal.add_child(landing)
		var go_home := landing.display(floors,kills,ash_earned,gifts_copy,next_cycle)
		go_home.pressed.connect(_return_to_city.bind(go_home))
		summary_modal.visible = true
		return

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 12)
	summary_modal.add_child(vb)

	# 5.61: o selo heraldico existia (preload + SEAL_SIZE) mas nunca era
	# instanciado; coroa/escudo rachado/lamina partida por desfecho.
	var seal: Control = SummarySealScript.new()
	seal.custom_minimum_size = Vector2(SEAL_SIZE, SEAL_SIZE)
	seal.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	seal.mouse_filter = Control.MOUSE_FILTER_IGNORE
	seal.set_kind("victory" if won else ("retreat" if retreated else "defeat"))
	vb.add_child(seal)

	var h := Label.new()
	h.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	h.add_theme_font_size_override("font_size", UITokens.FONT_TITLE)
	if won:
		h.text = "INCURSÃO CONCLUÍDA — VITÓRIA!"
		h.add_theme_color_override("font_color", UITokens.ACCENT)
	elif retreated:
		h.text = "RETIRADA ESTRATÉGICA"
		h.add_theme_color_override("font_color", UITokens.TEXT)
	else:
		h.text = "ESQUADRÃO DESFALECIDO"
		h.add_theme_color_override("font_color", UITokens.HP_ENEMY)
	vb.add_child(h)

	var gift_names: Array = []
	for gid in gifts_copy:
		gift_names.append(TownDB.get_gift(String(gid)).get("name", gid))

	var body := Label.new()
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	body.add_theme_font_size_override("font_size", UITokens.FONT_BODY)
	var gifts_txt := ", ".join(gift_names) if not gift_names.is_empty() else "Nenhum"
	if won:
		body.text = "Ato alcançado: %d  |  Salas superadas: %d  |  Inimigos: %d\n✦ Cinzas de Memória trazidas para a Construção: +%d\nPresentes trazidos: %s\n\nVéspera avançou para o Ciclo %d e a Esperança do Farol cresceu.\nUse suas Cinzas para evoluir a cidade e realizar novos Encontros!" % [
			act_reached, floors, kills, ash_earned, gifts_txt, next_cycle]
	elif retreated and floors == 0:
		body.text = "Nenhuma sala concluída. Véspera continua no ciclo %d.\nVínculos, Esperança e ações da cidade foram mantidos." % next_cycle
	elif retreated:
		body.text = "Ato alcançado: %d  |  Salas superadas: %d  |  Inimigos: %d\n✦ Cinzas de Memória mantidas: +%d\nPresentes trazidos: %s\n\nA retirada preservou o trio. Véspera avançou para o Ciclo %d; a Esperança caiu um pouco e os vínculos guardam o atrito (+3 Afeição, +2 Inimizade).\nConverse, entregue presentes e prepare a próxima incursão." % [
			act_reached, floors, kills, ash_earned, gifts_txt, next_cycle]
	else:
		body.text = "Ato alcançado: %d  |  Salas superadas: %d  |  Inimigos: %d\n✦ Cinzas de Memória resgatadas: +%d\nPresentes trazidos: %s\n\nO esquadrão desfalecido foi trazido de volta. Véspera avançou para o Ciclo %d, mas a Esperança do Farol caiu.\nCuide dos vínculos, reorganize o trio e tente uma nova incursão." % [
			act_reached, floors, kills, ash_earned, gifts_txt, next_cycle]
	vb.add_child(body)

	if GameState.save_error != "":
		var serr := Label.new()
		serr.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		serr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		serr.add_theme_font_size_override("font_size", UITokens.FONT_META)
		serr.add_theme_color_override("font_color", UITokens.HP_ENEMY)
		serr.text = "⚠ " + GameState.save_error + " Use 'Tentar gravar' na barra superior."
		vb.add_child(serr)

	var ret_btn := Button.new()
	ret_btn.custom_minimum_size = Vector2(260, 48)
	ret_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	ret_btn.text = "Retornar à Cidade-Farol"
	# CTA unico: o botao de retorno deixa de ser vermelho (vermelho e inimigo).
	ThemeUI.role_button(ret_btn, true)
	ret_btn.pressed.connect(_return_to_city.bind(ret_btn))
	vb.add_child(ret_btn)
	summary_modal.visible = true


func _sentinel_save(panel: SentinelReturn) -> void:
	if _leaving or not GameState.can_retry_sentinel():
		return
	if GameState.retry_save():
		panel.record_ok()
	else:
		panel.show_record_error()


func _sentinel_city(panel: SentinelReturn) -> void:
	if _leaving or not GameState.can_retry_sentinel():
		return
	if not GameState.save_error.is_empty():
		panel.show_record_error()
		return
	_leaving = true
	get_tree().change_scene_to_file("res://scenes/TownScene.tscn")


func _sentinel_again(panel: SentinelReturn) -> void:
	if _leaving or not GameState.can_retry_sentinel():
		return
	if not GameState.save_error.is_empty() or not GameState.start_new_run():
		panel.show_record_error()
		return
	_leaving = true
	get_tree().change_scene_to_file("res://scenes/RunScene.tscn")


func _return_to_city(button: Button) -> void:
	if _leaving:
		return
	_leaving = true
	button.disabled = true
	get_tree().change_scene_to_file("res://scenes/TownScene.tscn")
