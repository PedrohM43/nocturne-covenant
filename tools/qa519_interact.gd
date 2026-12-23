extends SceneTree
# 5.18 P0: regressao de interacao INDEPENDENTE de FPS.
# Causa das falhas da 5.17 (auditoria Revisao_517_Interacao): o teste
# esperava 40 QUADROS; a pressao longa do BattleView e ~350 ms de tempo.
# A 144 FPS, 40 quadros = 278 ms e o teste soltava antes da inspecao.
# Aqui todas as esperas sao por TEMPO DE SIMULACAO (soma dos deltas) ou
# por CONDICAO OBSERVAVEL com timeout explicito. Nenhuma logica do jogo
# foi alterada para o teste passar.
# Uso: godot --path . --script tools/qa519_interact.gd -- --fps=144
var results: Array = []
var fps_target := 60
var bv: Control

func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--fps="):
			fps_target = clampi(int(a.substr(6)), 10, 480)
	Engine.max_fps = fps_target
	call_deferred("_run")

func _sim_delta() -> float:
	# Delta de simulacao do frame atual (independente da taxa de quadros).
	if bv != null and is_instance_valid(bv):
		return maxf(bv.get_process_delta_time(), 0.0)
	return 1.0 / float(maxi(fps_target, 1))

func wait_sec(sec: float) -> float:
	var elapsed := 0.0
	while elapsed < sec:
		await process_frame
		elapsed += _sim_delta()
	return elapsed

func wait_until(cond: Callable, timeout_sec: float) -> Dictionary:
	var elapsed := 0.0
	while elapsed < timeout_sec:
		if bool(cond.call()):
			return {"ok": true, "elapsed": elapsed}
		await process_frame
		elapsed += _sim_delta()
	return {"ok": bool(cond.call()), "elapsed": elapsed}

func _check(name: String, ok: bool, detail: String = "") -> void:
	results.append({"check": name, "passed": ok, "detail": detail, "fps": fps_target})
	print("QA519 ", name, " ", "PASS" if ok else "FAIL", " fps=", fps_target, " ", detail)

func move(pos: Vector2, held: bool) -> void:
	var e := InputEventMouseMotion.new()
	e.position = pos
	e.global_position = pos
	e.button_mask = 1 if held else 0
	root.push_input(e, true)

func button(pos: Vector2, held: bool, idx: int = 1) -> void:
	var e := InputEventMouseButton.new()
	e.position = pos
	e.global_position = pos
	e.pressed = held
	e.button_index = idx
	e.button_mask = 1 if held and idx == 1 else 0
	root.push_input(e, true)

func key(k: Key) -> void:
	var e := InputEventKey.new()
	e.keycode = k
	e.pressed = true
	root.push_input(e, true)

func reset_hand() -> void:
	bv.call("_qa510_set_hand", ["kaelen_iron_slash", "sera_veil_flame", "rinne_beacon_guard"])
	bv.energy = 9
	if bv.enemies.size() > 0:
		bv.enemies[0]["hp"] = 56
		bv.enemies[0]["max_hp"] = 56

func card_pos(idx: int) -> Vector2:
	return bv.call("_qa510_card_center_global", idx)

func short_click(idx: int) -> void:
	var p := card_pos(idx)
	move(p, false)
	await wait_sec(0.06)
	button(p, true)
	await wait_sec(0.07)  # clique curto: bem abaixo dos 350 ms
	button(p, false)

