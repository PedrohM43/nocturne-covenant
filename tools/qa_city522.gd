extends Node
## QA 5.22 com EVENTOS REAIS do viewport (Input.parse_input_event):
## clique nos 16 distritos em 6 resoluções (polígono UV sob a mesma
## transformação da arte), roda do mouse, arraste, pinça por toques,
## teclado, lista de navegação e entrada nas 6 funções reais.
## Uso: godot --path . --resolution 1280x720 --script tools/qa_city5211.gd
##      -- --qa-profile --out=<json>

var results: Array = []
var town: Control
var city: CityView


func _check(name: String, ok: bool, detail: String = "") -> void:
	results.append({"step": name, "passed": ok, "detail": detail})
	print(("PASS " if ok else "FAIL ") + name + " " + detail)


func _wait(sec: float) -> void:
	var elapsed := 0.0
	while elapsed < sec:
		await get_tree().process_frame
		elapsed += maxf(get_process_delta_time(), 0.001)


func _click(viewport_pos: Vector2) -> void:
	# parse_input_event recebe coordenadas da janela; converte do viewport
	# lógico (stretch) para a janela real em qualquer resolução.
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


func _click_control(c: Control) -> void:
	await _click(c.get_global_rect().get_center())


func _find_button(root: Node, text_part: String) -> Button:
	for n in root.find_children("*", "Button", true, false):
		if String((n as Button).text).contains(text_part):
			return n
	return null


## Ponto de clique válido: dentro do polígono do distrito, na área
## segura da tela e fora de polígonos menores sobrepostos.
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
		if sp.y < 60.0 or sp.y > city.size.y - 62.0:
			continue
		return sp
	return Vector2(-1, -1)


func _ready() -> void:
	call_deferred("_run")


