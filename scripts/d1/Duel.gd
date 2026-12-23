extends Node2D
## Tela de combate da demonstração 5.94D.4 (Path B — Elenco Completo). Orquestração cinematográfica e Suprema da Sera em 1920 × 1080.
const Card := preload("res://scripts/d1/Card.gd")
const Stage := preload("res://scripts/d1/Stage.gd")
const Hud := preload("res://scripts/d1/Hud.gd")
const Sera := preload("res://scripts/d1/Sera.gd")
const Encounter := preload("res://scripts/d1/Encounter.gd")
const CombatCamera := preload("res://scripts/d1/CombatCamera.gd")
const RequiemCinematic := preload("res://scripts/d1/RequiemCinematic.gd")
const TYPE := preload("res://assets/fonts/ebgaramond.ttf")
const TITLE := preload("res://assets/fonts/cinzel.ttf")
const CREAM := Color("fff0d4")
const GOLD := Color("e6bf80")
const BLUE := Color("a0e6ff")
const LILAC := Color("ecc1ff")

const TINT_KAELEN := Color(0.95, 0.18, 0.22)
const TINT_EXECUTION := Color(1.0, 0.26, 0.14)
const TINT_SERA := Color(0.72, 0.22, 0.98)
const TINT_RINNE := Color(0.55, 0.88, 0.95)
const TINT_ENEMY := Color(0.72, 0.08, 0.14)
const TINT_REQUIEM := Color(0.76, 0.16, 0.98)
const TINT_REQUIEM_GOLD := Color("ffe39f")
const TINT_VULN := Color("ff6fa8")
const TINT_TENACITY := Color("ffcb72")

var battle := Encounter.new()
var stage := Stage.new()
var sera := Sera.new()
var hud := Hud.new()
var camera: CombatCamera = CombatCamera.new()
var requiem: RequiemCinematic = RequiemCinematic.new()
var world_rig := Node2D.new()
var cards: Array = []
var busy := false
var modal: ColorRect
var focus := -1
var focus_text := Label.new()

var _player_card := {}
var _deny: Tween
var _placing: Tween
var _extra_deal_tween: Tween
var _hand_tuck_tween: Tween
var _layout_tween: Tween
var _fan_tween: Tween
var _action_tween: Tween
var _qa: Node
var _message: Tween
var _notice := Label.new()
var _vfx_layer := Node2D.new()
var _numbers_layer := Node2D.new()
var _focused_hero := ""
var _stage_act_has_meta := false
var _run_id := 0
var _settings: Node


func _ready() -> void:
	scale = Vector2.ONE * (get_viewport_rect().size.x / 1920.0)
	_settings = get_node_or_null("/root/GameState")
	battle.reset()

	# WorldRig wraps ONLY stage + sera; HUD, cards, notices and modal stay locked in 1920x1080 screen space.
	world_rig.name = "WorldRig"
	add_child(world_rig)
	world_rig.add_child(stage)
	world_rig.add_child(sera)
	_detect_stage_api()

	camera.name = "CombatCamera"
	add_child(camera)
	camera.attach(world_rig, self)

	hud.z_index = 20
	add_child(hud)
	hud.end_requested.connect(end_turn)
	hud.deck_requested.connect(open_deck)
	hud.requiem_requested.connect(cast_requiem)

	_vfx_layer.name = "CardVfxLayer"
	_vfx_layer.z_index = 30
	add_child(_vfx_layer)

	requiem.name = "RequiemCinematic"
	requiem.z_index = 45
	add_child(requiem)
	requiem.phase_changed.connect(_on_requiem_phase)
	requiem.impact_reached.connect(_on_requiem_impact)
	requiem.finished.connect(_on_requiem_finished)

	_numbers_layer.name = "NumbersLayer"
	_numbers_layer.z_index = 65
	add_child(_numbers_layer)

	sera.struck.connect(_impact)
	sera.recovered.connect(_recover)

	_setup_strip(focus_text, 680, 36, 25, 82)
	_setup_strip(_notice, 350, 52, 31, 627)
	_deal()

	var uargs := OS.get_cmdline_user_args()
	if uargs.has("--d1-check") or uargs.has("--d1-film") or uargs.has("--d1-requiem-check") or uargs.has("--d1-requiem-film"):
		var qa_script = load("res://scripts/d1/Showcase.gd")
		if qa_script:
			_qa = qa_script.new()
			add_child(_qa)
		else:
			get_tree().quit(2)


func _detect_stage_api() -> void:
	_stage_act_has_meta = false
	for m in stage.get_method_list():
		if String(m.get("name", "")) == "act" and Array(m.get("args", [])).size() >= 3:
			_stage_act_has_meta = true
			break


func _card_supports_target_fn(w: Object) -> bool:
	for m in w.get_method_list():
		if String(m.get("name", "")) == "launch_magic_transform" and Array(m.get("args", [])).size() >= 4:
			return true
	return false


func _is_reduced_motion() -> bool:
	if _settings == null and is_inside_tree():
		_settings = get_node_or_null("/root/GameState")
	return _settings != null and bool(_settings.get("reduced_motion"))


