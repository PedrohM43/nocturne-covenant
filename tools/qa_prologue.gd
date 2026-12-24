extends "res://tools/qa_agent593.gd"
## Estados preparados em perfil de QA. Partida por cliques em qa_agent593 --entry=menu.
## godot --headless --path . res://tools/qa_prologue.tscn -- --qa-profile
const MENU := "res://scenes/MainMenu.tscn"
const OPENING := "res://scenes/Prologue.tscn"

func _scene(path: String) -> Node:
	get_tree().change_scene_to_file(path)
	await get_tree().scene_changed
	return get_tree().current_scene

func _cold_load() -> bool:
	GameState.reset_campaign()
	return GameState.load_save()

func _continue() -> Node:
	var menu := await _scene(MENU)
	var cont := _find_button(menu, "Continuar")
	if cont == null:
		return menu
	cont.pressed.emit()
	await get_tree().scene_changed
	return get_tree().current_scene

func _disk() -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string(GameState.save_path))

func _sentinel_checks() -> void:
	# O recuo e a derrota encerram a expedição. Só a pista continua na cidade.
	var before := _disk()
	_check("recuo", GameState.finish_run(false,true) and _cold_load() and not GameState.has_resume() and GameState.can_retry_sentinel())
	var quay := _disk()
	_check("recuo_mesmo_ciclo", quay.run.is_empty() and quay.cycle==before.cycle and quay.runs_completed==0 and quay.beacon_hope==before.beacon_hope)
	_check("recuo_mesmos_vinculos", quay.relations==before.relations and quay.gifts==before.gifts and quay.memory_ash==before.memory_ash)
	_check("recuo_pista_explicita", quay.prologue_stage==GameState.SENTINEL_RETRY and quay.watch_order.is_empty())
	var city := await _continue()
	_check("recuo_volta_a_cidade",city.name==&"TownScene" and GameState.can_retry_sentinel())
	await _scene(MENU)
	GameState.selected_squad = ["rinne","vex","sera"]
	_check("recuo_salvar_trio",GameState.save_game() and _cold_load() and GameState.can_retry_sentinel())
	var trip := _disk()
	GameState.debug_fail_save_mode = "promote"
	_check("recuo_sem_sala_fantasma",not GameState.start_new_run() and _disk()==trip and not GameState.run_active and not GameState.has_resume())
	_check("recuo_formacao_preservada",GameState.can_retry_sentinel() and not GameState.save_error.is_empty() and GameState.selected_squad==trip.selected_squad)
	_check("recuo_salvar_na_cidade",GameState.retry_save() and _disk().run.is_empty() and _cold_load() and GameState.can_retry_sentinel())
	_check("recuo_iniciar_de_novo",GameState.start_new_run() and GameState.in_prologue_battle() and GameState.current_floor==1 and GameState.run_floors_cleared==0)
	var retry := _disk()
	_check("recuo_sem_dupla_partida",not GameState.start_new_run() and _disk()==retry and retry.selected_squad==trip.selected_squad and retry.campaign_id==before.campaign_id)
	_check("recuo_reabrir_luta",_cold_load() and GameState.has_resume() and not GameState.can_retry_sentinel())
	var scene := await _continue()
	_check("recuo_inimigo",scene.name==&"RunScene" and GameState.in_prologue_battle() and GameState.room_seed==retry.run.room_seed)
	# Mesmo com o trio trocado na cidade o jogador ainda pode concluir o prólogo.
	scene._on_battle_finished(true)
	await get_tree().scene_changed
	_check("recuo_lucia",get_tree().current_scene.name==&"Prologue" and GameState.prologue_stage=="lucia" and _disk().run.floors_cleared==1)
	await _scene(MENU)
	_check("terceira_campanha", GameState.start_new_campaign(true) and GameState.enter_prologue_battle())
	var origin := _disk()
	var r := await _scene("res://scenes/RunScene.tscn")
	GameState.squad_hp = 0
	GameState.debug_fail_save_mode = "promote"
	r._on_battle_finished(false)
	await get_tree().process_frame
	var again := _find_button(r.summary_modal,"Tentar gravar")
	_check("derrota_falha_visivel",again!=null and _disk()==origin and _find_button(r.summary_modal,"Retornar à Cidade-Farol")==null)
	_check("derrota_ciclo_unico",GameState.runs_completed==1 and GameState.cycle==2 and GameState.can_retry_sentinel())
	_check("derrota_sem_premio_duplo",GameState.finish_run(false) and GameState.runs_completed==1 and _disk()==origin)
	if again == null:
		await _scene(MENU)
		return
	again.pressed.emit()
	var result := _disk()
	_check("derrota_regravar",result.run.is_empty() and result.prologue_stage==GameState.SENTINEL_RETRY and result.runs_completed==1)
	_check("derrota_impacto",result.cycle==2 and result.beacon_hope==origin.beacon_hope-5 and result.runs_won==0 and result.campaign_id==origin.campaign_id)
	_check("derrota_nada_disparado",get_viewport().gui_get_focus_owner()==null and r.summary_modal.visible and again.text=="Tentar de novo")
	var tab := InputEventKey.new()
	tab.keycode = KEY_TAB
	tab.pressed = true
	again.get_parent()._input(tab)
	_check("derrota_teclado",again.has_focus())
	GameState.debug_fail_save_mode = "promote"
	again.pressed.emit()
	_check("derrota_nova_entrada_recusada",again.text=="Tentar gravar" and r.summary_modal.visible and GameState.can_retry_sentinel() and _disk()==result)
	again.pressed.emit()
	_check("derrota_regravar_nao_avanca",again.text=="Tentar de novo" and _disk().run.is_empty() and GameState.cycle==2 and GameState.runs_completed==1)
	again.pressed.emit()
	if GameState.in_prologue_battle():
		await get_tree().scene_changed
	_check("derrota_outra_tentativa",GameState.in_prologue_battle() and GameState.runs_completed==1 and GameState.squad_hp==GameState.squad_max_hp and _disk().campaign_id==origin.campaign_id)
	var record := _disk()
	_check("derrota_mesmos_vinculos",record.relations==result.relations and record.gifts==result.gifts and record.beacon_hope==result.beacon_hope)
	# Se algum estado antigo vier misturado, uma sala de verdade tem prioridade.
	await _scene(MENU)
	record.prologue_stage = GameState.SENTINEL_RETRY
	_check("derrota_nao_sequestrar_sala",GameState._write_save(record) and _cold_load() and GameState.has_resume() and not GameState.can_retry_sentinel())
	_check("derrota",GameState._write_save(result) and _cold_load() and GameState.can_retry_sentinel() and GameState.runs_completed==1 and not GameState.has_resume())
	_check("derrota_pista_menu",get_tree().current_scene._checkpoint_title()=="Véspera    ·    A escada do cais")

func _forge_checks(v: Node, expedition: Dictionary) -> void:
	_check("forja_no_mesmo_andar", v.chapter == "forge" and _disk().run == expedition)
	_check("retomar_forja", _cold_load() and GameState.prologue_stage == "forge")
	v = await _continue()
	v.auto.pressed.emit()
	for i in 3:
		v.next.pressed.emit()
	_check("alca", v.stage.shot == "copper" and v.target.visible)
	v.target.pressed.emit()
	v._advance()
	_check("nao_pular_impacto", v.stage.shot == "strike" and not v.next.visible and not v.target.visible)
	v._process(0.38)
	v._confirm()
	v._process(2.0)
	_check("pausa_martelo", v.stage.shot == "strike" and not v.stage.is_processing())
	v._cancel()
	v._process(1.2)
	v.next.pressed.emit()
	v.target.pressed.emit()
	_check("segunda_chapa", v.stage.shot == "open_plate" and not v.next.visible)
	v._process(2.3)
	_check("quatro_vidros", v.stage.shot == "etching" and v.speech.text.contains("quatro"))
	for i in 4:
		v.next.pressed.emit()
	_check("retomar_jardim", _cold_load() and GameState.prologue_stage == "garden" and _disk().run == expedition)
	v = await _continue()
	for i in 3:
		v.next.pressed.emit()
	_check("sera_hoje", v.speech.text == "Hoje." and v.who.text == "Sera")
	v.next.pressed.emit()
	GameState.debug_fail_save_mode = "promote"
	v.target.pressed.emit()
	_check("falha_jardim", v.prompt.visible and _disk().prologue_stage == "garden" and _disk().lantern_stage.is_empty())
	v.yes.pressed.emit()
	await get_tree().scene_changed
	_check("acender_uma_vez", _disk().lantern_stage == "lit" and not GameState.can_visit_forge())

