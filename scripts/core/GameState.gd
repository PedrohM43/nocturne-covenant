extends Node

const SAVE_PATH := "user://save.json"
const SAVE_VERSION := 3
# Configuracoes fora da campanha: abrir Opcoes antes de Novo Jogo nao pode
# criar um save que habilite Continuar em cima de valores padrao.
const SETTINGS_PATH := "user://settings.json"
# Caminho efetivo do save. O QA visual passa --qa-profile para gravar em
# save_qa.json: captura e autoteste deixam de mexer na campanha de verdade.
var save_path: String = SAVE_PATH
var settings_path: String = SETTINGS_PATH

# Estado persistente da Cidade-Farol (entre runs)
var cycle: int = 1
var runs_completed: int = 0
var runs_won: int = 0
# Campo opcional. Campanhas anteriores mantêm o acesso direto à cidade.
var prologue_stage: String = ""
# Só a retirada ou a derrota na escada deixa essa volta pendente na cidade.
const SENTINEL_RETRY := "sentinel_retry"
# A ordem pertence à campanha. Só a primeira volta a Véspera interrompe o mapa.
const FIRST_VISIT := ["tavern", "tower", "order", "report", "nina", "forge", "garden", "passage"]
const AFTER_ORDER := ["report", "nina", "forge", "garden"]
const WATCH_ORDERS := ["guard", "archive"]
var watch_order: String = ""
# "" antes da Forja, "lit" à espera do combate, "seen" após o encontro.
# A contagem de vidros pertence à luta, que sempre recomeça na entrada da sala.
var lantern_stage: String = ""
var lantern_reply: String = ""
# A ordem da cidade é parte da campanha. Nenhuma sala ou recurso fica no conselho.
const COUNCIL_STEPS := ["brief", "order", "answer", "note", "sealed"]
const WATCH_PLANS := ["escort", "windows"]
var council_stage := ""
var watch_plan := ""
# A cozinha é uma lembrança da campanha. O canal sorteado continua sendo outra sala.
const CISTERN_STEPS := ["glass", "supper", "signal", "voice", "name", "flood"]
const CISTERN_FLOOR := 4
var cistern_stage := ""
const WITNESS_STEPS := ["table", "score", "receipt", "both", "match", "people", "cuff", "blue"]
const WITNESS_FLOOR := 5
var witness_stage := ""
var witness_first := ""
# A conversa começa na taverna. Entre o toque do sino e a praia, o jogador retoma a expedição.
const TAVERN_STEPS := ["arrival", "thread", "name", "ring"]
const BEACH_STEPS := ["sand", "star", "question", "answer"]
const TIDE_REPLIES := ["say", "show"]
var tide_stage := ""
var tide_reply := ""
var beacon_hope: int = 45
var memory_ash: int = 45 # Recurso para construir e evoluir Véspera
var buildings: Dictionary = {}
var potentials: Dictionary = {} # char_id -> nivel de potencial desbloqueado (0..3)
var battle_speed: float = 1.0 # 1.0x ou 1.8x estilo CZN
var master_volume: float = 0.8
var reduced_motion: bool = false
# 5.21B: qualidade visual da cidade (alto/medio/baixo/reduzido), em settings.
var city_quality: String = "alto"
var has_save: bool = false
# Aviso de recuperacao para a tela inicial (save invalido, backup usado).
var save_issue: String = ""
# Checkpoint de expedicao lido do disco. Fica separado do estado em memoria
# ate o jogador escolher Continuar; evita abrir a cidade dentro de uma run.
var run_resume: Dictionary = {}
# Ultimo estado confirmado da expedicao em memoria. Enquanto a sala esta
# aberta, save_game grava este retrato (inicio da sala), nunca o estado parcial
# de uma recompensa, compra ou evento ainda nao concluido.
var _run_checkpoint: Dictionary = {}
# Escolha do Ato 2 pendente: se o processo fechar no modal, retoma no modal.
var run_pending_act2: bool = false
# Falha de gravacao visivel ao jogador. Nao e limpa ao carregar: quem perdeu
# um save precisa saber, mesmo que o jogo reabra com o arquivo anterior.
var save_error: String = ""
# 5.93.1 (D05): identidade da campanha. Backup de outra campanha nunca e
# restaurado por cima de um Novo Jogo confirmado.
var campaign_id: String = ""
# Sequencia monotona de gravacoes desta campanha (diagnostico/recuperacao).
var save_seq: int = 0
# Save de versao futura: nao isolar nem sobrescrever; build antiga nao apaga
# progresso de build nova.
var save_future_version: bool = false
var settings_error: String = ""
# Retrato dos recursos persistentes ao entrar na sala (D03): recuar de uma
# sala nao concluida desfaz ganhos persistentes dela, como fechar o jogo.
var _room_entry_city: Dictionary = {}
# QA 5.93.1: falha de gravacao simulada (consumida uma vez). So testes em
# perfil isolado ligam isto; nunca e persistido.
var debug_fail_save_mode: String = ""
# Camada de UI aberta fora da batalha (baralho, recuo, resumo, Ato 2).
# BattleView consulta para nao reagir a teclado com modal de outra tela aberto.
var ui_lock: bool = false

# Relacionamento de cada personagem com o jogador (Vigia)
var relations: Dictionary = {}
# Vinculo entre pares ("kaelen_sera" etc.) de -100 a +100
var pair_bonds: Dictionary = {}
# Inventario de presentes
var gifts: Dictionary = {}
# Flags por ciclo na Town
var talked_this_cycle: Dictionary = {}
var gifted_this_cycle: Dictionary = {}
var pair_event_done_this_cycle: bool = false
var dated_this_cycle: bool = false
var date_blessing_char: String = ""
var current_cycle_pair_idx: int = 0

# Configuracao de Esquadrao e Estado da Run atual
var selected_squad: Array = ["kaelen", "rinne", "vex"]
var run_active: bool = false
var current_act: int = 1 # 1 = Fenda de Obsidiana, 2 = Abismo do Eclipse
var squad_hp: int = 120
var squad_max_hp: int = 120
var stress: Dictionary = {}
var breakdown: Dictionary = {}
# Ecos que faltam por heroi para a Reconstrucao Mental. Persistir aqui evita
# o Colapso atravessar telas sem repo os Ecos devidos na proxima luta.
var breakdown_echoes: Dictionary = {}
var run_deck: Array = []
var relics: Array = []
var shards: int = 65
var run_ash_earned: int = 0
var run_gifts_earned: Array = []
# Indices de eventos ja vistos nesta run; evita repetir o mesmo evento dentro dela.
var run_event_seen: Array = []
var run_floors_cleared: int = 0
var run_kills: int = 0
var map_floors: Array = []
var current_node_id: String = ""
var current_floor: int = 0
var available_node_ids: Array = []
var last_room_cleared: bool = false
# Semente da sala atual: retomada recria inimigos/eventos iguais aos da entrada.
var room_seed: int = 0

# Flag para autoteste/screenshot via linha de comando
var cli_screenshot_target: String = ""
var cli_selftest_target: String = ""
var cli_initial_tab: int = -1
var cli_interior: String = "" # 5.40 hook QA: interior:<distrito>:<path>
# Reliquia forcada via CLI para QA visual de efeitos de combate.
var cli_relic: String = ""
# Esquadrao forcado via CLI para QA visual (`--squad kaelen,rinne,vex`).
var cli_squad: Array = []
# Forca o tipo de sala da proxima batalha (QA de elites sem depender do mapa).
var cli_force_room: String = ""
# QA visual: joga a primeira carta de ataque antes da captura.
var cli_play_first: bool = false
# QA visual: forca uma carta especifica no topo do baralho (--card <id>).
var cli_force_card: String = ""
# QA visual: abre o modal de recompensa antes da captura.
var cli_show_reward: bool = false
# QA visual: dispara o cut-in de ego antes da captura.
var cli_cutin: bool = false
# QA visual: abre o modal de transicao para o Ato 2 antes da captura.
var cli_show_act2: bool = false
# QA visual: dispara uma folha de VFX pelo nome da chave em CARD_VFX.
var cli_fx_key: String = ""
# QA visual: encerra N turnos antes da captura (telegrafia do inimigo, acoes).
var cli_end_turns: int = 0
# QA visual: deixa o contador de acao antecipada em 1 para ver a telegrafia.
var cli_wind_up: bool = false
# QA visual: aplica escudo/corrosao/vulneravel no primeiro inimigo.
var cli_enemy_status: bool = false
# QA visual: abre o modal de opcoes / confirmacao no menu principal.
var cli_menu_options: bool = false
var cli_menu_confirm: bool = false
var cli_menu_help: bool = false # 5.43 hook QA: modal de ajuda
var cli_focus_qa: bool = false # 5.73 hook QA: foco de teclado no menu
var cli_char_view: String = "" # 5.44 hook QA: dialogo/potencial/cartas
# Hooks de QA: forca a carta em destaque para fotografar a animacao do personagem.
var cli_hover_card: int = -1
# QA visual: abre o modal de pilha ("draw" ou "discard") antes da captura.
var cli_open_pile: String = ""
# QA visual: abre a confirmacao de recuo no RunScene.
var cli_retreat_qa: bool = false
# Escolhe um evento fixo no EventView (QA das ilustracoes); -1 = aleatorio.
var cli_event_index: int = -1
# Harness de persistencia com reinicio real da engine (`--qa-step`).
var cli_qa_step: String = ""
var cli_qa_out: String = ""
var cli_qa_res: Vector2i = Vector2i.ZERO
var cli_qa59: String = ""
var cli_qa59_out: String = ""
var cli_qa59_shots: String = ""
var cli_qa59_speed: float = 1.0
var cli_qa510: String = ""
var cli_qa510_out: String = ""
var cli_qa510_shots: String = ""
var cli_reduced_motion: bool = false
var cli_motion_full: bool = false
var cli_city_quality: String = ""
var cli_city_district: String = ""
var cli_debug_monitor: bool = false


func _ready() -> void:
	_parse_cli()
	ThemeUI.install_theme(get_tree().root)
	if cli_qa_res != Vector2i.ZERO and not DisplayServer.get_name().contains("headless"):
		DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_BORDERLESS, true)
		DisplayServer.window_set_size(cli_qa_res)
	if not DisplayServer.get_name().contains("headless"):
		if cli_debug_monitor:
			if ProjectSettings.get_setting("application/run/main_scene") != "res://scenes/d1/Duel.tscn":
				call_deferred("_move_debug_window_off_primary")
		else:
			call_deferred("_ensure_window_visible_on_screen")
	if not load_save():
		# Sem campanha: as opcoes continuam valendo, mas nada vira save.
		_load_settings()
		reset_campaign()
	if cli_city_quality != "":
		city_quality = CityQualityManager.normalize(cli_city_quality)
	if cli_motion_full:
		reduced_motion = false
	elif cli_reduced_motion:
		reduced_motion = true
	_apply_audio_settings()


# Opcoes antes de Novo Jogo: gravadas em arquivo proprio para nao habilitar
# Continuar em cima de uma campanha que nunca existiu.
func save_settings() -> bool:
	var tmp_path := settings_path + ".tmp"
	var f := FileAccess.open(tmp_path, FileAccess.WRITE)
	if f == null:
		settings_error = "Não foi possível gravar as configurações."
		push_error("settings: falha ao abrir temporario")
		return false
	f.store_string(JSON.stringify({
		"battle_speed": battle_speed,
		"master_volume": master_volume,
		"reduced_motion": reduced_motion,
		"city_quality": city_quality
	}, "  "))
	f.flush()
	f.close()
	if not _move_file(tmp_path, settings_path):
		settings_error = "Não foi possível concluir a gravação das configurações."
		push_error("settings: falha ao promover temporario")
		return false
	settings_error = ""
	return true


