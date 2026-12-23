extends "res://build/594D11/verificacao_2212/apoio_muse.gd"

func _process(dt: float) -> void:
	super._process(dt)
	if watching.is_empty() or not is_instance_valid(stage):
		return
	var h: Dictionary = stage._heroes.kaelen
	var m = h.muse
	if not m.visible or m.clip != "ferro":
		return
	var xf: Transform2D = stage._actors_root.global_transform.affine_inverse() * m.global_transform
	var camera: Dictionary = stage._camera.get_debug_state()
	print("TRACK ",JSON.stringify([Engine.get_process_frames(),h.time,m.cell,xf.x.x,xf.x.y,xf.origin.x,xf.origin.y,m.ground.x,m.ground.y-m.lift,camera.shake.x,camera.shake.y]))

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	if not args.has("--qa-profile"):
		get_tree().quit(2)
		return
	get_window().set_flag(Window.FLAG_NO_FOCUS,true)
	GameState.save_path = "user://muse.json"
	GameState.settings_path = "user://muse_settings.json"
	speed = 1.8 if args.has("--fast") else 1.0
	if await _begin(["rinne","sera","kaelen"],1,"combat",594503):
		battle.set_process_input(false)
		GameState.reduced_motion = false
		GameState.battle_speed = speed
		stage = battle.get_campaign_stage()
		await _wait(18)
		await _exercise("kaelen_iron_slash",0)
		await _wait(15)
	print("QA_FERRO CHECKS ",checks," FAILURES ",failures)
	await AudioManager.drain_for_qa()
	get_tree().quit(0 if failures==0 else 1)
