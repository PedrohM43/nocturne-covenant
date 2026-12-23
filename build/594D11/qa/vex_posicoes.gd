extends "res://tools/qa_blade594d9.gd"
## Mesma luta, três posições. O HP visível marca o instante do contato.
const FANGS := "vex_thousand_fangs"
const HANDS := ["dir","esq","dir"]
const LINEUPS := [
	["vex","sera","kaelen"],
	["sera","vex","kaelen"],
	["sera","kaelen","vex"],
]
const ORDER := ["vex_quick_dagger","kaelen_execution","vex_zero_edge","kaelen_iron_slash",FANGS]

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	if not args.has("--qa-profile"):
		get_tree().quit(2)
		return
	var profile := "user://vex_d11_"+str(OS.get_process_id())
	GameState.save_path = profile+".json"
	GameState.settings_path = profile+"_settings.json"
	reduced = args.has("--reduced")
	speed = 1.8 if args.has("--fast") else 1.0
	GameState.battle_speed = speed
	GameState.reduced_motion = reduced
	for slot in LINEUPS.size():
		if not await _begin(LINEUPS[slot],2,"boss",594801):
			continue
		GameState.battle_speed = speed
		GameState.reduced_motion = reduced
		stage = battle.get_campaign_stage()
		if not _check("Soberano do Eclipse",battle.enemies[0].name=="Soberano do Eclipse"):
			continue
		if not _check("Vex na posição "+str(slot),stage._hero_rigs.has("vex") and int(stage._heroes.vex.slot)==slot):
			continue
		await _sequence(ORDER)
		print("ROOM ",slot," ",LINEUPS[slot]," speed ",speed," reduced ",reduced)
		if reduced:
			# No modo reduzido o dano é aplicado no clique, sem arco de espada.
			var index: int = battle.hand.find_custom(func(c): return c.id=="kaelen_execution")
			if not _check("Preparação de Kaelen",index>=0 and battle.play_card(index)):
				continue
			await _wait(100)
		else:
			await _cut("kaelen_execution",0)
		await _observe_fangs(slot)
	print("QA_VEX_D11_POSICOES CHECKS ",checks," FAILURES ",failures)
	await AudioManager.drain_for_qa()
	get_tree().quit(0 if failures==0 else 1)

func _has_ui_impact() -> bool:
	for fx in battle.vfx523_fx:
		if fx.get("kind")=="impact" and fx.get("owner")=="vex":
			return true
	return false

func _observe_fangs(slot: int) -> void:
	var idx: int = battle.hand.find_custom(func(c): return c.id==FANGS)
	if not _check("Mil Presas Tóxicas na mão",idx>=0):
		return
	battle.selected_target = 0
	_move_to(battle.card_nodes[idx].get_global_rect().get_center())
	await _wait(19)
	var actor: Dictionary = stage._heroes.vex
	var rig = stage._hero_rigs.vex
	var card: Dictionary = battle.hand[idx]
	var plan: Dictionary = battle._plan_card(card,0)
	if not _check("Três danos previstos",plan.targets.size()==1 and plan.targets[0].hits.size()==3):
		return
	var target: Dictionary = plan.targets[0]
	var previous: int = battle._visible_enemy(0).hp
	var initial_corrosion: int = battle.enemies[0].corrosion
	var corrosion := int(card.get("corrosion",0)) + int(GameState.get_potential_level("vex")>=1)
	var cost: int = plan.cost
	var energy: int = battle.energy
	var root_node: Node2D = actor.root
	print("START ",FANGS," ",Engine.get_process_frames()," slot ",slot," HP ",previous)
	if not _check("Jogada "+FANGS,battle.play_card(idx)):
		return
	_move_to(PARK)
	_check("Custo e dano da prévia",battle.energy==energy-cost and battle.enemies[0].hp==target.hp_after)
	_check("Corrosão aplicada uma vez",battle.enemies[0].corrosion==initial_corrosion+corrosion)
	if reduced:
		# Nenhuma ponta precisa viajar até o alvo quando a animação é omitida.
		_check("Reduzido com dano imediato",battle._visible_enemy(0).hp==target.hp_after and battle._unshown_hits.is_empty())
		var advanced := false
		for i in 100:
			await _wait(1)
			advanced = advanced or actor.action=="flurry"
		_check("Reduzido sem investida",not advanced)
	else:
		_check("Dano aguarda o primeiro golpe",battle._visible_enemy(0).hp==previous)
		var duplicate_fx := _has_ui_impact()
		var count := 0
		var peak := 0.0
		for i in 100:
			await _wait(1)
			duplicate_fx = duplicate_fx or _has_ui_impact()
			var shown: int = battle._visible_enemy(0).hp
			if shown==previous:
				continue
			var damage := previous-shown
			previous = shown
			count += 1
			if not _check("Contato previsto "+str(count),count<=HANDS.size() and actor.action=="flurry" and actor.meta.get("cuts",0)==3 and not actor.meta.get("targets",[]).is_empty()):
				continue
			var hand: String = HANDS[count-1]
			var tip: Vector2 = rig.last_dagger_esq_tip if hand=="esq" else rig.last_dagger_dir_tip
			var anchor: Vector2 = actor.meta.targets[0]
			var gap := tip.distance_to(anchor)
			peak = maxf(peak,gap)
			print("DAGGER slot ",slot," hit ",count," ",hand," tip ",tip," target ",anchor," gap ",gap)
			print("CONTACT ",FANGS," ",Engine.get_process_frames()," ",actor.time," ",shown)
			_check("Dano por contato "+str(count),damage>0 and damage==int(target.hits[count-1]))
			_check("Ponta ativa a menos de 25 unidades",tip.is_finite() and gap<25.0)
			_check("Vex em primeiro plano",root_node.z_index>0)
		print("FINISH ",FANGS," slot ",slot," contacts ",count," max_gap ",peak)
		_check("Três contatos distintos",count==3 and previous==target.hp_after)
		_check("Sem impacto de interface sobre a adaga",not duplicate_fx)
	_check("Retorno ao repouso",actor.action=="idle" and root_node.z_index==0)
	_check("Sem contatos pendentes",stage._cast_tracks.is_empty() and battle._unshown_hits.is_empty())

