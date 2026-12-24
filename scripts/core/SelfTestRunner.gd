extends Control

const TownScenePacked = preload("res://scenes/TownScene.tscn")
const RunScenePacked = preload("res://scenes/RunScene.tscn")
const BattleViewScript = preload("res://scripts/ui/BattleView.gd")
const EventViewScript = preload("res://scripts/ui/EventView.gd")
const CampfireViewScript = preload("res://scripts/ui/CampfireView.gd")
const ShopViewScript = preload("res://scripts/ui/ShopView.gd")

var steps: Array = []


func _ready() -> void:
	call_deferred("_run_suite")


func _add(step_name: String, ok: bool, detail: String) -> void:
	steps.append({"step": step_name, "passed": ok, "detail": detail})
	print("SELFTEST_STEP ", steps.size(), " ", step_name, " ", ok)


func _run_suite() -> void:
	# 1. TownScene (4 abas, Construcao de Distrito, Encontro/Date Sim e Save/Load)
	GameState.reset_campaign()
	GameState.set_master_volume(0.35)
	GameState.battle_speed = 1.8
	GameState.save_game()
	var town := TownScenePacked.instantiate()
	add_child(town)
	await get_tree().process_frame
	for t_idx in [1, 2, 3, 0]:
		town._switch_tab(t_idx)
		await get_tree().process_frame
	town.queue_free()

	var built_ok := GameState.upgrade_building("memory_forge")
	var forge_lvl := GameState.get_building_level("memory_forge")
	var date_scene := TownDB.get_date_scene_for("sera", 30, 10)
	GameState.date_blessing_char = "sera"
	GameState.dated_this_cycle = true

	var aff_before := GameState.get_affection("kaelen")
	GameState.modify_relation("kaelen", 10, 0)
	var gift_ok := GameState.consume_gift("cafe_preto")
	var react := TownDB.get_gift_reaction("kaelen", "cafe_preto")
	GameState.modify_relation("kaelen", int(react["aff"]), int(react["riv"]))
	var loaded_ok := GameState.load_save()
	var settings_ok := absf(GameState.master_volume - 0.35) < 0.001 and absf(GameState.battle_speed - 1.8) < 0.001
	_add("town_build_and_datesim",
		built_ok and forge_lvl == 1 and not date_scene.is_empty() and gift_ok and loaded_ok and settings_ok and GameState.date_blessing_char == "sera",
		"Forge lvl=%d, Date=sera, Kaelen aff %d->%d, save/load=%s, vol=%.2f speed=%.1f" % [
			forge_lvl, aff_before, GameState.get_affection("kaelen"), str(loaded_ok),
			GameState.master_volume, GameState.battle_speed])

	# 2. Mapa ramificado, Bonus da Forja & RunScene
	GameState.selected_squad = ["kaelen", "sera", "vex"]
	GameState.start_new_run()
	var upgraded_cnt := 0
	for c in GameState.run_deck:
		if bool(c.get("upgraded", false)):
			upgraded_cnt += 1
	var run_sc := RunScenePacked.instantiate()
	add_child(run_sc)
	await get_tree().process_frame
	var map_ok := GameState.map_floors.size() == 8 and GameState.shards == 85 and upgraded_cnt == 1
	var first_id := String(GameState.available_node_ids[0])
	GameState.enter_map_node(first_id)
	run_sc.queue_free()
	_add("map_and_forge_bonus", map_ok and GameState.current_floor == 1,
		"Floors=%d, shards=%d, upgraded_by_forge=%d" % [GameState.map_floors.size(), GameState.shards, upgraded_cnt])

	# 3. Salas nao-combate + AudioManager
	AudioManager.play("ui_click")
	var ev := EventViewScript.new()
	add_child(ev)
	await get_tree().process_frame
	ev._resolve("calm")
	ev.queue_free()

	var cf := CampfireViewScript.new()
	add_child(cf)
	await get_tree().process_frame
	cf.queue_free()

	var sh := ShopViewScript.new()
	add_child(sh)
	await get_tree().process_frame
	sh.queue_free()
	_add("rooms_and_audio", AudioManager.sfx_streams.size() >= 10 and AudioManager.sfx_streams.has("cutin") and AudioManager.sfx_streams.has("relic_tap"),
		"EventView, CampfireView, ShopView e %d streams de audio OK" % AudioManager.sfx_streams.size())

	# 4. Combate (Bencao do Encontro +1 compra, Estresse/Colapso, e Transicao Ato 1 -> Ato 2)
	var bv: Control = BattleViewScript.new()
	bv.room_type = "combat"
	add_child(bv)
	await get_tree().process_frame

	var hand_cnt: int = bv.hand.size() # 6 cartas (5 base + 1 da Bencao do Encontro com Sera!)
	var enemy_hp_before: int = 0
	for e in bv.enemies:
		enemy_hp_before += int(e["hp"])

	var played := false
	for i in range(bv.hand.size()):
		if int(bv.hand[i]["damage"]) > 0 and bv._effective_card_cost(bv.hand[i]) <= bv.energy:
			played = bv.play_card(i)
			if played:
				break

	var enemy_hp_after: int = 0
	for e in bv.enemies:
		enemy_hp_after += int(e["hp"])

	bv._apply_stress_to_char("kaelen", 100)
	var bd_ok := GameState.is_in_breakdown("kaelen")
	bv.end_turn()
	bv.queue_free()

	# 5. Mecanicas CZN: Ego Skill, Tenacidade/WEAK e Contador de Acao
	GameState.reduce_all_stress(100, true)
	var bv_czn: Control = BattleViewScript.new()
	bv_czn.room_type = "elite"
	add_child(bv_czn)
	await get_tree().process_frame
	bv_czn.ego_points = 7
	var ten_before: int = int(bv_czn.enemies[0]["tenacity"])
	var hp0: int = int(bv_czn.enemies[0]["hp"])
	var ego_ok: bool = bv_czn.use_ego_skill("kaelen")
	var ep_after: int = bv_czn.ego_points
	var ten_after: int = int(bv_czn.enemies[0]["tenacity"])
	var cd_before: int = int(bv_czn.enemies[0]["action_cd"]) if int(bv_czn.enemies[0]["hp"]) > 0 else -1
	bv_czn._damage_tenacity(0, 99)
	var broke: bool = bool(bv_czn.enemies[0].get("broken", false)) or int(bv_czn.enemies[0]["hp"]) <= 0
	bv_czn.queue_free()
	_add("czn_ego_tenacity", ego_ok and ep_after < 7 and ten_after < ten_before and int(bv_czn.enemies[0]["hp"]) < hp0 and broke,
		"Ego OK=%s, EP 7->%d, Tenacity %d->%d, Broken=%s, CD=%d" % [str(ego_ok), ep_after, ten_before, ten_after, str(broke), cd_before])

	# Avancar para o Ato 2 e testar Boss do Ato 2
	GameState.advance_to_act_2()
	var bv_act2: Control = BattleViewScript.new()
	bv_act2.room_type = "boss"
	add_child(bv_act2)
	await get_tree().process_frame
	var act2_boss_name := String(bv_act2.enemies[0]["name"])
	var act2_max_ep: int = bv_act2.max_energy
	bv_act2.queue_free()

	var cyc_before := GameState.cycle
	GameState.finish_run(true)
	var cyc_after := GameState.cycle

	_add("combat_and_act2",
		hand_cnt == 6 and played and enemy_hp_after < enemy_hp_before and bd_ok and GameState.current_act == 2 and act2_boss_name == "Soberano do Eclipse" and act2_max_ep == 4 and cyc_after == cyc_before + 1,
		"DateDraw=%d, enemyHP %d->%d, breakdown=%s, Act2Boss='%s', Act2MaxPA=%d, cycle %d->%d" % [
			hand_cnt, enemy_hp_before, enemy_hp_after, str(bd_ok), act2_boss_name, act2_max_ep, cyc_before, cyc_after
		])

	# 6. Assets visuais exclusivos dos Atos (cenario do Ato 1 + elenco do Ato 2 e inimigos proprios do Ato 1)
	var act_assets_ok := ThemeUI.load_tex_safe("res://assets/backgrounds/obsidian_rift.webp") != null \
		and ThemeUI.load_tex_safe("res://assets/enemies/sovereign_eclipse.png") != null \
		and ThemeUI.load_tex_safe("res://assets/enemies/eclipse_inquisitor.png") != null \
		and ThemeUI.load_tex_safe("res://assets/enemies/abyss_devourer.png") != null \
		and ThemeUI.load_tex_safe("res://assets/enemies/acolito_da_fenda.png") != null \
		and ThemeUI.load_tex_safe("res://assets/enemies/sentinela_oca.png") != null \
		and ThemeUI.load_tex_safe("res://assets/enemies/predador_da_espiral.png") != null \
		and ThemeUI.load_tex_safe("res://assets/enemies/eco_rastejante.png") != null \
		and ThemeUI.load_tex_safe("res://assets/enemies/horror_da_mare.png") != null \
		and ThemeUI.load_tex_safe("res://assets/enemies/guardiao_do_abismo.png") != null \
		and ThemeUI.load_tex_safe("res://assets/enemies/abissal_sentinela_oca.png") != null \
		and ThemeUI.load_tex_safe("res://assets/enemies/abissal_eco_rastejante.png") != null \
		and ThemeUI.load_tex_safe("res://assets/enemies/abissal_predador_da_espiral.png") != null \
		and ThemeUI.load_tex_safe("res://assets/enemies/abissal_horror_da_mare.png") != null \
		and ThemeUI.load_tex_safe("res://assets/enemies/cavaleiro_sem_nome.png") != null \
		and ThemeUI.load_tex_safe("res://assets/enemies/arauto_da_mare_zero.png") != null \
		and ThemeUI.load_tex_safe("res://assets/events/santuario_chama.webp") != null \
		and ThemeUI.load_tex_safe("res://assets/events/relicario_partido.webp") != null \
		and ThemeUI.load_tex_safe("res://assets/events/espelho_kurogane.webp") != null \
		and ThemeUI.load_tex_safe("res://assets/events/poco_moedas.webp") != null \
		and ThemeUI.load_tex_safe("res://assets/events/cisterna_ecos.webp") != null \
		and ThemeUI.load_tex_safe("res://assets/events/forja_quebrada.webp") != null \
		and ThemeUI.load_tex_safe("res://assets/events/ponte_ossos.webp") != null \
		and ThemeUI.load_tex_safe("res://assets/events/coro_submerso.webp") != null \
		and ThemeUI.load_tex_safe("res://assets/events/trono_vazio.webp") != null \
		and ThemeUI.load_tex_safe("res://assets/events/mare_pensa.webp") != null \
		and ThemeUI.load_tex_safe("res://assets/events/procissao_sal.webp") != null \
		and ThemeUI.load_tex_safe("res://assets/events/leiloeiro_cego.webp") != null \
		and ThemeUI.load_tex_safe("res://assets/events/farol_afogado.webp") != null \
		and ThemeUI.load_tex_safe("res://assets/icon/icon_192.png") != null \
		and ThemeUI.load_tex_safe("res://assets/icon/icon_432_fg.png") != null \
		and ThemeUI.load_tex_safe("res://assets/icon/icon_432_bg.png") != null \
		and ThemeUI.load_tex_safe("res://assets/icon/icon_432_mono.png") != null \
		and ThemeUI.load_tex_safe("res://assets/backgrounds/run_summary.webp") != null \
		and ThemeUI.act_background(1) != null and ThemeUI.act_background(2) != null
	_add("act_visual_assets", act_assets_ok,
		"Fenda de Obsidiana, elenco do Ato 2 e Acólito/Sentinela/Predador/Eco do Ato 1 carregados")

	# 7. Pool de eventos por run: nao repete dentro da mesma run e reseta na seguinte
	var ev_script: GDScript = load("res://scripts/ui/EventView.gd")
	var ev_list: Array = []
	if ev_script != null:
		ev_list = ev_script.get_script_constant_map().get("EVENTS", [])
	var ev_total := ev_list.size()
	var act2_count := 0
	for ev_item in ev_list:
		if int((ev_item as Dictionary).get("act", 0)) == 2:
			act2_count += 1
	GameState.start_new_run()
	GameState.run_event_seen = range(ev_total)
	var ev_visited := GameState.run_event_seen.size()
	GameState.start_new_run()
	var ev_pool_ok := GameState.run_event_seen.is_empty()
	_add("event_pool_reset", ev_pool_ok and ev_total >= 13,
		"%d eventos no pool; run_event_seen com %d entradas zerado ao iniciar nova run" % [ev_total, ev_visited])
	_add("event_act_filter", act2_count >= 4,
		"%d eventos exclusivos do Ato 2" % act2_count)

	# 8. Reliquia de escudo por turno registrada no banco e somando com o Rosario
	var seal_ok := TownDB.RELICS.has("salt_seal") \
		and String(TownDB.RELICS["salt_seal"].get("desc", "")).contains("+3 de Escudo")
	var prev_relics := GameState.relics.duplicate()
	GameState.relics = ["salt_seal"]
	var sh_seal := GameState.turn_start_shield()
	GameState.relics = ["salt_seal", "ash_rosary"]
	var sh_both := GameState.turn_start_shield()
	GameState.relics = prev_relics
	_add("relic_salt_seal", seal_ok and sh_seal == 3 and sh_both == 7,
		"Selo de Sal: escudo por turno 3 sozinho, 7 com Rosário de Cinzas")

	# 9. Reliquias passivas: Coracao Seco (+PV Max) e Estilhaco de Espelho (+compra)
	var prev_hp_max := GameState.squad_max_hp
	var prev_hp := GameState.squad_hp
	GameState.relics.erase("withered_heart")
	GameState.add_relic("withered_heart")
	var heart_gain := GameState.squad_max_hp - prev_hp_max
	GameState.relics.erase("mirror_shard")
	var draw_before := GameState.turn_bonus_draw()
	GameState.add_relic("mirror_shard")
	var draw_after := GameState.turn_bonus_draw()
	GameState.relics.erase("mirror_shard")
	GameState.relics.erase("withered_heart")
	GameState.squad_max_hp = prev_hp_max
	GameState.squad_hp = prev_hp
	_add("relic_passives", heart_gain == 6 and draw_before == 0 and draw_after == 1,
		"Coração Seco +%d PV Máx.; Estilhaço compra %d -> %d" % [heart_gain, draw_before, draw_after])

	# 10. Reliquias de combate: Lanterna (+8 no 1o ataque), Dente de Vidro (+4 custo 0) e Lagrimas (+8 cura)
	var prev_relics2 := GameState.relics.duplicate()
	GameState.relics = ["grave_lantern", "glass_tooth", "salt_tears"]
	var gs_first := GameState.first_strike_bonus()
	var gs_zero := GameState.card_cost_bonus(0)
	var gs_two := GameState.card_cost_bonus(2)
	var gs_heal := GameState.post_battle_heal()
	GameState.relics = ["lantern_shard"]
	var gs_heal_old := GameState.post_battle_heal()
	GameState.relics = ["lantern_shard", "salt_tears"]
	var gs_heal_both := GameState.post_battle_heal()
	GameState.relics = prev_relics2
	_add("relic_combat_passives", gs_first == 8 and gs_zero == 4 and gs_two == 0 \
		and gs_heal == 8 and gs_heal_old == 10 and gs_heal_both == 18,
		"Lanterna +%d dano; Dente +%d (custo 0) / +%d (custo 2); Lágrimas cura %d/%d/%d"
			% [gs_first, gs_zero, gs_two, gs_heal, gs_heal_old, gs_heal_both])

	# 11. Calice Rachado (+4 no 1o ataque do turno) e pesos do mercador
	var prev_relics3 := GameState.relics.duplicate()
	GameState.relics = ["cracked_chalice"]
	var gs_turn := GameState.turn_strike_bonus()
	GameState.relics = prev_relics3
	var w_crown := TownDB.relic_weight("eclipse_crown")
	var w_ring := TownDB.relic_weight("covenant_ring")
	var w_norm := TownDB.relic_weight("obsidian_fang")
	_add("relic_turn_bonus", gs_turn == 4 and w_crown == 1 and w_ring == 2 and w_norm == 3,
		"Cálice +%d dano/turno; pesos chefe %d/%d vs %d" % [gs_turn, w_crown, w_ring, w_norm])

	# 12. Coroa de Espinhos: +1 dano por 15 de Estresse medio, teto +4
	var prev_relics4 := GameState.relics.duplicate()
	var prev_stress := GameState.stress.duplicate()
	GameState.relics = ["thorn_crown"]
	for cid5 in GameState.selected_squad:
		GameState.stress[String(cid5)] = 30
	var th_low := GameState.stress_damage_bonus()
	for cid6 in GameState.selected_squad:
		GameState.stress[String(cid6)] = 90
	var th_cap := GameState.stress_damage_bonus()
	GameState.relics = []
	var th_none := GameState.stress_damage_bonus()
	GameState.relics = prev_relics4
	GameState.stress = prev_stress
	_add("relic_stress_scaling", th_low == 2 and th_cap == 4 and th_none == 0,
		"Coroa de Espinhos +%d (estresse 30) / +%d (teto) / +%d (sem relíquia)" % [th_low, th_cap, th_none])

	# 13. Manto de Nevoa: escudo por turno escala com Estresse medio e soma com o Selo
	var prev_relics5 := GameState.relics.duplicate()
	var prev_stress2 := GameState.stress.duplicate()
	GameState.relics = ["veil_mantle"]
	for cid7 in GameState.selected_squad:
		GameState.stress[String(cid7)] = 40
	var vm_low := GameState.turn_start_shield()
	for cid8 in GameState.selected_squad:
		GameState.stress[String(cid8)] = 200
	var vm_cap := GameState.turn_start_shield()
	GameState.relics = ["veil_mantle", "salt_seal"]
	for cid9 in GameState.selected_squad:
		GameState.stress[String(cid9)] = 40
	var vm_sum := GameState.turn_start_shield()
	GameState.relics = prev_relics5
	GameState.stress = prev_stress2
	_add("relic_stress_shield", vm_low == 2 and vm_cap == 5 and vm_sum == 5,
		"Manto de Névoa escudo %d (estresse 40) / %d (teto) / %d (com Selo)" % [vm_low, vm_cap, vm_sum])

	# 14. Toda carta do CardDB tem arte em assets/cards
	var missing_art: Array = []
	for cid_art in CardDB.CARDS.keys():
		if not ResourceLoader.exists("res://assets/cards/%s.webp" % String(cid_art)):
			missing_art.append(String(cid_art))
	_add("card_art_assets", missing_art.is_empty(),
		"%d cartas com arte%s" % [CardDB.CARDS.size(),
			"" if missing_art.is_empty() else " — faltam: " + ", ".join(missing_art)])

	# 15. Toda relíquia do TownDB tem ícone em assets/relics
	var missing_relic: Array = []
	for rk_art in TownDB.RELICS.keys():
		if not ResourceLoader.exists("res://assets/relics/%s.webp" % String(rk_art)):
			missing_relic.append(String(rk_art))
	_add("relic_art_assets", missing_relic.is_empty(),
		"%d relíquias com ícone%s" % [TownDB.RELICS.size(),
			"" if missing_relic.is_empty() else " — faltam: " + ", ".join(missing_relic)])

	# 16. Ícones de status (Estresse, Escudo, Vulnerável, Corrosão, Ataque, Cura, Energia, Ego)
	var status_ids := ["stress", "shield", "vulnerable", "corrosion", "attack", "heal", "energy", "ego"]
	var missing_status: Array = []
	for sid in status_ids:
		if not ResourceLoader.exists("res://assets/status/%s.webp" % String(sid)):
			missing_status.append(String(sid))
	_add("status_art_assets", missing_status.is_empty(),
		"%d ícones de status%s" % [status_ids.size(),
			"" if missing_status.is_empty() else " — faltam: " + ", ".join(missing_status)])

	# 17. Integridade do save: roundtrip, backup assume quando o principal quebra
	# e arquivo ausente nao vira campanha nova.
	GameState.save_path = "user://selftest_save.json"
	var main_path: String = GameState.save_path
	var bak_path: String = main_path + ".bak"
	DirAccess.remove_absolute(main_path)
	DirAccess.remove_absolute(bak_path)
	GameState.reset_campaign()
	GameState.cycle = 7
	GameState.memory_ash = 123
	GameState.selected_squad = ["sera", "rinne", "vex"]
	var wrote := GameState.save_game()
	var wrote_bak := GameState.save_game()
	GameState.cycle = 1
	GameState.memory_ash = 0
	var loaded := GameState.load_save()
	var round_ok := wrote and wrote_bak and loaded \
		and GameState.cycle == 7 and GameState.memory_ash == 123 \
		and GameState.selected_squad == ["sera", "rinne", "vex"]
	var f_bad := FileAccess.open(main_path, FileAccess.WRITE)
	if f_bad != null:
		f_bad.store_string("{ isso nao e json")
		f_bad.close()
	GameState.cycle = 1
	var recovered := GameState.load_save()
	var backup_ok := recovered and GameState.cycle == 7 and GameState.save_issue != ""
	DirAccess.remove_absolute(main_path)
	DirAccess.remove_absolute(bak_path)
	for nome in DirAccess.get_files_at("user://"):
		if String(nome).begins_with("selftest_save.json.corrupt-"):
			DirAccess.remove_absolute("user://" + String(nome))
	var ausente := not FileAccess.file_exists(main_path) and not GameState.load_save() \
		and not FileAccess.file_exists(main_path)
	_add("save_integrity", round_ok and backup_ok and ausente,
		"roundtrip=%s backup=%s ausente-nao-grava=%s" % [str(round_ok), str(backup_ok), str(ausente)])

	# 18. Encerramento idempotente: dois finish_run creditam um ciclo so
	var ciclo_antes := GameState.cycle
	var runs_antes := GameState.runs_completed
	GameState.start_new_run()
	GameState.finish_run(false)
	GameState.finish_run(false)
	GameState.finish_run(true)
	var fim_ok := GameState.cycle == ciclo_antes + 1 and GameState.runs_completed == runs_antes + 1
	_add("finish_run_once", fim_ok,
		"Ciclo %d->%d, incursões %d->%d apos tres chamadas" % [
			ciclo_antes, GameState.cycle, runs_antes, GameState.runs_completed])

	# 19. Checkpoint entre salas: queda dentro da sala retoma no inicio dela,
	# com ato, mapa, no, trio, PV, baralho, reliquias e semente iguais.
	GameState.save_path = "user://selftest_cp.json"
	DirAccess.remove_absolute(GameState.save_path)
	DirAccess.remove_absolute(GameState.save_path + ".bak")
	DirAccess.remove_absolute(GameState.save_path + ".tmp")
	GameState.reset_campaign()
	GameState.selected_squad = ["sera", "rinne", "vex"]
	GameState.start_new_run()
	var node_cp := String(GameState.available_node_ids[0])
	GameState.enter_map_node(node_cp)
	var deck_cp := GameState.run_deck.size()
	var seed_cp := GameState.room_seed
	var hp_cp := GameState.squad_hp
	# Simula fechar o processo no meio da sala: memoria muda, disco nao.
	GameState.squad_hp = 1
	GameState.current_act = 2
	GameState.run_deck.clear()
	var reabriu := GameState.load_save()
	var tem_cp := GameState.has_resume()
	var retomou := GameState.resume_run()
	var cp_ok := reabriu and tem_cp and retomou and GameState.run_active \
		and GameState.current_node_id == node_cp and GameState.current_act == 1 \
		and GameState.run_deck.size() == deck_cp and GameState.room_seed == seed_cp \
		and GameState.squad_hp == hp_cp
	_add("run_checkpoint_resume", cp_ok,
		"reabriu=%s resume=%s ato=%d no=%s deck=%d seed=%s hp=%d" % [
			str(reabriu), str(retomou), GameState.current_act, GameState.current_node_id,
			GameState.run_deck.size(), str(GameState.room_seed == seed_cp), GameState.squad_hp])
	GameState.finish_run(true)

	# 20. Colapso atravessa lutas: cada nova batalha repoe dois Ecos, sem somar.
	GameState.selected_squad = ["kaelen", "rinne", "vex"]
	GameState.start_new_run()
	GameState.add_stress("kaelen", 100)
	var bv_bd1: Control = BattleViewScript.new()
	bv_bd1.room_type = "combat"
	add_child(bv_bd1)
	await get_tree().process_frame
	var eco1 := 0
	for pilha1 in [bv_bd1.hand, bv_bd1.draw_pile, bv_bd1.discard_pile, bv_bd1.exhaust_pile]:
		for c1 in pilha1:
			if String((c1 as Dictionary).get("id", "")) == "curse_nightmare_echo":
				eco1 += 1
	bv_bd1.queue_free()
	await get_tree().process_frame
	var bv_bd2: Control = BattleViewScript.new()
	bv_bd2.room_type = "combat"
	add_child(bv_bd2)
	await get_tree().process_frame
	var eco2 := 0
	for pilha2 in [bv_bd2.hand, bv_bd2.draw_pile, bv_bd2.discard_pile, bv_bd2.exhaust_pile]:
		for c2 in pilha2:
			if String((c2 as Dictionary).get("id", "")) == "curse_nightmare_echo":
				eco2 += 1
	bv_bd2.queue_free()
	await get_tree().process_frame
	GameState.reduce_all_stress(100, true)
	_add("breakdown_echoes", GameState.breakdown_echoes_remaining("kaelen") == 0 and eco1 == 2 and eco2 == 2,
		"Ecos na 1a luta=%d, na 2a=%d (devem ser 2 e 2, nao 4)" % [eco1, eco2])

	# 21. Pacto Abissal com 8 cartas: libera a vaga antes de comprar e fecha em 8.
	GameState.selected_squad = ["sera", "rinne", "vex"]
	GameState.start_new_run()
	var bv_pact: Control = BattleViewScript.new()
	bv_pact.room_type = "combat"
	add_child(bv_pact)
	await get_tree().process_frame
	for e_p in bv_pact.enemies:
		e_p["action_cd"] = 9
	bv_pact.hand.clear()
	bv_pact.hand.append(CardDB.make_card("sera_abyss_pact"))
	for _f in range(7):
		bv_pact.hand.append(CardDB.make_card("kaelen_iron_slash"))
	bv_pact.draw_pile.clear()
	for _d in range(5):
		bv_pact.draw_pile.append(CardDB.make_card("kaelen_iron_slash"))
	bv_pact.discard_pile.clear()
	bv_pact.energy = 3
	var pact_played: bool = bv_pact.play_card(0)
	var pact_ok: bool = pact_played and bv_pact.hand.size() == 8
	var pact_hand: int = bv_pact.hand.size()
	bv_pact.queue_free()
	await get_tree().process_frame
	_add("abyss_pact_hand8", pact_ok,
		"jogou=%s mao=%d/8 (antes 8, compra 2)" % [str(pact_played), pact_hand])

	# 22. Eco letal vence Corrosao: 4 PV, Eco na mao e ultimo inimigo a 1 PV.
	GameState.start_new_run()
	var bv_echo: Control = BattleViewScript.new()
	bv_echo.room_type = "combat"
	add_child(bv_echo)
	await get_tree().process_frame
	bv_echo.hand.clear()
	bv_echo.draw_pile.clear()
	bv_echo.discard_pile.clear()
	bv_echo.hand.append(CardDB.make_card("curse_nightmare_echo"))
	GameState.squad_hp = 4
	bv_echo.enemies[0]["hp"] = 1
	bv_echo.enemies[0]["corrosion"] = 1
	bv_echo.enemies[0]["shield"] = 0
	bv_echo.enemies[0]["action_cd"] = 9
	if bv_echo.enemies.size() > 1:
		bv_echo.enemies[1]["hp"] = 0
	bv_echo.end_turn()
	var echo_defeat: bool = bv_echo.defeat_pending and GameState.squad_hp <= 0
	var echo_hp := int(bv_echo.enemies[0]["hp"])
	bv_echo.queue_free()
	await get_tree().process_frame
	GameState.finish_run(false)
	_add("echo_lethal_precedence", echo_defeat,
		"derrota=%s com PV=%d e inimigo em %d" % [
			str(echo_defeat), GameState.squad_hp, echo_hp])
	for nome_cp in DirAccess.get_files_at("user://"):
		if String(nome_cp).begins_with("selftest_cp.json"):
			DirAccess.remove_absolute("user://" + String(nome_cp))

	# 23. Bloqueio centralizado: Espaco no Guia nao encerra turno; Esc fecha a ajuda.
	GameState.selected_squad = ["kaelen", "rinne", "vex"]
	GameState.start_new_run()
	var bv_lock: Control = BattleViewScript.new()
	bv_lock.room_type = "combat"
	add_child(bv_lock)
	await get_tree().process_frame
	var turn_lock: int = bv_lock.turn
	var hand_lock: int = bv_lock.hand.size()
	bv_lock._set_help_visible(true)
	var k_space := InputEventKey.new()
	k_space.keycode = KEY_SPACE
	k_space.pressed = true
	bv_lock._input(k_space)
	var space_blocked: bool = bv_lock.turn == turn_lock and bv_lock.hand.size() == hand_lock
	var esc_ev := InputEventKey.new()
	esc_ev.keycode = KEY_ESCAPE
	esc_ev.pressed = true
	bv_lock._input(esc_ev)
	var esc_closed: bool = not bv_lock.help_modal.visible
	var previa := ""
	if not bv_lock.hand.is_empty():
		previa = bv_lock._inspect_card_text(bv_lock.hand[0])
	bv_lock.queue_free()
	await get_tree().process_frame
	GameState.finish_run(false)
	_add("input_lock_and_preview", space_blocked and esc_closed and previa.contains("PA"),
		"Espaco no Guia bloqueado=%s, Esc fechou=%s, previa='%s'" % [
			str(space_blocked), str(esc_closed), previa.substr(0, 48)])

	# 24. Resumo do trio: origem e valor da sinergia/tensao que a Cidade entrega.
	GameState.reset_campaign()
	GameState.selected_squad = ["kaelen", "rinne", "vex"]
	GameState.add_pair_bond("kaelen", "rinne", 60)
	var syn25 := GameState.get_squad_synergy_summary()
	var syn_ok := String(syn25.get("synergy_card", "")) == "syn_ash_oath" \
		and String(syn25.get("synergy_pair", "")) == "kaelen_rinne" \
		and bool(syn25.get("harmony", false))
	# A abertura do primeiro combate repete esse efeito na tela.
	GameState.date_blessing_char = "kaelen"
	GameState.start_new_run()
	var bv_trio: Control = BattleViewScript.new()
	bv_trio.room_type = "combat"
	add_child(bv_trio)
	await get_tree().process_frame
	var trio_txt: String = bv_trio._trio_effect_text()
	bv_trio.queue_free()
	await get_tree().process_frame
	GameState.finish_run(false)
	var trio_ok := trio_txt.contains("Sinergia") and trio_txt.contains("Bênção de Kaelen")
	GameState.reset_campaign()
	GameState.selected_squad = ["kaelen", "rinne", "vex"]
	GameState.add_pair_bond("kaelen", "rinne", -120)
	var syn25b := GameState.get_squad_synergy_summary()
	var tension_ok := bool(syn25b.get("tension", false))
	_add("trio_synergy_origin", syn_ok and tension_ok and trio_ok,
		"sinergia=%s origem=%s harmon=%s tensao=%s abertura='%s'" % [
			String(syn25.get("synergy_card", "")), String(syn25.get("synergy_pair", "")),
			str(syn25.get("harmony", false)), str(syn25b.get("tension", false)), trio_txt])
	GameState.reset_campaign()

	# 25. Previa e execucao da mesma carta: Golpe de Ferro sem bonus contra
	# Tenacidade 1 e contador 1. A Quebra soma 10, o golpe entra em WEAK (12)
	# e o contador termina em 2, sem reacao imediata.
	GameState.selected_squad = ["kaelen", "rinne", "vex"]
	GameState.start_new_run()
	GameState.relics = []
	GameState.date_blessing_char = ""
	var bv_iron: Control = BattleViewScript.new()
	bv_iron.room_type = "combat"
	add_child(bv_iron)
	await get_tree().process_frame
	var foe_iron: Dictionary = bv_iron.enemies[0]
	foe_iron["name"] = "Cavaleiro Sem Nome"
	foe_iron["hp"] = 60
	foe_iron["max_hp"] = 60
	foe_iron["shield"] = 0
	foe_iron["tenacity"] = 1
	foe_iron["max_tenacity"] = 1
	foe_iron["broken"] = false
	foe_iron["vulnerable"] = 0
	foe_iron["action_cd"] = 1
	foe_iron["max_action_cd"] = 1
	for i_iron in range(1, bv_iron.enemies.size()):
		bv_iron.enemies[i_iron]["hp"] = 0
	for cid_iron in GameState.selected_squad:
		GameState.stress[String(cid_iron)] = 0
	bv_iron.turn_atk_bonus = 0
	bv_iron.posture_strike_bonus = 0
	bv_iron.first_strike_used = false
	bv_iron.turn_strike_used = false
	bv_iron.hand.clear()
	bv_iron.hand.append(CardDB.make_card("kaelen_iron_slash"))
	bv_iron.energy = 3
	bv_iron.selected_target = 0
	var iron_previa: String = bv_iron._inspect_card_text(bv_iron.hand[0])
	var iron_plan: Dictionary = bv_iron._plan_card(bv_iron.hand[0], 0)
	var iron_tp: Dictionary = iron_plan["targets"][0]
	var iron_hp_before: int = int(bv_iron.enemies[0]["hp"])
	var iron_played: bool = bv_iron.play_card(0)
	var iron_dmg: int = iron_hp_before - int(bv_iron.enemies[0]["hp"])
	var iron_cd: int = int(bv_iron.enemies[0]["action_cd"])
	var iron_ok: bool = iron_played and iron_dmg == 22 and iron_cd == 2 \
		and iron_previa.contains("QUEBRA +10") and iron_previa.contains("12 DANO") \
		and iron_previa.contains("REAÇÃO 2") and int(iron_tp["hits"][0]) == 12 \
		and not bv_iron.defeat_pending
	bv_iron.queue_free()
	await get_tree().process_frame
	GameState.finish_run(false)
	GameState.reset_campaign()
	_add("card_preview_matches_execution", iron_ok,
		"previa='%s' dano=%d contador=%d plano=%s" % [
			iron_previa.replace("\n", " / "), iron_dmg, iron_cd, str(iron_tp["hits"])])

	# 26. Inspecao com oito cartas: teclado percorre, toque longo segura a
	# previa e soltar depois de segurar nao joga a carta.
	GameState.selected_squad = ["kaelen", "rinne", "vex"]
	GameState.start_new_run()
	var bv_insp: Control = BattleViewScript.new()
	bv_insp.room_type = "combat"
	bv_insp.size = Vector2(1280, 660)
	add_child(bv_insp)
	await get_tree().process_frame
	bv_insp._draw_cards(maxi(0, 8 - bv_insp.hand.size()))
	bv_insp._refresh_ui()
	await get_tree().process_frame
	var hand_insp: int = bv_insp.hand.size()
	var key_right := InputEventKey.new()
	key_right.keycode = KEY_RIGHT
	key_right.pressed = true
	bv_insp.hovered_card_idx = -1
	bv_insp._input(key_right)
	var k_first: int = bv_insp.hovered_card_idx
	bv_insp._input(key_right)
	var k_second: int = bv_insp.hovered_card_idx
	var k_preview := ""
	if k_second >= 0 and k_second < hand_insp:
		k_preview = bv_insp._inspect_card_text(bv_insp.hand[k_second])
	bv_insp._press_card_idx = 7
	bv_insp._press_time = 0.34
	bv_insp._press_previewed = false
	bv_insp.hovered_card_idx = -1
	bv_insp._process(0.02)
	var touch_hold: bool = bv_insp._press_previewed and bv_insp.hovered_card_idx == 7
	var hand_before_release: int = bv_insp.hand.size()
	var card_btn: Control = bv_insp.card_nodes[7]
	card_btn.emit_signal("button_up")
	card_btn.emit_signal("pressed")
	var touch_release_ok: bool = bv_insp.hand.size() == hand_before_release \
		and not bv_insp._press_previewed
	bv_insp.hovered_card_idx = -1
	bv_insp._update_fanned_cards(1.0)
	var separate := true
	for k in range(1, bv_insp.card_nodes.size()):
		var left: Control = bv_insp.card_nodes[k - 1]
		var right: Control = bv_insp.card_nodes[k]
		if left.get_global_rect().end.x > right.get_global_rect().position.x:
			separate = false
	_add("hand_eight_spacing", separate and bv_insp.card_nodes.size() == 8, "8 cartas em repouso, bandeja %s, primeira %s" % [bv_insp.hand_area.size, bv_insp.card_nodes[0].get_global_rect()])
	var inspect_ok: bool = hand_insp == 8 and k_first == 0 and k_second == 1 \
		and k_preview.contains("PA") and touch_hold and touch_release_ok
	bv_insp.queue_free()
	await get_tree().process_frame
	GameState.finish_run(false)
	GameState.reset_campaign()
	_add("inspect_keyboard_and_long_press", inspect_ok,
		"mao=%d setas=%d->%d previa='%s' segurou=%s soltou-sem-jogar=%s" % [
			hand_insp, k_first, k_second, k_preview.substr(0, 42),
			str(touch_hold), str(touch_release_ok)])

	await _check_new_rules()
	await _check_formation()
	await _check_squad_selection()
	await _check_rinne_expressions()
	await _check_full_cast_expressions_and_living()
	await _check_animacoes_etapa_5_2()
	await _check_contact()
	await _check_etapa_54()
	await _check_etapa_59()
	await _check_etapa_510()
	await _check_fase_592()
	await AudioManager.drain_for_qa()
	var all_ok := true
	for s in steps:
		if not bool(s["passed"]):
			all_ok = false
	var payload := {"version": 2, "all_passed": all_ok, "steps": steps}
	var out_path := GameState.cli_selftest_target
	if out_path != "":
		var f := FileAccess.open(out_path, FileAccess.WRITE)
		if f != null:
			f.store_string(JSON.stringify(payload, "  "))
			f.close()
	print("SELFTEST RESULT: ", JSON.stringify(payload))
	GameState.reset_campaign()
	get_tree().quit(0 if all_ok else 1)


