extends Node
## QA 5.93 — agente de jogabilidade: joga uma expedicao completa pelas
## interfaces reais (cliques/teclas no viewport), com estrategia documentada
## e apenas informacao visivel ao jogador (mao, intencoes, PV, mapa).
## NUNCA chama finish_run, nao altera vida/recursos/energia/cartas, nao
## teleporta, nao pula chefes, nao muda dificuldade/probabilidades/save.
## Setup permitido e registrado: perfil isolado (--qa-profile), semente de
## QA para reprodutibilidade, trio escolhido na formacao, opcoes do jogador
## (velocidade 1,8x / movimento reduzido) quando pedidas por argumento.
## Uso: godot --path . --resolution 1280x720 res://tools/qa_agent593.tscn
##   -- --qa-profile --mode=win|defeat|retreat|balance --seed=N
##      --squad=kaelen,rinne,vex --entry=menu|town|continue
##      [--fresh=1] [--retreat-after=N] [--retreat-boss=1] [--descend=1]
##      [--timescale=4] [--fast=1] [--stop-after-rooms=N] --out=<json>
##      [--order=guard|archive] [--visit-stop=tavern|tower|order|report|nina|forge|garden|passage]

var mode := "win"
var seed_value := 593001
var desired_squad: Array = []
var entry := "town"
var prologue_clock := -1
var prologue_auto := false
var visit_order := "guard"
var visit_stop := ""
var council_stop := ""
var city_plan := "escort"
var council_instance := 0
var cistern_instance := 0
var cistern_stop := ""
var witness_instance := 0
var witness_stop := ""
var tide_instance := 0
var tide_stop := ""
var _bell_hp := -1
var _bell_release := false
var _bell_images := false
var _bell_mismatch := false
var _cine_last := ""
var visit_first := true
var visit_knocks := 0
var visit_before: Dictionary = {}
var last_visit_id := 0
var last_glass := -1
var recording := false
var fresh := true
var retreat_after := -1
var retreat_boss := false
var descend := true
var time_scale := 1.0
var fast := false
var stop_after_rooms := -1
var out_path := ""
var shots_dir := ""

var started_msec := 0
var actions := 0
var max_actions := 6000
var outcome := ""
var rooms_log: Array = []
var cards_played: Dictionary = {}
var supremas_used := 0
var damage_dealt := 0
var damage_taken := 0
var turns_total := 0
var collapses_seen := 0
var _collapse_known: Dictionary = {}
var counters_before: Dictionary = {}
var counters_after: Dictionary = {}
var checks: Array = []
var notes: Array = []
var _retreat_cancel_done := false
var _last_enemy_hp_total := -1
var _last_squad_hp := -1
var _battle_key := ""
var _shot_count := 0


func _check(step_name: String, ok: bool, detail: String = "") -> void:
	checks.append({"step": step_name, "passed": ok, "detail": detail})
	print(("PASS " if ok else "FAIL ") + step_name + " " + detail)


func _note(msg: String) -> void:
	if recording:
		print("TAKE ", Engine.get_process_frames(), " ", msg)
	notes.append(msg)
	print("AGENT593 " + msg)


func _wait(sec: float) -> void:
	if recording:
		await get_tree().create_timer(sec).timeout
		return
	# Espera em tempo real (animacoes escalam com time_scale).
	var until := Time.get_ticks_msec() + int(sec * 1000.0 / maxf(time_scale, 0.25))
	while Time.get_ticks_msec() < until:
		await get_tree().process_frame


func _click(viewport_pos: Vector2) -> void:
	var scale := Vector2(get_window().size) / get_viewport().get_visible_rect().size
	var pos := viewport_pos * scale
	var motion := InputEventMouseMotion.new()
	motion.position = pos
	motion.global_position = pos
	Input.parse_input_event(motion)
	await _wait(0.05)
	for pressed in [true, false]:
		var mb := InputEventMouseButton.new()
		mb.button_index = MOUSE_BUTTON_LEFT
		mb.pressed = pressed
		mb.position = pos
		mb.global_position = pos
		Input.parse_input_event(mb)
		await _wait(0.05)


func _key(keycode: Key) -> void:
	var ev := InputEventKey.new()
	ev.keycode = keycode
	ev.physical_keycode = keycode
	ev.pressed = true
	Input.parse_input_event(ev)
	await _wait(0.04)
	ev = InputEventKey.new()
	ev.keycode = keycode
	ev.physical_keycode = keycode
	ev.pressed = false
	Input.parse_input_event(ev)


func _click_control(c: Control) -> bool:
	if c == null or not is_instance_valid(c) or not c.is_visible_in_tree():
		return false
	# Botao dentro de ScrollContainer: rola ate ele antes de clicar.
	var anc: Node = c.get_parent()
	while anc != null:
		if anc is ScrollContainer:
			(anc as ScrollContainer).ensure_control_visible(c)
			await _wait(0.35)
			break
		anc = anc.get_parent()
	var rect := c.get_global_rect()
	var vp := get_viewport().get_visible_rect()
	if not vp.grow(-4.0).has_point(rect.get_center()):
		# Fora da tela: foco + Enter (entrada real de teclado).
		c.grab_focus()
		await _wait(0.2)
		await _key(KEY_ENTER)
		return true
	await _click(rect.get_center())
	return true


func _find_button(root: Node, text_part: String) -> Button:
	if root == null:
		return null
	for n in root.find_children("*", "Button", true, false):
		var b := n as Button
		if b.is_visible_in_tree() and not b.disabled and String(b.text).contains(text_part):
			return b
	return null


func _snapshot() -> Dictionary:
	return {"cycle": GameState.cycle, "runs_completed": GameState.runs_completed,
		"runs_won": GameState.runs_won, "memory_ash": GameState.memory_ash,
		"beacon_hope": GameState.beacon_hope, "run_active": GameState.run_active,
		"floors_cleared": GameState.run_floors_cleared, "act": GameState.current_act,
		"squad": GameState.selected_squad.duplicate(), "shards": GameState.shards,
		"squad_hp": GameState.squad_hp, "deck_size": GameState.run_deck.size(),
		"relics": GameState.relics.duplicate()}


func _shot(tag: String) -> void:
	if shots_dir == "":
		return
	_shot_count += 1
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	if img != null:
		img.save_png("%s/%02d_%s.png" % [shots_dir, _shot_count, tag])


func _ready() -> void:
	recording = OS.get_cmdline_user_args().has("--qa-movie")
	if get_parent() != get_tree().root:
		reparent(get_tree().root)
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--mode="):
			mode = a.substr(7)
		elif a.begins_with("--seed="):
			seed_value = int(a.substr(7))
		elif a.begins_with("--squad="):
			desired_squad = Array(a.substr(8).split(",", false))
		elif a.begins_with("--entry="):
			entry = a.substr(8)
		elif a.begins_with("--fresh="):
			fresh = a.substr(8) != "0"
		elif a.begins_with("--retreat-after="):
			retreat_after = int(a.substr(16))
		elif a.begins_with("--retreat-boss="):
			retreat_boss = a.substr(15) != "0"
		elif a.begins_with("--descend="):
			descend = a.substr(10) != "0"
		elif a.begins_with("--timescale="):
			time_scale = clampf(float(a.substr(12)), 0.25, 8.0)
		elif a.begins_with("--fast="):
			fast = a.substr(7) != "0"
		elif a.begins_with("--stop-after-rooms="):
			stop_after_rooms = int(a.substr(19))
		elif a.begins_with("--order="):
			visit_order = a.trim_prefix("--order=")
		elif a.begins_with("--visit-stop="):
			visit_stop = a.trim_prefix("--visit-stop=")
		elif a.begins_with("--plan="):
			city_plan = a.trim_prefix("--plan=")
		elif a.begins_with("--council-stop="):
			council_stop = a.trim_prefix("--council-stop=")
		elif a.begins_with("--cistern-stop="):
			cistern_stop = a.trim_prefix("--cistern-stop=")
		elif a.begins_with("--witness-stop="):
			witness_stop = a.trim_prefix("--witness-stop=")
		elif a.begins_with("--tide-stop="):
			tide_stop = a.trim_prefix("--tide-stop=")
		elif a.begins_with("--out="):
			out_path = a.substr(6)
		elif a.begins_with("--shots="):
			shots_dir = a.substr(8)
	Engine.time_scale = time_scale
	seed(seed_value)
	started_msec = Time.get_ticks_msec()
	call_deferred("_run")


