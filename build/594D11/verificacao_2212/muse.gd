extends "res://tools/qa_blade594d9.gd"

const CASES := {
	"kaelen_iron_slash":"ferro", "kaelen_dark_cleave":"lateral", "kaelen_crimson_sweep":"frontal",
	"kaelen_execution":"costas","kaelen_blood_vow":"brasas", "rinne_ash_bastion":"baluarte",
	"vex_quick_dagger":"salto","kaelen_final_verdict":"brasas", "rinne_immortal_aegis":"baluarte",
	"vex_broken_feint":"salto"
}
var legacy := false

func _exercise(id:String, aimed:int) -> void:
	battle.energy=3
	await _sequence(["rinne_beacon_guard",id,"kaelen_cold_stance","rinne_calm_breath","kaelen_execution"])
	var owner := String(battle.hand[1].owner)
	var h: Dictionary = stage._heroes[owner]
	var m: Sprite2D = h.muse
	battle.selected_target = aimed
	_move_to(battle.card_nodes[1].get_global_rect().get_center())
	await _wait(19)
	var before:int = battle.enemies[aimed].hp
	var shield:int = battle.squad_shield
	var cost:int = battle._plan_card(battle.hand[1],aimed).cost
	print("START ",id," ",Engine.get_process_frames())
	if not _check(id+" jogada",battle.play_card(1)):
		return
	_move_to(PARK)
	var after:int = battle.enemies[aimed].hp
	_check(id+" custo",battle.energy==3-cost)
	_check(id+" efeito",battle.squad_shield>shield if owner=="rinne" else after<before)
	if reduced:
		await _wait(5)
		_check(id+" reduzido",not m.visible and h.pivot.visible and battle._visible_enemy(aimed).hp==after and battle.visible_shield()==battle.squad_shield)
		await _wait(34)
		return
	var cue:Dictionary = battle.card_fly.back().cue
	var cells:Array = []
	var early := false
	var duplicate := false
	var frames := 0
	var shown := false
	var contact := false
	var orig := false
	for j in 105:
		await _wait(1)
		frames += 1
		if m.is_visible_in_tree():
			shown=true
			duplicate=duplicate or h.pivot.is_visible_in_tree()
			if owner=="kaelen":
				var rig=stage._hero_rigs.kaelen
				duplicate=duplicate or rig._blade_tip_glow.is_visible_in_tree() or rig._trail_mesh_node.is_visible_in_tree()
			if cells.is_empty() or cells.back()!=m.cell:
				cells.append(m.cell)
				print("POSE ",id," ",Engine.get_process_frames()-1," ",m.clip," ",m.cell," ",h.shadow.position)
			if not cue.arrived and m.cell>=(11 if id=="kaelen_iron_slash" else 6):
				early=true
		if not cue.arrived:
			early=early or battle._visible_enemy(aimed).hp!=before or battle.visible_shield()!=shield
		elif not contact:
			contact=true
			print("CONTACT ",id," ",Engine.get_process_frames()-1," ",h.time," ",m.clip," ",m.cell," HP ",battle._visible_enemy(aimed).hp)
			_check(id+" contato",absf(h.time-cue.beat)<0.002 and absf(frames-cue.duration*60/speed)<1.02)
			_check(id+" HUD",battle._visible_enemy(aimed).hp==after and battle.visible_shield()==battle.squad_shield)
			if not legacy:
				_check(id+" pose",m.is_visible_in_tree() and m.clip==CASES[id] and m.cell==(11 if id=="kaelen_iron_slash" else 6))
			if owner=="kaelen" and not legacy:
				_check(id+" alvo",h.fx_flags.has("steel_contact") and h.fx_flags.steel_contact.distance_to(h.meta.targets[0])<0.01)
		if contact and h.action=="idle" and h.pivot.is_visible_in_tree() and not m.visible:
			orig=true
			break
	_check(id+" sem antecipacao",contact and not early)
	_check(id+" camada",not duplicate and shown!=legacy)
	_check(id+" repouso",orig and h.shadow.position.distance_to(stage._hero_slot_feet[h.slot])<1.0)
	if not legacy:
		var full := [1,2,3,4,5,6,7,8,10,11,12] if id=="kaelen_iron_slash" else [1,2,3,4,5,6,7,8]
		if id=="kaelen_iron_slash" and h.muse.ferro_count==20:
			full.insert(8,9)
		_check(id+" quadros "+str(cells),cells==full if speed==1.0 else cells.size()>=6 and cells.back()==full.back())
	print("FINISH ",id," ",Engine.get_process_frames()," ",cells)
	await _wait(9)

func _run() -> void:
	var args:=OS.get_cmdline_user_args()
	if not args.has("--qa-profile"):
		get_tree().quit(2)
		return
	get_window().set_flag(Window.FLAG_NO_FOCUS,true)
	legacy=args.has("--sem-muse")
	reduced=args.has("--reduced")
	speed=1.8 if args.has("--fast") else 1.0
	GameState.save_path="user://muse.json"
	GameState.settings_path="user://muse_settings.json"
	if args.has("--slots"):
		for pair in [[["kaelen","rinne","vex"],"kaelen_iron_slash"],[["vex","kaelen","rinne"],"kaelen_iron_slash"],[["rinne","vex","kaelen"],"vex_quick_dagger"]]:
			if await _begin(pair[0],2,"combat",594501):
				stage=battle.get_campaign_stage()
				battle.set_process_input(false)
				GameState.reduced_motion=reduced
				GameState.battle_speed=speed
				await _exercise(pair[1],1)
	var demo:=args.has("--demo")
	var cases: Array = CASES.keys()
	if demo:
		cases=cases.slice(0,7)
	if args.has("--clean"):
		cases=["kaelen_iron_slash"]
	for i in cases.size():
		if i in [0,1,7]:
			var team := [["rinne","sera","kaelen"],["rinne","vex","kaelen"],["kaelen","rinne","vex"]][0 if i==0 else (1 if i==1 else 2)] as Array
			if not await _begin(team,1 if i<7 else 2,"combat" if i==0 else "boss",594503 if i==0 else 594602):
				break
			battle.set_process_input(false)
			GameState.reduced_motion=reduced
			GameState.battle_speed=speed
			stage=battle.get_campaign_stage()
			if args.has("--clean"):
				stage._vfx_layer.hide()
			var e:Dictionary=battle.enemies[0]
			if i!=0:
				e.max_hp=380
				e.hp=380
			await _wait(18)
		await _exercise(cases[i],0)
	print("QA_MUSE CHECKS ",checks," FAILURES ",failures)
	await AudioManager.drain_for_qa()
	get_tree().quit(0 if failures==0 else 1)
