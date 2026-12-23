extends Node
## Bateria determinística na RunScene real. Use -- --qa-profile --out-dir=<pasta>.
const IDS := ["sera_veil_flame", "sera_abyss_pact", "sera_ash_rite", "sera_occult_cloak",
	"sera_dark_surge", "sera_nightmare_lance", "sera_crimson_eclipse", "dark_tide_whisper"]
var view
var output := ""
var failures := 0
var checks := 0
var baseline := false
var film := false
var capture := false
var cases := {}
var actor: Node
var worst_us := 0
var previous_us := 0
var measuring := false
var times: Array[int] = []
var current_case := ""
var live_input := false

func _ready() -> void:
	if GameState.save_path != "user://save_qa.json":
		printerr("Use -- --qa-profile")
		get_tree().quit(2)
		return
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out-dir="):
			output = arg.trim_prefix("--out-dir=")
		live_input = live_input or arg == "--input"
		baseline = baseline or arg == "--before"
		film = film or arg == "--film"
		capture = capture or arg == "--shots"
	if output.is_empty():
		get_tree().quit(2)
		return
	DirAccess.make_dir_recursive_absolute(output)
	call_deferred("_run")

func _process(_delta: float) -> void:
	var now := Time.get_ticks_usec()
	if measuring and previous_us > 0:
		var span := now - previous_us
		times.append(span)
		worst_us = maxi(worst_us, span)
		if span > 33333:
			print("SLOW ", current_case, " ", span / 1000.0, " ms")
	previous_us = now

func _check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
	print("PASS " if ok else "FAIL ", label)

func _shot(tag: String) -> void:
	if capture and DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(output.path_join(tag + ".png"))

func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout

func _prepare(id: String) -> void:
	GameState.stress["sera"] = 0
	view.hand.clear()
	view.discard_pile.clear()
	view.exhaust_pile.clear()
	view.draw_pile.clear()
	view.actions_used = 0
	view.combo = 0
	view.energy = 3
	view.squad_shield = 0
	view.ego_points = 0
	view.selected_target = 0
	view.turn_strike_used = false
	view.first_strike_used = false
	for enemy in view.enemies:
		enemy["max_hp"] = 180
		enemy["hp"] = 180
		enemy["tenacity"] = 20
		enemy["max_tenacity"] = 20
		enemy["shield"] = 0
		enemy["vulnerable"] = 0
		enemy["corrosion"] = 0
		enemy["action_cd"] = 9
	for card in ["kaelen_iron_slash","rinne_beacon_guard",id,"sera_occult_cloak","sera_crimson_eclipse"]:
		view.hand.append(CardDB.make_card(card))
	for k in range(4):
		view.draw_pile.append(CardDB.make_card("kaelen_iron_slash"))
	view.hovered_card_idx = -1
	view._rebuild_fanned_hand_nodes()
	view._update_fanned_cards(1.0)
	view._refresh_ui()

func _state() -> Dictionary:
	return {"hp":view.enemies[0].hp,"pa":view.energy,"stress":GameState.stress.sera,
		"shield":view.squad_shield,"discard":view.discard_pile.size(),"hand":view.hand.size(),
		"exhaust":view.exhaust_pile.size(),"played":view.actions_used,
		"vuln":view.enemies[0].vulnerable,"corrosion":view.enemies[0].corrosion}

func _play(id: String, motion: bool) -> void:
	current_case = id
	_prepare(id)
	await _wait(0.5)
	if id == IDS[0] and motion:
		await _shot("01_idle")
	var card: Dictionary = view.hand[2]
	var plan: Dictionary = view._plan_card(card, 0)
	var cost := int(plan.cost)
	var tag := id if motion else id + "_reduced"
	var before := _state()
	var ok := false
	if live_input:
		# A tecla 3 usa o mesmo caminho que o jogador. Não injeta eventos no SO.
		var ev := InputEventKey.new()
		ev.keycode = KEY_3
		ev.pressed = true
		get_viewport().push_input(ev, true)
		ev = InputEventKey.new()
		ev.keycode = KEY_3
		ev.pressed = false
		get_viewport().push_input(ev, true)
		ok = view.actions_used == 1
	else:
		ok = view.play_card(2)
	_check(ok, tag + " accepted")
	if not ok:
		return
	var resolved := _state()
	_check(int(resolved.pa) == 3 - cost + int(card.energy) and int(resolved.played) == 1, tag + " PA")
	_check(int(resolved.exhaust) == int(card.exhaust) and int(resolved.discard) == 1-int(card.exhaust), tag + " piles")
	_check(int(resolved.hand) == 4 + int(card.draw) and int(resolved.shield) == int(plan.shield), tag + " draw/shield")
	if not baseline:
		_check(actor != null and bool(actor.visible) == motion, tag + " presentation")
		if motion:
			_check(actor.current == id, tag + " clip")
	if motion and int(plan.base) > 0:
		_check(int(view._visible_enemy(0).hp) == int(before.hp), tag + " before contact")
	var flight: Dictionary = view.card_fly.back()
	var prep := false
	var release := false
	var impact := false
	var elapsed := 0.0
	while elapsed < 2.0 and view.card_fly.has(flight):
		await get_tree().process_frame
		elapsed += get_process_delta_time()
		if not prep and flight.phase == "prep" and flight.t >= 0.63:
			prep = true
			if id == IDS[0]:
				await _shot("02_charge")
		if not release and flight.phase == "flight":
			release = true
			if id == IDS[0]:
				await _shot("03_release")
		if not impact and flight.phase in ["discard","exhaust"]:
			impact = true
			if motion:
				_check(int(view._visible_enemy(0).hp) == int(resolved.hp), tag + " impact")
				if not baseline and actor != null:
					_check(actor.current == id and actor.frame == actor.cue(id, "impact"), tag + " synced")
			if id == IDS[0]:
				await _shot("04_hit")
	if motion:
		_check(impact and release and not view.card_fly.has(flight), tag + " complete")
	await _wait(0.28)
	_check(_state() == resolved, tag + " exactly once")
	cases[tag] = resolved
	print("STATE ", tag, " ", JSON.stringify(resolved))

