extends "res://tools/qa_blade594d9.gd"
var observe := false
var watch: Variant
var wrist := 0.0
var socket := 0.0
var gap := 0.0
var proof := 0
var measured := 0
var count_grasps := 0
var full_gap := 0.0

func _process(_dt: float) -> void:
	if not observe: return
	var h: Dictionary = stage._heroes.kaelen
	var t: float = h.time
	wrist = maxf(wrist,watch.wrist_error)
	socket = maxf(socket,watch.socket_error)
	if watch._fist.visible:
		count_grasps += 1
		full_gap = maxf(full_gap,watch.gap_error)
	if t>=0.175 and t<=0.80 and h.action in ["attack","execute"]:
		gap = maxf(gap,watch.gap_error)
		proof += int(watch._fist.visible and watch._open.visible and not watch._old_l.visible)
		measured += 1

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	if not args.has("--qa-profile"):
		get_tree().quit(2)
		return
	var profile := "user://lab_k01_"+str(OS.get_process_id())
	GameState.save_path = profile+".json"
	GameState.settings_path = profile+"_settings.json"
	if await _fixture(false):
		await _sequence(["rinne_beacon_guard","kaelen_iron_slash","sera_veil_flame","rinne_calm_breath","kaelen_execution"])
		print("IN 1 ",Engine.get_process_frames())
		watch = stage._hero_rigs.kaelen.longsword
		observe = not args.has("--base-d9")
		await _wait(22)
		await _cut("kaelen_iron_slash")
		await _cut("kaelen_execution")
		if observe:
			print("JOINTS ",proof," / ",measured," wrist ",wrist," socket ",socket," gap ",gap)
			print("TRANSICAO ",count_grasps," quadros com mão fechada, desvio máximo ",full_gap)
			_check("Transição para o pomo",full_gap<3.5)
			_check("Pulsos em ambas as manoplas", wrist<0.1)
			_check("Base da lâmina na guarda",socket<0.1)
			_check("Mão no pomo",gap<1.0)
			_check("Camadas da luva esquerda",proof>40 and proof==measured)
			_check("Recuperação",watch._old_l.visible and not watch._fist.visible)
			observe = false
		print("OUT 1 ",Engine.get_process_frames())
	print("QA_K01 CHECKS ",checks," FAILURES ",failures)
	await AudioManager.drain_for_qa()
	get_tree().quit(0 if failures==0 else 1)
