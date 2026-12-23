extends RefCounted
## Peças da pintura original K01, em coordenadas do atlas 1024 × 1536.
## As duas mangas terminam na mesma articulação usada pela braçadeira.
const ATLAS := preload("res://assets/k01/kaelen_master.png")
const READY := preload("res://assets/d1/stage/kaelen/02_prontidao.png")
const TORSO := Vector2(530,635)
const SHOULDER := Vector2(410,385)
const ELBOW := Vector2(345,587)
var near_plate: Polygon2D
var near_sleeve: Polygon2D
var far_plate: Polygon2D
var far_sleeve: Polygon2D
var _chest: Node2D
var _light: Material
var _order: int
var _drape: Polygon2D
var _train: Polygon2D
var _rest_train := PackedVector2Array()
var _hem: Node2D
var _seam := PackedVector2Array()
var elbow_r: Vector2
var elbow_l: Vector2

func _panel(node: Node2D, id: String, pivot: Vector2, z: int, points: Array, tone := Color.WHITE) -> Polygon2D:
	var uv := PackedVector2Array()
	var vertices := PackedVector2Array()
	for i in range(0,points.size(),2):
		var p := Vector2(points[i],points[i+1])
		uv.append(p)
		vertices.append(p-pivot)
	var part := Polygon2D.new()
	part.name = id
	part.polygon = vertices
	part.uv = uv
	part.texture = ATLAS
	part.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	part.material = _light
	part.self_modulate = tone
	part.z_index = _order+z
	node.add_child(part)
	return part

# A ordem do atlas é de pintura. Os ossos de trás podem preceder o
# sprite do próprio nó na árvore, inclusive o da cintura.
func _paint(node: Node2D) -> Sprite2D:
	return node.find_children("*","Sprite2D",false,false)[0]

func setup(j: Dictionary, hand_z: int) -> void:
	_chest = j.tronco
	_hem = j.capa_tras
	_order = hand_z-27
	_light = _paint(_chest).material
	for node in [j.tronco,j.ombro_dir,j.braco_dir,j.ombro_esq,j.braco_esq,j.capa_frente,j.quadril,j.pescoco,j.coxa_dir,j.coxa_esq,j.pontas_tecido]:
		_paint(node).hide()
	_lower_armor(j)
	# A gola e o peitoral pertencem ao tronco. O nó de pano continua
	# seguindo o vento calculado pelo rig, sem um segundo colar sobre a manga.
	var pivot := _chest.get_node("faixa_carmesim_tail_pivot") as Node2D
	_chest.get_node("faixa_carmesim_collar").hide()
	_paint(pivot).hide()
	var tail := _panel(pivot,"Ponta",Vector2(326,507),2,[
		50,550, 244,515, 311,429, 330,464, 325,513, 301,541, 284,589,
		224,669, 137,788, 57,825])
	tail.position=Vector2(-48,64)
	# Aba contínua entre a gola e a capa. A borda de baixo se prende ao
	# tecido que já recebe a mola de movimento da animação.
	_drape = _panel(_chest,"Manto",Vector2.ZERO,1,[
		246,814, 211,823, 198,844, 177,869, 132,891, 90,908,
		115,956, 204,939, 242,916, 278,880, 287,836])
	_seam = PackedVector2Array([Vector2(-64,-312),Vector2(-136,-287),Vector2(-170,-157),
		Vector2(-205,-52),Vector2(-238,27),Vector2(-290,122),Vector2(-296,260),
		Vector2(-177,284),Vector2(2,225),Vector2(28,76),Vector2(-39,-170)])
	_drape.polygon = _seam
	var colors := PackedColorArray()
	for i in _seam.size():
		colors.append(Color(0.89,0.89,0.95,0.0 if i in [6,7,8] else 1.0))
	_drape.vertex_colors = colors
	var mantle := _panel(_chest,"Costas",TORSO,14,[
		487,354, 495,347, 514,357, 543,375, 565,392,
		606,410, 613,439, 564,429, 514,386])
	mantle.self_modulate = Color(0.77,0.67,0.74)
	mantle.polygon = PackedVector2Array([Vector2(-132,-280),Vector2(-106,-314),
		Vector2(-70,-293),Vector2(-14,-236),Vector2(-67,-173),
		Vector2(-100,-167),Vector2(-136,-121),Vector2(-149,-185),Vector2(-147,-241)])
	_panel(_chest,"Colete",TORSO,15,[
		479,377, 520,388, 533,385, 628,391, 631,515, 623,558, 630,597,
		641,643, 635,680, 453,681, 437,630, 447,608, 432,576, 406,527,
		425,495, 435,464, 461,445, 478,420])
	_panel(_chest,"Gola",TORSO,16,[
		393,290, 452,263, 487,267, 512,258, 538,279, 571,303, 590,306,
		603,304, 664,333, 642,356, 633,376, 651,410, 635,449, 653,486,
		715,535, 789,570, 785,620, 714,558, 678,534, 684,599, 662,561, 652,575,
		643,536, 625,518, 596,480, 584,449, 548,437, 502,403, 481,383, 462,353, 434,334, 406,324])
	# Sobreposição curta entre as placas móveis e a cintura. A antiga
	# textura da coxa continha uma grade opaca na região sob o cinto.
	# Na pintura de prontidão o fio está acima da cintura. Usar a pose
	# correspondente nas coxas evita uma segunda espada sobre as grevas.
	var back := _panel(j.coxa_dir,"PlacaDireita",Vector2(495,877),10,[
		447,789, 508,786, 548,840, 534,902, 523,935, 485,983, 482,1039,
		439,1065, 377,1040, 388,994, 416,940, 421,894])
	back.texture = READY
	var lead := _panel(j.coxa_esq,"PlacaEsquerda",Vector2(631,864),7,[
		566,801, 621,755, 697,785, 723,892, 739,983,
		693,1026, 658,1036, 612,970, 597,913])
	lead.texture = READY
	lead.rotation = 0.13
	var padding := _panel(j.quadril,"Forro",Vector2(574,695),13,[
		474,738, 651,718, 678,800, 663,837, 619,905, 565,936, 511,918, 451,855])
	padding.texture = READY
	_panel(j.quadril,"Cinto",Vector2(530,665),16,[
		444,637, 550,649, 641,649, 647,689, 675,715, 683,771,
		625,753, 618,780, 593,792, 571,860, 514,818, 486,787, 421,780,
		401,774, 404,724, 419,691, 427,658])
	var metal := [299,390, 367,323, 405,326, 431,333, 459,353, 478,385,
		479,409, 468,432, 452,445, 420,450, 407,462, 397,480,
		380,477, 334,475, 320,470, 329,445, 315,437]
	var sleeve := [328,418, 471,410, 475,451, 461,483, 439,506, 417,522,
		408,564, 400,589, 369,600, 321,585, 305,551, 319,526, 322,510, 316,505]
	near_sleeve = _panel(_chest,"Manga",SHOULDER,22,sleeve)
	near_plate = _panel(_chest,"Ombreira",SHOULDER,23,metal)
	# O rosto conserva o primeiro plano quando a bainha da ombreira sobe.
	for piece in [j.cabeca,j.rosto_olhos,j.franja]:
		_paint(piece).z_index += 6
	var shade := Color(0.71,0.78,0.93)
	far_sleeve = _panel(_chest,"MangaInterna",SHOULDER,3,sleeve,shade)
	far_plate = _panel(_chest,"OmbreiraInterna",SHOULDER,4,metal,shade)
	fastening()