func _bell_frame() -> void:
	var scene := get_tree().current_scene
	if scene==null or scene.name!=&"RunScene" or GameState.current_act!=1:
		return
	if is_instance_valid(scene._arrival):
		if _cine_last!="herald":
			print("CINE ",Engine.get_process_frames()," herald ",scene._arrival.elapsed)
			_cine_last = "herald"
		return
	var b: Node = scene._battle
	if not is_instance_valid(b) or b.room_type!="boss" or b.enemies.is_empty() or b._campaign_stage==null:
		return
	var arena: Node = b._campaign_stage._herald
	if arena==null or not b._pending_suprema_hits.is_empty():
		return
	var e: Dictionary = b._visible_enemy(0)
	var hp := int(e.hp)
	if absf(float(arena.damage)-(1.0-float(hp)/int(e.max_hp)))>0.001 and not _bell_mismatch:
		_bell_mismatch = true
		_check("sino_sincrono",false,"%s/%s, fissura %s"%[hp,e.max_hp,arena.damage])
	var start_release: bool = not _bell_release and arena.victory_age>=0.59
	if hp!=_bell_hp or start_release:
		if _bell_hp<0:
			print("ABERTURA_ARAUTO ",JSON.stringify({"hand":b.hand.map(func(card: Dictionary): return card.id),"intent":e.intent,"hp":hp,"seed":GameState.room_seed}))
		_bell_release = start_release or _bell_release
		_bell_hp = hp
		print("SINO ",Engine.get_process_frames()," hp=",hp," dano=",snappedf(arena.damage,0.001)," fim=",arena.victory_age)
		if _bell_images and not shots_dir.is_empty():
			var frame := get_viewport().get_texture().get_image()
			if frame!=null:
				frame.save_png("%s/sino_%05d_hp_%s.png"%[shots_dir,Engine.get_process_frames(),hp])


func _cine_frame() -> void:
	# Registra o quadro efetivamente desenhado. A espera entre dois cliques
	# do piloto de QA não pode servir de relógio para os toques e o áudio.
	var scene := get_tree().current_scene
	if scene == null or scene.name not in [&"Cistern",&"Witness",&"Tide"] or scene.get("stage") == null:
		return
	var view: Node = scene.stage
	var marker := String(view.shot)
	if scene.name == &"Cistern":
		marker += "-%d-%d" % [view.received, view.answers]
	if marker != _cine_last:
		_cine_last = marker
		print("CINE ", Engine.get_process_frames(), " ", marker, " ", snappedf(view.elapsed, 0.001))


func _run() -> void:
	if recording:
		RenderingServer.frame_post_draw.connect(_cine_frame)
	_bell_images = OS.get_cmdline_user_args().has("--bell-frames")
	if recording or _bell_images:
		RenderingServer.frame_post_draw.connect(_bell_frame)
	if fast:
		# Opcoes reais do jogador (menu Opcoes): velocidade e movimento.
		GameState.battle_speed = 1.8
		GameState.reduced_motion = true
		GameState.save_settings()
	if fresh and entry != "continue":
		GameState.reset_campaign()
	counters_before = _snapshot()
	_note("inicio mode=%s seed=%d entry=%s squad=%s fresh=%s fast=%s timescale=%s" % [
		mode, seed_value, entry, str(desired_squad), str(fresh), str(fast), str(time_scale)])
	match entry:
		"menu", "continue":
			var menu: Node = (load("res://scenes/MainMenu.tscn") as PackedScene).instantiate()
			get_tree().root.add_child(menu)
			get_tree().current_scene = menu
		_:
			var town: Node = (load("res://scenes/TownScene.tscn") as PackedScene).instantiate()
			get_tree().root.add_child(town)
			get_tree().current_scene = town
	await _wait(1.2)
	await _shot("entrada")
	var deadline := Time.get_ticks_msec() + 1800 * 1000
	while outcome == "" and actions < max_actions and Time.get_ticks_msec() < deadline:
		actions += 1
		await _step()
	if outcome == "":
		outcome = "timeout_ou_limite"
		_note("encerrado sem desfecho actions=%d" % actions)
	counters_after = _snapshot()
	_classify_outcome()
	_finish()


func _classify_outcome() -> void:
	if outcome in ["parado_para_recarga", "timeout_ou_limite"]:
		return
	var d_runs := int(counters_after["runs_completed"]) - int(counters_before["runs_completed"])
	var d_won := int(counters_after["runs_won"]) - int(counters_before["runs_won"])
	var d_cycle := int(counters_after["cycle"]) - int(counters_before["cycle"])
	if d_won == 1 and d_runs == 1:
		outcome = "vitoria"
	elif mode == "retreat" and d_runs == 1 and d_won == 0:
		outcome = "recuo"
	elif mode == "retreat" and d_runs == 0 and GameState.run_floors_cleared == 0:
		outcome = "recuo_sem_sala"
	elif d_runs == 1 and d_won == 0 and GameState.squad_hp <= 0:
		outcome = "derrota"
	_check("contadores_exatos", d_runs == (0 if outcome == "recuo_sem_sala" else 1)
		and d_won == (1 if outcome == "vitoria" else 0)
		and d_cycle == (0 if outcome == "recuo_sem_sala" else 1),
		"d_runs=%d d_won=%d d_cycle=%d outcome=%s" % [d_runs, d_won, d_cycle, outcome])
	_check("run_encerrada", not GameState.run_active, "run_active=%s" % str(GameState.run_active))


func _finish() -> void:
	var passed := 0
	for c in checks:
		if bool(c["passed"]):
			passed += 1
	var payload := {
		"watch_order": GameState.watch_order, "prologue_stage": GameState.prologue_stage,
		"lantern_stage": GameState.lantern_stage,
		"lantern_reply": GameState.lantern_reply,
		"watch_plan": GameState.watch_plan, "council_stage": GameState.council_stage,
		"cistern_stage": GameState.cistern_stage,
		"witness_stage": GameState.witness_stage, "witness_first": GameState.witness_first,
		"tide_stage":GameState.tide_stage, "tide_reply":GameState.tide_reply,
		"mode": mode, "seed": seed_value, "entry": entry, "fresh": fresh,
		"squad": desired_squad, "outcome": outcome,
		"duration_sec": snappedf(float(Time.get_ticks_msec() - started_msec) / 1000.0, 0.1),
		"actions": actions, "rooms": rooms_log, "cards_played": cards_played,
		"supremas_used": supremas_used, "damage_dealt": damage_dealt,
		"damage_taken": damage_taken, "turns_total": turns_total,
		"collapses_seen": collapses_seen,
		"counters_before": counters_before, "counters_after": counters_after,
		"checks": checks, "checks_passed": passed, "checks_total": checks.size(),
		"notes": notes,
		"orphans": Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT),
		"objects": Performance.get_monitor(Performance.OBJECT_COUNT),
		"memory_mb": snappedf(Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0, 0.1),
	}
	print("AGENT593_RESULT outcome=%s rooms=%d hp=%d checks=%d/%d" % [
		outcome, rooms_log.size(), GameState.squad_hp, passed, checks.size()])
	if out_path != "":
		var f := FileAccess.open(out_path, FileAccess.WRITE)
		if f != null:
			f.store_string(JSON.stringify(payload, "  "))
			f.close()
	await AudioManager.drain_for_qa()
	get_tree().quit(0)


# ---------------------------------------------------------------- estados

func _step() -> void:
	var scene: Node = get_tree().current_scene
	if scene == null:
		await _wait(0.3)
		return
	var sname := String(scene.name)
	if sname == "MainMenu":
		await _step_menu(scene)
	elif sname == "Prologue":
		await _step_prologue(scene)
	elif sname == "FirstOrder":
		await _step_visit(scene)
	elif sname == "Council":
		await _step_council(scene)
	elif sname == "Cistern":
		await _step_cistern(scene)
	elif sname == "Witness":
		await _step_witness(scene)
	elif sname == "Tide":
		await _step_tide(scene)
	elif sname == "TownScene":
		await _step_town(scene)
	else:
		await _step_run(scene)


func _advance_story(scene: Node) -> void:
	if OS.get_cmdline_user_args().has("--story-keys") and scene.next.visible:
		var before := "%s_%s_%d" % [scene.name, scene.chapter, scene.index]
		await _key(KEY_SPACE)
		await get_tree().process_frame
		_check("espaco_" + before, not is_instance_valid(scene) or not scene.is_inside_tree() \
				or before != "%s_%s_%d" % [scene.name, scene.chapter, scene.index])
	else:
		await _click_control(scene.target if scene.target.visible else scene.next)


