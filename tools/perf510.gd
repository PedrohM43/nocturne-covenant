extends SceneTree

func _initialize() -> void:
	call_deferred("_run")

func _wait_frames(n: int) -> void:
	for _i in range(n):
		await process_frame

func _measure_actions(bv: Control, frames: int = 240) -> Dictionary:
	root.add_child(bv)
	await _wait_frames(10)
	var times: Array[float] = []
	var dc_sum := 0.0
	var t_prev := Time.get_ticks_usec()
	for i in range(frames):
		if i == 25 or i == 80 or i == 145:
			var h: Array = bv.get("hand")
			if not h.is_empty():
				bv.set("hovered_card_idx", 0)
		elif i == 40 or i == 95 or i == 160:
			bv.set("energy", 4)
			print("PLAY ", bv.call("play_card", 0))
		elif i == 195:
			bv.call("end_turn")
		await process_frame
		var t_now := Time.get_ticks_usec()
		times.append(float(t_now - t_prev) / 1000.0)
		t_prev = t_now
		dc_sum += Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
	times.sort()
	var sum_ms := 0.0
	for v in times:
		sum_ms += v
	var avg_ms := sum_ms / float(frames)
	var p95 := times[mini(times.size() - 1, int(float(frames) * 0.95))]
	var p99 := times[mini(times.size() - 1, int(float(frames) * 0.99))]
	var res := {
		"scene": "battle_during_actions",
		"frames": frames,
		"avg_frame_ms": snappedf(avg_ms, 0.01),
		"p95_frame_ms": snappedf(p95, 0.01),
		"p99_frame_ms": snappedf(p99, 0.01),
		"max_frame_ms": snappedf(times.back(), 0.01),
		"avg_fps_equiv": snappedf(1000.0 / maxf(0.01, avg_ms), 0.1),
		"avg_draw_calls": snappedf(dc_sum / float(frames), 0.1),
		"tex_mem_mb": snappedf(Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED) / (1024.0 * 1024.0), 2),
		"static_mem_mb": snappedf(Performance.get_monitor(Performance.MEMORY_STATIC) / (1024.0 * 1024.0), 2),
		"orphan_nodes": int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	}
	bv.queue_free()
	await _wait_frames(3)
	return res

func _run() -> void:
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	var gs := root.get_node("GameState")
	var am := root.get_node("AudioManager")
	am.set("muted", true)
	gs.reset_campaign()
	seed(52053)
	gs.selected_squad = ["rinne", "kaelen", "sera"]
	gs.start_new_run()
	var bv_script := load("res://scripts/ui/BattleView.gd") as GDScript
	var bv: Control = bv_script.new()
	bv.set("room_type", "combat")
	bv.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var res := await _measure_actions(bv, 240)
	gs.finish_run(false)
	await am.drain_for_qa()
	var f := FileAccess.open(OS.get_environment("APPDATA") + "/perf.json", FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(res, "  "))
		f.close()
	print("PERF_ACTIONS_OK ", JSON.stringify(res))
	quit(0)

