extends RefCounted
## 30-bone Vex combat rig. 5.94D.7 keeps pose and cloth continuity across actions.
## Features:
## - World-space grounded analytical 2-bone leg IK from audited vex_rig.json (zero floating boots)
## - Split-region front mantle (free billowing cape + shoulder-locked drape) and twin cross earrings
## - 2nd-order damped spring physics for cloak, skirt hem, twin-tails, rear hair, and earrings
## - Dual violet-magenta / venom-emerald dagger smear ribbons + authored Vex slash & shard VFX
## - Full 8-state repertoire (idle + 7 combat actions):
##     idle, focus, attack, flurry, toxic, guard, hit, victory
## - Deterministic local RNG (zero global randf/randi), zero Engine.time_scale mutations,
##   and full reduced_motion & motion_scale compliance.

const STAGE_ROOT := "res://assets/d1/stage/"
const DEFAULT_SCALE := 0.308
const QUADRIL_REST := Vector2(510.0, 725.0)
const FEET_LOCAL := Vector2(502.0, 1466.0)

# Action durations in seconds (-1.0 = continuous / looping until switched)
const ACTION_DURATIONS := {
	"idle": -1.0,
	"focus": -1.0,
	"attack": 0.92,
	"flurry": 1.10,
	"toxic": 0.98,
	"guard": 0.90,
	"hit": 0.54,
	"victory": -1.0
}

# Audited rest leg geometry (1024x1536 Vex rig space from layers_meta.json)
# Screen-LEFT REAR push-off leg (_dir, z=13..15, foreground sole y=1466.0)
const DIR_HIP_OFFSET := Vector2(-100.0, 190.0)
const DIR_L1 := 205.548
const DIR_L2 := 248.244
const DIR_TH1_REST_DEG := 108.435
const DIR_TH2_REST_DEG := 108.800
const DIR_SOLE_REST := Vector2(258.0, 1466.0)
const DIR_ANKLE_TO_SOLE := Vector2(-7.0, 121.0)
const DIR_ANKLE_TO_TOE := Vector2(30.0, 104.0)

# Screen-RIGHT FRONT leading leg (_esq, z=10..12, background sole y=1365.0)
const ESQ_HIP_OFFSET := Vector2(115.0, 185.0)
const ESQ_L1 := 141.824
const ESQ_L2 := 210.086
const ESQ_TH1_REST_DEG := 61.809
const ESQ_TH2_REST_DEG := 88.363
const ESQ_SOLE_REST := Vector2(750.0, 1365.0)
const ESQ_ANKLE_TO_SOLE := Vector2(52.0, 120.0)
const ESQ_ANKLE_TO_TOE := Vector2(91.0, 105.5)

# Audited dagger local coordinates inside j["adaga_dir"] & j["adaga_esq"]
const ADAGA_DIR_BASE_LOCAL := Vector2(-56.3, -16.3)
const ADAGA_DIR_TIP_LOCAL := Vector2(-256.0, -74.0)
const ADAGA_ESQ_BASE_LOCAL := Vector2(51.3, 47.5)
const ADAGA_ESQ_TIP_LOCAL := Vector2(233.0, 216.0)

# Split regions for 29_capa_frente.png (632x299, at=[-92,-205], anchor=[381,66])
# Separates left billowing mantle from right shoulder cloak drape so right shoulder never detaches.
const CAPA_FRENTE_MANTLE_RECT := Rect2(0.0, 0.0, 495.0, 299.0)
const CAPA_FRENTE_SLEEVE_RECT := Rect2(495.0, 0.0, 137.0, 299.0)
const CAPA_FRENTE_SLEEVE_PIVOT_TRONCO := Vector2(91.0, -221.0)
const CAPA_FRENTE_SLEEVE_SP_OFFSET := Vector2(-69.0, -50.0)

# Split regions for 23_brincos_cruz.png (173x68, at=[-58,-30], anchor=[9,19])
# Separates left and right gothic cross earrings so each pivots around its own earlobe.
const BRINCO_DIR_RECT := Rect2(0.0, 0.0, 50.0, 68.0)
const BRINCO_ESQ_RECT := Rect2(110.0, 0.0, 63.0, 68.0)
const BRINCO_ESQ_PIVOT_CABECA := Vector2(83.0, -35.0)
const BRINCO_ESQ_SP_OFFSET := Vector2(-40.0, -14.0)

const TRAIL_MAX_AGE := 0.135
const TRAIL_SUBSTEPS := 4
const TRAIL_MAX_RAW := 18

# Local joint transforms. Feet are blended in stage coordinates before IK.
const POSE_BONES := [
	"tronco", "pescoco", "cabeca", "franja",
	"ombro_dir", "braco_dir", "antebraco_dir", "mao_adaga_dir", "adaga_dir",
	"ombro_esq", "braco_esq", "antebraco_esq", "mao_adaga_esq", "adaga_esq"
]

const VEX_TRAIL_SHADER_CODE := """
shader_type canvas_item;
render_mode unshaded, blend_add;

uniform float flow_time = 0.0;
uniform float intensity : hint_range(0.0, 2.5) = 1.0;
uniform float impact_heat : hint_range(0.0, 1.5) = 0.0;
uniform float motion_scale : hint_range(0.0, 1.0) = 1.0;
uniform vec3 col_primary : source_color = vec3(0.66, 0.14, 0.98);
uniform vec3 col_accent : source_color = vec3(1.0, 0.30, 0.86);
uniform vec3 col_core : source_color = vec3(0.96, 0.92, 1.0);

varying vec4 v_color;

float hash21(vec2 p) {
	p = fract(p * vec2(127.1, 311.7));
	p += dot(p, p + 19.19);
	return fract(p.x * p.y);
}

float noise2d(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(
		mix(hash21(i), hash21(i + vec2(1.0, 0.0)), u.x),
		mix(hash21(i + vec2(0.0, 1.0)), hash21(i + vec2(1.0, 1.0)), u.x),
		u.y
	);
}

void vertex() {
	v_color = COLOR;
}

void fragment() {
	float u = clamp(UV.x, 0.0, 1.0);
	float v = clamp(UV.y, 0.0, 1.0);
	float tf = flow_time * mix(0.25, 1.0, motion_scale);
	float n1 = noise2d(vec2(u * 5.0 - tf * 8.0, v * 16.0));
	float n2 = noise2d(vec2(u * 10.5 - tf * 13.0, v * 26.0 + n1));

	float tail_len = mix(0.32, 0.96, pow(v, 0.68)) - (n1 - 0.5) * 0.18;
	float tail_fade = 1.0 - smoothstep(tail_len * 0.24, max(tail_len, 0.12), u);
	float lead_soft = smoothstep(0.0, 0.025, u);
	float blade_env = smoothstep(0.06, 0.42 + u * 0.22, v) * (1.0 - smoothstep(0.95, 1.0, v));

	float razor = exp(-pow(u / 0.045, 1.7)) * smoothstep(0.26, 0.96, v);
	float rim = exp(-pow((1.0 - v) / 0.11, 2.0)) * exp(-pow(u / 0.40, 1.3));
	float streaks = smoothstep(0.24, 0.84, n1 * 0.65 + n2 * 0.45);
	float body = exp(-pow(u / 0.48, 1.25)) * (0.34 + 0.72 * streaks) * pow(v, 0.80);

	vec3 rgb = col_primary * (body * 1.05 + rim * 0.72)
			 + col_accent * (body * 0.78 + rim * (0.65 + 0.45 * impact_heat))
			 + col_core * (razor * (1.05 + 0.25 * impact_heat) + rim * 0.40);
	rgb *= intensity * v_color.rgb;

	float alpha = clamp(razor * 0.96 + rim * 0.86 + body * 0.78, 0.0, 0.95)
				* lead_soft * tail_fade * blade_env * clamp(intensity, 0.0, 1.0) * v_color.a;
	COLOR = vec4(rgb, clamp(alpha, 0.0, 1.0));
}
"""

const VEX_TOXIC_SHADER_CODE := """
shader_type canvas_item;
render_mode unshaded, blend_add;

uniform float emerald_mix : hint_range(0.0, 1.0) = 0.85;

void fragment() {
	vec4 tex = texture(TEXTURE, UV);
	float lum = dot(tex.rgb, vec3(0.30, 0.59, 0.11));
	vec3 venom_core = vec3(0.68, 1.0, 0.82);
	vec3 venom_mid = vec3(0.10, 0.96, 0.50);
	vec3 venom_edge = vec3(0.56, 0.14, 0.95);
	vec3 mapped = mix(venom_edge, venom_mid, smoothstep(0.12, 0.58, lum));
	mapped = mix(mapped, venom_core, smoothstep(0.62, 0.96, lum));
	vec3 final_rgb = mix(tex.rgb, mapped, emerald_mix) * COLOR.rgb;
	COLOR = vec4(final_rgb, tex.a * COLOR.a);
}
"""

var _host: Node2D
var _actor: Dictionary
var _bones: Dictionary
var _rest_pos: Dictionary
var _ground_pos := Vector2(360.0, 286.0)
var _stage_scale := DEFAULT_SCALE
var _base_z := 8
var _trail_shader_path := ""
var _rng := RandomNumberGenerator.new()

# Split mantle & cross earring secondary pivots
var _capa_sleeve_pivot: Node2D
var _capa_sleeve_sp: Sprite2D
var _brinco_esq_pivot: Node2D
var _brinco_esq_sp: Sprite2D

# Reusable zero-allocation VFX nodes
var _add_mat: CanvasItemMaterial
var _toxic_mat: ShaderMaterial
var _glow_tex: GradientTexture2D
var _ring_tex: GradientTexture2D
var _spark_tex: GradientTexture2D
var _veil_tex: GradientTexture2D

# Dual dagger ribbon trails (dir & esq)
var _trail_dir_node: MeshInstance2D
var _trail_dir_mesh: ArrayMesh
var _trail_dir_mat: ShaderMaterial
var _trail_dir_samples: Array[Dictionary] = []
var _last_dir_sample_t := -1.0

var _trail_esq_node: MeshInstance2D
var _trail_esq_mesh: ArrayMesh
var _trail_esq_mat: ShaderMaterial
var _trail_esq_samples: Array[Dictionary] = []
var _last_esq_sample_t := -1.0

# Authored Vex VFX sprites
var _slash_arc_a: Sprite2D       # vex_rastro_violeta_01.png
var _slash_arc_b: Sprite2D       # vex_rastro_violeta_01.png (echo / flurry alt / toxic fan)
var _slash_cross: Sprite2D       # vex_rastro_violeta_02.png (double X cross slash!)
var _shards_a: Sprite2D          # vex_estilhacos_magenta.png
var _shards_b: Sprite2D          # vex_estilhacos_magenta.png (fan wing 2)
var _shards_c: Sprite2D          # vex_estilhacos_magenta.png (fan wing 3 for toxic!)

# Procedural aura, shadow veil, floor ring, blade glints & particles
var _focus_glow_dir: Sprite2D
var _focus_glow_esq: Sprite2D
var _shadow_veil: Sprite2D
var _shadow_ring_plane: Node2D
var _shadow_ring: Sprite2D
var _impact_ring: Sprite2D
var _p_sparks: CPUParticles2D
var _p_toxic: CPUParticles2D
var _p_dust: CPUParticles2D

# 2nd-order damped secondary physics springs
var _springs: Dictionary = {}
var _prev_pelvis_x := QUADRIL_REST.x
var _prev_pelvis_vx := 0.0
var _ready_amount := 0.0
var _pose_source: Dictionary = {}
var _transition_time := 0.0
var _transition_span := 0.0
var _pose_mix := 1.0
var _travel := 1.0
var _prev_torso_deg := 0.0
var _last_clock := 0.0
var _last_action_t := -1.0
var _active_action := "idle"
var _last_offset := Vector2.ZERO
var _fx_flags: Dictionary = {}

# Live telemetry exposed via get_debug_state()
var last_action := "idle"
var last_phase := "idle"
var last_rig_alpha := 1.0
var last_hip_pos := QUADRIL_REST
var last_dir_foot_world := DIR_SOLE_REST
var last_esq_foot_world := ESQ_SOLE_REST
var last_dagger_dir_base := Vector2.ZERO
var last_dagger_dir_tip := Vector2.ZERO
var last_dagger_esq_base := Vector2.ZERO
var last_dagger_esq_tip := Vector2.ZERO
var last_trail_dir_points := 0
var last_trail_esq_points := 0
var last_active_vfx: Array[String] = []
var last_target_world := Vector2.ZERO
var _stat_peak_dash_px := 0.0
var _stat_peak_knee_deg := 0.0


static func get_action_duration(action: String) -> float:
	return float(ACTION_DURATIONS.get(action, 0.92))


func setup(
	actor: Dictionary,
	host: Node2D,
	base_z: int = 8,
	trail_shader_path: String = "res://assets/d1/stage/sword_trail.gdshader"
) -> void:
	_rng.seed = 0x5E40594D
	_host = host
	_actor = actor
	_bones = actor.get("bones", {})
	_rest_pos = actor.get("rest_pos", {})
	_base_z = base_z
	_trail_shader_path = trail_shader_path
	_sync_ground_and_scale(actor, true)

	_setup_cape_split(base_z)
	_setup_earring_split(base_z)
	_setup_vfx(base_z, trail_shader_path)
	_init_springs()
	_reset_stats()
	_update_dagger_anchors()


func reset(actor: Dictionary = {}) -> void:
	if not actor.is_empty():
		_actor = actor
		if actor.has("bones"):
			_bones = actor.bones
		if actor.has("rest_pos"):
			_rest_pos = actor.rest_pos
		_sync_ground_and_scale(actor, true)

	_active_action = "idle"
	_last_action_t = -1.0
	_last_dir_sample_t = -1.0
	_last_esq_sample_t = -1.0
	_last_offset = Vector2.ZERO
	_fx_flags.clear()
	_trail_dir_samples.clear()
	_trail_esq_samples.clear()
	last_action = "idle"
	last_phase = "idle"
	last_rig_alpha = 1.0
	last_hip_pos = QUADRIL_REST
	last_dir_foot_world = DIR_SOLE_REST
	last_esq_foot_world = ESQ_SOLE_REST
	last_active_vfx.clear()
	_prev_pelvis_x = QUADRIL_REST.x
	_prev_pelvis_vx = 0.0
	_ready_amount = 0.0
	_pose_source.clear()
	_transition_time = 0.0
	_transition_span = 0.0
	_pose_mix = 1.0
	_last_clock = 0.0
	_prev_torso_deg = 0.0
	_init_springs()
	_reset_stats()
	_hide_all_vfx()
	_restore_bone_rest_transforms()
	if _actor.has("root") and _actor.root is Node2D:
		(_actor.root as Node2D).position = _ground_pos
	if _actor.has("pivot") and _actor.pivot is Node2D:
		var piv: Node2D = _actor.pivot
		piv.scale = Vector2.ONE
		piv.rotation_degrees = 0.0
	if _actor.has("rig") and _actor.rig is Node2D:
		var rig_n: Node2D = _actor.rig
		rig_n.modulate = Color.WHITE
		rig_n.visible = true
	_update_dagger_anchors()


func get_dagger_anchors() -> Dictionary:
	_update_dagger_anchors()
	var center := _rig_to_stage(QUADRIL_REST + Vector2(20.0, -140.0), _ground_pos + _last_offset)
	return {
		"dir_base": last_dagger_dir_base,
		"dir_tip": last_dagger_dir_tip,
		"esq_base": last_dagger_esq_base,
		"esq_tip": last_dagger_esq_tip,
		"center_stage": center
	}


