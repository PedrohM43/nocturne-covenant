extends Control
## A raiz recebe os cliques e o voo dirigido pelo combate. Só a face anima no foco.
signal picked()
signal hovered_changed(index: int, on: bool)
signal clicked(index: int)

const ART := "res://assets/d1/cards/"
const FACE := preload("res://scripts/d1/card_face.gdshader")
const SERIF := preload("res://assets/fonts/ebgaramond.ttf")
const CRYSTAL := preload(ART + "cristal_custo.png")
const PLAQUE := preload(ART + "placa_valor_inferior.png")
const NORMAL := preload(ART + "moldura_carta_normal.png")
const SELECTED := preload(ART + "moldura_carta_selecionada.png")
const CARD_SIZE := Vector2(216, 308)
const TINT := {
	"rinne_beacon_guard": Color("ffc56d"),
	"kaelen_iron_slash": Color("ff494b"),
	"sera_veil_flame": Color("dc65ff"),
	"rinne_calm_breath": Color("70dfff"),
	"kaelen_execution": Color("ff823e")
}
const LAYERS := {
	"background_tex": "fundo", "subject_tex": "foco", "foreground_tex": "frente",
	"spark_tex": "particulas", "emission_tex": "mascara_emissao"
}
const _TILT_ASP := 216.0 / 308.0
const _TILT_CAM_D := 3.8
const _TILT_MAX_RY := 0.21
const _TILT_MAX_RX := 0.15

# Reter apenas as camadas usadas pelas cinco cartas do duelo. A troca de
# turno não precisa voltar ao disco para mostrar a mesma ilustração.
static var _art_cache: Dictionary = {}
static var _tex_spark: Texture2D
static var _tex_orb: Texture2D
static var _tex_star: Texture2D
static var _tex_ring: Texture2D
static var _add_mat: CanvasItemMaterial
static var _active_transform_count := 0

var card_id: String = ""
var data: Dictionary = {}
var hand_index: int = -1
var hovered: bool = false
var selected: bool = false
var enabled: bool = true
var target_pos: Vector2 = Vector2.ZERO
var target_rot: float = 0.0
var target_scale: Vector2 = Vector2.ONE

var _face: Control
var _ui_layer: Control
var _cost_group: Control
var _plaque_group: Control
var _stress_group: Control
var _ink: ShaderMaterial
var _title: Label
var _cost: Label
var _ambient_particles: CPUParticles2D
var _focus_particles: CPUParticles2D
var _has_focus := false
var _playable := true
var _dir := Vector2.ZERO
var _tilt := Vector2.ZERO
var _rise := 0.0
var _shine := 0.0
var _phase := 0.0
var _dissolve := 0.0
var _flare := 0.0
var _shake_offset := 0.0
var _shake_tween: Tween
var _weight := FontVariation.new()
var _settings: Node
var _cost_base_center := Vector2.ZERO
var _plaque_base_center := Vector2.ZERO
var _stress_base_center := Vector2.ZERO

static func _art_file(path: String) -> Texture2D:
	if not _art_cache.has(path):
		_art_cache[path] = load(path)
	return _art_cache[path]

static func _on_transform_exiting() -> void:
	_active_transform_count = maxi(0, _active_transform_count - 1)

static func _get_add_mat() -> CanvasItemMaterial:
	if _add_mat == null:
		_add_mat = CanvasItemMaterial.new()
		_add_mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	return _add_mat

static func _get_spark_tex() -> Texture2D:
	if _tex_spark != null:
		return _tex_spark
	const S := 32
	var img := Image.create_empty(S, S, false, Image.FORMAT_RGBA8)
	var half := (S - 1) * 0.5
	for y in S:
		for x in S:
			var dx := (float(x) - half) / half
			var dy := (float(y) - half) / half
			var r := sqrt(dx * dx + dy * dy)
			var core := exp(-r * r * 5.8)
			var cross := exp(-absf(dx) * 8.5) * exp(-absf(dy) * 1.9) + exp(-absf(dy) * 8.5) * exp(-absf(dx) * 1.9)
			var a := clampf((core * 0.88 + cross * 0.34) * clampf(1.0 - r, 0.0, 1.0), 0.0, 1.0)
			img.set_pixel(x, y, Color(1.0, 1.0, 1.0, a))
	_tex_spark = ImageTexture.create_from_image(img)
	return _tex_spark

static func _get_orb_tex() -> Texture2D:
	if _tex_orb != null:
		return _tex_orb
	const S := 64
	var img := Image.create_empty(S, S, false, Image.FORMAT_RGBA8)
	var half := (S - 1) * 0.5
	for y in S:
		for x in S:
			var dx := (float(x) - half) / half
			var dy := (float(y) - half) / half
			var r := sqrt(dx * dx + dy * dy)
			var edge := clampf(1.0 - r, 0.0, 1.0)
			var a := clampf((exp(-r * r * 4.4) * 0.92 + exp(-r * r * 14.0) * 0.35) * edge * edge, 0.0, 1.0)
			img.set_pixel(x, y, Color(1.0, 1.0, 1.0, a))
	_tex_orb = ImageTexture.create_from_image(img)
	return _tex_orb

static func _get_star_tex() -> Texture2D:
	if _tex_star != null:
		return _tex_star
	const S := 64
	var img := Image.create_empty(S, S, false, Image.FORMAT_RGBA8)
	var half := (S - 1) * 0.5
	for y in S:
		for x in S:
			var dx := (float(x) - half) / half
			var dy := (float(y) - half) / half
			var r := sqrt(dx * dx + dy * dy)
			var edge := clampf(1.0 - r, 0.0, 1.0)
			var ray_h := exp(-absf(dy) * 14.0) * exp(-absf(dx) * 1.65)
			var ray_v := exp(-absf(dx) * 14.0) * exp(-absf(dy) * 1.65)
			var diag1 := exp(-absf(dx + dy) * 12.0) * exp(-absf(dx - dy) * 3.1)
			var diag2 := exp(-absf(dx - dy) * 12.0) * exp(-absf(dx + dy) * 3.1)
			var core := exp(-r * r * 9.0)
			var a := clampf((core * 0.95 + (ray_h + ray_v) * 0.65 + (diag1 + diag2) * 0.25) * edge, 0.0, 1.0)
			img.set_pixel(x, y, Color(1.0, 1.0, 1.0, a))
	_tex_star = ImageTexture.create_from_image(img)
	return _tex_star