func _load_settings() -> void:
	if not FileAccess.file_exists(settings_path):
		return
	var f := FileAccess.open(settings_path, FileAccess.READ)
	if f == null:
		return
	var parsed: Variant = JSON.parse_string(f.get_as_text())
	f.close()
	if typeof(parsed) != TYPE_DICTIONARY:
		return
	var d: Dictionary = parsed
	battle_speed = clampf(_float_of(d.get("battle_speed", battle_speed), battle_speed), 0.5, 2.0)
	master_volume = clampf(_float_of(d.get("master_volume", master_volume), master_volume), 0.0, 1.0)
	reduced_motion = bool(d.get("reduced_motion", reduced_motion))
	city_quality = CityQualityManager.normalize(String(d.get("city_quality", city_quality)))


func _apply_audio_settings() -> void:
	AudioManager.set_master_volume(master_volume)


func set_master_volume(v: float) -> void:
	master_volume = clampf(v, 0.0, 1.0)
	_apply_audio_settings()


# Em execucoes normais, garante que a janela nasca centralizada e inteiramente
# visivel dentro da area util do monitor principal (nunca fora da tela).
func _ensure_window_visible_on_screen() -> void:
	if DisplayServer.get_name().contains("headless") or cli_debug_monitor:
		return
	if DisplayServer.window_get_mode() != DisplayServer.WINDOW_MODE_WINDOWED:
		return
	var primary := DisplayServer.get_primary_screen()
	var usable := DisplayServer.screen_get_usable_rect(primary)
	if usable.size.x <= 0 or usable.size.y <= 0:
		usable = Rect2i(DisplayServer.screen_get_position(primary), DisplayServer.screen_get_size(primary))
	if usable.size.x <= 0 or usable.size.y <= 0:
		return
	var is_borderless := DisplayServer.window_get_flag(DisplayServer.WINDOW_FLAG_BORDERLESS)
	var win := DisplayServer.window_get_size()
	var deco := DisplayServer.window_get_size_with_decorations()
	if deco.x < win.x or deco.y < win.y:
		deco = win
	var frame_w := maxi(0, deco.x - win.x)
	var frame_h := maxi(0, deco.y - win.y)
	if cli_qa_res == Vector2i.ZERO and not is_borderless:
		var max_client_w := maxi(640, usable.size.x - frame_w)
		var max_client_h := maxi(360, usable.size.y - frame_h)
		if win.x > max_client_w or win.y > max_client_h:
			var fitted := Vector2i(mini(win.x, max_client_w), mini(win.y, max_client_h))
			DisplayServer.window_set_size(fitted)
			win = DisplayServer.window_get_size()
			deco = DisplayServer.window_get_size_with_decorations()
			if deco.x < win.x or deco.y < win.y:
				deco = win
	var left_b := 0 if is_borderless else maxi(0, (deco.x - win.x) / 2)
	var top_b := 0 if is_borderless else maxi(0, deco.y - win.y - left_b)
	var pos: Vector2i
	if cli_qa_res != Vector2i.ZERO or is_borderless:
		var scr_pos := DisplayServer.screen_get_position(primary)
		var scr_sz := DisplayServer.screen_get_size(primary)
		pos = scr_pos + Vector2i(
			maxi(0, (scr_sz.x - win.x) / 2),
			maxi(0, (scr_sz.y - win.y) / 2))
	else:
		var min_x := usable.position.x + left_b
		var max_x := maxi(min_x, usable.end.x - win.x - left_b)
		var min_y := usable.position.y + top_b
		var max_y := maxi(min_y, usable.end.y - win.y - left_b)
		var centered_x := usable.position.x + (usable.size.x - win.x) / 2
		var centered_y := usable.position.y + top_b + maxi(0, (usable.size.y - deco.y) / 2)
		pos = Vector2i(clampi(centered_x, min_x, max_x), clampi(centered_y, min_y, max_y))
	DisplayServer.window_set_position(pos)
	await get_tree().process_frame
	if not is_inside_tree() or DisplayServer.window_get_mode() != DisplayServer.WINDOW_MODE_WINDOWED:
		return
	var cur := DisplayServer.window_get_position()
	if not usable.has_point(cur + Vector2i(16, 16)):
		DisplayServer.window_set_position(pos)


# Regra de depuracao: so move para o monitor secundario quando --debug-monitor
# for passado explicitamente na linha de comando.
func _move_debug_window_off_primary() -> void:
	if DisplayServer.get_name().contains("headless") or not cli_debug_monitor:
		return
	var before := DisplayServer.window_get_position()
	var born_screen := DisplayServer.window_get_current_screen()
	var screens := DisplayServer.get_screen_count()
	if screens < 2:
		return
	var primary := DisplayServer.get_primary_screen()
	var target := -1
	for i in range(screens):
		if i != primary:
			target = i
			break
	if target < 0:
		return
	var origin := DisplayServer.screen_get_position(target)
	var area := DisplayServer.screen_get_size(target)
	var win := DisplayServer.window_get_size()
	# window_set_position usa o canto do cliente; compensa a moldura para a
	# janela inteira nascer dentro do monitor secundario.
	var deco := DisplayServer.window_get_size_with_decorations()
	var border := Vector2i(maxi(0, (deco.x - win.x) / 2), maxi(0, deco.y - win.y))
	var pos := origin + border + Vector2i(
		maxi(0, (area.x - deco.x) / 2),
		maxi(0, (area.y - deco.y) / 2))
	DisplayServer.window_set_position(pos)
	if cli_debug_monitor:
		print("DEBUG MONITOR born=", before, " born_screen=", born_screen,
			" current_screen=", DisplayServer.window_get_current_screen(),
			" screens=", screens, " primary=", primary,
			" target=", target, " pos=", pos, " area=", area, " win=", win)
	# O gerenciador de janelas pode recolocar no primeiro frame; insiste.
	await get_tree().process_frame
	DisplayServer.window_set_position(pos)
	get_tree().create_timer(0.35).timeout.connect(func(): DisplayServer.window_set_position(pos))


func _parse_cli() -> void:
	var args: Array = []
	for a in OS.get_cmdline_args():
		args.append(String(a))
	for a in OS.get_cmdline_user_args():
		args.append(String(a))
	for i in range(args.size()):
		var a: String = args[i]
		if a == "--screenshot" and i + 1 < args.size():
			cli_screenshot_target = args[i + 1]
		elif a.begins_with("--screenshot="):
			cli_screenshot_target = a.substr(13)
		elif a == "--self-test" and i + 1 < args.size():
			cli_selftest_target = args[i + 1]
		elif a.begins_with("--self-test="):
			cli_selftest_target = a.substr(12)
		elif a == "--qa-profile":
			save_path = "user://save_qa.json"
			settings_path = "user://qa_settings.json"
		elif a == "--relic" and i + 1 < args.size():
			cli_relic = args[i + 1]
		elif a.begins_with("--relic="):
			cli_relic = a.substr(8)
		elif a == "--squad" and i + 1 < args.size():
			cli_squad = Array(args[i + 1].split(",", false))
		elif a.begins_with("--squad="):
			cli_squad = Array(a.substr(8).split(",", false))
		elif a == "--force-room" and i + 1 < args.size():
			cli_force_room = args[i + 1]
		elif a.begins_with("--force-room="):
			cli_force_room = a.substr(13)
		elif a == "--play-first":
			cli_play_first = true
		elif a == "--show-reward":
			cli_show_reward = true
		elif a == "--cutin":
			cli_cutin = true
		elif a == "--card" and i + 1 < args.size():
			cli_force_card = args[i + 1]
		elif a.begins_with("--card="):
			cli_force_card = a.substr(7)
		elif a == "--fx" and i + 1 < args.size():
			cli_fx_key = args[i + 1]
		elif a.begins_with("--fx="):
			cli_fx_key = a.substr(5)
		elif a == "--end-turns" and i + 1 < args.size():
			cli_end_turns = int(args[i + 1])
		elif a.begins_with("--end-turns="):
			cli_end_turns = int(a.substr(12))
		elif a == "--wind-up":
			cli_wind_up = true
		elif a == "--show-act2":
			cli_show_act2 = true
		elif a == "--enemy-status":
			cli_enemy_status = true
		elif a == "--menu-options":
			cli_menu_options = true
		elif a == "--menu-confirm":
			cli_menu_confirm = true
		elif a == "--menu-help":
			cli_menu_help = true
		elif a == "--focus-qa":
			cli_focus_qa = true
		elif a == "--hover-card" and i + 1 < args.size():
			cli_hover_card = int(args[i + 1])
		elif a.begins_with("--hover-card="):
			cli_hover_card = int(a.substr(13))
		elif a == "--open-pile" and i + 1 < args.size():
			cli_open_pile = args[i + 1]
		elif a.begins_with("--open-pile="):
			cli_open_pile = a.substr(12)
		elif a == "--retreat-qa":
			cli_retreat_qa = true
		elif a == "--qa-step" and i + 1 < args.size():
			cli_qa_step = args[i + 1]
		elif a.begins_with("--qa-step="):
			cli_qa_step = a.substr(10)
		elif a == "--qa-out" and i + 1 < args.size():
			cli_qa_out = args[i + 1]
		elif a.begins_with("--qa-out="):
			cli_qa_out = a.substr(9)
		elif a == "--reduced-motion":
			reduced_motion = true
			cli_reduced_motion = true
		elif a.begins_with("--city-quality="):
			cli_city_quality = a.substr(15)
		elif a.begins_with("--city-district="):
			cli_city_district = a.substr(16)
		elif a == "--motion=full":
			reduced_motion = false
			cli_motion_full = true
		elif a == "--qa59" and i + 1 < args.size():
			cli_qa59 = args[i + 1]
		elif a.begins_with("--qa59="):
			cli_qa59 = a.substr(7)
		elif a == "--qa59-out" and i + 1 < args.size():
			cli_qa59_out = args[i + 1]
		elif a.begins_with("--qa59-out="):
			cli_qa59_out = a.substr(11)
		elif a == "--qa59-shots" and i + 1 < args.size():
			cli_qa59_shots = args[i + 1]
		elif a.begins_with("--qa59-shots="):
			cli_qa59_shots = a.substr(13)
		elif a.begins_with("--qa59-speed="):
			cli_qa59_speed = clampf(float(a.substr(13)), 0.1, 3.0)
		elif a == "--qa510" and i + 1 < args.size():
			cli_qa510 = args[i + 1]
		elif a.begins_with("--qa510="):
			cli_qa510 = a.substr(8)
		elif a == "--qa510-out" and i + 1 < args.size():
			cli_qa510_out = args[i + 1]
		elif a.begins_with("--qa510-out="):
			cli_qa510_out = a.substr(12)
		elif a == "--qa510-shots" and i + 1 < args.size():
			cli_qa510_shots = args[i + 1]
		elif a.begins_with("--qa510-shots="):
			cli_qa510_shots = a.substr(14)
		# 5.12: mesmo driver isolado, cenarios novos no BattleView.
		elif a == "--qa512" and i + 1 < args.size():
			cli_qa510 = args[i + 1]
		elif a.begins_with("--qa512="):
			cli_qa510 = a.substr(8)
		elif a == "--qa512-out" and i + 1 < args.size():
			cli_qa510_out = args[i + 1]
		elif a.begins_with("--qa512-out="):
			cli_qa510_out = a.substr(12)
		elif a == "--qa512-shots" and i + 1 < args.size():
			cli_qa510_shots = args[i + 1]
		elif a.begins_with("--qa512-shots="):
			cli_qa510_shots = a.substr(14)
		elif a.begins_with("--qa-res="):
			var parts := a.substr(9).split("x", false)
			if parts.size() == 2 and parts[0].is_valid_int() and parts[1].is_valid_int():
				cli_qa_res = Vector2i(maxi(320, int(parts[0])), maxi(240, int(parts[1])))
		elif a == "--debug-monitor":
			cli_debug_monitor = true
	# Autoteste reseta a campanha e grava: nunca no arquivo do jogador.
	if cli_selftest_target != "":
		save_path = "user://save_selftest.json"
		settings_path = "user://selftest_settings.json"
	# QA com reinicio real da engine: pasta propria, nem save.json nem
	# save_qa.json. O caminho e conferido pelo harness antes de qualquer escrita.
	if cli_qa59 != "" or cli_qa510 != "":
		save_path = "user://save_qa.json"
		settings_path = "user://qa_settings.json"
	if cli_qa_step != "":
		save_path = "user://qa/save.json"
		settings_path = "user://qa/settings.json"
		DirAccess.make_dir_recursive_absolute("user://qa")