func get_debug_state() -> Dictionary:
	var j := _bones
	var active_p := 0
	if _p_sparks != null and _p_sparks.emitting:
		active_p += 1
	if _p_toxic != null and _p_toxic.emitting:
		active_p += 1
	if _p_dust != null and _p_dust.emitting:
		active_p += 1
	return {
		"uses_30bone_vex_rig": true,
		"bone_count": j.size(),
		"action": last_action,
		"phase": last_phase,
		"rig_alpha": last_rig_alpha,
		"scale": _stage_scale,
		"pose_mix": _pose_mix,
		"focus_weight": _ready_amount,
		"ground_pos": _ground_pos,
		"offset": _last_offset,
		"hip_pos": last_hip_pos,
		"rear_foot_rig": last_dir_foot_world,
		"front_foot_rig": last_esq_foot_world,
		"dagger_dir_tip": last_dagger_dir_tip,
		"dagger_esq_tip": last_dagger_esq_tip,
		"trail_dir_points": last_trail_dir_points,
		"trail_esq_points": last_trail_esq_points,
		"active_vfx": last_active_vfx.duplicate(),
		"active_particles": active_p,
		"target_world": last_target_world,
		"peak_dash_px": _stat_peak_dash_px,
		"peak_knee_deg": _stat_peak_knee_deg,
		"bones_live": {
			"tronco": _bone_rot("tronco"),
			"cabeca": _bone_rot("cabeca"),
			"ombro_dir": _bone_rot("ombro_dir"),
			"braco_dir": _bone_rot("braco_dir"),
			"antebraco_dir": _bone_rot("antebraco_dir"),
			"mao_adaga_dir": _bone_rot("mao_adaga_dir"),
			"adaga_dir": _bone_rot("adaga_dir"),
			"ombro_esq": _bone_rot("ombro_esq"),
			"braco_esq": _bone_rot("braco_esq"),
			"antebraco_esq": _bone_rot("antebraco_esq"),
			"mao_adaga_esq": _bone_rot("mao_adaga_esq"),
			"adaga_esq": _bone_rot("adaga_esq"),
			"coxa_dir": _bone_rot("coxa_dir"),
			"perna_dir": _bone_rot("perna_dir"),
			"bota_dir": _bone_rot("bota_dir"),
			"coxa_esq": _bone_rot("coxa_esq"),
			"perna_esq": _bone_rot("perna_esq"),
			"bota_esq": _bone_rot("bota_esq"),
			"capa_tras": _bone_rot("capa_tras"),
			"capa_frente": _bone_rot("capa_frente"),
			"mechas_moveis_dir": _bone_rot("mechas_moveis_dir"),
			"mechas_moveis_esq": _bone_rot("mechas_moveis_esq")
		}
	}


# ==============================================================================
# IDLE ANIMATOR (AGILE ROGUE BREATHING, CAPE/HAIR BREEZE, SUBTLE DAGGER POISE)
# ==============================================================================
func apply_idle(actor: Dictionary, clock: float, reduced: bool, motion_scale: float, brace: float = 0.0, entry_focus: float = 0.0) -> void:
	if not actor.is_empty():
		_actor = actor
		if actor.has("bones"):
			_bones = actor.bones
		if actor.has("rest_pos"):
			_rest_pos = actor.rest_pos
	if _bones.is_empty():
		return

	_sync_ground_and_scale(_actor, _active_action == "idle")
	var dt := clampf(clock - _last_clock, 0.0, 0.08)
	if _active_action != "idle":
		if _active_action != "focus":
			_begin_transition(0.18)
		_hide_all_vfx()
	_active_action = "idle"
	last_action = "idle"
	last_phase = "idle"
	last_rig_alpha = 1.0
	last_active_vfx.clear()
	_last_action_t = -1.0
	_last_clock = clock
	_advance_transition(dt)
	var motion_s := (0.48 if reduced else 1.0) * clampf(motion_scale, 0.0, 1.0)
	_solve_ready(dt, clock, reduced, motion_s, false, brace, entry_focus)


# ==============================================================================
# MAIN COMBAT ACTION DISPATCHER
# Supported: "focus", "attack", "flurry", "toxic", "guard", "hit", "victory"
# ==============================================================================
func apply(
	actor: Dictionary,
	action: String,
	t: float,
	clock: float,
	reduced: bool,
	motion_scale: float,
	target_world: Vector2 = Vector2.ZERO
) -> void:
	if not actor.is_empty():
		_actor = actor
		if actor.has("bones"):
			_bones = actor.bones
		if actor.has("rest_pos"):
			_rest_pos = actor.rest_pos
	if _bones.is_empty():
		return

	if action == "idle" or action == "":
		apply_idle(actor, clock, reduced, motion_scale)
		return

	var eff_m := (0.48 if reduced else 1.0) * clampf(motion_scale, 0.0, 1.0)
	var dt := 0.0
	if _active_action == action and _last_action_t >= 0.0 and t >= _last_action_t:
		dt = clampf(t - _last_action_t, 0.0, 0.05)
	elif clock > _last_clock:
		dt = clampf(clock - _last_clock, 0.0, 0.05)

	var starting_new := (_active_action != action) or (t + 0.0001 < _last_action_t)
	if starting_new:
		_sync_ground_and_scale(_actor, true)
		if action != "focus" or _active_action != "idle":
			_begin_transition(0.045 if action == "hit" else 0.11)
		if action != "focus":
			_ready_amount = 0.0
		_active_action = action
		_fx_flags.clear()
		_trail_dir_samples.clear()
		_trail_esq_samples.clear()
		_last_dir_sample_t = -1.0
		_last_esq_sample_t = -1.0
		_hide_all_vfx()
	else:
		_sync_ground_and_scale(_actor, false)

	_advance_transition(dt)
	_travel = 0.24 if reduced else 1.0
	_last_action_t = t
	_last_clock = clock
	last_action = action
	last_rig_alpha = 1.0
	last_active_vfx.clear()

	# Resolve target world coordinates (or sensible stage fallback relative to Vex!)
	var hero_center := _rig_to_stage(QUADRIL_REST + Vector2(30.0, -135.0), _ground_pos)
	var resolved_target := target_world if target_world != Vector2.ZERO else (hero_center + Vector2(560.0, -18.0))
	last_target_world = resolved_target

	match action:
		"focus":
			_solve_ready(dt, clock, reduced, eff_m, true)
		"attack":
			_solve_attack(t, dt, clock, reduced, eff_m, resolved_target)
		"flurry":
			_solve_flurry(t, dt, clock, reduced, eff_m, resolved_target)
		"toxic":
			_solve_toxic(t, dt, clock, reduced, eff_m, resolved_target)
		"guard":
			_solve_guard(t, dt, clock, reduced, eff_m)
		"hit":
			_solve_hit(t, dt, clock, reduced, eff_m)
		"victory":
			_solve_victory(t, dt, clock, reduced, eff_m)
		_:
			apply_idle(actor, clock, reduced, motion_scale)


# Share one breathing cycle, a stable resting stance and identical joint targets
# when focus reverses mid-gesture. Only the amount of readiness changes.
func landing_dust(feet: Vector2) -> void:
	_fire_dust(feet,Vector2(-0.86,-0.5),false,7)


func _solve_ready(dt: float, clock: float, reduced: bool, motion_s: float, focused: bool, brace: float = 0.0, entry_focus: float = 0.0) -> void:
	last_phase = "focus" if focused else "idle"
	_ready_amount = move_toward(_ready_amount, 1.0 if focused else 0.0, dt / (0.21 if focused else 0.27))
	var ready := smoothstep(0.0, 1.0, maxf(_ready_amount,entry_focus))
	var lean := ready * (0.42 if reduced else 1.0)
	var lift := smoothstep(0.10, 1.0, maxf(_ready_amount,entry_focus)) * (0.46 if reduced else 1.0)

	# Brisk inhale, slower release. The hips keep a little flex to avoid snapping
	# the extended rear knee through the IK singularity at the top of a breath.
	var phase := clock * 1.84 + 0.72 + 0.10 * sin(clock * 0.47)
	var breath := (sin(phase) + 0.14 * sin(2.0 * phase)) * motion_s
	var sway := sin(clock * 0.91 - 0.34) * motion_s
	var pelvis_w := QUADRIL_REST + Vector2(
		3.1 * sway + 14.0 * lean - 9.0 * brace,
		6.4 - 2.5 * breath + 19.0 * lean + 57.0 * brace)
	_apply_body_and_feet(pelvis_w, DIR_SOLE_REST, 0.0, false,
		ESQ_SOLE_REST, 0.0, false, Vector2.ONE, 0.0, Color.WHITE)

	var torso_deg := -0.95 * breath + 0.44 * sway + 7.2 * lean + 8.0 * brace
	var nod := 0.42 * sin(phase - 0.32) * motion_s
	_apply_torso_head(torso_deg, 1.0 + 0.006 * breath,
		1.0 + 0.016 * breath - 0.012 * lean, -0.78 * torso_deg + nod - 1.8 * lean)

	# The wrists absorb the rise of the shoulders. Both daggers remain fixed in
	# the palms, instead of adding an independent oscillation to each blade.
	var arm := sin(phase - 0.25) * motion_s
	var wrist := sin(phase - 0.54) * motion_s
	_apply_arm_dir(1.4 * arm + 12.0 * lean, 1.1 * arm + 10.0 * lift,
		-1.5 * wrist - 13.0 * lift, 1.1 * wrist - 10.0 * lift, 5.0 * lift)
	_apply_arm_esq(-1.4 * arm - 14.0 * lean, -1.1 * arm - 11.0 * lift,
		1.0 * wrist - 8.0 * lift, -0.9 * wrist - 12.0 * lift, -2.0 * lift)

	# The same gust reaches each attachment at a slightly different time.
	var breeze := 1.64 * clock + 0.32 * sin(0.78 * clock)
	var wind := sin(breeze) + 0.27 * sin(2.25 * breeze + 0.45)
	_step_secondary_springs(dt, clock, pelvis_w.x, torso_deg, motion_s,
		5.8 * wind + 7.2 * ready,
		3.4 * sin(breeze - 0.21) + 4.0 * ready,
		4.6 * sin(breeze - 0.68) + 1.4 * sin(phase) + 4.0 * ready,
		6.1 * sin(breeze - 0.18) + 1.5 * sin(2.6 * clock) + 8.5 * ready,
		-5.2 * sin(breeze - 0.56) - 1.3 * sin(2.6 * clock - 0.35) - 7.5 * ready,
		2.2 * wind + 2.0 * ready,
		4.4 * sin(breeze - 0.64) + 5.5 * ready,
		3.6 * sin(phase - 0.72) + 1.6 * sin(2.92 * clock) + 3.4 * ready)
	_bones.franja.rotation_degrees += 0.75 * sin(breeze - 0.37) * motion_s * _pose_mix
	_update_dagger_anchors()
	var gleam := 0.0 if reduced else sin(clock * 3.3)
	var glow_a := ready * (0.16 if reduced else 0.29 + 0.06 * gleam)
	_set_focus_glints(glow_a, 0.42 + 0.05 * gleam, Color(0.76, 0.34, 1.0, glow_a))
	if glow_a > 0.02:
		last_active_vfx.append("vex_focus_violet_glint")


# ==============================================================================
# ACTION 2: "attack" — ANTECIPACAO AGACHADA -> INVESTIDA -> GOLPE CRUZADO DUPLO
# Duration: 0.92s (peak double cross-slash: t = 0.36..0.52s)
# ==============================================================================
func _solve_attack(t: float, dt: float, clock: float, reduced: bool, motion_s: float, target_w: Vector2) -> void:
	var dur := 0.92
	var env := smoothstep(0.0, 0.04, t) * (1.0 - smoothstep(0.84, dur, t))

	var phase := "anticipation"
	if t < 0.18:
		phase = "anticipation"
	elif t < 0.34:
		phase = "dash_lunge"
	elif t < 0.54:
		phase = "cross_slash"
	elif t < 0.84:
		phase = "retreat_step"
	else:
		phase = "settle"
	last_phase = phase

	var vex_feet_x := _ground_pos.x + FEET_LOCAL.x * _stage_scale
	var dash_stage := clampf((target_w.x - vex_feet_x) - 171.0, 130.0, 1390.0)
	var dash_rig := dash_stage * _travel / maxf(_stage_scale, 0.1)

	var pelvis_w := QUADRIL_REST
	var dir_pos := DIR_SOLE_REST
	var dir_pitch := 0.0
	var dir_toe := false
	var esq_pos := ESQ_SOLE_REST
	var esq_pitch := 0.0
	var esq_toe := false

	if t < 0.18:
		# Deep feline coil back-down
		var u := _ease_out_cubic(t / 0.18)
		pelvis_w = Vector2(QUADRIL_REST.x - 42.0 * u, QUADRIL_REST.y + 42.0 * u)
		dir_pos = Vector2(DIR_SOLE_REST.x - 24.0 * u, DIR_SOLE_REST.y)
		esq_pos = Vector2(ESQ_SOLE_REST.x - 14.0 * u, ESQ_SOLE_REST.y)
	elif t < 0.34:
		# Lightning sprint-lunge toward target
		var u := _ease_in_out_cubic((t - 0.18) / 0.16)
		pelvis_w = Vector2(lerpf(QUADRIL_REST.x - 42.0, QUADRIL_REST.x + dash_rig, u), lerpf(QUADRIL_REST.y + 42.0, QUADRIL_REST.y + 28.0, u) - 18.0 * sin(u * PI))
		dir_pos = Vector2(lerpf(DIR_SOLE_REST.x - 24.0, DIR_SOLE_REST.x + dash_rig - 58.0, smoothstep(0.20, 0.34, t)), DIR_SOLE_REST.y - 42.0 * sin(clampf((t - 0.20) / 0.14, 0.0, 1.0) * PI))
		dir_pitch = 16.0 * sin(u * PI)
		dir_toe = u < 0.45
		esq_pos = Vector2(lerpf(ESQ_SOLE_REST.x - 14.0, ESQ_SOLE_REST.x + dash_rig + 42.0, u), ESQ_SOLE_REST.y - 52.0 * sin(u * PI))
		esq_pitch = -8.0 * sin(u * PI)
	elif t < 0.54:
		# Planted razor-sharp double cross slash!
		var u := (t - 0.34) / 0.20
		var lunge_push := sin(u * PI)
		pelvis_w = Vector2(QUADRIL_REST.x + dash_rig + 28.0 * lunge_push, QUADRIL_REST.y + 28.0 + 12.0 * lunge_push)
		dir_pos = Vector2(DIR_SOLE_REST.x + dash_rig - 58.0, DIR_SOLE_REST.y)
		dir_pitch = 8.0 * lunge_push
		dir_toe = lunge_push > 0.3
		esq_pos = Vector2(ESQ_SOLE_REST.x + dash_rig + 42.0, ESQ_SOLE_REST.y)
	elif t < 0.85:
		# Nimble 2-beat asymmetric step-back recovery
		var u := _ease_in_out_cubic((t - 0.54) / 0.31)
		pelvis_w = Vector2(lerpf(QUADRIL_REST.x + dash_rig, QUADRIL_REST.x, u), lerpf(QUADRIL_REST.y + 28.0, QUADRIL_REST.y, u) - 22.0 * sin(u * PI))
		var du := clampf((t - 0.54) / 0.18, 0.0, 1.0)
		dir_pos = Vector2(lerpf(DIR_SOLE_REST.x + dash_rig - 58.0, DIR_SOLE_REST.x, _ease_in_out_cubic(du)), DIR_SOLE_REST.y - 48.0 * sin(du * PI))
		var fu := clampf((t - 0.65) / 0.20, 0.0, 1.0)
		esq_pos = Vector2(lerpf(ESQ_SOLE_REST.x + dash_rig + 42.0, ESQ_SOLE_REST.x, _ease_in_out_cubic(fu)), ESQ_SOLE_REST.y - 44.0 * sin(fu * PI))
		esq_pitch = 7.0 * sin(fu * PI)
	else:
		pelvis_w = QUADRIL_REST
		dir_pos = DIR_SOLE_REST
		esq_pos = ESQ_SOLE_REST

	pelvis_w = QUADRIL_REST.lerp(pelvis_w, env)
	_apply_body_and_feet(pelvis_w, dir_pos, dir_pitch, dir_toe, esq_pos, esq_pitch, esq_toe, Vector2.ONE, 0.0, Color.WHITE)

	# Torso coils back (-9 deg) -> drives aggressively into cross slash (+14.5 deg) -> rebounds cleanly
	var torso_deg := 0.0
	if t < 0.18:
		torso_deg = lerpf(0.0, -9.0, _ease_out_cubic(t / 0.18))
	elif t < 0.36:
		torso_deg = lerpf(-9.0, 13.5, _ease_in_out_cubic((t - 0.18) / 0.18))
	elif t < 0.54:
		torso_deg = 13.5 + 2.0 * sin((t - 0.36) / 0.18 * PI)
	elif t < 0.85:
		torso_deg = lerpf(13.5, 0.0, _ease_in_out_cubic((t - 0.54) / 0.31))
	torso_deg *= env
	var torso_sx := 1.0 + (-0.045 * _pulse(t, 0.0, 0.15, 0.26) + 0.045 * _pulse(t, 0.32, 0.43, 0.58)) * motion_s
	var torso_sy := 1.0 + (-0.03 * _pulse(t, 0.0, 0.15, 0.26) + 0.015 * _pulse(t, 0.32, 0.43, 0.58)) * motion_s
	_apply_torso_head(torso_deg, torso_sx, torso_sy, -torso_deg * 0.78)

	# Golpe simples com a direita e a esquerda em guarda.
	_drive_daggers(_pulse(t,0.20,0.40,0.69),0.0,_pulse(t,0.0,0.16,0.31))
	# Secondary cloth & twin-tail whip
	var dash_whip := _pulse(t, 0.18, 0.35, 0.62)
	var brake_billow := _pulse(t, 0.42, 0.54, 0.78)
	_step_secondary_springs(dt, clock, pelvis_w.x, torso_deg, motion_s,
		15.5 * dash_whip - 9.0 * brake_billow,
		10.5 * dash_whip - 5.5 * brake_billow,
		11.0 * dash_whip - 5.0 * brake_billow,
		22.0 * dash_whip - 11.0 * brake_billow,
		-18.0 * dash_whip + 9.0 * brake_billow,
		8.0 * dash_whip,
		14.0 * dash_whip,
		18.0 * dash_whip
	)

	_update_dagger_anchors()
	_hide_combat_sprites()

	# A lâmina em guarda não desenha um segundo golpe.
	var trail_env := smoothstep(0.26, 0.33, t) * (1.0 - smoothstep(0.52, 0.62, t))
	var heat := _pulse(t, 0.34, 0.40, 0.55)
	_update_ribbon(true, t, clock, trail_env, heat, reduced, false)
	_update_ribbon(false, t, clock, 0.0, 0.0, reduced, false)

	# Authored vex_rastro_violeta_01.png + vex_estilhacos_magenta.png on cross slash!
	var impact_pt := _impact_point_near_target(target_w, Vector2(2.0, 5.0))
	var slash_a := _pulse(t, 0.315, 0.40, 0.54)
	if slash_a > 0.008:
		var prog := smoothstep(0.31, 0.54, t)
		_slash_arc_a.visible = true
		_slash_arc_a.position = impact_pt + Vector2(lerpf(-63.0, 38.0, prog), lerpf(-31.0, 25.0, prog))
		_slash_arc_a.rotation = lerpf(-0.42, 0.24, prog)
		_slash_arc_a.scale = Vector2(0.53 + 0.16 * slash_a, 0.43 + 0.15 * slash_a)
		_slash_arc_a.flip_h = false
		_slash_arc_a.flip_v = false
		_slash_arc_a.modulate = Color(1.0, 0.88, 1.0, slash_a * (0.35 if reduced else 0.68))
		last_active_vfx.append("vex_rastro_violeta_01")

	var shard_a := _pulse(t, 0.38, 0.46, 0.74)
	if shard_a > 0.008:
		var prog := smoothstep(0.38, 0.72, t)
		_shards_a.visible = true
		_shards_a.position = impact_pt + Vector2(lerpf(4.0, 56.0, prog), lerpf(-4.0, -14.0, prog))
		_shards_a.rotation = -0.14
		_shards_a.scale = Vector2.ONE * lerpf(0.46, 0.96, prog)
		_shards_a.modulate = Color(1.0, 0.92, 1.0, shard_a * (0.65 if reduced else 0.95))
		last_active_vfx.append("vex_estilhacos_magenta")

	# Shockwave ring + sparks + boot dust
	_update_impact_ring(t, 0.40, 0.28, impact_pt, 48.0, 235.0, Color(0.86, 0.38, 1.0, 0.78), reduced)
	if t >= 0.18 and not _fx_flags.has("atk_launch_dust"):
		_fx_flags["atk_launch_dust"] = true
		_fire_dust(_rig_to_stage(DIR_SOLE_REST, _ground_pos), Vector2(-0.9, -0.35), reduced, 9)
	if t >= 0.40 and not _fx_flags.has("atk_sparks"):
		_fx_flags["atk_sparks"] = true
		_fire_sparks(impact_pt, Color(0.96, 0.42, 1.0), reduced, 18)


