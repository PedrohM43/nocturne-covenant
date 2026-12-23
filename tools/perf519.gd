extends SceneTree
# 5.15: medicao de performance com dados BRUTOS (tempos de quadro) gravados
# em JSON no APPDATA (perfil isolado). Cenario identico p/ 5.14 e 5.15:
# mao com as 4 pilotos, hover, inspecao, jogadas, suprema, fim de turno.
var raw: Array = []
var segments: Array = []

func _initialize() -> void:
	call_deferred("_run")

func _wait(n: int) -> void:
	for _i in range(n):
		await process_frame

func _segment(bv: Control, name: String, frames: int, action: Callable) -> void:
	var times: Array = []
	var dc := 0.0
	var t_prev := Time.get_ticks_usec()
	for i in range(frames):
		if i == 5:
			action.call()
		await process_frame
		var t_now := Time.get_ticks_usec()
		var ms := float(t_now - t_prev) / 1000.0
		t_prev = t_now
		times.append(snappedf(ms, 0.001))
		raw.append({"segment": name, "ms": snappedf(ms, 0.001)})
		dc += Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
	var sorted := times.duplicate()
	sorted.sort()
	var sum_ms := 0.0
	for v in times:
		sum_ms += float(v)
	var avg := sum_ms / float(frames)
	segments.append({
		"segment": name, "frames": frames,
		"avg_frame_ms": snappedf(avg, 0.01),
		"avg_fps_equiv": snappedf(1000.0 / maxf(0.01, avg), 0.1),
		"p50_ms": snappedf(float(sorted[int(frames * 0.50)]), 0.01),
		"p95_ms": snappedf(float(sorted[mini(frames - 1, int(frames * 0.95))]), 0.01),
		"p99_ms": snappedf(float(sorted[mini(frames - 1, int(frames * 0.99))]), 0.01),
		"max_ms": snappedf(float(sorted.back()), 0.01),
		"avg_draw_calls": snappedf(dc / float(frames), 0.1),
		"tex_mem_mb": snappedf(Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED) / 1048576.0, 2),
		"static_mem_mb": snappedf(Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0, 2),
		"objects": int(Performance.get_monitor(Performance.OBJECT_COUNT)),
		"orphan_nodes": int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)),
	})
	print("PERF519 ", name, " avg_ms=", snappedf(avg, 0.01),
		" p95=", segments.back()["p95_ms"], " p99=", segments.back()["p99_ms"],
		" tex_mb=", segments.back()["tex_mem_mb"], " orphans=", segments.back()["orphan_nodes"])

func _run() -> void:
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	var gs := root.get_node("GameState")
	var am := root.get_node("AudioManager")
	am.set("muted", true)
	gs.reset_campaign()
	seed(518518)
	gs.selected_squad = ["sera", "rinne", "kaelen"]
	gs.start_new_run()
	var bv_script := load("res://scripts/ui/BattleView.gd") as GDScript
	var bv: Control = bv_script.new()
	bv.set("room_type", "combat")
	bv.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	gs.battle_speed = 1.0
	gs.reduced_motion = false
	root.add_child(bv)
	await _wait(60)
	bv.call("_qa510_set_hand", ["sera_veil_flame", "rinne_beacon_guard", "kaelen_iron_slash", "vex_quick_dagger"])
	await _wait(30)
	await _segment(bv, "repouso_4_pilotos", 300, func() -> void: pass)
	await _segment(bv, "hover", 240, func() -> void: bv.set("hovered_card_idx", 0))
	await _segment(bv, "inspecao", 300, func() -> void: bv.call("_open_inspection", 3))
	var iv: Control = bv.get("_inspect_view")
	if iv != null:
		iv.call("close_view")
	await _wait(30)
	await _segment(bv, "jogadas_transferencia", 360, func() -> void:
		bv.set("energy", 9)
		bv.call("play_card", 0))
	await _segment(bv, "suprema", 300, func() -> void:
		bv.set("ego_points", 9)
		bv.call("use_ego_skill", "sera"))
	await _segment(bv, "fim_turno_inimigos", 360, func() -> void: bv.call("end_turn"))
	# 5.18: cenarios adicionais (mao 8 animadas, compra multipla, sinergia,
	# combate prolongado, movimento reduzido)
	bv.call("_qa510_set_hand", ["sera_dark_surge", "rinne_anchor_pulse", "kaelen_crimson_sweep", "vex_venom_fan",
		"syn_double_eclipse", "sera_ash_rite", "rinne_calm_breath", "vex_zero_edge"])
	await _wait(30)
	await _segment(bv, "mao_8_animadas", 300, func() -> void: pass)
	await _segment(bv, "hover_rapido", 240, func() -> void: bv.set("hovered_card_idx", 4))
	await _segment(bv, "sinergia", 300, func() -> void:
		bv.set("energy", 9)
		bv.call("play_card", 4))
	gs.reduced_motion = true
	await _segment(bv, "movimento_reduzido", 240, func() -> void: pass)
	gs.reduced_motion = false
	var out := {
		"tool": "perf519", "renderer": "gl_compatibility",
		"vsync": "disabled", "fps_limiter": Engine.max_fps,
		"resolution": str(DisplayServer.window_get_size()),
		"segments": segments, "raw_frame_ms": raw,
	}
	var path := OS.get_environment("APPDATA") + "/perf519_raw.json"
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(out))
		f.close()
	var csv_path := OS.get_environment("APPDATA") + "/perf519_raw.csv"
	var cf := FileAccess.open(csv_path, FileAccess.WRITE)
	if cf != null:
		cf.store_line("frame,segment,ms")
		for i in range(raw.size()):
			var rec: Dictionary = raw[i]
			cf.store_line("%d,%s,%.3f" % [i, String(rec.get("segment", "")), float(rec.get("ms", 0.0))])
		cf.close()
	print("PERF519 DONE segments=", segments.size(), " raw=", raw.size())
	bv.queue_free()
	await _wait(4)
	await am.drain_for_qa()
	quit(0)