func _stage_act(hero: String, action: String, meta: Dictionary = {}) -> void:
	if _stage_act_has_meta:
		stage.call("act", hero, action, meta)
		return
	var compat := action
	if compat == "execute":
		compat = "attack"
	elif compat == "calm" or compat == "block_impact":
		compat = "guard"
	elif compat == "hit_heavy":
		compat = "hit"
	elif compat == "focus" or compat == "victory":
		return
	stage.call("act", hero, compat)


func _set_sera_expression(expr: String, duration: float = 0.0) -> void:
	if sera != null and sera.has_method("set_expression"):
		sera.call("set_expression", expr, duration)


func _apply_hit_stop(duration: float) -> void:
	if duration <= 0.0 or _is_reduced_motion():
		return
	if stage.has_method("set_hit_stop"):
		stage.call("set_hit_stop", duration)
	if sera.has_method("set_hit_stop"):
		sera.call("set_hit_stop", duration)


func _caster_anchor(hero: String) -> Vector2:
	if hero == "sera":
		if sera.has_method("get_palm_point"):
			var p: Variant = sera.call("get_palm_point")
			if p is Vector2 and p != Vector2.ZERO:
				return p
		if sera.has_method("palm_point"):
			var p2: Variant = sera.call("palm_point")
			if p2 is Vector2 and p2 != Vector2.ZERO:
				return p2
		return Vector2(610.0, 480.0)
	if stage.has_method("get_caster_anchor"):
		var pt: Variant = stage.call("get_caster_anchor", hero)
		if pt is Vector2 and pt != Vector2.ZERO:
			return pt
	match hero:
		"rinne":
			return Vector2(315.0, 505.0)
		"kaelen":
			return Vector2(880.0, 485.0)
		"enemy":
			return Vector2(1420.0, 465.0)
	return Vector2(960.0, 500.0)


func _setup_strip(node: Label, w: int, h: int, px: int, y: int) -> void:
	_look(node, px, CREAM)
	node.size = Vector2(w, h)
	node.position = Vector2(960 - w * 0.5, y)
	node.z_index = 32
	var surface := StyleBoxFlat.new()
	surface.bg_color = Color(0.033, 0.023, 0.056, 0.89)
	surface.border_color = Color(0.8, 0.61, 0.37, 0.62)
	surface.border_width_bottom = 1
	surface.border_width_top = 1
	surface.set_corner_radius_all(5)
	node.add_theme_stylebox_override("normal", surface)
	node.hide()
	add_child(node)


func _look(node: Label, px: int, ink: Color, heading := false) -> void:
	node.add_theme_font_override("font", TITLE if heading else TYPE)
	node.add_theme_font_size_override("font_size", px)
	node.add_theme_color_override("font_color", ink)
	node.add_theme_color_override("font_outline_color", Color("0a0712"))
	node.add_theme_constant_override("outline_size", 5)
	node.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	node.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE


func _say(text: String) -> void:
	if _message:
		_message.kill()
	_notice.show()
	_notice.text = text
	_notice.modulate.a = 1.0
	_message = create_tween()
	_message.tween_interval(0.78)
	_message.tween_property(_notice, "modulate:a", 0.0, 0.23)
	_message.tween_callback(_notice.hide)


func _number(amount: String, pt: Vector2, tint: Color, px := 64, outline_px := 5) -> void:
	var clamped := Vector2(clampf(pt.x, 140.0, 1780.0), clampf(pt.y, 120.0, 680.0))
	var node := Label.new()
	_look(node, px, tint)
	if outline_px != 5:
		node.add_theme_constant_override("outline_size", outline_px)
		node.add_theme_color_override("font_shadow_color", Color(0.02, 0.005, 0.05, 0.94))
		node.add_theme_constant_override("shadow_offset_x", 0)
		node.add_theme_constant_override("shadow_offset_y", 3)
	node.size = Vector2(560, maxi(96, int(ceilf(float(px) * 1.32))))
	node.text = amount
	node.pivot_offset = node.size * 0.5
	node.position = clamped - node.pivot_offset
	node.scale = Vector2.ONE * 0.45
	_numbers_layer.add_child(node)
	var t := create_tween().set_parallel()
	t.tween_property(node, "scale", Vector2.ONE, 0.20).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_property(node, "position:y", node.position.y - 92.0, 0.92).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	t.tween_property(node, "modulate:a", 0.0, 0.32).set_delay(0.52)
	t.chain().tween_callback(node.queue_free)


func _slot_rel(i: int, count: int) -> float:
	if count <= 1:
		return 0.0
	var mid := (count - 1) * 0.5
	return (float(i) - mid) / maxf(mid, 1.0)


func _slot_scale(count: int) -> float:
	if count <= 5:
		return 1.0
	if count == 6:
		return 0.94
	return clampf(0.87 - float(maxi(0, count - 7)) * 0.05, 0.72, 0.87)


func _slot_step(count: int) -> float:
	if count <= 5:
		return 244.0
	if count == 6:
		return 196.0
	return minf(166.0, 996.0 / maxf(1.0, float(count - 1)))