# ==============================================================================
# ACTION 3: Lâmina Zero (dois contatos) e Mil Presas (três).
# ==============================================================================
# A pegada é fixa. O segundo segmento vai do cotovelo à ponta, incluindo
# punho e lâmina. Resolver no espaço do ombro mantém a escala do desenho.
func _aim_fang(right: bool, target_w: Vector2, weight: float) -> void:
	if weight <= 0.0:
		return
	var shoulder: Node2D = _bones.ombro_dir if right else _bones.ombro_esq
	var elbow: Node2D = _bones.antebraco_dir if right else _bones.antebraco_esq
	var blade: Node2D = _bones.adaga_dir if right else _bones.adaga_esq
	var tip := ADAGA_DIR_TIP_LOCAL if right else ADAGA_ESQ_TIP_LOCAL
	var upper := shoulder.to_local(elbow.global_position)
	var lower := elbow.to_local(blade.to_global(tip))
	var parent := shoulder.get_parent() as Node2D
	var aim := parent.to_local(_host.to_global(target_w)) - shoulder.position
	var a := upper.length()
	var b := lower.length()
	var d := clampf(aim.length(),absf(a-b)+0.1,a+b-0.1)
	var bend := acos(clampf((a*a+d*d-b*b)/(2.0*a*d),-1.0,1.0))
	var arm := aim.angle()+bend
	var forearm := (aim.normalized()*d-Vector2.from_angle(arm)*a).angle()
	# O braço desenhado tem um pivô adicional entre o ombro e o cotovelo.
	var upper_joint: Node2D = _bones.braco_dir if right else _bones.braco_esq
	var shoulder_angle := arm-upper.angle()
	var elbow_angle := forearm-shoulder_angle-upper_joint.rotation-lower.angle()
	shoulder.rotation = lerp_angle(shoulder.rotation, shoulder_angle, weight)
	elbow.rotation = lerp_angle(elbow.rotation, elbow_angle, weight)


# O quadro que cruza a batida varia com a velocidade e o FPS. Nele a
# ponta passa pelo alvo. A continuação parte desse instante, inclusive após pausas.
func _fang_path(t: float, beat: float, windup: Vector2, follow: Vector2) -> Vector2:
	if t < beat:
		return windup*(1.0-smoothstep(beat-0.055,beat+0.014,t))
	if not _fx_flags.has(beat):
		return Vector2.ZERO
	var at: float = _fx_flags[beat].time
	return follow*smoothstep(at,at+0.063,t)


# Mil Presas Tóxicas. Os três contatos seguem a progressão de _queue_dagger_cut.
func _solve_fangs(t: float, dt: float, clock: float, motion_s: float, target_w: Vector2) -> void:
	var coil := _pulse(t,0.0,0.075,0.202)
	var down := smoothstep(0.115,0.246,t)*(1.0-smoothstep(0.298,0.403,t))
	var up := smoothstep(0.276,0.396,t)*(1.0-smoothstep(0.449,0.574,t))
	var thrust := smoothstep(0.531,0.657,t)*(1.0-smoothstep(0.69,0.845,t))
	var point := smoothstep(0.418,0.56,t)*(1.0-smoothstep(0.69,0.845,t))
	var rush := smoothstep(0.050,0.214,t)
	var retreat := smoothstep(0.79,1.047,t)
	var planted := rush-retreat
	var feet_x := _ground_pos.x + FEET_LOCAL.x * _stage_scale
	var dash := clampf(target_w.x-feet_x-179.0,0.0,1390.0)*planted/_stage_scale
	var hop := sin(PI*retreat)
	var step := sin(PI*rush)
	var load_back := _pulse(t,0.443,0.548,0.646)
	var shift := -36.0*coil + 29.0*down + 73.0*up - 47.0*load_back + 25.0*thrust - 21.0*hop
	var sink := 62.0*coil + 34.0*planted - 24.0*step - 42.0*hop + 12.0*thrust - 15.0*up
	var hip := QUADRIL_REST + Vector2(dash+shift,sink)
	var rear := DIR_SOLE_REST + Vector2(dash-55.0*planted+16.0*thrust, -55.0*step-39.0*hop)
	var front := ESQ_SOLE_REST + Vector2(dash+46.0*planted+27.0*thrust, -37.0*step-68.0*hop)
	_apply_body_and_feet(hip,rear,12.0*thrust,thrust>0.25,front,0.0,false,Vector2.ONE,0.0,Color.WHITE)

	var lean := 7.0*planted - 8.0*coil + 5.0*down - 8.0*up - 5.0*load_back + 8.0*thrust - 10.0*hop
	_apply_torso_head(lean,1.0,1.0,-lean*0.82)
	var guard := 0.42*smoothstep(0.12,0.25,t)*(1.0-smoothstep(0.72,0.91,t))
	var right := lerpf(guard,1.0,down+point)
	_drive_daggers(right,up,coil)
	_bones.mao_adaga_dir.rotation_degrees += -31.0*down + 32.0*point - 64.0*thrust
	var slice := _fang_path(t,0.26,Vector2(-42,-55),Vector2(10,54))
	var rise := _fang_path(t,0.41,Vector2(-36,51),Vector2(9,-47))
	var lunge := _fang_path(t,0.66,Vector2(-60,47),Vector2(6,-2))
	_aim_fang(true,target_w+slice,down)
	_aim_fang(false,target_w+rise,up)
	_aim_fang(true,target_w+lunge,point)

	var drag := 0.55*planted + 0.55*step + 0.42*down - 0.44*up + 0.68*thrust - 1.4*hop
	_step_secondary_springs(dt,clock,hip.x,lean,motion_s,
		17.0*drag,11.0*drag,14.0*drag,23.0*drag,-18.0*drag,10.0*drag,16.0*drag,20.0*drag)
	_update_dagger_anchors()
	_hide_combat_sprites()
	_fang_effects(t,clock)


func _fang_effects(t: float, clock: float) -> void:
	last_phase = "flurry_launch"
	if t>=0.78:
		last_phase = "flurry_retreat"
	elif t>=0.53:
		last_phase = "flurry_strike_3"
	elif t>=0.30:
		last_phase = "flurry_strike_2"
	elif t>=0.15:
		last_phase = "flurry_strike_1"
	var r := _pulse(t,0.18,0.263,0.353)+_pulse(t,0.54,0.66,0.764)
	var l := _pulse(t,0.325,0.414,0.515)
	_update_ribbon(true,t,clock,r*1.14,r,false,false,true)
	_update_ribbon(false,t,clock,l*1.14,l,false,false,true)
	if t < 0.26:
		return
	var final := t>=0.66
	var left := t>=0.41 and not final
	var beat := 0.66 if final else (0.41 if left else 0.26)
	var tone := Color("cf79ff") if left else Color("f662ff")
	var tip := last_dagger_esq_tip if left else last_dagger_dir_tip
	# Fixar a faísca na posição de contato mesmo durante o recuo da mão.
	if not _fx_flags.has(beat):
		_fx_flags[beat] = {"pos":tip,"time":t}
		_fire_sparks(tip,tone,false,12 if final else 9,0.46)
		if final:
			_fire_toxic_motes(tip,false,14,0.58)
			_fire_dust(_rig_to_stage(ESQ_SOLE_REST, _ground_pos + _last_offset),Vector2(-0.85,-0.40),false,8)
	var contact: Vector2 = _fx_flags[beat].pos
	var glow := _focus_glow_esq if left else _focus_glow_dir
	var flash := 1.0-smoothstep(beat,beat+0.105,t)
	if flash > 0.01:
		glow.visible = true
		glow.position = contact
		glow.scale = Vector2.ONE*(0.58 if final else 0.40)
		glow.modulate = Color(tone,flash*0.75)
	_update_impact_ring(t,beat,0.20 if final else 0.115,contact,24,144 if final else 85,Color(tone,0.53),false)