func _check_new_rules() -> void:
	var seen := {}
	var pair_ok := true
	for idx in range(TownDB.PAIR_EVENTS.size()):
		GameState.reset_campaign()
		GameState.current_cycle_pair_idx = idx
		var ev := GameState.get_active_pair_event()
		var key := GameState.pair_key(ev.char_a, ev.char_b)
		var old := GameState.get_pair_bond(ev.char_a, ev.char_b)
		pair_ok = pair_ok and not seen.has(key) and ev.choices.size() == 3
		seen[key] = true
		pair_ok = pair_ok and GameState.resolve_pair_choice(ev.choices[0])
		pair_ok = pair_ok and not GameState.resolve_pair_choice(ev.choices[1])
		pair_ok = pair_ok and GameState.get_pair_bond(ev.char_a, ev.char_b) == old + int(ev.choices[0].bond_delta)
	_add("six_pair_stories", pair_ok and seen.size() == 6, str(seen.keys()))

	GameState.reset_campaign()
	GameState.start_new_run()
	var original := GameState.get_affection("kaelen")
	GameState.talked_this_cycle["kaelen"] = true
	GameState.finish_run(false, true)
	var cancelled := GameState.cycle == 1 and GameState.runs_completed == 0 and not GameState.run_active \
		and GameState.talked_this_cycle.has("kaelen") and GameState.get_affection("kaelen") == original
	GameState.start_new_run()
	GameState.enter_map_node(GameState.available_node_ids[0])
	GameState.complete_current_node()
	GameState.finish_run(false, true)
	_add("retreat_progress", cancelled and GameState.cycle == 2 and GameState.runs_completed == 1
		and GameState.get_affection("kaelen") == original + 3, "cancelamento e recuo após uma sala")

	GameState.reset_campaign()
	GameState.start_new_run()
	GameState.advance_to_act_2()
	var boss: Control = BattleViewScript.new()
	boss.room_type = "boss"
	add_child(boss)
	await get_tree().process_frame
	var foe: Dictionary = boss.enemies[0]
	GameState.stress["rinne"] = 44
	boss._roll_intent(foe, 1)
	var mark_ok: bool = foe.intent.kind == "eclipse" and foe.intent.target == "rinne"
	GameState.stress["kaelen"] = 50
	boss._execute_single_enemy_action(0)
	mark_ok = mark_ok and GameState.stress["rinne"] == 66
	boss._roll_intent(foe, 1)
	foe.tenacity = 1
	boss._damage_tenacity(0, 1)
	var before := GameState.squad_hp
	boss.squad_shield = 0
	boss._execute_single_enemy_action(0)
	_add("eclipse_counterplay", mark_ok and GameState.stress["rinne"] == 66
		and GameState.squad_hp == before - 8, "alvo fixo, quebra evita apenas o estresse")
	var support := {"tier": "normal", "base_atk": 9, "support": true}
	var sequence := []
	for step in range(4):
		boss._roll_intent(support, step)
		sequence.append(support.intent.kind)
	_add("abyss_support", sequence == ["defend", "attack", "attack", "stress"], str(sequence))
	boss.queue_free()
	await get_tree().process_frame
	GameState.finish_run(false)
	GameState.reset_campaign()