func _slot(i: int) -> Vector2:
	var count := cards.size()
	var step := _slot_step(count)
	var s := _slot_scale(count)
	var rel := _slot_rel(i, count)
	var arc_y := 0.0 if _is_reduced_motion() else (rel * rel * 8.0)
	var half_span := float(maxi(0, count - 1)) * step * 0.5
	return Vector2(960.0 - half_span - 108.0 + float(i) * step, 762.0 + arc_y + (1.0 - s) * 18.0)


func _slot_rot(i: int) -> float:
	if _is_reduced_motion():
		return 0.0
	var rel := _slot_rel(i, cards.size())
	return deg_to_rad(rel * 1.6)


func _layout_cards(animated := true, delay := 0.0) -> void:
	if _layout_tween and _layout_tween.is_valid():
		_layout_tween.kill()
	if cards.is_empty():
		return
	var target_scale := Vector2.ONE * _slot_scale(cards.size())
	if not animated:
		for j in cards.size():
			cards[j].position = _slot(j)
			cards[j].rotation = 0.0 if j == focus else _slot_rot(j)
			cards[j].scale = target_scale
		return
	_layout_tween = create_tween().set_parallel()
	for j in cards.size():
		var w: Control = cards[j]
		var target_rot := 0.0 if j == focus else _slot_rot(j)
		_layout_tween.tween_property(w, "position", _slot(j), 0.30).set_delay(delay).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		_layout_tween.tween_property(w, "rotation", target_rot, 0.24).set_delay(delay).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		_layout_tween.tween_property(w, "scale", target_scale, 0.26).set_delay(delay).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


func _update_fan_rotations() -> void:
	if _fan_tween and _fan_tween.is_valid():
		_fan_tween.kill()
	if cards.is_empty():
		return
	_fan_tween = create_tween().set_parallel()
	for j in cards.size():
		var target_rot := 0.0 if j == focus else _slot_rot(j)
		_fan_tween.tween_property(cards[j], "rotation", target_rot, 0.16).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


func _deal() -> void:
	busy = true
	for data in battle.hand:
		var widget := Card.new()
		widget.setup(data)
		widget.mouse_filter = Control.MOUSE_FILTER_IGNORE
		widget.pivot_offset = Vector2(108, 154)
		widget.z_index = 25
		add_child(widget)
		cards.append(widget)
		widget.picked.connect(_pick.bind(widget))
		widget.mouse_entered.connect(_enter.bind(widget))
		widget.mouse_exited.connect(_leave.bind(widget))
	_refresh()
	AudioManager.play("card_draw")
	if _placing and _placing.is_valid():
		_placing.kill()
	_placing = create_tween().set_parallel()
	for i in cards.size():
		var w: Control = cards[i]
		w.position = _slot(i) + Vector2(92, 239)
		w.rotation = 0.18
		w.modulate.a = 0.0
		_placing.tween_property(w, "position", _slot(i), 0.39).set_delay(0.055 * i).set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_OUT)
		_placing.tween_property(w, "rotation", _slot_rot(i), 0.32).set_delay(0.055 * i).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		_placing.tween_property(w, "modulate:a", 1.0, 0.17).set_delay(0.055 * i)
	_placing.chain().tween_callback(_unlock)


func _set_hand_cinematic_tuck(tucked: bool) -> void:
	if _hand_tuck_tween and _hand_tuck_tween.is_valid():
		_hand_tuck_tween.kill()
	if cards.is_empty():
		return
	var reduced := _is_reduced_motion()
	var dur := 0.12 if reduced else 0.28
	var target_scale := Vector2.ONE * _slot_scale(cards.size())
	_hand_tuck_tween = create_tween().set_parallel()
	for j in range(cards.size()):
		var w: Control = cards[j]
		var base_pos := _slot(j)
		if tucked:
			var y_shift := 0.0 if reduced else 128.0
			_hand_tuck_tween.tween_property(w, "position:y", base_pos.y + y_shift, dur).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
			_hand_tuck_tween.tween_property(w, "modulate:a", 0.0, dur * 0.85)
		else:
			_hand_tuck_tween.tween_property(w, "position", base_pos, dur).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
			_hand_tuck_tween.tween_property(w, "rotation", _slot_rot(j), dur).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
			_hand_tuck_tween.tween_property(w, "scale", target_scale, dur).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
			_hand_tuck_tween.tween_property(w, "modulate:a", 1.0, dur * 0.85)