func _solve_flurry(t: float, dt: float, clock: float, reduced: bool, motion_s: float, target_w: Vector2) -> void:
	var meta: Dictionary = _actor.get("meta",{})
	if not reduced and meta.get("fangs",false) and int(meta.get("cuts",0)) == 3:
		_solve_fangs(t,dt,clock,motion_s,target_w)
		return
	var dur := 1.10
	var env := smoothstep(0.0, 0.035, t) * (1.0 - smoothstep(1.02, dur, t))

	var triple := int(_actor.get("meta",{}).get("cuts",3)) >= 3
	var first := 0.26 if triple else 0.33
	var second := 0.41 if triple else 0.66
	var s1 := _pulse(t, first-0.114, first, first+0.119)
	var s2 := _pulse(t, second-0.116, second, second+0.129)
	var s3 := _pulse(t,0.53,0.66,0.82) if triple else 0.0
	var finish := s3 if triple else s2
	last_phase = "flurry_launch"
	if t>=0.78:
		last_phase = "flurry_retreat"
	elif triple and t>=0.53:
		last_phase = "flurry_strike_3"
	elif t>=second-0.11:
		last_phase = "flurry_strike_2"
	elif t>=first-0.11:
		last_phase = "flurry_strike_1"

	var vex_feet_x := _ground_pos.x + FEET_LOCAL.x * _stage_scale
	var dash_stage := clampf((target_w.x - vex_feet_x) - 163.0, 120.0, 1390.0)
	var dash_rig := dash_stage * _travel / maxf(_stage_scale, 0.1)

	var pelvis_w := QUADRIL_REST
	var dir_pos := DIR_SOLE_REST
	var dir_pitch := 0.0
	var dir_toe := false
	var esq_pos := ESQ_SOLE_REST
	var esq_pitch := 0.0
	var esq_toe := false

	if t < 0.17:
		var u := _ease_out_cubic(t / 0.17)
		pelvis_w = Vector2(lerpf(QUADRIL_REST.x, QUADRIL_REST.x + dash_rig, u), QUADRIL_REST.y + 38.0 * u - 20.0 * sin(u * PI))
		dir_pos = Vector2(lerpf(DIR_SOLE_REST.x, DIR_SOLE_REST.x + dash_rig - 65.0, u), DIR_SOLE_REST.y - 44.0 * sin(u * PI))
		esq_pos = Vector2(lerpf(ESQ_SOLE_REST.x, ESQ_SOLE_REST.x + dash_rig + 48.0, u), ESQ_SOLE_REST.y - 52.0 * sin(u * PI))
	elif t < 0.78:
		# Os pés mantêm o apoio. A troca de mão conduz o quadril.
		var fin_surge := _pulse(t,0.53,0.66,0.78)
		var shift := 19.0*s1 - 12.0*s2 + 44.0*fin_surge
		pelvis_w = QUADRIL_REST + Vector2(dash_rig+shift,38.0-4.0*smoothstep(0.17,0.4,t)+8.0*fin_surge)
		dir_pos = Vector2(DIR_SOLE_REST.x + dash_rig - 65.0 + 16.0 * fin_surge, DIR_SOLE_REST.y)
		dir_pitch = 10.0 * fin_surge
		dir_toe = fin_surge > 0.25
		esq_pos = Vector2(ESQ_SOLE_REST.x + dash_rig + 48.0 + 26.0 * fin_surge, ESQ_SOLE_REST.y)
	elif t < 1.04:
		# Acrobatic spring-back disengage
		var u := _ease_in_out_cubic((t - 0.78) / 0.26)
		pelvis_w = Vector2(lerpf(QUADRIL_REST.x + dash_rig, QUADRIL_REST.x, u), lerpf(QUADRIL_REST.y + 34.0, QUADRIL_REST.y, u) - 34.0 * sin(u * PI))
		var du := clampf((t - 0.78) / 0.16, 0.0, 1.0)
		dir_pos = Vector2(lerpf(DIR_SOLE_REST.x + dash_rig - 65.0, DIR_SOLE_REST.x, _ease_in_out_cubic(du)), DIR_SOLE_REST.y - 54.0 * sin(du * PI))
		var fu := clampf((t - 0.86) / 0.18, 0.0, 1.0)
		esq_pos = Vector2(lerpf(ESQ_SOLE_REST.x + dash_rig + 48.0, ESQ_SOLE_REST.x, _ease_in_out_cubic(fu)), ESQ_SOLE_REST.y - 48.0 * sin(fu * PI))
	else:
		pelvis_w = QUADRIL_REST
		dir_pos = DIR_SOLE_REST
		esq_pos = ESQ_SOLE_REST

	pelvis_w = QUADRIL_REST.lerp(pelvis_w, env)
	_apply_body_and_feet(pelvis_w, dir_pos, dir_pitch, dir_toe, esq_pos, esq_pitch, esq_toe, Vector2.ONE, 0.0, Color.WHITE)

	var right := s1 + s3
	var left := s2
	var coil := _pulse(t,0.0,first-0.095,first)
	var torso_deg := (7.5*smoothstep(0.08,0.18,t)*(1.0-smoothstep(0.76,1.02,t))
		- 5.0*coil + 5.0*right - 4.0*left + 4.0*finish) * env
	_apply_torso_head(torso_deg,1.0+0.036*right*motion_s,1.0-0.02*finish*motion_s,-torso_deg*0.83)
	# O punho que recolhe continua em guarda, sem voltar ao repouso entre cortes.
	_drive_daggers(right,left,coil)

	var intensity := smoothstep(0.08, 0.22, t) * (1.0 - smoothstep(0.78, 1.05, t))
	_step_secondary_springs(dt, clock, pelvis_w.x, torso_deg, motion_s,
		18.0 * intensity + 6.0 * finish,
		12.0 * intensity + 4.0 * finish,
		13.0 * intensity,
		24.0 * intensity + 8.0 * finish,
		-20.0 * intensity - 6.0 * finish,
		10.0 * intensity,
		16.0 * intensity,
		22.0 * intensity
	)

	_update_dagger_anchors()
	_hide_combat_sprites()

	# Somente a adaga ativa deixa um rastro. A outra recolhe junto ao corpo.
	_update_ribbon(true,t,clock,right,right,reduced,false)
	_update_ribbon(false,t,clock,left,left,reduced,false)
	var impact_pt := _impact_point_near_target(target_w,Vector2(0,4))
	var alpha_s := 0.30 if reduced else 0.56
	if right > 0.01:
		var reverse := s3>s1
		var beat := 0.66 if reverse else first
		var u := smoothstep(beat-0.11,beat+0.11,t)
		_slash_arc_a.visible = true
		_slash_arc_a.position = impact_pt + Vector2(lerpf(-67,18,u),lerpf(-32,23,u)*(-1 if reverse else 1))
		_slash_arc_a.rotation = lerpf(-0.52,0.14,u)*(-1 if reverse else 1)
		_slash_arc_a.scale = Vector2(0.47,0.41)*(1.0+right*0.32+0.18*s3)
		_slash_arc_a.flip_h = false
		_slash_arc_a.flip_v = reverse
		_slash_arc_a.modulate = Color(1,0.88,1,right*alpha_s)
		last_active_vfx.append("vex_rastro_violeta_01_flurry")
	if left>0.01:
		var u := smoothstep(second-0.11,second+0.12,t)
		_slash_arc_b.visible = true
		_slash_arc_b.position = impact_pt + Vector2(lerpf(-42,20,u),lerpf(37,-31,u))
		_slash_arc_b.rotation = lerpf(0.42,-0.35,u)
		_slash_arc_b.scale = Vector2(0.49,0.40)*(1.0+left*0.32)
		_slash_arc_b.flip_h = true
		_slash_arc_b.flip_v = false
		_slash_arc_b.modulate = Color(1,0.75,1,left*alpha_s)
		last_active_vfx.append("vex_rastro_violeta_01_alt")
	var shards := _pulse(t,0.655,0.692,0.86)
	if shards>0.01:
		_shards_a.visible = true
		_shards_a.position = impact_pt
		_shards_a.scale = Vector2.ONE*lerpf(0.37,0.72,smoothstep(0.65,0.86,t))
		_shards_a.modulate = Color(1,0.9,1,shards*alpha_s)
		last_active_vfx.append("vex_estilhacos_magenta_flurry")
	_update_impact_ring(t,0.66,0.22,impact_pt,36,196,Color(0.96,0.38,1,0.62),reduced)
	if t>=first and not _fx_flags.has("fl_sp1"):
		_fx_flags["fl_sp1"] = true
		_fire_sparks(impact_pt,Color(0.92,0.38,1),reduced,9)
	if triple and t>=second and not _fx_flags.has("fl_sp2"):
		_fx_flags["fl_sp2"] = true
		_fire_sparks(impact_pt,Color(0.83,0.57,1),reduced,10)
	if t>=0.66 and not _fx_flags.has("fl_end"):
		_fx_flags["fl_end"] = true
		_fire_sparks(impact_pt,Color(1,0.45,0.96),reduced,16)
		_fire_dust(_rig_to_stage(ESQ_SOLE_REST, _ground_pos + _last_offset), Vector2(-0.85, -0.40), reduced, 10)


# ==============================================================================
# ACTION 4: "toxic" — ESTOCADA + LEQUE TOXICO ESMERALDA-VIOLETA
# (Sorriso Toxico / Leque Venenoso / Eclipse Duplo)
# Duration: 0.98s (thrust t=0.30s, fan release t=0.40..0.68s)
# ==============================================================================
func _solve_toxic(t: float, dt: float, clock: float, reduced: bool, motion_s: float, target_w: Vector2) -> void:
	var dur := 0.98
	var env := smoothstep(0.0, 0.045, t) * (1.0 - smoothstep(0.90, dur, t))

	var phase := "toxic_coil"
	if t < 0.22:
		phase = "toxic_coil"
	elif t < 0.40:
		phase = "toxic_thrust"
	elif t < 0.66:
		phase = "toxic_fan"
	else:
		phase = "toxic_retreat"
	last_phase = phase

	var vex_feet_x := _ground_pos.x + FEET_LOCAL.x * _stage_scale
	var dash_stage := clampf((target_w.x - vex_feet_x) - 340.0, 95.0, 320.0)
	var dash_rig := dash_stage * _travel / maxf(_stage_scale, 0.1)

	var pelvis_w := QUADRIL_REST
	var dir_pos := DIR_SOLE_REST
	var esq_pos := ESQ_SOLE_REST
	var dir_pitch := 0.0
	var esq_pitch := 0.0

	if t < 0.22:
		var u := _ease_out_cubic(t / 0.22)
		pelvis_w = Vector2(QUADRIL_REST.x - 28.0 * u, QUADRIL_REST.y + 32.0 * u)
		dir_pos = Vector2(DIR_SOLE_REST.x - 16.0 * u, DIR_SOLE_REST.y)
		esq_pos = ESQ_SOLE_REST
	elif t < 0.40:
		var u := _ease_out_cubic((t - 0.22) / 0.18)
		pelvis_w = Vector2(lerpf(QUADRIL_REST.x - 28.0, QUADRIL_REST.x + dash_rig, u), lerpf(QUADRIL_REST.y + 32.0, QUADRIL_REST.y + 24.0, u))
		dir_pos = Vector2(lerpf(DIR_SOLE_REST.x - 16.0, DIR_SOLE_REST.x + dash_rig - 52.0, u), DIR_SOLE_REST.y - 28.0 * sin(u * PI))
		esq_pos = Vector2(lerpf(ESQ_SOLE_REST.x, ESQ_SOLE_REST.x + dash_rig + 48.0, u), ESQ_SOLE_REST.y - 38.0 * sin(u * PI))
	elif t < 0.66:
		var u := (t - 0.40) / 0.26
		var snap := sin(u * PI)
		pelvis_w = Vector2(QUADRIL_REST.x + dash_rig - 18.0 * snap, QUADRIL_REST.y + 24.0 - 8.0 * snap)
		dir_pos = Vector2(DIR_SOLE_REST.x + dash_rig - 52.0, DIR_SOLE_REST.y)
		esq_pos = Vector2(ESQ_SOLE_REST.x + dash_rig + 48.0, ESQ_SOLE_REST.y)
	elif t < 0.92:
		var u := _ease_in_out_cubic((t - 0.66) / 0.26)
		pelvis_w = Vector2(lerpf(QUADRIL_REST.x + dash_rig, QUADRIL_REST.x, u), lerpf(QUADRIL_REST.y + 24.0, QUADRIL_REST.y, u) - 16.0 * sin(u * PI))
		var du := clampf((t - 0.66) / 0.16, 0.0, 1.0)
		dir_pos = Vector2(lerpf(DIR_SOLE_REST.x + dash_rig - 52.0, DIR_SOLE_REST.x, _ease_in_out_cubic(du)), DIR_SOLE_REST.y - 36.0 * sin(du * PI))
		var fu := clampf((t - 0.74) / 0.18, 0.0, 1.0)
		esq_pos = Vector2(lerpf(ESQ_SOLE_REST.x + dash_rig + 48.0, ESQ_SOLE_REST.x, _ease_in_out_cubic(fu)), ESQ_SOLE_REST.y - 32.0 * sin(fu * PI))
	else:
		pelvis_w = QUADRIL_REST
		dir_pos = DIR_SOLE_REST
		esq_pos = ESQ_SOLE_REST

	pelvis_w = QUADRIL_REST.lerp(pelvis_w, env)
	_apply_body_and_feet(pelvis_w, dir_pos, dir_pitch, false, esq_pos, esq_pitch, false, Vector2.ONE, 0.0, Color.WHITE)

	var thrust_w := _pulse(t, 0.18, 0.33, 0.50)
	var fan_w := _pulse(t, 0.34, 0.49, 0.76)
	var torso_deg := (-7.5 * _pulse(t, 0.0, 0.16, 0.26) + 12.5 * thrust_w + 5.0 * fan_w) * env
	_apply_torso_head(torso_deg, 1.0 + 0.03 * thrust_w * motion_s, 1.0 - 0.02 * thrust_w * motion_s, -torso_deg * 0.80)

	# Left arm (_esq) drives forward thrust; right arm (_dir) draws across chest then whips open in venom fan!
	var od := (22.0 * _pulse(t, 0.0, 0.20, 0.34) - 24.0 * fan_w) * env
	var bd := (16.0 * _pulse(t, 0.0, 0.20, 0.34) - 18.0 * fan_w) * env
	var ad := (12.0 * _pulse(t, 0.0, 0.20, 0.34) - 20.0 * fan_w) * env
	var md := (-10.0 * thrust_w - 22.0 * fan_w) * env
	var dd := (-18.0 * thrust_w + 34.0 * fan_w) * env

	var oe := (-24.0 * thrust_w - 14.0 * fan_w) * env
	var be := (-16.0 * thrust_w - 10.0 * fan_w) * env
	var ae := (-18.0 * thrust_w - 8.0 * fan_w) * env
	var me := (-22.0 * thrust_w + 12.0 * fan_w) * env
	var de := (-8.0 * thrust_w + 6.0 * fan_w) * env

	_apply_arm_dir(od, bd, ad, md, dd)
	_apply_arm_esq(oe, be, ae, me, de)

	var whip := clampf(thrust_w + fan_w * 0.9, 0.0, 1.2)
	_step_secondary_springs(dt, clock, pelvis_w.x, torso_deg, motion_s,
		14.0 * whip, 9.0 * whip, 10.0 * whip, 19.0 * whip, -16.0 * whip, 7.0 * whip, 12.0 * whip, 16.0 * whip
	)

	_update_dagger_anchors()
	_hide_combat_sprites()

	# Emerald-violet venom ribbon on thrust & fan
	var trail_env := smoothstep(0.24, 0.31, t) * (1.0 - smoothstep(0.56, 0.66, t))
	_update_ribbon(true, t, clock, trail_env, fan_w, reduced, true)
	_update_ribbon(false, t, clock, trail_env, thrust_w, reduced, true)

	# Emerald-violet venom thrust arc + 3-angle toxic fan crystal cone toward target!
	var cast_pt := last_dagger_esq_tip.lerp(last_dagger_dir_tip, 0.45)
	var impact_pt := _impact_point_near_target(target_w, Vector2(-36.0, 0.0))
	var alpha_s := 0.65 if reduced else 0.95

	if thrust_w > 0.01:
		var prog := smoothstep(0.20, 0.46, t)
		_slash_arc_a.visible = true
		_slash_arc_a.material = _toxic_mat
		_slash_arc_a.position = cast_pt.lerp(impact_pt, prog * 0.85)
		_slash_arc_a.rotation = lerpf(-0.18, 0.06, prog)
		_slash_arc_a.scale = Vector2(0.86 + 0.25 * thrust_w, 0.56 + 0.14 * thrust_w)
		_slash_arc_a.flip_h = false
		_slash_arc_a.flip_v = false
		_slash_arc_a.modulate = Color(1.0, 1.0, 1.0, thrust_w * alpha_s)
		last_active_vfx.append("vex_toxic_thrust_arc")

	# 3-spoke emerald-violet venom fan!
	var fan_prog := clampf((t - 0.34) / 0.42, 0.0, 1.0)
	var fan_a := _pulse(t, 0.34, 0.46, 0.78)
	if fan_a > 0.01:
		var dir_vec := (impact_pt - cast_pt)
		if dir_vec.length() < 80.0:
			dir_vec = Vector2(420.0, -10.0)
		var base_ang := dir_vec.angle()
		var dist := dir_vec.length()
		var travel := _ease_out_cubic(fan_prog)

		# Center luminous emerald venom crystal volley
		_shards_a.visible = true
		_shards_a.material = _toxic_mat
		_shards_a.position = cast_pt + Vector2.from_angle(base_ang) * (dist * (0.28 + 0.78 * travel))
		_shards_a.rotation = base_ang
		_shards_a.scale = Vector2(lerpf(0.48, 1.02, travel), lerpf(0.44, 0.86, travel))
		_shards_a.modulate = Color(1.0, 1.0, 1.0, fan_a * alpha_s)

		# Upper fan spoke (dark violet contrast!)
		_shards_b.visible = true
		_shards_b.material = _add_mat
		_shards_b.position = cast_pt + Vector2.from_angle(base_ang - 0.27) * (dist * (0.25 + 0.74 * travel))
		_shards_b.rotation = base_ang - 0.27
		_shards_b.scale = Vector2(lerpf(0.40, 0.86, travel), lerpf(0.38, 0.72, travel))
		_shards_b.modulate = Color(0.86, 0.40, 1.0, fan_a * alpha_s * 0.95)

		# Lower fan spoke (emerald venom)
		_shards_c.visible = true
		_shards_c.material = _toxic_mat
		_shards_c.position = cast_pt + Vector2.from_angle(base_ang + 0.25) * (dist * (0.25 + 0.74 * travel))
		_shards_c.rotation = base_ang + 0.25
		_shards_c.scale = Vector2(lerpf(0.40, 0.86, travel), lerpf(0.38, 0.72, travel))
		_shards_c.modulate = Color(0.95, 1.0, 0.98, fan_a * alpha_s * 0.92)

		# Sweeping emerald-violet fan veil
		_slash_arc_b.visible = true
		_slash_arc_b.material = _toxic_mat
		_slash_arc_b.position = cast_pt.lerp(impact_pt, 0.55 + 0.25 * travel)
		_slash_arc_b.rotation = base_ang + lerpf(-0.42, 0.34, travel)
		_slash_arc_b.scale = Vector2(0.90 + 0.28 * fan_a, 0.88 + 0.26 * fan_a)
		_slash_arc_b.flip_h = false
		_slash_arc_b.flip_v = true
		_slash_arc_b.modulate = Color(1.0, 1.0, 1.0, fan_a * (0.55 if reduced else 0.84))
		last_active_vfx.append("vex_toxic_fan_3spoke")

	_update_impact_ring(t, 0.44, 0.32, impact_pt, 50.0, 260.0, Color(0.26, 0.98, 0.64, 0.72), reduced)
	if t >= 0.36 and not _fx_flags.has("tox_emit"):
		_fx_flags["tox_emit"] = true
		_fire_toxic_motes(cast_pt.lerp(impact_pt, 0.55), reduced, 22)


