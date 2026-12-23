extends Node
## QA 5.93.1 — fechamento da inspeção por teclado, mouse e toque simulado,
## sincronizado por condição/sinal com timeout e diagnóstico (sem espera
## fixa). Nenhum gesto pode jogar a carta nem deixar bloqueio persistente.
## Uso: godot --path . --resolution 1280x720 res://tools/qa_inspecao5931.tscn
##      -- --qa-profile --out=<json>

var results: Array = []
var bv: Control
var closed_count: Array = [0]

const CARD_IDS := ["vex_quick_dagger", "kaelen_iron_slash", "rinne_beacon_guard",
	"sera_veil_flame", "kaelen_iron_slash"]


func _check(step_name: String, ok: bool, detail: String = "") -> void:
	results.append({"step": step_name, "passed": ok, "detail": detail})
	print(("PASS " if ok else "FAIL ") + step_name + " " + detail)


func _wait(sec: float) -> void:
	var elapsed := 0.0
	while elapsed < sec:
		await get_tree().process_frame
		elapsed += maxf(get_process_delta_time(), 0.001)


func _wait_until(cond: Callable, timeout_msec: int = 2000) -> Dictionary:
	var t0 := Time.get_ticks_msec()
	var frames := 0
	while not bool(cond.call()):
		if Time.get_ticks_msec() - t0 >= timeout_msec:
			return {"ok": false, "msec": Time.get_ticks_msec() - t0, "frames": frames}
		await get_tree().process_frame
		frames += 1
	return {"ok": true, "msec": Time.get_ticks_msec() - t0, "frames": frames}


func _diag() -> String:
	return "visivel=%s fechando=%s alfa=%.3f travado=%s mao=%d energia=%d" % [
		str(bv._inspect_view.visible), str(bv._inspect_view.is_closing()),
		bv._inspect_view.modulate.a, str(bv._ui_locked()), bv.hand.size(), bv.energy]


func _key(code: Key) -> void:
	var ev := InputEventKey.new()
	ev.keycode = code
	ev.pressed = true
	Input.parse_input_event(ev)


func _mouse(viewport_pos: Vector2, button: MouseButton, pressed: bool) -> void:
	var scale := Vector2(get_window().size) / get_viewport().get_visible_rect().size
	var pos := viewport_pos * scale
	var mb := InputEventMouseButton.new()
	mb.button_index = button
	mb.pressed = pressed
	mb.position = pos
	mb.global_position = pos
	Input.parse_input_event(mb)


func _touch(viewport_pos: Vector2, pressed: bool) -> void:
	var scale := Vector2(get_window().size) / get_viewport().get_visible_rect().size
	var pos := viewport_pos * scale
	var st := InputEventScreenTouch.new()
	st.index = 0
	st.pressed = pressed
	st.position = pos
	Input.parse_input_event(st)


func _open_ok() -> Dictionary:
	return await _wait_until(func(): return bv._inspection_open() and bv._inspect_view.modulate.a >= 0.9)


func _close_ok() -> Dictionary:
	return await _wait_until(func(): return not bv._inspection_open())


func _ready() -> void:
	call_deferred("_run")


