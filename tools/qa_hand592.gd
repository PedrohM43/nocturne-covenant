extends Node
## QA 5.92 — mão legível: limites globais (cantos transformados), recortes,
## custo/nome/efeito em repouso, foco, Encerrar turno inteiro, arraste,
## inspeção e cancelamento. Matriz 1/5/8 cartas x 6 resoluções.
## Uso: godot --path . --resolution 1280x720 res://tools/qa_hand592.tscn
##      -- --qa-profile --out=<json> [--shots=<dir>] [--tag=antes]

var results: Array = []
var measures: Array = []
var bv: Control
var shots_dir := ""
var tag := "qa"

const CARD_IDS := ["vex_quick_dagger", "kaelen_iron_slash", "rinne_beacon_guard",
	"sera_veil_flame", "kaelen_iron_slash", "vex_quick_dagger",
	"rinne_beacon_guard", "sera_veil_flame"]
const RESOLUTIONS := [Vector2i(960, 540), Vector2i(1280, 720), Vector2i(1600, 900),
	Vector2i(1920, 1080), Vector2i(1080, 720), Vector2i(2340, 1080)]


func _check(step_name: String, ok: bool, detail: String = "") -> void:
	results.append({"step": step_name, "passed": ok, "detail": detail})
	print(("PASS " if ok else "FAIL ") + step_name + " " + detail)


func _wait(sec: float) -> void:
	var elapsed := 0.0
	while elapsed < sec:
		await get_tree().process_frame
		elapsed += maxf(get_process_delta_time(), 0.001)


# 5.93.1: sincroniza por condicao com timeout de falha (nao espera fixa).
# A espera fixa de 0,3 s era menor que o fade de fechamento (~0,34 s) e
# falhava sob contencao de CPU, igual na base 5.93.
func _wait_until(cond: Callable, timeout_msec: int = 2000) -> Dictionary:
	var t0 := Time.get_ticks_msec()
	var frames := 0
	while not bool(cond.call()):
		if Time.get_ticks_msec() - t0 >= timeout_msec:
			return {"ok": false, "msec": Time.get_ticks_msec() - t0, "frames": frames}
		await get_tree().process_frame
		frames += 1
	return {"ok": true, "msec": Time.get_ticks_msec() - t0, "frames": frames}


func _corners(c: Control) -> Array:
	var xf := c.get_global_transform()
	return [xf * Vector2.ZERO, xf * Vector2(c.size.x, 0.0),
		xf * Vector2(0.0, c.size.y), xf * c.size]


func _inside(corners: Array, vp: Vector2, tol: float = 1.5) -> bool:
	for pt in corners:
		var p: Vector2 = pt
		if p.x < -tol or p.y < -tol or p.x > vp.x + tol or p.y > vp.y + tol:
			return false
	return true


func _rect_inside(r: Rect2, vp: Vector2, tol: float = 1.5) -> bool:
	return r.position.x >= -tol and r.position.y >= -tol \
		and r.end.x <= vp.x + tol and r.end.y <= vp.y + tol


func _set_hand(n: int) -> void:
	bv.hand.clear()
	for i in range(n):
		bv.hand.append(CardDB.make_card(CARD_IDS[i]))
	bv.energy = 9
	bv.hovered_card_idx = -1
	bv._rebuild_fanned_hand_nodes()
	bv._update_fanned_cards(1.0)


func _root_vb() -> VBoxContainer:
	for ch in bv.get_children():
		if ch is VBoxContainer:
			for sub in ch.get_children():
				if sub == bv.bot_bar_root:
					return ch
	return null


func _measure_layout(res: Vector2i, vp: Vector2) -> Dictionary:
	var root := _root_vb()
	var parts: Array = []
	var total := 0.0
	if root != null:
		var sep := float(root.get_theme_constant("separation"))
		for ch in root.get_children():
			var m: Vector2 = (ch as Control).get_combined_minimum_size()
			parts.append({"name": String(ch.name), "min_h": m.y, "min_w": m.x,
				"rect": str((ch as Control).get_global_rect())})
			total += m.y
		total += sep * float(maxi(0, root.get_child_count() - 1))
	return {"res": "%dx%d" % [res.x, res.y], "content": str(vp),
		"root_rect": str(root.get_global_rect()) if root != null else "",
		"sum_min_h": total, "parts": parts,
		"tray_rect": str(bv.bot_bar_root.get_global_rect()),
		"hand_rect": str(bv.hand_area.get_global_rect()),
		"end_turn_rect": str(bv.end_turn_btn.get_global_rect())}


