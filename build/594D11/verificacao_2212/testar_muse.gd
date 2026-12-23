extends "res://tools/qa_visual594d6.gd"
## Ensaio manual. Dados, energia de teste e navegação isolados da campanha pessoal.
const MAOS := [
	["kaelen_iron_slash","kaelen_dark_cleave","kaelen_crimson_sweep","kaelen_execution","kaelen_blood_vow"],
	["rinne_ash_bastion","vex_quick_dagger","kaelen_final_verdict","vex_broken_feint","rinne_immortal_aegis"]
]
var page := 0
var loading := false

func _title() -> void:
	get_window().title = "Muse  ·  Mão %d/2  ·  T troca a mão  ·  R reinicia  ·  L muda a velocidade (%s)" % [page+1,"1×" if Engine.time_scale > 0.9 else "⅓×"]

func _room() -> void:
	loading = true
	Engine.time_scale = 1.0
	_title()
	if not await _begin(["rinne","vex","kaelen"],1 if page==0 else 2,"boss",594602):
		get_tree().quit(1)
		return
	GameState.battle_speed = 1.0
	GameState.reduced_motion = false
	battle.enemies[0].action_cd = 8
	battle.hand.clear()
	var energy := 0
	for id in MAOS[page]:
		var c := CardDB.make_card(id)
		battle.hand.append(c)
		energy += int(battle._effective_card_cost(c))
	battle.energy = energy
	battle._qa510_cursor = Vector2(-9999,-9999)
	battle._refresh_ui()
	battle._update_fanned_cards(1.0)
	await _wait(12)
	_title()
	loading = false

func _input(event: InputEvent) -> void:
	if loading or not (event is InputEventKey and event.pressed and not event.echo):
		return
	match event.keycode:
		KEY_L:
			Engine.time_scale = 1.0 if Engine.time_scale < 0.9 else 1.0/3.0
			_title()
		KEY_T,KEY_R:
			if event.keycode==KEY_T:
				page=1-page
			_room()

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	if not args.has("--qa-profile") or not args.has("--muse-revisao"):
		get_tree().quit(2)
		return
	GameState.save_path="user://muse_manual.json"
	GameState.settings_path="user://muse_opcoes.json"
	await _room()
	if not args.has("--smoke-demo"):
		return
	var key:=InputEventKey.new()
	key.pressed=true
	for i in 2:
		_check("Mão "+str(i+1),not loading and page==i and battle.hand.size()==5)
		battle.set_process_input(false)
		for id in MAOS[i]:
			if not _check("Carta "+id,not battle.hand.is_empty() and battle.hand[0].id==id):
				break
			var hero = battle.get_campaign_stage()._heroes[battle.hand[0].owner]
			_check("Jogou "+id,battle.play_card(0))
			await _wait(20)
			_check("Animação "+id,hero.muse.is_visible_in_tree() and not hero.pivot.visible)
			await _wait(68)
		key.keycode=KEY_L
		_input(key)
		_check("Lenta",Engine.time_scale<0.4)
		key.keycode=KEY_T if i==0 else KEY_R
		_input(key)
		await _wait(133)
		_check("Reinício",not loading and battle.hand.size()==5 and Engine.time_scale==1.0)
	print("QA_MANUAL CHECKS ",checks," FAILURES ",failures)
	await AudioManager.drain_for_qa()
	get_tree().quit(0 if failures==0 else 1)
