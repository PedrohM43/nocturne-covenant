extends Node
## Grava o mesmo roteiro visual nas duas versões, sem HUD ou lógica de partida.
const Stage := preload("res://scripts/d1/CampaignStage.gd")
var stage: Node2D
var errors := 0
var folder := ""

func _ready() -> void:
	call_deferred("_record")

func check(label: String, valid: bool) -> void:
	print("PASS " if valid else "FAIL ", label)
	if not valid:
		errors += 1

func _wait(frames: int) -> void:
	for i in frames:
		await get_tree().process_frame

func _snap(label: String) -> void:
	if DisplayServer.get_name()=="headless" or folder.is_empty():
		return
	await RenderingServer.frame_post_draw
	var shot := get_viewport().get_texture().get_image()
	check(label, shot.save_png(folder.path_join(label+".png"))==OK)

func _record() -> void:
	var args := OS.get_cmdline_user_args()
	if not args.has("--qa-profile"):
		get_tree().quit(2)
		return
	for arg in args:
		if arg.begins_with("--out="):
			folder = arg.trim_prefix("--out=")
	if folder.is_absolute_path():
		DirAccess.make_dir_recursive_absolute(folder)
	else:
		folder = ""
	GameState.battle_speed = 1.0
	GameState.reduced_motion = args.has("--reduced")
	seed(594707)
	stage = Stage.new()
	add_child(stage)
	stage.set_viewport_size(Vector2(1920,1080))
	stage.position.y=49
	for section in [1,2]:
		var team := ["rinne","sera","kaelen"] if section==1 else ["vex","kaelen","rinne"]
		stage.setup_encounter(section,"combat",team,[])
		await _wait(4)
		var state: Dictionary = stage.get_debug_state()
		check("Elenco %d" % section, state.heroes.size()==3 and state.squad_ids==team)
		check("Preferência de movimento", state.reduced_motion==args.has("--reduced"))
		print("IN ",section," ",Engine.get_process_frames())
		await _wait(28)
		await _snap("ato%d_repouso" % section)
		await _wait(80)
		var hero := "sera" if section==1 else "vex"
		stage.set_hero_focus(hero)
		await _wait(46)
		check("Foco "+hero,stage.get_debug_state().focused_hero==hero)
		await _snap("ato%d_foco" % section)
		await _wait(18)
		stage.play_card_action(hero,CardDB.card_def("sera_veil_flame" if section==1 else "vex_quick_dagger"),[0])
		stage.set_hero_focus("")
		await _wait(15)
		await _snap("ato%d_ataque" % section)
		await _wait(100)
		var partner := "rinne" if section==1 else "kaelen"
		stage.set_hero_focus(partner)
		await _wait(23)
		stage.play_card_action(partner,CardDB.card_def("rinne_beacon_guard" if section==1 else "kaelen_iron_slash"),[0])
		stage.set_hero_focus("")
		await _wait(17)
		check("Gesto "+partner,stage.get_debug_state().heroes[partner].action!="idle")
		await _snap("ato%d_acao" % section)
		await _wait(78)
		stage.trigger_enemy_action(-1,"attack",hero,false,true)
		await _wait(12)
		await _snap("ato%d_impacto" % section)
		await _wait(68)
		for cid in team:
			check("Retorno "+cid,stage.get_debug_state().heroes[cid].action=="idle")
		print("OUT ",section," ",Engine.get_process_frames())
	print("HEROES_D7 FAILURES ",errors)
	await AudioManager.drain_for_qa()
	get_tree().quit(0 if errors==0 else 1)
