extends SceneTree
# 5.15 regressao por eventos reais do viewport: hold modal, fechar por
# clique/Esc, primeiro clique apos fechar, encerrar turno bloqueado,
# cancelamento sobre HUD.
var results: Array = []

func _initialize() -> void:
	call_deferred("_run")

func _wait(n: int) -> void:
	for _i in range(n):
		await process_frame

func _check(name: String, ok: bool, detail: String = "") -> void:
	results.append({"check": name, "passed": ok, "detail": detail})
	print("QA515BUG ", name, " ", "PASS" if ok else "FAIL", " ", detail)

func move(pos: Vector2, held: bool) -> void:
	var e := InputEventMouseMotion.new()
	e.position = pos
	e.global_position = pos
	e.button_mask = 1 if held else 0
	root.push_input(e, true)

func button(pos: Vector2, held: bool) -> void:
	var e := InputEventMouseButton.new()
	e.position = pos
	e.global_position = pos
	e.pressed = held
	e.button_index = 1
	e.button_mask = 1 if held else 0
	root.push_input(e, true)

func key(k: Key) -> void:
	var e := InputEventKey.new()
	e.keycode = k
	e.pressed = true
	root.push_input(e, true)

func _run() -> void:
	var gs := root.get_node("GameState")
	var am := root.get_node("AudioManager")
	am.set("muted", true)
	gs.reset_campaign()
	seed(514514)
	gs.selected_squad = ["vex", "kaelen", "sera"]
	gs.start_new_run()
	var bv_script := load("res://scripts/ui/BattleView.gd") as GDScript
	var bv: Control = bv_script.new()
	bv.set("room_type", "combat")
	bv.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	gs.battle_speed = 1.0
	gs.reduced_motion = false
	root.add_child(bv)
	await _wait(20)
	bv.call("_qa510_set_hand", ["kaelen_iron_slash", "sera_veil_flame", "rinne_beacon_guard"])
	await _wait(40)
	var enemy_pos: Vector2 = bv.enemy_boxes[0].btn.get_global_rect().get_center()
	# 1) hold + mover + soltar sobre inimigo: nao joga
	var p: Vector2 = bv.call("_qa510_card_center_global", 0)
	move(p, false)
	await process_frame
	button(p, true)
	await _wait(40)
	var open1: bool = bv.call("_inspection_open")
	move(enemy_pos, true)
	await _wait(7)
	button(enemy_pos, false)
	await _wait(30)
	_check("hold_modal_no_play", open1 and bv.call("_inspection_open") and bv.energy == 9 and bv.hand.size() == 3 and bv.enemies[0].hp == 56,
		"energy=%d hand=%d hp=%d drag=%d" % [bv.energy, bv.hand.size(), bv.enemies[0].hp, bv._drag_idx])
	# 2) encerrar turno bloqueado durante inspecao
	bv.call("end_turn")
	await _wait(10)
	_check("end_turn_blocked", bv.hand.size() == 3 and bv.call("_inspection_open"))
	# 3) fechar por Esc e primeiro clique joga
	key(KEY_ESCAPE)
	await _wait(40)
	var closed_esc: bool = not bv.call("_inspection_open")
	p = bv.call("_qa510_card_center_global", 0)
	move(p, false)
	await _wait(5)
	button(p, true)
	await _wait(3)
	button(p, false)
	await _wait(40)
	_check("esc_close_first_click_plays", closed_esc and bv.energy == 8 and bv.hand.size() == 2,
		"energy=%d hand=%d" % [bv.energy, bv.hand.size()])
	# 4) reabrir (clique direito via hover) e fechar por clique
	bv.set("hovered_card_idx", 0)
	var rb := InputEventMouseButton.new()
	rb.position = p
	rb.global_position = p
	rb.pressed = true
	rb.button_index = 2
	root.push_input(rb, true)
	await _wait(20)
	var open2: bool = bv.call("_inspection_open")
	button(Vector2(640, 360), true)
	await _wait(3)
	button(Vector2(640, 360), false)
	await _wait(40)
	_check("click_close", open2 and not bv.call("_inspection_open") and bv.hand.size() == 2)
	# 5) arrastar e soltar sobre HUD cancela sem consumir
	var e_before: int = bv.energy
	var h_before: int = bv.hand.size()
	p = bv.call("_qa510_card_center_global", 0)
	move(p, false)
	await _wait(5)
	button(p, true)
	await _wait(3)
	move(Vector2(560, 80), true)
	await _wait(7)
	button(Vector2(560, 80), false)
	await _wait(30)
	_check("hud_drop_cancels", bv.energy == e_before and bv.hand.size() == h_before,
		"energy=%d hand=%d" % [bv.energy, bv.hand.size()])
	var passed := results.filter(func(r): return bool(r["passed"])).size()
	print("QA515BUGS ", passed, "/", results.size())
	var out := OS.get_environment("APPDATA") + "/qa515_interact.json"
	var f := FileAccess.open(out, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(results, "\t"))
		f.close()
	bv.queue_free()
	await _wait(4)
	await am.drain_for_qa()
	quit(0 if passed == results.size() else 1)
