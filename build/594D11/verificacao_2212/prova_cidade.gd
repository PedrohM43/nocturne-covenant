extends Node
## QA 5.92 — cidade: primeiro clique (vista geral, sem reposicionar a
## câmera) separado de acesso assistido (indicação fora da vista, lista,
## arraste). Reposicionamento programático nunca conta como primeiro clique.
## Uso: godot --path . --resolution 1280x720 res://tools/qa_city592.tscn
##      -- --qa-profile --out=<json> [--shots=<dir>] [--tag=antes]

var results: Array = []
var records: Array = []
var town: Control
var city: CityView
var shots_dir := ""
var tag := "qa"

const RESOLUTIONS := [Vector2i(960, 540), Vector2i(1280, 720), Vector2i(1600, 900),
	Vector2i(1920, 1080), Vector2i(1080, 720), Vector2i(2340, 1080)]
const ULTRA_FOCUS := ["cathedral", "watcher_room", "lower_docks"]


func _check(step_name: String, ok: bool, detail: String = "") -> void:
	results.append({"step": step_name, "passed": ok, "detail": detail})
	print(("PASS " if ok else "FAIL ") + step_name + " " + detail)


func _wait(sec: float) -> void:
	var elapsed := 0.0
	while elapsed < sec:
		await get_tree().process_frame
		elapsed += maxf(get_process_delta_time(), 0.001)


func _click(viewport_pos: Vector2) -> void:
	var xf := get_viewport().get_final_transform()
	var pos := xf * viewport_pos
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


func _click_control(c: Control) -> void:
	await _click(c.get_global_rect().get_center())


func _find_button(root: Node, text_part: String) -> Button:
	for n in root.find_children("*", "Button", true, false):
		if String((n as Button).text).contains(text_part):
			return n
	return null


func _click_point(id: String) -> Vector2:
	var reg := city.registry
	var cam := city.camera
	var poly := reg.district_polygon(id)
	var center := reg.district_pos(id) * CityAssetRegistry.WORLD_SIZE
	var candidates: Array = [center]
	if poly.size() >= 3:
		var centroid := Vector2.ZERO
		for pt in poly:
			centroid += pt
		centroid /= float(poly.size())
		candidates.append(centroid)
		for pt in poly:
			candidates.append(centroid.lerp(pt, 0.45))
			candidates.append(centroid.lerp(pt, 0.7))
		var rect := Rect2(poly[0], Vector2.ZERO)
		for pt in poly:
			rect = rect.expand(pt)
		for gx in range(1, 8):
			for gy in range(1, 8):
				candidates.append(rect.position + rect.size *
					Vector2(float(gx) / 8.0, float(gy) / 8.0))
	var my_area := reg.district_polygon_area(id)
	for cand in candidates:
		var p: Vector2 = cand
		if poly.size() >= 3 and not Geometry2D.is_point_in_polygon(p, poly):
			if p.distance_to(center) > 26.0:
				continue
		var blocked := false
		for other in CityAssetRegistry.district_ids():
			if String(other) == id:
				continue
			if reg.district_polygon_area(String(other)) < my_area:
				var op := reg.district_polygon(String(other))
				if op.size() >= 3 and Geometry2D.is_point_in_polygon(p, op):
					blocked = true
					break
		if blocked:
			continue
		var sp := cam.world_to_screen(p)
		if sp.x < 14.0 or sp.x > city.size.x - 14.0:
			continue
		if sp.y < 74.0 or sp.y > city.size.y - 96.0:
			continue
		return sp
	return Vector2(-1, -1)


func _marker_pos(id: String) -> Vector2:
	return city.camera.world_to_screen(
		city.registry.district_pos(id) * CityAssetRegistry.WORLD_SIZE)


func _back() -> void:
	var back := _find_button(city.interior, "Voltar a Véspera")
	if back != null and city.interior.visible:
		await _click_control(back)
		await _wait(0.25)


func _shot(name: String) -> void:
	if shots_dir == "":
		return
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	if img != null:
		img.save_png(shots_dir.path_join(name + "_" + tag + ".png"))