func _float_of(v: Variant, fallback: float) -> float:
	if typeof(v) == TYPE_INT or typeof(v) == TYPE_FLOAT:
		return float(v)
	if typeof(v) == TYPE_STRING and String(v).is_valid_float():
		return float(v)
	return fallback


func _new_campaign_id() -> String:
	# Identidade local da campanha (nao e segredo): tempo + aleatorio.
	return "%d-%08x" % [int(Time.get_unix_time_from_system()), randi()]


func reset_campaign() -> void:
	prologue_stage = ""
	watch_order = ""
	lantern_stage = ""
	lantern_reply = ""
	council_stage = ""
	watch_plan = ""
	cistern_stage = ""
	witness_stage = ""
	witness_first = ""
	tide_stage = ""
	tide_reply = ""
	campaign_id = _new_campaign_id()
	save_seq = 0
	cycle = 1
	runs_completed = 0
	runs_won = 0
	beacon_hope = 45
	memory_ash = 45
	buildings = {
		"beacon_tower": 0,
		"ash_tavern": 1,
		"memory_forge": 0,
		"veil_garden": 0
	}
	potentials = {
		"kaelen": 0,
		"sera": 0,
		"rinne": 0,
		"vex": 0
	}
	relations = {
		"kaelen": {"affection": 12, "rivalry": 8},
		"sera": {"affection": 10, "rivalry": 12},
		"rinne": {"affection": 18, "rivalry": 4},
		"vex": {"affection": 14, "rivalry": 10}
	}
	pair_bonds = {
		"kaelen_sera": -10,
		"kaelen_rinne": 20,
		"kaelen_vex": -5,
		"rinne_sera": 5,
		"rinne_vex": -8,
		"sera_vex": 12
	}
	gifts = {
		"cafe_preto": 1,
		"cha_ervas": 1,
		"dado_viciado": 1,
		"vinho_carmim": 1
	}
	talked_this_cycle = {}
	gifted_this_cycle = {}
	pair_event_done_this_cycle = false
	dated_this_cycle = false
	date_blessing_char = ""
	current_cycle_pair_idx = 0
	selected_squad = ["kaelen", "rinne", "vex"]
	run_active = false
	current_act = 1
	stress.clear()
	breakdown.clear()
	breakdown_echoes.clear()
	run_deck.clear()
	relics.clear()
	map_floors.clear()
	available_node_ids.clear()
	current_node_id = ""
	current_floor = 0
	last_room_cleared = false
	run_resume.clear()
	_run_checkpoint.clear()
	run_pending_act2 = false
	save_error = ""
	# 5.93.1 (D15): nenhum residuo da run anterior em memoria.
	squad_hp = 120
	squad_max_hp = 120
	shards = 65
	run_ash_earned = 0
	run_gifts_earned = []
	run_event_seen.clear()
	run_floors_cleared = 0
	run_kills = 0
	room_seed = 0
	ui_lock = false
	_room_entry_city.clear()
	# Sem gravacao aqui: reset_campaign roda no primeiro boot e em save
	# corrompido. Gravar transformava "sem campanha" em "campanha nova" e
	# habilitava Continuar por cima de um arquivo quebrado. Quem cria campanha
	# de verdade (MainMenu._start_new_campaign) chama save_game() em seguida.


# 5.93.1 (D04/D05): Novo Jogo transacional. Se a gravacao falhar, a campanha
# anterior continua valendo em memoria e no disco; nada e anunciado como
# apagado sem ter sido gravado. Save de versao futura nunca e sobrescrito.
func start_new_campaign(with_prologue: bool = false) -> bool:
	if save_future_version:
		save_error = "Este progresso foi gravado por uma versão mais nova do jogo. Atualize o jogo; nada foi apagado."
		return false
	var had_save := has_save
	var snapshot := _serialize_campaign() if had_save else {}
	reset_campaign()
	if with_prologue:
		prologue_stage = "kitchen"
	if save_game(true):
		return true
	if had_save:
		_apply_save_dict(snapshot)
		has_save = true
	else:
		has_save = false
	return false


func in_unfinished_room() -> bool:
	return _in_room()


func get_building_level(b_id: String) -> int:
	return int(buildings.get(b_id, 0))


func get_building_upgrade_cost(b_id: String) -> int:
	var b: Dictionary = TownDB.BUILDINGS.get(b_id, {})
	if b.is_empty():
		return -1
	var lvl := get_building_level(b_id)
	var costs: Array = b.get("costs", [])
	if lvl >= int(b.get("max_level", 3)) or lvl >= costs.size():
		return -1
	return int(costs[lvl])


func upgrade_building(b_id: String, expected_level: int = -1) -> bool:
	# 5.93.1 (D07): disparo repetido do mesmo botao nao compra o nivel seguinte.
	if expected_level >= 0 and get_building_level(b_id) != expected_level:
		return false
	var cost := get_building_upgrade_cost(b_id)
	if cost < 0 or memory_ash < cost:
		return false
	var ash_before := memory_ash
	var lvl_before := get_building_level(b_id)
	var hope_before := beacon_hope
	memory_ash -= cost
	buildings[b_id] = lvl_before + 1
	if b_id == "beacon_tower":
		beacon_hope = mini(100, beacon_hope + 8)
	if not save_game():
		# D04: sem disco, sem sucesso — desfaz para nao cobrar duas vezes
		# nem anunciar construcao que some ao fechar.
		memory_ash = ash_before
		buildings[b_id] = lvl_before
		beacon_hope = hope_before
		return false
	return true


func get_potential_level(char_id: String) -> int:
	return int(potentials.get(char_id, 0))


func unlock_next_potential(char_id: String, expected_level: int = -1) -> bool:
	var ch := TownDB.get_character(char_id)
	var pots: Array = ch.get("potentials", [])
	var lvl := get_potential_level(char_id)
	if expected_level >= 0 and lvl != expected_level:
		return false
	if lvl >= pots.size():
		return false
	var cost := int(pots[lvl]["cost"])
	if memory_ash < cost:
		return false
	memory_ash -= cost
	potentials[char_id] = lvl + 1
	if not save_game():
		memory_ash += cost
		potentials[char_id] = lvl
		return false
	return true


func pair_key(a: String, b: String) -> String:
	return "%s_%s" % [a, b] if a < b else "%s_%s" % [b, a]


func get_pair_bond(a: String, b: String) -> int:
	return int(pair_bonds.get(pair_key(a, b), 0))


func add_pair_bond(a: String, b: String, delta: int) -> void:
	var k := pair_key(a, b)
	pair_bonds[k] = clampi(int(pair_bonds.get(k, 0)) + delta, -100, 100)


func get_affection(char_id: String) -> int:
	return int(relations.get(char_id, {}).get("affection", 0))


func get_rivalry(char_id: String) -> int:
	return int(relations.get(char_id, {}).get("rivalry", 0))


func modify_relation(char_id: String, aff_delta: int, riv_delta: int) -> bool:
	var before := relations.duplicate(true)
	_bump_relation(char_id, aff_delta, riv_delta)
	if not _commit_progress():
		# 5.93.1 (D04): falha de gravacao nao deixa relacao so em memoria.
		relations = before
		return false
	return true


# Mudanca de relacao sem gravar: o chamador decide quando o progresso vira
# disco (fim de expedicao, por exemplo, que precisa de uma unica transicao).
func _bump_relation(char_id: String, aff_delta: int, riv_delta: int) -> void:
	if not relations.has(char_id):
		relations[char_id] = {"affection": 0, "rivalry": 0}
	relations[char_id]["affection"] = clampi(int(relations[char_id]["affection"]) + aff_delta, 0, 100)
	relations[char_id]["rivalry"] = clampi(int(relations[char_id]["rivalry"]) + riv_delta, 0, 100)


func add_gift(gift_id: String, amount: int = 1) -> bool:
	_give_gift(gift_id, amount)
	return _commit_progress()


func _give_gift(gift_id: String, amount: int = 1) -> void:
	gifts[gift_id] = int(gifts.get(gift_id, 0)) + amount


# Gravacao de progresso comum (cidade, relacoes, presentes). Dentro de uma
# sala o disco fica no checkpoint de entrada: a recompensa so e creditada
# quando a sala conclui, junto com o avanco do mapa.
func _commit_progress() -> bool:
	if run_active and _in_room():
		# Dentro da sala o commit e o da conclusao da sala (checkpoint).
		return true
	return save_game()


func _in_room() -> bool:
	return run_active and current_node_id != "" and not last_room_cleared


func consume_gift(gift_id: String) -> bool:
	var cur := int(gifts.get(gift_id, 0))
	if cur <= 0:
		return false
	gifts[gift_id] = cur - 1
	if gifts[gift_id] <= 0:
		gifts.erase(gift_id)
	return true


func get_squad_synergy_summary(trio: Array = selected_squad) -> Dictionary:
	var total_bond := 0
	var pairs: Array = []
	var has_rivalry_pair := false
	var strong_bond_pair := ""
	var best_bond := -999
	for i in range(trio.size()):
		for j in range(i + 1, trio.size()):
			var a: String = String(trio[i])
			var b: String = String(trio[j])
			var val := get_pair_bond(a, b)
			total_bond += val
			pairs.append({"a": a, "b": b, "bond": val})
			if val <= -25:
				has_rivalry_pair = true
			if val > best_bond:
				best_bond = val
				strong_bond_pair = pair_key(a, b)

	var harmony := total_bond >= 20
	var tension := has_rivalry_pair or total_bond <= -20
	var dark_pact_chars: Array = []
	for cid in trio:
		if get_rivalry(String(cid)) >= 50:
			dark_pact_chars.append(String(cid))

	var synergy_card := ""
	if best_bond >= 35:
		if strong_bond_pair == "kaelen_rinne":
			synergy_card = "syn_ash_oath"
		elif strong_bond_pair == "sera_vex":
			synergy_card = "syn_double_eclipse"
		else:
			synergy_card = "syn_anchored_blade"

	return {
		"total_bond": total_bond,
		"harmony": harmony,
		"tension": tension,
		"pairs": pairs,
		"dark_pact_chars": dark_pact_chars,
		"synergy_card": synergy_card,
		"synergy_pair": strong_bond_pair if synergy_card != "" else "",
		"date_char": date_blessing_char if trio.has(date_blessing_char) else ""
	}


func calculate_expected_max_hp(trio: Array = selected_squad) -> int:
	var aff_sum := 0
	for cid in trio:
		aff_sum += get_affection(String(cid))
	return 110 + int(aff_sum / 6) + get_building_level("beacon_tower") * 14


func can_retry_sentinel() -> bool:
	return prologue_stage == SENTINEL_RETRY and not run_active and run_resume.is_empty() \
			and watch_order.is_empty() and runs_won == 0


func start_new_run() -> bool:
	if can_retry_sentinel():
		# O mesmo caminho serve para o resumo e para a expedição após a cidade.
		# Se a entrada falhar, mantenha a campanha entre incursões, sem inventar
		# uma sala no próximo salvamento de opções ou de formação.
		var city := _serialize_campaign().duplicate(true)
		city["save_seq"] = save_seq
		if _enter_sentinel():
			return true
		run_active = false
		_room_entry_city.clear()
		_apply_save_dict(city)
		return false
	if in_prologue_battle():
		return false
	_prepare_run()
	return save_game()


func enter_prologue_battle() -> bool:
	if run_active or prologue_stage not in ["kitchen", "shore", "street"]:
		return false
	return _enter_sentinel()


func _enter_sentinel() -> bool:
	# Gravar a entrada diretamente, sem um checkpoint intermediário no mapa.
	_prepare_run()
	prologue_stage = "sentinel"
	return enter_map_node(String(available_node_ids[available_node_ids.size() / 2]))