func _step_prologue(scene: Node) -> void:
	if prologue_clock < 0:
		prologue_clock = Time.get_ticks_msec()
		prologue_auto = OS.get_cmdline_user_args().has("--prologue-auto")
	if not prologue_auto and scene.automatic:
		await _wait(0.48)
		await _click_control(scene.auto)
		await _wait(0.29)
		_check("leitura_manual_" + scene.chapter, not scene.automatic)
	await _wait(0.78 if prologue_auto else 1.3)
	if not is_instance_valid(scene) or not scene.is_inside_tree():
		return
	var shot: String = scene.stage.shot
	var label := "%s_%02d_%s" % [scene.chapter, scene.index, shot]
	if prologue_auto and scene.seconds > 0:
		await _shot(label)
		var step_index: int = scene.index
		while is_instance_valid(scene) and scene.is_inside_tree() and step_index == scene.index and scene.seconds > 0:
			await _wait(0.05)
		return
	if shot in ["flash", "steam"]:
		await _wait(0.4)
		return
	_note("prólogo: " + label)
	if prologue_auto:
		await _wait(1.65)
	await _shot(label)
	if shot == "choice":
		var keyboard := OS.get_cmdline_user_args().has("--story-keys")
		if not prologue_auto:
			if keyboard:
				await _key(KEY_1)
			else:
				await _click_control(scene.left)
			await _wait(0.4)
			_check("prologo_reflexo", scene.stage.shot == "choice" and scene.speech.text.contains("esquerda"), scene.speech.text.replace("\n", " "))
			await _shot("reflexo")
		if keyboard:
			await _key(KEY_2)
		else:
			await _click_control(scene.right)
	elif scene.target.visible:
		await _advance_story(scene)
		_check("prologo_" + shot, scene.stage.shot != shot)
	else:
		await _advance_story(scene)
	await _wait(0.25)


func _step_visit(scene: Node) -> void:
	if visit_first or last_visit_id != scene.get_instance_id():
		last_visit_id = scene.get_instance_id()
		visit_first = false
		visit_before = GameState._serialize_run().duplicate(true)
		prologue_auto = OS.get_cmdline_user_args().has("--prologue-auto")
		if not prologue_auto and scene.automatic and scene.auto.visible:
			await _wait(0.33)
			await _click_control(scene.auto)
			await _wait(0.29)
			_check("leitura_manual_visita", not scene.automatic)
	await _wait(0.68)
	if not is_instance_valid(scene) or not scene.is_inside_tree():
		return
	if scene.prompt.visible:
		_check("visita_gravacao", false, scene.notice.text)
		outcome = "parado_para_recarga"
		return
	var shot: String = scene.stage.shot
	var tag := "%s_%02d_%s" % [scene.section, scene.index, shot]
	_note("Véspera: " + tag)
	if scene.chapter == visit_stop:
		await _shot(tag)
		_check("checkpoint_" + visit_stop, GameState.first_visit_available())
		outcome = "parado_para_recarga"
		return
	if shot == "city":
		await _shot(tag)
		await _click_control(scene.guard if visit_order == "guard" else scene.archive)
		await _wait(0.85)
		_check("previa_ordem", scene.next.visible and scene.selected == visit_order and GameState.watch_order.is_empty())
		await _shot("ordem_" + visit_order)
		await _click_control(scene.next)
		_check("ordem_gravada", scene.chapter == "report" and GameState.watch_order == visit_order)
		return
	if shot == "silence":
		await _wait(0.77)
		await _shot("mesa_resposta")
		await _wait(0.80)
		_check("resposta_dupla", visit_knocks == 2 and scene.echoes == 2)
		return
	if shot in ["strike", "open_plate", "palm"]:
		_check("sem_avanco_" + shot, not scene.next.visible and not scene.target.visible)
		await _shot(tag)
		if shot == "open_plate":
			await _wait(0.48)
			await _shot("chapa_deslizando")
		while is_instance_valid(scene) and scene.stage.shot == shot:
			await _wait(0.06)
		return
	if shot in ["scraps", "ink", "back"]:
		await _wait(1.59 if shot == "ink" else 0.96)
	await _shot(tag)
	if prologue_auto and scene.seconds > 0:
		var step_index: int = scene.index
		while is_instance_valid(scene) and scene.is_inside_tree() and step_index == scene.index and scene.seconds > 0:
			await _wait(0.06)
		return
	if shot in ["tap", "again"]:
		visit_knocks += 1
	if recording:
		await _wait(2.42 if scene.speech.text.length() > 49 else 1.26)
	if shot == "touch":
		var clue := OS.get_cmdline_user_args().has("--use-clue")
		_check("escolha_da_janela", scene.use_clue.visible and GameState.lantern_reply.is_empty())
		await _click_control(scene.use_clue if clue else scene.target)
		_check("resposta_gravada", GameState.lantern_reply == (GameState.watch_order if clue else "touch"))
		return
	await _advance_story(scene)
	await _wait(0.15)


func _step_council(scene: Node) -> void:
	if council_instance != scene.get_instance_id():
		council_instance = scene.get_instance_id()
		if visit_before.is_empty() or int(visit_before.floor) != GameState.current_floor:
			visit_before = GameState._serialize_run().duplicate(true)
		_check("entrada_conselho", GameState.council_available() and visit_before == GameState._serialize_run())
		prologue_auto = OS.get_cmdline_user_args().has("--prologue-auto")
		if not prologue_auto and scene.automatic and scene.auto.visible:
			await _wait(0.23)
			await _click_control(scene.auto)
			_check("leitura_conselho", not scene.automatic)
	if scene.prompt.visible:
		_check("gravar_conselho", false, scene.notice.text)
		outcome = "parado_para_recarga"
		return
	var shot: String = scene.stage.shot
	var step_index: int = scene.index
	var tag := "%s_%02d_%s" % [scene.page, scene.index, shot]
	_note("Conselho " + tag)
	if scene.chapter == council_stop:
		await _wait(0.61)
		await _shot(tag)
		_check("checkpoint_" + council_stop, GameState.council_available() and GameState.council_stage == council_stop)
		outcome = "parado_para_recarga"
		return
	if shot == "plans":
		await _wait(0.65)
		await _shot(tag)
		await _key(KEY_2 if city_plan == "escort" else KEY_1)
		await _wait(0.44)
		_check("sem_ordem_automatica", scene.next.visible and scene.selected != city_plan and GameState.watch_plan.is_empty())
		await _key(KEY_ESCAPE)
		await _wait(0.14)
		_check("voltar_na_ordem", scene.selected == "" and not scene.next.visible and GameState.watch_plan.is_empty())
		if OS.get_cmdline_user_args().has("--choose-picture"):
			await _click_control(scene.images[0 if city_plan == "escort" else 1])
		else:
			await _click_control(scene.escort if city_plan == "escort" else scene.windows)
		await _wait(0.71)
		_check("previa_conselho", scene.next.visible and scene.selected == city_plan and GameState.watch_plan.is_empty())
		await _shot("plano_" + city_plan)
		if recording:
			await _wait(3.4)
		await _click_control(scene.next)
		_check("ordem_conselho", GameState.watch_plan == city_plan and GameState.council_stage == "answer")
		return
	if shot in ["ink", "give"]:
		await _wait(1.54 if shot == "ink" else 0.86)
		await _shot(tag)
		while is_instance_valid(scene) and scene.is_inside_tree() and scene.index == step_index and scene.seconds > 0:
			await _wait(0.055)
		return
	await _wait(1.15 if shot in ["score", "bridge", "street", "stroke"] else 0.63)
	if not is_instance_valid(scene) or not scene.is_inside_tree() or scene.index != step_index:
		return
	await _shot(tag)
	if prologue_auto and scene.automatic and scene.seconds > 0:
		while is_instance_valid(scene) and scene.is_inside_tree() and scene.index == step_index and scene.seconds > 0:
			await _wait(0.08)
		return
	if recording:
		await _wait(clampf(scene.speech.text.length() * 0.041, 1.12, 3.7))
	if shot == "gate":
		_check("bilhete_gravado", GameState.council_stage == "sealed" and GameState.watch_plan == city_plan)
	await _advance_story(scene)
	await _wait(0.13)


