extends "res://build/594D11/verificacao_2212/apoio_muse.gd"
var drawings := []
var guards := 0

func _isolate_input(node: Node) -> void:
	if node.has_method("get_campaign_stage"):
		node.set_process_input(false)

func _process(dt: float) -> void:
	super._process(dt)
	if watching.is_empty() or not is_instance_valid(stage):
		return
	var h: Dictionary = stage._heroes[watching.get_slice("_",0)]
	var m = h.muse
	if not m.visible or m.clip.is_empty():
		return
	var xf: Transform2D = stage._actors_root.global_transform.affine_inverse() * m.global_transform
	var source: String = m.texture.resource_path.get_file().get_basename()
	if drawings.is_empty() or drawings.back()!=source:
		drawings.append(source)
	var guard = m.get_node_or_null("BastionShield")
	if is_instance_valid(guard) and guard.is_visible_in_tree():
		guards += 1
		var pos: Vector2 = xf * guard.position - m.ground
		print("GUARD ",JSON.stringify([h.time,pos.x,pos.y,guard.rotation_degrees,guard.modulate.a]))
	print("TRACK ",JSON.stringify([Engine.get_process_frames(),h.time,m.cell,xf.x.x,xf.x.y,xf.origin.x,xf.origin.y,m.ground.x,m.ground.y-m.lift,source,m.ferro_count,m.lift,m.travel,m.region_rect.position.x,m.region_rect.position.y]))

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	if not args.has("--qa-profile"):
		get_tree().quit(2)
		return
	get_window().set_flag(Window.FLAG_NO_FOCUS,true)
	get_tree().node_added.connect(_isolate_input)
	GameState.save_path = "user://trio.json"
	GameState.settings_path = "user://opcoes.json"
	speed = 1.8 if args.has("--fast") else 1.0
	var ids := ["kaelen_iron_slash","rinne_ash_bastion","vex_quick_dagger"]
	for id in ids:
		var group := ["rinne","sera","kaelen"] if id==ids[0] else ["rinne","vex","kaelen"]
		if not await _begin(group,1,"combat",594503):
			break
		battle.set_process_input(false)
		GameState.reduced_motion = false
		GameState.battle_speed = speed
		stage = battle.get_campaign_stage()
		if args.has("--clean"):
			stage._camera.reset()
			stage._camera.set_process(false)
			stage._vfx_layer.hide()
		await _wait(18)
		drawings.clear()
		guards = 0
		await _exercise(id,0)
		print("DRAWINGS ",id," ",drawings.size()," ",drawings)
		if speed==1.0:
			var expected := 8
			if id == ids[0]:
				expected = 11 if args.has("--ferro-v2") else (19 if args.has("--ferro-19") else 20)
			_check(id+" contagem de desenhos",drawings.size()==expected)
		if id==ids[1]:
			_check(id+" escudo ativo",guards>=4)
		if args.has("--clean"):
			_check(id+" câmera fixa",not stage._camera.is_processing() and not stage._vfx_layer.visible)
		if args.has("--ferro-only"):
			break
		await _wait(10)
	print("QA_TRIO CHECKS ",checks," FAILURES ",failures)
	await AudioManager.drain_for_qa()
	get_tree().quit(0 if failures==0 else 1)