func first_visit_pending() -> bool:
	return prologue_stage in FIRST_VISIT


func first_visit_available() -> bool:
	if not first_visit_pending() or not run_active or current_act != 1 or not last_room_cleared:
		return false
	if prologue_stage == "passage":
		return lantern_stage == "lit" and watch_order in WATCH_ORDERS
	return current_floor == 1 and not run_pending_act2


func can_visit_forge() -> bool:
	# Ponto opcional para uma partida gravada entre Nina e a segunda sala na versão anterior.
	return prologue_stage == "recorded" and watch_order in WATCH_ORDERS and lantern_stage.is_empty() \
			and run_active and current_act == 1 and current_floor == 1 and last_room_cleared \
			and runs_completed == 0 and not run_pending_act2


func council_pending() -> bool:
	return council_stage in COUNCIL_STEPS and prologue_stage == "recorded" \
			and lantern_stage == "seen" and watch_order in WATCH_ORDERS


func can_visit_council() -> bool:
	# Campanhas da versão da Forja chegam aqui com a janela já registrada.
	return council_stage.is_empty() and prologue_stage == "recorded" and lantern_stage == "seen" \
			and watch_order in WATCH_ORDERS and run_active and current_act == 1 \
			and last_room_cleared and not run_pending_act2 and not current_node_id.is_empty()


func council_available() -> bool:
	return council_pending() and run_active and current_act == 1 and last_room_cleared \
			and not current_node_id.is_empty()


func _has_cistern_lead() -> bool:
	return council_stage == "done" and watch_plan in WATCH_PLANS and prologue_stage == "recorded" \
			and lantern_stage == "seen" and watch_order in WATCH_ORDERS


func cistern_pending() -> bool:
	return cistern_stage in CISTERN_STEPS and _has_cistern_lead()


func _interlude_room(room: Dictionary, floor_number: int, pending: bool, minimum: int) -> bool:
	return floor_number >= minimum and int(room.get("floor", 0)) == floor_number \
			and room.get("cleared", false) and (room.get("type", "") == "boss") == pending


func _interlude_stop(minimum: int) -> bool:
	return run_active and current_act == 1 and last_room_cleared and squad_hp > 0 \
			and _interlude_room(get_node_by_id(current_node_id), current_floor, run_pending_act2, minimum)


func _matches_interlude(resume: Dictionary, minimum: int) -> bool:
	if int(resume.get("act", 0)) != 1 or not resume.get("last_room_cleared", false) or int(resume.get("squad_hp", 0)) <= 0:
		return false
	for row in resume.get("map", []):
		for room in row:
			if room.id == resume.node:
				return _interlude_room(room, int(resume.floor), bool(resume.pending_act2), minimum)
	return false


func cistern_available() -> bool:
	return cistern_pending() and _interlude_stop(CISTERN_FLOOR)


func mark_cistern_entrance() -> void:
	# Tanto o término da sala quanto um conselho tardio gravam a entrada no mesmo checkpoint.
	if cistern_stage.is_empty() and _has_cistern_lead() and _interlude_stop(CISTERN_FLOOR):
		cistern_stage = "glass"


func witness_pending() -> bool:
	return witness_stage in WITNESS_STEPS and cistern_stage == "done" and _has_cistern_lead()


func witness_available() -> bool:
	return witness_pending() and _interlude_stop(WITNESS_FLOOR)


func mark_witness_entrance() -> void:
	if witness_stage.is_empty() and cistern_stage == "done" and _has_cistern_lead() and _interlude_stop(WITNESS_FLOOR):
		witness_stage = "table"
		witness_first = ""


func _has_tide_lead() -> bool:
	return witness_stage == "done" and cistern_stage == "done" and _has_cistern_lead()


func tide_pending() -> bool:
	return (tide_stage in TAVERN_STEPS or tide_stage in BEACH_STEPS) and _has_tide_lead()


func tide_available() -> bool:
	return tide_pending() and _interlude_stop(WITNESS_FLOOR) \
			and (tide_stage in TAVERN_STEPS or run_pending_act2)


func mark_tide_entrance() -> void:
	if not _has_tide_lead() or not _interlude_stop(WITNESS_FLOOR):
		return
	if tide_stage.is_empty():
		tide_stage = "arrival"
		tide_reply = ""
	elif tide_stage == "trail" and run_pending_act2:
		tide_stage = "sand"


func _read_tide(d: Dictionary) -> void:
	tide_stage = ""
	tide_reply = ""
	if not _has_tide_lead():
		return
	var at_stop := _matches_interlude(run_resume, WITNESS_FLOOR)
	var at_sea := at_stop and bool(run_resume.get("pending_act2", false))
	var step := String(d.get("tide_stage", ""))
	var reply := String(d.get("tide_reply", ""))
	# Nunca reabrir uma cena por cima de uma sala em andamento. Preservar escolhas entre ciclos.
	if step == "done" or step == "trail":
		tide_stage = "sand" if step == "trail" and at_sea else step
	elif not at_stop:
		return
	elif step in TAVERN_STEPS:
		tide_stage = step if step != "ring" or reply in TIDE_REPLIES else "name"
	elif step in BEACH_STEPS and reply in TIDE_REPLIES:
		tide_stage = step if at_sea else "trail"
	else:
		# Checkpoint da edição anterior que terminava no bilhete azul.
		tide_stage = "arrival"
	if reply in TIDE_REPLIES and tide_stage not in ["arrival", "thread", "name"]:
		tide_reply = reply


func in_lantern_battle() -> bool:
	return lantern_stage == "lit" and prologue_stage == "recorded" and watch_order in WATCH_ORDERS \
			and run_active and current_act == 1 and not last_room_cleared and not run_pending_act2 \
			and get_node_by_id(current_node_id).get("type", "") in ["combat", "elite", "boss"]


func _matches_passage(resume: Dictionary) -> bool:
	if lantern_stage != "lit" or int(resume.get("act", 0)) != 1 or not resume.get("last_room_cleared", false):
		return false
	for row in resume.get("map", []):
		for room in row:
			if room.id == resume.get("node", ""):
				return room.type in ["combat", "elite", "boss"] and room.cleared \
						and int(room.floor) == int(resume.floor) and (room.type == "boss") == bool(resume.get("pending_act2", false))
	return false


func in_prologue_battle() -> bool:
	return prologue_stage == "sentinel" and run_active and current_act == 1 \
		and current_floor == 1 and not last_room_cleared


func _prepare_run() -> void:
	run_active = true
	current_act = 1
	# QA: esquadrao forcado pela CLI, senao vale o que veio do save.
	if not cli_squad.is_empty():
		selected_squad = cli_squad.duplicate()
	# QA visual: abertura do primeiro combate com os efeitos do trio.
	if OS.get_cmdline_args().has("--trio-qa"):
		if cli_squad.is_empty():
			selected_squad = ["kaelen", "rinne", "vex"]
		date_blessing_char = "kaelen"
		add_pair_bond("kaelen", "rinne", 60)
	var syn := get_squad_synergy_summary()
	squad_max_hp = calculate_expected_max_hp()
	squad_hp = squad_max_hp

	stress.clear()
	breakdown.clear()
	breakdown_echoes.clear()
	for cid in selected_squad:
		stress[String(cid)] = 0
		breakdown[String(cid)] = false
		breakdown_echoes[String(cid)] = 0

	run_deck.clear()
	for cid in selected_squad:
		for card in CardDB.get_starter_deck_for(String(cid)):
			run_deck.append(card)
	if String(syn["synergy_card"]) != "":
		run_deck.append(CardDB.make_card(String(syn["synergy_card"])))

	# Bonus da Forja de Memorias: aprimora cartas aleatorias no inicio da run
	var forge_lvl := get_building_level("memory_forge")
	if forge_lvl > 0:
		var indices: Array = []
		for idx in range(run_deck.size()):
			indices.append(idx)
		indices.shuffle()
		for k in range(mini(forge_lvl, indices.size())):
			var pick_i: int = int(indices[k])
			run_deck[pick_i] = CardDB.upgrade_card(run_deck[pick_i])

	relics = []
	for rid in cli_relic.split(",", false):
		var r_cli := String(rid).strip_edges()
		if r_cli != "":
			add_relic(r_cli)
	shards = 65 + forge_lvl * 20
	run_ash_earned = 0
	run_gifts_earned = []
	run_event_seen.clear()
	run_floors_cleared = 0
	run_kills = 0
	run_resume.clear()
	run_pending_act2 = false
	map_floors = MapGenerator.generate_map()
	current_node_id = ""
	current_floor = 0
	last_room_cleared = false
	available_node_ids.clear()
	for node in map_floors[0]:
		available_node_ids.append(String(node["id"]))
	_capture_checkpoint()


func advance_to_act_2() -> bool:
	if current_act == 2:
		# Disparo duplo nao cura de novo nem regenera o mapa.
		return true
	current_act = 2
	run_pending_act2 = false
	heal_squad(int(round(float(squad_max_hp) * 0.35)))
	reduce_all_stress(30, true)
	if not relics.has("eclipse_crown"):
		add_relic("eclipse_crown")
	elif not relics.has("covenant_ring"):
		add_relic("covenant_ring")
	map_floors = MapGenerator.generate_map()
	current_node_id = ""
	current_floor = 0
	last_room_cleared = false
	available_node_ids.clear()
	for node in map_floors[0]:
		available_node_ids.append(String(node["id"]))
	_capture_checkpoint()
	return save_game()


# Debito atomico de Estilhacos (D07): saldo nunca fica negativo e o
# chamador so entrega o item se o debito acontecer.
func spend_shards(amount: int) -> bool:
	if amount < 0 or shards < amount:
		return false
	shards -= amount
	return true


func award_ash(amount: int) -> void:
	memory_ash += amount
	run_ash_earned += amount


func get_node_by_id(node_id: String) -> Dictionary:
	for row in map_floors:
		for n in row:
			if String(n["id"]) == node_id:
				return n
	return {}


func enter_map_node(node_id: String) -> bool:
	var n := get_node_by_id(node_id)
	if n.is_empty() or bool(n.get("cleared", false)):
		return false
	if current_node_id == node_id and not last_room_cleared:
		# Reentrada na mesma sala nao troca a semente nem o retrato.
		return true
	current_node_id = node_id
	current_floor = int(n["floor"])
	last_room_cleared = false
	room_seed = randi()
	# D03: retrato dos recursos persistentes na entrada da sala.
	_room_entry_city = {
		"memory_ash": memory_ash,
		"beacon_hope": beacon_hope,
		"gifts": gifts.duplicate(true),
		"relations": relations.duplicate(true),
		"pair_bonds": pair_bonds.duplicate(true),
		"run_ash_earned": run_ash_earned,
		"run_gifts_earned": run_gifts_earned.duplicate(),
	}
	# Estado antes da sala: uma queda no meio da luta volta para este ponto.
	return save_checkpoint()


func complete_current_node() -> bool:
	var n := get_node_by_id(current_node_id)
	if n.is_empty():
		return false
	if bool(n.get("cleared", false)):
		# 5.93: concluir o mesmo no duas vezes nao credita andar/recompensa 2x.
		return true
	n["cleared"] = true
	run_floors_cleared += 1
	last_room_cleared = true
	_room_entry_city.clear()
	available_node_ids.clear()
	for nxt in n["next"]:
		available_node_ids.append(String(nxt))
	if n.get("type", "") != "boss":
		mark_cistern_entrance()
		mark_witness_entrance()
		mark_tide_entrance()
	# Ganho da sala e avanco do mapa entram no mesmo commit.
	return save_checkpoint()