static func _get_ring_tex() -> Texture2D:
	if _tex_ring != null:
		return _tex_ring
	const S := 96
	var img := Image.create_empty(S, S, false, Image.FORMAT_RGBA8)
	var half := (S - 1) * 0.5
	for y in S:
		for x in S:
			var dx := (float(x) - half) / half
			var dy := (float(y) - half) / half
			var r := sqrt(dx * dx + dy * dy)
			var band_val := exp(-pow((r - 0.74) * 11.5, 2.0))
			var inner_glow := exp(-pow((r - 0.62) * 6.5, 2.0)) * 0.35
			var edge := clampf((1.0 - r) * 6.0, 0.0, 1.0)
			var a := clampf((band_val + inner_glow) * edge, 0.0, 1.0)
			img.set_pixel(x, y, Color(1.0, 1.0, 1.0, a))
	_tex_ring = ImageTexture.create_from_image(img)
	return _tex_ring

static func _palette(id: String, owner_id: String = "") -> Dictionary:
	match id:
		"sera_veil_flame":
			return {"primary": Color("dc65ff"), "secondary": Color("ff3ea8"), "core": Color("fff0ff")}
		"kaelen_iron_slash":
			return {"primary": Color("ff494b"), "secondary": Color("ff9345"), "core": Color("fff0db")}
		"kaelen_execution":
			return {"primary": Color("ff823e"), "secondary": Color("ff2e3d"), "core": Color("fff5dc")}
		"rinne_beacon_guard":
			return {"primary": Color("ffc56d"), "secondary": Color("74e4ff"), "core": Color("fffbe6")}
		"rinne_calm_breath":
			return {"primary": Color("70dfff"), "secondary": Color("ffe29c"), "core": Color("ecffff")}
	match owner_id:
		"sera":
			return {"primary": Color("dc65ff"), "secondary": Color("ff3ea8"), "core": Color("fff0ff")}
		"kaelen":
			return {"primary": Color("ff494b"), "secondary": Color("ff8842"), "core": Color("fff0db")}
		"rinne":
			return {"primary": Color("ffc56d"), "secondary": Color("70dfff"), "core": Color("fffbe6")}
	var base: Color = TINT.get(id, Color("df9fff"))
	return {"primary": base, "secondary": base.lightened(0.25), "core": Color.WHITE}

static func _make_particle_gradient(pal: Dictionary, peak_alpha: float) -> Gradient:
	var grad := Gradient.new()
	grad.offsets = PackedFloat32Array([0.0, 0.18, 0.58, 1.0])
	var c_core: Color = pal["core"]
	var c_pri: Color = pal["primary"]
	var c_sec: Color = pal["secondary"]
	grad.colors = PackedColorArray([
		Color(c_core.r, c_core.g, c_core.b, 0.0),
		Color(c_core.r, c_core.g, c_core.b, peak_alpha),
		Color(c_pri.r, c_pri.g, c_pri.b, peak_alpha * 0.85),
		Color(c_sec.r, c_sec.g, c_sec.b, 0.0)
	])
	return grad

static func _make_ribbon_curve() -> Curve:
	var curve := Curve.new()
	curve.add_point(Vector2(0.0, 0.04))
	curve.add_point(Vector2(0.42, 0.42))
	curve.add_point(Vector2(0.86, 0.92))
	curve.add_point(Vector2(1.0, 1.0))
	return curve

static func _project_card_point(norm_pt: Vector2, tx: float, ty: float) -> Vector2:
	if absf(tx) < 0.0001 and absf(ty) < 0.0001:
		return norm_pt * CARD_SIZE
	var ry := clampf(tx, -1.15, 1.15) * _TILT_MAX_RY
	var rx := -clampf(ty, -1.15, 1.15) * _TILT_MAX_RX
	var cx := cos(rx)
	var sx := sin(rx)
	var cy := cos(ry)
	var sy := sin(ry)
	var ux := (norm_pt.x - 0.5) * _TILT_ASP
	var vy := norm_pt.y - 0.5
	var px := ux * cy + vy * (sy * sx)
	var py := vy * cx
	var pz := -ux * sy + vy * (cy * sx)
	var persp := _TILT_CAM_D / maxf(0.5, _TILT_CAM_D - pz)
	var screen_u := (px * persp) / _TILT_ASP + 0.5
	var screen_v := py * persp + 0.5
	return Vector2(screen_u * CARD_SIZE.x, screen_v * CARD_SIZE.y)

func _init(p_card_id: String = "", p_data: Dictionary = {}, p_index: int = -1) -> void:
	size = CARD_SIZE
	pivot_offset = CARD_SIZE * 0.5
	_weight.base_font = SERIF
	_weight.variation_opentype = {0x77676874: 660} # Eixo OpenType wght.
	hand_index = p_index
	card_id = p_card_id
	if not p_data.is_empty():
		var payload := p_data.duplicate()
		if not payload.has("id") and not p_card_id.is_empty():
			payload["id"] = p_card_id
		setup(payload)

func _ready() -> void:
	_settings = get_node_or_null("/root/GameState")
	_apply_particle_state(_is_reduced_motion())

func _exit_tree() -> void:
	if _shake_tween and _shake_tween.is_valid():
		_shake_tween.kill()
		_shake_tween = null
		_shake_offset = 0.0

func _is_reduced_motion() -> bool:
	return _settings != null and bool(_settings.get("reduced_motion"))

func _part(parent_node: Control, control: Control, rect: Rect2) -> void:
	control.mouse_filter = Control.MOUSE_FILTER_IGNORE
	control.position = rect.position
	control.size = rect.size
	parent_node.add_child(control)