func _deal_extra_cards(drawn_cards: Array) -> void:
	if drawn_cards.is_empty():
		_set_hand_cinematic_tuck(false)
		return
	var old_count := cards.size()
	for data in drawn_cards:
		var widget := Card.new()
		widget.setup(data)
		widget.mouse_filter = Control.MOUSE_FILTER_IGNORE
		widget.pivot_offset = Vector2(108, 154)
		widget.z_index = 25
		add_child(widget)
		cards.append(widget)
		widget.picked.connect(_pick.bind(widget))
		widget.mouse_entered.connect(_enter.bind(widget))
		widget.mouse_exited.connect(_leave.bind(widget))

	AudioManager.play("card_draw")
	if _hand_tuck_tween and _hand_tuck_tween.is_valid():
		_hand_tuck_tween.kill()
	if _extra_deal_tween and _extra_deal_tween.is_valid():
		_extra_deal_tween.kill()
	if _layout_tween and _layout_tween.is_valid():
		_layout_tween.kill()

	var reduced := _is_reduced_motion()
	var target_scale := Vector2.ONE * _slot_scale(cards.size())
	var base_delay := 0.14 if reduced else 0.34
	var dur := 0.24 if reduced else 0.42
	var stagger := 0.04 if reduced else 0.085
	_extra_deal_tween = create_tween().set_parallel()
	for j in range(cards.size()):
		var w: Control = cards[j]
		var target_pos := _slot(j)
		var target_rot := _slot_rot(j)
		if j < old_count:
			_extra_deal_tween.tween_property(w, "position", target_pos, dur * 0.88).set_delay(base_delay).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
			_extra_deal_tween.tween_property(w, "rotation", target_rot, dur * 0.78).set_delay(base_delay).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
			_extra_deal_tween.tween_property(w, "scale", target_scale, dur * 0.82).set_delay(base_delay).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
			_extra_deal_tween.tween_property(w, "modulate:a", 1.0, 0.22).set_delay(base_delay)
		else:
			var k := j - old_count
			var d := base_delay + float(k) * stagger
			w.position = Vector2(1635.0, 560.0) if not reduced else (target_pos + Vector2(64.0, 96.0))
			w.rotation = 0.0 if reduced else 0.22
			w.scale = target_scale * (0.90 if reduced else 0.68)
			w.modulate.a = 0.0
			_extra_deal_tween.tween_property(w, "position", target_pos, dur).set_delay(d).set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_OUT)
			_extra_deal_tween.tween_property(w, "rotation", target_rot, dur * 0.85).set_delay(d).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
			_extra_deal_tween.tween_property(w, "scale", target_scale, dur * 0.85).set_delay(d).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			_extra_deal_tween.tween_property(w, "modulate:a", 1.0, 0.18).set_delay(d)


func _pick(widget: Control) -> void:
	play(cards.find(widget))


func _enter(widget: Control) -> void:
	if not busy and not is_instance_valid(modal):
		set_focus(cards.find(widget))


func _leave(widget: Control) -> void:
	if focus == cards.find(widget):
		set_focus(-1)


func set_focus(i: int) -> void:
	if focus == i or i >= cards.size():
		return
	focus = i
	for j in cards.size():
		cards[j].set_focus(i == j)
		cards[j].z_index = 27 if i == j else 25
	if not (_placing and _placing.is_running()):
		_update_fan_rotations()

	var next_hero := ""
	if i >= 0 and i < battle.hand.size():
		next_hero = String(battle.hand[i].owner)
	sera.focused = next_hero == "sera" and not busy
	if next_hero == "sera" and not busy:
		_set_sera_expression("focused")
	elif not busy and sera.has_method("get_expression") and String(sera.call("get_expression")) == "focused":
		_set_sera_expression("neutral")

	if not busy:
		if _focused_hero != "" and _focused_hero != next_hero and _focused_hero != "sera":
			_stage_act(_focused_hero, "idle")
		if next_hero == "kaelen" or next_hero == "rinne":
			_stage_act(next_hero, "focus")
		if i >= 0:
			camera.focus(_caster_anchor(next_hero), 1.038, 5.5)
		else:
			camera.reset_framing()
	_focused_hero = next_hero if not busy else ""

	focus_text.visible = i >= 0
	if i >= 0:
		AudioManager.play("hover")
		var c: Dictionary = battle.hand[i]
		focus_text.text = c.desc
		if c.id == "kaelen_execution":
			focus_text.text = "Causa 16 de dano. +8 se o alvo tiver até 50% de vida."
		if c.cost > battle.ap:
			focus_text.text += "    •    PA insuficientes"


func _refresh() -> void:
	hud.refresh(battle.state(busy))
	if stage.has_method("set_enemy_broken"):
		stage.call("set_enemy_broken", bool(battle.enemy.get("broken", false)))
	if sera.has_method("set_stress_ratio"):
		var ratio := clampf(float(GameState.stress.get("sera", 0)) / 100.0, 0.0, 1.0)
		sera.call("set_stress_ratio", ratio)
	for i in cards.size():
		if i < battle.hand.size():
			cards[i].set_playable(int(battle.hand[i].cost) <= battle.ap)
		cards[i].mouse_filter = Control.MOUSE_FILTER_IGNORE if busy else Control.MOUSE_FILTER_STOP


func _unlock() -> void:
	busy = false
	if not (sera.has_method("get_expression") and String(sera.call("get_expression")) == "calm"):
		_set_sera_expression("neutral")
	_refresh()
	if _qa == null and not is_instance_valid(modal):
		for i in cards.size():
			if Rect2(Vector2.ZERO, cards[i].size).has_point(cards[i].get_local_mouse_position()):
				set_focus(i)
				break


