extends Node2D
## Um único espaço para pés, palma e efeitos. A pré-carga usa os quadros
## iniciais do mesmo clipe que dispara a Chama, sem trocar de ilustração.
## Fase 5.94D.4: fluidez reativa dos cabelos/vestido, conjuração de mãos
## enriquecida e expressões faciais sutis fiéis à Sera Variant C.
signal struck
signal recovered

const ATLAS := "res://assets/sera594b/"
const FX := "res://assets/d1/sera/"
const IDLE := "idle_principal"
const CAST := "sera_veil_flame"
const PAIN := "dano_medio"
const REQUIEM_CHANNEL := "sera_abyss_pact"
const REQUIEM_RELEASE := "sera_dark_surge"
const FEET := Vector2(564, 737)
const EYE := Vector2(1390, 482)
var _spell_target := EYE
const PREVIEW := 60.0
const FLIGHT := 0.355
const TAIL := 0.53
const ORBIT_COUNT := 3
const WRIST_RUNE_COUNT := 3
const FILAMENT_COUNT := 3
const BLINK_DURATION := 0.13

const VALID_EXPRESSIONS := [
	"neutral",
	"focused",
	"casting",
	"determined",
	"pain",
	"calm",
	"victory",
]

# Verified foot-space eye keyframe tracks per clip:
# [frame_idx, near_x, near_y, far_x, far_y, far_vis] (measured <= 0.75 px max error across all frames).
const EYE_TRACKS := {
	"idle_principal": [
		[0, -42.0, -383.0, -29.0, -380.0, 1.0],
		[20, -41.0, -384.0, -28.0, -381.0, 1.0],
		[57, -40.0, -384.0, -27.0, -381.0, 1.0],
		[87, -40.0, -384.0, -27.0, -381.0, 1.0],
		[109, -42.0, -383.0, -29.0, -380.0, 1.0],
		[134, -43.0, -382.0, -30.0, -379.0, 1.0],
		[165, -43.0, -383.0, -30.0, -380.0, 1.0],
		[188, -41.0, -383.0, -28.0, -380.0, 1.0],
		[204, -41.0, -384.0, -28.0, -381.0, 1.0],
		[260, -41.0, -384.0, -28.0, -381.0, 1.0],
		[273, -42.0, -383.0, -29.0, -380.0, 1.0],
		[287, -42.0, -383.0, -29.0, -380.0, 1.0],
	],
	"sera_veil_flame": [
		[0, -42.0, -383.0, -29.0, -380.0, 1.0],
		[6, -42.0, -383.0, -29.0, -380.0, 1.0],
		[14, -44.0, -382.0, -31.0, -379.0, 1.0],
		[23, -50.0, -380.0, -37.0, -378.0, 1.0],
		[30, -53.0, -379.0, -40.0, -377.0, 1.0],
		[39, -56.0, -379.0, -42.0, -376.0, 1.0],
		[47, -57.0, -378.0, -44.0, -376.0, 1.0],
		[60, -58.0, -378.0, -45.0, -375.0, 1.0],
		[70, -60.0, -377.0, -47.0, -375.0, 1.0],
		[79, -61.0, -377.0, -48.0, -375.0, 1.0],
		[82, -58.0, -378.0, -45.0, -375.0, 1.0],
		[85, -52.0, -379.0, -40.0, -377.0, 1.0],
		[87, -48.0, -380.0, -35.0, -378.0, 1.0],
		[92, -25.0, -384.0, -12.0, -380.0, 1.0],
		[94, -18.0, -384.0, -6.0, -381.0, 1.0],
		[96, -18.0, -384.0, -5.0, -381.0, 1.0],
		[105, -18.0, -384.0, -5.0, -380.0, 1.0],
		[108, -21.0, -384.0, -8.0, -380.0, 1.0],
		[113, -30.0, -383.0, -17.0, -380.0, 1.0],
		[118, -34.0, -383.0, -21.0, -379.0, 1.0],
		[123, -38.0, -383.0, -25.0, -380.0, 1.0],
		[132, -41.0, -383.0, -28.0, -380.0, 1.0],
		[143, -42.0, -383.0, -29.0, -380.0, 1.0],
	],
	"sera_abyss_pact": [
		[0, -41.0, -382.0, -28.0, -378.0, 1.0],
		[13, -46.0, -383.0, -33.0, -380.0, 1.0],
		[22, -48.0, -383.0, -35.0, -381.0, 1.0],
		[31, -49.0, -383.0, -36.0, -381.0, 1.0],
		[43, -48.0, -383.0, -35.0, -381.0, 1.0],
		[53, -44.0, -382.0, -31.0, -379.0, 1.0],
		[61, -41.0, -382.0, -28.0, -378.0, 1.0],
		[71, -39.0, -381.0, -26.0, -377.0, 1.0],
		[79, -40.0, -382.0, -27.0, -378.0, 1.0],
		[102, -49.0, -383.0, -36.0, -381.0, 1.0],
		[119, -49.0, -383.0, -36.0, -381.0, 1.0],
		[132, -46.0, -383.0, -33.0, -380.0, 1.0],
		[143, -41.0, -382.0, -28.0, -378.0, 1.0],
	],
	"sera_dark_surge": [
		[0, -41.0, -382.0, -28.0, -378.0, 1.0],
		[5, -33.0, -376.0, -21.0, -371.0, 1.0],
		[12, -31.0, -375.0, -19.0, -370.0, 1.0],
		[17, -36.0, -378.0, -23.0, -373.0, 1.0],
		[20, -46.0, -384.0, -33.0, -382.0, 1.0],
		[22, -52.0, -386.0, -38.0, -385.0, 1.0],
		[23, -54.0, -387.0, -40.0, -386.0, 0.0],
		[26, -54.0, -387.0, -39.0, -386.0, 0.0],
		[27, -53.0, -387.0, -39.0, -386.0, 1.0],
		[33, -48.0, -385.0, -35.0, -384.0, 1.0],
		[38, -45.0, -384.0, -32.0, -383.0, 1.0],
		[48, -43.0, -383.0, -30.0, -381.0, 1.0],
		[59, -42.0, -383.0, -29.0, -380.0, 1.0],
	],
	"dano_medio": [
		[0, -42.0, -383.0, -29.0, -380.0, 1.0],
		[2, -50.0, -382.0, -36.0, -380.0, 1.0],
		[5, -60.0, -380.0, -46.0, -379.0, 1.0],
		[8, -66.0, -378.0, -53.0, -379.0, 1.0],
		[10, -68.0, -378.0, -54.0, -378.0, 1.0],
		[16, -65.0, -378.0, -51.0, -378.0, 1.0],
		[23, -58.0, -378.0, -44.0, -378.0, 1.0],
		[28, -53.0, -379.0, -40.0, -378.0, 1.0],
		[36, -45.0, -381.0, -32.0, -378.0, 1.0],
		[47, -41.0, -382.0, -29.0, -379.0, 1.0],
		[53, -42.0, -383.0, -29.0, -380.0, 1.0],
	],
}

var _clips: Dictionary = {}
var _pictures := {}
var _body := Sprite2D.new()
var _ink := ShaderMaterial.new()
var _floor_glow := Sprite2D.new()
var _floor_core := Sprite2D.new()
var _wisp_halo := Sprite2D.new()
var _wisp_core := Sprite2D.new()
var _charge := Sprite2D.new()
var _bolt := Sprite2D.new()
var _burst := Sprite2D.new()
var _halo := Sprite2D.new()
var _spark := Sprite2D.new()
var _impact_sigil := Sprite2D.new()
var _fx_back := Node2D.new()
var _fx_front := Node2D.new()
var _idle_motes := CPUParticles2D.new()
var _bolt_sparks := CPUParticles2D.new()
var _impact_sparks := CPUParticles2D.new()
var _light := CanvasItemMaterial.new()
var _glow_tex: GradientTexture2D

var _palm := FEET + Vector2(-96.49, -224.88) * 0.955
var _palm_pose := Vector2(-96.49, -224.88)
var _wisp_pos := FEET + Vector2(-93.0, -250.0) * 0.955
var _origin := Vector2.ZERO
var _eye_near_pose := Vector2(-42.0, -383.0)
var _eye_far_pose := Vector2(-29.0, -380.0)
var _eye_far_vis := 1.0

var _clock := 0.0
var _flow_clock := 0.0
var _elapsed := 0.0
var _pose := 0.0
var _ready_speed := 0.0
var _start := 0.0
var _windup := 0.0
var _hurt := 0.0
var _trail := -1.0
var _launch_flash := 0.0
var _release_recoil := 0.0
var _impact_t := -1.0
var _orbit_power := 1.0
var _orbit_spread := 1.0
var _orbit_speed := 1.0
var _focus_cur := 0.0
var _charge_cur := 0.0
var _presence_cur := 1.0
var _hit_stop := 0.0
var _stress_ratio := 0.0
var _magic_glow := 0.42
var _wind_strength := 1.0
var _cast_surge := 0.0
var _hurt_impulse := 0.0
var _idle_magic_active := true
var _current_clip := IDLE
var _requiem_phase := ""
var _requiem_time := 0.0
var _requiem_intensity := 0.0
var _launched := false
var _struck := false
var focused := false
var casting := false
var _following_card := false
var _campaign_cast := false
var _sample_frame := -1

# Subtle facial expression & natural blink state
var _expression := "neutral"
var _explicit_expression := ""
var _expression_timer := 0.0
var _blink_rng := RandomNumberGenerator.new()
var _blink_timer := 4.2
var _blink_elapsed := -1.0
var _blink_weight := 0.0
var _iris_glow := 0.14
var _eye_narrow := 0.0
var _expr_calm := 0.0
var _expr_pain := 0.0
var _expr_victory := 0.0
var _face_rim := 0.0

# Residual fingertip silk embers trailing softly during post-cast recovery
var _recovery_embers: Array[Dictionary] = []
var _ember_spawn_accum := 0.0


