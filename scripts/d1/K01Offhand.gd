extends Node2D
## Mão de apoio de Kaelen. As falanges giram ao redor dos nós da luva.
## UVs em pixels da pintura da mão fechada, origem do conjunto no pulso.
const WRIST := Vector2(119,33)
const DOWN := Vector2(-46,73)
const ROOTS := [Vector2(42,87),Vector2(53,96),Vector2(63,106),Vector2(72,119)]
const HINGES := [Vector2(30,100),Vector2(39,108),Vector2(48,119),Vector2(63,137)]
var _palm: Polygon2D
var _thumb: Polygon2D
var _base: Array[Polygon2D] = []
var _tips: Array[Polygon2D] = []

func _piece(src: Sprite2D, id: String, coords: Array) -> Polygon2D:
	var part := Polygon2D.new()
	part.name = id
	part.texture = preload("res://assets/k01/kaelen_mao_esq_pomo.png")
	part.material = src.material
	part.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	var uv := PackedVector2Array()
	for i in range(0,coords.size(),2):
		uv.append(Vector2(coords[i],coords[i+1]))
	part.polygon = uv
	part.uv = uv
	add_child(part)
	return part

func setup(src: Sprite2D) -> void:
	name = "K01_Soltura"
	hide()
	_palm = _piece(src,"Palma",[36,91,48,76,60,65,76,56,93,37,102,17,117,12,
		146,22,160,49,150,66,130,77,119,95,109,124,99,138,83,154,71,145,
		65,128,59,121,43,107,36,98])
	_base.append(_piece(src,"Minimo",[24,97,28,92,43,81,48,86,45,95,35,107,28,105]))
	_tips.append(_piece(src,"PontaMinimo",[25,95,35,101,30,119,16,117,14,111,19,102]))
	_base.append(_piece(src,"Anelar",[31,105,38,98,53,88,60,95,55,106,45,116,35,113]))
	_tips.append(_piece(src,"PontaAnelar",[32,103,45,110,42,133,33,136,23,131,24,121]))
	_base.append(_piece(src,"Medio",[42,116,52,104,62,98,68,105,62,119,54,127,46,126]))
	_tips.append(_piece(src,"PontaMedio",[43,114,56,121,55,149,41,152,35,143,36,136]))
	_base.append(_piece(src,"Indicador",[54,134,64,116,72,111,79,118,76,132,70,141,60,141]))
	_tips.append(_piece(src,"PontaIndicador",[55,132,70,135,75,157,62,165,53,159]))
	_thumb = _piece(src,"Polegar",[84,149,95,134,103,124,110,107,109,86,123,82,
		129,102,130,119,121,133,116,146,92,163,85,161])

# A seção transversal do punho gira em torno do eixo do antebraço.
# O segmento distal herda a posição 3D da articulação proximal.
func _project(p: Vector3, twist: float) -> Vector2:
	var v := p.rotated(Vector3.UP,twist)
	return Vector2(v.x,v.y)

func _local(p: Vector2) -> Vector2:
	return (p-WRIST).rotated(PI*0.5-DOWN.angle())

func _joint(part: Polygon2D, pivot: Vector2, parent: Vector3, basis: Basis, twist: float) -> void:
	var out := PackedVector2Array()
	var start := _local(pivot)
	for pt in part.uv:
		var v := _local(pt)-start
		out.append(_project(parent+basis*Vector3(v.x,v.y,0.0),twist))
	part.polygon = out

func pose(pulse: Vector2, direction: float, unit: float, release: float, layer: int, free_z: int) -> void:
	global_transform = Transform2D(direction-PI*0.5,Vector2.ONE*unit*0.79,0,pulse)
	var turn := smoothstep(0.04,1.0,release)
	var twist := -0.98*turn
	var palm_layer := layer-1 if release<0.28 else free_z
	_palm.z_index = palm_layer
	_joint(_palm,WRIST,Vector3.ZERO,Basis.IDENTITY,twist)
	for i in 4:
		# O mínimo perde contato primeiro. O indicador retém o pomo
		# por mais um instante, enquanto o punho se afasta.
		var unroll := smoothstep(i*0.075,0.74+i*0.075,release)
		var anchor := _local(ROOTS[i])
		var root := Vector3(anchor.x,anchor.y,0)
		var hinge := _local(HINGES[i])-anchor
		var first := Basis(Vector3.FORWARD,(0.19+0.025*i)*unroll)
		var phalanx := Basis(Vector3.RIGHT,0.34*unroll)*first
		var end := root+phalanx*Vector3(hinge.x,hinge.y,0)
		var curl := Basis(Vector3.RIGHT,0.33*unroll)*Basis(Vector3.BACK,0.42*unroll)
		var depth := layer+1 if unroll<0.38 else palm_layer
		_base[i].z_index = depth
		_tips[i].z_index = depth
		_joint(_base[i],ROOTS[i],root,phalanx,twist)
		_joint(_tips[i],HINGES[i],end,phalanx*curl,twist)
	var base := Vector2(116,92)
	var thumb := _local(base)
	_thumb.z_index = layer+1 if release<0.40 else palm_layer
	_joint(_thumb,base,Vector3(thumb.x,thumb.y,0),Basis(Vector3.BACK,-0.51*turn),twist)

