extends "res://tools/qa_sync594d8.gd"
## Entradas consecutivas e reação que ocorre durante um turno.
func _run() -> void:
	if not OS.get_cmdline_user_args().has("--qa-profile"):
		get_tree().quit(2)
		return
	GameState.save_path="user://qa_d8_edge.json"
	GameState.settings_path="user://qa_d8_edge_settings.json"
	if await _fixture(false):
		battle.hand.assign([CardDB.make_card("sera_veil_flame"),CardDB.make_card("sera_veil_flame"),CardDB.make_card("kaelen_iron_slash")])
		battle._refresh_ui()
		await _wait(4)
		var e: Dictionary = battle.enemies[0]
		var hp := int(e.hp)
		e.action_cd = 2
		e.intent = {"kind":"attack","dmg":9,"hits":1,"art":"attack","label":"9"}
		var initial := int(GameState.squad_hp)
		var expected := []
		for i in range(3):
			_check("Aceita jogada seguida "+str(i),battle.play_card(0))
			expected.append(e.hp)
		_check("PV iniciais preservados",battle.visible_hp()==initial and battle._visible_enemy(0).hp==hp)
		var shown := []
		var at := hp
		var counter_at := -1
		for i in range(215):
			if i==42:
				GameState.battle_speed=1.8
			await _wait(1)
			var amount := int(battle._visible_enemy(0).hp)
			if amount!=at:
				at = amount
				shown.append(at)
			if counter_at==-1 and battle.visible_hp()<initial:
				counter_at = shown.size()
		_check("Contatos em ordem "+str(shown),shown==expected)
		_check("Resposta só após a segunda carta",counter_at>=2 and battle.visible_hp()==initial-9)
		_check("Duas conjurações finalizadas",not stage._heroes.sera.sera_node.casting and stage._cast_tracks.is_empty())
		_check("Sem resíduos de jogadas rápidas",battle.card_fly.is_empty() and battle._unshown_hits.is_empty())
	if await _fixture(true):
		battle.enemies[1].hp=7
		battle.selected_target=1
		_check("Golpe letal",battle.play_card(0))
		_check("Morte não antecipada",not stage._enemies[1].is_dead())
		await _wait(15)
		_check("Primeiro corte preserva alvo",not stage._enemies[1].is_dead() and battle._visible_enemy(1).hp==3)
		await _wait(30)
		_check("Morte só no contato final",stage._enemies[1].is_dead() and battle._visible_enemy(1).hp==0 and not stage._enemies[0].is_dead())
		battle.enemies[0].hp=1
		_check("Última criatura",battle.play_card(0))
		await _wait(54)
		_check("Vitória e fila limpa",battle.battle_over and stage._enemies[0].is_dead() and stage._cast_tracks.is_empty())
	print("QA_EDGE_D8 CHECKS ",checks," FAILURES ",failures)
	await AudioManager.drain_for_qa()
	get_tree().quit(0 if failures==0 else 1)
