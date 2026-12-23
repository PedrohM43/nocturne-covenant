extends Sprite2D
## Folhas do Muse. A carta fornece o relógio e o contato, a pose fornece
## a anatomia inteira (incluindo o punho, a guarda e a lâmina).
const LongswordFrames := preload("res://scripts/d1/FerroFrames.gd")
const CARDS := {
	"kaelen_iron_slash": "ferro", "kaelen_dark_cleave": "lateral",
	"kaelen_crimson_sweep": "frontal", "kaelen_execution": "costas",
	"kaelen_blood_vow": "brasas", "kaelen_final_verdict": "brasas",
	"rinne_ash_bastion": "baluarte", "rinne_immortal_aegis": "baluarte",
	"vex_quick_dagger": "salto", "vex_broken_feint": "salto"
}
# A V2 pula 09 como na referência. A carga ocupa mais tempo que o corte.
const FERRO := [1,2,3,4,5,6,7,8,10,11,12]
const OITO := [1,2,3,4,5,6,7,8]
const PRE_FERRO := [0,9,16,23,30,37,50,53,56,61]
# Centro do rosto em cada desenho, na ordem de FERRO. A distância e o
# ângulo em relação ao calcanhar variam até quando a lâmina está parada.
const FERRO_FACE := [
	Vector2(472,349), Vector2(483,351), Vector2(485,349), Vector2(496,353),
	Vector2(484,366), Vector2(476,358), Vector2(477,368), Vector2(496,376),
	Vector2(534,346), Vector2(493,397), Vector2(480,327)
]
const HEAVY_RETREAT := 0.203
const FERRO_RECOVERY := 0.278
const PRE_OUTROS := [0,12,22,33,52,60]
const PRE_SALTO := [0,13,24,35,49,60]
const SCALE := {"ferro":0.506, "lateral":0.547, "frontal":0.502, "costas":0.518,
	"brasas":0.523, "salto":0.498, "baluarte":0.476}
# Distância da bota de apoio ao pivô, em pixels da respectiva folha.
# Não trocar de pé quando a inclinação atravessa zero no impacto.
const PLANT := {"ferro":-146.0, "lateral":-113.0, "frontal":-144.0,
	"costas":124.0, "brasas":-93.0}
# Centro de apoio de cada desenho. Em Ferro, o calcanhar traseiro fica
# 146 px à esquerda do pivô, inclusive na troca 10 → 11. A ponta do aço
# e as brasas que passam do solo não entram na medição da bota.
const SOLES := {
	"ferro":[370,393,402,408,413,401,413,416,396,284,375],
	"lateral":[265,213,258,272,174,178,226,269],
	"frontal":[266,235,258,252,302,333,258,248],
	"costas":[246,247,259,292,231,146,245,208],
	"brasas":[207,149,205,217,127,118,130,216],
	"baluarte":[241,205,228,247,213,222,236,249],
	"salto":[249,251,254,256,244,248,242,255]
}
const FLOOR_Y := {
	"ferro":[985,985,985,985,985,985,985,985,978,978,976],
	"lateral":[988,987,988,988,988,989,988,988],
	"frontal":[988,988,989,988,988,980,987,988],
	"costas":[989,989,989,989,988,988,989,988],
	"brasas":[767,767,767,767,749,740,743,754],
	"baluarte":[767,767,767,767,742,743,744,743],
	"salto":[767,764,767,756,678,681,679,717]
}
# Bordas herdadas da célula adjacente. O PNG não é alterado.
const TRIM := {
	"lateral":{6:Vector4(22,0,0,0),7:Vector4(57,0,0,0)},
	"costas":{6:Vector4(45,0,0,0),7:Vector4(73,0,0,0)},
	"brasas":{5:Vector4(0,42,0,0),6:Vector4(0,42,0,0),7:Vector4(0,42,0,0),8:Vector4(0,38,0,0)},
	"baluarte":{1:Vector4(0,0,38,0),2:Vector4(0,0,42,0),3:Vector4(0,0,61,0),
		5:Vector4(0,20,0,0),6:Vector4(0,12,0,0),8:Vector4(34,12,0,0)},
	"salto":{5:Vector4(0,6,22,0),6:Vector4(19,0,0,0)}
}
# Meio do fio nas poses de preparação. A energia da carta viaja até
# esse ponto, independente da antiga articulação de espada.
const EDGE := {
	"ferro":[Vector2(699,770),Vector2(749,484),Vector2(691,276),Vector2(625,224),
		Vector2(421,253),Vector2(394,214),Vector2(605,170),Vector2(816,234),
		Vector2(821,712),Vector2(742,797),Vector2(719,747)],
	"lateral":[Vector2(409,826),Vector2(407,456),Vector2(300,246),Vector2(234,290),
		Vector2(425,811),Vector2(438,884),Vector2(429,556),Vector2(409,826)],
	"frontal":[Vector2(399,740),Vector2(98,395),Vector2(142,256),Vector2(158,230),
		Vector2(195,650),Vector2(91,876),Vector2(113,790),Vector2(398,740)],
	"costas":[Vector2(412,776),Vector2(431,400),Vector2(414,251),Vector2(232,182),
		Vector2(433,823),Vector2(450,898),Vector2(424,574),Vector2(414,776)],
	"brasas":[Vector2(404,598),Vector2(404,649),Vector2(414,238),Vector2(431,346),
		Vector2(391,580),Vector2(402,637),Vector2(416,644),Vector2(427,602)]
}

