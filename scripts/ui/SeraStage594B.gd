extends Node2D
## Sera no espaço do retrato. A ordem e o tempo dos efeitos pertencem ao voo
## real da carta em BattleView. Este nó não toca no estado de combate.
const ROOT := "res://assets/sera594b/"
const IDLE := "idle_principal"
const HURT := "dano_medio"
const VEIL := "sera_veil_flame"
const FADE := preload("res://assets/sera594b/portrait.gdshader")
const VIOLET := preload("res://assets/sera594b/arcane_circle_violet.png")
const CRIMSON := preload("res://assets/sera594b/arcane_circle_crimson.png")
const AEGIS := preload("res://assets/sera594b/sigil_aegis_cloak.png")
const ECLIPSE := preload("res://assets/sera594b/sigil_eclipse_corona.png")
const ORB := preload("res://assets/sera594b/orb_violet.png")
const RED_ORB := preload("res://assets/sera594b/orb_crimson.png")

var current := IDLE
var frame := 0
var _clips: Dictionary = {}
var _textures: Dictionary = {}
var _pending: Array[String] = []
var _loading := ""
var _failed := false
var _flight: Dictionary = {}
var _fallback: Dictionary = {}
var _clock := 0.0
var _hurt_pending := false
var _sprite := Sprite2D.new()
var _sigil := Sprite2D.new()
var _orb := Sprite2D.new()
var _fade := ShaderMaterial.new()
var _enabled := false

func _ready() -> void:
	hide()
	_sprite.centered = false
	_sprite.region_enabled = true
	_sprite.region_filter_clip_enabled = true
	_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_fade.shader = FADE
	_sprite.material = _fade
	add_child(_sprite)
	for fx in [_sigil, _orb]:
		fx.hide()
		add_child(fx)
	var path := ROOT + "clips.json"
	if not FileAccess.file_exists(path):
		return
	var data = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not data is Dictionary:
		return
	_clips = data
	# Aquecer o repouso, o ataque inicial e depois o restante da formação.
	var order: Array = [IDLE, VEIL, HURT]
	for key in _clips:
		if not order.has(key):
			order.append(key)
	for key in order:
		if _clips.has(key):
			for page in _clips[key].pages:
				_pending.append(String(page))

func _exit_tree() -> void:
	# Finalizar no máximo uma solicitação pendente ao abandonar a sala.
	if not _loading.is_empty():
		ResourceLoader.load_threaded_get(ROOT + _loading)
	_flight = {}
	_fallback = {}

# A mão pode mudar antes de todos os atlas chegarem. Nunca esperar uma página
# no clique. O modo anterior cobre a jogada inteira caso o clipe ainda falte.
func prioritize(hand: Array) -> void:
	if _pending.is_empty():
		return
	var first: Array[String] = []
	for card in hand:
		var id := String(card.get("id", ""))
		if _clips.has(id) and not first.has(id):
			first.append(id)
	first.push_front(IDLE)
	first.reverse()
	for id in first:
		if not _clips.has(id):
			continue
		var pages: Array = _clips[id].pages
		for i in range(pages.size() - 1, -1, -1):
			var index := _pending.find(pages[i])
			if index >= 0:
				_pending.push_front(_pending.pop_at(index))

func _poll_page() -> void:
	if not _loading.is_empty():
		var path := ROOT + _loading
		if ResourceLoader.load_threaded_get_status(path) == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			return
		var tex := ResourceLoader.load_threaded_get(path) as Texture2D
		if tex != null:
			_textures[_loading] = tex
		else:
			_failed = true
		_loading = ""
	if _pending.is_empty():
		return
	var page := String(_pending.pop_front())
	if ResourceLoader.exists(ROOT + page) and ResourceLoader.load_threaded_request(ROOT + page, "Texture2D") == OK:
		_loading = page
	else:
		_failed = true

func all_ready() -> bool:
	return not _failed and not _clips.is_empty() and _pending.is_empty() and _loading.is_empty()

func _ready_clip(id: String) -> bool:
	if not _clips.has(id):
		return false
	for page in _clips[id].pages:
		if not _textures.has(page):
			return false
	return true

func cue(id: String, key: String) -> int:
	return int(_clips[id][key])

func _point(values: Array) -> Vector2:
	return Vector2(float(values[0]), float(values[1]))

func _palm(id: String, index: int) -> Vector2:
	var cell: Array = _clips[id].frames[index]
	return Vector2(float(cell[3]), float(cell[4]))

func release_position() -> Vector2:
	return to_global(_palm(current, cue(current, "release")))

func _show_frame(index: int, source: String = "") -> void:
	var clip: Dictionary = _clips[current if source.is_empty() else source]
	frame = clampi(index, 0, clip.frames.size() - 1)
	var cell: Array = clip.frames[frame]
	var tex: Texture2D = _textures[clip.pages[int(cell[0])]]
	_sprite.texture = tex
	_sprite.region_rect = Rect2(Vector2(cell[1], cell[2]), _point(clip.size))
	_sprite.offset = -_point(clip.pivot)

func _set_clip(id: String) -> void:
	current = id
	_clock = 0.0
	_show_frame(0)