func _next_fixture(kind: String) -> bool:
	# Usa conexões do mapa real e fixa apenas o tipo da sala para cobrir os desvios raros.
	var dest := String(GameState.available_node_ids[0])
	GameState.get_node_by_id(dest)["type"] = kind
	return GameState.enter_map_node(dest)

func _council_checks(c: Node, prize: Dictionary, plan: String) -> Node:
	var main := plan == "escort"
	_check("antes_conselho_" + plan, c.name == &"Council" and GameState.council_available() and c.chapter == "brief" and _disk().run == prize)
	if c.name != &"Council":
		return c
	var trio := GameState.selected_squad.duplicate()
	if main:
		c.auto.pressed.emit()
		c.next.pressed.emit()
		_check("pedras_esperam", c.stage.shot == "tiles" and c.target.visible)
		c.target.pressed.emit()
		_check("placar", c.stage.shot == "score" and c.speech.text.contains("quarenta e três"))
		c._confirm()
		_check("pausa_conselho", c.prompt.visible and not c.stage.is_processing())
		c.no.pressed.emit()
		while c.chapter == "brief" and c.index < 7:
			c._advance()
		_check("rinne_ouviu_a_mao", c.speech.text.contains("mão") and c.who.text == "Rinne")
		c._advance()
		GameState.selected_squad = ["kaelen", "rinne", "sera"]
		c._advance()
		_check("sera_na_formacao", c.stage.shot == "stay" and c.speech.text.contains("Inês") and GameState.selected_squad[2] == "sera")
		GameState.selected_squad = trio.duplicate()
	c._confirm()
	c.yes.pressed.emit()
	_check("ordem_inadiavel_" + plan, c.chapter == "order" and not c.next.visible and not c.skip.visible and not c.auto.visible)
	c._process(600)
	c._advance()
	_check("sem_plano_padrao_" + plan, c.chapter == "order" and _disk().watch_plan == "" and _disk().run == prize)
	c._select("windows" if main else "escort")
	_check("preview_livre_" + plan, c.next.visible and GameState.watch_plan.is_empty() and _disk().watch_plan.is_empty())
	_check("retomar_decisao_" + plan, _cold_load() and GameState.council_stage == "order")
	c = await _continue()
	_check("sem_envio_no_load_" + plan, c.selected.is_empty() and not c.next.visible)
	c.images[0 if main else 1].pressed.emit()
	_check("painel_" + plan, c.selected == plan and GameState.watch_plan.is_empty() and c.next.visible)
	var key := InputEventKey.new()
	key.pressed = true
	key.keycode = KEY_ESCAPE
	c._input(key)
	_check("trocar_plano_" + plan, c.selected.is_empty() and not c.next.visible)
	key.keycode = KEY_1 if main else KEY_2
	c._input(key)
	_check("plano_tecla_" + plan, c.selected == plan and c.next.visible and not c.hint.visible)
	if main:
		GameState.debug_fail_save_mode = "promote"
	c.next.pressed.emit()
	if main:
		_check("falha_ordem_cidade", c.prompt.visible and c.escort.disabled and _disk().watch_plan == "" and _disk().council_stage == "order")
		c._select("windows")
		c._advance()
		c.yes.pressed.emit()
	_check("salvar_uma_vez_" + plan, _disk().run == prize and _disk().watch_plan == plan and _cold_load() and GameState.council_stage == "answer")
	c = await _continue()
	_check("resposta_cidade_" + plan, c.page == plan and c.stage.shot == ("bridge" if main else "street"))
	c._advance()
	_check("familia_" + plan, c.who.text == ("Maren" if main else "Lívia"))
	c._confirm()
	c._accept()
	_check("retomar_bilhete_" + plan, _cold_load() and GameState.council_stage == "note" and GameState.watch_plan == plan)
	c = await _continue()
	c._confirm()
	c._accept()
	c._confirm()
	_check("bilhete_nao_pula_" + plan, c.stage.shot == "chart" and c.target.visible and not c.prompt.visible)
	c.target.pressed.emit()
	c._advance()
	_check("tempo_tinta_" + plan, c.stage.shot == "ink" and not c.next.visible)
	c._process(3.0)
	_check("almirante_" + plan, c.stage.shot == "written" and c.speech.text == "Almirante." and c.target.visible)
	if main:
		GameState.debug_fail_save_mode = "promote"
	c.target.pressed.emit()
	if main:
		_check("falha_no_bilhete", c.prompt.visible and c.target.disabled and _disk().council_stage == "note")
		c._accept()
	_check("bilhete_na_manga_" + plan, _cold_load() and GameState.council_stage == "sealed" and _disk().run == prize)
	c = await _continue()
	_check("entrega_unica_" + plan, c.stage.shot == "give" and not c.next.visible)
	c._process(2.0)
	_check("tinta_azul_" + plan, c.stage.shot == "fold" and c.speech.text.contains("azul"))
	if main:
		c._advance()
		c._advance()
		c._advance()
		_check("na_entrada", c.stage.shot == "gate" and c.next.text == "Entrar na Cisterna")
		GameState.debug_fail_save_mode = "promote"
		c._advance()
		_check("falha_saida_conselho", c.prompt.visible and _disk().council_stage == "sealed")
	else:
		c._confirm()
	c._accept()
	await get_tree().scene_changed
	await get_tree().process_frame
	_check("expedicao_intacta_" + plan, _disk().run == prize and GameState.selected_squad == trio and _disk().council_stage == "done" and not GameState.can_visit_council())
	var city := CityInteriorView.new()
	_check("memoria_plano_" + plan, city._watch_note("city_council").contains("bilhete") and not city._watch_note("ash_tavern" if main else "plaza_bonds").is_empty() and city._watch_note("plaza_bonds" if main else "ash_tavern").is_empty())
	city.free()
	var hall := preload("res://scripts/ui/EventView.gd").new()
	var source: Dictionary = hall.EVENTS.filter(func(e): return e.get("story_id", "") == "cistern")[0]
	var variation: Dictionary = hall._story_context(source)
	_check("eco_da_ordem_" + plan, variation.text.contains("cadeira" if main else "luz") and variation.choices == source.choices and variation.art == source.art)
	hall.free()
	_check("carregar_conselho_feito_" + plan, _cold_load() and GameState.watch_plan == plan and GameState.council_stage == "done")
	return await _cistern_checks(prize, plan, trio)