func _ready() -> void:
	_blink_rng.seed = 0x594D4
	_blink_timer = _blink_rng.randf_range(3.8, 5.2)

	_clips = JSON.parse_string(FileAccess.get_file_as_string(ATLAS + "clips.json"))
	for id in [IDLE, CAST, PAIN, REQUIEM_CHANNEL, REQUIEM_RELEASE]:
		if _clips.has(id):
			for file in _clips[id].pages:
				if not _pictures.has(file):
					_pictures[file] = load(ATLAS + file)
	for seq in [["cast_charge_v2", 22], ["projectile_v2", 12], ["impact_v2", 16]]:
		var frames: Array[Texture2D] = []
		for i in range(1, int(seq[1]) + 1):
			frames.append(load(FX + "%s/frame_%02d.png" % [seq[0], i]))
		_pictures[seq[0]] = frames

	_light.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_glow_tex = _make_glow_texture(48)

	# Wet obsidian floor reflection beneath Sera's floating palm magic (behind body)
	var orb_violet: Texture2D = preload(ATLAS + "orb_violet.png")
	var orb_crimson: Texture2D = preload(ATLAS + "orb_crimson.png")
	for floor_sp in [_floor_glow, _floor_core]:
		floor_sp.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		floor_sp.material = _light
		floor_sp.z_index = -1
		add_child(floor_sp)
	_floor_glow.texture = orb_violet
	_floor_core.texture = orb_crimson

	# Sera Variant C body — exact FEET grounding & 0.955 scale preserved 100%
	_body.centered = false
	_body.region_enabled = true
	_body.region_filter_clip_enabled = true
	_body.position = FEET
	_body.scale = Vector2.ONE * 0.955
	_body.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_body.z_index = 0
	_ink.shader = preload("res://assets/d1/sera/full.gdshader")
	_body.material = _ink
	add_child(_body)

	# Back procedural layer (far-side 3D orbiting sparks & wrist runes behind wisp core)
	_fx_back.z_index = 2
	_fx_back.material = _light
	_fx_back.draw.connect(_draw_back_fx)
	add_child(_fx_back)

	# Idle rising violet-magenta arcane motes around Sera's palm
	_setup_idle_motes()
	add_child(_idle_motes)

	# Seamless arcane palm aura + cast/impact sprite layers
	for fx in [_halo, _wisp_halo, _charge, _wisp_core]:
		fx.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		fx.material = _light
		fx.z_index = 3
		fx.hide()
		add_child(fx)

	# Front procedural layer (fingertip threads, contra-rotating rings, wrist runes, embers, ribbon, shockwaves)
	_fx_front.z_index = 4
	_fx_front.material = _light
	_fx_front.draw.connect(_draw_front_fx)
	add_child(_fx_front)

	for fx in [_bolt, _spark, _impact_sigil]:
		fx.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		fx.material = _light
		fx.z_index = 4
		fx.hide()
		add_child(fx)

	_burst.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_burst.material = _light
	_burst.z_index = 5
	_burst.hide()
	add_child(_burst)

	_setup_bolt_sparks()
	add_child(_bolt_sparks)
	_setup_impact_sparks()
	add_child(_impact_sparks)

	_halo.texture = preload(ATLAS + "arcane_circle_violet.png")
	_wisp_halo.texture = orb_violet
	_wisp_core.texture = orb_crimson
	_spark.texture = orb_crimson
	_impact_sigil.texture = preload(ATLAS + "sigil_eclipse_corona.png")

	_frame(IDLE, 0)
	_update_idle_magic(0.0, 0.0, 1.0)
	_update_expressions(0.0, true)
	_push_shader_uniforms()
	_queue_fx_redraw()


func _make_glow_texture(sz: int = 48) -> GradientTexture2D:
	var tex := GradientTexture2D.new()
	tex.width = sz
	tex.height = sz
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(1.0, 0.5)
	var grad := Gradient.new()
	grad.offsets = PackedFloat32Array([0.0, 0.34, 1.0])
	grad.colors = PackedColorArray([
		Color(1.0, 1.0, 1.0, 1.0),
		Color(1.0, 0.85, 1.0, 0.45),
		Color(1.0, 0.6, 1.0, 0.0)
	])
	tex.gradient = grad
	return tex


func _setup_idle_motes() -> void:
	_idle_motes.z_index = 2
	_idle_motes.material = _light
	_idle_motes.texture = _glow_tex
	_idle_motes.local_coords = true
	_idle_motes.amount = 14
	_idle_motes.lifetime = 1.65
	_idle_motes.preprocess = 0.85
	_idle_motes.randomness = 0.35
	_idle_motes.emission_shape = CPUParticles2D.EMISSION_SHAPE_SPHERE
	_idle_motes.emission_sphere_radius = 18.0
	_idle_motes.direction = Vector2(-0.18, -1.0)
	_idle_motes.spread = 32.0
	_idle_motes.gravity = Vector2(-5.5, -28.0)
	_idle_motes.initial_velocity_min = 8.0
	_idle_motes.initial_velocity_max = 22.0
	_idle_motes.scale_amount_min = 0.14
	_idle_motes.scale_amount_max = 0.36
	var ramp := Gradient.new()
	ramp.offsets = PackedFloat32Array([0.0, 0.22, 0.68, 1.0])
	ramp.colors = PackedColorArray([
		Color(0.75, 0.35, 1.0, 0.0),
		Color(0.88, 0.56, 1.0, 0.82),
		Color(0.98, 0.28, 0.72, 0.48),
		Color(0.65, 0.18, 0.95, 0.0)
	])
	_idle_motes.color_ramp = ramp
	_idle_motes.emitting = true


func _setup_bolt_sparks() -> void:
	_bolt_sparks.z_index = 4
	_bolt_sparks.material = _light
	_bolt_sparks.texture = _glow_tex
	_bolt_sparks.local_coords = false
	_bolt_sparks.amount = 24
	_bolt_sparks.lifetime = 0.36
	_bolt_sparks.randomness = 0.45
	_bolt_sparks.emission_shape = CPUParticles2D.EMISSION_SHAPE_SPHERE
	_bolt_sparks.emission_sphere_radius = 16.0
	_bolt_sparks.direction = Vector2(-1.0, 0.0)
	_bolt_sparks.spread = 58.0
	_bolt_sparks.gravity = Vector2(0.0, -36.0)
	_bolt_sparks.initial_velocity_min = 42.0
	_bolt_sparks.initial_velocity_max = 128.0
	_bolt_sparks.damping_min = 90.0
	_bolt_sparks.damping_max = 150.0
	_bolt_sparks.scale_amount_min = 0.16
	_bolt_sparks.scale_amount_max = 0.44
	var ramp := Gradient.new()
	ramp.offsets = PackedFloat32Array([0.0, 0.25, 0.72, 1.0])
	ramp.colors = PackedColorArray([
		Color(1.0, 0.92, 1.0, 0.95),
		Color(1.0, 0.26, 0.68, 0.88),
		Color(0.70, 0.24, 1.0, 0.45),
		Color(0.45, 0.12, 0.90, 0.0)
	])
	_bolt_sparks.color_ramp = ramp
	_bolt_sparks.emitting = false


func _setup_impact_sparks() -> void:
	_impact_sparks.z_index = 5
	_impact_sparks.material = _light
	_impact_sparks.texture = _glow_tex
	_impact_sparks.local_coords = true
	_impact_sparks.position = EYE
	_impact_sparks.one_shot = true
	_impact_sparks.explosiveness = 0.88
	_impact_sparks.amount = 28
	_impact_sparks.lifetime = 0.50
	_impact_sparks.randomness = 0.35
	_impact_sparks.emission_shape = CPUParticles2D.EMISSION_SHAPE_SPHERE
	_impact_sparks.emission_sphere_radius = 14.0
	_impact_sparks.direction = Vector2(0.0, -1.0)
	_impact_sparks.spread = 180.0
	_impact_sparks.gravity = Vector2(0.0, 68.0)
	_impact_sparks.initial_velocity_min = 145.0
	_impact_sparks.initial_velocity_max = 355.0
	_impact_sparks.damping_min = 340.0
	_impact_sparks.damping_max = 460.0
	_impact_sparks.scale_amount_min = 0.20
	_impact_sparks.scale_amount_max = 0.56
	var ramp := Gradient.new()
	ramp.offsets = PackedFloat32Array([0.0, 0.18, 0.62, 1.0])
	ramp.colors = PackedColorArray([
		Color(1.0, 0.96, 1.0, 1.0),
		Color(1.0, 0.25, 0.64, 0.95),
		Color(0.68, 0.26, 1.0, 0.55),
		Color(0.40, 0.10, 0.85, 0.0)
	])
	_impact_sparks.color_ramp = ramp
	_impact_sparks.emitting = false


func _is_reduced_motion() -> bool:
	var tree := get_tree()
	if tree == null or tree.root == null:
		return false
	var gs := tree.root.get_node_or_null("/root/GameState")
	return gs != null and bool(gs.reduced_motion)


func busy() -> bool:
	return casting or _hurt > 0.0 or not _requiem_phase.is_empty()


func palm_point() -> Vector2:
	return _palm


func get_palm_point() -> Vector2:
	return palm_point()


func set_stress_ratio(ratio: float) -> void:
	_stress_ratio = clampf(ratio, 0.0, 1.0)
	if is_inside_tree():
		_push_shader_uniforms()


func set_hit_stop(duration: float) -> void:
	if duration <= 0.0:
		_hit_stop = 0.0
		return
	# Localized visual freeze only; never touch Engine.time_scale.
	_hit_stop = maxf(_hit_stop, clampf(duration, 0.0, 0.15))


func set_expression(expr: String, duration: float = 0.0) -> void:
	var key := expr.strip_edges().to_lower()
	if key.is_empty() or not VALID_EXPRESSIONS.has(key):
		key = "neutral"
	if key == "neutral" and duration <= 0.0:
		_explicit_expression = ""
		_expression_timer = 0.0
	else:
		_explicit_expression = key
		_expression_timer = maxf(0.0, duration)
	_expression = _resolve_active_expression()
	_update_expressions(0.0, false, 0.55)
	if is_inside_tree():
		_push_shader_uniforms()
		_queue_fx_redraw()


func get_expression() -> String:
	return _expression


func trigger_blink() -> void:
	if _is_reduced_motion():
		return
	_blink_elapsed = 0.0
	_blink_weight = 0.0


func _resolve_active_expression() -> String:
	if _expression_timer > 0.0 and not _explicit_expression.is_empty():
		return _explicit_expression
	if not _explicit_expression.is_empty() and _explicit_expression != "neutral":
		return _explicit_expression
	if _hurt > 0.0:
		return "pain"
	if not _requiem_phase.is_empty():
		return "determined"
	if casting:
		return "casting"
	if focused or _pose > 6.0:
		return "focused"
	return "neutral"


