extends "res://tools/qa_visual594d6.gd"
## As cenas usam o gerador e as cartas reais, com mão e intenções controladas.
var stage: Node
var reduced := false
var speed := 1.0
var capture := false
var spell_frame := -1

func _snapshot(label: String) -> void:
	if capture:
		var img := get_viewport().get_texture().get_image()
		_check("Captura "+label,img.save_png(out_dir.path_join(label+".png"))==OK)

func _fixture(second: bool) -> bool:
	var team := ["kaelen","rinne","vex"] if second else ["rinne","sera","kaelen"]
	if not await _begin(team,2 if second else 1,"combat",594501 if second else 594503):
		return false
	GameState.reduced_motion = reduced
	GameState.battle_speed = speed
	stage = battle.get_campaign_stage()
	for e in battle.enemies:
		e.action_cd = 5
	battle.hand.clear()
	for id in (["vex_thousand_fangs","kaelen_iron_slash","vex_venom_fan","rinne_beacon_guard","vex_quick_dagger"] if second else OPENING):
		battle.hand.append(CardDB.make_card(id))
	battle._refresh_ui()
	battle._update_fanned_cards(1.0)
	await _wait(36)
	return true

func _spell_impact() -> void:
	spell_frame = Engine.get_process_frames()

func _play(id: String, index: int, aimed: int = 0) -> void:
	var owner := String(battle.hand[index].owner)
	if not _check("Mão "+id,battle.hand[index].id==id):
		return
	battle.selected_target = aimed
	var card: Button = battle.card_nodes[index]
	_move_to(card.get_global_rect().get_center())
	await _wait(22)
	var before: int = battle.enemies[aimed].hp
	var first: int = battle.enemies[0].hp
	var shield: int = battle.squad_shield
	var plan: Dictionary = battle._plan_card(battle.hand[index],aimed)
	var cost: int = plan.cost
	var energy: int = battle.energy
	var hp: int = GameState.squad_hp
	if not _check("Jogada "+id,battle.play_card(index)):
		return
	_move_to(PARK)
	var actual: int = battle.enemies[aimed].hp
	_check(id+" custo correto",battle.energy==energy-cost)
	if id=="rinne_beacon_guard":
		_check("Escudo aplicado",battle.squad_shield==shield+int(plan.shield))
	else:
		_check("Dano em alvo "+str(aimed),actual<before)
	if reduced:
		_check("Reduzido sem espera "+id, battle._unshown_hits.is_empty() and battle._visible_enemy(aimed).hp==actual and stage._strokes.strokes.is_empty())
		await _wait(54)
		return
	var fl: Dictionary = battle.card_fly.back()
	if not _check(id+" sincronizado",fl.has("cue")):
		return
	var cue: Dictionary = fl.cue
	var beat := float(cue.beat)
	var elapsed := 0
	var hp_marks: Array = []
	var mark := before
	var early := false
	var arrival := 0
	var interval := float(cue.duration)*60.0/speed
	print("CARD ",id," ",Engine.get_process_frames()," expected ",interval)
	while elapsed < 120 and not cue.arrived:
		await _wait(1)
		elapsed += 1
		var shown: int = battle._visible_enemy(aimed).hp
		if shown!=mark:
			hp_marks.append(elapsed)
			mark = shown
		if not cue.arrived:
			if (shown!=before and id!="vex_thousand_fangs") or battle.visible_hp()!=hp or battle.visible_shield()!=shield:
				early = true
			if elapsed == floori(interval)-5:
				_snapshot(id+"_voo")
	arrival = Engine.get_process_frames()-1
	print("CONTACT ",id," ",arrival," elapsed ",elapsed," HP ",hp_marks)
	_check(id+" contato no quadro previsto", cue.arrived and absf(interval-elapsed)<=1.01)
	_check(id+" sem reação antecipada",not early)
	_check(id+" HUD no contato",battle._visible_enemy(aimed).hp==actual and battle.visible_shield()==battle.squad_shield)
	if id=="sera_veil_flame":
		_check("Sera projétil e dano no mesmo quadro "+str(spell_frame)+" / "+str(arrival),spell_frame==arrival)
	else:
		_check("Pico "+owner+" "+str(stage._heroes[owner].time),absf(stage._heroes[owner].time-beat)<0.002)
	if id=="vex_thousand_fangs":
		_check("Três cortes separados", hp_marks.size()==3 and battle.enemies[0].hp==first)
	if id=="vex_venom_fan":
		_check("Leque atingiu os dois",cue.targets.size()==2 and battle.enemies[0].hp<first)
	_snapshot(id+"_contato")
	await _wait(7)
	_snapshot(id+"_reacao")
	await _wait(53)

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	if not args.has("--qa-profile"):
		get_tree().quit(2)
		return
	for arg in args:
		if arg.begins_with("--out="):
			out_dir = arg.trim_prefix("--out=")
	capture = out_dir.is_absolute_path() and DisplayServer.get_name()!="headless" and not args.has("--movie")
	if capture:
		DirAccess.make_dir_recursive_absolute(out_dir)
	reduced = args.has("--reduced")
	speed = 1.8 if args.has("--fast") else 1.0
	var profile := "user://sync8_"+str(OS.get_process_id())
	GameState.save_path = profile+".json"
	GameState.settings_path = profile+"_settings.json"
	GameState.battle_speed = speed
	GameState.reduced_motion = reduced
	if await _fixture(false):
		stage._heroes.sera.sera_node.struck.connect(_spell_impact)
		print("IN 1 ",Engine.get_process_frames())
		await _wait(25)
		await _play("kaelen_iron_slash",1)
		await _play("sera_veil_flame",1)
		await _play("rinne_beacon_guard",0)
		var shield: int = battle.squad_shield
		var hp: int = GameState.squad_hp
		battle.enemies[0].intent = {"kind":"attack","dmg":shield,"hits":1,"art":"attack","label":str(shield)}
		battle.end_turn()
		if not reduced:
			_check("Escudo até o bloqueio",battle.visible_shield()==shield)
			await _wait(floori(0.40*60.0/speed))
			_snapshot("defesa_preparo")
			_check("Mordida sem bloqueio antecipado",battle._unshown_hits.size()==1)
			await _wait(ceili(0.13*60.0/speed))
			_check("Rinne aparou na mordida",stage._heroes.rinne.action=="block_impact" and battle._unshown_hits.is_empty())
			_snapshot("defesa_contato")
		_check("Bloqueio total",GameState.squad_hp==hp)
		await _wait(60)
		print("OUT 1 ",Engine.get_process_frames())
	if await _fixture(true):
		print("IN 2 ",Engine.get_process_frames())
		await _wait(22)
		await _play("vex_thousand_fangs",0,1)
		await _play("vex_venom_fan",1)
		var hp: int = GameState.squad_hp
		battle.squad_shield=8
		battle.enemies[0].intent={"kind":"multi","dmg":6,"hits":3,"art":"attack","label":"6×3"}
		battle.enemies[1].intent={"kind":"attack","dmg":5,"hits":1,"art":"attack","label":"5"}
		battle._refresh_ui()
		await _wait(16)
		battle.end_turn()
		var pending: int = battle._unshown_hits.size()
		var changes: Array = []
		_check("Dano de regras 6×3 + 5 − 8",GameState.squad_hp==hp-15)
		if not reduced:
			_check("Quatro contatos previstos", pending==4 and battle.visible_hp()==hp)
		for i in 142:
			await _wait(1)
			if battle._unshown_hits.size()!=pending:
				pending = battle._unshown_hits.size()
				changes.append(hp-battle.visible_hp())
				_snapshot("grupo_"+str(4-pending))
		if not reduced:
			_check("Bloqueio, parcial, dano, segundo inimigo "+str(changes), changes==[0,4,10,15])
		_check("Sem contatos residuais",battle.visible_hp()==GameState.squad_hp and stage._replies.is_empty() and stage._swing.is_empty() and battle._unshown_hits.is_empty() and stage._cast_tracks.is_empty())
		print("OUT 2 ",Engine.get_process_frames())
	print("QA_SYNC_D8 CHECKS ",checks," FAILURES ",failures)
	await AudioManager.drain_for_qa()
	get_tree().quit(0 if failures==0 else 1)