func _check_formation() -> void:
	var ok := true
	var checks := 0
	var layout_ok := true
	for skip in range(4):
		GameState.reset_campaign()
		var trio := TownDB.CHAR_ORDER.duplicate()
		trio.remove_at(skip)
		GameState.selected_squad = trio
		GameState.start_new_run()
		var battle: Control = BattleViewScript.new()
		battle.size = Vector2(1280, 660)
		add_child(battle)
		await get_tree().process_frame
		await get_tree().process_frame
		for w in [1280, 1600]:
			battle.size.x = w
			await get_tree().process_frame
			await get_tree().process_frame
			for i in range(3):
				var hb: Dictionary = battle.hero_boxes[i]
				var tag: Label = hb.name_lbl
				var art: TextureRect = hb.port
				var label_rect := tag.get_global_rect()
				var fig: Control = hb.figure
				var mark := fig.get_global_rect()
				layout_ok = layout_ok and absf(mark.get_center().x - label_rect.get_center().x) < 1.0
				layout_ok = layout_ok and mark.size.y >= 240 and mark.position.y > battle.global_position.y + 60
				battle.hand[0] = CardDB.get_starter_deck_for(trio[i])[0]
				battle.hovered_card_idx = 0
				battle.energy = 5
				battle._process(0.15)
				ok = ok and hb.cid == trio[i] and fig.get_index() == 2 and hb.stance > 0.9
				ok = ok and art.material is ShaderMaterial and tag.get_global_rect() == label_rect
				battle.hovered_card_idx = -1
				battle._process(0.15)
				ok = ok and hb.stance < 0.1 and tag.get_global_rect() == label_rect
				checks += 1
		battle.queue_free()
		await get_tree().process_frame
		GameState.finish_run(false)
	GameState.reset_campaign()
	_add("formation_layout", layout_ok, "4 trios, 1280 e 1600, arte alinhada aos nomes")
	_add("formation_focus", ok and checks == 24, "%d focos e retornos, nomes imóveis" % checks)


func _check_squad_selection() -> void:
	GameState.reset_campaign()
	GameState.date_blessing_char = "sera"
	GameState.add_pair_bond("sera", "vex", 55)
	GameState.save_game()
	var original := GameState.selected_squad.duplicate()
	var town := TownScenePacked.instantiate()
	GameState.cli_initial_tab = 3
	add_child(town)
	await get_tree().process_frame
	await get_tree().process_frame
	var view: Variant = town.content_container.get_child(0)
	var before := FileAccess.get_sha256(GameState.save_path)
	var previews := true
	for i in range(3):
		view.heroes[i].pick.pressed.emit()
		view.reserve_button.pressed.emit()
		var expected := original.duplicate()
		expected[i] = "sera"
		previews = previews and view.shown == expected and view.bonds.date_char == "sera"
		previews = previews and GameState.selected_squad == original and not GameState.run_active
		view.card_button.pressed.emit()
		previews = previews and view.cards_open and view.details.get_child_count() >= 8
		view.card_button.pressed.emit()
		view.reserve_button.pressed.emit()
		previews = previews and view.shown == original and not view.comparing
		await get_tree().process_frame
	_add("trio_preview_cancel", previews and before == FileAccess.get_sha256(GameState.save_path),
		"3 posições, cartas da reserva, cancelamento sem escrita")
	view.heroes[1].pick.pressed.emit()
	view.reserve_button.pressed.emit()
	var predicted_hp := GameState.calculate_expected_max_hp(view.shown)
	var synergy := String(view.bonds.synergy_card)
	view.action.pressed.emit()
	var locked: bool = view.action.disabled
	await get_tree().create_timer(0.50).timeout
	var confirmed: bool = not view.comparing and locked and not view.action.disabled
	town.queue_free()
	await get_tree().process_frame
	GameState.reset_campaign()
	var loaded := GameState.load_save()
	_add("trio_swap_persistence", confirmed and loaded and not GameState.run_active
		and GameState.selected_squad == ["kaelen", "sera", "vex"], "troca na segunda posição e recarga")
	GameState.start_new_run()
	_add("trio_preview_matches_run", predicted_hp == GameState.squad_max_hp
		and synergy == "syn_double_eclipse" and GameState.run_deck.size() == 16
		and GameState.run_deck.back().id == synergy and GameState.get_squad_synergy_summary().date_char == "sera",
		"PV %d, %s e bênção de Sera" % [predicted_hp, synergy])
	GameState.finish_run(false)
	GameState.reset_campaign()


func _check_rinne_expressions() -> void:
	var ch := TownDB.get_character("rinne")
	var regions := []
	for mood in ThemeUI.MOODS:
		var portrait := ThemeUI.portrait_for(ch, mood) as AtlasTexture
		if portrait and Rect2(Vector2.ZERO, portrait.atlas.get_size()).encloses(portrait.region):
			if not regions.has(portrait.region):
				regions.append(portrait.region)
	var fallback := ThemeUI.portrait_for({"id": "npc_sem_atlas", "portrait": "res://assets/portraits/kaelen.webp"}, "happy")
	_add("rinne_atlas", regions.size() == 8 and fallback != null and not fallback is AtlasTexture,
		"%d regiões distintas, arte original dos demais" % regions.size())

	GameState.reset_campaign()
	GameState.cli_initial_tab = 0
	var town := TownScenePacked.instantiate()
	town.selected_char = "rinne"
	add_child(town)
	await get_tree().process_frame
	var tested := 0
	for scene in [TownDB.get_dialogue_for("rinne", 18, 4, 1), TownDB.get_dialogue_for("rinne", 65, 4, 1),
			TownDB.get_dialogue_for("rinne", 18, 70, 1), TownDB.get_date_scene_for("rinne", 18, 4),
			TownDB.get_date_scene_for("rinne", 70, 4)]:
		town.active_dialogue = scene
		if town._character_mood() in ThemeUI.MOODS:
			for choice in scene.choices:
				if choice.get("mood", "") in ThemeUI.MOODS:
					tested += 1
	town.active_dialogue = {}
	var reactions_ok := true
	var gifts := {"cha_ervas": "happy", "fita_escarlate": "surprised", "dado_viciado": "angry", "cafe_preto": "neutral"}
	for gift in gifts:
		reactions_ok = reactions_ok and TownDB.get_gift_reaction("rinne", gift).mood == gifts[gift]
	var buttons := town.find_children("*", "Button", true, false)
	var gift_clicked := false
	for btn in buttons:
		if btn.get_meta("gift_id", "") == "cha_ervas":
			btn.pressed.emit()
			btn.pressed.emit()
			gift_clicked = true
			break
	_add("rinne_city", tested == 15 and reactions_ok and gift_clicked and town.character_portrait.get_meta("mood") == "happy"
		and GameState.get_affection("rinne") == 33 and GameState.get_rivalry("rinne") == 0
		and town.last_feedback.contains("Inimizade -4"), "%d respostas, 4 presentes e limite de inimizade" % tested)
	town.queue_free()
	await get_tree().process_frame

	GameState.reset_campaign()
	GameState.start_new_run()
	var battle: Control = BattleViewScript.new()
	battle.size = Vector2(1280, 660)
	add_child(battle)
	await get_tree().process_frame
	var ok: bool = battle._rinne_mood(0.0, false) == "neutral" and battle._rinne_mood(0.0, true) == "determined"
	battle._damage_squad_with_shield(11)
	battle._process(0.02)
	ok = ok and battle.hero_boxes[1].get("mood") == "hurt"
	battle._apply_stress_to_char("rinne", 82)
	ok = ok and battle._rinne_mood(0.0, false) == "sad"
	battle._apply_stress_to_char("rinne", 18)
	battle._process(0.02)
	var broken := battle.cutin_tex as AtlasTexture
	ok = ok and battle.hero_boxes[1].get("mood") == "collapse" and broken != null
	ok = ok and broken.region == (ThemeUI.portrait_for(ch, "collapse") as AtlasTexture).region
	battle._advance_mental_reconstruction()
	ok = ok and battle._rinne_mood(0.2, true) == "collapse"
	battle._advance_mental_reconstruction()
	var recovery := battle.cutin_tex as AtlasTexture
	ok = ok and recovery != null and recovery.region == (ThemeUI.portrait_for(ch, "happy") as AtlasTexture).region
	_add("rinne_battle", ok and battle._rinne_mood(0.0, false) == "neutral", "dor, foco, Estresse, Colapso e 2 Ecos")
	battle.queue_free()
	await get_tree().process_frame
	GameState.finish_run(false)
	GameState.reset_campaign()