const EDGES := preload("res://assets/d1/stage/muse/muse_edges.gdshader")
const FADES := {
	"costas":{6:Vector2(0.13,0.018)}, "lateral":{6:Vector2(0.04,0.015)},
	"salto":{2:Vector2(0.075,0),3:Vector2(0.105,0),5:Vector2(0.21,0),
		6:Vector2(0.24,0),7:Vector2(0.15,0)},
	"baluarte":{3:Vector2(0.075,0.05),5:Vector2(0.060,0.06),6:Vector2(0.04,0.095)}
}
var _edge_material := ShaderMaterial.new()
var _normal_material: Material
var _metal := {}
var ferro_count := 11
var ferro_index := -1
var clips := {}
var clip := ""
var cell := 0
var anchor := Vector2.ZERO

func prepare(cid: String, act: int) -> void:
	name = "MuseCombat"
	hide()
	centered = false
	region_enabled = true
	region_filter_clip_enabled = true
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	if OS.get_cmdline_user_args().has("--sem-muse"):
		return
	_normal_material = material
	_edge_material.shader = EDGES
	if act == 2:
		_edge_material.set_shader_parameter("tint",Vector3(1.0,0.58,0.68))
	if cid == "kaelen":
		for n in OITO:
			var path := "res://assets/d1/stage/muse/metal/metal_%02d.png" % n
			if ResourceLoader.exists(path):
				_metal[n] = load(path)
	for card: String in CARDS:
		var key: String = CARDS[card]
		if not card.begins_with(cid + "_") or clips.has(key):
			continue
		var images := {}
		if key == "ferro" and not OS.get_cmdline_user_args().has("--ferro-v2"):
			var horizontal := not OS.get_cmdline_user_args().has("--ferro-19")
			for label: String in LongswordFrames.NAMES:
				if label == "09c" and not horizontal:
					continue
				var file := "res://assets/d1/stage/muse/ferro/ferro_%s.png" % label
				var page := load(file) as Texture2D if ResourceLoader.exists(file) else null
				if page == null:
					push_warning("Folha de Ferro incompleta. Usando a V2.")
					images.clear()
					break
				images[label] = page
			if not images.is_empty():
				ferro_count = images.size()
				clips[key] = images
				continue
		for n in (FERRO if key == "ferro" else OITO):
			var path := "res://assets/d1/stage/muse/%s/%s_%02d.png" % [key,key,n]
			var img := load(path) as Texture2D if ResourceLoader.exists(path) else null
			if img == null:
				push_warning("Muse: sequência incompleta, usando o rig para " + key)
				images.clear()
				break
			images[n] = img
		if not images.is_empty():
			clips[key] = images

