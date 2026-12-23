extends "res://tools/qa_sync594d8.gd"
func _run() -> void:
	if not OS.get_cmdline_user_args().has("--qa-profile"):
		get_tree().quit(2)
		return
	for id in ["rinne_beacon_guard","rinne_contain_strike","rinne_scarlet_counter","kaelen_iron_slash","kaelen_execution","vex_quick_dagger","vex_thousand_fangs"]:
		var card := CardDB.make_card(id)
		var who := String(card.owner)
		var team := ["kaelen","rinne","vex"]
		team.erase(who)
		team.insert(2,who)
		if not await _begin(team,2,"boss",594801):
			continue
		stage=battle.get_campaign_stage()
		GameState.battle_speed=1.0
		GameState.reduced_motion=false
		battle.enemies[0].action_cd=8
		battle.hand.clear()
		battle.hand.append(card)
		battle._refresh_ui()
		battle._update_fanned_cards(1.0)
		await _wait(22)
		_move_to(battle.card_nodes[0].get_global_rect().get_center())
		await _wait(19)
		var actor: Dictionary=stage._heroes[who]
		var rig=stage._hero_rigs[who]
		print("START ",id," ",Engine.get_process_frames())
		if not _check("play "+id,battle.play_card(0)):
			continue
		_move_to(PARK)
		for t in 83:
			await _wait(1)
			var bones: Dictionary = actor.bones
			var chest: Node2D = bones.tronco
			var head: Node2D = bones.cabeca
			var hip: Node2D = bones.quadril
			var p: Vector2 = stage._actors_root.to_local(hip.global_position)
			var vals=[id,t,actor.action,actor.time,rig.last_phase,p.x,p.y,rig.last_dir_foot_world.x,rig.last_dir_foot_world.y,rig.last_esq_foot_world.x,rig.last_esq_foot_world.y,chest.rotation_degrees,head.rotation_degrees,battle._visible_enemy(0).hp,battle.visible_shield()]
			if bones.has("escudo"):
				vals.append(bones.escudo.rotation_degrees)
			print("POSE ",JSON.stringify(vals))
	print("CHECKS ",checks," FAILURES ",failures)
	await AudioManager.drain_for_qa()
	get_tree().quit(0 if failures==0 else 1)
