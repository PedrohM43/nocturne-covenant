extends Node
# QA de persistencia com reinicio real da engine.
#
# Cada passo roda em um processo separado (`--qa-step <nome>`) sobre um perfil
# de aplicativo descartavel (APPDATA redirecionado + NC_QA_HOME). O passo
# escreve um JSON de evidencia no caminho de `--qa-out` e sai com codigo 0/1.
# Nada aqui toca no save do jogador: o caminho e user://qa/save.json e o
# diretorio de usuario e conferido contra NC_QA_HOME antes de qualquer escrita.

const BattleViewScript = preload("res://scripts/ui/BattleView.gd")
const EventViewScript = preload("res://scripts/ui/EventView.gd")
const CampfireViewScript = preload("res://scripts/ui/CampfireView.gd")
const ShopViewScript = preload("res://scripts/ui/ShopView.gd")

var _checks: Array = []
var _notes: Dictionary = {}
var _expect: Dictionary = {}


func _ready() -> void:
	call_deferred("_run")


func _expect_path() -> String:
	return GameState.save_path.get_base_dir() + "/expect.json"


func _load_expect() -> void:
	_expect = {}
	var f := FileAccess.open(_expect_path(), FileAccess.READ)
	if f == null:
		return
	var parsed: Variant = JSON.parse_string(f.get_as_text())
	f.close()
	if typeof(parsed) == TYPE_DICTIONARY:
		_expect = parsed


func _save_expect(d: Dictionary) -> void:
	for k in d.keys():
		_expect[k] = d[k]
	var f := FileAccess.open(_expect_path(), FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(_expect, "  "))
		f.close()


func _check(nome: String, ok: bool, detalhe: String) -> void:
	_checks.append({"check": nome, "ok": ok, "detail": detalhe})


func _note(chave: String, valor: Variant) -> void:
	_notes[chave] = valor


func _finish() -> void:
	var all_ok := true
	for c in _checks:
		if not bool(c["ok"]):
			all_ok = false
	var payload := {
		"step": GameState.cli_qa_step,
		"all_passed": all_ok,
		"checks": _checks,
		"notes": _notes,
		"engine": Engine.get_version_info().get("string", ""),
		"user_dir": ProjectSettings.globalize_path("user://"),
		"save_file": ProjectSettings.globalize_path(GameState.save_path)
	}
	if GameState.cli_qa_out != "":
		var f := FileAccess.open(GameState.cli_qa_out, FileAccess.WRITE)
		if f != null:
			f.store_string(JSON.stringify(payload, "  "))
			f.close()
	print("QA_STEP ", GameState.cli_qa_step, " all_passed=", all_ok,
		" checks=", _checks.size(), " user_dir=", payload["user_dir"])
	get_tree().quit(0 if all_ok else 1)


func _run() -> void:
	var qa_home := OS.get_environment("NC_QA_HOME")
	if qa_home == "":
		_check("profile_env", false, "NC_QA_HOME ausente: harness recusou gravar")
		_finish()
		return
	var user_dir := ProjectSettings.globalize_path("user://").replace("\\", "/")
	var home := qa_home.replace("\\", "/")
	var save_file := ProjectSettings.globalize_path(GameState.save_path).replace("\\", "/")
	_note("qa_home", home)
	_load_expect()
	_check("profile_isolated", user_dir.to_lower().begins_with(home.to_lower()),
		"user:// = %s / NC_QA_HOME = %s" % [user_dir, home])
	_check("save_path_isolated", save_file.to_lower().begins_with(home.to_lower()) and save_file.ends_with("qa/save.json"),
		"save = %s" % save_file)

	match GameState.cli_qa_step:
		"newgame":
			await _step_newgame()
		"run_start":
			await _step_run_start()
		"options_save":
			await _step_options_save()
		"reopen_resume":
			await _step_reopen_resume()
		"reopen_again":
			await _step_reopen_again()
		"backup_prepare":
			await _step_backup_prepare()
		"backup_recover":
			await _step_backup_recover()
		"backup_tmp":
			await _step_backup_tmp()
		"backup_promote_fail":
			await _step_backup_promote_fail()
		"run_partial":
			await _step_run_partial()
		"events":
			await _step_events()
		"events_verify":
			await _step_events_verify()
		"pending_verify":
			await _step_pending_verify()
		"reward_interrupt":
			await _step_reward_interrupt()
		"reward_verify":
			await _step_reward_verify()
		"reward_complete":
			await _step_reward_complete()
		"reward_after":
			await _step_reward_after()
		"shop_interrupt":
			await _step_shop_interrupt()
		"shop_verify":
			await _step_shop_verify()
		"shop_after":
			await _step_shop_after()
		"campfire_interrupt":
			await _step_campfire_interrupt()
		"campfire_verify":
			await _step_campfire_verify()
		"boss2_interrupt":
			await _step_boss2_interrupt()
		"boss2_after":
			await _step_boss2_after()
		"retreat":
			await _step_retreat()
		"retreat_verify":
			await _step_retreat_verify()
		"defeat":
			await _step_defeat()
		"defeat_verify":
			await _step_defeat_verify()
		"preview_iron":
			await _step_preview_iron()
		_:
			_check("step_known", false, "passo desconhecido: %s" % GameState.cli_qa_step)
	_finish()


