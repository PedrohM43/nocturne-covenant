extends "res://tools/qa_blade594d9.gd"
func _run() -> void:
	var args := OS.get_cmdline_user_args()
	if not args.has("--qa-profile"):
		get_tree().quit(2)
		return
	GameState.save_path="user://encadear.json"
	GameState.settings_path="user://opcoes_encadear.json"
	if not await _begin(["rinne","vex","kaelen"],1,"boss",594602):
		get_tree().quit(1)
		return
	battle.set_process_input(false)
	GameState.reduced_motion=false
	GameState.battle_speed=1.8 if args.has("--fast") else 1.0
	stage=battle.get_campaign_stage()
	for pair in [["kaelen_iron_slash","kaelen_dark_cleave"],["vex_quick_dagger","vex_broken_feint"]]:
		battle.energy=5
		await _sequence([pair[0],pair[1],"rinne_beacon_guard","rinne_calm_breath","kaelen_execution"])
		var h:Dictionary = stage._heroes[battle.hand[0].owner]
		_check("carta 1",battle.play_card(0))
		var first:Dictionary=battle.card_fly.back().cue
		await _wait(5)
		_check("carta 2",battle.play_card(0))
		var second:Dictionary=battle.card_fly.back().cue
		var old_x:=0.0
		var old_y:=0.0
		var dx:=INF
		var dy:=INF
		for i in 135:
			await _wait(1)
			if h.meta.get("card_id","")==pair[0]:
				old_x=h.shadow.position.x
				old_y=h.muse.lift
			elif h.meta.get("card_id","")==pair[1] and dx==INF:
				dx=absf(h.shadow.position.x-old_x)
				dy=absf(h.muse.lift-old_y)
			if second.arrived and h.action=="idle":
				break
		print("CHAIN ",pair," x ",dx," height ",dy)
		_check("apoio preservado na segunda carta",dx<1.0 and dy<8.0)
		_check("duas chegadas",first.arrived and second.arrived)
		_check("retorno",h.action=="idle" and h.pivot.is_visible_in_tree() and not h.muse.visible)
		await _wait(10)
	print("QA_CHAIN CHECKS ",checks," FAILURES ",failures)
	await AudioManager.drain_for_qa()
	get_tree().quit(0 if failures==0 else 1)