func _cistern_checks(prize: Dictionary, plan: String, trio: Array) -> Node:
	var key := plan + "_"
	var main := plan == "escort"
	_check(key + "retoma_sob_o_cais", GameState.cistern_pending() and _disk().cistern_stage == "glass" and _disk().run == prize)
	var c := await _continue()
	_check(key + "cozinha_tardia", c.name == &"Cistern" and GameState.cistern_available())
	if c.name != &"Cistern":
		return c
	_check(key + "primeiro_sinal", c.speech.text.contains("cadeira" if main else "luz"))
	var city := CityInteriorView.new()
	_check(key + "segredo_antes_do_nome", city._watch_note("east_cistern").is_empty())
	city.free()
	c._confirm()
	c._process(60)
	_check(key + "pausa_no_vidro", c.prompt.visible and not c.stage.is_processing() and c.stage.shot == "trace")
	if main:
		c._cancel()
		c.auto.pressed.emit()
		c._process(60)
		_check("auto_desligado", c.stage.shot == "trace" and not c.automatic)
		c.next.pressed.emit()
	else:
		c._accept()
	c._process(100)
	_check(key + "sal_espera", c.stage.shot == "salt" and c.target.visible and c.seconds <= 0.0)
	c.target.pressed.emit()
	_check(key + "retomar_ceia", _disk().run == prize and _cold_load() and GameState.cistern_stage == "supper")
	c = await _continue()
	c._advance()
	_check(key + "limpeza_protegida", c.stage.shot == "wipe" and not c.next.visible and not c.skip.visible)
	c._process(2.0)
	c._advance()
	c._process(30)
	_check(key + "objeto_a_seguir", c.stage.shot == "watch" and c.extra.visible and c.target.visible)
	if main:
		c.spoon.pressed.emit()
		_check("olhar_colher", c.stage.shot == "spoon" and c.speech.text.contains("pescador") and not c.spoon.visible)
		c._advance()
		_check("seguir_a_esquerda", c.stage.shot == "blue" and c.speech.text.contains("esquerda"))
		GameState.debug_fail_save_mode = "promote"
		c._advance()
		_check("falha_sinal", c.prompt.visible and not c.no.visible and _disk().cistern_stage == "supper" and c.target.disabled)
		c.yes.pressed.emit()
	else:
		c._confirm()
		c._accept()
	_check(key + "retomar_batidas", _disk().run == prize and _cold_load() and GameState.cistern_stage == "signal")
	c = await _continue()
	c.stage._process(0.61)
	_check(key + "primeiro_toque", c.stage.received == 1 and not c.next.visible)
	c.stage._process(0.60)
	c._process(2.65)
	_check(key + "duas_batidas", c.stage.received == 2 and c.stage.shot == "reply" and c.next.visible)
	if main:
		c._advance()
		c._advance()
		c.stage._process(0.55)
		_check("duplo_clique_nao_pula", c.stage.sent.size() == 1 and c.stage.answers == 1 and c.next.visible)
		c._confirm()
		c._cancel()
		c._process(30)
		_check("segundo_toque_manual", c.stage.shot == "reply" and c.stage.sent.size() == 1)
		c.target.pressed.emit()
		c.stage._process(0.43)
		c._process(1)
		_check("impacto_protegido", c.stage.shot == "reply" and not c.next.visible and c.stage.answers == 2)
		c.stage._process(0.33)
		c._process(1)
		_check("olha_de_volta", c.stage.shot == "listen")
		c._process(2.0)
	else:
		c._confirm()
		c._accept()
	_check(key + "retomar_pescador", _disk().run == prize and _cold_load() and GameState.cistern_stage == "voice")
	c = await _continue()
	c._process(100)
	_check(key + "perguntar", c.stage.shot == "face" and c.speech.text.contains("minha filha") and not c.speech.text.contains("Bento"))
	c._advance()
	c._advance()
	_check(key + "retomar_nome", _disk().run == prize and _cold_load() and GameState.cistern_stage == "name")
	c = await _continue()
	_check(key + "bento", c.stage.shot == "bento" and c.speech.text == "Bento.")
	if main:
		c._advance()
		_check("condicao_de_bento", c.speech.text.contains("só por uma noite"))
		c._advance()
		c._advance()
		_check("cadeira_some", c.stage.shot == "gone" and not c.next.visible)
		c._process(2.6)
	else:
		c._confirm()
		c._accept()
	_check(key + "xicara", c.stage.shot == "cup" and c.target.visible)
	c.target.pressed.emit()
	c._advance()
	_check(key + "tinta", c.stage.shot == "ink" and not c.skip.visible)
	c._process(4.2)
	_check(key + "anotacao", c.stage.shot == "paper" and c.speech.text.contains("Bento"))
	if main:
		GameState.debug_fail_save_mode = "promote"
	c._advance()
	if main:
		_check("falha_registro", c.prompt.visible and c.target.disabled and _disk().cistern_stage == "name" and _disk().run == prize)
		c._accept()
	_check(key + "retomar_agua", _disk().run == prize and _cold_load() and GameState.cistern_stage == "flood")
	c = await _continue()
	c._process(3.3)
	_check(key + "assobio", c.stage.shot == "pipe" and c.speech.text.contains("assobio"))
	c._process(3.6)
	_check(key + "yuna", c.stage.shot == "yuna" and c.who.text == "Rinne")
	for _i in 3:
		c._advance()
	c._extra()
	_check(key + "ouve_outra_vez", c.stage.shot == "still" and c.stage.replay >= 0)
	_check(key + "destino", c.next.text == "Voltar à taverna")
	if main:
		GameState.debug_fail_save_mode = "promote"
	c._advance()
	if main:
		_check("falha_saida_cisterna", c.prompt.visible and _disk().cistern_stage == "flood" and _disk().run == prize)
		c._accept()
	await get_tree().scene_changed
	var back := get_tree().current_scene
	_check(key + "mesma_sala", back.name == &"Witness" and GameState.cistern_stage == "done" and _disk().run == prize and GameState.selected_squad == trio)
	var city2 := CityInteriorView.new()
	_check(key + "lembranca_cidade", city2._watch_note("east_cistern").contains("Bento"))
	city2.free()
	var event := preload("res://scripts/ui/EventView.gd").new()
	var source: Dictionary = event.EVENTS.filter(func(e): return e.get("story_id", "") == "cistern")[0]
	var late: Dictionary = event._story_context(source)
	_check(key + "ofertas_intactas", late.text.contains("xícara") and late.choices == source.choices and late.art == source.art)
	event.free()
	_check(key + "guardado", _cold_load() and GameState.cistern_stage == "done" and not GameState.cistern_pending() and GameState.watch_plan == plan)
	return await _witness_checks(prize, plan, trio)