func _drag_by(delta: Vector2) -> void:
	# Arraste real: pressiona no centro da vista e move em passos.
	var xf := get_viewport().get_final_transform()
	var from := city.size * Vector2(0.5, 0.45)
	var press := InputEventMouseButton.new()
	press.button_index = MOUSE_BUTTON_LEFT
	press.pressed = true
	press.position = xf * from
	press.global_position = press.position
	Input.parse_input_event(press)
	await _wait(0.05)
	var steps := 10
	for i in range(1, steps + 1):
		var mm := InputEventMouseMotion.new()
		mm.position = xf * (from + delta * float(i) / float(steps))
		mm.global_position = mm.position
		mm.relative = xf.basis_xform(delta / float(steps))
		Input.parse_input_event(mm)
		await _wait(0.03)
	var release := InputEventMouseButton.new()
	release.button_index = MOUSE_BUTTON_LEFT
	release.pressed = false
	release.position = xf * (from + delta)
	release.global_position = release.position
	Input.parse_input_event(release)
	await _wait(0.7)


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
	town = (load("res://scenes/TownScene.tscn") as PackedScene).instantiate()
	add_child(town)
	await _wait(0.8)
	city = town.city_map
	city.apply_quality("reduzido")

	for res in RESOLUTIONS:
		DisplayServer.window_set_size(res)
		await _wait(0.45)
		print("DISPLAY ",res," real=",get_window().size," transform=",get_viewport().get_final_transform())
		if res == Vector2i(1280,720):
			await _shot("cidade_padrao")
		city.camera.reset_overview()
		await _wait(0.25)
		var vp: Vector2 = get_viewport().get_visible_rect().size
		if res == Vector2i(2340, 1080):
			await _shot("cidade_ultrawide_geral")
		var first_ok := 0
		var visible_count := 0
		var offscreen: Array = []
		var first_fails: Array = []
		for id in CityAssetRegistry.district_ids():
			var did := String(id)
			city.camera.reset_overview()
			await _wait(0.12)
			var marker := _marker_pos(did)
			var pt := _click_point(did)
			var rec := {"res": "%dx%d" % [res.x, res.y], "district": did,
				"marker": str(marker), "content": str(vp),
				"first_click_point": str(pt)}
			if pt.x < 0.0:
				rec["first_click"] = "fora_da_vista"
				offscreen.append(did)
			else:
				visible_count += 1
				await _click(pt)
				await _wait(0.3)
				var ok: bool = city.interior.visible \
					and city.interior.district_id == did
				rec["first_click"] = "abriu" if ok else "falhou"
				if ok:
					first_ok += 1
				else:
					first_fails.append(did)
				await _back()
			records.append(rec)
		_check("primeiro_clique_%dx%d" % [res.x, res.y],
			first_ok == visible_count,
			"visiveis=%d abertos=%d fora_da_vista=%s falhas=%s" % [
			visible_count, first_ok, ",".join(offscreen), ",".join(first_fails)])
		# Indicação dos que estão fora da vista (vista geral).
		city.camera.reset_overview()
		await _wait(0.25)
		city._labels.queue_redraw()
		await _wait(0.1)
		var indicators: Dictionary = {}
		if city.has_method("offscreen_indicators"):
			indicators = city.offscreen_indicators()
		var ind_ok := true
		var ind_detail: Array = []
		for did in offscreen:
			var r: Rect2 = indicators.get(did, Rect2())
			var good: bool = r.size.x > 4.0 and r.position.x >= 0.0 \
				and r.position.y >= 0.0 and r.end.x <= vp.x and r.end.y <= vp.y
			ind_detail.append("%s=%s" % [did, str(r)])
			if not good:
				ind_ok = false
		_check("indicacao_fora_da_vista_%dx%d" % [res.x, res.y], ind_ok,
			"fora=%s indicadores=%s" % [",".join(offscreen), ";".join(ind_detail)])
		# Acesso assistido pela lista para cada distrito fora da vista.
		for did in offscreen:
			city.camera.reset_overview()
			await _wait(0.15)
			await _click_control(_find_button(city, "Distritos"))
			await _wait(0.25)
			var dname := String(CityAssetRegistry.district(did)["name"])
			var btn := _find_button(city.nav_panel, dname)
			var list_ok := false
			if btn != null:
				var scroll := city.nav_panel.get_child(0) as ScrollContainer
				if scroll != null:
					scroll.ensure_control_visible(btn)
				await _wait(0.15)
				await _click_control(btn)
				await _wait(0.35)
				list_ok = city.interior.visible \
					and city.interior.district_id == did
			records.append({"res": "%dx%d" % [res.x, res.y], "district": did,
				"access": "lista", "ok": list_ok})
			_check("lista_%s_%dx%d" % [did, res.x, res.y], list_ok, dname)
			await _back()

	# Ultrawide: foco nomeado — primeiro clique, indicação, lista (teclado)
	# e arraste real até revelar, tudo separado.
	DisplayServer.window_set_size(Vector2i(2340, 1080))
	await _wait(0.45)
	for did in ULTRA_FOCUS:
		city.camera.reset_overview()
		await _wait(0.25)
		var marker := _marker_pos(did)
		var pt := _click_point(did)
		var first := "fora_da_vista"
		if pt.x >= 0.0:
			await _click(pt)
			await _wait(0.3)
			first = "abriu" if (city.interior.visible
				and city.interior.district_id == did) else "falhou"
			await _back()
		# Arraste real a partir da vista geral até o marcador entrar na área segura.
		city.camera.reset_overview()
		await _wait(0.2)
		var drag_ok := false
		for attempt in range(3):
			var mp := _marker_pos(did)
			var target := Vector2(clampf(mp.x, 120.0, city.size.x - 120.0),
				clampf(mp.y, 140.0, city.size.y - 160.0))
			var delta := target - mp
			if delta.length() < 8.0:
				break
			await _drag_by(delta)
			if _click_point(did).x >= 0.0:
				break
		var pt2 := _click_point(did)
		if pt2.x >= 0.0:
			await _click(pt2)
			await _wait(0.3)
			drag_ok = city.interior.visible \
				and city.interior.district_id == did
			if did == "cathedral":
				await _shot("cidade_ultrawide_catedral_arraste")
			await _back()
		records.append({"res": "2340x1080", "district": did,
			"marker_geral": str(marker), "first_click": first,
			"access": "arraste", "ok": drag_ok})
		_check("ultrawide_%s" % did, drag_ok,
			"marcador_geral=%s primeiro_clique=%s arraste_abriu=%s" % [
			str(marker), first, str(drag_ok)])
	# Foco por lista com teclado (um distrito fora da vista no ultrawide).
	city.camera.reset_overview()
	await _wait(0.2)
	await _click_control(_find_button(city, "Distritos"))
	await _wait(0.25)
	var kb_btn := _find_button(city.nav_panel,
		String(CityAssetRegistry.district("watcher_room")["name"]))
	var kb_ok := false
	if kb_btn != null:
		var scroll2 := city.nav_panel.get_child(0) as ScrollContainer
		if scroll2 != null:
			scroll2.ensure_control_visible(kb_btn)
		kb_btn.grab_focus()
		await _wait(0.15)
		var focused: bool = kb_btn.has_focus()
		# Tecla real: keycode+physical, apertar e soltar (Button ativa no soltar).
		for is_pressed in [true, false]:
			var enter := InputEventKey.new()
			enter.keycode = KEY_ENTER
			enter.physical_keycode = KEY_ENTER
			enter.pressed = is_pressed
			Input.parse_input_event(enter)
			await _wait(0.08)
		await _wait(0.35)
		kb_ok = focused and city.interior.visible \
			and city.interior.district_id == "watcher_room"
	await _back()
	_check("lista_teclado_watcher_room_ultrawide", kb_ok, "foco=%s nav=%s btn=%s interior=%s/%s" % [str(get_viewport().gui_get_focus_owner().name) if get_viewport().gui_get_focus_owner() != null else "null", str(city.nav_panel.visible), str(kb_btn.get_global_rect()) if kb_btn != null else "null", str(city.interior.visible), city.interior.district_id])

	var passed := 0
	for r in results:
		if bool(r["passed"]):
			passed += 1
	var payload := {"all_passed": passed == results.size(), "passed": passed,
		"total": results.size(), "steps": results, "records": records,
		"orphans": Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)}
	print("QA_CITY592 %d/%d ALL=%s" % [passed, results.size(), payload["all_passed"]])
	if out_path != "":
		var f := FileAccess.open(out_path, FileAccess.WRITE)
		if f != null:
			f.store_string(JSON.stringify(payload, "  "))
			f.close()
	await AudioManager.drain_for_qa()
	get_tree().quit(0 if payload["all_passed"] else 1)