func _sequence() -> void:
	_prepare(IDS[0])
	view.hand.clear()
	for id in IDS:
		view.hand.append(CardDB.make_card(id))
	view.energy = 16
	view._rebuild_fanned_hand_nodes()
	view._refresh_ui()
	await _wait(1.1)
	var meter := 0
	measuring = true
	for id in IDS:
		current_case = id
		var idx := -1
		for i in range(view.hand.size()):
			if view.hand[i].id == id:
				idx = i
				break
		var before := _state()
		var accepted: bool = idx >= 0 and view.play_card(idx)
		_check(accepted, id + " continuous")
		if not accepted:
			continue
		meter += 1
		var flight: Dictionary = view.card_fly.back()
		var until := Time.get_ticks_msec() + 6000
		while view.card_fly.has(flight) and Time.get_ticks_msec() < until:
			await get_tree().process_frame
		await _wait(0.2)
		_check(view.actions_used == meter and not view.card_fly.has(flight), id + " resolved")
		cases[id] = _state()
		print("CONTINUOUS ", id, " ", before.hp, " -> ", view.enemies[0].hp)
	measuring = false
	_check(view.exhaust_pile.size() == 1 and meter == 8, "eight plays with one exhausted")
	if not baseline:
		GameState.squad_hp -= 1
		await get_tree().process_frame
		await get_tree().process_frame
		_check(actor.current == "dano_medio", "party damage reaction")
		await _wait(0.75)
		_check(actor.current == "idle_principal", "reaction recovered")

func _run() -> void:
	GameState.reset_campaign()
	GameState.selected_squad = ["rinne","kaelen","sera"]
	GameState.reduced_motion = false
	GameState.battle_speed = 1.0
	seed(5942026)
	GameState.start_new_run()
	GameState.enter_map_node(String(GameState.available_node_ids[0]))
	GameState.cli_force_room = "combat"
	var run = load("res://scenes/RunScene.tscn").instantiate()
	run.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(run)
	await _wait(0.8)
	view = run.content_host.get_child(0)
	actor = view.find_child("Sera594B", true, false)
	_check(view.hero_boxes.size() == 3, "real party")
	if not baseline:
		if actor == null:
			printerr("FAIL Sera594B absent")
			get_tree().quit(2)
			return
		var limit := Time.get_ticks_msec() + 16000
		while not actor.all_ready() and Time.get_ticks_msec() < limit:
			await get_tree().process_frame
		_check(actor.all_ready(), "pages ready")
	print("STAGE ", view.size, " party=",view.hero_boxes.size()," enemies=",view.enemies.size())
	_prepare(IDS[0])
	await _wait(0.65)
	if not film:
		view.energy = 0
		var denied := _state()
		_check(not view.play_card(2) and _state() == denied and view.card_fly.is_empty(), "0 PA rejected")
		await _wait(1.25)
	var chain := OS.get_cmdline_user_args().has("--chain")
	if chain:
		GameState.battle_speed = 1.8 if OS.get_cmdline_user_args().has("--fast") else 1.0
		await _sequence()
	else:
		measuring = not capture and not film
		for id in IDS:
			await _play(id, true)
			if film and not OS.get_cmdline_user_args().has("--all"):
				break
	if not film and not chain:
		GameState.reduced_motion = true
		await _play(IDS[0], false)
		GameState.reduced_motion = false
		await _wait(0.2)
	measuring = false
	print("METRICS worst_ms=",worst_us/1000.0," vram_mib=", Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED)/1048576.0)
	if not times.is_empty():
		var duration := 0
		for span in times:
			duration += span
		times.sort()
		print("PROFILE frames=", times.size(), " fps=", times.size()*1000000.0/duration, " p99_ms=", times[int(times.size()*0.99)]/1000.0, " slow=", times.size()-times.bsearch(33334))
	var file := FileAccess.open(output.path_join("cases.json"),FileAccess.WRITE)
	file.store_string(JSON.stringify(cases,"  "))
	file.close()
	print("RESULT checks=",checks," fails=",failures)
	get_tree().quit(1 if failures > 0 else 0)
