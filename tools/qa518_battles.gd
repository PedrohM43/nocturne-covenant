extends SceneTree
# 5.15: 12 batalhas (10 normais + derrota + prolongada) efetivamente completas (Epifanias resolvidas,
# battle_over=true), seeds/esquadroes variados, sem forcar vitoria.
func _initialize() -> void:
	call_deferred("_run")

func _wait(n: int) -> void:
	for _i in range(n):
		await process_frame

func _first_button(c: Node) -> Button:
	for ch in c.get_children():
		if ch is Button:
			return ch
		var b := _first_button(ch)
		if b != null:
			return b
	return null

func _run() -> void:
	var gs := root.get_node("GameState")
	var am := root.get_node("AudioManager")
	am.set("muted", true)
	var squads := [["rinne","kaelen","sera"],["vex","kaelen","sera"],["rinne","vex","sera"],
		["kaelen","rinne","vex"],["sera","vex","rinne"],["rinne","sera","kaelen"],
		["vex","rinne","kaelen"],["kaelen","sera","vex"],["sera","kaelen","rinne"],["vex","sera","kaelen"]]
	var results: Array = []
	for bi in range(40):
		gs.reset_campaign()
		seed(51800 + bi * 149)
		gs.selected_squad = squads[bi % squads.size()]
		gs.start_new_run()
		var bv_script := load("res://scripts/ui/BattleView.gd") as GDScript
		var bv: Control = bv_script.new()
		bv.set("room_type", "combat")
		bv.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		gs.battle_speed = 3.0 if bi % 5 != 4 else 1.8
		gs.reduced_motion = (bi == 38)  # movimento reduzido
		if bi == 39:
			gs.battle_speed = 3.0  # acelerado
		root.add_child(bv)
		await _wait(30)
		if bi == 36:
			# Cenario de derrota real: PV baixo, sem jogar cartas de dano.
			gs.squad_hp = 4
		if bi == 37:
			# Combate prolongado: inimigos resistentes (estado de teste).
			for e518 in bv.get("enemies"):
				e518["hp"] = int(e518["hp"]) * 6
				e518["max_hp"] = int(e518["max_hp"]) * 6
		var cards_used := 0
		var supremas := 0
		var epiphanies := 0
		var guard := 0
		while not bool(bv.get("battle_over")) and guard < 4000:
			guard += 1
			await _wait(6)
			if bool(bv.get("battle_over")):
				break
			var epi: Control = bv.get("epiphany_modal")
			if epi != null and epi.visible:
				var btn := _first_button(epi)
				if btn != null:
					btn.emit_signal("pressed")
					epiphanies += 1
					await _wait(10)
					continue
			if bi == 0 and guard % 60 == 30 and not (bv.get("hand") as Array).is_empty():
				bv.call("_open_inspection", 0)
				await _wait(20)
				var iv518: Control = bv.get("_inspect_view")
				if iv518 != null:
					iv518.call("close_view")
				await _wait(20)
			if bv.call("_ui_locked"):
				continue
			# Suprema quando disponivel (custo real verificado pelo jogo).
			var ego_used := false
			if bi != 36 and int(bv.get("ego_points")) >= 5:
				for cid in squads[bi % squads.size()]:
					if bv.call("use_ego_skill", cid):
						supremas += 1
						ego_used = true
						break
			if ego_used:
				await _wait(20)
				continue
			var hand: Array = bv.get("hand")
			var energy: int = bv.get("energy")
			var played := false
			# Prefere maior dano jogavel; senao qualquer carta jogavel.
			var best := -1
			var best_dmg := -1
			for i in range(hand.size()):
				var c: Dictionary = hand[i]
				if int(bv.call("_effective_card_cost", c)) <= energy and int(c.get("damage", 0)) > best_dmg:
					best_dmg = int(c.get("damage", 0))
					best = i
			if bi == 36:
				best = -1
			if best >= 0 and bv.call("play_card", best):
				cards_used += 1
				played = true
			if not played:
				bv.call("end_turn")
				await _wait(30)
			else:
				await _wait(14)
		await _wait(90)
		var rec := {"battle": bi + 1, "seed": 51800 + bi * 149, "squad": squads[bi % squads.size()],
			"turns": int(bv.get("turn")), "cards_used": cards_used, "supremas": supremas,
			"epiphanies": epiphanies, "battle_over": bool(bv.get("battle_over")),
			"victory": bool(bv.get("battle_over")) and int(gs.get("squad_hp")) > 0,
			"squad_hp": int(gs.get("squad_hp")),
			"enemies_hp": (bv.get("enemies") as Array).map(func(e): return int(e.get("hp", 0))),
			"orphans": int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)),
			"static_mb": Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0,
			"tex_mb": Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED) / 1048576.0,
			"guard": guard, "forced": bi >= 36, "reduced_motion": bi == 38}
		results.append(rec)
		print("QA518BATTLE ", JSON.stringify(rec))
		bv.queue_free()
		await _wait(10)
	var out := OS.get_environment("APPDATA") + "/qa518_battles.json"
	var f := FileAccess.open(out, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(results, "\t"))
		f.close()
	var complete := results.filter(func(r): return bool(r["battle_over"])).size()
	print("QA518BATTLES complete=", complete, "/40 victories=", results.filter(func(r): return bool(r["victory"])).size())
	await am.drain_for_qa()
	quit(0 if complete == 40 else 1)