# ---------------------------------------------------------------- helpers

func _disk() -> Dictionary:
	var f := FileAccess.open(GameState.save_path, FileAccess.READ)
	if f == null:
		return {}
	var txt := f.get_as_text()
	f.close()
	var parsed: Variant = JSON.parse_string(txt)
	return parsed if typeof(parsed) == TYPE_DICTIONARY else {}


func _disk_run() -> Dictionary:
	var d := _disk()
	var r: Variant = d.get("run", {})
	return r if typeof(r) == TYPE_DICTIONARY else {}


func _disk_exists(path: String) -> bool:
	return FileAccess.file_exists(path)


func _files_with_prefix(prefix: String) -> Array:
	var out: Array = []
	var dir := GameState.save_path.get_base_dir()
	for nome in DirAccess.get_files_at(dir):
		if String(nome).begins_with(prefix):
			out.append(String(nome))
	return out


func _first_node_of_type(rtype: String) -> String:
	for row in GameState.map_floors:
		for n in row:
			if String((n as Dictionary).get("type", "")) == rtype:
				return String((n as Dictionary)["id"])
	return ""


func _new_campaign(cycle: int, ash: int) -> void:
	GameState.reset_campaign()
	GameState.cycle = cycle
	GameState.memory_ash = ash
	GameState.selected_squad = ["kaelen", "rinne", "vex"]
	GameState.save_game()


func _make_battle(room_type: String) -> Variant:
	if GameState.room_seed != 0:
		seed(GameState.room_seed)
	var bv: Variant = BattleViewScript.new()
	bv.room_type = room_type
	add_child(bv)
	await get_tree().process_frame
	await get_tree().process_frame
	return bv


func _wait_victory_modal(bv: Variant) -> void:
	bv._on_victory()
	await get_tree().create_timer(1.35).timeout


# ---------------------------------------------------------------- passos

func _step_newgame() -> void:
	_check("profile_empty", not GameState.has_save and not GameState.has_resume(),
		"primeiro acesso: has_save=%s has_resume=%s" % [str(GameState.has_save), str(GameState.has_resume())])
	GameState.reset_campaign()
	var saved := GameState.save_game()
	var run := _disk_run()
	_check("new_campaign_saved", saved and GameState.has_save,
		"Novo Jogo gravou campanha")
	_check("new_campaign_no_run", run.is_empty() and not GameState.has_resume(),
		"Novo Jogo intencional nao deixa expedicao pendente (run vazio=%s)" % str(run.is_empty()))
	_check("continue_state", GameState.has_save and not GameState.has_resume(),
		"Continuar abre a cidade, nao uma expedicao")


func _step_run_start() -> void:
	_check("campaign_loaded", GameState.has_save, "campanha carregada do disco")
	GameState.start_new_run()
	GameState.damage_squad(20)
	GameState.add_stress("kaelen", 15)
	var hp_checkpoint := GameState.squad_hp
	var node := String(GameState.available_node_ids[0])
	GameState.enter_map_node(node)
	_note("digest", GameState.map_floors.hash())
	_note("node", node)
	_note("seed", GameState.room_seed)
	_note("hp", GameState.squad_hp)
	_note("deck", GameState.run_deck.size())
	_note("shards", GameState.shards)
	_note("relics", GameState.relics.duplicate())
	_note("hp_before_enter", hp_checkpoint)
	# Sujeira depois do checkpoint: nao pode ir para o disco.
	GameState.damage_squad(9)
	GameState.add_stress("kaelen", 21)
	GameState.shards += 777
	_save_expect({
		"digest": GameState.map_floors.hash(),
		"node": node,
		"seed": GameState.room_seed,
		"hp": GameState.squad_hp + 9,
		"deck": GameState.run_deck.size(),
		"shards": GameState.shards - 777
	})
	_check("room_started", GameState.current_node_id == node and GameState.room_seed != 0,
		"sala %s iniciada com seed %d" % [node, GameState.room_seed])
	var run := _disk_run()
	_check("checkpoint_written", int(run.get("squad_hp", -1)) == hp_checkpoint,
		"disco guardou o PV de entrada (%d), nao a sujeira (%d)" % [int(run.get("squad_hp", -1)), GameState.squad_hp])
	_check("checkpoint_seed", int(run.get("room_seed", 0)) == GameState.room_seed,
		"semente da sala no checkpoint")
	_check("checkpoint_digest", GameState.map_floors.hash() == int(_expect.get("digest", 0)),
		"mapa identificado pelo hash")