func _step_cistern(scene: Node) -> void:
	if cistern_instance != scene.get_instance_id():
		cistern_instance = scene.get_instance_id()
		if visit_before.is_empty() or int(visit_before.floor) != GameState.current_floor:
			visit_before = GameState._serialize_run().duplicate(true)
		_check("entrada_cisterna", GameState.cistern_available() and visit_before == GameState._serialize_run())
		prologue_auto = OS.get_cmdline_user_args().has("--prologue-auto")
	if scene.prompt.visible:
		_check("gravar_cisterna", false, scene.notice.text)
		outcome = "parado_para_recarga"
		return
	if not prologue_auto and scene.automatic and scene.auto.visible:
		await _click_control(scene.auto)
		_check("leitura_cisterna", not scene.automatic)
	var shot: String = scene.stage.shot
	var tag := "cisterna_%s_%02d_%s" % [scene.chapter, scene.index, shot]
	_note("Cisterna " + tag)
	if scene.chapter == cistern_stop:
		await _wait(0.49)
		await _shot(tag)
		_check("checkpoint_" + cistern_stop, GameState.cistern_available() and GameState.cistern_stage == cistern_stop)
		outcome = "parado_para_recarga"
		return
	var key := OS.get_cmdline_user_args().has("--cistern-keys")
	var held: bool = shot in scene.Text.WAIT
	var delay: float = {"wipe": 0.73, "wood": 1.19, "ink": 2.55, "gone": 1.23, "rush": 1.61, "blue": 2.41, "pipe": 1.17}.get(shot, 0.62)
	await _wait(delay)
	if not is_instance_valid(scene) or not scene.is_inside_tree() or scene.stage.shot != shot:
		return
	await _shot(tag)
	if scene.target.visible:
		_check("marcador_" + shot, scene.target.get_global_rect().has_point(scene.stage.marker()))
	if held or (prologue_auto and scene.automatic and scene.seconds > 0):
		while is_instance_valid(scene) and scene.is_inside_tree() and scene.stage.shot == shot and scene.seconds > 0:
			await _wait(0.062)
		return
	if recording:
		await _wait(clampf(scene.speech.text.length() * 0.05, 1.5, 4.3))
	if shot == "reply":
		for i in 2:
			if key:
				await _key(KEY_SPACE)
			else:
				await _click(scene.stage.marker())
			await _wait(0.22)
			_check("resposta_%d" % i, scene.stage.sent.size() == i + 1)
			if scene.stage.sent.size() != i + 1:
				outcome = "parado_para_recarga"
				return
			await _shot("toque_%d" % i)
			await _wait(0.26)
		while is_instance_valid(scene) and scene.stage.shot == "reply" and scene.stage.elapsed < 30:
			await _wait(0.08)
		_check("sinal_completo", is_instance_valid(scene) and scene.stage.answers == 2 and scene.stage.shot != "reply")
		return
	if shot == "watch" and OS.get_cmdline_user_args().has("--inspect-spoon"):
		if key:
			await _key(KEY_2)
		else:
			await _click_control(scene.spoon)
		_check("inspecao_da_colher", scene.stage.shot == "spoon" and not scene.extra.visible)
		return
	if shot == "still" and OS.get_cmdline_user_args().has("--hear-again"):
		await _click_control(scene.extra)
		_check("ouvir_de_novo", scene.stage.replay >= 0.0)
		await _wait(2.78)
	if key:
		await _key(KEY_SPACE)
	elif scene.target.visible:
		await _click(scene.stage.marker())
	else:
		await _click_control(scene.next)
	await _wait(0.07)


func _step_witness(scene: Node) -> void:
	var opts := OS.get_cmdline_user_args()
	if witness_instance != scene.get_instance_id():
		witness_instance = scene.get_instance_id()
		if visit_before.is_empty() or int(visit_before.floor) != GameState.current_floor:
			visit_before = GameState._serialize_run().duplicate(true)
		_check("entrada_testemunha", GameState.witness_available() and visit_before == GameState._serialize_run())
		prologue_auto = opts.has("--prologue-auto")
	if scene.prompt.visible:
		_check("gravar_testemunha",false,scene.notice.text)
		outcome = "parado_para_recarga"
		return
	if not prologue_auto and scene.automatic and scene.auto.visible:
		# Após Continuar, o contêiner precisa de um quadro de layout antes do
		# primeiro clique no canto superior, sobretudo em 1920 × 1080.
		await get_tree().process_frame
		await _wait(0.36)
		await _click_control(scene.auto)
		await _wait(0.16)
		_check("leitura_testemunha",not scene.automatic)
	var shot: String = scene.stage.shot
	var tag := "testemunha_%s_%02d_%s" % [scene.chapter,scene.index,shot]
	_note("Testemunha " + tag)
	if scene.chapter == witness_stop:
		await _wait(0.51)
		await _shot(tag)
		_check("checkpoint_" + witness_stop,GameState.witness_available() and GameState.witness_stage == witness_stop)
		outcome = "parado_para_recarga"
		return
	var key := opts.has("--witness-keys")
	var held: bool = shot in scene.Text.WAIT
	var delay: float = {"appear":1.76,"unfold":0.39,"turn":1.14,"door":1.61,"compare":1.03}.get(shot,0.68)
	await _wait(delay)
	if not is_instance_valid(scene) or not scene.is_inside_tree() or scene.stage.shot != shot:
		return
	await _shot(tag)
	_check("linhas_" + shot,scene.speech.get_line_count() <= 3)
	if held or (prologue_auto and scene.automatic and scene.seconds > 0):
		while is_instance_valid(scene) and scene.is_inside_tree() and scene.stage.shot == shot and scene.seconds > 0:
			await _wait(0.062)
		return
	if recording:
		await _wait(clampf(scene.speech.text.length()*0.055,1.76,4.7))
	if shot=="choose":
		var reverse := opts.has("--receipt-first")
		if key:
			await _key(KEY_2 if reverse else KEY_1)
		else:
			await _click_control(scene.receipt_area if reverse else scene.score_area)
		_check("escolha_livro",GameState.witness_first == ("receipt" if reverse else "score"))
		return
	if shot=="compare":
		_check("ambos_examinados",GameState.witness_first in ["score","receipt"] and GameState.witness_stage=="match")
	elif shot=="promise":
		_check("comparar_a_promessa",scene.speech.text.contains("só por uma noite"))
	elif shot=="word":
		_check("bilhete_azul",scene.speech.text.contains("Solto."))
	elif shot=="door":
		_check("expedicao_igual",GameState._serialize_run()==visit_before)
	if key:
		await _key(KEY_SPACE)
	else:
		await _click_control(scene.target if scene.target.visible else scene.next)
	await _wait(0.07)


func _step_tide(scene: Node) -> void:
	var opts := OS.get_cmdline_user_args()
	if tide_instance != scene.get_instance_id():
		tide_instance = scene.get_instance_id()
		if visit_before.is_empty() or int(visit_before.floor) != GameState.current_floor:
			visit_before = GameState._serialize_run().duplicate(true)
		_check("entrada_mare",GameState.tide_available() and visit_before == GameState._serialize_run())
		prologue_auto = opts.has("--prologue-auto")
		await get_tree().process_frame
	if scene.prompt.visible:
		_check("gravar_mare",false,scene.notice.text)
		outcome = "parado_para_recarga"
		return
	if not prologue_auto and scene.automatic and scene.auto.visible:
		await _wait(0.33)
		await _click_control(scene.auto)
		await _wait(0.13)
		_check("leitura_mare",not scene.automatic)
	var shot: String = scene.stage.shot
	var tag := "mare_%s_%02d_%s" % [scene.chapter,scene.index,shot]
	_note("Maré " + tag)
	if scene.chapter == tide_stop:
		await _wait(0.46)
		await _shot(tag)
		_check("marco_" + tide_stop,GameState.tide_available() and GameState.tide_stage == tide_stop)
		outcome = "parado_para_recarga"
		return
	var key := opts.has("--tide-keys")
	var held: bool = shot in scene.Text.WAIT
	var delay: float = {"open":0.69,"tug":0.76,"toll":0.83,"pencil":1.31,"ink":1.93,"listen":0.79}.get(shot,0.71)
	await _wait(minf(delay,scene.seconds*0.52) if held else delay)
	if not is_instance_valid(scene) or not scene.is_inside_tree() or scene.stage.shot != shot:
		return
	await _shot(tag)
	_check("tamanho_"+shot,scene.speech.get_line_count() <= 2 and scene.next.size.x<=320 and scene.primary.size.x<=320)
	if held or (prologue_auto and scene.automatic and scene.seconds > 0):
		while is_instance_valid(scene) and scene.is_inside_tree() and scene.stage.shot==shot and scene.seconds>0:
			await _wait(0.048)
		return
	if recording:
		await _wait(clampf(scene.speech.text.length()*0.052,2.27,4.68))
	if shot in ["choice","ask"]:
		var second := opts.has("--tide-show") if shot=="choice" else not opts.has("--tide-echo")
		if key:
			await _key(KEY_2 if second else KEY_1)
		else:
			await _click_control(scene.secondary if second else scene.primary)
		await _wait(0.13)
		if shot=="choice":
			_check("dizer_ou_exibir",GameState.tide_reply == ("show" if second else "say"))
		else:
			_check("pergunta",scene.stage.shot == ("call" if second else "old"))
		return
	if shot in ["leave","end"]:
		_check("sem_cobrar_"+shot,GameState._serialize_run()==visit_before)
	if shot=="nina":
		_check("coisa_nova",scene.speech.text=="Mãe. Isso é um balde." and GameState.run_pending_act2)
	if key:
		await _key(KEY_SPACE)
	else:
		await _click_control(scene.target if scene.target.visible else scene.next)
	await _wait(0.07)