# Manter o contorno original das grevas quando as pernas se separam.
# As joelheiras cobrem a junção móvel, sem as sobras de tecido pintadas
# no mesmo retângulo das canelas.
func _lower_armor(j: Dictionary) -> void:
	var front := _panel(j.perna_esq,"GrevaEsquerda",Vector2(122,37),8,[
		84,25, 141,17, 164,63, 167,108, 157,180, 206,313,
		201,350, 125,350, 118,289, 94,229, 73,177, 80,149, 77,115, 89,89])
	front.texture = _paint(j.perna_esq).texture
	var back := _panel(j.perna_dir,"GrevaDireita",Vector2(114,24),11,[
		69,10, 165,8, 179,53, 154,99, 153,122, 126,157, 91,255,
		81,311, 5,311, 13,265, 28,206, 30,161, 43,119, 57,97, 56,78])
	back.texture = _paint(j.perna_dir).texture
	_paint(j.perna_esq).hide()
	_paint(j.perna_dir).hide()
	var knee := _panel(j.perna_esq,"JoelhoEsquerdo",Vector2(781,1000),9,[
		715,1009, 735,988, 751,999, 791,962, 807,951, 829,991,
		826,1038, 811,1092, 755,1071, 753,1055, 720,1047, 724,1035])
	knee.texture = READY
	var cap := _panel(j.perna_dir,"JoelhoDireito",Vector2(385,1038),12,[
		311,1086, 348,1048, 346,998, 363,1018, 437,1002, 467,1066,
		452,1075, 445,1100, 420,1124, 374,1139, 346,1101, 343,1081])
	cap.texture = READY
	var train := _panel(_hem,"Cauda",Vector2(379,244),0,[
		0,585, 179,425, 233,460, 369,491, 569,554, 661,697,
		672,747, 610,716, 602,748, 553,698, 565,728, 479,700, 451,695, 446,735,
		365,784, 376,752, 308,808, 276,772, 256,691, 259,912, 8,933])
	train.texture = _paint(_hem).texture
	_train = train
	_rest_train = train.polygon
	var tint := PackedColorArray()
	for point in train.uv:
		var fade := smoothstep(474.0,633.0,point.x)*smoothstep(647.0,734.0,point.y)
		tint.append(Color(1,1,1,1.0-0.94*fade))
	train.vertex_colors = tint
	_paint(_hem).hide()

