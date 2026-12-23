extends SceneTree
# Fase 5.12: validacao dos bugs da auditoria com eventos reais do viewport.
# Uso: Godot --main-pack <exe> --qa-profile --fixed-fps 60 --resolution 1280x720
#      --script res://tools/qa512_bugs.gd -- --qa-res=1280x720
var fails := 0
var checks := 0

func _initialize() -> void:
	call_deferred("_run")

func _wait(n: int) -> void:
	for _i in range(n):
		await process_frame

func move(pos: Vector2, held: bool) -> void:
	var e := InputEventMouseMotion.new()
	e.position = pos
	e.global_position = pos
	e.button_mask = 1 if held else 0
	root.push_input(e, true)

func button(pos: Vector2, held: bool) -> void:
	var e := InputEventMouseButton.new()
	e.position = pos
	e.global_position = pos
	e.pressed = held
	e.button_index = 1
	e.button_mask = 1 if held else 0
	root.push_input(e, true)

func check(name: String, ok: bool, detail: String) -> void:
	checks += 1
	if not ok:
		fails += 1
	print("QA512BUG ", name, " ", "PASS" if ok else "FAIL", " ", detail)

func _hover_card(bv: Control, idx: int) -> Vector2:
	move(Vector2(100, 410), false)
	await _wait(20)
	var p: Vector2 = bv.call("_qa510_card_center_global", idx)
	move(p, false)
	await _wait(18)
	return bv.call("_qa510_card_center_global", idx)

func _run() -> void:
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	var gs := root.get_node("GameState")
	var am := root.get_node("AudioManager")
	am.set("muted", true)
	gs.reset_campaign()
	seed(52053)
	gs.selected_squad = ["vex", "kaelen", "sera"]
	gs.start_new_run()
	var bv_script := load("res://scripts/ui/BattleView.gd") as GDScript
	var bv: Control = bv_script.new()
	bv.set("room_type", "combat")
	bv.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	gs.battle_speed = 1.0
	gs.reduced_motion = false
	root.add_child(bv)
	await _wait(20)
	bv.call("_qa510_set_hand", ["kaelen_iron_slash", "sera_veil_flame", "rinne_beacon_guard"])
	await _wait(40)

	# 1) Arrastar -> cancelar na mao -> primeiro clique joga (bug 5.1).
	var p := await _hover_card(bv, 0)
	button(p, true)
	await process_frame
	move(Vector2(635, 610), true)
	await _wait(8)
	button(Vector2(635, 610), false)
	await _wait(40)
	check("cancel_sem_consumir", bv.energy == 9 and bv.hand.size() == 3,
		"energy=%d hand=%d" % [bv.energy, bv.hand.size()])
	p = await _hover_card(bv, 0)
	button(p, true)
	await process_frame
	button(p, false)
	await _wait(48)
	check("primeiro_clique_pos_cancelar", bv.energy == 8 and bv.hand.size() == 2,
		"energy=%d hand=%d hp=%d" % [bv.energy, bv.hand.size(), int(bv.enemies[0]["hp"])])

	# 2) Soltar no vazio (560,80) cancela (bug 5.2).
	bv.call("_qa510_set_hand", ["kaelen_iron_slash", "sera_veil_flame", "rinne_beacon_guard"])
	await _wait(40)
	var hp0 := int(bv.enemies[0]["hp"])
	p = await _hover_card(bv, 0)
	button(p, true)
	await process_frame
	move(Vector2(560, 80), true)
	await _wait(10)
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(OS.get_environment("APPDATA") + "/qa512_empty.png")
	button(Vector2(560, 80), false)
	await _wait(40)
	check("soltar_vazio_cancela", bv.energy == 9 and bv.hand.size() == 3 and int(bv.enemies[0]["hp"]) == hp0,
		"energy=%d hand=%d hp=%d" % [bv.energy, bv.hand.size(), int(bv.enemies[0]["hp"])])

	# 3) Soltar sobre o HUD (topo) cancela.
	p = await _hover_card(bv, 0)
	button(p, true)
	await process_frame
	move(Vector2(640, 24), true)
	await _wait(8)
	button(Vector2(640, 24), false)
	await _wait(40)
	check("soltar_hud_cancela", bv.energy == 9 and bv.hand.size() == 3,
		"energy=%d hand=%d" % [bv.energy, bv.hand.size()])

	# 4) Soltar sobre inimigo confirma uma unica vez.
	p = await _hover_card(bv, 0)
	var enemy_center: Vector2 = bv.enemy_boxes[0]["btn"].get_global_rect().get_center()
	button(p, true)
	await process_frame
	move(enemy_center, true)
	await _wait(8)
	button(enemy_center, false)
	await _wait(48)
	check("soltar_inimigo_confirma", bv.energy == 8 and bv.hand.size() == 2,
		"energy=%d hand=%d" % [bv.energy, bv.hand.size()])

	# 5) Defensiva solta sobre o esquadrao confirma; no vazio cancela.
	bv.call("_qa510_set_hand", ["rinne_beacon_guard", "kaelen_iron_slash", "sera_veil_flame"])
	await _wait(40)
	p = await _hover_card(bv, 0)
	button(p, true)
	await process_frame
	move(Vector2(560, 80), true)
	await _wait(8)
	button(Vector2(560, 80), false)
	await _wait(40)
	check("defensiva_vazio_cancela", bv.energy == 9 and bv.hand.size() == 3,
		"energy=%d hand=%d" % [bv.energy, bv.hand.size()])
	p = await _hover_card(bv, 0)
	var hero_rect: Rect2 = bv.hero_boxes[0]["panel"].get_global_rect() if bv.hero_boxes[0].has("panel") else Rect2(300, 200, 220, 320)
	var hero_center := hero_rect.get_center()
	button(p, true)
	await process_frame
	move(hero_center, true)
	await _wait(8)
	button(hero_center, false)
	await _wait(48)
	check("defensiva_esquadrao_confirma", bv.energy < 9 and bv.hand.size() == 2,
		"energy=%d hand=%d hero=%s" % [bv.energy, bv.hand.size(), str(hero_center)])

	print("QA512BUGS RESULT checks=", checks, " fails=", fails)
	bv.queue_free()
	await _wait(4)
	await am.drain_for_qa()
	quit(1 if fails > 0 else 0)