func play(i: int) -> bool:
	if busy or is_instance_valid(modal) or i < 0 or i >= cards.size():
		return false
	var current: Dictionary = battle.hand[i]
	if not battle.begin(i):
		AudioManager.play("cancel")
		_say("PA insuficientes")
		if _deny and _deny.is_running():
			return false
		_deny = create_tween()
		for shift in [-7, 7, -4, 0]:
			_deny.tween_property(cards[i], "position:x", _slot(i).x + shift, 0.046)
		return false
	var prev_hero := _focused_hero
	busy = true
	var w: Control = cards.pop_at(i)
	_player_card = current
	set_focus(-1)
	if prev_hero != "" and prev_hero != String(current.owner) and prev_hero != "sera":
		_stage_act(prev_hero, "idle")
	focus_text.hide()
	w.mouse_filter = Control.MOUSE_FILTER_IGNORE
	w.z_index = 30
	w.set_focus(true)
	_refresh()
	AudioManager.play("card_play")
	_play_card(w, current)
	_layout_cards(true, 0.19)
	return true


func _play_card(w: Control, current: Dictionary) -> void:
	var card_id := String(current.get("id", ""))
	var owner := String(current.get("owner", ""))

	match card_id:
		"sera_veil_flame":
			camera.focus(Vector2(980.0, 470.0), 1.075, 5.5)
			_set_sera_expression("casting")
			sera.cast()
		"kaelen_execution":
			camera.focus(Vector2(1190.0, 468.0), 1.11, 7.0)
			_stage_act("kaelen", "execute")
			_schedule_stage_card(0.48, 0.52)
		"kaelen_iron_slash":
			camera.focus(Vector2(1140.0, 480.0), 1.075, 6.2)
			_stage_act("kaelen", "attack")
			_schedule_stage_card(0.48, 0.52)
		"rinne_calm_breath":
			camera.focus(Vector2(450.0, 505.0), 1.045, 5.2)
			_stage_act("rinne", "calm")
			_schedule_stage_card(0.40, 0.52)
		"rinne_beacon_guard":
			camera.focus(_caster_anchor("rinne") + Vector2(60.0, -20.0), 1.055, 6.0)
			_stage_act("rinne", "guard")
			_schedule_stage_card(0.40, 0.52)
		_:
			if owner == "sera":
				camera.focus(Vector2(980.0, 470.0), 1.075, 5.5)
				_set_sera_expression("casting")
				sera.cast()
			elif owner == "rinne":
				camera.focus(_caster_anchor("rinne") + Vector2(60.0, -20.0), 1.055, 6.0)
				_stage_act("rinne", "guard")
				_schedule_stage_card(0.40, 0.52)
			else:
				camera.focus(Vector2(1140.0, 480.0), 1.075, 6.2)
				_stage_act("kaelen", "attack")
				_schedule_stage_card(0.48, 0.52)

	var target_screen := camera.world_to_screen(_caster_anchor(owner))
	var target_fn := func() -> Vector2:
		if not is_instance_valid(self) or not is_instance_valid(camera):
			return target_screen
		return camera.world_to_screen(_caster_anchor(owner))

	# Launch magical card dissolve/orb immediately in parallel with hero action.
	if w.has_method("launch_magic_transform"):
		if _card_supports_target_fn(w):
			w.call("launch_magic_transform", _vfx_layer, target_screen, owner, target_fn)
		else:
			w.call("launch_magic_transform", _vfx_layer, target_screen, owner)
		if is_instance_valid(w) and not w.is_queued_for_deletion() and w.get_parent() == self:
			w.queue_free()
	else:
		_card_flight(w, owner, target_screen)


func _schedule_stage_card(impact_delay: float, recover_delay: float) -> void:
	if _action_tween and _action_tween.is_valid():
		_action_tween.kill()
	_action_tween = create_tween()
	_action_tween.tween_interval(impact_delay)
	_action_tween.tween_callback(_impact)
	_action_tween.tween_interval(recover_delay)
	_action_tween.tween_callback(_recover)


func _card_flight(w: Control, owner: String, target_pt: Vector2) -> void:
	var col: Color = {"sera": LILAC, "kaelen": Color("ffac92"), "rinne": BLUE}.get(owner, CREAM)
	var start := w.position
	var finish := target_pt - w.pivot_offset
	var t := create_tween().set_parallel()
	t.tween_property(w, "position", start + Vector2(0, -102), 0.11).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	t.tween_property(w, "scale", Vector2.ONE * 1.10, 0.11)
	t.tween_property(w, "modulate", col.lightened(0.40), 0.10)
	t.chain().tween_property(w, "position", finish, 0.24).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	t.tween_property(w, "scale", Vector2(0.08, 0.24), 0.22).set_delay(0.01).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	t.tween_property(w, "rotation", 0.32 if start.x < 860 else -0.32, 0.21)
	t.tween_property(w, "modulate:a", 0.0, 0.12).set_delay(0.11)
	t.chain().tween_callback(w.queue_free)