func _step_menu(scene: Node) -> void:
	if entry == "continue":
		var cont := _find_button(scene, "Continuar")
		if cont != null:
			_note("menu: Continuar (%s)" % cont.text)
			await _click_control(cont)
			await _wait(1.4)
			return
	else:
		var yes := _find_button(scene, "Sim, recomeçar")
		if yes != null:
			await _click_control(yes)
			await _wait(1.4)
			return
		var novo := _find_button(scene, "Novo Jogo")
		if novo != null:
			_note("menu: Novo Jogo")
			await _click_control(novo)
			await _wait(0.7)
			return
	await _wait(0.4)


func _step_town(scene: Node) -> void:
	# Fim de uma expedicao: voltou a cidade com resumo ja confirmado.
	if outcome == "" and counters_before.get("run_active", false) == false \
			and GameState.runs_completed > int(counters_before.get("runs_completed", 0)) \
			and rooms_log.size() > 0:
		outcome = "retornou_cidade"
		return
	var city: Variant = scene.get("city_map")
	if city != null and city.is_open():
		if city.interior.visible:
			_note("cidade: interior %s -> formacao" % String(city.interior.district_id))
			await _click_control(city.interior._enter_btn)
			await _wait(0.9)
			return
		city.camera.reset_overview()
		await _wait(0.3)
		var walls: Vector2 = city.camera.world_to_screen(
			city.registry.district_pos("city_walls") * CityAssetRegistry.WORLD_SIZE + Vector2(0, 40))
		_note("cidade: clique nas Muralhas")
		await _click(walls)
		await _wait(1.0)
		return
	# Formacao do esquadrão (aba 3) ou outra aba: procura o botao da Espiral.
	var spiral := _find_button(scene, "Entrar na Espiral")
	if spiral == null:
		await _wait(0.4)
		return
	if not desired_squad.is_empty() and not _squad_matches():
		if await _swap_to_desired(scene):
			await _wait(0.8)
			return
	_note("formacao: trio=%s -> Entrar na Espiral" % str(GameState.selected_squad))
	await _shot("formacao")
	await _click_control(spiral)
	await _wait(1.6)


func _squad_matches() -> bool:
	if desired_squad.size() != 3:
		return true
	for cid in desired_squad:
		if not GameState.selected_squad.has(String(cid)):
			return false
	return true


func _swap_to_desired(scene: Node) -> bool:
	# Troca real na formacao: seleciona quem sai, Trocar, Confirmar troca.
	var form: Node = null
	for n in scene.find_children("*", "", true, false):
		if n.get("reserve_button") != null and n.get("action") != null:
			form = n
			break
	if form == null:
		return false
	var reserve := ""
	for cid in ["kaelen", "sera", "rinne", "vex"]:
		if not GameState.selected_squad.has(cid):
			reserve = cid
	if reserve == "" or not desired_squad.has(reserve):
		return false
	var out_idx := -1
	for i in range(GameState.selected_squad.size()):
		if not desired_squad.has(String(GameState.selected_squad[i])):
			out_idx = i
			break
	if out_idx < 0:
		return false
	# Botoes de escolha dos herois: filhos Button do palco, ordem dos slots.
	var stage: Node = form.get("stage")
	var picks: Array = []
	if stage != null:
		for ch in stage.get_children():
			if ch is Button:
				picks.append(ch)
	if out_idx < picks.size():
		await _click_control(picks[out_idx])
		await _wait(0.4)
	var swap_btn: Button = form.get("reserve_button")
	_note("formacao: trocar slot %d (%s) pela reserva %s" % [
		out_idx, String(GameState.selected_squad[out_idx]), reserve])
	await _click_control(swap_btn)
	await _wait(0.5)
	var confirm := _find_button(scene, "Confirmar troca")
	if confirm != null:
		await _click_control(confirm)
		await _wait(0.8)
	return true


func _find_battle(scene: Node) -> Node:
	for n in scene.find_children("*", "", true, false):
		if n.get("battle_over") != null and n.get("hand") != null and n.get("enemies") != null:
			return n
	return null