func _witness_checks(prize: Dictionary, plan: String, trio: Array) -> Node:
	var key := plan + "_livros_"
	var main := plan == "escort"
	var first := "score" if main else "receipt"
	var second := "receipt" if main else "score"
	_check(key+"mesmo_premio",GameState.witness_pending() and _disk().witness_stage=="table" and _disk().run==prize)
	var w := await _continue()
	_check(key+"volta_a_mesa",w.name==&"Witness" and GameState.witness_available())
	if w.name!=&"Witness":
		return w
	w._confirm()
	w._process(100)
	_check(key+"congelar",w.confirming and not w.stage.is_processing() and w.stage.shot=="home")
	w._cancel()
	if main:
		w._toggle_auto()
		w._process(100)
		_check(key+"manual",w.stage.shot=="home")
		w._advance()
		_check(key+"janela",w.stage.shot=="source" and w.speech.text.contains("janela"))
		w._advance()
		w._advance()
	else:
		w._confirm()
		w._accept()
	w._advance()
	w._process(100)
	_check(key+"escolha_sem_padrao",w.stage.shot=="choose" and w.score.visible and w.receipt.visible and not w.next.visible and _disk().witness_first.is_empty())
	if main:
		GameState.debug_fail_save_mode = "promote"
	w._choose(first)
	if main:
		_check(key+"falha_livro",w.prompt.visible and not w.confirming and _disk().witness_first.is_empty() and _disk().run==prize)
		w._cancel()
		_check(key+"retry_obrigatorio",w.prompt.visible and not w.no.visible)
		w._accept()
	w._choose(second)
	_check(key+"primeiro",_disk().witness_first==first and _cold_load() and GameState.witness_stage==first)
	w = await _continue()
	for id in [first,second]:
		_check(key+id+"_correto",w.page==id and w.index==0 and w.stage.shot==id and _disk().run==prize)
		if id=="receipt":
			w._process(60)
			_check(key+"a_data",w.target.visible and w.stage.shot=="receipt")
			w.target.pressed.emit()
			w._advance()
			_check(key+"rubrica",w.stage.shot=="name" and w.speech.text.contains("volta do B"))
		else:
			w._advance()
			_check(key+"jantar",w.stage.shot=="last" and w.speech.text.contains("propósito"))
			w._advance()
		_check(key+id+"_botao",w.next.text==("Comparar as letras" if id==second else ("Ler o recibo" if main else "Ver o placar")))
		w._advance()
		_check(key+id+"_gravado",_cold_load() and GameState.witness_stage==("both" if id==first else "match") and GameState.witness_first==first)
		w = await _continue()
	_check(key+"compare",w.stage.shot=="compare" and w.target.visible)
	w._advance()
	w._advance()
	_check(key+"folheia",w.stage.shot=="turn" and not w.next.visible and not w.auto.visible)
	w._process(5)
	_check(key+"esperar_vigia",w.stage.shot=="counted" and w.seconds==0)
	w._advance()
	_check(key+"promessa_antes_de_sera",w.stage.shot=="promise" and w.speech.text.contains("uma noite"))
	w._advance()
	_check(key+"doze",w.stage.shot=="twelve" and w.speech.text.contains("doze páginas"))
	w._advance()
	_check(key+"ouvir_os_quatro",_cold_load() and GameState.witness_stage=="people" and _disk().run==prize)
	w = await _continue()
	for person in ["Kaelen","Sera","Vigia","Vex","Rinne","Kaelen","Sera"]:
		_check(key+"fala_"+w.stage.shot,w.who.text==person)
		w._advance()
	_check(key+"na_manga",_cold_load() and GameState.witness_stage=="cuff")
	w = await _continue()
	w._advance()
	w._advance()
	_check(key+"desdobra",w.stage.shot=="unfold" and not w.next.visible)
	w._process(2)
	_check(key+"apenas_almirante",w.stage.shot=="admiral" and w.speech.text.contains("Almirante") and not w.speech.text.contains("Solto"))
	w._advance()
	_check(key+"a_tinta",_cold_load() and GameState.witness_stage=="blue")
	w = await _continue()
	w._process(5)
	_check(key+"outra_mao",w.stage.shot=="word" and w.speech.text.contains("Solto") and _disk().run==prize)
	w._advance()
	if main:
		w._advance()
		_check(key+"fenomeno",w.stage.shot=="explain" and w.speech.text.contains("a pessoa cobrada"))
		w._advance()
	else:
		w._confirm()
		w._accept()
	_check(key+"soleira",w.stage.shot=="door" and w.next.text=="Abrir a porta")
	if not main:
		GameState.debug_fail_save_mode = "promote"
	w._advance()
	if not main:
		_check(key+"falha_saida",w.prompt.visible and _disk().witness_stage=="blue" and _disk().run==prize)
		w._accept()
	await get_tree().scene_changed
	_check(key+"mesma_sala",get_tree().current_scene.name==&"Tide" and _disk().run==prize and GameState.selected_squad==trio)
	var city := CityInteriorView.new()
	_check(key+"memorias",city._watch_note("ash_tavern").contains("Alden") and city._watch_note("east_cistern").contains("Bento"))
	city.free()
	_check(key+"concluido",_cold_load() and GameState.witness_stage=="done" and not GameState.witness_pending() and GameState.witness_first==first)
	return await _tide_checks(prize,plan,trio)


func _tide_checks(prize: Dictionary,plan: String,trio: Array) -> Node:
	var key := plan+"_mare_"
	var late := bool(prize.pending_act2)
	var say := plan=="escort"
	var reply := "say" if say else "show"
	var t := await _continue()
	_check(key+"continuar",t.name==&"Tide" and GameState.tide_available() and _disk().run==prize)
	if t.name!=&"Tide":
		return t
	_check(key+"soleira",t.stage.shot=="open" and not t.next.visible and not t.skip.visible)
	t._advance()
	t._process(5.0)
	t._confirm()
	t._process(99)
	_check(key+"pausa",t.confirming and t.stage.shot=="entry" and not t.stage.is_processing())
	t._cancel()
	t._toggle_auto()
	t._process(9)
	_check(key+"sem_auto",t.stage.shot=="entry" and not t.automatic)
	if say:
		t._advance()
		t._advance()
		_check(key+"cadeira",t.stage.shot=="seat" and t.speech.text.contains("cadeira"))
		t._advance()
	else:
		t._confirm()
		t._accept()
	_check(key+"mesa",t.stage.shot=="place")
	for i in 4:
		t._advance()
	_check(key+"fio",_disk().run==prize and _cold_load() and GameState.tide_stage=="thread")
	t = await _continue()
	t._advance()
	_check(key+"olhar_laco",t.target.visible and t.stage.shot=="knot" and t.seconds==0.0)
	t.target.pressed.emit()
	t._advance()
	_check(key+"puxar",t.stage.shot=="tug" and not t.next.visible)
	t._process(4)
	t._advance()
	_check(key+"pausa_no_pedido",t.stage.shot=="pause" and t.seconds==0.0)
	t._advance()
	_check(key+"antes_nome",_cold_load() and GameState.tide_stage=="name" and GameState.tide_reply.is_empty())
	t = await _continue()
	t._confirm()
	t._advance()
	t._process(25)
	_check(key+"decisao",t.stage.shot=="choice" and t.primary.visible and t.secondary.visible and not t.skip.visible)
	GameState.debug_fail_save_mode = "promote"
	t._choose(0 if say else 1)
	_check(key+"falha_resposta",t.prompt.visible and not t.no.visible and _disk().tide_stage=="name" and _disk().tide_reply.is_empty())
	t._choose(1 if say else 0)
	t._accept()
	_check(key+"lembrar_resposta",_disk().run==prize and _cold_load() and GameState.tide_reply==reply and GameState.tide_stage=="ring")
	t = await _continue()
	_check(key+"resposta_salva",t.stage.shot==("first" if say else "show"))
	if say:
		for i in 3:
			t._advance()
		_check(key+"pergunta_da_mae",t.stage.shot=="come" and t.seconds==0.0)
		t._advance()
	else:
		t._confirm()
		t._accept()
	_check(key+"toque",t.stage.shot=="toll" and not t.skip.visible)
	t._process(4)
	_check(key+"cha",t.stage.shot=="tea" and t.target.visible and not t.skip.visible)
	for i in 4:
		t._advance()
	_check(key+"destino",t.stage.shot=="leave" and t.next.text.contains("praia" if late else "Fenda"))
	GameState.debug_fail_save_mode = "promote"
	t._advance()
	_check(key+"falha_sino",t.prompt.visible and _disk().tide_stage=="ring" and _disk().run==prize)
	t._accept()
	if not late:
		await get_tree().scene_changed
		_check(key+"voltar_mapa",get_tree().current_scene.name==&"RunScene" and _cold_load() and GameState.tide_stage=="trail")
		return await _continue()
	_check(key+"sem_perder_escolha",GameState.run_pending_act2 and _disk().run==prize and _cold_load() and GameState.tide_stage=="sand")
	t = await _continue()
	t._advance()
	_check(key+"rastro",t.stage.shot=="tracks" and t.target.visible)
	t._confirm()
	t._accept()
	_check(key+"ideia",t.stage.shot=="test" and t.who.text=="Sera")
	t._advance()
	_check(key+"estrela",_cold_load() and GameState.tide_stage=="star" and _disk().run==prize)
	t = await _continue()
	t.target.pressed.emit()
	_check(key+"lembra_livia",t.stage.shot=="scratch" and t.speech.text.contains("taverna"))
	t._advance()
	t._advance()
	_check(key+"desenho",_cold_load() and GameState.tide_stage=="question")
	t = await _continue()
	t._process(5)
	t._advance()
	t.target.pressed.emit()
	_check(key+"dissolver",t.stage.shot=="ink" and not t.next.visible)
	t._process(4)
	t._confirm()
	_check(key+"perguntar",t.stage.shot=="ask" and t.primary.visible and not t.confirming)
	t._choose(0)
	t._advance()
	_check(key+"eco",t.stage.shot=="repeat" and t.speech.text.contains("duas vezes") and t.who.text=="Voz na água")
	t._advance()
	t._advance()
	_check(key+"pergunta_nova",t.stage.shot=="call" and t.speech.text.contains("chapéu"))
	t._advance()
	_check(key+"esperando",_cold_load() and GameState.tide_stage=="answer" and _disk().run==prize)
	t = await _continue()
	t._process(10)
	t._process(10)
	t._confirm()
	_check(key+"resposta",not t.confirming and t.stage.shot=="nina" and t.speech.text=="Mãe. Isso é um balde.")
	t._advance()
	t._advance()
	_check(key+"encerramento",t.stage.shot=="end" and t.next.text=="Decidir o próximo ato")
	GameState.debug_fail_save_mode = "promote"
	t._advance()
	_check(key+"falha_praia",t.prompt.visible and _disk().tide_stage=="answer" and _disk().run==prize)
	t._accept()
	await get_tree().scene_changed
	# Sem esperar mais um quadro. A retomada a seguir retira esta cena da
	# árvore, o que expunha um acesso a botões ainda não criados no caminho tardio.
	var run_now := get_tree().current_scene
	var modal: PanelContainer = run_now.act2_modal
	var choices: Node = modal.get_child(0) if modal.get_child_count() == 1 else null
	_check(key+"oferta_imediata", modal.is_visible_in_tree() and GameState.ui_lock and is_instance_valid(choices))
	if choices:
		var descend: Button = choices.get_node("Descend")
		var back: Button = choices.get_node("Return")
		_check(key+"uma_conexao", descend.pressed.get_connections().size() == 1 and back.pressed.get_connections().size() == 1)
		_check(key+"foco_neutro", get_viewport().gui_get_focus_owner() == choices)
		run_now._open_act2_modal()
		_check(key+"abertura_unica", modal.get_child_count() == 1 and modal.get_child(0) == choices)
		_check(key+"tab_fechado", descend.get_node(descend.focus_next) == back and back.get_node(back.focus_next) == descend)
	var city := CityInteriorView.new()
	_check(key+"quarto",city._watch_note("watcher_room").contains("Nina"))
	city.free()
	_check(key+"fim",_cold_load() and GameState.tide_stage=="done" and GameState.tide_reply==reply and not GameState.tide_pending())
	_check(key+"mesmo_trio",GameState.selected_squad==trio and _disk().run==prize)
	return await _continue()