func _edges() -> void:
	var restore := clip == "brasas" and _metal.get(cell) != null
	var fade: Vector2 = FADES.get(clip,{}).get(cell,Vector2.ZERO)
	if clip == "brasas":
		fade = Vector2(0.11 if cell >= 5 else 0.06,0.05 if cell >= 5 else 0.015)
	if not restore and fade == Vector2.ZERO:
		material = _normal_material
		return
	material = _edge_material
	var limits := Vector2(region_rect.position.x,region_rect.end.x) / texture.get_size().x
	_edge_material.set_shader_parameter("limits",limits)
	_edge_material.set_shader_parameter("feather",fade)
	_edge_material.set_shader_parameter("rescue_armor",restore)
	if restore:
		_edge_material.set_shader_parameter("original",_metal[cell])

# Estes valores também servem ao ensaio de apoio no palco, antes da câmera.
var lift := 0.0
var travel := 0.0
var brace := 0.0
var ground := Vector2.ZERO

func _index(t: float, beat: float) -> int:
	if clip == "ferro" and ferro_count > 11:
		return LongswordFrames.index_at(t,beat,FERRO_RECOVERY,ferro_count == 20)
	if t + 0.00001 < beat:
		var starts := PRE_FERRO if clip == "ferro" else (PRE_SALTO if clip == "salto" else PRE_OUTROS)
		var source := t / beat * float(starts.back())
		for i in range(1,starts.size()):
			if source < starts[i]:
				return i - 1
	var elapsed := t - beat
	match clip:
		"ferro":
			# A guarda volta durante a impulsão, depois que o pé deixa o chão.
			return 9 if elapsed < FERRO_RECOVERY else 10
		"salto":
			return 5 if elapsed < 0.074 else (6 if elapsed < 0.272 else 7)
		"baluarte":
			return 5 if elapsed < 0.158 else (6 if elapsed < 0.302 else 7)
	return 5 if elapsed < 0.154 else (6 if elapsed < 0.350 else 7)

# Impulso e voo terminam antes de se fixar o apoio. A volta só começa
# depois que o desenho deixa o impacto. Sem relógio paralelo à carta.
func _stride(t: float, beat: float, distance: float, heavy: bool) -> float:
	if clip == "salto":
		return _vex_stride(t,beat,distance)
	var launch := beat*(0.34 if heavy else 0.37)
	var arrive := beat*0.922
	var retreat := beat+(HEAVY_RETREAT if heavy else 0.176)
	var forward := clampf((t-launch)/(arrive-launch),0.0,1.0)
	var back := clampf((t-retreat)/(0.921-retreat),0.0,1.0)
	travel = smoothstep(0.0,1.0,forward) - smoothstep(0.0,1.0,back)
	var arc := 4.0*forward*(1.0-forward)
	var retreat_arc := 4.0*back*(1.0-back)
	var height := clampf(0.048*distance,16.0,32.0)
	# O peso do aço atrasa o tronco na subida. A silhueta gira inteira
	# sobre o apoio, mantendo as duas manoplas na posição desenhada.
	lift = height*arc + (height+5.0)*retreat_arc
	if clip == "ferro":
		return 0.0 # _ferro_axes já calcula a inclinação a partir do apoio.
	var windup := smoothstep(0.0,beat*0.31,t) * (1.0-smoothstep(beat*0.38,beat*0.81,t))
	var weight := smoothstep(beat*0.91,beat+0.026,t) * (1.0-smoothstep(beat+0.035,beat+0.154,t))
	return -2.7*windup + (2.35 if heavy else 1.75)*weight - 3.2*retreat_arc