func _count_active_particles() -> int:
	var count := 0
	if _idle_motes.emitting:
		count += _idle_motes.amount
	if _bolt_sparks.emitting:
		count += _bolt_sparks.amount
	if _impact_sparks.emitting:
		count += _impact_sparks.amount
	if _orbit_power > 0.05:
		count += ORBIT_COUNT
	if _focus_cur > 0.08 or _charge_cur > 0.08:
		count += WRIST_RUNE_COUNT
	count += _recovery_embers.size()
	return count


func get_debug_state() -> Dictionary:
	return {
		"idle_magic_active": _idle_magic_active,
		"magic_glow": _magic_glow,
		"wind_strength": _wind_strength,
		"stress_ratio": _stress_ratio,
		"clip": _current_clip,
		"requiem_phase": _requiem_phase,
		"requiem_intensity": _requiem_intensity,
		"active_particles": _count_active_particles(),
		"hit_stop": _hit_stop,
		"palm": palm_point(),
		"reduced_motion": _is_reduced_motion(),
		"expression": _expression,
		"blink_weight": _blink_weight,
		"spell_target": _spell_target,
		"iris_glow": _iris_glow,
		"cast_surge": _cast_surge,
		"hurt_impulse": _hurt_impulse,
	}


func _sample_eye_track(id: String, index: int) -> void:
	if not EYE_TRACKS.has(id):
		_eye_near_pose = Vector2(-42.0, -383.0)
		_eye_far_pose = Vector2(-29.0, -380.0)
		_eye_far_vis = 1.0
		return
	var keys: Array = EYE_TRACKS[id]
	var f := float(index)
	if f <= float(keys[0][0]):
		var k0: Array = keys[0]
		_eye_near_pose = Vector2(float(k0[1]), float(k0[2]))
		_eye_far_pose = Vector2(float(k0[3]), float(k0[4]))
		_eye_far_vis = float(k0[5])
		return
	var last_i := keys.size() - 1
	if f >= float(keys[last_i][0]):
		var kn: Array = keys[last_i]
		_eye_near_pose = Vector2(float(kn[1]), float(kn[2]))
		_eye_far_pose = Vector2(float(kn[3]), float(kn[4]))
		_eye_far_vis = float(kn[5])
		return
	for i in range(last_i):
		var ka: Array = keys[i]
		var kb: Array = keys[i + 1]
		var fa := float(ka[0])
		var fb := float(kb[0])
		if f >= fa and f <= fb:
			var u := 0.0 if fb <= fa else (f - fa) / (fb - fa)
			_eye_near_pose = Vector2(lerpf(float(ka[1]), float(kb[1]), u), lerpf(float(ka[2]), float(kb[2]), u))
			_eye_far_pose = Vector2(lerpf(float(ka[3]), float(kb[3]), u), lerpf(float(ka[4]), float(kb[4]), u))
			_eye_far_vis = lerpf(float(ka[5]), float(kb[5]), u)
			return


func _frame(id: String, index: int) -> void:
	_current_clip = id
	var clip: Dictionary = _clips[id]
	var clamped_i := clampi(index, 0, clip.frames.size() - 1)
	var cell: Array = clip.frames[clamped_i]
	var tex: Texture2D = _pictures[clip.pages[int(cell[0])]]
	_body.texture = tex
	var rect := Rect2(cell[1], cell[2], clip.size[0], clip.size[1])
	_body.region_rect = rect
	_body.offset = -Vector2(clip.pivot[0], clip.pivot[1])
	_palm_pose = Vector2(cell[3], cell[4])
	_palm = _body.transform * _palm_pose
	_sample_eye_track(id, clamped_i)
	if tex != null:
		var tsize := tex.get_size()
		if tsize.x > 0.0 and tsize.y > 0.0:
			var uv_rect := Vector4(
				rect.position.x / tsize.x,
				rect.position.y / tsize.y,
				(rect.position.x + rect.size.x) / tsize.x,
				(rect.position.y + rect.size.y) / tsize.y
			)
			_ink.set_shader_parameter("region_uv_rect", uv_rect)
	_ink.set_shader_parameter("palm_pose", _palm_pose)
	_ink.set_shader_parameter("eye_near_pose", _eye_near_pose)
	_ink.set_shader_parameter("eye_far_pose", _eye_far_pose)
	_ink.set_shader_parameter("eye_far_vis", _eye_far_vis)


func _effect(fx: Sprite2D, seq: String, t: float, at: Vector2, width: float, power: float, tint := Color.WHITE) -> void:
	if power < 0.005:
		fx.hide()
		return
	if not seq.is_empty():
		var textures: Array = _pictures[seq]
		fx.texture = textures[roundi(clampf(t, 0.0, 1.0) * (textures.size() - 1))]
	fx.position = at
	fx.scale = Vector2.ONE * width / float(fx.texture.get_width())
	var col := tint
	col.a = clampf(power, 0.0, 1.0)
	fx.modulate = col
	fx.show()


func _update_expressions(dt: float, snap: bool = false, instant_mix: float = 0.0) -> void:
	var reduced := _is_reduced_motion()
	if dt > 0.0 and _expression_timer > 0.0:
		_expression_timer = maxf(0.0, _expression_timer - dt)
		if _expression_timer <= 0.0:
			_explicit_expression = ""

	_expression = _resolve_active_expression()

	# Natural organic blinking (~every 3.8-5.2s, crisp 0.13s close & reopen) in serene/neutral states.
	var can_blink := (
		not reduced
		and not casting
		and _hurt <= 0.0
		and _requiem_phase.is_empty()
		and (_expression == "neutral" or _expression == "calm" or _expression == "victory")
	)
	if reduced:
		_blink_elapsed = -1.0
		_blink_weight = 0.0
	elif _blink_elapsed >= 0.0:
		if dt > 0.0:
			_blink_elapsed += dt
		if _blink_elapsed >= BLINK_DURATION:
			_blink_elapsed = -1.0
			_blink_weight = 0.0
			_blink_timer = _blink_rng.randf_range(3.8, 5.2)
		else:
			# Crisp asymmetric lid closure: quick 42% close, tiny peak hold, smooth 58% reopen.
			var u := _blink_elapsed / BLINK_DURATION
			if u < 0.42:
				_blink_weight = sin((u / 0.42) * PI * 0.5)
			elif u < 0.52:
				_blink_weight = 1.0
			else:
				var ro := (u - 0.52) / 0.48
				_blink_weight = cos(ro * PI * 0.5)
	elif can_blink and dt > 0.0:
		_blink_timer -= dt
		if _blink_timer <= 0.0:
			_blink_elapsed = 0.0
			_blink_weight = 0.0
	elif not can_blink:
		_blink_weight = move_toward(_blink_weight, 0.0, dt * 14.0)

	# Target facial expression channels — refined & faithful to Variant C aristocratic aesthetic.
	var breath := 0.5 if reduced else (0.5 + 0.5 * sin(_flow_clock * 2.1))
	var t_iris := 0.14 + 0.05 * breath + 0.28 * _stress_ratio
	var t_narrow := 0.0
	var t_calm := 0.0
	var t_pain := 0.0
	var t_victory := 0.0
	var t_rim := 0.0

	match _expression:
		"focused":
			t_iris = 0.52 + 0.22 * _stress_ratio + 0.10 * _focus_cur
			t_narrow = 0.16
			t_rim = 0.28 + 0.18 * _focus_cur
		"casting":
			t_iris = 0.84 + 0.26 * _charge_cur + 0.18 * _stress_ratio + 0.18 * _launch_flash
			t_narrow = 0.22
			t_rim = 0.62 + 0.34 * _charge_cur
		"determined":
			var req_k := maxf(_requiem_intensity, 0.72)
			t_iris = 0.96 + 0.34 * req_k + 0.16 * _stress_ratio
			t_narrow = 0.26
			t_rim = 0.78 + 0.22 * req_k
		"pain":
			var pain_k := clampf(_hurt / 0.58, 0.55, 1.0) if _hurt > 0.0 else 0.90
			t_iris = 0.28 * pain_k
			t_narrow = 0.78 * pain_k
			t_pain = pain_k
			t_rim = 0.14 * pain_k
		"calm":
			t_iris = 0.22 + 0.06 * breath
			t_narrow = 0.12
			t_calm = 1.0
			t_rim = 0.48
		"victory":
			t_iris = 0.38 + 0.08 * breath
			t_narrow = 0.08
			t_victory = 1.0
			t_rim = 0.42
		_:
			t_rim = 0.10 * _stress_ratio

	var alpha := 1.0 if snap else (instant_mix if instant_mix > 0.0 else clampf(dt * 11.5, 0.0, 1.0))
	_iris_glow = lerpf(_iris_glow, clampf(t_iris, 0.0, 1.5), alpha)
	_eye_narrow = lerpf(_eye_narrow, clampf(t_narrow, 0.0, 1.0), alpha)
	_expr_calm = lerpf(_expr_calm, t_calm, alpha)
	_expr_pain = lerpf(_expr_pain, t_pain, alpha)
	_expr_victory = lerpf(_expr_victory, t_victory, alpha)
	_face_rim = lerpf(_face_rim, clampf(t_rim, 0.0, 1.0), alpha)


func _update_recovery_embers(dt: float, spawn_rate: float) -> void:
	var reduced := _is_reduced_motion()
	if not reduced and spawn_rate > 0.01:
		_ember_spawn_accum += dt * spawn_rate
		while _ember_spawn_accum >= 1.0 and _recovery_embers.size() < 12:
			_ember_spawn_accum -= 1.0
			var spread_x := _blink_rng.randf_range(-14.0, 16.0)
			var spread_y := _blink_rng.randf_range(-12.0, 10.0)
			_recovery_embers.append({
				"pos": _palm + Vector2(spread_x, spread_y),
				"vel": Vector2(_blink_rng.randf_range(-18.0, 14.0), _blink_rng.randf_range(-52.0, -24.0)),
				"age": 0.0,
				"life": _blink_rng.randf_range(0.55, 0.92),
				"size": _blink_rng.randf_range(2.2, 4.2),
				"phase": _blink_rng.randf_range(0.0, TAU),
				"warm": _blink_rng.randf() > 0.48,
			})
	for i in range(_recovery_embers.size() - 1, -1, -1):
		var e: Dictionary = _recovery_embers[i]
		var age: float = float(e["age"]) + dt
		var life: float = float(e["life"])
		if age >= life:
			_recovery_embers.remove_at(i)
			continue
		var vel: Vector2 = e["vel"]
		var phase: float = float(e["phase"])
		var drift := Vector2(sin(_flow_clock * 4.5 + phase) * 20.0, -8.0)
		e["pos"] = Vector2(e["pos"]) + (vel + drift) * dt
		e["vel"] = vel * maxf(0.0, 1.0 - dt * 1.45)
		e["age"] = age