# Piso, tipo de sala e elenco variam sem mudar o gerador, o sorteio ou a equipe da campanha real.
func _cistern_routes(original: Dictionary) -> void:
	var source := original.duplicate(true)
	source.lantern_stage = "seen"
	source.council_stage = "done"
	source.watch_plan = "windows"
	source.erase("cistern_stage")
	var room4 := {}
	for kind in ["shop", "event", "campfire", "combat", "elite"]:
		GameState.reset_campaign()
		GameState._apply_save_dict(source.duplicate(true))
		_check("antes_quarto_" + kind, GameState.resume_run() and GameState.cistern_stage.is_empty())
		for i in 2:
			_check("adiar_%s_%s" % [kind, i], _next_fixture("campfire") and GameState.complete_current_node() and not GameState.cistern_pending())
		_check("chegada_" + kind, _next_fixture(kind) and not GameState.cistern_pending())
		var mid := _disk()
		mid.cistern_stage = "name"
		GameState.reset_campaign()
		GameState._apply_save_dict(mid)
		_check("nao_captura_sala_" + kind, GameState.cistern_stage.is_empty() and GameState.resume_run() and not GameState.cistern_available())
		if kind == "shop":
			GameState.debug_fail_save_mode = "promote"
			_check("falha_loja_na_entrada", not GameState.complete_current_node() and _disk().cistern_stage.is_empty() and GameState.cistern_available())
			var scene := await _scene("res://scenes/Cistern.tscn")
			_check("modal_loja", scene.prompt.visible and scene.yes.text == "Tentar gravar")
			scene._accept()
			_check("loja_retry", scene.stage.shot == "trace" and not scene.prompt.visible and _disk().run.floors_cleared == 4)
			await _scene(MENU)
		else:
			_check("concluir_" + kind, GameState.complete_current_node())
		_check("apos_quarto_" + kind, GameState.cistern_available() and GameState.current_floor == 4 and _disk().cistern_stage == "glass")
		room4 = _disk()
		_check("nao_repete_sala_" + kind, GameState.complete_current_node() and _disk().run == room4.run and GameState.run_floors_cleared == 4)
	await _witness_routes(room4)
	var legacy := room4.duplicate(true)
	legacy.erase("cistern_stage")
	GameState.reset_campaign()
	GameState._apply_save_dict(legacy)
	_check("migrar_mapa_4", GameState.cistern_stage == "glass" and GameState.has_resume() and GameState.watch_plan == "windows")
	for change in ["floor", "squad_hp", "act"]:
		var invalid := room4.duplicate(true)
		invalid.run[change] = {"floor": 6, "squad_hp": 0, "act": 2}[change]
		invalid.cistern_stage = "flood"
		GameState.reset_campaign()
		GameState._apply_save_dict(invalid)
		_check("retomada_bloqueada_" + change, not GameState.cistern_pending() and GameState.has_resume())
	var unrelated := room4.duplicate(true)
	unrelated.cistern_stage = "done"
	unrelated.watch_plan = ""
	GameState.reset_campaign()
	GameState._apply_save_dict(unrelated)
	_check("sem_revelacao_indevida", GameState.cistern_stage.is_empty() and GameState.watch_plan.is_empty())
	var stray := room4.duplicate(true)
	stray.cistern_stage = "forjado"
	GameState.reset_campaign()
	GameState._apply_save_dict(stray)
	_check("passo_invalido", GameState.cistern_stage == "glass")
	for hero in ["vex", "kaelen", "rinne"]:
		var sample := room4.duplicate(true)
		var slot: int = sample.selected_squad.find(hero)
		sample.selected_squad[slot] = "sera"
		sample.cistern_stage = {"vex": "glass", "kaelen": "signal", "rinne": "flood"}[hero]
		GameState.reset_campaign()
		GameState._apply_save_dict(sample)
		_check("elenco_sem_" + hero, GameState.resume_run() and GameState.selected_squad[slot] == "sera")
		var scene := await _scene("res://scenes/Cistern.tscn")
		if hero == "vex":
			scene._advance()
			_check("sal_sem_vex", scene.who.text == "Vigia" and scene.stage.plate.texture == scene.stage.CLEAR)
		elif hero == "kaelen":
			scene._process(3.0)
			_check("sinal_sem_kaelen", scene.who.text == "Vigia" and not scene.stage.has_blade and scene.target.visible)
		else:
			scene._process(3.0)
			scene._process(3.5)
			_check("assobio_sem_rinne", scene.who.text == "Vigia" and scene.stage.shot == "still" and not scene.stage.has_guard)
		_check("trio_intacto_sem_" + hero, GameState.selected_squad == sample.selected_squad)
		await _scene(MENU)
	GameState.reset_campaign()
	_check("recomecar_sem_bento", GameState.cistern_stage.is_empty())
	_check("restaurar_partida_lanterna", GameState._write_save(original) and _cold_load() and GameState.resume_run())