func _check_full_cast_expressions_and_living() -> void:
	# 1. Carregamento dos 4 atlas e 32 expressoes + hero_blinks.png
	var total_regions := 0
	var all_atlases_ok := true
	for cid in TownDB.CHAR_ORDER:
		var ch := TownDB.get_character(String(cid))
		var seen := []
		for mood in ThemeUI.MOODS:
			var pt := ThemeUI.portrait_for(ch, mood) as AtlasTexture
			if pt == null or pt.atlas == null or not Rect2(Vector2.ZERO, pt.atlas.get_size()).encloses(pt.region):
				all_atlases_ok = false
			elif not seen.has(pt.region):
				seen.append(pt.region)
		if seen.size() != 8 or not CharacterExpressions.is_blink_available(String(cid)):
			all_atlases_ok = false
		total_regions += seen.size()
	var blink_sheet := CharacterExpressions.load_tex_safe(CharacterExpressions.BLINK_ATLAS)
	all_atlases_ok = all_atlases_ok and blink_sheet != null and blink_sheet.get_size() == Vector2(888, 888)
	_add("elenco_atlas_32", all_atlases_ok and total_regions == 32,
		"%d/32 regioes e atlas de piscadas %s" % [total_regions, str(blink_sheet.get_size() if blink_sheet != null else Vector2.ZERO)])

	# 2. Ausencia de recursos / fallback seguro
	CharacterExpressions.set_atlas_disabled_for_test("sera", true)
	var fb_sera := ThemeUI.portrait_for(TownDB.get_character("sera"), "angry")
	var fb_pmat := CharacterExpressions.portrait_material("sera", "angry")
	var fb_hmat := CharacterExpressions.hero_material("sera", TownDB.get_character("sera"), 1)
	var fb_unknown := ThemeUI.portrait_for({"id": "npc_desconhecido", "portrait": "res://assets/portraits/nao_existe.webp"}, "happy")
	CharacterExpressions.set_atlas_disabled_for_test("sera", false)
	var fallback_ok := fb_sera != null and not (fb_sera is AtlasTexture) and fb_pmat == null \
		and fb_hmat != null and not bool(fb_hmat.get_shader_parameter("has_face_atlas")) \
		and not bool(fb_hmat.get_shader_parameter("has_blink_atlas")) and fb_unknown != null
	_add("elenco_missing_fallback", fallback_ok, "fallback seguro sem atlas/arquivo ausente")

	# 3. Transicoes emocionais (120-220 ms) nos 4 protagonistas
	var trans_ok := true
	for i in range(TownDB.CHAR_ORDER.size()):
		var cid := String(TownDB.CHAR_ORDER[i])
		var cfg := CharacterExpressions.get_config(cid)
		var t_sec := float(cfg.get("transition_sec", 0.0))
		if t_sec < 0.12 or t_sec > 0.22:
			trans_ok = false
		var tr := TextureRect.new()
		tr.material = CharacterExpressions.portrait_material(cid, "neutral")
		var pres := CharacterPresentation.new()
		add_child(tr)
		add_child(pres)
		pres.setup(cid, tr, "portrait", i)
		pres.set_mood("determined", false)
		trans_ok = trans_ok and absf(pres.face_blend) < 0.01
		pres.step(t_sec * 0.5, 0.0, 0.0, false)
		trans_ok = trans_ok and pres.face_blend > 0.30 and pres.face_blend < 0.70
		pres.step(t_sec * 0.7, 0.0, 0.0, false)
		trans_ok = trans_ok and is_equal_approx(pres.face_blend, 1.0)
		pres.queue_free()
		tr.queue_free()
	await get_tree().process_frame
	_add("elenco_transitions", trans_ok, "interpolacao suave 120-220 ms nos 4 herois")

	# 4. Prioridade do Colapso acima de dor, acao, Epifania, atrito, vitoria e derrota nos 4 herois
	var prio_ok := true
	for cid in TownDB.CHAR_ORDER:
		GameState.reset_campaign()
		GameState.stress[String(cid)] = 100
		GameState.breakdown[String(cid)] = true
		for extra in [{"epiphany": 1.0}, {"friction": 1.0}, {"recovery": 1.0}, {"victory": true}, {"defeat": true}]:
			if CharacterExpressions.resolve_combat_mood(String(cid), 0.5, true, extra) != "collapse":
				prio_ok = false
	GameState.reset_campaign()
	GameState.selected_squad = ["kaelen", "sera", "vex"]
	GameState.start_new_run()
	var bv_prio: Control = BattleViewScript.new()
	bv_prio.size = Vector2(1280, 660)
	add_child(bv_prio)
	await get_tree().process_frame
	bv_prio._apply_stress_to_char("sera", 100)
	bv_prio._pulse_hero_emotion("sera", "epiphany_t", 1.2)
	bv_prio._pulse_hero_emotion("sera", "friction_t", 1.2)
	bv_prio._damage_squad_with_shield(10)
	bv_prio.skill_cast_owner = "sera"
	bv_prio.skill_cast_life = 0.8
	bv_prio._process(0.02)
	prio_ok = prio_ok and bv_prio.hero_boxes[1].get("mood") == "collapse"
	bv_prio.queue_free()
	await get_tree().process_frame
	GameState.finish_run(false)
	GameState.reset_campaign()
	_add("elenco_collapse_priority", prio_ok, "Colapso mantém prioridade 100 nos 4 protagonistas")

	# 5. Recuperacao via Reconstrucao Mental nos novos protagonistas (Sera, Vex, Kaelen)
	var rec_ok := true
	for trio in [["kaelen", "sera", "vex"]]:
		GameState.reset_campaign()
		GameState.selected_squad = trio
		GameState.start_new_run()
		var bv_rec: Control = BattleViewScript.new()
		bv_rec.size = Vector2(1280, 660)
		add_child(bv_rec)
		await get_tree().process_frame
		for idx in range(trio.size()):
			var cid := String(trio[idx])
			bv_rec._apply_stress_to_char(cid, 100)
			bv_rec._process(0.02)
			rec_ok = rec_ok and bv_rec.hero_boxes[idx].get("mood") == "collapse"
			bv_rec._advance_mental_reconstruction()
			rec_ok = rec_ok and GameState.is_in_breakdown(cid)
			bv_rec._advance_mental_reconstruction()
			var ct := bv_rec.cutin_tex as AtlasTexture
			rec_ok = rec_ok and not GameState.is_in_breakdown(cid) and ct != null \
				and ct.region == (ThemeUI.portrait_for(TownDB.get_character(cid), "happy") as AtlasTexture).region
			bv_rec._process(0.02)
			rec_ok = rec_ok and bv_rec.hero_boxes[idx].get("mood") == "happy"
			bv_rec._process(2.0)
			rec_ok = rec_ok and bv_rec.hero_boxes[idx].get("mood") == "neutral"
		bv_rec.queue_free()
		await get_tree().process_frame
		GameState.finish_run(false)
	GameState.reset_campaign()
	_add("elenco_recovery", rec_ok, "Reconstrucao Mental restaura Kaelen, Sera e Vex com happy e retorno ao repouso")

	# 6. Escolhas de dialogo e encontro na Cidade (60 opcoes / 4 herois)
	GameState.reset_campaign()
	GameState.cli_initial_tab = 0
	var town_dlg := TownScenePacked.instantiate()
	add_child(town_dlg)
	await get_tree().process_frame
	var choice_count := 0
	var dlg_ok := true
	for cid in TownDB.CHAR_ORDER:
		var ch_s := String(cid)
		for sc in [
			TownDB.get_dialogue_for(ch_s, 18, 4, 1),
			TownDB.get_dialogue_for(ch_s, 65, 4, 1),
			TownDB.get_dialogue_for(ch_s, 18, 70, 1),
			TownDB.get_date_scene_for(ch_s, 18, 4),
			TownDB.get_date_scene_for(ch_s, 70, 4),
		]:
			if not ThemeUI.MOODS.has(String(sc.get("mood", ""))):
				dlg_ok = false
			for opt in sc.get("choices", []):
				if ThemeUI.MOODS.has(String(opt.get("mood", ""))):
					choice_count += 1
				else:
					dlg_ok = false
	town_dlg.selected_char = "sera"
	town_dlg.active_dialogue = TownDB.get_dialogue_for("sera", 18, 4, 1)
	town_dlg._refresh_all()
	var dlg_btns := town_dlg.find_children("*", "Button", true, false)
	var picked_dlg := false
	for b in dlg_btns:
		if b.get_meta("dialogue_choice", -1) == 0 and b.text.ends_with(town_dlg.active_dialogue.choices[0].label):
			b.pressed.emit()
			picked_dlg = true
			break
	dlg_ok = dlg_ok and picked_dlg and town_dlg.character_portrait.get_meta("mood", "") == "happy" \
		and town_dlg.character_presentation != null and town_dlg.reaction_mood == "happy"
	town_dlg.queue_free()
	await get_tree().process_frame
	_add("elenco_city_dialogues", dlg_ok and choice_count == 60,
		"%d/60 escolhas com mood valido + reacao ativa na Cidade" % choice_count)

	# 7. Presentes (favorito, especial, odiado, neutro) para todos os 4 herois
	GameState.reset_campaign()
	GameState.gifts = {"doce_amargo": 2, "dado_viciado": 2, "vinho_carmim": 2, "cafe_preto": 2}
	var expected_gifts := {
		"kaelen": {"pedra_amolar": "surprised", "cafe_preto": "happy", "lirio_cinzento": "angry", "fita_escarlate": "neutral"},
		"sera": {"grimorio_lacrado": "surprised", "vinho_carmim": "happy", "selos_ordem": "angry", "cafe_preto": "neutral"},
		"vex": {"dado_viciado": "surprised", "doce_amargo": "happy", "diario_vigilia": "angry", "cafe_preto": "neutral"},
		"rinne": {"fita_escarlate": "surprised", "cha_ervas": "happy", "dado_viciado": "angry", "cafe_preto": "neutral"},
	}
	var g_ok := true
	for cid in expected_gifts:
		for g_id in expected_gifts[cid]:
			var r := TownDB.get_gift_reaction(cid, g_id)
			if String(r.get("mood", "")) != String(expected_gifts[cid][g_id]):
				g_ok = false
	GameState.cli_initial_tab = 0
	var town_g := TownScenePacked.instantiate()
	town_g.selected_char = "vex"
	add_child(town_g)
	await get_tree().process_frame
	var vex_gifted := false
	for b in town_g.find_children("*", "Button", true, false):
		if b.get_meta("gift_id", "") == "doce_amargo":
			b.pressed.emit()
			vex_gifted = true
			break
	g_ok = g_ok and vex_gifted and town_g.character_portrait.get_meta("mood", "") == "happy" \
		and town_g.last_feedback.contains("Doce de cinzas")
	town_g.queue_free()
	await get_tree().process_frame
	GameState.reset_campaign()
	_add("elenco_city_gifts", g_ok, "16 reacoes mapeadas + clique de presente real na Vex")

	# 8. Selecao rapida sem acumulo de tweens
	GameState.reset_campaign()
	GameState.cli_initial_tab = 0
	var town_r := TownScenePacked.instantiate()
	add_child(town_r)
	await get_tree().process_frame
	for _k in range(24):
		var cid := String(TownDB.CHAR_ORDER[_k % TownDB.CHAR_ORDER.size()])
		town_r.selected_char = cid
		town_r._select_pulse_t = 0.55
		town_r._refresh_all()
		town_r._process(0.016)
	var rapid_ok: bool = is_instance_valid(town_r.character_presentation) \
		and town_r.character_presentation.focus_val >= 0.0 and town_r.character_presentation.focus_val <= 1.0 \
		and get_tree().get_processed_tweens().size() < 4
	town_r._switch_tab(3)
	await get_tree().process_frame
	var form: Control = town_r.content_container.get_child(0)
	for _k in range(18):
		form.heroes[_k % 3].pick.pressed.emit()
		form._process(0.016)
	rapid_ok = rapid_ok and get_tree().get_processed_tweens().size() < 4
	town_r.queue_free()
	await get_tree().process_frame
	_add("elenco_rapid_selection", rapid_ok, "42 selecoes rapidas em Cidade e Formacao sem acumulo de tweens")

	# 9. Animacoes vivas (respiracao independente, piscada e pausa quando invisivel)
	var anim_ok := true
	var tr_a := TextureRect.new()
	tr_a.material = CharacterExpressions.portrait_material("sera", "neutral")
	var pa := CharacterPresentation.new()
	var tr_b := TextureRect.new()
	tr_b.material = CharacterExpressions.portrait_material("vex", "neutral")
	var pb := CharacterPresentation.new()
	add_child(tr_a)
	add_child(tr_b)
	add_child(pa)
	add_child(pb)
	pa.setup("sera", tr_a, "portrait", 1)
	pb.setup("vex", tr_b, "portrait", 2)
	anim_ok = anim_ok and not is_equal_approx(pa.breath_phase, pb.breath_phase)
	pa.blink_timer = 0.04
	var saw_blink := false
	for _s in range(60):
		pa.step(0.016, 0.0, 0.0, false)
		if pa.blink_val > 0.55:
			saw_blink = true
	anim_ok = anim_ok and saw_blink and pa.blink_count_completed >= 1
	var snap_phase := pa.breath_phase
	var snap_wind := pa.wind_time
	var snap_bt := pa.blink_timer
	pa.visible = false
	for _s in range(15):
		pa.step(0.03, 1.0, 0.0, false)
	anim_ok = anim_ok and is_equal_approx(pa.breath_phase, snap_phase) \
		and is_equal_approx(pa.wind_time, snap_wind) and is_equal_approx(pa.blink_timer, snap_bt)
	pa.queue_free()
	pb.queue_free()
	tr_a.queue_free()
	tr_b.queue_free()
	await get_tree().process_frame
	_add("elenco_living_anim_pause", anim_ok, "fases proprias, ciclo completo de piscada e pausa invisivel")

	# 10. Movimento reduzido (configuracao persistente, congelamento ambiental e preservacao emocional)
	GameState.reduced_motion = true
	GameState.save_settings()
	GameState.reduced_motion = false
	GameState._load_settings()
	var rm_ok := GameState.reduced_motion
	var tr_rm := TextureRect.new()
	tr_rm.material = CharacterExpressions.portrait_material("kaelen", "neutral")
	var prm := CharacterPresentation.new()
	add_child(tr_rm)
	add_child(prm)
	prm.setup("kaelen", tr_rm, "portrait", 0)
	prm.blink_timer = 0.01
	prm.set_mood("collapse", false)
	for _s in range(25):
		prm.step(0.016, 0.5, 0.9, false)
	var rm_mat := tr_rm.material as ShaderMaterial
	rm_ok = rm_ok and is_equal_approx(prm.breath_val, 0.0) and is_equal_approx(prm.blink_val, 0.0) \
		and is_equal_approx(float(rm_mat.get_shader_parameter("motion_scale")), 0.0) \
		and prm.current_mood == "collapse" and is_equal_approx(prm.face_blend, 1.0)
	prm.queue_free()
	tr_rm.queue_free()
	GameState.reduced_motion = false
	GameState.save_settings()
	await get_tree().process_frame
	_add("elenco_reduced_motion", rm_ok, "Movimento Reduzido congela respiracao/piscada mantendo expressoes")

	# 11. Praca (pares com apresentacoes vivas e reacao)
	GameState.reset_campaign()
	GameState.cli_initial_tab = 1
	var town_sq := TownScenePacked.instantiate()
	add_child(town_sq)
	await get_tree().process_frame
	var sq_ok: bool = town_sq.square_presentations.size() == 2
	for b in town_sq.find_children("*", "Button", true, false):
		if b.text.begins_with("Concordar") or b.text.begins_with("Medi") or b.text.begins_with("Elogiar") or b.text.begins_with("Ajudar") or b.text.begins_with("Fazer") or b.text.begins_with("Apoiar") or b.text.begins_with("Compartilhar"):
			b.pressed.emit()
			break
	sq_ok = sq_ok and town_sq.square_presentations.size() == 2
	town_sq.queue_free()
	await get_tree().process_frame
	GameState.reset_campaign()
	_add("elenco_square_pair_moods", sq_ok, "Praca usa apresentacoes vivas e atualiza reacoes dos pares")

	# 12. Trocas repetidas de cena sem vazamento de nos orfaos
	await get_tree().process_frame
	await get_tree().process_frame
	var orphans_before := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	for _c in range(5):
		GameState.cli_initial_tab = _c % 4
		var t_ch := TownScenePacked.instantiate()
		add_child(t_ch)
		await get_tree().process_frame
		t_ch.queue_free()
		await get_tree().process_frame
		GameState.selected_squad = ["kaelen", "sera", "vex"]
		GameState.start_new_run()
		var b_ch: Control = BattleViewScript.new()
		b_ch.room_type = "combat"
		add_child(b_ch)
		await get_tree().process_frame
		b_ch.queue_free()
		await get_tree().process_frame
		GameState.finish_run(false)
	await get_tree().process_frame
	await get_tree().process_frame
	var orphans_after := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	GameState.reset_campaign()
	_add("elenco_scene_churn_leaks", orphans_after <= orphans_before,
		"5 ciclos Cidade/Esquadrao/Combate: orfaos antes=%d depois=%d" % [orphans_before, orphans_after])


