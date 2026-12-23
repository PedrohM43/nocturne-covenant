extends Node
## Direção dos vídeos reais de Véspera (5.21B) com Movie Maker.
## Sem referências a classes novas: também roda na cópia 5.19 (comparação).
## Uso: godot --path <copia> --write-movie out.avi --fixed-fps 60
##      --script tools/record_city521.gd -- --qa-profile --scenario=<nome>

var gs: Node
var town: Control
var city: Variant
var scenario := ""


func _wait(sec: float) -> void:
	var elapsed := 0.0
	while elapsed < sec:
		await get_tree().process_frame
		elapsed += maxf(get_process_delta_time(), 0.001)


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--scenario="):
			scenario = a.substr(11)
	call_deferred("_run")


func _open_town() -> void:
	var scene: PackedScene = load("res://scenes/TownScene.tscn")
	town = scene.instantiate()
	add_child(town)
	await _wait(0.8)
	city = town.get("city_map")


func _find_button(node: Node, text_part: String) -> Button:
	if node is Button and (node as Button).text.contains(text_part):
		return node
	for ch in node.get_children():
		var found := _find_button(ch, text_part)
		if found != null:
			return found
	return null


func _tour(ids: Array, each: float = 1.5) -> void:
	for id in ids:
		city.focus_district(String(id))
		await _wait(each)
	city.camera.reset_overview(true)
	await _wait(1.6)


func _interior(id: String, hold: float = 3.2) -> void:
	city.focus_district(id)
	await _wait(1.4)
	city.open_district(id)
	await _wait(hold)
	city.close_interior()
	await _wait(1.4)


func _run() -> void:
	gs = GameState
	gs.reset_campaign()
	await _open_town()
	var has_city: bool = city != null and city.has_method("focus_district")
	match scenario:
		"comparacao":
			if has_city:
				await _wait(2.0)
				await _tour(["beacon_tower", "ash_tavern", "memory_forge"], 1.6)
			else:
				await _wait(6.0)
		"panoramica":
			await _wait(1.5)
			city.camera.pan_by_screen_delta(Vector2(-420, 0))
			await _wait(2.5)
			city.camera.pan_by_screen_delta(Vector2(840, 0))
			await _wait(3.0)
			city.camera.reset_overview(true)
			await _wait(2.0)
		"cursor_parado":
			await _wait(9.0)
		"navegacao_camera":
			await _tour(["city_walls", "beacon_tower", "cathedral", "city_council",
				"memory_forge", "veil_garden", "iron_docks", "plaza_bonds"], 1.35)
		"zoom_arraste":
			city.focus_district("ash_tavern")
			await _wait(1.8)
			city.camera.zoom_at(Vector2(640, 360), 1.5)
			await _wait(1.6)
			city.camera.pan_by_screen_delta(Vector2(-300, -80))
			await _wait(1.8)
			city.camera.zoom_at(Vector2(640, 360), 0.55)
			await _wait(1.6)
			city.camera.reset_overview(true)
			await _wait(1.8)
		"parte_alta":
			await _tour(["beacon_tower", "watcher_room", "cathedral", "order_archive"], 1.7)
		"cidade_meio":
			await _tour(["ash_tavern", "infirmary", "night_market", "memory_forge"], 1.7)
		"cais_baixo":
			await _tour(["lower_docks", "plaza_bonds", "iron_docks", "east_cistern"], 1.7)
		"torre":
			await _interior("beacon_tower", 4.0)
		"taverna":
			await _interior("ash_tavern", 4.0)
		"forja":
			await _interior("memory_forge", 4.0)
		"jardim":
			await _interior("veil_garden", 4.0)
		"praca":
			await _interior("plaza_bonds", 4.0)
		"habitantes":
			city.focus_district("plaza_bonds")
			await _wait(1.6)
			city.camera.zoom_at(Vector2(640, 430), 1.45)
			await _wait(6.0)
			city.camera.reset_overview(true)
			await _wait(1.6)
		"iluminacao_nevoa":
			city.focus_district("beacon_tower")
			await _wait(4.5)
			city.focus_district("memory_forge")
			await _wait(4.0)
			city.camera.reset_overview(true)
			await _wait(1.6)
		"interacao":
			for id in ["ash_tavern", "memory_forge", "veil_garden"]:
				await _interior(String(id), 1.8)
		"formacao_equipe":
			city.open_district("city_walls")
			await _wait(2.2)
			city.interior._enter_btn.pressed.emit()
			await _wait(4.5)
		"inicio_expedicao":
			city.open_district("city_walls")
			await _wait(2.0)
			city.interior._enter_btn.pressed.emit()
			await _wait(2.2)
			var btn := _find_button(town, "Entrar na Espiral")
			if btn != null:
				btn.pressed.emit()
			await _wait(4.5)
		"retorno_expedicao":
			# Expedição real concluída e retorno efetivo à cidade, sem trocar
			# a cena do diretor: RunScene entra como filha e sai ao concluir.
			gs.selected_squad = ["kaelen", "rinne", "vex"]
			gs.start_new_run()
			town.queue_free()
			var run_scene: PackedScene = load("res://scenes/RunScene.tscn")
			var run_node: Node = run_scene.instantiate()
			add_child(run_node)
			await _wait(3.2)
			gs.finish_run(true)
			run_node.queue_free()
			await _wait(0.4)
			await _open_town()
			await _wait(1.2)
			await _tour(["beacon_tower", "ash_tavern"], 1.6)
		"movimento_reduzido":
			gs.reduced_motion = true
			city.apply_quality("reduzido")
			await _tour(["beacon_tower", "ash_tavern", "plaza_bonds"], 1.4)
			gs.reduced_motion = false
			city.apply_quality("alto")
		"qualidade_baixa":
			city.apply_quality("baixo")
			await _wait(2.0)
			await _tour(["ash_tavern", "memory_forge"], 1.6)
			city.apply_quality("alto")
		"demonstracao_final":
			await _wait(2.0)
			await _tour(["beacon_tower", "cathedral", "ash_tavern"], 1.5)
			await _interior("ash_tavern", 2.6)
			await _tour(["memory_forge", "veil_garden", "city_walls"], 1.5)
			city.open_district("city_walls")
			await _wait(2.0)
			city.interior._enter_btn.pressed.emit()
			await _wait(3.0)
		_:
			await _wait(4.0)
	var am: Node = AudioManager
	await am.drain_for_qa()
	get_tree().quit(0)
