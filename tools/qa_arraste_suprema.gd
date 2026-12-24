extends SceneTree
## Ensaio de entrada num perfil de QA vazio. Usa o teclado e arrasta as cartas da mão real.
## Os pontos de Ego e a sala são preparados apenas para reproduzir a disputa entre os comandos.

var _checks := 0
var _errors := 0
var _state

func _initialize() -> void:
	call_deferred("_run")

func _check(condition: bool, label: String) -> void:
	_checks += 1
	if not condition:
		_errors += 1
		printerr("FAIL ", label)

func _run() -> void:
	_state = root.get_node("GameState")
	if not OS.get_cmdline_user_args().has("--qa-profile") or _state.save_path != "user://save_qa.json" or _state.has_save:
		printerr("Use --qa-profile em uma pasta de teste vazia.")
		quit(2)
		return
	if OS.get_cmdline_user_args().has("--offscreen"):
		DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_NO_FOCUS, true)
		DisplayServer.window_set_position(Vector2i(-3550, -1660))
	seed(593001)
	_state.selected_squad.assign(["kaelen", "rinne", "vex"])
	if not _state.start_new_run() or not _state.enter_map_node(_state.map_floors.back()[0].id):
		quit(3)
		return
	for input in [[KEY_Q, false, false, 6], [KEY_Q, true, true, 6], [KEY_E, false, true, 6],
			[KEY_W, true, false, 6], [KEY_Q, false, false, 0]]:
		await _trial(input[0], input[1], input[2], input[3])
	change_scene_to_file("res://scenes/MainMenu.tscn")
	await scene_changed
	await root.get_node("AudioManager").drain_for_qa()
	print("ARRASTE_SUPREMA ", _checks - _errors, "/", _checks)
	quit(0 if _errors == 0 else 1)

func _move(pos: Vector2, held: bool) -> void:
	var mouse := InputEventMouseMotion.new()
	mouse.position = pos
	mouse.global_position = pos
	mouse.button_mask = MOUSE_BUTTON_MASK_LEFT if held else 0
	Input.parse_input_event(mouse)
	await create_timer(0.07).timeout

func _button(pos: Vector2, down: bool) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.pressed = down
	event.position = pos
	event.global_position = pos
	event.button_mask = MOUSE_BUTTON_MASK_LEFT if down else 0
	Input.parse_input_event(event)
	await create_timer(0.07).timeout

func _drag(pos: Vector2, dest: Vector2) -> void:
	await _move(pos, false)
	await _button(pos, true)
	await _move(dest, true)

func _finished(battle: Node) -> bool:
	var limit := Time.get_ticks_msec() + 6700
	while is_instance_valid(battle) and battle._is_suprema_blocking_input() and Time.get_ticks_msec() < limit:
		await process_frame
	return is_instance_valid(battle) and not battle._is_suprema_blocking_input()

func _trial(key: Key, late: bool, reduced: bool, charge: int) -> void:
	_state.room_seed = 1748310710
	_state.ui_lock = false
	_state.battle_speed = 1.8 if reduced else 1.0
	_state.reduced_motion = reduced
	change_scene_to_file("res://scenes/RunScene.tscn")
	await scene_changed
	if is_instance_valid(current_scene._arrival):
		current_scene._arrival.elapsed = 0.6
		current_scene._arrival._finish()
	var battle: Node = current_scene._battle
	await create_timer(0.81).timeout
	battle.ego_points = charge
	var aim: Vector2 = battle._enemy_rects512()[0].get_center()
	var index := -1
	for i in battle.hand.size():
		var cost: int = battle._effective_card_cost(battle.hand[i])
		if cost > 0 and cost <= battle.energy and battle._drag_drop_zone(i, aim) != 0:
			index = i
			break
	_check(index >= 0, "uma carta de ataque jogável")
	if index < 0:
		return
	var init: Vector2 = battle.card_nodes[index].get_global_rect().get_center()
	var before: int = battle.energy
	var hand: Array = battle.hand.map(func(c): return c.id)
	await _drag(init, aim)
	_check(battle._drag_active and battle._drag_idx == index, "arraste iniciado")
	for down in [true, false]:
		var ev := InputEventKey.new()
		ev.keycode = key
		ev.physical_keycode = key
		ev.pressed = down
		Input.parse_input_event(ev)
		await create_timer(0.04).timeout
	var success := charge > 0
	_check(battle._is_suprema_blocking_input() == success, "custo da Suprema")
	if late:
		_check(await _finished(battle), "soltura após a animação")
		await _move(init, true)
	await _button(init if late else aim, false)
	_check(not battle._drag_active and battle._drag_idx == -1, "arraste encerrado")
	print("GESTO ", OS.get_keycode_string(key), " tardio=", late, " reduzido=", reduced,
			" EP=", charge, " PA=", before, ">", battle.energy, " mão=", hand.size(), ">", battle.hand.size())
	if not success:
		_check(battle.energy < before and battle.hand.size() < hand.size(), "EP insuficiente mantém o arraste válido")
		return
	var actor: String = _state.selected_squad[[KEY_Q, KEY_W, KEY_E].find(key)]
	var ego: Dictionary = root.get_node("TownDB").get_character(actor).ego_skill
	var expected := before + int(ego.get("ap_gain", 0))
	_check(battle.energy == expected, "somente os PA da Suprema")
	_check(battle.hand.map(func(c): return c.id) == hand, "preservar cartas e ordem")
	_check(await _finished(battle), "devolver controle")
	_check(battle._suprema_contact.is_empty() and battle._pending_suprema_hits.is_empty(), "fila vazia")
	await create_timer(0.24).timeout
	# Somente um novo arraste, deliberado, pode jogar a carta.
	await _drag(battle.card_nodes[index].get_global_rect().get_center(), aim)
	await _button(aim, false)
	await create_timer(0.22).timeout
	_check(battle.energy < expected and battle.hand.size() < hand.size(), "novo gesto aceito")