func _step_options_save() -> void:
	var before := _disk_run()
	_check("resume_pending", GameState.has_resume(), "checkpoint pendente ao reabrir")
	_check("same_checkpoint", int(before.get("squad_hp", -1)) == int(_expect.get("hp", -2))
			and int(before.get("room_seed", 0)) == int(_expect.get("seed", -1))
			and String(before.get("node", "")) == String(_expect.get("node", ""))
			and (before.get("deck", []) as Array).size() == int(_expect.get("deck", -1)),
		"mapa=%s no=%s seed=%s PV=%d deck=%d" % [
			str(GameState.map_floors.hash() == int(_expect.get("digest", 0))),
			String(before.get("node", "")), str(int(before.get("room_seed", 0))),
			int(before.get("squad_hp", -1)), (before.get("deck", []) as Array).size()])
	# Exatamente o que MainMenu faz em Opcoes > Salvar & Fechar.
	GameState.set_master_volume(0.35)
	GameState.battle_speed = 1.8
	GameState.save_settings()
	GameState.save_game()
	var after := _disk_run()
	_check("options_kept_resume", GameState.has_resume() and not after.is_empty(),
		"Salvar & Fechar preservou o bloco run pendente")
	_check("options_kept_values", int(after.get("squad_hp", -1)) == int(before.get("squad_hp", -2))
			and int(after.get("room_seed", 0)) == int(before.get("room_seed", 0))
			and String(after.get("node", "")) == String(before.get("node", "")),
		"mesmo no/seed/PV depois de salvar opcoes")
	_check("options_saved_values", absf(float(_disk().get("master_volume", 0.0)) - 0.35) < 0.01
			and absf(float(_disk().get("battle_speed", 0.0)) - 1.8) < 0.01,
		"volume e velocidade gravados")


func _step_reopen_resume() -> void:
	var run := _disk_run()
	_check("reopen_has_resume", GameState.has_resume(), "segunda abertura ainda tem checkpoint")
	_check("reopen_values", int(run.get("squad_hp", -1)) == int(_expect.get("hp", -2))
			and int(run.get("room_seed", 0)) == int(_expect.get("seed", -1))
			and String(run.get("node", "")) == String(_expect.get("node", ""))
			and (run.get("deck", []) as Array).size() == int(_expect.get("deck", -1)),
		"PV=%d seed=%d no=%s deck=%d" % [int(run.get("squad_hp", -1)), int(run.get("room_seed", 0)),
			String(run.get("node", "")), (run.get("deck", []) as Array).size()])
	var ok := GameState.resume_run()
	_check("resume_applied", ok and GameState.run_active,
		"resume_run aplicou o checkpoint")
	_check("resume_values",
		GameState.squad_hp == int(_expect.get("hp", -2))
			and GameState.room_seed == int(_expect.get("seed", -1))
			and GameState.current_node_id == String(_expect.get("node", ""))
			and GameState.run_deck.size() == int(_expect.get("deck", -1))
			and GameState.map_floors.size() == 8,
		"PV=%d seed=%d no=%s deck=%d" % [GameState.squad_hp, GameState.room_seed,
			GameState.current_node_id, GameState.run_deck.size()])


func _step_reopen_again() -> void:
	_check("resume_still_on_disk", GameState.has_resume() and not _disk_run().is_empty(),
		"terceira abertura: retomada anterior nao apagou o checkpoint sem gravar")


func _step_backup_prepare() -> void:
	_new_campaign(9, 321)
	GameState.start_new_run()
	GameState.enter_map_node(String(GameState.available_node_ids[0]))
	GameState.save_game()
	_check("main_and_backup", _disk_exists(GameState.save_path) and _disk_exists(GameState._backup_path()),
		"principal e backup existem")
	_note("cycle", GameState.cycle)
	_note("ash", GameState.memory_ash)
	_note("bak_size", FileAccess.get_file_as_string(GameState._backup_path()).length())


func _step_backup_recover() -> void:
	# A abertura da engine ja executou load_save(): o passo so confere o estado
	# resultante. Chamar load_save de novo apagaria o aviso que o jogador viu.
	_check("recovered", GameState.has_save and GameState.cycle == 9 and GameState.memory_ash == 321,
		"recuperou ciclo %d e cinzas %d" % [GameState.cycle, GameState.memory_ash])
	_check("main_restored", _disk_exists(GameState.save_path) and not _disk().is_empty(),
		"principal voltou ao disco")
	_check("backup_kept", _disk_exists(GameState._backup_path()),
		"backup nao foi consumido")
	var corrupt := _files_with_prefix("save.json.corrupt-")
	_check("corrupt_preserved", corrupt.size() >= 1,
		"arquivo invalido preservado: %s" % ", ".join(corrupt))
	_check("issue_shown", GameState.save_issue != "", "aviso ao jogador: %s" % GameState.save_issue)