func _step_run(scene: Node) -> void:
	var arrival: Control = scene.get("_arrival")
	if is_instance_valid(arrival):
		await _wait(1.68)
		if is_instance_valid(arrival):
			await _shot("arauto_entrada")
			_check("arauto_antes_da_mao",GameState.ui_lock and _find_battle(scene)==null)
			if OS.get_cmdline_user_args().has("--skip-herald"):
				await _key(KEY_SPACE)
			else:
				while is_instance_valid(arrival):
					await _wait(0.08)
		return
	# Modal do Ato 2.
	var act2: Variant = scene.get("act2_modal")
	if act2 != null and (act2 as Control).visible:
		rooms_log.append({"room": "transicao_ato2", "hp": GameState.squad_hp,
			"act": GameState.current_act, "floor": GameState.current_floor})
		if recording:
			_note("Depois da praia")
			await _wait(5.4)
		await _shot("ato2_modal")
		if GameState.witness_stage=="done":
			_check("coda_antes_da_descida",GameState.tide_stage=="done" and GameState.run_pending_act2)
		if tide_stop=="done":
			outcome = "parado_para_recarga"
			return
		if descend and mode != "retreat":
			_note("ato2: descer ao Abismo do Eclipse")
			await _click_control(_find_button(act2, "DESCER AO ATO 2"))
		else:
			_note("ato2: retornar vitorioso")
			await _click_control(_find_button(act2, "Retornar Vitorioso"))
		await _wait(1.2)
		return
	# Resumo final.
	var summary: Variant = scene.get("summary_modal")
	if summary != null and (summary as Control).visible:
		var ret := _find_button(summary, "Retornar à Cidade-Farol")
		if ret != null:
			if recording:
				_note("De volta a Véspera")
				await _wait(5.6)
			await _shot("resumo")
			_note("resumo visivel: runs=%d won=%d cycle=%d hp=%d" % [
				GameState.runs_completed, GameState.runs_won, GameState.cycle, GameState.squad_hp])
			await _click_control(ret)
			await _wait(1.6)
			if recording and get_tree().current_scene.name==&"TownScene":
				_note("Nas ruas de Véspera")
				await _wait(2.65)
				await _shot("vespera")
			if outcome == "":
				outcome = "resumo_confirmado"
			return
	# Confirmacao de recuo aberta.
	var retreat_modal: Variant = scene.get("retreat_modal")
	if retreat_modal != null and (retreat_modal as Control).visible:
		if not _retreat_cancel_done and mode == "retreat":
			_retreat_cancel_done = true
			_note("recuo: cancelar confirmacao (teste)")
			await _click_control(_find_button(retreat_modal, "Cancelar"))
			await _wait(0.7)
			return
		_note("recuo: confirmar")
		await _click_control(_find_button(retreat_modal, "Confirmar recuo"))
		await _wait(1.2)
		return
	var battle := _find_battle(scene)
	if battle != null:
		await _step_battle(scene, battle)
		return
	# Salas nao-combate: evento / fogueira / loja.
	for n in scene.find_children("*", "", true, false):
		if n.get("ev_data") != null and not (n.get("ev_data") as Dictionary).is_empty():
			await _step_event(scene, n)
			return
	if _find_button(scene, "Descansar junto à Chama") != null \
			or _find_button(scene, "Seguir para o Mapa") != null \
			or _find_button(scene, "→") != null:
		await _step_campfire(scene)
		return
	if _find_button(scene, "Sair do Mercador") != null:
		await _step_shop(scene)
		return
	# Mapa: escolher no disponivel (ou recuar, conforme modo).
	if OS.get_cmdline_user_args().has("--start-council") and GameState.can_visit_council():
		await _wait(0.75)
		var summon := _find_button(scene, "Reunir conselho")
		_check("conselho_mapa_antigo", summon != null)
		if summon == null:
			outcome = "parado_para_recarga"
			return
		visit_before = GameState._serialize_run().duplicate(true)
		await _shot("antes_conselho")
		await _click_control(summon)
		return
	if stop_after_rooms >= 0 and GameState.run_floors_cleared >= stop_after_rooms \
			and GameState.run_active:
		if GameState.prologue_stage == "recorded" and (GameState.current_floor == 1 or GameState.lantern_stage == "seen"):
			await _wait(0.7)
			_note("Mapa final " + GameState.lantern_stage)
			var completed := GameState.witness_stage == "done"
			await _shot("mapa_testemunha" if completed else ("mapa_lucia" if GameState.current_floor == 1 else "mapa_cisterna"))
			if GameState.current_act==2 and GameState.current_floor==0:
				_check("primeiro_mapa_ato_2",not GameState.run_pending_act2 and not GameState.available_node_ids.is_empty())
				visit_before = GameState._serialize_run().duplicate(true)
			else:
				_check("prologo_mapa", GameState.last_room_cleared and GameState.run_floors_cleared >= 1 and not GameState.available_node_ids.is_empty())
			if not visit_before.is_empty() and int(visit_before.floor) == GameState.current_floor:
				_check("recursos_preservados", visit_before == GameState._serialize_run())
				_check("decisao_preservada", GameState.watch_order == visit_order)
				var journal := _find_button(scene, "Caderno do Vigia")
				_check("caderno", journal != null)
				if journal != null:
					await _click_control(journal)
					await _wait(0.4)
					_check("caderno_aberto", journal.text == "Voltar ao mapa")
					var beach := GameState.tide_stage=="done"
					var shoe := GameState.tide_stage=="trail" or beach
					if beach:
						await _shot("caderno_almirante")
						var hat_page := _find_button(scene,"O sapato esquerdo")
						_check("setima_pagina",hat_page!=null)
						if hat_page!=null:
							await _click_control(hat_page)
							await _wait(0.4)
					if shoe:
						await _shot("caderno_sapato")
						if recording:
							await _wait(6.5)
						var shoe_page := _find_button(scene,"A testemunha")
						_check("sexta_pagina",shoe_page!=null)
						if shoe_page!=null:
							await _click_control(shoe_page)
							await _wait(0.4)
					if completed:
						_note("Caderno de Sera")
						await _shot("caderno_testemunha")
						if recording:
							await _wait(9.4)
						var witness_page := _find_button(scene,"Cisterna dos Ecos")
						_check("quinta_pagina",witness_page != null)
						if witness_page != null:
							await _click_control(witness_page)
							await _wait(0.4)
					if GameState.cistern_stage == "done":
						_note("Caderno de Bento")
						await _shot("caderno_bento")
						if recording:
							await _wait(5.35)
						var name_page := _find_button(scene, "Quem fica")
						_check("quarta_pagina", name_page != null)
						if name_page != null:
							await _click_control(name_page)
							await _wait(0.38)
					if GameState.council_stage == "done":
						_check("conselho_encerrado", GameState.watch_plan == city_plan and not GameState.can_visit_council())
						await _shot("caderno_plano_" + GameState.watch_plan)
						_note("Caderno do conselho")
						if recording:
							await _wait(4.6)
						var light := _find_button(scene, "Lanterna de Alden")
						_check("terceira_pagina", light != null)
						if light != null:
							await _click_control(light)
							await _wait(0.36)
					if not GameState.lantern_stage.is_empty():
						await _shot("caderno_lanterna_" + GameState.lantern_stage)
						_note("Caderno da lanterna")
						if recording:
							await _wait(3.5)
						var page := _find_button(scene, "Primeira ordem")
						_check("segunda_pagina", page != null)
						if page != null:
							await _click_control(page)
							await _wait(0.35)
							var label := "Quem fica" if GameState.council_stage == "done" else "Lanterna de Alden"
							if GameState.cistern_stage == "done":
								label = "Cisterna dos Ecos"
							if completed:
								label = "O Almirante" if beach else ("O sapato esquerdo" if shoe else "A testemunha")
							_check("virar_pagina",page.text==label)
					await _shot("caderno_" + visit_order)
					if completed:
						var first := _find_button(scene,"O Almirante" if beach else ("O sapato esquerdo" if shoe else "A testemunha"))
						_check("voltar_ao_bilhete", first != null)
						if first != null:
							await _click_control(first)
							_check("ciclo_do_caderno",first.text == ("O sapato esquerdo" if beach else ("A testemunha" if shoe else "Cisterna dos Ecos")))
					elif GameState.cistern_stage == "done":
						var last := _find_button(scene, "Cisterna dos Ecos")
						if last != null:
							await _click_control(last)
							_check("ciclo_do_caderno", last.text == "Quem fica")
					elif GameState.council_stage == "done":
						var council := _find_button(scene, "Quem fica")
						if council != null:
							await _click_control(council)
							_check("ciclo_do_caderno", council.text == "Lanterna de Alden")
					await _click_control(journal)
					_check("caderno_fechado", journal.text == "Caderno do Vigia")
		outcome = "parado_para_recarga"
		_note("parando apos %d salas para teste de recarga" % GameState.run_floors_cleared)
		return
	if _should_retreat_now():
		var retreat := _find_button(scene, "Recuar")
		if retreat != null:
			_note("mapa: recuar (salas=%d andar=%d ato=%d)" % [
				GameState.run_floors_cleared, GameState.current_floor, GameState.current_act])
			await _click_control(retreat)
			await _wait(0.8)
			return
	var node_btn := _choose_map_node(scene)
	if node_btn != null:
		await _shot("mapa_a%d_f%d" % [GameState.current_act, GameState.current_floor])
		_note("mapa: ato=%d andar_atual=%d escolher '%s' hp=%d/%d shards=%d" % [
			GameState.current_act, GameState.current_floor, node_btn.text,
			GameState.squad_hp, GameState.squad_max_hp, GameState.shards])
		await _click_control(node_btn)
		await _wait(1.4)
		return
	await _wait(0.4)


func _should_retreat_now() -> bool:
	if mode != "retreat":
		return false
	if retreat_boss:
		return GameState.current_act == 1 and GameState.current_floor >= 7 \
			and GameState.run_floors_cleared >= 7
	if retreat_after >= 0:
		return GameState.run_floors_cleared >= retreat_after
	return false


func _choose_map_node(scene: Node) -> Button:
	# Botoes de no disponiveis: texto "<icone> <rotulo>", nao desabilitados.
	var avail: Array = []
	for n in scene.find_children("*", "Button", true, false):
		var b := n as Button
		if not b.is_visible_in_tree() or b.disabled:
			continue
		for label in ["Combate", "Elite", "Evento Sombrio", "Fogueira", "Mercador", "Chefe"]:
			if String(b.text).ends_with(label):
				avail.append({"btn": b, "type": label})
	if avail.is_empty():
		return null
	var hp_frac := float(GameState.squad_hp) / maxf(1.0, float(GameState.squad_max_hp))
	var max_stress := 0
	for cid in GameState.selected_squad:
		max_stress = maxi(max_stress, int(GameState.stress.get(String(cid), 0)))
	var best: Button = null
	var best_score := -9999.0
	for item in avail:
		var t := String(item["type"])
		var score := 0.0
		match t:
			"Chefe":
				score = 100.0
			"Fogueira":
				score = 90.0 if hp_frac < 0.75 or max_stress > 60 else 30.0
			"Mercador":
				score = 80.0 if GameState.shards >= 90 else 25.0
			"Evento Sombrio":
				score = 55.0
			"Combate":
				score = 50.0
			"Elite":
				score = 65.0 if hp_frac > 0.72 and GameState.current_floor < 7 else 5.0
		if hp_frac < 0.35 and (t == "Elite" or t == "Combate"):
			score -= 40.0
		if score > best_score:
			best_score = score
			best = item["btn"]
	return best


# ---------------------------------------------------------------- combate

func _track_damage(battle: Node) -> void:
	var total := 0
	for e in battle.get("enemies"):
		total += maxi(0, int(e["hp"]))
	if _last_enemy_hp_total >= 0 and total < _last_enemy_hp_total:
		damage_dealt += _last_enemy_hp_total - total
	_last_enemy_hp_total = total
	if _last_squad_hp >= 0 and GameState.squad_hp < _last_squad_hp:
		damage_taken += _last_squad_hp - GameState.squad_hp
	_last_squad_hp = GameState.squad_hp
	for cid in GameState.selected_squad:
		var bd := GameState.is_in_breakdown(String(cid))
		if bd and not bool(_collapse_known.get(String(cid), false)):
			collapses_seen += 1
			_note("colapso: %s" % String(cid))
		_collapse_known[String(cid)] = bd