func _make_label(parent_node: Control, content: String, rect: Rect2, pixels: int, color: Color, serif := true) -> Label:
	var label := Label.new()
	label.text = content
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	if serif:
		label.add_theme_font_override("font", _weight)
	label.add_theme_font_size_override("font_size", pixels)
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_outline_color", Color("0c0713"))
	label.add_theme_constant_override("outline_size", 5 if pixels > 24 else 4)
	label.add_theme_constant_override("line_spacing", -3)
	label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.84))
	label.add_theme_constant_override("shadow_offset_x", 0)
	label.add_theme_constant_override("shadow_offset_y", 2)
	_part(parent_node, label, rect)
	return label

func _make_ornament(parent_node: Control, texture: Texture2D, rect: Rect2) -> TextureRect:
	var plate := TextureRect.new()
	plate.texture = texture
	plate.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	plate.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_part(parent_node, plate, rect)
	return plate

func _build_ui_elements(target_layer: Control, card: Dictionary, record_refs: bool) -> void:
	var cost_wrap := Control.new()
	var cost_rect := Rect2(-4, 0, 41, 69)
	_part(target_layer, cost_wrap, cost_rect)
	_make_ornament(cost_wrap, CRYSTAL, Rect2(2, 0, 37, 69))
	var cost_lbl := _make_label(cost_wrap, str(card.get("cost", 0)), Rect2(0, 7, 41, 52), 34, Color.WHITE)

	var heading := String(card.get("name", "")).to_upper()
	var split := heading.rfind(" ")
	if split != -1:
		heading = heading.left(split) + "\n" + heading.substr(split + 1)
	var title_lbl := _make_label(target_layer, heading, Rect2(36, 17, 166, 53), 21, Color("fff3da"))

	var shield := int(card.get("shield", 0))
	var value := "+" + str(shield) if shield > 0 else str(card.get("damage", 0))
	var plaque_wrap := Control.new()
	var plaque_rect := Rect2(74, 243, 68, 65)
	_part(target_layer, plaque_wrap, plaque_rect)
	_make_ornament(plaque_wrap, PLAQUE, Rect2(1, 0, 66, 65))
	_make_label(plaque_wrap, value, Rect2(0, 8, 68, 46), 29, Color("fff4db"))

	var stress_wrap: Control = null
	var group := int(card.get("stress_all", 0))
	var amount := group if group != 0 else int(card.get("stress", 0))
	if amount != 0:
		var color := Color("97edff") if amount < 0 else Color("ffb1db")
		var caption := "%+d estresse" % amount
		if group != 0:
			caption += " grupo"
		var width := 164 if group != 0 else 118
		var strip := Rect2(108.0 - width * 0.5, 219.0, float(width), 24.0)
		stress_wrap = Control.new()
		_part(target_layer, stress_wrap, strip)
		var bg := Panel.new()
		var style := StyleBoxFlat.new()
		style.bg_color = Color(0.035, 0.02, 0.06, 0.90)
		style.set_corner_radius_all(10)
		style.set_border_width_all(1)
		style.border_color = Color(color, 0.64)
		bg.add_theme_stylebox_override("panel", style)
		_part(stress_wrap, bg, Rect2(Vector2.ZERO, strip.size))
		_make_label(stress_wrap, caption, Rect2(Vector2.ZERO, strip.size), 15, color, false)

	if record_refs:
		_cost_group = cost_wrap
		_cost = cost_lbl
		_title = title_lbl
		_plaque_group = plaque_wrap
		_stress_group = stress_wrap
		_cost_base_center = cost_rect.position + cost_rect.size * 0.5
		_plaque_base_center = plaque_rect.position + plaque_rect.size * 0.5
		if stress_wrap != null:
			_stress_base_center = stress_wrap.position + stress_wrap.size * 0.5

func _create_card_particles(pal: Dictionary) -> void:
	_ambient_particles = CPUParticles2D.new()
	_ambient_particles.texture = _get_spark_tex()
	_ambient_particles.material = _get_add_mat()
	_ambient_particles.position = Vector2(CARD_SIZE.x * 0.5, CARD_SIZE.y * 0.56)
	_ambient_particles.amount = 9
	_ambient_particles.lifetime = 1.75
	_ambient_particles.preprocess = 0.90
	_ambient_particles.randomness = 0.4
	_ambient_particles.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	_ambient_particles.emission_rect_extents = Vector2(96.0, 134.0)
	_ambient_particles.direction = Vector2(0.0, -1.0)
	_ambient_particles.spread = 36.0
	_ambient_particles.gravity = Vector2(0.0, -24.0)
	_ambient_particles.initial_velocity_min = 8.0
	_ambient_particles.initial_velocity_max = 22.0
	_ambient_particles.angular_velocity_min = -45.0
	_ambient_particles.angular_velocity_max = 45.0
	_ambient_particles.scale_amount_min = 0.36
	_ambient_particles.scale_amount_max = 0.66
	_ambient_particles.color_ramp = _make_particle_gradient(pal, 0.88)
	_ambient_particles.emitting = true
	_face.add_child(_ambient_particles)

	_focus_particles = CPUParticles2D.new()
	_focus_particles.texture = _get_spark_tex()
	_focus_particles.material = _get_add_mat()
	_focus_particles.position = Vector2(CARD_SIZE.x * 0.5, CARD_SIZE.y * 0.52)
	_focus_particles.amount = 22
	_focus_particles.lifetime = 0.98
	_focus_particles.randomness = 0.35
	_focus_particles.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	_focus_particles.emission_rect_extents = Vector2(108.0, 148.0)
	_focus_particles.direction = Vector2(0.0, -1.0)
	_focus_particles.spread = 42.0
	_focus_particles.gravity = Vector2(0.0, -96.0)
	_focus_particles.initial_velocity_min = 28.0
	_focus_particles.initial_velocity_max = 68.0
	_focus_particles.tangential_accel_min = -38.0
	_focus_particles.tangential_accel_max = 38.0
	_focus_particles.angular_velocity_min = -90.0
	_focus_particles.angular_velocity_max = 90.0
	_focus_particles.scale_amount_min = 0.44
	_focus_particles.scale_amount_max = 0.90
	_focus_particles.color_ramp = _make_particle_gradient(pal, 1.0)
	_focus_particles.emitting = false
	_face.add_child(_focus_particles)