func _check_animacoes_etapa_5_2() -> void:
	# 1. Isolamento de settings.json durante --self-test (AUDITORIA_ELENCO #1)
	var iso_ok := GameState.settings_path == "user://selftest_settings.json"
	var sentinel := "{\"sentinel\":true,\"reduced_motion\":false}"
	var had_real := FileAccess.file_exists(GameState.SETTINGS_PATH)
	var real_before := ""
	if had_real:
		real_before = FileAccess.get_file_as_string(GameState.SETTINGS_PATH)
	else:
		var fw := FileAccess.open(GameState.SETTINGS_PATH, FileAccess.WRITE)
		if fw != null:
			fw.store_string(sentinel)
			fw.close()
	GameState.reduced_motion = true
	GameState.save_settings()
	var real_after := FileAccess.get_file_as_string(GameState.SETTINGS_PATH)
	iso_ok = iso_ok and real_after == (real_before if had_real else sentinel)
	GameState.reduced_motion = false
	GameState.save_settings()
	if not had_real:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(GameState.SETTINGS_PATH))
	_add("anim_settings_isolation", iso_ok, "settings_path=%s, settings.json real preservado" % GameState.settings_path)

	# 2. Mao de 1 carta e 8 cartas com foco nas pontas (0 e n-1) em 1280x720 e 960x540
	GameState.reset_campaign()
	GameState.selected_squad = ["rinne", "kaelen", "sera"]
	GameState.start_new_run()
	var bv: Control = BattleViewScript.new()
	bv.room_type = "combat"
	add_child(bv)
	await get_tree().process_frame
	var edge_ok := true
	for sz in [Vector2(1280, 720), Vector2(960, 540)]:
		bv.size = sz
		await get_tree().process_frame
		# 1 carta
		bv.hand = [CardDB.make_card("kaelen_iron_slash")]
		bv._rebuild_fanned_hand_nodes()
		bv.hovered_card_idx = 0
		bv._update_fanned_cards(1.0)
		var b0: Button = bv.card_nodes[0]
		if b0.position.x < 0.0 or b0.position.x + b0.size.x > bv.hand_area.size.x + 2.0:
			edge_ok = false
		# 8 cartas com foco na primeira e ultima
		bv.hand.clear()
		for _k in range(8):
			bv.hand.append(CardDB.make_card("kaelen_iron_slash"))
		bv._rebuild_fanned_hand_nodes()
		for edge_i in [0, 7]:
			bv.hovered_card_idx = edge_i
			bv._update_fanned_cards(1.0)
			var be: Button = bv.card_nodes[edge_i]
			if be.position.x < 0.0 or be.position.x + be.size.x > bv.hand_area.size.x + 2.0:
				edge_ok = false
	bv.size = Vector2(1280, 720)
	bv.hovered_card_idx = -1
	_add("anim_hand_1_and_8_edges", edge_ok, "1 e 8 cartas com foco nas pontas dentro da bandeja (1280x720 e 960x540)")

	# 3. Duplicatas com UID unico, reutilizacao de no no reflow e compra no meio do turno
	bv.hand = [
		CardDB.make_card("kaelen_iron_slash"),
		CardDB.make_card("kaelen_iron_slash"),
		CardDB.make_card("rinne_beacon_guard"),
	]
	bv.energy = 5
	bv._rebuild_fanned_hand_nodes()
	bv._update_fanned_cards(1.0)
	var uid0 := int(bv.hand[0].get("_uid", -1))
	var uid1 := int(bv.hand[1].get("_uid", -1))
	var surv_btn_before: Button = bv.card_nodes[1]
	var played_ok: bool = bv.play_card(0)
	var surv_btn_after: Button = bv.card_nodes[0]
	var reused_ok: bool = played_ok and uid0 != uid1 and surv_btn_before == surv_btn_after \
		and not bool(surv_btn_after.get_meta("draw_active", false))
	bv.draw_pile = [CardDB.make_card("sera_veil_flame"), CardDB.make_card("vex_quick_dagger")]
	bv._draw_cards(2)
	bv._rebuild_fanned_hand_nodes()
	var mid_draw_ok: bool = not bool(bv.card_nodes[0].get_meta("draw_active", false)) \
		and bool(bv.card_nodes[bv.card_nodes.size() - 1].get_meta("draw_active", false))
	_add("anim_uid_reflow_and_midturn_draw", reused_ok and mid_draw_ok,
		"UIDs %d!=%d, no remanescente reutilizado=%s, compra meio-turno isolada=%s" % [uid0, uid1, str(reused_ok), str(mid_draw_ok)])

	# 4. PA insuficiente: preserva estado, aciona recusa e nao dispara atuacao
	bv.hand = [CardDB.make_card("sera_nightmare_lance")]
	bv.energy = 0
	bv._rebuild_fanned_hand_nodes()
	bv._update_fanned_cards(1.0)
	for hb in bv.hero_boxes:
		hb["act_state"] = "rest"
	var hp_e_before := int(bv.enemies[0]["hp"])
	var deny_res: bool = bv.play_card(0)
	var deny_ok: bool = (not deny_res) and bv.hand.size() == 1 and bv.energy == 0 \
		and int(bv.enemies[0]["hp"]) == hp_e_before \
		and float(bv.card_nodes[0].get_meta("deny_t", 0.0)) > 0.0 \
		and bv._ap_deny_t > 0.0
	for hb in bv.hero_boxes:
		if String(hb.get("act_state", "")) == "action":
			deny_ok = false
	_add("anim_insufficient_energy", deny_ok, "PA=0 recusa sem mutar estado nem disparar acao do heroi")

	# 5. Categorias (attack, aoe, defense, exhaust) + drenagem completa de card_fly
	bv.energy = 10
	bv.enemies[0]["hp"] = 200
	bv.enemies[0]["max_hp"] = 200
	bv.card_fly.clear()
	bv.hand = [
		CardDB.make_card("kaelen_iron_slash"),
		CardDB.make_card("kaelen_crimson_sweep"),
		CardDB.make_card("rinne_beacon_guard"),
		CardDB.make_card("sera_dark_surge"),
	]
	bv._rebuild_fanned_hand_nodes()
	bv._update_fanned_cards(1.0)
	var cats_seen: Array = []
	var saw_exhaust := false
	for _k in range(4):
		bv.play_card(0)
		if not bv.card_fly.is_empty():
			var last_fl: Dictionary = bv.card_fly[bv.card_fly.size() - 1]
			cats_seen.append(String(last_fl.get("category", "")))
			if String(last_fl.get("dest", "")) == "exhaust":
				saw_exhaust = true
	for _f in range(120):
		bv._process(0.016)
	var cat_ok: bool = cats_seen.has("attack") and cats_seen.has("aoe") and cats_seen.has("defense") \
		and saw_exhaust and bv.card_fly.is_empty()
	_add("anim_play_categories_and_dest", cat_ok,
		"categorias=%s exaustao=%s fila_drenada=%s" % [str(cats_seen), str(saw_exhaust), str(bv.card_fly.is_empty())])

	# 6. Descarte agrupado no fim do turno + reembaralhamento visual
	bv.card_fly.clear()
	bv.draw_pile = []
	bv.discard_pile = [CardDB.make_card("kaelen_iron_slash"), CardDB.make_card("rinne_beacon_guard")]
	bv.hand = [CardDB.make_card("sera_veil_flame"), CardDB.make_card("kaelen_cold_stance")]
	bv._rebuild_fanned_hand_nodes()
	bv._update_fanned_cards(1.0)
	bv.end_turn()
	var saw_sweep := false
	var saw_reshuffle := false
	for fl in bv.card_fly:
		var ph := String(fl.get("phase", ""))
		if ph == "discard_sweep":
			saw_sweep = true
		if ph == "reshuffle":
			saw_reshuffle = true
	for _f in range(100):
		bv._process(0.016)
	_add("anim_end_turn_discard_and_reshuffle", saw_sweep and saw_reshuffle and bv.card_fly.is_empty(),
		"discard_sweep=%s reshuffle=%s drenado=%s" % [str(saw_sweep), str(saw_reshuffle), str(bv.card_fly.is_empty())])

	# 7. Atuacao individual dos 4 protagonistas, respiracao continua e hover sem reinicio no mesmo dono
	var poses_ok := true
	var r_off: Dictionary = bv._compute_hero_action_offset("rinne", "action", 0.38, "attack")
	var s_off: Dictionary = bv._compute_hero_action_offset("sera", "action", 0.50, "attack")
	var v_off: Dictionary = bv._compute_hero_action_offset("vex", "action", 0.38, "attack")
	var k_off: Dictionary = bv._compute_hero_action_offset("kaelen", "action", 0.38, "attack")
	poses_ok = (s_off["pos"] as Vector2).y < -10.0 and (v_off["pos"] as Vector2).x > (r_off["pos"] as Vector2).x \
		and not is_equal_approx(float(k_off["rot"]), float(s_off["rot"]))
	bv.hand = [CardDB.make_card("kaelen_iron_slash"), CardDB.make_card("kaelen_cold_stance")]
	bv.energy = 3
	bv._rebuild_fanned_hand_nodes()
	bv.hovered_card_idx = 0
	bv._process(0.016)
	var owner_a: String = bv._last_hover_owner
	var pres_k: CharacterPresentation = bv.hero_boxes[1]["pres"]
	var bp_before := pres_k.breath_phase
	bv.hovered_card_idx = 1
	bv._process(0.016)
	var same_owner_ok: bool = owner_a == "kaelen" and bv._last_hover_owner == "kaelen" \
		and pres_k.breath_phase > bp_before
	_add("anim_hero_acting_and_same_owner_hover", poses_ok and same_owner_ok,
		"curvas distintas R/S/V/K + hover mesmo dono estavel + respiracao continua")

	# 8. Bloqueio vs Dano real de PV vs Estresse individual
	bv.squad_shield = 20
	for hb in bv.hero_boxes:
		hb["pain"] = 0.0
		hb["stress_t"] = 0.0
	bv._damage_squad_with_shield(10)
	var block_ok := String(bv.hero_boxes[0].get("act_kind", "")) == "block" \
		and is_equal_approx(float(bv.hero_boxes[0].get("pain", 0.0)), 0.0)
	bv.squad_shield = 0
	bv._damage_squad_with_shield(8)
	bv._process(0.016)
	var hp_hit_ok := String(bv.hero_boxes[0].get("act_kind", "")) == "hp_loss" \
		and float(bv.hero_boxes[0].get("pain", 0.0)) > 0.0
	for hb in bv.hero_boxes:
		hb["stress_t"] = 0.0
	bv._apply_stress_to_char("sera", 12)
	var stress_target_ok := float(bv.hero_boxes[2].get("stress_t", 0.0)) > 0.0 \
		and is_equal_approx(float(bv.hero_boxes[0].get("stress_t", 0.0)), 0.0)
	_add("anim_block_hp_stress_reactions", block_ok and hp_hit_ok and stress_target_ok,
		"bloqueio=%s perda_pv=%s estresse_alvo=%s" % [str(block_ok), str(hp_hit_ok), str(stress_target_ok)])

	# 9. Prioridade do Colapso + Recuperacao com movimento proprio
	for hb in bv.hero_boxes:
		hb["pain"] = 0.0
	GameState.stress["rinne"] = 100
	GameState.breakdown["rinne"] = true
	GameState.breakdown_echoes["rinne"] = 1
	bv._process(0.016)
	var bd_ok := String(bv.hero_boxes[0].get("mood", "")) == "collapse"
	bv._advance_mental_reconstruction()
	bv._process(0.016)
	var rec_ok := String(bv.hero_boxes[0].get("act_state", "")) == "recovery" \
		and String(bv.hero_boxes[0].get("mood", "")) == "happy"
	_add("anim_collapse_recovery_priority", bd_ok and rec_ok, "colapso=100 + reconstrucao com estado recovery e happy")

	# 10. Vitoria durante voo ativo limpa estados transitorios sem erro
	bv.hand = [CardDB.make_card("kaelen_iron_slash")]
	bv.energy = 3
	bv._rebuild_fanned_hand_nodes()
	bv._update_fanned_cards(1.0)
	bv.enemies[0]["hp"] = 5
	for ei in range(1, bv.enemies.size()):
		bv.enemies[ei]["hp"] = 0
	bv.play_card(0)
	var vic_ok: bool = bv.battle_over and bv.hovered_card_idx == -1 and bv._press_card_idx == -1
	# 24. 5.18: todas as 33 jogaveis multicamadas (A4+B11+C14+D4).
	var all_ok := CardLayerProfile.playable_ids().size() == 33
	var all_detail := ""
	for pid518 in CardLayerProfile.playable_ids():
		var vp518: Dictionary = CardLayeredArt.validate_profile(pid518)
		all_ok = all_ok and int(vp518["layers"]) >= 7 and int(vp518["frames"]) >= 12 \
			and int(vp518["masks"]) == 3 and (vp518["missing"] as Array).is_empty()
		if not (vp518["missing"] as Array).is_empty():
			all_detail += "%s missing=%s; " % [pid518, str(vp518["missing"])]
	_add("ref518_all_33_playable_layered", all_ok, all_detail + "33 jogaveis L>=7 F>=12 M=3")

	# 25. 5.18: reservas E fora do baralho e sem camadas jogaveis.
	var res_ok := true
	for rid518 in CardLayerProfile.CLASS_E:
		res_ok = res_ok and not CardLayerProfile.is_layered(rid518) \
			and CardDB.card_def(rid518).is_empty()
	_add("ref518_reserves_not_playable", res_ok, "5 reservas classe E separadas")

	# 26. 5.18: niveis de apresentacao 0-5 e cache/preload seletivo.
	var la518 := CardLayeredArt.new()
	var lvl_ok: bool = la518.setup("sera_dark_surge") and la518.built
	for lvl518 in [0, 1, 2, 3, 4, 5]:
		la518.set_state(lvl518, Vector2(0.3, -0.2), 0.5 if lvl518 == 5 else 0.0)
		lvl_ok = lvl_ok and la518.quality == lvl518
	la518.queue_free()
	var pre518 := CardLayeredArt.preload_card("vex_zero_edge")
	lvl_ok = lvl_ok and pre518 >= 20 and CardLayeredArt.cache_size() <= CardLayeredArt.CACHE_CAP
	_add("ref518_presentation_levels_cache", lvl_ok,
		"niveis 0-5 preload=%d cache=%d/%d" % [pre518, CardLayeredArt.cache_size(), CardLayeredArt.CACHE_CAP])

	# 27. 5.18: quadros novos seq518 integrados (se presentes) e Vex defesa.
	var mid518_total := 0
	var mid518_detail := ""
	for hero518 in Sequence59.HEROES:
		if true:
			var n518: int = Sequence59.mid518_count(hero518)
			mid518_total += n518
			mid518_detail += "%s=%d " % [hero518, n518]
	_add("ref518_character_mid_frames", mid518_total >= 16,
		mid518_detail + "total=%d" % mid518_total)

	# 28. 5.19: personalidade de movimento individual das 33 cartas.
	var pers_ok := true
	var pers_seen := {}
	for pid519 in CardLayerProfile.playable_ids():
		var pp519 := CardLayerProfile.motion_personality(pid519)
		var key519 := "%.3f/%.3f/%.3f" % [pp519["freq"], pp519["amp"], pp519["intensity"]]
		pers_ok = pers_ok and float(pp519["freq"]) > 0.3 and float(pp519["amp"]) > 0.2
		pers_seen[key519] = true
	pers_ok = pers_ok and pers_seen.size() >= 30
	var d519 := CardLayerProfile.motion_personality("rinne_calm_breath")
	var a519 := CardLayerProfile.motion_personality("sera_veil_flame")
	pers_ok = pers_ok and float(d519["freq"]) < float(a519["freq"])
	_add("ref519_card_motion_personality", pers_ok,
		"personalidades distintas=%d/33 D freq=%.2f A freq=%.2f" % [pers_seen.size(), d519["freq"], a519["freq"]])

	# 29. 5.19: cache com orcamento de bytes e cap reduzido.
	var cache_ok: bool = CardLayeredArt.CACHE_CAP <= 160 \
		and CardLayeredArt.cache_bytes_est() <= CardLayeredArt.CACHE_BYTE_BUDGET + 8 * 1024 * 1024
	_add("ref519_cache_byte_budget", cache_ok,
		"cache=%d/%d bytes_est=%d orcamento=%d" % [CardLayeredArt.cache_size(), CardLayeredArt.CACHE_CAP, CardLayeredArt.cache_bytes_est(), CardLayeredArt.CACHE_BYTE_BUDGET])

	# 30. 5.19: feedbacks sonoros novos existem e dedupe nao quebra.
	var audio_ok := true
	for sfx519 in ["card_draw", "card_discard", "cancel", "heal", "hover"]:
		audio_ok = audio_ok and AudioManager.sfx_streams.has(sfx519)
	AudioManager.play("card_draw")
	AudioManager.play("card_draw")
	_add("ref519_audio_feedbacks", audio_ok, "card_draw/discard/cancel/heal/hover sintetizados + dedupe")

	# 31. 5.19: idle Kaelen/Vex perceptivel (amplitudes do rig).
	var rig519: Dictionary = CharacterExpressions.RIG_PROFILES
	var idle_ok: bool = float(rig519["kaelen"]["breath_y"]) >= 2.0 \
		and float(rig519["vex"]["breath_y"]) >= 2.2 \
		and float(rig519["vex"]["cloth_rot"]) >= 0.8
	_add("ref519_idle_amplitudes", idle_ok,
		"kaelen breath_y=%.1f vex breath_y=%.1f cloth=%.2f" % [rig519["kaelen"]["breath_y"], rig519["vex"]["breath_y"], rig519["vex"]["cloth_rot"]])

	# 32. 5.21B: distritos de Véspera, mapeamento funcional e fallback de assets.
	var reg521 := CityAssetRegistry.new()
	reg521.load_manifest()
	var ids521 := CityAssetRegistry.district_ids()
	var dist_ok: bool = ids521.size() == 16
	for need521 in ["beacon_tower", "cathedral", "order_archive", "city_council", "city_walls",
			"plaza_bonds", "ash_tavern", "memory_forge", "veil_garden", "infirmary",
			"night_market", "lower_docks", "forgotten_museum", "east_cistern",
			"iron_docks", "watcher_room"]:
		dist_ok = dist_ok and ids521.has(need521)
	dist_ok = dist_ok and CityAssetRegistry.is_functional("ash_tavern") \
		and CityAssetRegistry.is_functional("city_walls") \
		and not CityAssetRegistry.is_functional("cathedral") \
		and not CityAssetRegistry.is_functional("night_market")
	for d521 in CityAssetRegistry.DISTRICTS:
		var pos521 := reg521.district_pos(String(d521["id"]))
		dist_ok = dist_ok and pos521.x >= 0.0 and pos521.x <= 1.0 and pos521.y >= 0.0 and pos521.y <= 1.0
		dist_ok = dist_ok and ResourceLoader.exists(reg521.interior_background(String(d521["id"])))
	_add("ref521_city_districts", dist_ok,
		"16 distritos, 6 funcionais, fallback de interior ok, manifesto=%s assets=%d" % [reg521.manifest_loaded, reg521.asset_count])

	# 33. 5.21B: câmera panorâmica nunca revela área vazia; zoom/pan/foco.
	var cam521 := CityCameraController.new()
	cam521.set_viewport(Vector2(1280, 720))
	cam521.reset_overview()
	var cam_ok: bool = cam521.inside_world()
	cam521.zoom_at(Vector2(640, 360), 3.0)
	for i521 in range(30):
		cam521.step(1.0 / 60.0)
	cam_ok = cam_ok and cam521.inside_world() and cam521.zoom > cam521.fit_zoom()
	cam521.pan_by_screen_delta(Vector2(-9000, -9000))
	cam521.release_drag()
	for i521 in range(90):
		cam521.step(1.0 / 60.0)
	cam_ok = cam_ok and cam521.inside_world()
	cam521.focus_world(Vector2(200, 200))
	for i521 in range(90):
		cam521.step(1.0 / 60.0)
	cam_ok = cam_ok and cam521.inside_world()
	cam521.set_viewport(Vector2(2340, 1080))
	cam521.reset_overview()
	cam_ok = cam_ok and cam521.inside_world()
	_add("ref521_city_camera", cam_ok,
		"zoom/pan/foco/resize dentro do mundo, fit=%.3f" % cam521.fit_zoom())

	# 34. 5.21B: níveis de qualidade realmente reduzem custo; ambientes existem.
	var q521 := CityQualityManager.new()
	q521.set_level("alto")
	var hi521 := [q521.particle_scale(), q521.population_count(), q521.fog_planes()]
	q521.set_level("baixo")
	var lo521 := [q521.particle_scale(), q521.population_count(), q521.fog_planes()]
	q521.set_level("reduzido")
	var qual_ok: bool = hi521[0] > lo521[0] and hi521[1] > lo521[1] and hi521[2] > lo521[2] \
		and q521.reduced() and not q521.inertia_enabled() \
		and CityQualityManager.normalize("invalido") == "alto"
	for amb521 in ["city", "sea", "wind", "rain", "forge", "tavern"]:
		qual_ok = qual_ok and AudioManager.sfx_streams.has("amb_" + amb521)
	_add("ref521_city_quality_audio", qual_ok,
		"alto=%s baixo=%s ambientes=6" % [str(hi521), str(lo521)])

	# 35. 5.21.1: polígonos UV, ícones e sequências desenhadas integrados.
	var poly_ok := reg521.asset_count >= 260
	for d5211 in ids521:
		poly_ok = poly_ok and reg521.district_polygon(String(d5211)).size() >= 3
		poly_ok = poly_ok and reg521.icon_path(String(d5211)) != ""
	for seq5211 in ["beacon_flame", "beacon_beam", "chimney_smoke",
			"water_ripple", "merchant_walk", "guard_walk", "residents_talk",
			"transition_fog_veil", "rain_fall"]:
		poly_ok = poly_ok and reg521.sequence_paths(seq5211).size() >= 8
	poly_ok = poly_ok and reg521.asset_by_name("ui", "location_plaque") != "" \
		and reg521.asset_by_name("lighting", "beacon_glow") != "" \
		and reg521.asset_by_name("weather", "fog_bank_01") != ""
	_add("ref5211_polygons_icons_sequences", poly_ok,
		"16 poligonos+icones, sequencias desenhadas, assets=%d" % reg521.asset_count)

	# 36. 5.22: tela cheia cover — pintura preenche a tela sem letterbox,
	# câmera nunca revela fora da composição e todo distrito é alcançável
	# por foco dentro do chrome (substitui a antiga área segura 5.21.1).
	var safe_ok := true
	for res522 in [Vector2(960, 540), Vector2(1280, 720), Vector2(1080, 720),
			Vector2(2340, 1080)]:
		var cam522 := CityCameraController.new()
		cam522.set_viewport(res522)
		cam522.reset_overview()
		var cover_ok: bool = CityAssetRegistry.WORLD_SIZE.x * cam522.zoom >= res522.x - 0.5 \
			and CityAssetRegistry.WORLD_SIZE.y * cam522.zoom >= res522.y - 0.5
		safe_ok = safe_ok and cover_ok and cam522.inside_world()
		for did522 in ["watcher_room", "beacon_tower", "lower_docks", "iron_docks"]:
			cam522.focus_world(reg521.district_pos(did522) * CityAssetRegistry.WORLD_SIZE)
			cam522.center = cam522.target_center
			cam522.zoom = cam522.target_zoom
			var sp522 := cam522.world_to_screen(
				reg521.district_pos(did522) * CityAssetRegistry.WORLD_SIZE)
			safe_ok = safe_ok and cam522.inside_world() \
				and sp522.y >= 54.0 and sp522.y <= res522.y - 56.0 \
				and sp522.x >= 10.0 and sp522.x <= res522.x - 10.0
	_add("ref522_cover_fullscreen", safe_ok,
		"cover sem letterbox + foco alcancavel em 960x540/1280x720/1080x720/2340x1080")

	# 37. 5.21.1: sem máscaras/transições mortas no manifesto consumido.
	var kinds_ok := true
	for a5211 in reg521._manifest.get("assets", []):
		var f5211 := String(a5211.get("file", ""))
		kinds_ok = kinds_ok and not f5211.contains("mask") \
			and not f5211.contains("iris") and not f5211.contains("_sheet")
	_add("ref5211_no_dead_assets", kinds_ok,
		"mascaras 12-16, iris e folhas fora do pacote")

	bv.queue_free()
	await get_tree().process_frame
	GameState.finish_run(false)
	_add("anim_victory_defeat_mid_flight", vic_ok, "vitoria durante card_fly limpa hover e press sem travar")

	# 11. Movimento Reduzido completo em BattleView e SquadFormation
	GameState.reset_campaign()
	GameState.reduced_motion = true
	GameState.selected_squad = ["rinne", "kaelen", "sera"]
	GameState.start_new_run()
	var bv_rm: Control = BattleViewScript.new()
	bv_rm.room_type = "combat"
	add_child(bv_rm)
	await get_tree().process_frame
	bv_rm.hand = [CardDB.make_card("kaelen_iron_slash")]
	bv_rm.energy = 3
	bv_rm._rebuild_fanned_hand_nodes()
	bv_rm._update_fanned_cards(1.0)
	bv_rm.play_card(0)
	var rm_battle_ok: bool = (not bv_rm.card_fly.is_empty()) and String(bv_rm.card_fly[0].get("phase", "")) == "reduced"
	bv_rm._process(0.016)
	var port0: TextureRect = bv_rm.hero_boxes[0]["port"]
	rm_battle_ok = rm_battle_ok and port0.scale == Vector2.ONE and is_equal_approx(port0.rotation, 0.0)
	bv_rm.queue_free()
	await get_tree().process_frame
	GameState.finish_run(false)

	GameState.cli_initial_tab = 3
	var town_rm := TownScenePacked.instantiate()
	add_child(town_rm)
	await get_tree().process_frame
	var form_rm: Control = town_rm.content_container.get_child(0)
	var child_cnt_before: int = form_rm.heroes[0].art.get_parent().get_child_count()
	form_rm._toggle_preview()
	form_rm._process(0.016)
	var child_cnt_after: int = form_rm.heroes[0].art.get_parent().get_child_count()
	var rm_squad_ok: bool = is_equal_approx(float(form_rm.heroes[1].arrival), 1.0) \
		and child_cnt_after == child_cnt_before \
		and is_equal_approx((form_rm.heroes[1].art as TextureRect).scale.x, 0.94)
	town_rm.queue_free()
	await get_tree().process_frame
	GameState.reduced_motion = false
	GameState.reset_campaign()
	_add("anim_reduced_motion_battle_and_squad", rm_battle_ok and rm_squad_ok,
		"Combate phase=reduced + SquadFormation sem slide/fantasma/zoom")

	# 12. Spam rapido de foco, cancelamento, alvo invalido e acoes sem vazamento
	await get_tree().process_frame
	var orph_a := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	GameState.selected_squad = ["rinne", "vex", "kaelen"]
	GameState.start_new_run()
	var bv_sp: Control = BattleViewScript.new()
	bv_sp.room_type = "combat"
	add_child(bv_sp)
	await get_tree().process_frame
	bv_sp.selected_target = 99
	for _k in range(30):
		bv_sp.hovered_card_idx = _k % maxi(1, bv_sp.hand.size())
		bv_sp._process(0.016)
		bv_sp.hovered_card_idx = -1
		bv_sp._process(0.016)
	bv_sp.energy = 10
	while not bv_sp.hand.is_empty() and not bv_sp.battle_over:
		if not bv_sp.play_card(0):
			break
		bv_sp._process(0.016)
	bv_sp.queue_free()
	await get_tree().process_frame
	await get_tree().process_frame
	GameState.finish_run(false)
	GameState.reset_campaign()
	var orph_b := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	_add("anim_rapid_spam_and_cancel", orph_b <= orph_a,
		"spam de foco/cancelamento/alvo invalido: orfaos antes=%d depois=%d" % [orph_a, orph_b])


func _check_contact() -> void:
	GameState.reset_campaign()
	GameState.battle_speed = 1.0
	GameState.reduced_motion = false
	GameState.selected_squad = ["vex", "kaelen", "rinne"]
	GameState.start_new_run()
	var v: Control = BattleViewScript.new()
	v.room_type = "combat"
	add_child(v)
	await get_tree().process_frame
	var draws: Array = []
	for particles in [false, true]:
		v.hand.clear()
		v.draw_pile.clear()
		v.discard_pile.clear()
		for i in range(8):
			var card: Dictionary = CardDB.make_card("vex_quick_dagger")
			card["serial"] = i
			v.discard_pile.append(card)
		seed(52052)
		if particles:
			v._spawn_exhaust_embers(Vector2.ZERO, Color.WHITE)
		v._draw_cards(5)
		draws.append(v.hand.map(func(c): return c["serial"]))
	_add("fx_rng", draws[0] == draws[1], str(draws))
	v.hand = [CardDB.make_card("vex_quick_dagger"), CardDB.make_card("kaelen_iron_slash")]
	v.energy = 5
	v.selected_target = 0
	v.enemies[0].merge({"hp":120, "max_hp":120, "shield":0, "action_cd":8}, true)
	v._refresh_ui()
	v.hovered_card_idx = 0
	v._update_fanned_cards(1.0)
	var btn: Button = v.card_nodes[0]
	var center := btn.get_global_transform() * (btn.size * 0.5)
	var first: bool = v.play_card(0)
	var hp1 := int(v.enemies[0]["hp"])
	var label: Label = v.enemy_boxes[0]["hp_num"]
	var origin := center.is_equal_approx(btn.get_global_transform() * (btn.size * 0.5))
	var ready: bool = first and hp1 < 120 and label.text == "120" and v.combo_dmg_total == 0
	v._process(0.48)
	var second: bool = v.play_card(0)
	var hp2 := int(v.enemies[0]["hp"])
	v._process(0.20)
	var mid: bool = label.text == str(hp1) and hp2 < hp1
	v._process(0.45)
	var total := int(v.combo_dmg_total)
	v._process(0.60)
	var done: bool = label.text == str(hp2) and v.combo_dmg_total == total and v.hand.is_empty() and v.card_fly.is_empty()
	_add("fx_contacts", origin and ready and second and mid and done,
		"PV 120 / %d / %d, origem %s, inicial %s, intermediário %s, final %s" % [hp1, hp2, origin, ready, mid, done])
	v.hand = [CardDB.make_card("kaelen_iron_slash")]
	v._rebuild_fanned_hand_nodes()
	var held: Button = v.card_nodes[0]
	var energy := int(v.energy)
	var discarded := int(v.discard_pile.size())
	held.button_down.emit()
	v._process(0.38)
	held.button_up.emit()
	held.pressed.emit()
	_add("fx_cancel", v.hand.size() == 1 and v.energy == energy and v.discard_pile.size() == discarded and v.enemies[0]["hp"] == hp2 and v.card_fly.is_empty(), "Prévia longa preserva mão, PA, descarte e PV")
	# 5.14: inspecao modal aberta pelo toque longo fecha antes de jogar.
	v._inspect_view.close_view()
	for _k514 in range(30):
		v._inspect_view._process(0.05)
	v.energy = 5
	var played: bool = v.play_card(0)
	GameState.squad_hp = 0
	v._on_defeat()
	v._process(0.30)
	v._process(0.45)
	v._process(0.35)
	_add("fx_defeat", played and v.defeat_pending and v.card_fly.is_empty() and v.hovered_card_idx == -1, "Derrota durante voo sem retenção da carta")
	v.queue_free()
	await get_tree().process_frame
	GameState.finish_run(false)
	GameState.reset_campaign()