# ==============================================================================
# ACTION 5: "guard" — DANCA DAS SOMBRAS (ESQUIVA LATERAL + GIRO DE CAPA + VEU SOMBRIO)
# Duration: 0.90s
# ==============================================================================
func _solve_guard(t: float, dt: float, clock: float, reduced: bool, motion_s: float) -> void:
	var dur := 0.90
	var env := smoothstep(0.0, 0.05, t) * (1.0 - smoothstep(0.82, dur, t))
	var hold := smoothstep(0.0, 0.20, t) * (1.0 - smoothstep(0.62, 0.88, t))

	var phase := "shadow_evade"
	if t < 0.22:
		phase = "shadow_evade"
	elif t < 0.62:
		phase = "shadow_veil_hold"
	else:
		phase = "shadow_recover"
	last_phase = phase

	# Lithe lateral shadow-sidestep backward (-62 stage px -> -201 rig px) + low crouched guard!
	var evade_rig := -195.0 * _travel
	var pelvis_w := QUADRIL_REST
	var dir_pos := DIR_SOLE_REST
	var esq_pos := ESQ_SOLE_REST

	if t < 0.22:
		var u := _ease_out_cubic(t / 0.22)
		pelvis_w = Vector2(lerpf(QUADRIL_REST.x, QUADRIL_REST.x + evade_rig, u), QUADRIL_REST.y + 36.0 * u)
		dir_pos = Vector2(lerpf(DIR_SOLE_REST.x, DIR_SOLE_REST.x + evade_rig - 24.0, u), DIR_SOLE_REST.y - 26.0 * sin(u * PI))
		esq_pos = Vector2(lerpf(ESQ_SOLE_REST.x, ESQ_SOLE_REST.x + evade_rig + 32.0, u), ESQ_SOLE_REST.y - 32.0 * sin(u * PI))
	elif t < 0.62:
		var sway := sin((t - 0.22) / 0.40 * PI * 1.5) * motion_s
		pelvis_w = Vector2(QUADRIL_REST.x + evade_rig + 12.0 * sway, QUADRIL_REST.y + 36.0 + 6.0 * sin((t - 0.22) / 0.40 * PI))
		dir_pos = Vector2(DIR_SOLE_REST.x + evade_rig - 24.0, DIR_SOLE_REST.y)
		esq_pos = Vector2(ESQ_SOLE_REST.x + evade_rig + 32.0, ESQ_SOLE_REST.y)
	elif t < 0.86:
		var u := _ease_in_out_cubic((t - 0.62) / 0.24)
		pelvis_w = Vector2(lerpf(QUADRIL_REST.x + evade_rig, QUADRIL_REST.x, u), lerpf(QUADRIL_REST.y + 36.0, QUADRIL_REST.y, u) - 14.0 * sin(u * PI))
		var du := clampf((t - 0.62) / 0.16, 0.0, 1.0)
		dir_pos = Vector2(lerpf(DIR_SOLE_REST.x + evade_rig - 24.0, DIR_SOLE_REST.x, _ease_in_out_cubic(du)), DIR_SOLE_REST.y - 28.0 * sin(du * PI))
		var fu := clampf((t - 0.70) / 0.16, 0.0, 1.0)
		esq_pos = Vector2(lerpf(ESQ_SOLE_REST.x + evade_rig + 32.0, ESQ_SOLE_REST.x, _ease_in_out_cubic(fu)), ESQ_SOLE_REST.y - 26.0 * sin(fu * PI))
	else:
		pelvis_w = QUADRIL_REST
		dir_pos = DIR_SOLE_REST
		esq_pos = ESQ_SOLE_REST

	pelvis_w = QUADRIL_REST.lerp(pelvis_w, env)
	# Subtle violet shadow-phase tint during Shadow Dance veil!
	var rig_tint := Color.WHITE.lerp(Color(0.84, 0.74, 1.08, 0.88 if not reduced else 0.94), hold * 0.78)
	_apply_body_and_feet(pelvis_w, dir_pos, -4.0 * hold, false, esq_pos, 4.0 * hold, false, Vector2.ONE, 0.0, rig_tint)

	var torso_deg := (-9.5 * hold) * env
	_apply_torso_head(torso_deg, 1.0 - 0.04 * hold * motion_s, 1.0 + 0.02 * hold * motion_s, -torso_deg * 0.85)

	# Protective twin-dagger parry cross & raised cloak flourish
	_apply_arm_dir(-18.0 * hold * env, -18.0 * hold * env, -16.0 * hold * env, -14.0 * hold * env, 24.0 * hold * env)
	_apply_arm_esq(-22.0 * hold * env, -16.0 * hold * env, -14.0 * hold * env, -18.0 * hold * env, -7.0 * hold * env)

	# Dramatic swirling cape & twin-tail whip!
	var swirl := (1.0 + 0.25 * sin(t * 14.0)) * hold
	_step_secondary_springs(dt, clock, pelvis_w.x, torso_deg, motion_s,
		-14.5 * swirl,
		-10.5 * swirl,
		-10.0 * swirl,
		-20.0 * swirl,
		18.0 * swirl,
		-8.5 * swirl,
		-13.5 * swirl,
		-16.0 * swirl
	)

	_clear_trails()
	_hide_combat_sprites()
	_update_dagger_anchors()

	# Translucent violet shadow veil + perspective shadow-dance floor ring + swirl slash mist
	var hero_mid := _rig_to_stage(QUADRIL_REST + Vector2(10.0, -90.0), _ground_pos + _last_offset)
	var floor_mid := _rig_to_stage(FEET_LOCAL + Vector2(0.0, -18.0), _ground_pos + _last_offset)
	var veil_a := hold * (0.48 if reduced else 0.78)
	if veil_a > 0.01:
		_shadow_veil.visible = true
		_shadow_veil.position = hero_mid
		var pulse_v := 1.0 + 0.06 * sin(clock * 9.0) * motion_s
		_shadow_veil.scale = Vector2(1.42, 1.95) * (0.86 + 0.18 * hold) * pulse_v
		_shadow_veil.modulate = Color(0.54, 0.18, 0.92, veil_a * 0.62)

		_shadow_ring_plane.visible = true
		_shadow_ring_plane.position = floor_mid
		_shadow_ring_plane.scale = Vector2(1.0, 0.23)
		_shadow_ring.visible = true
		_shadow_ring.position = Vector2.ZERO
		_shadow_ring.rotation = t * (0.7 if reduced else 2.2)
		_shadow_ring.scale = Vector2.ONE * (1.08 + 0.20 * hold)
		_shadow_ring.modulate = Color(0.76, 0.34, 1.0, veil_a * 0.88)

		_slash_arc_a.visible = true
		_slash_arc_a.position = hero_mid + Vector2(18.0, 12.0)
		_slash_arc_a.rotation = lerpf(-0.55, 0.35, clampf(t / 0.75, 0.0, 1.0))
		_slash_arc_a.scale = Vector2(0.86, 0.72) * (0.85 + 0.15 * hold)
		_slash_arc_a.flip_h = true
		_slash_arc_a.flip_v = false
		_slash_arc_a.modulate = Color(0.66, 0.28, 1.0, veil_a * 0.52)
		last_active_vfx.append("vex_shadow_dance_veil")

	if t >= 0.06 and not _fx_flags.has("guard_dust"):
		_fx_flags["guard_dust"] = true
		_fire_dust(floor_mid, Vector2(0.85, -0.35), reduced, 10)
		_fire_sparks(hero_mid, Color(0.68, 0.28, 1.0), reduced, 14)


# ==============================================================================
# ACTION 6: "hit" — RECUO AGIL COM CHICOTE DA CAPA
# Duration: 0.54s (contact flash at t=0, recoil peaks by t=0.07s)
# ==============================================================================
func _solve_hit(t: float, dt: float, clock: float, reduced: bool, motion_s: float) -> void:
	# Transfer the blow onto the planted back leg. The forward boot lifts briefly,
	# then plants before the torso uncoils. Head and wrists respond a beat later.
	var recoil := smoothstep(0.0, 0.070, t) * (1.0 - smoothstep(0.105, 0.43, t))
	var absorb := _pulse(t, 0.035, 0.145, 0.40)
	var release := _pulse(t, 0.25, 0.415, 0.54)
	var weight := 0.34 if reduced else 1.0
	var hips := QUADRIL_REST + weight * Vector2(-54.0 * recoil + 5.0 * release, 25.0 * absorb)
	var lift := _pulse(t, 0.01, 0.085, 0.21) * weight
	var lead_boot := ESQ_SOLE_REST + Vector2(-19.0, -23.0) * lift
	last_phase = "hit_recoil" if t < 0.22 else "hit_recover"

	var flash := (1.0 - smoothstep(0.0, 0.16, t)) * (0.42 if reduced else 0.78)
	var tint := Color.WHITE.lerp(Color(1.42, 0.72, 0.88, 1.0), flash)
	_apply_body_and_feet(hips, DIR_SOLE_REST, 0.0, false, lead_boot,
		-6.0 * lift, false, Vector2.ONE, 0.0, tint)
	var torso_deg := weight * (-10.5 * recoil + 2.4 * release)
	var head_deg := weight * (3.4 * recoil - 7.0 * absorb + 1.8 * release)
	_apply_torso_head(torso_deg, 1.0 + 0.015 * absorb * weight, 1.0 - 0.035 * absorb * weight, head_deg)
	var arm := weight * (0.60 * recoil + 0.40 * absorb)
	_apply_arm_dir(18.0 * arm, 13.0 * arm, 10.0 * arm, 11.0 * absorb * weight, 3.5 * arm)
	_apply_arm_esq(-15.0 * arm, -10.0 * arm, -9.0 * arm, -12.0 * absorb * weight, -3.0 * arm)
	_step_secondary_springs(dt, clock, hips.x, torso_deg, motion_s,
		-14.0 * recoil, -9.0 * recoil, -11.0 * absorb, -19.0 * recoil,
		17.0 * recoil, -8.0 * recoil, -14.0 * absorb, -17.0 * absorb)

	_clear_trails()
	_hide_combat_sprites()
	_update_dagger_anchors()

	if not _fx_flags.has("hit_dust"):
		_fx_flags["hit_dust"] = true
		_fire_dust(_rig_to_stage(DIR_SOLE_REST, _ground_pos), Vector2(0.90, -0.35), reduced, 10)
		last_active_vfx.append("vex_hit_skid_dust")


# ==============================================================================
# ACTION 7: "victory" — FLOREIO CONFIANTE DAS DUAS ADAGAS (CONTINUOUS LOOP)
# ==============================================================================
func _solve_victory(t: float, dt: float, clock: float, reduced: bool, motion_s: float) -> void:
	last_phase = "victory_flourish" if t < 0.30 else "victory_poise"
	var w_in := _ease_out_cubic(clampf(t / 0.28, 0.0, 1.0))
	var spin := _pulse(t, 0.0, 0.16, 0.34)
	var breath := sin(clock * 2.3 + 0.5) * motion_s
	var breeze := sin(clock * 1.9 - 0.4) * motion_s

	# Confident taller rogue stance (grounded boots!)
	var pelvis_w := Vector2(
		QUADRIL_REST.x + 12.0 * w_in + 3.0 * breath,
		QUADRIL_REST.y - 10.0 * w_in + 2.5 * (1.0 - breath)
	)
	var dir_pos := Vector2(DIR_SOLE_REST.x + 18.0 * w_in, DIR_SOLE_REST.y)
	var esq_pos := Vector2(ESQ_SOLE_REST.x - 16.0 * w_in, ESQ_SOLE_REST.y)
	var rig_tint := Color.WHITE.lerp(Color(1.06, 1.02, 1.10, 1.0), 0.35 * w_in)
	_apply_body_and_feet(pelvis_w, dir_pos, 0.0, false, esq_pos, 0.0, false, Vector2.ONE, 0.0, rig_tint)

	var torso_deg := (-4.5 * w_in - 1.4 * breath)
	_apply_torso_head(torso_deg, 1.0 + 0.012 * w_in * motion_s, 1.0 + 0.015 * w_in * motion_s, 6.0 * w_in + 1.8 * sin(clock * 1.7) * motion_s)

	# Proud twin-dagger flourish: right arm swept confidently outward-up, left dagger raised high!
	_apply_arm_dir(
		24.0 * w_in + 4.0 * spin + 1.8 * breath,
		16.0 * w_in + 3.5 * spin + 2.0 * breath,
		10.0 * w_in - 8.0 * spin + 2.2 * breath,
		16.0 * w_in + 10.0 * spin + 3.2 * sin(clock * 2.8) * motion_s,
		26.0 * w_in + 12.0 * spin + 4.5 * sin(clock * 2.8 + 0.6) * motion_s
	)
	_apply_arm_esq(
		-26.0 * w_in - 4.0 * spin - 1.8 * breath,
		-18.0 * w_in - 4.0 * spin - 2.0 * breath,
		-16.0 * w_in - 3.0 * spin - 2.2 * breath,
		-20.0 * w_in - 6.0 * spin - 3.0 * sin(clock * 2.6) * motion_s,
		-7.0 * w_in - 2.0 * spin
	)

	_step_secondary_springs(dt, clock, pelvis_w.x, torso_deg, motion_s,
		8.5 * w_in + 4.0 * breeze,
		5.5 * w_in + 2.8 * breeze,
		6.5 * w_in + 3.0 * breeze,
		11.0 * w_in + 5.5 * breeze,
		-9.5 * w_in - 4.8 * breeze,
		4.5 * w_in + 2.0 * breeze,
		7.5 * w_in + 3.5 * breeze,
		9.0 * w_in + 4.5 * breeze
	)

	_clear_trails()
	_hide_combat_sprites()
	_update_dagger_anchors()

	# Twin celebratory violet starlight glints on dagger tips
	var twinkle := 0.72 + 0.28 * sin(clock * 6.2)
	var glint_a := w_in * twinkle * (0.35 if reduced else 0.62)
	_set_focus_glints(glint_a, 0.56 + 0.14 * twinkle, Color(0.88, 0.52, 1.0, glint_a))
	if glint_a > 0.02:
		last_active_vfx.append("vex_victory_dagger_glints")
	if t >= 0.10 and not _fx_flags.has("vic_sparks"):
		_fx_flags["vic_sparks"] = true
		_fire_sparks(last_dagger_esq_tip, Color(0.92, 0.54, 1.0), reduced, 12)