# 5.93.1 (D03): desfaz os ganhos persistentes da sala nao concluida
# (presente/Cinzas/Esperanca/relacoes), igual a fechar o jogo na sala.
# Sem isto, recuar na 1a sala repetia o ganho sem avancar o ciclo.
# Idempotente: o retrato e consumido na primeira chamada.
func abandon_unfinished_room() -> void:
	if not _in_room() or _room_entry_city.is_empty():
		return
	memory_ash = int(_room_entry_city.get("memory_ash", memory_ash))
	beacon_hope = int(_room_entry_city.get("beacon_hope", beacon_hope))
	gifts = (_room_entry_city.get("gifts", {}) as Dictionary).duplicate(true)
	relations = (_room_entry_city.get("relations", {}) as Dictionary).duplicate(true)
	pair_bonds = (_room_entry_city.get("pair_bonds", {}) as Dictionary).duplicate(true)
	run_ash_earned = int(_room_entry_city.get("run_ash_earned", run_ash_earned))
	run_gifts_earned = (_room_entry_city.get("run_gifts_earned", []) as Array).duplicate()
	_room_entry_city.clear()


func finish_run(won: bool, retreated: bool = false) -> bool:
	# Idempotente: clique duplo, sinal atrasado ou volta pelo Ato 1 nao podem
	# creditar ciclo, relacoes e presentes duas vezes.
	if not run_active:
		return true
	# D03: PV zerado dentro de evento nao vira recuo; e derrota.
	if retreated and not won and squad_hp <= 0:
		retreated = false
	# D03: recuar de sala nao concluida desfaz ganhos persistentes dela.
	if retreated and not won:
		abandon_unfinished_room()
	if prologue_stage == "sentinel":
		prologue_stage = SENTINEL_RETRY if not won and in_prologue_battle() else ""
	_room_entry_city.clear()
	run_active = false
	# Cancelar uma saída sem concluir sala não renova ações nem dá presentes.
	if retreated and not won and run_floors_cleared == 0:
		run_pending_act2 = false
		run_resume.clear()
		_run_checkpoint.clear()
		return save_game()
	runs_completed += 1
	if won:
		runs_won += 1
		beacon_hope = mini(100, beacon_hope + 18)
		for cid in selected_squad:
			_bump_relation(String(cid), 8, 0)
	else:
		beacon_hope = maxi(10, beacon_hope - 5)
		for cid in selected_squad:
			_bump_relation(String(cid), 3, 2)

	# Avancar ciclo na Town
	cycle += 1
	talked_this_cycle.clear()
	gifted_this_cycle.clear()
	pair_event_done_this_cycle = false
	dated_this_cycle = false
	date_blessing_char = ""
	current_cycle_pair_idx = (cycle - 1) % TownDB.PAIR_EVENTS.size()

	# Jardim do Veu gera presente gratis por ciclo se construido
	if get_building_level("veil_garden") > 0:
		var keys := TownDB.GIFTS.keys()
		_give_gift(String(keys[randi() % keys.size()]), 1)

	# Run encerrada: o checkpoint nao pode sobreviver ao retorno a cidade.
	run_pending_act2 = false
	run_resume.clear()
	_run_checkpoint.clear()
	# Uma unica transicao persistente: ciclo, relacoes, presente e fim da run
	# entram no mesmo arquivo, sem gravacoes parciais no meio. Se falhar, o
	# estado em memoria ja e o final e retry_save() grava sem creditar de
	# novo (run_active=false torna finish_run idempotente).
	return save_game()


func resolve_pair_choice(choice: Dictionary) -> bool:
	var ev := get_active_pair_event()
	if pair_event_done_this_cycle or not ev["choices"].has(choice):
		return false
	var a := String(ev["char_a"])
	var b := String(ev["char_b"])
	var rel_before := relations.duplicate(true)
	var bond_before := pair_bonds.duplicate(true)
	add_pair_bond(a, b, int(choice["bond_delta"]))
	_bump_relation(a, int(choice["aff_a"]), int(choice["riv_a"]))
	_bump_relation(b, int(choice["aff_b"]), int(choice["riv_b"]))
	pair_event_done_this_cycle = true
	if not save_game():
		relations = rel_before
		pair_bonds = bond_before
		pair_event_done_this_cycle = false
		return false
	return true


func get_active_pair_event() -> Dictionary:
	var idx := current_cycle_pair_idx % TownDB.PAIR_EVENTS.size()
	return TownDB.PAIR_EVENTS[idx]


func add_relic(relic_id: String) -> bool:
	if relics.has(relic_id):
		return false
	relics.append(relic_id)
	# Reliquias com efeito na aquisicao aplicam aqui, uma unica vez.
	if relic_id == "withered_heart":
		squad_max_hp += 6
		squad_hp += 6
	return true


# Cartas extras compradas no inicio de cada turno.
func turn_bonus_draw() -> int:
	return 1 if relics.has("mirror_shard") else 0


# Ampulheta Rachada: +1 compra apenas no Turno 1 de cada combate (5.93:
# a reliquia era vendida/sorteavel sem nenhum efeito implementado).
func first_turn_bonus_draw() -> int:
	return 1 if relics.has("cracked_hourglass") else 0


# Dano extra das cartas de Ataque que escala com o Estresse medio do esquadrao.
func stress_damage_bonus() -> int:
	if not relics.has("thorn_crown") or selected_squad.is_empty():
		return 0
	var total := 0
	for cid in selected_squad:
		total += int(stress.get(String(cid), 0))
	return mini(4, total / selected_squad.size() / 15)


# Dano extra da primeira carta de Ataque de cada turno.
func turn_strike_bonus() -> int:
	return 4 if relics.has("cracked_chalice") else 0


# Dano extra da primeira carta de Ataque de cada combate.
func first_strike_bonus() -> int:
	return 8 if relics.has("grave_lantern") else 0


# Dano extra por custo de carta (Dente de Vidro).
func card_cost_bonus(card_cost: int) -> int:
	return 4 if card_cost == 0 and relics.has("glass_tooth") else 0


# Cura ao vencer um combate; reliquias de cura somam.
func post_battle_heal() -> int:
	var total := 0
	if relics.has("lantern_shard"):
		total += 10
	if relics.has("salt_tears"):
		total += 8
	return total


# Escudo extra por turno que escala com o Estresse medio do esquadrao.
func stress_shield_bonus() -> int:
	if not relics.has("veil_mantle") or selected_squad.is_empty():
		return 0
	var total := 0
	for cid in selected_squad:
		total += int(stress.get(String(cid), 0))
	return mini(5, total / selected_squad.size() / 20)


# Escudo concedido no inicio de cada turno do jogador (reliquias somam).
func turn_start_shield() -> int:
	var total := 0
	if relics.has("ash_rosary"):
		total += 4
	if relics.has("salt_seal"):
		total += 3
	return total + stress_shield_bonus()


func heal_squad(amount: int) -> int:
	var before := squad_hp
	squad_hp = mini(squad_max_hp, squad_hp + amount)
	return squad_hp - before


func damage_squad(amount: int) -> void:
	squad_hp = maxi(0, squad_hp - amount)


func add_stress(char_id: String, delta: int) -> bool:
	if not stress.has(char_id):
		return false
	var actual := preview_stress_delta(char_id, delta)
	var cur := int(stress[char_id]) + actual
	stress[char_id] = clampi(cur, 0, 100)
	# 5.93: reduzir o Estresse para baixo de 40 encerra o Colapso tambem
	# por esta via (cartas da Rinne/sinergia), como ja fazia reduce_all_stress.
	if int(stress[char_id]) < 40 and bool(breakdown.get(char_id, false)):
		breakdown[char_id] = false
		breakdown_echoes[char_id] = 0
	if stress[char_id] >= 100 and not bool(breakdown.get(char_id, false)):
		breakdown[char_id] = true
		breakdown_echoes[char_id] = 2
		return true
	return false


# Quanto o Estresse realmente muda depois da mitigacao do Jardim do Veu e do
# Veu da Venda. A previa da carta e o floater usam este numero, nao o pedido.
func preview_stress_delta(char_id: String, delta: int) -> int:
	if not stress.has(char_id):
		return 0
	var actual := delta
	if actual > 0:
		var mult := 1.0 - float(get_building_level("veil_garden")) * 0.08
		if relics.has("velvet_blindfold"):
			mult *= 0.75
		actual = maxi(1, int(round(float(actual) * mult)))
	var before := int(stress[char_id])
	return clampi(before + actual, 0, 100) - before


func breakdown_echoes_remaining(char_id: String) -> int:
	if not bool(breakdown.get(char_id, false)):
		return 0
	return maxi(0, int(breakdown_echoes.get(char_id, 2)))


func reduce_all_stress(amount: int, clear_breakdown: bool = false) -> void:
	for cid in selected_squad:
		var k := String(cid)
		stress[k] = maxi(0, int(stress.get(k, 0)) - amount)
		if clear_breakdown or int(stress[k]) < 40:
			breakdown[k] = false
			breakdown_echoes[k] = 0


func is_in_breakdown(char_id: String) -> bool:
	return bool(breakdown.get(char_id, false))


func grant_random_gift() -> String:
	var keys := TownDB.GIFTS.keys()
	var gid: String = String(keys[randi() % keys.size()])
	add_gift(gid, 1)
	run_gifts_earned.append(gid)
	return gid


func date_bonus() -> int:
	# Taverna anuncia +3 no nivel 1; a formula real e 2 + nivel (3/4/5).
	# Uma fonte so evita a descricao fixa divergir do combate.
	return 2 + get_building_level("ash_tavern")


# Checkpoint entre salas: guarda a expedicao inteira no save. Se o processo
# fechar dentro de uma sala, a retomada cai no inicio dela com o estado que
# existia antes do combate/evento/loja.
func save_checkpoint() -> bool:
	if not run_active:
		return false
	_capture_checkpoint()
	return save_game()


# Nova tentativa segura apos falha de gravacao: grava o estado atual sem
# reaplicar recompensas (as transicoes sao idempotentes).
func retry_save() -> bool:
	return save_game()


func _capture_checkpoint() -> void:
	_run_checkpoint = _serialize_run().duplicate(true) if run_active else {}


# Retrato que vai para o disco como bloco "run". Fora da sala e o checkpoint
# pendente; dentro dela e o retrato da entrada, nunca o estado parcial.
func _persisted_run() -> Dictionary:
	if run_active:
		if _in_room() and not _run_checkpoint.is_empty():
			return _run_checkpoint
		return _serialize_run()
	return run_resume


func _serialize_run() -> Dictionary:
	return {
		"act": current_act,
		"node": current_node_id,
		"floor": current_floor,
		"last_room_cleared": last_room_cleared,
		"room_seed": room_seed,
		"map": map_floors,
		"available": available_node_ids,
		"deck": run_deck,
		"relics": relics,
		"shards": shards,
		"squad_hp": squad_hp,
		"squad_max_hp": squad_max_hp,
		"stress": stress,
		"breakdown": breakdown,
		"breakdown_echoes": breakdown_echoes,
		"ash_earned": run_ash_earned,
		"gifts_earned": run_gifts_earned,
		"event_seen": run_event_seen,
		"floors_cleared": run_floors_cleared,
		"kills": run_kills,
		"pending_act2": run_pending_act2
	}


func has_resume() -> bool:
	return not run_resume.is_empty()


func resume_run() -> bool:
	if run_resume.is_empty():
		return false
	# Nada e aplicado antes da validacao inteira: restauracao parcial nao pode
	# passar por sucesso nem apagar o checkpoint que ainda esta no disco.
	var pending := _normalize_run_dict(run_resume)
	if pending.is_empty():
		save_issue = "O checkpoint da expedição estava incompleto. Ele foi preservado no disco; a cidade continua disponível."
		return false
	_apply_run_dict(pending)
	run_active = true
	run_pending_act2 = bool(pending.get("pending_act2", false))
	_run_checkpoint = pending.duplicate(true)
	run_resume.clear()
	return true


