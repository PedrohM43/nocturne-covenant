extends Node
## QA 5.93.1 (D07) — disparo duplo síncrono de sinais não duplica transação:
## loja (carta/relíquia/presente/expurgo), evento, fogueira, construção,
## potencial, Ato 2, recompensa e epifania.
## Uso: godot --path . --resolution 1280x720 res://tools/qa_transacoes5931.tscn
##      -- --qa-profile --out=<json>

var results: Array = []


func _check(step_name: String, ok: bool, detail: String = "") -> void:
	results.append({"step": step_name, "passed": ok, "detail": detail})
	print(("PASS " if ok else "FAIL ") + step_name + " " + detail)


func _wait(sec: float) -> void:
	var elapsed := 0.0
	while elapsed < sec:
		await get_tree().process_frame
		elapsed += maxf(get_process_delta_time(), 0.001)


func _buttons(root: Node) -> Array:
	return root.find_children("*", "Button", true, false)


func _gift_total() -> int:
	var t := 0
	for k in GameState.gifts.keys():
		t += int(GameState.gifts[k])
	return t


func _ready() -> void:
	call_deferred("_run")


func _run() -> void:
	var out_path := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out_path = a.substr(6)
	seed(593101)
	GameState.reset_campaign()
	GameState.selected_squad = ["kaelen", "rinne", "vex"]
	GameState.memory_ash = 500
	GameState.start_new_run()
	GameState.shards = 500

	# --- Loja ---
	var shop = load("res://scripts/ui/ShopView.gd").new()
	add_child(shop)
	await _wait(0.3)
	var btns := _buttons(shop.content_box)
	var deck0: int = GameState.run_deck.size()
	var shards0: int = GameState.shards
	(btns[0] as Button).pressed.emit()
	(btns[0] as Button).pressed.emit()
	_check("loja_carta_2x", GameState.run_deck.size() == deck0 + 1
		and GameState.shards == shards0 - int(shop.shop_cards[0]["price"]),
		"baralho %d->%d shards %d->%d" % [deck0, GameState.run_deck.size(), shards0, GameState.shards])
	btns = _buttons(shop.content_box)
	var relics0: int = GameState.relics.size()
	shards0 = GameState.shards
	# botoes: 3 cartas, 2 reliquias, expurgar, 2 presentes
	(btns[3] as Button).pressed.emit()
	(btns[3] as Button).pressed.emit()
	_check("loja_reliquia_2x", GameState.relics.size() == relics0 + 1
		and GameState.shards == shards0 - int(shop.shop_relics[0]["price"]),
		"reliquias %d->%d shards %d->%d" % [relics0, GameState.relics.size(), shards0, GameState.shards])
	btns = _buttons(shop.content_box)
	var gifts0 := _gift_total()
	shards0 = GameState.shards
	(btns[6] as Button).pressed.emit()
	(btns[6] as Button).pressed.emit()
	_check("loja_presente_2x", _gift_total() == gifts0 + 1
		and GameState.shards == shards0 - int(shop.shop_gifts[0]["price"]),
		"presentes %d->%d shards %d->%d" % [gifts0, _gift_total(), shards0, GameState.shards])
	# Expurgo: abre modal e dispara a mesma carta 2x.
	btns = _buttons(shop.content_box)
	(btns[5] as Button).pressed.emit()
	await _wait(0.1)
	var grid_btns := _buttons(shop.remove_modal)
	deck0 = GameState.run_deck.size()
	shards0 = GameState.shards
	(grid_btns[1] as Button).pressed.emit()
	(grid_btns[1] as Button).pressed.emit()
	_check("loja_expurgar_2x", GameState.run_deck.size() == deck0 - 1
		and GameState.shards == shards0 - 55,
		"baralho %d->%d shards %d->%d" % [deck0, GameState.run_deck.size(), shards0, GameState.shards])
	shop.queue_free()
	await _wait(0.1)

	# --- Evento (escolha dark_card 2x) ---
	GameState.cli_event_index = 0
	var ev = load("res://scripts/ui/EventView.gd").new()
	add_child(ev)
	await _wait(0.3)
	deck0 = GameState.run_deck.size()
	var ev_btns := _buttons(ev.choices_vb)
	(ev_btns[0] as Button).pressed.emit()
	var stress_after1 := 0
	for cid in GameState.selected_squad:
		stress_after1 += int(GameState.stress.get(String(cid), 0))
	(ev_btns[0] as Button).pressed.emit()
	(ev_btns[2] as Button).pressed.emit()
	var stress_after2 := 0
	for cid in GameState.selected_squad:
		stress_after2 += int(GameState.stress.get(String(cid), 0))
	_check("evento_escolha_2x", GameState.run_deck.size() == deck0 + 1
		and stress_after1 == stress_after2,
		"baralho %d->%d estresse %d->%d" % [deck0, GameState.run_deck.size(), stress_after1, stress_after2])
	ev.queue_free()
	GameState.cli_event_index = -1
	await _wait(0.1)

	# --- Fogueira: cura 2x e calma cruzada nao concede segundo beneficio ---
	for cid in GameState.selected_squad:
		GameState.stress[String(cid)] = 90
	GameState.squad_hp = 40
	var camp = load("res://scripts/ui/CampfireView.gd").new()
	add_child(camp)
	await _wait(0.3)
	var camp_btns := _buttons(camp.main_box)
	(camp_btns[0] as Button).pressed.emit()
	var hp_after1: int = GameState.squad_hp
	(camp_btns[0] as Button).pressed.emit()
	(camp_btns[1] as Button).pressed.emit()
	_check("fogueira_2x_cruzada", GameState.squad_hp == hp_after1 and hp_after1 > 40
		and int(GameState.stress["kaelen"]) == 90,
		"pv 40->%d estresse_kaelen=%d" % [GameState.squad_hp, int(GameState.stress["kaelen"])])
	camp.queue_free()
	await _wait(0.1)

	# --- Construcao/potencial com nivel esperado ---
	var b1: bool = GameState.upgrade_building("memory_forge", 0)
	var b2: bool = GameState.upgrade_building("memory_forge", 0)
	_check("construcao_2x", b1 and not b2 and GameState.get_building_level("memory_forge") == 1,
		"primeira=%s segunda=%s nivel=%d" % [str(b1), str(b2), GameState.get_building_level("memory_forge")])
	var p1: bool = GameState.unlock_next_potential("kaelen", 0)
	var p2: bool = GameState.unlock_next_potential("kaelen", 0)
	_check("potencial_2x", p1 and not p2 and GameState.get_potential_level("kaelen") == 1,
		"primeira=%s segunda=%s nivel=%d" % [str(p1), str(p2), GameState.get_potential_level("kaelen")])

	# --- Ato 2: descer 2x nao cura de novo nem concede o Anel ---
	GameState.squad_hp = int(GameState.squad_max_hp * 0.5)
	GameState.run_pending_act2 = true
	var a1: bool = GameState.advance_to_act_2()
	var hp_act2: int = GameState.squad_hp
	var a2: bool = GameState.advance_to_act_2()
	_check("ato2_2x", a1 and a2 and GameState.current_act == 2
		and GameState.squad_hp == hp_act2
		and GameState.relics.has("eclipse_crown") and not GameState.relics.has("covenant_ring"),
		"pv=%d->%d coroa=%s anel=%s" % [hp_act2, GameState.squad_hp,
		str(GameState.relics.has("eclipse_crown")), str(GameState.relics.has("covenant_ring"))])

	# --- Epifania e recompensa (BattleView real) ---
	GameState.enter_map_node(String(GameState.available_node_ids[0]))
	GameState.cli_force_room = "combat"
	var run_sc = (load("res://scenes/RunScene.tscn") as PackedScene).instantiate()
	run_sc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(run_sc)
	await _wait(0.6)
	var bv = run_sc.content_host.get_child(0)
	var epi_card := CardDB.make_card("kaelen_iron_slash")
	var dmg0: int = int(epi_card["damage"])
	bv._open_epiphany_choice(epi_card)
	bv._open_epiphany_choice(epi_card)
	await _wait(0.1)
	var epi_btns := _buttons(bv.epiphany_modal)
	(epi_btns[0] as Button).pressed.emit()
	(epi_btns[0] as Button).pressed.emit()
	(epi_btns[1] as Button).pressed.emit()
	_check("epifania_2x", int(epi_card["damage"]) == dmg0 + 5,
		"dano %d->%d" % [dmg0, int(epi_card["damage"])])

	bv._open_reward_modal()
	var shards_r1: int = GameState.shards
	var ash_r1: int = GameState.memory_ash
	bv._open_reward_modal()
	_check("recompensa_abrir_2x", GameState.shards == shards_r1 and GameState.memory_ash == ash_r1,
		"shards=%d cinzas=%d" % [GameState.shards, GameState.memory_ash])
	await _wait(0.1)
	var reward_btns := _buttons(bv.reward_modal)
	deck0 = GameState.run_deck.size()
	(reward_btns[0] as Button).pressed.emit()
	(reward_btns[0] as Button).pressed.emit()
	(reward_btns[reward_btns.size() - 1] as Button).pressed.emit()
	_check("recompensa_escolha_2x", GameState.run_deck.size() == deck0 + 1,
		"baralho %d->%d" % [deck0, GameState.run_deck.size()])

	var passed := 0
	for r in results:
		if bool(r["passed"]):
			passed += 1
	var payload := {"all_passed": passed == results.size(), "passed": passed,
		"total": results.size(), "steps": results,
		"orphans": Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)}
	print("QA_TRANSACOES5931 %d/%d ALL=%s" % [passed, results.size(), payload["all_passed"]])
	if out_path != "":
		var f := FileAccess.open(out_path, FileAccess.WRITE)
		if f != null:
			f.store_string(JSON.stringify(payload, "  "))
			f.close()
	await AudioManager.drain_for_qa()
	get_tree().quit(0 if payload["all_passed"] else 1)
