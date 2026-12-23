extends Node
## Direção dos vídeos reais de Véspera (5.22) com Movie Maker.
## Ciclo de vida corrigido: o diretor vive na raiz da árvore e sobrevive
## às trocas de cena (Town -> Run -> Town); _wait nunca aguarda com a
## árvore nula. Início/retorno de expedição por cliques reais do
## viewport e resultado natural — sem finish_run forçado.
## Uso: godot --path <copia> --write-movie out.avi --fixed-fps 60
##      res://tools/record_city5211.tscn -- --qa-profile --scenario=<nome>

var gs: Node
var town: Control
var city: Variant
var scenario := ""


func _wait(sec: float) -> void:
	var elapsed := 0.0
	while elapsed < sec:
		var tree := get_tree()
		if tree == null:
			return
		await tree.process_frame
		elapsed += maxf(get_process_delta_time(), 0.001)


func _ready() -> void:
	if get_parent() != get_tree().root:
		reparent(get_tree().root)
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--scenario="):
			scenario = a.substr(11)
	call_deferred("_run")


func _open_town() -> void:
	var scene: PackedScene = load("res://scenes/TownScene.tscn")
	town = scene.instantiate()
	get_tree().root.add_child(town)
	# A cidade vira a cena atual: trocas de cena libertam ela, não o diretor.
	get_tree().current_scene = town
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


func _click(viewport_pos: Vector2) -> void:
	# parse_input_event recebe coordenadas da janela; converte do viewport
	# lógico (stretch) para a janela real em qualquer resolução.
	var scale := Vector2(get_window().size) / get_viewport().get_visible_rect().size
	var pos := viewport_pos * scale
	var motion := InputEventMouseMotion.new()
	motion.position = pos
	motion.global_position = pos
	Input.parse_input_event(motion)
	await _wait(0.08)
	for pressed in [true, false]:
		var mb := InputEventMouseButton.new()
		mb.button_index = MOUSE_BUTTON_LEFT
		mb.pressed = pressed
		mb.position = pos
		mb.global_position = pos
		Input.parse_input_event(mb)
		await _wait(0.08)


func _key(keycode: Key) -> void:
	var ev := InputEventKey.new()
	ev.keycode = keycode
	ev.physical_keycode = keycode
	ev.pressed = true
	Input.parse_input_event(ev)
	await _wait(0.05)
	ev = InputEventKey.new()
	ev.keycode = keycode
	ev.physical_keycode = keycode
	ev.pressed = false
	Input.parse_input_event(ev)


func _click_control(c: Control) -> void:
	if c != null and is_instance_valid(c):
		await _click(c.get_global_rect().get_center())


## Da cidade à batalha só por cliques: Muralhas -> formação -> Espiral
## -> nó do mapa. Retorna a cena de expedição.
func _expedition_start() -> Node:
	city.camera.reset_overview()
	await _wait(0.6)
	var walls: Vector2 = city.camera.world_to_screen(
		city.registry.district_pos("city_walls") *
		CityAssetRegistry.WORLD_SIZE + Vector2(0, 40))
	await _click(walls)
	await _wait(1.6)
	await _click_control(city.interior._enter_btn)
	await _wait(2.4)
	await _click_control(_find_button(town, "Entrar na Espiral"))
	await _wait(2.2)
	var run_scene: Node = get_tree().current_scene
	var node_btn: Button = null
	for label in ["Combate", "Evento", "Fogueira", "Loja", "Elite"]:
		node_btn = _find_button(run_scene, label)
		if node_btn != null and not node_btn.disabled:
			break
		node_btn = null
	await _click_control(node_btn)
	await _wait(2.0)
	return run_scene


func _find_battle(run_scene: Node) -> Node:
	for n in run_scene.find_children("*", "", true, false):
		if n.get("battle_over") != null and n.get("hand") != null:
			return n
	return null


## Joga a batalha por cliques em cartas/ENCERRAR TURNO até o fim natural.
func _play_battle(run_scene: Node, max_actions: int = 80) -> void:
	var battle := _find_battle(run_scene)
	if battle == null:
		await _wait(2.0)
		return
	var actions := 0
	while actions < max_actions and (not bool(battle.get("battle_over")) or _reward_open(battle)):
		actions += 1
		# Epifania abre modal de escolha: confirma por clique.
		var epiphany: Variant = battle.get("epiphany_modal")
		if epiphany != null and (epiphany as Control).visible:
			for n in (epiphany as Node).find_children("*", "Button", true, false):
				if (n as Button).is_visible_in_tree() and not (n as Button).disabled:
					await _click_control(n)
					break
			await _wait(1.0)
			continue
		# Vitória abre recompensa: escolhe a primeira carta por clique.
		var reward: Variant = battle.get("reward_modal")
		if reward != null and (reward as Control).visible:
			var rbtn := _find_button(reward, "Pular")
			if rbtn == null:
				for n in (reward as Node).find_children("*", "Button", true, false):
					if (n as Button).is_visible_in_tree():
						rbtn = n
						break
			await _click_control(rbtn)
			await _wait(1.2)
			continue
		var played := false
		var hand: Array = battle.get("hand")
		var nodes: Array = battle.get("card_nodes")
		var energy := int(battle.get("energy"))
		for i in range(mini(hand.size(), nodes.size())):
			if int((hand[i] as Dictionary).get("cost", 99)) <= energy:
				var cbtn := nodes[i] as Control
				if cbtn != null and is_instance_valid(cbtn):
					var before := [hand.size(), energy]
					await _key(KEY_1 + i)
					await _wait(0.9)
					played = (battle.get("hand") as Array).size() != before[0] \
						or int(battle.get("energy")) != before[1] \
						or bool(battle.get("battle_over")) or _reward_open(battle)
					break
		if bool(battle.get("battle_over")):
			break
		if not played:
			var end_btn := _find_button(run_scene, "ENCERRAR")
			if end_btn == null:
				await _wait(0.8)
				continue
			await _click_control(end_btn)
			await _wait(2.8)


