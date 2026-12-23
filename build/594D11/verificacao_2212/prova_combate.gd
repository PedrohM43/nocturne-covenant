extends "res://tools/qa_sync594d8.gd"

func _run() -> void:
	if not OS.get_cmdline_user_args().has("--qa-profile"):
		get_tree().quit(2)
		return
	var trio := ["kaelen","sera","vex"]
	for cid in ["kaelen","sera","vex"]:
		if not await _begin(trio,2,"combat",594501):
			continue
		if not _check("Dois alvos",battle.enemies.size()==2):
			continue
		stage = battle.get_campaign_stage()
		for enemy in battle.enemies:
			enemy.hp = 200
			enemy.max_hp = 200
			enemy.action_cd = 9
			enemy.shield = 0
			enemy.tenacity = 8
			enemy.broken = false
		battle.selected_target = 1
		battle.enemies[1].hp = 5
		battle.enemies[1].tenacity = 1
		battle.ego_points = battle._effective_ego_cost(cid)
		var pre := GameState.run_kills
		if not _check("Suprema "+cid,battle.use_ego_skill(cid)):
			continue
		var k := GameState.run_kills - pre
		print("RESULT ",cid," hp1=",battle.enemies[0].hp," hp2=",battle.enemies[1].hp," kills_delta=",k," EP=",battle.ego_points)
		_check("Uma baixa e dois pontos de EP "+cid, k==1 and battle.ego_points==2)
		if cid=="sera":
			continue
		var seen := false
		for frame in 165:
			await _wait(1)
			var actor: Dictionary = stage._heroes[cid]
			if actor.action not in ["execute","flurry"]:
				continue
			var targets: Array = stage._resolve_target_points([0,1])
			var actual: Vector2 = actor.meta.targets[0] if cid=="kaelen" else actor.meta.target_world
			print("AIM ",cid," alvo1=",targets[0]," alvo2=",targets[1]," gesto=",actual)
			_check("Gesto no segundo alvo "+cid,actual.distance_to(targets[1])<actual.distance_to(targets[0]))
			seen = true
			break
		_check("Gesto observado "+cid,seen)
		await _wait(72)
	GameState.reset_campaign()
	GameState.selected_squad.assign(["rinne","sera","vex"])
	GameState.add_pair_bond("rinne","vex",80)
	var infos := GameState.get_squad_synergy_summary()
	GameState.start_new_run()
	for card in GameState.run_deck:
		if card.id==infos.synergy_card:
			print("SYNERGY team=",GameState.selected_squad," pair=",infos.synergy_pair," id=",card.id," owner=",card.owner)
			_check("Ator da sinergia presente",GameState.selected_squad.has(card.owner))
	print("AUDIT CHECKS ",checks," FAILURES ",failures)
	await AudioManager.drain_for_qa()
	get_tree().quit(0 if failures==0 else 1)