func _update_idle_magic(focus_t: float, charge_t: float, power_mult: float) -> void:
	_focus_cur = clampf(focus_t, 0.0, 1.0)
	_charge_cur = clampf(charge_t, 0.0, 1.0)
	var presence := clampf(power_mult, 0.0, 1.0)
	_presence_cur = presence

	var reduced := _is_reduced_motion()
	var t_flow := _flow_clock
	var breath := 0.52 if reduced else (0.5 + 0.5 * sin(t_flow * 2.35))
	var shimmer := 0.50 if reduced else (0.5 + 0.5 * sin(t_flow * 4.10 + 0.9))
	var energy := clampf(focus_t * 0.55 + charge_t * 0.45, 0.0, 1.0)

	var base_violet := Color(0.84, 0.46, 1.0).lerp(Color(1.0, 0.30, 0.68), _stress_ratio * 0.65)
	var base_core := Color(0.95, 0.66, 1.0).lerp(Color(1.0, 0.42, 0.78), _stress_ratio * 0.55 + charge_t * 0.25)
	# Subtle reactive hand/aura acknowledgement on calm (cyan-violet shimmer) and victory (starlight violet).
	var stress_tint := base_violet.lerp(Color(0.56, 0.90, 1.0), _expr_calm * 0.68).lerp(Color(0.92, 0.74, 1.0), _expr_victory * 0.45)
	var core_tint := base_core.lerp(Color(0.76, 0.96, 1.0), _expr_calm * 0.62).lerp(Color(1.0, 0.90, 1.0), _expr_victory * 0.42)

	# Smooth breathing elevation of palm vortex: fingertips in idle -> elevated breathing focus -> cast focal point.
	var bob := Vector2.ZERO if reduced else Vector2(
		sin(t_flow * 1.45) * lerpf(2.4, 3.4, focus_t) * (1.0 - charge_t * 0.70),
		cos(t_flow * 2.15) * lerpf(3.6, 5.2, focus_t) * (1.0 - charge_t * 0.70)
	)
	var idle_off := Vector2(-18.0, -14.0)
	var focus_off := Vector2(18.0, -34.0 - (0.0 if reduced else 2.6 * breath))
	var cast_off := Vector2(36.0, -6.0) if not _requiem_phase.is_empty() else Vector2(26.0, -14.0)
	var victory_lift := Vector2(0.0, -12.0 * _expr_victory)
	var base_off := idle_off.lerp(focus_off, focus_t).lerp(cast_off, charge_t) + victory_lift
	_wisp_pos = _palm + base_off + bob

	_idle_magic_active = presence > 0.10 and not casting and _hurt <= 0.0

	# 1. Soft breathing outer violet halo around palm wisp (kept crisp so Sera's face stays clean in windup)
	var halo_w := lerpf(74.0 + 12.0 * breath + 16.0 * _stress_ratio + 18.0 * (_expr_calm + _expr_victory), 148.0 + 20.0 * charge_t, energy)
	var halo_a := lerpf(0.42 + 0.12 * breath + 0.16 * _stress_ratio + 0.14 * maxf(_expr_calm, _expr_victory), 0.68 + 0.10 * charge_t, energy) * presence
	_effect(_wisp_halo, "", 0.0, _wisp_pos, halo_w, halo_a, stress_tint)

	# 2. Delicate veil-flame vortex (cast_charge_v2) present subtly in idle, swelling seamlessly on focus/cast
	var swirl_frame := lerpf(0.10 + 0.12 * shimmer, 0.25 + 0.58 * charge_t, clampf(focus_t * 0.75 + charge_t, 0.0, 1.0))
	var swirl_w := lerpf(48.0 + 8.0 * breath + 8.0 * _stress_ratio, 132.0 + 66.0 * charge_t, focus_t * (1.0 - charge_t) + charge_t)
	var swirl_a := lerpf(0.32 + 0.10 * breath + 0.12 * _stress_ratio, 0.86 + 0.14 * charge_t, clampf(focus_t * 0.85 + charge_t, 0.0, 1.0)) * presence
	_effect(_charge, "cast_charge_v2", swirl_frame, _wisp_pos, swirl_w, swirl_a, Color.WHITE.lerp(Color(0.75, 0.96, 1.0), _expr_calm * 0.55))
	_charge.rotation = 0.0 if reduced else -t_flow * lerpf(0.78, 2.05, energy)
	_charge.scale.y *= lerpf(0.84, 0.76 + charge_t * 0.24, focus_t)

	# 3. Incandescent teardrop veil-flame core floating over palm
	var core_w := lerpf(30.0 + 5.0 * shimmer + 5.0 * _stress_ratio + 6.0 * _expr_victory, 58.0 + 20.0 * charge_t, energy)
	var core_a := lerpf(0.78 + 0.14 * breath, 0.90 + 0.10 * charge_t, energy) * presence
	_effect(_wisp_core, "", 0.0, _wisp_pos, core_w, core_a, core_tint)
	_wisp_core.scale.y *= lerpf(1.18 + (0.0 if reduced else 0.07 * sin(t_flow * 3.8)), 1.0, charge_t)

	# 4. Rotating miniature arcane circle in idle, expanding seamlessly into full casting seal
	var sigil_w := lerpf(58.0 + 7.0 * breath + 10.0 * _stress_ratio + 16.0 * _expr_victory, 158.0 + 150.0 * charge_t, clampf(focus_t * 0.72 + charge_t, 0.0, 1.0))
	var sigil_a := lerpf(0.26 + 0.08 * breath + 0.14 * _stress_ratio + 0.16 * maxf(_expr_calm, _expr_victory), 0.38 + 0.48 * charge_t, clampf(focus_t * 0.65 + charge_t, 0.0, 1.0)) * presence
	_effect(_halo, "", 0.0, _wisp_pos, sigil_w, sigil_a, stress_tint.lightened(0.18))
	_halo.rotation = 0.35 if reduced else t_flow * lerpf(0.52, 1.48, energy)

	# 5. Orbiting 3D-projected arcane sparks parameters
	_orbit_power = presence * lerpf(0.86 + 0.14 * breath, 1.0, energy)
	var collapse := smoothstep(0.55, 1.0, charge_t)
	_orbit_spread = lerpf(1.0 + 0.14 * _stress_ratio + 0.12 * _expr_victory, 1.42, focus_t) * lerpf(1.0, 0.42, collapse)
	_orbit_speed = lerpf(1.0 + 0.25 * _stress_ratio, 2.55, energy)

	# 6. Rising violet arcane motes CPUParticles2D
	_idle_motes.position = _wisp_pos
	_idle_motes.emission_sphere_radius = lerpf(18.0, 32.0, energy) * lerpf(1.0, 0.55, collapse)
	_idle_motes.speed_scale = 0.35 if reduced else lerpf(1.0 + 0.25 * _stress_ratio, 1.90, energy)
	var mote_tint := Color.WHITE.lerp(Color(0.66, 0.96, 1.0), _expr_calm * 0.70)
	mote_tint.a = presence * lerpf(0.78 + 0.22 * _stress_ratio, 1.0, energy)
	_idle_motes.modulate = mote_tint
	_idle_motes.emitting = presence > 0.22

	# 7. Wet obsidian floor violet reflection pulsing beneath Sera
	var floor_x := lerpf(496.0, _wisp_pos.x, 0.52)
	var floor_pos := Vector2(floor_x, FEET.y + 4.0)
	var floor_w := lerpf(210.0 + 18.0 * breath + 28.0 * _stress_ratio, 330.0 + 64.0 * charge_t, energy)
	var floor_a := lerpf(0.18 + 0.08 * breath + 0.12 * _stress_ratio, 0.46 + 0.14 * charge_t, energy) * presence
	_effect(_floor_glow, "", 0.0, floor_pos, floor_w, floor_a, stress_tint)
	_floor_glow.scale.y *= 0.155
	_effect(_floor_core, "", 0.0, Vector2(_wisp_pos.x, FEET.y + 2.0), floor_w * 0.46, floor_a * 0.72, core_tint)
	_floor_core.scale.y *= 0.11

	# 8. Dynamic shader glow, wind strength & reactive cast_surge
	var target_glow := lerpf(
		0.42 + 0.14 * breath + 0.32 * _stress_ratio + 0.16 * maxf(_expr_calm, _expr_victory),
		1.20 + 0.48 * charge_t + 0.22 * _stress_ratio,
		clampf(focus_t * 0.65 + charge_t * 0.35, 0.0, 1.0)
	) * lerpf(0.28, 1.0, presence)
	_magic_glow = clampf(target_glow, 0.0, 2.0)

	var target_surge := clampf(
		focus_t * 0.58 + charge_t * 0.92 + _launch_flash * 0.45 + _stress_ratio * 0.18 + _expr_victory * 0.22,
		0.0,
		2.0
	)
	_cast_surge = lerpf(_cast_surge, target_surge, 0.28)

	if reduced:
		_wind_strength = 0.0
	else:
		var breeze := 0.94 + 0.12 * sin(t_flow * 0.68) + 0.16 * _stress_ratio
		_wind_strength = clampf(lerpf(breeze, 1.34, energy) * lerpf(0.75, 1.0, presence), 0.0, 1.5)


func _push_shader_uniforms() -> void:
	_ink.set_shader_parameter("magic_glow", _magic_glow)
	_ink.set_shader_parameter("wind_strength", _wind_strength)
	_ink.set_shader_parameter("flow_time", _flow_clock)
	_ink.set_shader_parameter("stress_ratio", _stress_ratio)
	_ink.set_shader_parameter("cast_surge", _cast_surge)
	_ink.set_shader_parameter("hurt_impulse", _hurt_impulse)
	_ink.set_shader_parameter("eye_near_pose", _eye_near_pose)
	_ink.set_shader_parameter("eye_far_pose", _eye_far_pose)
	_ink.set_shader_parameter("eye_far_vis", _eye_far_vis)
	_ink.set_shader_parameter("blink_weight", _blink_weight)
	_ink.set_shader_parameter("iris_glow", _iris_glow)
	_ink.set_shader_parameter("eye_narrow", _eye_narrow)
	_ink.set_shader_parameter("expr_calm", _expr_calm)
	_ink.set_shader_parameter("expr_pain", _expr_pain)
	_ink.set_shader_parameter("expr_victory", _expr_victory)
	_ink.set_shader_parameter("face_rim", _face_rim)