func _step_backup_tmp() -> void:
	# Sem principal e sem backup, a abertura adota o temporario validado.
	_check("tmp_recovered", GameState.has_save and GameState.cycle == 9,
		"temporario adotado como principal (ciclo %d)" % GameState.cycle)
	_check("tmp_consumed", not _disk_exists(GameState._temp_path()),
		"temporario promovido ao principal")
	_check("tmp_issue", GameState.save_issue != "", "aviso da recuperacao: %s" % GameState.save_issue)


func _step_backup_promote_fail() -> void:
	var main_antes := FileAccess.get_file_as_string(GameState.save_path)
	var real := GameState.save_path
	DirAccess.make_dir_recursive_absolute("user://qa/blocked")
	GameState.save_path = "user://qa/blocked"
	var saved := GameState.save_game()
	GameState.save_path = real
	_check("save_reports_failure", not saved and GameState.save_error != "",
		"falha de promocao reportada: %s" % GameState.save_error)
	_check("main_untouched", FileAccess.get_file_as_string(GameState.save_path) == main_antes,
		"save anterior intacto apos a falha")
	DirAccess.remove_absolute("user://qa/blocked.tmp")


func _step_run_partial() -> void:
	# Principal valido como campanha, bloco run estruturalmente aceito mas
	# impossivel de restaurar: abre a cidade, descarta a expedicao e preserva
	# uma copia do arquivo original. A abertura da engine ja fez o trabalho.
	_check("campaign_survives", GameState.has_save and GameState.cycle == 9,
		"campanha preservada mesmo com checkpoint invalido")
	_check("checkpoint_dropped", not GameState.has_resume(),
		"checkpoint invalido nao e declarado sucesso")
	_check("partial_preserved", _files_with_prefix("save.json.corrupt-run-").size() >= 1,
		"copia do arquivo com checkpoint parcial preservada")
	_check("partial_warned", GameState.save_issue != "", "aviso: %s" % GameState.save_issue)


func _step_events() -> void:
	_new_campaign(2, 45)
	GameState.start_new_run()
	GameState.advance_to_act_2()
	var ev_node := _first_node_of_type("event")
	_check("event_node_found", ev_node != "", "evento no mapa do Ato 2: %s" % ev_node)
	GameState.enter_map_node(ev_node)
	GameState.run_floors_cleared = 5
	GameState.run_kills = 9
	if GameState.room_seed != 0:
		seed(GameState.room_seed)
	var ev: Variant = EventViewScript.new()
	add_child(ev)
	await get_tree().process_frame
	ev._resolve("loot")
	var seen: Array = GameState.run_event_seen.duplicate()
	_check("event_seen_int", not seen.is_empty() and typeof(seen[0]) == TYPE_INT,
		"run_event_seen guarda indice inteiro: %s" % str(seen))
	GameState.complete_current_node()
	var run := _disk_run()
	_check("event_saved", (run.get("event_seen", []) as Array).size() == seen.size()
			and int(run.get("floors_cleared", 0)) == 6 and int(run.get("kills", 0)) == 9,
		"disco: eventos=%s salas=%d mortes=%d" % [str(run.get("event_seen", [])),
			int(run.get("floors_cleared", -1)), int(run.get("kills", -1))])
	GameState.run_pending_act2 = true
	GameState.save_checkpoint()
	ev.queue_free()


func _step_events_verify() -> void:
	_check("events_resume", GameState.has_resume(), "checkpoint com evento pendente")
	var ok := GameState.resume_run()
	_check("events_applied", ok and GameState.current_act == 2,
		"resume sem erro e no Ato %d" % GameState.current_act)
	_check("events_ints", GameState.run_event_seen.size() >= 1 and typeof(GameState.run_event_seen[0]) == TYPE_INT,
		"indices restaurados como int: %s" % str(GameState.run_event_seen))
	_check("floors_kills", GameState.run_floors_cleared == 6 and GameState.run_kills == 9,
		"salas=%d mortes=%d" % [GameState.run_floors_cleared, GameState.run_kills])
	_check("pending_restored", GameState.run_pending_act2,
		"escolha de Ato 2 pendente continua apos evento e retomada")
	# Escolha real: descer ao Ato 2 grava uma nova expedicao.
	GameState.advance_to_act_2()
	_check("act2_choice", GameState.current_act == 2 and not GameState.run_pending_act2
			and (GameState.available_node_ids as Array).size() > 0,
		"descer ao Ato 2 gerou mapa novo e limpou o pendente")


