extends Node
## Exercita a cena de expedição real em perfil isolado. As sementes escolhem
## os inimigos e a primeira mão é ordenada com cartas do baralho da run.
## Uso: res://tools/qa_visual594d6.tscn -- --qa-profile --out=<diretório absoluto>
## --first-only encerra após a primeira captura para revisão rápida.

const RUN := preload("res://scenes/RunScene.tscn")
const OPENING := ["rinne_beacon_guard", "kaelen_iron_slash", "sera_veil_flame",
	"rinne_calm_breath", "kaelen_execution"]
const PARK := Vector2(605, 107)

var out_dir := ""
var checks := 0
var failures := 0
var run_scene: Control
var battle: Control


func _ready() -> void:
	call_deferred("_run")


func _check(label: String, ok: bool) -> bool:
	checks += 1
	if not ok:
		failures += 1
	print("PASS " if ok else "FAIL ", label)
	return ok


func _wait(frames: int) -> void:
	for i in frames:
		await get_tree().process_frame


func _move_to(point: Vector2) -> void:
	# push_input() entrega o evento sem mover o ponteiro físico do jogador.
	if is_instance_valid(battle) and is_instance_valid(battle.hand_area):
		battle._qa510_cursor = battle.hand_area.get_global_transform().affine_inverse() * point
	var ev := InputEventMouseMotion.new()
	ev.position = point
	ev.global_position = point
	ev.relative = point - get_viewport().get_mouse_position()
	get_viewport().push_input(ev, true)


func _click(point: Vector2) -> void:
	for down in [true, false]:
		var ev := InputEventMouseButton.new()
		ev.button_index = MOUSE_BUTTON_LEFT
		ev.pressed = down
		ev.position = point
		ev.global_position = point
		get_viewport().push_input(ev, true)
		await _wait(2)


func _shot(tag: String) -> void:
	await RenderingServer.frame_post_draw
	var image := get_viewport().get_texture().get_image()
	if not _check(tag + " · captura disponível", image != null and not image.is_empty()):
		return
	_check(tag + " · PNG " + str(image.get_size()),
		image.save_png(out_dir.path_join(tag + ".png")) == OK)


func _begin(trio: Array, act: int, room: String, room_seed: int) -> bool:
	if is_instance_valid(run_scene):
		run_scene.queue_free()
		await _wait(3)
	GameState.reset_campaign()
	GameState.selected_squad = trio.duplicate()
	seed(room_seed)
	if not _check("Nova expedição " + str(trio), GameState.start_new_run()):
		return false
	if act == 2 and not _check("Descida ao Ato 2", GameState.advance_to_act_2()):
		return false
	var node_id := String(GameState.available_node_ids[0])
	if room == "boss":
		node_id = String(GameState.map_floors.back()[0]["id"])
	if not _check("Entrada em " + node_id, GameState.enter_map_node(node_id)):
		return false
	GameState.room_seed = room_seed
	GameState.cli_force_room = room
	run_scene = RUN.instantiate()
	run_scene.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(run_scene)
	_move_to(PARK)
	await _wait(4)
	if not _check("RunScene possui sala", run_scene.content_host.get_child_count() == 1):
		return false
	battle = run_scene.content_host.get_child(0)
	if not _check("BattleView e CampaignStage", battle.has_method("get_campaign_stage") and battle.get_campaign_stage() != null):
		return false
	await _wait(40 if OS.get_cmdline_user_args().has("--matrix") else 74)
	_move_to(PARK)
	await _wait(3)
	return true


func _order_hand() -> bool:
	# Só redistribui os objetos existentes. Prioriza exemplares sem Epifania
	# para poder clicar em Chama do Véu sem abrir o modal de aprimoramento.
	var pool: Array = battle.draw_pile.duplicate()
	pool.append_array(battle.hand)
	var ordered: Array = []
	for id in OPENING:
		var chosen := -1
		for i in pool.size():
			if String(pool[i].id) == id:
				chosen = i
				if not bool(pool[i].get("epiphany", false)):
					break
		if not _check("Carta disponível " + id, chosen >= 0):
			return false
		ordered.append(pool.pop_at(chosen))
	battle.hand.assign(ordered)
	battle.draw_pile.assign(pool)
	battle._refresh_ui()
	battle._update_fanned_cards(1.0)
	await _wait(28)
	return _check("Mão de cinco cartas", battle.card_nodes.size() == 5)