func _step_battle(scene: Node, battle: Node) -> void:
	var key := "%d-%d-%s" % [GameState.current_act, GameState.current_floor, String(battle.get("room_type"))]
	if key != _battle_key:
		_battle_key = key
		_last_enemy_hp_total = -1
		# Uma morte por corrosão pode trocar de cena antes da espera do piloto.
		battle.tree_exiting.connect(_track_damage.bind(battle),CONNECT_ONE_SHOT)
		rooms_log.append({"room": String(battle.get("room_type")), "act": GameState.current_act,
			"floor": GameState.current_floor, "hp_start": GameState.squad_hp,
			"enemies": (battle.get("enemies") as Array).map(func(e): return String(e["name"]) + ":" + str(int(e["hp"])))})
		_note("combate: %s" % key)
		if GameState.in_prologue_battle():
			_check("prologo_sentinela", rooms_log.back()["enemies"] == ["Sentinela Oca:56"])
			if prologue_clock >= 0 and prologue_auto and time_scale == 1.0:
				_note("tempo até combate (s): %.2f" % ((Time.get_ticks_msec() - prologue_clock) / 1000.0))
			await _wait(1.8)
		if key=="1-8-boss" and (_bell_images or recording):
			await _wait(1.70)
			if battle._campaign_stage!=null:
				_check("nave_do_arauto",is_instance_valid(battle._campaign_stage._herald))
		await _shot("combate_" + key)
		_check("lanterna_na_sala_" + key, (battle.lantern != null) == GameState.in_lantern_battle())
	if battle.lantern != null and last_glass != battle.lantern.count:
		last_glass = battle.lantern.count
		_note("Lanterna de Alden %d/4" % last_glass)
		await _wait(0.46)
		await _shot("vidros_%d" % last_glass)
		if recording:
			await _wait(0.46)
	if not is_instance_valid(battle):
		return
	_track_damage(battle)
	# Modal de epifania: confirmar pela interface.
	var epi: Variant = battle.get("epiphany_modal")
	if epi != null and (epi as Control).visible:
		for n in (epi as Node).find_children("*", "Button", true, false):
			var b := n as Button
			if b.is_visible_in_tree() and not b.disabled:
				await _click_control(b)
				break
		await _wait(0.6)
		return
	# Recompensa: escolher carta pela heuristica ou pular.
	var reward: Variant = battle.get("reward_modal")
	if reward != null and (reward as Control).visible:
		if battle.lantern != null:
			_check("janela_completa", battle.lantern.count == 4)
		await _choose_reward(reward)
		await _wait(1.0)
		return
	if bool(battle.get("battle_over")):
		await _wait(0.6)
		return
	if GameState.ui_lock or float(battle.get("victory_delay")) > 0.0 \
			or float(battle.get("defeat_delay")) > 0.0:
		await _wait(0.4)
		return
	# Durante o corte, o jogo ignora as teclas. Não contabilizar tentativas.
	if battle._is_suprema_blocking_input():
		await _wait(0.09)
		return
	if mode == "defeat":
		# Derrota natural: nao jogar cartas, apenas encerrar turnos.
		turns_total += 1
		await _key(KEY_SPACE)
		await _wait(0.9)
		return
	# Suprema quando vale: chefe/elite, abate provavel ou suporte com PV baixo.
	if await _maybe_suprema(battle):
		await _wait(0.9)
		return
	var choice := _choose_card(battle)
	if choice.is_empty():
		turns_total += 1
		_note("combate: encerrar turno %d hp=%d escudo=%d" % [
			int(battle.get("turn")), GameState.squad_hp, int(battle.get("squad_shield"))])
		await _key(KEY_SPACE)
		await _wait(1.0)
		if is_instance_valid(battle):
			_track_damage(battle)
		return
	# Alvo por clique no botao do inimigo, carta pela tecla numerica.
	var target := int(choice["target"])
	if target >= 0 and target != int(battle.get("selected_target")):
		var row: Node = battle.get("_enemies_row")
		if row != null and target < row.get_child_count():
			await _click_control(row.get_child(target) as Control)
			await _wait(0.35)
	var idx := int(choice["idx"])
	var card: Dictionary = (battle.get("hand") as Array)[idx]
	if recording and OS.get_cmdline_user_args().has("--read-cards") and idx<battle.card_nodes.size():
		# A captura fora da tela usa o ponteiro local do ensaio de cartas.
		# O centro da face coincide com o alvo mesmo com a janela escondida.
		var pointer: Vector2 = battle._qa510_card_center_global(idx)
		battle._qa510_cursor = battle.hand_area.get_global_transform().affine_inverse() * pointer
		battle._qa510_event("hover_idx",str(idx))
		await _wait(0.88)
		if not is_instance_valid(battle) or battle.battle_over:
			return
		print("CARTA ",Engine.get_process_frames()," ",card.get("id","")," hover=",battle.hovered_card_idx," alvo=",idx)
		_check("previa_"+str(card.get("id","")),battle.hovered_card_idx==idx)
		battle._qa510_cursor = Vector2(-9999,-9999)
	cards_played[String(card.get("id", "?"))] = int(cards_played.get(String(card.get("id", "?")), 0)) + 1
	await _key(KEY_1 + idx)
	await _wait(0.75)
	if is_instance_valid(battle):
		_track_damage(battle)


func _maybe_suprema(battle: Node) -> bool:
	var ep := int(battle.get("ego_points"))
	var room := String(battle.get("room_type"))
	var hp_frac := float(GameState.squad_hp) / maxf(1.0, float(GameState.squad_max_hp))
	for i in range(GameState.selected_squad.size()):
		var cid := String(GameState.selected_squad[i])
		if GameState.is_in_breakdown(cid):
			continue
		var ego: Dictionary = TownDB.get_character(cid).get("ego_skill", {})
		var cost := int(ego.get("cost_ep", 99))
		if ep < cost:
			continue
		var kind := String(ego.get("kind", "attack"))
		var use := false
		if kind == "support":
			use = hp_frac < 0.55 or room == "boss"
		elif room == "boss" or room == "elite":
			use = true
		else:
			# Abate provavel no alvo mais fraco.
			var weakest := 9999
			for e in battle.get("enemies"):
				if int(e["hp"]) > 0:
					weakest = mini(weakest, int(e["hp"]))
			use = weakest <= int(ego.get("damage", 0)) + 6
		if use:
			supremas_used += 1
			_note("suprema: %s (%s) EP=%d" % [cid, String(ego.get("name", "")), ep])
			await _key([KEY_Q, KEY_W, KEY_E][i])
			return true
	return false


func _choose_card(battle: Node) -> Dictionary:
	# Pontua cada carta jogavel x alvo com a previa que o jogador ve
	# (dano/quebra/escudo do plano) + campos impressos na carta.
	var hand: Array = battle.get("hand")
	var energy := int(battle.get("energy"))
	var enemies: Array = battle.get("enemies")
	var incoming := 0
	for e in enemies:
		if int(e["hp"]) > 0 and int(e["action_cd"]) <= 2:
			var intent: Dictionary = e.get("intent", {})
			incoming += int(intent.get("dmg", 0)) * int(intent.get("hits", 1))
	var hp_frac := float(GameState.squad_hp) / maxf(1.0, float(GameState.squad_max_hp))
	var best := {}
	var best_score := 0.5
	for i in range(hand.size()):
		var c: Dictionary = hand[i]
		var cost := int(battle.call("_effective_card_cost", c))
		if cost > energy:
			continue
		if bool(c.get("trauma", false)):
			# Eco: so vale para reconstrucao mental em colapso.
			var any_bd := false
			for cid in GameState.selected_squad:
				if GameState.is_in_breakdown(String(cid)):
					any_bd = true
			if not any_bd:
				continue
		for t in range(enemies.size()):
			if int(enemies[t]["hp"]) <= 0:
				continue
			var plan: Dictionary = battle.call("_plan_card", c, t)
			var score := 0.0
			var dmg := 0
			for tp in plan["targets"]:
				var before := int(enemies[int(tp["index"])]["hp"])
				dmg += before - int(tp["hp_after"])
				if int(tp["hp_after"]) <= 0:
					score += 60.0
				if bool(tp["breaks"]):
					score += 18.0
				score += float(int(tp["tenacity"])) * 2.0
			score += float(dmg) * 1.6
			var sh := int(plan["shield"])
			if sh > 0:
				var need := clampf(float(incoming - int(battle.get("squad_shield"))) / 14.0, 0.0, 1.6)
				score += float(sh) * (0.35 + need) * (1.5 if hp_frac < 0.45 else 1.0)
			score += float(int(c.get("draw", 0))) * 7.0
			score += float(int(c.get("energy", 0))) * 9.0
			score += float(int(c.get("heal", 0))) * (1.2 if hp_frac < 0.6 else 0.3)
			score += float(int(c.get("vulnerable", 0))) * 5.0
			score += float(int(c.get("corrosion", 0))) * 4.0
			score += float(int(c.get("next_atk_bonus", 0))) * 2.2
			if bool(c.get("epiphany", false)):
				score += 14.0
			if bool(c.get("trauma", false)):
				score += 40.0
			var st := int(c.get("stress", 0)) + int(c.get("stress_all", 0)) * 2
			if st > 0:
				var owner := String(c.get("owner", ""))
				var cur := int(GameState.stress.get(owner, 0))
				score -= float(st) * (0.55 if cur > 55 else 0.22)
			if st < 0:
				score += float(-st) * 0.35
			score -= float(cost) * 1.2
			if bool(plan.get("reaction_now", false)) and dmg < 999:
				# Reacao imediata: penaliza se nao abate quem reagiria.
				score -= 6.0
			if score > best_score:
				best_score = score
				best = {"idx": i, "target": t, "score": score}
			if bool(c.get("aoe", false)):
				break
	return best


