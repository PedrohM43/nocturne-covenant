extends Node
## QA 5.93.1 (§11) — estabilidade: 30 ciclos cidade -> formacao -> mapa/
## combate (com Vex no trio e inspecao de carta dela) -> retorno, medindo
## objetos, orfaos, memoria de texturas/video e tempo de frame apos aquecimento.
## Uso: godot --path . --resolution 1280x720 res://tools/qa_estabilidade5931.tscn
##      -- --qa-profile --out=<json> [--cycles=30]

var results: Array = []
var cycles := 30


func _check(step_name: String, ok: bool, detail: String = "") -> void:
	results.append({"step": step_name, "passed": ok, "detail": detail})
	print(("PASS " if ok else "FAIL ") + step_name + " " + detail)


func _wait(sec: float) -> void:
	var elapsed := 0.0
	while elapsed < sec:
		await get_tree().process_frame
		elapsed += maxf(get_process_delta_time(), 0.001)


func _metrics() -> Dictionary:
	return {
		"objects": Performance.get_monitor(Performance.OBJECT_COUNT),
		"orphans": Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT),
		"nodes": Performance.get_monitor(Performance.OBJECT_NODE_COUNT),
		"resources": Performance.get_monitor(Performance.OBJECT_RESOURCE_COUNT),
		"texture_mem": Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED),
		"video_mem": Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED),
		"static_mem": Performance.get_monitor(Performance.MEMORY_STATIC),
		"fps": Performance.get_monitor(Performance.TIME_FPS),
		"process_ms": Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0,
	}


func _ready() -> void:
	call_deferred("_run")


func _run() -> void:
	var out_path := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out_path = a.substr(6)
		elif a.begins_with("--cycles="):
			cycles = int(a.substr(9))
	seed(593131)
	GameState.reset_campaign()
	GameState.selected_squad = ["kaelen", "rinne", "vex"]
	GameState.save_game()
	var baseline: Dictionary = {}
	var vex_inspections := 0
	var t0 := Time.get_ticks_msec()
	for cycle_i in range(1, cycles + 1):
		# Cidade
		var town = (load("res://scenes/TownScene.tscn") as PackedScene).instantiate()
		town.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		add_child(town)
		await _wait(0.12)
		town.queue_free()
		await _wait(0.05)
		# Formacao
		var formation = load("res://scripts/ui/SquadFormation.gd").new()
		formation.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		add_child(formation)
		await _wait(0.12)
		formation.queue_free()
		await _wait(0.05)
		# Mapa -> combate (Vex no trio)
		GameState.start_new_run()
		GameState.enter_map_node(String(GameState.available_node_ids[0]))
		GameState.cli_force_room = "combat"
		var run_sc = (load("res://scenes/RunScene.tscn") as PackedScene).instantiate()
		run_sc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		add_child(run_sc)
		await _wait(0.35)
		var bv = run_sc.content_host.get_child(0)
		# Cenario historico da Vex: inspecionar carta dela e fechar.
		var vex_idx := -1
		for i in range(bv.hand.size()):
			if String(bv.hand[i].get("owner", "")) == "vex":
				vex_idx = i
				break
		if vex_idx < 0:
			bv.hand.append(CardDB.make_card("vex_quick_dagger"))
			bv._rebuild_fanned_hand_nodes()
			vex_idx = bv.hand.size() - 1
		bv.hovered_card_idx = vex_idx
		bv._open_inspection(vex_idx)
		await _wait(0.25)
		if bv._inspection_open():
			vex_inspections += 1
			bv._close_top_layer()
			var guard := 0
			while bv._inspection_open() and guard < 120:
				await get_tree().process_frame
				guard += 1
		# Retorno: recuo encerra a run (0 salas concluidas, ciclo nao avanca)
		GameState.finish_run(false, true)
		run_sc.queue_free()
		await _wait(0.08)
		if cycle_i == 3:
			baseline = _metrics()
			print("BASELINE ciclo3 ", JSON.stringify(baseline))
	var final := _metrics()
	print("FINAL ciclo%d %s" % [cycles, JSON.stringify(final)])
	var elapsed_s := float(Time.get_ticks_msec() - t0) / 1000.0
	_check("ciclos_completos", vex_inspections >= cycles - 2,
		"ciclos=%d inspecoes_vex=%d tempo=%.1fs" % [cycles, vex_inspections, elapsed_s])
	_check("orfaos_zero", int(final["orphans"]) == 0,
		"orfaos baseline=%d final=%d" % [int(baseline["orphans"]), int(final["orphans"])])
	var obj_growth := int(final["objects"]) - int(baseline["objects"])
	_check("objetos_sem_crescimento_persistente", obj_growth < 500,
		"objetos %d->%d (+%d) nos %d->%d recursos %d->%d" % [
		int(baseline["objects"]), int(final["objects"]), obj_growth,
		int(baseline["nodes"]), int(final["nodes"]),
		int(baseline["resources"]), int(final["resources"])])
	var tex_growth_mb := float(int(final["texture_mem"]) - int(baseline["texture_mem"])) / 1048576.0
	_check("texturas_sem_crescimento_persistente", tex_growth_mb < 32.0,
		"texturas %.1fMB->%.1fMB (+%.1fMB) video %.1fMB->%.1fMB" % [
		float(int(baseline["texture_mem"])) / 1048576.0,
		float(int(final["texture_mem"])) / 1048576.0, tex_growth_mb,
		float(int(baseline["video_mem"])) / 1048576.0,
		float(int(final["video_mem"])) / 1048576.0])

	var passed := 0
	for r in results:
		if bool(r["passed"]):
			passed += 1
	var payload := {"all_passed": passed == results.size(), "passed": passed,
		"total": results.size(), "steps": results, "cycles": cycles,
		"vex_inspections": vex_inspections, "elapsed_s": elapsed_s,
		"baseline_cycle3": baseline, "final": final,
		"orphans": final["orphans"]}
	print("QA_ESTABILIDADE5931 %d/%d ALL=%s" % [passed, results.size(), payload["all_passed"]])
	if out_path != "":
		var f := FileAccess.open(out_path, FileAccess.WRITE)
		if f != null:
			f.store_string(JSON.stringify(payload, "  "))
			f.close()
	await AudioManager.drain_for_qa()
	get_tree().quit(0 if payload["all_passed"] else 1)
