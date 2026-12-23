extends Node
## QA 5.93 — integridade de saves (teste unitario com estados preparados,
## identificado como tal; nao e prova de partida). Perfil isolado
## obrigatorio (--qa-profile). Nunca toca saves reais.
## Uso: godot --path . res://tools/qa_save593.tscn -- --qa-profile --out=<json>

var results: Array = []


func _check(step_name: String, ok: bool, detail: String = "") -> void:
	results.append({"step": step_name, "passed": ok, "detail": detail})
	print(("PASS " if ok else "FAIL ") + step_name + " " + detail)


func _ready() -> void:
	call_deferred("_run")


func _write_file(path: String, text: String) -> void:
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f != null:
		f.store_string(text)
		f.close()


func _run() -> void:
	var out_path := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out_path = a.substr(6)
	seed(593300)
	# 1) Novo jogo -> campos base persistidos e relidos.
	GameState.reset_campaign()
	_check("reset_valores_base", GameState.cycle == 1 and GameState.runs_completed == 0
		and GameState.runs_won == 0 and GameState.beacon_hope == 45
		and GameState.memory_ash == 45, "cycle=%d hope=%d ash=%d" % [
		GameState.cycle, GameState.beacon_hope, GameState.memory_ash])
	# 2) Progresso permanente via APIs legitimas, salvar e reler do disco.
	GameState.memory_ash = 200
	var up_ok: bool = GameState.upgrade_building("memory_forge")
	var bond_before := GameState.get_pair_bond("kaelen", "rinne")
	var aff_before := GameState.get_affection("kaelen")
	GameState.add_gift("lirio_cinzento", 2)
	GameState.modify_relation("kaelen", 12, 3)
	GameState.add_pair_bond("kaelen", "rinne", 25)
	GameState.potentials["vex"] = 2
	GameState.selected_squad = ["sera", "rinne", "vex"]
	GameState.save_game()
	var forge_lvl := GameState.get_building_level("memory_forge")
	GameState.cycle = 99
	GameState.memory_ash = 0
	var loaded: bool = GameState.load_save()
	_check("persistencia_cidade", loaded and up_ok and GameState.cycle == 1
		and GameState.get_building_level("memory_forge") == forge_lvl
		and int(GameState.gifts.get("lirio_cinzento", 0)) >= 2
		and GameState.get_affection("kaelen") == aff_before + 12
		and GameState.get_pair_bond("kaelen", "rinne") == bond_before + 25
		and GameState.get_potential_level("vex") == 2
		and GameState.selected_squad == ["sera", "rinne", "vex"],
		"loaded=%s up=%s cycle=%d forge=%d/%d gift=%d aff=%d bond=%d pot=%d squad=%s ash=%d" % [
		str(loaded), str(up_ok), GameState.cycle,
		GameState.get_building_level("memory_forge"), forge_lvl,
		int(GameState.gifts.get("lirio_cinzento", 0)), GameState.get_affection("kaelen"),
		GameState.get_pair_bond("kaelen", "rinne"), GameState.get_potential_level("vex"),
		str(GameState.selected_squad), GameState.memory_ash])
	# 3) Checkpoint de expedicao: iniciar, entrar num no, concluir, recarregar.
	GameState.start_new_run()
	var first_node := String(GameState.available_node_ids[0])
	GameState.enter_map_node(first_node)
	GameState.squad_hp -= 17
	GameState.shards += 33
	GameState.complete_current_node()
	var floors_after := GameState.run_floors_cleared
	var hp_after := GameState.squad_hp
	var shards_after := GameState.shards
	var deck_after := GameState.run_deck.size()
	GameState.run_active = false
	GameState.squad_hp = 1
	var loaded2: bool = GameState.load_save()
	var resumed: bool = loaded2 and GameState.has_resume() and GameState.resume_run()
	_check("checkpoint_resume", resumed and GameState.run_active
		and GameState.run_floors_cleared == floors_after
		and GameState.squad_hp == hp_after and GameState.shards == shards_after
		and GameState.run_deck.size() == deck_after
		and GameState.current_act == 1,
		"floors=%d hp=%d shards=%d deck=%d" % [floors_after, hp_after, shards_after, deck_after])
	# 3b) D01: nos do mapa retomado mantem x (MapView exige).
	var nodes_with_x := 0
	var nodes_total := 0
	for row in GameState.map_floors:
		for n in row:
			nodes_total += 1
			if (n as Dictionary).has("x"):
				nodes_with_x += 1
	_check("mapa_retomado_com_x", nodes_total > 0 and nodes_with_x == nodes_total,
		"nos=%d com_x=%d" % [nodes_total, nodes_with_x])
	# 4) Concluir o mesmo no duas vezes nao credita duas vezes.
	GameState.complete_current_node()
	_check("no_concluido_uma_vez", GameState.run_floors_cleared == floors_after,
		"floors=%d esperado=%d" % [GameState.run_floors_cleared, floors_after])
	# 5) finish_run idempotente: contadores exatos mesmo chamando 2x.
	var runs0 := GameState.runs_completed
	var won0 := GameState.runs_won
	var cycle0 := GameState.cycle
	GameState.finish_run(true, false)
	GameState.finish_run(true, false)
	_check("finish_run_idempotente", GameState.runs_completed == runs0 + 1
		and GameState.runs_won == won0 + 1 and GameState.cycle == cycle0 + 1
		and not GameState.run_active,
		"runs=%d won=%d cycle=%d" % [GameState.runs_completed, GameState.runs_won, GameState.cycle])
	# 6) Recuo sem sala: nao avanca ciclo nem contadores.
	GameState.start_new_run()
	var runs1 := GameState.runs_completed
	var cycle1 := GameState.cycle
	GameState.finish_run(false, true)
	_check("recuo_sem_sala_neutro", GameState.runs_completed == runs1
		and GameState.cycle == cycle1 and not GameState.run_active,
		"runs=%d cycle=%d" % [GameState.runs_completed, GameState.cycle])
	# 7) Recuo com salas: +1 incursao, +0 vitorias, ciclo +1.
	GameState.start_new_run()
	GameState.enter_map_node(String(GameState.available_node_ids[0]))
	GameState.complete_current_node()
	var runs2 := GameState.runs_completed
	var won2 := GameState.runs_won
	var cycle2 := GameState.cycle
	GameState.finish_run(false, true)
	GameState.finish_run(false, true)
	_check("recuo_com_salas_exato", GameState.runs_completed == runs2 + 1
		and GameState.runs_won == won2 and GameState.cycle == cycle2 + 1,
		"runs=%d won=%d cycle=%d" % [GameState.runs_completed, GameState.runs_won, GameState.cycle])
	# 8) Derrota: +1 incursao, +0 vitorias, esperanca -5 (piso 10).
	GameState.start_new_run()
	GameState.enter_map_node(String(GameState.available_node_ids[0]))
	GameState.complete_current_node()
	var hope0 := GameState.beacon_hope
	var runs3 := GameState.runs_completed
	GameState.squad_hp = 0
	GameState.finish_run(false, false)
	_check("derrota_contadores", GameState.runs_completed == runs3 + 1
		and GameState.beacon_hope == maxi(10, hope0 - 5),
		"hope=%d->%d" % [hope0, GameState.beacon_hope])
	# 9) Arquivo invalido com backup bom: recupera e avisa.
	GameState.save_game()
	GameState.save_game() # garante .bak valido
	var cycle_good := GameState.cycle
	_write_file(GameState.save_path, "{ isto nao e json !!!")
	var loaded3: bool = GameState.load_save()
	_check("recupera_backup", loaded3 and GameState.cycle == cycle_good
		and GameState.save_issue != "", "issue=%s" % GameState.save_issue)
	# 10) Arquivo invalido sem backup: nao quebra, avisa, preserva quarentena.
	DirAccess.remove_absolute(GameState.save_path + ".bak")
	_write_file(GameState.save_path, "lixo")
	var loaded4: bool = GameState.load_save()
	_check("invalido_sem_backup", not loaded4 and GameState.save_issue != "",
		"issue=%s" % GameState.save_issue)
	# 11) Arquivo ausente: load retorna falso sem aviso de corrupcao.
	DirAccess.remove_absolute(GameState.save_path)
	var loaded5: bool = GameState.load_save()
	_check("ausente_sem_erro", not loaded5, "issue='%s'" % GameState.save_issue)
	# 12) Reliquia Ampulheta Rachada tem efeito real no turno 1.
	GameState.reset_campaign()
	GameState.relics = ["cracked_hourglass"]
	_check("ampulheta_efeito", GameState.first_turn_bonus_draw() == 1,
		"bonus=%d" % GameState.first_turn_bonus_draw())
	GameState.relics = []
	_check("sem_ampulheta_sem_bonus", GameState.first_turn_bonus_draw() == 0)
	# 13) Reduzir estresse abaixo de 40 encerra Colapso tambem via add_stress.
	GameState.start_new_run()
	var member := String(GameState.selected_squad[0])
	GameState.add_stress(member, 100)
	var bd_before := GameState.is_in_breakdown(member)
	GameState.add_stress(member, -70)
	_check("estresse_baixo_encerra_colapso", bd_before
		and not GameState.is_in_breakdown(member)
		and int(GameState.stress[member]) < 40,
		"stress=%d bd=%s" % [int(GameState.stress[member]), str(GameState.is_in_breakdown(member))])
	GameState.finish_run(false, true)
	var passed := 0
	for r in results:
		if bool(r["passed"]):
			passed += 1
	var payload := {"all_passed": passed == results.size(), "passed": passed,
		"total": results.size(), "steps": results,
		"orphans": Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)}
	print("QA_SAVE593 %d/%d ALL=%s" % [passed, results.size(), payload["all_passed"]])
	if out_path != "":
		var f := FileAccess.open(out_path, FileAccess.WRITE)
		if f != null:
			f.store_string(JSON.stringify(payload, "  "))
			f.close()
	await AudioManager.drain_for_qa()
	get_tree().quit(0 if payload["all_passed"] else 1)