func _witness_routes(base: Dictionary) -> void:
	var source := base.duplicate(true)
	source.cistern_stage = "done"
	var room5 := {}
	for kind in ["shop","campfire","event","combat","elite"]:
		GameState.reset_campaign()
		GameState._apply_save_dict(source.duplicate(true))
		_check("mapa4_"+kind,GameState.resume_run() and not GameState.witness_pending() and _next_fixture(kind))
		var mid := _disk()
		mid.witness_stage = "cuff"
		mid.witness_first = "receipt"
		GameState.reset_campaign()
		GameState._apply_save_dict(mid)
		_check("evitar_livro_em_sala_"+kind,GameState.witness_stage.is_empty() and GameState.witness_first.is_empty() and GameState.resume_run())
		if kind=="event":
			GameState.debug_fail_save_mode = "promote"
			_check("falha_taverna",not GameState.complete_current_node() and GameState.witness_available() and _disk().witness_stage.is_empty())
			var w := await _scene("res://scenes/Witness.tscn")
			_check("taverna_modal",w.prompt.visible and w.yes.text=="Tentar gravar")
			w._accept()
			_check("entrada_apos_falha",w.stage.shot=="home" and _disk().run.floors_cleared==5)
			await _scene(MENU)
		else:
			_check("entrada_taverna_"+kind,GameState.complete_current_node())
		room5 = _disk()
		_check("apos_quinto_"+kind,GameState.witness_available() and room5.witness_stage=="table" and GameState.current_floor==5)
		_check("sem_duplicar_"+kind,GameState.complete_current_node() and _disk().run==room5.run and GameState.run_floors_cleared==5)
	var legacy := room5.duplicate(true)
	legacy.erase("witness_stage")
	legacy.erase("witness_first")
	GameState.reset_campaign()
	GameState._apply_save_dict(legacy)
	_check("migrar_mapa5",GameState.witness_stage=="table" and GameState.witness_first.is_empty() and GameState.has_resume())
	for k in ["act","floor","squad_hp"]:
		var invalid := room5.duplicate(true)
		invalid.witness_stage = "people"
		invalid.witness_first = "score"
		invalid.run[k] = {"act":2,"floor":7,"squad_hp":0}[k]
		GameState.reset_campaign()
		GameState._apply_save_dict(invalid)
		_check("sem_livros_"+k,not GameState.witness_pending() and GameState.witness_first.is_empty() and GameState.has_resume())
	var test := room5.duplicate(true)
	test.witness_stage = "both"
	test.witness_first = "forjado"
	GameState.reset_campaign()
	GameState._apply_save_dict(test)
	_check("nao_inventar_leitura",GameState.witness_stage=="table" and GameState.witness_first.is_empty())
	test.witness_stage = "done"
	test.cistern_stage = "glass"
	GameState.reset_campaign()
	GameState._apply_save_dict(test)
	_check("nao_antecipar_bilhete",GameState.witness_stage.is_empty() and GameState.cistern_pending())
	var sera := room5.duplicate(true)
	sera.selected_squad[2] = "sera"
	GameState.reset_campaign()
	GameState._apply_save_dict(sera)
	_check("testemunha_outra_formacao",GameState.resume_run() and GameState.witness_available())
	var scene := await _scene("res://scenes/Witness.tscn")
	scene._advance()
	_check("ines_busca_registro",scene.speech.text.contains("Inês") and GameState.selected_squad==sera.selected_squad)
	await _scene(MENU)
	GameState.reset_campaign()
	_check("novo_sem_livros",GameState.witness_stage.is_empty() and GameState.witness_first.is_empty())


func _lantern_checks() -> void:
	var original := _disk()
	await _cistern_routes(original)
	var event := preload("res://scripts/ui/EventView.gd").new()
	var cistern: Dictionary = event.EVENTS.filter(func(e): return e.get("story_id", "") == "cistern")[0]
	var early: Dictionary = event._story_context(cistern)
	_check("sem_antecipar_cisterna", early.title == "A galeria das vozes" and not early.text.contains("Cisterna") and cistern.title == "Cisterna dos Ecos")
	_check("mesmas_ofertas", early.choices == cistern.choices and early.art == cistern.art and event._story_context(event.EVENTS[0]) == event.EVENTS[0])
	event.free()
	for kind in ["shop", "event", "campfire"]:
		var ok := _next_fixture(kind) and not GameState.in_lantern_battle() and GameState.complete_current_node()
		_check("pista_apos_" + kind, ok and _cold_load() and GameState.resume_run() and GameState.lantern_stage == "lit")
	_check("elite", _next_fixture("elite") and GameState.in_lantern_battle() and _cold_load())
	var was_reduced := GameState.reduced_motion
	GameState.reduced_motion = true
	var run := await _continue()
	var fight: Node = run._battle
	_check("nenhuma_compra_conta", fight.lantern.count == 0 and fight.hand.size() > 0)
	var old_pa: int = fight.energy
	fight.energy = -1
	_check("jogada_invalida", not fight.play_card(0) and fight.lantern.count == 0)
	fight.energy = old_pa
	var played := false
	for i in fight.hand.size():
		if fight.play_card(i):
			played = true
			break
	_check("uma_carta_um_vidro", played and fight.lantern.count == 1 and fight.lantern.light == 1.0)
	var seed_before := GameState.room_seed
	await _scene(MENU)
	_check("reabrir_dentro_da_luta", _cold_load() and not GameState.first_visit_pending())
	run = await _continue()
	fight = run._battle
	_check("recomecar_sem_vidros", GameState.room_seed == seed_before and fight.lantern.count == 0)
	GameState.reduced_motion = false
	fight._on_victory()
	_check("vitoria_curta", fight.lantern.count == 4 and fight.lantern.light == 4.0)
	var floors := GameState.run_floors_cleared
	GameState.debug_fail_save_mode = "promote"
	run._on_battle_finished(true)
	await get_tree().scene_changed
	var v := get_tree().current_scene
	_check("falha_troca_passagem", v.prompt.visible and not _disk().run.last_room_cleared)
	v.yes.pressed.emit()
	var prize: Dictionary = _disk().run
	_check("retry_sem_duplicar", v.chapter == "passage" and prize.floors_cleared == floors + 1 and prize.last_room_cleared)
	_check("retomar_passagem", _cold_load() and GameState.prologue_stage == "passage")
	v = await _continue()
	v.next.pressed.emit()
	_check("eco_da_guarda", v.speech.text.contains("Kenji"))
	v.next.pressed.emit()
	v._process(100)
	_check("sem_resposta_automatica", v.use_clue.visible and v.use_clue.text.contains("pregão") and GameState.lantern_reply.is_empty())
	GameState.debug_fail_save_mode = "promote"
	v.target.pressed.emit()
	_check("falha_resposta", v.prompt.visible and _disk().get("lantern_reply","").is_empty() and v.use_clue.disabled)
	v._answer_with_clue()
	v._accept()
	_check("retomar_resposta", _disk().run == prize and _cold_load() and GameState.lantern_reply == "touch")
	v = await _continue()
	_check("resposta_unica", v.stage.shot == "signal" and v.speech.text.contains("mão") and not v.use_clue.visible)
	v.next.pressed.emit()
	_check("toque_vidro", v.stage.shot == "palm" and not v.next.visible)
	v._process(2.0)
	_check("rinne_responde", v.stage.shot == "echo" and v.who.text == "Rinne")
	v.next.pressed.emit()
	_check("mao_esquerda", v.stage.shot == "hand" and v.speech.text.contains("esquerda"))
	v._advance()
	v._advance()
	GameState.debug_fail_save_mode = "promote"
	v._advance()
	_check("falha_cisterna", v.prompt.visible and _disk().prologue_stage == "passage" and _disk().run == prize)
	v.yes.pressed.emit()
	await get_tree().scene_changed
	_check("cisterna_uma_vez", _disk().lantern_stage == "seen" and _disk().run == prize and _cold_load() and GameState.lantern_reply == "touch")
	run = await _continue()
	event = preload("res://scripts/ui/EventView.gd").new()
	var late: Dictionary = event._story_context(cistern)
	_check("apos_marcar_cisterna", late.title == "O canal da Cisterna" and late.choices == cistern.choices)
	event.free()
	run = await _council_checks(run, prize, "escort")
	_check("depois_sem_repetir", run.name == &"RunScene" and _next_fixture("combat") and not GameState.in_lantern_battle())
	var legacy := _disk()
	legacy.erase("council_stage")
	legacy.erase("watch_plan")
	_check("em_luta_sem_conselho", not GameState.can_visit_council() and not GameState.council_available())
	var corrupt := legacy.duplicate(true)
	corrupt.council_stage = "answer"
	corrupt.watch_plan = "windows"
	GameState.reset_campaign()
	GameState._apply_save_dict(corrupt)
	_check("bloco_invalido_na_luta", GameState.has_resume() and GameState.council_stage.is_empty() and GameState.watch_plan.is_empty())
	legacy.run = prize
	GameState.reset_campaign()
	GameState._apply_save_dict(legacy)
	_check("forja_sem_campos_novos", GameState.resume_run() and GameState.can_visit_council() and not GameState.council_pending())
	legacy.council_stage = "sealed"
	legacy.watch_plan = "invalido"
	GameState.reset_campaign()
	GameState._apply_save_dict(legacy)
	_check("sem_inventar_ordem", GameState.council_stage == "order" and GameState.watch_plan.is_empty())
	GameState.reset_campaign()
	_check("limpa_conselho", GameState.council_stage.is_empty() and GameState.watch_plan.is_empty())
	await _scene(MENU)
	_check("restaurar_base", GameState._write_save(original) and _cold_load() and GameState.resume_run())
	# A primeira luta pode acontecer no último andar. Mantém a escolha original do Ato 2.
	for i in 6:
		_next_fixture("campfire")
		GameState.complete_current_node()
	_check("primeira_luta_chefe", _next_fixture("boss") and GameState.in_lantern_battle() and _cold_load())
	run = await _continue()
	run._on_battle_finished(true)
	await get_tree().scene_changed
	_check("passagem_antes_escolha", _disk().run.pending_act2 and _disk().prologue_stage == "passage" and _cold_load())
	v = await _continue()
	v.next.pressed.emit()
	v.next.pressed.emit()
	var two := InputEventKey.new()
	two.pressed = true
	two.keycode = KEY_2
	v._input(two)
	_check("pista_guarda_teclado", v.stage.shot == "signal" and v.speech.text.contains("Pão quente") and _disk().lantern_reply == "guard")
	v._confirm()
	v._accept()
	await get_tree().scene_changed
	await get_tree().process_frame
	run = await _council_checks(get_tree().current_scene, _disk().run, "windows")
	await get_tree().process_frame
	_check("escolha_preservada", run.name == &"RunScene" and run.act2_modal.visible and GameState.run_pending_act2)
	await _scene(MENU)
	GameState.reduced_motion = was_reduced
	_check("voltar_ao_mapa_base", GameState._write_save(original) and _cold_load() and GameState.resume_run())

