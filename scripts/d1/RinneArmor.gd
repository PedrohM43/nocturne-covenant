extends RefCounted
## Os recortes permanecem filhos dos 28 ossos da Rinne. Os centros do
## cotovelo, da luva e da guarda são medidos na prancha original de 1254 px.
const GEAR = preload("res://assets/d1/stage/rinne/rinne_armadura.png")
const CLOTH = preload("res://assets/d1/stage/rinne/rinne_capa_acetada.png")
const CAST_GUARD = preload("res://assets/d1/stage/rinne/27_escudo.png")
const TIP := Vector2(252,491)
const GRIP := Vector2(17.464,32.164)
const SLEEVE := Rect2(545,115,298,504)
const SHOULDER := Rect2(92,155,397,389)
const BRACER := Rect2(146,628,250,536)
const HAND := Rect2(478,734,419,328)
const BLADE := Rect2(925,4,292,1240)
const DRAPE_PIN := Vector2(858,60)
const DRAPE_SCALE := Vector2(0.51,0.615)

var _j: Dictionary
var _sprites := {}
var _cape: Polygon2D
var _flat := PackedVector2Array()
var _deformed := false
var _cast_cape: Polygon2D
var _cast_guard: Sprite2D
# Fixações no ombro esquerdo das oito poses de conjuração.
const PINS := [Vector2(164,198),Vector2(152,266),Vector2(142,170),Vector2(158,190),
	Vector2(149,188),Vector2(132,183),Vector2(158,202),Vector2(169,185)]
# Correção do caimento da barra em relação ao ombro, em pixels da pose.
const CAST_HEM := [Vector2(5,9),Vector2(-11,-59),Vector2(10,37),Vector2(17,17),
	Vector2(0,-6),Vector2(6,0),Vector2(0,-18),Vector2(8,-2)]

func _piece(bone: String, rect: Rect2, pivot: Vector2, fit: Vector2, angle: float) -> Sprite2D:
	var sp: Sprite2D = _sprites[bone]
	var cut := AtlasTexture.new()
	cut.atlas = GEAR
	cut.region = rect
	cut.filter_clip = true
	sp.texture = cut
	sp.position = Vector2.ZERO
	sp.offset = rect.position - pivot
	sp.rotation = angle
	sp.scale = fit
	return sp

func setup(bones: Dictionary) -> void:
	_j = bones
	for key in _j:
		for node in _j[key].get_children():
			if node is Sprite2D:
				_sprites[key] = node
				break
	for side in ["dir","esq"]:
		var near: bool = side == "dir"
		var shoulder := _piece("ombro_"+side, SHOULDER, Vector2(293,290),
			Vector2(0.43,0.41) if near else Vector2(-0.39,0.38),0)
		var sleeve := _piece("braco_"+side, SLEEVE, Vector2(681,194), Vector2(0.37,0.57),0)
		# A borda da ombreira cobre o topo da manga inclusive na extensão.
		sleeve.z_index = shoulder.z_index
		shoulder.z_index += 1
		var wrist: Vector2 = _j["mao_escudo_dir" if near else "mao_esq"].position
		_piece("antebraco_"+side, BRACER, Vector2(270,726),
			Vector2(0.406,wrist.length()/358.0),wrist.angle()-PI/2.0)
	_piece("mao_escudo_dir", HAND, Vector2(665,896),Vector2(0.21,0.21),0)
	# A palma fica presa ao pulso. A lâmina pode girar dentro da pegada,
	# sempre com o centro do cabo sob os dedos.
	var handle := Vector2(742,896) - Vector2(577,918)
	_piece("mao_esq",HAND,Vector2(577,918),Vector2.ONE*GRIP.length()/handle.length(),GRIP.angle()-handle.angle())
	_j.espada.position = GRIP
	var steel := Vector2(1068,1220)-Vector2(1064,149)
	_piece("espada", BLADE, Vector2(1064,149),Vector2.ONE*TIP.length()/steel.length(),TIP.angle()-steel.angle())
	_build_cape()
	fit_arms()

func fit_arms() -> void:
	# A posição de cada manga usa as duas juntas reais, incluindo a
	# compensação aplicada ao cotovelo nos bloqueios e na respiração.
	for side in ["dir","esq"]:
		var shoulder: Node2D = _j["ombro_"+side]
		var arm: Node2D = _j["braco_"+side]
		var forearm: Node2D = _j["antebraco_"+side]
		var sp: Sprite2D = _sprites["braco_"+side]
		sp.position = arm.transform.affine_inverse() * Vector2.ZERO
		var line := forearm.position - sp.position
		sp.rotation = line.angle() - PI*0.5
		sp.scale.y = line.length()/328.0
		# A chapa desliza sobre a manga em vez de virar junto com o braço.
		_sprites["ombro_"+side].rotation = -0.24 * shoulder.rotation
		var wrist: Node2D = _j.mao_escudo_dir if side == "dir" else _j.mao_esq
		var bracer: Sprite2D = _sprites["antebraco_"+side]
		bracer.rotation = wrist.position.angle() - PI*0.5
		bracer.scale.y = wrist.position.length()/358.0