func _choose_reward(reward: Node) -> void:
	await _shot("recompensa")
	var buttons: Array = []
	for n in reward.find_children("*", "Button", true, false):
		var b := n as Button
		if b.is_visible_in_tree() and not String(b.text).contains("Pular"):
			buttons.append(b)
	var best_btn: Button = null
	var best_score := -1.0
	for b in buttons:
		# Nome da carta esta num rotulo filho do botao.
		var card_name := ""
		for n in b.find_children("*", "Label", true, false):
			var t := String((n as Label).text)
			if t != "" and not t.contains("PA") and card_name == "":
				card_name = t
		var score := 0.0
		for cid in CardDB.CARDS.keys():
			var def: Dictionary = CardDB.CARDS[cid]
			if String(def.get("name", "")) == card_name:
				score = float(int(def.get("damage", 0))) * (1.5 if bool(def.get("aoe", false)) else 1.0) \
					+ float(int(def.get("shield", 0))) * 0.8 \
					+ float(int(def.get("draw", 0))) * 8.0 \
					+ float(int(def.get("energy", 0))) * 8.0 \
					- float(int(def.get("cost", 1))) * 3.0 \
					- float(int(def.get("stress", 0))) * 0.3
				break
		if score > best_score:
			best_score = score
			best_btn = b
	if best_btn != null and best_score > 2.0:
		_note("recompensa: escolher carta (score=%.1f)" % best_score)
		await _click_control(best_btn)
	else:
		_note("recompensa: pular")
		await _click_control(_find_button(reward, "Pular"))


# ---------------------------------------------------------------- salas

func _step_event(scene: Node, ev: Node) -> void:
	var data: Dictionary = ev.get("ev_data")
	var done := _find_button(ev, "Voltar ao Mapa")
	if done != null:
		rooms_log.append({"room": "event", "title": String(data.get("title", "")),
			"act": GameState.current_act, "floor": GameState.current_floor,
			"hp": GameState.squad_hp})
		await _click_control(done)
		await _wait(1.0)
		return
	await _shot("evento")
	var hp_frac := float(GameState.squad_hp) / maxf(1.0, float(GameState.squad_max_hp))
	var max_stress := 0
	for cid in GameState.selected_squad:
		max_stress = maxi(max_stress, int(GameState.stress.get(String(cid), 0)))
	var best: Button = null
	var best_score := -9999.0
	for ch in data.get("choices", []):
		var kind := String(ch.get("kind", ""))
		var btn := _find_button(ev, String(ch.get("label", "")).substr(0, 18))
		if btn == null:
			continue
		var score := 0.0
		match kind:
			"heal", "heal_big", "heal_mid", "calm_heal":
				score = 90.0 if hp_frac < 0.6 else 25.0
			"calm", "calm_small":
				score = 85.0 if max_stress > 55 else 30.0
			"loot", "loot_small", "shards_stress":
				score = 60.0
			"relic_hp", "relic_stress", "pay_relic":
				score = 70.0 if hp_frac > 0.55 else 10.0
			"upgrade_stress", "upgrade_hp":
				score = 55.0 if hp_frac > 0.5 else 15.0
			"max_hp", "remove_card":
				score = 58.0
			"ash_stress", "ash_hp":
				score = 45.0
			"dark_card":
				score = 35.0 if max_stress < 40 else 5.0
			"hope_stress":
				score = 40.0
			"hope_trade":
				score = 20.0
			_:
				score = 30.0
		if score > best_score:
			best_score = score
			best = btn
	if best != null:
		_note("evento '%s': escolher '%s' hp=%d" % [
			String(data.get("title", "")), best.text, GameState.squad_hp])
		await _click_control(best)
		await _wait(0.9)
	else:
		await _wait(0.4)


func _step_campfire(scene: Node) -> void:
	# Estados: resultado (Seguir), seletor de aprimoramento (→), opcoes.
	var back := _find_button(scene, "Seguir para o Mapa")
	if back != null:
		await _click_control(back)
		await _wait(1.0)
		return
	var upgrade_btn := _find_button(scene, "→")
	if upgrade_btn != null:
		_note("fogueira: aprimorar '%s'" % upgrade_btn.text.split("\n")[0])
		# Clique nao registra neste seletor (rolagem/sobreposicao): foco+Enter.
		upgrade_btn.grab_focus()
		await _wait(0.3)
		await _key(KEY_ENTER)
		await _wait(0.9)
		return
	await _shot("fogueira")
	var hp_frac := float(GameState.squad_hp) / maxf(1.0, float(GameState.squad_max_hp))
	var max_stress := 0
	var any_bd := false
	for cid in GameState.selected_squad:
		max_stress = maxi(max_stress, int(GameState.stress.get(String(cid), 0)))
		if GameState.is_in_breakdown(String(cid)):
			any_bd = true
	rooms_log.append({"room": "campfire", "act": GameState.current_act,
		"floor": GameState.current_floor, "hp": GameState.squad_hp})
	if hp_frac < 0.72:
		_note("fogueira: descansar hp=%d" % GameState.squad_hp)
		await _click_control(_find_button(scene, "Descansar junto à Chama"))
	elif any_bd or max_stress > 60:
		_note("fogueira: acalmar mentes stress=%d" % max_stress)
		await _click_control(_find_button(scene, "Acalmar Mentes"))
	else:
		_note("fogueira: forjar memoria")
		await _click_control(_find_button(scene, "Forjar Memória"))
	await _wait(1.0)


func _step_shop(scene: Node) -> void:
	await _shot("loja")
	rooms_log.append({"room": "shop", "act": GameState.current_act,
		"floor": GameState.current_floor, "hp": GameState.squad_hp,
		"shards": GameState.shards})
	# Compras razoaveis: reliquia se couber, depois carta forte barata.
	# Botoes de item tem preco "[N ◈]" no texto.
	var bought := 0
	for pass_i in range(3):
		var best: Button = null
		var best_price := 9999
		for n in scene.find_children("*", "Button", true, false):
			var b := n as Button
			if not b.is_visible_in_tree() or b.disabled:
				continue
			var t := String(b.text)
			if not t.begins_with("[") or t.contains("VENDIDO") or t.contains("COMPRADO") \
					or t.contains("EXPURGADO") or t.contains("Expurgar"):
				continue
			var price := int(t.substr(1, t.find(" ") - 1))
			if price <= 0 or price > GameState.shards - 20:
				continue
			# Presentes (raridade no texto) so com sobra grande; relíquia/carta antes.
			if (t.contains("Comum") or t.contains("Incomum") or t.contains("Raro")) \
					and GameState.shards < 220:
				continue
			if price < best_price:
				best_price = price
				best = b
		if best == null:
			break
		_note("loja: comprar '%s' shards=%d" % [best.text.substr(0, 40), GameState.shards])
		await _click_control(best)
		bought += 1
		await _wait(0.8)
	_note("loja: sair (compras=%d shards=%d)" % [bought, GameState.shards])
	await _click_control(_find_button(scene, "Sair do Mercador"))
	await _wait(1.0)
