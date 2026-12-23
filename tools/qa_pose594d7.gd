extends Node
## Mede o apoio na hierarquia final do Godot e a mira de Sera nos dois lados.
const Stage := preload("res://scripts/d1/CampaignStage.gd")
var stage: Node2D
var faults := 0

func _ready() -> void:
	call_deferred("probe")

func test(label:String,valid:bool) -> void:
	if not valid:
		faults+=1
	print("PASS " if valid else "FAIL ",label)

func point(hero:String,side:String) -> Vector2:
	var bone:Node2D=stage._heroes[hero].bones[side]
	return stage._actors_root.to_local(bone.global_position)

func probe() -> void:
	if not OS.get_cmdline_user_args().has("--qa-profile"):
		get_tree().quit(2)
		return
	stage=Stage.new()
	add_child(stage)
	stage.set_viewport_size(Vector2(1920,1080))
	GameState.battle_speed=1.0
	var trio:=["kaelen","rinne","vex"]
	stage.setup_encounter(1,"combat",trio,[])
	for i in 18:
		await get_tree().process_frame
	for hero in trio:
		var left:=point(hero,"bota_esq")
		var right:=point(hero,"bota_dir")
		var max_shift:=0.0
		var blink:=0.0
		for i in 400:
			if i==90:
				stage.set_hero_focus(hero)
			if i==160:
				stage.set_hero_focus("")
			await get_tree().process_frame
			max_shift=maxf(max_shift,maxf(left.distance_to(point(hero,"bota_esq")),right.distance_to(point(hero,"bota_dir"))))
			blink=maxf(blink,float(stage._finish._lit[hero].face.get_shader_parameter("closure")))
		test("%s apoio em repouso e foco, desvio máximo %.3f px a 1920x1080" % [hero,max_shift], max_shift<2.0)
		test("%s piscada" % hero,blink>0.9)
	var enemies:=[{"tex":"sentinela_oca"},{"tex":"eco_rastejante"}]
	for slot in 3:
		var team:=["kaelen","rinne"]
		team.insert(slot,"sera")
		stage.setup_encounter(1,"combat",team,enemies)
		for i in 12:
			await get_tree().process_frame
		for target in 2:
			var node:Node2D=stage._heroes.sera.sera_node
			var intended:Vector2=stage._enemies[target].get_impact_anchor()
			stage.play_card_action("sera",CardDB.card_def("sera_veil_flame"),[target])
			var actual:Vector2=stage._actors_root.to_local(node.to_global(node.get_debug_state().spell_target))
			test("Sera posição %d inimigo %d, desvio de mira %.4f px" % [slot+1,target+1,actual.distance_to(intended)],actual.distance_to(intended)<0.01)
			for i in 119:
				await get_tree().process_frame
			test("Sera retorna ao repouso",not node.busy())
	print("PROBE_FAILURES ",faults)
	await AudioManager.drain_for_qa()
	get_tree().quit(0 if faults==0 else 1)