func _apply_run_dict(r: Dictionary) -> void:
	current_act = clampi(_int_of(r.get("act", 1), 1), 1, 2)
	current_node_id = String(r.get("node", ""))
	current_floor = maxi(0, _int_of(r.get("floor", 0), 0))
	last_room_cleared = bool(r.get("last_room_cleared", false))
	room_seed = maxi(0, _int_of(r.get("room_seed", 0), 0))
	map_floors = r.get("map", [])
	available_node_ids = []
	for nid in (r.get("available", []) if typeof(r.get("available")) == TYPE_ARRAY else []):
		available_node_ids.append(String(nid))
	run_deck = []
	for c in (r.get("deck", []) if typeof(r.get("deck")) == TYPE_ARRAY else []):
		if typeof(c) == TYPE_DICTIONARY:
			run_deck.append(c)
	relics = []
	for rid in (r.get("relics", []) if typeof(r.get("relics")) == TYPE_ARRAY else []):
		relics.append(String(rid))
	shards = maxi(0, _int_of(r.get("shards", 65), 65))
	squad_max_hp = maxi(1, _int_of(r.get("squad_max_hp", squad_max_hp), squad_max_hp))
	squad_hp = clampi(_int_of(r.get("squad_hp", squad_max_hp), squad_max_hp), 0, squad_max_hp)
	var st := _dict_of(r.get("stress", {}))
	stress = {}
	breakdown = {}
	breakdown_echoes = {}
	for cid in selected_squad:
		var k := String(cid)
		stress[k] = clampi(_int_of(st.get(k, 0), 0), 0, 100)
		breakdown[k] = bool(_dict_of(r.get("breakdown", {})).get(k, false))
		breakdown_echoes[k] = clampi(_int_of(_dict_of(r.get("breakdown_echoes", {})).get(k, 0), 0), 0, 2)
	run_ash_earned = maxi(0, _int_of(r.get("ash_earned", 0), 0))
	run_gifts_earned = []
	for gid in (r.get("gifts_earned", []) if typeof(r.get("gifts_earned")) == TYPE_ARRAY else []):
		run_gifts_earned.append(String(gid))
	# EventView usa indices inteiros: normalizar aqui evita o construtor
	# String(int), que falhava e deixava salas/mortes/ato sem restaurar.
	run_event_seen = []
	for eid in (r.get("event_seen", []) if typeof(r.get("event_seen")) == TYPE_ARRAY else []):
		var idx := _int_of(eid, -1)
		if idx >= 0 and not run_event_seen.has(idx):
			run_event_seen.append(idx)
	run_floors_cleared = maxi(0, _int_of(r.get("floors_cleared", 0), 0))
	run_kills = maxi(0, _int_of(r.get("kills", 0), 0))
	run_pending_act2 = bool(r.get("pending_act2", false))


func _map_has_node(map: Array, node_id: String) -> bool:
	for row in map:
		for n in row:
			if String((n as Dictionary).get("id", "")) == node_id:
				return true
	return false


# Valida e normaliza o bloco de expedicao vindo do disco. Devolve {} quando
# o checkpoint nao pode ser restaurado por inteiro.
func _normalize_run_dict(r: Dictionary) -> Dictionary:
	if r.is_empty() or typeof(r.get("map")) != TYPE_ARRAY:
		return {}
	if typeof(r.get("deck")) != TYPE_ARRAY or (r["deck"] as Array).is_empty():
		return {}
	# 5.93.1 (D06): mapa estruturalmente integro ou checkpoint descartado
	# com aviso (cidade preservada) — nunca mapa sem saida nem sala vazia.
	var raw_map: Array = r["map"]
	if raw_map.size() != MapGenerator.TOTAL_FLOORS:
		return {}
	var map: Array = []
	var ids_vistos: Array = []
	for fi in range(raw_map.size()):
		var row: Variant = raw_map[fi]
		if typeof(row) != TYPE_ARRAY or (row as Array).is_empty() or (row as Array).size() > 4:
			return {}
		var linha: Array = []
		for node in row:
			if typeof(node) != TYPE_DICTIONARY:
				return {}
			var n: Dictionary = node
			var nid := String(n.get("id", ""))
			var ntype := String(n.get("type", ""))
			if nid == "" or ids_vistos.has(nid) or not _ROOM_TYPES.has(ntype) \
					or typeof(n.get("next", [])) != TYPE_ARRAY:
				return {}
			ids_vistos.append(nid)
			var next: Array = []
			for nx in n.get("next", []):
				next.append(String(nx))
			# 5.93 (D01): preservar x/col; sem x o MapView quebrava ao
			# retomar uma expedicao do disco e voltar ao mapa.
			var nx_pos: Variant = n.get("x", null)
			var x_pos: float = clampf(float(nx_pos), 0.0, 1.0) if typeof(nx_pos) in [TYPE_INT, TYPE_FLOAT] \
				else float(linha.size() + 1) / float((row as Array).size() + 1)
			linha.append({
				"id": nid,
				"floor": fi + 1,
				"col": _int_of(n.get("col", linha.size()), linha.size()),
				"x": x_pos,
				"type": ntype,
				"next": next,
				"cleared": bool(n.get("cleared", false))
			})
		map.append(linha)
	# Chefe unico no ultimo andar; arestas so para o andar seguinte.
	var last_row: Array = map[map.size() - 1]
	if last_row.size() != 1 or String(last_row[0]["type"]) != "boss":
		return {}
	for fi2 in range(map.size()):
		var next_ids: Array = []
		if fi2 + 1 < map.size():
			for nn in map[fi2 + 1]:
				next_ids.append(String(nn["id"]))
		for n2 in map[fi2]:
			var nxt2: Array = n2["next"]
			if fi2 == map.size() - 1:
				if not nxt2.is_empty():
					return {}
			elif nxt2.is_empty():
				return {}
			for t in nxt2:
				if not next_ids.has(String(t)):
					return {}
	var deck: Array = []
	for c in r["deck"]:
		if typeof(c) != TYPE_DICTIONARY:
			return {}
		var card: Dictionary = c
		var card_id := String(card.get("id", ""))
		var owner := String(card.get("owner", ""))
		if not CardDB.CARDS.has(card_id) or String(card.get("name", "")) == "" \
				or not (_CHAR_IDS.has(owner) or owner == "neutral") \
				or not _has_int(card.get("cost")) or _int_of(card.get("cost"), -1) < 0:
			return {}
		for campo_num in ["damage", "shield", "draw", "energy", "stress", "stress_all",
				"vulnerable", "corrosion", "hits"]:
			if card.has(campo_num) and not _has_int(card.get(campo_num)):
				return {}
		deck.append(card)
	var act := _int_of(r.get("act", 1), 1)
	if act < 1 or act > 2:
		return {}
	var node_id := String(r.get("node", ""))
	if node_id != "" and not _map_has_node(map, node_id):
		return {}
	var last_cleared := bool(r.get("last_room_cleared", false))
	if last_cleared and node_id != "":
		var atual: Dictionary = {}
		for row3 in map:
			for n3 in row3:
				if String(n3["id"]) == node_id:
					atual = n3
		if atual.is_empty() or not bool(atual.get("cleared", false)):
			return {}
	var pending := bool(r.get("pending_act2", false))
	if pending and (act != 1 or not bool(last_row[0]["cleared"])):
		return {}
	var available: Array = []
	for nid2 in (r.get("available", []) if typeof(r.get("available")) == TYPE_ARRAY else []):
		var s2 := String(nid2)
		if s2 != "" and _map_has_node(map, s2) and not available.has(s2):
			available.append(s2)
	# No mapa (fora de sala, sem Ato 2 pendente) sempre ha caminho.
	if not pending and (node_id == "" or last_cleared) and available.is_empty():
		return {}
	var out := r.duplicate(true)
	out["act"] = act
	out["map"] = map
	out["deck"] = deck
	out["node"] = node_id
	out["floor"] = maxi(0, _int_of(r.get("floor", 0), 0))
	out["available"] = available
	out["room_seed"] = maxi(0, _int_of(r.get("room_seed", 0), 0))
	out["last_room_cleared"] = last_cleared
	out["shards"] = maxi(0, _int_of(r.get("shards", 65), 65))
	out["squad_max_hp"] = maxi(1, _int_of(r.get("squad_max_hp", 120), 120))
	out["squad_hp"] = clampi(_int_of(r.get("squad_hp", out["squad_max_hp"]), out["squad_max_hp"]), 0, out["squad_max_hp"])
	out["ash_earned"] = maxi(0, _int_of(r.get("ash_earned", 0), 0))
	out["floors_cleared"] = maxi(0, _int_of(r.get("floors_cleared", 0), 0))
	out["kills"] = maxi(0, _int_of(r.get("kills", 0), 0))
	out["pending_act2"] = pending
	var seen: Array = []
	for eid in (r.get("event_seen", []) if typeof(r.get("event_seen")) == TYPE_ARRAY else []):
		var idx := _int_of(eid, -1)
		if idx >= 0 and idx <= 12 and not seen.has(idx):
			seen.append(idx)
	out["event_seen"] = seen
	var st := _dict_of(r.get("stress", {}))
	var bs := _dict_of(r.get("breakdown", {}))
	var be := _dict_of(r.get("breakdown_echoes", {}))
	var stress_out := {}
	var breakdown_out := {}
	var echoes_out := {}
	for cid in selected_squad:
		var k := String(cid)
		stress_out[k] = clampi(_int_of(st.get(k, 0), 0), 0, 100)
		breakdown_out[k] = bool(bs.get(k, false))
		echoes_out[k] = clampi(_int_of(be.get(k, 0), 0), 0, 2)
	out["stress"] = stress_out
	out["breakdown"] = breakdown_out
	out["breakdown_echoes"] = echoes_out
	var gifts_out: Array = []
	for gid in (r.get("gifts_earned", []) if typeof(r.get("gifts_earned")) == TYPE_ARRAY else []):
		if TownDB.GIFTS.has(String(gid)):
			gifts_out.append(String(gid))
	out["gifts_earned"] = gifts_out
	var relics_out: Array = []
	for rid2 in (r.get("relics", []) if typeof(r.get("relics")) == TYPE_ARRAY else []):
		var s3 := String(rid2)
		if TownDB.RELICS.has(s3) and not relics_out.has(s3):
			relics_out.append(s3)
	out["relics"] = relics_out
	return out


func _serialize_campaign() -> Dictionary:
	return {
		"version": SAVE_VERSION,
		"prologue_stage": prologue_stage,
		"watch_order": watch_order,
		"lantern_stage": lantern_stage,
		"lantern_reply": lantern_reply,
		"council_stage": council_stage,
		"watch_plan": watch_plan,
		"cistern_stage": cistern_stage,
		"witness_stage": witness_stage,
		"witness_first": witness_first,
		"tide_stage": tide_stage,
		"tide_reply": tide_reply,
		"campaign_id": campaign_id,
		"save_seq": save_seq + 1,
		"cycle": cycle,
		"runs_completed": runs_completed,
		"runs_won": runs_won,
		"beacon_hope": beacon_hope,
		"memory_ash": memory_ash,
		"buildings": buildings,
		"potentials": potentials,
		"relations": relations,
		"pair_bonds": pair_bonds,
		"gifts": gifts,
		"talked_this_cycle": talked_this_cycle,
		"gifted_this_cycle": gifted_this_cycle,
		"pair_event_done_this_cycle": pair_event_done_this_cycle,
		"dated_this_cycle": dated_this_cycle,
		"date_blessing_char": date_blessing_char,
		"current_cycle_pair_idx": current_cycle_pair_idx,
		"selected_squad": selected_squad,
		"battle_speed": battle_speed,
		"master_volume": master_volume,
		"reduced_motion": reduced_motion,
		"city_quality": city_quality,
		"run": _persisted_run()
	}


func save_game(replace_campaign: bool = false) -> bool:
	if campaign_id == "":
		campaign_id = _new_campaign_id()
	var data := _serialize_campaign()
	if _write_save(data, replace_campaign):
		save_seq += 1
		_write_campaign_marker()
		return true
	return false


func _campaign_marker_path() -> String:
	return save_path + ".campaign"


# Marcador da campanha vigente: impede backup de campanha apagada de ser
# restaurado mesmo se o processo cair entre promover o Novo Jogo e trocar
# o backup.
func _write_campaign_marker() -> void:
	var f := FileAccess.open(_campaign_marker_path(), FileAccess.WRITE)
	if f == null:
		return
	f.store_string(campaign_id)
	f.flush()
	f.close()


