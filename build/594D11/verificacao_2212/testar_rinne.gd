extends "res://tools/qa_visual594d6.gd"
## Ensaio manual isolado. Fora da campanha e dos executáveis distribuídos.
const TRIO := ["kaelen","vex","rinne"]
const CARDS := ["rinne_beacon_guard","rinne_contain_strike","rinne_scarlet_counter"]
var loading := false

func _title() -> void:
	get_window().title = "Rinne   |   Clique nas cartas   ·   R reinicia   ·   L alterna câmera lenta   |   " + ("1×" if Engine.time_scale > 0.9 else "⅓×")

func _load_room() -> void:
	loading = true
	Engine.time_scale = 1.0
	_title()
	if not await _begin(TRIO.duplicate(),2,"boss",594801):
		get_tree().quit(1)
		return
	GameState.battle_speed = 1.0
	GameState.reduced_motion = false
	battle.enemies[0].action_cd = 8
	battle.hand.clear()
	var cost := 0
	for id in CARDS:
		var card := CardDB.make_card(id)
		battle.hand.append(card)
		cost += int(battle._effective_card_cost(card))
	battle.energy = maxi(battle.energy,cost)
	battle._qa510_cursor = Vector2(-9999,-9999)
	battle._refresh_ui()
	battle._update_fanned_cards(1.0)
	await _wait(12)
	_title()
	loading = false

func _input(event: InputEvent) -> void:
	if loading or not (event is InputEventKey and event.pressed and not event.echo):
		return
	if event.keycode == KEY_L:
		Engine.time_scale = 1.0 if Engine.time_scale < 0.9 else 1.0/3.0
		_title()
	elif event.keycode == KEY_R:
		_load_room()

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	if not args.has("--qa-profile") or not args.has("--rinne-demo"):
		get_tree().quit(2)
		return
	GameState.save_path = "user://rinne_sessao.json"
	GameState.settings_path = "user://rinne_opcoes.json"
	if args.has("--smoke-demo") and DisplayServer.get_name()!="headless":
		get_window().set_flag(Window.FLAG_NO_FOCUS,true)
	await _load_room()
	if not args.has("--smoke-demo"):
		return
	battle.set_process_input(false)
	await _wait(15)
	for id in CARDS:
		_check("Ordem "+id, battle.hand[0].id == id)
		_check("Jogou "+id, battle.play_card(0))
		await _wait(28)
		_check("Identidade "+id, battle.get_campaign_stage()._heroes.rinne.meta.get("card_id","") == id)
		await _wait(62)
	var key := InputEventKey.new()
	key.pressed=true
	key.keycode=KEY_L
	_input(key)
	_check("Lenta",Engine.time_scale<0.4)
	key.keycode=KEY_R
	_input(key)
	await _wait(116)
	_check("Reinício",not loading and battle.hand.size()==3 and Engine.time_scale==1.0)
	print("QA_DEMO CHECKS ",checks," FAILURES ",failures)
	await AudioManager.drain_for_qa()
	get_tree().quit(0 if failures==0 else 1)