func _impact() -> void:
	var result := battle.contact()
	if result.is_empty():
		return
	var card_id := String(_player_card.get("id", ""))
	var owner := String(_player_card.get("owner", ""))
	var dmg := int(result.get("damage", 0))
	var broke := bool(result.get("broke", result.get("broken", false)))
	var break_dmg := int(result.get("break_damage", 10 if broke else 0))
	var weak := bool(result.get("weak", false))
	var lethal: bool = int(battle.enemy.hp) <= 0

	if dmg > 0:
		var enemy_pt := _caster_anchor("enemy")
		var is_heavy: bool = (card_id == "kaelen_execution") or lethal or broke
		var tint := TINT_SERA if owner == "sera" else (TINT_EXECUTION if card_id == "kaelen_execution" else TINT_KAELEN)
		var hit_meta := {"tint": tint, "source": owner, "damage": dmg, "broke": broke}
		if is_heavy:
			camera.feedback(3, enemy_pt, tint)
			_apply_hit_stop(0.078)
			_stage_act("enemy", "death" if lethal else "hit_heavy", hit_meta)
		else:
			camera.feedback(2, enemy_pt, tint)
			_apply_hit_stop(0.048)
			_stage_act("enemy", "death" if lethal else "hit", hit_meta)
		AudioManager.play("weak_break" if (owner == "sera" or broke) else "slash")
		var main_dmg := (dmg - break_dmg) if (broke and dmg > break_dmg) else dmg
		var num_tint := (Color("f6c2ff") if owner == "sera" else Color("ffd89a")) if weak else (LILAC if owner == "sera" else CREAM)
		_number("−%d" % main_dmg, camera.world_to_screen(Vector2(1454, 410)), num_tint, 96 if is_heavy else 86)
		if broke:
			_number("QUEBRA! −%d" % break_dmg, camera.world_to_screen(Vector2(1446, 326)), TINT_REQUIEM_GOLD, 52)
		if weak:
			_number("EXPOSTO ×1,5", camera.world_to_screen(Vector2(1462, 476)), TINT_REQUIEM_GOLD, 34)
	else:
		camera.feedback(1, _caster_anchor("rinne"), TINT_RINNE)
		if card_id == "rinne_calm_breath":
			_set_sera_expression("calm", 1.1)

	if result.shield:
		AudioManager.play("shield")
		_number("+%d Escudo" % result.shield, camera.world_to_screen(Vector2(310, 402)), BLUE, 53)
	if result.stress:
		var s_tint := BLUE if int(result.stress) < 0 else LILAC
		_number("%+d Estresse" % result.stress, camera.world_to_screen(Vector2(557, 351)), s_tint, 38)
	_refresh()


func _recover() -> void:
	_player_card = {}
	if battle.over():
		_finish()
	else:
		_unlock()
		if focus < 0:
			camera.reset_framing(4.2)
		if battle.ap == 0 or not battle.hand.any(func(c): return c.cost <= battle.ap):
			if battle.can_requiem():
				_say("Réquiem pronto (Q)")
			else:
				_say("Encerre o turno")


func cast_requiem() -> bool:
	if busy or is_instance_valid(modal) or battle.over():
		return false
	var plan: Dictionary = battle.begin_requiem()
	if plan.is_empty():
		AudioManager.play("cancel")
		_say("EP insuficientes (%d EP)" % int(battle.REQUIEM_COST))
		return false
	var prev_hero := _focused_hero
	busy = true
	set_focus(-1)
	if prev_hero != "" and prev_hero != "sera":
		_stage_act(prev_hero, "idle")
	focus_text.hide()
	_notice.hide()
	_refresh()
	if hud.has_method("set_cinematic_tuck"):
		hud.call("set_cinematic_tuck", 0.88)
	_set_hand_cinematic_tuck(true)
	_set_sera_expression("determined")
	requiem.play(
		_caster_anchor("sera"),
		_caster_anchor("enemy"),
		String(plan.get("name", "Réquiem do Véu Abissal")),
		int(plan.get("damage", 25))
	)
	return true


func _on_requiem_phase(phase: String) -> void:
	match phase:
		"darken":
			camera.focus(_caster_anchor("sera") + Vector2(60.0, -25.0), 1.12, 4.2)
			_set_sera_expression("determined")
			sera.play_requiem_pose("darken")
			_stage_act("kaelen", "focus")
			_stage_act("rinne", "focus")
		"eyes_banner":
			camera.focus(_caster_anchor("sera") + Vector2(80.0, -40.0), 1.14, 3.5)
			sera.play_requiem_pose("eyes_banner")
		"channel":
			sera.play_requiem_pose("channel")
			camera.focus(_caster_anchor("sera") + Vector2(90.0, -35.0), 1.14, 3.2)
		"release":
			sera.play_requiem_pose("release")
			camera.focus(Vector2(1080.0, 470.0), 1.09, 6.5)
			camera.add_trauma(0.28)
		"explosion":
			sera.play_requiem_pose("explosion")
		"idle":
			sera.play_requiem_pose("idle")