func _run() -> void:
	var gs := root.get_node("GameState")
	var am := root.get_node("AudioManager")
	am.set("muted", true)
	gs.reset_campaign()
	seed(519519)
	gs.selected_squad = ["vex", "kaelen", "sera"]
	gs.start_new_run()
	var bv_script := load("res://scripts/ui/BattleView.gd") as GDScript
	bv = bv_script.new()
	bv.set("room_type", "combat")
	bv.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	gs.battle_speed = 1.0
	gs.reduced_motion = false
	root.add_child(bv)
	await wait_sec(0.5)
	reset_hand()
	await wait_sec(0.7)
	var enemy_pos: Vector2 = bv.enemy_boxes[0].btn.get_global_rect().get_center()

	# 1) Clique curto joga exatamente uma carta.
	await short_click(0)
	var w1: Dictionary = await wait_until(func() -> bool: return bv.hand.size() == 2, 1.5)
	await wait_sec(0.4)
	_check("short_click_plays_once", bool(w1["ok"]) and bv.hand.size() == 2 and bv.energy == 8,
		"elapsed=%.3f energy=%d hand=%d" % [float(w1["elapsed"]), bv.energy, bv.hand.size()])

	# 2) Pressao prolongada abre inspecao (espera por condicao, nao quadros).
	reset_hand()
	await wait_sec(0.5)
	var p := card_pos(0)
	move(p, false)
	await wait_sec(0.06)
	button(p, true)
	var w2: Dictionary = await wait_until(func() -> bool: return bool(bv.call("_inspection_open")), 1.5)
	_check("long_press_opens_inspection", bool(w2["ok"]) and bv.hand.size() == 3 and bv.energy == 9,
		"elapsed=%.3f (limiar do jogo ~0.350)" % float(w2["elapsed"]))

	# 3+4) Mover e soltar sobre inimigo durante inspecao nao joga/consome.
	move(enemy_pos, true)
	await wait_sec(0.15)
	var still_open: bool = bool(bv.call("_inspection_open"))
	button(enemy_pos, false)
	await wait_sec(0.4)
	_check("move_after_inspection_no_play", still_open and bv.hand.size() == 3,
		"hand=%d" % bv.hand.size())
	_check("release_on_enemy_no_consume",
		bool(bv.call("_inspection_open")) and bv.energy == 9 and bv.hand.size() == 3 and int(bv.enemies[0]["hp"]) == 56,
		"energy=%d hand=%d hp=%d" % [bv.energy, bv.hand.size(), int(bv.enemies[0]["hp"])])

	# 5) Encerrar turno bloqueado durante inspecao.
	bv.call("end_turn")
	await wait_sec(0.3)
	_check("end_turn_blocked", bv.hand.size() == 3 and bool(bv.call("_inspection_open")))

	# 6) ESC fecha.
	key(KEY_ESCAPE)
	var w6: Dictionary = await wait_until(func() -> bool: return not bool(bv.call("_inspection_open")), 1.0)
	_check("esc_closes", bool(w6["ok"]), "elapsed=%.3f" % float(w6["elapsed"]))
	await wait_sec(0.3)

	# 7) Clique externo fecha (reabrir com pressao longa, caminho provado).
	p = card_pos(0)
	move(p, false)
	await wait_sec(0.06)
	button(p, true)
	var w7a: Dictionary = await wait_until(func() -> bool: return bool(bv.call("_inspection_open")), 1.0)
	await wait_sec(0.2)
	button(p, false)
	await wait_sec(0.1)
	button(Vector2(60, 60), true)
	await wait_sec(0.07)
	button(Vector2(60, 60), false)
	var w7: Dictionary = await wait_until(func() -> bool: return not bool(bv.call("_inspection_open")), 1.0)
	_check("outside_click_closes", bool(w7a["ok"]) and bool(w7["ok"]) and bv.hand.size() == 3,
		"open=%.3f close=%.3f" % [float(w7a["elapsed"]), float(w7["elapsed"])])
	await wait_sec(0.3)

	# 8) Primeiro clique apos fechar continua funcionando.
	await short_click(0)
	var w8: Dictionary = await wait_until(func() -> bool: return bv.hand.size() == 2, 1.5)
	_check("first_click_after_close_plays", bool(w8["ok"]) and bv.energy == 8,
		"elapsed=%.3f energy=%d hand=%d" % [float(w8["elapsed"]), bv.energy, bv.hand.size()])
	await wait_sec(0.5)

	# 9) Arraste valido (soltar sobre inimigo) joga a carta.
	reset_hand()
	await wait_sec(0.5)
	p = card_pos(0)
	move(p, false)
	await wait_sec(0.06)
	button(p, true)
	for i in range(1, 7):
		move(p.lerp(enemy_pos, float(i) / 6.0), true)
		await wait_sec(0.05)
	button(enemy_pos, false)
	var w9: Dictionary = await wait_until(func() -> bool: return bv.hand.size() == 2, 1.5)
	_check("valid_drag_plays", bool(w9["ok"]) and bv.energy == 8,
		"elapsed=%.3f energy=%d hand=%d" % [float(w9["elapsed"]), bv.energy, bv.hand.size()])
	await wait_sec(0.5)

	# 10) Arraste cancelado (voltar e soltar na mao) preserva energia.
	reset_hand()
	await wait_sec(0.5)
	p = card_pos(0)
	move(p, false)
	await wait_sec(0.06)
	button(p, true)
	move(p + Vector2(0, -140), true)
	await wait_sec(0.15)
	move(p, true)
	await wait_sec(0.15)
	button(p, false)
	await wait_sec(0.5)
	_check("cancelled_drag_preserves_energy", bv.energy == 9 and bv.hand.size() == 3,
		"energy=%d hand=%d" % [bv.energy, bv.hand.size()])

	# 11) Soltar sobre HUD cancela.
	p = card_pos(0)
	move(p, false)
	await wait_sec(0.06)
	button(p, true)
	await wait_sec(0.05)
	move(Vector2(560, 80), true)
	await wait_sec(0.15)
	button(Vector2(560, 80), false)
	await wait_sec(0.5)
	_check("hud_drop_cancels", bv.energy == 9 and bv.hand.size() == 3,
		"energy=%d hand=%d" % [bv.energy, bv.hand.size()])

	# 12) Cliques rapidos repetidos nao duplicam a acao.
	p = card_pos(0)
	move(p, false)
	await wait_sec(0.06)
	for i in range(3):
		button(p, true)
		await wait_sec(0.03)
		button(p, false)
		await wait_sec(0.03)
	await wait_sec(0.8)
	_check("rapid_clicks_no_duplicate", bv.hand.size() == 2 and bv.energy == 8,
		"energy=%d hand=%d" % [bv.energy, bv.hand.size()])

	var passed := results.filter(func(r): return bool(r["passed"])).size()
	print("QA519INTERACT ", passed, "/", results.size(), " fps=", fps_target)
	var out := OS.get_environment("APPDATA") + "/qa519_interact_%d.json" % fps_target
	var f := FileAccess.open(out, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify({"fps": fps_target, "passed": passed,
			"total": results.size(), "results": results}, "\t"))
		f.close()
	bv.queue_free()
	await wait_sec(0.2)
	await am.drain_for_qa()
	quit(0 if passed == results.size() else 1)
