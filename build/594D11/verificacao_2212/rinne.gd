extends "res://tools/qa_sync594d8.gd"

var sheet: CanvasLayer
var copies := {}
var actor: Dictionary
var cloth_copy: Polygon2D

func _preview() -> void:
	if actor.is_empty() or not is_instance_valid(actor.root):
		return
	var space: Node2D = actor.space
	var view := Transform2D(0.0,Vector2(478,642)) * Transform2D(0.0,Vector2.ONE*1.35,0.0,-1.35*stage.RINNE_STAGE_FEET) * space.global_transform.affine_inverse()
	var cloth: Polygon2D = stage._hero_rigs.rinne.costume._cape
	cloth_copy.transform = view * cloth.global_transform
	cloth_copy.polygon = cloth.polygon
	cloth_copy.modulate = actor.root.modulate
	for key in copies:
		var part: Sprite2D = key
		var sp: Sprite2D = copies[key]
		sp.transform = view * part.global_transform
		sp.visible = part.visible
		sp.z_index = part.z_index
		sp.modulate = actor.root.modulate

func _set_preview() -> void:
	copies.clear()
	if sheet:
		sheet.queue_free()
	sheet = CanvasLayer.new()
	sheet.layer = 120
	add_child(sheet)
	var bg := ColorRect.new()
	bg.color = Color("353848")
	bg.size = Vector2(1920,1080)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sheet.add_child(bg)
	cloth_copy = stage._hero_rigs.rinne.costume._cape.duplicate()
	cloth_copy.material = null
	sheet.add_child(cloth_copy)
	for key in actor.rig.find_children("*","Sprite2D",true,false):
		var src: Sprite2D = key
		var sp := Sprite2D.new()
		sp.texture = src.texture
		sp.centered = src.centered
		sp.offset = src.offset
		sheet.add_child(sp)
		copies[key] = sp

