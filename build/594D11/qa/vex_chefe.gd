extends "res://tools/qa_blade594d9.gd"

func _run() -> void:
	if not OS.get_cmdline_user_args().has("--qa-profile"):
		get_tree().quit(2)
		return
	var profile := "user://reach9_"+str(OS.get_process_id())
	GameState.save_path = profile+".json"
	GameState.settings_path = profile+"_settings.json"
	GameState.battle_speed = 1.0
	GameState.reduced_motion = false
	for item in [
		[["sera","kaelen","vex"],2,"boss",594801,0]]:
		if not await _begin(item[0],item[1],item[2],item[3]):
			continue
		stage = battle.get_campaign_stage()
		await _sequence(["vex_quick_dagger","kaelen_execution","vex_zero_edge","kaelen_iron_slash","vex_thousand_fangs"])
		print("ROOM ",item[2]," ",item[0]," ",battle.enemies[item[4]].name)
		await _cut("kaelen_execution",item[4])
		await _cut("vex_thousand_fangs",item[4])
	print("QA_VEX_D11 CHECKS ",checks," FAILURES ",failures)
	await AudioManager.drain_for_qa()
	get_tree().quit(0 if failures==0 else 1)
