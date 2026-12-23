extends "res://tools/qa_blade594d9.gd"

var recording := false
var guard_high := false
var follow_low := false
var reach_error := INF

func _hide_effects() -> void:
	if recording:
		stage._vfx_layer.hide()
		var rig = stage._hero_rigs.kaelen
		rig._trail_mesh_node.hide()
		rig._blade_tip_glow.hide()

func _process(_dt: float) -> void:
	if not recording:
		return
	var h: Dictionary = stage._heroes.kaelen
	if h.action != "attack":
		return
	var rig = stage._hero_rigs.kaelen
	var b: Dictionary = h.bones
	var root: Node2D = h.rig
	var wrist := root.to_local(b.mao_dir.global_position)
	var head := root.to_local(b.cabeca.global_position)
	var angle := rad_to_deg((rig.last_sword_tip-rig.last_sword_base).angle())
	if h.time > 0.20 and h.time < 0.35 and angle < -115 and wrist.y < head.y - 125 and wrist.x > head.x:
		guard_high = true
	if h.time > 0.54 and h.time < 0.68 and angle > 20 and wrist.y > 750:
		follow_low = true
	if h.fx_flags.has("steel_contact"):
		reach_error = h.fx_flags.steel_contact.distance_to(h.meta.targets[0])
	print("POSE ",JSON.stringify([Engine.get_process_frames(),h.time,wrist.x,wrist.y,head.x,head.y,angle,b.tronco.rotation_degrees,rig.last_hip_pos.x,rig.last_hip_pos.y,rig.longsword.gap_error]))

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	if not args.has("--qa-profile"):
		get_tree().quit(2)
		return
	GameState.save_path="user://ferro.json"
	GameState.settings_path="user://ferro_settings.json"
	if args.has("--clean"):
		get_window().set_flag(Window.FLAG_NO_FOCUS, true)
		RenderingServer.frame_pre_draw.connect(_hide_effects)
	var cases := [[["rinne","sera","kaelen"],1,"combat",594503,0]]
	if args.has("--slots"):
		cases.append_array([[["kaelen","vex","sera"],1,"boss",594602,0],[["sera","kaelen","vex"],2,"boss",594801,0],[["rinne","vex","kaelen"],2,"elite",594701,1]])
	for item in cases:
		if await _begin(item[0],item[1],item[2],item[3]):
			stage=battle.get_campaign_stage()
			if args.has("--clean"):
				# A repetição recebe a jogada de _cut, sem atalhos do teclado.
				battle.set_process_input(false)
			GameState.reduced_motion=false
			GameState.battle_speed=1.8 if args.has("--fast") else 1.0
			await _sequence(["rinne_beacon_guard","kaelen_iron_slash","sera_veil_flame","rinne_calm_breath","kaelen_execution"])
			await _wait(18)
			recording=true
			guard_high=false
			follow_low=false
			reach_error=INF
			print("ROOM ",item)
			await _cut("kaelen_iron_slash",item[4])
			recording=false
			_check("Guarda alta com punho à frente da cabeça",guard_high)
			_check("Freio abaixo da linha de contato",follow_low)
			_check("Fio sobre a âncora do alvo",reach_error < 0.01)
	print("QA_FERRO CHECKS ",checks," FAILURES ",failures)
	await AudioManager.drain_for_qa()
	get_tree().quit(0 if failures==0 else 1)
