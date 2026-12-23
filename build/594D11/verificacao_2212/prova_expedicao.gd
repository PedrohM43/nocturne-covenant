extends Node
## QA 5.21.1 da expedição real por ENTRADA do viewport:
## cidade -> Muralhas (polígono) -> interior -> formação -> Entrar na
## Espiral -> mapa -> nó -> batalha jogada por cliques em cartas e em
## ENCERRAR TURNO até o resultado natural -> recuo confirmado (se
## venceu a sala) ou resumo da derrota -> Retornar à Cidade-Farol ->
## mapa de Véspera aberto. NUNCA chama finish_run/vitória/teleporte.
## Registra estado de save antes/depois. Perfil isolado obrigatório.
## Uso: godot --path . --resolution 1280x720 --script
##      tools/qa_expedition5211.gd -- --qa-profile --out=<json>

var results: Array = []
var save_before: Dictionary = {}
var save_after: Dictionary = {}


func _check(name: String, ok: bool, detail: String = "") -> void:
	results.append({"step": name, "passed": ok, "detail": detail})
	print(("PASS " if ok else "FAIL ") + name + " " + detail)


func _wait(sec: float) -> void:
	var elapsed := 0.0
	while elapsed < sec:
		var tree := get_tree()
		if tree == null:
			return
		await tree.process_frame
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
	await _wait(0.06)
	for pressed in [true, false]:
		var mb := InputEventMouseButton.new()
		mb.button_index = MOUSE_BUTTON_LEFT
		mb.pressed = pressed
		mb.position = pos
		mb.global_position = pos
		Input.parse_input_event(mb)
		await _wait(0.06)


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


func _click_control(c: Control) -> bool:
	if c == null or not is_instance_valid(c) or not c.is_visible_in_tree():
		return false
	await _click(c.get_global_rect().get_center())
	return true


func _find_button(root: Node, text_part: String) -> Button:
	if root == null:
		return null
	for n in root.find_children("*", "Button", true, false):
		var b := n as Button
		if b.is_visible_in_tree() and String(b.text).contains(text_part):
			return b
	return null


func _snapshot() -> Dictionary:
	return {"cycle": GameState.cycle, "runs_completed": GameState.runs_completed,
		"runs_won": GameState.runs_won, "memory_ash": GameState.memory_ash,
		"beacon_hope": GameState.beacon_hope, "run_active": GameState.run_active,
		"floors_cleared": GameState.run_floors_cleared,
		"squad": GameState.selected_squad.duplicate()}


func _ready() -> void:
	# Sobrevive às trocas de cena (Town -> Run -> Town).
	if get_parent() != get_tree().root:
		reparent(get_tree().root)
	call_deferred("_run")


func _reward_open(battle: Node) -> bool:
	var reward: Variant = battle.get("reward_modal")
	return reward != null and (reward as Control).visible