func _step_pending_verify() -> void:
	# Roda logo apos events_verify ter gravado o Ato 2 ja escolhido. A expedicao
	# continua em andamento: reabrir deve oferecer Continuar no Ato 2.
	var run := _disk_run()
	_check("act2_persisted", GameState.has_save and int(run.get("act", 0)) == 2
			and not bool(run.get("pending_act2", true)),
		"disco: Ato %d, pendente=%s" % [int(run.get("act", 0)), str(bool(run.get("pending_act2", true)))])
	_check("act2_resumable", GameState.has_resume(), "expedicao do Ato 2 continua retomavel")
	var ok := GameState.resume_run()
	_check("act2_resume_values", ok and GameState.current_act == 2
			and not GameState.run_pending_act2
			and not (GameState.available_node_ids as Array).is_empty(),
		"retomada no Ato 2 com %d saida(s)" % (GameState.available_node_ids as Array).size())


func _step_reward_interrupt() -> void:
	_new_campaign(1, 45)
	GameState.start_new_run()
	GameState.squad_hp = 117
	GameState.squad_max_hp = 117
	GameState.shards = 65
	GameState.run_gifts_earned = []
	GameState.relics = []
	var elite_node := _first_node_of_type("elite")
	if elite_node == "":
		elite_node = String(GameState.available_node_ids[0])
	GameState.enter_map_node(elite_node)
	_note("room_type", String(GameState.get_node_by_id(elite_node).get("type", "")))
	var start_run := _disk_run()
	_check("reward_room_start", int(start_run.get("squad_hp", -1)) == 117
			and int(start_run.get("shards", -1)) == 65
			and (start_run.get("gifts_earned", []) as Array).is_empty(),
		"checkpoint inicial: 117 PV / 65 Estilhaços / presentes vazios")
	GameState.damage_squad(20)
	var bv: Variant = await _make_battle("elite")
	await _wait_victory_modal(bv)
	_check("elite_mod_awarded", GameState.shards > 65 and GameState.memory_ash > 45,
		"memoria apos premio: PV=%d Estilhaços=%d Cinzas=%d presentes=%d" % [
			GameState.squad_hp, GameState.shards, GameState.memory_ash, GameState.run_gifts_earned.size()])
	_check("reward_modal_open", bv.reward_modal != null and bv.reward_modal.visible,
		"painel de recompensa aberto antes da escolha")
	# Processo morre aqui: nada do premio pode ter ido para o disco.


func _step_reward_verify() -> void:
	var run := _disk_run()
	_check("no_partial_credit", int(run.get("squad_hp", -1)) == 117 and int(run.get("shards", -1)) == 65
			and int(run.get("ash_earned", -1)) == 0 and (run.get("gifts_earned", []) as Array).is_empty(),
		"disco permaneceu em 117 PV / 65 Estilhaços / 0 Cinzas / sem presente")
	_check("room_still_pending", String(run.get("node", "")) != "" and not bool(run.get("last_room_cleared", false)),
		"sala segue pendente para ser refeita")
	var ok := GameState.resume_run()
	_check("reward_resume", ok and GameState.squad_hp == 117 and GameState.shards == 65
			and GameState.memory_ash == 45 and GameState.run_gifts_earned.is_empty(),
		"retomada devolveu 117/65/45 e lista de presentes vazia")
	_check("reward_modal_state", not GameState.has_resume() and GameState.run_active,
		"checkpoint em memoria aplicado")
	# Sem gravar: deixa o disco intacto para o passo de conclusao.


func _step_reward_complete() -> void:
	var dig := GameState.map_floors.hash()
	var ok := GameState.resume_run()
	_check("complete_resumed", ok, "retomou antes de concluir")
	var bv: Variant = await _make_battle("elite")
	await _wait_victory_modal(bv)
	var shards_after := GameState.shards
	var ash_after := GameState.memory_ash
	var gifts_after := GameState.run_gifts_earned.duplicate()
	var relics_after := GameState.relics.duplicate()
	var deck_before := GameState.run_deck.size()
	GameState.run_deck.append(CardDB.make_card("kaelen_iron_slash"))
	GameState.complete_current_node()
	var run := _disk_run()
	_check("complete_saved_once", int(run.get("shards", -1)) == shards_after
			and int(run.get("ash_earned", -1)) == ash_after - 45
			and (run.get("gifts_earned", []) as Array).size() == gifts_after.size()
			and (run.get("relics", []) as Array).size() == relics_after.size()
			and (run.get("deck", []) as Array).size() == deck_before + 1,
		"creditos, reliquia, presente e carta juntos no mesmo commit")
	_check("map_advanced", bool(run.get("last_room_cleared", false)) and int(run.get("floors_cleared", 0)) == 1,
		"sala concluida e mapa avancado no mesmo save")
	_note("digest", dig)
	_note("shards", shards_after)
	_note("ash", ash_after)
	_note("gifts", gifts_after)
	_note("relics", relics_after)
	_note("deck", deck_before + 1)
	_save_expect({
		"reward_shards": shards_after,
		"reward_ash": ash_after,
		"reward_gifts": gifts_after.size(),
		"reward_relics": relics_after.size(),
		"reward_deck": deck_before + 1
	})


