extends Node
## QA 5.93.1 — integridade de saves/transacoes (unitario com estados
## preparados e falhas simuladas, identificado como tal; nao e prova de
## partida). Perfil isolado obrigatorio (--qa-profile). Nunca saves reais.
## Uso: godot --path . res://tools/qa_save5931.tscn -- --qa-profile --out=<json>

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


func _read_json(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return {}
	var parsed: Variant = JSON.parse_string(f.get_as_text())
	f.close()
	return parsed if typeof(parsed) == TYPE_DICTIONARY else {}


func _run() -> void:
	var out_path := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out_path = a.substr(6)
	seed(593101)

	# --- D05: campanha A -> Novo Jogo B -> corrupcao nao ressuscita A ---
	GameState.reset_campaign()
	GameState.cycle = 7
	GameState.runs_completed = 9
	GameState.runs_won = 4
	GameState.memory_ash = 333
	var id_a := GameState.campaign_id
	_check("campanha_a_grava", GameState.save_game() and GameState.save_game(),
		"id_a=%s" % id_a)
	# Novo Jogo confirmado (mesmo fluxo do MainMenu).
	GameState.reset_campaign()
	var id_b := GameState.campaign_id
	var new_ok: bool = GameState.save_game(true)
	var bak_after_new := _read_json(GameState.save_path + ".bak")
	_check("novo_jogo_backup_da_campanha_nova", new_ok and id_b != id_a
		and String(bak_after_new.get("campaign_id", "")) == id_b
		and int(bak_after_new.get("cycle", 0)) == 1,
		"id_b=%s bak_cycle=%s" % [id_b, str(bak_after_new.get("cycle", "?"))])
	# Progresso em B, depois corrupcao do principal: recupera B, nunca A.
	GameState.cycle = 2
	GameState.memory_ash = 90
	GameState.save_game()
	GameState.save_game()
	_write_file(GameState.save_path, "{ corrompido")
	var loaded_b: bool = GameState.load_save()
	_check("corrupcao_recupera_b_nao_a", loaded_b and GameState.campaign_id == id_b
		and GameState.cycle == 2 and GameState.memory_ash == 90,
		"cycle=%d ash=%d id=%s" % [GameState.cycle, GameState.memory_ash, GameState.campaign_id])
	# Backup adulterado para a campanha A nao e restaurado (marcador).
	var bak_data := _read_json(GameState.save_path + ".bak")
	bak_data["campaign_id"] = id_a
	bak_data["cycle"] = 7
	_write_file(GameState.save_path + ".bak", JSON.stringify(bak_data))
	_write_file(GameState.save_path, "lixo")
	var loaded_x: bool = GameState.load_save()
	_check("backup_de_outra_campanha_recusado", not loaded_x or GameState.cycle != 7,
		"loaded=%s cycle=%d" % [str(loaded_x), GameState.cycle])

	# --- D04: falhas de gravacao simuladas nao sao ignoradas ---
	GameState.reset_campaign()
	GameState.memory_ash = 200
	GameState.save_game()
	for mode in ["tmp", "validate", "backup", "promote"]:
		var ash_before := GameState.memory_ash
		var lvl_before := GameState.get_building_level("memory_forge")
		GameState.debug_fail_save_mode = mode
		var up: bool = GameState.upgrade_building("memory_forge")
		_check("falha_gravacao_" + mode, not up
			and GameState.memory_ash == ash_before
			and GameState.get_building_level("memory_forge") == lvl_before
			and GameState.save_error != "",
			"up=%s ash=%d lvl=%d err=%s" % [str(up), GameState.memory_ash,
				GameState.get_building_level("memory_forge"), GameState.save_error])
	# Retry seguro: depois da falha, gravar de novo funciona uma vez.
	var up2: bool = GameState.upgrade_building("memory_forge")
	_check("retry_apos_falha_uma_vez", up2 and GameState.memory_ash == 200 - 35
		and GameState.get_building_level("memory_forge") == 1,
		"ash=%d lvl=%d" % [GameState.memory_ash, GameState.get_building_level("memory_forge")])
	# Potencial com falha: rollback de Cinzas e nivel.
	GameState.memory_ash = 100
	GameState.debug_fail_save_mode = "promote"
	var pot: bool = GameState.unlock_next_potential("kaelen")
	_check("falha_potencial_rollback", not pot and GameState.memory_ash == 100
		and GameState.get_potential_level("kaelen") == 0,
		"ash=%d pot=%d" % [GameState.memory_ash, GameState.get_potential_level("kaelen")])
	# finish_run com falha: contadores uma vez; retry grava sem duplicar.
	GameState.start_new_run()
	GameState.enter_map_node(String(GameState.available_node_ids[0]))
	GameState.complete_current_node()
	var runs0 := GameState.runs_completed
	var cycle0 := GameState.cycle
	GameState.debug_fail_save_mode = "promote"
	var fin: bool = GameState.finish_run(true, false)
	var retry: bool = GameState.retry_save()
	GameState.finish_run(true, false)
	var disk := _read_json(GameState.save_path)
	_check("finish_falha_retry_sem_duplicar", not fin and retry
		and GameState.runs_completed == runs0 + 1 and GameState.cycle == cycle0 + 1
		and int(disk.get("runs_completed", -1)) == runs0 + 1
		and (disk.get("run", {}) as Dictionary).is_empty(),
		"fin=%s retry=%s runs=%d disk_runs=%s" % [str(fin), str(retry),
			GameState.runs_completed, str(disk.get("runs_completed", "?"))])
	# Novo Jogo com falha de gravacao: campanha anterior intacta no disco.
	var cycle_disk := int(_read_json(GameState.save_path).get("cycle", -1))
	GameState.reset_campaign()
	GameState.debug_fail_save_mode = "promote"
	var new_fail: bool = GameState.save_game(true)
	var disk2 := _read_json(GameState.save_path)
	_check("novo_jogo_falha_preserva_anterior", not new_fail
		and int(disk2.get("cycle", -2)) == cycle_disk,
		"disk_cycle=%s esperado=%d" % [str(disk2.get("cycle", "?")), cycle_disk])

	# --- D06: saves sinteticos invalidos ---
	GameState.reset_campaign()
	GameState.cycle = 3
	GameState.save_game()
	GameState.save_game()
	var good := _read_json(GameState.save_path)
	var casos := {}
	var c1 := good.duplicate(true)
	c1["selected_squad"] = ["kaelen", "kaelen", "vex"]
	casos["esquadrao_duplicado"] = c1
	var c2 := good.duplicate(true)
	c2["selected_squad"] = ["kaelen", "rinne", "desconhecido"]
	casos["esquadrao_desconhecido"] = c2
	var c3 := good.duplicate(true)
	c3["gifts"] = {"presente_falso": 2}
	casos["presente_desconhecido"] = c3
	var c4 := good.duplicate(true)
	c4["runs_won"] = 99
	c4["runs_completed"] = 1
	casos["vitorias_maior_que_incursoes"] = c4
	var c5 := good.duplicate(true)
	c5["memory_ash"] = -50
	casos["cinzas_negativas"] = c5
	var c6 := good.duplicate(true)
	c6["buildings"] = {"memory_forge": 9}
	casos["construcao_fora_do_limite"] = c6
	for nome in casos.keys():
		_write_file(GameState.save_path, JSON.stringify(casos[nome]))
		var ok_load: bool = GameState.load_save()
		# Backup bom (ciclo 3) deve ser recuperado em todos os casos.
		_check("invalido_" + nome, ok_load and GameState.cycle == 3,
			"loaded=%s cycle=%d issue=%s" % [str(ok_load), GameState.cycle, GameState.save_issue])
	# JSON incompleto e tipos errados.
	_write_file(GameState.save_path, "{\"version\":3,\"cycle\":")
	_check("json_incompleto_recupera", GameState.load_save() and GameState.cycle == 3)
	var c7 := good.duplicate(true)
	c7["relations"] = {"kaelen": {"affection": "muita", "rivalry": 1}}
	_write_file(GameState.save_path, JSON.stringify(c7))
	_check("tipos_incompativeis_recupera", GameState.load_save() and GameState.cycle == 3)
	# Versao futura: nao isola nem sobrescreve.
	var c8 := good.duplicate(true)
	c8["version"] = 99
	_write_file(GameState.save_path, JSON.stringify(c8))
	var future_load: bool = GameState.load_save()
	var future_kept := int(_read_json(GameState.save_path).get("version", -1)) == 99
	_check("versao_futura_preservada", not future_load and future_kept
		and GameState.save_future_version,
		"loaded=%s kept=%s" % [str(future_load), str(future_kept)])
	GameState.save_future_version = false

	# Checkpoint adulterado: cidade abre, expedicao descartada com aviso.
	GameState.reset_campaign()
	GameState.cycle = 4
	GameState.start_new_run()
	GameState.enter_map_node(String(GameState.available_node_ids[0]))
	GameState.complete_current_node()
	var with_run := _read_json(GameState.save_path)
	var bad_maps := {}
	var m1 := with_run.duplicate(true)
	(m1["run"]["map"][0][0] as Dictionary)["type"] = "sala_falsa"
	bad_maps["tipo_sala_desconhecido"] = m1
	var m2 := with_run.duplicate(true)
	m2["run"]["available"] = []
	bad_maps["available_vazio_no_mapa"] = m2
	var m3 := with_run.duplicate(true)
	(m3["run"]["map"][0][0] as Dictionary)["next"] = ["no_inexistente"]
	bad_maps["next_invalido"] = m3
	var m4 := with_run.duplicate(true)
	(m4["run"]["deck"][0] as Dictionary)["id"] = "carta_falsa"
	bad_maps["carta_desconhecida"] = m4
	var m5 := with_run.duplicate(true)
	m5["run"]["relics"] = ["reliquia_falsa"]
	bad_maps["reliquia_desconhecida_filtrada"] = m5
	var m6 := with_run.duplicate(true)
	m6["run"]["pending_act2"] = true
	bad_maps["pending_act2_inconsistente"] = m6
	var m7 := with_run.duplicate(true)
	m7["run"]["map"] = (m7["run"]["map"] as Array).slice(0, 5)
	bad_maps["mapa_sem_8_andares"] = m7
	for nome2 in bad_maps.keys():
		_write_file(GameState.save_path, JSON.stringify(bad_maps[nome2]))
		# Backup tambem com o mesmo defeito para nao mascarar o descarte.
		_write_file(GameState.save_path + ".bak", JSON.stringify(bad_maps[nome2]))
		var ok2: bool = GameState.load_save()
		if nome2 == "reliquia_desconhecida_filtrada":
			_check("checkpoint_" + nome2, ok2 and GameState.has_resume()
				and not (GameState.run_resume.get("relics", []) as Array).has("reliquia_falsa"),
				"resume=%s" % str(GameState.has_resume()))
		else:
			_check("checkpoint_" + nome2, ok2 and not GameState.has_resume()
				and GameState.cycle == 4,
				"loaded=%s resume=%s cycle=%d" % [str(ok2), str(GameState.has_resume()), GameState.cycle])

	# --- D03: recuo em sala nao concluida desfaz ganho persistente ---
	GameState.reset_campaign()
	GameState.memory_ash = 50
	GameState.save_game()
	GameState.start_new_run()
	GameState.enter_map_node(String(GameState.available_node_ids[0]))
	GameState.memory_ash += 30 # ganho de evento dentro da sala
	GameState.add_gift("cafe_preto", 1)
	var gifts_before := int(GameState.gifts.get("cafe_preto", 0))
	GameState.finish_run(false, true)
	_check("recuo_sala_desfaz_ganho", GameState.memory_ash == 50
		and int(GameState.gifts.get("cafe_preto", 0)) == gifts_before - 1,
		"ash=%d cafe=%d" % [GameState.memory_ash, int(GameState.gifts.get("cafe_preto", 0))])
	# Recuo apos concluir sala mantem o que foi concluido e avanca ciclo.
	GameState.start_new_run()
	GameState.enter_map_node(String(GameState.available_node_ids[0]))
	GameState.memory_ash += 30
	GameState.complete_current_node()
	var cycle_before := GameState.cycle
	GameState.finish_run(false, true)
	_check("recuo_apos_sala_mantem", GameState.memory_ash == 80
		and GameState.cycle == cycle_before + 1,
		"ash=%d cycle=%d" % [GameState.memory_ash, GameState.cycle])
	# PV zerado em evento + recuo = derrota, nao recuo.
	GameState.start_new_run()
	GameState.enter_map_node(String(GameState.available_node_ids[0]))
	GameState.complete_current_node()
	GameState.enter_map_node(String(GameState.available_node_ids[0]))
	GameState.squad_hp = 0
	var won_before := GameState.runs_won
	var hope_before := GameState.beacon_hope
	GameState.finish_run(false, true)
	_check("recuo_com_pv_zero_e_derrota", GameState.runs_won == won_before
		and GameState.beacon_hope == maxi(10, hope_before - 5),
		"hope=%d->%d" % [hope_before, GameState.beacon_hope])

	# --- D07 (logica): debito atomico e guardas de transicao ---
	GameState.reset_campaign()
	GameState.start_new_run()
	GameState.shards = 50
	var spend1: bool = GameState.spend_shards(40)
	var spend2: bool = GameState.spend_shards(40)
	_check("debito_atomico_sem_negativo", spend1 and not spend2 and GameState.shards == 10,
		"shards=%d" % GameState.shards)
	var act2a: bool = GameState.advance_to_act_2()
	var hp_act2 := GameState.squad_hp
	var act2b: bool = GameState.advance_to_act_2()
	_check("ato2_disparo_duplo_sem_recura", act2a and act2b
		and GameState.squad_hp == hp_act2 and GameState.current_act == 2,
		"hp=%d" % GameState.squad_hp)
	GameState.finish_run(false, true)
	# Entrar duas vezes na mesma sala nao troca a semente.
	GameState.start_new_run()
	var node0 := String(GameState.available_node_ids[0])
	GameState.enter_map_node(node0)
	var seed0 := GameState.room_seed
	GameState.enter_map_node(node0)
	_check("reentrada_mesma_sala_estavel", GameState.room_seed == seed0)
	GameState.finish_run(false, true)

	var passed := 0
	for r in results:
		if bool(r["passed"]):
			passed += 1
	var payload := {"all_passed": passed == results.size(), "passed": passed,
		"total": results.size(), "steps": results,
		"orphans": Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)}
	print("QA_SAVE5931 %d/%d ALL=%s" % [passed, results.size(), payload["all_passed"]])
	if out_path != "":
		var f := FileAccess.open(out_path, FileAccess.WRITE)
		if f != null:
			f.store_string(JSON.stringify(payload, "  "))
			f.close()
	await AudioManager.drain_for_qa()
	get_tree().quit(0 if payload["all_passed"] else 1)