func _run() -> void:
	var out_path := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out_path = a.substr(6)
	DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_BORDERLESS, true)
	DisplayServer.window_set_size(Vector2i(1280, 720))
	GameState.reset_campaign()
	GameState.selected_squad = ["rinne", "kaelen", "sera"]
	GameState.start_new_run()
	GameState.enter_map_node(String(GameState.available_node_ids[0]))
	GameState.cli_force_room = "combat"
	var run_sc = (load("res://scenes/RunScene.tscn") as PackedScene).instantiate()
	run_sc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(run_sc)
	await _wait(0.6)
	bv = run_sc.content_host.get_child(0)
	bv.hand.clear()
	for id in CARD_IDS:
		bv.hand.append(CardDB.make_card(id))
	bv.energy = 9
	bv.hovered_card_idx = -1
	bv._rebuild_fanned_hand_nodes()
	bv._update_fanned_cards(1.0)
	await _wait(0.2)
	bv._inspect_view.closed.connect(func(): closed_count[0] += 1)
	var hand_before: int = bv.hand.size()
	var energy_before: int = bv.energy
	var vp_center: Vector2 = get_viewport().get_visible_rect().size * 0.5

	# 1) Teclado: I abre, Esc fecha.
	bv.hovered_card_idx = 1
	bv._update_fanned_cards(1.0)
	_key(KEY_I)
	var o1 := await _open_ok()
	_key(KEY_ESCAPE)
	var c1 := await _close_ok()
	_check("teclado_i_esc", bool(o1["ok"]) and bool(c1["ok"]) and closed_count[0] == 1
		and not bv._ui_locked() and bv.hand.size() == hand_before and bv.energy == energy_before,
		"abriu %dms fechou %dms %s" % [int(o1["msec"]), int(c1["msec"]), _diag()])

	# 2) Mouse: clique direito abre, clique esquerdo no centro fecha.
	bv.hovered_card_idx = 2
	bv._update_fanned_cards(1.0)
	_mouse(vp_center, MOUSE_BUTTON_RIGHT, true)
	var o2 := await _open_ok()
	_mouse(vp_center, MOUSE_BUTTON_RIGHT, false)
	await _wait(0.1)
	var still_open: bool = bv._inspection_open()
	_mouse(vp_center, MOUSE_BUTTON_LEFT, true)
	var c2 := await _close_ok()
	_mouse(vp_center, MOUSE_BUTTON_LEFT, false)
	await _wait(0.1)
	_check("mouse_direito_esquerdo", bool(o2["ok"]) and still_open and bool(c2["ok"])
		and closed_count[0] == 2 and not bv._ui_locked()
		and bv.hand.size() == hand_before and bv.energy == energy_before,
		"abriu %dms soltou_aberto=%s fechou %dms %s" % [int(o2["msec"]), str(still_open), int(c2["msec"]), _diag()])

	# 3) Toque simulado: toque longo abre sem jogar ao soltar; toque fecha.
	bv.hovered_card_idx = -1
	bv._update_fanned_cards(1.0)
	await _wait(0.1)
	var card_btn: Button = bv.card_nodes[1]
	var card_center: Vector2 = card_btn.get_global_rect().get_center()
	_touch(card_center, true)
	var o3 := await _wait_until(func(): return bv._inspection_open(), 2500)
	_touch(card_center, false)
	await _wait(0.15)
	var open_after_release: bool = bv._inspection_open()
	var hand_after_release: int = bv.hand.size()
	_touch(vp_center, true)
	var c3 := await _close_ok()
	_touch(vp_center, false)
	await _wait(0.1)
	_check("toque_longo_e_toque", bool(o3["ok"]) and open_after_release and bool(c3["ok"])
		and closed_count[0] == 3 and not bv._ui_locked()
		and hand_after_release == hand_before and bv.hand.size() == hand_before
		and bv.energy == energy_before,
		"abriu %dms aberto_ao_soltar=%s fechou %dms %s" % [int(o3["msec"]), str(open_after_release), int(c3["msec"]), _diag()])

	var passed := 0
	for r in results:
		if bool(r["passed"]):
			passed += 1
	var payload := {"all_passed": passed == results.size(), "passed": passed,
		"total": results.size(), "steps": results,
		"orphans": Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)}
	print("QA_INSPECAO5931 %d/%d ALL=%s" % [passed, results.size(), payload["all_passed"]])
	if out_path != "":
		var f := FileAccess.open(out_path, FileAccess.WRITE)
		if f != null:
			f.store_string(JSON.stringify(payload, "  "))
			f.close()
	await AudioManager.drain_for_qa()
	get_tree().quit(0 if payload["all_passed"] else 1)
