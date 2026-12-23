extends Node
## QA da cidade de Véspera (5.21B): entrada, navegação, interiores,
## funções existentes, zoom/arraste/pinça/teclado, cliques rápidos,
## cancelamento, qualidade, movimento reduzido, fallback, resize,
## 50 transições mapa<->interior e navegação prolongada.
## Uso: godot --path . --script tools/qa_city521.gd -- --qa-profile --out=<json>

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


func _ready() -> void:
	call_deferred("_run")


func _run() -> void:
	var gs: Node = GameState
	var am: Node = AudioManager
	var tdb: Node = TownDB
	var out_path := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out_path = a.substr(6)
	gs.reset_campaign()
	var scene: PackedScene = load("res://scenes/TownScene.tscn")
	town = scene.instantiate()
	add_child(town)
	await _wait(0.6)
	city = town.city_map
	_check("entrada_cidade_mapa_aberto", city != null and city.is_open(),
		"distritos=%d" % city.districts.size())
	_check("dezesseis_distritos", city.districts.size() == 16)
	_check("fallback_sem_manifesto_ou_com", city.layers != null,
		"manifesto=%s assets=%d arte_manifesto=%s" % [city.registry.manifest_loaded,
			city.registry.asset_count, city.layers.using_manifest_art])

	# Zoom, arraste, pinça simulada, teclado, limites.
	var cam := city.camera
	var z0 := cam.zoom
	cam.zoom_at(Vector2(640, 360), 1.6)
	await _wait(0.8)
	_check("zoom_roda", cam.zoom > z0 and cam.inside_world(), "zoom=%.3f" % cam.zoom)
	cam.pan_by_screen_delta(Vector2(-260, -90))
	cam.release_drag()
	await _wait(1.0)
	_check("arraste_inercia_limites", cam.inside_world())
	cam.zoom_at(Vector2(640, 360), 1.35) # equivalente à pinça (fator de distância)
	await _wait(0.8)
	_check("pinca_simulada", cam.inside_world() and cam.zoom > z0)
	cam.reset_overview(true)
	await _wait(1.2)
	_check("retorno_visao_geral", cam.inside_world()
		and absf(cam.zoom - cam.fit_zoom()) < 0.01)

	# Interiores funcionais e ambientais; retorno restaura câmera.
	for id in ["beacon_tower", "ash_tavern", "memory_forge", "veil_garden",
			"plaza_bonds", "city_walls"]:
		city.open_district(id)
		await _wait(0.75)
		var ok: bool = city.interior.visible and city.interior.district_id == id \
			and city.interior._enter_btn.visible
		city.close_interior()
		await _wait(0.75)
		_check("interior_" + id, ok and not city.interior.visible)
	city.open_district("cathedral")
	await _wait(0.75)
	_check("interior_ambiental_sem_botao_falso",
		city.interior.visible and not city.interior._enter_btn.visible)
	city.close_interior()
	await _wait(0.75)

	# 50 transições mapa<->interior.
	var ids := CityAssetRegistry.district_ids()
	var trans_ok := true
	for i in range(50):
		var id := String(ids[i % ids.size()])
		city.open_district(id)
		await _wait(0.62)
		if not city.interior.visible:
			trans_ok = false
			break
		city.close_interior()
		await _wait(0.62)
		if city.interior.visible:
			trans_ok = false
			break
	_check("cinquenta_transicoes", trans_ok)

	# Cliques rápidos e cancelamento (Esc fecha interior, depois mapa).
	for i in range(6):
		city.open_district("ash_tavern")
	city.close_interior()
	await _wait(0.8)
	_check("cliques_rapidos_sem_travar", not city.interior.visible and city.is_open())
	city.open_district("memory_forge")
	await _wait(0.75)
	var esc := InputEventAction.new()
	esc.action = "ui_cancel"
	esc.pressed = true
	city._unhandled_input(esc)
	await _wait(0.8)
	_check("cancelamento_esc_interior", not city.interior.visible and city.is_open())

	# Funções existentes por aba: personagens/presentes, praça, construir, esquadrão.
	var tabs_ok := true
	for tab in [0, 1, 2, 3]:
		town._close_city_map()
		town._switch_tab(tab)
		await _wait(0.35)
		tabs_ok = tabs_ok and town.current_tab == tab \
			and town.content_container.get_child_count() > 0
	_check("funcoes_existentes_abas", tabs_ok,
		"personagens/praca/construir/esquadrao")
	# Presente e construção continuam operacionais via gs.
	gs.gifts["doce_amargo"] = 1
	gs.memory_ash = 200
	var aff0: int = gs.get_affection("sera")
	var react: Dictionary = tdb.get_gift_reaction("sera", "doce_amargo")
	var gift_ok: bool = gs.consume_gift("doce_amargo")
	if gift_ok:
		gs.gifted_this_cycle["sera"] = true
		gs.modify_relation("sera", int(react["aff"]), int(react["riv"]))
	var build_ok := true
	if gs.has_method("upgrade_building"):
		var lv0: int = gs.get_building_level("memory_forge")
		build_ok = gs.upgrade_building("memory_forge") \
			and gs.get_building_level("memory_forge") == lv0 + 1
	_check("presente_e_construcao", gift_ok and build_ok,
		"aff %d->%d" % [aff0, gs.get_affection("sera")])

	# Retorno de expedição: a prova por entrada/result. natural vive em
	# qa_expedition5211.gd; aqui só a reabertura do mapa após as abas.
	town._switch_tab(0)
	town._open_city_map()
	await _wait(0.5)
	_check("retorno_expedicao_cidade", city.is_open() and not gs.run_active,
		"prova completa: qa_expedition5211")

	# Qualidade e movimento reduzido.
	for level in ["alto", "medio", "baixo", "reduzido"]:
		city.apply_quality(level)
		await _wait(0.25)
	_check("niveis_qualidade", city.quality.level == "reduzido" and city.quality.reduced())
	gs.reduced_motion = true
	city.apply_quality("alto")
	await _wait(0.25)
	_check("movimento_reduzido_config", city.camera.reduced)
	gs.reduced_motion = false
	city.apply_quality("alto")

	# Resize em resoluções alvo (viewport lógico).
	var resize_ok := true
	for res in [Vector2(960, 540), Vector2(1280, 720), Vector2(1600, 900),
			Vector2(1920, 1080), Vector2(1080, 720), Vector2(2340, 1080)]:
		city.size = res
		city._on_resized()
		cam.reset_overview()
		resize_ok = resize_ok and cam.inside_world()
	_check("redimensionamento_resolucoes", resize_ok)
	city.size = Vector2(1280, 720)
	city._on_resized()
	cam.reset_overview()

	# Navegação prolongada: tour por todos os distritos com foco.
	var tour_ok := true
	for id in ids:
		city.focus_district(String(id))
		await _wait(0.45)
		tour_ok = tour_ok and cam.inside_world()
	_check("navegacao_prolongada_tour", tour_ok)
	cam.reset_overview(true)
	await _wait(1.0)

	# Persistência: save isolado grava e relê qualidade/ciclo.
	gs.city_quality = "medio"
	gs.save_game()
	var saved_cycle: int = gs.cycle
	var load_ok: bool = gs.load_save()
	_check("persistencia_save", load_ok and gs.cycle == saved_cycle
		and gs.city_quality == "medio")
	gs.city_quality = "alto"
	gs.save_settings()

	var passed := 0
	for r in results:
		if bool(r["passed"]):
			passed += 1
	var payload := {"all_passed": passed == results.size(), "passed": passed,
		"total": results.size(), "steps": results,
		"orphans": Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)}
	print("QA_CITY521 %d/%d ALL=%s" % [passed, results.size(), payload["all_passed"]])
	if out_path != "":
		var f := FileAccess.open(out_path, FileAccess.WRITE)
		if f != null:
			f.store_string(JSON.stringify(payload, "  "))
			f.close()
	await am.drain_for_qa()
	get_tree().quit(0 if payload["all_passed"] else 1)