func _read_campaign_marker() -> String:
	if not FileAccess.file_exists(_campaign_marker_path()):
		return ""
	var f := FileAccess.open(_campaign_marker_path(), FileAccess.READ)
	if f == null:
		return ""
	var txt := f.get_as_text().strip_edges()
	f.close()
	return txt


func _backup_path() -> String:
	return save_path + ".bak"


func _temp_path() -> String:
	return save_path + ".tmp"


# Gravacao em tres passos: temporario, releitura do temporario, copia do save
# valido para .bak e promocao. Copiar (nao mover) o principal mantem uma copia
# boa no lugar mesmo se a promocao do temporario falhar.
func _write_save(data: Dictionary, replace_campaign: bool = false) -> bool:
	# QA 5.93.1: falha simulada consumida uma vez (perfil isolado).
	var fail_mode := debug_fail_save_mode
	debug_fail_save_mode = ""
	var tmp := FileAccess.open(_temp_path(), FileAccess.WRITE) if fail_mode != "tmp" else null
	if tmp == null:
		_fail_save("não foi possível abrir o arquivo temporário")
		return false
	tmp.store_string(JSON.stringify(data, "  "))
	tmp.flush()
	tmp.close()
	if fail_mode == "validate":
		var f := FileAccess.open(_temp_path(), FileAccess.WRITE)
		if f != null:
			f.store_string("{corrompido")
			f.close()
	if not bool(_read_save_dict(_temp_path()).get("ok", false)):
		push_warning("save: temporario invalido, save anterior preservado")
		DirAccess.remove_absolute(_temp_path())
		_fail_save("os dados gerados não passaram na releitura")
		return false
	if replace_campaign:
		# D05: o backup da campanha apagada sai do caminho ANTES de promover
		# a nova (preservado com outro nome, nunca restaurado pela carga).
		if FileAccess.file_exists(_backup_path()):
			_quarantine_invalid(_backup_path(), ".prev-campaign-")
	elif FileAccess.file_exists(save_path) and bool(_read_save_dict(save_path).get("ok", false)):
		# So rotaciona se o principal atual for valido: um principal corrompido
		# nunca pode substituir o backup que ainda serve. Falha de rotacao
		# aborta a gravacao: nada e ignorado e o estado anterior fica intacto.
		var rotated := fail_mode != "backup" and _atomic_copy(save_path, _backup_path())
		if not rotated:
			DirAccess.remove_absolute(_temp_path())
			_fail_save("não foi possível atualizar o backup de segurança")
			return false
	if fail_mode == "promote" or not _move_file(_temp_path(), save_path):
		push_warning("save: falha ao promover o temporario")
		_fail_save("não foi possível concluir a gravação")
		return false
	has_save = true
	save_error = ""
	if replace_campaign:
		# Backup passa a ser da campanha nova. Se esta copia falhar, o
		# principal novo ja e valido e nao ha backup antigo para ressuscitar;
		# o aviso fica visivel em vez de silencioso.
		if not _atomic_copy(save_path, _backup_path()):
			save_error = "A nova jornada foi gravada, mas o backup de segurança não pôde ser atualizado."
			push_error("save: backup da campanha nova nao gravado")
	return true


func _fail_save(reason: String) -> void:
	save_error = "Falha ao gravar o progresso: %s. O progresso anterior foi preservado." % reason
	push_error("save: " + reason)


func _atomic_copy(from_path: String, to_path: String) -> bool:
	var stage := to_path + ".tmp"
	if not _copy_file(from_path, stage):
		return false
	if not bool(_read_save_dict(stage).get("ok", false)):
		DirAccess.remove_absolute(stage)
		return false
	return _move_file(stage, to_path)


func _copy_file(from_path: String, to_path: String) -> bool:
	var src := FileAccess.open(from_path, FileAccess.READ)
	if src == null:
		return false
	var dados := src.get_buffer(src.get_length())
	src.close()
	var dst := FileAccess.open(to_path, FileAccess.WRITE)
	if dst == null:
		return false
	dst.store_buffer(dados)
	dst.flush()
	dst.close()
	return true


# Movimentacao com plano B: DirAccess.rename nao atravessa volumes e falha se o
# destino existir. Sem o plano B, o save ficava no temporario e sumia.
func _move_file(from_path: String, to_path: String) -> bool:
	if DirAccess.rename_absolute(from_path, to_path) == OK:
		return true
	var src := FileAccess.open(from_path, FileAccess.READ)
	if src == null:
		return false
	var dados := src.get_buffer(src.get_length())
	src.close()
	var dst := FileAccess.open(to_path, FileAccess.WRITE)
	if dst == null:
		return false
	dst.store_buffer(dados)
	dst.flush()
	dst.close()
	DirAccess.remove_absolute(from_path)
	return true