# Mantém a bota como pivô e faz a inclinação do tronco seguir o relógio
# da carta. A espada e as duas mãos continuam no mesmo desenho rígido.
func _ferro_axes(t: float, beat: float, base: Vector2, face: Vector2) -> Transform2D:
	var phase := t / beat
	var elapsed := t - beat
	var heel := base + Vector2(PLANT.ferro,0.0)
	var axis := face - heel
	var load_back := smoothstep(0.04,0.34,phase) - smoothstep(0.37,0.76,phase)
	var strike := smoothstep(0.80,1.055,phase)
	var recover := smoothstep(FERRO_RECOVERY-0.153,FERRO_RECOVERY+0.153,elapsed)
	var lean := 21.1 - 3.2*load_back - 1.7*smoothstep(0.34,0.78,phase)
	lean = lerpf(lerpf(lean,31.4,strike),21.1,recover)
	# Compensação uniforme da escala da folha, sem esticar a silhueta.
	var length_px := 679.0 - 18.0*smoothstep(0.38,0.76,phase)
	length_px = lerpf(lerpf(length_px,681.0,strike),695.0,recover)
	var angle := deg_to_rad(lean) - Vector2.UP.angle_to(axis)
	# Limitar a rotação na saída evita que o pé dianteiro desça bruscamente
	# quando o tronco volta à vertical entre os desenhos 11 e 12.
	var limit := deg_to_rad(lerpf(3.0,2.1,smoothstep(0.04,0.15,elapsed)))
	var tilt := clampf(angle,-limit,limit)
	var reference := Vector2.UP.rotated(deg_to_rad(lean))*length_px
	var rotated := axis.rotated(tilt)
	var ratio := clampf(reference.y/rotated.y,0.97,1.025)
	var pivot := ground + Vector2(PLANT.ferro*SCALE.ferro,-lift)
	# No ar, dividir a diferença de postura entre o quadril e os pés.
	# No apoio a compensação é zero, inclusive durante a pausa do impacto.
	var airborne := smoothstep(HEAVY_RETREAT,FERRO_RECOVERY,elapsed)
	var k: float = SCALE.ferro*ratio
	pivot.x += (reference.x*SCALE.ferro - rotated.x*k)*0.88*airborne
	return Transform2D(tilt,pivot).scaled_local(Vector2(k,k)).translated_local(-heel)

# Olhos e centro da base de apoio medidos nas oito ilustrações de Baluarte.
# Nos quadros 2 e 6 uma das botas avança mais do que a outra.
const BASTION_EYES := [Vector2(270,128),Vector2(264,206),Vector2(241,108),Vector2(268,134),
	Vector2(255,143),Vector2(199,146),Vector2(228,120),Vector2(272,128)]
const BASTION_STEP := [0.0,8.0,-4.0,0.0,8.0,-12.0,-6.0,0.0]
var bastion_surface := Vector2.ZERO
var bastion_age := 0.0

func _bastion_axes(t: float, beat: float, base: Vector2, i: int) -> Transform2D:
	var phase := t/beat
	var elapsed := t-beat
	var brace_weight := smoothstep(0.10,0.28,phase) - smoothstep(0.29,0.49,phase)
	var cast_weight := smoothstep(0.60,0.98,phase) - smoothstep(0.06,0.33,elapsed)
	var recoil := smoothstep(0.0,0.065,elapsed) - smoothstep(0.07,0.33,elapsed)
	var support := base + Vector2(BASTION_STEP[i],0.0)
	var axis: Vector2 = BASTION_EYES[i] - support
	# Absorver o peso pela inclinação. O pé não sai do chão na conjuração.
	var target := Vector2(25.0 + 12.0*brace_weight - 10.0*cast_weight - 15.0*recoil,
		-627.0 + 33.0*brace_weight + 16.0*cast_weight + 6.0*recoil)
	var tilt := clampf(axis.angle_to(target),deg_to_rad(-2.2),deg_to_rad(2.2))
	var scale_fix := clampf(target.y/axis.rotated(tilt).y,0.963,1.054)
	var k: float = SCALE.baluarte * scale_fix
	return Transform2D(tilt,ground).scaled_local(Vector2(k,k)).translated_local(-support)

# A magia parte das palmas e se firma no centro do cristal à frente da Rinne.
# A posição local dirige o escudo projetado e a posição no palco dirige o anel.
func _bastion_anchor(axes: Transform2D, base: Vector2, _i: int, t: float, beat: float) -> Vector2:
	bastion_age = t-beat
	var gather := smoothstep(0.24,0.61,t/beat)
	var extend := smoothstep(0.67,1.0,t/beat)
	var recoil := smoothstep(0.0,0.044,bastion_age) - smoothstep(0.045,0.15,bastion_age)
	var release := smoothstep(0.155,0.318,bastion_age)
	var center := Vector2(57.0,-183.0).lerp(Vector2(39.0,-239.0),gather)
	center = center.lerp(Vector2(106.0,-251.0),extend)
	center.x -= 7.0*recoil
	center += Vector2(18.0,11.0)*release
	var point := ground + center
	bastion_surface = axes.affine_inverse()*point + base - region_rect.position
	return point