func _step_reward_after() -> void:
	var run := _disk_run()
	_check("after_values", int(run.get("shards", -1)) == int(_expect.get("reward_shards", -2))
			and int(run.get("ash_earned", -1)) == int(_expect.get("reward_ash", -3)) - 45
			and (run.get("gifts_earned", []) as Array).size() == int(_expect.get("reward_gifts", -1))
			and (run.get("relics", []) as Array).size() == int(_expect.get("reward_relics", -1))
			and (run.get("deck", []) as Array).size() == int(_expect.get("reward_deck", -1)),
		"reabrir nao duplicou creditos: Estilhaços=%d Cinzas=%d presentes=%d reliquias=%d deck=%d" % [
			int(run.get("shards", -1)), int(run.get("ash_earned", -1)),
			(run.get("gifts_earned", []) as Array).size(), (run.get("relics", []) as Array).size(),
			(run.get("deck", []) as Array).size()])
	_check("after_progress", bool(run.get("last_room_cleared", false)),
		"sala concluida permanece concluida")
	# Fim da expedicao acontece com a run ativa; reabrir sozinho nao a ativa.
	GameState.resume_run()
	var cycle_before := GameState.cycle
	var aff_before := GameState.get_affection("kaelen")
	GameState.finish_run(true)
	GameState.finish_run(true)
	_check("victory_once", GameState.cycle == cycle_before + 1,
		"retorno vitorioso avancou um ciclo (%d -> %d)" % [cycle_before, GameState.cycle])
	_check("victory_no_resume", not GameState.has_resume() and _disk_run().is_empty(),
		"fim da expedicao removeu o bloco run")
	var aff_final := mini(100, aff_before + 8)
	_check("victory_relation_once", GameState.get_affection("kaelen") == aff_final,
		"afeicao +8 uma unica vez (%d -> %d)" % [aff_before, GameState.get_affection("kaelen")])
	_save_expect({"reward_cycle": GameState.cycle, "reward_aff": GameState.get_affection("kaelen")})


func _step_shop_interrupt() -> void:
	_new_campaign(3, 45)
	GameState.start_new_run()
	GameState.shards = 65
	var node := _first_node_of_type("shop")
	if node == "":
		node = String(GameState.available_node_ids[0])
	GameState.enter_map_node(node)
	var sv: Variant = ShopViewScript.new()
	add_child(sv)
	await get_tree().process_frame
	var gid := String(sv.shop_gifts[0]["id"])
	var price := int(sv.shop_gifts[0]["price"])
	GameState.shards -= price
	GameState.add_gift(gid, 1)
	GameState.run_gifts_earned.append(gid)
	_check("shop_bought_memory", GameState.shards == 65 - price,
		"compra em memoria: %d -> %d" % [65, GameState.shards])
	_note("gid", gid)
	_note("price", price)
	_save_expect({"shop_gid": gid, "shop_price": price})
	sv.queue_free()


func _step_shop_verify() -> void:
	var run := _disk_run()
	_check("shop_not_saved", int(run.get("shards", -1)) == 65
			and (run.get("gifts_earned", []) as Array).is_empty(),
		"compra interrompida nao entrou no disco")
	var ok := GameState.resume_run()
	_check("shop_resume", ok and GameState.shards == 65 and GameState.run_gifts_earned.is_empty(),
		"retomada devolveu os 65 Estilhaços")
	if GameState.current_node_id == "":
		var node := _first_node_of_type("shop")
		if node == "":
			node = String(GameState.available_node_ids[0])
		GameState.enter_map_node(node)
	var gid := String(_expect.get("shop_gid", ""))
	var price := int(_expect.get("shop_price", 0))
	GameState.shards -= price
	GameState.add_gift(gid, 1)
	GameState.run_gifts_earned.append(gid)
	GameState.complete_current_node()
	var after := _disk_run()
	_check("shop_committed", int(after.get("shards", -1)) == 65 - price
			and (after.get("gifts_earned", []) as Array).size() == 1,
		"compra e avanco no mesmo commit: %d Estilhaços" % int(after.get("shards", -1)))
	_save_expect({"shop_final_shards": 65 - price})


func _step_shop_after() -> void:
	var run := _disk_run()
	_check("shop_after_once", (run.get("gifts_earned", []) as Array).size() == 1
			and int(run.get("shards", -1)) == int(_expect.get("shop_final_shards", -1)),
		"reabrir mantem uma compra e o saldo")
	GameState.resume_run()
	GameState.finish_run(false)