func _validate_layout(tag: String) -> void:
	var bounds := get_viewport().get_visible_rect().grow(1.5)
	var all_visible := true
	var last_center := -INF
	for button in battle.card_nodes:
		var c := button as Control
		var xf := c.get_global_transform()
		var center := xf * (c.size * 0.5)
		all_visible = all_visible and c.is_visible_in_tree() and center.x > last_center
		last_center = center.x
		for corner in [Vector2.ZERO, Vector2(c.size.x, 0), Vector2(0, c.size.y), c.size]:
			if not bounds.has_point(xf * corner):
				print("Fora da tela ", tag, " ", c.get_meta("card_id"), " ", xf * corner)
				all_visible = false
	_check(tag + " · mão ordenada e dentro da tela", all_visible and not battle.card_nodes.is_empty())
	_check(tag + " · botão de fim de turno", battle.end_turn_btn.is_visible_in_tree() and bounds.encloses(battle.end_turn_btn.get_global_rect()))


func _opening() -> void:
	if not await _begin(["rinne", "sera", "kaelen"], 1, "combat", 594503):
		return
	if not _check("Predador da Espiral", battle.enemies.size() == 1 and battle.enemies[0].name == "Predador da Espiral"):
		return
	if not await _order_hand():
		return
	_check("Repouso sem foco", battle.hovered_card_idx == -1)
	_validate_layout("Repouso")
	await _shot("01_repouso")
	if OS.get_cmdline_user_args().has("--first-only"):
		return
	var card: Control = battle.card_nodes[2]
	var point := card.get_global_transform() * (card.size * 0.5)
	_move_to(point)
	await _wait(25)
	_check("Foco via mouse na Chama do Véu", battle.hovered_card_idx == 2)
	_validate_layout("Foco")
	await _shot("02_foco")
	point = card.get_global_transform() * (card.size * 0.5)
	var hp_before := int(battle.enemies[0].hp)
	var ap_before := int(battle.energy)
	var cost := int(battle._effective_card_cost(battle.hand[2]))
	_move_to(point)
	await _wait(1)
	await _click(point)
	_move_to(PARK)
	await _wait(16)
	await _shot("03_conjuracao")
	await _wait(83)
	_check("Clique consome uma carta e o custo correto", battle.hand.size() == 4 and battle.energy == ap_before - cost)
	_check("Predador sofreu dano", int(battle.enemies[0].hp) < hp_before)
	await _shot("04_apos_golpe")
	battle._draw_cards(8 - battle.hand.size())
	battle._refresh_ui()
	await _wait(73)
	_check("Mão cheia", battle.card_nodes.size() == 8)
	_validate_layout("Oito cartas")
	await _shot("05_mao8")


## Matriz de aparência da campanha. Usa o gerador normal de inimigos de cada sala.
func _matrix() -> void:
	var rooms := [
		[1, "combat", 594502, "Horror da Maré A", "Horror da Maré B"],
		[1, "combat", 594501, "Sentinela Oca", "Eco Rastejante"],
		[1, "combat", 594503, "Predador da Espiral"],
		[1, "elite", 594506, "Cavaleiro Sem Nome", "Acólito da Fenda"],
		[1, "elite", 594501, "Guardião do Abismo"],
		[1, "boss", 594602, "O Arauto da Maré Zero"],
		[2, "combat", 594502, "Abissal Horror da Maré A", "Abissal Horror da Maré B"],
		[2, "combat", 594501, "Abissal Sentinela Oca", "Abissal Eco Rastejante"],
		[2, "combat", 594503, "Abissal Predador da Espiral"],
		[2, "elite", 594701, "Inquisidor do Véu", "Devorador Abissal"],
		[2, "boss", 594801, "Soberano do Eclipse"]
	]
	var teams := [
		["kaelen","rinne","vex"], ["kaelen","rinne","sera"],
		["kaelen","sera","vex"], ["rinne","sera","vex"]
	]
	var report := FileAccess.open(out_dir.path_join("matriz.csv"), FileAccess.WRITE)
	report.store_csv_line(["caso","ato","sala","semente","trio","inimigos","testes","falhas"], ";")
	for i in rooms.size():
		var room: Array = rooms[i]
		for j in teams.size():
			var team: Array = teams[j]
			var tag := "D6-%02d-%d" % [i+1,j+1]
			var before := failures
			var start := checks
			var names := PackedStringArray()
			if await _begin(team,room[0],room[1],room[2]):
				for e in battle.enemies:
					names.append(e.name)
				_check(tag+" composição", Array(names) == room.slice(3))
				var state: Dictionary = battle.get_campaign_stage().get_debug_state()
				_check(tag+" palco", state.heroes.size()==3 and state.squad_ids == team and state.enemies.size()==names.size() and state.act==room[0])
				_check(tag+" três Supremas", battle.ego_btns_box.get_child_count()==3 and battle.ego_btns_box.is_visible_in_tree())
				_validate_layout(tag)
				await _shot(tag)
				if names.size()==2:
					for idx in [1,0]:
						var enemy_btn: Button = battle.enemy_boxes[idx].btn
						var at := enemy_btn.get_global_rect().get_center()
						_move_to(at)
						await _wait(2)
						await _click(at)
						_check(tag+" alvo "+str(idx), battle.selected_target==idx)
			report.store_csv_line([tag,str(room[0]),room[1],str(room[2]),",".join(team),", ".join(names),str(checks-start),str(failures-before)], ";")
			report.flush()
	report.close()


