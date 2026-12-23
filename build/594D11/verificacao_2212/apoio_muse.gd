extends "res://build/594D11/verificacao_2212/muse.gd"
# O teste base aciona a carta de verdade. Aqui medimos a apresentação no palco,
# sem incluir o zoom e a trepidação da câmera nas distâncias das solas.
var watching := ""
var samples: Array = []
const HEEL := {1:Vector2(224,985),2:Vector2(247,985),3:Vector2(256,985),
	4:Vector2(262,985),5:Vector2(267,985),6:Vector2(255,985),7:Vector2(267,985),
	8:Vector2(270,985),10:Vector2(250,978),11:Vector2(138,978),12:Vector2(229,976)}

func _process(_dt: float) -> void:
	if watching.is_empty() or not is_instance_valid(stage):
		return
	var who := watching.get_slice("_",0)
	if not stage._heroes.has(who):
		return
	var h: Dictionary = stage._heroes[who]
	var m = h.muse
	if m.clip.is_empty() or h.meta.get("card_id","")!=watching:
		return
	var inst := {"time":h.time, "cell":m.cell, "pose":m.visible, "rig":h.pivot.is_visible_in_tree(),
		"x":h.shadow.position.x, "y":h.shadow.position.y, "height":m.lift, "move":m.travel, "brace":m.brace}
	if m.visible and m.clip=="ferro":
		var measured: Dictionary = {"ferro_07c":Vector2(267,1050),"ferro_09c":Vector2(250,978),
			"ferro_10b":Vector2(141,978),"ferro_11b":Vector2(151,989)}
		var heel: Vector2 = measured.get(m.texture.resource_path.get_file().get_basename(),HEEL.get(m.cell,Vector2.ZERO))
		inst["sole"] = stage._actors_root.to_local(m.to_global(heel-m.region_rect.position))
	if m.visible and m.clip=="baluarte":
		var cape = m.get_node_or_null("MantleCast")
		if cape!=null and cape.is_visible_in_tree():
			var flat=stage._hero_rigs.rinne.costume._flat
			inst["pin"] = cape.polygon[0].distance_to(flat[0])
			inst["hem"] = cape.polygon[9].distance_to(flat[9])*cape.scale.x
	samples.append(inst)

func _exercise(id:String, aimed:int) -> void:
	samples.clear()
	watching = id
	await super._exercise(id,aimed)
	watching = ""
	if reduced or legacy:
		_check(id+" sem movimento adicional",samples.is_empty())
		return
	if not _check(id+" amostras",samples.size()>8):
		return
	var who := id.get_slice("_",0)
	var h: Dictionary = stage._heroes[who]
	var floor_pos: Vector2=stage._hero_slot_feet[h.slot]
	var drift := 0.0
	var forbidden := 0.0
	var pin := 0.0
	var hem := 0.0
	var high := 0.0
	var bottom := 0
	var plant := 0
	var down := 0
	var upright := 0
	var layers := true
	var consecutive := true
	var prev := {}
	var first_support := Vector2.ZERO
	var sole_slip := 0.0
	for a: Dictionary in samples:
		layers=layers and a.pose != a.rig
		drift=maxf(drift,absf(a.y-floor_pos.y))
		high=maxf(high,float(a.height))
		if a.rig and a.brace>0.03:
			if a.time<0.10: down+=1
			else: upright+=1
		if not prev.is_empty() and a.height<0.001 and prev.height<0.001:
			forbidden=maxf(forbidden,absf(a.x-prev.x))
		if a.time>=0.502 and a.time<=0.584 and a.height<0.01 and a.move>0.999 and a.cell==7:
			bottom+=1
		if a.has("sole") and a.time>=0.448 and a.time<=0.68:
			if first_support==Vector2.ZERO:
				first_support=a.sole
			sole_slip=maxf(sole_slip,a.sole.distance_to(first_support))
			plant+=1
		if who=="rinne" and a.pose:
			consecutive=consecutive and a.has("hem")
			pin=maxf(pin,a.get("pin",0.0))
			hem=maxf(hem,a.get("hem",0.0))
		prev=a
	print("MOTION ",id," slot ",h.slot," frames ",samples.size()," fore ",down," after ",upright," floor ",drift," slide ",forbidden," foot ",sole_slip," lift ",high," landing ",bottom," cloth ",hem)
	_check(id+" silhueta única",layers)
	_check(id+" entrada e saída articuladas",upright>0 and down>0)
	_check(id+" sombra no piso",drift<0.05)
	_check(id+" sem translação no chão",forbidden<0.05)
	if id=="kaelen_iron_slash":
		_check("Calcanhar no impacto",plant>=4 and sole_slip<=2.0)
	if who=="vex":
		_check(id+" pouso entre dois voos",bottom>=2 and high>88.0)
	if who=="rinne":
		_check(id+" capa contínua e presa",consecutive and pin<0.01 and hem>30)