func body_sprite() -> Sprite2D:
	return _body


func follow_card(prep: float) -> void:
	_following_card = true
	_campaign_cast = true
	_windup = prep


func sample_spell(elapsed: float, arrived: bool) -> void:
	if not casting or not _following_card:
		return
	_sample_frame = Engine.get_process_frames()
	# A amostra final inclui o próprio quadro de impacto, mesmo com arredondamento.
	_elapsed = _windup+FLIGHT+0.00001 if arrived else minf(elapsed,_windup+FLIGHT-0.00001)
	_update_spell(0.0)
	if arrived:
		_following_card = false


func cast(target: Vector2 = EYE) -> void:
	_following_card = false
	_campaign_cast = false
	for fx in [_spark,_bolt,_burst,_impact_sigil]:
		fx.hide()
	_bolt_sparks.emitting = false
	_trail = -1.0
	_spell_target = target
	focused = false
	casting = true
	_hurt = 0.0
	_hurt_impulse = 0.0
	_requiem_phase = ""
	_requiem_time = 0.0
	_requiem_intensity = 0.0
	if _expression_timer <= 0.0:
		_explicit_expression = ""
	_start = _pose
	_windup = lerpf(0.87, 0.53, _pose / PREVIEW)
	_elapsed = 0.0
	_launched = false
	_struck = false
	_impact_t = -1.0
	_launch_flash = 0.0
	_release_recoil = 0.0
	_update_expressions(0.0, false, 0.45)


func play_requiem_pose(phase: String) -> void:
	var key := phase.strip_edges().to_lower()
	if key.is_empty() or key == "idle":
		_requiem_phase = ""
		_requiem_time = 0.0
		_requiem_intensity = 0.0
		if _explicit_expression == "determined" and _expression_timer <= 0.0:
			_explicit_expression = ""
		_pose = 0.0
		_clock = 0.0
		if not casting and _hurt <= 0.0 and not _clips.is_empty():
			_frame(IDLE, 0)
			_update_idle_magic(0.0, 0.0, 1.0)
			_update_expressions(0.0, false, 0.45)
			_push_shader_uniforms()
			_queue_fx_redraw()
		return
	focused = false
	casting = false
	_hurt = 0.0
	_hurt_impulse = 0.0
	_pose = 0.0
	if _expression_timer <= 0.0:
		_explicit_expression = ""
	var continuing_channel := (
		(_requiem_phase == "darken" or _requiem_phase == "eyes_banner" or _requiem_phase == "channel")
		and (key == "eyes_banner" or key == "channel")
	)
	_requiem_phase = key
	if not continuing_channel:
		_requiem_time = 0.0
	match key:
		"darken":
			_requiem_intensity = 0.85
		"eyes_banner":
			_requiem_intensity = 0.94
		"channel":
			_requiem_intensity = 1.0
		"release":
			_requiem_intensity = 1.0
			_launch_flash = 1.0
			_release_recoil = 1.0
			_origin = _palm
		"explosion":
			_requiem_intensity = 0.90
		_:
			_requiem_intensity = 0.85
	if not _clips.is_empty():
		_update_requiem(0.0)
		_update_expressions(0.0, false, 0.55)
		_push_shader_uniforms()
		_queue_fx_redraw()


func set_requiem_mode(active: bool, intensity: float = 1.0) -> void:
	if not active:
		play_requiem_pose("idle")
		return
	_requiem_intensity = clampf(intensity, 0.0, 1.0)
	if _requiem_phase.is_empty():
		play_requiem_pose("channel")


func hurt() -> void:
	_requiem_phase = ""
	_requiem_time = 0.0
	_requiem_intensity = 0.0
	_pose = 0.0
	_hurt = 0.58
	_hurt_impulse = 1.0
	_explicit_expression = "pain"
	_expression_timer = 0.65
	_update_expressions(0.0, false, 0.72)


func reset() -> void:
	_following_card = false
	_campaign_cast = false
	casting = false
	focused = false
	_requiem_phase = ""
	_requiem_time = 0.0
	_requiem_intensity = 0.0
	_pose = 0.0
	_ready_speed = 0.0
	_clock = 0.0
	_hurt = 0.0
	_hurt_impulse = 0.0
	_cast_surge = 0.0
	_hit_stop = 0.0
	_stress_ratio = 0.0
	_trail = -1.0
	_launch_flash = 0.0
	_release_recoil = 0.0
	_impact_t = -1.0
	_launched = false
	_struck = false
	_focus_cur = 0.0
	_charge_cur = 0.0
	_presence_cur = 1.0
	_explicit_expression = ""
	_expression_timer = 0.0
	_expression = "neutral"
	_blink_rng.seed = 0x594D4
	_blink_timer = _blink_rng.randf_range(3.8, 5.2)
	_blink_elapsed = -1.0
	_blink_weight = 0.0
	_recovery_embers.clear()
	_ember_spawn_accum = 0.0
	_bolt_sparks.emitting = false
	_impact_sparks.emitting = false
	for fx in [_bolt, _burst, _spark, _impact_sigil]:
		fx.hide()
	_frame(IDLE, 0)
	_update_idle_magic(0.0, 0.0, 1.0)
	_update_expressions(0.0, true)
	_push_shader_uniforms()
	_queue_fx_redraw()


func _process(dt: float) -> void:
	if _hit_stop > 0.0:
		_hit_stop = maxf(0.0, _hit_stop - dt)
		_push_shader_uniforms()
		_queue_fx_redraw()
		return

	if casting or _hurt>0.0 or not _requiem_phase.is_empty():
		_ready_speed=0.0
	_clock += dt
	_flow_clock += dt
	if _launch_flash > 0.0:
		_launch_flash = maxf(0.0, _launch_flash - dt * 3.6)
	if _release_recoil > 0.0:
		_release_recoil = maxf(0.0, _release_recoil - dt * 2.55)
	if _hurt_impulse > 0.0:
		# Sharp physical recoil snap decaying smoothly back into calm hair flow.
		_hurt_impulse = maxf(0.0, _hurt_impulse - dt * 2.35)

	var ember_rate := 0.0
	if casting:
		if not _following_card and _sample_frame!=Engine.get_process_frames():
			var gs := get_node_or_null("/root/GameState") if _campaign_cast else null
			_update_spell(dt * (float(gs.get("battle_speed")) if gs else 1.0))
		if _struck:
			ember_rate = 14.0
	elif not _requiem_phase.is_empty():
		_update_requiem(dt)
		if _requiem_phase == "explosion":
			ember_rate = 16.0
	elif _hurt > 0.0:
		_hurt = maxf(0.0, _hurt - dt)
		var p_idx := int((1.0 - _hurt / 0.58) * (_clips[PAIN].frames.size() - 1))
		_frame(PAIN, p_idx)
		var recover_p := lerpf(0.22, 0.90, 1.0 - _hurt / 0.58)
		_update_idle_magic(0.0, 0.0, recover_p)
		_cast_surge = lerpf(_cast_surge, 0.0, clampf(dt * 8.0, 0.0, 1.0))
		if _hurt <= 0.0:
			_clock = 0.0
	else:
		# Avança sobre os quadros originais sem interromper o movimento ao inverter o foco.
		var goal := PREVIEW if focused else 0.0
		var gap := goal-_pose
		var velocity := signf(gap)*minf(154.0 if focused else 192.0, sqrt(2.0*1150.0*absf(gap)))
		_ready_speed = move_toward(_ready_speed,velocity,dt*1150.0)
		_pose = clampf(_pose + _ready_speed*dt,0.0,PREVIEW)
		if absf(gap)<0.05 or (_pose-goal)*gap>=0.0:
			_pose=goal
			_ready_speed=0.0
		if _pose > 0.0:
			var sway := 0.0 if _is_reduced_motion() else sin(_clock * 3.0) * smoothstep(50.0, 60.0, _pose) * 2.0
			_frame(CAST, roundi(_pose + sway))
		else:
			_frame(IDLE, int(_clock * float(_clips[IDLE].fps)) % _clips[IDLE].frames.size())
		var focus_t := smoothstep(0.0, PREVIEW, _pose)
		_update_idle_magic(focus_t, 0.0, 1.0)
		if _expr_calm > 0.15 or _expr_victory > 0.15:
			ember_rate = 5.0

	_update_recovery_embers(dt, ember_rate)
	_update_expressions(dt, false)
	_push_shader_uniforms()
	_queue_fx_redraw()