func _reward_open(battle: Node) -> bool:
	var reward: Variant = battle.get("reward_modal")
	return reward != null and (reward as Control).visible


func _run() -> void:
	gs = GameState
	gs.reset_campaign()
	await _open_town()
	var has_city: bool = city != null and city.has_method("focus_district")
	if has_city and scenario not in ["movimento_reduzido", "qualidade_baixa"]:
		city.apply_quality("alto")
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
			await _click_control(city.interior._enter_btn)
			await _wait(4.5)
		"inicio_expedicao":
			var run1 := await _expedition_start()
			await _play_battle(run1, 3)
			await _wait(1.5)
		"retorno_expedicao":
			# Expedição real por entrada, resultado natural, resumo e
			# retorno clicado à cidade. Sem finish_run/vitória forçada.
			var run2 := await _expedition_start()
			await _play_battle(run2)
			var battle2 := _find_battle(run2)
			for i in range(40):
				if battle2 == null or not is_instance_valid(battle2):
					break
				if _reward_open(battle2):
					await _click_control(_find_button(battle2.get("reward_modal"), "Pular"))
					await _wait(0.8)
					break
				if GameState.run_floors_cleared > 0:
					break
				await _wait(0.4)
			await _wait(1.8)
			if _find_button(run2, "Retornar à Cidade-Farol") == null:
				await _click_control(_find_button(run2, "Recuar"))
				await _wait(1.0)
				await _click_control(_find_button(run2, "Confirmar recuo"))
				await _wait(2.2)
			await _click_control(_find_button(run2, "Retornar à Cidade-Farol"))
			await _wait(2.0)
			await _wait(1.2)
			town = get_tree().current_scene
			city = town.get("city_map") if town != null else null
			if city != null:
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
		"chuva_neblina":
			await _wait(3.0)
			await _tour(["lower_docks", "plaza_bonds", "beacon_tower"], 2.6)
			city.camera.reset_overview(true)
			await _wait(3.0)
		"muralhas":
			await _interior("city_walls", 4.5)
			await _tour(["city_walls", "beacon_tower"], 2.0)
		"transicoes":
			for id in ["ash_tavern", "memory_forge", "veil_garden", "plaza_bonds"]:
				await _interior(String(id), 1.6)
		"ultrawide":
			await _wait(2.0)
			await _tour(["beacon_tower", "ash_tavern", "veil_garden", "iron_docks"], 1.8)
			city.camera.reset_overview(true)
			await _wait(2.0)
		"iluminacao":
			await _wait(2.0)
			await _tour(["beacon_tower", "memory_forge", "plaza_bonds"], 2.2)
			city.camera.reset_overview(true)
			await _wait(2.0)
		"demonstracao_final":
			# 90-180 s de navegação real pela cidade reconstruída.
			await _wait(4.0)
			await _tour(["beacon_tower", "cathedral", "watcher_room"], 3.0)
			await _interior("beacon_tower", 5.0)
			await _tour(["ash_tavern", "plaza_bonds", "infirmary"], 3.0)
			await _interior("ash_tavern", 5.0)
			await _tour(["memory_forge", "night_market", "veil_garden"], 3.0)
			await _interior("memory_forge", 5.0)
			await _interior("veil_garden", 5.0)
			await _tour(["lower_docks", "iron_docks", "east_cistern"], 3.0)
			city.camera.zoom_at(Vector2(640, 400), 1.6)
			await _wait(4.0)
			city.camera.pan_by_screen_delta(Vector2(-320, -60))
			await _wait(4.0)
			city.camera.reset_overview(true)
			await _wait(4.0)
			await _interior("plaza_bonds", 5.0)
			city.open_district("city_walls")
			await _wait(3.0)
			await _click_control(city.interior._enter_btn)
			await _wait(5.0)
		_:
			await _wait(4.0)
	var am: Node = AudioManager
	await am.drain_for_qa()
	await _wait(0.3)
	get_tree().quit(0)
