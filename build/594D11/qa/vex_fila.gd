extends "res://build/594D11/qa/vex_posicoes.gd"
## Dano letal abrevia Mil Presas. A jogada em fila mantém os contatos separados.

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	if not args.has("--qa-profile"):
		get_tree().quit(2)
		return
	var profile := "user://vex_fila_d11_"+str(OS.get_process_id())
	GameState.save_path = profile+".json"
	GameState.settings_path = profile+"_settings.json"
	speed = 1.8 if args.has("--fast") else 1.0
	GameState.battle_speed = speed
	GameState.reduced_motion = false
	for hits in [1,2,3]:
		if not await _fixture(true):
			continue
		await _sequence(["kaelen_iron_slash",FANGS,"vex_quick_dagger","rinne_beacon_guard","vex_zero_edge"])
		await _case(hits)
	print("QA_VEX_FILA_D11 CHECKS ",checks," FAILURES ",failures)
	await AudioManager.drain_for_qa()
	get_tree().quit(0 if failures==0 else 1)

func _case(hits: int) -> void:
	var e: Dictionary = battle.enemies[1]
	var queued := hits==3
	var first_hp := int(battle.enemies[0].hp)
	e.tenacity = 9
	e.shield = 0
	if not queued:
		e.hp = 1 if hits==1 else 7
	var hp := int(e.hp)
	var shown := hp
	battle.selected_target = 1
	battle._refresh_ui()
	_move_to(PARK)
	await _wait(3)
	var expected := []
	if queued:
		if not _check("Primeira carta da fila",battle.play_card(0)):
			return
		expected.append(int(e.hp))
	var index: int = battle.hand.find_custom(func(c): return c.id==FANGS)
	if not _check("Mil Presas na mão",index>=0):
		return
	var plan: Dictionary = battle._plan_card(battle.hand[index],1)
	if not _check("Cortes previstos "+str(hits),plan.targets.size()==1 and plan.targets[0].hits.size()==hits):
		return
	var current := int(e.hp)
	for amount in plan.targets[0].hits:
		current = maxi(0,current-int(amount))
		expected.append(current)
	if not _check("Jogada de Mil Presas",battle.play_card(index)):
		return
	_check("Dano total aplicado",int(e.hp)==current and (current>0)==queued)
	_check("Alvo vivo na tela antes do golpe",battle._visible_enemy(1).hp==hp and not stage._enemies[1].is_dead())
	var timeline := []
	var overlap := _has_ui_impact()
	var death_early := false
	var actor: Dictionary = stage._heroes.vex
	var wrong_owner := false
	for i in 180:
		await _wait(1)
		overlap = overlap or _has_ui_impact()
		var seen: int = battle._visible_enemy(1).hp
		if seen>0 and stage._enemies[1].is_dead():
			death_early = true
		if seen==shown:
			continue
		shown = seen
		var is_vex := not queued or not timeline.is_empty()
		if is_vex:
			wrong_owner = wrong_owner or not (actor.action in ["flurry","attack"])
		else:
			wrong_owner = wrong_owner or stage._heroes.kaelen.action!="attack"
		timeline.append(seen)
		print("CONTACT ",hits," ",Engine.get_process_frames()," hp ",seen," action ",actor.action," t ",actor.time)
	print("QUEUE ",hits," expected ",expected," shown ",timeline," duplicate ",overlap)
	_check("Contatos sem perdas e em ordem",timeline==expected and not wrong_owner)
	_check("Sem impacto azul de Vex",not overlap)
	_check("Morte apenas no golpe letal",not death_early and stage._enemies[1].is_dead()==(not queued))
	_check("Primeiro alvo preservado",battle.enemies[0].hp==first_hp and not battle.battle_over)
	_check("Vex em repouso",actor.action=="idle" and actor.root.z_index==0)
	_check("Fila limpa",battle.card_fly.is_empty() and stage._cast_tracks.is_empty() and battle._unshown_hits.is_empty())