# Centro do rosto em cada PNG de salto, nas coordenadas da folha sem recorte.
const VEX_FACE := [
	Vector2(277,253), Vector2(409,330), Vector2(387,278), Vector2(343,249),
	Vector2(400,333), Vector2(337,318), Vector2(415,400), Vector2(292,225)
]
const VEX_TOUCH := 0.102
const VEX_PUSH := 0.184
const VEX_HOME := 0.806

func _vex_stride(t: float, beat: float, distance: float) -> float:
	var launch := beat*0.21
	var elapsed := t-beat
	var flight := clampf((t-launch)/(beat+VEX_TOUCH-launch),0.0,1.0)
	var back := clampf((elapsed-VEX_PUSH)/(VEX_HOME-beat-VEX_PUSH),0.0,1.0)
	var dash := clampf((t-launch)/(beat-launch),0.0,1.0)
	# A perna já imprime velocidade na saída. Frear no alvo, antes do pouso.
	var thrust := 0.42*dash*(1.0-dash)*(1.0-dash)
	travel = smoothstep(0.0,1.0,dash) + thrust - smoothstep(0.0,1.0,back)
	var arc := 4.0*flight*(1.0-flight)
	var rebound := 4.0*back*(1.0-back)
	var height := clampf(96.0+distance*0.024,100.0,114.0)
	# Ápice anterior ao corte, desaceleração na descida e um único recuo.
	lift = height*arc*(1.0+0.24*(1.0-2.0*flight)) + 65.0*rebound
	return -3.5*arc + 3.0*rebound

func _vex_axes(t: float, beat: float, base: Vector2, i: int, tilt: float) -> Transform2D:
	var elapsed := t-beat
	var k: float = SCALE.salto
	var origin := ground - Vector2(0,lift)
	# A pose agachada também pode abrir a segunda carta quando o primeiro
	# salto é interrompido. Respeitar a altura herdada, sem repetir o pouso.
	if i==6 and elapsed>=VEX_TOUCH and elapsed<=VEX_PUSH:
		var compression := smoothstep(VEX_TOUCH,0.134,elapsed) - smoothstep(0.134,VEX_PUSH,elapsed)
		var foot := Vector2(162,679)
		var pin := origin + (foot-base)*k
		var size := k*(1.0-0.026*compression)
		return Transform2D(deg_to_rad(2.3*compression),pin).scaled_local(Vector2(size,size)).translated_local(-foot)
	var axes := Transform2D(deg_to_rad(tilt),origin).scaled_local(Vector2(k,k))
	if i==0 or (i==6 and elapsed<0.0):
		return axes.translated_local(-base)
	# A posição na folha varia com o enquadramento do cabelo, dos rastros
	# e das lâminas. Registrar o corpo no arco sem deformar o desenho.
	var desired := Vector2(173,-279)
	var weight := Vector2(0.86,0.80)
	if elapsed<VEX_TOUCH:
		var phase := t/beat
		var tuck := smoothstep(0.17,0.44,phase)
		var dive := smoothstep(0.62,1.00,phase)
		var settle := smoothstep(0.0,VEX_TOUCH,elapsed)
		desired.x = lerpf(lerpf(40.0,119.0,tuck),126.0,dive)
		desired.y = -472.0-14.0*tuck+122.0*dive
		desired = desired.lerp(Vector2(173,-279),settle)
	else:
		# Retrair as pernas no ar. Distribuir a diferença entre 07 e 08
		# pelo recuo e encerrar a correção antes de pisar na posição inicial.
		desired = desired.lerp(Vector2(37,-492),smoothstep(VEX_PUSH,0.36,elapsed))
		weight = Vector2(0.74,0.66)
	var difference := desired*k - axes.basis_xform(VEX_FACE[i]-base)
	axes.origin += difference*weight
	return axes.translated_local(-base)