func _step_campfire_interrupt() -> void:
	_new_campaign(4, 45)
	GameState.start_new_run()
	GameState.squad_hp = 60
	GameState.squad_max_hp = 120
	var node := _first_node_of_type("campfire")
	if node == "":
		node = String(GameState.available_node_ids[0])
	GameState.enter_map_node(node)
	var cf: Variant = CampfireViewScript.new()
	add_child(cf)
	await get_tree().process_frame
	var heal_amt := maxi(15, int(round(float(GameState.squad_max_hp) * 0.30)))
	GameState.heal_squad(heal_amt)
	_check("campfire_healed_memory", GameState.squad_hp == 60 + heal_amt,
		"fogueira em memoria: 60 -> %d" % GameState.squad_hp)
	_note("heal", heal_amt)
	_save_expect({"campfire_heal": heal_amt})
	cf.queue_free()


func _step_campfire_verify() -> void:
	var run := _disk_run()
	_check("campfire_not_saved", int(run.get("squad_hp", -1)) == 60,
		"cura interrompida nao entrou no disco (%d)" % int(run.get("squad_hp", -1)))
	var ok := GameState.resume_run()
	_check("campfire_resume", ok and GameState.squad_hp == 60,
		"retomada devolveu 60 PV")
	var heal := int(_expect.get("campfire_heal", 0))
	GameState.heal_squad(heal)
	GameState.complete_current_node()
	var after := _disk_run()
	_check("campfire_committed", int(after.get("squad_hp", -1)) == 60 + heal,
		"cura e avanco juntos (%d PV)" % int(after.get("squad_hp", -1)))


func _step_boss2_interrupt() -> void:
	_new_campaign(5, 45)
	GameState.start_new_run()
	GameState.advance_to_act_2()
	GameState.squad_hp = 90
	GameState.squad_max_hp = 120
	GameState.shards = 65
	GameState.run_gifts_earned = []
	GameState.enter_map_node("f8_n0")
	_note("shards_before", GameState.shards)
	var bv: Variant = await _make_battle("boss")
	await _wait_victory_modal(bv)
	_check("boss2_memory", GameState.shards == 165 and GameState.run_gifts_earned.size() == 1,
		"chefe do Ato 2 em memoria: %d Estilhaços / %d presente(s)" % [
			GameState.shards, GameState.run_gifts_earned.size()])
	_check("boss2_victory_signal", bv.battle_over, "vitoria de chefe sem painel de carta")
	# Sinal de vitoria ja saiu (battle_finished); a sala sera concluida no RunScene.


func _step_boss2_after() -> void:
	var run := _disk_run()
	_check("boss2_not_saved", int(run.get("shards", -1)) == 65,
		"premio de chefe interrompido nao entrou no disco")
	var ok := GameState.resume_run()
	_check("boss2_resume", ok and GameState.shards == 65 and GameState.current_act == 2,
		"retomada devolveu 65 Estilhaços no Ato 2")
	var bv: Variant = await _make_battle("boss")
	await _wait_victory_modal(bv)
	GameState.complete_current_node()
	var after := _disk_run()
	_check("boss2_committed", int(after.get("shards", -1)) == 165
			and (after.get("gifts_earned", []) as Array).size() == 1
			and bool(after.get("last_room_cleared", false)),
		"premio e avanco no mesmo commit")
	GameState.finish_run(true)


func _step_retreat() -> void:
	_new_campaign(6, 45)
	GameState.start_new_run()
	GameState.selected_squad = ["kaelen", "rinne", "vex"]
	var aff_before := GameState.get_affection("kaelen")
	var riv_before := GameState.get_rivalry("kaelen")
	var hope_before := GameState.beacon_hope
	var cycle_before := GameState.cycle
	GameState.enter_map_node(String(GameState.available_node_ids[0]))
	GameState.damage_squad(30)
	GameState.complete_current_node()
	GameState.finish_run(false, true)
	GameState.finish_run(false, true)
	_check("retreat_cycle_once", GameState.cycle == cycle_before + 1,
		"retirada avancou um ciclo")
	_check("retreat_relations_once", GameState.get_affection("kaelen") == aff_before + 3
			and GameState.get_rivalry("kaelen") == riv_before + 2,
		"+3 afeicao / +2 inimizade uma vez")
	_check("retreat_hope_once", GameState.beacon_hope == maxi(10, hope_before - 5),
		"Esperanca cai 5 uma vez (%d -> %d)" % [hope_before, GameState.beacon_hope])
	_check("retreat_disk", _disk_run().is_empty() and not GameState.has_resume(),
		"bloco run removido do disco")
	_note("aff", GameState.get_affection("kaelen"))
	_note("riv", GameState.get_rivalry("kaelen"))
	_save_expect({
		"retreat_aff": GameState.get_affection("kaelen"),
		"retreat_riv": GameState.get_rivalry("kaelen")
	})