func _point(key: String, off := Vector2.ZERO) -> Vector2:
	return (actor.space as Node2D).to_local(actor.bones[key].to_global(off))

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	if not args.has("--qa-profile"):
		get_tree().quit(2)
		return
	GameState.save_path="user://rinne_test.json"
	GameState.settings_path="user://rinne_settings.json"
	if DisplayServer.get_name()!="headless":
		get_window().set_flag(Window.FLAG_NO_FOCUS,true)
	if args.has("--clean"):
		RenderingServer.frame_pre_draw.connect(_preview)
	for id in ["rinne_beacon_guard","rinne_contain_strike","rinne_scarlet_counter"]:
		actor = {}
		var team := ["kaelen","vex","rinne"]
		if args.has("--first"):
			team = ["rinne","sera","kaelen"]
		if args.has("--middle"):
			team = ["kaelen","rinne","vex"]
		if not await _begin(team,2,"boss",594801):
			continue
		stage=battle.get_campaign_stage()
		battle.set_process_input(false)
		GameState.battle_speed=1.8 if args.has("--fast") else 1.0
		GameState.reduced_motion=args.has("--reduced")
		battle.enemies[0].action_cd=8
		battle.hand.clear()
		battle.hand.append(CardDB.make_card(id))
		battle._refresh_ui()
		battle._update_fanned_cards(1.0)
		actor=stage._heroes.rinne
		if args.has("--clean"):
			_set_preview()
		await _wait(22)
		_move_to(battle.card_nodes[0].get_global_rect().get_center())
		await _wait(19)
		var rig=stage._hero_rigs.rinne
		var hp0: int = battle._visible_enemy(0).hp
		var sh0: int = battle.visible_shield()
		var pa: int = battle.energy
		var plan: Dictionary = battle._plan_card(battle.hand[0],0)
		print("START ",id," ",Engine.get_process_frames())
		if not _check("play "+id,battle.play_card(0)):
			continue
		_check("PA "+id,battle.energy==pa-int(plan.cost))
		_check("shield "+id,battle.squad_shield==sh0+int(plan.shield))
		_check("damage "+id, (battle.enemies[0].hp<hp0)==(id!="rinne_beacon_guard"))
		_move_to(PARK)
		var contact := false
		var changed := false
		var worst_foot := 0.0
		var grip_error := 0.0
		var tip_error := 0.0
		var elbow_error := 0.0
		var rear_rest: Vector2 = rig.DEFAULT_GROUND + rig.DIR_SOLE_REST * rig.STAGE_SCALE
		var front_rest: Vector2 = rig.DEFAULT_GROUND + rig.ESQ_SOLE_REST * rig.STAGE_SCALE
		var cue: Dictionary = {} if GameState.reduced_motion else battle.card_fly.back().cue
		for t in 88:
			await _wait(1)
			var b: Dictionary = actor.bones
			var sprites: Dictionary = rig.costume._sprites
			var hand: Sprite2D = sprites.mao_esq
			var blade: Sprite2D = sprites.espada
			var palm := hand.to_global(hand.offset + Vector2(742,896) - hand.texture.region.position)
			var shaft := blade.to_global(blade.offset + Vector2(1064,149) - blade.texture.region.position)
			grip_error = maxf(grip_error, palm.distance_to(shaft))
			var tip := blade.to_global(blade.offset + Vector2(1068,1220) - blade.texture.region.position)
			tip_error = maxf(tip_error, tip.distance_to(b.espada.to_global(Vector2(252,491))))
			for side in ["dir","esq"]:
				var sleeve: Sprite2D = sprites["braco_"+side]
				var elbow := sleeve.to_global(sleeve.offset + Vector2(681,522) - sleeve.texture.region.position)
				elbow_error = maxf(elbow_error, elbow.distance_to(b["antebraco_"+side].global_position))
			var damage: int = hp0-battle._visible_enemy(0).hp
			var shield: int = battle.visible_shield()-sh0
			var arrived: bool = cue.is_empty() or cue.arrived
			if not contact and arrived:
				contact = true
				print("CONTACT ",id," ",t," ",actor.time," ",rig.last_phase," hp=",damage," sh=",shield," ",_point("escudo")," ",_point("mao_esq"))
				_check("beat "+id,cue.is_empty() or absf(actor.time-0.38)<0.001)
				_check("same frame "+id,not changed and battle.visible_shield()==battle.squad_shield and battle._visible_enemy(0).hp==battle.enemies[0].hp)
				if not GameState.reduced_motion:
					_check("card "+id,cue.get("rinne_card","")==id)
					_check("phase "+id,rig.last_phase=={"rinne_beacon_guard":"guard_hold","rinne_contain_strike":"bash_drive","rinne_scarlet_counter":"counter_cut"}[id])
					var point: Vector2 = _point("espada",Vector2(252,491)) if id=="rinne_scarlet_counter" else _point("escudo",rig.ESCUDO_FRONT_FACE_LOCAL)
					var actual: Vector2 = actor.fx_flags.get("rinne_contact",Vector2.INF)
					_check("anchor "+id, actual.distance_to(actor.space.transform * point) < 0.01)
					_check("layer "+id,actor.space.z_index>0)
				else:
					_check("reduced "+id,actor.action!="guard" and stage._strokes.strokes.is_empty())
			if actor.action=="guard":
				var p: Dictionary = rig.CardMotion.pose(id, actor.time)
				worst_foot = maxf(worst_foot, rear_rest.distance_to(_point("bota_dir",rig.DIR_ANKLE_TO_SOLE)))
				worst_foot = maxf(worst_foot, (front_rest + p.step * rig.STAGE_SCALE).distance_to(_point("bota_esq",rig.ESQ_ANKLE_TO_SOLE)))
			changed = changed or shield>0 or damage>0
			var vals=[id,t,actor.action,actor.time,rig.last_phase,b.tronco.rotation_degrees,damage,shield]
			for pos in [_point("quadril"),_point("cabeca"),_point("escudo"),_point("mao_esq"),_point("bota_dir",rig.DIR_ANKLE_TO_SOLE),_point("bota_esq",rig.ESQ_ANKLE_TO_SOLE)]:
				vals.append_array([pos.x,pos.y])
			print("POSE ",JSON.stringify(vals))
		_check("contact "+id,contact)
		_check("idle "+id,actor.action=="idle")
		_check("layer restored "+id,actor.space.z_index==0)
		print("JOINTS ",id," hand=",grip_error," tip=",tip_error," elbows=",elbow_error)
		_check("palm "+id,grip_error<0.01)
		_check("tip "+id,tip_error<0.01)
		_check("elbows "+id,elbow_error<0.01)
		if not GameState.reduced_motion:
			print("BOOT ",id," ",worst_foot)
			_check("boot "+id,worst_foot<1.0)
	print("QA_RINNE CHECKS ",checks," FAILURES ",failures)
	await AudioManager.drain_for_qa()
	get_tree().quit(0 if failures==0 else 1)