# ==============================================================================
# SHARED RIG KINEMATICS, ANALYTICAL 2-BONE LEG IK & MICRO SOCKET TUCKS
# ==============================================================================
func _apply_body_and_feet(
	pelvis_w: Vector2,
	dir_foot_w: Vector2,
	dir_pitch: float,
	dir_toe: bool,
	esq_foot_w: Vector2,
	esq_pitch: float,
	esq_toe: bool,
	p_scale: Vector2,
	p_rot: float,
	rig_tint: Color
) -> void:
	if _pose_mix < 1.0:
		var old_hip: Vector2 = _pose_source.hip
		var old_rear: Vector2 = _pose_source.rear
		var old_front: Vector2 = _pose_source.front
		pelvis_w = old_hip.lerp(pelvis_w, _pose_mix)
		dir_foot_w = old_rear.lerp(dir_foot_w, _pose_mix)
		esq_foot_w = old_front.lerp(esq_foot_w, _pose_mix)
	var travel_rig_x := pelvis_w.x - QUADRIL_REST.x
	var offset := Vector2(travel_rig_x * _stage_scale, 0.0)
	_last_offset = offset
	_stat_peak_dash_px = maxf(_stat_peak_dash_px, absf(offset.x))

	var holder: Node2D = _actor.get("root") as Node2D
	var pivot: Node2D = _actor.get("pivot") as Node2D
	var rig_n: Node2D = _actor.get("rig") as Node2D
	if holder != null:
		holder.position = _ground_pos + offset
	if pivot != null:
		pivot.scale = p_scale
		pivot.rotation_degrees = p_rot
	if rig_n != null:
		rig_n.modulate = rig_tint
		rig_n.visible = true

	_bones.quadril.position = Vector2(QUADRIL_REST.x, pelvis_w.y)
	last_hip_pos = pelvis_w
	last_dir_foot_world = dir_foot_w
	last_esq_foot_world = esq_foot_w

	var dir_sole_local := Vector2(dir_foot_w.x - travel_rig_x, dir_foot_w.y)
	var esq_sole_local := Vector2(esq_foot_w.x - travel_rig_x, esq_foot_w.y)
	_apply_leg_ik_direct(dir_sole_local, dir_pitch, dir_toe, esq_sole_local, esq_pitch, esq_toe)


func _apply_leg_ik_direct(
	dir_sole_local: Vector2,
	dir_pitch: float,
	dir_toe: bool,
	esq_sole_local: Vector2,
	esq_pitch: float,
	esq_toe: bool
) -> void:
	var j := _bones
	var dir_ik := _solve_leg_ik(true, j.quadril.position + DIR_HIP_OFFSET, dir_sole_local, dir_pitch, dir_toe)
	var esq_ik := _solve_leg_ik(false, j.quadril.position + ESQ_HIP_OFFSET, esq_sole_local, esq_pitch, esq_toe)

	j.coxa_dir.rotation_degrees = dir_ik.coxa
	j.perna_dir.rotation_degrees = dir_ik.perna
	j.bota_dir.rotation_degrees = dir_ik.bota
	j.perna_dir.position = _rest_pos["perna_dir"] + dir_ik.perna_tuck
	j.bota_dir.position = _rest_pos["bota_dir"] + dir_ik.bota_tuck

	j.coxa_esq.rotation_degrees = esq_ik.coxa
	j.perna_esq.rotation_degrees = esq_ik.perna
	j.bota_esq.rotation_degrees = esq_ik.bota
	j.perna_esq.position = _rest_pos["perna_esq"] + esq_ik.perna_tuck
	j.bota_esq.position = _rest_pos["bota_esq"] + esq_ik.bota_tuck

	_stat_peak_knee_deg = maxf(_stat_peak_knee_deg, maxf(absf(dir_ik.perna), absf(esq_ik.perna)))


func _solve_leg_ik(
	is_dir: bool,
	hip_pos: Vector2,
	sole_target: Vector2,
	foot_pitch_deg: float,
	pivot_toe: bool
) -> Dictionary:
	var l1 := DIR_L1 if is_dir else ESQ_L1
	var l2 := DIR_L2 if is_dir else ESQ_L2
	var th1_rest := DIR_TH1_REST_DEG if is_dir else ESQ_TH1_REST_DEG
	var th2_rest := DIR_TH2_REST_DEG if is_dir else ESQ_TH2_REST_DEG
	var ankle_to_sole := DIR_ANKLE_TO_SOLE if is_dir else ESQ_ANKLE_TO_SOLE
	var ankle_to_toe := DIR_ANKLE_TO_TOE if is_dir else ESQ_ANKLE_TO_TOE

	var pitch_rad := deg_to_rad(foot_pitch_deg)
	var target_ankle: Vector2
	if pivot_toe:
		var toe_world := sole_target + (ankle_to_toe - ankle_to_sole)
		target_ankle = toe_world - ankle_to_toe.rotated(pitch_rad)
	else:
		target_ankle = sole_target - ankle_to_sole.rotated(pitch_rad)

	var sol := _solve_2bone_raw(hip_pos, target_ankle, l1, l2, th1_rest, th2_rest, foot_pitch_deg, is_dir)
	var p_tuck := _tuck_perna(is_dir, sol.perna)
	var b_tuck := _tuck_bota(is_dir, sol.bota)

	var thigh_rad := deg_to_rad(sol.coxa)
	var shin_rad := deg_to_rad(sol.coxa + sol.perna)
	var tuck_shift := p_tuck.rotated(thigh_rad) + b_tuck.rotated(shin_rad)
	sol = _solve_2bone_raw(hip_pos, target_ankle - tuck_shift * 0.85, l1, l2, th1_rest, th2_rest, foot_pitch_deg, is_dir)
	sol["perna_tuck"] = _tuck_perna(is_dir, sol.perna)
	sol["bota_tuck"] = _tuck_bota(is_dir, sol.bota)
	return sol


func _solve_2bone_raw(
	hip: Vector2,
	target_ankle: Vector2,
	l1: float,
	l2: float,
	th1_rest_deg: float,
	th2_rest_deg: float,
	foot_pitch_deg: float,
	is_dir: bool
) -> Dictionary:
	var min_d := absf(l1 - l2) + 8.0
	var max_d := l1 + l2 - 0.5
	var vec := target_ankle - hip
	var d := clampf(vec.length(), min_d, max_d)
	var base := atan2(vec.y, vec.x)

	var cos_a := clampf((l1 * l1 + d * d - l2 * l2) / (2.0 * l1 * d), -1.0, 1.0)
	var cos_b := clampf((l1 * l1 + l2 * l2 - d * d) / (2.0 * l1 * l2), -1.0, 1.0)
	var alpha := acos(cos_a)
	var beta := acos(cos_b)

	var thigh_w := base - alpha
	var shin_w := thigh_w + (PI - beta)

	var coxa_deg := clampf(rad_to_deg(thigh_w) - th1_rest_deg, -36.0, 34.0)
	var perna_deg := rad_to_deg(shin_w - thigh_w) - (th2_rest_deg - th1_rest_deg)
	if is_dir:
		perna_deg = clampf(perna_deg, -14.0, 36.0)
	else:
		perna_deg = clampf(perna_deg, -14.0, 36.0)

	var bota_deg := clampf(-(coxa_deg + perna_deg) + foot_pitch_deg, -22.0, 28.0)
	return {"coxa": coxa_deg, "perna": perna_deg, "bota": bota_deg}


func _apply_torso_head(torso_deg: float, sx: float, sy: float, head_deg: float) -> void:
	var j := _bones
	var td := clampf(torso_deg, -13.0, 16.0)
	j.tronco.rotation_degrees = td
	j.tronco.scale = Vector2(clampf(sx, 0.92, 1.08), clampf(sy, 0.92, 1.08))
	j.tronco.position = _rest_pos["tronco"] + _tuck_tronco(td)

	var neck_deg := clampf(-td * 0.24, -6.0, 6.0)
	j.pescoco.rotation_degrees = neck_deg
	var hd := clampf(head_deg, -13.0, 13.0)
	j.cabeca.rotation_degrees = hd
	j.cabeca.position = _rest_pos["cabeca"] + Vector2(0.0, 2.0 * clampf(absf(hd) / 13.0, 0.0, 1.0))
	if j.has("rosto_olhos"):
		j.rosto_olhos.rotation_degrees = 0.0
	if j.has("franja"):
		j.franja.rotation_degrees = clampf(-td * 0.14, -3.0, 3.0)


# A adaga direita parte com pegada invertida. Orientar o braço inteiro,
# preservando a mão fechada no cabo e a distância entre os segmentos.
func _drive_daggers(right: float, left: float, coil: float) -> void:
	var j := _bones
	_apply_arm_dir(-28*right+9*coil-14*left,-17*right-9*left,-22*right-12*left,-24*right,0)
	j.ombro_dir.rotation_degrees -= 65.0*right
	j.antebraco_dir.rotation_degrees -= 30.0*right
	j.mao_adaga_dir.rotation_degrees -= 28.0*right
	_apply_arm_esq(-28*left+5*right,-14*left+6*right,11*left+4*right,-23*left,-6*left)

func _apply_arm_dir(ombro: float, braco: float, antebraco: float, mao: float, adaga: float) -> void:
	var j := _bones
	var od := clampf(ombro, -28.0, 30.0)
	var bd := clampf(braco, -24.0, 22.0)
	var ad := clampf(antebraco, -22.0, 22.0)
	var md := clampf(mao, -26.0, 26.0)
	var dd := clampf(adaga, -28.0, 38.0)

	j.ombro_dir.rotation_degrees = od
	j.braco_dir.rotation_degrees = bd
	j.antebraco_dir.rotation_degrees = ad
	j.mao_adaga_dir.rotation_degrees = md
	j.adaga_dir.rotation_degrees = dd

	j.ombro_dir.position = _rest_pos["ombro_dir"] + _tuck_ombro_dir(od)
	j.braco_dir.position = _rest_pos["braco_dir"] + _tuck_braco_dir(bd)
	j.antebraco_dir.position = _rest_pos["antebraco_dir"] + _tuck_antebraco_dir(ad)


func _apply_arm_esq(ombro: float, braco: float, antebraco: float, mao: float, adaga: float) -> void:
	var j := _bones
	# Clamp positive ombro_esq <= +10 deg so z=8 left dagger stays cleanly outside z=18 torso!
	var oe := clampf(ombro, -32.0, 10.0)
	var be := clampf(braco, -24.0, 16.0)
	var ae := clampf(antebraco, -22.0, 20.0)
	var me := clampf(mao, -28.0, 28.0)
	# Keep adaga_esq tight within +/-10 deg so pommel tip aligns seamlessly with hand hilt!
	var de := clampf(adaga, -10.0, 10.0)

	j.ombro_esq.rotation_degrees = oe
	j.braco_esq.rotation_degrees = be
	j.antebraco_esq.rotation_degrees = ae
	j.mao_adaga_esq.rotation_degrees = me
	j.adaga_esq.rotation_degrees = de

	j.ombro_esq.position = _rest_pos["ombro_esq"] + _tuck_ombro_esq(oe)
	j.braco_esq.position = _rest_pos["braco_esq"] + _tuck_braco_esq(be)
	j.antebraco_esq.position = _rest_pos["antebraco_esq"] + _tuck_antebraco_esq(ae)


func _tuck_tronco(deg: float) -> Vector2:
	if deg < 0.0:
		return Vector2(3.0, 7.0) * clampf(-deg / 13.0, 0.0, 1.0)
	return Vector2(-4.0, 8.0) * clampf(deg / 16.0, 0.0, 1.0)


func _tuck_ombro_dir(deg: float) -> Vector2:
	if deg < 0.0:
		return Vector2(3.0, -2.0) * clampf(-deg / 28.0, 0.0, 1.0)
	return Vector2(-3.0, -3.0) * clampf(deg / 30.0, 0.0, 1.0)


func _tuck_braco_dir(deg: float) -> Vector2:
	if deg < 0.0:
		return Vector2(2.5, -2.5) * clampf(-deg / 24.0, 0.0, 1.0)
	return Vector2(-2.5, -3.0) * clampf(deg / 22.0, 0.0, 1.0)


func _tuck_antebraco_dir(deg: float) -> Vector2:
	if deg < 0.0:
		return Vector2(2.0, -3.0) * clampf(-deg / 22.0, 0.0, 1.0)
	return Vector2(-2.0, -2.0) * clampf(deg / 22.0, 0.0, 1.0)


func _tuck_ombro_esq(deg: float) -> Vector2:
	if deg < 0.0:
		return Vector2(-4.0, -2.0) * clampf(-deg / 32.0, 0.0, 1.0)
	return Vector2(2.0, 0.0) * clampf(deg / 10.0, 0.0, 1.0)


func _tuck_braco_esq(deg: float) -> Vector2:
	if deg < 0.0:
		return Vector2(-3.0, -2.5) * clampf(-deg / 24.0, 0.0, 1.0)
	return Vector2(1.5, -1.5) * clampf(deg / 16.0, 0.0, 1.0)


func _tuck_antebraco_esq(deg: float) -> Vector2:
	if deg < 0.0:
		return Vector2(-2.5, -2.5) * clampf(-deg / 22.0, 0.0, 1.0)
	return Vector2.ZERO


func _tuck_perna(is_dir: bool, deg: float) -> Vector2:
	if deg <= 0.0:
		return Vector2.ZERO
	if is_dir:
		return Vector2(-2.0, -5.0) * clampf(deg / 36.0, 0.0, 1.0)
	return Vector2(3.0, -5.0) * clampf(deg / 36.0, 0.0, 1.0)


func _tuck_bota(is_dir: bool, deg: float) -> Vector2:
	if is_dir:
		return Vector2(0.0, -3.0) * clampf(absf(deg) / 26.0, 0.0, 1.0)
	if deg < 0.0:
		return Vector2(-2.5, -3.0) * clampf(-deg / 22.0, 0.0, 1.0)
	return Vector2.ZERO


# ==============================================================================
# 2ND-ORDER DAMPED SPRING SECONDARY CLOTH, HAIR & EARRING PHYSICS
# ==============================================================================
func _init_springs() -> void:
	_springs = {
		"capa_tras": {"val": 0.0, "vel": 0.0, "k": 68.0, "d": 9.8, "min": -16.0, "max": 20.0},
		"capa_frente": {"val": 0.0, "vel": 0.0, "k": 82.0, "d": 10.6, "min": -13.0, "max": 15.0},
		"pontas_tecido": {"val": 0.0, "vel": 0.0, "k": 88.0, "d": 11.0, "min": -12.0, "max": 15.0},
		"mechas_moveis_dir": {"val": 0.0, "vel": 0.0, "k": 94.0, "d": 9.6, "min": -26.0, "max": 26.0},
		"mechas_moveis_esq": {"val": 0.0, "vel": 0.0, "k": 94.0, "d": 9.6, "min": -24.0, "max": 24.0},
		"cabelo_traseiro": {"val": 0.0, "vel": 0.0, "k": 115.0, "d": 12.5, "min": -12.0, "max": 12.0},
		"pontas_cabelo": {"val": 0.0, "vel": 0.0, "k": 96.0, "d": 10.8, "min": -18.0, "max": 18.0},
		"brincos_cruz": {"val": 0.0, "vel": 0.0, "k": 128.0, "d": 9.2, "min": -24.0, "max": 24.0}
	}


# Capture a single reference pose only at a state change. Never restart the
# cloth springs when switching cards or leaving focus.
func _begin_transition(span: float) -> void:
	_transition_time = 0.0
	_transition_span = span
	_pose_mix = 0.0
	_pose_source.hip = last_hip_pos
	_pose_source.rear = last_dir_foot_world
	_pose_source.front = last_esq_foot_world
	for joint in POSE_BONES:
		_pose_source[joint] = (_bones[joint] as Node2D).transform


func _advance_transition(dt: float) -> void:
	if _pose_mix < 1.0:
		_transition_time += dt
		_pose_mix = smoothstep(0.0, _transition_span, _transition_time)