func _on_requiem_impact() -> void:
	var res: Dictionary = battle.resolve_requiem_impact()
	if res.is_empty():
		return
	var enemy_pt := _caster_anchor("enemy")
	camera.feedback(3, enemy_pt, TINT_REQUIEM)
	camera.add_trauma(0.24)
	_apply_hit_stop(0.085)

	var total_dmg := int(res.get("damage", 0))
	var skill_dmg := int(res.get("skill_damage", total_dmg))
	var break_dmg := int(res.get("break_damage", 0))
	var broke := bool(res.get("broke", res.get("broken", false)))
	var vuln_added := int(res.get("vulnerable_added", 0))
	var ten_dmg := int(res.get("tenacity_dmg", 0))
	var lethal: bool = int(battle.enemy.hp) <= 0

	_stage_act("enemy", "death" if lethal else "hit_heavy", {
		"tint": Color(0.78, 0.18, 1.0),
		"source": "requiem",
		"damage": total_dmg,
		"broke": broke
	})

	var base_pt := camera.world_to_screen(Vector2(1465.0, 326.0))
	_number("−%d" % skill_dmg, base_pt + Vector2(0.0, 4.0), Color("fff4df"), 108, 10)
	if broke:
		AudioManager.play("weak_break")
		_number("QUEBRA! −%d" % break_dmg, base_pt + Vector2(-6.0, -76.0), TINT_REQUIEM_GOLD, 56, 8)
	elif ten_dmg > 0:
		_number("−%d Tenacidade" % ten_dmg, base_pt + Vector2(-6.0, -72.0), TINT_TENACITY, 40, 8)
	if vuln_added > 0:
		_number("+%d Vulnerável" % vuln_added, base_pt + Vector2(6.0, 78.0), Color("ff9ec9"), 46, 8)

	var drawn: Array = res.get("drawn_cards", [])
	_deal_extra_cards(drawn)
	_refresh()


func _on_requiem_finished() -> void:
	if hud.has_method("set_cinematic_tuck"):
		hud.call("set_cinematic_tuck", 0.0)
	if not (_extra_deal_tween and _extra_deal_tween.is_running()):
		_set_hand_cinematic_tuck(false)
	sera.play_requiem_pose("idle")
	_set_sera_expression("neutral")
	_stage_act("kaelen", "idle")
	_stage_act("rinne", "idle")
	camera.reset_framing(4.0)
	if battle.over():
		_finish()
	else:
		_unlock()


func end_turn() -> void:
	if busy or is_instance_valid(modal) or battle.over():
		return
	var run_token := _run_id
	set_focus(-1)
	_notice.hide()
	busy = true
	_refresh()
	AudioManager.play("card_discard")
	for i in cards.size():
		var w: Control = cards[i]
		var slide := create_tween().set_parallel()
		slide.tween_property(w, "position", w.position + Vector2(100, 238), 0.25).set_delay(i * 0.038)
		slide.tween_property(w, "modulate:a", 0.0, 0.22).set_delay(i * 0.038)
		slide.tween_property(w, "rotation", 0.24, 0.25).set_delay(i * 0.038)
		slide.chain().tween_callback(w.queue_free)
	cards.clear()

	camera.focus(_caster_anchor("enemy") + Vector2(-80.0, 10.0), 1.06, 5.5)
	_stage_act("enemy", "attack")
	await get_tree().create_timer(0.48).timeout
	if run_token != _run_id:
		return

	var incoming := battle.intent()
	var shield_before := int(battle.rules.squad_shield)
	var had_shield := shield_before > 0
	var loss := battle.counter()
	var absorbed := mini(incoming, shield_before)
	if loss > 0:
		AudioManager.play("stress")
		_stage_act("kaelen", "hit")
		if had_shield:
			AudioManager.play("shield")
			_stage_act("rinne", "block_impact", {"absorbed": absorbed, "partial": true})
		else:
			_stage_act("rinne", "hit")
		sera.hurt()
		_set_sera_expression("pain", 0.65)
		camera.feedback(2, Vector2(650.0, 500.0), TINT_ENEMY)
		camera.add_trauma(0.08) # brings enemy punch trauma cleanly to 0.50
		_apply_hit_stop(0.055)
		_number("−%d" % loss, camera.world_to_screen(Vector2(736, 381)), Color("ff9b92"), 80)
	else:
		AudioManager.play("shield")
		_stage_act("rinne", "block_impact", {"absorbed": incoming, "partial": false})
		camera.feedback(1, _caster_anchor("rinne"), TINT_RINNE)
		camera.add_trauma(0.14) # crisp Tier-1.5 shield parry impact
		_apply_hit_stop(0.045)
		_number("Bloqueio", camera.world_to_screen(Vector2(448, 423)), BLUE)
	_refresh()

	await get_tree().create_timer(0.70).timeout
	if run_token != _run_id:
		return
	camera.reset_framing(4.2)
	if battle.over():
		_finish()
		return
	battle.next_turn()
	_deal()


func _finish() -> void:
	var run_token := _run_id
	var won: bool = battle.enemy.hp <= 0
	AudioManager.play("victory" if won else "breakdown")
	if won:
		_stage_act("kaelen", "victory")
		_stage_act("rinne", "victory")
		_set_sera_expression("victory")
	else:
		_stage_act("kaelen", "death")
		_stage_act("rinne", "death")
	camera.reset_framing(3.2)
	await get_tree().create_timer(0.55).timeout
	if run_token != _run_id:
		return
	_panel("Vitória" if won else "Derrota", "Predador da Espiral   ·   Turno %d" % battle.turn,
		"Jogar novamente", _retry)