func _update_requiem(dt: float) -> void:
	if _clips.is_empty():
		return
	_requiem_time += dt
	var reduced := _is_reduced_motion()
	var pulse := 0.5 if reduced else (0.5 + 0.5 * sin(_flow_clock * 5.2))
	var ch_id := REQUIEM_CHANNEL if _clips.has(REQUIEM_CHANNEL) else CAST
	var rel_id := REQUIEM_RELEASE if _clips.has(REQUIEM_RELEASE) else CAST
	var glow_boost := 1.72
	var wind_boost := 1.45
	var surge_boost := 1.55
	var presence := 1.0
	var charge_t := 0.85

	match _requiem_phase:
		"darken", "eyes_banner", "channel":
			var ch_clip: Dictionary = _clips[ch_id]
			var f_count: int = ch_clip.frames.size()
			var fps := float(ch_clip.get("fps", 60))
			var idx := int(_requiem_time * fps * (0.45 if reduced else 1.05)) % maxi(1, f_count)
			_frame(ch_id, idx)
			var ramp := clampf(_requiem_time / 0.45, 0.0, 1.0)
			var phase_bias := 0.0 if _requiem_phase == "darken" else (0.12 if _requiem_phase == "eyes_banner" else 0.24)
			charge_t = clampf(0.55 + 0.45 * ramp + phase_bias * 0.5, 0.0, 1.0)
			glow_boost = clampf(lerpf(1.55, 1.98, clampf(ramp * 0.75 + phase_bias, 0.0, 1.0)) + 0.08 * pulse, 1.55, 2.0)
			wind_boost = lerpf(1.32, 1.48, clampf(ramp + phase_bias, 0.0, 1.0))
			surge_boost = lerpf(1.18, 1.78, clampf(ramp + phase_bias, 0.0, 1.0))
		"release":
			var rel_clip: Dictionary = _clips[rel_id]
			var max_idx: int = rel_clip.frames.size() - 1
			var rel_start := mini(22, max_idx)
			var rel_peak := mini(34, max_idx)
			var thrust_u := clampf(_requiem_time / 0.24, 0.0, 1.0)
			var frame_f := lerpf(float(rel_start), float(rel_peak), 1.0 - pow(1.0 - thrust_u, 2.4))
			if thrust_u >= 1.0 and not reduced:
				frame_f += sin(_requiem_time * 18.0) * 0.85
			_frame(rel_id, clampi(roundi(frame_f), 0, max_idx))
			_origin = _palm
			charge_t = 1.0
			glow_boost = 2.0
			wind_boost = 1.5
			surge_boost = 2.0
		"explosion":
			var rel_clip: Dictionary = _clips[rel_id]
			var max_idx: int = rel_clip.frames.size() - 1
			var rec_start := mini(35, max_idx)
			var u := clampf(_requiem_time / 0.76, 0.0, 1.0)
			var eased := smoothstep(0.0, 1.0, u)
			var idx := clampi(roundi(lerpf(float(rec_start), float(max_idx), eased)), 0, max_idx)
			_frame(rel_id, idx)
			charge_t = lerpf(0.95, 0.0, eased)
			glow_boost = lerpf(1.92, 0.56, eased)
			wind_boost = lerpf(1.45, 0.98, eased)
			surge_boost = lerpf(1.85, 0.15, eased)
			presence = lerpf(1.0, 0.95, eased)
		_:
			var fallback_clip: Dictionary = _clips[ch_id]
			_frame(ch_id, int(_requiem_time * 60.0) % maxi(1, fallback_clip.frames.size()))

	_update_idle_magic(1.0 if _requiem_phase != "explosion" else lerpf(1.0, 0.0, clampf(_requiem_time / 0.76, 0.0, 1.0)), charge_t, presence)
	_idle_magic_active = false
	_magic_glow = clampf(maxf(_magic_glow, glow_boost * _requiem_intensity), 0.0, 2.0)
	_cast_surge = clampf(maxf(_cast_surge, surge_boost * lerpf(0.65, 1.0, _requiem_intensity)), 0.0, 2.0)
	_wind_strength = 0.0 if reduced else clampf(maxf(_wind_strength, wind_boost * lerpf(0.65, 1.0, _requiem_intensity)), 0.0, 1.5)
	# Supercharge palm aura & floor reflection during Requiem channeling and release (keep Sera's face crisp!).
	var flare := (1.10 + 0.12 * charge_t + 0.06 * pulse) * lerpf(0.85, 1.0, _requiem_intensity)
	if _requiem_phase != "explosion" or _requiem_time < 0.45:
		_wisp_halo.scale *= flare
		_wisp_halo.modulate.a = minf(_wisp_halo.modulate.a, 0.72)
		_charge.modulate.a = minf(_charge.modulate.a, 0.84)
		_halo.scale *= flare
		_floor_glow.scale.x *= (1.12 + 0.18 * charge_t)
		_floor_glow.modulate.a = clampf(_floor_glow.modulate.a * 1.45, 0.0, 0.92)
		_floor_core.modulate.a = clampf(_floor_core.modulate.a * 1.40, 0.0, 0.88)


func _update_spell(dt: float) -> void:
	_elapsed += dt
	var clip: Dictionary = _clips[CAST]
	var launch := int(clip.release)
	var contact := int(clip.impact)
	if _elapsed < _windup:
		var u := _elapsed / _windup
		var k := lerpf(_start, float(launch), u)
		_frame(CAST, roundi(k))
		var focus_t := smoothstep(0.0, PREVIEW, k)
		var charge_t := smoothstep(0.0, 0.92, u)
		_update_idle_magic(focus_t, charge_t, 1.0)
		_cast_surge = clampf(maxf(_cast_surge, lerpf(0.55, 1.55, charge_t)), 0.0, 2.0)
		return

	if not _launched:
		_launched = true
		_frame(CAST, launch)
		_origin = _palm
		_launch_flash = 1.0
		_release_recoil = 1.0
		_cast_surge = 1.85
		_bolt_sparks.position = _origin
		_bolt_sparks.emitting = true
		var am := get_tree().root.get_node_or_null("/root/AudioManager") if get_tree() != null else null
		if am != null:
			am.play("epiphany", 0.02)

	var t := clampf((_elapsed - _windup) / FLIGHT, 0.0, 1.0)
	var rest := clampf((_elapsed - _windup - FLIGHT) / TAIL, 0.0, 1.0)
	if t < 1.0:
		_frame(CAST, roundi(lerpf(float(launch), float(contact), t)))
		_update_idle_magic(1.0, 1.0, 1.0 - smoothstep(0.0, 0.36, t))
		_cast_surge = clampf(lerpf(1.85, 0.95, t), 0.0, 2.0)
		_trail = t
		var head := _point(t)
		var angle := (_point(t + 0.015) - head).angle()
		var width := 195.0 + 158.0 * smoothstep(0.0, 0.48, t)
		_effect(_bolt, "projectile_v2", t, head - Vector2.RIGHT.rotated(angle) * width * 0.28, width, 1.0)
		_bolt.rotation = angle
		_effect(_spark, "", 0.0, head, 108.0, 1.0)
		_bolt_sparks.position = head
		_bolt_sparks.direction = -Vector2.RIGHT.rotated(angle)
	else:
		if not _struck:
			_struck = true
			_bolt.hide()
			_spark.hide()
			_bolt_sparks.emitting = false
			_impact_t = 0.0
			_impact_sparks.position = _spell_target
			_impact_sparks.restart()
			_impact_sparks.emitting = true
			_update_idle_magic(0.0, 0.0, 0.0)
			struck.emit()
		_frame(CAST, roundi(lerpf(float(contact), float(clip.frames.size() - 1), rest)))
		_trail = 1.0 + rest * 2.8
		_impact_t = rest
		var burst_a := 1.0 - smoothstep(0.54, 0.98, rest)
		_effect(_burst, "impact_v2", rest, _spell_target, 335.0 + 180.0 * sqrt(rest), burst_a)
		# Expanding gothic arcane sigil imprint on contact
		var sigil_a := (1.0 - smoothstep(0.10, 0.62, rest)) * (0.48 if _is_reduced_motion() else 0.78)
		var sigil_w := 135.0 + 275.0 * (1.0 - pow(1.0 - minf(rest * 1.4, 1.0), 3.0))
		_effect(_impact_sigil, "", 0.0, _spell_target, sigil_w, sigil_a, Color(0.92, 0.42, 1.0))
		_impact_sigil.rotation = rest * 1.15
		# Smoothly rekindle idle floating magic as Sera returns to idle stance
		var rekindle := smoothstep(0.42, 1.0, rest)
		_update_idle_magic(0.0, 0.0, rekindle)
		_cast_surge = lerpf(0.85, 0.0, smoothstep(0.0, 0.85, rest))
		if rest >= 1.0:
			casting = false
			_trail = -1.0
			_impact_t = -1.0
			_pose = 0.0
			_clock = 0.0
			_burst.hide()
			_impact_sigil.hide()
			if _explicit_expression == "casting" and _expression_timer <= 0.0:
				_explicit_expression = ""
			recovered.emit()


func _point(t: float) -> Vector2:
	return _origin.lerp(_spell_target, t) - Vector2(0.0, 75.0 * sin(t * PI))


func _queue_fx_redraw() -> void:
	_fx_back.queue_redraw()
	_fx_front.queue_redraw()


func _draw_orbit_pass(canvas: Node2D, front_half: bool) -> void:
	if _orbit_power < 0.02:
		return
	var reduced := _is_reduced_motion()
	var base_phase := 0.0 if reduced else _flow_clock * 1.55 * _orbit_speed
	var tints: Array[Color] = [
		Color("e69dff"),
		Color("ff4fa3"),
		Color("b978ff"),
	]
	var radii_x: Array[float] = [34.0, 43.0, 27.0]
	var radii_y: Array[float] = [13.5, 16.5, 11.0]
	var tilts: Array[float] = [0.36, -0.54, 1.02]
	var speeds: Array[float] = [1.0, -0.78, 1.32]

	for i in ORBIT_COUNT:
		var ang: float = base_phase * speeds[i] + float(i) * (TAU / float(ORBIT_COUNT))
		var oz := sin(ang)
		if front_half and oz < 0.0:
			continue
		if (not front_half) and oz >= 0.0:
			continue

		var rx: float = radii_x[i] * _orbit_spread
		var ry: float = radii_y[i] * _orbit_spread
		var tilt: float = tilts[i]
		var pos := _orbit_pos(ang, rx, ry, tilt)
		var depth_scale := lerpf(0.70, 1.28, (oz + 1.0) * 0.5)
		var depth_alpha := lerpf(0.36, 1.0, (oz + 1.0) * 0.5) * _orbit_power

		var col: Color = tints[i].lerp(Color("ff3d82"), _stress_ratio * 0.42).lerp(Color("7aeaff"), _expr_calm * 0.65)
		# Delicate curved comet tail behind each orbiting spark
		if not reduced:
			var prev := pos
			for s in range(1, 5):
				var tail_ang: float = ang - float(s) * 0.17 * signf(speeds[i])
				var tp := _orbit_pos(tail_ang, rx, ry, tilt)
				var tc := col
				tc.a = depth_alpha * (1.0 - float(s) / 5.0) * 0.46
				canvas.draw_line(prev, tp, tc, 2.2 * depth_scale * (1.0 - float(s) * 0.18), true)
				prev = tp

		# Soft glowing halo + crisp 4-point arcane star rune glint
		var halo_c := col
		halo_c.a = depth_alpha * 0.28
		canvas.draw_circle(pos, 6.2 * depth_scale, halo_c)
		var mid_c := col.lightened(0.28)
		mid_c.a = depth_alpha * 0.72
		canvas.draw_circle(pos, 2.7 * depth_scale, mid_c)

		var star_r := 5.2 * depth_scale
		var star_c := Color(1.0, 0.94, 1.0, depth_alpha * 0.92)
		canvas.draw_line(pos - Vector2(star_r, 0.0), pos + Vector2(star_r, 0.0), star_c, 1.15, true)
		canvas.draw_line(pos - Vector2(0.0, star_r * 1.25), pos + Vector2(0.0, star_r * 1.25), star_c, 1.15, true)


