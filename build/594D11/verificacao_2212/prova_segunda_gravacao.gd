extends Node
const EVENT = preload("res://scripts/ui/EventView.gd")
func _ready() -> void:
	call_deferred("_test")

func _test() -> void:
	var args := OS.get_cmdline_user_args()
	if not args.has("--qa-profile") or not OS.get_user_data_dir().replace("\\","/").contains("/perfis/"):
		get_tree().quit(2)
		return
	var gs = GameState
	if args.has("--read"):
		print("READ resume=",gs.has_resume()," pending=",gs.run_resume.get("pending_act2",false)," ash=",gs.memory_ash," issue=",gs.save_issue)
		get_tree().quit()
		return
	if args.has("--resume"):
		if not gs.resume_run():
			print("ERROR resume failed ",gs.save_issue)
			get_tree().quit(2)
			return
	else:
		seed(590014)
		gs.reset_campaign()
		gs.memory_ash = 50
		gs.save_game(true)
		gs.start_new_run()
		if args.has("--boss"):
			for row in gs.map_floors:
				var path := str(gs.available_node_ids[0])
				if not gs.enter_map_node(path) or not gs.complete_current_node():
					print("ERROR boss path ",path)
					get_tree().quit(3)
					return
			print("INTERMEDIATE type=",gs.get_node_by_id(gs.current_node_id).type," floor=",gs.current_floor," valid=",not gs._normalize_run_dict(gs._serialize_run()).is_empty())
			gs.run_pending_act2 = true
			gs.debug_fail_save_mode="tmp"
			print("COMMIT ",gs.save_checkpoint()," valid=",not gs._normalize_run_dict(gs._serialize_run()).is_empty())
			get_tree().quit()
			return
		var room: String = gs.available_node_ids[0]
		gs.get_node_by_id(room)["type"] = "event"
		if not gs.enter_map_node(room):
			get_tree().quit(2)
			return
	print("BEFORE in_room=",gs._in_room()," snapshot=",not gs._room_entry_city.is_empty()," ash=",gs.memory_ash," floor=",gs.current_floor)
	if args.has("--save-only"):
		get_tree().quit()
		return
	for i in EVENT.EVENTS.size():
		if "Cisterna" in EVENT.EVENTS[i].title:
			gs.cli_event_index=i
			break
	var event=EVENT.new()
	add_child(event)
	event._resolve("ash_stress")
	print("PICK ",event.ev_data.title," ash=",gs.memory_ash)
	gs.abandon_unfinished_room()
	var ok: bool = gs.finish_run(false,true)
	print("RETREAT saved=",ok," ash=",gs.memory_ash," cycle=",gs.cycle," expect=50")
	await AudioManager.drain_for_qa()
	get_tree().quit(0 if ok and gs.memory_ash==50 else 1)