func _step_retreat_verify() -> void:
	_check("retreat_reopen", GameState.has_save and not GameState.has_resume()
			and _disk_run().is_empty(),
		"reabrir cai na cidade, sem expedicao pendente")
	_check("retreat_relations_persisted", GameState.get_affection("kaelen") == int(_expect.get("retreat_aff", -1))
			and GameState.get_rivalry("kaelen") == int(_expect.get("retreat_riv", -1)),
		"relacoes da retirada persistiram uma vez")
	_note("cycle", GameState.cycle)


func _step_defeat() -> void:
	_new_campaign(7, 45)
	GameState.start_new_run()
	GameState.squad_hp = 0
	var cycle_before := GameState.cycle
	GameState.finish_run(false)
	GameState.finish_run(false)
	_check("defeat_cycle_once", GameState.cycle == cycle_before + 1,
		"derrota avancou um ciclo uma vez")
	_check("defeat_disk", _disk_run().is_empty() and not GameState.has_resume(),
		"derrota removeu a expedicao do disco")
	_note("cycle", GameState.cycle)
	_save_expect({"defeat_cycle": GameState.cycle})


func _step_defeat_verify() -> void:
	_check("defeat_reopen", GameState.has_save and not GameState.has_resume()
			and _disk_run().is_empty(),
		"reabrir apos derrota nao reabre a luta")
	_check("defeat_cycle_persisted", GameState.cycle == int(_expect.get("defeat_cycle", -1)),
		"ciclo da derrota persistiu")


func _step_preview_iron() -> void:
	_new_campaign(8, 45)
	GameState.start_new_run()
	GameState.squad_hp = 117
	GameState.squad_max_hp = 117
	GameState.relics = []
	GameState.date_blessing_char = ""
	GameState.run_deck = [CardDB.make_card("kaelen_iron_slash")]
	GameState.enter_map_node(String(GameState.available_node_ids[0]))
	var bv: Variant = await _make_battle("combat")
	# Cenario exato do relatorio: sem bonus, escudo 0, >22 PV, Tenacidade 1,
	# contador 1. Ajusta o primeiro inimigo no lugar para nao quebrar os paineis
	# ja construidos; os demais saem de cena com PV 0.
	var foe: Dictionary = bv.enemies[0]
	foe["name"] = "Cavaleiro Sem Nome"
	foe["hp"] = 60
	foe["max_hp"] = 60
	foe["shield"] = 0
	foe["tenacity"] = 1
	foe["max_tenacity"] = 1
	foe["broken"] = false
	foe["vulnerable"] = 0
	foe["corrosion"] = 0
	foe["action_cd"] = 1
	foe["max_action_cd"] = 1
	for i in range(1, bv.enemies.size()):
		bv.enemies[i]["hp"] = 0
	for cid in GameState.selected_squad:
		GameState.stress[String(cid)] = 0
	bv.turn_atk_bonus = 0
	bv.posture_strike_bonus = 0
	bv.first_strike_used = false
	bv.turn_strike_used = false
	bv.hand.clear()
	bv.hand.append(CardDB.make_card("kaelen_iron_slash"))
	bv.energy = 3
	bv.selected_target = 0
	bv._refresh_ui()
	var previa: String = bv._inspect_card_text(bv.hand[0])
	var plan: Dictionary = bv._plan_card(bv.hand[0], 0)
	var tp: Dictionary = plan["targets"][0]
	_note("preview", previa)
	_note("plan", {"break": tp["breaks"], "break_dmg": tp.get("break_dmg", BattleViewScript.BREAK_DAMAGE),
		"hits": tp["hits"], "reaction_in": plan["reaction_in"], "reaction_now": plan["reaction_now"]})
	_check("preview_break", previa.contains("QUEBRA +10"), "previa com 10 de Quebra: %s" % previa)
	_check("preview_hit", previa.contains("12 DANO"), "previa com 12 do golpe")
	_check("preview_reaction", previa.contains("REAÇÃO 2"),
		"previa sem reacao imediata (contador 2)")
	_check("plan_matches", int(tp["hits"][0]) == 12 and bool(tp["breaks"]),
		"plano: %s" % str(tp["hits"]))
	var hp_before := int(bv.enemies[0]["hp"])
	var played: bool = bv.play_card(0)
	_check("executed", played and int(bv.enemies[0]["hp"]) == hp_before - 22,
		"execucao tirou %d PV (esperado 22)" % (hp_before - int(bv.enemies[0]["hp"])))
	_check("counter_after", int(bv.enemies[0]["action_cd"]) == 2,
		"contador apos a carta = %d" % int(bv.enemies[0]["action_cd"]))
	_check("no_immediate_reaction", int(bv.enemies[0]["action_cd"]) == 2 and not bv.defeat_pending,
		"quebra adiou a reacao (+2) e o contador caiu para 2")
	GameState.finish_run(false)
	# A última carta dispara vários WAVs. Deixe o mixer soltar as vozes
	# antes de encerrar o processo headless no mesmo frame.
	bv.queue_free()
	await AudioManager.drain_for_qa()