func _draw_wrist_runes(canvas: Node2D, front_half: bool) -> void:
	# Subtle painterly amethyst mini crystal runes orbiting Sera's wrist/palm nexus during hover & conjuration.
	var active := clampf(_focus_cur * 0.85 + _charge_cur + _expr_calm * 0.55 + _expr_victory * 0.65, 0.0, 1.0) * _presence_cur
	if active < 0.04:
		return
	var reduced := _is_reduced_motion()
	var wrist_anchor := _palm.lerp(_wisp_pos, 0.20) + Vector2(-3.0, 5.0)
	var phase := 0.0 if reduced else _flow_clock * lerpf(1.70, 3.40, _charge_cur)
	var ring_rx := lerpf(20.0, 14.5, _charge_cur)
	var ring_ry := lerpf(7.8, 5.8, _charge_cur)
	for i in WRIST_RUNE_COUNT:
		var ang := phase + float(i) * (TAU / float(WRIST_RUNE_COUNT))
		var oz := sin(ang)
		if front_half and oz < 0.0:
			continue
		if (not front_half) and oz >= 0.0:
			continue
		var local := Vector2(cos(ang) * ring_rx, sin(ang) * ring_ry).rotated(-0.42)
		var pos := wrist_anchor + local
		var ds := lerpf(0.72, 1.18, (oz + 1.0) * 0.5)
		var da := lerpf(0.30, 0.78, (oz + 1.0) * 0.5) * active
		var rune_col := Color("c97aff").lerp(Color("ff5ca8"), _charge_cur * 0.45 + _stress_ratio * 0.28).lerp(Color("7aeaff"), _expr_calm * 0.72)
		# Soft luminous aura + translucent faceted mini crystal diamond (painterly, zero harsh outline)
		var soft_c := rune_col
		soft_c.a = da * 0.24
		canvas.draw_circle(pos, 5.5 * ds, soft_c)
		var rx := 2.4 * ds
		var ry := 4.2 * ds
		var pts := PackedVector2Array([
			pos + Vector2(0.0, -ry),
			pos + Vector2(rx, 0.0),
			pos + Vector2(0.0, ry),
			pos + Vector2(-rx, 0.0),
		])
		var fill_c := rune_col.lightened(0.22)
		fill_c.a = da * 0.56
		canvas.draw_colored_polygon(pts, fill_c)
		var core_c := Color(1.0, 0.94, 1.0, da * 0.72)
		canvas.draw_circle(pos, 1.15 * ds, core_c)


func _draw_fingertip_filaments(canvas: Node2D) -> void:
	# 3 delicate silky violet-magenta energy filaments streaming organically from Sera's fingertips into her palm vortex.
	var strength := clampf(0.14 + _focus_cur * 0.62 + _charge_cur * 0.36 + _expr_calm * 0.30 + _expr_victory * 0.30, 0.0, 1.0) * _presence_cur
	if strength < 0.06:
		return
	var reduced := _is_reduced_motion()
	var dir := (_wisp_pos - _palm)
	var dist := dir.length()
	if dist < 4.0:
		return
	var perp := Vector2(-dir.y, dir.x).normalized()
	var tip_offsets: Array[Vector2] = [
		Vector2(-7.5, -3.5),
		Vector2(1.5, -7.5),
		Vector2(8.0, 1.5),
	]
	var tints: Array[Color] = [
		Color("c66cff"),
		Color("ff52a0"),
		Color("a85eff"),
	]
	for i in FILAMENT_COUNT:
		var start_p := _palm + tip_offsets[i] * lerpf(0.60, 1.05, maxf(_focus_cur, _charge_cur))
		var arch_side := (-0.85 if i == 0 else (0.85 if i == 2 else 0.12))
		var wave_v := 0.0 if reduced else sin(_flow_clock * (2.9 + float(i) * 0.8) + float(i) * 2.1) * lerpf(3.2, 6.8, maxf(_focus_cur, _charge_cur))
		var ctrl := start_p.lerp(_wisp_pos, 0.48) + perp * (arch_side * lerpf(6.0, 12.5, _focus_cur) + wave_v)
		var col: Color = tints[i].lerp(Color("ff3d82"), _stress_ratio * 0.35 + _charge_cur * 0.25).lerp(Color("70ebff"), _expr_calm * 0.72)
		var prev := start_p
		for s in range(1, 11):
			var u := float(s) / 10.0
			var inv := 1.0 - u
			var p := start_p * (inv * inv) + ctrl * (2.0 * inv * u) + _wisp_pos * (u * u)
			var taper := pow(sin(u * PI), 1.45)
			var outer_c := col
			outer_c.a = strength * taper * 0.26
			canvas.draw_line(prev, p, outer_c, lerpf(2.8, 4.6, _charge_cur) * (0.45 + 0.55 * taper), true)
			var core_c := col.lightened(0.38)
			core_c.a = strength * taper * 0.58
			canvas.draw_line(prev, p, core_c, lerpf(0.85, 1.35, _charge_cur) * (0.5 + 0.5 * taper), true)
			prev = p


func _draw_windup_conjuration(canvas: Node2D) -> void:
	# Painterly contra-rotating arcane rings tightening around Sera's outstretched palm + wispy inward spiral light motes.
	var energy := clampf(_focus_cur * 0.38 + _charge_cur * 0.92, 0.0, 1.0) * _presence_cur
	if energy < 0.08:
		return
	var reduced := _is_reduced_motion()
	var tighten := smoothstep(0.0, 1.0, _charge_cur)
	var outer_r := lerpf(54.0, 32.0, tighten) * lerpf(0.82, 1.06, _focus_cur)
	var inner_r := lerpf(34.0, 18.0, tighten)
	var rot_cw := 0.0 if reduced else _flow_clock * lerpf(0.95, 2.85, tighten)
	var rot_ccw := 0.0 if reduced else -_flow_clock * lerpf(1.35, 3.60, tighten)

	var ring_col := Color("c86eff").lerp(Color("ff4296"), tighten * 0.45 + _stress_ratio * 0.30).lerp(Color("7aeaff"), _expr_calm * 0.65)

	# Outer softly glowing segmented contra-rotating gothic arcs (6 segments)
	for seg in 6:
		var a0 := rot_cw + float(seg) * (TAU / 6.0)
		var a1 := a0 + (TAU / 6.0) * 0.58
		var c_glow := ring_col
		c_glow.a = energy * lerpf(0.11, 0.24, tighten)
		canvas.draw_arc(_wisp_pos, outer_r, a0, a1, 12, c_glow, lerpf(3.4, 5.2, tighten), true)
		var c_core := ring_col.lightened(0.26)
		c_core.a = energy * lerpf(0.22, 0.58, tighten)
		canvas.draw_arc(_wisp_pos, outer_r, a0, a1, 12, c_core, lerpf(1.0, 1.65, tighten), true)

	# Inner delicate counter-rotating filigree arcs (4 segments)
	for seg in 4:
		var b0 := rot_ccw + float(seg) * (TAU / 4.0)
		var b1 := b0 + (TAU / 4.0) * 0.54
		var c_in_g := ring_col
		c_in_g.a = energy * lerpf(0.12, 0.28, tighten)
		canvas.draw_arc(_wisp_pos, inner_r, b0, b1, 10, c_in_g, lerpf(2.8, 4.4, tighten), true)
		var c_in := ring_col.lightened(0.36)
		c_in.a = energy * lerpf(0.24, 0.66, tighten)
		canvas.draw_arc(_wisp_pos, inner_r, b0, b1, 10, c_in, lerpf(0.95, 1.5, tighten), true)

	# Wispy inward-pulling violet spiral light streaks converging smoothly into palm core during cast windup.
	if _charge_cur > 0.05 and not reduced:
		for m in 7:
			var cycle := fposmod(_flow_clock * 1.65 + float(m) / 7.0, 1.0)
			var r_m := lerpf(outer_r * 1.48, 5.0, pow(cycle, 1.35))
			var ang_m := float(m) * (TAU / 7.0) + cycle * 2.55 + _flow_clock * 0.8
			var pm := _wisp_pos + Vector2(cos(ang_m), sin(ang_m) * 0.84) * r_m
			var pm_mid := _wisp_pos + Vector2(cos(ang_m - 0.14), sin(ang_m - 0.14) * 0.84) * (r_m + 6.0)
			var pm_tail := _wisp_pos + Vector2(cos(ang_m - 0.28), sin(ang_m - 0.28) * 0.84) * (r_m + 13.0)
			var ma := sin(cycle * PI) * _charge_cur * _presence_cur
			var mc := ring_col
			mc.a = ma * 0.34
			canvas.draw_line(pm_tail, pm_mid, mc, 2.2, true)
			mc = ring_col.lightened(0.35)
			mc.a = ma * 0.68
			canvas.draw_line(pm_mid, pm, mc, 1.35, true)
			var head_glow := ring_col.lightened(0.45)
			head_glow.a = ma * 0.42
			canvas.draw_circle(pm, 3.0 * (1.0 - cycle * 0.35), head_glow)