func setup(card: Dictionary) -> void:
	if _face:
		_face.free()
	data = card.duplicate()
	var id := String(card.get("id", card_id))
	card_id = id
	var owner_key := String(card.get("owner", ""))
	var path := ART + id + "/"
	var pal := _palette(id, owner_key)

	_face = Control.new()
	_face.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_face.size = CARD_SIZE
	_face.pivot_offset = pivot_offset
	add_child(_face)

	_ink = ShaderMaterial.new()
	_ink.shader = FACE
	_ink.set_shader_parameter("normal_frame", NORMAL)
	_ink.set_shader_parameter("active_frame", SELECTED)
	_ink.set_shader_parameter("accent", TINT.get(id, pal["primary"]))
	for parameter in LAYERS:
		_ink.set_shader_parameter(parameter, _art_file(path + LAYERS[parameter] + ".png"))
	if id == "rinne_calm_breath":
		_ink.set_shader_parameter("has_reflections", true)
		_ink.set_shader_parameter("lighting_tex", _art_file(path + "iluminacao.png"))
		_ink.set_shader_parameter("reflection_tex", _art_file(path + "reflexos.png"))

	var art := ColorRect.new()
	art.material = _ink
	_part(_face, art, Rect2(-32, -32, 280, 372))

	_create_card_particles(pal)

	_ui_layer = Control.new()
	_part(_face, _ui_layer, Rect2(Vector2.ZERO, CARD_SIZE))
	_build_ui_elements(_ui_layer, card, true)

	_phase = float(id.hash() % 567) * 0.01
	_dissolve = 0.0
	_flare = 0.0
	_shake_offset = 0.0
	visible = true
	set_playable(_playable)
	set_dissolve(0.0)
	_paint(_is_reduced_motion())

func set_playable(on: bool) -> void:
	_playable = on
	enabled = on
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if on else Control.CURSOR_FORBIDDEN
	if _ink:
		_ink.set_shader_parameter("available", 1.0 if on else 0.0)
	if _cost:
		_cost.modulate = Color.WHITE if on else Color("ff796e")
	_apply_particle_state(_is_reduced_motion())

func set_focus(on: bool) -> void:
	var changed := _has_focus != on
	if on and not _has_focus:
		_shine = 0.0
	_has_focus = on
	hovered = on
	selected = on
	if not on:
		_dir = Vector2.ZERO
	_apply_particle_state(_is_reduced_motion())
	if changed:
		hovered_changed.emit(hand_index, on)

## Direção local normalizada no intervalo [-1, 1] para mouse ou apresentação.
func set_pointer(unit: Vector2) -> void:
	_dir = unit.clamp(Vector2(-1, -1), Vector2.ONE)

func set_dissolve(v: float) -> void:
	_dissolve = clampf(v, 0.0, 1.0)
	if _ink:
		_ink.set_shader_parameter("dissolve", _dissolve)
	if _ui_layer:
		var ui_alpha := clampf(1.0 - smoothstep(0.08, 0.56, _dissolve), 0.0, 1.0)
		var heat := smoothstep(0.02, 0.35, _dissolve)
		var pal := _palette(card_id, String(data.get("owner", "")))
		var hot_tint: Color = Color.WHITE.lerp(pal["core"], heat * 0.6)
		_ui_layer.modulate = Color(hot_tint.r, hot_tint.g, hot_tint.b, ui_alpha)
	if _ambient_particles and _dissolve > 0.35:
		_ambient_particles.emitting = false
	if _focus_particles and _dissolve > 0.35:
		_focus_particles.emitting = false

func snap() -> void:
	if target_pos != Vector2.ZERO:
		position = target_pos
	rotation = target_rot
	if target_scale != Vector2.ZERO:
		scale = target_scale
	_rise = 1.0 if _has_focus else 0.0
	_tilt = _dir if _has_focus else Vector2.ZERO
	_paint(_is_reduced_motion())

func shake() -> void:
	if not is_inside_tree():
		return
	if _shake_tween and _shake_tween.is_valid():
		_shake_tween.kill()
	_shake_offset = 0.0
	var reduced := _is_reduced_motion()
	if reduced:
		if _cost:
			_shake_tween = create_tween()
			_shake_tween.tween_property(_cost, "modulate", Color("ff5c5c"), 0.08)
			_shake_tween.tween_property(_cost, "modulate", Color.WHITE if _playable else Color("ff796e"), 0.14)
		return
	_shake_tween = create_tween()
	for shift in [-8.0, 8.0, -5.0, 3.0, 0.0]:
		_shake_tween.tween_method(_set_shake_offset, _shake_offset, shift, 0.044).set_trans(Tween.TRANS_SINE)

func _set_shake_offset(val: float) -> void:
	_shake_offset = val
	if _face:
		_face.position.x = _shake_offset

func get_debug_state() -> Dictionary:
	var amb_on := _ambient_particles != null and _ambient_particles.emitting
	var foc_on := _focus_particles != null and _focus_particles.emitting
	return {
		"tilt": _tilt,
		"dissolve": _dissolve,
		"particles_emitting": amb_on or foc_on,
		"hovered": hovered,
		"selected": selected,
		"card_id": card_id,
		"focus_amount": _rise,
		"reduced_motion": _is_reduced_motion(),
		"active_transforms": _active_transform_count,
	}

func _has_point(point: Vector2) -> bool:
	if Rect2(Vector2.ZERO, size).has_point(point):
		return true
	if _face and _has_focus:
		var local := _face.get_transform().affine_inverse() * point
		return Rect2(0, -21, 216, 329).has_point(local)
	return false

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		set_pointer(event.position / CARD_SIZE * 2.0 - Vector2.ONE)
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		accept_event()
		picked.emit()
		clicked.emit(hand_index)

func _apply_particle_state(reduced: bool) -> void:
	var allow_particles := visible and _dissolve <= 0.35
	if _ambient_particles:
		_ambient_particles.emitting = allow_particles
		if reduced:
			_ambient_particles.speed_scale = 0.22
			_ambient_particles.modulate.a = 0.34 if _playable else 0.14
		else:
			_ambient_particles.speed_scale = 1.0
			_ambient_particles.modulate.a = (0.86 if _has_focus else 0.58) if _playable else 0.20
	if _focus_particles:
		_focus_particles.emitting = allow_particles and _has_focus and not reduced
		_focus_particles.modulate.a = 0.95 if _playable else 0.35