func fastening(billow: float = 0.0) -> void:
	# O ombro permanece preso. As duas pontas da cauda respondem
	# à freada com amplitudes diferentes e voltam à pose de repouso.
	var hem := _rest_train.duplicate()
	for i in hem.size():
		var pt := _rest_train[i]
		var weight := smoothstep(255.0,631.0,pt.y)
		hem[i] += Vector2(-42.0, -28.0 + pt.x*0.09)*weight*billow
	_train.polygon = hem
	var cloth := _chest.global_transform.affine_inverse()*_hem.global_transform
	_seam[5] = cloth*Vector2(-194,195)
	_seam[4] = _seam[3].lerp(_seam[5],0.55)+Vector2(14,0)
	_seam[6] = cloth*Vector2(-237,340)
	_seam[7] = cloth*Vector2(-115,388)
	_seam[8] = cloth*Vector2(85,360)
	_drape.polygon = _seam

func solve(j: Dictionary, t: float, two_handed: bool, heavy: bool, grip_axis: Vector2) -> void:
	var near: Vector2 = j.ombro_dir.position
	var far: Vector2 = j.ombro_esq.position
	# A clavícula avança menos que a articulação de alcance. Repartir a
	# diferença entre os dois segmentos mantém o cotovelo preso à manga.
	var seat := Vector2(-120,-250)+(near-Vector2(-120,-250))*Vector2(0.47,0.42)
	var lift := 1.0-smoothstep(-200.0,-13.0,_chest.to_local(j.antebraco_dir.global_position).y)
	seat += Vector2(-9,49)*lift
	var inside := Vector2(110,-240)+(far-Vector2(112,-240))*0.36
	var turn := smoothstep(0.389,0.478,t)*(1.0-smoothstep(0.634,0.796,t))
	var brake := smoothstep(0.48,0.58,t)*(1.0-smoothstep(0.659,0.786,t))
	var r := _chest.to_local(j.antebraco_dir.global_position)+(seat-near)*0.5
	var l := _chest.to_local(j.antebraco_esq.global_position)+(inside-far)*0.5
	r += Vector2(-2,-40)*turn + Vector2(18,-24)*brake
	l += Vector2(43,-8)*brake
	if two_handed:
		# A mão da guarda conduz o corte. Deixar o pomo passar por baixo
		# do cotovelo próximo, inclusive quando o fio cruza a horizontal.
		var front := _chest.to_local(j.mao_dir.global_position)
		var rear := _chest.to_local(j.mao_esq.global_position)
		var steel := _chest.global_transform.affine_inverse().basis_xform(grip_axis).normalized()
		var extend := smoothstep(0.355 if heavy else 0.232,0.443 if heavy else 0.391,t)*(1.0-smoothstep(0.774,0.962,t))
		var carry := smoothstep(0.488,0.641,t)
		var radius := clampf(front.distance_to(r),238.0,263.0)
		var ease := smoothstep(0.411,0.469,t)*(1.0-smoothstep(0.484,0.569,t))
		var pitch := lerpf(0.552,0.633,carry) if heavy else 0.512
		var forearm := steel.rotated(pitch-(0.094 if heavy else 0.052)*ease)
		r = r.lerp(front-forearm*radius,extend)
		# A clavícula acompanha a extensão. Evita esticar a manga e
		# deixa espaço para o rosto, que segue olhando para o alvo.
		seat += (r-seat).limit_length(44.0)*smoothstep(227,320,r.distance_to(seat))*extend
		# A mão do pomo puxa para baixo e para dentro. O cotovelo de
		# trás volta primeiro, antes da abertura dos dedos.
		var draw := smoothstep(0.479,0.584,t)*(1.0-smoothstep(0.748,0.865,t))
		var tuck := smoothstep(0.578,0.774,t)
		var support := steel.rotated(lerpf(-0.71,-0.97,tuck) if heavy else -1.06)
		l = l.lerp(rear-support*(lerpf(191.0,157.0,tuck) if heavy else 181.0),draw)
		# O cotovelo de apoio se acomoda junto às costelas.
		var release := smoothstep(0.758,0.896,t)*(1.0-smoothstep(0.891,1.016,t))
		l = l.lerp(Vector2(76,-44),release)
	elbow_r = _place(near_plate,near_sleeve,seat,r,false)
	elbow_l = _place(far_plate,far_sleeve,inside,l,true)
	if two_handed:
		# Só o braço roda até o fim. A ombreira desliza sobre a manga.
		near_plate.rotation += 0.31*smoothstep(0.390,0.465,t)*(1.0-smoothstep(0.514,0.633,t))

func _place(plate: Polygon2D, sleeve: Polygon2D, socket: Vector2, hinge: Vector2, mirrored: bool) -> Vector2:
	var dir := hinge-socket
	var paint := ELBOW-SHOULDER
	var side := -1.0 if mirrored else 1.0
	var turn := dir.angle()-Vector2(paint.x*side,paint.y).angle()
	var width := 0.89 if mirrored else 1.0
	plate.transform=Transform2D(turn,Vector2(side*width,1),0,socket)
	var frame := Transform2D(dir.angle(),Vector2(dir.length()/paint.length(),side*width),0,socket)
	sleeve.transform=frame*Transform2D(-paint.angle(),Vector2.ZERO)
	return _chest.to_global(hinge)