func _draw_serene_acknowledgements(canvas: Node2D) -> void:
	var reduced := _is_reduced_motion()
	# Gentle restorative cyan-violet mist shimmer & twinkling motes across Sera's palm aura during "calm"
	if _expr_calm > 0.05 and _presence_cur > 0.10:
		var calm_r := 32.0 + (0.0 if reduced else sin(_flow_clock * 2.8) * 4.0)
		var mist_outer := Color(0.52, 0.90, 1.0, _expr_calm * 0.14 * _presence_cur)
		canvas.draw_arc(_wisp_pos, calm_r, 0.0, TAU, 36, mist_outer, 6.0, true)
		var mist_inner := Color(0.76, 0.96, 1.0, _expr_calm * 0.28 * _presence_cur)
		canvas.draw_arc(_wisp_pos, calm_r * 0.88, 0.0, TAU, 36, mist_inner, 1.3, true)
		for k in 5:
			var ang := (0.0 if reduced else _flow_clock * 0.78) + float(k) * (TAU / 5.0)
			var r_k := calm_r * (0.78 + 0.24 * sin(float(k) * 1.9 + _flow_clock * 2.0))
			var p := _wisp_pos + Vector2(cos(ang), sin(ang) * 0.72) * r_k
			var halo_c := Color(0.58, 0.92, 1.0, _expr_calm * 0.24 * _presence_cur)
			canvas.draw_circle(p, 5.2, halo_c)
			var sc := Color(0.88, 0.99, 1.0, _expr_calm * 0.68 * _presence_cur)
			canvas.draw_line(p - Vector2(3.8, 0.0), p + Vector2(3.8, 0.0), sc, 1.0, true)
			canvas.draw_line(p - Vector2(0.0, 4.8), p + Vector2(0.0, 4.8), sc, 1.0, true)

	# Serene elevated violet starlight halo on "victory" (soft gossamer moonlight ring + tapered starlight flares)
	if _expr_victory > 0.05 and _presence_cur > 0.10:
		var v_center := _wisp_pos + Vector2(0.0, -6.0)
		var rot := 0.0 if reduced else _flow_clock * 0.45
		var halo_r := 38.0 + (0.0 if reduced else sin(_flow_clock * 2.1) * 3.0)
		var v_mist := Color(0.84, 0.62, 1.0, _expr_victory * 0.15 * _presence_cur)
		canvas.draw_arc(v_center, halo_r, 0.0, TAU, 40, v_mist, 6.5, true)
		var v_fine := Color(0.96, 0.86, 1.0, _expr_victory * 0.34 * _presence_cur)
		canvas.draw_arc(v_center, halo_r, 0.0, TAU, 40, v_fine, 1.15, true)
		# Tapered celestial starlight flares (4 primary cardinal + 4 delicate diagonal)
		for ray in 8:
			var a := rot + float(ray) * (TAU / 8.0)
			var d_vec := Vector2(cos(a), sin(a))
			var is_major := (ray % 2 == 0)
			var r0 := halo_r * 0.30
			var r_mid := halo_r * (0.92 if is_major else 0.72)
			var r1 := halo_r * (1.30 if is_major else 0.96)
			var c_base := Color(0.96, 0.84, 1.0, _expr_victory * (0.42 if is_major else 0.22) * _presence_cur)
			var c_tip := Color(0.92, 0.74, 1.0, _expr_victory * (0.16 if is_major else 0.08) * _presence_cur)
			canvas.draw_line(v_center + d_vec * r0, v_center + d_vec * r_mid, c_base, 1.4 if is_major else 0.95, true)
			canvas.draw_line(v_center + d_vec * r_mid, v_center + d_vec * r1, c_tip, 0.85, true)


func _draw_recovery_embers(canvas: Node2D) -> void:
	for e in _recovery_embers:
		var u := clampf(float(e["age"]) / maxf(0.01, float(e["life"])), 0.0, 1.0)
		var fade := sin(u * PI)
		var pos: Vector2 = e["pos"]
		var sz: float = float(e["size"]) * (1.0 - 0.35 * u)
		var col := (Color("ff6ab8") if bool(e["warm"]) else Color("c580ff")).lerp(Color("7aeaff"), _expr_calm * 0.65)
		var halo := col
		halo.a = fade * 0.36
		canvas.draw_circle(pos, sz * 1.9, halo)
		var core := Color(1.0, 0.94, 1.0, fade * 0.88)
		canvas.draw_circle(pos, sz * 0.65, core)


func _orbit_pos(ang: float, rx: float, ry: float, tilt: float) -> Vector2:
	var local := Vector2(cos(ang) * rx, sin(ang) * ry)
	return _wisp_pos + local.rotated(tilt)


func _draw_back_fx() -> void:
	_draw_orbit_pass(_fx_back, false)
	_draw_wrist_runes(_fx_back, false)


func _draw_front_fx() -> void:
	_draw_fingertip_filaments(_fx_front)
	_draw_windup_conjuration(_fx_front)
	_draw_serene_acknowledgements(_fx_front)
	_draw_orbit_pass(_fx_front, true)
	_draw_wrist_runes(_fx_front, true)
	_draw_recovery_embers(_fx_front)

	# Crisp luminous arcane petal/spark recoil ring + harmonic trailing sigil echo at Sera's palm upon launch.
	if _launch_flash > 0.01:
		var prog := 1.0 - _launch_flash
		var rm := 0.48 if _is_reduced_motion() else 1.0
		var r := 18.0 + 76.0 * (1.0 - pow(1.0 - prog, 3.0))
		var ring_glow := Color("b448ff")
		ring_glow.a = _launch_flash * 0.24 * rm
		_fx_front.draw_arc(_origin, r, 0.0, TAU, 36, ring_glow, 7.5 * _launch_flash + 1.5, true)
		var ring_c := Color("e6a0ff")
		ring_c.a = _launch_flash * 0.62 * rm
		_fx_front.draw_arc(_origin, r, 0.0, TAU, 36, ring_c, 2.2 * _launch_flash + 0.6, true)

		var inner_c := Color("ffe8ff")
		inner_c.a = _launch_flash * 0.48 * rm
		_fx_front.draw_arc(_origin, r * 0.72, 0.0, TAU, 32, inner_c, 1.3 * _launch_flash + 0.4, true)

	if _release_recoil > 0.01:
		var rec_p := 1.0 - _release_recoil
		var rm2 := 0.45 if _is_reduced_motion() else 1.0
		# 6 delicate curved flame-tapered arcane petal wisps flaring off her outstretched palm
		for k in 6:
			var ang := float(k) * (TAU / 6.0) + 0.28 + rec_p * 0.28
			var d0 := 14.0 + 44.0 * pow(rec_p, 0.72)
			var d_mid := d0 + lerpf(13.0, 4.0, rec_p)
			var d1 := d0 + lerpf(24.0, 6.0, rec_p)
			var dir_v := Vector2(cos(ang), sin(ang))
			var perp_v := Vector2(-dir_v.y, dir_v.x)
			var p0 := _origin + dir_v * d0
			var pm := _origin + dir_v * d_mid + perp_v * (4.5 * (1.0 - rec_p))
			var p1 := _origin + dir_v * d1 + perp_v * (2.0 * (1.0 - rec_p))
			var pc := Color("ff5ca8") if (k % 2 == 0) else Color("c97aff")
			pc.a = _release_recoil * 0.28 * rm2
			_fx_front.draw_line(p0, pm, pc, lerpf(4.8, 1.4, rec_p), true)
			pc.a = _release_recoil * 0.68 * rm2
			_fx_front.draw_line(p0, pm, pc.lightened(0.32), lerpf(1.7, 0.6, rec_p), true)
			pc.a = _release_recoil * 0.44 * rm2
			_fx_front.draw_line(pm, p1, pc.lightened(0.38), lerpf(1.1, 0.4, rec_p), true)

		# Soft harmonic trailing arcane sigil echo hovering briefly at launch origin
		var echo_r := 26.0 + 34.0 * (1.0 - pow(1.0 - rec_p, 2.2))
		var echo_glow := Color("9a42ff")
		echo_glow.a = _release_recoil * 0.16 * rm2
		var echo_c := Color("d690ff")
		echo_c.a = _release_recoil * 0.36 * rm2
		for seg in 6:
			var a0 := rec_p * 1.1 + float(seg) * (TAU / 6.0)
			_fx_front.draw_arc(_origin, echo_r, a0, a0 + 0.56, 8, echo_glow, 4.2, true)
			_fx_front.draw_arc(_origin, echo_r, a0, a0 + 0.56, 8, echo_c, 1.15, true)

	# Enriched Veil Flame glowing silk-core ribbon + 3 intertwined arcane strands
	if _trail > 0.0 and _trail < 1.62:
		var last_core := Vector2.ZERO
		for j in 31:
			var f := float(j) / 30.0
			var a := clampf(_trail - (1.0 - f) * 0.62, 0.0, 1.0)
			var p := _point(a)
			if j > 0 and p != last_core:
				var taper := pow(f, 1.35) * (1.0 - smoothstep(1.0, 1.62, _trail))
				var sheath := Color("6e20ff")
				sheath.a = taper * 0.16
				_fx_front.draw_line(last_core, p, sheath, 24.0 * taper + 3.0, true)
				var outer := Color("8d2eff")
				outer.a = taper * 0.28
				_fx_front.draw_line(last_core, p, outer, 16.0 * taper + 2.0, true)
				var mid := Color("ff2f82")
				mid.a = taper * 0.60
				_fx_front.draw_line(last_core, p, mid, 6.8 * taper + 1.2, true)
				var core := Color("fff2ff")
				core.a = taper * 0.96
				_fx_front.draw_line(last_core, p, core, 2.5 * taper + 0.6, true)
			last_core = p

		for strand in 3:
			var last := Vector2.ZERO
			for j in 31:
				var f := float(j) / 30.0
				var a := clampf(_trail - (1.0 - f) * 0.62, 0.0, 1.0)
				var wave := 43.0 * sin(a * PI) * sin(10.0 * a + float(strand) * TAU / 3.0 - _trail * 4.0)
				var p := _point(a) + Vector2(0.0, wave)
				if j > 0 and p != last:
					var fade := 1.0 - smoothstep(1.05, 1.62, _trail)
					var color := Color("ff2674") if strand == 0 else Color("bc44ff")
					color.a = f * 0.30 * fade
					_fx_front.draw_line(last, p, color, 5.4, true)
					color.a = f * 0.96 * fade
					_fx_front.draw_line(last, p, color.lightened(0.42), 1.7, true)
				last = p

	# Expanding dual-ring arcane shockwave on enemy contact at EYE
	if _impact_t >= 0.0 and _impact_t < 0.78:
		var u := clampf(_impact_t / 0.78, 0.0, 1.0)
		var eased := 1.0 - pow(1.0 - u, 3.0)
		var fade := 1.0 - smoothstep(0.18, 1.0, u)
		var rm := 0.55 if _is_reduced_motion() else 1.0

		var r1 := 32.0 + 215.0 * eased
		var c1 := Color("ff4498")
		c1.a = fade * 0.78 * rm
		_fx_front.draw_arc(_spell_target, r1, 0.0, TAU, 48, c1, lerpf(6.5, 1.4, u), true)

		var c1_in := Color("fff0ff")
		c1_in.a = fade * 0.65 * rm
		_fx_front.draw_arc(_spell_target, r1 * 0.96, 0.0, TAU, 48, c1_in, lerpf(2.6, 0.6, u), true)

		if u > 0.06:
			var u2 := clampf((u - 0.06) / 0.94, 0.0, 1.0)
			var r2 := 24.0 + 162.0 * (1.0 - pow(1.0 - u2, 2.4))
			var c2 := Color("a84dff")
			c2.a = (1.0 - smoothstep(0.12, 1.0, u2)) * 0.62 * rm
			_fx_front.draw_arc(_spell_target, r2, 0.0, TAU, 42, c2, lerpf(4.0, 1.0, u2), true)