func _visit_checks() -> void:
	_check("retomar_taverna", _cold_load() and GameState.prologue_stage == "tavern" and GameState.has_resume())
	var v := await _continue()
	_check("taverna", v.name == &"FirstOrder" and v.chapter == "tavern" and GameState.first_visit_available())
	var expedition: Dictionary = _disk().run
	var baseline := _disk()
	v.auto.pressed.emit()
	for _n in 3:
		v.next.pressed.emit()
	_check("mesa", v.target.visible and v.stage.shot == "tap" and v.seconds == 0)
	v.target.pressed.emit()
	_check("primeira_batida", v.stage.shot == "again" and v.echoes == 0)
	v.target.pressed.emit()
	v._advance()
	_check("aguarda_resposta", v.stage.shot == "silence" and not v.next.visible and v.echoes == 0)
	v._process(1.0)
	_check("primeira_resposta", v.echoes == 1 and v.speech.text == "Toc.")
	v.skip.pressed.emit()
	v._process(1.0)
	_check("pausa_da_resposta", v.prompt.visible and v.echoes == 1)
	v.no.pressed.emit()
	v._process(0.59)
	_check("segunda_resposta", v.echoes == 2)
	v._process(0.6)
	_check("fim_da_resposta", v.stage.shot == "answer" and v.next.visible)
	for _n in 3:
		v.next.pressed.emit()
	_check("retomar_posse", _cold_load() and GameState.prologue_stage == "tower")
	v = await _continue()
	_check("torre", v.chapter == "tower" and v.index == 0 and v.stage.shot == "room")
	v.skip.pressed.emit()
	v.no.pressed.emit()
	_check("cancelar_pulo_torre", v.chapter == "tower" and not v.prompt.visible)
	v.skip.pressed.emit()
	v.yes.pressed.emit()
	_check("pular_para_ordem", v.chapter == "order" and GameState.watch_order.is_empty())
	_check("retomar_ordem", _cold_load() and GameState.prologue_stage == "order")
	v = await _continue()
	v._process(500)
	v._confirm()
	v._advance()
	v._select("invalida")
	_check("sem_decisao_automatica", v.chapter == "order" and v.selected.is_empty() and not v.prompt.visible and not v.next.visible)
	v.archive_icon.pressed.emit()
	_check("icone_arquivo", v.selected == "archive" and v.next.visible and _disk().watch_order.is_empty())
	v.dock_icon.pressed.emit()
	_check("trocar_previa", v.selected == "guard" and _disk().watch_order.is_empty())
	var esc := InputEventKey.new()
	esc.pressed = true
	esc.keycode = KEY_ESCAPE
	v._input(esc)
	_check("cancelar_ordem", v.selected.is_empty() and not v.next.visible and v.hint.visible)
	v.guard.pressed.emit()
	GameState.debug_fail_save_mode = "promote"
	v.next.pressed.emit()
	_check("falha_da_ordem", v.prompt.visible and v.yes.text == "Tentar gravar" and v.next.disabled and not v.no.visible)
	_check("disco_preservado", _disk().prologue_stage == "order" and _disk().watch_order.is_empty() and _disk().run == expedition)
	v._cancel()
	v._select("archive")
	_check("falha_sem_troca", v.prompt.visible and GameState.watch_order == "guard")
	v.yes.pressed.emit()
	_check("retry_ordem", v.section == "guard" and not v.prompt.visible and _disk().watch_order == "guard" and _disk().run == expedition)
	_check("retomar_relato", _cold_load() and GameState.prologue_stage == "report" and GameState.watch_order == "guard")
	v = await _continue()
	_check("relato_guarda", v.section == "guard" and v.stage.shot == "docks")
	v.skip.pressed.emit()
	v.yes.pressed.emit()
	_check("convergencia", v.chapter == "nina" and v.speech.text.contains("Kenji"))
	_check("retomar_nina", _cold_load() and GameState.prologue_stage == "nina" and GameState.watch_order == "guard")
	v = await _continue()
	_check("banco", v.stage.shot == "bench" and v.chapter == "nina" and _disk().run == expedition)
	v.skip.pressed.emit()
	GameState.debug_fail_save_mode = "promote"
	v.yes.pressed.emit()
	_check("falha_saida", v.prompt.visible and _disk().prologue_stage == "nina" and _disk().run == expedition)
	v.yes.pressed.emit()
	await _forge_checks(v, expedition)
	_check("saida_mapa", get_tree().current_scene.name == &"RunScene" and _disk().run == expedition and GameState.prologue_stage == "recorded")
	_check("retomar_anotacao", _cold_load() and GameState.prologue_stage == "recorded")
	var run := await _continue()
	_check("andar_unico", run.name == &"RunScene" and GameState.run_floors_cleared == 1 and not GameState.in_prologue_battle())
	await _lantern_checks()
	_check("ordem_na_campanha", GameState.finish_run(false, true) and _cold_load() and GameState.watch_order == "guard")
	var city := CityInteriorView.new()
	_check("recuo_mantem_pista", GameState.lantern_stage == "lit" and city._features_for("memory_forge").contains("Bram"))
	_check("memoria_guarda", city._features_for("lower_docks").contains("Kenji") and not city._features_for("order_archive").contains("Inês"))
	_check("memoria_quarto", city._features_for("watcher_room").contains("poça"))
	city._show_memory("lower_docks")
	_check("arte_guarda", city._memory_art.visible and city._bench != null and not city._watermark.visible)
	city._show_memory("order_archive")
	_check("sem_arte_na_outra_rota", not city._memory_art.visible and city._bench == null and not city._memory_title.visible)
	city.free()
	await _scene(MENU)
	# Segunda rota a partir de cópia do mesmo estado, sem reexecutar a luta.
	GameState.reset_campaign()
	GameState._apply_save_dict(baseline.duplicate(true))
	_check("base_arquivo", GameState.save_game() and _cold_load())
	v = await _continue()
	v.skip.pressed.emit()
	v.yes.pressed.emit()
	_check("atalho_taverna", v.chapter == "order" and GameState.watch_order.is_empty())
	var two := InputEventKey.new()
	two.pressed = true
	two.keycode = KEY_2
	v._input(two)
	_check("tecla_arquivo", v.selected == "archive" and GameState.watch_order.is_empty())
	v.next.pressed.emit()
	_check("retomar_arquivo", _cold_load() and GameState.prologue_stage == "report" and GameState.watch_order == "archive")
	v = await _continue()
	for _n in 3:
		v.next.pressed.emit()
	_check("aparas", v.section == "archive" and v.stage.shot == "scraps" and v.speech.text.contains("Lúcia"))
	for _n in 2:
		v.next.pressed.emit()
	_check("banco_arquivo", v.chapter == "nina" and v.speech.text.contains("Inês"))
	for _n in 8:
		v.next.pressed.emit()
	_check("desenho", v.stage.shot == "ink")
	for _n in 4:
		v.next.pressed.emit()
	_check("verso_cartaz", v.stage.shot == "back" and v.speech.text.contains("anis"))
	v.next.pressed.emit()
	_check("pista_na_alca", v.stage.shot == "rattle" and v.speech.text.contains("Bram"))
	v.next.pressed.emit()
	_check("forja_arquivo", v.chapter == "forge" and v.stage.shot == "smith")
	v._confirm()
	v._accept()
	_check("pulo_forja", v.chapter == "garden" and GameState.watch_order == "archive")
	v._confirm()
	v._accept()
	await get_tree().scene_changed
	_check("mapa_arquivo", get_tree().current_scene.name == &"RunScene" and _disk().run == expedition and GameState.watch_order == "archive")
	city = CityInteriorView.new()
	_check("memoria_arquivo", city._features_for("order_archive").contains("Inês") and not city._features_for("lower_docks").contains("Kenji"))
	city._show_memory("order_archive")
	_check("arte_arquivo", city._memory_art.visible and city._bench == null and not city._watermark.visible)
	city._show_memory("watcher_room")
	_check("arte_quarto", city._memory_art.visible and city._memory_title.text.contains("Nina"))
	city.free()
	await _scene(MENU)
	var legacy := _disk()
	legacy.erase("lantern_stage")
	_check("anterior_sem_forja", GameState._write_save(legacy) and _cold_load() and GameState.lantern_stage.is_empty())
	run = await _continue()
	var forge := _find_button(run, "Visitar a Forja")
	_check("visita_opcional", forge != null and GameState.can_visit_forge())
	if forge != null:
		forge.pressed.emit()
		await get_tree().scene_changed
		_check("entrar_legado", GameState.prologue_stage == "forge" and GameState.watch_order == "archive" and _disk().run == expedition)
		await _scene(MENU)
	legacy.erase("watch_order")
	_check("salvo_apos_lucia", GameState._write_save(legacy) and _cold_load() and GameState.watch_order.is_empty())
	run = await _continue()
	_check("sem_forcar_visita_retroativa", run.name == &"RunScene" and _find_button(run, "Caderno do Vigia") == null)
	await _scene(MENU)
	baseline["prologue_stage"] = "report"
	baseline["watch_order"] = "invalida"
	GameState.reset_campaign()
	GameState._apply_save_dict(baseline)
	_check("ordem_invalida", GameState.prologue_stage == "order" and GameState.watch_order.is_empty())
	baseline.erase("run")
	GameState._apply_save_dict(baseline)
	_check("sem_expedicao", not GameState.first_visit_pending() and not GameState.has_resume())