func _step_secondary_springs(
	dt: float,
	clock: float,
	pelvis_x: float,
	torso_deg: float,
	motion_s: float,
	t_capa_tras: float,
	t_capa_frente: float,
	t_pontas_tecido: float,
	t_mechas_dir: float,
	t_mechas_esq: float,
	t_cabelo_tras: float,
	t_pontas_cabelo: float,
	t_brincos: float
) -> void:
	if _pose_mix < 1.0:
		for joint in POSE_BONES:
			var bone: Node2D = _bones[joint]
			var source: Transform2D = _pose_source[joint]
			bone.transform = source.interpolate_with(bone.transform, _pose_mix)
		pelvis_x = last_hip_pos.x
		torso_deg = _bone_rot("tronco")

	# A held impact frame has no elapsed simulation time. Re-evaluating the
	# target here used to advance the cloth by 72% on every frozen frame.
	if dt <= 0.0005:
		return
	var safe_dt := minf(dt, 0.08)
	var vx := clampf((pelvis_x - _prev_pelvis_x) / safe_dt, -4200.0, 4200.0)
	var torso_omega := clampf((torso_deg - _prev_torso_deg) / safe_dt, -260.0, 260.0)
	_prev_pelvis_x = pelvis_x
	_prev_pelvis_vx = lerpf(_prev_pelvis_vx, vx, 1.0 - exp(-24.0 * safe_dt))
	_prev_torso_deg = torso_deg

	var drag_n := clampf(_prev_pelvis_vx / 2600.0, -1.2, 1.2)
	var flutter := sin(clock * 6.7) * (0.18 + 0.42 * absf(drag_n))
	var targets := {
		"capa_tras": (t_capa_tras + 5.5 * drag_n - 0.015 * torso_omega + 1.6 * flutter) * motion_s,
		"capa_frente": (t_capa_frente + 3.6 * drag_n - 0.010 * torso_omega + 1.1 * flutter) * motion_s,
		"pontas_tecido": (t_pontas_tecido + 4.2 * drag_n + 1.2 * flutter) * motion_s,
		"mechas_moveis_dir": (t_mechas_dir + 7.2 * drag_n - 0.020 * torso_omega + 2.2 * flutter) * motion_s,
		"mechas_moveis_esq": (t_mechas_esq - 6.0 * drag_n + 0.018 * torso_omega - 1.9 * flutter) * motion_s,
		"cabelo_traseiro": (t_cabelo_tras + 3.0 * drag_n + 0.9 * flutter) * motion_s,
		"pontas_cabelo": (t_pontas_cabelo + 4.8 * drag_n + 1.4 * flutter) * motion_s,
		"brincos_cruz": (t_brincos + 8.0 * drag_n - 0.025 * torso_omega + 2.6 * flutter) * motion_s
	}

	var steps := maxi(1, ceili(safe_dt * 120.0))
	var sub_dt := safe_dt / float(steps)
	for key in _springs:
		var sp: Dictionary = _springs[key]
		var target := clampf(float(targets[key]), float(sp.min), float(sp.max))
		for _s in range(steps):
			var acc := float(sp.k) * (target - float(sp.val)) - float(sp.d) * float(sp.vel)
			sp.vel = float(sp.vel) + acc * sub_dt
			var next := float(sp.val) + float(sp.vel) * sub_dt
			sp.val = clampf(next, float(sp.min), float(sp.max))
			if next != float(sp.val):
				sp.vel = 0.0

	var j := _bones
	j.capa_tras.rotation_degrees = float(_springs["capa_tras"].val)
	j.capa_frente.rotation_degrees = float(_springs["capa_frente"].val)
	if _capa_sleeve_pivot != null:
		_capa_sleeve_pivot.rotation_degrees = clampf(float(_springs["capa_frente"].val) * 0.16, -3.0, 3.0)
	j.pontas_tecido.rotation_degrees = float(_springs["pontas_tecido"].val)
	j.mechas_moveis_dir.rotation_degrees = float(_springs["mechas_moveis_dir"].val)
	j.mechas_moveis_esq.rotation_degrees = float(_springs["mechas_moveis_esq"].val)
	j.cabelo_traseiro.rotation_degrees = float(_springs["cabelo_traseiro"].val)
	j.pontas_cabelo.rotation_degrees = float(_springs["pontas_cabelo"].val)
	var b_deg := float(_springs["brincos_cruz"].val)
	j.brincos_cruz.rotation_degrees = b_deg
	if _brinco_esq_pivot != null:
		_brinco_esq_pivot.rotation_degrees = clampf(-b_deg * 0.85, -22.0, 22.0)


# ==============================================================================
# SPLIT-REGION SETUP (ZERO EXTRA FILES — PREVENTS SHOULDER & EARRING DRIFT)
# ==============================================================================
func _setup_cape_split(base_z: int) -> void:
	if _capa_sleeve_pivot != null and is_instance_valid(_capa_sleeve_pivot):
		return
	if not _bones.has("capa_frente") or not _bones.has("tronco"):
		return
	var cf_bone: Node2D = _bones["capa_frente"]
	var tronco_bone: Node2D = _bones["tronco"]
	var orig_sp := _find_first_sprite(cf_bone)
	if orig_sp == null or orig_sp.texture == null:
		return

	# Restrict original capa_frente sprite to the viewer-left billowing mantle region
	orig_sp.region_enabled = true
	orig_sp.region_rect = CAPA_FRENTE_MANTLE_RECT

	# Attach viewer-right shoulder cloak sleeve directly on tronco near ombro_esq
	_capa_sleeve_pivot = Node2D.new()
	_capa_sleeve_pivot.name = "capa_frente_right_sleeve_pivot"
	_capa_sleeve_pivot.position = CAPA_FRENTE_SLEEVE_PIVOT_TRONCO
	tronco_bone.add_child(_capa_sleeve_pivot)

	_capa_sleeve_sp = Sprite2D.new()
	_capa_sleeve_sp.name = "capa_frente_right_sleeve"
	_capa_sleeve_sp.texture = orig_sp.texture
	_capa_sleeve_sp.texture_filter = orig_sp.texture_filter
	_capa_sleeve_sp.centered = false
	_capa_sleeve_sp.region_enabled = true
	_capa_sleeve_sp.region_rect = CAPA_FRENTE_SLEEVE_RECT
	_capa_sleeve_sp.position = CAPA_FRENTE_SLEEVE_SP_OFFSET
	_capa_sleeve_sp.z_index = base_z + 29
	_capa_sleeve_pivot.add_child(_capa_sleeve_sp)


func _setup_earring_split(base_z: int) -> void:
	if _brinco_esq_pivot != null and is_instance_valid(_brinco_esq_pivot):
		return
	if not _bones.has("brincos_cruz") or not _bones.has("cabeca"):
		return
	var br_bone: Node2D = _bones["brincos_cruz"]
	var cab_bone: Node2D = _bones["cabeca"]
	var orig_sp := _find_first_sprite(br_bone)
	if orig_sp == null or orig_sp.texture == null:
		return

	orig_sp.region_enabled = true
	orig_sp.region_rect = BRINCO_DIR_RECT

	_brinco_esq_pivot = Node2D.new()
	_brinco_esq_pivot.name = "brinco_cruz_esq_pivot"
	_brinco_esq_pivot.position = BRINCO_ESQ_PIVOT_CABECA
	cab_bone.add_child(_brinco_esq_pivot)

	_brinco_esq_sp = Sprite2D.new()
	_brinco_esq_sp.name = "brinco_cruz_esq"
	_brinco_esq_sp.texture = orig_sp.texture
	_brinco_esq_sp.texture_filter = orig_sp.texture_filter
	_brinco_esq_sp.centered = false
	_brinco_esq_sp.region_enabled = true
	_brinco_esq_sp.region_rect = BRINCO_ESQ_RECT
	_brinco_esq_sp.position = BRINCO_ESQ_SP_OFFSET
	_brinco_esq_sp.z_index = base_z + 23
	_brinco_esq_pivot.add_child(_brinco_esq_sp)


# ==============================================================================
# VFX NODE INITIALIZATION & RIBBON MESH BUILDER (ZERO RUNTIME ALLOCATION)
# ==============================================================================
func _setup_vfx(base_z: int, trail_shader_path: String) -> void:
	if _host == null or (_slash_arc_a != null and is_instance_valid(_slash_arc_a)):
		return

	_add_mat = CanvasItemMaterial.new()
	_add_mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD

	var tox_sh := Shader.new()
	tox_sh.code = VEX_TOXIC_SHADER_CODE
	_toxic_mat = ShaderMaterial.new()
	_toxic_mat.shader = tox_sh
	_toxic_mat.set_shader_parameter("emerald_mix", 0.86)

	_glow_tex = _make_radial_tex(128, PackedFloat32Array([0.0, 0.28, 0.68, 1.0]), PackedColorArray([
		Color(1.0, 0.96, 1.0, 1.0),
		Color(0.84, 0.42, 1.0, 0.68),
		Color(0.55, 0.14, 0.92, 0.18),
		Color(0.55, 0.14, 0.92, 0.0)
	]))

	_ring_tex = _make_radial_tex(256, PackedFloat32Array([0.0, 0.72, 0.83, 0.92, 1.0]), PackedColorArray([
		Color(1.0, 1.0, 1.0, 0.0),
		Color(1.0, 1.0, 1.0, 0.0),
		Color(1.0, 0.92, 1.0, 0.92),
		Color(0.78, 0.34, 1.0, 0.42),
		Color(0.78, 0.34, 1.0, 0.0)
	]))

	_spark_tex = _make_radial_tex(24, PackedFloat32Array([0.0, 0.40, 1.0]), PackedColorArray([
		Color.WHITE,
		Color(0.95, 0.62, 1.0, 0.72),
		Color(0.72, 0.24, 1.0, 0.0)
	]))

	_veil_tex = _make_radial_tex(192, PackedFloat32Array([0.0, 0.38, 0.76, 1.0]), PackedColorArray([
		Color(0.20, 0.04, 0.38, 0.78),
		Color(0.54, 0.16, 0.92, 0.56),
		Color(0.82, 0.32, 1.0, 0.18),
		Color(0.45, 0.10, 0.80, 0.0)
	]))

	# Validate external shader path if provided, and build Vex's violet/emerald-tintable ribbon shader
	if trail_shader_path != "" and ResourceLoader.exists(trail_shader_path):
		var _ext_sh := load(trail_shader_path)
		if _ext_sh == null:
			pass
	var vex_sh := Shader.new()
	vex_sh.code = VEX_TRAIL_SHADER_CODE

	_trail_dir_mesh = ArrayMesh.new()
	_trail_dir_mat = ShaderMaterial.new()
	_trail_dir_mat.shader = vex_sh
	_trail_dir_node = MeshInstance2D.new()
	_trail_dir_node.name = "vex_dagger_trail_dir"
	_trail_dir_node.mesh = _trail_dir_mesh
	_trail_dir_node.material = _trail_dir_mat
	_trail_dir_node.z_index = base_z + 30
	_trail_dir_node.visible = false
	_host.add_child(_trail_dir_node)

	_trail_esq_mesh = ArrayMesh.new()
	_trail_esq_mat = ShaderMaterial.new()
	_trail_esq_mat.shader = vex_sh
	_trail_esq_node = MeshInstance2D.new()
	_trail_esq_node.name = "vex_dagger_trail_esq"
	_trail_esq_node.mesh = _trail_esq_mesh
	_trail_esq_node.material = _trail_esq_mat
	_trail_esq_node.z_index = base_z + 29
	_trail_esq_node.visible = false
	_host.add_child(_trail_esq_node)

	# Authored Vex slash & shard textures
	var tex_rastro_01: Texture2D = load(STAGE_ROOT + "vex_rastro_violeta_01.png")
	var tex_rastro_02: Texture2D = load(STAGE_ROOT + "vex_rastro_violeta_02.png")
	var tex_shards: Texture2D = load(STAGE_ROOT + "vex_estilhacos_magenta.png")

	_slash_arc_a = _make_vfx_sprite("vex_slash_arc_a", tex_rastro_01, base_z + 33, true)
	_slash_arc_b = _make_vfx_sprite("vex_slash_arc_b", tex_rastro_01, base_z + 34, true)
	_slash_cross = _make_vfx_sprite("vex_slash_cross", tex_rastro_02, base_z + 35, true)
	_shards_a = _make_vfx_sprite("vex_shards_a", tex_shards, base_z + 34, true)
	_shards_b = _make_vfx_sprite("vex_shards_b", tex_shards, base_z + 33, true)
	_shards_c = _make_vfx_sprite("vex_shards_c", tex_shards, base_z + 33, true)

	_focus_glow_dir = _make_vfx_sprite("vex_focus_glow_dir", _glow_tex, base_z + 31, true)
	_focus_glow_esq = _make_vfx_sprite("vex_focus_glow_esq", _glow_tex, base_z + 31, true)
	_shadow_veil = _make_vfx_sprite("vex_shadow_veil", _veil_tex, base_z + 31, true)

	# Perspective floor plane so Shadow Dance ring spins flat on the cathedral stones
	_shadow_ring_plane = Node2D.new()
	_shadow_ring_plane.name = "vex_shadow_ring_plane"
	_shadow_ring_plane.z_index = base_z - 1
	_shadow_ring_plane.scale = Vector2(1.0, 0.23)
	_shadow_ring_plane.visible = false
	_host.add_child(_shadow_ring_plane)
	_shadow_ring = Sprite2D.new()
	_shadow_ring.name = "vex_shadow_ring"
	_shadow_ring.texture = _ring_tex
	_shadow_ring.material = _add_mat
	_shadow_ring.visible = false
	_shadow_ring_plane.add_child(_shadow_ring)

	_impact_ring = _make_vfx_sprite("vex_impact_ring", _ring_tex, base_z + 35, true)

	_p_sparks = _make_particles("vex_magenta_sparks", 24, 0.44, base_z + 36, Vector2(0.85, -0.35), 62.0, 175.0, 410.0, Vector2(0.0, 260.0), 0.36, 0.84, Color(1.0, 0.72, 1.0, 0.96), Color(0.68, 0.16, 0.96, 0.0), true)
	_p_toxic = _make_particles("vex_toxic_motes", 24, 0.62, base_z + 35, Vector2(0.95, -0.25), 42.0, 130.0, 320.0, Vector2(0.0, -55.0), 0.44, 0.95, Color(0.28, 1.0, 0.64, 0.90), Color(0.66, 0.20, 0.98, 0.0), true)
	_p_dust = _make_particles("vex_boot_dust", 10, 0.42, base_z + 24, Vector2(-0.85, -0.40), 34.0, 60.0, 145.0, Vector2(0.0, 55.0), 0.48, 0.95, Color(0.60, 0.56, 0.72, 0.36), Color(0.46, 0.42, 0.58, 0.0), false)


func _make_radial_tex(sz: int, offsets: PackedFloat32Array, colors: PackedColorArray) -> GradientTexture2D:
	var gt := GradientTexture2D.new()
	gt.width = sz
	gt.height = sz
	gt.fill = GradientTexture2D.FILL_RADIAL
	gt.fill_from = Vector2(0.5, 0.5)
	gt.fill_to = Vector2(1.0, 0.5)
	gt.gradient = Gradient.new()
	gt.gradient.offsets = offsets
	gt.gradient.colors = colors
	return gt


func _make_vfx_sprite(nm: String, tex: Texture2D, z_idx: int, additive: bool) -> Sprite2D:
	var sp := Sprite2D.new()
	sp.name = nm
	sp.texture = tex
	sp.z_index = z_idx
	sp.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	if additive:
		sp.material = _add_mat
	sp.visible = false
	_host.add_child(sp)
	return sp


func _make_particles(
	nm: String,
	amount: int,
	lifetime: float,
	z_idx: int,
	dir: Vector2,
	spread: float,
	vel_min: float,
	vel_max: float,
	grav: Vector2,
	sc_min: float,
	sc_max: float,
	col_a: Color,
	col_b: Color,
	additive: bool
) -> CPUParticles2D:
	var p := CPUParticles2D.new()
	p.name = nm
	p.texture = _spark_tex
	p.amount = amount
	p.lifetime = lifetime
	p.preprocess = 0.04
	p.one_shot = true
	p.explosiveness = 0.78
	p.emitting = false
	p.visible = false
	p.z_index = z_idx
	p.direction = dir
	p.spread = spread
	p.initial_velocity_min = vel_min
	p.initial_velocity_max = vel_max
	p.gravity = grav
	p.damping_min = 50.0
	p.damping_max = 110.0
	p.scale_amount_min = sc_min
	p.scale_amount_max = sc_max
	var grad := Gradient.new()
	grad.offsets = PackedFloat32Array([0.0, 0.45, 1.0])
	grad.colors = PackedColorArray([col_a, col_a.lerp(col_b, 0.40), col_b])
	p.color_ramp = grad
	if additive:
		p.material = _add_mat
	_host.add_child(p)
	return p