func _retry() -> void:
	_run_id += 1
	for tw in [_action_tween, _placing, _extra_deal_tween, _hand_tuck_tween, _layout_tween, _fan_tween, _deny, _message]:
		if tw and tw.is_valid():
			tw.kill()
	_action_tween = null
	_placing = null
	_extra_deal_tween = null
	_hand_tuck_tween = null
	_layout_tween = null
	_fan_tween = null
	_deny = null
	_message = null
	requiem.stop_and_reset()
	if hud.has_method("set_cinematic_tuck"):
		hud.call("set_cinematic_tuck", 0.0)
	_close()
	_notice.hide()
	focus = -1
	_focused_hero = ""
	focus_text.hide()
	_player_card = {}
	for w in cards:
		if is_instance_valid(w):
			w.queue_free()
	cards.clear()
	for fx in _vfx_layer.get_children():
		fx.queue_free()
	for num in _numbers_layer.get_children():
		num.queue_free()
	camera.reset()
	if stage.has_method("set_hit_stop"):
		stage.call("set_hit_stop", 0.0)
	if sera.has_method("set_hit_stop"):
		sera.call("set_hit_stop", 0.0)
	sera.reset()
	_set_sera_expression("neutral")
	if stage.has_method("set_enemy_broken"):
		stage.call("set_enemy_broken", false)
	for who in ["rinne", "kaelen", "enemy"]:
		_stage_act(who, "idle")
	battle.reset()
	_refresh()
	_deal()


func open_deck() -> void:
	if busy or is_instance_valid(modal):
		return
	var rows := PackedStringArray()
	for id in Encounter.IDS:
		var n := battle.deck.filter(func(c): return c.id == id).size()
		if n:
			rows.append("%d  ×  %s" % [n, CardDB.CARDS[id].name])
	rows.append(" ")
	rows.append("Na mão   %d          Descarte   %d" % [battle.hand.size(), battle.discard.size()])
	_panel("Baralho  ·  %d" % battle.deck.size(), "\n".join(rows), "Voltar", _close)


func _panel(title: String, body: String, cta: String, task: Callable) -> void:
	set_focus(-1)
	modal = ColorRect.new()
	modal.z_index = 80
	modal.size = Vector2(1920, 1080)
	modal.color = Color(0.015, 0.01, 0.033, 0.71)
	add_child(modal)
	var pane := Panel.new()
	var skin := StyleBoxFlat.new()
	skin.bg_color = Color("100e19f8")
	skin.set_border_width_all(2)
	skin.border_color = GOLD.darkened(0.25)
	skin.shadow_size = 23
	skin.shadow_color = Color(0, 0, 0, 0.56)
	skin.set_corner_radius_all(10)
	pane.add_theme_stylebox_override("panel", skin)
	var tall := 550 if body.count("\n") >= 2 else 338
	pane.size = Vector2(754, tall)
	pane.position = (modal.size - pane.size) * 0.5
	modal.add_child(pane)
	var header := Label.new()
	_look(header, 46, GOLD, true)
	header.text = title
	header.size = Vector2(754, 90)
	header.position.y = 19
	pane.add_child(header)
	var msg := Label.new()
	_look(msg, 33, CREAM)
	msg.text = body
	msg.size = Vector2(754, tall - 221)
	msg.position.y = 110
	pane.add_child(msg)
	var button := Button.new()
	button.text = cta
	button.position = Vector2(192, tall - 99)
	button.size = Vector2(370, 64)
	button.add_theme_font_override("font", TITLE)
	button.add_theme_font_size_override("font_size", 25)
	button.add_theme_color_override("font_color", CREAM)
	button.pressed.connect(task)
	pane.add_child(button)
	button.grab_focus()


func _close() -> void:
	if is_instance_valid(modal):
		modal.queue_free()
		modal = null


func _unhandled_key_input(event: InputEvent) -> void:
	if not event is InputEventKey or not event.pressed or event.echo:
		return
	if is_instance_valid(modal):
		if event.keycode == KEY_ESCAPE:
			if battle.over():
				_retry()
			else:
				_close()
		return
	if busy:
		return
	match event.keycode:
		KEY_1, KEY_2, KEY_3, KEY_4, KEY_5, KEY_6, KEY_7:
			play(event.keycode - KEY_1)
		KEY_Q:
			cast_requiem()
		KEY_ENTER, KEY_SPACE:
			end_turn()
		KEY_B:
			open_deck()
		KEY_ESCAPE:
			_panel("Fenda de Obsidiana", "1–7   Jogar carta     ·     Q   Suprema (5 EP)\nEspaço   Encerrar turno     ·     B   Baralho\nR   Recomeçar     ·     M   Som", "Continuar", _close)
		KEY_R:
			_retry()
		KEY_M:
			_say("Som desligado" if AudioManager.toggle_mute() else "Som ligado")
