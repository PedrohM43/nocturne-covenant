extends Node
## Benchmark da cidade (5.21B): mesmos segmentos na 5.19 e na 5.21.
## Sem referências a classes novas para rodar também na cópia antiga.
## Uso: godot --path <copia> --script <este arquivo> -- --qa-profile --out=<json> --csv=<csv> --label=521

var town: Control
var city: Variant


func _wait(sec: float) -> void:
	var elapsed := 0.0
	while elapsed < sec:
		await get_tree().process_frame
		elapsed += maxf(get_process_delta_time(), 0.001)


func _measure(name: String, seconds: float, drive: Callable) -> Dictionary:
	var times: Array = []
	var elapsed := 0.0
	var t0 := Time.get_ticks_usec()
	while elapsed < seconds:
		var f0 := Time.get_ticks_usec()
		if drive.is_valid():
			drive.call(elapsed)
		await get_tree().process_frame
		var dt := float(Time.get_ticks_usec() - f0) / 1000.0
		if elapsed > 0.5:
			times.append(dt)
		elapsed = float(Time.get_ticks_usec() - t0) / 1000000.0
	times.sort()
	var n := times.size()
	var sum := 0.0
	for v in times:
		sum += float(v)
	var mean := sum / maxf(float(n), 1.0)
	return {"segment": name, "frames": n, "fps_mean": 1000.0 / maxf(mean, 0.001),
		"frame_mean_ms": mean,
		"p50_ms": float(times[int(n * 0.50)]) if n > 0 else 0.0,
		"p95_ms": float(times[mini(n - 1, int(n * 0.95))]) if n > 0 else 0.0,
		"p99_ms": float(times[mini(n - 1, int(n * 0.99))]) if n > 0 else 0.0,
		"texture_mb": Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED) / 1048576.0,
		"draw_calls": Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
		"orphans": Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT),
		"ram_mb": Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0}


func _ready() -> void:
	call_deferred("_run")


func _run() -> void:
	var gs: Node = GameState
	var am: Node = AudioManager
	var tdb: Node = TownDB
	var out_path := ""
	var csv_path := ""
	var label := "521"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out_path = a.substr(6)
		elif a.begins_with("--csv="):
			csv_path = a.substr(6)
		elif a.begins_with("--label="):
			label = a.substr(8)
	gs.reset_campaign()
	var scene: PackedScene = load("res://scenes/TownScene.tscn")
	town = scene.instantiate()
	add_child(town)
	await _wait(1.0)
	city = town.get("city_map")
	var segments: Array = []
	segments.append(await _measure("repouso_mapa", 4.0, Callable()))
	if city != null and city.has_method("focus_district"):
		var tour := ["beacon_tower", "ash_tavern", "plaza_bonds", "memory_forge", "veil_garden"]
		var idx := [0]
		segments.append(await _measure("navegacao_distritos", 6.0, func(el: float) -> void:
			var want := int(el / 1.2)
			if want != idx[0] and want < tour.size():
				idx[0] = want
				city.focus_district(tour[want])))
		city.camera.reset_overview()
		await _wait(0.5)
		segments.append(await _measure("zoom_arraste", 5.0, func(el: float) -> void:
			city.camera.zoom_at(Vector2(640, 360), 1.0 + 0.25 * sin(el * 1.4) * 0.016)
			city.camera.pan_by_screen_delta(Vector2(sin(el * 0.9) * 3.0, cos(el * 0.7) * 1.6))))
		city.camera.reset_overview()
		city.open_district("ash_tavern")
		await _wait(1.0)
		segments.append(await _measure("interior_taverna", 4.0, Callable()))
		city.close_interior()
		await _wait(1.0)
		city.apply_quality("baixo")
		segments.append(await _measure("qualidade_baixa", 4.0, Callable()))
		city.apply_quality("reduzido")
		segments.append(await _measure("movimento_reduzido", 4.0, Callable()))
		city.apply_quality("alto")
	else:
		segments.append(await _measure("mapa_antigo_repouso", 6.0, Callable()))
	var payload := {"label": label, "segments": segments,
		"external_load_note": "registrar carga externa no relatorio da rodada"}
	for s in segments:
		print("PERF %s %s fps=%.1f mean=%.2f p95=%.2f p99=%.2f tex=%.0fMB draws=%d orphans=%d" % [
			label, s["segment"], s["fps_mean"], s["frame_mean_ms"], s["p95_ms"],
			s["p99_ms"], s["texture_mb"], s["draw_calls"], s["orphans"]])
	if out_path != "":
		var f := FileAccess.open(out_path, FileAccess.WRITE)
		if f != null:
			f.store_string(JSON.stringify(payload, "  "))
			f.close()
	if csv_path != "":
		var lines := ["label,segment,frames,fps_mean,frame_mean_ms,p50_ms,p95_ms,p99_ms,texture_mb,draw_calls,orphans,ram_mb"]
		for s in segments:
			lines.append("%s,%s,%d,%.2f,%.3f,%.3f,%.3f,%.3f,%.1f,%d,%d,%.1f" % [
				label, s["segment"], s["frames"], s["fps_mean"], s["frame_mean_ms"],
				s["p50_ms"], s["p95_ms"], s["p99_ms"], s["texture_mb"],
				s["draw_calls"], s["orphans"], s["ram_mb"]])
		var cf := FileAccess.open(csv_path, FileAccess.WRITE)
		if cf != null:
			cf.store_string("\n".join(lines))
			cf.close()
	await am.drain_for_qa()
	get_tree().quit(0)