func _check_etapa_54() -> void:
	# 1. Materiais editados das cartas (5.4): carregamento e centro transparente real
	var fb := CharacterExpressions.load_tex_safe("res://assets/ui/cards54/focus_border.png")
	var fm := CharacterExpressions.load_tex_safe("res://assets/ui/cards54/foil_mask.png")
	var dc := CharacterExpressions.load_tex_safe("res://assets/ui/cards54/deny_cost.png")
	var mat_ok: bool = fb != null and fm != null and dc != null \
		and fb.get_size() == Vector2(672, 1008) and fm.get_size() == Vector2(672, 1008) \
		and dc.get_size() == Vector2(128, 128)
	if mat_ok:
		var fb_img := fb.get_image()
		var dc_img := dc.get_image()
		mat_ok = fb_img != null and dc_img != null \
			and fb_img.get_pixel(336, 504).a < 0.02 \
			and dc_img.get_pixel(64, 64).a < 0.02
	_add("art54_materials_loaded_and_alpha", mat_ok,
		"focus_border=%s foil_mask=%s deny_cost=%s (centro transparente)" % [
			str(fb.get_size() if fb != null else Vector2.ZERO),
			str(fm.get_size() if fm != null else Vector2.ZERO),
			str(dc.get_size() if dc != null else Vector2.ZERO)
		])

	# 2. Simulacao controlada de ausencia de recursos e fallback da Suprema da Rinne -> aegis sem duplicacao
	GameState.reset_campaign()
	GameState.selected_squad = ["rinne", "kaelen", "sera"]
	GameState.start_new_run()
	CharacterExpressions.set_simulated_missing_assets("rinne", true)
	var bv54: Control = BattleViewScript.new()
	bv54.room_type = "combat"
	add_child(bv54)
	await get_tree().process_frame
	bv54.ego_points = 7
	bv54.sheet_fx.clear()
	bv54.vfx_cache["ego_rinne"] = []
	var sh_before := int(bv54.squad_shield)
	var ego_ok: bool = bv54.use_ego_skill("rinne")
	var fb_key := String(bv54.sheet_fx[0].get("key", "")) if not bv54.sheet_fx.is_empty() else ""
	var ego_fx_ok: bool = ego_ok and bv54.squad_shield > sh_before and bv54.sheet_fx.size() == 1 \
		and fb_key == "aegis" \
		and not CharacterExpressions.has_motion_rig("rinne") \
		and not CharacterExpressions.has_action_poses("rinne")
	CharacterExpressions.set_simulated_missing_assets("rinne", false)
	bv54.vfx_cache.erase("ego_rinne")
	_add("art54_missing_assets_safe", ego_fx_ok,
		"Suprema Rinne fallback key=%s ok=%s escudo %d->%d folhas=%d" % [
			fb_key, str(ego_ok), sh_before, bv54.squad_shield, bv54.sheet_fx.size()])

	# 3. Determinismo de audio + consulta CardDB.card_def sem mutacao de RNG
	var prev_muted := AudioManager.muted
	var hands_by_cond: Array = []
	for cond in range(4):
		bv54.hand.clear()
		bv54.draw_pile.clear()
		bv54.discard_pile.clear()
		for k in range(8):
			var c := CardDB.make_card("vex_quick_dagger")
			c["test_id"] = k
			bv54.discard_pile.append(c)
		seed(52052)
		if cond == 0:
			AudioManager.muted = true
		elif cond == 1:
			AudioManager.muted = false
			AudioManager.play("card_play")
			AudioManager.muted = true
		elif cond == 2:
			AudioManager.muted = false
			for _s in range(8):
				AudioManager.play("slash", 0.08)
			AudioManager.muted = true
		else:
			var _t: String = bv54._trio_effect_text(false)
			AudioManager.muted = false
			AudioManager.play("ego_ult")
			AudioManager.muted = true
		bv54._draw_cards(5)
		hands_by_cond.append(bv54.hand.map(func(item): return int(item["test_id"])))
	AudioManager.muted = prev_muted
	var det_ok: bool = hands_by_cond[0] == hands_by_cond[1] \
		and hands_by_cond[0] == hands_by_cond[2] \
		and hands_by_cond[0] == hands_by_cond[3]
	_add("art54_audio_seed_determinism", det_ok, "52052={mudo,som,cheio,def}: %s" % str(hands_by_cond[0]))

	# 4. Trajetoria de descarte e descarte agrupado fora das zonas criticas (PV/botao)
	bv54.hand = [CardDB.make_card("vex_quick_dagger"), CardDB.make_card("kaelen_iron_slash")]
	bv54.energy = 5
	bv54.enemies[0]["hp"] = 120
	bv54.enemies[0]["max_hp"] = 120
	bv54.selected_target = 0
	bv54._refresh_ui()
	bv54._update_fanned_cards(1.0)
	var hp_rect: Rect2 = bv54._ctrl_rect_in_fx(bv54.enemy_boxes[0]["hp_num"]).grow(4.0)
	var btn_rect: Rect2 = bv54._ctrl_rect_in_fx(bv54.end_turn_btn).grow(2.0)
	bv54.play_card(0)
	var clean_discard := true
	for _f in range(36):
		bv54._process(0.016)
		for fl in bv54.card_fly:
			if String(fl.get("phase", "")) == "discard":
				var pos: Vector2 = fl["from"]
				var t_fl := clampf(float(fl.get("t", 0.0)), 0.0, 1.0)
				if not bool(fl.get("discard_dissolve", false)):
					pos = bv54._curve(fl["from"], fl["discard_ctrl"], fl["to"], t_fl * t_fl * (3.0 - 2.0 * t_fl))
					if hp_rect.has_point(pos) or btn_rect.has_point(pos):
						clean_discard = false
				else:
					if t_fl < 0.55:
						var dpos := (fl["from"] as Vector2).lerp(fl["dissolve_to"], smoothstep(0.0, 0.55, t_fl))
						if hp_rect.has_point(dpos) or btn_rect.has_point(dpos):
							clean_discard = false
	bv54.queue_free()
	await get_tree().process_frame
	GameState.finish_run(false)
	_add("art54_discard_avoids_protected_ui", clean_discard,
		"trajetoria/dissolucao de descarte preservou PV e Encerrar Turno=%s" % str(clean_discard))

	# 5. 10 ciclos com audio ativo sem crescimento de nos orfaos
	await get_tree().process_frame
	var orph0 := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	AudioManager.muted = false
	for _c in range(10):
		GameState.cli_initial_tab = _c % 4
		var t10 := TownScenePacked.instantiate()
		add_child(t10)
		await get_tree().process_frame
		AudioManager.play("ui_click")
		t10.queue_free()
		await get_tree().process_frame
		GameState.selected_squad = ["rinne", "sera", "vex"]
		GameState.start_new_run()
		var b10: Control = BattleViewScript.new()
		b10.room_type = "combat"
		add_child(b10)
		await get_tree().process_frame
		AudioManager.play("card_play")
		b10.queue_free()
		await get_tree().process_frame
		GameState.finish_run(false)
	await AudioManager.drain_for_qa()
	AudioManager.muted = prev_muted
	var orph1 := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	GameState.reset_campaign()
	_add("art54_scene_churn_audio_active_leaks", orph1 <= orph0 and not AudioManager._any_playback_active(),
		"10 ciclos com som ativo: orfaos antes=%d depois=%d playbacks=%s" % [orph0, orph1, str(AudioManager._any_playback_active())])

	# 6. Etapa 5.5 — Suprema real da Rinne (ego_rinne.webp) sem duplicacao
	GameState.reset_campaign()
	GameState.selected_squad = ["rinne", "kaelen", "sera"]
	GameState.start_new_run()
	var bv55: Control = BattleViewScript.new()
	bv55.room_type = "combat"
	add_child(bv55)
	await get_tree().process_frame
	bv55.ego_points = 7
	bv55.sheet_fx.clear()
	var sh55_before := int(bv55.squad_shield)
	var ego55_ok: bool = bv55.use_ego_skill("rinne")
	var ego55_key := String(bv55.sheet_fx[0].get("key", "")) if not bv55.sheet_fx.is_empty() else ""
	var ego55_frames := (bv55.sheet_fx[0].get("frames", []) as Array).size() if not bv55.sheet_fx.is_empty() else 0
	_add("int55_ego_rinne_real_sheet",
		ego55_ok and bv55.squad_shield > sh55_before and bv55.sheet_fx.size() == 1 and ego55_key == "ego_rinne" and ego55_frames == 6,
		"ego_rinne key=%s frames=%d folhas=%d escudo %d->%d" % [ego55_key, ego55_frames, bv55.sheet_fx.size(), sh55_before, bv55.squad_shield])

	# 7. Etapa 5.5 — Cinco folhas cards54 carregadas + disparo em voo/contato/exaustao
	var c54_keys := ["card54_draw", "card54_dispatch", "card54_contact", "card54_discard", "card54_exhaust"]
	var c54_loaded := true
	for ck in c54_keys:
		if bv55._vfx_frames(ck).size() != 6:
			c54_loaded = false
	bv55.sheet_fx.clear()
	bv55.hand = [CardDB.make_card("rinne_contain_strike")]
	bv55.energy = 4
	bv55.enemies[0]["hp"] = 120
	bv55.enemies[0]["max_hp"] = 120
	bv55._refresh_ui()
	bv55._update_fanned_cards(1.0)
	bv55.play_card(0)
	var saw_flight := false
	var saw_contact_sheet := false
	for _step in range(80):
		bv55._process(0.016)
		for fl in bv55.card_fly:
			if String(fl.get("phase", "")) == "flight":
				saw_flight = true
		for sx in bv55.sheet_fx:
			if String(sx.get("key", "")) == "card54_contact":
				saw_contact_sheet = true
	_add("int55_card54_sheets_and_dispatch", c54_loaded and saw_flight and saw_contact_sheet,
		"5 folhas=6q:%s voo_dispatch=%s contato=%s" % [str(c54_loaded), str(saw_flight), str(saw_contact_sheet)])

	# 8. Etapa 5.5 — Rig articulado (7 camadas) e 5 poses exibidas nos 4 protagonistas
	bv55.queue_free()
	await get_tree().process_frame
	GameState.finish_run(false)
	var all_rigs_ok := true
	var all_poses_ok := true
	var pose_counts := {}
	for squad_pair in [["rinne", "kaelen", "sera"], ["vex", "rinne", "sera"]]:
		GameState.selected_squad = squad_pair
		GameState.start_new_run()
		var bvh: Control = BattleViewScript.new()
		bvh.room_type = "combat"
		add_child(bvh)
		await get_tree().process_frame
		for hb in bvh.hero_boxes:
			var hcid := String(hb["cid"])
			if pose_counts.has(hcid):
				continue
			var pres: CharacterPresentation = hb.get("pres") as CharacterPresentation
			if pres == null or not pres.rig_active or not CharacterExpressions.has_motion_rig(hcid) or not CharacterExpressions.has_action_poses(hcid):
				all_rigs_ok = false
				pose_counts[hcid] = 0
				continue
			bvh._trigger_hero_action(hcid, "attack", bvh._enemy_anchor(0))
			for _f in range(38):
				bvh._process(0.016)
			pose_counts[hcid] = pres.seen_action_poses.size()
			if pres.seen_action_poses.size() < 5:
				all_poses_ok = false
		bvh.queue_free()
		await get_tree().process_frame
		GameState.finish_run(false)
	_add("int55_four_heroes_rig_and_poses", all_rigs_ok and all_poses_ok and pose_counts.size() == 4,
		"rigs=%s poses=%s" % [str(all_rigs_ok), str(pose_counts)])

	# 9. Etapa 5.6 — Sera preserva restore_cloak no torso + cutin_canvas acima de sheet_canvas com atraso da Suprema
	GameState.reset_campaign()
	GameState.reduced_motion = false
	GameState.selected_squad = ["rinne", "kaelen", "sera"]
	GameState.start_new_run()
	var bv56: Control = BattleViewScript.new()
	bv56.room_type = "combat"
	add_child(bv56)
	await get_tree().process_frame
	var sera_cloak_ok := false
	var sera_face_ok := false
	for hb in bv56.hero_boxes:
		if String(hb["cid"]) == "sera":
			var spres: CharacterPresentation = hb.get("pres") as CharacterPresentation
			if spres != null and spres.rig_active and spres._torso_mat != null and spres._head_mat != null:
				sera_face_ok = bool(spres._head_mat.get_shader_parameter("restore_sera_face")) \
					and spres._head_mat.get_shader_parameter("source_art") is Texture2D \
					and not bool(spres._torso_mat.get_shader_parameter("restore_sera_face"))
				sera_cloak_ok = bool(spres._torso_mat.get_shader_parameter("restore_cloak")) \
					and not bool(spres._head_mat.get_shader_parameter("restore_cloak")) \
					and bool(spres._head_mat.get_shader_parameter("has_face_atlas"))
	_add("ref56_sera_restore_cloak_active", sera_cloak_ok, "Sera Layer_torso restore_cloak=%s" % str(sera_cloak_ok))
	_add("sera_face_detail", sera_face_ok, "Sera Layer_head source_art=%s" % str(sera_face_ok))

	bv56.ego_points = 7
	bv56.sheet_fx.clear()
	var ego56_ok: bool = bv56.use_ego_skill("rinne")
	var cutin_above: bool = bv56.cutin_canvas != null and bv56.sheet_canvas != null \
		and bv56.cutin_canvas.get_index() > bv56.sheet_canvas.get_index()
	var ego56_delay := float(bv56.sheet_fx[0].get("delay", 0.0)) if not bv56.sheet_fx.is_empty() else 0.0
	_add("ref56_cutin_above_sheet_and_separated",
		ego56_ok and cutin_above and ego56_delay >= 0.40,
		"cutin_above=%s ego_delay=%.2fs" % [str(cutin_above), ego56_delay])

	# 10. Etapa 5.7 — Iluminacao das cartas (shader card_art_grade, perfis escuro/claro e carta indisponivel legivel)
	bv56.hand = [
		CardDB.make_card("vex_thousand_fangs"),
		CardDB.make_card("rinne_contain_strike"),
	]
	bv56.energy = 0
	bv56._refresh_ui()
	bv56._update_fanned_cards(1.0)
	var btn_dark: Button = bv56.card_nodes[0]
	var btn_bright: Button = bv56.card_nodes[1]
	var g_dark: ShaderMaterial = btn_dark.get_meta("grade_mat", null)
	var g_bright: ShaderMaterial = btn_bright.get_meta("grade_mat", null)
	var unavail_alpha := (btn_dark.get_meta("art_bg") as TextureRect).modulate.a if btn_dark.has_meta("art_bg") else 0.0
	var unavail_desat := float(g_dark.get_shader_parameter("desat")) if g_dark != null else 0.0
	bv56.energy = 3
	bv56._refresh_ui()
	var avail_desat := float(g_dark.get_shader_parameter("desat")) if g_dark != null else 1.0
	var exp_dark := float(g_dark.get_shader_parameter("exposure")) if g_dark != null else 0.0
	var exp_bright := float(g_bright.get_shader_parameter("exposure")) if g_bright != null else 0.0
	var light_ok := g_dark != null and g_bright != null and exp_dark > exp_bright \
		and unavail_alpha >= 0.80 and unavail_desat >= 0.35 and avail_desat <= 0.01
	_add("ref57_card_lighting_and_composition", light_ok,
		"exp dark=%.2f>bright=%.2f unavail_a=%.2f desat=%.2f->%.2f" % [exp_dark, exp_bright, unavail_alpha, unavail_desat, avail_desat])

	# 11. Etapa 5.7 — Ciclo de animacoes das cartas (hover >=15%, sheen, settle, draw_dur)
	bv56.hovered_card_idx = 0
	bv56._update_fanned_cards(0.05)
	var hov_sheen := float(btn_dark.get_meta("sheen_t", 0.0))
	var hov_scale := btn_dark.scale.x
	var card_anim_ok: bool = bv56.CARD_DRAW_DUR >= 0.22 and hov_sheen > 0.0 and hov_scale > 1.0
	_add("ref57_card_animations_cycle", card_anim_ok,
		"draw_dur=%.2f sheen=%.2f hov_scale=%.2f" % [bv56.CARD_DRAW_DUR, hov_sheen, hov_scale])

	# 12. Etapa 5.8 — Hitstop localizado ativo em modo normal e zerado em Movimento Reduzido + curvas individuais
	GameState.reduced_motion = false
	bv56._hitstop_t = 0.0
	bv56._present_damage(0, 18, false, Color.WHITE)
	var hs_normal: float = bv56._hitstop_t
	GameState.reduced_motion = true
	bv56._hitstop_t = 0.0
	bv56._present_damage(0, 18, false, Color.WHITE)
	var hs_reduced: float = bv56._hitstop_t
	GameState.reduced_motion = false
	var curves_distinct: bool = CharacterExpressions.action_motion_curve("rinne")["hit_dx"] != CharacterExpressions.action_motion_curve("vex")["hit_dx"] \
		and CharacterExpressions.action_motion_curve("sera")["hit_dy"] != CharacterExpressions.action_motion_curve("kaelen")["hit_dy"]
	_add("ref58_hitstop_and_hero_curves", hs_normal >= 0.03 and hs_reduced == 0.0 and curves_distinct,
		"hitstop normal=%.3fs reduced=%.3fs curves_distinct=%s" % [hs_normal, hs_reduced, str(curves_distinct)])

	# 13. Etapa 5.8/5.9 — Contrato extensivel de sequencias customizadas com fallback seguro
	CharacterExpressions.register_action_sequence("rinne", "test_seq", {
		"return_to_state": "rest",
		"frames": [
			{"name": "f1", "path": CharacterExpressions.action_pose_path("rinne", "01_prepare"), "dur": 0.10, "offset": Vector2(2, -1), "scale": 1.02, "contact": false},
			{"name": "f2", "path": CharacterExpressions.action_pose_path("rinne", "03_contact"), "dur": 0.12, "offset": Vector2(8, -2), "scale": 1.04, "contact": true},
		]
	})
	var rf1 := CharacterExpressions.resolve_sequence_frame("rinne", "test_seq", 0.05)
	var rf2 := CharacterExpressions.resolve_sequence_frame("rinne", "test_seq", 0.15)
	var rf_miss := CharacterExpressions.resolve_sequence_frame("rinne", "nonexistent_seq", 0.05)
	CharacterExpressions.unregister_action_sequence("rinne", "test_seq")
	var seq_ok := not rf1.is_empty() and String(rf1["name"]) == "f1" and not bool(rf1["contact"]) \
		and not rf2.is_empty() and String(rf2["name"]) == "f2" and bool(rf2["contact"]) \
		and rf_miss.is_empty()
	_add("ref58_extensible_sequence_contract", seq_ok, "custom f1/f2 + contact + fallback=%s" % str(seq_ok))

	bv56.queue_free()
	await get_tree().process_frame
	GameState.finish_run(false)
	GameState.reset_campaign()