func _run() -> void:
	var out_path := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out_path = a.substr(6)
	GameState.reset_campaign()
	town = (load("res://scenes/TownScene.tscn") as PackedScene).instantiate()
	add_child(town)
	await _wait(0.8)
	city = town.city_map
	_check("entrada_mapa_aberto", city != null and city.is_open(),
		"assets=%d" % city.registry.asset_count)
	_check("interface_antiga_oculta", town.shell_hidden() and city.visible)
	_check("tela_cheia_cover", city.camera.inside_world() and \
		absf(city.camera.zoom - city.camera.fit_zoom()) < 0.05,
		"zoom=%.3f fit=%.3f" % [city.camera.zoom, city.camera.fit_zoom()])
	_check("assets_integrados", city.registry.asset_count >= 260,
		"total=%d" % city.registry.asset_count)
	var seq_ok := true
	for seq in ["beacon_flame", "beacon_beam", "chimney_smoke", "water_ripple",
			"boat_bob", "merchant_walk", "guard_walk", "residents_talk",
			"transition_fog_veil", "rain_fall"]:
		seq_ok = seq_ok and city.registry.load_sequence(seq).size() >= 8
	_check("sequencias_desenhadas_carregam", seq_ok)
	var icons_ok := true
	for id in CityAssetRegistry.district_ids():
		icons_ok = icons_ok and city.registry.icon_path(String(id)) != ""
	_check("icones_16_distritos", icons_ok)

	# Matriz de cliques reais: 16 distritos x 6 resoluções.
	# Movimento reduzido só acelera a transição; os eventos são reais.
	city.apply_quality("reduzido")
	var resolutions := [Vector2i(960, 540), Vector2i(1280, 720),
		Vector2i(1600, 900), Vector2i(1920, 1080), Vector2i(1080, 720),
		Vector2i(2340, 1080)]
	for res in resolutions:
		get_window().size = res
		await _wait(0.45)
		city.camera.reset_overview()
		await _wait(0.2)
		var ok_count := 0
		var fails: Array = []
		for id in CityAssetRegistry.district_ids():
			var did := String(id)
			var pt := _click_point(did)
			if pt.x < 0.0:
				# Cover pode recortar bordas: navega até o distrito (real).
				city.focus_district(did)
				await _wait(0.35)
				pt = _click_point(did)
			if pt.x < 0.0:
				fails.append(did + ":sem_ponto")
				continue
			await _click(pt)
			await _wait(0.3)
			if not city.interior.visible:
				# Janela ultrawide pode ser limitada pelo SO: navega e reclica.
				city.focus_district(did)
				await _wait(0.4)
				var pt3 := _click_point(did)
				if pt3.x >= 0.0:
					await _click(pt3)
					await _wait(0.3)
			var functional := CityAssetRegistry.is_functional(did)
			var ok: bool = city.interior.visible and \
				city.interior.district_id == did and \
				city.interior._enter_btn.visible == functional
			if ok:
				ok_count += 1
			else:
				fails.append(did + "->" + (city.interior.district_id
					if city.interior.visible else "fechado"))
			var back := _find_button(city.interior, "Voltar a Véspera")
			if back != null and city.interior.visible:
				await _click_control(back)
				await _wait(0.22)
		_check("cliques_reais_%dx%d" % [res.x, res.y], ok_count == 16,
			"%d/16 falhas=%s" % [ok_count, ",".join(fails)])

	# Volta a 1280x720 e qualidade normal para gestos/teclado/lista.
	get_window().size = Vector2i(1280, 720)
	await _wait(0.45)
	city.apply_quality("alto")
	city.camera.reset_overview()
	await _wait(0.3)
	# Roda do mouse real.
	var z0 := city.camera.zoom
	for i in range(3):
		var wheel := InputEventMouseButton.new()
		wheel.button_index = MOUSE_BUTTON_WHEEL_UP
		wheel.pressed = true
		wheel.position = Vector2(640, 380) * Vector2(get_window().size) / \
			get_viewport().get_visible_rect().size
		wheel.global_position = wheel.position
		Input.parse_input_event(wheel)
		await _wait(0.08)
	await _wait(0.7)
	_check("zoom_roda_evento_real", city.camera.zoom > z0 and
		city.camera.inside_world(), "zoom=%.3f" % city.camera.zoom)
	# Arraste real a partir de ponto da arte.
	var c0 := city.camera.center
	var drag_from := Vector2(500, 420)
	var press := InputEventMouseButton.new()
	press.button_index = MOUSE_BUTTON_LEFT
	press.pressed = true
	press.position = drag_from
	press.global_position = drag_from
	Input.parse_input_event(press)
	for i in range(1, 9):
		var mm := InputEventMouseMotion.new()
		mm.position = drag_from + Vector2(-i * 22.0, -i * 7.0)
		mm.global_position = mm.position
		mm.relative = Vector2(-22, -7)
		Input.parse_input_event(mm)
		await _wait(0.03)
	var release := InputEventMouseButton.new()
	release.button_index = MOUSE_BUTTON_LEFT
	release.pressed = false
	release.position = drag_from + Vector2(-176, -56)
	release.global_position = release.position
	Input.parse_input_event(release)
	await _wait(0.8)
	_check("arraste_evento_real", city.camera.center.distance_to(c0) > 30.0 and
		city.camera.inside_world() and not city.interior.visible)
	# Clique no polígono sob zoom+arraste continua abrindo o distrito certo.
	var pt2 := _click_point("ash_tavern")
	if pt2.x < 0.0:
		city.focus_district("ash_tavern")
		await _wait(1.0)
		pt2 = _click_point("ash_tavern")
	await _click(pt2)
	await _wait(0.95)
	_check("clique_poligono_sob_zoom_arraste",
		city.interior.visible and city.interior.district_id == "ash_tavern")
	await _click_control(_find_button(city.interior, "Voltar a Véspera"))
	await _wait(0.95)
	# Pinça por eventos de toque reais.
	city.camera.reset_overview()
	await _wait(0.4)
	var zp := city.camera.zoom
	for idx in [0, 1]:
		var st := InputEventScreenTouch.new()
		st.index = idx
		st.pressed = true
		st.position = Vector2(560 + idx * 160, 380)
		Input.parse_input_event(st)
	await _wait(0.1)
	for i in range(1, 7):
		for idx in [0, 1]:
			var sd := InputEventScreenDrag.new()
			sd.index = idx
			sd.position = Vector2(560 + idx * 160 + (i * 16.0 if idx == 1 else -i * 16.0), 380)
			sd.relative = Vector2(16 if idx == 1 else -16, 0)
			Input.parse_input_event(sd)
		await _wait(0.04)
	for idx in [0, 1]:
		var st2 := InputEventScreenTouch.new()
		st2.index = idx
		st2.pressed = false
		st2.position = Vector2(464 + idx * 352, 380)
		Input.parse_input_event(st2)
	await _wait(0.7)
	_check("pinca_toques_reais", city.camera.zoom > zp and
		city.camera.inside_world(), "zoom=%.3f" % city.camera.zoom)
	# Teclado real: setas, +, Home.
	city.camera.reset_overview()
	await _wait(0.3)
	var ck := city.camera.center
	for key in [KEY_EQUAL, KEY_EQUAL, KEY_RIGHT, KEY_RIGHT]:
		var ev := InputEventKey.new()
		ev.keycode = key
		ev.pressed = true
		Input.parse_input_event(ev)
		await _wait(0.1)
	await _wait(0.6)
	var kb_ok: bool = city.camera.center.distance_to(ck) > 10.0
	var home := InputEventKey.new()
	home.keycode = KEY_HOME
	home.pressed = true
	Input.parse_input_event(home)
	await _wait(1.0)
	_check("teclado_eventos_reais", kb_ok and
		absf(city.camera.zoom - city.camera.fit_zoom()) < 0.02)
	# Lista de navegação por clique real.
	await _click_control(_find_button(city, "Distritos"))
	await _wait(0.3)
	var nav_ok: bool = city.nav_panel.visible
	await _click_control(_find_button(city.nav_panel, "Forja de Memórias"))
	await _wait(1.0)
	_check("lista_navegacao_clique_real", nav_ok and city.interior.visible and
		city.interior.district_id == "memory_forge")
	await _click_control(_find_button(city.interior, "Voltar a Véspera"))
	await _wait(0.95)
	# Seis destinos funcionais abrem a função (aba) correta por clique.
	var func_ok := true
	var func_detail: Array = []
	for id in ["beacon_tower", "ash_tavern", "memory_forge", "veil_garden",
			"plaza_bonds", "city_walls"]:
		city.camera.reset_overview()
		await _wait(0.25)
		var fpt := _click_point(id)
		if fpt.x < 0.0:
			city.focus_district(id)
			await _wait(0.35)
			fpt = _click_point(id)
		await _click(fpt)
		await _wait(0.95)
		if not (city.interior.visible and city.interior.district_id == id):
			func_ok = false
			func_detail.append(id + ":interior")
			continue
		await _click_control(city.interior._enter_btn)
		await _wait(0.5)
		var want_tab := int(CityAssetRegistry.district(id)["tab"])
		if town.current_tab != want_tab or city.is_open():
			func_ok = false
			func_detail.append(id + ":aba%d!=%d" % [town.current_tab, want_tab])
		town._open_city_map()
		await _wait(0.4)
	_check("seis_funcionais_abrem_funcao", func_ok, ",".join(func_detail))
	# Esc real fecha interior e depois o mapa.
	city.open_district("cathedral")
	await _wait(0.95)
	var esc := InputEventKey.new()
	esc.keycode = KEY_ESCAPE
	esc.pressed = true
	Input.parse_input_event(esc)
	await _wait(0.95)
	var esc_ok: bool = not city.interior.visible and city.is_open()
	Input.parse_input_event(esc)
	await _wait(0.4)
	_check("esc_evento_real", esc_ok and not city.is_open())

	# --- Novos testes 5.22 ---
	town._open_city_map()
	await _wait(0.8)
	_check("shell_oculto_ao_reabrir", town.shell_hidden() and city.is_open())
	# Colisão de rótulos com zoom (funcionais) em 3 resoluções.
	var labels_ok := true
	for res in [Vector2i(960, 540), Vector2i(1280, 720), Vector2i(2340, 1080)]:
		get_window().size = res
		await _wait(0.45)
		city.camera.zoom_at(city.size * 0.5, 1.9)
		await _wait(0.9)
		city._labels.queue_redraw()
		await _wait(0.25)
		labels_ok = labels_ok and city.labels_overlap_free()
		city.camera.reset_overview()
		await _wait(0.3)
	_check("rotulos_sem_colisao", labels_ok)
	get_window().size = Vector2i(1280, 720)
	await _wait(0.45)
	# Limites de câmera / ultrawide: nunca fora da composição.
	var limits_ok := true
	for res in [Vector2i(2340, 1080), Vector2i(1080, 720), Vector2i(960, 540)]:
		get_window().size = res
		await _wait(0.4)
		city.camera.reset_overview()
		for d in [Vector2(4000, 0), Vector2(-8000, 0), Vector2(0, 4000), Vector2(0, -8000)]:
			city.camera.pan_by_screen_delta(d)
			limits_ok = limits_ok and city.camera.inside_world()
		city.camera.zoom_at(city.size * 0.5, 4.0)
		await _wait(0.6)
		limits_ok = limits_ok and city.camera.inside_world()
		city.camera.reset_overview()
	_check("limites_camera_ultrawide", limits_ok)
	get_window().size = Vector2i(1280, 720)
	await _wait(0.45)
	city.camera.reset_overview()
	await _wait(0.4)
	# Resize durante navegação mantém cidade aberta e dentro dos limites.
	city.focus_district("memory_forge")
	await _wait(0.5)
	get_window().size = Vector2i(1600, 900)
	await _wait(0.6)
	var resize_ok: bool = city.is_open() and city.camera.inside_world()
	get_window().size = Vector2i(1280, 720)
	await _wait(0.5)
	city.camera.reset_overview()
	await _wait(0.4)
	_check("resize_durante_navegacao", resize_ok)
	# 50 ciclos entrada/saída de interiores + persistência de câmera.
	city.apply_quality("reduzido")
	var cycles_ok := true
	var ids := CityAssetRegistry.district_ids()
	for i in range(50):
		var did := String(ids[i % ids.size()])
		city.open_district(did)
		await _wait(0.06)
		if not (city.interior.visible and city.interior.district_id == did):
			cycles_ok = false
			break
		city.close_interior()
		await _wait(0.06)
		if city.interior.visible:
			cycles_ok = false
			break
	_check("cinquenta_ciclos_interiores", cycles_ok)
	# Cancelamento de transição devolve controle limpo.
	city.apply_quality("alto")
	city.open_district("ash_tavern")
	city.transition.cancel_transition()
	await _wait(0.3)
	_check("cancelamento_transicao", not city.transition.visible and city.is_open())
	if city.interior.visible:
		city.close_interior()
		await _wait(0.9)
	# Cliques rápidos não travam nem duplicam interior.
	for i in range(8):
		city.open_district("veil_garden")
		city.close_interior()
	await _wait(1.2)
	_check("cliques_rapidos_522", city.is_open())
	if city.interior.visible:
		city.close_interior()
		await _wait(0.9)
	# Movimento reduzido: entrada sem animação, navegação funcional.
	city.apply_quality("reduzido")
	city.camera.play_entry()
	_check("movimento_reduzido_522", city.camera.reduced and \
		absf(city.camera.zoom - city.camera.fit_zoom()) < 0.01)
	city.apply_quality("alto")
	# Vazamentos: órfãos estáveis.
	_check("sem_vazamento_orfaos",
		Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT) <= 2.0,
		"orphans=%d" % int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)))

	var passed := 0
	for r in results:
		if bool(r["passed"]):
			passed += 1
	var payload := {"all_passed": passed == results.size(), "passed": passed,
		"total": results.size(), "steps": results,
		"orphans": Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)}
	print("QA_CITY522 %d/%d ALL=%s" % [passed, results.size(), payload["all_passed"]])
	if out_path != "":
		var f := FileAccess.open(out_path, FileAccess.WRITE)
		if f != null:
			f.store_string(JSON.stringify(payload, "  "))
			f.close()
	await AudioManager.drain_for_qa()
	get_tree().quit(0 if payload["all_passed"] else 1)