# Leitura com veredito: ausente, ilegivel, json invalido, estrutura invalida.
# Objeto vazio ou com tipos/IDs errados nao passa por campanha valida.
func _read_save_dict(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {"ok": false, "reason": "ausente"}
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return {"ok": false, "reason": "sem leitura"}
	var texto := f.get_as_text()
	f.close()
	var parser := JSON.new()
	if parser.parse(texto) != OK or typeof(parser.data) != TYPE_DICTIONARY:
		return {"ok": false, "reason": "ilegível"}
	var d: Dictionary = parser.data
	var versao := _int_of(d.get("version", 1), -1)
	if versao > SAVE_VERSION:
		return {"ok": false, "future": true, "reason": "de uma versão mais nova do jogo (%d)" % versao}
	if versao < 1:
		return {"ok": false, "reason": "de uma versão desconhecida (%d)" % versao}
	var motivo := _validate_save_dict(d)
	if motivo != "":
		return {"ok": false, "reason": motivo}
	return {"ok": true, "data": d}


# Estrutura minima de uma campanha. Campos de cidade tem de existir com o tipo
# certo; o bloco de expedicao, se presente, precisa ser restaurável.
const _CHAR_IDS := ["kaelen", "sera", "rinne", "vex"]
const _PAIR_KEYS := ["kaelen_sera", "kaelen_rinne", "kaelen_vex", "rinne_sera", "rinne_vex", "sera_vex"]
const _ROOM_TYPES := ["combat", "elite", "event", "campfire", "shop", "boss"]


func _validate_save_dict(d: Dictionary) -> String:
	if not d.has("cycle") or _int_of(d.get("cycle"), -1) < 1:
		return "com o ciclo inválido"
	if d.has("campaign_id") and typeof(d.get("campaign_id")) != TYPE_STRING:
		return "com a identificação da campanha inválida"
	if d.has("save_seq") and _int_of(d.get("save_seq"), -1) < 0:
		return "com a sequência de gravação inválida"
	for campo in ["runs_completed", "runs_won", "memory_ash"]:
		if d.has(campo) and (not _has_int(d.get(campo)) or _int_of(d.get(campo), -1) < 0):
			return "com contadores inválidos"
	if _int_of(d.get("runs_won", 0), 0) > _int_of(d.get("runs_completed", 0), 0):
		return "com vitórias maiores que as incursões"
	var rel: Variant = d.get("relations")
	if typeof(rel) != TYPE_DICTIONARY or (rel as Dictionary).is_empty():
		return "sem os vínculos"
	for cid in _CHAR_IDS:
		var par: Variant = (rel as Dictionary).get(cid)
		if typeof(par) != TYPE_DICTIONARY:
			return "com os vínculos de %s inválidos" % cid
		if not _has_int((par as Dictionary).get("affection")) or not _has_int((par as Dictionary).get("rivalry")):
			return "com os vínculos de %s sem números" % cid
	if d.has("buildings"):
		if typeof(d.get("buildings")) != TYPE_DICTIONARY:
			return "com as construções inválidas"
		for k in (d["buildings"] as Dictionary).keys():
			if not TownDB.BUILDINGS.has(String(k)) \
					or _int_of(d["buildings"][k], -1) < 0 or _int_of(d["buildings"][k], 99) > 3:
				return "com as construções inválidas"
	if d.has("potentials"):
		if typeof(d.get("potentials")) != TYPE_DICTIONARY:
			return "com os potenciais inválidos"
		for k in (d["potentials"] as Dictionary).keys():
			if not _CHAR_IDS.has(String(k)) \
					or _int_of(d["potentials"][k], -1) < 0 or _int_of(d["potentials"][k], 99) > 3:
				return "com os potenciais inválidos"
	if d.has("gifts"):
		if typeof(d.get("gifts")) != TYPE_DICTIONARY:
			return "com os presentes inválidos"
		for k in (d["gifts"] as Dictionary).keys():
			if not TownDB.GIFTS.has(String(k)) or _int_of(d["gifts"][k], 0) <= 0:
				return "com os presentes inválidos"
	if d.has("pair_bonds"):
		if typeof(d.get("pair_bonds")) != TYPE_DICTIONARY:
			return "com os vínculos entre pares inválidos"
		for k in (d["pair_bonds"] as Dictionary).keys():
			if not _PAIR_KEYS.has(String(k)) or not _has_int(d["pair_bonds"][k]):
				return "com os vínculos entre pares inválidos"
	for campo in ["talked_this_cycle", "gifted_this_cycle"]:
		if d.has(campo):
			if typeof(d.get(campo)) != TYPE_DICTIONARY:
				return "com as ações do ciclo inválidas"
			for k in (d[campo] as Dictionary).keys():
				if not _CHAR_IDS.has(String(k)):
					return "com as ações do ciclo inválidas"
	var abencoa := String(d.get("date_blessing_char", ""))
	if abencoa != "" and not _CHAR_IDS.has(abencoa):
		return "com a bênção do encontro inválida"
	if d.has("selected_squad"):
		if typeof(d.get("selected_squad")) != TYPE_ARRAY:
			return "com o esquadrão selecionado inválido"
		var squad: Array = d["selected_squad"]
		if squad.size() != 3:
			return "com o esquadrão selecionado inválido"
		var vistos: Array = []
		for cid2 in squad:
			var s2 := String(cid2)
			if not _CHAR_IDS.has(s2) or vistos.has(s2):
				return "com o esquadrão selecionado inválido"
			vistos.append(s2)
	if d.has("run"):
		if typeof(d.get("run")) != TYPE_DICTIONARY:
			return "com a expedição inválida"
		var r: Dictionary = d.get("run")
		if not r.is_empty():
			# A validacao do run depende do trio, que ainda vai ser normalizado;
			# aqui basta a forma. O conteudo e normalizado em _apply_save_dict.
			if typeof(r.get("map")) != TYPE_ARRAY or (r.get("map") as Array).is_empty():
				return "com o mapa da expedição inválido"
			if typeof(r.get("deck")) != TYPE_ARRAY or (r.get("deck") as Array).is_empty():
				return "com o baralho da expedição inválido"
			if typeof(r.get("node", "")) != TYPE_STRING:
				return "com o nó da expedição inválido"
	return ""


func _has_int(v: Variant) -> bool:
	return typeof(v) == TYPE_INT or typeof(v) == TYPE_FLOAT \
		or (typeof(v) == TYPE_STRING and String(v).is_valid_int())


# Arquivo invalido nunca e apagado: vira save.corrupt-<data>.json para o
# jogador (ou o suporte) conseguir recuperar o que havia dentro.
func _quarantine_invalid(path: String, infix: String = ".corrupt-") -> void:
	if not FileAccess.file_exists(path):
		return
	var stamp := Time.get_datetime_string_from_system().replace(":", "-")
	var destino := path + infix + stamp
	var extra := 0
	while FileAccess.file_exists(destino):
		extra += 1
		destino = path + infix + stamp + "-" + str(extra)
	if not _move_file(path, destino):
		push_warning("save: nao foi possivel isolar o arquivo invalido")


# Restaura o principal a partir de uma copia validada, sem tocar na origem.
func _restore_main_from(src: String) -> bool:
	if not bool(_read_save_dict(src).get("ok", false)):
		return false
	var stage := save_path + ".restore.tmp"
	if not _copy_file(src, stage):
		return false
	if not bool(_read_save_dict(stage).get("ok", false)) or not _move_file(stage, save_path):
		DirAccess.remove_absolute(stage)
		return false
	return true


func load_save() -> bool:
	save_issue = ""
	save_future_version = false
	var main_exists := FileAccess.file_exists(save_path)
	var main := _read_save_dict(save_path)
	if bool(main.get("ok", false)):
		return _accept_loaded(main["data"], false)
	if bool(main.get("future", false)):
		# Build antiga nao isola, nao restaura backup por cima e nao apaga
		# progresso de build nova.
		save_future_version = true
		save_issue = "Este progresso foi gravado por uma versão mais nova do jogo. Atualize o jogo para continuar; nada foi apagado."
		return false

	# Principal invalido ou ausente: o backup ainda pode servir, desde que
	# seja da campanha vigente (D05). Preserva o arquivo ruim antes de
	# qualquer coisa e devolve o principal ao disco.
	if main_exists:
		_quarantine_invalid(save_path)
	var marker := _read_campaign_marker()
	var bak := _read_save_dict(_backup_path())
	if bool(bak.get("ok", false)) and not _campaign_mismatch(bak["data"], marker):
		_restore_main_from(_backup_path())
		save_issue = "O save principal estava %s. A última versão boa foi recuperada do backup." % String(main.get("reason", "inválido"))
		return _accept_loaded(bak["data"], true)
	# Sem backup, um temporario completo pode ser o unico sobrevivente de uma
	# gravacao interrompida entre a validacao e a promocao.
	var tmp := _read_save_dict(_temp_path())
	if bool(tmp.get("ok", false)) and not _campaign_mismatch(tmp["data"], marker):
		_move_file(_temp_path(), save_path)
		save_issue = "Uma gravação interrompida foi recuperada. O save principal foi restaurado."
		return _accept_loaded(tmp["data"], true)
	if main_exists:
		save_issue = "O save estava corrompido e foi preservado no disco. Comece uma nova jornada."
	return false


# Backup/temporario de outra campanha (Novo Jogo ja confirmado) nunca volta.
func _campaign_mismatch(d: Dictionary, marker: String) -> bool:
	if marker == "":
		return false
	var cid := String(d.get("campaign_id", ""))
	return cid != "" and cid != marker


func _accept_loaded(d: Dictionary, _recovered: bool) -> bool:
	var run_src := _dict_of(d.get("run", {}))
	_apply_save_dict(d)
	has_save = true
	_apply_audio_settings()
	# Campanha valida com checkpoint incompleto: a cidade abre e o checkpoint
	# e descartado com aviso, preservando uma copia do arquivo original.
	if not run_src.is_empty() and run_resume.is_empty():
		var stamp := Time.get_datetime_string_from_system().replace(":", "-")
		var destino := save_path + ".corrupt-run-" + stamp
		var extra := 0
		while FileAccess.file_exists(destino):
			extra += 1
			destino = save_path + ".corrupt-run-" + stamp + "-" + str(extra)
		_copy_file(save_path, destino)
		save_issue = "A expedição salva estava incompleta e foi descartada. A cidade foi preservada."
		# Regrava sem o bloco quebrado para nao repetir aviso/copia a cada boot.
		save_game()
	return true



func _int_of(v: Variant, fallback: int) -> int:
	if typeof(v) == TYPE_INT or typeof(v) == TYPE_FLOAT:
		return int(v)
	if typeof(v) == TYPE_STRING and String(v).is_valid_int():
		return int(v)
	return fallback


func _dict_of(v: Variant) -> Dictionary:
	return v if typeof(v) == TYPE_DICTIONARY else {}


# Normaliza o que veio do disco: tipo, faixa e IDs validos. Save de versao 2
# continua valendo, e save sem "version" e tratado como 1.
func _apply_save_dict(d: Dictionary) -> void:
	prologue_stage = String(d.get("prologue_stage", ""))
	watch_order = String(d.get("watch_order", ""))
	if watch_order not in WATCH_ORDERS:
		watch_order = ""
	lantern_stage = String(d.get("lantern_stage", ""))
	if watch_order.is_empty() or lantern_stage not in ["lit", "seen"] or prologue_stage not in ["recorded", "passage"]:
		lantern_stage = ""
	campaign_id = String(d.get("campaign_id", ""))
	if campaign_id == "":
		campaign_id = _new_campaign_id()
	save_seq = maxi(0, _int_of(d.get("save_seq", 0), 0))
	cycle = maxi(1, _int_of(d.get("cycle", 1), 1))
	runs_completed = maxi(0, _int_of(d.get("runs_completed", 0), 0))
	runs_won = maxi(0, _int_of(d.get("runs_won", 0), 0))
	beacon_hope = clampi(_int_of(d.get("beacon_hope", 45), 45), 10, 100)
	memory_ash = maxi(0, _int_of(d.get("memory_ash", 45), 45))

	var b_src := _dict_of(d.get("buildings", {}))
	buildings = {}
	for k in ["beacon_tower", "ash_tavern", "memory_forge", "veil_garden"]:
		var padrao := 1 if k == "ash_tavern" else 0
		buildings[k] = clampi(_int_of(b_src.get(k, padrao), padrao), 0, 3)

	var p_src := _dict_of(d.get("potentials", {}))
	potentials = {}
	for k in ["kaelen", "sera", "rinne", "vex"]:
		potentials[k] = clampi(_int_of(p_src.get(k, 0), 0), 0, 3)

	var r_src := _dict_of(d.get("relations", {}))
	relations = {}
	for k in ["kaelen", "sera", "rinne", "vex"]:
		var par := _dict_of(r_src.get(k, {}))
		relations[k] = {
			"affection": clampi(_int_of(par.get("affection", 0), 0), 0, 100),
			"rivalry": clampi(_int_of(par.get("rivalry", 0), 0), 0, 100)
		}

	var bond_src := _dict_of(d.get("pair_bonds", {}))
	pair_bonds = {}
	for k in bond_src.keys():
		if _PAIR_KEYS.has(String(k)):
			pair_bonds[String(k)] = clampi(_int_of(bond_src[k], 0), -100, 100)

	var g_src := _dict_of(d.get("gifts", {}))
	gifts = {}
	for k in g_src.keys():
		var qtd := maxi(0, _int_of(g_src[k], 0))
		if qtd > 0 and TownDB.GIFTS.has(String(k)):
			gifts[String(k)] = qtd

	for campo in ["talked_this_cycle", "gifted_this_cycle"]:
		var src := _dict_of(d.get(campo, {}))
		var limpo := {}
		for k in src.keys():
			if bool(src[k]):
				limpo[String(k)] = true
		if campo == "talked_this_cycle":
			talked_this_cycle = limpo
		else:
			gifted_this_cycle = limpo

	pair_event_done_this_cycle = bool(d.get("pair_event_done_this_cycle", false))
	dated_this_cycle = bool(d.get("dated_this_cycle", false))
	var abencoa := String(d.get("date_blessing_char", ""))
	date_blessing_char = abencoa if not TownDB.get_character(abencoa).is_empty() else ""
	current_cycle_pair_idx = maxi(0, _int_of(d.get("current_cycle_pair_idx", 0), 0))

	# Trio: tres IDs unicos e existentes. Qualquer outra coisa volta ao padrao.
	var squad_src: Array = d.get("selected_squad", []) if typeof(d.get("selected_squad")) == TYPE_ARRAY else []
	var squad: Array = []
	for cid in squad_src:
		var s := String(cid)
		if TownDB.get_character(s).is_empty() or squad.has(s):
			continue
		squad.append(s)
	selected_squad = squad if squad.size() == 3 else ["kaelen", "rinne", "vex"]

	battle_speed = clampf(float(d.get("battle_speed", 1.0)), 0.5, 2.0)
	master_volume = clampf(float(d.get("master_volume", 0.8)), 0.0, 1.0)
	if d.has("reduced_motion"):
		reduced_motion = bool(d.get("reduced_motion", false))
	if d.has("city_quality"):
		city_quality = CityQualityManager.normalize(String(d.get("city_quality", "alto")))

	# Checkpoint de expedicao: guardado, nao aplicado. Só Continuar restaura,
	# para a tela inicial poder distinguir cidade de incursao. O bloco passa
	# pela mesma validacao da retomada; um checkpoint parcial nao e aceito.
	run_resume.clear()
	_run_checkpoint.clear()
	var run_src := _dict_of(d.get("run", {}))
	if not run_src.is_empty():
		var normalized := _normalize_run_dict(run_src)
		if not normalized.is_empty():
			run_resume = normalized
	# Uma marca incompatível não deve sequestrar uma sala, uma campanha
	# posterior ou uma ordem que já foi dada. Saves antigos não a têm.
	if prologue_stage == SENTINEL_RETRY and (not run_src.is_empty() or not watch_order.is_empty() or runs_won > 0):
		prologue_stage = "recorded" if not watch_order.is_empty() else ""
	if run_resume.is_empty() and prologue_stage in ["sentinel", "lucia"]:
		prologue_stage = ""
	if prologue_stage == "passage":
		# Uma pista inválida não sequestra a retomada da sala ou a escolha de ato.
		if not _matches_passage(run_resume):
			prologue_stage = "recorded" if not watch_order.is_empty() else ""
	elif first_visit_pending():
		# Um bloco antigo ou de outra sala nunca deve voltar à posse por engano.
		if int(run_resume.get("act", 0)) != 1 or int(run_resume.get("floor", 0)) != 1 \
				or not run_resume.get("last_room_cleared", false) or run_resume.get("pending_act2", false):
			prologue_stage = ""
			watch_order = ""
		elif prologue_stage in AFTER_ORDER and watch_order.is_empty():
			prologue_stage = "order"
		elif prologue_stage not in AFTER_ORDER:
			watch_order = ""
	lantern_reply = String(d.get("lantern_reply", ""))
	if (prologue_stage != "passage" and lantern_stage != "seen") or lantern_reply not in ["touch", watch_order]:
		lantern_reply = ""
	council_stage = String(d.get("council_stage", ""))
	watch_plan = String(d.get("watch_plan", ""))
	if lantern_stage != "seen" or prologue_stage != "recorded" or watch_order.is_empty():
		council_stage = ""
	elif council_stage != "done":
		# Só retomar em uma sala já liquidada. Nunca interromper a entrada de uma luta.
		if not council_pending() or int(run_resume.get("act", 0)) != 1 \
				or not run_resume.get("last_room_cleared", false) or String(run_resume.get("node", "")).is_empty():
			council_stage = ""
		elif council_stage in ["answer", "note", "sealed"] and watch_plan not in WATCH_PLANS:
			council_stage = "order"
	elif watch_plan not in WATCH_PLANS:
		council_stage = ""
	if council_stage in ["", "brief", "order"]:
		watch_plan = ""
	cistern_stage = String(d.get("cistern_stage", ""))
	if not _has_cistern_lead():
		cistern_stage = ""
	elif cistern_stage != "done":
		# Um mapa da versão anterior já no andar 4 também pode entrar. Não faça
		# isso no meio de uma sala, na cidade ou no Ato 2, nem invente progresso.
		if not _matches_interlude(run_resume, CISTERN_FLOOR):
			cistern_stage = ""
		elif cistern_stage not in CISTERN_STEPS:
			cistern_stage = "glass"
	# Nunca trocar a entrada de uma sala pela taverna. A pausa de um save anterior
	# depois da Cisterna também permite começar pelos dois livros.
	witness_stage = String(d.get("witness_stage", ""))
	witness_first = String(d.get("witness_first", ""))
	if cistern_stage != "done":
		witness_stage = ""
	elif witness_stage != "done":
		if not _matches_interlude(run_resume, WITNESS_FLOOR):
			witness_stage = ""
		elif witness_stage in ["score", "receipt"]:
			witness_first = witness_stage
		elif witness_stage not in WITNESS_STEPS or witness_first not in ["score", "receipt"]:
			witness_stage = "table"
	if witness_stage in ["", "table"] or witness_first not in ["score", "receipt"]:
		witness_first = ""
	_read_tide(d)