func _shot(name: String) -> void:
	if shots_dir == "":
		return
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	if img != null:
		img.save_png(shots_dir.path_join(name + "_" + tag + ".png"))


func _click_at(viewport_pos: Vector2, pressed: bool) -> void:
	var scale := Vector2(get_window().size) / get_viewport().get_visible_rect().size
	var pos := viewport_pos * scale
	var mb := InputEventMouseButton.new()
	mb.button_index = MOUSE_BUTTON_LEFT
	mb.pressed = pressed
	mb.position = pos
	mb.global_position = pos
	Input.parse_input_event(mb)


func _motion_to(viewport_pos: Vector2) -> void:
	var scale := Vector2(get_window().size) / get_viewport().get_visible_rect().size
	var pos := viewport_pos * scale
	var mm := InputEventMouseMotion.new()
	mm.position = pos
	mm.global_position = pos
	mm.velocity = Vector2(0, -600)
	Input.parse_input_event(mm)


func _ready() -> void:
	call_deferred("_run")


func _run() -> void:
	var out_path := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out_path = a.substr(6)
		elif a.begins_with("--shots="):
			shots_dir = a.substr(8)
		elif a.begins_with("--tag="):
			tag = a.substr(6)
	DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_BORDERLESS, true)
	GameState.reset_campaign()
	GameState.selected_squad = ["rinne", "kaelen", "sera"]
	GameState.start_new_run()
	# Caminho real do jogador: RunScene (barra de incursao de 56 px) com a
	# BattleView no content_host. Isolar a BattleView escondia o defeito.
	GameState.enter_map_node(String(GameState.available_node_ids[0]))
	GameState.cli_force_room = "combat"
	var run_sc = (load("res://scenes/RunScene.tscn") as PackedScene).instantiate()
	run_sc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(run_sc)
	await _wait(0.6)
	bv = run_sc.content_host.get_child(0)

	for res in RESOLUTIONS:
		DisplayServer.window_set_size(res)
		await _wait(0.45)
		var vp: Vector2 = get_viewport().get_visible_rect().size
		for n in [1, 5, 8]:
			_set_hand(n)
			await _wait(0.12)
			bv._update_fanned_cards(1.0)
			var m := _measure_layout(res, vp)
			m["hand"] = n
			measures.append(m)
			var problems: Array = []
			if not _rect_inside(bv.bot_bar_root.get_global_rect(), vp):
				problems.append("bandeja_fora:" + str(bv.bot_bar_root.get_global_rect()))
			if not _rect_inside(bv.end_turn_btn.get_global_rect(), vp):
				problems.append("encerrar_fora:" + str(bv.end_turn_btn.get_global_rect()))
			for i in range(bv.card_nodes.size()):
				var btn: Button = bv.card_nodes[i]
				if not _inside(_corners(btn), vp):
					problems.append("carta%d_cantos:%s" % [i, str(_corners(btn))])
				var desc_panel: Control = btn.get_meta("desc_panel", null)
				var desc_lbl: Label = btn.get_meta("desc_lbl", null)
				var cost_badge: Control = btn.get_meta("cost_badge", null)
				var title_lbl: Label = btn.get_meta("title", null)
				var compact_lbl: Label = btn.get_meta("compact_title", null)
				if desc_panel == null or not _rect_inside(desc_panel.get_global_rect(), vp):
					problems.append("carta%d_efeito_fora" % i)
				if desc_lbl == null or not desc_lbl.visible or desc_lbl.text.strip_edges() == "":
					problems.append("carta%d_sem_efeito" % i)
				if cost_badge == null or not _rect_inside(cost_badge.get_global_rect(), vp):
					problems.append("carta%d_custo_fora" % i)
				var name_ok := (title_lbl != null and title_lbl.visible
					and title_lbl.text.strip_edges() != ""
					and _rect_inside(title_lbl.get_global_rect(), vp)) \
					or (compact_lbl != null and compact_lbl.visible
					and compact_lbl.text.strip_edges() != ""
					and _rect_inside(compact_lbl.get_global_rect(), vp))
				if not name_ok:
					problems.append("carta%d_nome" % i)
			_check("mao_%d_%dx%d" % [n, res.x, res.y], problems.is_empty(),
				"conteudo=%s soma_min=%.0f bandeja=%s %s" % [str(vp),
				float(m["sum_min_h"]), str(bv.bot_bar_root.get_global_rect()),
				";".join(problems)])
			if res == Vector2i(1280, 720) and n in [5, 8]:
				await _shot("qa_mao%d_1280x720" % n)
			# Foco na carta do meio: destaque claro e tudo dentro da tela.
			var mid: int = n / 2
			bv.hovered_card_idx = mid
			bv._update_fanned_cards(1.0)
			await _wait(0.05)
			var fbtn: Button = bv.card_nodes[mid]
			var frame: Control = fbtn.get_meta("focus_frame", null)
			var fdesc: Control = fbtn.get_meta("desc_panel", null)
			var focus_ok: bool = _inside(_corners(fbtn), vp) \
				and frame != null and frame.visible \
				and fdesc != null and _rect_inside(fdesc.get_global_rect(), vp) \
				and _rect_inside(bv.end_turn_btn.get_global_rect(), vp)
			_check("foco_%d_%dx%d" % [n, res.x, res.y], focus_ok,
				"cantos=%s moldura=%s" % [str(_corners(fbtn)),
				str(frame.visible) if frame != null else "sem_moldura"])
			if res == Vector2i(1280, 720) and n == 5:
				await _shot("qa_foco5_1280x720")
			bv.hovered_card_idx = -1
			bv._update_fanned_cards(1.0)

	# Interações reais em 1280x720, mão de 5.
	DisplayServer.window_set_size(Vector2i(1280, 720))
	await _wait(0.45)
	_set_hand(5)
	await _wait(0.15)
	bv._update_fanned_cards(1.0)
	var hand_before: int = bv.hand.size()
	var energy_before: int = bv.energy
	var card0: Button = bv.card_nodes[0]
	var center0: Vector2 = card0.get_global_rect().get_center()
	_click_at(center0, true)
	await _wait(0.08)
	_motion_to(center0 + Vector2(0, -160))
	await _wait(0.08)
	_motion_to(Vector2(90, 110))
	await _wait(0.08)
	var dragging: bool = bv._drag_active
	_click_at(Vector2(90, 110), false)
	await _wait(0.25)
	_check("arraste_cancelamento_real", dragging and not bv._drag_active
		and bv.hand.size() == hand_before and bv.energy == energy_before,
		"arrastou=%s mao=%d energia=%d" % [str(dragging), bv.hand.size(), bv.energy])
	# Inspeção por tecla I com foco, Esc fecha sem jogar.
	bv.hovered_card_idx = 1
	bv._update_fanned_cards(1.0)
	var closed_count := [0]
	bv._inspect_view.closed.connect(func(): closed_count[0] += 1)
	var key_i := InputEventKey.new()
	key_i.keycode = KEY_I
	key_i.pressed = true
	Input.parse_input_event(key_i)
	var open_r := await _wait_until(func(): return bv._inspection_open() and bv._inspect_view.modulate.a >= 0.9)
	var insp_open: bool = bv._inspection_open()
	if insp_open:
		await _shot("qa_inspecao_1280x720")
	var key_esc := InputEventKey.new()
	key_esc.keycode = KEY_ESCAPE
	key_esc.pressed = true
	Input.parse_input_event(key_esc)
	var close_r := await _wait_until(func(): return not bv._inspection_open())
	var diag := ""
	if not bool(close_r["ok"]):
		diag = " visivel=%s fechando=%s alfa=%.3f travado=%s foco=%s" % [
			str(bv._inspect_view.visible), str(bv._inspect_view.is_closing()),
			bv._inspect_view.modulate.a, str(bv._ui_locked()),
			str(get_viewport().gui_get_focus_owner())]
	_check("inspecao_e_esc", bool(open_r["ok"]) and bool(close_r["ok"])
		and closed_count[0] == 1 and not bv._ui_locked()
		and bv.hand.size() == hand_before and bv.energy == energy_before,
		"abriu=%s (%dms/%df) fechou=%s (%dms/%df) sinal=%d mao=%d%s" % [
		str(insp_open), int(open_r["msec"]), int(open_r["frames"]),
		str(not bv._inspection_open()), int(close_r["msec"]), int(close_r["frames"]),
		closed_count[0], bv.hand.size(), diag])

	var passed := 0
	for r in results:
		if bool(r["passed"]):
			passed += 1
	var payload := {"all_passed": passed == results.size(), "passed": passed,
		"total": results.size(), "steps": results, "measures": measures,
		"orphans": Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)}
	print("QA_HAND592 %d/%d ALL=%s" % [passed, results.size(), payload["all_passed"]])
	if out_path != "":
		var f := FileAccess.open(out_path, FileAccess.WRITE)
		if f != null:
			f.store_string(JSON.stringify(payload, "  "))
			f.close()
	await AudioManager.drain_for_qa()
	get_tree().quit(0 if payload["all_passed"] else 1)