## Demonstração sem tocar no save do jogador. Os quatro EP iniciais da
## captura deixam Sera a uma jogada de poder usar Réquiem.
func _demo() -> void:
	GameState.battle_speed = 1.0
	GameState.reduced_motion = false
	if not await _begin(["rinne", "sera", "kaelen"], 1, "combat", 594503):
		return
	if not await _order_hand():
		return
	battle.ego_points = battle._effective_ego_cost("sera") - 1
	battle._refresh_ui()
	await _wait(8)
	print("DEMO_START ", Engine.get_process_frames())
	await _wait(70)
	var spel: Button = battle.card_nodes[2]
	_move_to(spel.get_global_rect().get_center())
	await _wait(56)
	_check("Foco da carta", battle.hovered_card_idx==2)
	var pt := spel.get_global_rect().get_center()
	_move_to(pt)
	await _click(pt)
	_move_to(PARK)
	await _wait(108)
	_check("Chama do Véu", int(battle.enemies[0].hp)<74 and battle.hand.size()==4)
	var skill: Button = battle.ego_btns_box.get_child(1)
	if not _check("Suprema pronta",not skill.disabled):
		return
	pt = skill.get_global_rect().get_center()
	_move_to(pt)
	await _wait(10)
	await _click(pt)
	_move_to(PARK)
	await _wait(20)
	_check("Réquiem em execução", battle.get_campaign_stage().is_suprema_playing())
	await _wait(18)
	await _shot("08_requiem")
	await _wait(270)
	_check("Retorno ao combate",not battle.get_campaign_stage().is_suprema_playing() and int(battle.enemies[0].hp)<63)
	await _shot("09_retorno")
	await _wait(30)
	print("DEMO_END ", Engine.get_process_frames())


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	for arg in args:
		if arg.begins_with("--out="):
			out_dir = arg.trim_prefix("--out=")
	if not args.has("--qa-profile") or not out_dir.is_absolute_path() or DisplayServer.get_name() == "headless":
		printerr("Use renderização gráfica, --qa-profile e --out=<diretório absoluto>.")
		get_tree().quit(2)
		return
	if DirAccess.make_dir_recursive_absolute(out_dir) != OK:
		printerr("Não foi possível criar ", out_dir)
		get_tree().quit(2)
		return
	var test_suffix := "matriz" if args.has("--matrix") else "visual"
	GameState.save_path = "user://d6_" + test_suffix + "_qa.json"
	GameState.settings_path = "user://d6_" + test_suffix + "_settings_qa.json"
	if args.has("--matrix"):
		await _matrix()
	elif args.has("--demo"):
		await _demo()
	else:
		await _opening()
	if not args.has("--first-only") and not args.has("--matrix") and not args.has("--demo"):
		if await _begin(["kaelen", "rinne", "vex"], 1, "combat", 594501):
			_check("Duas criaturas com Vex", battle.enemies.size() == 2 and GameState.selected_squad.has("vex"))
			_validate_layout("Dupla")
			await _shot("06_dupla_vex")
		if await _begin(["rinne", "sera", "vex"], 2, "boss", 594803):
			_check("Chefe do Ato 2", battle.enemies.size() == 1 and battle.enemies[0].name == "Soberano do Eclipse")
			_validate_layout("Chefe")
			await _shot("07_soberano")
	print("QA_VISUAL_D6 CHECKS ", checks, " FAILURES ", failures)
	await AudioManager.drain_for_qa()
	get_tree().quit(0 if failures == 0 else 1)