# =============================================================================
# Etapa 5.9 — Integracao artistica e animacao cinematografica
# =============================================================================
func _check_etapa_59() -> void:
	Sequence59.register_all()
	var cats := ["attack", "damage", "defense", "cast", "ultimate", "exhaustion", "victory", "defeat"]
	# 1. Sequencias registradas p/ 4 herois x 8 categorias, duracoes e contato
	var seq_ok := true
	var detail59 := ""
	for cid in Sequence59.HEROES:
		for cat in cats:
			var dur := CharacterExpressions.sequence_duration(cid, cat)
			var want := float(Sequence59.TOTALS[cid][cat])
			var ct := CharacterExpressions.sequence_contact_time(cid, cat)
			if not CharacterExpressions.has_sequence(cid, cat) or absf(dur - want) > 0.02 or ct <= 0.0 or ct >= dur:
				seq_ok = false
				detail59 += " %s/%s(d=%.2f,w=%.2f,ct=%.2f)" % [cid, cat, dur, want, ct]
	var atk_contact := CharacterExpressions.resolve_sequence_frame("rinne", "attack",
		CharacterExpressions.sequence_contact_time("rinne", "attack") + 0.01)
	seq_ok = seq_ok and not atk_contact.is_empty() and bool(atk_contact.get("contact", false)) \
		and int(atk_contact.get("index", -1)) >= 5 # 5.17: mids desenhados antes do contato
	_add("ref59_sequences_registered", seq_ok,
		"4 herois x 8 categorias + contato ataque idx5%s" % detail59)

	# 2. Os 108 quadros de personagem + 70 assets de carta existem no projeto
	var found := 0
	for cid in Sequence59.HEROES:
		for cat in Sequence59.SEQ_FRAMES.keys():
			for fn in Sequence59.SEQ_FRAMES[cat]:
				if ResourceLoader.exists(Sequence59.seq_path(cid, String(cat), String(fn))):
					found += 1
		for fn in Sequence59.ATTACK_NEW:
			if ResourceLoader.exists(Sequence59.seq_path(cid, "attack", String(fn))):
				found += 1
	var card_found := 0
	for key in ["neutral", "rinne", "kaelen", "sera", "vex", "ultimate"]:
		if ResourceLoader.exists("res://assets/ui/cards59/frame_%s.webp" % key):
			card_found += 1
	for key in ["foil_gold", "foil_crimson", "foil_spectral", "foil_violet", "foil_shadow",
			"edge_glow", "magic_reflection", "selection_glow"]:
		if ResourceLoader.exists("res://assets/ui/cards59/overlay_%s.webp" % key):
			card_found += 1
	for key in ["crimson_ember", "spectral_shard", "violet_mote", "shadow_fragment",
			"magic_dust", "ash_fragment", "light_streak", "gold_spark"]:
		if ResourceLoader.exists("res://assets/fx/cards59/particles/%s.webp" % key):
			card_found += 1
	for key in ["card_manifest", "card_activation", "card_disintegrate",
			"card_exhaust", "card_rare_reveal", "card_combo"]:
		if ResourceLoader.exists("res://assets/fx/cards59/%s_sheet.webp" % key):
			card_found += 8  # folha = 8 quadros
	_add("ref59_assets_178_present", found == 108 and card_found == 70,
		"personagens=%d/108 cartas=%d/70 (6 molduras+8 overlays+8 particulas+48 quadros)" % [found, card_found])

	# 3. Prioridades e aliases de eventos reais
	var pri_ok := Sequence59.priority("ultimate") == 90 and Sequence59.priority("attack") == 70 \
		and Sequence59.priority("hp_loss") == 65 and Sequence59.priority("block") == 60 \
		and Sequence59.priority("support") == 60 and Sequence59.priority("stress") == 40 \
		and Sequence59.priority("ego") == 90 and Sequence59.priority("aoe") == 70
	_add("ref59_priorities_aliases", pri_ok,
		"ultimate90>attack70>dano65>defesa/cast60>exaustao40; aliases aoe/support/block/hp_loss/stress/ego")

	# 4. Fallback seguro, hold_last (vitoria/derrota/exaustao) e cache limitado
	var miss_ok := CharacterExpressions.resolve_sequence_frame("rinne", "seq_inexistente_59", 0.1).is_empty() \
		and not CharacterExpressions.has_sequence("rinne", "seq_inexistente_59")
	var hold_ok := true
	for cat in ["victory", "defeat", "exhaustion"]:
		var late := CharacterExpressions.resolve_sequence_frame("sera", cat, 99.0)
		hold_ok = hold_ok and not late.is_empty()
	for cid in Sequence59.HEROES:
		for cat in cats:
			var d := CharacterExpressions.sequence_duration(cid, cat)
			for frac in [0.05, 0.35, 0.65, 0.95]:
				CharacterExpressions.resolve_sequence_frame(cid, cat, d * frac)
	var cache_ok := CharacterExpressions.seq_cache_size() <= 56
	_add("ref59_fallback_hold_cache", miss_ok and hold_ok and cache_ok,
		"fallback=%s hold_last=%s cache_seq=%d<=56" % [str(miss_ok), str(hold_ok), CharacterExpressions.seq_cache_size()])

	# 5. Cartas 5.9 carregam (moldura por dono/epifania, foil, particula) e
	#    Movimento Reduzido nao emite particulas texturizadas
	GameState.reset_campaign()
	GameState.selected_squad = ["rinne", "kaelen", "sera"]
	GameState.start_new_run()
	var bv59: Control = BattleViewScript.new()
	bv59.room_type = "combat"
	add_child(bv59)
	await get_tree().process_frame
	var cards_ok := true
	for owner in ["rinne", "kaelen", "sera", "vex", "neutral"]:
		cards_ok = cards_ok and bv59._card59_frame_tex(owner, false) != null \
			and bv59._card59_foil_tex(owner) != null \
			and bv59._card59_particle_tex(owner) != null
	cards_ok = cards_ok and bv59._card59_frame_tex("rinne", true) != null
	GameState.reduced_motion = true
	var dust_before: int = bv59.dust_particles.size()
	bv59._spawn_card59_particles(Vector2(100, 100), "sera", 12, 1.0)
	var rm_ok: bool = bv59.dust_particles.size() == dust_before
	GameState.reduced_motion = false
	bv59._spawn_card59_particles(Vector2(100, 100), "sera", 6, 1.0)
	var emit_ok: bool = bv59.dust_particles.size() > dust_before
	_add("ref59_card_assets_and_reduced_motion", cards_ok and rm_ok and emit_ok,
		"molduras/foils/particulas por dono=%s reduzido_sem_particulas=%s emissao_normal=%s" % [
			str(cards_ok), str(rm_ok), str(emit_ok)])

	# 6. Personalidade: ritmos distintos e Sera mais fluida / Vex mais veloz
	var pers_ok := Sequence59.duration("vex", "attack") < Sequence59.duration("kaelen", "attack") \
		and Sequence59.duration("kaelen", "attack") < Sequence59.duration("rinne", "attack") \
		and Sequence59.duration("rinne", "attack") < Sequence59.duration("sera", "attack") \
		and Sequence59.duration("sera", "cast") > Sequence59.duration("vex", "cast")
	_add("ref59_personality_rhythm", pers_ok,
		"ataque vex=%.2f kaelen=%.2f rinne=%.2f sera=%.2f" % [
			Sequence59.duration("vex", "attack"), Sequence59.duration("kaelen", "attack"),
			Sequence59.duration("rinne", "attack"), Sequence59.duration("sera", "attack")])
	bv59.queue_free()
	await get_tree().process_frame
	GameState.finish_run(false)
	GameState.reset_campaign()

# =============================================================================
# Fases 5.10/5.11 — cartas vivas, materialidade e correcao da derrota
# =============================================================================
func _check_etapa_510() -> void:
	# 1. Perfis das 38 cartas + pilotos com efeito/foco/protecao proprios
	var prof_ok := CardMotionProfiles.ALL_CARD_IDS.size() == 38
	var modes := {}
	for cid in CardMotionProfiles.ALL_CARD_IDS:
		var owner := "neutral"
		for h in ["rinne", "kaelen", "sera", "vex"]:
			if String(cid).begins_with(h + "_"):
				owner = h
		var p := CardMotionProfiles.profile_for(String(cid), owner)
		modes[int(p["mode"])] = true
		prof_ok = prof_ok and String(p["effect"]) != "" and float(p["living"]) > 0.5 \
			and ResourceLoader.exists("res://assets/cards_hi/%s.webp" % cid)
	for pilot in CardMotionProfiles.PILOTS:
		var pp := CardMotionProfiles.profile_for(pilot, pilot.split("_")[0])
		prof_ok = prof_ok and CardMotionProfiles.CARD_OVERRIDES.has(pilot) and float(pp["living"]) >= 1.05
	_add("ref510_profiles_38_pilots_hires", prof_ok and modes.size() >= 5,
		"38 perfis, %d modos vivos, pilotos individuais, artes hi-res presentes" % modes.size())

	# 2. Matematica de movimento: perspectiva, tilt saturado, leque, compra,
	#    arrastar, dissolucao e overshoot com limites seguros
	var puv := CardMotionProfiles.perspective_uv(Vector2(0.9, 0.5), Vector2(1, 0))
	var puv0 := CardMotionProfiles.perspective_uv(Vector2(0.9, 0.5), Vector2.ZERO)
	var tilt_max := CardMotionProfiles.tilt_degrees(Vector2(3, 3), Vector2(10, 7))
	var timing := CardMotionProfiles.draw_timing(8, 0.42)
	var math_ok := puv.x < puv0.x and absf(tilt_max.x) <= 10.01 and absf(tilt_max.y) <= 7.01 \
		and CardMotionProfiles.fan_rotation_deg(-1.0, 8) < 0.0 \
		and CardMotionProfiles.fan_rotation_deg(1.0, 8) > 0.0 \
		and CardMotionProfiles.fan_arc_y(1.0, 8) > CardMotionProfiles.fan_arc_y(0.0, 8) \
		and float(timing["stagger"]) >= 0.04 and float(timing["total"]) < 1.0 \
		and absf(CardMotionProfiles.drag_rotation_deg(5000.0)) <= 13.01 \
		and CardMotionProfiles.dissolve_threshold(0.0) < 0.0 \
		and CardMotionProfiles.dissolve_threshold(1.0) > 1.0 \
		and CardMotionProfiles.ease_out_back(0.8) > 1.0 \
		and CardMotionProfiles.bezier(Vector2.ZERO, Vector2(0, -100), Vector2(100, 0), 0.5).y < -40.0
	_add("ref510_motion_math", math_ok, "perspectiva/tilt/leque/compra/arrastar/dissolucao/overshoot limitados")

	# 3. Legibilidade adaptativa: Guarda do Farol recebe faixa forte
	var leg_ok := CardMotionProfiles.title_shade_alpha("rinne_beacon_guard") > 0.75 \
		and CardMotionProfiles.title_shade_alpha("vex_zero_edge") < 0.72
	_add("ref510_title_legibility_adaptive", leg_ok,
		"beacon=%.2f zero_edge=%.2f" % [CardMotionProfiles.title_shade_alpha("rinne_beacon_guard"),
			CardMotionProfiles.title_shade_alpha("vex_zero_edge")])

	# 4. Correcao da derrota/vitoria: quadro final retido ate a transicao
	var hold_ok := CardMotionProfiles.hold_final_pose("defeat", true, 0.0) \
		and not CardMotionProfiles.hold_final_pose("defeat", false, 0.0) \
		and CardMotionProfiles.hold_final_pose("victory", false, 0.4) \
		and not CardMotionProfiles.hold_final_pose("attack", true, 0.4)
	_add("ref510_defeat_victory_hold", hold_ok, "hold_last respeitado em defeat_pending/victory_delay")

	# 5. Batalha real: nos com material vivo, sombra/espessura, arrastar
	#    cancelado nao consome, clique preservado, voo com face real
	GameState.reset_campaign()
	GameState.selected_squad = ["rinne", "kaelen", "sera"]
	GameState.start_new_run()
	var bv: Control = BattleViewScript.new()
	bv.room_type = "combat"
	add_child(bv)
	await get_tree().process_frame
	await get_tree().process_frame
	bv.hand = [CardDB.make_card("sera_veil_flame"), CardDB.make_card("kaelen_iron_slash"),
		CardDB.make_card("rinne_beacon_guard"), CardDB.make_card("vex_quick_dagger")]
	bv.energy = 9
	bv._refresh_ui()
	bv._update_fanned_cards(1.0)
	var node_ok: bool = bv.card_nodes.size() == 4 and bv._card_shadow_by_uid.size() == 4
	for btn in bv.card_nodes:
		node_ok = node_ok and btn.has_meta("grade_mat") and btn.has_meta("frame_mat") \
			and btn.has_meta("profile")
	bv.hovered_card_idx = 0
	bv._qa510_cursor = Vector2(400, 60)
	for _k in range(14):
		bv._update_fanned_cards(0.016)
	var tilt_ok: bool = (bv.card_nodes[0].get_meta("tilt", Vector2.ZERO) as Vector2).length() > 0.05 \
		and float(bv.card_nodes[0].get_meta("living_amt", 0.0)) > 0.5
	bv._qa510_cursor = Vector2(-9999, -9999)
	var energy_before: int = bv.energy
	var hand_before: int = bv.hand.size()
	bv._drag_idx = 1
	bv._drag_active = true
	bv._drag_start = Vector2(640, 640)
	bv._finish_drag(Vector2(760, 560))
	var cancel_ok: bool = bv.energy == energy_before and bv.hand.size() == hand_before \
		and bv._drag_consumed_click
	var played: bool = bv.play_card(0)
	var flight_ok: bool = played and not bv.card_fly.is_empty() \
		and bv.card_fly.back().has("face_node") \
		and String(bv.card_fly.back().get("phase", "")) == "prep"
	_add("ref510_card_nodes_drag_flight", node_ok and tilt_ok and cancel_ok and flight_ok,
		"nos=%s tilt/vivo=%s cancelar_sem_consumir=%s voo_face_real=%s" % [node_ok, tilt_ok, cancel_ok, flight_ok])

	# 6. 5.12 zonas de soltura: vazio/HUD cancela, inimigo confirma ataque,
	#    esquadrao confirma defensiva, area confirma na zona de area.
	var er512: Array = [Rect2(800, 150, 252, 356)]
	var hr512: Array = [Rect2(300, 200, 220, 320)]
	var area512 := CardInteractionController.zone_of(er512, 26.0)
	var squad512 := CardInteractionController.zone_of(hr512, 22.0)
	var atk512 := CardDB.make_card("kaelen_iron_slash")
	var def512 := CardDB.make_card("rinne_beacon_guard")
	var zone_ok: bool = int(CardInteractionController.classify_drop(atk512, Vector2(560, 80), er512, hr512, area512, squad512)["zone"]) == CardInteractionController.ZONE_CANCEL \
		and int(CardInteractionController.classify_drop(atk512, Vector2(900, 300), er512, hr512, area512, squad512)["zone"]) == CardInteractionController.ZONE_ENEMY \
		and int(CardInteractionController.classify_drop(atk512, Vector2(400, 300), er512, hr512, area512, squad512)["zone"]) == CardInteractionController.ZONE_CANCEL \
		and int(CardInteractionController.classify_drop(def512, Vector2(400, 300), er512, hr512, area512, squad512)["zone"]) == CardInteractionController.ZONE_SQUAD \
		and int(CardInteractionController.classify_drop(def512, Vector2(560, 80), er512, hr512, area512, squad512)["zone"]) == CardInteractionController.ZONE_CANCEL
	_add("ref512_drop_zones", zone_ok, "vazio cancela, inimigo/esquadrao confirmam conforme tipo")

	# 7. 5.12 limite visual do arraste dentro da tela (escala+rotacao).
	var clamped512 := CardInteractionController.clamp_drag_center(Vector2(560, 10), Vector2(140, 190), Vector2(1.22, 1.22), 8.0, Vector2(1280, 720), 8.0)
	var clamp_ok: bool = clamped512.y > 100.0 and clamped512.x >= 80.0 and clamped512.x <= 1200.0
	_add("ref512_drag_screen_clamp", clamp_ok, "centro limitado y=%.0f" % clamped512.y)

	# 8. 5.12 mola amortecida: converge, independente de FPS, sem explodir.
	var pos60 := Vector2.ZERO
	var vel60 := Vector2.ZERO
	for _i in range(90):
		var st60 := CardPhysics.spring_step(pos60, vel60, Vector2(200, 0), 1.0 / 60.0, 210.0, 0.86)
		pos60 = st60["pos"]
		vel60 = st60["vel"]
	var pos30 := Vector2.ZERO
	var vel30 := Vector2.ZERO
	for _i in range(45):
		var st30 := CardPhysics.spring_step(pos30, vel30, Vector2(200, 0), 1.0 / 30.0, 210.0, 0.86)
		pos30 = st30["pos"]
		vel30 = st30["vel"]
	var spring_ok: bool = absf(pos60.x - 200.0) < 2.0 and absf(pos30.x - pos60.x) < 6.0
	_add("ref512_spring_physics", spring_ok, "60fps=%.1f 30fps=%.1f" % [pos60.x, pos30.x])

	# 9. 5.12 maquina de estados encerra cada gesto em IDLE.
	var ctrl512 := CardInteractionController.new()
	ctrl512.hover(0)
	ctrl512.press(0)
	ctrl512.begin_drag()
	ctrl512.finish_drag(false)
	var sm_ok: bool = ctrl512.state == CardInteractionController.ST_IDLE and ctrl512.card_idx == -1
	ctrl512.press(1)
	ctrl512.finish_click()
	sm_ok = sm_ok and ctrl512.state == CardInteractionController.ST_IDLE
	_add("ref512_interaction_state_machine", sm_ok, "historico=%s" % ",".join(ctrl512.history))

	# 10. 5.12 apresentacao: faixa-resumo compacta e inspecao abre/fecha.
	bv.hovered_card_idx = 0
	bv._update_fanned_cards(1.0)
	var panel512: PanelContainer = bv.card_nodes[0].get_meta("desc_panel", null)
	var pres_ok: bool = panel512 != null and panel512.custom_minimum_size.y <= 46.0
	bv._open_inspection(0)
	pres_ok = pres_ok and bv._inspection_open()
	bv._inspect_view.close_view()
	await get_tree().create_timer(0.35).timeout
	pres_ok = pres_ok and not bv._inspection_open()
	_add("ref512_presentation_inspection", pres_ok, "faixa<=46px, inspecao abre/fecha")

	# 11. 5.14 inspecao modal: abrir cancela arraste e bloqueia gameplay.
	bv.energy = 9
	bv._drag_idx = 0
	bv._drag_active = true
	bv._press_card_idx = 0
	var hand514: int = bv.hand.size()
	bv._open_inspection(0)
	var modal_ok: bool = bv._inspection_open() and bv._drag_idx == -1 and not bv._drag_active \
		and bv._ui_locked() and not bv.play_card(0) and bv.energy == 9 and bv.hand.size() == hand514
	bv.end_turn()
	modal_ok = modal_ok and bv.hand.size() == hand514
	bv._inspect_view.close_view()
	await get_tree().create_timer(0.35).timeout
	modal_ok = modal_ok and not bv._inspection_open() and not bv._drag_consumed_click
	_add("ref514_inspection_modal", modal_ok, "arraste cancelado, jogar/encerrar bloqueados, 1o clique preservado")

	# 12. 5.14 multicamadas: perfis dos pilotos, fallback e classificacao 38.
	var lay_ok := true
	for pid in CardLayerProfile.CLASS_A:
		var prof514 := CardLayerProfile.profile(pid)
		lay_ok = lay_ok and prof514["layers"].size() >= 10 and CardLayerProfile.classify(pid) == "A"
	lay_ok = lay_ok and CardLayerProfile.is_layered("sera_ash_rite") \
		and CardLayerProfile.classify("sera_ash_rite") == "C" \
		and not CardLayerProfile.is_layered("sera_spare") \
		and CardLayerProfile.classify("sera_spare") == "E"
	var counts514 := {"A": 0, "B": 0, "C": 0, "D": 0, "E": 0}
	for cid514 in CardMotionProfiles.ALL_CARD_IDS:
		counts514[CardLayerProfile.classify(cid514)] += 1
	lay_ok = lay_ok and CardMotionProfiles.ALL_CARD_IDS.size() == 38 and counts514["A"] == 4 and counts514["E"] == 5
	var la514 := CardLayeredArt.new()
	lay_ok = lay_ok and not la514.setup("sera_spare") and not la514.built
	la514.queue_free()
	_add("ref514_layered_profiles_fallback", lay_ok, "A=%d B=%d C=%d D=%d E=%d cache=%d" % [counts514["A"], counts514["B"], counts514["C"], counts514["D"], counts514["E"], CardLayeredArt.cache_size()])

	# 13. 5.14 localizacao de tipo na inspecao.
	_add("ref514_type_pt", bv._type_pt("ATTACK") == "ATAQUE" and bv._type_pt("SKILL") == "HABILIDADE", "ATTACK->ATAQUE SKILL->HABILIDADE")

	# 14. 5.15 Living Cards: camadas/quadros/mascaras/blends validados por load.
	var liv_ok := true
	var liv_detail := ""
	for pid515 in CardLayerProfile.CLASS_A:
		var v515: Dictionary = CardLayeredArt.validate_profile(pid515)
		liv_ok = liv_ok and int(v515["layers"]) >= 10 and int(v515["masks"]) == 3 \
			and (v515["missing"] as Array).is_empty() and v515["blends"].has("screen")
		liv_detail += "%s L%d F%d M%d; " % [pid515, int(v515["layers"]), int(v515["frames"]), int(v515["masks"])]
	var vex_prof: Dictionary = CardLayerProfile.profile("vex_quick_dagger")
	var veil_order := 99
	var subj_order := 99
	for cfg515 in vex_prof["layers"]:
		if String(cfg515["name"]) == "shadow_veil":
			veil_order = int(cfg515["order"])
		if String(cfg515["name"]) == "main_subject":
			subj_order = int(cfg515["order"])
	liv_ok = liv_ok and veil_order < subj_order
	var la515 := CardLayeredArt.new()
	liv_ok = liv_ok and la515.setup("vex_quick_dagger") and la515.built \
		and la515.masks_loaded == 3 and "screen" in la515.blends_used \
		and "multiply" in la515.blends_used
	la515.set_state(2, Vector2(0.5, -0.3), 0.5)
	la515.set_state(-1, Vector2.ZERO)
	la515.queue_free()
	var shader515: Shader = load(CardLayeredArt.SHADER_PATH)
	liv_ok = liv_ok and shader515 != null
	_add("ref515_living_cards_layers_masks_blends", liv_ok, liv_detail + "veil<subject shader ok")

	# 15. 5.15 transferencia: 24 componentes (6/heroi) carregaveis.
	var en_ok := true
	var en_n := 0
	for hero515 in ["rinne", "kaelen", "sera", "vex"]:
		for comp515 in ["energy_core", "energy_trail", "energy_ring", "energy_burst", "energy_fragment", "energy_dissipation"]:
			var ep515: String = CardLayerProfile.TRANSITIONS + "/" + hero515 + "/" + comp515 + ".webp"
			if ResourceLoader.exists(ep515) and load(ep515) != null:
				en_n += 1
			else:
				en_ok = false
	_add("ref515_energy_components_24", en_ok and en_n == 24, "componentes=%d/24" % en_n)

	# 16. 5.15 quadros intermediarios desenhados integrados nas sequencias.
	Sequence59.register_all()
	var mid_total := 0
	var mid_detail := ""
	for hero515b in Sequence59.HEROES:
		var n515 := Sequence59.mid515_count(hero515b)
		mid_total += n515
		mid_detail += "%s=%d " % [hero515b, n515]
	var cast_frames: Array = CharacterExpressions.get_action_sequence("sera", "cast").get("frames", [])
	var defeat_frames: Array = CharacterExpressions.get_action_sequence("vex", "defeat").get("frames", [])
	_add("ref515_character_mid_frames", mid_total >= 24 and cast_frames.size() >= 5 and defeat_frames.size() >= 4,
		mid_detail + "total=%d cast_sera=%d defeat_vex=%d" % [mid_total, cast_frames.size(), defeat_frames.size()])

	# 17. 5.15 fallback: carta nao multicamada e recurso ausente nao quebram.
	var fb515 := CardLayeredArt.new()
	var fb_ok: bool = not fb515.setup("sera_spare") and not fb515.built \
		and CardLayeredArt.tex("res://assets/cards_layered/inexistente.webp") == null
	fb515.queue_free()
	_add("ref515_fallback_missing_resource", fb_ok, "fallback pintura base + tex ausente=null")

	# 18. 5.16: 15 cartas multicamadas individualizadas (4 pilotos + 11 B).
	var b_ok := CardLayerProfile.CLASS_B.size() == 11
	var b_detail := ""
	for bid517 in CardLayerProfile.CLASS_B:
		var vb: Dictionary = CardLayeredArt.validate_profile(bid517)
		b_ok = b_ok and int(vb["layers"]) >= 7 and int(vb["frames"]) >= 12 \
			and int(vb["masks"]) == 3 and (vb["missing"] as Array).is_empty()
		b_detail += "%s L%d F%d; " % [bid517, int(vb["layers"]), int(vb["frames"])]
	var la_b := CardLayeredArt.new()
	b_ok = b_ok and la_b.setup("syn_double_eclipse") and la_b.built
	la_b.queue_free()
	_add("ref517_classb_15_multilayer", b_ok, b_detail)

	# 19. 5.16 sinergias: dupla origem/donos.
	var syn_ok := true
	for syn517 in ["syn_double_eclipse", "syn_ash_oath", "syn_anchored_blade"]:
		syn_ok = syn_ok and CardLayerProfile.synergy_owners(syn517).size() == 2
	_add("ref517_synergy_dual_origin", syn_ok, "3 sinergias com 2 donos/origens")

	# 20. 5.17 quadros intermediarios desenhados seq517 integrados.
	var mid517_total := 0
	var mid517_detail := ""
	for hero517 in Sequence59.HEROES:
		var n517 := Sequence59.mid517_count(hero517)
		mid517_total += n517
		mid517_detail += "%s=%d " % [hero517, n517]
	var atk_frames: Array = CharacterExpressions.get_action_sequence("kaelen", "attack").get("frames", [])
	_add("ref517_character_mid_frames", mid517_total >= 40 and atk_frames.size() >= 12,
		mid517_detail + "total=%d ataque_kaelen=%d" % [mid517_total, atk_frames.size()])

	# 21. 5.15.1 reservas: classificadas E, sem carta jogavel registrada.
	var spare_ok := true
	for spare517 in CardLayerProfile.CLASS_E:
		spare_ok = spare_ok and CardLayerProfile.classify(spare517) == "E" \
			and CardDB.card_def(spare517).is_empty()
	_add("ref517_reserve_ids_classified", spare_ok, "5 reservas classe E, nao jogaveis")

	# 22. 5.17 idle: apresentacao com olhar/recuperacao sem quebrar.
	var idle_ok := true
	for hero517b in Sequence59.HEROES:
		var cp := CharacterPresentation.new()
		var cp_rect := TextureRect.new()
		cp.setup(hero517b, cp_rect, "stage", 0)
		cp.step(0.016, 0.0, 0.0)
		idle_ok = idle_ok and cp._gaze_val.length() < 3.0
		cp.queue_free()
		cp_rect.queue_free()
	_add("ref517_idle_gaze_recovery", idle_ok, "olhar discreto + recuperacao pos-acao")

	# 23. 5.16 loops desenhados das pilotos presentes (16/12/12/12).
	var loop_ok := true
	var loop_detail := ""
	for pid517 in CardLayerProfile.CLASS_A:
		var vp: Dictionary = CardLayeredArt.validate_profile(pid517)
		loop_ok = loop_ok and int(vp["frames"]) >= 12 and (vp["missing"] as Array).is_empty()
		loop_detail += "%s F%d; " % [pid517, int(vp["frames"])]
	_add("ref517_pilot_drawn_loops", loop_ok, loop_detail)
	bv.queue_free()
	await get_tree().process_frame
	GameState.finish_run(false)
	GameState.reset_campaign()