func _build_cape() -> void:
	var old: Sprite2D = _sprites.capa_tras
	old.hide()
	_cape = Polygon2D.new()
	_cape.name = "Mantle"
	_cape.texture = CLOTH
	_cape.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_cape.material = old.material
	_cape.z_index = old.z_index
	_j.capa_tras.add_child(_cape)
	var uv := PackedVector2Array()
	var cells := []
	for y in 4:
		for x in 3:
			var p := CLOTH.get_size() * Vector2(x/2.0,y/3.0)
			uv.append(p)
			_flat.append((p - DRAPE_PIN) * DRAPE_SCALE)
			var i := 3*y+x
			if y > 0 and x > 0:
				cells.append(PackedInt32Array([i-4,i-3,i,i-1]))
	_cape.polygon = _flat
	_cape.uv = uv
	_cape.polygons = cells

func drape(deltas: PackedVector2Array, influence: float) -> void:
	var points := _flat.duplicate()
	for i in deltas.size():
		points[i+3] += deltas[i].rotated(-_j.capa_tras.rotation-_j.tronco.rotation) * influence
	_cape.polygon = points
	_deformed = true

# A silhueta pintada oculta a armadura articulada. Reutilizamos a malha
# da capa atrás dela com a primeira fileira presa aos ombros. A onda
# percorre as demais fileiras com atraso progressivo até a barra.
func follow_cast(pose: Sprite2D, cell: int, t: float, ratio: float) -> void:
	if _cast_cape == null:
		_cast_cape = _cape.duplicate() as Polygon2D
		_cast_cape.name = "MantleCast"
		_cast_cape.show_behind_parent = true
		_cast_cape.z_index = -1
		pose.add_child(_cast_cape)
		_cast_guard = Sprite2D.new()
		_cast_guard.name = "BastionShield"
		_cast_guard.texture = CAST_GUARD
		_cast_guard.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		pose.add_child(_cast_guard)
	var age: float = pose.get("bastion_age")
	var surface: Vector2 = pose.get("bastion_surface")
	var raise_guard := smoothstep(-0.098,0.0,age)
	var recoil := smoothstep(0.0,0.046,age) - smoothstep(0.050,0.16,age)
	var fade := 1.0-smoothstep(0.11,0.235,age)
	# Projeção do escudo do equipamento sobre o cristal. A mão desenhada
	# continua livre para conjurar. O recuo acompanha a onda de contato.
	_cast_guard.visible = raise_guard*fade > 0.002
	_cast_guard.position = surface
	_cast_guard.rotation_degrees = lerpf(-14.0,-4.0,raise_guard) + 6.0*recoil
	_cast_guard.scale = Vector2.ONE * (0.46 + 0.15*raise_guard - 0.025*recoil)
	_cast_guard.modulate = Color(1.38,1.16,0.82,0.51*raise_guard*fade)
	_cast_cape.position = PINS[cell - 1] - pose.region_rect.position
	_cast_cape.scale = Vector2.ONE * ratio
	var points := _flat.duplicate()
	for row in range(1,4):
		var depth := row / 3.0
		var lag := 0.027*row
		var u := t-lag
		var draw := smoothstep(0.042,0.136,u)-smoothstep(0.142,0.29,u)
		var push := smoothstep(-0.128,0.015,age-lag)-smoothstep(0.026,0.235,age-lag)
		var settle := smoothstep(0.142,0.243,age-lag)-smoothstep(0.25,0.382,age-lag)
		for col in 3:
			var edge := (1.0 - col*0.26)*depth
			var wake := 0.38*draw + push - 0.21*settle
			# A barra atrasa o movimento do ombro e sobe com o impulso.
			# A primeira fileira não recebe deslocamento.
			var follow: Vector2 = CAST_HEM[cell-1]*0.62/maxf(ratio,0.01)
			var fold := sin((age-lag)*24.0 - col*0.85)*push*12.0
			var lift := -78.0*wake*depth + 23.0*draw + fold
			points[3*row+col] += (Vector2(-114.0*wake,lift) + follow)*edge
	_cast_cape.polygon = points


func rest() -> void:
	if _deformed:
		_cape.polygon = _flat
		_deformed = false