func place(box: Vector2, reduced: bool, focus: float, dim: float, flash: float, hit: bool) -> void:
	if not reduced:
		_poll_page()
	if not _fallback.is_empty() and _fallback.phase not in ["prep", "flight"]:
		_fallback = {}
	var active := not reduced and _fallback.is_empty() and box.y > 8.0 and (_enabled or _ready_clip(IDLE))
	if not active:
		_flight = {}
		_enabled = false
		_hurt_pending = false
		hide()
		return
	if not _enabled:
		_enabled = true
		_set_clip(IDLE)
		show()
	if hit:
		_hurt_pending = true
	# Mesmo pivô de pés em todos os quadros, com enquadramento de busto.
	var zoom := box.y / 213.0
	scale = Vector2.ONE * zoom
	position = Vector2(box.x * 0.5, 2.0) + Vector2(42, 418) * zoom
	_fade.set_shader_parameter("exposure", dim + focus * 0.08)
	_fade.set_shader_parameter("flash", flash)

func begin(id: String, flight: Dictionary) -> bool:
	if not _enabled or not _ready_clip(id):
		_fallback = flight
		return false
	_fallback = {}
	flight["sera_cast"] = true
	_flight = flight
	_set_clip(id)
	var release := cue(id, "release")
	# O impulso longo ocupa a preparação. A magia viaja durante a fase de voo.
	flight.dur = maxf(float(flight.dur), clampf(release / 138.0, 0.32, 0.64))
	flight.flight_dur = clampf((cue(id, "impact") - release) / 72.0, 0.19, 0.31)
	_sigil.texture = _seal(id)
	_orb.texture = RED_ORB if id in ["sera_nightmare_lance", "sera_crimson_eclipse"] else ORB
	_sigil.modulate = Color(0.52, 1.0, 0.9) if id == "dark_tide_whisper" else Color.WHITE
	_orb.modulate = _sigil.modulate
	_charge(0.0)
	return true

static func _seal(id: String) -> Texture2D:
	match id:
		"sera_occult_cloak": return AEGIS
		"sera_crimson_eclipse": return ECLIPSE
		"sera_nightmare_lance": return CRIMSON
		_: return VIOLET

# O selo que envolve a carta na preparação reaparece no alvo ao contato.
static func draw_seal(canvas: Control, flight: Dictionary) -> void:
	if not flight.get("sera_cast", false):
		return
	var phase := String(flight.phase)
	if phase == "flight":
		return
	var t := clampf(flight.t, 0.0, 1.0)
	var id := String(flight.card_id)
	var seal := _seal(id)
	var tint := Color(0.52, 1.0, 0.9) if id == "dark_tide_whisper" else Color.WHITE
	var diameter := 0.0
	var points: Array = []
	if phase == "prep":
		var face := flight.get("face_node") as Control
		if not is_instance_valid(face):
			return
		points.append(face.position + face.size * 0.5)
		diameter = face.size.y * face.scale.y * (1.03 + 0.38 * smoothstep(0.0, 0.8, t))
		tint.a = 0.92 * sin(PI * t)
	else:
		points = flight.aoe_targets if flight.category == "aoe" else [flight.seal_target]
		diameter = 92.0 + 92.0 * (1.0 - pow(1.0 - t, 3))
		tint.a = 0.95 * (1.0 - smoothstep(0.18, 1.0, t))
	var side := Vector2.ONE * diameter
	for p in points:
		canvas.draw_set_transform(p, t * 1.4)
		canvas.draw_texture_rect(seal, Rect2(-side * 0.5, side), false, tint)
	canvas.draw_set_transform(Vector2.ZERO)

func _charge(amount: float) -> void:
	var p := _palm(current, frame)
	_sigil.position = p
	_orb.position = p
	_sigil.visible = amount > 0.01
	_orb.visible = _sigil.visible
	_sigil.scale = Vector2.ONE * (26.0 + 44.0 * amount) / _sigil.texture.get_width()
	_orb.scale = Vector2.ONE * (9.0 + 30.0 * amount) / _orb.texture.get_width()
	_sigil.rotation = frame * 0.031
	_sigil.modulate.a = 0.9 * amount
	_orb.modulate.a = amount

func advance(dt: float) -> void:
	if not _enabled:
		_sigil.hide()
		_orb.hide()
		return
	if not _flight.is_empty():
		var phase := String(_flight.phase)
		var t := clampf(float(_flight.t), 0.0, 1.0)
		var release := cue(current, "release")
		var impact := cue(current, "impact")
		if phase == "prep":
			_show_frame(roundi(t * release))
			_charge(smoothstep(0.12, 0.94, t))
		elif phase == "flight":
			_show_frame(release + floori(t * (impact - release)))
			_charge(1.0 - smoothstep(0.0, 0.55, t))
		else:
			_show_frame(impact)
			_charge(0.0)
			_flight = {}
			_clock = 0.0
		return
	if _hurt_pending and _ready_clip(HURT):
		_hurt_pending = false
		_set_clip(HURT)
	_clock += dt
	var clip: Dictionary = _clips[current]
	var count: int = clip.frames.size()
	if current == IDLE:
		_show_frame(int(_clock * float(clip.fps)) % count)
		return
	var start := 0 if current == HURT else cue(current, "impact")
	var duration := 0.54 if current == HURT else 0.32
	if _clock >= duration:
		_set_clip(IDLE)
	elif current == "sera_occult_cloak" or current == "sera_abyss_pact":
		# As duas saídas terminam com as mãos erguidas. Recolher os braços
		# pelo gesto de defesa em vez de saltar direto para o repouso.
		var u := _clock / duration
		if u > 0.4 and _ready_clip("sera_occult_cloak"):
			var recovery := "sera_occult_cloak"
			_show_frame(roundi((1.0 - smoothstep(0.4, 1.0, u)) * (_clips[recovery].frames.size() - 1)), recovery)
		else:
			_show_frame(start + floori((count - start) * minf(u / 0.4, 1.0)))
	else:
		_show_frame(start + floori((count - start) * _clock / duration))