func _update_ribbon(
	is_dir: bool,
	t: float,
	clock: float,
	slash_env: float,
	heat: float,
	reduced: bool,
	toxic_palette: bool,
	from_motion: bool = false
) -> void:
	var node := _trail_dir_node if is_dir else _trail_esq_node
	var mesh := _trail_dir_mesh if is_dir else _trail_esq_mesh
	var mat := _trail_dir_mat if is_dir else _trail_esq_mat
	var samples := _trail_dir_samples if is_dir else _trail_esq_samples
	var last_st := _last_dir_sample_t if is_dir else _last_esq_sample_t
	var b_pt := last_dagger_dir_base if is_dir else last_dagger_esq_base
	var t_pt := last_dagger_dir_tip if is_dir else last_dagger_esq_tip

	if node == null or mesh == null:
		return
	if slash_env <= 0.008:
		samples.clear()
		mesh.clear_surfaces()
		node.visible = false
		if is_dir:
			last_trail_dir_points = 0
		else:
			last_trail_esq_points = 0
		return

	if t > last_st + 0.001 or samples.is_empty():
		if is_dir:
			_last_dir_sample_t = t
		else:
			_last_esq_sample_t = t
		var bdir := t_pt - b_pt
		var tip_ext := t_pt + bdir * 0.16
		var base_ext := b_pt + bdir * 0.05
		samples.push_front({"base": base_ext, "tip": tip_ext, "t": t})
		while samples.size() > TRAIL_MAX_RAW:
			samples.pop_back()

	while samples.size() > 2 and (t - float(samples[samples.size() - 1].t)) > TRAIL_MAX_AGE:
		samples.pop_back()

	if from_motion and samples.size() < 2:
		node.visible = false
		return

	# If evaluated on a single instant seeked frame, synthesize a clean curved wake so the ribbon still reads!
	if samples.size() < 2:
		var bdir := t_pt - b_pt
		var perp := Vector2(-bdir.y, bdir.x).normalized()
		var wake := (-perp if is_dir else perp) * 38.0
		samples.append({"base": b_pt + wake * 0.45, "tip": t_pt + wake, "t": maxf(0.0, t - 0.045)})
		samples.append({"base": b_pt + wake * 0.90, "tip": t_pt + wake * 1.85, "t": maxf(0.0, t - 0.090)})

	var smooth_b: Array[Vector2] = []
	var smooth_t: Array[Vector2] = []
	var smooth_u: Array[float] = []
	var n := samples.size()
	for i in range(n - 1):
		var p0b: Vector2 = samples[maxi(0, i - 1)].base
		var p1b: Vector2 = samples[i].base
		var p2b: Vector2 = samples[i + 1].base
		var p3b: Vector2 = samples[mini(n - 1, i + 2)].base
		var p0t: Vector2 = samples[maxi(0, i - 1)].tip
		var p1t: Vector2 = samples[i].tip
		var p2t: Vector2 = samples[i + 1].tip
		var p3t: Vector2 = samples[mini(n - 1, i + 2)].tip
		var t1: float = float(samples[i].t)
		var t2: float = float(samples[i + 1].t)
		for s in range(TRAIL_SUBSTEPS):
			var frac := float(s) / float(TRAIL_SUBSTEPS)
			smooth_b.append(_catmull_rom(p0b, p1b, p2b, p3b, frac))
			smooth_t.append(_catmull_rom(p0t, p1t, p2t, p3t, frac))
			smooth_u.append(clampf((t - lerpf(t1, t2, frac)) / TRAIL_MAX_AGE, 0.0, 1.0))

	var last_s: Dictionary = samples[n - 1]
	smooth_b.append(last_s.base)
	smooth_t.append(last_s.tip)
	smooth_u.append(clampf((t - float(last_s.t)) / TRAIL_MAX_AGE, 0.0, 1.0))

	var pts := smooth_b.size()
	if pts < 2:
		mesh.clear_surfaces()
		node.visible = false
		return

	var verts := PackedVector2Array()
	var uvs := PackedVector2Array()
	var cols := PackedColorArray()
	verts.resize((pts - 1) * 6)
	uvs.resize((pts - 1) * 6)
	cols.resize((pts - 1) * 6)

	var idx := 0
	for k in range(pts - 1):
		var b0 := smooth_b[k]
		var t0 := smooth_t[k]
		var b1 := smooth_b[k + 1]
		var t1 := smooth_t[k + 1]
		var u0 := smooth_u[k]
		var u1 := smooth_u[k + 1]
		var seg_speed := clampf(t0.distance_to(t1) / 10.0, 0.55, 1.35)
		var c0 := Color(1.0, 1.0, 1.0, clampf(slash_env * seg_speed, 0.0, 1.0))
		var c1 := Color(1.0, 1.0, 1.0, clampf(slash_env * seg_speed * (1.0 - 0.16 * u1), 0.0, 1.0))

		verts[idx] = b0; uvs[idx] = Vector2(u0, 0.0); cols[idx] = c0; idx += 1
		verts[idx] = t0; uvs[idx] = Vector2(u0, 1.0); cols[idx] = c0; idx += 1
		verts[idx] = t1; uvs[idx] = Vector2(u1, 1.0); cols[idx] = c1; idx += 1
		verts[idx] = b0; uvs[idx] = Vector2(u0, 0.0); cols[idx] = c0; idx += 1
		verts[idx] = t1; uvs[idx] = Vector2(u1, 1.0); cols[idx] = c1; idx += 1
		verts[idx] = b1; uvs[idx] = Vector2(u1, 0.0); cols[idx] = c1; idx += 1

	mesh.clear_surfaces()
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_COLOR] = cols
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)

	if toxic_palette:
		mat.set_shader_parameter("col_primary", Vector3(0.16, 0.92, 0.56))
		mat.set_shader_parameter("col_accent", Vector3(0.66, 0.24, 0.98))
		mat.set_shader_parameter("col_core", Vector3(0.84, 1.0, 0.90))
	else:
		mat.set_shader_parameter("col_primary", Vector3(0.64, 0.14, 0.98))
		mat.set_shader_parameter("col_accent", Vector3(1.0, 0.30, 0.86))
		mat.set_shader_parameter("col_core", Vector3(0.96, 0.92, 1.0))
	mat.set_shader_parameter("flow_time", clock)
	mat.set_shader_parameter("intensity", (0.88 if reduced else 1.32) * slash_env)
	mat.set_shader_parameter("impact_heat", heat * (0.55 if reduced else 1.0))
	mat.set_shader_parameter("motion_scale", 0.35 if reduced else 1.0)
	node.visible = true

	if is_dir:
		last_trail_dir_points = pts
		last_active_vfx.append("vex_dagger_trail_dir")
	else:
		last_trail_esq_points = pts
		last_active_vfx.append("vex_dagger_trail_esq")


func _set_focus_glints(alpha: float, scale_v: float, col: Color) -> void:
	if _focus_glow_dir == null or _focus_glow_esq == null:
		return
	var show := alpha > 0.01
	_focus_glow_dir.visible = show
	_focus_glow_esq.visible = show
	if not show:
		return
	_focus_glow_dir.position = last_dagger_dir_tip
	_focus_glow_dir.scale = Vector2.ONE * scale_v
	_focus_glow_dir.modulate = col
	_focus_glow_esq.position = last_dagger_esq_tip
	_focus_glow_esq.scale = Vector2.ONE * (scale_v * 1.08)
	_focus_glow_esq.modulate = col


func _update_impact_ring(
	t: float,
	start_t: float,
	span: float,
	pos: Vector2,
	r_from: float,
	r_to: float,
	col: Color,
	reduced: bool
) -> void:
	if _impact_ring == null:
		return
	var u := clampf((t - start_t) / maxf(span, 0.01), 0.0, 1.0)
	if t >= start_t and u < 1.0:
		_impact_ring.visible = true
		_impact_ring.position = pos
		var sz := lerpf(r_from, r_to, _ease_out_cubic(u))
		_impact_ring.scale = Vector2.ONE * (sz / 256.0)
		_impact_ring.modulate = Color(col.r, col.g, col.b, (1.0 - u) * col.a * (0.58 if reduced else 1.0))
		last_active_vfx.append("vex_impact_ring")
	else:
		_impact_ring.visible = false


func _fire_sparks(pos: Vector2, tint: Color, reduced: bool, amount: int, size_factor: float = 1.0) -> void:
	if _p_sparks == null:
		return
	_p_sparks.scale_amount_min = 0.36*size_factor
	_p_sparks.scale_amount_max = 0.84*size_factor
	_p_sparks.visible = true
	_p_sparks.position = pos
	_p_sparks.amount = maxi(6, int(round(float(amount) * (0.5 if reduced else 1.0))))
	_p_sparks.modulate = Color(tint.r, tint.g, tint.b, 0.65 if reduced else 1.0)
	_p_sparks.emitting = false
	_p_sparks.restart()
	_p_sparks.emitting = true


func _fire_toxic_motes(pos: Vector2, reduced: bool, amount: int, size_factor: float = 1.0) -> void:
	if _p_toxic == null:
		return
	_p_toxic.scale_amount_min = 0.44*size_factor
	_p_toxic.scale_amount_max = 0.95*size_factor
	_p_toxic.visible = true
	_p_toxic.position = pos
	_p_toxic.amount = maxi(6, int(round(float(amount) * (0.5 if reduced else 1.0))))
	_p_toxic.modulate = Color(0.85, 1.0, 0.92, 0.62 if reduced else 0.96)
	_p_toxic.emitting = false
	_p_toxic.restart()
	_p_toxic.emitting = true


func _fire_dust(pos: Vector2, dir: Vector2, reduced: bool, amount: int) -> void:
	if _p_dust == null:
		return
	_p_dust.visible = true
	_p_dust.position = pos
	_p_dust.direction = dir
	_p_dust.amount = maxi(4, int(round(float(amount) * (0.5 if reduced else 1.0))))
	_p_dust.modulate = Color(0.72, 0.66, 0.84, 0.45 if reduced else 0.72)
	_p_dust.emitting = false
	_p_dust.restart()
	_p_dust.emitting = true


# ==============================================================================
# UTILITY & HOUSEKEEPING HELPERS
# ==============================================================================
func _sync_ground_and_scale(actor: Dictionary, allow_root_capture: bool) -> void:
	if actor.has("ground_pos") and actor["ground_pos"] is Vector2:
		_ground_pos = actor["ground_pos"]
	elif actor.has("base_pos") and actor["base_pos"] is Vector2:
		_ground_pos = actor["base_pos"]
	elif allow_root_capture and actor.has("root") and actor.root is Node2D:
		_ground_pos = (actor.root as Node2D).position - _last_offset
	if actor.has("root") and actor.root is Node2D:
		var sx := absf((actor.root as Node2D).scale.x)
		if sx > 0.05:
			_stage_scale = sx


func _impact_point_near_target(target_w: Vector2, bias: Vector2) -> Vector2:
	# Keeps authored slash VFX aligned cleanly between Vex's forward daggers and target_w!
	var tip_mid := last_dagger_esq_tip.lerp(last_dagger_dir_tip, 0.45)
	if target_w == Vector2.ZERO:
		return tip_mid + Vector2(140.0, -10.0) + bias
	return target_w + bias


func _update_dagger_anchors() -> void:
	if _host == null or not _host.is_inside_tree():
		return
	if _bones.has("adaga_dir"):
		var d_node: Node2D = _bones["adaga_dir"]
		last_dagger_dir_base = _host.to_local(d_node.to_global(ADAGA_DIR_BASE_LOCAL))
		last_dagger_dir_tip = _host.to_local(d_node.to_global(ADAGA_DIR_TIP_LOCAL))
	if _bones.has("adaga_esq"):
		var e_node: Node2D = _bones["adaga_esq"]
		last_dagger_esq_base = _host.to_local(e_node.to_global(ADAGA_ESQ_BASE_LOCAL))
		last_dagger_esq_tip = _host.to_local(e_node.to_global(ADAGA_ESQ_TIP_LOCAL))


func _hide_combat_sprites() -> void:
	for sp in [_slash_arc_a, _slash_arc_b, _slash_cross, _shards_a, _shards_b, _shards_c]:
		if sp != null and is_instance_valid(sp):
			sp.visible = false
			sp.material = _add_mat
	for sp in [_focus_glow_dir, _focus_glow_esq, _shadow_veil, _shadow_ring, _impact_ring]:
		if sp != null and is_instance_valid(sp):
			sp.visible = false
	if _shadow_ring_plane != null and is_instance_valid(_shadow_ring_plane):
		_shadow_ring_plane.visible = false


func _clear_trails() -> void:
	if _trail_dir_mesh != null:
		_trail_dir_mesh.clear_surfaces()
	if _trail_dir_node != null:
		_trail_dir_node.visible = false
	if _trail_esq_mesh != null:
		_trail_esq_mesh.clear_surfaces()
	if _trail_esq_node != null:
		_trail_esq_node.visible = false
	last_trail_dir_points = 0
	last_trail_esq_points = 0


func _hide_all_vfx() -> void:
	_hide_combat_sprites()
	_clear_trails()
	for p in [_p_sparks, _p_toxic, _p_dust]:
		if p != null and is_instance_valid(p):
			p.emitting = false
			p.visible = false


func _restore_bone_rest_transforms() -> void:
	for bname in _bones:
		var n: Node2D = _bones[bname]
		if n != null:
			n.rotation_degrees = 0.0
			n.scale = Vector2.ONE
			if _rest_pos.has(bname):
				n.position = _rest_pos[bname]
	if _capa_sleeve_pivot != null:
		_capa_sleeve_pivot.rotation_degrees = 0.0
	if _brinco_esq_pivot != null:
		_brinco_esq_pivot.rotation_degrees = 0.0


func _reset_stats() -> void:
	_stat_peak_dash_px = 0.0
	_stat_peak_knee_deg = 0.0


func _find_first_sprite(node: Node) -> Sprite2D:
	for child in node.get_children():
		if child is Sprite2D:
			return child as Sprite2D
	return null


func _bone_rot(bname: String) -> float:
	if _bones.has(bname):
		return (_bones[bname] as Node2D).rotation_degrees
	return 0.0


func _rig_to_stage(rig_pos: Vector2, holder_pos: Vector2) -> Vector2:
	return holder_pos + rig_pos * _stage_scale


func _catmull_rom(p0: Vector2, p1: Vector2, p2: Vector2, p3: Vector2, u: float) -> Vector2:
	var u2 := u * u
	var u3 := u2 * u
	return 0.5 * (
		(2.0 * p1)
		+ (-p0 + p2) * u
		+ (2.0 * p0 - 5.0 * p1 + 4.0 * p2 - p3) * u2
		+ (-p0 + 3.0 * p1 - 3.0 * p2 + p3) * u3
	)


func _pulse(t: float, a: float, b: float, c: float) -> float:
	return smoothstep(a, b, t) * (1.0 - smoothstep(b, c, t))


func _ease_in_cubic(u: float) -> float:
	var c := clampf(u, 0.0, 1.0)
	return c * c * c


func _ease_out_cubic(u: float) -> float:
	var c := clampf(u, 0.0, 1.0)
	var inv := 1.0 - c
	return 1.0 - inv * inv * inv


func _ease_in_out_cubic(u: float) -> float:
	var c := clampf(u, 0.0, 1.0)
	return 4.0 * c * c * c if c < 0.5 else 1.0 - pow(-2.0 * c + 2.0, 3.0) * 0.5