func _run() -> void:
	var out_path := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out_path = a.substr(6)
	GameState.reset_campaign()
	save_before = _snapshot()
	var town: Node = (load("res://scenes/TownScene.tscn") as PackedScene).instantiate()
	get_tree().root.add_child(town)
	# Cidade vira cena atual: trocas libertam ela, não o diretor do QA.
	get_tree().current_scene = town
	await _wait(1.2)
	var city: CityView = town.city_map
	_check("cidade_aberta", city != null and city.is_open())
	# Muralhas pelo polígono (clique real na vista geral).
	city.camera.reset_overview()
	await _wait(0.3)
	var walls := city.camera.world_to_screen(
		city.registry.district_pos("city_walls") *
		CityAssetRegistry.WORLD_SIZE + Vector2(0, 40))
	await _click(walls)
	await _wait(1.0)
	_check("muralhas_interior_por_clique", city.interior.visible and
		city.interior.district_id == "city_walls")
	await _click_control(city.interior._enter_btn)
	await _wait(0.8)
	_check("formacao_esquadrao", town.current_tab == 3 and not city.is_open(),
		"aba=%d trio=%s" % [town.current_tab, str(GameState.selected_squad)])
	var spiral := _find_button(town, "Entrar na Espiral")
	_check("botao_entrar_espiral", spiral != null)
	await _click_control(spiral)
	await _wait(1.6)
	var run_scene: Node = get_tree().current_scene
	_check("expedicao_iniciada", GameState.run_active and
		run_scene != null and run_scene.name != "TownScene",
		"cena=%s" % (run_scene.name if run_scene != null else "?"))
	# Mapa: clica no primeiro nó disponível (preferindo combate).
	var node_btn: Button = null
	var prefer := ["Combate", "Evento", "Fogueira", "Loja", "Elite"]
	for label in prefer:
		node_btn = _find_button(run_scene, label)
		if node_btn != null and not node_btn.disabled:
			break
		node_btn = null
	_check("no_disponivel_mapa", node_btn != null,
		node_btn.text if node_btn != null else "")
	await _click_control(node_btn)
	await _wait(1.6)
	# Batalha natural por cliques; sala não-combate conclui pelo seu botão.
	var battle: Node = null
	for n in run_scene.find_children("*", "", true, false):
		if n.get("battle_over") != null and n.get("hand") != null:
			battle = n
			break
	var outcome := ""
	if battle != null:
		var actions := 0
		while actions < 80 and (not bool(battle.get("battle_over")) or _reward_open(battle)):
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
				continue
			var played := false
			var hand: Array = battle.get("hand")
			var nodes: Array = battle.get("card_nodes")
			var energy := int(battle.get("energy"))
			for i in range(mini(hand.size(), nodes.size())):
				var card: Dictionary = hand[i]
				if int(card.get("cost", 99)) <= energy:
					var cbtn := nodes[i] as Control
					if cbtn != null and is_instance_valid(cbtn):
						var before := [hand.size(), energy]
						await _key(KEY_1 + i)
						await _wait(0.85)
						played = (battle.get("hand") as Array).size() != before[0] \
							or int(battle.get("energy")) != before[1] \
							or bool(battle.get("battle_over")) or _reward_open(battle)
						break
			if bool(battle.get("battle_over")):
				break
			if not played:
				var end_btn := battle.get("end_turn_btn") as Button
				if end_btn == null:
					await _wait(0.8)
					continue
				await _click_control(end_btn)
				await _wait(2.6)
		outcome = "batalha_concluida" if bool(battle.get("battle_over")) else "timeout"
		_check("batalha_resultado_natural", outcome == "batalha_concluida",
			"acoes=%d salas=%d hp=%d" % [actions,
				GameState.run_floors_cleared, GameState.squad_hp])
	else:
		outcome = "sala_nao_combate"
		_check("sala_nao_combate_aberta", true, "sem BattleView")
	# Recompensa pode abrir com atraso após o fim da batalha.
	for i in range(40):
		if battle == null or not is_instance_valid(battle):
			break
		if _reward_open(battle):
			var rbtn := _find_button(battle.get("reward_modal"), "Pular")
			await _click_control(rbtn)
			await _wait(0.8)
			break
		if GameState.run_floors_cleared > 0:
			break
		await _wait(0.4)
	await _wait(1.6)
	# Se voltou ao mapa (vitória na sala), recua pela interface.
	if _find_button(run_scene, "Retornar à Cidade-Farol") == null:
		var retreat := _find_button(run_scene, "Recuar")
		_check("botao_recuar", retreat != null)
		await _click_control(retreat)
		await _wait(0.7)
		var confirm := _find_button(run_scene, "Confirmar recuo")
		_check("confirmar_recuo", confirm != null)
		await _click_control(confirm)
		await _wait(1.2)
	var ret_btn := _find_button(run_scene, "Retornar à Cidade-Farol")
	_check("resumo_expedicao", ret_btn != null,
		"desfecho=%s salas=%d" % [outcome, GameState.run_floors_cleared])
	await _click_control(ret_btn)
	await _wait(1.6)
	var town2: Node = get_tree().current_scene
	var city2: CityView = town2.city_map if town2 != null else null
	save_after = _snapshot()
	_check("retorno_cidade_mapa", city2 != null and city2.is_open() and
		not GameState.run_active)
	# 5.93: comparacao EXATA conforme o desfecho (antes aceitava >=, o que
	# escondia credito duplicado ou ausente). Recuo/derrota: +1 incursao,
	# +0 vitorias, ciclo +1; recuo sem sala: tudo igual.
	var d_runs := int(save_after["runs_completed"]) - int(save_before["runs_completed"])
	var d_won := int(save_after["runs_won"]) - int(save_before["runs_won"])
	var d_cycle := int(save_after["cycle"]) - int(save_before["cycle"])
	var sem_sala := int(save_after["floors_cleared"]) == 0 and d_runs == 0
	_check("save_avancou_naturalmente",
		(d_runs == 0 and d_won == 0 and d_cycle == 0) if sem_sala
		else (d_runs == 1 and d_won == 0 and d_cycle == 1),
		"d_runs=%d d_won=%d d_cycle=%d antes=%s depois=%s" % [d_runs, d_won, d_cycle,
			JSON.stringify(save_before), JSON.stringify(save_after)])
	var passed := 0
	for r in results:
		if bool(r["passed"]):
			passed += 1
	var payload := {"all_passed": passed == results.size(), "passed": passed,
		"total": results.size(), "steps": results, "outcome": outcome,
		"save_before": save_before, "save_after": save_after,
		"orphans": Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)}
	print("QA_EXPEDITION5211 %d/%d ALL=%s" % [passed, results.size(),
		payload["all_passed"]])
	if out_path != "":
		var f := FileAccess.open(out_path, FileAccess.WRITE)
		if f != null:
			f.store_string(JSON.stringify(payload, "  "))
			f.close()
	await AudioManager.drain_for_qa()
	get_tree().quit(0 if payload["all_passed"] else 1)