func present(h: Dictionary, stage: Node2D, feet: Vector2, duration: float, reduced: bool) -> bool:
	var key: String = CARDS.get(h.meta.get("card_id",""),"")
	if reduced or not clips.has(key) or h.action not in ["attack","execute","calm","guard"]:
		if not clip.is_empty():
			hide()
			h.pivot.show()
			clip = ""
			cell = 0
			brace = 0.0
			lift = 0.0
			travel = 0.0
		return false
	clip = key
	self_modulate.a = 1.92 if key == "ferro" else (1.52 if key in ["lateral","frontal","costas"] else 1.0)
	var t := float(h.time)
	var jumping := clip == "salto"
	var guarding := clip == "baluarte"
	var beat := float(h.meta.get("muse_beat",0.40 if jumping else (0.42 if guarding else 0.48)))
	var i := _index(t,beat)
	var chained: bool = h.meta.has("takeoff")
	var takeoff: Vector2 = h.meta.get("takeoff",Vector2(feet.x,0.0))
	if jumping and takeoff.y>0.0 and i==0:
		i = 6 # Aterrissa agachada antes do segundo salto.
	var detailed := clip == "ferro" and ferro_count > 11
	ferro_index = i if detailed else -1
	var drawing: Texture2D
	if detailed:
		var label: String = LongswordFrames.NAMES[i]
		cell = label.left(2).to_int()
		drawing = clips[clip][label]
	else:
		cell = FERRO[i] if clip == "ferro" else OITO[i]
		drawing = clips[clip][cell]
	var changed := texture != drawing
	texture = drawing
	var trim: Vector4 = TRIM.get(clip,{}).get(cell,Vector4.ZERO)
	var corner := Vector2(trim.x,trim.y)
	region_rect = Rect2(corner,texture.get_size() - corner - Vector2(trim.z,trim.w))
	if changed:
		_edges()
	var base: Vector2
	if detailed:
		base = LongswordFrames.HEEL[i] - Vector2(PLANT.ferro,0)
	else:
		base = Vector2(SOLES[clip][i],FLOOR_Y[clip][i])
	var k: float = SCALE[clip]
	# A guarda frontal já aponta para o inimigo na arte original.
	var direction := -1.0 if clip == "frontal" and cell not in [1,8] else 1.0
	ground = feet
	lift = 0.0
	travel = 0.0
	var tilt := 0.0
	if not guarding and not h.meta.targets.is_empty():
		var target: Vector2 = h.meta.targets[0]
		var reach := 254.0 if clip == "ferro" else (196.0 if clip == "brasas" else 163.0)
		var distance := maxf(0.0,target.x - reach - feet.x)
		tilt = _stride(t,beat,distance,h.action == "execute" or clip == "ferro")
		ground.x += distance * travel
		if chained and t <= beat:
			ground.x += (takeoff.x-feet.x)*(1.0-travel)
			lift += takeoff.y * (1.0-smoothstep(0.035,beat*0.23,t))
	# O centro de rotação é a bota no chão. A sombra nunca sobe com o salto.
	var axes: Transform2D
	if clip == "ferro":
		var face: Vector2 = LongswordFrames.FACE[i] if detailed else FERRO_FACE[i]
		axes = _ferro_axes(t,beat,base,face).translated_local(base)
	elif guarding:
		axes = _bastion_axes(t,beat,base,i).translated_local(base)
	elif jumping:
		axes = _vex_axes(t,beat,base,i,tilt).translated_local(base)
	else:
		var pivot_x := float(PLANT.get(clip,0.0)) * k
		var support := ground + Vector2(pivot_x,0)
		axes = Transform2D(deg_to_rad(tilt),support - Vector2(0,lift))
		axes = axes.translated_local(Vector2(-pivot_x,0)).scaled_local(Vector2(k*direction,k))
	global_transform = stage.global_transform * axes.translated_local(corner-base)
	anchor = axes * (Vector2(394,315) - base)
	if detailed:
		anchor = axes * (LongswordFrames.EDGE[i] - base)
	elif guarding:
		anchor = _bastion_anchor(axes,base,i,t,beat)
	elif EDGE.has(clip):
		anchor = axes * (Vector2(EDGE[clip][i]) - base)
	h.shadow.position = ground
	h.shadow.modulate.a = 1.0 - lift / 151.0
	# Na saída e na chegada, a própria guarda articulada se comprime e
	# assenta. Uma única silhueta fica exposta por vez.
	var entry := beat * (0.113 if jumping or guarding else 0.08)
	var exit := duration - (0.092 if jumping else 0.085)
	brace = smoothstep(0.0,entry,t) if t < entry else 1.0-smoothstep(exit,duration,t)
	visible = (chained or t >= entry) and t < exit
	h.pivot.visible = not visible
	return true

