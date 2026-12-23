extends "res://tools/qa_sync594d8.gd"

func _sequence(ids: Array) -> void:
	battle.hand.clear()
	for id in ids:
		battle.hand.append(CardDB.make_card(id))
	for e in battle.enemies:
		e.action_cd = 7
	battle._refresh_ui()
	battle._update_fanned_cards(1.0)
	await _wait(24)

func _cut(id: String, aimed: int = 0) -> void:
	var idx: int = battle.hand.find_custom(func(c): return c.id==id)
	if not _check("Presente "+id,idx>=0):
		return
	var owner := String(battle.hand[idx].owner)
	var actor: Dictionary = stage._heroes[owner]
	var rig = stage._hero_rigs[owner]
	battle.selected_target = aimed
	_move_to(battle.card_nodes[idx].get_global_rect().get_center())
	await _wait(19)
	var visible_hp: int = battle.enemies[aimed].hp
	var plan: Dictionary = battle._plan_card(battle.hand[idx],aimed)
	var expected: int = plan.targets[0].hits.size()
	var count := 0
	var max_gap := 0.0
	var in_front := true
	var layer: Node2D = actor.space if owner=="kaelen" else actor.root
	var peak := 0.0
	var grip := 0.0
	var low := INF
	var high := 0.0
	var edge_margin := INF
	var reach := INF
	var length_min := INF
	var length_max := 0.0
	print("START ",id," ",Engine.get_process_frames())
	if not _check("Jogada "+id,battle.play_card(idx)):
		return
	_move_to(PARK)
	for i in range(100):
		await _wait(1)
		var seen: int = battle._visible_enemy(aimed).hp
		var t: float = actor.time
		if seen != visible_hp:
			in_front = in_front and layer.z_index>0
			count += 1
			visible_hp = seen
			if owner=="vex":
				var hand := "esq" if count==2 else "dir"
				var tip: Vector2 = rig.last_dagger_esq_tip if count==2 else rig.last_dagger_dir_tip
				max_gap = maxf(max_gap,tip.distance_to(actor.meta.targets[0]))
				print("DAGGER ",hand," ",tip.round()," target ",actor.meta.targets[0].round()," distance ",tip.distance_to(actor.meta.targets[0]))
			print("CONTACT ",id," ",Engine.get_process_frames()," ",t, " ",seen)
		if owner=="kaelen" and actor.action in ["attack","execute"]:
			var tip: Vector2 = actor.space.transform * rig.last_sword_tip
			var base: Vector2 = actor.space.transform * rig.last_sword_base
			# O limite superior pertence à tela. Distância, altura sobre o
			# chão e comprimento pertencem ao palco, antes da câmera.
			var view_tip: Vector2 = stage._camera.world_to_screen(stage._actors_root.transform * tip)
			low = minf(low,view_tip.y)
			edge_margin = minf(edge_margin,minf(view_tip.x,1920.0-view_tip.x))
			high = maxf(high,tip.y)
			if t>0.18 and t<0.8:
				grip = maxf(grip,float(rig.longsword.grip_error))
				length_min = minf(length_min,tip.distance_to(base))
				length_max = maxf(length_max,tip.distance_to(base))
			if actor.fx_flags.has("steel_contact"):
				reach = actor.meta.targets[0].distance_to(actor.fx_flags.steel_contact)
			if i%3==0:
				print("STEEL ",Engine.get_process_frames()," ",snappedf(t,0.001)," ",tip.round()," ",snappedf(float(rig.longsword.grip_error),0.1))
		elif actor.action=="flurry":
			peak = maxf(peak,float(actor.meta.cuts))
	if owner=="kaelen":
		print("FINISH ",id," ",Engine.get_process_frames()," grip ",grip," y ",low,"..",high," reach ",reach," blade ",length_min,"..",length_max)
	else:
		print("FINISH ",id," ",Engine.get_process_frames()," gap ",max_gap)
		_check(id+" adaga ativa",max_gap<65)
	_check(id+" plano de ataque",in_front and layer.z_index==0)
	if visible_hp>0:
		var full := 3 if id=="vex_thousand_fangs" else (2 if id=="vex_zero_edge" else 1)
		_check(id+" sequência integral",expected==full)
	_check(id+" acertos",count==expected)
	_check(id+" repouso",actor.action=="idle")
	if owner=="kaelen":
		_check(id+" duas mãos",grip<3)
		_check(id+" fio rígido",length_max-length_min<1.0)
		_check(id+" alcance",reach<125)
		_check(id+" limites",edge_margin>10 and low>78 and high<stage._hero_slot_feet[int(actor.slot)].y)
	elif expected>1:
		_check(id+" ritmo",int(peak)==expected)

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	if not args.has("--qa-profile"):
		get_tree().quit(2)
		return
	var profile := "user://blade9_"+str(OS.get_process_id())
	GameState.save_path = profile+".json"
	GameState.settings_path = profile+"_settings.json"
	if await _fixture(false):
		await _sequence(["rinne_beacon_guard","kaelen_iron_slash","sera_veil_flame","rinne_calm_breath","kaelen_execution"])
		print("IN 1 ",Engine.get_process_frames())
		await _wait(22)
		await _cut("kaelen_iron_slash")
		await _cut("kaelen_execution")
		print("OUT 1 ",Engine.get_process_frames())
	if await _fixture(true):
		await _sequence(["vex_quick_dagger","kaelen_iron_slash","vex_zero_edge","rinne_beacon_guard","vex_thousand_fangs"])
		print("IN 2 ",Engine.get_process_frames())
		await _wait(15)
		await _cut("kaelen_iron_slash",1)
		await _cut("vex_quick_dagger",0)
		await _cut("vex_zero_edge",0)
		await _cut("vex_thousand_fangs",1)
		print("OUT 2 ",Engine.get_process_frames())
	print("QA_BLADE_D9 CHECKS ",checks," FAILURES ",failures)
	await AudioManager.drain_for_qa()
	get_tree().quit(0 if failures==0 else 1)