# 5.92: mao legivel no caminho real (RunScene com barra de 56 px) e cidade
# ultrawide verificavel. Limites globais em X/Y com cantos transformados,
# custo/nome/efeito em repouso, foco e Encerrar turno inteiro; na cidade,
# cabecalho sem cobrir marcadores, indicacao fora da vista e lista por teclado.
func _check_fase_592() -> void:
	var card_ids := ["vex_quick_dagger", "kaelen_iron_slash", "rinne_beacon_guard",
		"sera_veil_flame", "kaelen_iron_slash", "vex_quick_dagger",
		"rinne_beacon_guard", "sera_veil_flame"]
	# Tamanhos de conteudo das 6 resolucoes (canvas_items/expand, base 1280x720):
	# 960x540, 1280x720, 1600x900 e 1920x1080 -> 1280x720; 1080x720 -> 1280x853;
	# 2340x1080 -> 1560x720.
	var content_sizes := [Vector2(1280, 720), Vector2(1280, 853), Vector2(1560, 720)]
	GameState.reset_campaign()
	GameState.selected_squad = ["rinne", "kaelen", "sera"]
	GameState.start_new_run()
	GameState.enter_map_node(String(GameState.available_node_ids[0]))
	GameState.cli_force_room = "combat"
	var run_sc = RunScenePacked.instantiate()
	add_child(run_sc)
	await get_tree().process_frame
	await get_tree().process_frame
	var bv: Control = run_sc.content_host.get_child(0)
	var problems: Array = []
	var tray_detail := ""
	for sz in content_sizes:
		run_sc.size = sz
		await get_tree().process_frame
		await get_tree().process_frame
		var origin: Vector2 = run_sc.get_global_rect().position
		for n in [1, 5, 8]:
			bv.hand.clear()
			for i in range(n):
				bv.hand.append(CardDB.make_card(card_ids[i]))
			bv.energy = 9
			bv.hovered_card_idx = -1
			bv._rebuild_fanned_hand_nodes()
			bv._update_fanned_cards(1.0)
			await get_tree().process_frame
			bv._update_fanned_cards(1.0)
			var tray: Rect2 = bv.bot_bar_root.get_global_rect()
			tray.position -= origin
			if sz == Vector2(1280, 720) and n == 5:
				tray_detail = "bandeja1280=%s" % str(tray)
			if tray.position.y < -1.5 or tray.end.y > sz.y + 1.5 \
					or tray.position.x < -1.5 or tray.end.x > sz.x + 1.5:
				problems.append("bandeja_%s_mao%d:%s" % [str(sz), n, str(tray)])
			var end_r: Rect2 = bv.end_turn_btn.get_global_rect()
			end_r.position -= origin
			if end_r.end.y > sz.y + 1.5 or end_r.position.y < -1.5 \
					or end_r.end.x > sz.x + 1.5:
				problems.append("encerrar_%s_mao%d:%s" % [str(sz), n, str(end_r)])
			for i in range(bv.card_nodes.size()):
				var btn: Button = bv.card_nodes[i]
				var xf := btn.get_global_transform()
				for corner in [Vector2.ZERO, Vector2(btn.size.x, 0.0),
						Vector2(0.0, btn.size.y), btn.size]:
					var p: Vector2 = xf * corner - origin
					if p.x < -1.5 or p.y < -1.5 or p.x > sz.x + 1.5 or p.y > sz.y + 1.5:
						problems.append("carta%d_canto_%s_mao%d:%s" % [i, str(sz), n, str(p)])
						break
				var desc_panel: Control = btn.get_meta("desc_panel", null)
				var desc_lbl: Label = btn.get_meta("desc_lbl", null)
				var cost_badge: Control = btn.get_meta("cost_badge", null)
				var title_lbl: Label = btn.get_meta("title", null)
				var compact_lbl: Label = btn.get_meta("compact_title", null)
				if desc_panel == null \
						or desc_panel.get_global_rect().end.y - origin.y > sz.y + 1.5:
					problems.append("efeito_fora_carta%d_%s_mao%d" % [i, str(sz), n])
				if desc_lbl == null or not desc_lbl.visible \
						or desc_lbl.text.strip_edges() == "":
					problems.append("sem_efeito_carta%d_%s_mao%d" % [i, str(sz), n])
				if cost_badge == null \
						or cost_badge.get_global_rect().end.y - origin.y > sz.y + 1.5:
					problems.append("custo_fora_carta%d_%s_mao%d" % [i, str(sz), n])
				var name_ok := (title_lbl != null and title_lbl.visible \
						and title_lbl.text.strip_edges() != "") \
					or (compact_lbl != null and compact_lbl.visible \
						and compact_lbl.text.strip_edges() != "")
				if not name_ok:
					problems.append("sem_nome_carta%d_%s_mao%d" % [i, str(sz), n])
			# Foco na carta do meio dentro da tela, com moldura visivel.
			var mid: int = n / 2
			bv.hovered_card_idx = mid
			bv._update_fanned_cards(1.0)
			await get_tree().process_frame
			var fbtn: Button = bv.card_nodes[mid]
			var frame: Control = fbtn.get_meta("focus_frame", null)
			var fxf := fbtn.get_global_transform()
			for corner in [Vector2.ZERO, Vector2(fbtn.size.x, 0.0),
					Vector2(0.0, fbtn.size.y), fbtn.size]:
				var p: Vector2 = fxf * corner - origin
				if p.x < -1.5 or p.y < -1.5 or p.x > sz.x + 1.5 or p.y > sz.y + 1.5:
					problems.append("foco_canto_%s_mao%d:%s" % [str(sz), n, str(p)])
					break
			if frame == null or not frame.visible:
				problems.append("foco_sem_moldura_%s_mao%d" % [str(sz), n])
			bv.hovered_card_idx = -1
			bv._update_fanned_cards(1.0)
	run_sc.queue_free()
	await get_tree().process_frame
	GameState.finish_run(false)
	GameState.reset_campaign()
	_add("mao_592_limites_globais", problems.is_empty(),
		"%s problemas=%s" % [tray_detail, ";".join(problems.slice(0, 6))])

	# Cidade em ultrawide (conteudo 1560x720): marcadores visiveis clicaveis
	# (cabecalho nao cobre), fora da vista com indicacao, lista por teclado.
	GameState.reset_campaign()
	var town = TownScenePacked.instantiate()
	add_child(town)
	await get_tree().process_frame
	await get_tree().process_frame
	town.size = Vector2(1560, 720)
	await get_tree().process_frame
	await get_tree().process_frame
	var city: CityView = town.city_map
	city.apply_quality("reduzido")
	city.camera.reset_overview()
	await get_tree().process_frame
	await get_tree().process_frame
	var city_problems: Array = []
	var header_h := 0.0
	for ch in city.get_children():
		if ch is PanelContainer and (ch as Control).get_global_rect().position.y <= 1.0 \
				and (ch as Control).size.x > 1000.0:
			header_h = (ch as Control).size.y
	if header_h > 52.0:
		city_problems.append("cabecalho_alto:%.0f" % header_h)
	for did in ["cathedral", "watcher_room"]:
		var marker: Vector2 = city.camera.world_to_screen(
			city.registry.district_pos(did) * CityAssetRegistry.WORLD_SIZE)
		if marker.y < header_h:
			city_problems.append("%s_sob_cabecalho:y=%.1f" % [did, marker.y])
	var indicators: Dictionary = {}
	if city.has_method("offscreen_indicators"):
		indicators = city.offscreen_indicators()
	var lower_rect: Rect2 = indicators.get("lower_docks", Rect2())
	if lower_rect.size.x <= 0.0 or lower_rect.position.x < 0.0 \
			or lower_rect.position.y < 0.0 or lower_rect.end.x > 1560.0 \
			or lower_rect.end.y > 720.0:
		city_problems.append("lower_docks_sem_indicacao:%s" % str(lower_rect))
	# Lista de distritos por teclado: foco + Enter abre o Quarto do Vigia.
	city.nav_panel.visible = true
	await get_tree().process_frame
	var watcher_btn: Button = null
	var nav_vb: VBoxContainer = city.nav_panel.get_child(0).get_child(0)
	for b in nav_vb.get_children():
		if b is Button and String((b as Button).text).contains("Quarto do Vigia"):
			watcher_btn = b
	if watcher_btn == null:
		city_problems.append("lista_sem_watcher")
	else:
		(city.nav_panel.get_child(0) as ScrollContainer).ensure_control_visible(watcher_btn)
		watcher_btn.grab_focus()
		await get_tree().process_frame
		for is_pressed in [true, false]:
			var key_enter := InputEventKey.new()
			key_enter.keycode = KEY_ENTER
			key_enter.physical_keycode = KEY_ENTER
			key_enter.pressed = is_pressed
			Input.parse_input_event(key_enter)
			await get_tree().process_frame
		await get_tree().process_frame
		await get_tree().process_frame
		await get_tree().process_frame
		if not city.interior.visible or city.interior.district_id != "watcher_room":
			city_problems.append("lista_teclado_nao_abriu")
		else:
			city.close_interior()
	town.queue_free()
	await get_tree().process_frame
	GameState.reset_campaign()
	_add("cidade_592_ultrawide", city_problems.is_empty(),
		"cabecalho=%.0f indicadores=%s problemas=%s" % [header_h,
			str(indicators.keys()), ";".join(city_problems)])
