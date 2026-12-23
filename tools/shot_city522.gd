extends Node
## Capturas da cidade 5.22 para os ciclos de revisão visual.
## Uso: godot --path . --resolution 1280x720 res://tools/shot_city522.tscn
##      -- --qa-profile --outdir=<dir> --tag=ciclo1

var town: Control
var city: CityView
var outdir := ""
var tag := "ciclo1"


func _wait(sec: float) -> void:
	var elapsed := 0.0
	while elapsed < sec:
		await get_tree().process_frame
		elapsed += maxf(get_process_delta_time(), 0.001)


func _shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	if img != null and outdir != "":
		img.save_png(outdir.path_join(tag + "_" + name + ".png"))
		print("SHOT ", name, " ", img.get_size())


func _ready() -> void:
	call_deferred("_run")


func _run() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--outdir="):
			outdir = a.substr(9)
		elif a.begins_with("--tag="):
			tag = a.substr(6)
	GameState.reset_campaign()
	town = (load("res://scenes/TownScene.tscn") as PackedScene).instantiate()
	add_child(town)
	await _wait(1.6)
	city = town.city_map
	city.apply_quality("alto")
	var resolutions := [Vector2i(960, 540), Vector2i(1280, 720),
		Vector2i(1600, 900), Vector2i(1920, 1080), Vector2i(1080, 720),
		Vector2i(2340, 1080)]
	for res in resolutions:
		get_window().size = res
		await _wait(0.5)
		city.camera.reset_overview()
		await _wait(0.7)
		await _shot("geral_%dx%d" % [res.x, res.y])
	get_window().size = Vector2i(1280, 720)
	await _wait(0.5)
	city.camera.reset_overview()
	await _wait(0.6)
	# Hover simulado no marcador (tooltip + realce).
	city._hover_id = "ash_tavern"
	city.layers.lighting.hover_id = "ash_tavern"
	await _wait(0.4)
	await _shot("hover_taverna")
	city._hover_id = ""
	city.layers.lighting.hover_id = ""
	# Zoom focado.
	city.focus_district("beacon_tower")
	await _wait(1.6)
	await _shot("zoom_farol")
	city.camera.reset_overview(true)
	await _wait(1.4)
	# Interiores prioritários.
	for id in ["ash_tavern", "memory_forge", "veil_garden", "beacon_tower",
			"plaza_bonds", "city_walls"]:
		city.open_district(id)
		await _wait(1.3)
		await _shot("interior_" + id)
		city.close_interior()
		await _wait(1.0)
	# Lista de distritos + configurações.
	city.nav_panel.visible = true
	await _wait(0.4)
	await _shot("lista_distritos")
	city.nav_panel.visible = false
	city.settings_panel.visible = true
	await _wait(0.4)
	await _shot("configuracoes")
	city.settings_panel.visible = false
	# Qualidade baixa e movimento reduzido.
	city.apply_quality("baixo")
	city.camera.reset_overview()
	await _wait(0.8)
	await _shot("qualidade_baixa")
	city.apply_quality("reduzido")
	await _wait(0.6)
	await _shot("movimento_reduzido")
	city.apply_quality("alto")
	await AudioManager.drain_for_qa()
	get_tree().quit(0)