func _process(delta: float) -> void:
	if not _ink or not is_visible_in_tree():
		return
	var goal := 1.0 if _has_focus else 0.0
	var reduced := _is_reduced_motion()
	if reduced:
		_rise = goal
		_tilt = Vector2.ZERO
		_shine = 0.0
	else:
		_phase += delta
		var rise_rate := 19.0 if _has_focus else 14.0
		var tilt_rate := 13.5 if _has_focus else 10.5
		_rise = lerpf(_rise, goal, 1.0 - exp(-rise_rate * delta))
		var target_tilt := _dir if _has_focus else Vector2.ZERO
		_tilt = _tilt.lerp(target_tilt, 1.0 - exp(-tilt_rate * delta))
		if _has_focus:
			_shine = minf(_shine + delta * 2.15, 1.0)
		else:
			_shine = lerpf(_shine, 0.0, 1.0 - exp(-12.0 * delta))
	_apply_particle_state(reduced)
	_paint(reduced)

func _paint(reduced := false) -> void:
	if not _face or not _ink:
		return
	var lift := 0.0 if reduced else _rise
	var tx := 0.0 if reduced else _tilt.x * (0.35 + 0.65 * lift)
	var ty := 0.0 if reduced else _tilt.y * (0.35 + 0.65 * lift)

	_face.position = Vector2(_shake_offset, -40.0 * lift)
	_face.scale = Vector2.ONE * (1.0 + 0.070 * lift)
	_face.rotation = tx * 0.018 * lift

	if _title:
		var title_base := Vector2(36.0 - 10.0 * _rise, 17.0 + 20.0 * _rise)
		var title_center := title_base + _title.size * 0.5
		var title_proj := _project_card_point(title_center / CARD_SIZE, tx, ty)
		_title.position = title_proj - _title.size * 0.5
	if _cost_group:
		var cost_proj := _project_card_point(_cost_base_center / CARD_SIZE, tx, ty)
		_cost_group.position = cost_proj - _cost_group.size * 0.5
	if _plaque_group:
		var plaque_proj := _project_card_point(_plaque_base_center / CARD_SIZE, tx, ty)
		_plaque_group.position = plaque_proj - _plaque_group.size * 0.5
	if _stress_group:
		var stress_proj := _project_card_point(_stress_base_center / CARD_SIZE, tx, ty)
		_stress_group.position = stress_proj - _stress_group.size * 0.5

	_ink.set_shader_parameter("phase", 0.0 if reduced else _phase)
	_ink.set_shader_parameter("focus_amount", _rise)
	_ink.set_shader_parameter("pointer", Vector2.ZERO if reduced else _tilt)
	_ink.set_shader_parameter("tilt_x", tx)
	_ink.set_shader_parameter("tilt_y", ty)
	_ink.set_shader_parameter("sweep", _shine)
	_ink.set_shader_parameter("dissolve", _dissolve)
	_ink.set_shader_parameter("flare", _flare)