func _run() -> void:
	if GameState.save_path != "user://save_qa.json":
		printerr("Perfil de QA obrigatório")
		get_tree().quit(2)
		return
	Engine.time_scale = 1.0
	# O agente fica na raiz enquanto o jogo troca as próprias cenas.
	get_tree().current_scene = null
	_check("nova", GameState.start_new_campaign(true))
	_check("retomar_cozinha", _cold_load() and GameState.prologue_stage == "kitchen")
	var p := await _continue()
	if p.name != &"Prologue":
		get_tree().quit(3)
		return
	p.auto.pressed.emit()
	p.skip.pressed.emit()
	_check("modal_pausa", p.prompt.visible and p.next.disabled and not p.stage.is_processing())
	p.no.pressed.emit()
	_check("cancelar", not p.prompt.visible and p.index == 0 and not p.automatic)
	p.next.pressed.emit()
	_check("manual", p.index == 1 and not p.automatic)
	for i in 5:
		p._advance()
	_check("praia", p.chapter == "shore" and p.index == 0)
	_check("retomar_praia", _cold_load() and GameState.prologue_stage == "shore")
	p = await _continue()
	_check("continuar_praia", p.name == &"Prologue" and p.target.visible and p.chapter == "shore")
	for i in 6:
		p._advance()
	_check("retomar_rua", _cold_load() and GameState.prologue_stage == "street")
	p = await _continue()
	_check("continuar_rua", p.name == &"Prologue" and p.stage.shot == "fisher")
	# A tecla final sai da árvore durante _input. Conferir também o log de erros.
	var street_save := _disk()
	p.auto.pressed.emit()
	for i in 6:
		await _key(KEY_SPACE)
	_check("teclado_duas_ruas", p.left.visible and p.right.visible and not p.next.visible)
	await _key(KEY_1)
	_check("teclado_pista", p.stage.shot == "choice" and p.right.has_focus())
	await _key(KEY_2)
	_check("teclado_acerto", p.stage.shot == "fisher" and not p.left.visible)
	await _key(KEY_SPACE)
	_check("teclado_sentinela", p.stage.shot == "sentinel")
	await _key(KEY_SPACE)
	await get_tree().process_frame
	_check("teclado_troca", get_tree().current_scene.name == &"RunScene" and GameState.in_prologue_battle())
	await _scene(MENU)
	_check("teclado_repor_rua", GameState._write_save(street_save) and _cold_load() and GameState.prologue_stage == "street")
	p = await _continue()
	p.skip.pressed.emit()
	GameState.debug_fail_save_mode = "promote"
	p.yes.pressed.emit()
	_check("pular_falha_gravacao", p.prompt.visible and p.yes.text == "Tentar gravar" and GameState.in_prologue_battle())
	var initial_seed: int = GameState.room_seed
	p.yes.pressed.emit()
	await get_tree().scene_changed
	_check("pular_retry", get_tree().current_scene.name == &"RunScene" and GameState.room_seed == initial_seed)
	await _scene(MENU)
	_check("retomar_sentinela", _cold_load() and GameState.has_resume() and GameState.prologue_stage == "sentinel")
	var run := await _continue()
	_check("continuar_batalha", run.name == &"RunScene" and GameState.room_seed == initial_seed and GameState.in_prologue_battle())
	_check("sem_dupla_entrada", not GameState.enter_prologue_battle())
	# Preparação da pós-luta. A vitória real é coberta por qa_agent593.
	run._on_battle_finished(true)
	await get_tree().scene_changed
	_check("lucia", GameState.prologue_stage == "lucia" and GameState.run_floors_cleared == 1)
	_check("retomar_lucia", _cold_load() and GameState.has_resume())
	p = await _continue()
	_check("continuar_lucia", p.name == &"Prologue" and p.chapter == "lucia" and GameState.last_room_cleared)
	p.skip.pressed.emit()
	p.yes.pressed.emit()
	await get_tree().scene_changed
	await _visit_checks()
	await _scene(MENU)
	_check("segunda_campanha", GameState.start_new_campaign(true) and GameState.enter_prologue_battle())
	_check("ordem_limpa", GameState.watch_order.is_empty() and GameState.lantern_stage.is_empty() and GameState.lantern_reply.is_empty())
	await _sentinel_checks()
	var old_save := GameState._serialize_campaign()
	old_save.erase("prologue_stage")
	old_save.erase("watch_order")
	old_save.erase("lantern_stage")
	old_save.erase("lantern_reply")
	_check("formato_antigo", GameState._write_save(old_save) and _cold_load() and GameState.prologue_stage == "")
	var town := await _continue()
	_check("continuar_legado", town.name == &"TownScene")
	await _scene(MENU)
	# Liberar texturas e callbacks das trocas rápidas antes de fechar o motor.
	for frame in 20:
		await get_tree().process_frame
	var failures := checks.filter(func(item): return not item.passed).size()
	print("PROLOGUE_QA %d/%d" % [checks.size() - failures, checks.size()])
	await AudioManager.drain_for_qa()
	get_tree().quit(1 if failures else 0)