## Transforma a carta jogada em energia elemental pura e a dispara em arco
## Bezier até target_pos (ou target_fn dinâmico) em `host`, sem interferir na mão nem vazar nós.
func launch_magic_transform(host: Node, target_pos: Vector2, owner_id: String = "", target_fn: Callable = Callable()) -> void:
	var mount: Node = host if is_instance_valid(host) else get_parent()
	if not is_instance_valid(mount):
		return

	var owner_key := owner_id if not owner_id.is_empty() else String(data.get("owner", ""))
	var pal := _palette(card_id, owner_key)
	var c_primary: Color = pal["primary"]
	var c_secondary: Color = pal["secondary"]
	var c_core: Color = pal["core"]
	var reduced := _is_reduced_motion()

	var resolve_target := func() -> Vector2:
		if target_fn.is_valid():
			var live_pt: Variant = target_fn.call()
			if live_pt is Vector2:
				return live_pt
		return target_pos
	var initial_target: Vector2 = resolve_target.call()

	# Calcular a transformação visual atual da carta no espaço local de `mount`.
	var face_offset := _face.position if _face else Vector2.ZERO
	var face_rot := _face.rotation if _face else 0.0
	var face_scale := _face.scale if _face else Vector2.ONE
	var card_center_local := pivot_offset + face_offset
	var start_center := position + card_center_local
	if mount is CanvasItem and is_inside_tree() and mount.is_inside_tree():
		var canvas_center := get_global_transform_with_canvas() * card_center_local
		start_center = mount.get_global_transform_with_canvas().affine_inverse() * canvas_center
	var start_rot := rotation + face_rot
	var start_scale := scale * face_scale
	var start_tx := 0.0 if reduced else _tilt.x
	var start_ty := 0.0 if reduced else _tilt.y
	var start_phase := _phase

	# Ocultar o nó original para evitar duplicação caso o chamador atrase o queue_free().
	visible = false
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	if _ambient_particles:
		_ambient_particles.emitting = false
	if _focus_particles:
		_focus_particles.emitting = false

	# Carrier 100% independente em `mount` (nenhuma referência a `self` nos tweens/callbacks).
	var carrier := Node2D.new()
	carrier.name = "CardMagicTransform_%s" % (card_id if not card_id.is_empty() else "card")
	carrier.z_as_relative = false
	carrier.z_index = 34
	carrier.add_to_group("d1_card_magic_vfx")
	mount.add_child(carrier)
	_active_transform_count += 1
	carrier.tree_exiting.connect(Callable(get_script(), "_on_transform_exiting"))

	var lift_delta := Vector2(0.0, -56.0 if reduced else -106.0)
	var lift_pos := start_center + lift_delta
	var dir_sign := 1.0 if initial_target.x >= start_center.x else -1.0

	# --- Proxy visual da carta (shader + UI espelhada) ---
	var card_pivot := Node2D.new()
	card_pivot.position = start_center
	card_pivot.rotation = start_rot
	card_pivot.scale = start_scale
	carrier.add_child(card_pivot)

	var mat: ShaderMaterial
	if _ink != null:
		mat = _ink.duplicate() as ShaderMaterial
	else:
		mat = ShaderMaterial.new()
		mat.shader = FACE
		mat.set_shader_parameter("normal_frame", NORMAL)
		mat.set_shader_parameter("active_frame", SELECTED)
		mat.set_shader_parameter("accent", c_primary)
	mat.set_shader_parameter("focus_amount", 1.0)
	mat.set_shader_parameter("available", 1.0)
	mat.set_shader_parameter("dissolve", 0.0)
	mat.set_shader_parameter("flare", 0.0)
	mat.set_shader_parameter("tilt_x", start_tx)
	mat.set_shader_parameter("tilt_y", start_ty)

	var proxy_art := ColorRect.new()
	proxy_art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	proxy_art.position = -CARD_SIZE * 0.5 - Vector2(32.0, 32.0)
	proxy_art.size = Vector2(280.0, 372.0)
	proxy_art.material = mat
	card_pivot.add_child(proxy_art)

	var proxy_ui := Control.new()
	proxy_ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	proxy_ui.position = -CARD_SIZE * 0.5
	proxy_ui.size = CARD_SIZE
	card_pivot.add_child(proxy_ui)
	# Em foco (active_frame), o título desce 20px abaixo da coroa no proxy também!
	if not data.is_empty():
		_build_ui_elements(proxy_ui, data, false)
		for ch in proxy_ui.get_children():
			if ch is Label:
				ch.position = Vector2(26.0, 37.0)

	# Explosão elemental da Fase 1 (ascensão e brilho da moldura).
	var burst_fx := CPUParticles2D.new()
	burst_fx.texture = _get_spark_tex()
	burst_fx.material = _get_add_mat()
	burst_fx.one_shot = true
	burst_fx.explosiveness = 0.85
	burst_fx.amount = 28
	burst_fx.lifetime = 0.26
	burst_fx.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	burst_fx.emission_rect_extents = Vector2(96.0, 134.0)
	burst_fx.direction = Vector2(0.0, -1.0)
	burst_fx.spread = 145.0
	burst_fx.gravity = Vector2(0.0, -90.0)
	burst_fx.initial_velocity_min = 48.0
	burst_fx.initial_velocity_max = 150.0
	burst_fx.scale_amount_min = 0.34
	burst_fx.scale_amount_max = 0.76
	burst_fx.color_ramp = _make_particle_gradient(pal, 1.0)
	burst_fx.emitting = false
	card_pivot.add_child(burst_fx)

	# Chuvada de brasas/runas durante a Fase 2 (dissolução da carta em magia).
	var dissolve_fx := CPUParticles2D.new()
	dissolve_fx.texture = _get_spark_tex()
	dissolve_fx.material = _get_add_mat()
	dissolve_fx.position = lift_pos
	dissolve_fx.one_shot = true
	dissolve_fx.explosiveness = 0.35
	dissolve_fx.amount = 34
	dissolve_fx.lifetime = 0.26
	dissolve_fx.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	dissolve_fx.emission_rect_extents = Vector2(92.0, 128.0)
	dissolve_fx.direction = Vector2(0.0, -1.0)
	dissolve_fx.spread = 180.0
	dissolve_fx.gravity = Vector2(0.0, -120.0)
	dissolve_fx.initial_velocity_min = 25.0
	dissolve_fx.initial_velocity_max = 95.0
	dissolve_fx.radial_accel_min = -140.0
	dissolve_fx.radial_accel_max = -55.0
	dissolve_fx.tangential_accel_min = -85.0
	dissolve_fx.tangential_accel_max = 85.0
	dissolve_fx.scale_amount_min = 0.32
	dissolve_fx.scale_amount_max = 0.72
	dissolve_fx.color_ramp = _make_particle_gradient(pal, 0.96)
	dissolve_fx.emitting = false
	carrier.add_child(dissolve_fx)

	# --- Fitas luminosas cônicas (Line2D) da Fase 3 ---
	var ribbon_outer := Line2D.new()
	ribbon_outer.material = _get_add_mat()
	ribbon_outer.width = 16.0 if reduced else 26.0
	ribbon_outer.width_curve = _make_ribbon_curve()
	ribbon_outer.joint_mode = Line2D.LINE_JOINT_ROUND
	ribbon_outer.begin_cap_mode = Line2D.LINE_CAP_ROUND
	ribbon_outer.end_cap_mode = Line2D.LINE_CAP_ROUND
	ribbon_outer.antialiased = true
	var grad_outer := Gradient.new()
	grad_outer.offsets = PackedFloat32Array([0.0, 0.35, 1.0])
	grad_outer.colors = PackedColorArray([
		Color(c_secondary.r, c_secondary.g, c_secondary.b, 0.0),
		Color(c_secondary.r, c_secondary.g, c_secondary.b, 0.42),
		Color(c_primary.r, c_primary.g, c_primary.b, 0.78)
	])
	ribbon_outer.gradient = grad_outer
	carrier.add_child(ribbon_outer)

	var ribbon_inner := Line2D.new()
	ribbon_inner.material = _get_add_mat()
	ribbon_inner.width = 6.0 if reduced else 9.5
	ribbon_inner.width_curve = _make_ribbon_curve()
	ribbon_inner.joint_mode = Line2D.LINE_JOINT_ROUND
	ribbon_inner.begin_cap_mode = Line2D.LINE_CAP_ROUND
	ribbon_inner.end_cap_mode = Line2D.LINE_CAP_ROUND
	ribbon_inner.antialiased = true
	var grad_inner := Gradient.new()
	grad_inner.offsets = PackedFloat32Array([0.0, 0.45, 1.0])
	grad_inner.colors = PackedColorArray([
		Color(c_primary.r, c_primary.g, c_primary.b, 0.0),
		Color(c_primary.r, c_primary.g, c_primary.b, 0.65),
		Color(c_core.r, c_core.g, c_core.b, 0.96)
	])
	ribbon_inner.gradient = grad_inner
	carrier.add_child(ribbon_inner)

	# --- Orbe de energia elemental multicamadas (Fase 2 -> 3) ---
	var orb_root := Node2D.new()
	orb_root.position = lift_pos
	orb_root.scale = Vector2.ZERO
	orb_root.visible = false
	carrier.add_child(orb_root)

	var orb_halo := Sprite2D.new()
	orb_halo.texture = _get_orb_tex()
	orb_halo.material = _get_add_mat()
	orb_halo.modulate = Color(c_primary.r, c_primary.g, c_primary.b, 0.85)
	orb_halo.scale = Vector2.ONE * 1.75
	orb_root.add_child(orb_halo)

	var orb_mid := Sprite2D.new()
	orb_mid.texture = _get_orb_tex()
	orb_mid.material = _get_add_mat()
	orb_mid.modulate = Color(c_secondary.r, c_secondary.g, c_secondary.b, 0.90)
	orb_mid.scale = Vector2.ONE * 1.02
	orb_root.add_child(orb_mid)

	var orb_star := Sprite2D.new()
	orb_star.texture = _get_star_tex()
	orb_star.material = _get_add_mat()
	orb_star.modulate = Color(c_core.r, c_core.g, c_core.b, 0.92)
	orb_star.scale = Vector2.ONE * 1.08
	orb_root.add_child(orb_star)

	var orb_core := Sprite2D.new()
	orb_core.texture = _get_orb_tex()
	orb_core.material = _get_add_mat()
	orb_core.modulate = Color(c_core.r, c_core.g, c_core.b, 1.0)
	orb_core.scale = Vector2.ONE * 0.56
	orb_root.add_child(orb_core)

	var orb_trail_fx := CPUParticles2D.new()
	orb_trail_fx.texture = _get_spark_tex()
	orb_trail_fx.material = _get_add_mat()
	orb_trail_fx.local_coords = false
	orb_trail_fx.amount = 22
	orb_trail_fx.lifetime = 0.20
	orb_trail_fx.emission_shape = CPUParticles2D.EMISSION_SHAPE_SPHERE
	orb_trail_fx.emission_sphere_radius = 16.0
	orb_trail_fx.direction = Vector2(0.0, -1.0)
	orb_trail_fx.spread = 180.0
	orb_trail_fx.gravity = Vector2(0.0, -25.0)
	orb_trail_fx.initial_velocity_min = 18.0
	orb_trail_fx.initial_velocity_max = 68.0
	orb_trail_fx.scale_amount_min = 0.28
	orb_trail_fx.scale_amount_max = 0.64
	orb_trail_fx.color_ramp = _make_particle_gradient(pal, 0.96)
	orb_trail_fx.emitting = false
	orb_root.add_child(orb_trail_fx)

	# --- Clarão de chegada no conjurador (fim da Fase 3, acompanha âncora dinâmica) ---
	var arrival_root := Node2D.new()
	arrival_root.position = initial_target
	carrier.add_child(arrival_root)

	var arrival_ring := Sprite2D.new()
	arrival_ring.texture = _get_ring_tex()
	arrival_ring.material = _get_add_mat()
	arrival_ring.modulate = Color(c_primary.r, c_primary.g, c_primary.b, 0.95)
	arrival_ring.scale = Vector2.ONE * 0.24
	arrival_ring.visible = false
	arrival_root.add_child(arrival_ring)

	var arrival_glow := Sprite2D.new()
	arrival_glow.texture = _get_orb_tex()
	arrival_glow.material = _get_add_mat()
	arrival_glow.modulate = Color(c_secondary.r, c_secondary.g, c_secondary.b, 0.45 if reduced else 0.92)
	arrival_glow.scale = Vector2.ONE * 0.45
	arrival_glow.visible = false
	arrival_root.add_child(arrival_glow)

	var arrival_star := Sprite2D.new()
	arrival_star.texture = _get_star_tex()
	arrival_star.material = _get_add_mat()
	arrival_star.modulate = Color(c_core.r, c_core.g, c_core.b, 0.60 if reduced else 1.0)
	arrival_star.scale = Vector2.ONE * 0.30
	arrival_star.visible = false
	arrival_root.add_child(arrival_star)

	var arrival_sparks := CPUParticles2D.new()
	arrival_sparks.texture = _get_spark_tex()
	arrival_sparks.material = _get_add_mat()
	arrival_sparks.local_coords = true
	arrival_sparks.one_shot = true
	arrival_sparks.explosiveness = 0.92
	arrival_sparks.amount = 24
	arrival_sparks.lifetime = 0.16
	arrival_sparks.emission_shape = CPUParticles2D.EMISSION_SHAPE_SPHERE
	arrival_sparks.emission_sphere_radius = 12.0
	arrival_sparks.spread = 180.0
	arrival_sparks.gravity = Vector2(0.0, 20.0)
	arrival_sparks.initial_velocity_min = 90.0
	arrival_sparks.initial_velocity_max = 240.0
	arrival_sparks.damping_min = 120.0
	arrival_sparks.damping_max = 240.0
	arrival_sparks.scale_amount_min = 0.28
	arrival_sparks.scale_amount_max = 0.72
	arrival_sparks.color_ramp = _make_particle_gradient(pal, 1.0)
	arrival_sparks.emitting = false
	arrival_root.add_child(arrival_sparks)

	# --- Coreografia unificada em um único Tween vinculado ao `carrier` ---
	# Chega ao conjurador em t=0.34s e dissipa o clarão até t=0.45s (antes dos impactos 0.40s Rinne / 0.48s Kaelen).
	var tw := carrier.create_tween().set_parallel(true)

	# FASE 1 (0.00s - 0.13s): Elevação, inclinação 3D dramática, clarão na moldura e burst elemental.
	if not reduced:
		burst_fx.emitting = true
	tw.tween_property(card_pivot, "position", lift_pos, 0.13).set_trans(Tween.TRANS_QUAD if reduced else Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(card_pivot, "scale", start_scale * (1.03 if reduced else 1.11), 0.12).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(card_pivot, "rotation", 0.0 if reduced else dir_sign * 0.11, 0.13).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

	var target_tx := 0.0 if reduced else dir_sign * 0.72
	var target_ty := 0.0 if reduced else -0.62
	var peak_flare := 0.40 if reduced else 1.10
	tw.tween_method(func(u: float) -> void:
		if not is_instance_valid(carrier):
			return
		mat.set_shader_parameter("tilt_x", lerpf(start_tx, target_tx, u))
		mat.set_shader_parameter("tilt_y", lerpf(start_ty, target_ty, u))
		mat.set_shader_parameter("flare", lerpf(0.0, peak_flare, u))
		mat.set_shader_parameter("phase", start_phase + u * 0.35)
	, 0.0, 1.0, 0.13).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

	# FASE 2 (0.10s - 0.28s): Dissolução incandescente da carta (0.0 -> 1.0) + condensação do orbe.
	tw.tween_callback(func() -> void:
		if not is_instance_valid(carrier):
			return
		if not reduced:
			dissolve_fx.emitting = true
		orb_root.visible = true
		orb_root.position = lift_pos
	).set_delay(0.10)

	tw.tween_method(func(d: float) -> void:
		if not is_instance_valid(carrier):
			return
		mat.set_shader_parameter("dissolve", d)
		mat.set_shader_parameter("phase", start_phase + 0.35 + d * 0.95)
		var ui_a := clampf(1.0 - smoothstep(0.04, 0.50, d), 0.0, 1.0)
		proxy_ui.modulate = Color(c_core.r, c_core.g, c_core.b, ui_a)
	, 0.0, 1.0, 0.18).set_delay(0.10).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)

	tw.tween_property(card_pivot, "scale", start_scale * 0.82, 0.17).set_delay(0.11).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_property(orb_root, "scale", Vector2.ONE * (0.85 if reduced else 1.15), 0.09).set_delay(0.10).set_trans(Tween.TRANS_QUAD if reduced else Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_callback(func() -> void:
		if is_instance_valid(carrier) and not reduced:
			orb_trail_fx.emitting = true
	).set_delay(0.13)
	tw.tween_callback(func() -> void:
		if is_instance_valid(carrier):
			card_pivot.visible = false
	).set_delay(0.29)

	# FASE 3 (0.16s - 0.34s): Voo em arco Bezier quadrático até a âncora ao vivo do conjurador.
	var p0 := lift_pos
	var init_chord := initial_target - p0
	var init_perp := Vector2(-init_chord.y, init_chord.x)
	if init_perp.length_squared() < 0.001:
		init_perp = Vector2(0.0, -1.0)
	else:
		init_perp = init_perp.normalized()
	if init_perp.y > 0.0:
		init_perp = -init_perp

	var trail_state := {"pts": PackedVector2Array()}
	tw.tween_method(func(u: float) -> void:
		if not is_instance_valid(carrier):
			return
		var p2: Vector2 = resolve_target.call()
		var chord := p2 - p0
		var bow := clampf(chord.length() * (0.12 if reduced else 0.28), 32.0, 168.0)
		var p1 := (p0 + p2) * 0.5 + init_perp * bow + Vector2(0.0, -16.0 if reduced else -34.0)
		var t_arc := pow(clampf(u, 0.0, 1.0), 1.25)
		var inv := 1.0 - t_arc
		var pos := inv * inv * p0 + 2.0 * inv * t_arc * p1 + t_arc * t_arc * p2
		var tang := 2.0 * inv * (p1 - p0) + 2.0 * t_arc * (p2 - p1)
		orb_root.position = pos
		orb_star.rotation = u * TAU * 1.9
		if not reduced and tang.length_squared() > 0.01:
			var stretch := sin(u * PI)
			orb_halo.rotation = tang.angle()
			orb_halo.scale = Vector2(1.75 + 0.58 * stretch, 1.45 - 0.25 * stretch)
		var pts: PackedVector2Array = trail_state["pts"]
		if pts.is_empty() or pts[pts.size() - 1].distance_squared_to(pos) > 2.25:
			pts.append(pos)
			while pts.size() > 16:
				pts.remove_at(0)
			trail_state["pts"] = pts
			ribbon_outer.points = pts
			ribbon_inner.points = pts
	, 0.0, 1.0, 0.18).set_delay(0.16)

	# Chegada ao alvo (t = 0.34s): impacto luminoso acompanhando o conjurador e dissipando até t = 0.45s.
	tw.tween_callback(func() -> void:
		if not is_instance_valid(carrier):
			return
		var arrive_pt: Vector2 = resolve_target.call()
		orb_trail_fx.emitting = false
		orb_root.position = arrive_pt
		arrival_root.position = arrive_pt
		arrival_ring.visible = true
		arrival_glow.visible = true
		arrival_star.visible = true
		if not reduced:
			arrival_sparks.emitting = true
	).set_delay(0.34)

	tw.tween_method(func(_u: float) -> void:
		if not is_instance_valid(carrier):
			return
		var live_pt: Vector2 = resolve_target.call()
		arrival_root.position = live_pt
		orb_root.position = live_pt
	, 0.0, 1.0, 0.12).set_delay(0.34)

	tw.tween_property(orb_root, "scale", Vector2.ZERO, 0.06).set_delay(0.34).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_property(ribbon_outer, "modulate:a", 0.0, 0.09).set_delay(0.34).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(ribbon_inner, "modulate:a", 0.0, 0.08).set_delay(0.34).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

	tw.tween_property(arrival_ring, "scale", Vector2.ONE * (1.28 if reduced else 2.05), 0.11).set_delay(0.34).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(arrival_ring, "modulate:a", 0.0, 0.11).set_delay(0.34).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(arrival_glow, "scale", Vector2.ONE * (1.15 if reduced else 1.85), 0.11).set_delay(0.34).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(arrival_glow, "modulate:a", 0.0, 0.11).set_delay(0.34).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(arrival_star, "scale", Vector2.ONE * (0.90 if reduced else 1.65), 0.10).set_delay(0.34).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(arrival_star, "rotation", 0.90, 0.10).set_delay(0.34)
	tw.tween_property(arrival_star, "modulate:a", 0.0, 0.10).set_delay(0.34).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

	tw.tween_callback(carrier.queue_free).set_delay(0.62)
